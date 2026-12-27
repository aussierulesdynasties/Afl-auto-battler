extends "res://tests/brain_kit.gd"
## The players' brain at a centre ball-up (TODO row 232): what the man with the ball does with it.
## His options weighed against each other in points of the next score (run on, handball, kick, shot),
## his one look for the open man, how hard he handballs, where a kick goes and how far it strays,
## bouncing it on the run, and the world doing what he decides. The shared kit is tests/brain_kit.gd.
## Run through tests/run_brain_with_ball_tests.gd.
## Seeded by design: every ball-up draws from a RandomNumberGenerator seeded per test; no match,
## season or draft is played.

## Times a man is asked, in a world, whether he sees the open man: every answer is checked
## against his own draw (his one look), which proves the rule on its own; the count beside it is
## only a second look (each is three whole thinks: 400 took this one check three minutes).
const LOOKS := 100


func run() -> void:
	failures.clear()
	checks = 0
	_t("_test_a_caught_man_handballs_hangs_on_or_spills")
	_t("_test_a_handball_meets_a_running_man")
	_t("_test_a_handball_is_hit_harder_the_further")
	_t("_test_where_he_kicks_it")
	_t("_test_vision_decides_whether_he_sees_where_to_kick_it")
	_t("_test_a_kick_strays_by_his_kicking_and_who_is_on_him")
	_t("_test_a_shot_at_goal_is_worth_what_it_scores")
	_t("_test_a_kick_flies_through_the_air")
	_t("_test_the_ball_he_kicks_comes_down_where_it_goes")
	_t("_test_his_handball_goes_to_his_nearest_team_mate")
	_t("_test_one_of_theirs_may_get_a_hand_in_on_a_handball")
	_t("_test_what_he_does_goes_by_who_is_near_him")
	_t("_test_he_can_miss_the_open_man")
	_t("_test_he_runs_while_it_is_worth_most")
	_t("_test_he_is_rid_of_it_before_the_line")
	_t("_test_a_handball_is_the_mans_it_is_meant_for")
	_t("_test_a_second_man_and_the_man_on_him")
	_t("_test_the_world_does_what_he_decides")
	_t("_test_a_running_bounce_comes_back_to_his_hands")
	_t("_test_he_bounces_it_every_so_often")
	_t("_test_running_too_far_is_a_free_kick")
	_t("_test_he_bounces_it_before_a_man_gets_to_him")
	print(Ran.line("Brain with the ball", self))


## Caught, he tries the handball first, his Handballing against the tackler's Pressure;
## if he cannot, his Contested ball against that Pressure hangs on to it (a ball-up) or
## it spills (DIR-2026-12-13-CAUGHT, "A. Handball first (Recommended)"). The board's
## examples are here: Viney 95 on Daicos 73 and 78 (43, 31, 26) and Neale 60 and 90
## (39, 31, 30). With no team-mate near enough for a handball it is hang on or spill.
func _test_a_caught_man_handballs_hangs_on_or_spills() -> void:
	var mid := Vector2(3.0, 2.0)
	var by := mid + Vector2(0.0, 0.6)
	var cases := [   # [what, holder, tackler, Handballing, Contested ball, Pressure, where the team-mate is, the board's words]
		["Viney has Daicos", 24, 7, 73, 78, 95, mid + Vector2(2.0, 0.0), [43, 31, 26]],
		["Viney has Neale", 24, 7, 60, 90, 95, mid + Vector2(2.0, 0.0), [39, 31, 30]],
		["a home man held by an away man", 6, 25, 90, 40, 45, mid + Vector2(-2.0, 0.0), []],
		["nobody to give it to", 24, 7, 73, 78, 95, Vector2.INF, []],
	]
	for c in cases:
		var h := int(c[1])
		var t := int(c[2])
		var there := [[h, mid, 50, 50, c[3], c[4]], [t, by, c[5], 50]]
		var w = _tackle_world(h, there)
		if w == null:
			return
		var mates: Array = range(0 if h < 18 else 18, 18 if h < 18 else 36).filter(func(k): return k != h)
		for k in mates:
			var far := Vector2(-40.0, 20.0) + Vector2(0.0, -2.5) * float(k % 18)
			there.append([k, far if k != mates[0] or c[6] == Vector2.INF else c[6]])
		var got := {}
		for n in TACKLES:
			_caught(w, h, t, there)
			w.over = ""
			w.step()
			var last: Dictionary = (w.happenings as Array).back()
			got[str(last["kind"])] = int(got.get(str(last["kind"]), 0)) + 1
			if not w.ok() or int(last["i"]) != h:
				_check(false, "%s: %s %s" % [c[0], str(last), _said(w)])
				return
			(w.happenings as Array).clear()
			w._heard.fill(0)
		var away: float = float(c[3]) / float(c[3] + c[5]) if c[6] != Vector2.INF else 0.0
		var held := (1.0 - away) * float(c[4]) / float(c[4] + c[5])
		var want := {"handball": away, "ball_up": held, "spill": 1.0 - away - held}
		var ok := got.size() == (3 if away > 0.0 else 2)
		for k in want:
			var p := float(want[k])
			ok = ok and absf(float(got.get(k, 0)) - p * TACKLES) <= PACK_SPREADS * sqrt(TACKLES * p * (1.0 - p)) + 0.5
		_check(ok, "%s, %d times: %s, %s expected" % [c[0], TACKLES, str(got), str(want)])
		if not (c[7] as Array).is_empty():
			var told: Array = c[7]   # whole numbers that add to 100, so one may be a whole one out
			_check(absf(away * 100.0 - told[0]) < 1.0 and absf(want["spill"] * 100.0 - told[1]) < 1.0 and absf(held * 100.0 - told[2]) < 1.0,
					"%s comes to what the director was shown: %s" % [c[0], str(want)])


## Wherever his team-mate is and whichever way he runs, a handball comes down to the height
## it left at just where that man is then, at the pace aimed unless only a harder one gets
## there; one that cannot be given is one no time in the air would have made.
func _test_a_handball_meets_a_running_man() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var g := float(d.number("gravity_mps2"))
	var most := float(d.number("handball_most_mps"))
	var from := Vector2(3.0, -2.0)
	var worst := 0.0
	var given := 0
	var bad: Array = []
	for far in [0.5, 2.0, 4.0, 6.0, 8.0, 11.0]:
		for fast in [0.0, 3.0, 6.0, 8.5]:
			for turn in 8:
				for aimed in [0.0, 7.1, 7.7]:
					var off := Vector2(far, 0.0).rotated(0.3)
					var run := Vector2(fast, 0.0).rotated(0.3 + float(turn) * PI / 4.0)
					var out: Vector3 = bb.handball_velocity(from, from + off, run, aimed, most, g)
					var least := _least_to_meet(off, run, g)
					if out == Vector3.ZERO:
						if least <= most:
							bad.append([far, fast, turn, aimed, "not given", least])
						continue
					given += 1
					var t := 2.0 * out.z / g
					worst = maxf(worst, (Vector2(out.x, out.y) * t).distance_to(off + run * t))
					var want := maxf(aimed, least)   # trying every millisecond can miss the very least by a hair
					if out.length() > want + 0.001 or out.length() < want - 0.01 or out.length() > most + 0.001:
						bad.append([far, fast, turn, aimed, out.length(), least])
	_check(bad.is_empty() and given > 300 and worst < 0.001, "%d handballs meet their man, %.5f m off at worst: %s" % [
			given, worst, str(bad.slice(0, 4))])
	var flat: Vector3 = bb.handball_velocity(from, from + Vector2(4.0, 0.0), Vector2.ZERO, 7.4, most, g)
	_check(2.0 * flat.z / g < 0.62, "of the two ways there he takes the quick flat one: %.2f s in the air" % (2.0 * flat.z / g))


## The least pace, in m/s, a handball needs to meet a man `off` from it who keeps running at `run`,
## trying every time in the air.
func _least_to_meet(off: Vector2, run: Vector2, g: float) -> float:
	var least := INF
	for n in range(1, 2200):
		var t := float(n) * 0.001
		least = minf(least, Vector3(off.x / t + run.x, off.y / t + run.y, g * t * 0.5).length())
	return least


## How hard he hits it (DIR-2026-12-13-PACE, "A. Harder the further (Recommended)"): 27 km/h
## to a man up to 5 m off, 35 at 6.5 m, 37 at 10 m, climbing steadily between; on both
## sides, caught or not, and straight to the tackler too, as they all leave his hand here.
func _test_a_handball_is_hit_harder_the_further() -> void:
	var bb = _cls("BrainBall")
	if bb == null:
		return
	# [how far off, the slowest and the quickest it may leave], by hand from the answer.
	var told := [[0.6, 7.1, 7.7], [2.0, 7.1, 7.7], [4.95, 7.1, 7.7], [5.75, 8.45, 8.75], [6.5, 9.8, 9.8],
			[8.25, 10.1, 10.1], [10.0, 10.4, 10.4], [10.9, 10.4, 10.4]]
	for h in [6, 24]:
		var o := 18 if h == 24 else 0
		var mid := Vector2(3.0, 2.0)
		var there := [[h, mid, 50, 50], [o + 7, mid + Vector2(1.0, 0.0), 50, 50]]
		for k in 36:
			if k != h and k != o + 7:
				there.append([k, Vector2(-40.0 if k < 18 else 40.0, 20.0 - 2.5 * (k % 18)), 50, 50])
		var w = _tackle_world(h, there)
		if w == null:
			return
		for c in told:
			var low := INF
			var high := 0.0
			var off := 0.0
			for n in 400:
				_stand(w, there)
				_hand_ball(w, h)
				var at := Vector2(w.ball.pos.x, w.ball.pos.y) + Vector2(float(c[0]), 0.0).rotated(0.1 * float(n))
				(w.men[o + 7]["move"]).pos = at
				if not w._handball_to(h, o + 7):
					off = INF
					break
				low = minf(low, w.ball.vel.length())
				high = maxf(high, w.ball.vel.length())
				off = maxf(off, (Vector2(w.ball.vel.x, w.ball.vel.y) * 2.0 * w.ball.vel.z / w._g).distance_to(at - Vector2(w.ball.pos.x, w.ball.pos.y)))
			var spread := float(c[2]) - float(c[1])
			_check(w.ok() and low >= float(c[1]) - 0.005 and high <= float(c[2]) + 0.005 and off < 0.01
					and high - low >= spread * 0.9 and high - low <= spread + 0.01,
					"%s, a man %.2f m off: it leaves at %.2f to %.2f m/s (%.2f to %.2f told), %.3f m off him" % [
					"home" if h < 18 else "away", c[0], low, high, c[1], c[2], off])


