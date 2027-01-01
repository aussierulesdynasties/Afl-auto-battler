extends "res://tests/brain_kit.gd"
## The players' brain at a centre ball-up (TODO row 232): a man at a ball bouncing or running along ahead of him
## (requirements FR-42, DIR-2026-12-25-LOOSE, DIR-2026-12-25-KNOCKON). When he takes it, when he taps it on instead, for
## himself or to a team-mate, how his hand sends it, and whose it is from there. The shared kit is tests/brain_kit.gd.
## Run through tests/run_brain_loose_ball_tests.gd.
## Seeded by design: every draw is from a RandomNumberGenerator seeded per test; no match, season or draft is played.

## Balls landing any way up, and knocks on, to a test.
const LANDINGS := 1500
const KNOCKS := 600


func run() -> void:
	failures.clear()
	checks = 0
	_t("_test_he_expects_the_hop_a_ball_usually_takes")
	_t("_test_where_he_sees_the_ball_going")
	_t("_test_his_hand_sends_it_where_he_wants_it")
	_t("_test_a_better_handballer_taps_it_on_straighter")
	_t("_test_alone_he_waits_for_it_to_kick_up")
	_t("_test_with_a_man_on_him_he_taps_it_on")
	_t("_test_vision_decides_whether_he_spots_his_team_mate")
	_t("_test_the_world_taps_it_on")
	_t("_test_a_team_mate_now_behind_him_still_leaves_him_a_tap_on")
	_t("_test_going_at_it_under_another_name_is_the_same_run")
	_t("_test_he_takes_it_no_sooner_than_he_means_to")
	_t("_test_a_ball_tapped_dead_at_his_feet_is_still_his")
	_t("_test_too_quick_for_it_he_has_to_slow_first")
	_t("_test_a_bounce_that_leaves_his_run_leaves_him_running")
	_t("_test_the_man_chasing_him_runs_on")
	_t("_test_a_ruck_counts_their_ruck")
	_t("_test_a_tap_on_to_one_of_theirs_stops_the_world")
	print(Ran.line("Brain loose ball", self))


## Nobody can tell which end of an oval ball comes down, so he looks for what it does over every way up it can land
## (BrainBall.usual_hop): as high, and on as fast, as balls dropped in any way up come off the grass on average.
func _test_he_expects_the_hop_a_ball_usually_takes() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	for lands: Vector2 in [Vector2(3.0, 3.0), Vector2(6.0, 4.0), Vector2(3.0, 6.0), Vector2(8.0, 6.0)]:
		var up := 0.0
		var on := 0.0
		for n in LANDINGS:
			var b = bb.new(d)
			b.point(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized())
			b.launch(Vector3(0.0, 0.0, 0.0005), Vector3(lands.x, 0.0, -lands.y))
			b.step(0.001)
			up += maxf(b.vel.z, 0.0) / LANDINGS
			on += b.vel.x / LANDINGS
		var hop: Vector3 = bb.new(d).usual_hop(Vector3(lands.x, 0.0, -lands.y), false)
		_check(absf(hop.z - up) <= 0.2 * lands.y and absf(hop.x - on) <= 0.2 * lands.y,
				"coming down at %.0f m/s, on at %.0f: he expects it up at %.2f and on at %.2f, they come off at %.2f and %.2f" % [
				lands.y, lands.x, hop.z, hop.x, up, on])
	_check((bb.new(d).usual_hop(Vector3(4.0, 0.0, -0.3), true) as Vector3).z == 0.0, "one barely off the grass he expects to run along it")


## The way he sees it going (BrainPlayer._path) is the ball's own until it lands, hops on from there, and ends where it stops.
func _test_where_he_sees_the_ball_going() -> void:
	var c := _slot_index("C")
	var w = _after_the_hit([[c, Vector2(-6.0, 0.0)]])
	if w == null:
		return
	w.ball.launch(Vector3(0.0, 0.0, 1.5), Vector3(4.0, 1.0, 2.0))
	var path = w._minds[c]._path(w.view(c))
	var out := 0.0
	var n := 0
	while path.hops[n] == 0:
		out = maxf(out, (path.at[n] as Vector3).distance_to(w.ball.pos))
		n += 1
		w.ball.step(0.025 if is_equal_approx(w._minds[c].LOOK_S, 0.025) else w._minds[c].LOOK_S)
	var hops := 0
	for k in range(n, path.at.size() - 1):
		if path.vel[k].z > 0.0 and path.vel[k + 1].z <= 0.0:
			hops += 1
	var last: int = path.at.size() - 1
	_check(n > 5 and out < 1e-3, "%d looks to the grass, never %.4f m off the ball" % [n, out])
	_check(hops >= 1 and path.at[last].z <= 1e-3 and path.vel[last].length() < 1e-3, "then %d hops, and still at the end: %s going %s" % [
			hops, str(path.at[last]), str(path.vel[last])])


