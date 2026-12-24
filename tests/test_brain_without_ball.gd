extends "res://tests/brain_kit.gd"
## The players' brain at a centre ball-up (TODO row 232): where everyone without the ball goes, and why.
## Each man's job from the throw on and what ends it, who goes at the man with the ball and who comes
## out to meet him, a back running with his man, and a mid meeting a loose ball where it will be. The
## shared kit is tests/brain_kit.gd.
## Run through tests/run_brain_without_ball_tests.gd.
## Seeded by design: every ball-up draws from a RandomNumberGenerator seeded per test; no match,
## season or draft is played.

## Step C3: the ball-ups the jobs are read over, and the dead heats with the
## band the home side's wins must land in (four binomial spreads each way).
## Test settings, not football.
const JOB_SEEDS := 30
const BACK_SLOTS := ["FB", "BPL", "BPR", "HBFL", "HBFR", "CB"]
const FORWARD_SLOTS := ["FF", "FPL", "FPR", "HFF", "HFFL", "HFFR"]
const WING_SLOTS := ["WL", "WR"]
## Handballs given to see how many go straight to the tackler.
const STRAYS := 1000
const TACKLE_SEEDS := 100
## The ball-ups the ruck's tap is watched over.
const TAP_SEEDS := 60


func run() -> void:
	failures.clear()
	checks = 0
	_t("_test_a_spill_runs_on_and_nobody_grabs_it_at_once")
	_t("_test_the_ball_out_of_a_tackle_changes_their_jobs")
	_t("_test_the_nearest_man_goes_at_the_holder")
	_t("_test_a_man_in_front_goes_at_him_when_sure_of_him")
	_t("_test_the_nearest_back_goes_at_him_once_the_goal_is_in_range")
	_t("_test_the_ball_just_got_is_worth_less_with_a_man_on_him")
	_t("_test_a_chaser_drops_off_when_a_team_mate_is_sooner")
	_t("_test_a_two_way_runner_backs_up_only_when_he_can_get_there")
	_t("_test_nobody_joins_in_with_nothing_to_bring")
	_t("_test_a_block_holds_a_man_up")
	_t("_test_nobody_blocks_with_the_ball_too_far_off")
	_t("_test_a_man_runs_round_whoever_is_in_his_way")
	_t("_test_no_way_round_a_man_takes_him_further_off")
	_t("_test_a_good_reader_leaves_his_man_for_the_kick")
	_t("_test_a_better_reader_is_right_more_often")
	_t("_test_one_man_at_most_leaves_his_man")
	_t("_test_an_interceptor_goes_first_and_alike_at_every_tier")
	_t("_test_an_interceptor_makes_more_only_of_what_his_going_brings")
	_t("_test_a_man_running_to_help_stays_on_the_ground")
	_t("_test_an_option_stays_near_enough_for_the_handball")
	_t("_test_two_options_are_not_in_the_one_place")
	_t("_test_every_man_his_job_at_the_ball_up")
	_t("_test_the_man_the_tap_is_meant_for_takes_it_on_the_run")
	_t("_test_every_man_has_the_right_man")
	_t("_test_a_new_throw_hands_the_jobs_out_again")
	_t("_test_a_handball_can_go_straight_to_the_tackler")
	_t("_test_own_job_changing_is_new_to_him")
	_t("_test_another_man_to_go_at_is_new_to_him")
	_t("_test_his_own_man_taking_it_is_new_to_all_but_a_tagger")
	_t("_test_a_ruck_helps_by_who_everybody_has_first")
	_t("_test_mid_goes_where_the_ball_will_be")
	_t("_test_the_man_sooner_to_the_drop_goes_for_it")
	_t("_test_a_beaten_man_goes_at_the_man_who_will_have_it")
	_t("_test_going_at_the_man_who_will_have_it_he_goes_on")
	_t("_test_beaten_to_it_every_man_defends")
	_t("_test_he_goes_to_his_man_only_when_theirs_are_likelier_to_have_it")
	_t("_test_a_tagger_is_with_his_man_as_he_takes_it")
	_t("_test_he_keeps_running_for_a_ball_he_will_still_meet")
	_t("_test_he_and_the_ball_get_there_together")
	_t("_test_he_does_not_slow_as_he_takes_it")
	_t("_test_every_job_end_is_known")
	_t("_test_far_off_handball_changes_nothing")
	_t("_test_back_runs_with_his_man")
	_t("_test_jobs_play_the_same_twice")
	print(Ran.line("Brain without the ball", self))


## A spill squirts out of his hands away from the tackler, any way but back through him,
## as fast as spill_pace_mps says on top of the pace the two of them still have together (what they had
## between them as the tackle landed, less what they have pulled up since),
## and nobody gets a hand on it for 0.7 s, however near; then whoever can reach it may.
## Held instead, play is over in that world and no step moves it on.
func _test_a_spill_runs_on_and_nobody_grabs_it_at_once() -> void:
	var bb = _cls("BrainBall")
	if bb == null:
		return
	var from := Vector2(-20.0, 5.0)
	var none := NEXT_TO_NOTHING
	var quick: Array = _d().range_of("spill_pace_mps")
	for ends in ["spill", "ball_up"]:
		# Both run up the ground, he at his own pace and the tackler across at him.
		var there := [[6, from, 50, none, none, none if ends == "spill" else 99], [24, from + Vector2(0.0, 0.9), 50, 50]]
		for k in 3:
			there.append([25 + k, from + Vector2(5.0 + k, -2.0), none, 50])
		var log = _log()
		var w = _tackle_world(6, there, {6: from + Vector2(25.0, 0.0), 24: from + Vector2(25.0, 0.0)}, log)
		if w == null:
			return
		# They are at a run already: too quick to pull up before it comes out.
		for i in [6, 24]:
			(w.men[i]["move"]).set_velocity(Vector2(6.0, 0.0))
		var his := Vector2.ZERO
		var its := Vector2.ZERO
		var landed := Vector2.ZERO
		var out := -1.0
		var taken := -1.0
		for n in 160:
			his = (w.men[6]["move"]).vel
			its = (w.men[24]["move"]).vel
			w.step()
			if landed == Vector2.ZERO and w.is_caught(6):
				landed = w._caught_pace
				_check(landed.distance_to((his + its) * 0.5) < 0.5 and landed.length() > 5.0,
						"the pace they had between them as it landed: %s, they ran at %s and %s" % [str(landed), str(his), str(its)])
				if ends == "ball_up":
					w._pressure[24] = none
				# No handball, even beside a hold as weak as that.
				w._handballing[6] = none * 1e-6
			var kind := str(((w.happenings as Array).back() as Dictionary).get("kind", "")) if not (w.happenings as Array).is_empty() else ""
			if out < 0.0 and kind == ends:
				out = w.now()
				if ends == "spill":
					var both: Vector2 = w._caught_pace
					_check(absf(both.length() - (landed.length() - float(_d().need("braking_limit")) * 0.7)) < STEP_EPS and both.length() > 1.0,
							"they have pulled up for 0.7 s: %.3f m/s left of %.3f" % [both.length(), landed.length()])
					var squirt := Vector2(w.ball.vel.x, w.ball.vel.y) - both
					var off: Vector2 = (w.men[6]["move"]).pos - (w.men[24]["move"]).pos
					_check(squirt.length() > float(quick[0]) - EPS and squirt.length() < float(quick[1]) + EPS and squirt.dot(off) >= -EPS
							and w.ball.vel.z == 0.0 and w.ball.pos.z > 0.7 and w.ball.pos.z < 1.0,
							"it squirts out from his hip, away from the tackler: %s beside their %s, he is %s off him" % [str(w.ball.vel), str(both), str(off)])
			if out >= 0.0 and kind == "gather" and taken < 0.0:
				taken = w.now()
		_check(w.ok() and out > 0.0, "it ends in a %s: %s" % [ends, _said(w)])
		if ends == "spill":
			_check(taken >= out + 0.7 - STEP_EPS, "nobody has a hand on it for 0.7 s: gathered %.3f s after" % (taken - out))
		else:
			var at: float = w.now()
			_check(str(w.over) == "ball-up" and int(w.ball.mode) == bb.Mode.DEAD and at < out + STEP_EPS and taken < 0.0,
					"held, play is over: %s, the clock stays at %.3f" % [str(w.over), at])
			w.step()
			_check(w.now() == at and w.ok(), "and no step moves it on")
			_check(log.rows().filter(func(x): return str(x.get("e", "")) in ["handball", "gather"]).is_empty(),
					"the log has no disposal in it")


## Once it leaves a tackled man's hands the man who was going at him has that job no
## more (jobs.json press, carrier_disposes): while it is loose he does what his position
## does at a loose ball, and once another of theirs has it the man nearest to that one
## goes. Over TACKLE_SEEDS ball-ups, no man is ever pressing one who does not have it
## for longer than a think.
func _test_the_ball_out_of_a_tackle_changes_their_jobs() -> void:
	var bb = _cls("BrainBall")
	if bb == null or _cls("BrainPlayer") == null:
		return
	var two := _sides()
	var bad: Array = []
	var outs := {}
	var next := 0
	for s in TACKLE_SEEDS:
		var w = _whole(_world(_players(two), RUCK_SEED + s, null, two, WORLD_GROUND, true), "the ball out of a tackle")
		if w == null:
			return
		var stale := 0
		var out := false
		for n in 320:
			w.step()
			if not w.ok() or w.over != "":
				break
			var side := (0 if int(w.ball.holder) < 18 else 1) if int(w.ball.mode) == bb.Mode.HELD else -1
			var late: Array = range(36).filter(func(k): return w.job_of(k) == "press" and (side < 0 or (0 if k < 18 else 1) == side))
			stale = stale + 1 if not late.is_empty() else 0
			if stale > w.think_every:
				bad.append("seed %d at %.2f s: %s still going at nobody" % [RUCK_SEED + s, w.now(), str(late)])
				break
			var last := str(((w.happenings as Array).back() as Dictionary)["kind"]) if not (w.happenings as Array).is_empty() else ""
			out = out or last in ["handball", "spill"]
			if out and side >= 0 and last in ["tackle", "broken_tackle"]:
				next += 1
				out = false
		if not w.ok():
			bad.append("seed %d: %s" % [RUCK_SEED + s, _said(w)])
		for h in w.happenings:
			if str(h["kind"]) in ["tackle", "handball", "spill", "ball_up"]:
				outs[str(h["kind"])] = int(outs.get(str(h["kind"]), 0)) + 1
	print("  out of the tackle (%d ball-ups, up to 8 s): %s; the next man with it gone at %d times" % [TACKLE_SEEDS, str(outs), next])
	_check(bad.is_empty() and outs.size() == 4 and next > 0,
			"nobody goes on chasing a man who has not got it, and the next man with it is gone at: %s" % str(bad.slice(0, 3)))


## Once somebody has the ball, the nearest man of the other side goes at him
## (jobs.json press, "one man pressures the carrier while the rest cover"); over
## TACKLE_SEEDS ball-ups somebody always gets a go at him within 3 s of his standing still
## with it, which the test makes him do: he took the tap on the run, so he needs a second or
## two to pull up. How often he is caught is printed, not tested.
func _test_the_nearest_man_goes_at_the_holder() -> void:
	var bb = _cls("BrainBall")
	if bb == null or _cls("BrainPlayer") == null:
		return
	var two := _sides()
	var bad: Array = []
	var caught := 0
	var goes := {}
	var when: Array = []
	var pressing := {}
	for s in TACKLE_SEEDS:
		var w = _whole(_world(_players(two), RUCK_SEED + s, null, two, WORLD_GROUND, true), "going at him")
		if w == null:
			return
		for n in RUCK_MAX_STEPS + roundi(HOLD_WAIT_S / float(w.step_s)):
			w.step()
			if not w.ok() or int(w.ball.mode) == bb.Mode.HELD:
				break
		var h := int(w.ball.holder)
		if h < 0:
			bad.append("seed %d: not held" % (RUCK_SEED + s))
			continue
		_he_stands(w)
		var t0: float = w.now()
		var first := -1.0
		var still := INF
		var got := false
		var most := 0
		for n in 240:
			w.step()
			if int(w.ball.mode) != bb.Mode.HELD or int(w.ball.holder) != h or w.now() - still > 3.0:
				break   # out of his hands: the next holder is another story
			if still == INF and (w.men[h]["move"].vel as Vector2).length() < 0.2:
				still = w.now()
			most = maxi(most, (w.gone_at as Array).size())
			got = got or int(w.caught_by) >= 0
			if first < 0.0 and not (w.gone_at as Array).is_empty():
				first = w.now() - t0
			if n == 14:
				var who := range(36).filter(func(k): return w.job_of(k) == "press")
				pressing[who.size()] = int(pressing.get(who.size(), 0)) + 1
				if who.any(func(k): return (int(k) < 18) == (h < 18)):
					bad.append("seed %d: a team-mate goes at him" % (RUCK_SEED + s))
		if not w.ok() or first < 0.0:
			bad.append("seed %d: nobody got to him in 3 s of his standing still %s" % [RUCK_SEED + s, _said(w)])
			continue
		when.append(first)
		caught += 1 if got else 0
		var g := most
		goes[g] = int(goes.get(g, 0)) + 1
	when.sort()
	print("  the tackle (%d ball-ups, the man with it standing still): first hands on him %.2f s after the gather in the middle, %.2f-%.2f s; caught %d; goes at him %s; men pressing after 0.4 s %s" % [
			when.size(), _median(when), when[0] if not when.is_empty() else NAN, when.back() if not when.is_empty() else NAN,
			caught, str(goes), str(pressing)])
	_check(bad.is_empty() and when.size() == TACKLE_SEEDS and caught > 0 and caught < TACKLE_SEEDS,
			"somebody goes at every man who gathers it, and some break it (%d ball-ups): %s" % [when.size(), str(bad.slice(0, 4))])
	_check(int(pressing.get(1, 0)) > TACKLE_SEEDS / 2, "mostly one man goes at him: %s" % str(pressing))
	# He is suddenly beside another of theirs, who was minding his man, or holding
	# his wing: that one goes.
	var w = _whole(_world(_players(two), RUCK_SEED, null, two, WORLD_GROUND, true), "a new nearest man")
	if w == null:
		return
	for n in RUCK_MAX_STEPS + roundi(HOLD_WAIT_S / float(w.step_s)):
		w.step()
		if not w.ok() or int(w.ball.mode) == bb.Mode.HELD:
			break
	_he_stands(w)
	for n in 20:
		w.step()
	var h := int(w.ball.holder)
	var their := 18 if h < 18 else 0
	var wing := their + _slot_index("WL" if w.job_of(their + _slot_index("WL")) == "wing_hold" else "WR")
	for k in [[their + _slot_index("CB"), "man"], [wing, "wing_hold"]]:
		var before: String = w.job_of(k[0])
		var mv = w.men[h]["move"]
		mv.pos = (w.men[k[0]]["move"]).pos + Vector2(0.0, 2.0)
		mv.set_target(mv.pos)
		for n in 14:
			w.step()
		_check(w.ok() and before == k[1] and w.job_of(k[0]) == "press",
				"the man now nearest goes at him: he had \"%s\", now \"%s\" %s" % [before, w.job_of(k[0]), _said(w)])


## The man with the ball runs at goal with a man of theirs chasing him. A back in front of him, with a
## man of his own to mind, goes at him only when he is very likely to stop him ("he would only attack
## Neale if he could realistically stop him with a high likelihood", DIR-2026-12-22-INTERCEPT):
## running straight at him close by he does, off his mark at once; far enough off for the man with it to answer him, or
## beside his way, he stays. Not once he has had his go; and the chaser goes whenever he does not. A man who already
## has him within 3 m goes at him, whatever man he minds. Nor when the man with it has a team-mate in the clear ahead
## to kick it to, worth more to him than running on: he is about to get rid of it. Both ways round.
func _test_a_man_in_front_goes_at_him_when_sure_of_him() -> void:
	for side in [1, -1]:
		var h := 6 if side == 1 else 24
		var their := 18 if side == 1 else 0
		var back := their + _slot_index("CB")
		var chaser := their + _slot_index("C")
		var out := Vector2(float(side), 0.0)
		var mans: int = _players(_sides())[back]._opposite
		# [what, where he is from the man with it, how fast that man runs, his go had, whether he goes]
		for c in [["3.8 m off, run straight at", out * 3.8, 8.0, false, true],
				["6.5 m off, run straight at, time for him to answer", out * 6.5, 6.0, false, false],
				["20 m off, run straight at", out * 20.0, 8.0, false, false],
				["3.8 m off, the man with it standing", out * 3.8, 0.0, false, false],
				["3 m up and 6 m beside his way", out * 3.0 + Vector2(0.0, 6.0), 8.0, false, false],
				["2.5 m beside him, the man with it standing", Vector2(0.0, 2.5), 0.0, false, true],
				["3.8 m off, run straight at, his go had", out * 3.8, 8.0, true, false],
				["3.8 m off, run straight at, a team-mate clear ahead", out * 3.8, 8.0, false, false, out * 45.0]]:
			var men := [[h, Vector2.ZERO, 70, 60], [chaser, out * -4.0, 70, 60], [back, c[1], 70, 60],
					[mans, out * -30.0 + Vector2(0.0, 10.0), 70, 60]]
			if (c as Array).size() > 5:
				men.append([(0 if side == 1 else 18) + _slot_index("HFFL"), c[5], 70, 60])
			var w = _choice_world(h, men)
			if w == null:
				return
			w.men[h]["move"].set_velocity(out * float(c[2]))
			w.men[chaser]["move"].set_velocity(out * float(c[2]))
			for i in [back, chaser]:
				w._minds[i]._had_go = {back: true} if c[3] else {}
			w._minds[back].job = "man"
			var his := str(w._minds[back].think(back, w.view(back), w.ground, null)["job"])
			var after := str(w._minds[chaser].think(chaser, w.view(chaser), w.ground, null)["job"])
			_check((his == "press") == c[4] and (after == "press" or c[4]), "%s has it, a back %s: he has the job \"%s\", the chaser \"%s\"" % [
					"home" if side == 1 else "away", c[0], his, after])
			if not c[4] or float(c[2]) == 0.0:
				continue
			# From standing he is off his mark at once: none of his run is still to wait for a think later.
			w.men[back]["move"].set_velocity(out * -2.0)
			var waits: float = w._minds[back]._turns_to(w.view(back), back, h)
			_check(waits == 0.0, "%s has it, a back %s is off at once: %.2f s still to wait" % ["home" if side == 1 else "away", c[0], waits])


