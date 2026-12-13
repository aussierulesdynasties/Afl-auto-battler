extends "res://tests/test_brain_centre.gd"
## The players' roles at a centre ball-up (footballing-brain N3, TODO row 232;
## DIR-2026-12-13-ROLES17, -MIDROLES, -ONTHERUN, -SECOND, -TAPWHO, -BLOCKS,
## -RUCKTYPES, -FWDROLES, -DEFROLES):
## which part each mid plays and whom he goes head to head with (BrainRoles),
## where they start, whom the ruck taps it to, and that an Inside mid, a
## Playmaker, a Defensive mid and a Wing, the three types of ruck, and the five
## types of forward and of back, each do something different with the same ball. Builds on the centre suite's own scenes and helpers; the whole
## passages it plays are played again here with roles. Roles are set by hand, so no
## change to the game's list moves a test.
## Run through tests/run_brain_roles_tests.gd.
## Seeded by design: as tests/test_brain_centre.gd.

const IN := "Inside mid"
const PM := "Playmaker"
const DF := "Defensive mid"
const WG := "Wing"
const TAP := "Tap ruck"
const MOBILE := "Mobile ruck"
const POWER := "Power ruck"
const KF := "Key forward"
const GF := "General forward"
const HH := "High half forward"
const PF := "Pressure forward"
const GS := "Goal sneak"
const KD := "Key defender"
const DH := "Dashing half back"
const IC := "Interceptor"
const LD := "Lockdown small defender"
const DI := "Distributor"
const MIDS := ["C", "IL", "IR"]
## The men in the middle, home: the three mids and the ruck; away the same from 18 on.
const C := 6
const IL := 7
const IR := 8
const RUCK := 11
## The roles the whole passages are played with: a Playmaker, an Inside mid and a
## Defensive mid each side, a Wing on each wing, a ruck of a different type, and all five
## types of forward and of back.
const HOME_ROLES := {"C": [PM], "IL": [IN], "IR": [DF], "WL": [WG], "WR": [WG], "RUCK": [TAP],
		"FF": [KF], "HFF": [GF], "HFFL": [HH], "HFFR": [KF], "FPL": [PF], "FPR": [GS],
		"FB": [KD], "CB": [IC], "BPL": [LD], "BPR": [KD], "HBFL": [DH], "HBFR": [DI]}
const AWAY_ROLES := {"C": [IN], "IL": [DF], "IR": [PM, IN], "WL": [WG], "WR": [WG], "RUCK": [POWER, TAP],
		"FF": [GF], "HFF": [KF], "HFFL": [PF], "HFFR": [HH], "FPL": [GS], "FPR": [PF],
		"FB": [LD], "CB": [KD], "BPL": [KD], "BPR": [DI], "HBFL": [IC], "HBFR": [DH]}
const ROLE_BALL_UPS := 60
const HOLD_BALL_UPS := 30
const LINE_BALL_UPS := 10


func run() -> void:
	_t("_test_each_mid_has_his_part")
	_t("_test_the_games_own_roles_reach_him")
	_t("_test_a_mid_and_his_man_have_each_other")
	_t("_test_mids_start_shoulder_to_shoulder")
	_t("_test_the_ruck_taps_it_to_whoever_is_free")
	_t("_test_the_tap_leads_a_running_man")
	_t("_test_only_one_of_his_own_gets_the_tap")
	_t("_test_the_playmaker_is_on_the_run_before_the_hit")
	_t("_test_who_goes_at_a_loose_ball")
	_t("_test_the_defensive_mid_keeps_his_man_off_it")
	_t("_test_each_type_of_ruck_does_his_own_job")
	_t("_test_the_mobile_ruck_handballs_it_out")
	_t("_test_a_power_ruck_really_holds_the_other_ruck_off")
	_t("_test_nobody_counts_on_a_ruck_in_the_air")
	_t("_test_he_keeps_running_for_a_ball_he_will_still_meet")
	_t("_test_he_and_the_ball_get_there_together")
	_t("_test_the_inside_mid_feeds_his_playmaker")
	_t("_test_a_playmaker_bursts_where_nobody_can_shut_him")
	_t("_test_a_wing_holds_his_width")
	_t("_test_the_same_man_plays_each_role_differently")
	_t("_test_each_forward_and_back_has_his_part")
	_t("_test_the_games_own_forwards_and_backs")
	_t("_test_a_key_forward_leads_and_turns_back")
	_t("_test_a_general_forward_leads_into_the_space")
	_t("_test_a_high_half_forward_comes_up_to_be_the_short_kick")
	_t("_test_a_pressure_forward_goes_at_whoever_is_getting_it")
	_t("_test_a_goal_sneak_stays_in_front_of_goal")
	_t("_test_key_and_lockdown_defenders_stay_on_their_men")
	_t("_test_an_interceptor_gets_into_the_line_of_the_kick")
	_t("_test_dashing_half_backs_and_distributors_join_in")
	_t("_test_which_forwards_and_backs_go_at_it")
	_t("_test_no_forward_or_back_counts_on_a_ruck_in_the_air")
	_t("_test_he_goes_round_a_man_in_his_way")
	_t("_test_the_kick_goes_where_the_man_is_running")
	_t("_test_a_handball_goes_no_further_than_one_carries")
	_t("_test_forwards_and_backs_play_each_role_differently")
	_t("_test_nobody_waits_flat_footed")
	_t("_test_every_ball_up_comes_to_an_end")
	_t("_test_jobs_play_the_same_twice")
	_t("_test_nobody_inside_anybody_at_the_ball_up")
	_t("_test_nobody_starts_inside_anybody")
	print(Ran.line("Brain roles", self, [], Ran.defined_tests(load("res://tests/test_brain_centre.gd").new())))


## Geelong v Hawthorn with the passage roles.
func _sides() -> Array:
	var two := super._sides()
	return [_with_roles(two[0], HOME_ROLES), _with_roles(two[1], AWAY_ROLES)]


## `assigned` with the roles `by` (slot -> roles) given to the men in those slots.
func _with_roles(assigned: Array, by: Dictionary) -> Array:
	var out := assigned
	for slot in by:
		out = _with_change(out, slot, func(p): p["roles"] = by[slot])
	return out


## `assigned` with the ratings in `attr` given to the man in `slot`.
func _rated(assigned: Array, slot: String, attr: Dictionary) -> Array:
	return _with_change(assigned, slot, func(p): (p["attr"] as Dictionary).merge(attr, true))


## slot -> player of the 18 on the ground.
func _sheet(assigned: Array) -> Dictionary:
	var out := {}
	for e in assigned:
		if not bool((e as Dictionary).get("bench", false)):
			out[str((e["slot"] as Dictionary)["key"])] = e["player"]
	return out


func _dice() -> RandomNumberGenerator:
	var dice := RandomNumberGenerator.new()
	dice.seed = WORLD_SEED
	return dice


## `there` ([man, place]) with everyone else far off.
func _and_the_rest(there: Array) -> Array:
	var out := there.duplicate()
	for i in 36:
		if not there.any(func(t): return int(t[0]) == i):
			out.append([i, Vector2(-45.0 if i < 18 else 45.0, 24.0 - 2.5 * float(i % 18))])
	return out


## A world of `two` after the hit, the men in `there` standing where it says and the rest
## far off, null with a failed check when it can't be built.
func _scene(two: Array, there: Array):
	var w = _whole(_world(_players(two), WORLD_SEED, null, two), "a scene")
	if w == null:
		return null
	_stand(w, _and_the_rest(there))
	w.happen("throwup")
	w.happen("hitout", w.HOME_RUCK)
	return w


## What man `k` means to do with the ball loose and all but still at `ball`.
func _loose(k: int, ball: Vector2, there: Array, two: Array) -> Dictionary:
	var w = _scene(two, there)
	if w == null:
		return {"job": "", "target": Vector2.ZERO}
	w.ball.roll(ball, Vector2(0.01, 0.0))
	return w._minds[k].think(k, w.view(k), w.ground, _dice())


## What man `k` means to do with the ball in man `holder`'s hands.
func _held(k: int, holder: int, there: Array, two: Array, vel := Vector2.ZERO) -> Dictionary:
	var w = _scene(two, there)
	if w == null:
		return {"job": "", "target": Vector2.ZERO}
	w.men[holder]["move"].vel = vel
	_hand_ball(w, holder)
	return w._minds[k].think(k, w.view(k), w.ground, _dice())


## His first role; his second only to fill a hole ("It fills a hole", 13 Dec), by the
## director's own clubs. C, left, right.
func _test_each_mid_has_his_part() -> void:
	var br = _cls("BrainRoles")
	if br == null:
		return
	for c in [
		["Brisbane: Neale, Ashcroft, Dunkley", [[IN], [IN], [DF]], [IN, IN, DF]],
		["Gold Coast: nobody else is the playmaker, so Anderson is", [[IN], [IN, PM], [IN, "General forward"]], [IN, PM, IN]],
		["with a playmaker there already he plays his first", [[IN], [IN, PM], [PM]], [IN, IN, PM]],
		["Richmond: three inside mids and nothing else", [[IN], [IN], [IN]], [IN, IN, IN]],
		["two playmakers, one of them an inside mid too, and no inside mid", [[PM, IN], [DF], [PM, "Goal sneak"]], [IN, DF, PM]],
		["he does not leave a hole to fill one", [[PM, IN], [DF], [DF]], [PM, DF, DF]],
		["a forward in the middle plays the mid role he has second", [["Goal sneak", DF], [IN], [PM]], [DF, IN, PM]],
		["a utility plays his first", [[PM, "Utility"], [IN, "Utility"], [DF]], [PM, IN, DF]],
		["no roles, no parts", [null, [], ["Key forward"]], ["", "", ""]],
	]:
		var men := {}
		for k in 3:
			men[MIDS[k]] = {"roles": c[1][k]} if c[1][k] != null else {}
		var got: Dictionary = br.parts_of(men)
		_check([got["C"], got["IL"], got["IR"]] == c[2], "%s: %s, not %s" % [c[0], str(c[2]), str(got)])