## His palm is behind the ball and pushes it (BrainTap.knock): the push he works out sends it off at just what he wanted;
## there is none that pulls it back to him, and none quicker than an arm.
func _test_his_hand_sends_it_where_he_wants_it() -> void:
	var d = _d()
	var bt = _cls("BrainTap")
	if d == null or bt == null:
		return
	var hand = bt.new(d)
	var reaching := Vector2(0.8, 0.0)
	var made := 0
	var worst := 0.0
	for comes: Vector3 in [Vector3(4.0, 0.0, 1.0), Vector3(5.0, 1.0, -1.5), Vector3(-2.0, 0.0, 0.0), Vector3(3.0, -2.0, 2.0)]:
		for want: Vector3 in [Vector3(7.0, 0.0, 4.0), Vector3(5.0, 4.0, 5.0), Vector3(6.0, -4.0, 4.0), Vector3(8.0, 2.0, 3.0)]:
			var how: Dictionary = hand.knock(comes, want, reaching)
			if how.is_empty():
				continue
			made += 1
			worst = maxf(worst, (hand.hit(comes, how["n"], how["n"] * float(how["palm"]))["vel"] as Vector3).distance_to(want))
	_check(made >= 12 and worst < 0.2, "%d of 16 he can hit, the worst %.3f m/s off what he wanted" % [made, worst])
	_check((hand.knock(Vector3(5.0, 0.0, 0.0), Vector3(-3.0, 0.0, 3.0), reaching) as Dictionary).is_empty(), "he can not pull it back toward himself")
	_check((hand.knock(Vector3(-5.0, 0.0, 0.0), Vector3(24.0, 0.0, 6.0), reaching) as Dictionary).is_empty(), "nor hit it harder than an arm can")


## "his Handballing decides how straight the tap on goes" (DIR-2026-12-25-KNOCKON): Bontempelli (60) meets it 2.8 cm off the
## middle in one spread, Chandler (44) 3.3 cm, and Bontempelli's go off to the side less.
func _test_a_better_handballer_taps_it_on_straighter() -> void:
	var d = _d()
	var bt = _cls("BrainTap")
	var w = _whole(_world(PlanMind.new()), "a tap on")
	if d == null or bt == null or w == null:
		return
	var offs := [w.knock_off_cm(60.0), w.knock_off_cm(44.0)]
	_check(absf(offs[0] - 2.8) < 0.05 and absf(offs[1] - 3.3) < 0.05, "a 60 is %.2f cm off its middle, a 44 %.2f" % offs)
	var hand = bt.new(d)
	var comes := Vector3(4.0, 0.0, 1.0)
	var want := Vector3(5.0, 0.0, 5.0)
	var how: Dictionary = hand.knock(comes, want, Vector2(0.8, 0.0))
	var aside: Array = []
	for off: float in offs:
		var rng := RandomNumberGenerator.new()
		rng.seed = WORLD_SEED
		var sq := 0.0
		for n in KNOCKS:
			var out: Vector3 = hand.knocks(comes, how, off / 100.0, rng)["vel"]
			sq += pow(rad_to_deg(Vector2(want.x, want.y).angle_to(Vector2(out.x, out.y))), 2.0) / KNOCKS
		aside.append(sqrt(sq))
	_check(aside[0] < 0.95 * aside[1] and aside[0] > 1.0, "a 60's go %.1f degrees off to the side, a 44's %.1f" % aside)


## Two sides of the same 18 men: every man as tall, as quick and as good as every other.
func _level() -> Array:
	return _sides().map(func(side):
		for slot in _cls("BrainRules").SLOT_KEYS:
			side = _with_change(side, str(slot), func(p):
				p["height_cm"] = 185
				p["weight_kg"] = 85
				for key in p["attr"]:
					p["attr"][key] = 60)
		return side)