## The handball: 0.7 s after he is caught and no sooner, to the nearest of his own side
## who is not in the ruck contest, as hard as how far off he is asks (handball_pace) or
## as the distance needs, never over 10.4; it meets a man running across in
## stride, and is his even with one of theirs at his elbow who never wins a ball, unless
## it hangs in the air past that man's 0.7 s (8 m off). A man 13 m off is too far.
func _test_his_handball_goes_to_his_nearest_team_mate() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var mid := Vector2(3.0, 2.0)
	var aimed: Array = d.range_of("handball_aimed_mps")
	var most := float(d.number("handball_most_mps"))
	for c in [["beside him", Vector2(0.9, 0.0), Vector2.ZERO], ["4 m off", Vector2(0.0, -4.0), Vector2.ZERO],
			["running across 3 m off", Vector2(3.0, -5.0), Vector2(0.0, 6.0)],
			["running at him", Vector2(9.0, 0.0), Vector2(-6.0, 0.0)],
			["8 m off", Vector2(-8.0, 0.0), Vector2.ZERO], ["13 m off", Vector2(-13.0, 0.0), Vector2.ZERO]]:
		# One of theirs at his mate's elbow, and one in the way.
		var at: Vector2 = mid + c[1]
		var run: Vector2 = c[2]
		var there := [[24, mid, 50, NEXT_TO_NOTHING, 99, 99], [7, mid + Vector2(0.0, 0.6), 50, 50],
				[25, at, 50, 50], [6, at + Vector2(0.3, 0.6), NEXT_TO_NOTHING, 50, 50, NEXT_TO_NOTHING]]
		for k in 18:
			if k != 6 and k != 7:
				there.append([18 + k, Vector2(-40.0, 20.0 - 2.5 * k), 50, 50])
		var w = _tackle_world(24, there, {25: at + run * 10.0, 6: at + Vector2(0.3, 0.6) + run * 10.0})
		if w == null:
			return
		w._pressure[7] = NEXT_TO_NOTHING   # he always gets it away
		_caught(w, 24, 7, there)
		w._caught_from = w.steps
		for k in [25, 6]:   # on the run from the first step, not pulling up where he stood
			(w.men[k]["move"]).set_velocity(run)
			(w.men[k]["move"]).set_target(w._minds[0].targets[k])
		var out := -1
		var pace := 0.0
		var flown := 0
		var far: Array = [0.0, 0.0]   # how far off his mate is before and after the step it leaves in
		var needs: Array = [0.0, 0.0]   # and the least pace that meets him
		var g := float(d.number("gravity_mps2"))
		for n in 120:
			var mate = w.men[25]["move"]
			if out < 0:
				far[0] = mid.distance_to(mate.pos)
				needs[0] = _least_to_meet(mate.pos - mid, mate.vel, g)
			w.step()
			if out < 0 and int(w.ball.mode) != bb.Mode.HELD:
				out = n + 1
				pace = w.ball.vel.length()
				far[1] = mid.distance_to(mate.pos)
				needs[1] = _least_to_meet(mate.pos - mid, mate.vel, g)
			elif out > 0 and int(w.ball.mode) == bb.Mode.HELD:
				flown = n + 1 - out
				break
		var said: Array = (w.happenings as Array).filter(func(h): return str(h["kind"]) in ["handball", "gather", "ball_up", "spill"]).map(
				func(h): return [h["kind"], h["i"]])
		if c[0] == "13 m off":
			_check(w.ok() and not said.any(func(x): return x[0] == "handball") and out == w.react_steps,
					"nobody within reach of a handball: he cannot give one: %s" % str(said))
			continue
		var slow: bool = flown > w.react_steps
		_check(w.ok() and out == w.react_steps and said.size() >= 2 and said[0] == ["handball", 24]
				and (said[1] == ["gather", 25] or (slow and said[1] == ["gather", 6])) and slow == (c[0] == "8 m off"),
				"%s: it goes 0.7 s after he is caught, and to him: step %d, %s %s" % [c[0], out, str(said), _said(w)])
		var least := minf(w.handball_pace(far[0], float(aimed[0])), w.handball_pace(far[1], float(aimed[0])))
		var hardest := maxf(w.handball_pace(far[0], float(aimed[1])), w.handball_pace(far[1], float(aimed[1])))
		_check(pace >= maxf(least, minf(needs[0], needs[1])) - 0.05 and pace <= maxf(hardest, maxf(needs[0], needs[1])) + 0.05
				and pace <= most + 0.001, "%s: it leaves at %.2f m/s, %.2f s in the air" % [c[0], pace, flown * float(w.step_s)])


## A handball on its way to him is the waiting man's, but one of theirs who can reach it
## too may get a hand in: his Contested ball counts handball_reach_in_share of the
## waiting man's (DIR-2026-12-13-LOOSE, "a: but tune to be closer to real"), each such man
## the same. The tackler, his arms full, and team-mates count for nothing, and nor does a
## man of theirs just out of reach. A spill gives nobody a hand on it for that 0.7 s.
func _test_one_of_theirs_may_get_a_hand_in_on_a_handball() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var share := float(d.number("handball_reach_in_share"))
	var mid := Vector2(3.0, 2.0)
	var mate := mid + Vector2(0.7, 0.0)
	for c in [["one at his elbow", [[6, mate + Vector2(0.0, 0.5), 80]]], ["two", [[6, mate + Vector2(0.0, 0.5), 80], [8, mate + Vector2(0.0, -0.5), 40]]],
			["one just out of reach", [[6, mate + Vector2(1.5, 0.0), 99]]]]:
		var there := [[24, mid, 50, 50, 99, 50], [7, mid + Vector2(-0.6, 0.0), 50, 50, 50, 99], [25, mate, 50, 50, 50, 60],
				[26, mid + Vector2(0.0, 0.75), 50, 50, 50, 99]]
		for o in c[1]:
			there.append([o[0], o[1], 50, 50, 50, o[2]])
		for k in 36:
			if not there.any(func(t): return int(t[0]) == k):
				there.append([k, Vector2(-40.0 if k < 18 else 40.0, 20.0 - 2.5 * (k % 18)), 50, 50])
		var w = _tackle_world(24, there)
		if w == null:
			return
		w._pressure[7] = NEXT_TO_NOTHING
		var won := {}
		for n in TACKLES:
			_caught(w, 24, 7, there)
			w.over = ""
			w.step()
			for q in 8:
				if int(w.ball.mode) != bb.Mode.HELD:
					w.step()
			won[int(w.ball.holder)] = int(won.get(int(w.ball.holder), 0)) + 1
			(w.happenings as Array).clear()
			w._heard.fill(0)
		var sum := 60.0
		var in_reach: Array = (c[1] as Array).filter(func(o): return (o[1] as Vector2).distance_to(mate) < 1.0)
		for o in in_reach:
			sum += share * float(o[2])
		var ok: bool = w.ok()
		var says: Array = []
		for m in [[25, 60.0]] + in_reach.map(func(o): return [o[0], share * float(o[2])]):
			var p := float(m[1]) / sum
			says.append("man %d %d, %.0f expected" % [int(m[0]), int(won.get(int(m[0]), 0)), p * TACKLES])
			ok = ok and absf(float(won.get(int(m[0]), 0)) - p * TACKLES) <= PACK_SPREADS * sqrt(TACKLES * p * (1.0 - p)) + 0.5
		_check(ok and won.size() == in_reach.size() + 1, "%s, %d handballs: %s; %s %s" % [c[0], TACKLES, ", ".join(says), str(won), _said(w)])


## What he does with it goes by who is near him, as he weighs it (DIR-2026-12-13-HOLDER: "a fast
## player will use his legs, a powerful player might try to break the tackle or fend off the
## tackler / a player who is neither fast or strong relative to his direct opponent would
## probably try to quickly dispose of it / ... a player wont try to take on the tackler just
## because they can, they will do it if they dont have a better option at that moment"). In the
## same picture, with one usual presser (Pressure 67) on him: running on is worth more to a
## quicker man and to a stronger one; worth less with a second man on him; a team-mate in the
## clear is worth more to handball to ahead of him than behind, and more clear than with a man
## on him. Whatever he does is the option worth most (BrainPlayer.options).
func _test_what_he_does_goes_by_who_is_near_him() -> void:
	var off := Vector2(0.0, 2.0)
	var on := [off, 70, 50, 67]
	for side in [1, -1]:
		var at := Vector2(3.0, 2.0) * float(side)
		var h := 6 if side == 1 else 24
		var o := 24 if side == 1 else 6
		var scene := func(speed: int, strength: int, theirs: Array, mates: Array) -> Dictionary:
			var there := [[h, at, speed, strength]]
			for n in theirs.size():
				there.append([o + n, at + (theirs[n][0] as Vector2) * float(side), theirs[n][1], theirs[n][2], 50, theirs[n][3]])
			for n in mates.size():
				there.append([h + 1 + n, at + (mates[n] as Vector2) * float(side), 70, 50])
			var w = _choice_world(h, there)
			return _weighed(w, h) if w != null else {}
		var quick: Dictionary = scene.call(80, 50, [on], [])
		var slow: Dictionary = scene.call(60, 50, [on], [])
		var strong: Dictionary = scene.call(70, 80, [on], [])
		var weak: Dictionary = scene.call(70, 40, [on], [])
		var two: Dictionary = scene.call(70, 50, [on, [Vector2(-2.9, 0.0), 50, 50, 67]], [])
		var one: Dictionary = scene.call(70, 50, [on], [])
		var ahead: Dictionary = scene.call(70, 50, [on], [Vector2(6.0, -1.0)])
		var behind: Dictionary = scene.call(70, 50, [on], [Vector2(-6.0, -1.0)])
		var marked: Dictionary = scene.call(70, 50, [on, [Vector2(7.5, -1.0), 50, 50, 67]], [Vector2(6.0, -1.0)])
		var all := [quick, slow, strong, weak, two, one, ahead, behind, marked]
		if all.any(func(x): return (x as Dictionary).is_empty()):
			_check(false, "every scene was built")
			return
		var says := "home" if side == 1 else "away"
		_check(float(quick["run>-1"]) > float(slow["run>-1"]), "%s: running on is worth %.3f to the quicker, %.3f to the slower" % [says, quick["run>-1"], slow["run>-1"]])
		_check(float(strong["run>-1"]) > float(weak["run>-1"]), "%s: %.3f to the stronger, %.3f to the weaker" % [says, strong["run>-1"], weak["run>-1"]])
		_check(float(two["run>-1"]) < float(one["run>-1"]), "%s: %.3f with two on him, %.3f with one" % [says, two["run>-1"], one["run>-1"]])
		var mate := "handball>%d" % (h + 1)
		_check(float(ahead.get(mate, -INF)) > float(behind.get(mate, -INF)), "%s: a handball 6 m ahead is worth %.3f, behind %.3f" % [says, ahead.get(mate, -INF), behind.get(mate, -INF)])
		_check(float(ahead.get(mate, -INF)) > float(marked.get(mate, -INF)), "%s: to him clear %.3f, with a man on him %.3f" % [says, ahead.get(mate, -INF), marked.get(mate, -INF)])
		for x in all:
			_check(str((x as Dictionary)["chose"]) == str((x as Dictionary)["best"]), "%s: he does the option worth most: %s, not %s" % [says, x["chose"], x["best"]])