## "Use each player's role from the game's data, not a guess": each club's three in the middle
## have a part out of their own roles as the game holds them, and play it, at home and away.
func _test_the_games_own_roles_reach_him() -> void:
	var d = _d()
	var bp = _cls("BrainPlayer")
	if d == null or bp == null:
		return
	var sheets := {}
	for key: String in GameDB.clubs:
		if GameDB.club_list(key).any(func(p): return not (p.get("roles", []) as Array).is_empty()):
			var squad := Squad.new(key, GameDB.club_list(key), true, key)
			sheets[key] = FormationView.assign(squad.ground, squad.bench)
	_check(sheets.size() == 18, "all 18 clubs' players have roles: %d" % sheets.size())
	var known := {"Nick Daicos": PM, "Jack Crisp": DF, "Lachie Neale": IN, "Josh Dunkley": DF}
	var rucks := {"Max Gawn": TAP, "Luke Jackson": MOBILE, "Toby Nankervis": POWER}
	var seen := 0
	for key in sheets:
		for home in [true, false]:
			var minds: Array = bp.both_sides(d, sheets[key] if home else sheets["GEE"], sheets["GEE"] if home else sheets[key])
			var men := _sheet(sheets[key])
			for slot in MIDS:
				var man: Dictionary = men[slot]
				var plays: String = minds[(0 if home else 18) + {"C": C, "IL": IL, "IR": IR}[slot]]._part
				var who := "%s %s" % [man["first"], man["last"]]
				_check(plays != "" and (man["roles"] as Array).has(plays), "%s plays %s, one of his own %s" % [who, plays, str(man["roles"])])
				if known.has(who):
					seen += 1
					_check(plays == known[who], "%s plays %s" % [who, plays])
			var big: Dictionary = men["RUCK"]
			var his: String = minds[(0 if home else 18) + RUCK]._part
			var named := "%s %s" % [big["first"], big["last"]]
			var own: Array = big["roles"]
			var type := own.filter(func(r): return r in [TAP, MOBILE, POWER])
			_check(type.is_empty() == (his == "") and (type.is_empty() or his == {TAP: TAP, MOBILE: IN, POWER: POWER}[type[0]]),
					"%s, %s, plays %s after the hit" % [named, str(own), his])
			if rucks.has(named):
				seen += 1
				_check(type[0] == rucks[named], "%s is a %s" % [named, type[0]])
	_check(seen == 2 * (known.size() + rucks.size()), "the men looked for were all there: %d" % seen)


## A Defensive mid has the other side's best who is not one himself; whoever he has, has
## him; and every man has one man, the same pairs from either side.
func _test_a_mid_and_his_man_have_each_other() -> void:
	var br = _cls("BrainRoles")
	var bp = _cls("BrainPlayer")
	if br == null or bp == null:
		return
	var across: Dictionary = bp.opposites()
	var two := super._sides()
	var theirs := _with_roles(two[1], {"C": [IN], "IL": [PM], "IR": [IN]})
	var ratings := {"C": 60, "IL": 90, "IR": 75}
	for slot in ratings:
		theirs = _with_change(theirs, slot, func(p):
			for key in p["attr"]:
				p["attr"][key] = ratings[slot])
	var mine := _with_roles(two[0], {"C": [DF], "IL": [IN], "IR": [PM]})
	var got: Dictionary = br.minded(_sheet(mine), _sheet(theirs), across)
	_check(got.get("C", "") == "IL", "the Defensive mid takes their best mid, the left one: %s" % str(got))
	got = br.minded(_sheet(mine), _sheet(_with_roles(theirs, {"IL": [DF]})), across)
	_check(got.get("C", "") == "IR", "with their best a Defensive mid himself he takes the next: %s" % str(got))
	var both := _rated(_rated(_with_roles(mine, {"IR": [DF]}), "C", {"pressure": 60}), "IR", {"pressure": 80})
	got = br.minded(_sheet(both), _sheet(theirs), across)
	_check(got.get("IR", "") == "IL" and got.get("C", "") == "IR",
			"of two Defensive mids the one with more Pressure takes their best: %s" % str(got))
	var home := _sheet(two[0])
	var away := _sheet(two[1])
	_check(br.minded(home, away, across).is_empty(), "with no roles on either side nobody is matched here")
	var parts := [[], [IN], [PM], [DF]]
	var bad: Array = []
	for n in range(1, 4096):
		for k in 3:
			home[MIDS[k]] = (home[MIDS[k]] as Dictionary).merged({"roles": parts[(n >> (2 * k)) & 3]}, true)
			away[MIDS[k]] = (away[MIDS[k]] as Dictionary).merged({"roles": parts[(n >> (6 + 2 * k)) & 3]}, true)
		var his: Dictionary = br.minded(home, away, across)
		var back: Dictionary = br.minded(away, home, across)
		if his.size() != 3 or back.size() != 3 or MIDS.any(func(s): return back.get(his.get(s, ""), "") != s):
			bad.append("%d: %s, %s" % [n, str(his), str(back)])
	_check(bad.is_empty(), "each mid and his man have each other, whatever roles the six have: %d do not, %s" % [
			bad.size(), str(bad.slice(0, 2))])


## Opposing mids line up shoulder to shoulder (GF26), legally, whatever roles the six have,
## and a Defensive mid stands goal side of his man wherever the Laws leave him room.
func _test_mids_start_shoulder_to_shoulder() -> void:
	var cs = _cls("BrainCentreSetup")
	var br = _cls("BrainRoles")
	var bp = _cls("BrainPlayer")
	var d = _d()
	var g = _ground(WORLD_GROUND)
	if cs == null or br == null or bp == null or d == null or g == null:
		return
	var reach := float(d.number("gather_reach"))
	var across: Dictionary = bp.opposites()
	var parts := [[IN], [PM], [DF]]
	var bad: Array = []
	var pairs := 0
	var tags := 0
	var goal_side := 0
	for s in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = SEED_FROM + 200 + s
		var two := _sides()
		for side in 2:
			var by := {}
			for slot in MIDS:
				by[slot] = parts[rng.randi() % 3]
			two[side] = _with_roles(two[side], by)
		var sheets := {1: _sheet(two[0]), -1: _sheet(two[1])}
		var r: Dictionary = cs.place(g, d, two[0], two[1], rng)
		var wrong: Array = cs.problems_of(g, d, r["men"], r["left_out"])
		if not wrong.is_empty() or (r["men"] as Array).size() != 36:
			bad.append("seed %d: %d men, %s" % [rng.seed, (r["men"] as Array).size(), str(wrong + r["problems"])])
			continue
		var at := {1: {}, -1: {}}
		for m in r["men"]:
			at[int(m["side"])][str(m["slot"])] = m["at"]
		for side in [1, -1]:
			var mine: Dictionary = br.minded(sheets[side], sheets[-side], across)
			for slot in MIDS:
				pairs += 1
				var his: Vector2 = at[-side][mine[slot]]
				var here: Vector2 = at[side][slot]
				if absf(his.distance_to(here) - reach) > PLACE_EPS:
					bad.append("seed %d: %s and his man %.2f m apart" % [rng.seed, slot, his.distance_to(here)])
				if sheets[side][slot]["roles"] == [DF] and sheets[-side][mine[slot]]["roles"] != [DF]:
					tags += 1
					goal_side += int((here.x - his.x) * float(side) < 0.0)
	_check(bad.is_empty() and pairs == 6 * SEEDS, "%d legal setups, every mid an arm's reach from his man: %s" % [SEEDS, str(bad.slice(0, 3))])
	_check(tags > 0 and goal_side > 0.75 * tags, "a Defensive mid stands goal side of his man: %d of %d" % [goal_side, tags])


## Whom the ruck `k` means to tap it to before the hit, with the men in `there` where they
## are, his Vision and the other ruck's Pressure.
func _tap_for(k: int, there: Array, vision: float, pressure: float, two: Array) -> int:
	var s := 0 if k < 18 else 1
	var sides := [two[0], two[1]]
	sides[s] = _rated(sides[s], "RUCK", {"vision": vision})
	sides[1 - s] = _rated(sides[1 - s], "RUCK", {"pressure": pressure})
	var w = _whole(_world(_players(sides), WORLD_SEED, null, sides), "a tap")
	if w == null:
		return -2
	_stand(w, _and_the_rest(there))
	w.happen("throwup")
	return int((w._minds[k].think(k, w.view(k), w.ground, _dice()) as Dictionary).get("tap", -2))


## He reads who's free ("A. He reads who's free", 13 Dec): his playmaker when nobody is
## within 2 m of him; with a man on him the freest of his others, never his Defensive mid;
## and when he doesn't see it, by his Vision and the Pressure on him, the playmaker
## regardless. Both sides, the away side's the same scene turned half round.
func _test_the_ruck_taps_it_to_whoever_is_free() -> void:
	var base := super._sides()
	var roles := {"C": [PM], "IL": [IN], "IR": [DF]}
	var two := [_with_roles(base[0], roles), _with_roles(base[1], roles)]
	var none := {"C": [IN], "IL": [IN], "IR": [DF]}
	var no_playmaker := [_with_roles(base[0], none), _with_roles(base[1], none)]
	for side in [1, -1]:
		var o := 0 if side == 1 else 18
		var k := o + RUCK
		var f := float(side)
		var mids := [[o + C, Vector2(-6.0, 5.0) * f], [o + IL, Vector2(-6.0, -5.0) * f], [o + IR, Vector2(-12.0, 0.0) * f]]
		var on := func(m: int, off: float) -> Array: return [18 - o + C + m, (mids[m][1] as Vector2) + Vector2(off, 0.0) * f]
		var got := _tap_for(k, mids + [on.call(0, 2.1), on.call(1, 4.0)], 99.0, NEXT_TO_NOTHING, two)
		_check(got == o + C, "his playmaker has 2.1 m: he gets it, man %d" % got)
		got = _tap_for(k, mids + [on.call(0, 1.0), on.call(1, 4.0)], 99.0, NEXT_TO_NOTHING, two)
		_check(got == o + IL, "a man on his playmaker and he sees it: the Inside mid, not the Defensive mid who has more room, man %d" % got)
		got = _tap_for(k, mids + [on.call(0, 1.0), on.call(1, 4.0)], 1.0, 1.0e6, two)
		_check(got == o + C, "he doesn't see it: the playmaker regardless, man %d" % got)
		got = _tap_for(k, mids + [on.call(0, 1.0), on.call(1, 1.5)], 99.0, NEXT_TO_NOTHING, no_playmaker)
		_check(got == o + IL, "no playmaker: whichever Inside mid has most room, man %d" % got)
		got = _tap_for(k, mids + [on.call(0, 1.0), on.call(1, 1.5)], 1.0, 1.0e6, no_playmaker)
		_check(got == -1, "no playmaker and he doesn't see it: his usual place, %d" % got)