## Man C of `side` at a run with the ball just in front of him, their man coming at it from `behind` him and to the side, his
## team-mate IL `mate` running at goal and two more of theirs in front, everyone else far off: what he makes of it with his one look coming
## out on `eye` (0 misses). Places are for the side kicking to +x.
func _at_the_ball(side: int, behind: float, mate: Vector2, eye: float, up := 0.5) -> Dictionary:
	var own := 0 if side == 1 else 18
	var turn := float(side)
	var me := own + _slot_index("C")
	var w = _after_the_hit([[me, Vector2.ZERO], [18 - own + _slot_index("C"), Vector2(-0.7, 0.7) * behind * turn], [own + _slot_index("IL"), mate * turn],
			[18 - own + _slot_index("IL"), Vector2(10.0 if behind < 20.0 else 40.0, 0.0) * turn],
			[18 - own + _slot_index("IR"), Vector2(14.0 if behind < 20.0 else 44.0, -5.0) * turn]], true, _level())
	if w == null:
		return {}
	w.men[18 - own + _slot_index("C")]["move"].set_velocity((Vector2(1.6, 0.0) - Vector2(-0.7, 0.7) * behind).normalized() * 5.5 * turn)
	for k in [[me, 5.0], [own + _slot_index("IL"), 5.0], [18 - own + _slot_index("IL"), -5.0]]:
		w.men[k[0]]["move"].set_velocity(Vector2(k[1] * turn, 0.0))
	w.ball.launch(Vector3(1.6 * turn, 0.0, up), Vector3(4.0 * turn, 0.0, 1.0))
	w.ball.has_bounced = true
	var m = w._minds[me]
	m.think(me, w.view(me), w.ground, null)   # he hears of the hit
	w._heard[me] = w.happenings.size()
	m._eye = eye
	m._eye_pressure = 60.0
	return {"w": w, "me": me, "mate": own + _slot_index("IL"), "out": m.think(me, w.view(me), w.ground, null)}


## "it is difficult to pickup a moving football so players will time their grab when the ball has kicked up into an easier
## grabbing position" (DIR-2026-12-25-LOOSE): with nobody near he waits for the top of its hop. He does not with a man on his
## back, when waiting could cost him the ball.
func _test_alone_he_waits_for_it_to_kick_up() -> void:
	for side: int in [1, -1]:
		var s := _at_the_ball(side, 30.0, Vector2(-40.0, 20.0), 1.0)
		if s.is_empty():
			return
		var w = s["w"]
		var out: Dictionary = s["out"]
		var path = w._minds[s["me"]]._path(w.view(s["me"]))
		var look := roundi((float(out.get("grabs_at", 0.0)) - w.now()) / w._minds[s["me"]].LOOK_S)
		_check(not out.has("knock") and look > 0 and look < path.at.size() - 1 and path.vel[look].z > 0.0 and path.vel[look + 1].z <= 0.0,
				"%s, nobody near: he means to take it at the top of its hop, %d looks on: %s" % ["home" if side == 1 else "away", look, str(out)])
		s = _at_the_ball(side, 1.8, Vector2(-40.0, 20.0), 1.0)
		if s.is_empty():
			return
		_check(not (s["out"] as Dictionary).has("grabs_at"), "%s, a man 1.8 m behind him: he does not wait for it: %s" % [
				"home" if side == 1 else "away", str(s["out"])])