## The scene for the checks of reading the kick (DIR-2026-12-22-INTERCEPT): the centre of `side` runs
## at goal with it, `from` m from the middle, their centre 4 m behind him; each of `backs` ([their back's
## position, his Reading the play, where his man is, from the middle toward goal and across, and his
## Pressure: next to nothing when not given]) stands goal side of his man;
## everybody else is behind the play. The kick worth most to him is his longest, straight at goal: it
## comes down 51 m on. `chases` is their centre's Pressure. None of the backs has any DNA of his own.
func _read_world(side: int, backs: Array, from := 0.0, chases := NEXT_TO_NOTHING):
	var h := 6 if side == 1 else 24
	var their := 18 if side == 1 else 0
	var out := Vector2(float(side), 0.0)
	var goal: Vector2 = _ground(WORLD_GROUND).goal_centre(side)
	var minds := _players(_sides())
	var there := [[h, out * from, 70, 60, 60, NEXT_TO_NOTHING, {"kicking": 60}], [their + _slot_index("C"), out * (from - 4.0), 70, 60, 50, chases]]
	for b in backs:
		var i := their + _slot_index(b[0])
		var at := Vector2((b[2] as Vector2).x * float(side), (b[2] as Vector2).y)
		there.append([minds[i]._opposite, at, 70, 60, 50, NEXT_TO_NOTHING, {"contested_marking": 50, "kicking": 60}])
		there.append([i, at + (goal - at).normalized() * 0.835, 70, 60, 50, b[3] if (b as Array).size() > 3 else NEXT_TO_NOTHING,
				{"reading_play": b[1], "one_on_one": 60}])
	var w = _choice_world(h, there)
	if w == null:
		return null
	for b in backs:
		var mind = w._minds[their + _slot_index(b[0])]
		var dna = mind.dna_table()
		dna.men[mind._id] = dna._line_of({"id": mind._id, "dna": []})
	for k in 36:
		if not there.any(func(r): return int(r[0]) == k):
			w.men[k]["move"].pos = Vector2((-45.0 if k < 18 else -46.0) * float(side), 24.0 - 2.5 * float(k % 18))
	for i in [h, their + _slot_index("C")]:
		w.men[i]["move"].set_velocity(out * 6.0)
	return w


## The man with it running at goal with it, close enough to kick the goal himself: the nearest back in
## front of him leaves his own man to go at him ("the back weighs it up and leaves his man if that's better
## than leaving Daicos alone", DIR-2026-12-23-IN-RANGE), though he is far from sure to stop him and
## somebody is chasing him already. Not from further out than he can kick it; not when he is about to be run
## down and that back's man, in the clear, would be the better ball; and one goes, not two. He goes on once
## he has gone. A ruck keeps to the other ruck ("he looks to defend his opponent ruckman if the enemy win
## the ball").
func _test_the_nearest_back_goes_at_him_once_the_goal_is_in_range() -> void:
	var near := ["CB", 20, Vector2(10.0, 8.0), 40]
	var next := ["HBFR", 20, Vector2(20.0, -9.0), 40]
	var ruck := ["RUCK", 20, Vector2(10.0, 8.0), 40]
	var clear := ["CB", 20, Vector2(14.0, 0.0), 40]
	# How far behind him the chaser is, how fast he goes and his Pressure.
	var after := [4.0, 6.0, NEXT_TO_NOTHING]
	var quick := [3.0, 9.0, 95]
	# [what, how far he is from the middle, the backs and their men ahead of him, who chases him, who goes]
	for c in [["44.7 m out, a back 10 m on and 8 across", 34.0, [near], after, "CB"],
			["68.7 m out, the same", 10.0, [near], after, ""],
			["a back 20 m on, the chaser nearer", 34.0, [next], after, "HBFR"],
			["two of them", 34.0, [next, near], after, "CB"],
			["about to be run down, the back's man clear ahead", 34.0, [clear], quick, ""],
			["a ruck 10 m on and 8 across", 34.0, [ruck], after, ""]]:
		for side in [1, -1]:
			var from: float = c[1]
			var backs: Array = (c[2] as Array).map(func(b): return [b[0], b[1], Vector2(from, 0.0) + (b[2] as Vector2), b[3]])
			var w = _read_world(side, backs, from, float(c[3][2]))
			if w == null:
				return
			var their := 18 if side == 1 else 0
			var chaser: int = their + _slot_index("C")
			var out := Vector2(float(side), 0.0)
			w.steps = 40   # a second in: he has had his time with it
			w.men[chaser]["move"].pos = out * (from - float(c[3][0]))
			w.men[chaser]["move"].set_velocity(out * float(c[3][1]))
			var goes := []
			for b in backs:
				var i: int = their + _slot_index(b[0])
				if str(w._minds[i].think(i, w.view(i), w.ground, null)["job"]) == "press":
					goes.append(b[0])
			_check(goes == ([] if str(c[4]) == "" else [c[4]]), "%s has it %s: %s goes at him, not %s" % [
					"home" if side == 1 else "away", c[0], str(goes), c[4]])
			if str(c[4]) != "CB":
				continue
			if backs.size() > 1:
				# He has all but got there, so sure of him now: he is still the one who left his man, and nobody else is
				# asked to.
				var i: int = their + _slot_index("CB")
				w.men[i]["move"].pos = out * (from + 2.5)
				w.steps += w.think_every
				var goers: Array = w._minds[i]._goers(w.view(i))
				_check(w._minds[i]._would_go(w.view(i), i, 6 if side == 1 else 24) and int(goers[4]) == i,
						"2.5 m in front of him, he is still the one gone: %d" % int(goers[4]))
				continue
			# Gone, he goes on, though afresh he would stay, the man with it out of range of goal again.
			var i: int = their + _slot_index("CB")
			var h := 6 if side == 1 else 24
			w.men[h]["move"].pos = out * (from - 10.0)
			w.men[h]["move"].vel = Vector2.ZERO
			w.steps += w.think_every
			_check(int(w._minds[i]._goers(w.view(i))[4]) == i, "gone at him, he goes on")
			var gone: Dictionary = (w._minds[i]._shared["out"] as Dictionary).duplicate()
			w._minds[i]._had_go = {i: true}
			w._minds[i]._shared["goes"] = {}
			_check(int(w._minds[i]._goers(w.view(i))[4]) < 0, "once he has had his go at him he is done")
			w._minds[i]._had_go = {}
			var stood: Vector2 = w.men[i]["move"].pos
			w.men[i]["move"].pos = out * (from - 14.0)
			w._minds[i]._shared["out"] = gone
			w._minds[i]._shared["goes"] = {}
			_check(int(w._minds[i]._goers(w.view(i))[4]) < 0, "run past, he is not the one gone at him any more")
			w.men[i]["move"].pos = stood
			w._minds[i]._shared["out"] = {}
			w._minds[i]._shared["goes"] = {}
			_check(int(w._minds[i]._goers(w.view(i))[4]) < 0, "afresh from there he would stay")


## One man goes at the man with the ball while the rest cover (ABC15). A back already chasing him goes back
## to his own man once a team-mate can get to him sooner (jobs.json press, another_sooner), unless
## he is the next soonest and backing that man up is worth more than minding his own: his own is out of
## the runner's range, so nobody is let go, against 8 m from him, in the clear. A team-mate a metre nearer
## who has yet to turn for the runner is not sooner: he has his reaction to spend first. And the man whose own
## man has it goes on at him whoever is sooner, until he has had his go at him.
func _test_a_chaser_drops_off_when_a_team_mate_is_sooner() -> void:
	# [what, who is nearer than he is and how far behind the runner, where his own man is, what he does]
	for c in [["nobody nearer", {}, Vector2(-60.0, 10.0), "press"],
			["one nearer, his own man out of range", {"C": 1.0}, Vector2(-60.0, 10.0), "press"],
			["one nearer, his own man in the clear beside the runner", {"C": 1.0}, Vector2(0.0, 8.0), "man"],
			["one a metre nearer who has yet to turn for him, the same", {"C": 3.0}, Vector2(0.0, 8.0), "press"],
			["two nearer", {"C": 1.0, "IL": 2.0}, Vector2(-60.0, 10.0), "man"]]:
		for side in [1, -1]:
			var w = _read_world(side, [["HBFL", 20, Vector2(-60.0, 10.0), 40]])
			if w == null:
				return
			var their := 18 if side == 1 else 0
			var out := Vector2(float(side), 0.0)
			var back: int = their + _slot_index("HBFL")
			w.steps = 40   # a second in: he has had his time with it
			for b in [[back, 4.0], [their + _slot_index("C"), 8.0]]:
				w.men[b[0]]["move"].pos = -out * float(b[1])
				w.men[b[0]]["move"].set_velocity(out * 6.0)
			_check(str(w._minds[back].think(back, w.view(back), w.ground, null)["job"]) == "press", "4 m behind him, he goes at him")
			for slot in c[1]:
				w.men[their + _slot_index(slot)]["move"].pos = -out * float(c[1][slot])
				w.men[their + _slot_index(slot)]["move"].set_velocity(out * 6.0)
			w.men[w._minds[back]._opposite]["move"].pos = out * (c[2] as Vector2).x + Vector2(0.0, (c[2] as Vector2).y)
			w.steps += w.think_every
			var says: Dictionary = w._minds[back].think(back, w.view(back), w.ground, null)
			_check(str(says["job"]) == str(c[3]), "%s has it, %s: \"%s\" (%s), not \"%s\"" % [
					"home" if side == 1 else "away", c[0], says["job"], says["why"], c[3]])
	for side in [1, -1]:
		var w = _read_world(side, [["HBFL", 20, Vector2(-60.0, 10.0), 40]])
		if w == null:
			return
		var their := 18 if side == 1 else 0
		var own: int = their + _slot_index("C")
		w.steps = 40
		for b in [["IL", 1.0], ["IR", 2.0]]:
			w.men[their + _slot_index(b[0])]["move"].pos = Vector2(-float(side) * float(b[1]), 0.0)
			w.men[their + _slot_index(b[0])]["move"].set_velocity(Vector2(float(side) * 6.0, 0.0))
		var jobs: Array = []
		for had in [{}, {own: true}]:
			w._minds[own]._had_go = had
			w._minds[own]._shared["goes"] = {}
			jobs.append(str(w._minds[own].think(own, w.view(own), w.ground, null)["job"]))
		_check(int(w._minds[own]._opposite) == (6 if side == 1 else 24) and jobs == ["press", "man"],
				"%s has it, two nearer: the man whose own man he is, then once he has had his go: %s" % ["home" if side == 1 else "away", str(jobs)])
		# What a team-mate has to spend before he can turn for him: what is left of his 0.7 s at the first look after
		# the gather, all of it for a change of mind later on, nothing standing still or once he is on his way.
		var i: int = their + _slot_index("IL")
		var h := 6 if side == 1 else 24
		var m = w._minds[own]
		var left: Array = []
		for c in [[0.1, false, 6.0], [0.5, false, 6.0], [0.5, false, 0.0], [0.5, true, 6.0]]:
			m._shared["on"][i] = h if c[1] else -1
			m._any_got_at = w.view(own).t - float(c[0])
			w.men[i]["move"].vel = Vector2(float(side) * float(c[2]), 0.0)
			left.append(snappedf(m._turns_to(w.view(own), i, h), 0.001))
		_check(range(4).all(func(n): return is_equal_approx(left[n], [0.6, 0.7, 0.0, 0.0][n])), "before he can turn for him: %s s" % str(left))


## Nobody joins in at a loose ball for next to nothing (BrainPlayer._loose_ball): with a team-mate sooner to it, a
## man 20 or 40 m behind the play neither goes in after it nor sets off to put his body in the way, however strong
## his DNA's pull to either: he does as anyone does, and runs to be the option. Nor does a man 7 m to the side of the
## opponent's way to it try to block him, whatever the pull. Beside his team-mate he goes in when their man would be there as soon, and
## runs to be the option when the ball is his team-mate's. Right in their man's way he blocks him, whatever his DNA;
## a step to the side of it only a man whose DNA leans to it does.
func _test_nobody_joins_in_with_nothing_to_bring() -> void:
	# [where he is from the ball, how far off it their man is, how strong his DNA's pull to going in and to blocking
	# are, what he does]
	for c in [[Vector2(-20.0, 0.0), 3.2, 1.0, 1.0, "support"], [Vector2(-20.0, 0.0), 3.2, 100.0, 100.0, "support"],
			[Vector2(-40.0, 0.0), 3.2, 1.0, 1.0, "support"], [Vector2(-40.0, 0.0), 3.2, 100.0, 100.0, "support"],
			[Vector2(3.0, 7.0), 4.0, 1.0, 1000.0, "support"], [Vector2(-3.0, 1.2), 2.8, 1.0, 1.0, "contest"],
			[Vector2(-3.0, 1.2), 4.0, 1.0, 1.0, "support"], [Vector2(3.4, 0.0), 4.0, 1.0, 1.0, "block"],
			[Vector2(3.5, 0.8), 4.0, 1.0, 1.0, "support"], [Vector2(3.5, 0.8), 4.0, 1.0, 5.0, "block"]]:
		for side in [1, -1]:
			var own := 0 if side == 1 else 18
			var way := Vector2(float(side), 1.0)
			var me := own + _slot_index("IL")
			var w = _after_the_hit([[own + _slot_index("C"), Vector2(-3.0, 0.0) * way], [18 - own + _slot_index("C"), Vector2(c[1], 0.0) * way],
					[me, (c[0] as Vector2) * way]])
			if w == null:
				return
			w.ball.roll(Vector2.ZERO, Vector2(0.01, 0.0))
			var m = w._minds[me]
			var table = m.dna_table()
			for dna in ["Contested Bull", "Two Way Runner"]:
				table.men[m._id]["dna"][dna] = true
			table.pulls["Contested Bull/goes in"] = c[2]
			table.pulls["Two Way Runner/blocks"] = c[3]
			var dice := RandomNumberGenerator.new()
			dice.seed = WORLD_SEED
			var out: Dictionary = m.think(me, w.view(me), w.ground, dice)
			var does := "block" if m._blocking else str(out.get("job", ""))
			_check(m._gets_there_first(w.view(me), side) == own + _slot_index("C") and does == c[4],
					"%s, %s from the ball, their man %.1f m off it, with pulls of %.0f and %.0f: %s (%s)" % ["home" if side == 1 else "away",
					str(c[0]), c[1], c[2], c[3], does, m.why])


## A block holds a man up (BrainPlayer._ways_to_block): with their man going for a ball lying still and a team-mate going
## for it too, a man whose DNA leans to it, just ahead of their man and 0.4 m to the side of his way, gets in front of him
## and leans back into him, and he is a second or more later within reach of the ball than with nobody there, if he
## gets there at all in 5 s; the team-mate has it all the same. In his way from the start, a man with no such DNA
## holds him up as well.
func _test_a_block_holds_a_man_up() -> void:
	var c := _slot_index("C")
	var me := _slot_index("IL")
	# [how far off the ball their man is, how far ahead of him the blocker is and how far to the side, his DNA's
	# pull, how much later their man must be]
	for row in [[4.0, 0.6, 0.4, 100.0, 1.0], [5.5, 1.2, 0.4, 100.0, 1.0], [4.0, 0.6, 0.0, 1.0, 0.2], [5.5, 0.6, 0.0, 1.0, 0.2]]:
		var free := 0.0
		for blocks in [false, true]:
			var at := Vector2(float(row[0]) - float(row[1]), row[2]) if blocks else Vector2(-40.0, 30.0)
			var w = _after_the_hit([[c, Vector2(-3.0, 0.0)], [18 + c, Vector2(row[0], 0.0)], [me, at]])
			if w == null:
				return
			w.ball.roll(Vector2.ZERO, Vector2(0.01, 0.0))
			var plan := PlanMind.new()
			for k in 36:
				if not k in [c, 18 + c, me] or (k == me and not blocks):
					w._minds[k] = plan
			if blocks and float(row[3]) != 1.0:
				var table = w._minds[me].dna_table()
				table.men[w._minds[me]._id]["dna"]["Two Way Runner"] = true
				table.pulls["Two Way Runner/blocks"] = row[3]
			# His team-mate takes the ball where it lies and does not tap it on past them.
			var hits = w._minds[c]._most
			w._minds[c]._most = 0.0
			var there := -1.0
			var who := -1
			while w.now() < 5.0 and w.ok() and w.over == "" and there < 0.0:
				w.step()
				if who < 0 and w._holder >= 0:
					who = w._holder
					w._minds[c]._most = hits
				# Where it lay, or in the hands of the man who has it.
				if w._pos(18 + c).distance_to(w._pos(who) if who >= 0 else Vector2.ZERO) < 0.9 or who == 18 + c:
					there = w.now()
			if not blocks:
				free = there
				_check(free > 0.0, "with nobody in his way he gets there: %.2f s" % free)
			else:
				_check(w.ok() and who == c and (there < 0.0 or there >= free + float(row[4])),
						"their man %.1f m off it, a blocker %.1f m ahead and %.1f to the side: there after %.2f s, %.2f with nobody there; man %d has it %s" % [
						row[0], row[1], row[2], there, free, who, str(w.problems)])


