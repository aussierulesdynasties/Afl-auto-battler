class_name BrainData
extends RefCounted
## One match's frozen copy of everything the brain reads from data files
## (footballing-brain N3, TODO row 232): the rules in data/brain/, the grounds'
## published sizes (data/grounds.json) and their traced boundaries
## (data/ground_boundaries.json). One world per match: each world reads its own
## copy, so background matches on Season.start_all's threads share nothing. No
## static state; nothing here moves a player or the ball.
##
## Lines are found by id: body.json's lines by their key, and any phase fact
## that carries an "id" (phases.json). number() and range_of() give a sourced
## number or nothing, never a default; need() records what was missing so a
## caller can refuse to play instead of guessing.

const GROUNDS_PATH := "res://data/grounds.json"
const BOUNDARIES_PATH := "res://data/ground_boundaries.json"
## What having the ball at a place is worth (on_ball.json worth.equity_table, OSH06).
const EQUITY_PATH := "res://data/brain/field_equity.csv"

## data/brain/ rule files, a deep copy (BrainRules.load_shipped).
var rules: Dictionary = {}
## data/grounds.json "grounds": name -> {length, width, ...}.
var grounds: Dictionary = {}
## data/ground_boundaries.json "grounds": model slug -> traced shape.
var boundaries: Dictionary = {}
## Everything wrong found while reading, as sentences.
var errors: Array = []
## Ids a caller needed and could not get a sourced number for.
var missing: Array = []

var _lines: Dictionary = {}
## The equity table: phase -> {"across": [m...], "from_goal": [m...], "rows": [[points...]...]},
## each row filled out to both ends from its nearest read cell.
var _equity: Dictionary = {}
## The same table laid out a metre apart each way, worked out once a run of the game (path ->
## phase -> {"grid", "goal", "across"}): a look-up the brain makes thousands of times a second.
## The table's marks are whole metres, so the grid gives back what the table does, to the
## last place.
static var _grids: Dictionary = {}
## How far a loose ball's worth lies from a hard ball's toward a directed one's (see points).
var _loose_share := NAN


## Read every file fresh from disk. Safe on any thread (FileAccess only).
static func load_shipped() -> BrainData:
	var d := BrainData.new()
	var shipped := BrainRules.load_shipped()
	d.errors.append_array(shipped["errors"])
	d.rules = shipped["rules"]
	d.grounds = _read_section(GROUNDS_PATH, "grounds", d.errors)
	d.boundaries = _read_section(BOUNDARIES_PATH, "grounds", d.errors)
	d._index()
	d._equity = _read_equity(EQUITY_PATH, d.errors)
	return d


## A copy built from dictionaries already in hand (tests). Pure.
static func from_parts(rule_files: Dictionary, grounds_section: Dictionary, boundary_section: Dictionary) -> BrainData:
	var d := BrainData.new()
	d.rules = rule_files.duplicate(true)
	d.grounds = grounds_section.duplicate(true)
	d.boundaries = boundary_section.duplicate(true)
	d.errors.append_array(BrainRules.problems_of(d.rules))
	d._index()
	d._equity = _read_equity(EQUITY_PATH, d.errors)
	return d


## True when every file read clean.
func ok() -> bool:
	return errors.is_empty()


## The line `id`, a copy; {} if there is none.
func line(id: String) -> Dictionary:
	var l = _lines.get(id, null)
	return (l as Dictionary).duplicate(true) if l is Dictionary else {}


## The sourced value of line `id`, or null (BrainRules.number's rules).
func number(id: String) -> Variant:
	return BrainRules.number(_lines, id)


## The sourced range [low, high] of line `id`, or [] when the line has no
## range, no source, or names a gap.
func range_of(id: String) -> Array:
	var l = _lines.get(id, null)
	if not (l is Dictionary) or (l as Dictionary).has("gap"):
		return []
	var r = (l as Dictionary).get("range", null)
	var src = (l as Dictionary).get("src", null)
	if not (r is Array) or (r as Array).size() != 2 or not (src is Array) or (src as Array).is_empty():
		return []
	return [float(r[0]), float(r[1])]