## "knowing that if they posess it then they're likely to be tackled immediately, if they slap the ball forward they give
## themselves a chance to either get some distance from their man and collect the ball safely, or tap it forward to a
## teammate who can take it and go" (DIR-2026-12-25-LOOSE). A man coming at him from behind his shoulder: he taps it on for himself, further than he
## reaches and no nearer their goal; with a team-mate running by his shoulder, as Neal-Bullen did for Chandler, to him, onto his
## run. Nobody near: he takes it. With every man the same, the away side does just what the home side does.
func _test_with_a_man_on_him_he_taps_it_on() -> void:
	var ats := {}
	for side: int in [1, -1]:
		var who := "home" if side == 1 else "away"
		for scene in [["nobody near him", 30.0, Vector2(0.0, 6.0), "takes it"], ["a man at his shoulder", 0.6, Vector2(-40.0, 20.0), "himself"],
				["a man at one shoulder and a team-mate at the other", 0.6, Vector2(-3.0, -5.0), "his team-mate"]]:
			var s := _at_the_ball(side, scene[1], scene[2], 1.0)
			if s.is_empty():
				return
			var knock: Dictionary = (s["out"] as Dictionary).get("knock", {})
			var does := "takes it" if knock.is_empty() else ("himself" if int(knock["to"]) == int(s["me"]) else
					("his team-mate" if int(knock["to"]) == int(s["mate"]) else "somebody else"))
			var fits := does == str(scene[3])
			if fits and does == "himself":
				fits = (knock["at"] as Vector2).x * side > 1.6
			if fits and does == "his team-mate":
				var mate: Vector2 = s["w"]._pos(s["mate"])
				fits = (knock["at"] as Vector2).x * side > mate.x * side and absf((knock["at"] as Vector2).y - mate.y) < 0.5
			_check(fits, "%s, %s: %s, not %s: %s" % [who, scene[0], does, scene[3], str(knock)])
			var at: Vector2 = knock.get("at", Vector2.ZERO) * side
			_check((ats.get_or_add(scene[0], at) as Vector2).distance_to(at) < 1e-3, "%s: home taps it to %s and away, turned round, to %s" % [scene[0], str(ats[scene[0]]), str(at)])


## "his Vision decides if he spots the team-mate in time" (DIR-2026-12-25-KNOCKON): the same ball, the same men. Where his one
## look misses the team-mate in the clear he does not tap it to him. He looks once for each time the ball is loose somewhere
## new, and a better eye misses less often.
func _test_vision_decides_whether_he_spots_his_team_mate() -> void:
	for side: int in [1, -1]:
		var s := _at_the_ball(side, 0.6, Vector2(-3.0, 5.0), 0.0)
		if s.is_empty():
			return
		var knock: Dictionary = (s["out"] as Dictionary).get("knock", {})
		var m = s["w"]._minds[s["me"]]
		_check(int(knock.get("to", -1)) != int(s["mate"]), "%s: he taps it to a team-mate he never saw: %s" % ["home" if side == 1 else "away", str(knock)])
		_check(m._eye == 0.0 and m.miss_chance(81.0, 60.0) < m.miss_chance(53.0, 60.0), "one look, and an 81 misses %.2f where a 53 misses %.2f" % [
				m.miss_chance(81.0, 60.0), m.miss_chance(53.0, 60.0)])
		s["w"].happen("spill", int(s["mate"]))
		m.think(s["me"], s["w"].view(s["me"]), s["w"].ground, null)
		_check(m._eye != 0.0, "loose somewhere new, he looks again")


## The world taps it on when the ball gets to a man who means to: "knock_on" by him, and it leaves his hand on its way to
## where his team-mate is running to, who takes it as he goes. One going by him too quick to hold he can still tap on;
## with nothing of the kind in mind he has to let it go by.
func _test_the_world_taps_it_on() -> void:
	var c := _slot_index("C")
	var il := _slot_index("IL")
	# With his hand always in the middle of it and his arm always at the same speed, it goes just where he means it to.
	for side_on: float in [5.0, -5.0]:
		var w = _tapping(0, {"knock": {"to": il, "at": Vector2(8.0, side_on)}}, Vector2(5.0, 0.0), side_on)
		if w == null:
			return
		w._knock_off = 0.0
		w._knock_per_point = 0.0
		w._hand._arm_cv = 0.0
		w.ball.launch(Vector3(w._pos(c).x + 1.6, 0.0, 0.5), Vector3(4.0, 0.0, 1.0))
		w.ball.has_bounced = true
		if not _tapped_on(w, c):
			_check(false, "he never got a hand to it: %s" % _said(w))
			return
		_check(_just_now(w).has(["knock_on", c]) and int(w.ball.holder) == -1, "it is loose, off his hand: %s" % str(_just_now(w)))
		var lands: Dictionary = w.ball.landing(w.ball.pos, w.ball.vel)
		var at: Vector3 = lands.get("at", w.ball.pos)
		var mate = w.men[il]["move"]
		var runs: Vector2 = mate.pos + mate.ahead(ceili(float(lands.get("t", 0.0)) / w.step_s), w.step_s)
		for t in 120:
			w.step()
			if int(w.ball.holder) >= 0:
				break
		_check(Vector2(at.x, at.y).distance_to(runs) < 0.5 and int(w.ball.holder) == il, "it comes down %.2f m from where he has run to, and man %d has it" % [
				Vector2(at.x, at.y).distance_to(runs), int(w.ball.holder)])
	for means: bool in [true, false]:
		var w = _tapping(0, {"knock": {"to": c, "at": Vector2(9.0, 0.0)}} if means else {}, Vector2.ZERO)
		if w == null:
			return
		w.ball.launch(Vector3(-3.0, 0.0, 0.8), Vector3(9.0, 0.0, 1.0))
		w.ball.has_bounced = true
		var tapped := _tapped_on(w, c)
		_check(tapped == means and int(w.ball.holder) == -1, "at 9 m/s, %s: %s" % ["he means to tap it on" if means else "he means to take it",
				"he taps it on" if tapped else "it goes by him"])