## A man may shepherd only "provided that the football is no more than five metres away from the Player" (Law 18.3.4, 2026),
## and that is where the ball is as the two of them meet, not where it will come down: right in that man's way, 3 m from where
## it lands, he may not hold him up there with it still 6 m or more off, lobbed in from 12 m or from 3 m the other side. The only
## places he has are the ones that man gets to once it is near enough, fewer the further it comes.
## (BrainPlayer._ways_to_block)
func _test_nobody_blocks_with_the_ball_too_far_off() -> void:
	var c := _slot_index("C")
	var me := _slot_index("IL")
	var had: Array = []
	for far: float in [12.0, 3.0]:
		var w = _after_the_hit([[c, Vector2(-1.0, 3.0)], [18 + c, Vector2(4.0, 0.0)], [me, Vector2(3.2, 0.0)]])
		if w == null:
			return
		w.men[18 + c]["move"].set_velocity(Vector2(-5.0, 0.0))
		# It lands at the middle 1.2 s from now.
		var falls := 1.2
		w.ball.launch(Vector3(-far, 0.0, 2.0), Vector3(far / falls, 0.0, 0.5 * float(_d().number("gravity_mps2")) * falls - 2.0 / falls))
		var m = w._minds[me]
		m.think(me, w.view(me), w.ground, null)
		var theirs: Dictionary = m._gets_to(w.view(me), 18 + c)
		var ways: Array = m._ways_to_block(w.view(me), 18 + c, theirs, INF)
		var worst := 0.0
		for way in ways:
			var run: float = (way["at"] as Vector2).distance_to(Vector2(4.0, 0.0)) - 0.44
			var t := BrainMovement.secs_on(5.0, run, w.men[18 + c]["move"].top, float(m._taus[18 + c]))
			worst = maxf(worst, (way["at"] as Vector2).distance_to(Vector2(-far + far * minf(t, falls) / falls, 0.0)))
		had.append(ways.size())
		_check(worst <= 5.0 + STEP_EPS and ways.all(func(way): return (way["at"] as Vector2).x < 2.7),
				"lobbed in from %.0f m: %d places, the ball at most %.2f m from him as they meet: %s" % [far, ways.size(), worst, str(ways)])
	_check(int(had[0]) < int(had[1]) and int(had[1]) > 1, "fewer places the further it comes: %s" % str(had))


## A Two Way Runner's DNA makes more of what backing up the tackle can bring, and of nothing else
## (BrainPlayer._backs_up): on his way to the runner and close enough behind him to get a hand on him, with a
## team-mate nearer, he goes in where the same man without the pull stays on his man; 22 m behind, where nobody
## could get there in time, he does as anyone does, however strong the pull. A man whose own man is out of the
## play, too far off for a kick, leaves nothing behind and goes in without any pull; but not from 22 m behind,
## with next to no chance of getting there: that is not backing up a tackle. What he has to be in time for is the
## first man's go: with that man 6 m behind the runner, he goes from a metre and a half behind him, not from 8 m
## behind him; and nobody goes with a man who will not catch the runner himself in as long as a run is looked at.
func _test_a_two_way_runner_backs_up_only_when_he_can_get_there() -> void:
	# [how far behind the runner he is, the pull, where his own man is from the runner, whether he backs up, how far behind
	# the runner the first man is]
	var clear := Vector2(0.0, 8.0)
	var out_of_it := Vector2(-70.0, 8.0)
	for c in [[1.5, 1.0, clear, false, 1.0], [1.5, 100.0, clear, true, 1.0], [22.0, 1.0, clear, false, 1.0],
			[22.0, 100.0, clear, false, 1.0], [1.5, 1.0, out_of_it, true, 1.0], [22.0, 1.0, out_of_it, false, 1.0],
			[22.0, 100.0, out_of_it, false, 1.0], [7.5, 1.0, out_of_it, true, 6.0], [14.0, 100.0, out_of_it, false, 6.0],
			[21.5, 100.0, out_of_it, false, 20.0]]:
		for side in [1, -1]:
			var w = _read_world(side, [["HBFL", 20, Vector2(-60.0, 10.0), 40]])
			if w == null:
				return
			var their := 18 if side == 1 else 0
			var out := Vector2(float(side), 0.0)
			var back: int = their + _slot_index("HBFL")
			var m = w._minds[back]
			var table = m.dna_table()
			table.men[m._id]["dna"]["Two Way Runner"] = true
			table.pulls["Two Way Runner/backs up"] = c[1]
			w.steps = 40   # a second in: the man with it has had his time with it
			for b in [[back, c[0]], [their + _slot_index("C"), c[4]]]:
				w.men[b[0]]["move"].pos = -out * float(b[1])
				w.men[b[0]]["move"].set_velocity(out * 6.0)
			w.men[m._opposite]["move"].pos = Vector2((c[2] as Vector2).x * float(side), (c[2] as Vector2).y)
			for i in [back, their + _slot_index("C")]:
				m._shared["on"][i] = 6 if side == 1 else 24
			m.think(back, w.view(back), w.ground, null)
			var goes: bool = m._backs_up(w.view(back))
			_check(int(m._goers(w.view(back))[2]) == back and goes == c[3],
					"%s has it, the first man %.1f m behind him, he %.1f with a pull of %.0f, his own man %.0f m from the ball: backs up %s" % [
					"home" if side == 1 else "away", c[4], c[0], c[1], (c[2] as Vector2).length(), goes])
	# The runner 99 m from the goal he attacks, a quarter of a second after he got it: his side would be no worse off held
	# there. But he has had his chance once he is away from the first man, so held by the second he gives up a free
	# kick in front of goal, and with his own man far out of the runner's kick anyone goes in for that.
	for side in [1, -1]:
		var w = _read_world(side, [["HBFL", 20, Vector2(60.0, 10.0), 40]], -20.0)
		if w == null:
			return
		var their := 18 if side == 1 else 0
		var out := Vector2(float(side), 0.0)
		var back: int = their + _slot_index("HBFL")
		var m = w._minds[back]
		w.steps = 10
		for b in [[back, 1.5], [their + _slot_index("C"), 1.0]]:
			w.men[b[0]]["move"].pos = out * (-20.0 - float(b[1]))
			w.men[b[0]]["move"].set_velocity(out * 6.0)
		m.think(back, w.view(back), w.ground, null)
		var v = w.view(back)
		var hard: float = m._theirs("hard", v.pos_of(v.ball_holder))
		_check(hard < 0.0 and int(m._goers(v)[2]) == back and m._backs_up(v),
				"%s has it 99 m out (worth %.2f to them), 1.5 m behind him: he backs up the tackle for the free kick" % [
				"home" if side == 1 else "away", hard])


## A man running somewhere goes round whoever is in his way, not into him (BrainPlayer._go_round): from a stand with a
## man right in front of him, as a back leaving his own man has; at a run, with one standing on his line or cutting
## across it. Going at the man with the ball he loses no more pace in a step than a man can brake by, and gets to
## him within a quarter second (a test setting) of when he would with nobody between them. The man he goes at is not
## in his way: he runs straight at him. A man with his eyes on a loose ball runs straight at it, their ruck standing
## 3 m in front of him, and goes round him only when a step from touching him.
func _test_a_man_runs_round_whoever_is_in_his_way() -> void:
	var d = _d()
	if d == null:
		return
	# [how it looks, 1 for a home man or -1, his pace as he sees him, how far in front of him that man is, how far off
	# his line, how fast he cuts across it, how far off the man with the ball stands]
	for c in [["right in front of him as he sets off", 1, 0.0, 0.84, 0.05, 0.0, 12.0],
			["on his line at a run", -1, 7.0, 9.0, 0.1, 0.0, 16.0], ["cutting across him", 1, 6.0, 8.0, -3.75, 4.0, 16.0],
			["cutting across him a little later", -1, 6.0, 8.0, -4.0, 4.0, 16.0]]:
		var has := 6 if int(c[1]) == 1 else 24
		var him := 30 - has
		var in_way := 8 if int(c[1]) == 1 else 26
		var out := Vector2(-float(c[1]), 0.0)
		var there := [-1.0, -1.0]
		var lost := 0.0
		# With nobody in his way first (that man stands 20 m off to the side), then with him.
		for n in 2:
			var stands := out * float(c[3]) + Vector2(0.0, float(c[4]) if n == 1 else 20.0)
			var w = _choice_world(has, [[has, out * float(c[6]), 70, 60], [him, Vector2.ZERO, 70, 60, 50, 60], [in_way, stands, 70, 60]])
			if w == null:
				return
			# Everybody else does as he is told: the man with it stands there, the one in the way stands or runs across.
			var plan := PlanMind.new()
			plan.targets[in_way] = stands + Vector2(0.0, 30.0 if float(c[5]) > 0.0 else 0.0)
			for k in 36:
				if k != him:
					w._minds[k] = plan
			w._holder = has
			w.happen("gather", has)
			var mv = w.men[him]["move"]
			mv.set_velocity(out * float(c[2]))
			# At a run he is already on his way to where the man with it stands.
			if float(c[2]) > 0.0:
				mv.set_target(out * float(c[6]))
			w.men[in_way]["move"].top = maxf(float(c[5]), 0.1)
			w.men[in_way]["move"].set_velocity(Vector2(0.0, float(c[5])))
			lost = 0.0
			while w.ok() and w.now() < 4.0 and there[n] < 0.0:
				var was: float = (mv.vel as Vector2).length()
				w.step()
				if (mv.pos as Vector2).distance_to(w.men[has]["move"].pos) <= 1.0:
					there[n] = w.now()
				else:
					lost = maxf(lost, was - (mv.vel as Vector2).length())
			_check(w.ok(), "a man %s: the world runs %s" % [c[0], str(w.problems)])
		_check(there[0] > 0.0 and there[1] > 0.0 and there[1] <= there[0] + 0.25 and lost <= float(d.number("braking_limit")) * 0.025 + STEP_EPS,
				"a man %s: he loses %.2f m/s in a step at most and gets to the man with it at %.2f s, with nobody there %.2f" % [
				c[0], lost, there[1], there[0]])
	# The man he goes at, 3 m in front of him and running on: he goes straight at him, not past his shoulder.
	for side in [1, -1]:
		var has := 6 if side == 1 else 24
		var him := 30 - has
		var out := Vector2(-float(side), 0.0)
		var w = _choice_world(has, [[has, out * 3.0, 70, 60], [him, Vector2.ZERO, 70, 60, 50, 60]])
		if w == null:
			return
		w.men[has]["move"].set_velocity(out * 3.0)
		w.men[him]["move"].set_velocity(out * 6.0)
		var goes: Dictionary = w._minds[him].think(him, w.view(him), w.ground, null)
		_check(str(goes.get("job", "")) == "press" and (goes["target"] as Vector2).distance_to(out * 3.0) < STEP_EPS,
				"the man with it 3 m in front of him: he goes at him, who is at %s: %s, to %s" % [str(out * 3.0), str(goes.get("job", "")), str(goes["target"])])
	# [how far in front of him their ruck stands, whether he goes round him]
	for c in [[3.0, false], [0.6, true]]:
		var me := _slot_index("C")
		var w = _after_the_hit([[me, Vector2(-6.0, 0.0)], [18 + _slot_index("RUCK"), Vector2(-6.0 + float(c[0]), 0.1)]])
		if w == null:
			return
		w.ball.roll(Vector2.ZERO, Vector2(0.01, 0.0))
		w.men[me]["move"].set_velocity(Vector2(5.0, 0.0))
		var goes: Dictionary = w._minds[me].think(me, w.view(me), w.ground, null)
		var turns := absf(((goes["target"] as Vector2) - Vector2(-6.0, 0.0)).angle())
		_check(str(goes.get("job", "")) == "contest" and (turns > 0.2 if c[1] else turns < 0.01),
				"after the loose ball with their ruck %.1f m in front of him: %s, he turns %.3f off it" % [c[0], str(goes.get("job", "")), turns])


## Going round a man never takes him further from where he is going: whatever pace he is at, wherever that man is
## within three metres and whichever way that man goes, he turns square across at the most (BrainPlayer._go_round).
## With that man crossing too fast for him to get past on either side he keeps going: a man stood still or at a walk was sent back
## the way he came by one jogging across right in front of him.
func _test_no_way_round_a_man_takes_him_further_off() -> void:
	for side in [1, -1]:
		var me := _slot_index("HBFL") + (0 if side == 1 else 18)
		var other := _slot_index("C") + (18 if side == 1 else 0)
		var w = _choice_world(other, [[me, Vector2.ZERO, 70, 50], [other, Vector2(3.0, 0.0), 70, 50]])
		if w == null:
			return
		var m = w._minds[me]
		var on := Vector2(float(side), 0.0)
		var goes := on * 12.0
		var asked := 0
		var turned := 0
		var worst := 0.0
		var at := ""
		for pace in [0.0, 1.0, 3.0, 6.0]:
			w.men[me]["move"].set_velocity(on * pace)
			for far in [0.45, 0.5, 0.7, 1.5, 3.0]:
				for off in [-80, -45, -15, 0, 15, 45, 80]:
					for his in 25:
						w.men[other]["move"].pos = on.rotated(deg_to_rad(off)) * far
						w.men[other]["move"].set_velocity(Vector2(float(his % 5) - 2.0, float(floori(his / 5.0)) - 2.0) * 2.0)
						for on_ball in [false, true]:
							var out := {"target": goes}
							m._go_round(w.view(me), Vector2.ZERO, out, on_ball)
							asked += 1
							var by: float = rad_to_deg(absf(on.angle_to(out["target"])))
							turned += 1 if by > 0.1 else 0
							if by > worst:
								worst = by
								at = "at %.0f m/s, that man %.2f m off at %d degrees going %s" % [pace, far, off, str(w.men[other]["move"].vel)]
		_check(worst < 90.1 and turned * 20 > asked, "%s: %d looks, he turns in %d, by %.1f degrees at most (%s)" % [
				"up the ground" if side == 1 else "down it", asked, turned, worst, at])
		# Right in front of him as he sets off, crossing at a jog: he goes on, and does not turn back.
		for c in [[0.0, 0.46, Vector2(-1.0, 2.0)], [1.0, 0.5, Vector2(-2.0, 1.0)]]:
			w.men[me]["move"].set_velocity(on * float(c[0]))
			w.men[other]["move"].pos = on * float(c[1])
			w.men[other]["move"].set_velocity((c[2] as Vector2) * Vector2(float(side), 1.0))
			var out := {"target": goes}
			m._go_round(w.view(me), Vector2.ZERO, out, false)
			_check((out["target"] as Vector2).distance_to(goes) < STEP_EPS, "at %.0f m/s, a man %.2f m in front of him going %s: he keeps going: to %s" % [
					c[0], c[1], str(w.men[other]["move"].vel), str(out["target"])])
		# One cutting across from his right quicker than he can run: no getting past him on the left, where he is going, so he goes
		# behind him, though turning left would turn him less.
		w.men[me]["move"].set_velocity(on * 2.0)
		w.men[other]["move"].pos = Vector2(0.2 * float(side), -2.0)
		w.men[other]["move"].set_velocity(Vector2(2.5 * float(side), 5.0))
		var behind := {"target": goes}
		m._go_round(w.view(me), Vector2.ZERO, behind, false)
		_check((behind["target"] as Vector2).y < -1.0, "a quicker man cutting across from the side: he goes behind him, to %s" % str(behind["target"]))
	# Stood right up against a man who is not moving he can still step square across to get round him.
	var w2 = _choice_world(24, [[3, Vector2.ZERO, 70, 50], [24, Vector2(0.44, 0.0), 70, 50]])
	if w2 == null:
		return
	var aside := {"target": Vector2(12.0, 0.0)}
	w2._minds[3]._go_round(w2.view(3), Vector2.ZERO, aside, false)
	_check(absf((aside["target"] as Vector2).x) < 0.1 and absf(absf((aside["target"] as Vector2).y) - 12.0) < 0.1,
			"against a man stood still he steps square across: to %s" % str(aside["target"]))


## What the ball in a man's hands is worth to his side counts his being caught before he can do anything with it:
## a man on him as he gets it takes his share of the tackle off it (BrainPlayer._worth_to_him), and nothing
## once he has had his 0.7 s.
func _test_the_ball_just_got_is_worth_less_with_a_man_on_him() -> void:
	var w = _choice_world(6, [[6, Vector2(50.0, 0.0), 70, 60], [24, Vector2(50.5, 0.0), 70, 60, 50, 90]])
	if w == null:
		return
	var m = w._minds[24]
	m.think(24, w.view(24), w.ground, null)
	m._change_ends()
	var best := 10.0   # more than any run is worth
	var alone: float = m._worth_to_him(w.view(24), 6, best, {})
	var caught: float = m._worth_to_him(w.view(24), 6, best, {24: 0.0})
	var holds := 90.0 / (90.0 + 60.0)
	_check(is_equal_approx(alone, best), "with nobody after him it is worth all of it: %.3f" % alone)
	_check(absf(caught - best * (1.0 - holds)) < 0.1 * best * holds, "with a man on him, %.2f of it is gone: %.3f of %.1f" % [holds, caught, best])
	w.steps = 40
	var free: float = m._worth_to_him(w.view(24), 6, best, {24: 0.0})
	_check(is_equal_approx(free, best), "once he has had his time with it he does it now: %.3f" % free)