## What man `h` makes of each of his options in `w` as he thinks now, "ball>to" -> worth, with
## "best" the one worth most and "chose" what he did.
func _weighed(w, h: int) -> Dictionary:
	var mind = w._minds[h]
	var view = w.view(h)
	var dice := RandomNumberGenerator.new()
	dice.seed = WORLD_SEED
	var out: Dictionary = mind.think(h, view, w.ground, dice)
	var here: Vector2 = view.pos_of(h)
	var near: int = mind._nearest_of(view, here, mind._theirs_within(view, here, mind._crowd))
	var pressure: float = mind._pressure_of(view, near) if near >= 0 else 0.0
	var got := {}
	var most := -INF
	for o in mind.options(view, w.ground, pressure, mind._blind):
		var key := "%s>%d" % [str(o["ball"]), int(o.get("to", -1))]
		got[key] = maxf(float(got.get(key, -INF)), float(o["worth"]))
		if float(o["worth"]) > most:
			most = float(o["worth"])
			got["best"] = key
	got["chose"] = "%s>%d" % [str(out.get("ball", "")), int(out.get("to", -1))]
	return got


## With one man on him he can miss the open man: by his Vision and that man's Pressure
## (DIR-2026-12-13-MISSED, "B. Vision and who's on him"), as often as the box's table said.
## When he does he weighs only what he saw: never the man he missed. One look each time he
## wins the ball, by the Pressure of the nearest man within 3 m: it stands however often he
## thinks and whoever comes at him next, and the next gather is a new one. With nobody within
## 3 m he never misses.
func _test_he_can_miss_the_open_man() -> void:
	var d = _d()
	var pl = _cls("BrainPlayer")
	if d == null or pl == null:
		return
	var m = pl.new(d, 6, "C", _sides()[0][0]["player"], 24)
	for c in [[87, 5, 7], [82, 6, 9], [70, 9, 12], [61, 12, 17], [56, 14, 19], [44, 20, 28], [32, 29, 41]]:
		var usual: float = m.miss_chance(float(c[0]), 67.0) * 100.0
		var viney: float = m.miss_chance(float(c[0]), 95.0) * 100.0
		_check(absf(usual - float(c[1])) <= 0.5 and absf(viney - float(c[2])) <= 0.5,
				"Vision %d: told %d in 100 and %d with Viney on him, the game has %.1f and %.1f" % [c[0], c[1], c[2], usual, viney])
	_check(m.miss_chance(99.0, 67.0) > 0.0 and m.miss_chance(1.0, 99.0) <= 1.0, "nobody sees everything, and nobody misses more than always")
	var at := Vector2(3.0, 2.0)
	var dice := RandomNumberGenerator.new()
	dice.seed = WORLD_SEED
	for side in [1, -1]:
		var h := 6 if side == 1 else 24
		var o := 24 if side == 1 else 6
		var off := Vector2(0.0, 2.0)
		for c in [["quicker", 80, 40, Vector2(6.0, -1.0), "", 1], ["stronger", 60, 80, Vector2(6.0, -1.0), "", 1],
				["neither, a mate clear behind", 60, 40, Vector2(-6.0, -1.0), "", 1], ["two on him", 80, 80, Vector2(6.0, -1.0), "", 2],
				["nobody within 3 m", 80, 80, Vector2(6.0, -1.0), "", 0]]:
			var there := [[h, at * side, c[1], c[2], 44, 50], [o, (at + (off if int(c[5]) > 0 else off * 2.0)) * side, 70, 50, 50, 95],
					[h + 1, (at + (c[3] as Vector2)) * side, 70, 50]]
			if int(c[5]) == 2:
				there.append([o + 1, (at + Vector2(-2.9, 0.0)) * side, 50, 50, 50, 95])
			else:   # the man who comes next: as quick and as strong as the first
				there.append([o + 2, (at + off * 5.0) * side, 70, 50])
			var w = _choice_world(h, there)
			if w == null:
				return
			var mind = w._minds[h]
			var missed := 0
			var other := {}
			var moved := 0
			# Each look against his own draw: blind exactly when it falls under the chance.
			var wrong := 0
			for n in LOOKS:
				w.happen("gather", h)
				var out: Dictionary = mind.think(h, w.view(h), w.ground, dice)
				w._heard[h] = (w.happenings as Array).size()
				var should: bool = int(c[5]) > 0 and mind._look < mind.miss_chance(44.0, 95.0)
				if mind._blind != should or (int(c[5]) > 0 and not is_equal_approx(float(mind._look_pressure), 95.0)):
					wrong += 1
				if mind._blind:
					missed += 1
					other[str(out["ball"])] = int(other.get(str(out["ball"]), 0)) + 1
					if int(out.get("to", -1)) == h + 1:
						other["to the man he missed"] = int(other.get("to the man he missed", 0)) + 1
				for q in 2:
					# another man of theirs, who presses nobody, takes the first one's place
					if q == 1 and int(c[5]) == 1:
						w.men[o]["move"].pos = (at + off * 5.0) * side
						w.men[o + 2]["move"].pos = (at + off) * side
					var blind: bool = mind._blind
					mind.think(h, w.view(h), w.ground, dice)
					if mind._blind != blind:
						moved += 1
				w.men[o]["move"].pos = (at + (off if int(c[5]) > 0 else off * 2.0)) * side
				if int(c[5]) == 1:
					w.men[o + 2]["move"].pos = (at + off * 5.0) * side
			var p: float = mind.miss_chance(44.0, 95.0) if int(c[5]) > 0 else 0.0
			_check(w.ok() and wrong == 0 and absf(missed - p * LOOKS) <= PACK_SPREADS * sqrt(LOOKS * p * (1.0 - p)) and moved == 0
					and not other.has("to the man he missed"),
					"%s, %s: he misses the open man %d times in %d (%.0f expected), %d against his draw, and then does %s; he changes his mind %d times" % [
							"home" if side == 1 else "away", c[0], missed, LOOKS, p * LOOKS, wrong, str(other), moved])


## Where he kicks it when he sees it (body.json kick_goes, DIR-2026-12-13-KICK, "A. Vision
## picks the contest (Recommended)"): he weighs a kick to each team-mate between 15 m (Law 15.1)
## and as far as he can kick, where that man will be. Of forwards in like places, the one with
## the best edge on his man (Contested marking against One-on-one) is worth most to kick to; a
## man in the clear is worth more than the same man with one of theirs on him; nobody under
## 15 m off or out of his range is a kick he can make. Every case is asked of both sides, the
## away side's the same scene turned half round.
func _test_where_he_kicks_it() -> void:
	var off := Vector2(0.0, 2.0)
	var near := Vector2(0.5, 0.0)   # how far a forward's man stands from him
	var daicos := 52.4   # how far a Kicking of 64 goes
	# [what, his team-mates' [index, place from him, Contested marking, his man's One-on-one (0 for
	# nobody on him)], the kick worth most of those named, those he has no kick to]
	var cases := [
		["the board's: de Goey on Bowey, Elliott on McDonald, Anderson on Lever",
				[[14, Vector2(38.0, 12.0), 44, 40], [13, Vector2(36.0, -14.0), 24, 68], [12, Vector2(35.0, 0.0), 11, 78]], 14, []],
		["the better mark has the better man on him", [[12, Vector2(35.0, 0.0), 80, 90], [13, Vector2(35.0, 9.0), 30, 25]], 13, []],
		["every forward is beaten: the one beaten by least", [[12, Vector2(40.0, 0.0), 20, 60], [15, Vector2(40.0, 9.0), 40, 70]], 15, []],
		["the best edge is a metre out of his range", [[17, Vector2(daicos + 1.0, 0.0), 99, 10], [13, Vector2(30.0, 9.0), 20, 60]], 13, [17]],
		["the best edge is just inside it", [[17, Vector2(daicos - 0.5, 0.0), 99, 10], [13, Vector2(daicos - 0.5, 9.0), 20, 60]], 17, []],
		["the best edge is 14 m off, no mark there", [[12, Vector2(14.0, 0.0), 99, 10], [13, Vector2(30.0, 9.0), 20, 60]], 13, [12]],
		["an open man and the same place with a man on him", [[12, Vector2(35.0, 2.0), 50, 0], [13, Vector2(35.0, -2.0), 50, 50]], 12, []],
		["an open man 15.1 m off", [[7, Vector2(15.1, 0.0), 10, 0]], 7, []],
	]
	for side in [1, -1]:
		var h := 6 if side == 1 else 24
		var ours := 0 if side == 1 else 18
		var theirs := 18 if side == 1 else 0
		var at := Vector2(1.0, 2.0)
		for c in cases:
			var there := [[h, at * side, 50, 50, 82, 50, {"kicking": 64}], [theirs + 6, (at + off) * side, 50, 50], [theirs + 7, (at - off) * side, 50, 50]]
			for n in (c[1] as Array).size():
				var m: Array = c[1][n]
				there.append([ours + int(m[0]), (at + (m[1] as Vector2)) * side, 50, 50, 50, 50, {"contested_marking": m[2]}])
				if int(m[3]) > 0:
					there.append([theirs + 12 + n, (at + (m[1] as Vector2) + near) * side, 50, 50, 50, 50, {"one_on_one": m[3], "contested_marking": 50}])
			# The rest of both sides, far behind him and each with a man beside him.
			for k in 18:
				for t in [ours, theirs]:
					if not there.any(func(e): return int(e[0]) == t + k):
						there.append([t + k, Vector2(-60.0, 20.0 - 2.5 * k + (0.6 if t == ours else 0.0)) * side, 50, 50])
			var w = _choice_world(h, there)
			if w == null:
				return
			var got := _weighed(w, h)
			var best := ""
			for m in c[1]:
				var key := "kick>%d" % (ours + int(m[0]))
				if got.has(key) and (best == "" or float(got[key]) > float(got[best])):
					best = key
			var none: Array = (c[3] as Array).filter(func(k): return got.has("kick>%d" % (ours + int(k))))
			_check(best == "kick>%d" % (ours + int(c[2])) and none.is_empty(),
					"%s, %s: the kick worth most is to %d (%s); no kick to %s: %s" % ["home" if side == 1 else "away", c[0],
							ours + int(c[2]), best, str(none), str(got)])