## Every line id that starts with `prefix`, sorted.
func ids_starting(prefix: String) -> Array:
	var out: Array = []
	for id in _lines:
		if str(id).begins_with(prefix):
			out.append(str(id))
	out.sort()
	return out


## number(id) as a float, or NAN with `id` recorded in `missing`.
func need(id: String) -> float:
	var v = number(id)
	if v == null:
		if not missing.has(id):
			missing.append(id)
		return NAN
	return float(v)


## range_of(id), or [] with `id` recorded in `missing`.
func need_range(id: String) -> Array:
	var r := range_of(id)
	if r.is_empty() and not missing.has(id):
		missing.append(id)
	return r


## The hand a man hits with, "R" or "L" (DIR-2026-12-09-HAND): a "hand" on
## the player (a source) wins; a real player is right-handed; a generated
## player is left-handed when id_share("hand", his id) is below
## left_handed_share. "" when it cannot be known (hand_unknown_why says why):
## a sourced hand that is not R or L, a generated player with no id, or a
## missing left_handed_share line (recorded in `missing`). Nothing is stored
## and no dice are drawn, so no other draw moves and an old save's new players
## have their hand at once.
func hand_of(p: Dictionary) -> String:
	var sourced := str(p.get("hand", ""))
	if sourced != "":
		return sourced if sourced == "R" or sourced == "L" else ""
	if not bool(p.get("generated", false)):
		return "R"
	var id := str(p.get("id", ""))
	if id == "":
		return ""
	var share := need("left_handed_share")
	if is_nan(share):
		return ""
	return "L" if id_share("hand", id) < share else "R"


## Why hand_of(p) gave "", as words for a refusal.
func hand_unknown_why(p: Dictionary) -> String:
	var sourced := str(p.get("hand", ""))
	if sourced != "" and sourced != "R" and sourced != "L":
		return "his sourced hand \"%s\" is not R or L" % sourced
	if sourced == "" and bool(p.get("generated", false)) and str(p.get("id", "")) == "":
		return "he is a new player with no id"
	return "missing sourced lines %s" % str(missing)


## A man's best running leap, m (DIR-2026-12-12-LEAP): his own line,
## ruck_leap_m, or ruck_jump_running_m, the middle of what is published for a
## ruck, for anyone who has none. Nothing is stored on him, so an old save has
## it at once.
func leap_of(p: Dictionary) -> float:
	var own = number(_own_line("ruck_leap_m", p))
	return float(own) if own != null else need("ruck_jump_running_m")


## How much higher a man's hand gets than his height says, m: his own line,
## ruck_arms_m, or nothing.
func arms_of(p: Dictionary) -> float:
	var own = number(_own_line("ruck_arms_m", p))
	return float(own) if own != null else 0.0


## The id of one man's own line for `what`: his real name and his birth date,
## which hold when he changes club or number and tell two men of one name apart.
static func _own_line(what: String, p: Dictionary) -> String:
	return "%s %s %s" % [what, str(p.get("real_name", "")), str(p.get("dob", ""))]


## A fixed share in [0, 1) for one fact of one man, from his id alone: the
## first four bytes of a SHA-256 digest, which no engine update can change.
## `what` keeps each fact's share apart from every other's.
static func id_share(what: String, id: String) -> float:
	var digest := ("%s|%s" % [what, id]).sha256_buffer()
	return float(digest.decode_u32(0)) / 4294967296.0


## body.json's lines by id, a copy (for BrainRules' *_in body maths).
func body_lines() -> Dictionary:
	return (rules.get("body", {}) as Dictionary).duplicate(true)


