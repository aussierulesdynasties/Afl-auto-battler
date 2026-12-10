extends RefCounted
## The players' brain at a centre ball-up (footballing-brain N3, TODO row 232),
## build steps 2-5: the ground at its real size, the one ball, a man's body
## moving at no more than his own rated top speed, and the legal setup before
## the throw. Tests (a) and (c)-(h) wait for the steps that build them. Where
## a line is missing (the shape of a ground with no line, the full forward's place)
## the classes refuse by name, and these tests check the refusal.
## Run through tests/run_brain_centre_tests.gd.
## Seeded by design: every setup draws from a RandomNumberGenerator seeded per
## test (40000-40199); no match, season or draft is played.

var failures: Array[String] = []
var checks := 0

const DIR := "res://scripts/sim/brain/"
const CLASSES := ["BrainData", "BrainGround", "BrainBall", "BrainMovement", "BrainCentreSetup"]
## Test (b)'s grounds (implementation-plan.md, N3; director 11 Dec: "trace just
## the mcg and marvel"). Both lines are their published sizes, read like a
## traced line (data/ground_boundaries.json): Marvel by the director's pick of
## 29 Nov (the shut roof hides the painted line), the MCG by his words of 11 Dec
## ("the dimensions of the ground are easily googlable").
const GROUNDS := ["MCG", "Marvel Stadium"]
## The traced ground the other tests place on.
const TRACED := "Norwood Oval"
## A ground with a published size and no line yet: refused by name.
const NO_LINE := "SCG"
## Test (b)'s seeds (implementation-plan.md, N3).
const SEED_FROM := 40000
const SEEDS := 200
## Float slack for comparing a computed metre or m/s with its expected value.
## Test-only numerical setting, not football.
const EPS := 1e-6
## Slack for a ball position summed over many float32 steps. Test-only
## numerical setting, not football.
const STEP_EPS := 1e-4
## Slack for a distance between two placed positions (single-precision
## Vector2) anywhere on a ground up to 80 m from the centre. Test-only
## numerical setting, not football.
const PLACE_EPS := 1e-4
## Angles sampled round a boundary to measure it here: twice BrainGround's
## SAMPLES, so every point it measured is measured again. Test-only numerical
## setting, not football.
const MEASURE_SAMPLES := 7200
## The movement run: 12 s, with a new target at 4 s. Test settings (long
## enough to reach full stride and to turn), not football.
const RUN_S := 12.0
const TURN_AT_S := 4.0
## The generated draft classes the hand test counts (about 500 new players),
## and the career they come from. Test settings, not football.
const HAND_YEARS := [2027, 2036]
const HAND_SEED := 40000
## About 1 in 10 over about 500 men: the band the count must land in. A
## test-only band (three binomial spreads each way), not football.
const HAND_SHARE_BAND := [0.06, 0.14]
## The same check over many made-up ids, which catches a lean the draft
## classes are too small to see: 5,000 ids, three and a half binomial spreads
## each way. Test settings, not football.
const HAND_IDS := 5000
const HAND_IDS_BAND := [0.085, 0.115]
## One id's share worked out outside the engine (Python's hashlib SHA-256 of
## "hand|D2027_01", first four bytes little-endian over 2^32): an engine update
## that moved any man's hand would move this.
const HAND_PIN_ID := "D2027_01"
const HAND_PIN := 0.934880891116336

var _s := {}
var _data = null


