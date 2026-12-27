class_name BrainRules
extends RefCounted
## The brain's football, read from data/brain/ (footballing-brain N1, TODO
## row 230): what each player does by the position he is picked in and the
## phase of play, with a source on every line. Nothing here moves a player.
##
## A "line" is a dictionary with any of text, src, value, range or gap:
##   - a number (value or range) needs a source code from sources.json;
##   - a value with no source is null and names its gap; a gap line never
##     holds a number;
##   - a value sits inside its range, edges included.
## number() gives a sourced number or null, never a default.
##
## Kept free of every autoload (tools/lint/autoload_reach.py), so a headless
## script can load it. warm() fills the read-once cache on the main thread
## before Season.start_all's threads start; after that the cache is only read.

const DIR := "res://data/brain/"
const FILES := ["sources", "body", "phases", "slots", "jobs", "on_ball", "adjust", "dna"]
const RULE_FILES := ["body", "phases", "slots", "jobs", "on_ball", "adjust", "dna"]

## The 18 positions: the keys of scripts/ui/FormationView.gd::SLOTS, written
## here because sim code never names a screen. tests/test_brain_rules.gd and
## tools/validate_data.py hold the two lists together.
const SLOT_KEYS := ["FB", "BPL", "BPR", "HBFL", "HBFR", "CB", "C", "IL", "IR", "WL", "WR", "RUCK",
		"HFF", "HFFL", "HFFR", "FPL", "FPR", "FF"]
## MatchSim.PLANS keys plus "balanced" (held together the same way).
const PLAN_KEYS := ["balanced", "attacking", "defensive", "contest", "controlled"]
## The phases of play, research sections P1 to P12.
const PHASES := ["P1", "P2", "P3", "P4", "P5", "P6", "P7", "P8", "P9", "P10", "P11", "P12"]
## The jobs (implementation-plan.md, N1).
const JOBS := ["contest", "ruck", "lead", "press", "support", "chase", "man", "spoil", "crumb",
		"intercept", "tag", "wing_join", "wing_hold"]
## The role cards of the research, sections A1 to A12.
const CARDS := ["A1", "A2", "A3", "A4", "A5", "A6", "A7", "A8", "A9", "A10", "A11", "A12"]
## His 19 DNA and five tiers: GameDB.DNA_NAMES and DNA_TIERS, written here
## because this file reaches no autoload. tests/test_brain_rules.gd and
## tools/validate_data.py hold the lists together.
const DNA_NAMES := ["Tap Ruck", "Mobile Ruck", "Tagger", "Contested Bull", "Playmaker", "Engine",
		"Two Way Runner", "Sharpshooter", "Mosquito", "Goalsneak", "Gorilla", "Ruckcraft", "Aerial Threat",
		"Interceptor", "Backline General", "Brick Wall", "Dasher", "Distributor", "Lockdown"]
const DNA_TIERS := ["Bronze", "Silver", "Gold", "Hall of Fame", "Legend"]
## dna.json's ladder: the five tiers and a locked (dormant) DNA.
const DNA_LADDER := ["Locked", "Bronze", "Silver", "Gold", "Hall of Fame", "Legend"]
const LINE_KEYS := ["id", "text", "value", "unit", "range", "src", "gap", "note", "job", "until", "side"]
const SIDES := ["near", "far"]
const BANNED := "(?i)\\bspots?\\b"

static var _rules: Dictionary = {}
static var _warmed := false


## Read the shipped rules once. Call on the main thread before any worker
## thread reads them.
static func warm() -> void:
	if _warmed:
		return
	var shipped := load_shipped()
	var errors: Array = shipped["errors"]
	if errors.is_empty():
		_rules = shipped["rules"]
	else:
		_rules = {}
		push_error("data/brain refused (%d problems), first: %s" % [errors.size(), str(errors[0])])
	_warmed = true


## Every rule file, a fresh copy each call.
static func data() -> Dictionary:
	warm()
	return _rules.duplicate(true)