func _index() -> void:
	_lines = {}
	var body_file = rules.get("body", {})
	if body_file is Dictionary:
		for k in body_file:
			if body_file[k] is Dictionary:
				_lines[str(k)] = body_file[k]
	var on_ball = rules.get("on_ball", {})
	var inputs = (on_ball as Dictionary).get("inputs", {}) if on_ball is Dictionary else {}
	if inputs is Dictionary:
		for k in inputs:
			if _lines.has(str(k)):
				errors.append("data/brain: line id %s is used twice" % str(k))
			elif inputs[k] is Dictionary:
				_lines[str(k)] = inputs[k]
	var worth = (on_ball as Dictionary).get("worth", {}) if on_ball is Dictionary else {}
	if worth is Dictionary:
		for k in worth:
			if _lines.has(str(k)):
				errors.append("data/brain: line id %s is used twice" % str(k))
			elif worth[k] is Dictionary:
				_lines[str(k)] = worth[k]
	var phases = rules.get("phases", {})
	if not (phases is Dictionary):
		return
	for key in phases:
		var row = phases[key]
		if not (row is Dictionary) or not (row.get("facts", null) is Array):
			continue
		for fact in row["facts"]:
			if not (fact is Dictionary) or not (fact as Dictionary).has("id"):
				continue
			var id := str(fact["id"])
			if _lines.has(id):
				errors.append("data/brain: line id %s is used twice" % id)
				continue
			_lines[id] = fact


static func _read_section(path: String, key: String, errors: Array) -> Dictionary:
	if not FileAccess.file_exists(path):
		errors.append("%s: file missing" % path)
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary) or not ((parsed as Dictionary).get(key, null) is Dictionary):
		errors.append("%s: no '%s' section" % [path, key])
		return {}
	return ((parsed as Dictionary)[key] as Dictionary).duplicate(true)


## What it is worth to his side to have the ball `from_goal` m from the goal it attacks and
## `across` m out from the line through both goals, in points of the next score (OSH06,
## on_ball.json worth): `phase` is how he got it, "set", "directed", "loose" or "hard". NAN
## when the table or a sourced line is missing. The other side's worth at the same moment is
## minus this (sum_to_zero).
func points(phase: String, from_goal: float, across: float) -> float:
	if phase == "loose":
		var hard := points("hard", from_goal, across)
		var directed := points("directed", from_goal, across)
		if is_nan(_loose_share):
			_loose_share = (need("loose_mean_points") - need("hard_mean_points")) \
					/ (need("directed_mean_points") - need("hard_mean_points"))
		return hard + _loose_share * (directed - hard)
	if is_nan(from_goal) or is_nan(across):
		return NAN
	var on = _grid_of(phase)
	if on is Dictionary:
		var grid: PackedFloat64Array = on["grid"]
		var wide: int = on["across"] + 1
		var g := clampf(from_goal, 0.0, float(on["goal"]))
		var a := clampf(absf(across), 0.0, float(on["across"]))
		var gi := mini(int(g), maxi(int(on["goal"]) - 1, 0))
		var ai := mini(int(a), maxi(int(on["across"]) - 1, 0))
		var gf := g - float(gi)
		var af := a - float(ai)
		var gj := mini(gi + 1, int(on["goal"]))
		var aj := mini(ai + 1, int(on["across"]))
		var near := lerpf(grid[gi * wide + ai], grid[gj * wide + ai], gf)
		var far := lerpf(grid[gi * wide + aj], grid[gj * wide + aj], gf)
		return lerpf(near, far, af)
	return _table_points(phase, from_goal, across)


## The least a ball got as `phase` is worth anywhere on the table.
func least(phase: String) -> float:
	var low := INF
	for row in (_equity.get(phase, {}) as Dictionary).get("rows", []):
		low = minf(low, float((row as Array).min()))
	return low


