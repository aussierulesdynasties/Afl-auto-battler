extends RefCounted
## The brain's football, written down (footballing-brain N1, TODO row 230):
## what each player does by the position he is picked in and the phase of
## play, as data with a source on every line (data/brain/), and the loader
## that refuses anything unsourced (scripts/sim/brain/BrainRules.gd).
## Nothing moves yet. Run through tests/run_brain_rules_tests.gd.
## Seeded by design: reads data files only; no match, season or draft is played.

var failures: Array[String] = []
var checks := 0

const RULES_PATH := "res://scripts/sim/brain/BrainRules.gd"
const FIXTURE := "res://tests/fixtures/brain_rules_broken.json"
const PHASES := ["P1", "P2", "P3", "P4", "P5", "P6", "P7", "P8", "P9", "P10", "P11", "P12"]
## The plan's job list (implementation-plan.md, N1, data/brain/jobs.json).
const JOBS := ["contest", "ruck", "lead", "press", "support", "chase", "man", "spoil", "crumb",
		"intercept", "tag", "wing_join", "wing_hold"]
## Position to role card (implementation-plan.md, N1, data/brain/slots.json). The centre half-forward
## reads the key forward's card (DIR-2026-12-11-HHF).
const CARDS := {"FB": "A5", "CB": "A5", "BPL": "A7", "BPR": "A7", "HBFL": "A7", "HBFR": "A7",
		"FF": "A1", "HFF": "A1", "HFFL": "A4", "HFFR": "A4", "FPL": "A2", "FPR": "A2",
		"C": "A9", "IL": "A9", "IR": "A9", "WL": "A10", "WR": "A10", "RUCK": "A11"}
const RULE_FILES := ["body", "phases", "slots", "jobs", "on_ball", "adjust", "dna"]

var _fixture := {}