## The shipped files read fresh from disk with what is wrong with them.
## Returns {"errors": Array of String, "rules": Dictionary}.
static func load_shipped() -> Dictionary:
	var rules := {}
	var errors: Array = []
	for file in FILES:
		var path: String = DIR + file + ".json"
		if not FileAccess.file_exists(path):
			errors.append("%s: file missing" % path)
			continue
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not (parsed is Dictionary):
			errors.append("%s: not a JSON object" % path)
			continue
		rules[file] = parsed
	errors.append_array(problems_of(rules))
	return {"errors": errors, "rules": rules}


## What one position does in one phase: his duty lines, the shape he holds
## with no live job, the phase's sourced facts, and an "unsourced" note where
## the research gives him no duty. Empty for an unknown position or phase.
static func rules_for(slot: String, phase: String) -> Dictionary:
	warm()
	var slots: Dictionary = _rules.get("slots", {})
	if not slots.has(slot):
		return {}
	var cells: Dictionary = (slots[slot] as Dictionary).get("phases", {})
	if not cells.has(phase):
		return {}
	var out: Dictionary = (cells[phase] as Dictionary).duplicate(true)
	var phase_row: Dictionary = (_rules.get("phases", {}) as Dictionary).get(phase, {})
	out["phase"] = str(phase_row.get("name", ""))
	out["facts"] = (phase_row.get("facts", []) as Array).duplicate(true)
	out["cards"] = ((slots[slot] as Dictionary).get("cards", []) as Array).duplicate(true)
	return out


## One body line by its id, a copy. Empty if there is none.
static func body(key: String) -> Dictionary:
	warm()
	var line = (_rules.get("body", {}) as Dictionary).get(key, null)
	return (line as Dictionary).duplicate(true) if line is Dictionary else {}


## One job by its id, a copy. Empty if there is none.
static func job(id: String) -> Dictionary:
	warm()
	var row = (_rules.get("jobs", {}) as Dictionary).get(id, null)
	return (row as Dictionary).duplicate(true) if row is Dictionary else {}


## The sourced number of line `id` in `rules` (a dictionary of id -> line),
## or null: no such line, no number, no source, or a named gap. Never a default.
static func number(rules, id: String) -> Variant:
	if not (rules is Dictionary):
		return null
	var line = (rules as Dictionary).get(id, null)
	if not (line is Dictionary) or (line as Dictionary).has("gap"):
		return null
	var v = (line as Dictionary).get("value", null)
	if not _is_number(v):
		return null
	var src = (line as Dictionary).get("src", null)
	if not (src is Array) or (src as Array).is_empty():
		return null
	return float(v)


# ------------------------------------------------------------- the DNA --

## The ladder number of one of his DNA ({dna, tier, locked}): the boost on each
## rating its act uses (director 17 Dec 2026, "15 Dec ladder, then tune": Bronze
## 2 to Legend 10; a locked one 0). Null for an unknown tier or an unsourced
## number, never a stand-in.
static func dna_tier_boost(entry: Dictionary) -> Variant:
	warm()
	var tier := "Locked" if bool(entry.get("locked", false)) else str(entry.get("tier", ""))
	return number(((_rules.get("dna", {}) as Dictionary).get("ladder", {})), tier)


## The ids of DNA `name`'s acts, "Name/act" (e.g. "Two Way Runner/run_back").
static func dna_acts(name: String) -> Array:
	warm()
	var row = ((_rules.get("dna", {}) as Dictionary).get("dna", {}) as Dictionary).get(name, null)
	var out: Array = []
	if row is Dictionary and (row as Dictionary).get("acts", null) is Dictionary:
		for id in row["acts"]:
			out.append("%s/%s" % [name, str(id)])
	return out


## The ratings act `act_id` ("Name/act") boosts, a copy; [] for an unknown act.
static func dna_act_ratings(act_id: String) -> Array:
	warm()
	var name := act_id.get_slice("/", 0)
	var row = ((_rules.get("dna", {}) as Dictionary).get("dna", {}) as Dictionary).get(name, null)
	if not (row is Dictionary) or not ((row as Dictionary).get("acts", null) is Dictionary):
		return []
	var act = row["acts"].get(act_id.get_slice("/", 1), null)
	return (act["ratings"] as Array).duplicate() if act is Dictionary and act.get("ratings", null) is Array else []


