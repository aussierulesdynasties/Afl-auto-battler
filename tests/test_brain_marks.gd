extends "res://tests/brain_kit.gd"
## The players' brain past the first kick (TODO row 233): who goes up for a kick and who waits at the foot of the pack, who
## holds it and how often, and the ball spoiled to ground (body.json mark_goes; DIR-2026-12-13-MARKER,
## DIR-2026-12-14-THREERATINGS, his DNA sheet). The shared kit is tests/brain_kit.gd.
## Run through tests/run_brain_marks_tests.gd.
## Seeded by design: every draw is from a RandomNumberGenerator seeded per test; no match, season or draft is played.

## How often each contest is played.
const KICKS := 2000
## Where the ball comes down to when two men stand under it: an arm above both men's heads.
const UP := 2.2


func run() -> void:
	failures.clear()
	checks = 0
	_t("_test_a_kick_still_ends_the_ball_up")
	_t("_test_he_sees_a_kick_come_down_where_it_does")
	_t("_test_on_his_own_he_marks_it")
	_t("_test_one_on_one_goes_by_the_two_ratings")
	_t("_test_the_league_wins_as_many_as_it_does")
	_t("_test_a_man_behind_spoils_whoever_kicked_it")
	_t("_test_a_second_man_makes_it_harder")
	_t("_test_a_brick_wall_is_better_one_on_one")
	_t("_test_a_spoil_goes_off_him_to_ground")
	_t("_test_a_kick_too_short_is_no_mark")
	_t("_test_out_is_the_end_of_it")
	_t("_test_the_man_it_is_for_goes_to_where_it_lands")
	_t("_test_who_goes_up")
	_t("_test_a_forward_waits_at_the_foot_of_the_pack")
	_t("_test_nobody_answers_a_kick_before_he_has_seen_it")
	_t("_test_the_kicker_counts_on_what_the_world_plays")
	_t("_test_the_same_twice")
	print(Ran.line("Brain marks", self))


## Men standing under a kick that comes down to UP m over `at`: a world with the men of `there` ([man, place, ratings])
## where it says, kicked by man `by` from 40 m back.
func _under(by: int, there: Array, dna := {}):
	var rules = _cls("BrainRules")
	var two := _sides()
	for t in there:
		var side := 0 if int(t[0]) < 18 else 1
		two[side] = _with_change(two[side], str(rules.SLOT_KEYS[int(t[0]) % 18]), func(p):
			p["height_cm"] = 190
			(p["attr"] as Dictionary).merge(t[2], true)
			if dna.has(int(t[0])):
				p["dna"] = dna[int(t[0])])
	var mind := PlanMind.new()
	for t in there:
		mind.targets[int(t[0])] = t[1]
	var w = _whole(_world(mind, WORLD_SEED, null, two), "under a kick")
	if w == null:
		return null
	w.past_kick = true
	w.kicked = {"by": by, "from": Vector2(-40.0, 0.0), "to": -1, "at": Vector2.ZERO, "off": 0.0, "goes": Vector2.ZERO}
	return w


## That kick there now, everyone in `there` standing where it says; then one step.
func _comes(w, there: Array) -> void:
	_stand(w, there)
	w.over = ""
	w.ball.launch_kick(Vector3(0.0, 0.0, UP), Vector3(0.5, 0.0, -0.5), w._kick_air)
	w._out_from = w.steps - w.react_steps - 1
	w.step()


## How often each man marks it over KICKS of them, and -1 for nobody; {} with no world.
func _marks(w, there: Array) -> Dictionary:
	var out := {}
	for n in KICKS:
		_comes(w, there)
		if not w.ok():
			_check(false, "under a kick: %s" % _said(w))
			return {}
		var who: int = int(w.marked["by"]) if w.over == "mark" else -1
		out[who] = int(out.get(who, 0)) + 1
	return out


func _share(won: Dictionary, who: int) -> float:
	return float(won.get(who, 0)) / KICKS


func _near(got: float, want: float) -> bool:
	return absf(got - want) <= PACK_SPREADS * sqrt(want * (1.0 - want) / KICKS)