## A back whose man is out of the kicker's range, 26 m from where the long kick will come down, leaves
## him to cut it off when he reads the play well ("if Howes is a good interceptor he will attempt to
## read where Neale is intending to pass and try to intercept it") and stays on him when he does
## not ("if hes not a good interceptor he will just try to sure up Morris"): not at 58, the league's
## middle back, or less; and nobody goes less far for reading it better. However well he reads it he stays
## when the kick is to his own man, when his man, left alone, would be the better kick, and when the man
## with it is in range of goal: nobody cuts off a shot.
func _test_a_good_reader_leaves_his_man_for_the_kick() -> void:
	for side in [1, -1]:
		var their := 18 if side == 1 else 0
		var back := their + _slot_index("HBFL")
		var out := Vector2(float(side), 0.0)
		var far := Vector2(62.0, -24.0)
		var goes: Array = []
		for reads in [20, 40, 58, 59, 75, 95]:
			var w = _read_world(side, [["HBFL", reads, far]])
			if w == null:
				return
			var says: Dictionary = w._minds[back].think(back, w.view(back), w.ground, null)
			var off: float = (says["target"] as Vector2).distance_to(w.men[w._minds[back]._opposite]["move"].pos)
			goes.append([reads, str(says["job"]), snappedf(off, 0.1)])
			if str(says["job"]) == "intercept":
				var fall := out * 51.0
				_check((says["target"] as Vector2).distance_to(fall) < Vector2(far.x * float(side), far.y).distance_to(fall) - 4.0,
						"reading the play %d he goes toward where it comes down: %s" % [reads, str(says["target"])])
		var jobs := goes.map(func(x): return x[1])
		var metres := goes.map(func(x): return x[2])
		var sorted := metres.duplicate()
		sorted.sort()
		_check(jobs == ["man", "man", "man", "intercept", "intercept", "intercept"] and metres == sorted,
				"%s has it: [Reading the play, his job, m off his man] %s" % ["home" if side == 1 else "away", str(goes)])
		var mans: int = _players(_sides())[back]._opposite
		for c in [["the kick is to his own man", Vector2(44.0, 0.0), 0.0, mans], ["his man would be the better kick, left alone", Vector2(28.0, 0.0), 0.0, -1],
				["the goal is in the kicker's range", Vector2(69.0, -26.0), 30.0, -1]]:
			var w = _read_world(side, [["HBFL", 95, c[1]]], c[2])
			if w == null:
				return
			var says: Dictionary = w._minds[back].think(back, w.view(back), w.ground, null)
			var to := int(w._minds[back]._read(w.view(back))["to"])
			# With the goal in range he may go at the man with it (_test_the_nearest_back_goes_at_him_once_the_goal_is_in_range).
			_check(str(says["job"]) != "intercept" and (str(says["job"]) == "man" or c[2] > 0.0) and to == c[3],
					"%s: he does not leave his man for the kick, \"%s\" (%s), the kick to %d" % [c[0], says["job"], says["why"], to])
		# His man 14 m off where the kick comes down: from a few metres off him he is in time for it and still near him, so that is as
		# far as he goes.
		var near = _read_world(side, [["HBFL", 80, Vector2(64.6, -13.1)]], 7.7)
		if near == null:
			return
		var part: Dictionary = near._minds[back].think(back, near.view(back), near.ground, null)
		var gone: float = (part["target"] as Vector2).distance_to(near.men[mans]["move"].pos)
		_check(str(part["job"]) == "intercept" and gone > 2.0 and gone < 8.0, "he goes only as far as pays: \"%s\", %.1f m off his man" % [part["job"], gone])


## How often a back is right about whom a kick is meant for goes by his own Reading the play (body.json read_pass, ROCA11):
## the shares found at the two ratings they are for, more for every point better, and never certain.
func _test_a_better_reader_is_right_more_often() -> void:
	var minds = _players(_sides())
	var d = _d()
	if minds.is_empty() or d == null:
		return
	var share: Array = d.need_range("read_pass_share")
	var rating: Array = d.need_range("read_pass_rating")
	for j in 2:
		_check(is_equal_approx(minds[0]._reads_right(float(rating[j])), float(share[j])), "reading the play %d he is right %.3f of the time, not %.2f" % [
				rating[j], minds[0]._reads_right(float(rating[j])), share[j]])
	var all := range(0, 100).map(func(r): return minds[0]._reads_right(float(r)))
	var better := range(1, 100).all(func(r): return float(all[r]) > float(all[r - 1]))
	_check(better and float(all[0]) >= 0.0 and float(all[99]) < 1.0, "from %.2f at 0 to %.2f at 99, more for every point: %s" % [all[0], all[99], better])


## Of two backs who would both leave their men for the same kick, one goes, the one it gains the most
## by, and the other stays on his man; and he goes on with it when their men move so that the other would
## now gain the more, so they do not swap to and fro. When the ball changes hands he is done.
func _test_one_man_at_most_leaves_his_man() -> void:
	# Where a back gains the more by leaving his man for the kick that comes down 51 m on, and where the
	# less, each across from the middle.
	var good := 22.0
	var worse := 30.0
	for side in [1, -1]:
		var their := 18 if side == 1 else 0
		var left := their + _slot_index("HBFL")
		var right := their + _slot_index("HBFR")
		var who := "home has it" if side == 1 else "away has it"
		for one in [left, right]:
			var other: int = right if one == left else left
			var goes := ["intercept", "man"] if one == left else ["man", "intercept"]
			var swaps := ["man", "intercept"] if one == left else ["intercept", "man"]
			var before := [Vector2(62.0, -(good if one == left else worse)), Vector2(62.0, good if one == right else worse)]
			var after := [Vector2(62.0, -(worse if one == left else good)), Vector2(62.0, worse if one == right else good)]
			var w = _read_world(side, [["HBFL", 85, before[0]], ["HBFR", 85, before[1]]])
			var afresh = _read_world(side, [["HBFL", 85, after[0]], ["HBFR", 85, after[1]]])
			if w == null or afresh == null:
				return
			var jobs := [left, right].map(func(i): return str(w._minds[i].think(i, w.view(i), w.ground, null)["job"]))
			_check(jobs == goes, "%s: the one it gains the more by goes, the other stays: %s" % [who, str(jobs)])
			# Their men move so that afresh the other would be the one to go.
			jobs = [left, right].map(func(i): return str(afresh._minds[i].think(i, afresh.view(i), afresh.ground, null)["job"]))
			_check(jobs == swaps, "%s: their men the other way about, the other goes: %s" % [who, str(jobs)])
			for i in [left, right]:
				var at: Vector2 = after[0] if i == left else after[1]
				w.men[w._minds[i]._opposite]["move"].pos = Vector2(at.x * float(side), at.y)
			w.steps += w.think_every
			jobs = [left, right].map(func(i): return str(w._minds[i].think(i, w.view(i), w.ground, null)["job"]))
			_check(jobs == goes, "%s: the one already going goes on with it: %s" % [who, str(jobs)])
			_hand_ball(w, one)
			w.steps += w.think_every
			var says: Dictionary = w._minds[one].think(one, w.view(one), w.ground, null)
			_check(str(says["job"]) != "intercept", "%s: he has it himself, and is done with the kick: \"%s\"" % [who, says["job"]])
			_check(str(w._minds[other].think(other, w.view(other), w.ground, null)["job"]) != "intercept", "%s: and so is the other" % who)
		# A third is going at the man with it, who could kick the goal but has a better kick to a man in the clear: that one is not
		# counted on to cut the kick off as well, so another goes for it.
		var third := their + _slot_index("CB")
		var open = _read_world(side, [["HBFL", 72, Vector2(65.7, -3.1)], ["HBFR", 69, Vector2(59.9, -5.9)], ["CB", 93, Vector2(52.2, -4.2), 23]], 29.2)
		if open == null:
			return
		open.men[left]["move"].pos = Vector2(71.2 * float(side), -2.8)
		open.men[their + _slot_index("C")]["move"].pos = Vector2(19.8 * float(side), 0.0)
		var three := [left, right, third].map(func(i): return str(open._minds[i].think(i, open.view(i), open.ground, null)["job"]))
		_check(three == ["man", "intercept", "press"], "%s: one goes at him, another for his kick: %s" % [who, str(three)])


## An Interceptor goes for the kick ahead of a team-mate who reads the play as well and is better placed: his
## DNA's pull, and nothing else about him. And every tier does it the same amount ("i think locked bronze
## through to legend all do it the same amount, one is just better than another at it",
## DIR-2026-12-17-DNA-SAME): a Legend's boost sends him no further off his man than a locked Bronze goes. Each
## of his Interceptors is a good interceptor, whatever he reads: a man who reads the play at 47, the lowest of
## them (Alix Tauru), goes with the DNA, a locked Bronze too, and stays on his man without it.
func _test_an_interceptor_goes_first_and_alike_at_every_tier() -> void:
	var dna = _cls("BrainDNA")
	var rules = _cls("BrainRules")
	if dna == null or rules == null:
		return
	var thing := "Interceptor/reads the pass"
	var made := func(w, i: int, tier: String, locked: bool, pull: float) -> void:
		var table = w._minds[i].dna_table()
		var id: String = w._minds[i]._id
		table.men[id] = dna._line_of({"id": id, "dna": [] if tier == "" else [{"dna": "Interceptor", "tier": tier, "locked": locked}]})
		table.pulls[thing] = pull
	for side in [1, -1]:
		var their := 18 if side == 1 else 0
		var him := their + _slot_index("HBFL")
		var mate := their + _slot_index("HBFR")
		var who := "home has it" if side == 1 else "away has it"
		for c in [[47, "man"], [75, "intercept"]]:
			var seen: Array = []
			for tier in [["Bronze", true], ["Bronze", false], ["Legend", false], ["", false]]:
				var w = _read_world(side, [["HBFL", c[0], Vector2(62.0, -24.0)]])
				if w == null:
					return
				made.call(w, him, tier[0], tier[1], 1.0)
				var says: Dictionary = w._minds[him].think(him, w.view(him), w.ground, null)
				seen.append([str(says["job"]), says["target"]])
			_check(seen[0][0] == "intercept" and seen[0] == seen[1] and seen[1] == seen[2],
					"%s: reading the play %d, a locked Bronze, a Bronze and a Legend do the same: %s" % [who, c[0], str(seen)])
			_check(seen[3][0] == c[1], "%s: reading the play %d with no such DNA: %s" % [who, c[0], str(seen[3])])
		for pull in [1.0, float((rules.dna_pulls() as Dictionary).get(thing, NAN))]:
			var w = _read_world(side, [["HBFL", 85, Vector2(62.0, -30.0)], ["HBFR", 85, Vector2(62.0, 22.0)]])
			if w == null:
				return
			made.call(w, him, "Bronze", false, pull)
			var jobs := [him, mate].map(func(i): return str(w._minds[i].think(i, w.view(i), w.ground, null)["job"]))
			_check(jobs == (["man", "intercept"] if pull == 1.0 else ["intercept", "man"]),
					"%s: at a pull of %.2f, the Interceptor and his better placed team-mate: %s" % [who, pull, str(jobs)])


## An Interceptor makes more of what his going brings, the kick cut off, and not less of what it costs when the kick
## goes to his own man: he stays with him, however big his DNA's pull, when there is little he can do about the kick
## and his man is a good one to kick to. The bigger the pull, the more kicks he goes for: never fewer.
func _test_an_interceptor_makes_more_only_of_what_his_going_brings() -> void:
	var dna = _cls("BrainDNA")
	var rules = _cls("BrainRules")
	if dna == null or rules == null:
		return
	var thing := "Interceptor/reads the pass"
	# With no pull, at the size his own is set to, and at two sizes far apart.
	var sizes := [1.0, 2.0, 4.0, float((rules.dna_pulls() as Dictionary).get(thing, NAN))]
	sizes.sort()
	for side in [1, -1]:
		var back := _slot_index("HBFL") + (18 if side == 1 else 0)
		var w = _read_world(side, [["HBFL", 47, Vector2(62.0, -24.0)]])
		if w == null:
			return
		var m = w._minds[back]
		var table = m.dna_table()
		var his: int = m._opposite
		var goal: Vector2 = w.ground.goal_centre(side)
		var went: Array = []
		# Where his man is, from the middle toward goal and across: the kick comes down 51 m on.
		for at in [Vector2(12.0, -12.0), Vector2(16.0, -20.0), Vector2(16.0, -12.0), Vector2(20.0, -16.0), Vector2(24.0, -12.0),
				Vector2(24.0, -8.0), Vector2(28.0, -24.0), Vector2(44.0, -36.0), Vector2(48.0, -40.0), Vector2(62.0, -24.0)]:
			var there := Vector2(at.x * float(side), at.y)
			w.men[his]["move"].pos = there
			w.men[back]["move"].pos = there + (goal - there).normalized() * 0.835
			var jobs: Array = []
			for pull in sizes:
				table.men[m._id] = dna._line_of({"id": m._id, "dna": [{"dna": "Interceptor", "tier": "Bronze", "locked": false}]})
				table.pulls[thing] = pull
				w.steps += w.think_every
				for key in ["read", "goes", "on"]:
					(m._shared[key] as Dictionary).clear()
				jobs.append(1 if str(m.think(back, w.view(back), w.ground, null)["job"]) == "intercept" else 0)
			went.append(jobs)
		var sums := range(sizes.size()).map(func(p): return went.reduce(func(n, j): return n + int(j[p]), 0))
		var steady := went.all(func(j): return range(1, sizes.size()).all(func(p): return int(j[p - 1]) <= int(j[p])))
		_check(went.slice(0, 4).all(func(j): return j == [0, 0, 0, 0]), "%s has it, his man close and the kick far off: he stays at every pull: %s" % [
				"home" if side == 1 else "away", str(went.slice(0, 4))])
		_check(steady and int(sums[sizes.find(4.0)]) > int(sums[sizes.find(2.0)]) and int(sums[sizes.find(2.0)]) > int(sums[0])
				and went.back() == [1, 1, 1, 1], "%s has it: the bigger the pull, the more he goes: %s of %d at %s: %s" % [
				"home" if side == 1 else "away", str(sums), went.size(), str(sizes), str(went)])


## A man running to help stays on the ground. A run that would take him over the line in the time he
## looks ahead (_room_on) is shut, so he turns in, whichever side of the ground he is on; the brain
## once kept one going until he was 90 m over it, his opponent with him. The place he holds off
## the ball is on the ground too, however near the line the ball lies.
func _test_a_man_running_to_help_stays_on_the_ground() -> void:
	for c in [[7, 6, 1.0], [7, 6, -1.0], [25, 24, 1.0], [25, 24, -1.0]]:
		var him: int = c[0]
		var wide := Vector2(0.0, c[2])
		var w = _choice_world(c[1], [[c[1], Vector2.ZERO, 70, 50], [him, wide * 45.0, 80, 50]])
		if w == null:
			return
		_he_stands(w)
		w.happen("hitout", 11 if him < 18 else 29)
		w.happen("gather", c[1])
		w.men[him]["move"].set_velocity(wide * 7.0)
		w._minds[him]._away = wide
		var nearest_line := INF
		for n in 160:
			w.step()
			if not w.ok() or w.over != "":
				break
			var at: Vector2 = w.men[him]["move"].pos
			nearest_line = minf(nearest_line, w.ground.boundary_at(at.angle()) - at.length())
		_check(w.ok() and w.now() >= 3.9 and w.job_of(him) == "support" and nearest_line > 0.0,
				"man %d, running wide at 7 m/s 45 m out, comes no nearer the line than %.1f m in %.1f s (%s) %s" % [
						him, nearest_line, w.now(), w.job_of(him), _said(w)])
	# Shoved or run over the line already, he runs straight back on.
	for c in [[7, 6], [25, 24]]:
		var him: int = c[0]
		var w = _choice_world(c[1], [[c[1], Vector2.ZERO, 70, 50], [him, Vector2(0.0, 75.0), 80, 50]])
		if w == null:
			return
		_he_stands(w)
		w.happen("hitout", 11 if him < 18 else 29)
		w.happen("gather", c[1])
		var over: bool = not w.ground.on_ground(w.men[him]["move"].pos)
		while w.ok() and w.over == "" and w.now() < 3.0 and not w.ground.on_ground(w.men[him]["move"].pos):
			w.step()
		_check(over and w.ok() and w.job_of(him) == "support" and w.ground.on_ground(w.men[him]["move"].pos),
				"man %d, 4.5 m over the line, is back on the ground after %.1f s, at %s (%s) %s" % [
						him, w.now(), str(w.men[him]["move"].pos), w.job_of(him), _said(w)])
	var w2 = _choice_world(24, [[24, Vector2.ZERO, 70, 50], [7, Vector2(0.0, 60.0), 70, 50]])
	if w2 == null:
		return
	var mind = w2._minds[7]
	var edge: float = w2.ground.boundary_at(PI / 2.0)
	# Beside the ball and nearer the line than it, the nearest place in the clear is over the line.
	for c in [[Vector2(0.0, 60.0), Vector2(-1.0, 0.0)], [Vector2(0.0, 60.0), Vector2(0.0, 1.0)],
			[Vector2(-3.0, edge - 0.2), Vector2(-1.0, 0.0)], [Vector2(3.0, edge - 0.2), Vector2(1.0, 0.0)]]:
		var place: Vector2 = mind._clear_place(w2.view(7), w2.ground, c[0], Vector2(0.0, edge - 1.0), c[1], 5.0)
		_check(w2.ground.on_ground(place), "the ball 1 m inside the line, he is at %s: he holds off it at %s, on the ground" % [str(c[0]), str(place)])