## Whether he sees it goes by his Vision and the Pressure of the nearest man within 3 m, as
## missing the open man does and on the same one look (DIR-2026-12-13-KICK: Daicos misses it 6
## times in 100 and Crisp 20 with a usual presser on him, 9 and 28 with Viney). If he misses it
## he can only blaze away, straight at goal: a kick to the open man is not among his options.
## With nobody within 3 m he sees it. Seen, he weighs the kick to him with the rest.
func _test_vision_decides_whether_he_sees_where_to_kick_it() -> void:
	var d = _d()
	if d == null:
		return
	var at := Vector2(1.0, 2.0)
	# [what, his Vision, [place from him, Pressure] of each of theirs near him, misses in 100]
	for c in [["Daicos, a usual presser and another", 82, [[Vector2(0.0, 2.0), 67], [Vector2(0.0, -2.8), 95]], 6],
			["Daicos, Viney the nearer, second on the list", 82, [[Vector2(0.0, 2.8), 20], [Vector2(0.0, -2.0), 95]], 9],
			["Crisp, a usual presser", 44, [[Vector2(0.0, 2.0), 67]], 20], ["Crisp, Viney", 44, [[Vector2(0.0, 2.0), 95]], 28],
			["Crisp, nobody within 3 m", 44, [[Vector2(0.0, 3.1), 95]], 0]]:
		for side in [1, -1]:
			var h := 6 if side == 1 else 24
			var ours := 0 if side == 1 else 18
			var theirs := 18 if side == 1 else 0
			var there := [[h, at * side, 50, 50, c[1], 50, {"kicking": 64}], [ours + 10, (at + Vector2(0.0, 26.0)) * side, 50, 50]]
			for n in (c[2] as Array).size():
				there.append([theirs + 6 + n, (at + (c[2][n][0] as Vector2)) * side, 50, 50, 50, c[2][n][1]])
			for k in 18:
				for t in [ours, theirs]:
					if not there.any(func(e): return int(e[0]) == t + k):
						there.append([t + k, Vector2(-60.0, 20.0 - 2.5 * k + (0.6 if t == ours else 0.0)) * side, 50, 50])
			var w = _choice_world(h, there)
			if w == null:
				return
			var mind = w._minds[h]
			var dice := RandomNumberGenerator.new()
			dice.seed = WORLD_SEED
			var straight: Vector2 = at * side + (w.ground.goal_centre(side) - at * side).normalized() * 52.4
			# The Pressure his look goes by: the nearest of theirs within 3 m, none past it.
			var near := -1.0
			var nearest := INF
			for e in c[2]:
				var far: float = (e[0] as Vector2).length()
				if far <= 3.0 and far < nearest:
					nearest = far
					near = float(e[1])
			var told := absf(mind.miss_chance(float(c[1]), near) * 100.0 - float(c[3])) <= 0.5 if near >= 0.0 else int(c[3]) == 0
			var missed := 0
			var odd := 0
			var looks := LOOKS / 2
			for n in looks:
				w.happen("gather", h)
				var out: Dictionary = mind.think(h, w.view(h), w.ground, dice)
				w._heard[h] = (w.happenings as Array).size()
				var blind: bool = mind._blind
				missed += 1 if blind else 0
				if blind != (near >= 0.0 and mind._look < mind.miss_chance(float(c[1]), near)):
					odd += 1   # blind exactly when his own draw falls under the chance
				if blind and str(out["ball"]) == "kick" and (int(out["to"]) != -1 or (out["at"] as Vector2).distance_to(straight) > 1.0e-3):
					odd += 1   # missed, the only kick he sees is the blaze straight at goal
				var again: Dictionary = mind.think(h, w.view(h), w.ground, dice)
				if mind._blind != blind or str(again["ball"]) != str(out["ball"]) or int(again.get("to", -1)) != int(out.get("to", -1)):
					odd += 1   # his one look stands
			var p := float(c[3]) / 100.0
			_check(w.ok() and told and odd == 0 and absf(missed - p * looks) <= PACK_SPREADS * sqrt(looks * p * (1.0 - p)) + 0.005 * looks * signf(p),
					"%s, %s: told %d in 100 (the game's chance %s), he blazes away %d times in %d, %d odd" % ["home" if side == 1 else "away", c[0], c[3],
							"right" if told else "wrong", missed, looks, odd])
	# The same look: a man who missed the open man to handball to does not see where to kick it.
	var w = _choice_world(6, [[6, at, 50, 50, 44, 50], [24, at + Vector2(0.0, 2.0), 60, 60, 50, 95], [10, at + Vector2(0.0, 26.0), 50, 50]])
	if w == null:
		return
	var dice := RandomNumberGenerator.new()
	for look in [0, 1]:
		w._minds[6].think(6, w.view(6), w.ground, dice)
		w._minds[6]._look = 1.0 if look == 0 else 0.0
		var out: Dictionary = w._minds[6].think(6, w.view(6), w.ground, dice)
		_check(w._minds[6]._blind == (look == 1) and not (look == 1 and out["ball"] == "kick" and int(out["to"]) == 10),
				"his look went %d: he does not kick it to the man he missed: %s" % [look, str(out)])


## A kick goes off line by his Kicking and the Pressure of the nearest opponent within 3 m
## (body.json kick_strays, DIR-2026-12-13-STRAY, "A. Yes, Viney makes it worse
## (Recommended)"), as far as the boxes said: how far either side half of a man's 45 m kicks
## land. It is as likely to go to one side as the other, and goes as far as he meant it to.
func _test_a_kick_strays_by_his_kicking_and_who_is_on_him() -> void:
	var d = _d()
	if d == null:
		return
	var mid := Vector2(3.0, 2.0)
	var two := Vector2(0.0, 2.0)
	# [what, his Kicking, [place from him, Pressure] of each of theirs, half within in m]
	for c in [["Daicos, nobody on him", 64, [[Vector2(0.0, 3.1), 95]], 2.4], ["Daicos, a usual presser", 64, [[two, 67]], 4.9],
			["Daicos, Viney", 64, [[two, 95]], 5.9], ["Crisp, nobody on him", 50, [], 2.9], ["Crisp, a usual presser", 50, [[-two, 67]], 5.8],
			["Crisp, Viney, the second on the list nearer", 50, [[two * 1.4, 20], [-two, 95]], 7.0]]:
		for side in [1, -1]:
			var h := 6 if side == 1 else 24
			var o := 24 if side == 1 else 6
			var there := [[h, mid, 50, 50]]
			for n in (c[2] as Array).size():
				there.append([o + n, mid + (c[2][n][0] as Vector2), c[2][n][1], 50])
			for k in 36:
				if not there.any(func(t): return int(t[0]) == k):
					there.append([k, Vector2(-40.0 if k < 18 else 40.0, 20.0 - 2.5 * (k % 18)), 50, 50])
			var w = _tackle_world(h, there)
			if w == null:
				return
			w._kicking[h] = float(c[1])
			w._kicking[o] = 99.0   # another man's Kicking counts for nothing
			w._boot = [30.0, 0.0, 30.0, 1.0]   # a boot that always gets there: quicker to work out, same line
			var at := mid + Vector2(27.0, -36.0) * float(side)   # 45 m off
			w._minds[0].plays[h] = {"ball": "kick", "to": -1, "at": at}
			var lefts := 0
			var inside := 0
			var far := 0
			var odd := 0
			var looks := 1000
			for n in looks:
				_stand(w, there)
				_hand_ball(w, h)
				w._holder = h
				w._held_from = w.steps + 1 - w.react_steps
				w.gone_at = []
				w.caught_by = -1
				w._plan = "kick"
				w._plan_by = h
				w._plan_to = -1
				w._plan_at = at
				w.step()
				var goes: Vector2 = w.kicked.get("goes", Vector2.INF)
				var from: Vector2 = w.kicked.get("from", Vector2.INF)
				var side_m: float = (at - from).normalized().cross(goes - from)   # to the left of the line
				odd += 0 if w.over == "kick" and absf(goes.distance_to(from) - at.distance_to(from)) < 1.0e-3 else 1
				lefts += 1 if side_m > 0.0 else 0
				inside += 1 if absf(side_m) <= float(c[3]) else 0
				far += 1 if absf(side_m) <= 2.0 * float(c[3]) else 0
				w.over = ""
				(w.happenings as Array).clear()
				w._heard.fill(0)
			var room := PACK_SPREADS * 0.5 * sqrt(float(looks))
			# Twice as far out holds 82 in 100 of a normal spread. The told figures are to 0.1 m.
			_check(w.ok() and odd == 0 and absf(lefts - 0.5 * looks) <= room and absf(inside - 0.5 * looks) <= room + 0.015 * looks
					and absf(far - 0.82 * looks) <= room + 0.01 * looks,
					"%s, %s: of %d kicks %d go left, %d land within %.1f m and %d within twice that, %d odd" % [
							"home" if side == 1 else "away", c[0], looks, lefts, inside, c[3], far, odd])


