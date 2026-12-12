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


## Read every file fresh from disk. Safe on any thread (FileAccess only).
static func load_shipped() -> BrainData:
	var d := BrainData.new()
	var shipped := BrainRules.load_shipped()
	d.errors.append_array(shipped["errors"])
	d.rules = shipped["rules"]
	d.grounds = _read_section(GROUNDS_PATH, "grounds", d.errors)
	d.boundaries = _read_section(BOUNDARIES_PATH, "grounds", d.errors)
	d._index()
	return d


## A copy built from dictionaries already in hand (tests). Pure.
static func from_parts(rule_files: Dictionary, grounds_section: Dictionary, boundary_section: Dictionary) -> BrainData:
	var d := BrainData.new()
	d.rules = rule_files.duplicate(true)
	d.grounds = grounds_section.duplicate(true)
	d.boundaries = boundary_section.duplicate(true)
	d.errors.append_array(BrainRules.problems_of(d.rules))
	d._index()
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