## A tap to a man on the run goes ahead of him, to where he will be as it comes down, not to
## where he was when it was hit: "collecting it on the run".
func _test_the_tap_leads_a_running_man() -> void:
	if _cls("BrainWorld") == null:
		return
	var ahead: Array = []
	var behind: Array = []
	var bad := ""
	for s in TAP_SEEDS:
		var minds := _minds(PlanMind.new())
		minds[RUCK] = TapMind.new(C)
		minds[18 + RUCK] = TapMind.new(18 + IR)
		var runs := PlanMind.new()
		minds[C] = runs
		minds[18 + IR] = runs
		var w = _whole(_world(minds, RUCK_SEED + s, null, [], WORLD_GROUND, true), "a tap to a runner")
		if w == null:
			return
		# Level with his ruck, running at goal from the throw on.
		for k in [C, 18 + IR]:
			var f := 1.0 if k == C else -1.0
			w.men[k]["move"].pos = Vector2(-8.0, 5.0) * f
			runs.targets[k] = Vector2(60.0, 5.0) * f
		var n := 0
		while w.ruck_contest.result == "" and n < RUCK_MAX_STEPS and w.ok():
			w.step()
			n += 1
		if not w.ok():
			bad = _said(w)
			break
		if not w.ruck_contest.result in ["home", "away"]:
			continue
		var him: int = C if w.ruck_contest.result == "home" else 18 + IR
		var was: Vector2 = w.men[him]["move"].pos
		var lt: Dictionary = w.last_tap
		var left: float = float((w.ball.landing(lt["from"], lt["vel"]) as Dictionary)["t"]) \
				- (float(w.ruck_contest.now_s()) - float(lt["t"]))
		ahead.append((lt["aim"] as Vector2).distance_to(was + w.men[him]["move"].vel * left))
		behind.append((lt["aim"] as Vector2).distance_to(was))
	_check(bad == "" and ahead.size() > TAP_SEEDS / 2 and _median(ahead) < 0.5 and _median(behind) > 1.5,
			"%d taps to a running man aimed %.2f m from where he'll be, %.2f m from where he was: %s" % [
			ahead.size(), _median(ahead), _median(behind), bad])


## A ruck cannot mean to tap it to himself, an opponent or a man who isn't there.
func _test_only_one_of_his_own_gets_the_tap() -> void:
	for to in [RUCK, 18 + C, 36, -2]:
		var minds := _minds(PlanMind.new())
		minds[RUCK] = TapMind.new(to)
		var w = _world(minds, RUCK_SEED, null, [], WORLD_GROUND, true)
		if w == null:
			return
		for n in 12:
			w.step()
		_check(not w.ok() and _said(w).contains("means to tap it to man %d" % to), "a tap to man %d is refused by name: %s" % [to, _said(w)])


## "he shouldnt be standing flat footed waiting for anything": the playmaker holds off until
## the throw is coming down, then is on the run as his ruck hits it.
func _test_the_playmaker_is_on_the_run_before_the_hit() -> void:
	var bb = _cls("BrainBall")
	if bb == null or _cls("BrainPlayer") == null:
		return
	var early := 0
	var at_hit: Array = []
	for s in ROLE_BALL_UPS:
		var w = _whole(_world(_players(), RUCK_SEED + s, null, [], WORLD_GROUND, true), "before the hit")
		if w == null:
			return
		var from: Vector2 = w.men[C]["move"].pos
		var went := false
		var n := 0
		while w.ruck_contest.result == "" and n < RUCK_MAX_STEPS and w.ok():
			w.step()
			n += 1
			went = went or (int(w.ball.mode) == bb.Mode.UP and w.ball.vel.z > 0.0 and w.men[C]["move"].pos.distance_to(from) > 0.5)
		early += int(went)
		at_hit.append(w.men[C]["move"].vel.length())
	at_hit.sort()
	_check(early == 0 and float(at_hit[at_hit.size() / 10]) > 1.0,
			"he holds off while it goes up (%d of %d he did not) and is on the run at the hit: %.1f m/s in the middle, 9 in 10 over %.1f" % [
			early, ROLE_BALL_UPS, _median(at_hit), float(at_hit[at_hit.size() / 10])])


## Not "bees to the honey pot": with the ball on the ground an Inside mid goes in unless a
## team-mate is first to it, and then he shepherds; a Playmaker stays off it while somebody
## else wins it, and is off and running once it is his side's to win; whoever is first of
## his side goes at it, whatever his role. Both sides.
func _test_who_goes_at_a_loose_ball() -> void:
	var d = _d()
	if d == null:
		return
	var rel: Array = d.range_of("release_man_m")
	var base := super._sides()
	var roles := {"C": [PM], "IL": [IN], "IR": [IN]}
	var two := [_with_roles(base[0], roles), _with_roles(base[1], roles)]
	for side in [1, -1]:
		var o := 0 if side == 1 else 18
		var t := 18 - o
		var f := float(side)
		var ball := Vector2(1.0, 0.5) * f
		var theirs := [[t + IL, ball + Vector2(0.0, 1.5) * f], [o + IL, ball + Vector2(-3.0, 0.0) * f],
				[o + IR, ball + Vector2(-2.0, -3.0) * f], [o + C, ball + Vector2(-3.0, -6.0) * f]]
		for k in [IL, IR]:
			var in_he_goes := _loose(o + k, ball, theirs, two)
			_check(str(in_he_goes["job"]) == "contest", "theirs is first to it, an Inside mid goes in all the same: %s" % str(in_he_goes))
		var off := _loose(o + C, ball, theirs, two)
		var far: float = (off["target"] as Vector2).distance_to(ball)
		_check(str(off["job"]) == "support" and far >= float(rel[0]) - PLACE_EPS and far <= float(rel[1]) + PLACE_EPS
				and ((off["target"] as Vector2).x - ball.x) * f < PLACE_EPS,
				"the Playmaker holds off it, 4 to 6 m, on his own side of it: %.1f m, %s" % [far, str(off)])
		var their_man := ball + Vector2(3.5, 0.0) * f
		var ours := [[o + IL, ball + Vector2(-1.5, 0.0) * f], [o + IR, ball + Vector2(-2.0, -3.0) * f],
				[o + C, ball + Vector2(-3.0, -6.0) * f], [t + IL, their_man]]
		_check(str(_loose(o + IL, ball, ours, two)["job"]) == "contest", "first to it, the Inside mid goes")
		var shep := _loose(o + IR, ball, ours, two)
		var block: Vector2 = (shep["target"] as Vector2) - their_man
		_check(str(shep["job"]) == "support" and block.length() < 0.5 and absf(block.angle_to(ball - their_man)) < 0.01,
				"a team-mate first to it, the other Inside mid gets his body between the ball and their nearest: %s" % str(shep))
		var runs := _loose(o + C, ball, ours, two)
		_check(str(runs["job"]) == "support" and ((runs["target"] as Vector2).x - (ours[2][1] as Vector2).x) * f > 20.0,
				"a team-mate first to it, the Playmaker is off at goal for the handball: %s" % str(runs))
		var his := [[o + C, ball + Vector2(-2.0, 0.0) * f], [o + IL, ball + Vector2(-6.0, 0.0) * f], [t + IL, ball + Vector2(1.0, 0.0) * f]]
		_check(str(_loose(o + C, ball, his, two)["job"]) == "contest", "first of his side to it, the Playmaker goes himself")


## "a Defensive mid goes head to head with the other team's best mid" and "will often lay body
## blocks/shepherds": he goes at the ball only when he is first of everybody to it; else his
## body is between his man and the ball; and when his man has it he goes at him.
func _test_the_defensive_mid_keeps_his_man_off_it() -> void:
	var d = _d()
	if d == null:
		return
	var wide := 2.0 * float(d.number("radius_m"))
	var base := super._sides()
	var two := []
	for s in 2:
		# Each side's Playmaker is its best by far.
		two.append(_with_change(_with_roles(base[s], {"C": [PM], "IL": [IN], "IR": [DF]}), "C", func(p):
			for key in p["attr"]:
				p["attr"][key] = 95))
	for side in [1, -1]:
		var o := 0 if side == 1 else 18
		var t := 18 - o
		var f := float(side)
		var ball := Vector2(0.5, -1.0) * f
		var star := ball + Vector2(3.0, 0.0) * f
		var there := [[t + C, star], [o + IL, ball + Vector2(-1.0, 0.0) * f], [o + IR, ball + Vector2(3.0, 1.0) * f]]
		var out := _loose(o + IR, ball, there, two)
		var at: Vector2 = out["target"]
		_check(str(out["job"]) == "tag" and absf(at.distance_to(star) - wide) < 1e-3 and at.distance_to(ball) < star.distance_to(ball) - 0.3,
				"a team-mate first to it: he is in their Playmaker's way: %s" % str(out))
		there = [[t + C, star], [o + IL, ball + Vector2(-9.0, 0.0) * f], [o + IR, ball + Vector2(1.0, 0.0) * f]]
		_check(str(_loose(o + IR, ball, there, two)["job"]) == "contest", "first of everybody, he goes at it")
		there = [[t + C, ball + Vector2(1.0, 0.0) * f], [o + IL, ball + Vector2(-9.0, 0.0) * f], [o + IR, ball + Vector2(-2.5, 1.0) * f]]
		out = _loose(o + IR, ball, there, two)
		_check(str(out["job"]) == "tag", "first of his side, but their Playmaker gets there first: he stays on him: %s" % str(out))
		there = [[t + C, star], [o + IL, star + Vector2(-1.0, 0.0) * f], [o + IR, star + Vector2(-3.0, 0.0) * f]]
		_check(str(_held(o + IR, t + C, there, two)["job"]) == "press", "his man has it: he goes at him, though a team-mate is nearer")


## "Gawn (Tap ruck) blocks for his mid. Jackson (Mobile ruck) goes in as an extra mid and
## handballs out. Nankervis (Power ruck) holds the other ruck off and tackles": the same ruck in
## the same place with the same ball, only his type changed. An opponent first to it: a Mobile
## ruck goes in, a Tap ruck gets his body between the ball and that man, a Power ruck between
## the ball and the other ruck. A team-mate first to it: a Mobile ruck blocks for him too. Their
## ball: a Power ruck goes at the man with it though a team-mate is nearer, the others do not.
## First of everybody he takes it, whatever his type. And until the ball is hit each is the ruck
## and nothing else. Both sides.
func _test_each_type_of_ruck_does_his_own_job() -> void:
	var base := super._sides()
	for side in [1, -1]:
		var o := 0 if side == 1 else 18
		var t := 18 - o
		var s := 0 if side == 1 else 1
		var f := float(side)
		var ball := Vector2(1.0, 0.5) * f
		for type in [TAP, MOBILE, POWER]:
			var two := [base[0], base[1]]
			two[s] = _with_roles(two[s], {"C": [PM], "IL": [IN], "IR": [IN], "RUCK": [type]})
			var their_man := ball + Vector2(0.0, 1.5) * f
			var me := ball + Vector2(-5.0, -1.0) * f
			var their_ruck := ball + Vector2(3.0, -3.0) * f
			var there := [[t + IL, their_man], [o + IL, ball + Vector2(-3.0, 0.0) * f], [o + RUCK, me], [t + RUCK, their_ruck]]
			var out := _loose(o + RUCK, ball, there, two)
			var at: Vector2 = out["target"]
			var said := "a %s: %s" % [type, str(out)]
			_check(str(out["job"]) == {TAP: "support", MOBILE: "contest", POWER: "tag"}[type], "theirs is first to it, " + said)
			if type != MOBILE:
				_check(_is_a_block(at, their_man if type == TAP else their_ruck, ball), "his body is between the ball and their %s, %s" % [
						"nearest" if type == TAP else "ruck", said])
			their_man = ball + Vector2(3.5, 0.0) * f
			there = [[o + IL, ball + Vector2(-1.5, 0.0) * f], [t + IL, their_man], [o + RUCK, me], [t + RUCK, their_ruck + Vector2(1.5, -1.5) * f]]
			out = _loose(o + RUCK, ball, there, two)
			at = out["target"]
			said = "a %s: %s" % [type, str(out)]
			_check(str(out["job"]) == ("tag" if type == POWER else "support"), "a team-mate first to it, " + said)
			_check(_is_a_block(at, their_man, ball) if type != POWER else (at.distance_to(their_ruck + Vector2(1.5, -1.5) * f) < 1.0),
					"he blocks for his mid, " + said)
			there = [[t + IL, ball + Vector2(0.0, 1.5) * f], [o + RUCK, me], [t + RUCK, their_ruck]]
			out = _loose(o + RUCK, ball, there, two)
			_check((str(out["job"]) == "contest") == (type == MOBILE), "first of his side, but theirs beats him to it, a %s %s: %s" % [
					type, "goes in" if type == MOBILE else "does not", str(out)])
			there = [[t + IL, ball], [o + IL, ball + Vector2(-1.5, 0.0) * f], [o + RUCK, me], [t + RUCK, their_ruck]]
			_check(str(_held(o + RUCK, t + IL, there, two)["job"]) == ("press" if type == POWER else "man"),
					"their ball, a team-mate nearer the man with it: a %s %s" % [type, "goes at him too" if type == POWER else "minds their ruck"])
			there = [[o + RUCK, ball + Vector2(-1.5, 0.0) * f], [o + IL, ball + Vector2(-6.0, 0.0) * f], [t + IL, ball + Vector2(7.0, 0.0) * f]]
			_check(str(_loose(o + RUCK, ball, there, two)["job"]) == "contest", "first of everybody, a %s goes at it" % type)
			var w = _whole(_world(_players(two), RUCK_SEED, null, two, WORLD_GROUND, true), "a ball-up")
			if w == null:
				return
			for n in 12:
				w.step()
			_check(str(w.job_of(o + RUCK)) == "ruck", "before the hit a %s is his side's ruck: %s" % [type, w.job_of(o + RUCK)])