## A shot at goal is worth what it scores (BrainPlayer._shot_worth). He aims at the middle of
## the goal and it goes off line by the world's own spread (kick_strays): between the goal posts
## it is a goal, between a goal post and its behind post a behind, wide of both out on the full,
## their free kick (goal_points, behind_points, out_on_the_full: LAWS26). His spread is the
## world's for every Kicking and presser. Straight in front, a man of Kicking 53
## (kick_stray_rating) with nobody on him kicks from 25, 35 and 45 m about the goals in 100 the
## spread was worked out from (REPO-SET-SHOTS: 85, 71 and 54; one 5.2 degrees for all three, so
## within 3 of each). Nearer, straighter, a better kick and nobody on him are each worth more;
## on the goal line itself it is a goal. With nobody near him 2 m out straight in front, he
## kicks it through at once.
func _test_a_shot_at_goal_is_worth_what_it_scores() -> void:
	var w = _choice_world(6, [[6, Vector2(3.0, 2.0), 70, 50]])
	if w == null:
		return
	var mind = w._minds[6]
	mind._attack = w.ground.goal_centre(1)
	mind._defend = w.ground.goal_centre(-1)
	var goal: Vector2 = mind._attack
	var half := float(mind._post_gap) * 0.5
	var odd := []
	for k in [40.0, 53.0, 64.0, 80.0]:
		for p in [0.0, 67.0, 95.0]:
			var his: float = deg_to_rad(float(mind._stray)) * float(mind._wide(k, p))
			var world: float = deg_to_rad(float(w.kick_stray_deg(k, p)))
			if absf(his - world) > 1.0e-9:
				odd.append([k, p, his, world])
	_check(odd.is_empty(), "his spread is the world's for every Kicking and presser: %s" % str(odd))
	var sd := deg_to_rad(float(mind._stray))
	var shot := func(from: Vector2, kicking: float, pressure: float) -> float:
		return float(mind._shot_worth(from, kicking, pressure))
	var told := [[25.0, 85.0], [35.0, 71.0], [45.0, 54.0]]
	var worths := []
	for c in told:
		var from: Vector2 = goal - Vector2(float(c[0]), 0.0)
		var goals: float = 100.0 * float(mind._between(from, half, sd))
		# the same share summed here from the normal curve itself, a ten-thousandth of a spread at a time
		var edge := atan(half / float(c[0])) / sd
		var summed := 0.0
		var steps := int(ceil(edge * 10000.0))
		for n in steps:
			var z := -edge + (n + 0.5) * 2.0 * edge / steps
			summed += exp(-0.5 * z * z) / sqrt(TAU) * 2.0 * edge / steps
		worths.append(shot.call(from, 53.0, 0.0))
		_check(absf(goals - 100.0 * summed) < 1.0e-3 and absf(goals - float(c[1])) <= 3.0,
				"%d m straight in front, Kicking 53, nobody on him: %.1f goals in 100 (%.1f summed; set shots %d)" % [
						int(c[0]), goals, 100.0 * summed, int(c[1])])
	_check(worths[0] > worths[1] and worths[1] > worths[2],
			"nearer is worth more: %.3f, %.3f and %.3f points from 25, 35 and 45 m" % worths)
	var wide := []
	for deg in [0.0, 30.0, 60.0]:
		wide.append(shot.call(goal + 25.0 * Vector2(-cos(deg_to_rad(deg)), sin(deg_to_rad(deg))), 53.0, 0.0))
	_check(wide[0] > wide[1] and wide[1] > wide[2], "straighter is worth more: %.3f, %.3f and %.3f points 25 m out at 0, 30 and 60 degrees" % wide)
	var from25: Vector2 = goal - Vector2(25.0, 0.0)
	var good: float = shot.call(from25, 80.0, 0.0)
	var pressed: float = shot.call(from25, 53.0, 67.0)
	_check(good > worths[0] and pressed < worths[0],
			"25 m out: Kicking 80 %.3f, Kicking 53 %.3f, with a usual presser on him %.3f" % [good, worths[0], pressed])
	var on_line: float = mind._between(goal, half, sd)
	_check(on_line > 0.999, "on the goal line itself it goes through %.4f of the time" % on_line)
	var dice := RandomNumberGenerator.new()
	dice.seed = WORLD_SEED
	var v = _choice_world(6, [[6, goal - Vector2(2.0, 0.0), 70, 50]])
	if v == null:
		return
	var out: Dictionary = v._minds[6].think(6, v.view(6), v.ground, dice)
	_check(out.get("ball") == "kick" and int(out.get("to", 0)) == -1 and str(out.get("why", "")) == "a shot at goal is worth most",
			"2 m out straight in front, nobody near him: he kicks it through at once: %s" % str(out))


## A kicked ball followed here by its own sum, a millisecond at a time: what the air and
## gravity do to it until it is back down at `height`: [where, how long, how high].
func _kick_by_hand(d, from: Vector3, v: Vector3, height: float) -> Array:
	var g := float(d.number("gravity_mps2"))
	var across := PI * pow(float(d.number("ball_short_semi_m")), 2.0)
	var at := from
	var t := 0.0
	var top := from.z
	while t < 12.0:
		var pull := -0.5 * float(d.number("air_density_kgm3")) * across * float(d.number("kick_drag")) * v.length() / float(d.number("ball_mass_kg"))
		var next := v + (v * pull + Vector3(0.0, 0.0, -g)) * 0.001
		at += (v + next) * 0.0005
		v = next
		t += 0.001
		top = maxf(top, at.z)
		if v.z < 0.0 and at.z <= height:
			return [at, t, top]
	return [Vector3.INF, t, top]


## How a kick flies (body.json kick_flies): the boot's pace on top of his run, the air
## holding it back, as flat as gets there, as hard as it takes when that is not hard enough.
func _test_a_kick_flies_through_the_air() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var g := float(d.number("gravity_mps2"))
	var k: float = bb.kick_air(d)
	var from := Vector3(3.0, -2.0, 1.0)
	var worst := 0.0
	var bad: Array = []
	var flew := 0
	for far in [15.0, 30.0, 45.0, 58.0]:
		for run in [Vector2.ZERO, Vector2(6.0, 0.0), Vector2(0.0, 6.0), Vector2(0.0, -6.0), Vector2(-4.0, 0.0)]:
			for adds in [20.0, 25.0]:
				var off := Vector2(far, 0.0).rotated(2.1)
				var his := (run as Vector2).rotated(2.1)
				var to := Vector2(from.x, from.y) + off
				var out: Vector3 = bb.kick_velocity(from, to, his, adds, k, g)
				var there := _kick_by_hand(d, from, out, from.z)
				worst = maxf(worst, Vector2(there[0].x, there[0].y).distance_to(to))
				var boot := out - Vector3(his.x, his.y, 0.0)
				flew += 1
				var up := atan2(boot.z, Vector2(boot.x, boot.y).length())
				# Three degrees either way with the same boot along the same line: flatter always
				# falls short, and when he had to kick it harder than usual, higher does as well.
				var line := off.normalized()
				var his_along := his.dot(line)
				var boot_along := Vector2(out.x, out.y).dot(line) - his_along
				var gets := []
				for turn in [-0.05, 0.05]:
					var turned := Vector2(boot_along, boot.z).rotated(turn)
					var flat := line * (his_along + turned.x)
					var t := _kick_by_hand(d, from, Vector3(flat.x, flat.y, turned.y), from.z)
					gets.append((Vector2(t[0].x, t[0].y) - Vector2(from.x, from.y)).length())
				var harder := boot.length() > float(adds) + 0.001
				if boot.length() < float(adds) - 0.001 or gets[0] > far - 0.001 or (harder and gets[1] > far - 0.001) \
						or (not harder and gets[1] < far):
					bad.append([far, run, adds, boot.length(), rad_to_deg(up), gets])
	_check(bad.is_empty() and flew == 40 and worst < 0.05, "%d kicks come down where he meant, %.4f m off at worst, as flat and no harder than it takes: %s" % [
			flew, worst, str(bad.slice(0, 4))])
	for nowhere in [Vector2(from.x, from.y), Vector2.INF, Vector2(NAN, 0.0)]:
		_check(bb.kick_velocity(from, nowhere, Vector2.ZERO, 22.0, k, g) == Vector3.ZERO, "to %s is no kick" % str(nowhere))
	# The ball follows the same path whatever the step, meets the grass where landing() says,
	# and bounces; only a kick is held back.
	var out: Vector3 = bb.kick_velocity(from, Vector2(48.0, -2.0), Vector2.ZERO, 25.0, k, g)
	var grass := _kick_by_hand(d, from, out, 0.0)
	for step in [0.025, 0.1, 0.7]:
		var ball = bb.new(d)
		ball.launch_kick(from, out, k)
		var told: Dictionary = ball.landing(from, out, k)
		_check((told["at"] as Vector3).distance_to(Vector3(grass[0].x, grass[0].y, 0.0)) < 0.05 and absf(float(told["t"]) - float(grass[1])) < 0.005,
				"a kick is told down at %s after %.3f s, it is %s after %.3f" % [str(told["at"]), told["t"], str(grass[0]), grass[1]])
		var t := 0.0
		while t + float(step) < float(told["t"]):
			ball.step(step)
			t += float(step)
		_check(ball.landings == 0 and ball.mode == bb.Mode.FLIGHT, "still up after %.3f s in steps of %.3f" % [t, step])
		ball.step(float(told["t"]) - t + 1.0e-4)
		_check(ball.landings == 1 and ball.has_bounced and ball.pos.distance_to(told["at"]) < 0.02 and ball.vel.z > 0.0,
				"and bounces there in steps of %.3f: %s" % [step, str(ball.pos)])
	# What's left of a step once it's down goes into the bounce: one long step over the
	# landing ends where the same time in two does.
	var ends := []
	var falls := float((bb.new(d)).landing(from, out, k)["t"])
	for steps in [[falls + 0.3], [falls + 1.0e-4, 0.3 - 1.0e-4]]:
		var ball = bb.new(d)
		ball.launch_kick(from, out, k)
		for step in steps:
			ball.step(step)
		ends.append(ball.pos)
	_check((ends[0] as Vector3).distance_to(ends[1]) < 0.02 and ends[0].z > 0.5,
			"0.3 s after it lands: %s in one step, %s in two" % [str(ends[0]), str(ends[1])])
	var ball = bb.new(d)
	for what in ["launch", "hold", "roll", "set_dead"]:
		ball.launch_kick(from, out, k)
		match what:
			"launch": ball.launch(from, out)
			"hold": ball.hold(3, from)
			"roll": ball.roll(Vector2.ZERO, Vector2(3.0, 0.0))
			_: ball.set_dead(from)
		_check(ball.air == 0.0, "the air holds back nothing but a kick: %s" % what)
	# As real kicks look: 45 m from a standstill is up about 3 s (the 2021 grand final's
	# 45-50 m kicks; a check, not a setting), and a man on the run kicks it flatter and quicker.
	var still := _kick_by_hand(d, from, bb.kick_velocity(from, Vector2(48.0, -2.0), Vector2.ZERO, 24.3, k, g), from.z)
	var ran := _kick_by_hand(d, from, bb.kick_velocity(from, Vector2(48.0, -2.0), Vector2(6.0, 0.0), 24.3, k, g), from.z)
	_check(still[1] > 2.7 and still[1] < 3.4 and ran[1] < still[1] - 0.4 and ran[2] < still[2] - 3.0,
			"45 m takes %.2f s and gets %.1f m up from a standstill, %.2f and %.1f on the run" % [still[1], still[2], ran[1], ran[2]])