## How much higher `rating` counts for player `p` while the acts `acts` happen
## ("Name/act" ids): the biggest ladder number among his DNA whose act is
## happening and uses that rating ("The bigger one only", 17 Dec). 0 when none
## does, when his DNA is locked, or for a man with no DNA. Example: Luke Ryan,
## a Legend Distributor, on "Distributor/ambitious_kick": kicking 10, vision 10,
## speed 0.
static func dna_boost(p: Dictionary, rating: String, acts: Array) -> float:
	var best := 0.0
	var held = p.get("dna", [])
	if not (held is Array):
		return 0.0
	for d in held:
		if not (d is Dictionary):
			continue
		var name := str((d as Dictionary).get("dna", ""))
		for act_id in acts:
			if str(act_id).get_slice("/", 0) != name or not dna_act_ratings(str(act_id)).has(rating):
				continue
			var b = dna_tier_boost(d)
			if b != null:
				best = maxf(best, float(b))
	return best


## `rating` as it counts for `p` in the acts `acts`: his own rating plus
## dna_boost, never capped at 99 ("Let it run past 99", 17 Dec). Everywhere else
## he plays at his own rating.
static func boosted_rating(p: Dictionary, rating: String, acts: Array) -> float:
	return Attributes.value(p.get("attr", {}), rating) + dna_boost(p, rating, acts)


## Every rating any of his DNA boosts, in any of its acts, with the biggest
## boost and the DNA that gives it: {rating: {"boost": n, "dna": entry}}. For
## his profile, "his own rating with the boost beside it" (director 17 Dec,
## decision 5). Locked DNA and what a Tagger takes off his man are left out.
## Example: Luke Ryan, Legend Distributor: {kicking: 10, vision: 10}.
static func dna_rating_boosts(p: Dictionary) -> Dictionary:
	var out := {}
	var held = p.get("dna", [])
	if not (held is Array):
		return out
	for d in held:
		if not (d is Dictionary):
			continue
		var b = dna_tier_boost(d)
		if b == null or float(b) <= 0.0:
			continue
		for act_id in dna_acts(str((d as Dictionary).get("dna", ""))):
			for rating in dna_act_ratings(act_id):
				if float(b) > float((out.get(rating, {"boost": 0.0}) as Dictionary)["boost"]):
					out[rating] = {"boost": float(b), "dna": d}
	return out


## The share of his chances in which a man tries a DNA's thing: a holder's (12 of 20,
## any tier, locked or not) or a man's without it (10 of 20), DIR-2026-12-21-DNA-TRIES.
## Null when a number is missing.
static func dna_tries(holder: bool) -> Variant:
	warm()
	var rules = (_rules.get("dna", {}) as Dictionary).get("rules", {})
	var tries = number(rules, "holder_tries" if holder else "non_holder_tries")
	var out_of = number(rules, "tries_out_of")
	if tries == null or out_of == null or float(out_of) <= 0.0:
		return null
	return float(tries) / float(out_of)


## Each DNA thing's pull (DIR-2026-12-22-DNA-PULL): how many times its worth a holder makes of
## it, set so he does it 12 times for every 10 the same man would without it. "Dna/thing" ->
## the pull; a thing with no sourced number is left out.
static func dna_pulls() -> Dictionary:
	warm()
	var rules = (_rules.get("dna", {}) as Dictionary).get("rules", {})
	var pulls = (rules as Dictionary).get("pulls", {}) if rules is Dictionary else {}
	var out := {}
	for k in (pulls as Dictionary):
		var v = number(pulls, str(k))
		if v != null:
			out[str(k)] = float(v)
	return out