func run() -> void:
	failures.clear()
	checks = 0
	_t("_test_valid_set_has_no_problems")
	_t("_test_line_with_no_source_is_refused_by_name")
	_t("_test_unknown_slot_is_refused")
	_t("_test_unknown_phase_job_and_end_reason_are_refused")
	_t("_test_number_outside_its_range_is_refused")
	_t("_test_unsourced_value_is_never_a_number")
	_t("_test_loader_hands_out_copies")
	_t("_test_shipped_rules_load_clean")
	_t("_test_body_numbers")
	_t("_test_every_job_has_its_own_end_reasons")
	_t("_test_gaps_stay_unsourced")
	_t("_test_wings_split_at_a_stoppage")
	_t("_test_dna_file_is_checked")
	_t("_test_dna_tier_boost")
	print(Ran.line("Brain rules", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## The loader, or null with a failed check: a missing class fails as a check,
## not as a script error.
func _loader():
	if not ResourceLoader.exists(RULES_PATH):
		_check(false, "N1 loader missing: %s does not exist yet" % RULES_PATH)
		return null
	var s = load(RULES_PATH)
	if s == null or not s.can_instantiate():
		_check(false, "N1 loader %s failed to compile" % RULES_PATH)
		return null
	return s


## The small valid rule set of the fixture, a fresh copy each call.
func _valid() -> Dictionary:
	if _fixture.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
		if parsed is Dictionary:
			_fixture = parsed
	var v = _fixture.get("valid", {})
	return (v as Dictionary).duplicate(true) if v is Dictionary else {}


## The valid set with one of the fixture's named faults applied. A fault is
## {"at": [path], "set": value} or {"at": [path], "erase": true}.
func _broken(fault: String) -> Dictionary:
	var d := _valid()
	var spec = (_fixture.get("breaks", {}) as Dictionary).get(fault, null)
	if not (spec is Dictionary):
		_check(false, "fixture has no fault named %s" % fault)
		return d
	var at: Array = spec["at"]
	var node = d
	for i in at.size() - 1:
		node = node[int(at[i])] if node is Array else node[str(at[i])]
	var last = at[at.size() - 1]
	if spec.get("erase", false):
		if node is Array:
			(node as Array).remove_at(int(last))
		else:
			(node as Dictionary).erase(str(last))
	elif node is Array:
		node[int(last)] = spec["set"]
	else:
		node[str(last)] = spec["set"]
	return d


## What the fixture says the loader's complaint must name for this fault.
func _expect(fault: String) -> String:
	var spec = (_fixture.get("breaks", {}) as Dictionary).get(fault, {})
	return str((spec as Dictionary).get("expect", ""))


## True when some problem names `needle`.
func _names(problems: Array, needle: String) -> bool:
	for p in problems:
		if str(p).contains(needle):
			return true
	return false


## One check per named fault: it is refused, and the refusal names it.
func _refused(rules, fault: String) -> void:
	var problems: Array = rules.problems_of(_broken(fault))
	_check(not problems.is_empty() and _names(problems, _expect(fault)),
			"%s must be refused, naming '%s': got %s" % [fault, _expect(fault), str(problems)])


## Every line under `node`: a dictionary carrying a source, a value, a range
## or a gap.
func _lines(node, out: Array = []) -> Array:
	if node is Dictionary:
		var d: Dictionary = node
		if d.has("src") or d.has("value") or d.has("gap") or d.has("range"):
			out.append(d)
			return out
		for k in d:
			_lines(d[k], out)
	elif node is Array:
		for v in node:
			_lines(v, out)
	return out


func _is_number(v) -> bool:
	return typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT


func _near(a, b: float, eps: float) -> bool:
	return _is_number(a) and absf(float(a) - b) <= eps


# ------------------------------------------------------------------ tests --

## 1. A valid set has no problems.
func _test_valid_set_has_no_problems() -> void:
	var rules = _loader()
	if rules == null:
		return
	var d := _valid()
	_check(d.has("sources") and d.has("slots"), "the fixture holds a valid rule set")
	var problems: Array = rules.problems_of(d)
	_check(problems.is_empty(), "a valid set has no problems: %s" % str(problems))
	_check(not rules.problems_of({}).is_empty(), "an empty set is refused")


## 2. A line with no source is refused, by name.
func _test_line_with_no_source_is_refused_by_name() -> void:
	var rules = _loader()
	if rules == null:
		return
	for fault in ["number_no_source", "number_empty_source", "text_no_source", "unknown_source",
			"range_no_source", "bare_number", "bare_null", "banned_word"]:
		_refused(rules, fault)


## 3. An unknown slot is refused.
func _test_unknown_slot_is_refused() -> void:
	var rules = _loader()
	if rules == null:
		return
	for fault in ["unknown_slot", "missing_slot"]:
		_refused(rules, fault)


## 4. An unknown phase, job or end reason, and a job with no end reasons, are
## refused.
func _test_unknown_phase_job_and_end_reason_are_refused() -> void:
	var rules = _loader()
	if rules == null:
		return
	for fault in ["unknown_phase", "missing_phase", "unknown_phase_in_slot", "missing_phase_in_slot",
			"unknown_job", "unknown_end_reason", "job_no_end_reasons",
			"job_ends_missing", "end_reason_no_source", "end_reason_no_id", "unknown_plan",
			"unknown_rating", "unknown_rated_position"]:
		_refused(rules, fault)


## 5. A number outside its sourced range is refused. The edges are inside; a
## backwards range and a value that is not a number are refused.
func _test_number_outside_its_range_is_refused() -> void:
	var rules = _loader()
	if rules == null:
		return
	for fault in ["below_range", "above_range", "backwards_range", "range_not_two_numbers",
			"value_not_a_number"]:
		_refused(rules, fault)
	for edge in ["at_low_edge", "at_high_edge"]:
		var problems: Array = rules.problems_of(_broken(edge))
		_check(problems.is_empty(), "%s is inside the range: %s" % [edge, str(problems)])


## 6. An unsourced value is never given a number.
func _test_unsourced_value_is_never_a_number() -> void:
	var rules = _loader()
	if rules == null:
		return
	var d := _valid()
	_check(_near(rules.number(d["body"], "think_s"), 0.25, 0.0001), "a sourced value is read: think_s")
	_check(rules.number(d["body"], "radius_m") == null, "an unsourced value reads null, never a default")
	_check(rules.number(d["body"], "no_such_line") == null, "a line that does not exist reads null")
	_check(rules.number(d["body"], "ruck_reach_m") == null,
			"a sourced range with no value still reads null: the choice inside it is unsourced")
	var stripped := _broken("number_no_source")
	_check(rules.number(stripped["body"], "think_s") == null,
			"a number whose source was removed reads null")
	_refused(rules, "gap_with_a_number")
	_refused(rules, "null_without_gap")
	_refused(rules, "unknown_gap")


## 7. The loader hands out copies, never shared state.
func _test_loader_hands_out_copies() -> void:
	var rules = _loader()
	if rules == null:
		return
	rules.warm()
	var a: Dictionary = rules.data()
	_check(a.has("slots") and a.has("jobs"), "data() holds the shipped rules")
	(a["slots"] as Dictionary).erase("FF")
	a["body"]["think_s"]["value"] = 99.0
	var b: Dictionary = rules.data()
	_check((b["slots"] as Dictionary).has("FF"), "data(): a caller's erase does not reach the next caller")
	_check(_near(b["body"]["think_s"]["value"], 0.25, 0.0001), "data(): a caller's edit does not reach the next caller")
	var r1: Dictionary = rules.rules_for("RUCK", "P1")
	_check(not (r1.get("duty", []) as Array).is_empty(), "rules_for(RUCK, P1) has duty lines")
	_check(not (r1.get("facts", []) as Array).is_empty() and not (r1.get("cards", []) as Array).is_empty(),
			"rules_for(RUCK, P1) has the phase's facts and his role cards")
	(r1["duty"] as Array).clear()
	r1["shape"]["src"] = []
	(r1["facts"] as Array).clear()
	(r1["cards"] as Array).clear()
	var r2: Dictionary = rules.rules_for("RUCK", "P1")
	_check(not (r2["duty"] as Array).is_empty() and not (r2["shape"]["src"] as Array).is_empty(),
			"rules_for(): a copy each call")
	_check(not (r2["facts"] as Array).is_empty(), "rules_for(): the phase's facts are a copy each call")
	_check(not (r2["cards"] as Array).is_empty(), "rules_for(): his role cards are a copy each call")
	var body1: Dictionary = rules.body("reaction_s")
	body1["value"] = 0.0
	_check(_near((rules.body("reaction_s") as Dictionary)["value"], 0.7, 0.0001), "body(): a copy each call")
	var job1: Dictionary = rules.job("ruck")
	(job1["ends"] as Array).clear()
	_check(not ((rules.job("ruck") as Dictionary)["ends"] as Array).is_empty(), "job(): a copy each call")
	var shipped: Dictionary = rules.load_shipped()
	(shipped["rules"] as Dictionary).clear()
	_check(not (rules.data() as Dictionary).is_empty(), "load_shipped(): its rules are not the cache")
	_check((rules.rules_for("NOPE", "P1") as Dictionary).is_empty()
			and (rules.rules_for("FF", "P99") as Dictionary).is_empty()
			and (rules.job("nope") as Dictionary).is_empty() and (rules.body("nope") as Dictionary).is_empty(),
			"an unknown position, phase, job or body key gives nothing, never a default")


## 8. The shipped rules load clean, every slot in every phase.
func _test_shipped_rules_load_clean() -> void:
	var rules = _loader()
	if rules == null:
		return
	var shipped: Dictionary = rules.load_shipped()
	var errors: Array = shipped.get("errors", ["no errors key"])
	_check(errors.is_empty(), "the shipped rules load clean: %s" % str(errors.slice(0, 8)))
	var d: Dictionary = shipped.get("rules", {})
	# The 18 positions are FormationView's own: no new position list.
	var formation = load("res://scripts/ui/FormationView.gd")
	var slot_keys: Array = []
	for slot in formation.SLOTS:
		slot_keys.append(str(slot["key"]))
	_check(slot_keys.size() == 18, "FormationView has 18 positions (found %d)" % slot_keys.size())
	var have: Array = (d.get("slots", {}) as Dictionary).keys()
	have.sort()
	var want := slot_keys.duplicate()
	want.sort()
	_check(have == want, "slots.json keys are the 18 FormationView.SLOTS keys: %s" % str(have))
	var loader_slots: Array = (rules.SLOT_KEYS as Array).duplicate()
	loader_slots.sort()
	_check(loader_slots == want, "the loader's positions are FormationView's")
	var phase_keys: Array = (d.get("phases", {}) as Dictionary).keys()
	_check(phase_keys.size() == PHASES.size(), "phases.json has P1 to P12 (found %d)" % phase_keys.size())
	for slot in slot_keys:
		for phase in PHASES:
			var r: Dictionary = rules.rules_for(slot, phase)
			var shape = r.get("shape", {})
			var ok: bool = r.get("duty", null) is Array and shape is Dictionary \
					and (shape as Dictionary).get("src", []) is Array \
					and not ((shape as Dictionary).get("src", []) as Array).is_empty() \
					and r.get("facts", null) is Array
			# No duty in the research: the cell says so, it never guesses one.
			if ok and (r["duty"] as Array).is_empty():
				ok = str((r.get("unsourced", {}) as Dictionary).get("gap", "")) != ""
			_check(ok, "%s in %s has its duty (or the shape and an unsourced note)" % [slot, phase])
		var cards: Array = (d["slots"][slot] as Dictionary).get("cards", [])
		_check(cards.has(CARDS[slot]), "%s reads role card %s (has %s)" % [slot, CARDS[slot], str(cards)])
	# Every rating, rated position and plan named exists in the game.
	var attributes = load("res://scripts/sim/Attributes.gd")
	var rating = load("res://scripts/sim/Rating.gd")
	var match_sim = load("res://scripts/sim/MatchSim.gd")
	var named := {"ratings": [], "rated_positions": []}
	_named(d, named)
	_check(not (named["ratings"] as Array).is_empty(), "the rules name ratings")
	for k in named["ratings"]:
		_check((attributes.KEYS as Array).has(k), "rating '%s' is in Attributes.KEYS" % k)
	_check(not (named["rated_positions"] as Array).is_empty(), "the rules name rated positions")
	for k in named["rated_positions"]:
		_check((rating.POSITIONS as Array).has(k), "rated position '%s' is in Rating.POSITIONS" % k)
	var plans: Array = (d["adjust"]["plans"] as Dictionary).keys()
	plans.sort()
	var real_plans: Array = (match_sim.PLANS as Dictionary).keys()
	if not real_plans.has("balanced"):
		real_plans.append("balanced")
	real_plans.sort()
	_check(plans == real_plans, "adjust.json plans are MatchSim.PLANS plus balanced: %s" % str(plans))
	var loader_plans: Array = (rules.PLAN_KEYS as Array).duplicate()
	loader_plans.sort()
	_check(loader_plans == real_plans, "the loader's plans are MatchSim.PLANS plus balanced")
	# No number without a source, and no banned word.
	var count := 0
	var unsourced := 0
	for file in RULE_FILES:
		for line in _lines(d[file]):
			count += 1
			var has_number: bool = _is_number(line.get("value", null)) or line.has("range")
			if has_number and (line.get("src", []) as Array).is_empty():
				unsourced += 1
	_check(count > 200, "the shipped rules hold their lines (found %d)" % count)
	_check(unsourced == 0, "no number without a source (%d found)" % unsourced)
	var banned := RegEx.new()
	banned.compile("(?i)\\bspots?\\b")
	var hits := 0
	for file in RULE_FILES:
		if banned.search(JSON.stringify(d[file])) != null:
			hits += 1
	_check(hits == 0, "the banned word is in no rule file (%d files)" % hits)


## Every rating, rated position and trait the rules name, gathered by key.
func _named(node, into: Dictionary) -> void:
	if node is Dictionary:
		for k in node:
			var v = node[k]
			if into.has(k):
				var names: Array = v.keys() if v is Dictionary else (v if v is Array else [])
				for n in names:
					if not (into[k] as Array).has(str(n)):
						(into[k] as Array).append(str(n))
			_named(v, into)
	elif node is Array:
		for v in node:
			_named(v, into)


## 9. Body numbers: top speed from the Speed rating's own scale, the sprint
## curve with the timing-gate fix, the think, the reaction and the turn.
func _test_body_numbers() -> void:
	var rules = _loader()
	if rules == null:
		return
	_check(_near(rules.top_speed(70), 9.03, 0.005), "top speed at Speed 70 is 9.03 m/s: %s" % str(rules.top_speed(70)))
	_check(_near(rules.top_speed(50), 8.33, 0.005), "top speed at Speed 50 is 8.33 m/s: %s" % str(rules.top_speed(50)))
	_check(_near(rules.top_speed(98), 10.0, 0.005), "top speed at Speed 98 is 10.0 m/s: %s" % str(rules.top_speed(98)))
	_check(_near(rules.sprint_tau(70), 1.09, 0.005), "tau at Speed 70 is 1.09 s: %s" % str(rules.sprint_tau(70)))
	_check(_near(rules.sprint_speed(70, 1.0), 5.42, 0.01),
			"Speed 70 runs 5.42 m/s after 1 s: %s" % str(rules.sprint_speed(70, 1.0)))
	_check(_near(rules.sprint_speed(70, 3.3), 0.95 * 9.03, 0.05), "Speed 70 is at 95% of top speed after 3.3 s")
	# The curve covers 20 m in the rating's combine time plus the 0.3 s gate fix.
	var tau: float = rules.sprint_tau(70)
	var top: float = rules.top_speed(70)
	var t20 := 2.80 + (90.0 - 70.0) / 133.3 + 0.3
	_check(absf(top * (t20 - tau * (1.0 - exp(-t20 / tau))) - 20.0) < 0.01, "Speed 70 covers 20 m in %.3f s" % t20)
	_check(rules.sprint_speed(98, 60.0) <= rules.top_speed(98), "no one runs past his own top speed")
	_check(rules.sprint_tau(50) > 0.0 and rules.sprint_tau(98) > 0.0, "tau is found across the scale")
	var think: Dictionary = rules.body("think_s")
	_check(_near(think.get("value"), 0.25, 0.0001) and (think.get("src", []) as Array).has("M-FM"),
			"he thinks every 0.25 s [M-FM]")
	var reaction: Dictionary = rules.body("reaction_s")
	_check(_near(reaction.get("value"), 0.7, 0.0001) and (reaction.get("src", []) as Array).has("M-PC"),
			"reaction 0.7 s [M-PC]")
	var width: Dictionary = rules.body("radius_m")
	_check(_near(width.get("value"), 0.22, 0.0001) and (width.get("src", []) as Array).has("DIR-2026-12-13-SOLID"),
			"half a body is 0.22 m across [DIR-2026-12-13-SOLID]")
	for key in ["avoidance_m", "acceleration_limit"]:
		var line: Dictionary = rules.body(key)
		_check(line.has("value") and line["value"] == null and str(line.get("gap", "")) != "",
				"%s is null with its gap named" % key)
	var brake: Dictionary = rules.body("braking_limit")
	_check(_near(brake.get("value"), 6.0, 0.0001) and (brake.get("src", []) as Array).has("HARP22")
			and (brake.get("src", []) as Array).has("DIR-2026-12-22-TURN"),
			"to turn sharper than he can bend he brakes at up to 6.0 m/s2 [HARP22, DIR-2026-12-22-TURN]")
	var bend: Dictionary = rules.body("bend_push_mps2")
	_check(_near(bend.get("value"), 6.0, 0.0001) and (bend.get("src", []) as Array).has("LOTU20")
			and (bend.get("src", []) as Array).has("SOLL26") and (bend.get("src", []) as Array).has("DIR-2026-12-22-TURN"),
			"his path bends with at most 6.0 m/s2 of sideways push [LOTU20, SOLL26, DIR-2026-12-22-TURN]")
	# The running bounce, and how far he can run without one (Law 18.13(c)).
	for pin in [["bounce_every_m", 15.0, ["LAWS26", "DIR-2026-12-22-REAL-RULES"], "he bounces it at least every 15 m"],
			["bounce_top_share", 0.94, ["STAM23", "DIR-2026-12-22-REAL-RULES"], "he runs at up to 0.94 of his top speed with it out of his hands"],
			["bounce_tilt_deg", 30.0, ["BOUNCEWIKI"], "he pushes it down tilted 30 degrees"]]:
		var line: Dictionary = rules.body(pin[0])
		_check(_near(line.get("value"), pin[1], 0.0001) and (pin[2] as Array).all(func(c): return (line.get("src", []) as Array).has(c)),
				"%s %s" % [pin[3], str(pin[2])])
	var ahead: Dictionary = rules.body("run_bounce")
	_check(ahead.get("range") == [1.5, 2.0] and (ahead.get("src", []) as Array).has("BOUNCEWIKI"),
			"he bounces it 1.5 to 2 m in front of him, a check and not a setting [BOUNCEWIKI]")
	var held: Dictionary = rules.body("holding_the_ball")
	_check((held.get("src", []) as Array).has("LAWS26") and (held.get("src", []) as Array).has("DIR-2026-12-22-REAL-RULES")
			and str(held.get("gap", "")) == "", "holding the ball is the Law's [LAWS26, DIR-2026-12-22-REAL-RULES]")


## 10. Every job has its own sourced end reasons, and there is no list shared
## by all jobs.
func _test_every_job_has_its_own_end_reasons() -> void:
	var rules = _loader()
	if rules == null:
		return
	var jobs: Dictionary = (rules.data() as Dictionary).get("jobs", {})
	var keys: Array = jobs.keys()
	keys.sort()
	var want: Array = JOBS.duplicate()
	want.sort()
	# The file's top level is the jobs and nothing else: no place for a shared list.
	_check(keys == want, "jobs.json holds exactly the plan's jobs: %s" % str(keys))
	var in_all: Dictionary = {}
	var first := true
	for id in JOBS:
		var job: Dictionary = rules.job(id)
		var ends: Array = job.get("ends", [])
		var ok := not ends.is_empty() and not (job.get("starts", []) as Array).is_empty()
		var ids := {}
		for e in ends:
			if str(e.get("id", "")) == "" or (e.get("src", []) as Array).is_empty() or str(e.get("text", "")) == "":
				ok = false
			ids[str(e.get("id", ""))] = true
		_check(ok, "job %s has what starts it and its own sourced reasons to end" % id)
		if first:
			in_all = ids
			first = false
		else:
			for k in in_all.keys():
				if not ids.has(k):
					in_all.erase(k)
	_check(in_all.is_empty(), "no end reason is shared by every job: %s" % str(in_all.keys()))
	# The loader refuses a rule set where one end reason sits in every job.
	var shared := _valid()
	var fixture_jobs: Dictionary = shared.get("jobs", {})
	_check(fixture_jobs.size() > 1, "the fixture holds more than one job (found %d)" % fixture_jobs.size())
	for id in fixture_jobs:
		var ends: Array = fixture_jobs[id]["ends"]
		ends.append({"id": "any_whistle", "text": "Test value: one reason given to every job.",
				"src": (ends[0]["src"] as Array).duplicate()})
	var shared_problems: Array = rules.problems_of(shared)
	_check(_names(shared_problems, "end reason any_whistle is shared by every job"),
			"an end reason in every job is refused: %s" % str(shared_problems))
	var ruck_ends: Array = []
	for e in (rules.job("ruck") as Dictionary).get("ends", []):
		ruck_ends.append(str(e.get("id", "")))
	_check(ruck_ends.has("ball_past_reach"), "the ruck's job ends once the ball has gone past his reach")
	var holds: Array = (rules.job("intercept") as Dictionary).get("keeps_through", [])
	var intercept_ends: Array = []
	for e in (rules.job("intercept") as Dictionary).get("ends", []):
		intercept_ends.append(str(e.get("id", "")))
	_check(not holds.is_empty() and (holds[0].get("src", []) as Array).has("ABC15")
			and not intercept_ends.has("they_play_short"),
			"the interceptor holds the hole when they play short: it does not end his job [ABC15]")
	var keeps: Array = (rules.job("man") as Dictionary).get("keeps_through", [])
	_check(not keeps.is_empty() and not (keeps[0].get("src", []) as Array).is_empty(),
			"a back minding his man keeps that job through a handball at the other end")


## 11. Gaps stay unsourced: null, and named.
func _test_gaps_stay_unsourced() -> void:
	var rules = _loader()
	if rules == null:
		return
	var d: Dictionary = rules.data()
	var gaps: Dictionary = d["sources"].get("gaps", {})
	for i in range(1, 12):
		_check(gaps.has("F%d" % i), "research gap F%d is in the register" % i)
	var odds: Dictionary = d["on_ball"].get("odds", {})
	for option in ["kick", "handball", "run", "bomb"]:
		var line: Dictionary = odds.get(option, {})
		_check(line.has("value") and line["value"] == null and str(line.get("gap", "")) == "F8",
				"the odds of a %s are null under gap F8" % option)
	for option in ["kick", "handball", "run", "bomb"]:
		_check((odds as Dictionary).has(option) and rules.number(odds, option) == null,
				"number() gives no odds of a %s" % option)
	_refused(rules, "plan_effect_sized")
	var gap_lines := 0
	var filled := 0
	for file in RULE_FILES:
		for line in _lines(d[file]):
			if line.has("gap"):
				gap_lines += 1
				if line.get("value", null) != null or not gaps.has(str(line["gap"])):
					filled += 1
	_check(gap_lines >= 20, "the gaps are written down (found %d)" % gap_lines)
	_check(filled == 0, "every gap is null and named in the register (%d are not)" % filled)
	for plan in (d["adjust"]["plans"] as Dictionary):
		var effects: Array = _lines(d["adjust"]["plans"][plan].get("effects", {}))
		var sized := 0
		for line in effects:
			if line.get("value", null) != null:
				sized += 1
		_check(sized == 0 and not effects.is_empty(),
				"plan %s: every effect size is null until sourced or ruled" % plan)


## 12. Wings split at a stoppage: the near side joins, the far side holds
## width [WINGART; the director's wings ruling].
func _test_wings_split_at_a_stoppage() -> void:
	var rules = _loader()
	if rules == null:
		return
	var by_wing := {}
	for wing in ["WL", "WR"]:
		var r: Dictionary = rules.rules_for(wing, "P2")
		var found := {}
		for line in r.get("duty", []):
			var job := str(line.get("job", ""))
			if job == "wing_join" or job == "wing_hold":
				var src: Array = line.get("src", [])
				var ruled := false
				for code in src:
					if str(code).begins_with("DIR-"):
						ruled = true
				if src.has("WINGART") and ruled:
					found[job] = str(line.get("side", ""))
		_check(found.get("wing_join", "") == "near", "%s joins the stoppage from the near side" % wing)
		_check(found.get("wing_hold", "") == "far", "%s holds width on the far side" % wing)
		by_wing[wing] = JSON.stringify(r.get("duty", []))
	_check(by_wing["WL"] == by_wing["WR"], "either wing can be the near one: the same rules for both")
	for id in ["wing_join", "wing_hold"]:
		var cites := false
		for line in (rules.job(id) as Dictionary).get("starts", []):
			if (line.get("src", []) as Array).has("WINGART"):
				cites = true
		_check(cites, "job %s starts on [WINGART]" % id)
	# A centre ball-up has no near side until the tap: then the wing on the
	# tap's side joins and the other holds [WINGART; FR-12]. How far he goes
	# in before the gather is measured in the grand final [GF26].
	for wing in ["WL", "WR"]:
		var centre: Dictionary = rules.rules_for(wing, "P1")
		var sides := {}
		var how_far := false
		for line in centre.get("duty", []):
			var job := str(line.get("job", ""))
			var src: Array = line.get("src", [])
			if (job == "wing_join" or job == "wing_hold") and src.has("WINGART") and src.has("REPO-FR12"):
				sides[job] = str(line.get("side", ""))
			if line.has("range") and src.has("GF26"):
				how_far = true
		_check(sides.get("wing_join", "") == "near", "%s joins a centre ball-up after the tap on its side" % wing)
		_check(sides.get("wing_hold", "") == "far", "%s holds width at a centre ball-up when the tap goes away" % wing)
		_check(how_far, "%s: how far he goes in at a centre ball-up is measured [GF26]" % wing)


## 13. dna.json is checked like every rule file: his 19 DNA, the six ladder
## steps, and each act a moment and the ratings it boosts.
func _test_dna_file_is_checked() -> void:
	var rules = _loader()
	if rules == null:
		return
	for fault in ["unknown_dna", "missing_dna", "dna_unknown_tier", "dna_act_no_rating", "dna_unknown_rating",
			"dna_ladder_no_number"]:
		_refused(rules, fault)
	_check((rules.DNA_NAMES as Array).size() == 19 and (rules.DNA_TIERS as Array).size() == 5,
			"the loader knows his 19 DNA and five tiers")
	for name in rules.DNA_NAMES:
		var acts: Array = rules.dna_acts(name)
		_check(not acts.is_empty(), "%s has its acts in dna.json" % name)
		for act_id in acts:
			_check(not (rules.dna_act_ratings(act_id) as Array).is_empty(), "%s names its ratings" % act_id)


## 14. What a tier is worth (director, 17-18 Dec 2026): his ladder on the
## ratings each act uses, in that act only; the bigger one only; past 99; a
## locked DNA and a man with none get nothing.
func _test_dna_tier_boost() -> void:
	var rules = _loader()
	if rules == null:
		return
	var want := {"Bronze": 2.0, "Silver": 4.0, "Gold": 6.0, "Hall of Fame": 8.0, "Legend": 10.0}
	for tier in want:
		_check(_near(rules.dna_tier_boost({"dna": "Engine", "tier": tier, "locked": false}), want[tier], 0.0),
				"a %s boost is +%d" % [tier, int(want[tier])])
	_check(_near(rules.dna_tier_boost({"dna": "Engine", "tier": "Bronze", "locked": true}), 0.0, 0.0),
			"a locked (dormant) Bronze boosts nothing")
	_check(rules.dna_tier_boost({"dna": "Engine", "tier": "Platinum"}) == null, "an unknown tier has no number")
	# Luke Ryan, Legend Distributor (docs/DNA.md): on the ambitious kick 76 kicks like 86 and 25 sees like 35;
	# anywhere else he is a 76.
	var ryan := {"attr": {"kicking": 76, "vision": 25, "speed": 70},
			"dna": [{"dna": "Distributor", "tier": "Legend", "locked": false}]}
	var kick := ["Distributor/ambitious_kick"]
	_check(_near(rules.boosted_rating(ryan, "kicking", kick), 86.0, 0.0)
			and _near(rules.boosted_rating(ryan, "vision", kick), 35.0, 0.0)
			and _near(rules.boosted_rating(ryan, "speed", kick), 70.0, 0.0),
			"Luke Ryan's ambitious kick: Kicking 86, Vision 35, Speed his own 70")
	_check(_near(rules.boosted_rating(ryan, "kicking", ["Dasher/out_of_defence"]), 76.0, 0.0)
			and _near(rules.boosted_rating(ryan, "kicking", []), 76.0, 0.0),
			"Luke Ryan anywhere else kicks at his own 76")
	var locked := {"attr": {"kicking": 76}, "dna": [{"dna": "Distributor", "tier": "Bronze", "locked": true}]}
	_check(_near(rules.boosted_rating(locked, "kicking", kick), 76.0, 0.0), "a locked Distributor kicks at his own 76")
	# Past 99: Jacob Weitering, Legend Brick Wall, One-on-one 91 counts 101.
	var weitering := {"attr": {"one_on_one": 91, "strength": 59, "contested_marking": 65},
			"dna": [{"dna": "Brick Wall", "tier": "Legend", "locked": false}]}
	var wall := ["Brick Wall/one_on_one"]
	_check(_near(rules.boosted_rating(weitering, "one_on_one", wall), 101.0, 0.0)
			and _near(rules.boosted_rating(weitering, "strength", wall), 69.0, 0.0)
			and _near(rules.boosted_rating(weitering, "contested_marking", wall), 75.0, 0.0),
			"Weitering's one-on-one: 101, 69, 75 (past 99)")
	# The bigger one only: a Gold Mobile Ruck and Legend Contested Bull going for the same ball, +10 not +16.
	var both := {"attr": {"contested_ball": 70}, "dna": [{"dna": "Mobile Ruck", "tier": "Gold", "locked": false},
			{"dna": "Contested Bull", "tier": "Legend", "locked": false}]}
	_check(_near(rules.dna_boost(both, "contested_ball", ["Mobile Ruck/hunt", "Contested Bull/in_tight"]), 10.0, 0.0),
			"two DNA on one act: the bigger boost only")
	# Sam Walsh, Legend Two Way Runner: each act its own rating.
	var walsh := {"attr": {"pressure": 77, "strength": 61, "work_rate": 42},
			"dna": [{"dna": "Two Way Runner", "tier": "Legend", "locked": false}]}
	_check(_near(rules.boosted_rating(walsh, "pressure", ["Two Way Runner/support_pressure"]), 87.0, 0.0)
			and _near(rules.boosted_rating(walsh, "strength", ["Two Way Runner/support_pressure"]), 61.0, 0.0)
			and _near(rules.boosted_rating(walsh, "strength", ["Two Way Runner/stoppage_block"]), 71.0, 0.0)
			and _near(rules.boosted_rating(walsh, "work_rate", ["Two Way Runner/run_back"]), 52.0, 0.0),
			"Sam Walsh: Pressure 87 in support, Strength 71 on the block, Work Rate 52 on the run back")
	# The Tagger: Jarrod Berry (Silver) on Bontempelli takes 4 off his skills, none off his body; his own
	# Pressure counts 56. A locked Tagger takes nothing.
	var berry := {"attr": {"pressure": 52}, "dna": [{"dna": "Tagger", "tier": "Silver", "locked": false}]}
	_check(_near(rules.tag_takes_off(berry, "kicking"), 4.0, 0.0) and _near(rules.tag_takes_off(berry, "contested_marking"), 4.0, 0.0)
			and _near(rules.tag_takes_off(berry, "speed"), 0.0, 0.0) and _near(rules.tag_takes_off(berry, "pressure"), 0.0, 0.0),
			"Berry takes 4 off Bontempelli's skills and nothing off his Speed or Pressure")
	_check(_near(rules.boosted_rating(berry, "pressure", ["Tagger/on_his_man"]), 56.0, 0.0), "Berry on his man: Pressure 56")
	var cable := {"dna": [{"dna": "Tagger", "tier": "Bronze", "locked": true}]}
	_check(_near(rules.tag_takes_off(cable, "kicking"), 0.0, 0.0), "a locked Tagger takes nothing off")
	# His profile: every rating any of his DNA lifts, the biggest boost each.
	var shown: Dictionary = rules.dna_rating_boosts(ryan)
	_check(shown.keys().size() == 2 and _near(shown["kicking"]["boost"], 10.0, 0.0)
			and _near(shown["vision"]["boost"], 10.0, 0.0), "Luke Ryan's profile: +10 on Kicking and Vision: %s" % str(shown))
	_check(_near(rules.dna_rating_boosts(both)["contested_ball"]["boost"], 10.0, 0.0)
			and str(rules.dna_rating_boosts(both)["contested_ball"]["dna"]["dna"]) == "Contested Bull",
			"two DNA on one rating: the profile shows the bigger, and whose it is")
	_check(rules.dna_rating_boosts(locked).is_empty() and rules.dna_rating_boosts(berry).keys() == ["pressure"],
			"a locked DNA shows no boost; a Tagger's shows only his own Pressure")
	# A man with no DNA: no boost, no crash.
	_check(_near(rules.dna_boost({}, "kicking", kick), 0.0, 0.0) and _near(rules.tag_takes_off({}, "kicking"), 0.0, 0.0),
			"no DNA, no boost")