## A mid running to be the option for the handball is one ("run with his mids to create an option",
## DIR-2026-12-17-DNA-SHEET-MIDS): off wide on a run for a tap that never came to him, he turns before he is too far from
## the ball to be handballed it, allowing for the 0.7 s he takes to answer his side having it; and from too far off he
## comes back, but not right up to the man with it. Warner ran 36 m from the ball that way (Sydney v Melbourne, seed 47033).
func _test_an_option_stays_near_enough_for_the_handball() -> void:
	if _d() == null:
		return
	var far := float(_d().need("handball_most_at_m"))
	for side in [1, -1]:
		for wide in [1.0, -1.0]:
			for c in [["off wide 5 m from it", "IL", 5.0, 5.0], ["15 m wide of it, still going", "IL", 15.0, 7.0], ["15 m wide of it, standing", "IR", 15.0, 0.0]]:
				var own := 0 if side == 1 else 18
				var h := own + _slot_index("C")
				var him := own + _slot_index(c[1])
				var way := Vector2(0.0, wide)
				var w = _choice_world(h, [[h, Vector2.ZERO, 70, 50], [him, way * float(c[2]), 70, 50]])
				if w == null:
					return
				_he_stands(w)
				w.happen("hitout", 11 if side == 1 else 29)
				w.happen("gather", h)
				w.men[him]["move"].set_velocity(way * float(c[3]))
				w._minds[him]._away = way
				var most := 0.0
				var least := INF
				for n in 160:
					w.step()
					most = maxf(most, w._pos(him).length())
					least = minf(least, w._pos(him).length())
				var ends: float = w._pos(him).length()
				var says := "%s, %s" % ["home" if side == 1 else "away", c[0]]
				print("  %s: %.1f m off it at the most, %.1f at the least, %.1f m 4 s on (%s)" % [says, most, least, ends, w.job_of(him)])
				_check(w.ok() and w.job_of(him) == "support", "%s: his job: %s" % [says, w._minds[him].why])
				_check(most < maxf(far, float(c[2])) + 0.7 * float(c[3]) + 3.0 and ends <= far + 0.5 and least > 2.0,
						"%s: he stays near enough to be handballed it: %.1f m at the most, %.1f at the least, %.1f m at the end (a handball goes %.0f)" % [
						says, most, least, ends, far])


## Two men in the one place are one option, not two (DIR-2026-12-13-MIDROLES: "bees to the honey pot"): a metre apart
## behind the man who has run on with it, they do not both go at the one spot. The one nearer the ball keeps his run and the
## other finds his own, far enough off him that his man is not on them both: a second on they are not within 2 m of each
## other for as long as half a second, up to where he would have to bounce it.
func _test_two_options_are_not_in_the_one_place() -> void:
	if _d() == null:
		return
	for side in [1, -1]:
		for wide in [1.0, -1.0]:
			for pace in [0.0, 5.0]:
				var own := 0 if side == 1 else 18
				var h := own + _slot_index("C")
				var near := own + _slot_index("IL")
				var far := own + _slot_index("IR")
				var on := Vector2(float(side), 0.0)
				var w = _choice_world(h, [[h, Vector2.ZERO, 70, 50], [near, on * -14.0, 70, 50], [far, on * -14.5 + Vector2(0.0, wide), 70, 50]])
				if w == null:
					return
				_he_stands(w)
				w._minds[h].targets[h] = on * 60.0
				w.men[h]["move"].set_velocity(on * 5.0)
				w.happen("hitout", 11 if side == 1 else 29)
				w.happen("gather", h)
				for i in [near, far]:
					w.men[i]["move"].set_velocity(on * pace)
				var now := 0
				var together := 0
				while w.over == "" and w.now() < 4.0:
					w.step()
					now = now + 1 if w.now() >= 1.0 and w._pos(near).distance_to(w._pos(far)) < 2.0 else 0
					together = maxi(together, now)
				var says := "%s, the second man a metre %s, %.0f m/s" % ["home" if side == 1 else "away", "one side" if wide > 0.0 else "the other", pace]
				print("  %s: %.1f m apart %.1f s on, within 2 m for %.2f s at a time" % [says, w._pos(near).distance_to(w._pos(far)), w.now(), together * 0.025])
				_check(w.ok() and w.job_of(near) == "support" and w.job_of(far) == "support", "%s: both are helping" % says)
				_check(together < 20, "%s: two men helping are two options, not one: within 2 m of each other for %.2f s" % [says, together * 0.025])


## The man with the ball stands still with it from here on, whatever he would have done,
## so what the others do about him can be seen. Gives back his own mind.
func _he_stands(w) -> Variant:
	var h := int(w.ball.holder)
	if h < 0:
		return null
	var his = w._minds[h]
	w._minds[h] = PlanMind.new()
	return his


## A man nobody has caught can handball it straight to the nearest of theirs within 3 m of
## him, by his Handballing and that man's Pressure (DIR-2026-12-13-ASTRAY, "A. Handballing +
## who's on him (Recommended)"), as often as the box said; that man has it, whoever else is
## there. With nobody that near, or the man he names out of reach, it never does.
func _test_a_handball_can_go_straight_to_the_tackler() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var mid := Vector2(3.0, 2.0)
	for c in [["Daicos, Viney 2 m off", 73, 95, [Vector2(0.0, 2.0)], 0, 6], ["Dangerfield, Viney 2.9 m off", 26, 95, [Vector2(0.0, 2.9)], 0, 10],
			["Daicos, a usual presser", 73, 67, [Vector2(0.0, 2.0)], 0, 4], ["Dangerfield, a usual presser", 26, 67, [Vector2(0.0, 2.0)], 0, 7],
			["two of theirs, the second on the list nearer", 26, 95, [Vector2(0.0, 2.8), Vector2(-1.6, 0.0)], 1, 10],
			["nobody within 3 m", 26, 95, [Vector2(0.0, 3.1)], -1, 0]]:
		for side in [-1, 1]:
			var h := 24 if side == -1 else 6
			var o := 6 if side == -1 else 24
			var there := [[h, mid, 50, 99, c[1], 50], [h + 1, mid + Vector2(4.0, 0.0), 50, 50],
					[h + 2, mid + (c[3][maxi(c[4], 0)] as Vector2) * 1.2, 50, 50, 50, 99]]   # a mate at that man's elbow
			for n in (c[3] as Array).size():
				there.append([o + n, mid + (c[3][n] as Vector2), c[2], 50, 99, 50])   # a fine handballer himself
			for k in 36:
				if not there.any(func(t): return int(t[0]) == k):
					there.append([k, Vector2(-40.0 if k < 18 else 40.0, 20.0 - 2.5 * (k % 18)), 50, 50])
			var w = _tackle_world(h, there)
			if w == null:
				return
			w._minds[0].plays[h] = {"ball": "handball", "to": h + 1}
			var p: float = w.astray_chance(float(c[1]), float(c[2])) if int(c[4]) >= 0 else 0.0
			_check(absf(p * 100.0 - float(c[5])) <= 0.5, "%s: told %d in 100, the game has %.1f" % [c[0], c[5], p * 100.0])
			if c[0].ends_with("usual presser"):
				continue
			var won := {}
			var stale := 0
			for n in STRAYS:
				_stand(w, there)
				_hand_ball(w, h)
				w._holder = h
				w._held_from = w.steps + 1 - w.react_steps
				w._took_at = HELD_Z
				w.gone_at = range(36)   # every tackler has had his go
				w.caught_by = -1
				w._plan = "handball"
				w._plan_by = h
				w._plan_to = h + 1
				w.step()
				for q in 40:
					if int(w.ball.mode) == bb.Mode.HELD or not w.ok():
						break
					w.step()
				won[int(w.ball.holder)] = int(won.get(int(w.ball.holder), 0)) + 1
				stale += 1 if w._astray else 0   # the next man's own handball is open to a hand in again
				(w.happenings as Array).clear()
				w._heard.fill(0)
			var to := o + maxi(c[4], 0)
			var got := int(won.get(to, 0))
			_check(w.ok() and stale == 0 and got + int(won.get(h + 1, 0)) == STRAYS and absf(got - p * STRAYS) <= PACK_SPREADS * sqrt(STRAYS * p * (1.0 - p)),
					"%s, %s: %d of %d go straight to him, %.0f expected: %s %s" % ["home" if side == 1 else "away", c[0], got, STRAYS,
							p * STRAYS, str(won), _said(w)])


## Each man's job from his position's own duty (slots.json P1): a back minds
## his man and a ruck contests from the start, a mid goes in at the throw, the
## ruck and the mids after the hit going for it when first of their side and
## otherwise the option for the handball (BrainPlayer, his DNA chances left out here),
## any man first of his side to the loose ball going for it,
## the mid his ruck means to tap it to getting moving to take it on the run (one a side at most at the hit),
## the wing on the side the ball comes down joins and the other holds, both clubs
## alike, and nobody is given a job his position does not have before the ball
## is gathered. Every change is in the log once, by a job jobs.json has.
func _test_every_man_his_job_at_the_ball_up() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null or _cls("BrainPlayer") == null:
		return
	var known: Dictionary = d.rules["jobs"]
	var bad: Array = []
	var joins := 0
	var furthest := 0.0
	for s in JOB_SEEDS:
		var log = _log()
		var w = _whole(_world(_players(), RUCK_SEED + s, log, [], WORLD_GROUND, true), "the jobs")
		if w == null:
			return
		var land = null
		var began: Array = w.men.map(func(m): return m["move"].pos)
		var at_hit: Array = []
		var going_to: Array = []
		var helping: Array = []
		for n in RUCK_MAX_STEPS + 240:
			w.step()
			if land == null and (w.happenings as Array).any(func(h): return str(h["kind"]) in ["hitout", "no_hitout"]):
				land = w.ball.landing(w.ball.pos, w.ball.vel)["at"]
				at_hit = w.men.map(func(m): return m["move"].pos)
				going_to = w.men.map(func(m): return m["move"].target)
				helping = range(36).filter(func(k): return w.job_of(k) == "support")
			if int(w.ball.mode) == bb.Mode.HELD:
				break
		if not w.ok() or land == null:
			bad.append("seed %d: %s" % [s, _said(w)])
			continue
		# Until it is taken, or tapped on, when it is another ball to go for.
		var gathered := _time_of(w, "gather")
		if _time_of(w, "knock_on") >= 0.0:
			gathered = _time_of(w, "knock_on") if gathered < 0.0 else minf(gathered, _time_of(w, "knock_on"))
		var hit := maxf(_time_of(w, "hitout"), _time_of(w, "no_hitout"))
		var thrown := _time_of(w, "throwup")
		var had := {}
		# At the hit one man a side at most is on his run to take the tap.
		for side in [helping.filter(func(k): return k < 18), helping.filter(func(k): return k >= 18)]:
			if side.size() > 1:
				bad.append("seed %d: two men of a side go to take the tap: %s" % [s, str(side)])
		for r in log.jobs():
			var name := str(r["job"])
			if name != "" and not known.has(name):
				bad.append("seed %d: no job called %s" % [s, name])
			if float(r["t"]) < gathered or gathered < 0.0:
				if not had.has(int(r["i"])):
					had[int(r["i"])] = []
				(had[int(r["i"])] as Array).append([name, float(r["t"])])
		for k in 36:
			var slot := str(w.men[k]["slot"])
			var mine: Array = had.get(k, [])
			var names := mine.map(func(x): return x[0])
			var want: Array = []
			match slot:
				"FB", "BPL", "BPR", "HBFL", "HBFR", "CB":
					want = ["man"]
				"RUCK":
					want = ["ruck", "contest"]
				"C", "IL", "IR":
					want = ["contest"]
					if not mine.is_empty() and float(mine[0][1]) < thrown - LOG_MM:
						bad.append("seed %d: %s went in before the throw" % [s, slot])
					# The one his ruck means to tap it to gets moving to take it on the run, from the throw or
					# once his ruck looks to him instead of the man he had meant.
					if not names.is_empty() and names[0] == "support":
						want = ["support"]
				"WL", "WR":
					var near: bool = float(land.y) * float((w.men[k]["move"]).pos.y) > 0.0
					want = ["wing_join"] if near else ["wing_hold"]
					joins += 1 if near else 0
					# The first of his side to it from the hit goes for it as that (DIR-2026-12-21-GROUNDBALL).
					if near and not names.is_empty() and names.all(func(x): return x == "contest"):
						want = names
					if not mine.is_empty() and float(mine[0][1]) < hit - LOG_MM:
						bad.append("seed %d: the wing moved before the tap" % s)
			# Where he is, not only what his job is called: a forward and the wing who
			# holds never leave their places, a wing not before the hit, and a mid has
			# run in to the circle's edge by the hit, or is most of the way there. (A man
			# running past can bump him inside it, by less than half a body.)
			var now_at: Vector2 = w.men[k]["move"].pos
			var first: Vector2 = began[k]
			var then: Vector2 = at_hit[k]
			if FORWARD_SLOTS.has(slot) and now_at.distance_to(first) > STEP_EPS:
				bad.append("seed %d: %s left his place" % [s, slot])
			if WING_SLOTS.has(slot):
				var other: Vector2 = began[_across(k)]
				var on := Vector2(land.x, land.y)
				if then.distance_to(first) > STEP_EPS:
					bad.append("seed %d: %s moved before the hit" % [s, slot])
				if names == ["wing_hold"] and now_at.distance_to(first) > STEP_EPS:
					bad.append("seed %d: %s holds but moved" % [s, slot])
				if names == ["wing_join"] and first.y * other.y < 0.0 and absf(first.y - on.y) > absf(other.y - on.y):
					bad.append("seed %d: %s joins from the far side" % [s, slot])
				if names == ["wing_join"] and gathered - hit > 0.75 and now_at.distance_to(on) >= first.distance_to(on):
					bad.append("seed %d: %s joins but came no closer" % [s, slot])
			if slot in ["C", "IL", "IR"] and not mine.any(func(x): return x[0] == "support" and float(x[1]) <= hit + LOG_MM):
				var half := float(d.need("ruck_half_width_m"))
				var edge := float(d.need("mid_nearest_m")) + half
				var to: Vector2 = going_to[k]
				furthest = maxf(furthest, then.length() - edge)
				if then.length() - edge > 0.5 * (first.length() - edge) + STEP_EPS or then.length() < edge - half or to.length() < edge - STEP_EPS:
					bad.append("seed %d: %s is %.2f m from the middle at the hit, going to %.2f m" % [s, slot, then.length(), to.length()])
			# After the hit the ruck and the mids go for it, offer themselves or go to their own men, as
			# many times as who is likely to have it changes.
			var after: Array = names.slice(1)
			var square: bool = slot in ["RUCK", "C", "IL", "IR"] and not names.is_empty() and names[0] == want[0] \
					and after.all(func(x): return x in ["contest", "support", "man"])
			# Any man first of his side to the loose ball goes for it (DIR-2026-12-21-GROUNDBALL).
			if not square and names.size() > want.size() and names.slice(0, want.size()) == want \
					and names.slice(want.size()).all(func(x): return x == "contest"):
				square = true
			# A man who had not thought again by the gather has not had his last job yet.
			if square and slot == "RUCK" and after.is_empty() and gathered - hit > 0.25 + 0.025:
				square = false
			if not square and (names != want.slice(0, names.size()) or (names.size() < want.size() and gathered - hit > 0.25 + 0.025)):
				bad.append("seed %d: man %d (%s) had %s, not %s" % [s, k, slot, str(names), str(want)])
	_check(bad.is_empty() and joins > 0, "every man does his own position's job at %d ball-ups (%d near wings joined, the last mid %.2f m short of the circle at the hit): %s" % [
			JOB_SEEDS, joins, furthest, str(bad.slice(0, 4))])


## The tap to a man on the run (DIR-2026-12-13-ONTHERUN: "Daicos should be reading the tap and collecting it on the
## run, breaking out into space if possible ... he shouldnt be standing flat footed waiting for anything"). Over
## TAP_SEEDS ball-ups both rucks have made their call before the umpire lets the ball go; the man it is meant for is
## on the move as it is hit, has it first more often than not, going at a run, and is still running half a second
## on. No ruck means to hit it harder than the hardest handball, and none comes down 10 m or more from the hit
## ("theres no way a ruck tap can cause an afl ball to roll that far unimpeded", 9 Dec). All that is with both rucks'
## hands sure, so that it is the men who are judged. With their own hands, off line by their Ruck rating, he has it
## first less often ("depends on their ruck skill", DIR-2026-12-24-TAPSKILL).
func _test_the_man_the_tap_is_meant_for_takes_it_on_the_run() -> void:
	var bb = _cls("BrainBall")
	var d = _d()
	if bb == null or d == null or _cls("BrainPlayer") == null:
		return
	var called := 0
	var hits := 0
	var his := 0
	var hardest := 0.0
	var lands: Array = []
	var moving: Array = []
	var takes: Array = []
	var after: Array = []
	for s in TAP_SEEDS:
		var w = _whole(_world(_players(), RUCK_SEED + s, null, [], WORLD_GROUND, true), "the tap")
		if w == null:
			return
		w._tapper._off = 0.0
		w._tapper._off_per = 0.0
		while w.ok() and int(w.steps) < int(w.throw_step):
			w.step()
		for side in [1, -1]:
			var call: Dictionary = (w._minds[11]._shared.get("tap", {}) as Dictionary).get(side, {})
			called += 1 if int(call.get("n", 0)) == 1 else 0
		while w.ok() and w.over == "" and w.last_tap.is_empty() and _time_of(w, "no_hitout") < 0.0:
			w.step()
		if w.last_tap.is_empty():
			continue
		var tap: Dictionary = w.last_tap
		var him := int(w._tap_to[0 if _just_now(w).any(func(h): return h[0] == "hitout" and int(h[1]) < 18) else 1])
		if him < 0:
			continue
		hits += 1
		hardest = maxf(hardest, (w._tapper.hit(tap["in"], tap["n"], (tap["n"] as Vector3) * float(tap["planned"]) + tap["body"])["vel"] as Vector3).length())
		var down: Vector3 = w.ball.landing(w.ball.pos, w.ball.vel)["at"]
		lands.append(Vector2(down.x - tap["from"].x, down.y - tap["from"].y).length())
		moving.append((w.men[him]["move"].vel as Vector2).length())
		while w.ok() and w.over == "" and int(w.ball.mode) != bb.Mode.HELD:
			w.step()
		if int(w.ball.holder) != him:
			continue
		his += 1
		takes.append((w.men[him]["move"].vel as Vector2).length())
		for n in 20:
			w.step()
		after.append((w.men[him]["move"].vel as Vector2).length() - float(takes[-1]))
	for a: Array in [lands, moving, takes, after]:
		a.sort()
	if takes.is_empty():
		_check(false, "nobody took a tap on the run")
		return
	print("  the tap (%d ball-ups, %d hit to somebody): it leaves the hand at up to %.1f m/s and comes down %.1f m off in the middle, %.1f at most; he is going %.1f m/s at the hit in the middle (%.1f at least), has it first %d times, going %.1f, and half a second on %.1f more (%.1f at least)" % [
			TAP_SEEDS, hits, hardest, _median(lands), lands[-1], _median(moving), moving[0], his, _median(takes), _median(after), after[0]])
	_check(called == 2 * TAP_SEEDS, "both rucks have made their call before the throw goes up: %d of %d" % [called, 2 * TAP_SEEDS])
	_check(3 * hits > TAP_SEEDS and 2 * his > hits, "the man it is meant for has it first, %d of %d" % [his, hits])
	_check(moving.filter(func(v): return v < 1.0).size() * 10 <= hits, "he is on the move at the hit: %s" % str(moving.slice(0, 8)))
	_check(_median(takes) > 4.0 and after.filter(func(v): return v < -0.5).size() * 10 <= his, "he takes it at a run and runs on: %.1f m/s, then %s" % [_median(takes), str(after.slice(0, 8))])
	_check(hardest <= float(d.need("handball_most_mps")) + STEP_EPS, "no ruck means to hit it harder than a handball: %.2f m/s" % hardest)
	_check(lands[-1] < 10.0, "hit with a sure hand none comes down 10 m or more from the hit: %.1f" % lands[-1])
	var own_hits := 0
	var own_his := 0
	for s in TAP_SEEDS / 2:
		var w = _whole(_world(_players(), RUCK_SEED + s, null, [], WORLD_GROUND, true), "the tap by his own hand")
		if w == null:
			return
		while w.ok() and w.over == "" and int(w.ball.mode) != bb.Mode.HELD:
			w.step()
		var tapped: Array = w.happenings.filter(func(h): return str(h["kind"]) == "hitout")
		if tapped.is_empty():
			continue
		own_hits += 1
		own_his += 1 if int(w.ball.holder) == int(w._tap_to[0 if int(tapped[0]["i"]) < 18 else 1]) else 0
	print("  with the rucks' own hands he has it first %d times of %d" % [own_his, own_hits])
	_check(own_hits > 0 and own_his * hits < his * own_hits, "with the rucks' own hands he has it first less often: %d of %d, and %d of %d with a sure hand" % [
			own_his, own_hits, his, hits])