## How much lower `rating` counts for the man Tagger `tagger` is close to
## (director 17 Dec, "His skills, not his body" and "Your ladder, flipped"):
## his Tagger tier's ladder number on the skills dna.json lists, 0 for a locked
## Tagger, a body rating or a man with no Tagger DNA. Example: Jarrod Berry, a
## Silver Tagger, takes 4 off Bontempelli's Kicking and none off his Speed.
static func tag_takes_off(tagger: Dictionary, rating: String) -> float:
	warm()
	var row = ((_rules.get("dna", {}) as Dictionary).get("dna", {}) as Dictionary).get("Tagger", {})
	var off = (row as Dictionary).get("takes_off", {}) if row is Dictionary else {}
	if not (off is Dictionary) or not ((off as Dictionary).get("ratings", []) as Array).has(rating):
		return 0.0
	var held = tagger.get("dna", [])
	if not (held is Array):
		return 0.0
	for d in held:
		if d is Dictionary and str((d as Dictionary).get("dna", "")) == "Tagger":
			var b = dna_tier_boost(d)
			return float(b) if b != null else 0.0
	return 0.0


# ------------------------------------------------------------ body maths --

## Top speed in m/s for a Speed rating, on the rating's own scale. NAN if a
## number it needs is unsourced.
static func top_speed(speed_rating: float) -> float:
	return top_speed_in(_shipped_body(), speed_rating)


## The time a Speed rating takes over the combine sprint, timing-gate fix added.
static func sprint_time(speed_rating: float) -> float:
	return sprint_time_in(_shipped_body(), speed_rating)


## tau of the sprint curve speed(t) = top x (1 - e^(-t/tau)), fitted so he
## covers the combine sprint distance in sprint_time(). NAN if it cannot be.
static func sprint_tau(speed_rating: float) -> float:
	return sprint_tau_in(_shipped_body(), speed_rating)


## His speed in m/s `seconds` after a standing start.
static func sprint_speed(speed_rating: float, seconds: float) -> float:
	var body_lines := _shipped_body()
	var tau := sprint_tau_in(body_lines, speed_rating)
	return top_speed_in(body_lines, speed_rating) * (1.0 - exp(-maxf(seconds, 0.0) / tau))


## top_speed() read from `body_lines` (body.json's lines by id), not the
## shipped cache: a world reads its own frozen copy (BrainData). Pure.
static func top_speed_in(body_lines: Dictionary, speed_rating: float) -> float:
	var base := _num(body_lines, "top_speed_base_kmh")
	var at := _num(body_lines, "top_speed_base_rating")
	var per := _num(body_lines, "top_speed_rating_per_kmh")
	return (base + (speed_rating - at) / per) / 3.6


## sprint_time() read from `body_lines`. Pure.
static func sprint_time_in(body_lines: Dictionary, speed_rating: float) -> float:
	var base := _num(body_lines, "sprint_base_s")
	var at := _num(body_lines, "sprint_base_rating")
	var per := _num(body_lines, "sprint_rating_per_s")
	return base + (at - speed_rating) / per + _num(body_lines, "sprint_gate_fix_s")


## sprint_tau() read from `body_lines`. Pure.
static func sprint_tau_in(body_lines: Dictionary, speed_rating: float) -> float:
	var top := top_speed_in(body_lines, speed_rating)
	var t := sprint_time_in(body_lines, speed_rating)
	var metres := _num(body_lines, "sprint_distance_m")
	if is_nan(top) or is_nan(t) or is_nan(metres) or t <= 0.0 or top * t <= metres:
		return NAN
	# The distance covered falls as tau grows: halve the bracket.
	var lo := 0.0001
	var hi := t * 20.0
	for i in 80:
		var mid := (lo + hi) * 0.5
		if top * (t - mid * (1.0 - exp(-t / mid))) > metres:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


static func _shipped_body() -> Dictionary:
	warm()
	return _rules.get("body", {})


static func _num(body_lines: Dictionary, key: String) -> float:
	var v = number(body_lines, key)
	return float(v) if v != null else NAN


# ------------------------------------------------------------- the check --