## "goes in as an extra mid and handballs out": with one weaker, slower man on him a Mobile ruck
## gives it to a mid in the clear, his playmaker before a nearer one, though both are further
## from goal than he is. A Tap or Power ruck in the same place takes the man on. Both sides.
func _test_the_mobile_ruck_handballs_it_out() -> void:
	var base := super._sides()
	for side in [1, -1]:
		var o := 0 if side == 1 else 18
		var s := 0 if side == 1 else 1
		var f := float(side)
		var at := Vector2(3.0, 2.0) * f
		for type in [MOBILE, TAP, POWER]:
			for playmaker in [true, false]:
				var two := [base[0], base[1]]
				two[s] = _rated(_with_roles(two[s], {"C": [PM if playmaker else IN], "IL": [IN], "IR": [IN], "RUCK": [type]}),
						"RUCK", {"speed": 90, "strength": 90})
				two[1 - s] = _rated(two[1 - s], "RUCK", {"speed": 50, "strength": 50, "pressure": NEXT_TO_NOTHING})
				var out := _held(o + RUCK, o + RUCK, [[o + RUCK, at], [18 - o + RUCK, at + Vector2(0.0, 2.0) * f],
						[o + IL, at + Vector2(-3.0, -2.0) * f], [o + C, at + Vector2(-1.0, -7.0) * f]], two)
				var said := "a %s, %s: %s" % [type, "his playmaker clear" if playmaker else "no playmaker", str(out)]
				if type == MOBILE:
					_check(str(out.get("ball", "")) == "handball" and int(out.get("to", -1)) == o + (C if playmaker else IL),
							"he handballs it out, " + said)
				else:
					_check(str(out.get("ball", "")) == "run", "he takes the man on, " + said)


## "hows it possible? sounds like match log scripting to me": holding the other ruck off is read
## from the two bodies, not from the job's name. Over the same ball-ups, the same two men, the
## other ruck is further from the ball a second and a half after the hit against a Power ruck than
## against a Tap ruck, and has a body on him in most of them. Both sides together: 240 ball-ups
## gave 0.57 m, further in 81 and closer in 13.
func _test_a_power_ruck_really_holds_the_other_ruck_off() -> void:
	var base := _sides()
	var further: Array = []
	var held := 0
	for side in [1, -1]:
		var s := 0 if side == 1 else 1
		var him := RUCK if side == 1 else 18 + RUCK
		var off := {POWER: {}, TAP: {}}
		for type in [POWER, TAP]:
			var two := [base[0], base[1]]
			two[s] = _with_roles(two[s], {"RUCK": [MOBILE]})
			two[1 - s] = _with_roles(two[1 - s], {"RUCK": [type]})
			for k in HOLD_BALL_UPS:
				var w = _whole(_world(_players(two), RUCK_SEED + k, null, two, WORLD_GROUND, true), "a ruck held off")
				if w == null:
					return
				var n := 0
				while w.ruck_contest.result == "" and n < RUCK_MAX_STEPS and w.ok():
					w.step()
					n += 1
				var touching := 0
				for i in 60:
					w.step()
					touching += int(w.men[RUCK]["move"].pos.distance_to(w.men[18 + RUCK]["move"].pos) < 0.5)
				held += int(type == POWER and touching >= 10)
				if w.over == "":
					off[type][k] = w.men[him]["move"].pos.distance_to(Vector2(w.ball.pos.x, w.ball.pos.y))
		for k in off[POWER]:
			if off[TAP].has(k):
				further.append(float(off[POWER][k]) - float(off[TAP][k]))
	var mean := 0.0
	for x in further:
		mean += x / further.size()
	var more := further.filter(func(x): return x > 0.1).size()
	var less := further.filter(func(x): return x < -0.1).size()
	print("  a Power ruck against a Tap ruck: the other ruck %.2f m further off the ball, further in %d and closer in %d; a body on him in %d of %d" % [
			mean, more, less, held, 2 * HOLD_BALL_UPS])
	_check(further.size() > HOLD_BALL_UPS and mean > 0.2 and more > 2 * less,
			"against a Power ruck the other ruck is %.2f m further from the ball, further in %d and closer in %d of %d" % [
			mean, more, less, further.size()])
	_check(held > 3 * HOLD_BALL_UPS / 2, "a Power ruck has a body on the other ruck in %d of %d" % [held, 2 * HOLD_BALL_UPS])


## True when a man at `at` has his body between the ball and the man he blocks.
func _is_a_block(at: Vector2, their_man: Vector2, ball: Vector2) -> bool:
	return at.distance_to(their_man) < 0.5 and absf((at - their_man).angle_to(ball - their_man)) < 0.01


## A ruck who has just gone up is no reason for his mids to leave the ball alone: until
## somebody has had it an Inside mid goes in though his ruck is nearer, and once somebody has
## he reads his ruck like any other team-mate and blocks for him, until it is thrown up
## again. Both sides.
func _test_nobody_counts_on_a_ruck_in_the_air() -> void:
	var base := super._sides()
	var two := []
	for s in 2:
		two.append(_with_roles(base[s], {"C": [PM], "IL": [IN], "IR": [IN], "RUCK": [MOBILE]}))
	for side in [1, -1]:
		var o := 0 if side == 1 else 18
		var t := 18 - o
		var f := float(side)
		var ball := Vector2(1.0, 0.5) * f
		var there := [[o + RUCK, ball + Vector2(-1.2, 0.0) * f], [o + IL, ball + Vector2(-4.0, 0.0) * f], [t + IL, ball + Vector2(6.0, 0.0) * f]]
		for then in [[], ["gather"], ["gather", "throwup", "hitout"]]:
			var w = _scene(two, there)
			if w == null:
				return
			for kind in then:
				w.happen(kind, t + IR if kind == "gather" else (-1 if kind == "throwup" else o + RUCK))
			var had: bool = then.size() == 1
			w.ball.roll(ball, Vector2(0.01, 0.0))
			var out: Dictionary = w._minds[o + IL].think(o + IL, w.view(o + IL), w.ground, _dice())
			_check(str(out["job"]) == ("support" if had else "contest"), "%s had it, his ruck nearer: %s" % [
					"somebody has" if had else "nobody since the throw has", str(out)])


## A bounce that leaves him still meeting the ball within an arm's reach of where he meant to
## is nothing new to him: he runs on. One that takes it somewhere else is.
func _test_he_keeps_running_for_a_ball_he_will_still_meet() -> void:
	var base := super._sides()
	var two := [_with_roles(base[0], {"C": [PM], "IL": [IN], "IR": [IN]}), base[1]]
	for same in [true, false]:
		var w = _scene(two, [[IL, Vector2(-6.0, 0.0)]])
		if w == null:
			return
		w.ball.roll(Vector2(0.0, 0.0), Vector2(0.01, 0.0))
		var mind = w._minds[IL]
		mind.think(IL, w.view(IL), w.ground, _dice())
		w._heard[IL] = w.happenings.size()
		w.happen("landing")
		w.ball.roll(Vector2(0.2, 0.0) if same else Vector2(0.0, 4.0), Vector2(0.01, 0.0))
		var out: Dictionary = mind.think(IL, w.view(IL), w.ground, _dice())
		_check(str(out["job"]) == "contest" and out.has("react_at") != same, "the ball lands %s: %s" % [
				"where he was going" if same else "4 m away", str(out)])


## He runs onto the ball, not to a place where he stands and waits for it: coming 3 to 6 m
## from anywhere round it for a ball in the air, he is moving when he gets it.
func _test_he_and_the_ball_get_there_together() -> void:
	var base := super._sides()
	var two := [_with_roles(base[0], {"C": [IN], "IL": [IN], "IR": [PM]}), base[1]]
	var paces: Array = []
	for far in [3.0, 4.0, 5.0, 6.0]:
		for turn in 6:
			var w = _scene(two, [[C, Vector2(2.0, 1.0) + Vector2(far, 0.0).rotated(turn * PI / 3.0)]])
			if w == null:
				return
			w.ball.launch(Vector3(-2.0, 1.0, 2.4), Vector3(2.0, 0.0, 8.5))
			for n in 160:
				w.step()
				if int(w.ball.holder) >= 0:
					break
			if int(w.ball.holder) == C:
				paces.append(w.men[C]["move"].vel.length())
	paces.sort()
	_check(paces.size() == 24 and float(paces[0]) > 0.5 and _median(paces) > 1.5,
			"%d of 24 he takes on the run, at %.1f m/s in the middle and %.1f at the slowest" % [
			paces.size(), _median(paces), float(paces[0]) if not paces.is_empty() else 0.0])
	# Flat out for a ball he has to run for; easing up for one that hangs in the air.
	for hangs in [false, true]:
		var w = _scene(two, [[C, Vector2(-6.0, 0.0)]])
		if w == null:
			return
		if hangs:
			w.ball.launch(Vector3(0.0, 0.0, 2.4), Vector3(0.0, 0.0, 12.0))
		else:
			w.ball.roll(Vector2.ZERO, Vector2(0.01, 0.0))
		var out: Dictionary = w._minds[C].think(C, w.view(C), w.ground, _dice())
		var goes: float = (out["going"] as Vector2).length()
		var top: float = w.men[C]["move"].top
		_check(absf(goes - top) < 1e-3 if not hangs else goes < 0.6 * top, "%s he goes at %.1f m/s, his best being %.1f" % [
				"a ball hanging in the air" if hangs else "a ball on the ground 6 m off", goes, top])