## In the world the ball leaves his boot for where the kick goes, stray and all, with his
## run in it, and comes down there.
func _test_the_ball_he_kicks_comes_down_where_it_goes() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	for side in [1, -1]:
		var h := 6 if side == 1 else 24
		var mid := Vector2(3.0, 2.0)
		var there := [[h, mid, 50, 50]]
		for k in 36:
			if k != h:
				there.append([k, Vector2(-40.0 if k < 18 else 40.0, 20.0 - 2.5 * (k % 18)), 50, 50])
		var w = _tackle_world(h, there)
		if w == null:
			return
		for far in [20.0, 30.0, 40.0, 50.0]:
			var run := Vector2(5.0, 2.0) * float(side)
			var at: Vector2 = mid + Vector2(far, 0.0) * float(side)
			_stand(w, there)
			_hand_ball(w, h)
			w.over = ""
			w._holder = h
			w._held_from = w.steps + 1 - w.react_steps
			w.gone_at = []
			w.caught_by = -1
			w._plan = "kick"
			w._plan_by = h
			w._plan_to = -1
			w._plan_at = at
			w._minds[0].plays[h] = {"ball": "kick", "to": -1, "at": at}
			w._first[h] = w.steps + 1   # he has made up his mind: no thinking on the way
			w.men[h]["move"].set_velocity(run)
			w.men[h]["move"].set_target(mid + run * 20.0)
			w.step()
			var kicked: Dictionary = w.kicked
			var his: Vector2 = w.men[h]["move"].vel
			_check(w.ok() and w.over == "kick" and w.ball.mode == bb.Mode.FLIGHT and w.ball.holder == -1 and w.ball.air > 0.0,
					"the ball is off his boot: %s" % str(w.problems))
			var adds := 22.1 + 2.9 * (at.distance_to(kicked["from"]) - 30.0) / 20.0
			var boot: float = (w.ball.vel - Vector3(his.x, his.y, 0.0)).length()
			_check(absf(boot - adds) < 0.01 or (far > 35.0 and boot > adds), "%.0f m off the boot adds %.2f m/s, %.2f here" % [far, boot, adds])
			var down := _kick_by_hand(d, w.ball.pos, w.ball.vel, w.ball.pos.z)
			_check(his.length() > 3.0 and Vector2(down[0].x, down[0].y).distance_to(kicked["goes"]) < 0.05,
					"running %s it comes down at %s, meant for %s" % [str(his), str(down[0]), str(kicked["goes"])])
		_stand(w, there)
		_hand_ball(w, h)
		w.over = ""
		w._holder = h
		w._held_from = w.steps + 1 - w.react_steps
		w._first[h] = w.steps + 1
		w._plan = "kick"
		w._plan_by = h
		w._plan_at = Vector2.INF
		w.step()
		_check(not w.ok() and w.over == "" and w.ball.mode == load(DIR + "BrainBall.gd").Mode.HELD and str(w.problems).contains("no real place"), "a kick to nowhere stops the world by name: %s" % str(w.problems))


## He runs with it while running on is worth more to his side than anything else he can do
## with it, and no longer (DIR-2026-12-13-HOLDER: "a player wont try to take on the tackler just
## because they can, they will do it if they dont have a better option at that moment"). What
## he does is always the option worth most, as he weighs them (BrainPlayer.options). With
## nobody near and open ground ahead he runs, and never stands still with it. A second man
## getting to him makes running on worth less; a team-mate in the clear 6 m ahead of him is
## worth more to handball to than the same man 6 m behind; and either way he gives it off.
func _test_he_runs_while_it_is_worth_most() -> void:
	var at := Vector2(3.0, 2.0)
	var dice := RandomNumberGenerator.new()
	dice.seed = WORLD_SEED
	var w = _choice_world(6, [[6, at, 90, 50]])
	if w == null:
		return
	var first: Dictionary = w._minds[6].think(6, w.view(6), w.ground, dice)
	_check(first["ball"] == "run" and (first["target"] as Vector2).distance_to(at) > 1.0,
			"nobody near: he runs on, away from where he is: %s" % str(first))
	# a usual presser on him (Pressure 67), and a second like him
	var him := [24, at + Vector2(0.0, 2.0), 70, 50, 50, 67]
	var behind := [7, at + Vector2(-6.0, -1.0), 70, 50]
	var ahead := [7, at + Vector2(6.0, -1.0), 70, 50]
	var second := [25, at + Vector2(0.0, -2.5), 70, 50, 50, 67]
	var far := [25, Vector2(30.0, 20.0), 70, 50]
	var worth := func(v, ball: String, to: int) -> float:
		var best := -INF
		for o in v._minds[6].options(v.view(6), v.ground, 67.0, false):
			if str(o["ball"]) == ball and int(o.get("to", -1)) == to:
				best = maxf(best, float(o["worth"]))
		return best
	var v1 = _choice_world(6, [[6, at, 90, 50], him, behind, far])
	var v2 = _choice_world(6, [[6, at, 90, 50], him, behind, second])
	var v3 = _choice_world(6, [[6, at, 90, 50], him, ahead, far])
	if v1 == null or v2 == null or v3 == null:
		return
	var run1: float = worth.call(v1, "run", -1)
	var run2: float = worth.call(v2, "run", -1)
	_check(run2 < run1, "a second man at him: running on is worth %.3f, %.3f with one" % [run2, run1])
	var back: float = worth.call(v1, "handball", 7)
	var fore: float = worth.call(v3, "handball", 7)
	_check(fore > back, "a handball 6 m ahead is worth %.3f, 6 m behind %.3f" % [fore, back])
	for c in [["a second man gets to him", v2], ["a team-mate gets clear ahead of him", v3]]:
		var v = c[1]
		var out: Dictionary = v._minds[6].think(6, v.view(6), v.ground, dice)
		var most := -INF
		var pick := {}
		for o in v._minds[6].options(v.view(6), v.ground, 67.0, false):
			if float(o["worth"]) > most:
				most = float(o["worth"])
				pick = o
		_check(out["ball"] == "handball" and int(out["to"]) == 7 and str(pick["ball"]) == "handball",
				"%s: he gives it off to him, the option worth most: %s" % [c[0], str(out)])


## A second man in for a loose ball lifts his side's chance (DIR-2026-12-22-SECOND-MAN): no man's
## time to it is sure, so two men in get there sooner than the nearer alone. Worked, as the director
## was shown it: McCluggage 1.0 s from it, Neale 1.3 s, Pendlebury 1.2 s: Brisbane win it 69 in 100
## alone, 74 with Neale in too. And a handball counts the man on the receiver
## (DIR-2026-12-22-HANDBALLS): with one of theirs within clear_of_m (2 m) of him the receiver takes
## it by his Contested ball against handball_reach_in_share of the other man's, as the world has
## it; in the clear, every time. Worked: both on Contested ball 70, 70 against 21, 77 in 100.
func _test_a_second_man_and_the_man_on_him() -> void:
	var at := Vector2(3.0, 2.0)
	var w = _choice_world(6, [[6, at, 70, 50], [7, at + Vector2(6.0, 0.0), 70, 50, 50, NEXT_TO_NOTHING, {"contested_ball": 70}],
			[8, at + Vector2(-8.0, 0.0), 70, 50, 50, NEXT_TO_NOTHING, {"contested_ball": 70}],
			[24, at + Vector2(7.0, 1.0), 70, 50, 50, 67, {"contested_ball": 70}]])
	if w == null:
		return
	var mind = w._minds[6]
	var alone: float = mind._beats(1.0, 1.2)
	var pair: float = mind._together(1.0, 1.3)
	var both: float = mind._beats(pair, 1.2)
	_check(absf(alone - 0.691) < 0.001 and absf(pair - 0.935) < 0.001 and absf(both - 0.744) < 0.001,
			"McCluggage alone wins it %.3f; with Neale in too they get there at %.3f s and win it %.3f" % [alone, pair, both])
	_check(mind._together(1.0, INF) == 1.0 and is_inf(mind._together(INF, INF)), "a man who cannot get there adds nothing")
	var v = w.view(6)
	var near: float = mind._hands_on(v, 7, v.pos_of(7))
	var free: float = mind._hands_on(v, 8, v.pos_of(8))
	_check(absf(near - 70.0 / (70.0 + float(mind._reach_in) * 70.0)) < 0.001 and free == 1.0,
			"a handball to the man with one of theirs on him is his %.2f of the time, to the man in the clear %.2f" % [near, free])