## Everything wrong with a rule set, as sentences that name the place. Pure:
## it reads `d` only.
static func problems_of(d: Dictionary) -> Array:
	var out: Array = []
	for file in FILES:
		if not (d.get(file, null) is Dictionary):
			out.append("%s: missing" % file)
	if not out.is_empty():
		return out
	var codes = (d["sources"] as Dictionary).get("codes", null)
	var gaps = (d["sources"] as Dictionary).get("gaps", null)
	if not (codes is Dictionary) or not (gaps is Dictionary):
		out.append("sources: needs codes and gaps")
		return out
	var banned := RegEx.new()
	banned.compile(BANNED)
	var ctx := {"codes": codes, "gaps": gaps, "jobs": d["jobs"], "banned": banned}
	for file in RULE_FILES:
		_walk(d[file], file, ctx, out)
	_check_phases(d["phases"], out)
	_check_jobs(d["jobs"], out)
	_check_slots(d["slots"], out)
	_check_adjust(d["adjust"], out)
	_check_dna(d["dna"], out)
	return out


static func _is_number(v) -> bool:
	return typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT


static func _is_line(node) -> bool:
	if not (node is Dictionary):
		return false
	for k in ["text", "src", "value", "range", "gap"]:
		if (node as Dictionary).has(k):
			return true
	return false


static func _walk(node, path: String, ctx: Dictionary, out: Array) -> void:
	if node is Dictionary:
		if _is_line(node):
			_check_line(node, path, ctx, out)
			return
		for k in node:
			var at := "%s/%s" % [path, str(k)]
			var v = node[k]
			if k == "ratings":
				_check_names(v, Attributes.KEYS, "rating", out)
			elif k == "rated_positions":
				_check_names(v, Rating.POSITIONS, "rated position", out)
			_walk(v, at, ctx, out)
	elif node is Array:
		for i in (node as Array).size():
			_walk(node[i], "%s/%d" % [path, i], ctx, out)
	elif node is String:
		if (ctx["banned"] as RegEx).search(node) != null:
			out.append("%s: banned word" % path)
	elif node == null:
		out.append("%s: a bare null outside a line (an unsourced value is {value: null, gap})" % path)
	else:
		out.append("%s: a bare number outside a line (a number needs its source beside it)" % path)


static func _check_names(v, known: Array, what: String, out: Array) -> void:
	var names: Array = (v as Dictionary).keys() if v is Dictionary else (v if v is Array else [])
	for n in names:
		if not known.has(str(n)):
			out.append("unknown %s %s" % [what, str(n)])


static func _check_line(line: Dictionary, path: String, ctx: Dictionary, out: Array) -> void:
	for k in line:
		if not LINE_KEYS.has(str(k)):
			out.append("%s: a line has no '%s'" % [path, str(k)])
		elif line[k] is String and (ctx["banned"] as RegEx).search(line[k]) != null:
			out.append("%s: banned word" % path)
	var sourced := false
	if line.has("src"):
		var src = line["src"]
		if not (src is Array):
			out.append("%s: src is a list of source codes" % path)
		else:
			sourced = not (src as Array).is_empty()
			for code in src:
				if not (ctx["codes"] as Dictionary).has(str(code)):
					out.append("%s: unknown source %s" % [path, str(code)])
	var has_gap := line.has("gap")
	if has_gap and not (ctx["gaps"] as Dictionary).has(str(line["gap"])):
		out.append("%s: unknown gap %s" % [path, str(line["gap"])])
	var value = line.get("value", null)
	if line.has("value"):
		if value == null:
			if not has_gap:
				out.append("%s: a null value must name its gap" % path)
		elif not _is_number(value):
			out.append("%s: value is not a number" % path)
		else:
			if has_gap:
				out.append("%s: a gap line holds no number" % path)
			if not sourced:
				out.append("%s: a number with no source" % path)
	if line.has("range"):
		var r = line["range"]
		if not (r is Array) or (r as Array).size() != 2 or not _is_number(r[0]) or not _is_number(r[1]):
			out.append("%s: a range is two numbers" % path)
		elif float(r[0]) > float(r[1]):
			out.append("%s: a range runs low to high" % path)
		elif _is_number(value) and (float(value) < float(r[0]) or float(value) > float(r[1])):
			out.append("%s: %s is outside its sourced range %s" % [path, str(value), str(r)])
		if not sourced:
			out.append("%s: a range with no source" % path)
	if not line.has("value") and not line.has("range") and not sourced and not has_gap:
		out.append("%s: a line with no source" % path)
	if line.has("side") and not SIDES.has(str(line["side"])):
		out.append("%s: unknown side %s" % [path, str(line["side"])])
	if line.has("job"):
		if not (ctx["jobs"] as Dictionary).has(str(line["job"])):
			out.append("%s: unknown job %s" % [path, str(line["job"])])
		elif line.has("until") and not _end_ids((ctx["jobs"] as Dictionary)[str(line["job"])]).has(str(line["until"])):
			out.append("%s: unknown end reason %s for job %s" % [path, str(line["until"]), str(line["job"])])
	elif line.has("until"):
		out.append("%s: an end reason needs its job" % path)