## "handball to the playmaker (daicos) who collects it on the run": with a man on him the
## Inside mid gives it to his playmaker in the clear, not to a nearer team-mate; a man in the
## same place who is no Inside mid gives it to the nearer one.
func _test_the_inside_mid_feeds_his_playmaker() -> void:
	var base := super._sides()
	for role in [IN, "General forward"]:
		for side in [1, -1]:
			var o := 0 if side == 1 else 18
			var s := 0 if side == 1 else 1
			var f := float(side)
			var at := Vector2(3.0, 2.0) * f
			var two := [base[0], base[1]]
			two[s] = _rated(_with_roles(two[s], {"C": [PM], "IL": [role], "IR": [DF]}), "IL", {"speed": 50, "strength": 50})
			two[1 - s] = _rated(two[1 - s], "IL", {"speed": 90, "strength": 90, "pressure": NEXT_TO_NOTHING})
			var out := _held(o + IL, o + IL, [[o + IL, at], [18 - o + IL, at + Vector2(0.0, 2.0) * f],
					[o + IR, at + Vector2(-3.0, -2.0) * f], [o + C, at + Vector2(-1.0, -7.0) * f]], two)
			_check(str(out.get("ball", "")) == "handball" and int(out.get("to", -1)) == o + (C if role == IN else IR),
					"%s: a man on him, he gives it to %s: %s" % [role, "his playmaker, 7 m off" if role == IN else "the nearer man", str(out)])


## "bursts away either by hand or foot or with run and carry": a Playmaker or a Wing with the
## ball runs out the way nobody can shut. Any other role, or with every way shut, the slower
## and weaker man gets rid of it.
func _test_a_playmaker_bursts_where_nobody_can_shut_him() -> void:
	var base := super._sides()
	var round := [Vector2(2.4, 0.0), Vector2(0.5, 2.4), Vector2(0.5, -2.4), Vector2(1.8, 1.8), Vector2(1.8, -1.8)]
	var quick := {"speed": 99, "strength": 99, "pressure": NEXT_TO_NOTHING}
	for role in [PM, DF]:
		for side in [1, -1]:
			for shut in [false, true]:
				var o := 0 if side == 1 else 18
				var s := 0 if side == 1 else 1
				var f := float(side)
				var at := Vector2(3.0, 2.0) * f
				var two := [base[0], base[1]]
				two[s] = _with_roles(two[s], {"C": [role], "IL": [IN], "IR": [IN]})
				var there := [[o + C, at]]
				for n in round.size() if shut else 1:
					two[1 - s] = _rated(two[1 - s], ["C", "IL", "IR", "WL", "WR"][n], quick)
					there.append([18 - o + C + n, at + (round[n] as Vector2) * f])
				# On the run square across, as a handball finds him.
				var out := _held(o + C, o + C, there, two, Vector2(0.0, 7.0) * f)
				var ran := str(out.get("ball", "")) == "run"
				var said := "%s%s: %s" % [role, ", shut in" if shut else "", str(out)]
				if role == PM and not shut:
					var way: Vector2 = ((out["target"] as Vector2) - at) * f
					_check(ran and way.x > -PLACE_EPS and absf(way.y) > 0.3 * absf(way.x), "he bursts out round his man, %s" % said)
				else:
					_check(not ran, "he gets rid of it, %s" % said)


## "a Wing runs wide and links up": with the ball coming down on the other side he holds his
## place, and once his side has it he is off at goal; a man on the wing with no such role
## holds his place still.
func _test_a_wing_holds_his_width() -> void:
	var base := super._sides()
	for side in [1, -1]:
		var o := 0 if side == 1 else 18
		var s := 0 if side == 1 else 1
		var f := float(side)
		var wing := o + _slot_index("WL")
		var at := Vector2(-1.0, 25.0) * f
		var ball := Vector2(1.0, -6.0) * f
		for role in [WG, "Interceptor"]:
			var two := [base[0], base[1]]
			two[s] = _with_roles(two[s], {"C": [PM], "IL": [IN], "IR": [IN], "WL": [role]})
			var there := [[wing, at], [o + IL, ball + Vector2(-1.0, 0.0) * f]]
			var far := _loose(wing, ball, there, two)
			_check(str(far["job"]) == "wing_hold" and (far["target"] as Vector2).distance_to(at) < PLACE_EPS,
					"%s, the ball on the other side: he holds his place: %s" % [role, str(far)])
			var ours := _held(wing, o + IL, there, two)
			var goes: float = ((ours["target"] as Vector2).x - at.x) * f
			_check((str(ours["job"]) == "support" and goes > 20.0) if role == WG else absf(goes) < PLACE_EPS,
					"%s, his side has it: he %s: %s" % [role, "is off at goal" if role == WG else "stays put", str(ours)])


## "treats all mids the same" no longer: the same man in the same jumper, only his role
## changed, is somewhere else a second after the hit.
func _test_the_same_man_plays_each_role_differently() -> void:
	var base := super._sides()
	var gaps := {}
	var jobs := {}
	for s in JOB_SEEDS:
		var ran := {}
		for role in [IN, PM, DF]:
			var two := [_with_roles(base[0], {"C": [role], "IL": [IN], "IR": [IN]}), _with_roles(base[1], AWAY_ROLES)]
			var w = _whole(_world(_players(two), RUCK_SEED + s, null, two, WORLD_GROUND, true), "one man, three roles")
			if w == null:
				return
			var from: Vector2 = w.men[C]["move"].pos
			var n := 0
			while w.ruck_contest.result == "" and n < RUCK_MAX_STEPS and w.ok():
				w.step()
				n += 1
			for i in 40:
				w.step()
			ran[role] = w.men[C]["move"].pos - from
			var key := "%s %s" % [role, w.job_of(C)]
			jobs[key] = int(jobs.get(key, 0)) + 1
		for pair in [[IN, PM], [IN, DF], [PM, DF]]:
			var key := "%s and %s" % pair
			gaps[key] = gaps.get(key, []) + [(ran[pair[0]] as Vector2).distance_to(ran[pair[1]])]
	var said: Array = []
	var ok := not gaps.is_empty()
	for key in gaps:
		ok = ok and _median(gaps[key]) > 1.0
		said.append("%s %.1f m" % [key, _median(gaps[key])])
	print("  a second after the hit, the same man's run in two roles: %s; his jobs %s" % [", ".join(PackedStringArray(said)), str(jobs)])
	_check(ok, "each role takes him over a metre elsewhere by a second after the hit: %s" % ", ".join(PackedStringArray(said)))


## With a proper midfield the first man to the ball is standing still less often than when all
## six went to where it would land and waited there.
func _test_nobody_waits_flat_footed() -> void:
	var still: Array = []
	for two in [_sides(), super._sides()]:
		var n_still := 0
		var won := 0
		for s in ROLE_BALL_UPS:
			var w = _whole(_world(_players(two), RUCK_SEED + s, null, two, WORLD_GROUND, true), "flat-footed")
			if w == null:
				return
			for n in RUCK_MAX_STEPS + 240:
				w.step()
				if int(w.ball.holder) >= 0:
					won += 1
					n_still += int(w.men[int(w.ball.holder)]["move"].vel.length() < 1.0)
					break
		still.append(100.0 * n_still / maxf(won, 1.0))
	_check(float(still[0]) < 0.75 * float(still[1]), "first to the ball standing still: %.0f in 100 with roles, %.0f with none" % still)


## A ruck's mind that means to tap it to `to`, and nothing else.
class TapMind extends RefCounted:
	var to := -1

	func _init(man: int) -> void:
		to = man

	func think(i: int, view, _ground, _dice) -> Dictionary:
		return {"target": view.pos_of(i), "tap": to}


## Where everyone stands: `there` is slot -> place as the home side sees it ("v FB" is the
## other side's full back), turned round for `side` -1. The rest line up 50 m out of it.
func _placed(side: int, there: Dictionary) -> Array:
	var out: Array = []
	for k in 18:
		var slot := str(FormationView.SLOTS[k]["key"])
		out.append([_man(side, slot), there.get(slot, Vector2(-34.0 + 2.0 * k, -50.0)) * float(side)])
		out.append([_man(side, "v " + slot), there.get("v " + slot, Vector2(-34.0 + 2.0 * k, 50.0)) * float(side)])
	return out


## The man in `slot` of `side`'s 18, or with "v " before it of the other side's.
func _man(side: int, slot: String) -> int:
	var theirs := slot.begins_with("v ")
	return _slot_index(slot.trim_prefix("v ")) + (0 if (side == 1) != theirs else 18)


## Geelong v Hawthorn with nobody's role set but `ours` in `side`'s 18 and `theirs` in the other.
func _with_lines(side: int, ours: Dictionary, theirs := {}) -> Array:
	var two := super._sides()
	var s := 0 if side == 1 else 1
	two[s] = _with_roles(two[s], ours)
	two[1 - s] = _with_roles(two[1 - s], theirs)
	return two


## What the man in `slot` means to do: with the ball in the hands of `holder`, or loose at
## `holder` when that is a place.
func _does(side: int, slot: String, holder, there: Dictionary, two: Array, vel := Vector2.ZERO) -> Dictionary:
	if holder is Vector2:
		return _loose(_man(side, slot), holder * float(side), _placed(side, there), two)
	return _held(_man(side, slot), _man(side, holder), _placed(side, there), two, vel * float(side))


## `out`'s target as the home side sees it.
func _to(side: int, out: Dictionary) -> Vector2:
	return (out["target"] as Vector2) * float(side)


## What man `k` of `w` does next, nothing having happened since he last thought.
func _again(w, k: int) -> Dictionary:
	var seen = w.view(k)
	seen.news = []
	return w._minds[k].think(k, seen, w.ground, _dice())