## A scene of their own minds with a kick just off man `by`'s boot for man `to`, coming down at `lands`; the men of `there`
## ([man, place]) where it says, the rest far off.
func _a_kick(by: int, to: int, lands: Vector2, there: Array, sides := [], aimed := Vector2.INF):
	var w = _after_the_hit(there, true, sides)
	if w == null:
		return null
	w.past_kick = true
	var from: Vector2 = w.men[by]["move"].pos
	_hand_ball(w, by)
	w._minds[0]._had = true
	for m in w._minds:
		m._had = true
		m._any_got_at = 0.0
	w.kicked = {"by": by, "from": from, "to": to, "at": aimed if aimed != Vector2.INF else lands, "off": 0.0, "goes": lands}
	var bb = _cls("BrainBall")
	w.ball.launch_kick(w.ball.pos, bb.kick_velocity(w.ball.pos, lands, Vector2.ZERO, w.kick_adds(from.distance_to(lands)), w._kick_air, w._g),
			w._kick_air)
	w._new_ball()
	w._out_from = w.steps
	w._meant_for = -1
	w.happen("kick", by)
	return w


func _steps(w, seconds: float) -> void:
	for n in roundi(seconds / w.step_s):
		if w.over == "" and w.ok():
			w.step()


## The centre ball-up is measured to the first kick (row 232): a world not asked to play on stops there.
func _test_a_kick_still_ends_the_ball_up() -> void:
	for past in [false, true]:
		var ended := 0
		for n in 3:
			var w = _whole(_world(_players(), SEED_FROM + n, null, [], WORLD_GROUND, true), "a ball-up")
			if w == null:
				return
			w.past_kick = past
			while w.ok() and w.over == "" and w.steps < 2400 and not (past and _time_of(w, "kick") >= 0.0 and w.now() > _time_of(w, "kick") + 0.5):
				w.step()
			_check(w.ok(), "the ball-up plays: %s" % _said(w))
			ended += 1 if w.over == "kick" else 0
			_check(w.over != "kick" or not past, "playing on, no world is over at a kick")
		_check(past or ended > 0, "a ball-up on its own ends at the first kick")


## Where he sees a kick going (BrainPlayer._path) is where the ball goes, the air holding it back.
func _test_he_sees_a_kick_come_down_where_it_does() -> void:
	var c := _slot_index("C")
	for far in [20.0, 45.0]:
		var w = _a_kick(c, -1, Vector2(far, 5.0), [[c, Vector2.ZERO]])
		if w == null:
			return
		var mind = w._minds[c]
		var path = mind._path(w.view(c))
		var down: Vector2 = mind._comes_down(w.view(c))
		var out := 0.0
		var n := 0
		while path.hops[n] == 0:
			out = maxf(out, (path.at[n] as Vector3).distance_to(w.ball.pos))
			n += 1
			w.ball.step(mind.LOOK_S)
		_check(n > 40 and out < 0.02, "a %.0f m kick: he sees it within %.3f m of where it is, for %d looks" % [far, out, n])
		_check(down.distance_to(Vector2(w.ball.pos.x, w.ball.pos.y)) < 0.7 and down.distance_to(Vector2(far, 5.0)) < 3.5,
				"and coming down at %s: it lands by %s" % [down, w.ball.pos])


func _test_on_his_own_he_marks_it() -> void:
	var there := [[0, Vector2(0.3, 0.0), {"contested_marking": 5}], [20, Vector2(6.0, 0.0), {"one_on_one": 99}]]
	var w = _under(5, there)
	if w == null:
		return
	_check(_share(_marks(w, there), 0) == 1.0 and not bool(w.marked["contested"]) and (w.contests as Array).is_empty(),
			"with nobody of theirs within 2 m he marks every one")


## His chance is his Contested marking against his and 2.34 times the other man's One-on-one (mark_stop_counts).
func _test_one_on_one_goes_by_the_two_ratings() -> void:
	var k: float = _d().need("mark_stop_counts")
	for pair in [[74, 90], [43, 56], [90, 20]]:
		var there := [[0, Vector2(0.2, 0.0), {"contested_marking": pair[0], "one_on_one": 1}], [20, Vector2(1.5, 0.0), {"one_on_one": pair[1], "contested_marking": 99}]]
		var w = _under(5, there)
		if w == null:
			return
		var want: float = pair[0] / (pair[0] + k * pair[1])
		var won := _marks(w, there)
		_check(_near(_share(won, 0), want), "%d in front of %d marks %.3f of them, his chance %.3f" % [pair[0], pair[1], _share(won, 0), want])
		_check(not won.has(20), "the man behind him never marks one")