static func _end_ids(job_row) -> Array:
	var ids: Array = []
	if job_row is Dictionary and (job_row as Dictionary).get("ends", null) is Array:
		for e in job_row["ends"]:
			if e is Dictionary:
				ids.append(str(e.get("id", "")))
	return ids


static func _check_keys(have: Dictionary, want: Array, what: String, where: String, out: Array) -> void:
	for k in have:
		if not want.has(str(k)):
			out.append("%sunknown %s %s" % [where, what, str(k)])
	for k in want:
		if not have.has(k):
			out.append("%smissing %s %s" % [where, what, k])


static func _check_phases(phases: Dictionary, out: Array) -> void:
	_check_keys(phases, PHASES, "phase", "", out)
	for key in phases:
		var row = phases[key]
		if not (row is Dictionary) or str(row.get("name", "")) == "" or not (row.get("facts", null) is Array):
			out.append("phases/%s: needs a name and its facts" % str(key))


static func _check_jobs(jobs: Dictionary, out: Array) -> void:
	_check_keys(jobs, JOBS, "job", "", out)
	var in_all: Dictionary = {}
	var first := true
	for id in jobs:
		var row = jobs[id]
		if not (row is Dictionary):
			out.append("jobs/%s: not a job" % str(id))
			continue
		var starts = row.get("starts", null)
		if not (starts is Array) or (starts as Array).is_empty():
			out.append("job %s has nothing that starts it" % str(id))
		var ends = row.get("ends", null)
		if not (ends is Array) or (ends as Array).is_empty():
			out.append("job %s has no end reasons" % str(id))
			in_all = {}
			first = false
			continue
		var ids := {}
		for i in (ends as Array).size():
			var e = ends[i]
			var ok: bool = e is Dictionary and str(e.get("id", "")) != "" and str(e.get("text", "")) != "" \
					and e.get("src", null) is Array and not (e["src"] as Array).is_empty()
			if not ok:
				out.append("jobs/%s/ends/%d: an end reason needs an id, its text and a source" % [str(id), i])
			if e is Dictionary:
				ids[str(e.get("id", ""))] = true
		if first:
			in_all = ids
			first = false
		else:
			for k in in_all.keys():
				if not ids.has(k):
					in_all.erase(k)
	if jobs.size() > 1:
		for k in in_all:
			out.append("end reason %s is shared by every job: each job has its own" % str(k))