## He means to tap a ball lying still on to a team-mate, and by the time he gets to it that man's run would have it back past
## him, where his hand can not send it: he taps it where he meant to, and does not run over it.
func _test_a_team_mate_now_behind_him_still_leaves_him_a_tap_on() -> void:
	var c := _slot_index("C")
	var il := _slot_index("IL")
	var w = _tapping(0, {"knock": {"to": il, "at": Vector2(12.0, 1.0)}}, Vector2(7.0, 0.0))
	if w == null:
		return
	w.men[il]["move"].pos = w._pos(c) + Vector2(-8.0, 1.0)
	w.men[il]["move"].set_velocity(Vector2(1.0, 0.0))
	w.ball.roll(w._pos(c) + Vector2(2.5, 0.0), Vector2.ZERO)
	var tapped := _tapped_on(w, c)
	_check(tapped and w.ball.vel.x > 1.0, "going %.1f m/s at a dead ball: %s, off his hand at %s" % [w.men[c]["move"].vel.length(),
			"he taps it on" if tapped else "he runs over it", str(w.ball.vel)])


## "When something new happens that changes where he is going" he carries his line for 0.7 s (body.json reaction_s). A wing already on
## his way to the loose ball who turns out to be first of his side to it goes where he was going: he does not carry on over it.
func _test_going_at_it_under_another_name_is_the_same_run() -> void:
	var me := _slot_index("WL")
	for was: String in ["wing_join", "man"]:
		var w = _after_the_hit([[me, Vector2(-9.0, 0.0)]])
		if w == null:
			return
		w.men[me]["move"].set_velocity(Vector2(8.0, 0.0))
		w.ball.roll(Vector2.ZERO, Vector2.ZERO)
		var m = w._minds[me]
		m.think(me, w.view(me), w.ground, null)
		w._heard[me] = w.happenings.size()
		m.job = was
		w.happen("landing")
		var out: Dictionary = m.think(me, w.view(me), w.ground, null)
		_check(str(out["job"]) == "contest" and out.has("react_at") == (was == "man"), "%s to %s: %s" % [was, str(out["job"]),
				"new to him" if out.has("react_at") else "he goes straight on"])


## A world where C is at the middle going `his`, meaning to do `plays` with the ball, with IL running by him `side_on` m to one side,
## everybody else far off, a think in.
func _tapping(n: int, plays: Dictionary, his: Vector2, side_on := 5.0):
	var c := _slot_index("C")
	var il := _slot_index("IL")
	var mind := PlanMind.new()
	mind.plays[c] = plays
	var w = _whole(_world(mind, WORLD_SEED + n), "a tap on")
	if w == null:
		return null
	for i in 36:
		w.men[i]["move"].pos = Vector2(-45.0 if i < 18 else 45.0, 24.0 - 2.5 * float(i % 18))
	w.men[c]["move"].pos = Vector2.ZERO
	w.men[c]["move"].set_velocity(his)
	w.men[il]["move"].pos = Vector2(-1.0, side_on)
	w.men[il]["move"].set_velocity(Vector2(5.0, 0.0))
	mind.targets[c] = his * 20.0
	mind.targets[il] = Vector2(60.0, side_on)
	for t in w.think_every:
		w.step()
	return w


## Whether man `i` taps the ball on in the next second and a half of `w`.
func _tapped_on(w, i: int) -> bool:
	for t in 60:
		w.step()
		if _just_now(w).has(["knock_on", i]):
			return true
	return false