## Over every pairing of the league's own ratings, each man counted by how many one-on-ones he had, the man the kick is for
## holds as many as he won in the 2026 season: 26 in 100 (REPO-1V1-26).
func _test_the_league_wins_as_many_as_it_does() -> void:
	var k: float = _d().need("mark_stop_counts")
	var rates := {}
	var csv := FileAccess.open("res://data/attributes_2026.csv", FileAccess.READ)
	var head := csv.get_csv_line()
	while not csv.eof_reached():
		var row := csv.get_csv_line()
		if row.size() == head.size():
			rates[(row[head.find("first")] + " " + row[head.find("last")]).to_lower().replace("'", "")] = row
	var stats: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/research/wheelo/afl_player_stats_2026.json"))["Data"]
	var ups: Array = []
	var backs: Array = []
	var won := 0.0
	var had := 0.0
	for i in (stats["Player"] as Array).size():
		var n: float = float(stats["Matches"][i])
		var up: float = float(stats["ContestOffensiveOneOnOnes"][i]) * n
		had += up
		won += up * (float(stats["ContestOffensiveWinPercentage"][i]) if stats["ContestOffensiveWinPercentage"][i] is float else 0.0) / 100.0
		var row = rates.get(str(stats["Player"][i]).to_lower().replace("'", ""))
		if row != null:
			ups.append([float(row[head.find("contested_marking")]), up])
			backs.append([float(row[head.find("one_on_one")]), float(stats["ContestDefensiveOneOnOnes"][i]) * n])
	ups = ups.filter(func(u): return float(u[1]) > 0.0)
	backs = backs.filter(func(u): return float(u[1]) > 0.0)
	var all := 0.0
	var holds := 0.0
	for u in ups:
		for b in backs:
			all += u[1] * b[1]
			holds += u[1] * b[1] * u[0] / (u[0] + k * b[0])
	_check(had > 4000.0 and absf(won / had - 0.26) < 0.005, "the man it was for won %.3f of %.0f" % [won / had, had])
	_check(absf(holds / all - won / had) < 0.03, "by the ratings he holds %.3f of them" % (holds / all))


## The man in front goes to mark it, whichever side kicked it; with his own side's kick behind him the other man fights for
## his mark with his Contested marking, not his One-on-one.
func _test_a_man_behind_spoils_whoever_kicked_it() -> void:
	var k: float = _d().need("mark_stop_counts")
	var there := [[20, Vector2(0.2, 0.0), {"contested_marking": 60, "one_on_one": 1}], [0, Vector2(1.5, 0.0), {"contested_marking": 40, "one_on_one": 99}]]
	var w = _under(5, there)
	if w == null:
		return
	var won := _marks(w, there)
	var want := 60.0 / (60.0 + k * 40.0)
	_check(_near(_share(won, 20), want) and not won.has(0), "in front of their kick he marks %.3f of them, his chance %.3f" % [_share(won, 20), want])
	_check((w.contests as Array).all(func(c): return int(c["by"]) == (0 if int(c["held"]) < 0 else -1)), "the rest the man behind him spoils")


func _test_a_second_man_makes_it_harder() -> void:
	var k: float = _d().need("mark_stop_counts")
	var there := [[0, Vector2(0.2, 0.0), {"contested_marking": 70}], [20, Vector2(1.5, 0.0), {"one_on_one": 60}], [21, Vector2(0.2, 1.5), {"one_on_one": 20}],
			[1, Vector2(1.2, -1.0), {"contested_marking": 99}], [22, Vector2(2.5, 0.0), {"one_on_one": 99}]]
	var w = _under(5, there)
	if w == null:
		return
	var won := _marks(w, there)
	var want := 70.0 / (70.0 + k * 80.0)
	_check(_near(_share(won, 0), want), "with two on him he marks %.3f of them, his chance %.3f; one 2.5 m off counts for nothing" % [_share(won, 0), want])
	_check(not won.has(1), "nor does his team-mate behind him mark one")
	var spoils: Array = (w.contests as Array).filter(func(c): return int(c["held"]) < 0)
	var by := float(spoils.filter(func(c): return int(c["by"]) == 20).size()) / spoils.size()
	_check(absf(by - 0.75) < 0.04, "a man of 60 beside one of 20 spoils 3 in 4 of the rest: %.3f" % by)


func _test_a_brick_wall_is_better_one_on_one() -> void:
	var there := [[0, Vector2(0.2, 0.0), {"contested_marking": 60}], [20, Vector2(1.5, 0.0), {"one_on_one": 60}], [21, Vector2(0.2, 1.5), {"one_on_one": 60}]]
	var dna = _cls("BrainDNA")
	var wall := {20: [{"dna": "Brick Wall", "tier": "Legend", "locked": false}]}
	var w = _under(5, there, wall)
	if w == null or dna == null:
		return
	var boost: float = w._table.boost(w._ids[20], "one_on_one", ["Brick Wall/one_on_one"])
	var k: float = _d().need("mark_stop_counts")
	_check(boost > 0.0, "a Legend Brick Wall has a boost of %.0f" % boost)
	w.kicked["by"] = 5
	_check(is_equal_approx(w.mark_chance(0, [0, 20]), 60.0 / (60.0 + k * (60.0 + boost))), "one on one he counts higher")
	w.men[21]["move"].pos = Vector2(0.2, 1.5)
	_check(is_equal_approx(w._stops(20, [0, 1, 20]), 60.0), "with two against him he counts as himself")