## A forward or a back plays his first role of that line, his second only to fill a hole; a
## utility the director lets play forward is a General forward there; a man with no role of
## that line, or none at all, has no part.
func _test_each_forward_and_back_has_his_part() -> void:
	var br = _cls("BrainRoles")
	if br == null:
		return
	for c in [
		["five first roles", {"FF": [KF], "HFF": [GF], "HFFL": [HH], "FPL": [PF], "FPR": [GS]}, {"FF": KF, "HFF": GF, "HFFL": HH, "FPL": PF, "FPR": GS}],
		["two Key forwards, one a General second", {"FF": [KF, GF], "HFF": [KF]}, {"FF": GF, "HFF": KF}],
		["the only Key forward", {"FF": [KF, GF], "HFF": [HH]}, {"FF": KF, "HFF": HH}],
		["two Pressure forwards, a General there already", {"FPL": [PF, GF], "FPR": [PF], "FF": [GF]}, {"FPL": PF, "FPR": PF, "FF": GF}],
		["a Wing who is a Goal sneak second", {"FPL": [WG, GS]}, {"FPL": GS}],
		["five backs", {"FB": [KD], "CB": [IC], "BPL": [LD], "HBFL": [DH], "HBFR": [DI]}, {"FB": KD, "CB": IC, "BPL": LD, "HBFL": DH, "HBFR": DI}],
		["two Key defenders, one an Interceptor second", {"FB": [KD], "CB": [KD, IC]}, {"FB": KD, "CB": IC}],
		["a Wing in the back line and a mid in the forward line", {"HBFL": [WG], "FPL": [IN, DH]}, {"HBFL": "", "FPL": ""}],
		["a forward picked in defence", {"FB": [KF]}, {"FB": ""}],
	]:
		var sheet := {}
		for slot in c[1]:
			sheet[slot] = {"roles": c[1][slot]}
		var got: Dictionary = br.line_parts_of(sheet)
		var right := true
		for slot in c[2]:
			right = right and got[slot] == c[2][slot]
		_check(right and got.size() == 12, "%s: %s" % [c[0], str(got)])
	var util: Dictionary = br.line_parts_of({"HFF": {"roles": [DI, "Utility"], "utility": ["DEF", "FWD"]}, "FPL": {"utility": ["FWD"]},
			"FB": {"roles": [PM, "Utility"], "utility": ["DEF", "FWD"]}, "FPR": {"roles": [WG, "Utility"], "utility": ["MID"]}})
	_check(util["HFF"] == GF and util["FPL"] == "" and util["FB"] == "" and util["FPR"] == "",
			"a utility with the forward line is a General forward there; with no roles, at the back, or without that line, he has no part: %s" % str(util))


## Every club's own forwards and backs play a role of their own from the game's list, and the
## director's own examples play theirs.
func _test_the_games_own_forwards_and_backs() -> void:
	var d = _d()
	var bp = _cls("BrainPlayer")
	var br = _cls("BrainRoles")
	if d == null or bp == null or br == null:
		return
	var known := {"Jesse Hogan": KF, "Bayley Fritsch": GF, "Lachie Schultz": PF, "Tom Papley": GS, "Jacob Weitering": KD,
			"Jordan Clark": DH, "Jake Lever": IC, "Blake Hardwick": LD, "Jake Bowey": DI, "Alex Neal-Bullen": HH}
	var seen: Array = []
	var bare: Array = []
	for key: String in GameDB.clubs:
		if not GameDB.club_list(key).any(func(p): return not (p.get("roles", []) as Array).is_empty()):
			continue
		var squad := Squad.new(key, GameDB.club_list(key), true, key)
		var sheet := _sheet(FormationView.assign(squad.ground, squad.bench))
		var minds: Array = bp.both_sides(d, FormationView.assign(squad.ground, squad.bench), super._sides()[1])
		for line in [br.FORWARD_PARTS, br.BACK_PARTS]:
			for slot in (BrainCentreSetup.FORWARDS if line == br.FORWARD_PARTS else BrainCentreSetup.BACKS):
				var man: Dictionary = sheet[slot]
				var plays: String = minds[_slot_index(slot)]._part
				var own: Array = (man["roles"] as Array).filter(func(r): return (line as Array).has(r))
				var who := "%s %s" % [man["first"], man["last"]]
				var lent: bool = own.is_empty() and line == br.FORWARD_PARTS and (man.get("utility", []) as Array).has("FWD")
				_check(own.has(plays) or (lent and plays == GF) or (own.is_empty() and not lent and plays == ""),
						"%s (%s) at %s plays %s, of his own %s" % [who, key, slot, plays, str(man["roles"])])
				if plays == "":
					bare.append("%s %s" % [key, who])
				if known.has(who) and (own.size() == 1 or plays == known[who]):
					seen.append(who)
					_check(plays == known[who], "%s plays %s" % [who, plays])
	print("  his examples who are picked in that line and play that role: %s; picked with no role of the line: %s" % [", ".join(PackedStringArray(seen)), str(bare)])
	_check(seen.size() >= 7, "most of his ten examples were there to look at: %s" % str(seen))


## "Hogan (Key): leads hard at the kicker, and turns back for one over the top if his man
## beats him": flat out at the ball once his side has it or is first to it, never before the
## hit or while the other side is first to it; with his man in front of him or out of room he
## turns for goal and keeps going.
func _test_a_key_forward_leads_and_turns_back() -> void:
	for side in [1, -1]:
		var two := _with_lines(side, {"FF": [KF]})
		var far := {"FF": Vector2(60.0, 0.0), "v FB": Vector2(61.0, 0.0), "C": Vector2(0.0, 0.0), "v C": Vector2(-3.0, 0.0)}
		var leads := _does(side, "FF", "C", far, two)
		_check(str(leads["job"]) == "lead" and _to(side, leads).distance_to(Vector2.ZERO) < PLACE_EPS,
				"his man behind him, he leads at the man with it: %s" % str(leads))
		_check(str(_does(side, "FF", Vector2(0.5, 0.0), far, two)["job"]) == "lead", "his side first to it on the ground, he leads already")
		var theirs := far.merged({"C": Vector2(-9.0, 0.0), "v C": Vector2(1.0, 0.0)}, true)
		var waits := _does(side, "FF", Vector2(0.5, 0.0), theirs, two)
		_check(str(waits["job"]) == "" and _to(side, waits).distance_to(far["FF"]) < PLACE_EPS, "theirs first to it, he holds his place: %s" % str(waits))
		_check(str(_does(side, "FF", "v C", theirs, two)["job"]) == "man", "theirs has it: he minds his man")
		var short := _does(side, "FF", "C", far.merged({"FF": Vector2(14.0, 0.0)}, true), two)
		_check(_to(side, short).x > 70.0, "14 m off it he is out of room and turns for goal: %s" % str(short))
		for c in [["in front of him, 1 m off", Vector2(59.0, 0.5), true], ["in front but 2.5 m off", Vector2(57.5, 0.0), false]]:
			var w = _scene(two, _placed(side, far.merged({"v FB": c[1]}, true)))
			if w == null:
				return
			_hand_ball(w, _man(side, "C"))
			var k := _man(side, "FF")
			var first: Dictionary = w._minds[k].think(k, w.view(k), w.ground, _dice())
			_check((_to(side, first).x > 70.0) == c[2], "his man %s: he %s: %s" % [c[0], "turns back for goal" if c[2] else "leads", str(first)])
			if c[2]:
				w.men[_man(side, "v FB")]["move"].pos = Vector2(40.0, -40.0) * float(side)
				_check(_to(side, _again(w, k)).x > 70.0, "once he has turned he keeps going for goal")
				# Theirs gets it and loses it: that lead is over, and the next one starts afresh.
				_hand_ball(w, _man(side, "v C"))
				_again(w, k)
				_hand_ball(w, _man(side, "C"))
				_check(_to(side, _again(w, k)).distance_to(Vector2.ZERO) < PLACE_EPS, "ours wins it back: he leads at it again")
		var w2 = _whole(_world(_players(two), WORLD_SEED, null, two), "before the hit")
		if w2 == null:
			return
		_stand(w2, _placed(side, far))
		w2.happen("throwup")
		var k2 := _man(side, "FF")
		var early: Dictionary = w2._minds[k2].think(k2, w2.view(k2), w2.ground, _dice())
		_check(_to(side, early).distance_to(far["FF"]) < PLACE_EPS, "until the ball is hit he holds his place: %s" % str(early))


## "Fritsch (General): leads into the space Hogan leaves": to where the nearest Key forward
## stood at the hit, however far he has gone since; with none he leads as one.
func _test_a_general_forward_leads_into_the_space() -> void:
	for side in [1, -1]:
		var there := {"FF": Vector2(60.0, 0.0), "HFF": Vector2(40.0, -25.0), "HFFR": Vector2(52.0, 18.0), "C": Vector2(0.0, 0.0), "v C": Vector2(-3.0, 0.0)}
		var two := _with_lines(side, {"FF": [KF], "HFF": [KF], "HFFR": [GF]})
		var w = _scene(two, _placed(side, there))
		if w == null:
			return
		_hand_ball(w, _man(side, "C"))
		var k := _man(side, "HFFR")
		var goes: Dictionary = w._minds[k].think(k, w.view(k), w.ground, _dice())
		_check(str(goes["job"]) == "lead" and _to(side, goes).distance_to(there["FF"]) < PLACE_EPS, "he goes for where the nearer Key forward stands: %s" % str(goes))
		w.men[_man(side, "FF")]["move"].pos = Vector2(35.0, 0.0) * float(side)
		_check(_to(side, _again(w, k)).distance_to(there["FF"]) < PLACE_EPS, "that man gone 25 m up the ground, he still goes into the space he left")
		var alone := _does(side, "HFFR", "C", there, _with_lines(side, {"HFFR": [GF]}))
		_check(str(alone["job"]) == "lead" and _to(side, alone).distance_to(Vector2.ZERO) < PLACE_EPS, "no Key forward in the side: he leads at the ball himself: %s" % str(alone))


## "Neal-Bullen (High half): runs up the ground as soon as the ball is hit, to be the short
## kick": whoever is first to it, to where the shortest kick that can be marked, and an arm,
## finds him with nobody within 2 m.
func _test_a_high_half_forward_comes_up_to_be_the_short_kick() -> void:
	var d = _d()
	if d == null:
		return
	var off: float = d.need("kick_mark_least_m") + d.need("gather_reach")
	for side in [1, -1]:
		var two := _with_lines(side, {"HFFL": [HH]})
		var ball := Vector2(0.5, 0.0)
		var there := {"HFFL": Vector2(45.0, 0.0), "C": Vector2(-9.0, 0.0), "v C": Vector2(1.0, 0.0)}
		var up := _does(side, "HFFL", ball, there, two)
		_check(str(up["job"]) == "lead" and _to(side, up).distance_to(ball + Vector2(off, 0.0)) < 0.01,
				"theirs first to it, he is off up the ground all the same, to %.1f m from the ball: %s" % [off, str(up)])
		var shut := there.merged({"v HBFR": Vector2(0.5 + off, 0.5)})
		var round := _does(side, "HFFL", ball, shut, two)
		_check(_to(side, round).distance_to(shut["v HBFR"]) >= 2.0 and absf(_to(side, round).distance_to(ball) - off) < 0.01
				and _to(side, round).distance_to(shut["v HBFR"]) < 5.0,
				"a man standing there, he finds the clear beside him: %s" % str(round))
		_check(str(_does(side, "HFFL", "v C", there, two)["job"]) == "man", "theirs has it: he gets back to his man")