## The other wing of man `k`'s own side.
func _across(k: int) -> int:
	return k + _slot_index("WR") - _slot_index("WL") if str(BrainRules.SLOT_KEYS[k % 18]) == "WL" \
			else k + _slot_index("WL") - _slot_index("WR")


## Every man has a man (requirements FR-5a): each back the forward he lines up
## on, the rest the same position straight across the ground. Written out here
## from the rule's own words, both ways round.
func _test_every_man_has_the_right_man() -> void:
	var bp = _cls("BrainPlayer")
	if bp == null:
		return
	var want := {"FB": "FF", "BPL": "FPR", "BPR": "FPL", "HBFL": "HFFR", "HBFR": "HFFL", "CB": "HFF",
			"C": "C", "RUCK": "RUCK", "WL": "WR", "IL": "IR"}
	for a in want.keys():
		want[want[a]] = a
	var got: Dictionary = bp.opposites()
	var bad: Array = []
	for a in want:
		if str(got.get(a, "")) != str(want[a]):
			bad.append("%s minds %s, not %s" % [a, str(got.get(a, "")), want[a]])
	_check(got.size() == 18 and bad.is_empty(), "every man has the man opposite him (%d): %s" % [got.size(), str(bad)])


## A throw-up is a new ball-up: each man's job is his position's own again,
## whatever the last one left him with. Run to a gather, then throw it up
## again with everyone where he is.
func _test_a_new_throw_hands_the_jobs_out_again() -> void:
	var bb = _cls("BrainBall")
	if bb == null or _cls("BrainPlayer") == null:
		return
	var w = _whole(_world(_players(), RUCK_SEED, null, [], WORLD_GROUND, true), "two throws")
	if w == null:
		return
	for n in RUCK_MAX_STEPS + 240:
		w.step()
		if int(w.ball.mode) == bb.Mode.HELD:
			break
	var h := int(w.ball.holder)
	var his = _he_stands(w)
	for n in 40:
		w.step()
	w._minds[h] = his
	var side_without := 18 if int(w.ball.holder) < 18 else 0
	_check(int(w.ball.mode) == bb.Mode.HELD and w.job_of(side_without + _slot_index("C")) in ["man", "press"],
			"the first ball-up ends with the beaten side on their men or at the man with it: %s" % _said(w))
	w.ball.set_dead(Vector3(0.0, 0.0, 2.0))
	w.happen("throwup")
	for n in 12:
		w.step()
	var bad: Array = []
	for k in 36:
		var slot := str(w.men[k]["slot"])
		var want := "man" if BACK_SLOTS.has(slot) else ("ruck" if slot == "RUCK" else (
				"contest" if slot in ["C", "IL", "IR"] else ""))
		# the mid his ruck means to tap it to gets moving to take it on the run
		if want == "contest" and w.job_of(k) == "support" and int(w._minds[k]._tapped_to()) == k:
			want = "support"
		if w.job_of(k) != want:
			bad.append("man %d (%s) has \"%s\", not \"%s\"" % [k, slot, w.job_of(k), want])
		if WING_SLOTS.has(slot) and (w.men[k]["move"].target as Vector2).length() < 10.0:
			bad.append("man %d (%s) runs in before the hit" % [k, slot])
	_check(w.ok() and bad.is_empty(), "a second throw hands the jobs out afresh: %s %s" % [str(bad.slice(0, 5)), _said(w)])


## "His own job changing" is new to him too (DIR-2026-12-11-REACT): a wing
## going at the ball whose job ends because the man with it has run past him,
## with nothing else happening, keeps his line 0.7 s from then. The world takes
## that answer only from a man whose job has changed.
func _test_own_job_changing_is_new_to_him() -> void:
	var bb = _cls("BrainBall")
	if bb == null or _cls("BrainPlayer") == null:
		return
	var wing := _slot_index("WL")
	var minds := _players()
	var w = _whole(_world(minds, WORLD_SEED), "his own job")
	if w == null or minds.is_empty():
		return
	var side := signf(w.men[wing]["move"].pos.y)
	w.happen("throwup")
	w.happen("no_hitout")
	w.ball.launch(Vector3(5.0, 6.0 * side, 2.0), Vector3(0.0, 2.0 * side, 0.0))
	var out: Dictionary = minds[wing].think(wing, w.view(wing), w.ground, null)
	var first := str(out["job"])
	w.ball.hold(18 + _slot_index("C"), Vector3(20.0, 6.0 * side, 1.0))
	out = minds[wing].think(wing, w._view_of(w._places(), w._speeds(), []), w.ground, null)
	var still := str(out["job"])
	w.ball.hold(18 + _slot_index("C"), Vector3(-30.0, 6.0 * side, 1.0))
	out = minds[wing].think(wing, w._view_of(w._places(), w._speeds(), []), w.ground, null)
	_check([first, still, str(out["job"])] == ["wing_join", "wing_join", "man"] and float(out.get("react_at", -1.0)) == w.now(),
			"a run past him ends his job and he answers that: %s, %s, then %s" % [first, still, str(out)])
	for changes in [true, false]:
		var v = _whole(_world(JobMind.new(changes), WORLD_SEED), "a job of his own")
		if v == null:
			return
		for n in 60:
			v.step()
		_check(v.ok() == changes, "a man may answer his own job changing, and nothing else that did not happen (%s): %s" % [
				str(changes), _said(v)])


## A man going at the man with the ball, who has given it off to another within a think, goes at that one now: that is
## new to him, and he answers it as it happened (DIR-2026-12-11-REACT, "a gather"). While the same man has it nothing is.
func _test_another_man_to_go_at_is_new_to_him() -> void:
	for side in [1, -1]:
		var has := _slot_index("C") + (0 if side == 1 else 18)
		var mate := _slot_index("IL") + (0 if side == 1 else 18)
		var out := Vector2(float(side), 0.0)
		for gives in [true, false]:
			for him in [_slot_index("C") + (18 if side == 1 else 0), _slot_index("HBFR") + (18 if side == 1 else 0)]:
				var w = _choice_world(has, [[has, Vector2.ZERO, 70, 50], [mate, Vector2(0.0, 1.5), 70, 50], [him, -out * 3.0, 70, 50]])
				if w == null:
					return
				w._holder = has
				w.happen("gather", has)
				w.men[has]["move"].set_velocity(out * 6.0)
				w.men[mate]["move"].set_velocity(out * 6.0)
				w.men[him]["move"].set_velocity(out * 6.0)
				var mind = w._minds[him]
				mind.think(him, w.view(him), w.ground, null)
				var first: Dictionary = mind.think(him, w.view(him), w.ground, null)
				w._heard[him] = w.happenings.size()
				w.steps += w.think_every
				if gives:
					_hand_ball(w, mate)
					w._holder = mate
					w.happen("gather", mate)
				var then: Dictionary = mind.think(him, w.view(him), w.ground, null)
				var who := "%s has it, man %d" % ["home" if side == 1 else "away", him]
				_check(str(first["job"]) == "press" and str(then["job"]) == "press", "%s goes at him, then at the next: %s, %s" % [who, first["job"], then["job"]])
				_check((float(then.get("react_at", -1.0)) == w.now()) == gives, "%s: %s: %s" % [
						who, "he has given it off to a man 1.5 m away, news to him" if gives else "he has it still, nothing new", str(then)])


## A man running with his own man, who is then given the ball, has to go at him now: another job, so he answers it as it
## happened, 0.7 s later (DIR-2026-12-11-REACT, "his own job changing"). A tagger with the man he is set to tag goes on
## after him ("like theyre attached by a cable", DIR-2026-12-18-DNA-CABLE). His side reckons with just what he still has to
## spend, from the moment that man has it to 0.7 s on (BrainPlayer._turns_to): the tagger, sent after him a quarter second before
## that, only what is left of that.
func _test_his_own_man_taking_it_is_new_to_all_but_a_tagger() -> void:
	for side in [1, -1]:
		var home := 0 if side == 1 else 18
		var has := _slot_index("IL") + home
		var his := _slot_index("C") + home
		var me := _slot_index("C") + 18 - home
		var on_has := _slot_index("IR") + 18 - home
		var out := Vector2(float(side), 0.0)
		for tags in [false, true]:
			var w = _choice_world(has, [[has, Vector2.ZERO, 70, 50], [on_has, out * 1.5, 70, 50],
					[his, Vector2(0.0, 12.0), 70, 50], [me, Vector2(0.0, 12.0) + out * 1.2, 70, 50]])
			if w == null:
				return
			var mind = w._minds[me]
			if tags:
				mind._his_man = his
				mind.dna_table().tags[mind._id] = w._minds[his]._id
			w._holder = has
			w.happen("gather", has)
			for k in [has, his, me, on_has]:
				w.men[k]["move"].set_velocity(out * 6.0)
			mind.think(me, w.view(me), w.ground, null)
			var first: Dictionary = mind.think(me, w.view(me), w.ground, null)
			w._heard[me] = w.happenings.size()
			w.steps += w.think_every
			_hand_ball(w, his)
			w._holder = his
			w.happen("gather", his)
			var mate := _slot_index("HBFR") + 18 - home
			w._minds[mate].think(mate, w.view(mate), w.ground, null)
			var spends: Array = [w._minds[mate]._turns_to(w.view(mate), me, his)]
			var then: Dictionary = mind.think(me, w.view(me), w.ground, null)
			for n in 3:
				w.steps += w.think_every
				spends.append(w._minds[mate]._turns_to(w.view(mate), me, his))
			w.steps -= 3 * w.think_every
			var who := "%s has it, his man %s" % ["home" if side == 1 else "away", "to tag" if tags else "to mind"]
			_check(range(4).all(func(q): return absf(float(spends[q]) - [0.7, 0.45, 0.2, 0.0, 0.0][q + (1 if tags else 0)]) < STEP_EPS),
					"%s: before he can run at him, each quarter second: %s" % [who, str(spends)])
			_check(mind._opposite == his and str(first["job"]) == ("tag" if tags else "man") and str(then["job"]) == "press",
					"%s: with him, then at him: %s, %s" % [who, first["job"], then["job"]])
			_check((float(then.get("react_at", -1.0)) == w.now()) == (not tags), "%s: he is given it: %s: %s" % [
					who, "he goes on after him" if tags else "news to him", str(then)])


## Once it is hit a mid first to it (every other man stood well away) sees where
## the ball in the air will come down, worked out here from gravity alone, and
## answering the hit goes on along its line to the first top of a hop he can be at,
## for nobody hurries him (DIR-2026-12-25-LOOSE); and at a rolling ball to the
## first place on its way he can be at as soon as it is (run here with his own
## BrainMovement: he is there in time, and one look earlier he would be late), or
## where it stops when he can catch it nowhere before that.
func _test_mid_goes_where_the_ball_will_be() -> void:
	var d = _d()
	var bm = _cls("BrainMovement")
	if d == null or bm == null or _cls("BrainPlayer") == null:
		return
	var mid := _slot_index("IL")
	var minds := _players()
	var w = _whole(_world(minds, WORLD_SEED), "where he goes")
	if w == null or minds.is_empty():
		return
	var away: Array = []
	for k in 36:
		if k != mid:
			away.append([k, Vector2(-45.0 if k < 18 else 45.0, 24.0 - 2.5 * float(k % 18))])
	_stand(w, away)
	w.happen("throwup")
	w.happen("hitout", w.HOME_RUCK)
	var g := float(d.number("gravity_mps2"))
	var from := Vector3(0.4, -0.2, 3.1)
	var v := Vector3(3.0, 4.0, 1.5)
	w.ball.launch(from, v)
	var fall := (v.z + sqrt(v.z * v.z + 2.0 * g * from.z)) / g
	var want := Vector2(from.x + v.x * fall, from.y + v.y * fall)
	var view = w.view(mid)
	var out: Dictionary = minds[mid].think(mid, view, w.ground, Always.new())
	# A mid in the square runs to meet it (BrainPlayer._meet): where his run takes him.
	var goes: Vector2 = minds[mid]._meets_at if out.has("going") else out["target"]
	var path = minds[mid]._path(view)
	var lands: int = path.hops.find(1)
	_check(absf(lands * minds[mid].LOOK_S - fall) <= minds[mid].LOOK_S and path.flat(lands).distance_to(want) < 0.15,
			"he sees it come down %s from now at %s: %.2f s at %s" % [fall, str(want), lands * minds[mid].LOOK_S, str(path.at[lands])])
	var look := roundi(float(out.get("grabs_at", 0.0)) / minds[mid].LOOK_S)
	_check(str(out["job"]) == "contest" and look > lands and look < path.at.size() - 1 and path.vel[look].z > 0.0 and path.vel[look + 1].z <= 0.0
			and goes.distance_to(path.flat(look)) < 0.05 and absf((goes - want).angle_to(Vector2(v.x, v.y))) < 0.02
			and float(out.get("react_at", -1.0)) == w.now(),
			"he goes on to the top of a hop past where it comes down, %s, answering the hit: %s, %s" % [str(want), str(goes), str(out)])
	var decel := float(d.number("roll_decel_mps2"))
	var bad := ""
	var meets := 0
	var stops_at := 0
	for c in [[Vector2(2.0, 1.2), 6.0], [Vector2(2.5, -1.0), 6.0], [Vector2(6.0, 2.0), 8.0], [Vector2(-9.0, 9.0), 4.0]]:
		var pace := float(c[1])
		w.men[mid]["move"].pos = c[0]
		w.men[mid]["move"].vel = Vector2.ZERO
		w.ball.roll(Vector2.ZERO, Vector2(pace, 0.0))
		var said: Dictionary = minds[mid].think(mid, w.view(mid), w.ground, Always.new())
		var to: Vector2 = minds[mid]._meets_at if said.has("going") else said["target"]
		# The first place on its roll his body can have a hand to it by the time it is there, going
		# no harder at it than he can pick it up clean, trying every fortieth of a second.
		var roll_s := pace / decel
		var first := pace * pace / (2.0 * decel)
		var stops := true
		var t := 0.0
		while t < roll_s and stops:
			var at := Vector2(pace * t - 0.5 * decel * t * t, 0.0)
			var most := _cleanest(at - c[0], Vector2(pace - decel * t, 0.0), float(d.need("gather_speed_limit")))
			if most >= 0.0 and _arrival(bm, d, w.men[mid]["player"], c[0], at, float(d.need("gather_reach")), most) <= t:
				first = at.x
				stops = false
			t += 0.025
		meets += 0 if stops else 1
		stops_at += 1 if stops else 0
		if absf(to.y) > STEP_EPS or absf(to.x - first) > (STEP_EPS if stops else 0.05 * pace):
			bad = "%s: goes to %s, the first place he can meet it %.2f m on" % [str(c), str(to), first]
	_check(bad == "" and meets > 0 and stops_at > 0, "he meets a rolling ball at the first place he can (%d), or goes where it stops (%d): %s" % [
			meets, stops_at, bad])