## A spoil comes off away from the man who got to it, and lands where balls nobody held did on film.
func _test_a_spoil_goes_off_him_to_ground() -> void:
	var there := [[0, Vector2(0.2, 0.0), {"contested_marking": 1}], [20, Vector2(1.5, 0.0), {"one_on_one": 99}]]
	var w = _under(5, there)
	if w == null:
		return
	var back := 0
	var n := 0
	var paces: Array = []
	for i in KICKS:
		_comes(w, there)
		if w.over == "mark":
			continue
		n += 1
		back += 1 if w.ball.vel.x > 0.0 else 0
		paces.append(Vector2(w.ball.vel.x, w.ball.vel.y).length())
		if n == 1:
			_check([["spoil", 20]] == _just_now(w), "he spoils it: %s" % str(_just_now(w)))
			_check(not w.kick_is_up() and w.view(0).kick_by == -1, "and it is a kick no longer")
	_check(n > KICKS * 0.9 and back == 0, "never back through him: %d of %d" % [back, n])
	# The middle of two spreads at right angles is 1.1774 of one.
	_check(absf(_median(paces) / (1.1774 * float(_d().need("spoil_pace_mps"))) - 1.0) < 0.05, "off his hands at %.2f m/s in the middle of them" % _median(paces))


## Law 15.1: a kick that has not gone 15 m is caught, not marked.
func _test_a_kick_too_short_is_no_mark() -> void:
	for far in [14.0, 16.0]:
		var there := [[0, Vector2(0.3, 0.0), {}]]
		var w = _under(5, there)
		if w == null:
			return
		w.kicked["from"] = Vector2(-far, 0.0)
		_comes(w, there)
		_check((w.over == "mark") == (far > 15.0) and w.ball.holder == 0, "a kick of %.0f m: %s" % [far, str(_just_now(w))])


func _test_out_is_the_end_of_it() -> void:
	var c := _slot_index("C")
	var w = _a_kick(c, -1, Vector2(0.0, 74.0), [[c, Vector2(0.0, 40.0)]])
	if w == null:
		return
	_steps(w, 8.0)
	_check(w.over == "out" and _time_of(w, "out") > 0.0, "over the line it is out: %s %s" % [w.over, _said(w)])


## "the marker wouldnt just stand there and watch the ball hit the ground 2 metres from him, he would move to where the ball
## is going to land" (DIR-2026-12-13-MARKER).
func _test_the_man_it_is_for_goes_to_where_it_lands() -> void:
	var c := _slot_index("C")
	var ff := _slot_index("FF")
	for off in [3.0, 8.0]:
		var w = _a_kick(c, ff, Vector2(off, 20.0), [[c, Vector2(0.0, -20.0)], [ff, Vector2(0.0, 20.0)]], [], Vector2(0.0, 20.0))
		if w == null:
			return
		_steps(w, 6.0)
		_check(w.over == "mark" and int(w.marked["by"]) == ff, "%.0f m off line he still marks it: %s by %s" % [off, w.over, str(w.marked.get("by", -1))])


## The man it is for, his own man, and a third man of theirs only when he reads the play well or is an Interceptor.
func _test_who_goes_up() -> void:
	var c := _slot_index("C")
	var ff := _slot_index("FF")
	var hff := _slot_index("HFF")
	for reads in [90, 20]:
		var two := _sides()
		two[1] = _with_change(two[1], "CB", func(p): (p["attr"] as Dictionary)["reading_play"] = reads)
		two[1] = _with_change(two[1], "FB", func(p): (p["attr"] as Dictionary)["reading_play"] = 20)
		var fb := 18 + _slot_index("FB")
		var cb := 18 + _slot_index("CB")
		var w = _a_kick(c, ff, Vector2(0.0, 20.0), [[c, Vector2(0.0, -20.0)], [ff, Vector2(1.0, 21.0)], [fb, Vector2(1.8, 21.0)], [hff, Vector2(-9.0, 24.0)], [cb, Vector2(-8.2, 24.0)]], two)
		if w == null:
			return
		_steps(w, 1.0)
		_check(w.job_of(ff) == "contest", "the man it is for goes to mark it: %s" % w.job_of(ff))
		_check(w.job_of(fb) == "spoil", "his man goes with him to spoil it: %s" % w.job_of(fb))
		_check((w.job_of(cb) == "spoil") == (reads == 90), "a third man who reads it at %d: %s" % [reads, w.job_of(cb)])