## Running on is worth only what he can do with it while he is on the ground: a man running out at the line
## near the goal he kicks at, three of theirs behind him, is rid of it before he is over it. With no line
## there he would run on past it, up to 13 m on.
func _test_he_is_rid_of_it_before_the_line() -> void:
	# [how far round from that goal, in degrees, and how far inside the line he is]
	for c in [[30.0, 2.0], [15.0, 3.0], [8.0, 2.0]]:
		for side in [1, -1]:
			var h := 6 if side == 1 else 24
			var theirs := 18 if side == 1 else 0
			var out := Vector2.from_angle(deg_to_rad(c[0])) * float(side)
			var here: Vector2 = out * (_ground(WORLD_GROUND).boundary_at(out.angle()) - float(c[1]))
			var there := [[h, here, 70, 50, 50, 50, {"kicking": 60}]]
			for n in 3:
				there.append([theirs + 2 * n, here - out.rotated(deg_to_rad(-40.0 + 40.0 * n)) * 3.5, 70, 90, 50, 90, {"contested_ball": 90}])
			var w = _choice_world(h, there)
			if w == null:
				return
			# He has had it a second, and runs at 5 m/s.
			w.steps = 20
			w._holder = h
			w._held_from = w.steps
			w.happen("gather", h)
			w.steps = 60
			w.men[h]["move"].set_velocity(out * 5.0)
			w.men[h]["move"].set_target(here + out * 20.0)
			var inside := INF
			while w.ok() and w.over == "" and w.steps < 180 and w.ball.holder == h:
				var at: Vector2 = w.men[h]["move"].pos
				inside = minf(inside, w.ground.boundary_at(at.angle()) - at.length())
				w.step()
			_check(w.ok() and inside > 0.0 and w.ball.holder != h,
					"%s, %.0f degrees round and %.0f m inside the line, running out: he has it no nearer the line than %.2f m, and is rid of it after %.2f s %s" % [
							"home" if side == 1 else "away", c[0], c[1], inside, (w.steps - 60) * 0.025, _said(w)])


## A handball is the man's it is meant for. For a reaction after it leaves the hands the world
## lets nobody else of his side take it (BrainWorld._take), and every man sees whom it is for:
## the man who let it go and the rest of his side hold off, the man it is meant for is the first
## of his side to it and goes to meet it, and one of theirs may only take it with him there.
## Once that moment has passed whoever gets there first may. A spill is nobody's in that moment.
func _test_a_handball_is_the_mans_it_is_meant_for() -> void:
	var at := Vector2(3.0, 2.0)
	var w = _choice_world(6, [[6, at, 70, 50], [7, at + Vector2(6.0, 0.0), 70, 50], [8, at + Vector2(1.0, 1.0), 70, 50],
			[24, at + Vector2(0.0, 2.0), 70, 50, 50, 67]])
	if w == null:
		return
	_check(w._handball_to(6, 7), "the handball leaves his hands")
	var v = w.view(7)
	var mind = w._minds[7]
	var off: Array = [mind._held_off(v, 6), mind._held_off(v, 7), mind._held_off(v, 8), mind._held_off(v, 24)]
	var left: float = v.ball_out_t + float(mind._react) - v.t
	_check(v.ball_meant_for == 7 and left > 0.0 and off[0] == left and off[1] == 0.0 and off[2] == left
			and off[3] <= left and off[3] == minf(float(mind._gets_to(v, 7)["t"]), left),
			"just out of his hands: the man who let it go waits %.2f s, the man it is for 0, the man beside him %.2f s, theirs %.2f s (%.2f left)" % [
					off[0], off[2], off[3], left])
	_check(mind._gets_there_first(v, 1) == 7, "the man it is meant for is the first of his side to it: %d" % mind._gets_there_first(v, 1))
	var dice := RandomNumberGenerator.new()
	dice.seed = WORLD_SEED
	for k in [6, 7, 8]:   # as after the throw and the hit, with the man who let it go having had it
		w._minds[k]._thrown = true
		w._minds[k]._hit = true
		w._minds[k]._had = true
	var his: Dictionary = mind.think(7, w.view(7), w.ground, dice)
	var giver: Dictionary = w._minds[6].think(6, w.view(6), w.ground, dice)
	var mate: Dictionary = w._minds[8].think(8, w.view(8), w.ground, dice)
	_check(str(his.get("job", "")) == "contest" and str(giver.get("job", "")) != "contest" and str(mate.get("job", "")) != "contest",
			"he goes to meet it; the man who let it go and the man beside him do not: %s, %s, %s" % [
					str(his.get("job", "")), str(giver.get("job", "")), str(mate.get("job", ""))])
	var later = w.view(7)
	later.t = later.ball_out_t + float(mind._react) + 0.01
	_check(mind._held_off(later, 6) == 0.0 and mind._held_off(later, 8) == 0.0 and mind._held_off(later, 24) == 0.0,
			"once the moment has passed, any man may take it")
	w._meant_for = -1
	var spilt = w.view(7)
	_check(mind._held_off(spilt, 7) == left and mind._held_off(spilt, 24) == left, "a spill is nobody's in that moment")


## The world does what he has made up his mind to once he has had his 0.7 s, no sooner: a
## handball to the man he names, though another is nearer; a kick, with which play there is
## over; nothing at all once he is caught. What cannot be done stops the world by name.
func _test_the_world_does_what_he_decides() -> void:
	var bb = _cls("BrainBall")
	if bb == null:
		return
	var mid := Vector2(3.0, 2.0)
	var there := [[24, mid, 50, 50], [25, mid + Vector2(5.0, 0.0), 50, 50], [26, mid + Vector2(-3.0, 0.0), 50, 50]]
	for k in 36:
		if k < 24 or k > 26:
			there.append([k, Vector2(-45.0 if k < 18 else 45.0, 24.0 - 2.5 * float(k % 18)), 50, 50])
	for c in [["handball", 25], ["kick", -1], ["run", -1], ["", -1]]:
		var w = _tackle_world(24, there)
		if w == null:
			return
		w._minds[0].plays[24] = {"ball": c[0], "to": c[1], "at": Vector2(-40.0, 5.0)}
		w.step()
		var from: int = w._held_from
		var did := -1
		for n in 60:
			if int(w.ball.mode) != bb.Mode.HELD or w.over != "":
				break
			w.step()
			did = int(w.steps) - from
		var said: Array = (w.happenings as Array).map(func(h): return [h["kind"], h["i"]])
		if c[0] == "handball":
			for n in 60:
				if int(w.ball.mode) == bb.Mode.HELD:
					break
				w.step()
			_check(w.ok() and did == w.react_steps and said == [["handball", 24]] and int(w.ball.holder) == 25 and w.over == "",
					"he gives it to the man he named 0.7 s after he has it: step %d, %s, now with %d %s" % [did, str(said), int(w.ball.holder), _said(w)])
		elif c[0] == "kick":
			var stood: int = w.steps
			w.step()
			_check(w.ok() and did == w.react_steps and said == [["kick", 24]] and w.over == "kick" and int(w.steps) == stood,
					"he kicks it 0.7 s after he has it, and play there is over: step %d, %s %s" % [did, str(said), w.over])
			var k: Dictionary = w.kicked
			_check(k.get("by") == 24 and k.get("from") == mid and k.get("to") == -1 and k.get("at") == Vector2(-40.0, 5.0) and k.size() == 6
					and (k["goes"] as Vector2).distance_to(mid + (Vector2(-40.0, 5.0) - mid).rotated(k["off"])) < 1.0e-3, "the kick is kept: %s" % str(k))
		else:
			_check(w.ok() and said.is_empty() and int(w.ball.holder) == 24 and w.over == "", "\"%s\": he keeps it: %s" % [c[0], str(said)])
	# Caught as his 0.7 s is up: the kick he meant never goes.
	var tackled := there.duplicate()
	tackled.append([6, mid + Vector2(0.0, 0.6), 99, 50])
	var w = _tackle_world(24, tackled)
	if w == null:
		return
	w._strength[24] = NEXT_TO_NOTHING
	w._minds[0].plays[24] = {"ball": "kick", "at": Vector2.ZERO}
	for n in 60:
		w.step()
		if int(w.caught_by) >= 0:
			break
	var said: Array = (w.happenings as Array).map(func(h): return [h["kind"], h["i"]])
	_check(w.ok() and said == [["tackle", 6]] and w.over == "" and (w.kicked as Dictionary).is_empty(), "caught, he cannot kick it: %s" % str(said))
	for c in [["hug", -1], ["handball", 6], ["handball", 24], ["handball", -1], ["handball", 36], ["kick", 6, Vector2.ZERO],
			["kick", 24, Vector2.ZERO], ["kick", 36, Vector2.ZERO], ["kick", -2, Vector2.ZERO], ["kick", 25], ["kick", -1, Vector2(NAN, 0.0)],
			["kick", -1, Vector2.INF], ["kick", -1, 7]]:
		var v = _tackle_world(24, there)
		if v == null:
			return
		v._minds[0].plays[24] = {"ball": c[0], "to": c[1]}
		if (c as Array).size() > 2:
			v._minds[0].plays[24]["at"] = c[2]
		for n in 12:
			v.step()
		_check(not v.ok() and str(v.problems).contains("cannot be done"), "%s to %d stops the world: %s" % [c[0], c[1], str(v.problems)])


## A running bounce by itself (body.json run_bounce; Law 18.13(c), DIR-2026-12-22-REAL-RULES): a man
## on the run lets it go, and by the ball's own fall and bounce it is back as high as it left him,
## where he is by then, slow enough for him to take. It is his the whole time (Laws, Part B) though
## out of his hands; it touches the grass once, in front of him, further the faster he runs, and at 7 m/s
## as far as BOUNCEWIKI says. A man standing still has no use for one.
func _test_a_running_bounce_comes_back_to_his_hands() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var tilt := float(d.number("bounce_tilt_deg"))
	var usual: Array = d.range_of("run_bounce")
	var arm := float(d.number("gather_reach"))
	var dt := float(d.number("move_step_s"))
	var from := Vector2(12.0, -7.0)
	var way := Vector2(0.6, -0.8)
	for high: float in [0.66, 0.80, 0.93]:
		var before := 0.0
		for pace: float in [3.0, 5.0, 7.0, 8.5]:
			var ball = bb.new(d)
			ball.hold(6, Vector3(from.x, from.y, high))
			var secs: Vector2 = ball.bounce_secs(high, tilt)
			ball.let_go(way * pace * (secs.x + secs.y), tilt)
			var ahead := Vector2(ball.vel.x, ball.vel.y).length() * secs.x
			var t := 0.0
			var down := -1.0
			var his := true
			while not ball.is_back() and t < 1.0:
				his = his and int(ball.mode) == bb.Mode.HELD and int(ball.holder) == 6 and ball.bouncing
				ball.step(dt)
				t += dt
				if down < 0.0 and ball.landings > 0:
					down = t
			var him := from + way * pace * t
			var off := him.distance_to(Vector2(ball.pos.x, ball.pos.y))
			_check(his and ball.landings == 1 and down >= secs.x - EPS and down < secs.x + dt + EPS
					and t >= secs.x + secs.y - EPS and t < secs.x + secs.y + dt + EPS and off < 0.1 and absf(ball.pos.z - high) < 0.01,
					"let go %.2f m up at %.1f m/s it touches the grass at %.3f s and is back at %.3f s, %.2f m off him and %.2f m up" % [
					high, pace, down, t, off, ball.pos.z])
			_check(ball.can_take(him, way * pace, high + 2.0 * arm), "and he can take it: it goes %s" % str(ball.vel))
			_check(ahead > before and (pace != 7.0 or (ahead >= float(usual[0]) and ahead <= float(usual[1]))),
					"at %.1f m/s it lands %.2f m in front of him, %.2f at less" % [pace, ahead, before])
			before = ahead
	var still = bb.new(d)
	still.hold(6, Vector3(from.x, from.y, 0.8))
	still.let_go(Vector2.ZERO, tilt)
	_check(not still.bouncing and still.vel == Vector3.ZERO, "a man standing still has no use for one")