## Two mids of a side can both be there before the ball comes down: the one sooner to where it lands goes for
## it as the first of his side, whichever of them comes first on the list. The other does not run him off
## it, and theirs see the same man as the first of that side.
func _test_the_man_sooner_to_the_drop_goes_for_it() -> void:
	var drop := Vector2(4.0, 3.0)
	# [what, how far the one sooner there is from the drop and his pace at it, the same for the other]
	for c in [["2 m from it, the other 4 m", 2.0, 0.0, 4.0, 0.0], ["3.5 m from it running at it, the other 2 m going away", 3.5, 5.0, 2.0, -1.5]]:
		for side in [1, -1]:
			for order in [["C", "IR"], ["IR", "C"]]:
				var minds := _players()
				var w = _whole(_world(minds, WORLD_SEED), "who goes for the drop")
				if w == null or minds.is_empty():
					return
				var own := 0 if side == 1 else 18
				var sooner := own + _slot_index(order[0])
				var other := own + _slot_index(order[1])
				var away: Array = []
				for k in 36:
					if k != sooner and k != other:
						away.append([k, Vector2(-45.0 if k < 18 else 45.0, 24.0 - 2.5 * float(k % 18))])
				_stand(w, away)
				w.men[sooner]["move"].pos = drop - Vector2(float(c[1]), 0.0)
				w.men[sooner]["move"].set_velocity(Vector2(float(c[2]), 0.0))
				w.men[other]["move"].pos = drop + Vector2(0.0, float(c[3]))
				w.men[other]["move"].set_velocity(Vector2(0.0, -float(c[4])))
				w.happen("throwup")
				w.happen("hitout", w.HOME_RUCK)
				var g := float(_d().number("gravity_mps2"))
				var fall := (6.0 + sqrt(36.0 + 2.0 * g * 3.1)) / g
				w.ball.launch(Vector3(0.0, 0.0, 3.1), Vector3(drop.x / fall, drop.y / fall, 6.0))
				var says := "%s has them, %s first on the list, one %s:" % ["home" if side == 1 else "away",
						"he is" if sooner < other else "the other is", c[0]]
				var view = w.view(sooner)
				# When each can take it, and when each is there: both of them well before it is down.
				var there: Array = []
				for i in [sooner, other]:
					var met: Dictionary = minds[sooner]._gets_to(view, i)
					there.append([float(met["t"]), minds[sooner]._secs_turn(i, view.vel_of(i), (met["at"] as Vector2) - view.pos_of(i),
							float(_d().need("gather_reach")), float(met["pace"]))])
				_check(absf(there[0][0] - there[1][0]) < 0.06 and there[0][1] < there[1][1] and there[1][1] < there[0][0] - 0.1,
						"%s both are there in time for it, he sooner: %s" % [says, str(there)])
				var said: Dictionary = minds[sooner].think(sooner, view, w.ground, Always.new())
				minds[other].think(other, w.view(other), w.ground, Always.new())
				_check(str(said["job"]) == "contest" and minds[sooner].why == "he is the first of his side to it" and minds[other].why != minds[sooner].why,
						"%s he goes (%s), the other does not as the first (%s)" % [says, minds[sooner].why, minds[other].why])
				var theirs := 18 - own + _slot_index("C")
				_check(minds[theirs]._gets_there_first(w.view(theirs), side) == sooner, "%s theirs see him as the first" % says)


## The tap is going to one of theirs on his run. A man who would come to the ball after that one has had it and
## gone goes at him, on his run, and not at the grass where it comes down; the man taking it changes nothing of
## that run, so he has nothing to answer then. A man who will still be on him goes for the ball. From all round
## him, 1 to 6 m off and standing; how near they are a second after he takes it is printed, not tested.
func _test_a_beaten_man_goes_at_the_man_who_will_have_it() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null or _cls("BrainPlayer") == null:
		return
	var him := 18 + _slot_index("C")
	var me := _slot_index("C")
	var bad: Array = []
	var at_him := 0
	var for_ball := 0
	var off: Array = []
	for far: float in [1.0, 3.0, 4.5, 6.0]:
		for turn in 8:
			var from := Vector2.RIGHT.rotated(TAU * float(turn) / 8.0) * far
			var w = _after_the_hit([[him, Vector2.ZERO], [me, from]])
			if w == null:
				return
			var his: BrainMovement = w.men[him]["move"]
			var mine: BrainMovement = w.men[me]["move"]
			his.set_velocity(Vector2(-5.0, 0.0))
			his.set_target(Vector2(-40.0, 0.0))
			w.ball.launch(Vector3(2.0, 0.0, 3.2), Vector3(-9.5, 0.0, -1.0))
			var says := "%.1f m off, at %d degrees" % [far, 45 * turn]
			var goes_at := false
			var got := -1
			for n in 120:
				w.step()
				if n + 1 == w.think_every:
					goes_at = is_inf(mine.pace) and mine.target.distance_to(his.pos) < 0.5 and w._knocks[me].is_empty()
				if got < 0 and int(w.ball.mode) == bb.Mode.HELD:
					got = n
				if got >= 0 and n == got + w.think_every and goes_at and mine.carry_left() > 0.0:
					bad.append("%s: the man taking it is news to him" % says)
				if got >= 0 and n == got + 40:
					break
			if not w.ok() or got < 0:
				bad.append("%s: nobody took it %s" % [says, _said(w)])
				continue
			at_him += 1 if goes_at else 0
			for_ball += 0 if goes_at else 1
			off.append(mine.pos.distance_to(his.pos))
	off.sort()
	print("  a man beaten to the tap: %d go at the man, %d for the ball; a second after he takes it they are %.2f m off him in the middle, %.2f at most" % [
			at_him, for_ball, _median(off), off[-1] if not off.is_empty() else NAN])
	_check(bad.is_empty() and at_him > for_ball and for_ball > 0, "he goes at the man who will have it first (%d), else for the ball (%d): %s" % [
			at_him, for_ball, str(bad.slice(0, 4))])
	# With a team-mate there before that man nobody has beaten him: going in, he goes for the ball.
	for mate_at in [Vector2(-40.0, 30.0), Vector2(-3.0, 0.5)]:
		var w = _after_the_hit([[him, Vector2(4.0, 0.0)], [me, Vector2(10.0, 0.0)], [_slot_index("IL"), mate_at]])
		if w == null:
			return
		w.men[him]["move"].set_velocity(Vector2(-5.0, 0.0))
		w.ball.launch(Vector3(2.0, 0.0, 3.2), Vector3(-9.5, 0.0, -1.0))
		var v = w.view(me)
		var beaten: int = w._minds[me]._beaten_by(v, float(w._minds[me]._gets_to(v, me)["t"]))
		_check(beaten == (him if mate_at.x < -10.0 else -1), "his team-mate at %s: beaten by %d" % [str(mate_at), beaten])


## On his way at the man who will have the ball, he goes on at him whoever of his side counts as nearest it for a
## moment (BrainPlayer._his_to_go_at): left alone the ball would run on past that man, to where a team-mate gets to it
## first. A man who dropped off for that would be standing off with a new job to answer just as that man takes it
## (Collingwood v Brisbane, seed 42018: Ashcroft going at Pendlebury). From behind him and either side of him, 6 and
## 8 m off, with the team-mate put there once he has set off. The centre goes at his own man; the inside mid at a man
## who is not his, until that man has it (then the nearest of his side goes, here the team-mate).
func _test_going_at_the_man_who_will_have_it_he_goes_on() -> void:
	var bb = _cls("BrainBall")
	if _d() == null or bb == null or _cls("BrainPlayer") == null:
		return
	var asked := 0
	var bad: Array = []
	for side: int in [1, -1]:
		var own := 0 if side == 1 else 18
		var him := 18 - own + _slot_index("C")
		var mate := own + _slot_index("IR")
		for case in 20:
			var slot := "C" if case < 10 else "IL"
			var me := own + _slot_index(slot)
			var far := 6.0 if case % 10 < 5 else 8.0
			var turn := case % 5 - 2
			var out := Vector2(float(side), 0.0)
			var w = _after_the_hit([[him, Vector2.ZERO], [me, out.rotated(TAU * float(turn) / 8.0) * far]])
			if w == null:
				return
			var his: BrainMovement = w.men[him]["move"]
			var mine: BrainMovement = w.men[me]["move"]
			his.set_velocity(out * -5.0)
			his.set_target(out * -40.0)
			w.ball.launch(Vector3(out.x * 3.5, 0.0, 3.2), Vector3(out.x * -9.5, 0.0, 0.5))
			for n in w.think_every:
				w.step()
			var at_him := func() -> bool: return is_inf(mine.pace) and mine.target.distance_to(his.pos) < 0.5
			w.men[mate]["move"].pos = out * -8.0 + Vector2(0.0, 1.0)
			var says := "%s %s, %.1f m off at %d degrees" % ["home" if side == 1 else "away", slot, far, 45 * turn]
			if int(w.ball.mode) == bb.Mode.HELD or not at_him.call() or w._minds[me]._gets_there_first(w.view(me), side) != mate \
					or (w._minds[me]._opposite == him) != (slot == "C"):
				bad.append("%s: not the scene: %s" % [says, w._minds[me].why])
				continue
			asked += 1
			var got := -1
			for n in 120:
				w.step()
				if not at_him.call() or mine.carry_left() > 0.0:
					bad.append("%s: he drops off, %s" % [says, w._minds[me].why])
					break
				if got < 0 and int(w.ball.mode) == bb.Mode.HELD:
					got = n
				if got >= 0 and n == got + (w.think_every if slot == "C" else 0):
					break
			if not w.ok() or got < 0:
				bad.append("%s: nobody took it %s" % [says, _said(w)])
	_check(asked == 40 and bad.is_empty(), "he goes on at him (%d of 40 asked): %s" % [asked, str(bad.slice(0, 4))])


## The other side is to have the tap: every man near it defends, before it is even taken (BrainPlayer._take_square). The
## one whose own man is on to it goes at him though a team-mate is nearer him, and a mid whose man is loose nearby goes
## to that man, not to a place of his own to wait for a handball that isn't coming; and as it is taken each goes on
## with what he is doing, with nothing new to answer. With his man 60 m off, out of the play, he offers himself instead.
func _test_beaten_to_it_every_man_defends() -> void:
	var bb = _cls("BrainBall")
	if _d() == null or bb == null or _cls("BrainPlayer") == null:
		return
	for side: int in [1, -1]:
		var own := 0 if side == 1 else 18
		var him := 18 - own + _slot_index("C")
		var his_man := own + _slot_index("C")
		var mate := own + _slot_index("IR")
		var mid := own + _slot_index("IL")
		for near_by: bool in [true, false]:
			var out := Vector2(float(side), 0.0)
			var loose: int = 18 - own + _slot_index("IR")
			var w = _after_the_hit([[him, Vector2.ZERO], [his_man, out * 1.0 + Vector2(0.0, 7.0)], [mate, out * 4.0],
					[mid, out * 1.0 + Vector2(0.0, -8.0)], [loose, out * (-9.0 if near_by else -60.0) + Vector2(0.0, -9.0)]])
			if w == null:
				return
			var says := "%s, his man %s" % ["home" if side == 1 else "away", "near by" if near_by else "out of the play"]
			_check(w._minds[his_man]._opposite == him and w._minds[mid]._opposite == loose, "%s: who minds whom" % says)
			w.men[him]["move"].set_velocity(out * -5.0)
			w.men[him]["move"].set_target(out * -40.0)
			w.ball.launch(Vector3(out.x * 3.5, 0.0, 3.2), Vector3(out.x * -9.5, 0.0, 0.5))
			for n in w.think_every:
				w.step()
			_check(int(w.ball.mode) != bb.Mode.HELD and w._minds[mid]._gets_there_first(w.view(mid), -side) == him, "%s: he is on to it" % says)
			var at_him: BrainMovement = w.men[his_man]["move"]
			_check(is_inf(at_him.pace) and at_him.target.distance_to(w._pos(him)) < 0.5, "%s: the one whose man he is goes at him: %s" % [says, w._minds[his_man].why])
			_check((w.job_of(mid) == "man") == near_by, "%s: the other mid's job: %s" % [says, w._minds[mid].why])
			var to: float = w.men[mid]["move"].target.distance_to(w._pos(loose))
			_check(not near_by or to < 6.0, "%s: he goes to his man: %.1f m off him" % [says, to])
			var got := -1
			for n in 120:
				w.step()
				if got < 0 and int(w.ball.mode) == bb.Mode.HELD:
					got = n
				if got >= 0 and n == got + w.think_every:
					break
			_check(w.ok() and got >= 0 and w._holder == him and at_him.carry_left() <= 0.0 and (not near_by or w.men[mid]["move"].carry_left() <= 0.0),
					"%s: as he takes it nobody has it to answer: %.2f and %.2f s left, %s, %s" % [says, at_him.carry_left(),
					w.men[mid]["move"].carry_left(), w._minds[his_man].why, w._minds[mid].why])


## What letting his own man go costs counts only as often as theirs would win the ball (BrainPlayer._loose_ball). It drops
## between a team-mate and the other centre, one of them 2 m from it and the other 4 m, and his own man is loose 10 m
## behind it: with his team-mate the nearer he offers himself for the handball, with the other centre the nearer he
## goes to his man.
func _test_he_goes_to_his_man_only_when_theirs_are_likelier_to_have_it() -> void:
	if _d() == null or _cls("BrainPlayer") == null:
		return
	for side: int in [1, -1]:
		var own := 0 if side == 1 else 18
		var out := Vector2(float(side), 0.0)
		var mate := own + _slot_index("C")
		var them := 18 - own + _slot_index("C")
		var me := own + _slot_index("IL")
		var loose: int = 18 - own + _slot_index("IR")
		for ours: bool in [true, false]:
			var w = _after_the_hit([[mate, out * (-2.0 if ours else -4.0)], [them, Vector2(0.0, 4.0 if ours else 2.0)],
					[me, out * 4.0 + Vector2(0.0, -4.0)], [loose, out * -10.0 + Vector2(0.0, -8.0)]])
			if w == null:
				return
			w.ball.launch(Vector3(0.0, 0.0, 1.0), Vector3.ZERO)
			for n in w.think_every:
				w.step()
			var m = w._minds[me]
			var first: int = m._gets_there_first(w.view(me), side if ours else -side)
			var says := "%s, %s the nearer" % ["home" if side == 1 else "away", "his team-mate" if ours else "their centre"]
			_check(w.ok() and m._opposite == loose and first == (mate if ours else them), "%s: the scene %s" % [says, _said(w)])
			_check(w.job_of(me) == ("support" if ours else "man") and not m._blocking, "%s: his job: %s" % [says, m.why])


## A tagger whose own man is about to have the ball stays with him ("sticks to his man and limits his impact",
## "like theyre attached by a cable", DIR-2026-12-18-DNA-CABLE), and goes for it himself when his man is not to
## have it first (BrainPlayer._take_square). The film's own moment (Sydney v Melbourne, seed 47148): Warner is
## jogging in when his ruck taps it out across him, turns over it, takes it at a run and is off square to the way
## he was going, with Sparrow a metre behind him; Sparrow used to leave him for the ball, and was 3.6 m off him
## 0.7 s after he had it. Then the same tap with his man standing 25 m the other side of him. And with the tap going to
## another of theirs, he the nearest of his side to it, he stays on his man too: Sparrow left Warner for Heeney's ball
## (seed 47102) and was 8.7 m off Warner as he took the handball.
func _test_a_tagger_is_with_his_man_as_he_takes_it() -> void:
	var bb = _cls("BrainBall")
	if _d() == null or bb == null or _cls("BrainPlayer") == null:
		return
	var off: Array = []
	for side: int in [1, -1]:
		var me: int = _slot_index("C") + (0 if side == 1 else 18)
		var him: int = _slot_index("C") + (18 if side == 1 else 0)
		for over: int in [1, -1]:
			var turn := Vector2(-side, -side * over)
			for his: bool in [true, false]:
				# Where they are a second before the hit: he has been on him since the throw.
				var w = _after_the_hit([[him, turn * (Vector2(7.5, -0.8) if his else Vector2(31.7, -0.7))],
						[me, turn * (Vector2(8.9, -0.9) if his else Vector2(6.7, -0.7))]], false)
				if w == null:
					return
				w._minds[me]._his_man = him
				w._minds[me].dna_table().tags[w._minds[me]._id] = w._minds[him]._id
				var runs := PlanMind.new()
				runs.targets[him] = turn * (Vector2(-40.0, 2.0) if his else Vector2(31.7, -0.7))
				for k in 36:
					if k != me:
						w._minds[k] = runs
				if his:
					w.men[him]["move"].set_velocity(turn * Vector2(-1.8, 0.1))
					w.men[him]["move"].of_top = 0.2
					w.men[me]["move"].set_velocity(turn * Vector2(-2.2, 0.2))
				w.ball.launch(Vector3(0.0, 0.0, 1.5), Vector3(0.0, 0.0, 6.7), true)
				for n in roundi(1.0 / float(w.step_s)):
					w.step()
				if his:
					w.men[him]["move"].of_top = 1.0
					runs.targets[him] = turn * Vector2(5.2, -40.0)
				var at := turn * Vector2(0.66, -0.35)
				var goes := turn * Vector2(7.4, -2.0)
				w.ball.launch(Vector3(at.x, at.y, 3.25), Vector3(goes.x, goes.y, -2.4))
				w.happen("hitout", w.HOME_RUCK)
				var hit_gap: float = w._pos(me).distance_to(w._pos(him))
				var jobs := {}
				var got := -1
				for n in 240:
					w.step()
					if got < 0 and int(w.ball.mode) == bb.Mode.HELD:
						got = n
					if got < 0:
						jobs[w.job_of(me)] = true
					elif n == got + w.react_steps:
						break
				var says := "%s's tagger, tapped to his %s, %s to have it first" % ["home" if side == 1 else "away",
						"left" if over == 1 else "right", "his man" if his else "his man not"]
				var took: Array = w.happenings.filter(func(h): return h["kind"] == "gather").map(func(h): return int(h["i"]))
				print("  %s: %s before it is taken by %s; %.2f m off him at the hit, %.2f m 0.7 s after it is taken" % [says,
						str(jobs.keys()), str(took), hit_gap, w._pos(me).distance_to(w._pos(him))])
				_check(w.ok() and took == [him if his else me], "%s: taken by %s: %s" % [says, str(took), _said(w)])
				_check(jobs.has("contest") != his, "%s: he goes as %s" % [says, str(jobs.keys())])
				if his:
					off.append(w._pos(me).distance_to(w._pos(him)))
	# About 1.4 m; leaving him for the ball and coming back it was 2.5 m.
	_check(off.size() == 4 and off.max() < 2.0, "he goes with him: %s m off him" % str(off))
	for side: int in [1, -1]:
		var me: int = _slot_index("C") + (0 if side == 1 else 18)
		var him: int = _slot_index("C") + (18 if side == 1 else 0)
		var other: int = _slot_index("IR") + (18 if side == 1 else 0)
		for sooner: bool in [true, false]:
			var out := Vector2(-side, 0.0)
			var w = _after_the_hit([[him, out * 8.0], [me, out * 6.9], [other, out * (2.0 if sooner else -30.0)]])
			if w == null:
				return
			w._minds[me]._his_man = him
			w._minds[me].dna_table().tags[w._minds[me]._id] = w._minds[him]._id
			w.ball.roll(Vector2.ZERO, Vector2.ZERO)
			var job := str(w._minds[me].think(me, w.view(me), w.ground, null)["job"])
			_check(w._minds[me]._gets_there_first(w.view(me), side) == me and job == ("tag" if sooner else "contest"),
					"%s's tagger, the first of his side to it, %s: %s (%s)" % ["home" if side == 1 else "away",
					"another of theirs to have it before him" if sooner else "nobody of theirs near", job, w._minds[me].why])