## "reads the crumbs well" (his DNA sheet): a forward who can be there waits at the foot of the pack, out of the contest.
func _test_a_forward_waits_at_the_foot_of_the_pack() -> void:
	var c := _slot_index("C")
	var ff := _slot_index("FF")
	var fp := _slot_index("FPL")
	var fb := 18 + _slot_index("FB")
	var w = _a_kick(c, ff, Vector2(0.0, 20.0), [[c, Vector2(0.0, -20.0)], [ff, Vector2(0.0, 20.0)], [fb, Vector2(0.8, 20.0)], [fp, Vector2(12.0, 18.0)]])
	if w == null:
		return
	_steps(w, 1.0)
	_check(w.job_of(fp) == "crumb", "he goes to the foot of the pack: %s" % w.job_of(fp))
	while w.ok() and w.over == "" and w.kick_is_up():
		w.step()
	var at := Vector2(w.ball.pos.x, w.ball.pos.y)
	var off: float = w.men[fp]["move"].pos.distance_to(at)
	_check(off > 2.0 and off < 4.0, "and is %.1f m from it as it comes down" % off)
	_check((w.contests as Array).size() == 1 and not (w.contests[0]["men"] as Array).has(fp), "no part of the contest")


## Everyone carries on for 0.7 s before he answers a kick (reaction_s).
func _test_nobody_answers_a_kick_before_he_has_seen_it() -> void:
	var c := _slot_index("C")
	var ff := _slot_index("FF")
	var w = _a_kick(c, ff, Vector2(10.0, 20.0), [[c, Vector2(0.0, -20.0)], [ff, Vector2(0.0, 20.0)]], [], Vector2(0.0, 20.0))
	if w == null:
		return
	w.men[ff]["move"].set_velocity(Vector2(0.0, 6.0))
	w.men[ff]["move"].set_target(Vector2(0.0, 60.0))
	_steps(w, 0.65)
	_check(absf(w.men[ff]["move"].vel.x) < 0.01 and w.men[ff]["move"].vel.y > 5.0, "running the other way he still is: %s" % w.men[ff]["move"].vel)
	_steps(w, 0.6)
	_check(w.men[ff]["move"].vel.x > 1.0, "then he goes for it: %s" % w.men[ff]["move"].vel)


## The kicker weighs a kick to a man with one of theirs on him by the chance the world gives that man of holding it.
func _test_the_kicker_counts_on_what_the_world_plays() -> void:
	var c := _slot_index("C")
	var ff := _slot_index("FF")
	var fb := 18 + _slot_index("FB")
	var w = _choice_world(c, [[c, Vector2.ZERO, 70, 50], [ff, Vector2(40.0, 0.0), 70, 50, 50, 1, {"contested_marking": 60}],
			[fb, Vector2(40.8, 0.0), 70, 50, 50, 1, {"one_on_one": 60}]])
	if w == null:
		return
	w.step()
	var mind = w._minds[c]
	var v = w.view(c)
	var kick = mind._kick_to(v, c, ff, 0.0)
	w.kicked = {"by": c}
	var chance: float = w.mark_chance(ff, [ff, fb])
	_check(kick != null and not kick.open and is_equal_approx(kick.worth, kick.keep * chance * kick.kept - (1.0 - kick.keep * chance) * kick.lost),
			"his sum has that man holding %.3f of them" % chance)
	_check(kick.lost < mind._theirs("loose", kick.at), "and one nobody holds is on the ground between them, not theirs")


## Played on past the kick, the same ball-up twice is the same, with a log or with none.
func _test_the_same_twice() -> void:
	var ends: Array = []
	for log in [null, _log()]:
		var w = _whole(_world(_players(), SEED_FROM, log, [], WORLD_GROUND, true), "a ball-up")
		if w == null:
			return
		w.past_kick = true
		while w.ok() and w.over == "" and w.steps < 1200:
			w.step()
		_check(w.ok(), "it plays: %s" % _said(w))
		ends.append([w.over, _state(w), (w.happenings as Array).size()])
	_check(ends[0] == ends[1], "twice the same: %s %s" % [ends[0][0], ends[1][0]])