## "Schultz (Pressure): heads for whoever is about to get it for them": the opponent first to
## a loose ball, the one nearest our man with it, the man with it. Of two the nearer goes.
func _test_a_pressure_forward_goes_at_whoever_is_getting_it() -> void:
	for side in [1, -1]:
		var two := _with_lines(side, {"FPL": [PF], "FPR": [PF]})
		var there := {"FPL": Vector2(45.0, -10.0), "FPR": Vector2(60.0, 10.0), "C": Vector2(0.0, 0.0), "v C": Vector2(6.0, 0.0), "v IL": Vector2(2.5, 2.0)}
		for c in [["ours has it", "C", there["v IL"]], ["theirs has it", "v C", there["v C"]]]:
			var near := _does(side, "FPL", c[1], there, two)
			_check(str(near["job"]) == "press" and _to(side, near).distance_to(c[2]) < PLACE_EPS, "%s: he goes at their man: %s" % [c[0], str(near)])
			_check(str(_does(side, "FPR", c[1], there, two)["job"]) == "man", "%s: the other Pressure forward, further off, stays with his man" % c[0])
		var loose := _does(side, "FPL", Vector2(4.5, 0.0), there, two)
		_check(str(loose["job"]) == "press" and _to(side, loose).distance_to(Vector2(4.5, 0.0)) < 1.0,
				"loose: he goes to where their first man gets it: %s" % str(loose))


## "Papley (Goal sneak): stays near goal, then gets to the front of the pack": no further from
## goal than he was, in front of it on the ball's line.
func _test_a_goal_sneak_stays_in_front_of_goal() -> void:
	var g = _ground(WORLD_GROUND)
	if g == null:
		return
	var goal: Vector2 = g.goal_centre(1)
	for side in [1, -1]:
		var two := _with_lines(side, {"FPR": [GS]})
		for ball in [Vector2(5.0, 20.0), Vector2(0.0, -18.0)]:
			var there := {"FPR": Vector2(58.0, -14.0), "C": ball, "v C": ball + Vector2(-4.0, 0.0)}
			var far: float = goal.distance_to(there["FPR"])
			var out := _does(side, "FPR", "C", there, two)
			var off := _to(side, out) - goal
			_check(str(out["job"]) == "crumb" and absf(off.length() - far) < 0.01 and absf(off.angle_to(ball - goal)) < 0.001,
					"the ball at %s, he is in front of goal on its line, %.1f m out as he was: %s" % [str(ball), far, str(out)])


## "Weitering (Key): goal side of his man, and runs with him on the lead. Hardwick (Lockdown
## small): right on his man, wherever he goes": an arm's reach goal side of him, and touching
## him, whoever has the ball.
func _test_key_and_lockdown_defenders_stay_on_their_men() -> void:
	var d = _d()
	var g = _ground(WORLD_GROUND)
	var bp = _cls("BrainPlayer")
	if d == null or g == null or bp == null:
		return
	var his_slot := "v " + str(bp.opposites()["BPL"])
	for side in [1, -1]:
		for role in [KD, LD]:
			var two := _with_lines(side, {"BPL": [role]})
			var there := {"BPL": Vector2(-57.0, 8.0), his_slot: Vector2(-55.0, 6.0), "C": Vector2(3.0, 0.0), "v C": Vector2(-2.0, 0.0)}
			for holder in ["C", "v C", Vector2(1.0, 0.0)]:
				var out := _does(side, "BPL", holder, there, two)
				var off := _to(side, out) - (there[his_slot] as Vector2)
				var want: Vector2 = (g.goal_centre(-1) - there[his_slot]) if role == KD else (there["BPL"] - there[his_slot])
				var far: float = d.need("gather_reach") if role == KD else 2.0 * d.need("radius_m")
				_check(str(out["job"]) == "man" and absf(off.length() - far) < 0.001 and absf(off.angle_to(want)) < 0.001,
						"%s, the ball with %s: %.2f m off his man, %s" % [role, str(holder), far, str(out)])
		# Before the hit all five are with their men, whatever comes after.
		for role in [KD, LD, IC, DH, DI]:
			var lined := _with_lines(side, {"BPL": [role]})
			var w0 = _whole(_world(_players(lined), WORLD_SEED, null, lined), "before the hit")
			if w0 == null:
				return
			_stand(w0, _placed(side, {"BPL": Vector2(-57.0, 8.0), his_slot: Vector2(-55.0, 6.0)}))
			w0.happen("throwup")
			var b := _man(side, "BPL")
			var early: Dictionary = w0._minds[b].think(b, w0.view(b), w0.ground, _dice())
			_check(str(early["job"]) == "man" and _to(side, early).distance_to(Vector2(-55.0, 6.0)) < 1.0, "%s, before the hit: %s" % [role, str(early)])
		# On his man as he runs, beside him and never in his road.
		for c in [["straight at him", Vector2(-6.0, 6.0), 90.0], ["away from him", Vector2(6.0, -6.0), 180.0], ["past his shoulder", Vector2(-6.0, 4.0), 90.0]]:
			var two := _with_lines(side, {"BPL": [LD]})
			var w = _scene(two, _placed(side, {"BPL": Vector2(-57.0, 8.0), his_slot: Vector2(-55.0, 6.0), "C": Vector2(3.0, 0.0), "v C": Vector2(-2.0, 0.0)}))
			if w == null:
				return
			w.men[_man(side, his_slot)]["move"].vel = (c[1] as Vector2) * float(side)
			_hand_ball(w, _man(side, "v C"))
			var k := _man(side, "BPL")
			var out: Dictionary = w._minds[k].think(k, w.view(k), w.ground, _dice())
			var off := _to(side, out) - Vector2(-55.0, 6.0)
			var round: float = absf(rad_to_deg(off.angle_to(c[1])))
			_check(absf(off.length() - 2.0 * d.need("radius_m")) < 0.001 and absf(round - float(c[2])) < 0.1,
					"his man running %s, he is on him %.0f degrees round from the way he runs: %s" % [c[0], round, str(out)])
			_check(c[0] != "past his shoulder" or off.dot(Vector2(-57.0, 8.0) - Vector2(-55.0, 6.0)) > 0.0, "at the shoulder he is nearer, not across his man: %s" % str(out))


## "Lever (Interceptor): once they have the ball, drops off his man into the line of the
## kick": the nearest place to him between the man with it and goal where a kick of his can be
## marked. Not before they have it, not for long once ours has; their handball to one another
## does not turn him round; of two the nearer goes.
func _test_an_interceptor_gets_into_the_line_of_the_kick() -> void:
	var d = _d()
	if d == null:
		return
	for side in [1, -1]:
		var two := _with_lines(side, {"CB": [IC], "HBFL": [IC]})
		var there := {"CB": Vector2(-30.0, 10.0), "HBFL": Vector2(-30.0, -30.0), "v C": Vector2(0.0, 0.0), "v IL": Vector2(4.0, 3.0), "C": Vector2(9.0, 0.0)}
		var out := _does(side, "CB", "v C", there, two)
		_check(str(out["job"]) == "intercept" and _to(side, out).distance_to(Vector2(-30.0, 0.0)) < 0.01, "he drops straight into the line: %s" % str(out))
		_check(str(_does(side, "HBFL", "v C", there, two)["job"]) == "man", "the other Interceptor, further from it, stays with his man")
		var close := _does(side, "CB", "v C", there.merged({"CB": Vector2(-6.0, 5.0), "IR": Vector2(-2.0, -2.0)}, true), two)
		_check(_to(side, close).distance_to(Vector2(-d.need("kick_mark_least_m"), 0.0)) < 0.01, "close in, he gets back to where a kick can be marked: %s" % str(close))
		var deep := _does(side, "CB", "v C", there.merged({"CB": Vector2(-74.0, 4.0)}, true), two)
		var kicks: float = _players(two)[_man(side, "v C")]._range
		_check(absf(_to(side, deep).length() - minf(kicks, 80.0)) < 0.01 and kicks < 70.0, "deep, he comes up to as far as that man can kick, %.1f m: %s" % [kicks, str(deep)])
		_check(str(_does(side, "CB", "C", there, two)["job"]) == "man", "ours has it: he is with his man")
		_check(str(_does(side, "CB", Vector2(1.0, 0.0), there, two)["job"]) == "man", "nobody has had it yet: he is with his man")
		for c in [["to their own man", Vector2(3.0, 2.0), "intercept"], ["to one of ours", Vector2(8.5, 0.0), "man"]]:
			var w = _scene(two, _placed(side, there))
			if w == null:
				return
			_hand_ball(w, _man(side, "v C"))
			var k := _man(side, "CB")
			w._minds[k].think(k, w.view(k), w.ground, _dice())
			w.ball.roll((c[1] as Vector2) * float(side), Vector2(0.01, 0.0))
			_check(str(_again(w, k)["job"]) == c[2], "the ball comes loose %s: he is at %s" % [c[0], c[2]])


## "Clark (Dashing half back): once his side has it, runs forward for the handball. Bowey
## (Distributor): once his side has it, finds space behind the ball to take a short one and
## pick out a target".
func _test_dashing_half_backs_and_distributors_join_in() -> void:
	var d = _d()
	if d == null:
		return
	var hand: float = d.need("handball_most_at_m")
	for side in [1, -1]:
		var two := _with_lines(side, {"HBFL": [DH], "HBFR": [DI], "BPR": [DH]})
		var there := {"HBFL": Vector2(-35.0, -12.0), "HBFR": Vector2(-32.0, 12.0), "BPR": Vector2(-55.0, 12.0),
				"C": Vector2(0.0, 0.0), "v C": Vector2(4.0, 1.0)}
		var up := _does(side, "HBFL", "C", there, two)
		_check(str(up["job"]) == "support" and _to(side, up).distance_to(Vector2.ZERO) < PLACE_EPS, "he runs up to the man with it: %s" % str(up))
		_check(str(_does(side, "BPR", "C", there, two)["job"]) == "man", "the other Dashing half back, further off, stays with his man")
		var past := _does(side, "HBFL", "C", there.merged({"HBFL": Vector2(-6.0, -5.0)}, true), two)
		_check(str(past["job"]) == "support" and _to(side, past).x > 30.0, "within a handball of him he is off at goal past him: %s" % str(past))
		_check(str(_does(side, "HBFL", "v C", there, two)["job"]) == "man", "theirs has it: he is with his man")
		for shut in [false, true]:
			var spots := there.merged({"v IL": Vector2(-9.0, 3.5)}) if shut else there
			var short := _does(side, "HBFR", "C", spots, two)
			var at := _to(side, short)
			_check(str(short["job"]) == "support" and absf(at.length() - hand) < 0.01 and at.x < -0.5 * hand
					and (not shut or at.distance_to(spots["v IL"]) >= 2.0), "the Distributor is a handball behind it, in the clear: %s" % str(short))
		# With it, and nobody near him.
		var on := {"HBFR": Vector2(-8.0, 0.0), "FF": Vector2(25.0, 0.0), "v FB": Vector2(30.0, 0.0)}
		for role in [DI, LD]:
			var out := _does(side, "HBFR", "HBFR", on, _with_lines(side, {"HBFR": [role]}))
			_check(str(out["ball"]) == ("kick" if role == DI else "run") and (role == LD or int(out["to"]) == _man(side, "FF")),
					"%s, nobody near him and a man to kick to: %s" % [role, str(out)])