func run() -> void:
	failures.clear()
	checks = 0
	_t("_test_classes_load")
	_t("_test_sourced_lines_read_by_id")
	_t("_test_ground_real_size")
	_t("_test_ground_arc_square_and_circle")
	_t("_test_ball_flies_where_gravity_says")
	_t("_test_ball_moves_only_by_flight_roll_or_holder")
	_t("_test_ball_roll_and_pick_up")
	_t("_test_no_one_faster_than_his_rated_top_speed")
	_t("_test_reaction_from_the_happening")
	_t("_test_static_assign_matches_the_screen")
	_t("_test_each_man_his_own_hand")
	_t("_test_level_mid_on_his_rucks_hand")
	_t("_test_legal_setup_200_seeds")
	_t("_test_setup_check_refuses_illegal")
	print(Ran.line("Brain centre", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## Each class through the exists/compile guard, so a missing class fails as a
## check, not a script error.
func _cls(name: String):
	if _s.has(name):
		return _s[name]
	var path: String = DIR + name + ".gd"
	if not ResourceLoader.exists(path):
		_check(false, "N3 class missing: %s does not exist yet" % path)
		return null
	var s = load(path)
	if s == null or not s.can_instantiate():
		_check(false, "N3 class %s failed to compile" % path)
		return null
	_s[name] = s
	return s


func _d():
	if _data != null:
		return _data
	var bd = _cls("BrainData")
	if bd == null:
		return null
	_data = bd.load_shipped()
	_check(_data.ok(), "data/brain and the ground files read clean: %s" % str(_data.errors))
	return _data


func _test_classes_load() -> void:
	for name in CLASSES:
		_check(_cls(name) != null, "%s loads" % name)


func _test_sourced_lines_read_by_id() -> void:
	var d = _d()
	if d == null:
		return
	var want := {"gravity_mps2": 9.80665, "fifty_arc_m": 50.0, "goal_post_gap_m": 6.4, "centre_square_m": 50.0,
			"ten_metre_circle_m": 10.0, "centre_circle_m": 3.0, "mid_nearest_m": 5.0, "mid_furthest_m": 25.0,
			"roll_decel_mps2": 6.3, "reaction_s": 0.7, "gather_reach": 0.835, "gather_speed_limit": 5.0,
			"left_handed_share": 0.1}
	for id in want:
		var v = d.number(id)
		_check(v != null and absf(float(v) - float(want[id])) < EPS, "line %s reads %s (got %s)" % [id, want[id], str(v)])
		var src: Array = (d.line(id) as Dictionary).get("src", [])
		_check(not src.is_empty(), "line %s carries its source" % id)
	var ranges := {"ruck_at_throw_m": [3.0, 4.5], "mid_at_throw_m": [4.8, 8.6], "wing_at_throw_m": [24.0, 28.2],
			"fwd_from_goal_m": [30.0, 50.0], "fwd_highest_from_goal_m": [40.0, 50.0], "bounce_back_m": [0.6, 1.0],
			# The grand final's centre ball-up timings (GF26), the checks the passage is measured against.
			"throw_to_first_kick_s": [2.5, 3.5], "throw_to_hit_s": [1.12, 1.45], "tap_lands_m": [0.75, 5.03],
			"hit_to_holder_s": [0.04, 3.24], "hit_to_disposal_s": [1.0, 4.4]}
	for id in ranges:
		_check(d.range_of(id) == ranges[id], "range %s reads %s (got %s)" % [id, str(ranges[id]), str(d.range_of(id))])
	# A gap never reads as a number, and a range-only line has no value.
	_check(d.number("radius_m") == null, "radius_m stays a gap")
	_check(d.number("braking_limit") == null, "braking_limit stays a gap")
	_check(d.number("bounce_back_m") == null, "the bounce is a range only, no single value")
	_check(d.number("no_such_line") == null and d.range_of("no_such_line").is_empty(), "an unknown id reads nothing")


func _ground(name: String):
	var bg = _cls("BrainGround")
	var d = _d()
	if bg == null or d == null:
		return null
	return bg.named(name, d)


func _test_ground_real_size() -> void:
	var has_line := {"MCG": true, "Marvel Stadium": true, "Norwood Oval": true, "SCG": false}
	var size := {"MCG": Vector2(160, 141), "Marvel Stadium": Vector2(160, 129), "Norwood Oval": Vector2(164, 109),
			"SCG": Vector2(155, 136)}
	_check(GROUNDS.size() == 2, "two test grounds")
	for name in GROUNDS + [TRACED, NO_LINE]:
		var g = _ground(name)
		if g == null:
			return
		_check(g.has_known_size() and absf(float(g.length) - size[name].x) < EPS and absf(float(g.width) - size[name].y) < EPS,
				"%s has its published size %s" % [name, str(size[name])])
		_check(g.has_shape() == has_line[name], "%s has a line: %s" % [name, has_line[name]])
		if not has_line[name]:
			# A ground with no line is not played on a guess.
			_check(not g.ok() and str(g.problems).contains("no boundary line"),
					"%s, with no line, is refused by name: %s" % [name, str(g.problems)])
			_check(not g.on_ground(Vector2.ZERO), "%s: nothing is on a ground with no shape" % name)
			continue
		_check(g.ok(), "%s can be played: %s" % [name, str(g.problems)])
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		var r_max := 0.0
		for i in MEASURE_SAMPLES:
			var t := TAU * float(i) / float(MEASURE_SAMPLES)
			var r := float(g.boundary_at(t))
			r_max = maxf(r_max, r)
			var p := Vector2(cos(t), sin(t)) * r
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
			hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
		var got := hi - lo
		var want: Vector2 = size[name]
		# Numerical slack, not football: BrainGround measured the curve at
		# SAMPLES angles, so each end of each extent may sit up to the chord
		# error at that spacing, r_max x (1 - cos(TAU / SAMPLES)), short.
		var slack: float = 2.0 * r_max * (1.0 - cos(TAU / float(_cls("BrainGround").SAMPLES)))
		_check(absf(got.x - want.x) <= slack and absf(got.y - want.y) <= slack,
				"%s plays at its published %s x %s m (measured %.5f x %.5f, slack %.5f)" % [name, want.x, want.y,
				got.x, got.y, slack])
		_check(float(g.goal_x) > 0.0 and float(g.goal_x) < want.x * 0.5,
				"%s goal lines inside the ground (goal_x %.2f)" % [name, g.goal_x])
		_check(g.on_ground(Vector2.ZERO) and not g.on_ground(Vector2(float(g.goal_x) + 0.01, 0.0)),
				"%s: the middle is on the ground, past the goal line is not" % name)
	# A copy the validator refused is not played.
	var d = _d()
	var bd = _cls("BrainData")
	var bg = _cls("BrainGround")
	if d != null and bd != null and bg != null:
		var bad_rules: Dictionary = (d.rules as Dictionary).duplicate(true)
		(bad_rules["body"] as Dictionary)["test_unregistered"] = {"value": 1, "unit": "m", "text": "A test line.",
				"src": ["NO-SUCH-CODE"]}
		var bad = bd.from_parts(bad_rules, d.grounds, d.boundaries)
		_check(not bad.ok(), "a line with an unregistered source makes the copy refused")
		var g2 = bg.named(TRACED, bad)
		_check(not g2.ok(), "a ground is not played from a refused copy: %s" % str(g2.problems))
		_check(not (_cls("BrainBall").new(bad).problems as Array).is_empty(), "the ball does not move from a refused copy")
		_check(not (_cls("BrainMovement").new(70.0, bad, Vector2.ZERO).problems as Array).is_empty(),
				"no man moves from a refused copy")
	var unknown = _ground("Riverway Stadium")
	if unknown != null:
		_check(not unknown.has_known_size() and not unknown.ok(), "a ground with no published size is not played")


func _test_ground_arc_square_and_circle() -> void:
	var g = _ground(TRACED)
	if g == null:
		return
	var goal: Vector2 = g.goal_centre(1)
	_check(g.in_fifty(goal + Vector2(-49.99, 0.0), 1), "49.99 m out from the goal is inside the 50")
	_check(not g.in_fifty(goal + Vector2(-50.01, 0.0), 1), "50.01 m out is outside the 50")
	var slant := goal + Vector2(-cos(0.6), sin(0.6)) * 49.99
	_check(g.in_fifty(slant, 1), "a point 49.99 m from the goal's centre at an angle is inside the 50")
	# 40 m up the ground and 35 m across: inside a straight line drawn 50 m out,
	# but 53.2 m from the goal's centre, so outside the arc.
	var corner := goal + Vector2(-40.0, 35.0)
	_check(g.on_ground(corner) and corner.x >= goal.x - 50.0 and not g.in_fifty(corner, 1),
			"the arc is a circle about the goal's centre, not a straight line (%.1f m out)" % corner.distance_to(goal))
	_check(not g.in_fifty(goal + Vector2(-10.0, 0.0), -1), "the +x 50 is not the -x 50")
	_check(g.in_centre_square(Vector2(24.99, -24.99)) and not g.in_centre_square(Vector2(25.0, 0.0)),
			"the centre square is 50 x 50 m, a man on its line is not inside")
	_check(g.in_ten_metre_circle(Vector2(0.0, 4.99)) and not g.in_ten_metre_circle(Vector2(5.01, 0.0)),
			"the ten metre circle is 10 m across")
	_check(not g.in_ten_metre_circle(Vector2(5.0, 0.0)), "a man on the circle's line is not inside (mid_nearest_m: 5 m)")


func _test_ball_flies_where_gravity_says() -> void:
	var b_s = _cls("BrainBall")
	var d = _d()
	if b_s == null or d == null:
		return
	var g := float(d.number("gravity_mps2"))
	var step := float(d.number("move_step_s"))
	var ball = b_s.new(d)
	_check((ball.problems as Array).is_empty(), "ball has its sourced numbers: %s" % str(ball.problems))
	var from := Vector3(1.0, -2.0, 1.5)
	var v := Vector3(12.0, 3.0, 9.0)
	ball.launch(from, v)
	_check(int(ball.mode) == b_s.Mode.FLIGHT, "a launched ball is in flight")
	var t_land := (v.z + sqrt(v.z * v.z + 2.0 * g * from.z)) / g
	var apex_t := v.z / g
	var steps := 0
	var apex := 0.0
	while int(ball.mode) == b_s.Mode.FLIGHT and steps < 1000:
		ball.step(step)
		steps += 1
		apex = maxf(apex, float(ball.pos.z))
		var t := minf(steps * step, t_land)
		var want := from + v * t + Vector3(0.0, 0.0, -0.5 * g * t * t)
		if steps * step < t_land:
			_check(ball.pos.distance_to(want) < STEP_EPS, "step %d: the ball is where gravity puts it" % steps)
	var land := from + Vector3(v.x, v.y, 0.0) * t_land
	land.z = 0.0
	_check(ball.pos.distance_to(land) < STEP_EPS, "it lands where gravity says, %s (got %s)" % [str(land), str(ball.pos)])
	_check(int(ball.mode) == b_s.Mode.LOOSE and ball.landed_unresolved,
			"after landing it is loose and marked unresolved (no bounce line yet)")
	_check(not ball.can_gather(ball.pos, Vector3.ZERO), "a ball that landed with no modelled bounce is never gathered")
	ball.roll(Vector2(ball.pos.x, ball.pos.y), Vector2.ZERO)
	_check(not ball.landed_unresolved, "a sourced roll clears the unresolved mark")
	var top_z := from.z + v.z * apex_t - 0.5 * g * apex_t * apex_t
	_check(apex <= top_z + EPS, "it never rises above the gravity apex %.3f m" % top_z)
	var up = b_s.new(d)
	up.launch(Vector3(0, 0, 2), Vector3(0, 0, 5), true)
	_check(int(up.mode) == b_s.Mode.UP, "an umpire's throw is mode UP")
	up.step(step)
	_check(absf(up.pos.x) < EPS and absf(up.pos.y) < EPS, "a straight-up throw has nothing pushing it sideways")


func _test_ball_moves_only_by_flight_roll_or_holder() -> void:
	var b_s = _cls("BrainBall")
	var d = _d()
	if b_s == null or d == null:
		return
	var step := float(d.number("move_step_s"))
	var ball = b_s.new(d)
	var at := Vector3(3.0, 4.0, 0.0)
	ball.set_dead(at)
	for i in int(ceil(10.0 / step)):
		ball.step(step)
	_check(ball.pos == at and ball.vel == Vector3.ZERO, "a dead ball does not move in 10 s")
	ball.hold(7, Vector3(1, 1, 1))
	for i in int(ceil(1.0 / step)):
		ball.step(step)
	_check(ball.pos == Vector3(1, 1, 1) and ball.holder == 7, "a held ball moves only when its holder carries it")
	ball.carry(Vector3(2, 1, 1))
	_check(ball.pos == Vector3(2, 1, 1), "the holder carries it")
	ball.set_dead(at)
	ball.carry(Vector3(9, 9, 9))
	_check(ball.pos == at, "nobody carries a dead ball")


func _test_ball_roll_and_pick_up() -> void:
	var b_s = _cls("BrainBall")
	var d = _d()
	if b_s == null or d == null:
		return
	var decel := float(d.number("roll_decel_mps2"))
	var step := float(d.number("move_step_s"))
	var ball = b_s.new(d)
	ball.roll(Vector2.ZERO, Vector2(decel, 0.0))
	for i in int(ceil(2.0 / step)):
		ball.step(step)
	# From 6.3 m/s it stops after 1 s, 6.3 / 2 = 3.15 m on.
	_check(absf(float(ball.pos.x) - decel * 0.5) < STEP_EPS and ball.vel == Vector3.ZERO,
			"a roll at %.1f m/s stops after 1 s, %.2f m on (got %.4f)" % [decel, decel * 0.5, ball.pos.x])
	ball.roll(Vector2.ZERO, Vector2.ZERO)
	var reach := float(d.number("gather_reach"))
	var limit := float(d.number("gather_speed_limit"))
	_check(ball.can_gather(Vector3(reach - 0.01, 0, 0), Vector3.ZERO), "inside arm's reach, still: clean")
	_check(not ball.can_gather(Vector3(reach + 0.01, 0, 0), Vector3.ZERO), "past arm's reach: stays loose")
	_check(ball.can_gather(Vector3(0.1, 0, 0), Vector3(limit - 0.01, 0, 0)), "meeting it at just under the limit: clean")
	_check(not ball.can_gather(Vector3(0.1, 0, 0), Vector3(limit + 0.01, 0, 0)), "meeting it faster than the limit: loose")
	ball.set_dead(Vector3.ZERO)
	_check(not ball.can_gather(Vector3.ZERO, Vector3.ZERO), "a dead ball is never gathered")


## Test (i): no one runs faster than his own rated top speed.
func _test_no_one_faster_than_his_rated_top_speed() -> void:
	var m_s = _cls("BrainMovement")
	var d = _d()
	if m_s == null or d == null:
		return
	var step := float(d.number("move_step_s"))
	_check(step > 0.0, "the movement step is sourced (%s)" % str(step))
	# Every Speed rating in the two real squads test (b) fields.
	var ratings: Array = []
	for club in ["GEE", "HAW"]:
		for pl in GameDB.club_list(club):
			var sp: float = m_s.speed_of(pl)
			if not is_nan(sp) and not ratings.has(sp):
				ratings.append(sp)
	ratings.sort()
	_check(ratings.size() >= 2, "the GEE and HAW lists give Speed ratings (%d distinct, %s to %s)" % [ratings.size(),
			str(ratings.front()), str(ratings.back())])
	var bl: Dictionary = d.body_lines()
	for r in ratings:
		var man = m_s.new(r, d, Vector2.ZERO)
		var top := BrainRules.top_speed_in(bl, r)
		var tau := BrainRules.sprint_tau_in(bl, r)
		_check(absf(float(man.top) - top) < EPS, "Speed %d: top %.3f m/s from his rating" % [r, top])
		man.set_target(Vector2(200.0, 0.0))
		var fastest := 0.0
		var over := 0
		for i in int(RUN_S / step):
			if i == int(TURN_AT_S / step):
				man.react(Vector2(-50.0, 80.0), 0.0)
			var before: Vector2 = man.pos
			man.step(step)
			var mps: float = (man.pos - before).length() / step
			fastest = maxf(fastest, mps)
			if mps > top + EPS:
				over += 1
		_check(over == 0, "Speed %d: no step above his top %.3f m/s (%d steps over)" % [r, top, over])
		# From rest the sourced curve covers top x (dt - tau (e^-(t-dt)/tau - e^-t/tau))
		# in the step ending at the turn; he must reach that step's mean speed.
		var t1 := TURN_AT_S
		var t0 := t1 - step
		var curve_mps := top * (step - tau * (exp(-t0 / tau) - exp(-t1 / tau))) / step
		_check(fastest >= curve_mps - EPS, "Speed %d: he reaches the sprint curve's %.3f m/s at %.0f s (fastest %.3f, top %.3f)" % [
				r, curve_mps, TURN_AT_S, fastest, top])
		_check(int(man.instant_turns) > 0, "Speed %d: his instant turn after the carry is counted (%d)" % [r, man.instant_turns])
	var nobody = m_s.new(m_s.speed_of({"attr": {}}), d, Vector2.ZERO)
	_check(is_nan(m_s.speed_of({"attr": {}})) and not (nobody.problems as Array).is_empty(),
			"a man with no Speed rating gets no made-up one and is not moved")
	var straight = m_s.new(70.0, d, Vector2.ZERO)
	straight.set_target(Vector2(100.0, 0.0))
	for i in 25:
		straight.step(step)
	_check(int(straight.instant_turns) == 0, "running straight at his target is no turn")
	var quick = m_s.new(70.0, d, Vector2.ZERO)
	quick.set_velocity(Vector2(50.0, 0.0))
	_check(absf(quick.vel.length() - float(quick.top)) < EPS, "a speed handed in above his top is cut to it")


## The director's 11 Dec ruling (DIR-2026-12-11-REACT): the 0.7 s starts only
## when something new happens that changes his run, counted from the moment it
## happened; re-reckoning where he is going never restarts or stretches it.
func _test_reaction_from_the_happening() -> void:
	var m_s = _cls("BrainMovement")
	var d = _d()
	if m_s == null or d == null:
		return
	var step := float(d.number("move_step_s"))
	var reaction := float(d.number("reaction_s"))
	# The step is 1/40 s (DIR-2026-12-11-STEP): the reaction is 28 whole steps.
	_check(is_equal_approx(step, 0.025) and roundi(reaction / step) == 28,
			"the step is 1/40 s and the 0.7 s reaction is 28 whole steps (step %s)" % str(step))
	var whole := roundi(reaction / step)
	var running := func():
		var m = m_s.new(70.0, d, Vector2.ZERO)
		m.set_target(Vector2(100.0, 0.0))
		for i in 50:
			m.step(step)
		return m
	# Something new, just now: he carries his line for 0.7 s, then turns.
	var turn = running.call()
	var v0: Vector2 = turn.vel
	var y0: float = turn.pos.y
	turn.react(Vector2(0.0, 100.0), 0.0)
	for i in whole:
		turn.step(step)
	_check(absf(float(turn.pos.y) - y0) < EPS and turn.vel == v0 and int(turn.instant_turns) == 0,
			"for all 28 steps (0.7 s) after a tap he carries his line")
	turn.step(step)
	_check(float(turn.pos.y) > y0 and int(turn.instant_turns) == 1, "and on the 29th he heads for the new target")
	# He sees it at his next think, 0.16 s after the tap: 0.54 s more, not 0.7 s.
	var late = running.call()
	var lv: Vector2 = late.vel
	var ly: float = late.pos.y
	late.react(Vector2(0.0, 100.0), 0.16)
	var late_steps := int(floor((reaction - 0.16) / step))
	for i in late_steps:
		late.step(step)
	_check(absf(float(late.pos.y) - ly) < EPS and late.vel == lv, "a man who thinks 0.16 s after the tap carries until 0.7 s after it")
	late.step(step)
	_check(float(late.pos.y) > ly, "and turns in the step where 0.7 s after the tap falls, not 0.86 s (step %d)" % (late_steps + 1))
	# Something new 0.7 s or more ago, or happening before it happened.
	for since in [reaction, 1.0]:
		var old = running.call()
		var oy: float = old.pos.y
		old.react(Vector2(0.0, 100.0), since)
		_check(float(old.carry_left()) == 0.0, "something new %.2f s ago leaves no carry" % since)
		old.step(step)
		_check(float(old.pos.y) > oy, "so he turns at once (%.2f s ago)" % since)
	var ahead = running.call()
	ahead.react(Vector2(0.0, 100.0), -0.5)
	_check(absf(float(ahead.carry_left()) - reaction) < EPS, "nothing carries longer than 0.7 s, even from a time not yet come")
	# A man standing still has no line to carry.
	var still = m_s.new(70.0, d, Vector2.ZERO)
	still.react(Vector2(0.0, 100.0), 0.0)
	_check(float(still.carry_left()) == 0.0, "a man standing still starts no carry")
	still.step(step)
	_check(float(still.pos.y) > 0.0, "and sets off for the new target at once")
	# Re-reckoning with nothing new: no reaction, he turns at once.
	var recount = running.call()
	var ry: float = recount.pos.y
	recount.set_target(Vector2(0.0, 100.0))
	recount.step(step)
	_check(float(recount.pos.y) > ry, "re-reckoning where he is going is no reaction: he turns at once")
	# Re-reckoning during a reaction neither restarts nor stretches it.
	var mid = running.call()
	var mv: Vector2 = mid.vel
	mid.react(Vector2(0.0, 100.0), 0.0)
	for i in 10:
		mid.step(step)
	mid.set_target(Vector2(0.0, -100.0))
	for i in whole - 10:
		mid.step(step)
	_check(mid.vel == mv, "re-reckoning 0.25 s into a reaction lets it run on")
	mid.step(step)
	_check(float(mid.vel.y) < 0.0, "and it ends 0.7 s after the tap, toward the re-reckoned target")
	# A second happening that changes his run again: the later of the two ends.
	var twice = running.call()
	var tv: Vector2 = twice.vel
	twice.react(Vector2(0.0, 100.0), 0.0)
	for i in 10:
		twice.step(step)
	twice.react(Vector2(0.0, -100.0), 0.0)
	for i in whole:
		twice.step(step)
	_check(twice.vel == tv, "a second happening 0.25 s later carries him until 0.7 s after it")
	twice.step(step)
	_check(float(twice.vel.y) < 0.0, "then he heads for the second target")
	# A second happening whose 0.7 s ends sooner does not cut the first short.
	var sooner = running.call()
	sooner.react(Vector2(0.0, 100.0), 0.0)
	for i in 10:
		sooner.step(step)
	var left: float = sooner.carry_left()
	sooner.react(Vector2(0.0, -100.0), 0.5)
	_check(float(sooner.carry_left()) == left, "a second happening seen 0.5 s late keeps the first one's longer carry")
	# A happening that leaves his run as it is: no reaction.
	var same = running.call()
	var target: Vector2 = same.target
	same.react(target, 0.0)
	_check(float(same.carry_left()) == 0.0, "a happening that does not change where he is going starts no reaction")


func _test_static_assign_matches_the_screen() -> void:
	var list: Array = GameDB.club_list("GEE")
	var sq := Squad.new("Geelong", list, true, "GEE")
	_check(sq.ground.size() == 18, "Geelong fields 18")
	var placed: Array = FormationView.assign(sq.ground, sq.bench)
	var fv := FormationView.new()
	var screen: Array = fv._assign(sq.ground, sq.bench)
	fv.free()
	_check(placed.size() == screen.size() and placed.size() == 18 + sq.bench.size(), "same count as the screen")
	var same := true
	for i in placed.size():
		if str(placed[i]["slot"]["key"]) != str(screen[i]["slot"]["key"]) or placed[i]["player"] != screen[i]["player"]:
			same = false
	_check(same, "the static assign places every man where the screen does")


func _sides() -> Array:
	var h := Squad.new("Geelong", GameDB.club_list("GEE"), true, "GEE")
	var a := Squad.new("Hawthorn", GameDB.club_list("HAW"), false, "HAW")
	return [FormationView.assign(h.ground, h.bench), FormationView.assign(a.ground, a.bench)]


## His 9 Dec ruling (DIR-2026-12-09-HAND): a real player is right-handed
## unless a source says otherwise; a new player is left-handed about 1 time in
## 10, always the same hand, from nothing but his id. Without the
## left_handed_share line nobody's hand is guessed and no ball-up is set up.
func _test_each_man_his_own_hand() -> void:
	var d = _d()
	var bd = _cls("BrainData")
	var bg = _cls("BrainGround")
	var cs = _cls("BrainCentreSetup")
	if d == null or bd == null or bg == null or cs == null:
		return
	var real := 0
	var real_left := 0
	for code in ["GEE", "HAW"]:
		for p in GameDB.club_list(code):
			if bool((p as Dictionary).get("generated", false)):
				continue
			real += 1
			if d.hand_of(p) != "R":
				real_left += 1
	_check(real > 0 and real_left == 0, "every real Geelong and Hawthorn player is right-handed (%d of %d not)" % [
			real_left, real])
	var sourced: Dictionary = (GameDB.club_list("GEE")[0] as Dictionary).duplicate(true)
	sourced["hand"] = "L"
	_check(d.hand_of(sourced) == "L", "a real player a source makes left-handed is left-handed")
	var made := 0
	var left := 0
	var steady := true
	var a_left: Dictionary = {}
	var a_right: Dictionary = {}
	for year in range(int(HAND_YEARS[0]), int(HAND_YEARS[1]) + 1):
		for p in Prospects.generate_class(year, HAND_SEED):
			made += 1
			var h: String = d.hand_of(p)
			if h != d.hand_of((p as Dictionary).duplicate(true)) or (h != "L" and h != "R"):
				steady = false
			if h == "L":
				left += 1
				if a_left.is_empty():
					a_left = p
			elif a_right.is_empty():
				a_right = p
	var share := float(left) / float(maxi(made, 1))
	print("Hands: %d of %d new players in the %d-%d draft classes are left-handed (%.1f in 100)." % [left, made,
			HAND_YEARS[0], HAND_YEARS[1], share * 100.0])
	_check(made > 0 and steady, "each new player has one hand, the same every time he is asked (%d men)" % made)
	_check(share >= float(HAND_SHARE_BAND[0]) and share <= float(HAND_SHARE_BAND[1]),
			"about 1 new player in 10 is left-handed: %d of %d" % [left, made])
	var many_left := 0
	for i in HAND_IDS:
		if d.hand_of({"id": "T_%d" % i, "generated": true}) == "L":
			many_left += 1
	var many_share := float(many_left) / float(HAND_IDS)
	_check(many_share >= float(HAND_IDS_BAND[0]) and many_share <= float(HAND_IDS_BAND[1]),
			"about 1 in 10 over %d made-up ids: %d" % [HAND_IDS, many_left])
	_check(absf(bd.id_share("hand", HAND_PIN_ID) - HAND_PIN) < 1e-9,
			"%s's share is %.12f, as worked out outside the engine (%.12f)" % [HAND_PIN_ID,
			bd.id_share("hand", HAND_PIN_ID), HAND_PIN])
	if a_left.is_empty() or a_right.is_empty():
		_check(false, "the classes hold both a left- and a right-handed new player")
		return
	# His hand is his own: a new name (a father-son draftee's family name) or a
	# kicking foot (Club Forge's choice) leaves it.
	for p in [a_left, a_right]:
		var other := (p as Dictionary).duplicate(true)
		var was: String = d.hand_of(p)
		other["name"] = "Someone Else"
		other["generic_name"] = "Someone Else"
		other["foot"] = "R" if was == "L" else "L"
		_check(d.hand_of(other) == was, "a new %s-handed player keeps his hand with a new name and the other foot" % was)
	# Nothing to read it from, no guess: a sourced hand that is not R or L, or a
	# new player with no id.
	var odd: Dictionary = sourced.duplicate(true)
	odd["hand"] = "left"
	_check(d.hand_of(odd) == "" and d.hand_unknown_why(odd).contains("not R or L"),
			"a sourced hand that is not R or L is not guessed: %s" % d.hand_unknown_why(odd))
	var no_id: Dictionary = a_left.duplicate(true)
	no_id.erase("id")
	_check(d.hand_of(no_id) == "" and d.hand_unknown_why(no_id).contains("no id"),
			"a new player with no id has no hand guessed: %s" % d.hand_unknown_why(no_id))
	# A refused side places nobody, the home side's men included: the away ruck
	# with no id, then an away side a man short.
	var full = _ground(TRACED)
	if full != null:
		for case in ["no id", "not 18"]:
			var two := _sides()
			var away: Array = _with_ruck(two[1], no_id) if case == "no id" else _less_one(two[1])
			var rng_r := RandomNumberGenerator.new()
			rng_r.seed = SEED_FROM
			var refused: Dictionary = cs.place(full, d, two[0], away, rng_r)
			_check((refused["men"] as Array).is_empty() and (refused["left_out"] as Array).is_empty()
					and str(refused["problems"]).contains(case),
					"a refused away side (%s) leaves no men placed: %d men, %s" % [case,
					(refused["men"] as Array).size(), str(refused["problems"])])
	# No line, no guess.
	var rules: Dictionary = (d.rules as Dictionary).duplicate(true)
	(rules["body"] as Dictionary).erase("left_handed_share")
	var gapped = bd.from_parts(rules, d.grounds, d.boundaries)
	_check(gapped.hand_of(a_left) == "" and gapped.missing.has("left_handed_share"),
			"with no left_handed_share line a new player's hand is not guessed")
	_check(gapped.hand_of(sourced) == "L", "a sourced hand still reads with no left_handed_share line")
	var g = bg.named(TRACED, gapped)
	var sides := _sides()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED_FROM
	var r: Dictionary = cs.place(g, gapped, sides[0], sides[1], rng)
	_check((r["men"] as Array).is_empty() and str(r["problems"]).contains("left_handed_share"),
			"no centre ball-up is set up without the left_handed_share line: %s" % str(r["problems"]))


## `assigned` (a FormationView.assign() list) with `ruck` in the ruck slot, on
## a copy: the club's own list is not touched.
func _with_ruck(assigned: Array, ruck: Dictionary) -> Array:
	var out: Array = []
	for e in assigned:
		var c: Dictionary = (e as Dictionary).duplicate()
		if not bool(c.get("bench", false)) and str((c["slot"] as Dictionary)["key"]) == "RUCK":
			c["player"] = ruck.duplicate(true)
		out.append(c)
	return out


## A copy of the ruck of `assigned` with `hand` as a sourced fact.
func _ruck_with_hand(assigned: Array, hand: String) -> Dictionary:
	for e in assigned:
		if not bool(e.get("bench", false)) and str((e["slot"] as Dictionary)["key"]) == "RUCK":
			var p: Dictionary = (e["player"] as Dictionary).duplicate(true)
			p["hand"] = hand
			return p
	return {}


## `assigned` without its first man on the ground (a copy).
func _less_one(assigned: Array) -> Array:
	var out: Array = []
	var dropped := false
	for e in assigned:
		if not dropped and not bool(e.get("bench", false)):
			dropped = true
			continue
		out.append(e)
	return out


## The first left- and right-handed new players of the hand test's draft
## classes, by hand ({"L": player, "R": player}), with no "hand" on them.
func _new_men_by_hand(d) -> Dictionary:
	var out := {}
	for year in range(int(HAND_YEARS[0]), int(HAND_YEARS[1]) + 1):
		for p in Prospects.generate_class(year, HAND_SEED):
			var h: String = d.hand_of(p)
			if not out.has(h):
				out[h] = p
			if out.has("L") and out.has("R"):
				return out
	return out


## The level mid stands on the side of his ruck's own hand, on either side of
## the ground and for either hand, whether a source names the ruck's hand or he
## is a new player whose hand comes from his id; the other inside mid stands
## behind the ruck.
func _test_level_mid_on_his_rucks_hand() -> void:
	var cs = _cls("BrainCentreSetup")
	var d = _d()
	var g = _ground(TRACED)
	if cs == null or d == null or g == null:
		return
	var new_men := _new_men_by_hand(d)
	if not (new_men.has("L") and new_men.has("R")):
		_check(false, "the draft classes hold a left- and a right-handed new player")
		return
	for case in [["sourced", "L", "R"], ["sourced", "R", "L"], ["new", "L", "R"], ["new", "R", "L"]]:
		var hands := [str(case[1]), str(case[2])]
		var sides := _sides()
		var rucks: Array = []
		for k in 2:
			var ruck: Dictionary = _ruck_with_hand(sides[k], hands[k]) if case[0] == "sourced" \
					else (new_men[hands[k]] as Dictionary)
			if case[0] == "new":
				_check(not ruck.has("hand") and d.hand_of(ruck) == hands[k],
						"the new ruck has no hand written on him and reads %s-handed" % hands[k])
			rucks.append(ruck)
		var home := _with_ruck(sides[0], rucks[0])
		var away := _with_ruck(sides[1], rucks[1])
		var rng := RandomNumberGenerator.new()
		rng.seed = SEED_FROM
		var r: Dictionary = cs.place(g, d, home, away, rng)
		var men: Array = r["men"]
		_check(men.size() == 36 and cs.problems_of(g, d, men, r["left_out"]).is_empty(),
				"%s rucks, home %s-handed, away %s-handed: a legal setup: %s" % [case[0], hands[0], hands[1],
				str(r["problems"])])
		for k in 2:
			var side := 1 if k == 0 else -1
			var at := {}
			for m in men:
				if int(m["side"]) == side:
					at[str(m["slot"])] = m["at"]
			if not (at.has("RUCK") and at.has("IL") and at.has("IR")):
				_check(false, "side %d has its ruck and both inside mids placed" % side)
				continue
			var hand: String = hands[k]
			var level := "IL" if hand == "L" else "IR"
			var behind := "IR" if level == "IL" else "IL"
			# His own left (-1) or right (1) as he faces the goal he attacks, on
			# the ground's y: the team sheet's own sides (_slot_side).
			var own := -1.0 if hand == "L" else 1.0
			var rk: Vector2 = at["RUCK"]
			var lv: Vector2 = at[level]
			var bh: Vector2 = at[behind]
			_check(absf(lv.x - rk.x) < EPS and signf(lv.y) == own * float(side),
					"side %d, %s %s-handed ruck: %s level with him, on his %s" % [side, case[0], hand, level,
					"left" if hand == "L" else "right"])
			_check(absf(bh.y) < EPS and bh.x * float(side) < rk.x * float(side),
					"side %d, %s %s-handed ruck: %s behind him" % [side, case[0], hand, behind])


## Nobody is left out since the director placed the full forward in the
## goal square (DIR-2026-12-09-SIXTH).
func _expected_left_out(left_out: Array) -> bool:
	return left_out.is_empty()


## The director's 11 Dec ruling (DIR-2026-12-11-BACKS): each back stands one
## arm's reach nearer the goal he defends than his man, on the line from his man
## to that goal's middle. "" when all twelve stand so, else the first that
## does not.
func _backs_goal_side(cs, g, d, men: Array) -> String:
	var reach := float(d.need("gather_reach"))
	var at := {}
	for m in men:
		at["%d:%s" % [int(m["side"]), str(m["slot"])]] = m["at"]
	var mirror: Dictionary = cs._mirror_pairs()
	var n := 0
	for m in men:
		var slot := str(m["slot"])
		if not mirror.has(slot):
			continue
		var side := int(m["side"])
		var key := "%d:%s" % [-side, str(mirror[slot])]
		if not at.has(key):
			return "side %d %s: his man %s is not on the ground" % [side, slot, key]
		var his: Vector2 = at[key]
		var goal: Vector2 = g.goal_centre(-side)
		var back: Vector2 = m["at"]
		var on_line := absf((goal - his).normalized().cross(back - his)) < PLACE_EPS
		if not on_line or absf(back.distance_to(his) - reach) > PLACE_EPS \
				or back.distance_to(goal) >= his.distance_to(goal):
			return "side %d %s at %s, not %.3f m goal side of his man at %s" % [side, slot, str(back), reach, str(his)]
		n += 1
	return "" if n == 12 else "%d of 12 backs checked" % n


## Test (b): a legal setup on 200 seeds at each test ground, checked strictly,
## and a ground with no line refused by name.
func _test_legal_setup_200_seeds() -> void:
	var cs = _cls("BrainCentreSetup")
	var d = _d()
	if cs == null or d == null:
		return
	var sides := _sides()
	var total := 0
	var shown := 0
	for name in GROUNDS:
		var g = _ground(name)
		if g == null:
			return
		var legal := 0
		for i in SEEDS:
			var rng := RandomNumberGenerator.new()
			rng.seed = SEED_FROM + i
			var r: Dictionary = cs.place(g, d, sides[0], sides[1], rng)
			var bad: Array = (r["problems"] as Array) + cs.problems_of(g, d, r["men"], r["left_out"])
			if not _expected_left_out(r["left_out"]):
				bad.append("left out %s, not nobody" % str(r["left_out"]))
			var ff_ok := 0
			for m in r["men"]:
				if str(m["slot"]) == "FF":
					var at: Vector2 = m["at"]
					var goal: Vector2 = g.goal_centre(int(m["side"]))
					if absf(at.distance_to(goal) - float(d.need("fwd_goal_square_m"))) < EPS and absf(at.y - goal.y) < EPS:
						ff_ok += 1
			if ff_ok != 2:
				bad.append("%d of 2 full forwards in the middle of the goal square" % ff_ok)
			var backs := _backs_goal_side(cs, g, d, r["men"])
			if backs != "":
				bad.append(backs)
			if bad.is_empty():
				legal += 1
			elif shown < 5:
				shown += 1
				_check(false, "%s seed %d: %s" % [name, SEED_FROM + i, str(bad)])
		_check(legal == SEEDS, "%d of %d %s setups legal, all 36 men placed (seeds %d-%d)" % [legal, SEEDS, name,
				SEED_FROM, SEED_FROM + SEEDS - 1])
		total += legal
	var none = _ground(NO_LINE)
	if none != null:
		var rng := RandomNumberGenerator.new()
		rng.seed = SEED_FROM
		var r: Dictionary = cs.place(none, d, sides[0], sides[1], rng)
		_check(str(r["problems"]).contains("no boundary line") and (r["men"] as Array).is_empty(),
				"%s, with no line, is refused by name and places nobody: %s" % [NO_LINE, str(r["problems"])])
	print("Test (b) as the plan writes it (400 full 6-6-6 setups on the MCG and Marvel): %s. %d of 400 placed." % [
			"MET" if total == SEEDS * GROUNDS.size() else "NOT MET", total])


func _test_setup_check_refuses_illegal() -> void:
	var cs = _cls("BrainCentreSetup")
	var d = _d()
	var g = _ground(TRACED)
	if cs == null or d == null or g == null:
		return
	var sides := _sides()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED_FROM
	var r: Dictionary = cs.place(g, d, sides[0], sides[1], rng)
	var men: Array = r["men"]
	var lo: Array = r["left_out"]
	_check(men.size() == 36 and _expected_left_out(lo) and cs.problems_of(g, d, men, lo).is_empty(),
			"the seeded setup starts legal, all 36 men placed")
	var home_goal: Vector2 = g.goal_centre(1)
	# [who, where he is moved, the words the refusal must hold]
	var cases := [
		["a mid inside the ten metre circle", "1:C", Vector2(2.0, 0.0), "inside the ten metre circle"],
		["a ruck in his attacking half", "-1:RUCK", Vector2(-2.0, 0.0), "defensive half"],
		["a ruck outside the circle in his own half", "1:RUCK", Vector2(-6.0, 0.0), "ruck: not in the ten metre circle"],
		["a forward pulled out of the 50", "1:HFFL", Vector2(0.0, 40.0), "forward 50"],
		["a fifth man in the centre square", "1:WR", Vector2(0.0, 15.0), "centre square"],
		["a seventh man in a 50", "1:WL", home_goal + Vector2(-10.0, 0.0), "in the forward 50"],
		["both wings on one side", "1:WR", Vector2(0.0, -40.0), "wing areas"],
	]
	for c in cases:
		var copy: Array = men.duplicate(true)
		for m in copy:
			if "%d:%s" % [int(m["side"]), str(m["slot"])] == str(c[1]):
				m["at"] = c[2]
		var why: Array = cs.problems_of(g, d, copy, lo)
		_check(not why.is_empty() and str(why).contains(str(c[3])), "the check refuses %s, saying so: %s" % [c[0], str(why)])
	var edge: Array = men.duplicate(true)
	for m in edge:
		if int(m["side"]) == 1 and str(m["slot"]) == "C":
			m["at"] = Vector2(5.0, 0.0)
	_check(cs.problems_of(g, d, edge, lo).is_empty(), "a mid on the circle's line, 5 m out, is allowed (mid_nearest_m)")
	var no_ruck: Array = men.filter(func(m): return not (m["slot"] == "RUCK" and m["side"] == 1))
	_check(str(cs.problems_of(g, d, no_ruck, lo)).contains("0 rucks, not 1"), "the check refuses a side with no ruck")
	var no_wing: Array = men.filter(func(m): return not (m["slot"] == "WL" and m["side"] == 1))
	var lo_wing: Array = lo.duplicate(true)
	lo_wing.append({"side": 1, "slot": "WL", "why": "test"})
	_check(not cs.problems_of(g, d, no_wing, lo_wing).is_empty(), "only a forward or back may be left out by a gap")