static func _check_slots(slots: Dictionary, out: Array) -> void:
	_check_keys(slots, SLOT_KEYS, "slot", "", out)
	for key in slots:
		var row = slots[key]
		var where := "slots/%s" % str(key)
		if not (row is Dictionary):
			out.append("%s: not a position" % where)
			continue
		var cards = row.get("cards", null)
		if not (cards is Array) or (cards as Array).is_empty():
			out.append("%s: names no role card" % where)
		else:
			for card in cards:
				if not CARDS.has(str(card)):
					out.append("%s: unknown role card %s" % [where, str(card)])
		var cells = row.get("phases", null)
		if not (cells is Dictionary):
			out.append("%s: has no phases" % where)
			continue
		_check_keys(cells, PHASES, "phase", where + ": ", out)
		for phase in cells:
			var cell = cells[phase]
			var at := "%s/phases/%s" % [where, str(phase)]
			if not (cell is Dictionary) or not (cell.get("duty", null) is Array):
				out.append("%s: needs its duty list" % at)
				continue
			var shape = cell.get("shape", null)
			if not (shape is Dictionary) or not (shape.get("src", null) is Array) or (shape["src"] as Array).is_empty():
				out.append("%s: needs the shape he holds, with its source" % at)
			if (cell["duty"] as Array).is_empty():
				var note = cell.get("unsourced", null)
				if not (note is Dictionary) or str(note.get("gap", "")) == "":
					out.append("%s: no duty and no unsourced note" % at)


static func _check_adjust(adjust: Dictionary, out: Array) -> void:
	var plans = adjust.get("plans", null)
	if not (plans is Dictionary):
		out.append("adjust: has no plans")
		return
	_check_keys(plans, PLAN_KEYS, "plan", "", out)
	for key in plans:
		var row = plans[key]
		var at := "adjust/plans/%s" % str(key)
		if not (row is Dictionary):
			out.append("%s: not a plan" % at)
			continue
		if row.has("phase") and not PHASES.has(str(row["phase"])):
			out.append("%s: unknown phase %s" % [at, str(row["phase"])])
		var effects: Array = []
		_lines(row.get("effects", {}), effects)
		if effects.is_empty():
			out.append("%s: lists no effects" % at)
		for line in effects:
			if (line as Dictionary).get("value", null) != null:
				out.append("%s: an effect size stays null until sourced or ruled" % at)
	var identity = adjust.get("identity", {})
	if identity is Dictionary and identity.get("rated_positions", null) is Dictionary:
		for position in identity["rated_positions"]:
			var row = identity["rated_positions"][position]
			if row is Dictionary and row.get("card", null) is String and not CARDS.has(row["card"]):
				out.append("adjust/identity/rated_positions/%s: unknown role card %s" % [str(position), row["card"]])


static func _check_dna(dna: Dictionary, out: Array) -> void:
	var ladder = dna.get("ladder", null)
	if not (ladder is Dictionary):
		out.append("dna: has no ladder")
	else:
		_check_keys(ladder, DNA_LADDER, "tier", "dna/ladder: ", out)
		for tier in ladder:
			var v = ladder[tier].get("value", null) if ladder[tier] is Dictionary else null
			if typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT:
				out.append("dna/ladder/%s: needs its number" % str(tier))
	var rows = dna.get("dna", null)
	if not (rows is Dictionary):
		out.append("dna: has no DNA")
		return
	_check_keys(rows, DNA_NAMES, "DNA", "dna: ", out)
	for name in rows:
		var row = rows[name]
		var acts = row.get("acts", null) if row is Dictionary else null
		if not (acts is Dictionary) or (acts as Dictionary).is_empty():
			out.append("dna/%s: lists no acts" % str(name))
			continue
		var all: Dictionary = (acts as Dictionary).duplicate()
		if (row as Dictionary).has("takes_off"):
			all["takes_off"] = row["takes_off"]
		for id in all:
			var act = all[id]
			var at := "dna/%s/%s" % [str(name), str(id)]
			if not (act is Dictionary) or not _is_line(act.get("when", null)):
				out.append("%s: needs its moment (when)" % at)
			elif not (act.get("ratings", null) is Array) or (act["ratings"] as Array).is_empty():
				out.append("%s: names no rating" % at)


static func _lines(node, out: Array) -> void:
	if _is_line(node):
		out.append(node)
	elif node is Dictionary:
		for k in node:
			_lines(node[k], out)
	elif node is Array:
		for v in node:
			_lines(v, out)