## Whatever his role, a forward goes at a loose ball when he is the first of his side to it and
## a back only when he is the first of everybody; and the nearest man of a side goes at an
## opponent who has it.
func _test_which_forwards_and_backs_go_at_it() -> void:
	for side in [1, -1]:
		for c in [["HBFL", [KD, LD, IC, DH, DI], Vector2(-30.0, 0.0), "v HFF", false], ["FF", [KF, GF, HH, PF, GS], Vector2(30.0, 0.0), "v CB", true]]:
			var at: Vector2 = c[2]
			for role in c[1]:
				var two := _with_lines(side, {c[0]: [role]})
				var beaten := {c[0]: at + Vector2(0.0, 4.0), c[3]: at + Vector2(0.0, -1.5)}
				var first := {c[0]: at + Vector2(0.0, 4.0), c[3]: at + Vector2(0.0, -9.0)}
				_check((str(_does(side, c[0], at, beaten, two)["job"]) == "contest") == c[4],
						"%s, an opponent first to it and he the first of his side: he %s" % [role, "goes at it" if c[4] else "stays with his man"])
				_check(str(_does(side, c[0], at, first, two)["job"]) == "contest", "%s, first of everybody: he goes at it" % role)
				var mate := beaten.merged({"IL": at + Vector2(3.0, 0.0)})
				_check(str(_does(side, c[0], at, mate, two)["job"]) != "contest", "%s, a team-mate nearer it: he leaves it to him" % role)
				var held := {c[0]: at + Vector2(0.0, 3.0), c[3]: at}
				var goes := _does(side, c[0], c[3], held, two)
				_check(str(goes["job"]) == "press" and _to(side, goes).distance_to(at) < PLACE_EPS, "%s, nearest to an opponent with it: he goes at him: %s" % [role, str(goes)])
				# A Pressure forward goes all the same: that is his job.
				_check(str(_does(side, c[0], c[3], held.merged({"IL": at + Vector2(2.0, 0.0)}), two)["job"]) == ("press" if role == PF else "man")
						or role == IC, "%s, a team-mate nearer him: he is with his own man" % role)


## Like the mids: until somebody has had it since the throw a ruck beside the ball counts for
## nothing to a forward or a back, and after that he is a man like any other. Both sides.
func _test_no_forward_or_back_counts_on_a_ruck_in_the_air() -> void:
	for side in [1, -1]:
		for c in [["FF", KF, "v RUCK", {"IL": Vector2(0.0, 4.0)}, "lead", "", "their ruck beside it and a team-mate next"],
				["HBFL", KD, "RUCK", {"HBFL": Vector2(0.0, 4.0)}, "contest", "man", "his own ruck beside it and he is next"]]:
			var two := _with_lines(side, {c[0]: [c[1]]})
			var there: Dictionary = {c[2]: Vector2(1.2, 0.0)}.merged(c[3])
			for had in [false, true]:
				var w = _scene(two, _placed(side, there))
				if w == null:
					return
				if had:
					w.happen("gather", _man(side, "v IR"))
				w.ball.roll(Vector2.ZERO, Vector2(0.01, 0.0))
				var k := _man(side, c[0])
				var out: Dictionary = w._minds[k].think(k, w.view(k), w.ground, _dice())
				_check(str(out["job"]) == (c[5] if had else c[4]), "%s, %s, %s had it: %s" % [
						c[1], c[6], "somebody has" if had else "nobody has", str(out)])


## Gap S-avoidance, for a man with a job to run: somebody standing in his path is gone round,
## on the side he is nearer already, and nobody else moves his line.
func _test_he_goes_round_a_man_in_his_way() -> void:
	for side in [1, -1]:
		var two := _with_lines(side, {"FF": [KF]})
		for c in [["in his way", Vector2(58.5, 0.1), true], ["a metre to the side", Vector2(58.5, 1.0), false], ["behind him", Vector2(61.5, 0.0), false]]:
			var there := {"FF": Vector2(60.0, 0.0), "FPL": c[1], "C": Vector2(0.0, 0.0), "v C": Vector2(-3.0, 0.0)}
			var out := _does(side, "FF", "C", there, two)
			var way := (_to(side, out) - (there["FF"] as Vector2)).normalized()
			var clear: float = absf(way.cross((c[1] as Vector2) - there["FF"]))
			_check(str(out["job"]) == "lead" and way.x < -0.8 and (way.y < -0.2 if c[2] else absf(way.y) < 0.001) and (clear > 0.4 or not c[2]),
					"a man of his own %s: he passes %.2f m from him, %s" % [c[0], clear, str(out)])


## A kick goes to where a running man will be as it comes down, and he is open only if
## nobody will be within 2 m of that place.
func _test_the_kick_goes_where_the_man_is_running() -> void:
	var bb = _cls("BrainBall")
	var d = _d()
	if bb == null or d == null:
		return
	for side in [1, -1]:
		var two := _with_lines(side, {"HBFR": [DI]})
		var there := {"HBFR": Vector2(0.0, 0.0), "FF": Vector2(42.0, 5.0)}
		var run := Vector2(-7.0, 0.0)
		var at := Vector2.ZERO
		var secs := 0.0
		for c in [["running at him", {}, true], ["his man 3 m behind at the same pace", {"v FB": Vector2(45.0, 5.0)}, true],
				["an opponent waiting where it comes down", {}, false], ["one who will have run there by then", {}, false],
				["one standing there now who will have run off", {}, true]]:
			var all := there.merged(c[1])
			var his := Vector2.ZERO
			if c[0].begins_with("one"):
				his = Vector2(0.0, 7.0)
			if at != Vector2.ZERO and (c[1] as Dictionary).is_empty():
				all["v CB"] = at + Vector2(-1.0, 0.0) - his * (secs if not c[2] else 0.0)
			var w = _scene(two, _placed(side, all))
			if w == null:
				return
			for slot in ["FF"] + (c[1] as Dictionary).keys():
				w.men[_man(side, slot)]["move"].vel = run * float(side)
			w.men[_man(side, "v CB")]["move"].vel = his * float(side)
			var k := _man(side, "HBFR")
			_hand_ball(w, k)
			var out: Dictionary = w._minds[k].think(k, w.view(k), w.ground, _dice())
			if not c[2]:
				_check(int(out.get("to", -1)) != _man(side, "FF"), "%s: he is not open, the kick goes to another man: %s" % [c[0], str(out)])
				continue
			at = (out["at"] as Vector2) * float(side) if out.get("ball") == "kick" else Vector2.ZERO
			secs = bb.kick_secs(at.length(), 0.0, bb.kick_adds(at.length(), bb.kick_boot(d)), bb.kick_air(d), d.need("gravity_mps2"))
			var ran := at.distance_to(there["FF"]) / run.length()
			_check(int(out.get("to", -1)) == _man(side, "FF") and absf(at.y - 5.0) < 0.01 and at.x < 36.0 and absf(ran - secs) < 0.1,
					"%s: it comes down %.1f m off in %.2f s, and he is there in %.2f s: %s" % [c[0], at.length(), secs, ran, str(out)])


## A handball carries about 11 m flat out: a man further off than that gets none, however fast
## he is running in.
func _test_a_handball_goes_no_further_than_one_carries() -> void:
	var bb = _cls("BrainBall")
	var d = _d()
	if bb == null or d == null:
		return
	var most: float = d.need("handball_most_mps")
	var g: float = d.need("gravity_mps2")
	var far := most * most / g
	_check(far > 10.0 and far < 12.0, "the hardest handball carries %.1f m" % far)
	for c in [[far - 0.1, 8.0, true], [far + 0.1, 8.0, false], [20.0, 8.0, false], [far - 0.1, 0.0, true]]:
		var out: Vector3 = bb.handball_velocity(Vector2.ZERO, Vector2(c[0], 0.0), Vector2(-float(c[1]), 0.0), 0.0, most, g)
		_check((out != Vector3.ZERO) == c[2], "a man %.1f m off running in at %.0f m/s %s" % [c[0], c[1], "can be handballed to" if c[2] else "is too far"])


## The same man in the same jumper, only his role changed, ends up somewhere else by the first
## kick or 4 s after the hit: at full forward as each type of forward, and at half-back as each
## type of back. Not in every ball-up: some pairs part only when one side or the other wins it.
## A Dashing half back and a Distributor both start by running up to the ball from 40 m off and
## part a handball from it, mostly after the first kick: told, and not asked for, here
## (_test_dashing_half_backs_and_distributors_join_in has where they part).
func _test_forwards_and_backs_play_each_role_differently() -> void:
	for c in [["FF", [KF, GF, HH, PF, GS]], ["HBFL", [KD, LD, IC, DH, DI]]]:
		for side in [1, -1]:
			var gaps := {}
			for s in LINE_BALL_UPS:
				var ran := {}
				for role in c[1]:
					var all := (HOME_ROLES if side == 1 else AWAY_ROLES).duplicate()
					for slot in (BrainCentreSetup.FORWARDS if c[0] == "FF" else BrainCentreSetup.BACKS):
						all[slot] = []
					all["HFF"] = [KF] if c[0] == "FF" else all["HFF"]
					all[c[0]] = [role]
					var two := _with_lines(side, all, AWAY_ROLES if side == 1 else HOME_ROLES)
					var w = _whole(_world(_players(two), RUCK_SEED + s, null, two, WORLD_GROUND, true), "one man, five roles")
					if w == null:
						return
					var n := 0
					while w.ruck_contest.result == "" and n < RUCK_MAX_STEPS and w.ok():
						w.step()
						n += 1
					for i in 160:
						w.step()
					ran[role] = w.men[_man(side, c[0])]["move"].pos
				for a in (c[1] as Array).size():
					for b in a:
						var key := "%s and %s" % [c[1][b], c[1][a]]
						gaps[key] = gaps.get(key, []) + [(ran[c[1][a]] as Vector2).distance_to(ran[c[1][b]])]
			var said: Array = []
			var most := INF
			for key in gaps:
				var v: float = (gaps[key] as Array).max()
				said.append("%s %.1f (%d of %d)" % [key, v, (gaps[key] as Array).filter(func(x): return x > 1.0).size(), LINE_BALL_UPS])
				if key != "%s and %s" % [DH, DI]:
					most = minf(most, v)
			print("  %s, %s, the furthest apart two roles put him in m, and in how many over 1 m: %s" % [c[0], "home" if side == 1 else "away", ", ".join(PackedStringArray(said))])
			_check(most > 1.0, "each pair of roles at %s ends over a metre apart: %.2f" % [c[0], most])