## A man who means to wait for it leaves it alone until then ("time their grab"), and has it as soon as that moment comes.
func _test_he_takes_it_no_sooner_than_he_means_to() -> void:
	var c := _slot_index("C")
	for wait: float in [0.0, 0.5]:
		var mind := PlanMind.new()
		var w = _whole(_world(mind), "a grab")
		if w == null:
			return
		for i in 36:
			w.men[i]["move"].pos = Vector2(-45.0 if i < 18 else 45.0, 24.0 - 2.5 * float(i % 18))
		w.men[c]["move"].pos = Vector2(0.4, 0.0)
		mind.targets[c] = Vector2(0.4, 0.0)
		w.ball.launch(Vector3(0.0, 0.0, 30.0), Vector3.ZERO)
		mind.plays[c] = {"grabs_at": 0.0}
		for t in w.think_every:
			w.step()
		var from: float = w.now()
		mind.plays[c] = {"grabs_at": from + wait}
		w._grabs_at[c] = from + wait
		w.ball.roll(Vector2.ZERO, Vector2.ZERO)
		for t in 60:
			w.step()
			if int(w.ball.holder) == c:
				break
		var took: float = w.now() - from
		_check(int(w.ball.holder) == c and took >= wait - 0.5 * w.step_s and took <= wait + 1.5 * w.step_s, "he means to take it %.2f s on and has it %.3f s on" % [wait, took])


## He can not take his own tap on before it is out of his reach, or down, or has stopped (the world and his own reckoning
## alike): one that only rolls to a stop at his feet he can still pick up.
func _test_a_ball_tapped_dead_at_his_feet_is_still_his() -> void:
	var c := _slot_index("C")
	var mind := PlanMind.new()
	var w = _whole(_world(mind), "a dead tap on")
	if w == null:
		return
	for i in 36:
		w.men[i]["move"].pos = Vector2(-45.0 if i < 18 else 45.0, 24.0 - 2.5 * float(i % 18))
	w.men[c]["move"].pos = Vector2.ZERO
	mind.targets[c] = Vector2.ZERO
	w.step()
	w.ball.roll(Vector2(0.2, 0.0), Vector2(1.5, 0.0))
	w._out_from = w.steps
	w._meant_for = c
	w._off_hand = c
	w._off_landings = w.ball.landings
	var stops: float = w.now() + 1.5 / float(_d().number("roll_decel_mps2"))
	w.step()
	_check(int(w.ball.holder) == -1, "he has not got it as it leaves his hand")
	for t in 40:
		w.step()
		if int(w.ball.holder) == c:
			break
	_check(int(w.ball.holder) == c and w.now() >= stops - w.step_s, "it stops at his feet at %.2f s and he has it at %.2f s" % [stops, w.now()])


## A man running at a ball that lies still can only pick it up once he is slow enough (gather_speed_limit), so he can not have
## it "now" for being in reach of it: whenever he reckons he can (BrainMovement.can_reach), running there he does.
func _test_too_quick_for_it_he_has_to_slow_first() -> void:
	var d = _d()
	var bm = _cls("BrainMovement")
	if d == null or bm == null:
		return
	var reach := float(d.need("gather_reach"))
	const SLOW := 5.0
	const STEP := 0.025
	var late := 0.0
	var now := 0
	for s: float in [5.5, 6.5, 7.5]:
		for ahead: float in [0.3, 0.8, 1.2, 2.0, 3.5, 6.0]:
			for aside: float in [0.0, 0.4]:
				var man = bm.new(70.0, d, Vector2.ZERO)
				man.set_velocity(Vector2(s, 0.0))
				var off := Vector2(ahead, aside)
				var says := 0.0
				while says < 4.0 and not bm.can_reach(s, Vector2.RIGHT, off, reach, says, man.top, man.tau, man.bend, man.brake, SLOW):
					says += STEP
				if says <= 0.0:
					now += 1
				man.set_target(off, Vector2.ZERO, Vector2.ZERO, reach, SLOW)
				var t := 0.0
				while t < 4.0 and (man.pos.distance_to(off) > reach + 0.01 or man.vel.length() > SLOW + 0.05):
					man.step(STEP)
					t += STEP
				late = maxf(late, t - says)
	_check(now == 0, "%d of 36 times he reckons he can have it as he is, too quick to hold it" % now)
	_check(late < 0.35, "the longest he is after he said he would be there: %.2f s" % late)