## The table's grid for `phase` (see _grids), null when the table is missing or its marks are
## not whole metres from 0.
func _grid_of(phase: String):
	var t = _equity.get(phase, null)
	if not (t is Dictionary):
		return null
	var mine: Dictionary = _grids.get(EQUITY_PATH, {})
	if mine.has(phase):
		return mine[phase]
	var goal_m: Array = t["from_goal"]
	var across_m: Array = t["across"]
	var whole := func(marks: Array) -> bool:
		return float(marks[0]) == 0.0 and marks.all(func(m): return float(m) == floorf(float(m)))
	if not whole.call(goal_m) or not whole.call(across_m):
		mine[phase] = null
		_grids[EQUITY_PATH] = mine
		return null
	var gn := int(goal_m.back())
	var an := int(across_m.back())
	var grid := PackedFloat64Array()
	grid.resize((gn + 1) * (an + 1))
	for g in gn + 1:
		for a in an + 1:
			grid[g * (an + 1) + a] = _table_points(phase, float(g), float(a))
	mine[phase] = {"grid": grid, "goal": gn, "across": an}
	_grids[EQUITY_PATH] = mine
	return mine[phase]


## The table's own reading of `phase` at a place (see points), between its marks.
func _table_points(phase: String, from_goal: float, across: float) -> float:
	var t = _equity.get(phase, null)
	if not (t is Dictionary):
		return NAN
	var across_m: Array = t["across"]
	var goal_m: Array = t["from_goal"]
	var rows: Array = t["rows"]
	var a := _between(across_m, absf(across))
	var g := _between(goal_m, from_goal)
	var lo: Array = rows[a[0]]
	var hi: Array = rows[a[1]]
	var near := lerpf(float(lo[g[0]]), float(lo[g[1]]), g[2])
	var far := lerpf(float(hi[g[0]]), float(hi[g[1]]), g[2])
	return lerpf(near, far, a[2])


## [index below, index above, share of the way] for `x` among the rising marks `at`, held
## to the ends.
static func _between(at: Array, x: float) -> Array:
	if x <= float(at[0]):
		return [0, 0, 0.0]
	for k in range(1, at.size()):
		if x <= float(at[k]):
			return [k - 1, k, (x - float(at[k - 1])) / (float(at[k]) - float(at[k - 1]))]
	return [at.size() - 1, at.size() - 1, 0.0]


## The equity table from `path` (see _equity), {} and a sentence in `errors` when it is
## missing or broken.
static func _read_equity(path: String, errors: Array) -> Dictionary:
	if not FileAccess.file_exists(path):
		errors.append("%s: file missing" % path)
		return {}
	var lines := FileAccess.get_file_as_string(path).strip_edges().split("\n")
	var head := lines[0].strip_edges().split(",")
	var goal_m: Array = []
	for k in range(2, head.size()):
		goal_m.append(float(head[k]))
	var out := {}
	for n in range(1, lines.size()):
		var cells := lines[n].strip_edges().split(",")
		if cells.size() != head.size():
			errors.append("%s: line %d has %d cells, not %d" % [path, n + 1, cells.size(), head.size()])
			return {}
		var row: Array = []
		for k in range(2, cells.size()):
			row.append(float(cells[k]) if cells[k] != "" else NAN)
		var first := row.find_custom(func(v): return not is_nan(v))
		if first < 0:
			errors.append("%s: line %d reads nothing" % [path, n + 1])
			return {}
		var last := first
		for k in row.size():
			if not is_nan(row[k]):
				last = k
		for k in row.size():
			if k < first:
				row[k] = row[first]
			elif k > last:
				row[k] = row[last]
			elif is_nan(row[k]):
				errors.append("%s: line %d has a gap inside it" % [path, n + 1])
				return {}
		var phase := cells[0]
		if not out.has(phase):
			out[phase] = {"across": [], "from_goal": goal_m, "rows": []}
		(out[phase]["across"] as Array).append(float(cells[1]))
		(out[phase]["rows"] as Array).append(row)
	for phase in ["set", "directed", "hard"]:
		if not out.has(phase):
			errors.append("%s: no %s rows" % [path, phase])
			return {}
	return out