## A man in the clear running on with it bounces it as the Laws ask (Law 18.13(c), body.json
## bounce_every_m, DIR-2026-12-22-REAL-RULES: "people have to bounce every so often"): all the way up
## the ground it touches the grass at least once in every 15 m of the path he runs, as this test
## measures it, and no sooner than 10 m, as nobody is near. "bouncing slows their run": while it is out of his hands
## his pace comes down toward 0.94 of his top speed, as gradually as it goes up, and comes back after.
func _test_he_bounces_it_every_so_often() -> void:
	var d = _d()
	if d == null or _cls("BrainPlayer") == null:
		return
	var every := float(d.number("bounce_every_m"))
	var share := float(d.number("bounce_top_share"))
	for side in [1, -1]:
		var h := 6 if side == 1 else 24
		# Everyone else well behind him, and slower.
		var there := [[h, Vector2(-25.0 * side, 3.0), 80, 50]]
		for k in 36:
			if k != h:
				there.append([k, Vector2(-62.0 * side, 34.0 - 1.9 * k), 55, 50])
		var w = _choice_world(h, there)
		if w == null:
			return
		var mv = w.men[h]["move"]
		var ran := 0.0
		var gaps: Array = []
		var out_low := INF
		var in_high := 0.0
		var sharpest := 0.0
		for n in 600:
			var was: Vector2 = mv.pos
			var pace: float = mv.vel.length()
			var out: bool = w.ball.bouncing
			w.step()
			if not w.ok() or w.over != "" or mv.pos.x * side > 66.0:
				break
			ran += was.distance_to(mv.pos)
			if _just_now(w).has(["run_bounce", h]):
				gaps.append(ran)
				ran = 0.0
			if out and pace > share * mv.top:
				out_low = minf(out_low, mv.vel.length())
				sharpest = maxf(sharpest, pace - mv.vel.length())
			elif not out:
				in_high = maxf(in_high, mv.vel.length())
		var least: float = gaps.min() if not gaps.is_empty() else 0.0
		var most: float = gaps.max() if not gaps.is_empty() else INF
		_check(w.ok() and w.over == "" and int(w.ball.holder) == h and mv.pos.x * side > 66.0 and gaps.size() >= 6,
				"he runs it %s all the way, bouncing it %d times: %s %s" % ["home" if h < 18 else "away", gaps.size(), w.over, _said(w)])
		# As late as he can: no sooner than one look round (_think_s) at his top speed before he has to.
		var look: float = float(mv.top) * float(w.think_every) * float(w.step_s)
		_check(most <= every + EPS and least > every - look, "every %.1f to %.1f m, a look round is %.1f: %s" % [least, most, look, str(gaps)])
		_check(out_low > share * mv.top - EPS and out_low < in_high - 0.1 and in_high > 0.98 * mv.top
				and sharpest <= (1.0 - share) * mv.top * (1.0 - exp(-float(w.step_s) / float(mv.tau))) + EPS,
				"he drops to %.2f m/s with it out of his hands, no more than %.3f a step, from %.2f (top %.2f)" % [
				out_low, sharpest, in_high, mv.top])


## One who runs further without it gives away a free kick (Law 18.13(c)), "irrespective of whether such
## Player is running in a straight line or otherwise": as he passes 15 m of the path he ran, to the
## nearest of theirs (a stand-in, gap S-run-too-far), where he is, and play is over in that world. One who
## bounced it on the way has his 15 m again from where it touched the grass.
func _test_running_too_far_is_a_free_kick() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var every := float(d.number("bounce_every_m"))
	var from := Vector2(-20.0, 5.0)
	for c in [["straight", false], ["straight, bouncing it once", true], ["back and forth", false], ["back and forth, bouncing it once", true]]:
		var there := _and_the_rest([[6, from, 50, 50], [24, from + Vector2(4.0, 12.0), 50, 50], [25, from + Vector2(4.0, 14.0), 50, 50]])
		var bent: bool = str(c[0]).begins_with("back")
		var log = _log()
		var w = _tackle_world(6, there, {6: from + Vector2(6.0 if bent else 60.0, 0.0)}, log)
		if w == null:
			return
		var mind = w._minds[0]
		var mv = w.men[6]["move"]
		var ran := 0.0
		var all := 0.0
		var touched := 0
		var stood := -1
		for n in 600:
			if bent and not w.ball.bouncing and absf(mv.pos.x - from.x) > 4.0:
				mind.targets[6] = from + Vector2(-6.0 * signf(mv.pos.x - from.x), 0.0)
			mind.plays[6] = {"ball": "run", "bounce": c[1] and touched == 0 and not w.ball.bouncing and ran > 5.0}
			var was: Vector2 = mv.pos
			stood = w.steps
			w.step()
			if int(w.steps) == stood:
				break
			ran += was.distance_to(mv.pos)
			all += was.distance_to(mv.pos)
			if _just_now(w).has(["run_bounce", 6]):
				touched += 1
				ran = 0.0
		_check(w.ok() and w.over == "free" and ran > every and ran < every + 0.25 and touched == (1 if c[1] else 0)
				and (all > every + 5.0) == bool(c[1]),
				"%s: penalised %.2f m after he got it or bounced it, %.1f m in all: \"%s\" %s" % [c[0], ran, all, w.over, _said(w)])
		_check(w.freed == {"to": 24, "by": 6, "why": "running too far", "at": mv.pos} and int(w.ball.mode) == bb.Mode.DEAD
				and _just_now(w).back() == ["free", 24], "%s: to the nearest of theirs, where he is: %s" % [c[0], str(w.freed)])
		var told: Array = log.rows().filter(func(x): return x.has("e")).map(func(x): return [str(x["e"]), int(x.get("i", -1))])
		_check(told.back() == ["free", 24] and not told.any(func(x): return x[0] == "run_bounce"), "%s: the log has it: %s" % [c[0], str(told)])


## When he bounces it is his choice (BrainPlayer._best_run). In the clear he leaves it as late as his next
## look round lets him, and then he must. With a man coming flat out at him from in front he takes it at
## once when that has it back in his hands as the man gets there, and a later one would have it out of
## them; and he does not while it would still be out as the man gets there ("bouncing ... invites pressure",
## DIR-2026-12-22-REAL-RULES). A man 35 to 60 m in front, or one behind him, is no reason to bounce it before
## he has to: it slows him, and he would be bouncing it every 7 m. While it is out of his hands he runs on
## where he was going, and that is all he does.
func _test_he_bounces_it_before_a_man_gets_to_him() -> void:
	var d = _d()
	if d == null or _cls("BrainPlayer") == null:
		return
	# [metres since he got it, how far in front of him the man is (behind him, below 0), does he bounce it now]
	for c in [[4.0, INF, false], [9.0, INF, false], [11.0, INF, false], [13.0, INF, true],
			[9.0, 14.0, true], [5.0, 18.0, true], [9.0, 22.0, true], [9.0, 8.0, false], [4.0, 14.0, false],
			[3.0, 35.0, false], [3.0, 45.0, false], [5.0, 45.0, false], [7.0, 60.0, false],
			[3.0, -4.0, false], [6.0, -5.0, false]]:
		for side: int in [1, -1]:
			var h := 6 if side == 1 else 24
			var o := 24 if side == 1 else 6
			var at := Vector2(-10.0, 3.0) * side
			var way := Vector2(side, 0.0)
			var there := [[h, at, 80, 50, 50, 50, {"kicking": 75, "handballing": 75}]]
			if c[1] != INF:
				there.append([o, at + way * float(c[1]), 80, 50, 50, 90])
			for k in 36:
				var i := k if side == 1 else (k + 18) % 36
				if i != h and (i != o or c[1] == INF):
					there.append([i, Vector2(-62.0, 34.0 - 1.9 * k) * side, 55, 50, 50, 50, {"kicking": 60, "handballing": 60}])
			var w = _choice_world(h, there)
			if w == null:
				return
			var mv = w.men[h]["move"]
			mv.set_velocity(way * mv.top)
			if c[1] != INF:
				w.men[o]["move"].set_velocity(-way * signf(c[1]) * w.men[o]["move"].top)
			w._holder = h
			w._held_from = w.steps - 2 * w.react_steps
			w._ran = c[0]
			var mind = w._minds[h]
			var view = w.view(h)
			mind._got_at = view.t - 2.0 * float(w.react_steps) * float(w.step_s)
			_weighed(w, h)
			var run: Dictionary = mind._best_run(view, w.ground, view.pos_of(h), w.ground.goal_centre(side))
			_check(w.ok() and bool(run["bounce"]) == bool(c[2]), "%.0f m since he got it, %s: he %s (worth %.3f)" % [
					c[0], "nobody near" if c[1] == INF else "a man coming from %.0f m %s" % [absf(c[1]), "in front" if c[1] > 0.0 else "behind"],
					"bounces it now" if run["bounce"] else "leaves it", run["worth"]])
			if not c[2]:
				continue
			# Out of his hands: he runs on where he was going, whatever comes.
			mind._bounce_to = at + way * 30.0
			view.ball_back_t = view.t + 0.3
			var dice := RandomNumberGenerator.new()
			var out: Dictionary = mind.think(h, view, w.ground, dice)
			_check(out.get("ball", "") == "run" and out.get("target", Vector2.INF) == at + way * 30.0 and not bool(out.get("bounce", false))
					and int(out.get("to", -1)) < 0, "with it out of his hands he runs on: %s" % str(out))