## A bounce is news only to a man whose run it changes (DIR-2026-12-11-REACT), and that goes for a wing at the ball as much as for
## a mid: he runs on at a ball that hops on the spot, and answers one that kicks away from him.
func _test_a_bounce_that_leaves_his_run_leaves_him_running() -> void:
	for slot: String in ["C", "WL", "HFFL"]:
		var me := _slot_index(slot)
		for away: bool in [false, true]:
			var w = _after_the_hit([[me, Vector2(-5.0, 0.0)]])
			if w == null:
				return
			w.men[me]["move"].set_velocity(Vector2(4.0, 0.0))
			w.ball.launch(Vector3(0.0, 0.0, 0.1), Vector3(0.0, 0.0, 0.5))
			w.ball.has_bounced = true
			var m = w._minds[me]
			for n in 2:
				m.think(me, w.view(me), w.ground, null)
				w._heard[me] = w.happenings.size()
			var was := str(m.job)
			if away:
				w.ball.launch(Vector3(0.0, 0.0, 0.1), Vector3(0.0, 5.0, 3.0))
			w.happen("landing", -1)
			var out: Dictionary = m.think(me, w.view(me), w.ground, null)
			_check(was in ["contest", "wing_join"] and out.has("react_at") == away, "%s (%s), the ball %s: %s" % [slot, was,
					"kicks away" if away else "hops on the spot", "he answers it" if out.has("react_at") else "he runs on"])


## The man beside him does not stop where the ball was: he runs on as he is until he has answered the tap on (_there_in), as
## he does in the world (BrainMovement.react). Knocking it on ahead of himself is worth less with him running that way
## too than with him running the other way.
func _test_the_man_chasing_him_runs_on() -> void:
	var c := _slot_index("C")
	var chances: Array = []
	for goes: float in [7.5, 0.0, -7.5]:
		var w = _after_the_hit([[c, Vector2.ZERO], [18 + c, Vector2(0.0, 0.8)]], true, _level())
		if w == null:
			return
		w.men[c]["move"].set_velocity(Vector2(7.0, 0.0))
		w.men[18 + c]["move"].set_velocity(Vector2(goes, 0.0))
		w._minds[c]._ground = w.ground
		chances.append(w._minds[c]._first_there(w.view(c), c, _on_ahead(w, 7.0)))
	_check(chances[0] < chances[1] - 0.05 and chances[1] <= chances[2] + 1e-6,
			"their man beside him running with him %.2f, standing %.2f, running the other way %.2f" % chances)


## A ball C of `w` knocks on `far` m ahead of himself from the middle, there in a second.
func _on_ahead(w, far: float):
	var k = w._minds[_slot_index("C")].Knock.new()
	k.ball = Vector3(0.5, 0.0, 1.0)
	k.reaching = Vector2(0.5, 0.0)
	k.at = Vector2(0.5 + far, 0.0)
	k.aim = k.at
	k.out = Vector3(far, 0.0, 4.0)
	k.lands = 1.0
	return k


## A throw neither ruck gets comes down between the two of them: weighing a tap on, each counts the other, who stands as near
## it as he does.
func _test_a_ruck_counts_their_ruck() -> void:
	var r := _slot_index("RUCK")
	var chances: Array = []
	for theirs: Vector2 in [Vector2(1.0, 0.5), Vector2(40.0, 20.0)]:
		var w = _after_the_hit([[r, Vector2.ZERO], [18 + r, theirs]], false)
		if w == null:
			return
		var m = w._minds[r]
		m._ground = w.ground
		m._had = false
		chances.append(m._first_there(w.view(r), r, _on_ahead(w, 3.0)))
	_check(chances[0] < chances[1] - 0.1, "with their ruck beside him he gives himself %.2f, with him gone %.2f" % chances)


## A mind that would tap it on to one of theirs, or to nowhere, stops the world with it named.
func _test_a_tap_on_to_one_of_theirs_stops_the_world() -> void:
	var c := _slot_index("C")
	for knock in [{"to": 18 + c, "at": Vector2.ZERO}, {"to": c, "at": Vector2(NAN, 0.0)}, {"to": c}, "on"]:
		var mind := PlanMind.new()
		var w = _whole(_world(mind), "a bad tap on")
		if w == null:
			return
		mind.plays[c] = {"knock": knock}
		for t in 2 * w.think_every:
			w.step()
		_check(not w.ok() and _said(w).contains("knock"), "%s: %s" % [str(knock), _said(w)])