## A ruck waiting to help at the tapped ball goes by the man everybody has first to it, and nobody counts on a ruck
## there until somebody has had the ball, himself no more than the rest (BrainPlayer._gets_there_first). Right over it, with one of
## theirs the next to it, he holds off on his own side of it, a long handball away; with a team-mate the next, he is off
## at goal to be the option.
func _test_a_ruck_helps_by_who_everybody_has_first() -> void:
	for side: int in [1, -1]:
		var own := 0 if side == 1 else 18
		var me := own + _slot_index("RUCK")
		for ours: bool in [false, true]:
			var next := _slot_index("C") + (own if ours else 18 - own)
			var w = _after_the_hit([[me, Vector2(-0.9 * float(side), 0.0)], [next, Vector2(0.0, 3.0)]])
			if w == null:
				return
			w.ball.roll(Vector2.ZERO, Vector2(0.01, 0.0))
			var m = w._minds[me]
			m.think(me, w.view(me), w.ground, null)
			m._blocking = false
			m._away = Vector2.ZERO
			var here: Vector2 = w._pos(me)
			var out := {"target": here}
			m._support(w.view(me), w.ground, here, out)
			var to: float = (out["target"] as Vector2).x * float(side)
			_check(m._gets_there_first(w.view(me), 0) == next and (to > 5.0 if ours else (to < -3.0 and to > -11.0)),
					"%s's ruck over the ball, %s the next to it: he %s: to %s" % ["home" if side == 1 else "away",
					"a team-mate" if ours else "one of theirs", "is off at goal" if ours else "holds off behind it", str(out["target"])])


## A bounce that leaves a mid still meeting the ball within an arm's reach of where he meant
## to is nothing new to him: he runs on. One that takes it somewhere else is. (From the held
## branch's roles suite, every mid now meeting it so.)
func _test_he_keeps_running_for_a_ball_he_will_still_meet() -> void:
	var mid := _slot_index("IL")
	for same in [true, false]:
		var w = _after_the_hit([[mid, Vector2(-6.0, 0.0)]])
		if w == null:
			return
		w.ball.roll(Vector2(0.0, 0.0), Vector2(0.01, 0.0))
		var mind = w._minds[mid]
		var dice := RandomNumberGenerator.new()
		dice.seed = WORLD_SEED
		mind.think(mid, w.view(mid), w.ground, dice)
		w._heard[mid] = w.happenings.size()
		w.happen("landing")
		w.ball.roll(Vector2(0.2, 0.0) if same else Vector2(0.0, 4.0), Vector2(0.01, 0.0))
		var out: Dictionary = mind.think(mid, w.view(mid), w.ground, dice)
		_check(str(out["job"]) == "contest" and out.has("react_at") != same, "the ball lands %s: %s" % [
				"where he was going" if same else "4 m away", str(out)])


## A mid runs onto the ball, not to a place where he stands and waits for it: coming 3 to 6
## m from anywhere round it for a ball in the air, he is moving when he gets it. Flat out
## for a ball he has to run for; easing up for one that hangs in the air.
func _test_he_and_the_ball_get_there_together() -> void:
	var c := _slot_index("C")
	var paces: Array = []
	for far in [3.0, 4.0, 5.0, 6.0]:
		for turn in 6:
			var w = _after_the_hit([[c, Vector2(2.0, 1.0) + Vector2(far, 0.0).rotated(turn * PI / 3.0)]])
			if w == null:
				return
			w.ball.launch(Vector3(-2.0, 1.0, 2.4), Vector3(2.0, 0.0, 8.5))
			for n in 160:
				w.step()
				if int(w.ball.holder) >= 0:
					break
			if int(w.ball.holder) == c:
				paces.append(w.men[c]["move"].vel.length())
	paces.sort()
	_check(paces.size() == 24 and float(paces[0]) > 0.5 and _median(paces) > 1.5,
			"%d of 24 he takes on the run, at %.1f m/s in the middle and %.1f at the slowest" % [
			paces.size(), _median(paces) if not paces.is_empty() else 0.0, float(paces[0]) if not paces.is_empty() else 0.0])
	for hangs in [false, true]:
		var w = _after_the_hit([[c, Vector2(-6.0, 0.0)]])
		if w == null:
			return
		if hangs:
			w.ball.launch(Vector3(0.0, 0.0, 2.4), Vector3(0.0, 0.0, 12.0))
		else:
			w.ball.roll(Vector2.ZERO, Vector2(0.01, 0.0))
		var dice := RandomNumberGenerator.new()
		dice.seed = WORLD_SEED
		var out: Dictionary = w._minds[c].think(c, w.view(c), w.ground, dice)
		var mv = w.men[c]["move"]
		mv.set_target(out["target"], out.get("going", Vector2.ZERO), out.get("changing", Vector2.ZERO), out.get("near", 0.0), out.get("pace", 0.0))
		for n in 40:
			mv.step(0.025)
		var goes: float = mv.vel.length()
		var best: float = mv.top * (1.0 - exp(-1.0 / mv.tau))
		_check(absf(goes - best) < 1e-3 if not hangs else (goes > 0.0 and goes < 0.6 * best),
				"%s he is going %.1f m/s a second on, his best being %.1f: %s" % [
				"a ball hanging in the air" if hangs else "a ball on the ground 6 m off", goes, best, str(out)])


## A man who takes it on the run does not slow for having it ("collecting it on the run",
## DIR-2026-12-13-ONTHERUN): until he can have made anything of it, reaction_s on, he is never going slower
## than he took it, coming to a ball in the air from anywhere round it, to one lying still, or off up the
## ground as a team-mate's handball finds him, whichever side has it.
func _test_he_does_not_slow_as_he_takes_it() -> void:
	var c := _slot_index("C")
	var took := 0
	var bad: Array = []
	for far in [3.0, 4.0, 5.0, 6.0]:
		for turn in 6:
			var w = _after_the_hit([[c, Vector2(2.0, 1.0) + Vector2(far, 0.0).rotated(turn * PI / 3.0)]])
			if w == null:
				return
			w.ball.launch(Vector3(-2.0, 1.0, 2.4), Vector3(2.0, 0.0, 8.5))
			var kept := _his_pace_as_he_takes_it(w, c)
			if kept[0] > 1.0:
				took += 1
				if kept[1] < kept[0] - 1e-3:
					bad.append("%.0f m off, turn %d: took it at %.1f m/s, then %.1f" % [far, turn, kept[0], kept[1]])
	_check(bad.is_empty() and took >= 12, "%d of 24 took it going, and none slowed for it: %s" % [took, str(bad.slice(0, 4))])
	# A ball lying still, that he can only stop at: picked up on the run, however long until he next looks round.
	bad.clear()
	for k in 10:
		var w = _after_the_hit([[c, Vector2(0.0, 6.0 + 0.2 * float(k))]])
		if w == null:
			return
		w.ball.roll(Vector2.ZERO, Vector2.ZERO)
		var kept := _his_pace_as_he_takes_it(w, c)
		if kept[0] < 2.0 or kept[1] < kept[0] - 1e-3:
			bad.append("%.1f m off: took it at %.1f m/s, then %.1f" % [6.0 + 0.2 * float(k), kept[0], kept[1]])
	_check(bad.is_empty(), "he picks up a ball lying still without slowing for it once he has it: %s" % str(bad.slice(0, 4)))
	for side in [1, -1]:
		var own := 0 if side == 1 else 18
		var to := own + c
		var by := own + _slot_index("IR")
		var up := Vector2(float(side), 0.0)
		var w = _choice_world(by, [[by, Vector2(0.0, 2.5), 70, 50], [to, up * -4.0, 70, 50]])   # he runs past the giver
		if w == null:
			return
		w._holder = by
		w._held_from = w.steps - w.react_steps
		for h in [["throwup"], ["hitout", w.HOME_RUCK], ["gather", by]]:
			w.callv("happen", h)
		var gives := PlanMind.new()
		gives.plays[by] = {"ball": "handball", "to": to}
		w._minds[by] = gives
		w.men[to]["move"].set_velocity(up * 6.0)
		w.men[to]["move"].set_target(up * 60.0)
		var kept := _his_pace_as_he_takes_it(w, to)
		_check(w.ok() and kept[0] > 5.9 and kept[1] >= kept[0] - 1e-3, "%s, a handball to a man off up the ground: he takes it at %.1f m/s and is never under %.1f %s" % [
				"home" if side == 1 else "away", kept[0], kept[1], _said(w)])


## [how fast man `i` is going as he gets the ball in `w`, the slowest he goes from then until just before he can
## answer having it], or [-1, INF] when somebody else gets it or nobody does.
func _his_pace_as_he_takes_it(w, i: int) -> Array:
	for n in 160:
		w.step()
		if _just_now(w).any(func(h): return str(h[0]) == "gather"):
			break
	if int(w.ball.holder) != i:
		return [-1.0, INF]
	var had: float = w.men[i]["move"].vel.length()
	var least := INF
	for n in w.react_steps - 1:
		w.step()
		if int(w.ball.holder) != i:
			break
		least = minf(least, w.men[i]["move"].vel.length())
	return [had, least]


## Dice that always say yes: the man tries every chance he is given (a holder's 12 in 20
## and a man's without it 10 both come up), so a test sees where the chance takes him.
class Always extends RefCounted:
	func randf() -> float:
		return 0.0
	func randf_range(from: float, _to: float) -> float:
		return from


## How long `player` takes from a stand at `from` to `to`, run on his own
## BrainMovement in hundredths of a second.
func _arrival(bm, d, player: Dictionary, from: Vector2, to: Vector2, near := 0.0, pace := 0.0) -> float:
	var mv = bm.new(bm.speed_of(player), d, from)
	mv.set_target(to, Vector2.ZERO, Vector2.ZERO, near, pace)
	for n in 1000:
		if mv.pos.distance_to(to) < near + STEP_EPS:
			return float(n) * 0.01
		mv.step(0.01)
	return INF


## The most a man coming `way` at a ball rolling at `roll` can be going to meet it no harder than
## `limit` (every hundredth of a metre a second tried), -1 when he cannot.
func _cleanest(way: Vector2, roll: Vector2, limit: float) -> float:
	for n in range(2000, -1, -1):
		if (roll - way.normalized() * float(n) * 0.01).length() <= limit:
			return float(n) * 0.01
	return -1.0


## A job ends only on its own list in jobs.json: every end on it is either one
## a man can tell yet (BrainPlayer.SEEN) or named as waiting for a later step
## (BrainPlayer.LATER), never both, and a mind given a job with an end it does
## not know refuses by name.
func _test_every_job_end_is_known() -> void:
	var bp = _cls("BrainPlayer")
	var bd = _cls("BrainData")
	var d = _d()
	if bp == null or bd == null or d == null:
		return
	var bad: Array = []
	var ids := 0
	for name in d.rules["jobs"]:
		for e in (d.rules["jobs"][name] as Dictionary).get("ends", []):
			ids += 1
			var id := str(e["id"])
			if (bp.SEEN as Array).has(id) == (bp.LATER as Array).has(id):
				bad.append("%s: %s" % [name, id])
	_check(ids > 0 and bad.is_empty(), "each of the %d job ends is known, once: %s" % [ids, str(bad)])
	var odd = bd.load_shipped()
	((odd.rules["jobs"]["man"] as Dictionary)["ends"] as Array).append({"id": "made_up", "text": "x", "src": ["LAWS26"]})
	var two := _sides()
	var said := ""
	for m in bp.both_sides(odd, two[0], two[1]):
		said += str(m.problems)
	_check(said.contains("made_up"), "a job with an end nobody knows is refused by name: %s" % said.substr(0, 160))


## FR-6 and his 5 Dec ruling (a player does not "suddenly do a 180" for "a
## short, lateral handball 80 metres away"): the same ball-up with a handball
## by the far full back thrown in mid-play is the same to the bit, and no job
## changes for it.
func _test_far_off_handball_changes_nothing() -> void:
	if _cls("BrainPlayer") == null:
		return
	var ends: Array = []
	for with_handball in [false, true]:
		var log = _log()
		var w = _whole(_world(_players(), RUCK_SEED, log, [], WORLD_GROUND, true), "the far-off handball")
		if w == null:
			return
		# Before the hit, again when men are running at the ball, and once one has it.
		for n in 150:
			if with_handball and n in [45, 62, 75, 130]:
				w.happen("handball", 18)
			w.step()
		_check(w.ok(), "the passage runs on: %s" % _said(w))
		ends.append([_state(w), log.jobs_text()])
	_check(ends[0] == ends[1], "a far-off handball changes nobody's run and nobody's job")


## A back stays an arm's reach goal side of his man and runs with him
## (jobs.json `man`): his man leads up the ground, across it and back to goal;
## the back never stops dead while his man runs, stays goal side of him, and a
## back as quick as his man is never left more than a stride or two behind.
func _test_back_runs_with_his_man() -> void:
	var d = _d()
	if d == null or _cls("BrainPlayer") == null:
		return
	var quick := func(p): (p["attr"] as Dictionary)["speed"] = 75
	var two := _sides()
	two = [_with_change(two[0], "FF", quick), _with_change(two[1], "FB", quick)]
	var ff := _slot_index("FF")
	var fb := 18 + _slot_index("FB")
	var minds := _players(two)
	if minds.is_empty():
		return
	var lead := PlanMind.new()
	minds[ff] = lead
	var w = _whole(_world(minds, WORLD_SEED, null, two), "the back and his man")
	if w == null:
		return
	var reach := float(d.number("gather_reach"))
	var goal: Vector2 = w.ground.goal_centre(1)
	var start: Vector2 = (w.men[ff]["move"]).pos
	var furthest := 0.0
	var stops := 0
	# Steps on the wrong side of him while he leads up and across, and once he
	# has doubled back towards goal (where a forward can beat his man).
	var wrong := [0, 0]
	var ran := 0.0
	for n in 400:
		lead.targets[ff] = start + (Vector2(-25.0, 0.0) if n < 160 else (Vector2(-25.0, 20.0) if n < 280 else Vector2.ZERO))
		w.step()
		var his: Vector2 = (w.men[ff]["move"]).pos
		var mine: Vector2 = (w.men[fb]["move"]).pos
		ran += (w.men[ff]["move"]).vel.length() * float(w.step_s)
		furthest = maxf(furthest, his.distance_to(mine))
		if (w.men[ff]["move"]).vel.length() > 3.0 and (w.men[fb]["move"]).vel.length() < 0.5:
			stops += 1
		if mine.distance_to(goal) > his.distance_to(goal) + 0.5:
			wrong[0 if n < 280 else 1] += 1
	# He thinks a quarter second apart, so a turn costs him up to that at his
	# man's pace on top of the arm's reach he stands off.
	var most := reach + 0.25 * float((w.men[ff]["move"]).top) * 2.0
	_check(w.ok() and ran > 40.0 and stops == 0 and furthest <= most,
			"the back goes with his man over %.0f m: never more than %.2f m off him (%.2f allowed), stopped dead %d steps: %s" % [
			ran, furthest, most, stops, _said(w)])
	_check(wrong[0] == 0, "he stays goal side of him up the ground and across: %d of 280 steps more than half a metre wrong side (%d of 120 once he doubles back)" % [
			wrong[0], wrong[1]])


## The same teams, ground and seed give the same passage and the same jobs with
## the 36 men's own minds; another seed does not; and nobody passes his own top
## speed (FR-14, test (a) and (f) again with real minds).
func _test_jobs_play_the_same_twice() -> void:
	if _cls("BrainPlayer") == null:
		return
	var seen: Array = []
	var over := ""
	for s in [RUCK_SEED + 3, RUCK_SEED + 3, RUCK_SEED + 4]:
		var log = _log()
		var w = _whole(_world(_players(), s, log, [], WORLD_GROUND, true), "the same twice")
		if w == null:
			return
		for n in 160:
			w.step()
			for m in w.men:
				if (m["move"]).vel.length() > (m["move"]).top + EPS:
					over = "%s at %.2f m/s" % [str(m["name"]), (m["move"]).vel.length()]
		seen.append([_state(w), log.text(), log.jobs_text()])
	_check(seen[0] == seen[1], "the same seed gives the same passage and the same jobs")
	_check(seen[0] != seen[2], "another seed gives another passage")
	_check(over == "", "nobody runs faster than his own top speed: %s" % over)


## Man 0 says at his third think that he answers something new then, with
## nothing having happened; his job changes at that think only when `changes`.
class JobMind extends RefCounted:
	var _changes := false
	var _thinks := 0

	func _init(changes: bool) -> void:
		_changes = changes

	func think(i: int, view, _ground, _dice) -> Dictionary:
		var out := {"target": view.pos_of(i), "job": "man", "why": "a test"}
		if i != 0:
			return out
		_thinks += 1
		if _thinks == 3:
			out["react_at"] = view.t
			if _changes:
				out["job"] = "contest"
		elif _thinks > 3 and _changes:
			out["job"] = "contest"
		return out
