extends "res://tests/brain_kit.gd"
## The players' brain at a centre ball-up (TODO row 232): men at the ball together. Who gets there
## first, a ball two or three reach at once, the tackle and its one go, holding the ball, solid bodies
## that meet and slide round each other, and every ball-up coming to an end. The shared kit is
## tests/brain_kit.gd.
## Run through tests/run_brain_contest_tests.gd.
## Seeded by design: every ball-up draws from a RandomNumberGenerator seeded per test; no match,
## season or draft is played.

## Solid bodies (DIR-2026-12-13-SOLID): how far inside 0.44 m two men may still
## read, the millimetre BrainBodies stops at and rounding. Test-only numerical
## setting, not football.
const SOLID_EPS := 0.0012
const SOLID_SEEDS := 60
const SOLID_SETUPS := 2000
const PACK_TRIES := 300
const DEAD_HEATS := 200
const DEAD_HEAT_BAND := [72, 128]
## Ball-ups played to their end, and how long each may take, in steps (30 s).
const HOLDER_SEEDS := 60
const HOLDER_STEPS := 1200


func run() -> void:
	failures.clear()
	checks = 0
	_t("_test_dead_heat_favours_nobody")
	_t("_test_a_shared_ball_goes_by_contested_ball")
	_t("_test_only_men_who_reach_it_share_it")
	_t("_test_a_tackle_goes_by_pressure_against_strength")
	_t("_test_a_tackler_reacts_then_has_one_go")
	_t("_test_who_gets_there_first")
	_t("_test_a_tackler_and_the_man_he_has_pull_up_together")
	_t("_test_a_man_caught_bouncing_it_is_penalised")
	_t("_test_a_man_run_into_loses_his_bounce")
	_t("_test_holding_the_ball")
	_t("_test_every_ball_up_comes_to_an_end")
	_t("_test_ball_won_by_the_men_at_it")
	_t("_test_two_men_meet_shoulder_to_shoulder")
	_t("_test_a_man_running_past_slides_round")
	_t("_test_a_pack_parts_the_same_in_any_order")
	_t("_test_nobody_inside_anybody_at_the_ball_up")
	_t("_test_nobody_starts_inside_anybody")
	print(Ran.line("Brain contest", self))


## Two men of the same rating the same distance from the same ball in the same
## step: neither side may gain by being listed first (the lower number used to
## take every one).
func _test_dead_heat_favours_nobody() -> void:
	var even := func(p): (p["attr"] as Dictionary)["contested_ball"] = 70
	var two := _sides()
	two = [_with_change(two[0], "C", even), _with_change(two[1], "C", even)]
	var home := 0
	var away := 0
	for s in DEAD_HEATS:
		var w = _whole(_world(PlanMind.new(), WORLD_SEED + s, null, two), "the dead heat")
		if w == null:
			return
		var at := Vector2(0.0, 0.0)
		(w.men[6]["move"]).pos = at + Vector2(-0.5, 0.0)
		(w.men[18 + 6]["move"]).pos = at + Vector2(0.5, 0.0)
		for k in [6, 24]:
			(w.men[k]["move"]).set_target((w.men[k]["move"]).pos)
		w.ball.roll(at, Vector2.ZERO)
		w.step()
		if int(w.ball.holder) == 6:
			home += 1
		elif int(w.ball.holder) == 24:
			away += 1
	_check(home + away == DEAD_HEATS and home >= DEAD_HEAT_BAND[0] and home <= DEAD_HEAT_BAND[1],
			"a dead heat is a coin toss: home took %d and away %d of %d" % [home, away, DEAD_HEATS])


## Two or three men at the ball in the same step: each man's chance is his
## Contested ball rating's share of theirs, wherever each stands round it,
## whichever side he is on and whoever is listed first (DIR-2026-12-13-PACK,
## "A. Contested ball (Recommended)"; the example he was shown, 72, 69 and 90, is
## here). Four share it the same way as a stand-in (body.json shared_ball).
func _test_a_shared_ball_goes_by_contested_ball() -> void:
	var left := Vector2(-0.5, 0.0)
	var right := Vector2(0.5, 0.0)
	var cases := [
		["the better man at home", [[6, left, 90, 0], [24, right, 60, 0]]],
		["the better man away", [[6, left, 50, 0], [24, right, 75, 0]]],
		["the better man much further off", [[6, Vector2(-0.8, 0.0), 90, 0], [24, Vector2(0.02, 0.0), 60, 0]]],
		["the better man much nearer", [[6, Vector2(-0.02, 0.0), 90, 0], [24, Vector2(0.8, 0.0), 60, 0]]],
		["two of the same side", [[7, left, 40, 0], [8, right, 80, 0]]],
		["the example he was shown: McCluggage, Ashcroft and Serong",
				[[7, left, 72, 0], [8, Vector2(0.0, 0.7), 69, 0], [24, right, 90, 0]]],
		["two away men on one at home",
				[[6, left, 60, 0], [25, Vector2(0.0, 0.7), 90, 0], [26, right, 45, 0]]],
		["the lowest rating in the league on the highest", [[6, left, 13, 0], [24, right, 93, 0]]],
		["four men, the stand-in",
				[[6, left, 40, 0], [8, Vector2(0.0, 0.7), 60, 0], [24, right, 80, 0], [26, Vector2(0.0, -0.7), 20, 0]]],
		["a ball in the air all three can reach",
				[[6, left, 30, 185], [8, Vector2(0.0, 0.7), 60, 185], [24, right, 90, 185]], 1.75],
	]
	for c in cases:
		var got := _shared(c[1], c[2] if (c as Array).size() > 2 else 0.0)
		if got.is_empty():
			return
		var all := 0.0
		for t in c[1]:
			all += float(t[2])
		var bad := ""
		var says: Array = []
		var counted := 0
		for t in c[1]:
			var share := float(t[2]) / all
			var took := int((got["won"] as Dictionary).get(int(t[0]), 0))
			counted += took
			says.append("%d of %d, his share %.0f" % [took, PACK_BALLS, share * PACK_BALLS])
			if absf(took - share * PACK_BALLS) > PACK_SPREADS * sqrt(PACK_BALLS * share * (1.0 - share)):
				bad = "man %d" % int(t[0])
		_check(bad == "" and counted == PACK_BALLS and int(got["packs"]) == PACK_BALLS,
				"%s: %s; %d counted as shared %s" % [c[0], ", ".join(says), int(got["packs"]), bad])


## Only men whose hands can reach it have a share: a better man a few cm short
## of it, or too short for a high ball, gets nothing, and a man there by himself
## takes it however low his rating, with no roll of the dice.
func _test_only_men_who_reach_it_share_it() -> void:
	var d = _d()
	if d == null:
		return
	var arm := float(d.number("gather_reach"))
	var ratio := float(d.number("ruck_standing_reach_ratio"))
	var cases := [
		["a better man 2 cm short of it", [[6, Vector2(-0.5, 0.0), 1, 0], [24, Vector2(arm + 0.02, 0.0), 99, 0]], 0.0],
		["a better man too short for a high ball",
				[[6, Vector2(-0.5, 0.0), 1, 200], [24, Vector2(0.5, 0.0), 99, 170]], ratio * 1.85],
	]
	for c in cases:
		var got := _shared(c[1], c[2])
		if got.is_empty():
			return
		_check(int((got["won"] as Dictionary).get(6, 0)) == PACK_BALLS and int(got["packs"]) == 0 and int(got["rolled"]) == 0,
				"%s gets none of %d: %s, %d shared, %d used the dice" % [c[0], PACK_BALLS, str(got["won"]), int(got["packs"]),
				int(got["rolled"])])


## Each opponent within a metre of the man with the ball has a go: his Pressure's
## share of his Pressure and the man's Strength, the nearest first, and each
## further man counting half as much as the one before him (DIR-2026-12-13-TACKLE,
## "A: but tune it so its not a constant stoppage fest ... give diminishing
## returns to the second tackler's tackle contribution"; the half is the builder's
## starting figure, not his). The board's example,
## Sparrow 94 and Viney 95 on Daicos 50, is here. The man's own side and anyone
## over a metre off have none.
func _test_a_tackle_goes_by_pressure_against_strength() -> void:
	var d = _d()
	if d == null:
		return
	var next := float(d.number("tackle_next_man_share"))
	var mid := Vector2(3.0, 2.0)
	var up := mid + Vector2(0.0, 0.5)
	var down := mid + Vector2(0.0, -0.67)
	var cases := [   # [what, the holder, [man, place, Pressure, Strength] for him and each other man there]
		["the board's: Sparrow and Viney on Daicos", 24, [[24, mid, 66, 50], [6, up, 94, 63], [7, down, 95, 79]]],
		["Viney by himself on Daicos", 24, [[24, mid, 66, 50], [7, down, 95, 79]]],
		["Daicos by himself on Viney", 7, [[7, mid, 95, 79], [24, down, 66, 50]]],
		["the better tackler second", 6, [[6, mid, 50, 80], [24, up, 20, 50], [25, down, 90, 50]]],
		["the better tackler first, though listed last", 6, [[6, mid, 50, 80], [24, down, 20, 50], [25, up, 90, 50]]],
		["three on him", 24, [[24, mid, 50, 90], [6, up, 60, 50], [7, down, 70, 50], [8, mid + Vector2(0.9, 0.0), 80, 50]]],
		["a team-mate beside him and a man just over a metre off", 24,
				[[24, mid, 50, 60], [25, up, 99, 99], [6, down, 60, 50], [7, mid + Vector2(1.02, 0.0), 99, 50]]],
	]
	for c in cases:
		var holder := int(c[1])
		var there: Array = c[2]
		var w = _tackle_world(holder, there)
		if w == null:
			return
		var strength := float(there[0][3])
		var goes: Array = there.slice(1).filter(func(t): return (int(t[0]) < 18) != (holder < 18) \
				and (t[1] as Vector2).distance_to(mid) <= 1.0)
		goes.sort_custom(func(a, b): return (a[1] as Vector2).distance_to(mid) < (b[1] as Vector2).distance_to(mid))
		var by := {}
		var rolls := 0
		for n in TACKLES:
			_stand(w, there)
			w.ball.roll(Vector2(0.0, 45.0), Vector2.ZERO)
			w.step()
			_stand(w, there)
			_hand_ball(w, holder)
			w.step()
			w._held_from -= w.react_steps   # his 0.7 s is up (its own test is the next one)
			_stand(w, there)
			w.step()
			if not w.ok():
				_check(false, "%s: %s" % [c[0], _said(w)])
				return
			by[int(w.caught_by)] = int(by.get(int(w.caught_by), 0)) + 1
			rolls += (w.gone_at as Array).size()
		var free := 1.0
		var count := 1.0
		var bad := ""
		var says: Array = []
		var most_rolls := 0.0
		for t in goes:
			var share := free * count * float(t[2]) / (float(t[2]) + strength)
			most_rolls += free
			free -= share
			count *= next
			var took := int(by.get(int(t[0]), 0))
			says.append("man %d caught him %d, %.0f expected" % [int(t[0]), took, share * TACKLES])
			if absf(took - share * TACKLES) > PACK_SPREADS * sqrt(TACKLES * share * (1.0 - share)):
				bad += " man %d" % int(t[0])
		for k in by:
			if int(k) >= 0 and not goes.any(func(t): return int(t[0]) == int(k)):
				bad += " man %d had no business there" % int(k)
		if absf(rolls - most_rolls * TACKLES) > PACK_SPREADS * sqrt(TACKLES * maxf(goes.size() - 1, 0) * 0.25) + 0.5:
			bad += " %d goes, %.0f expected" % [rolls, most_rolls * TACKLES]
		_check(bad == "" and not goes.is_empty(), "%s: %s; he got away %d of %d%s" % [c[0], ", ".join(says),
				int(by.get(-1, 0)), TACKLES, bad])


## Hands go on no sooner than 0.7 s after the gather (his reaction,
## DIR-2026-12-11-REACT) however near he stood, at the moment a man arrives when he
## is later, and once only for each man; a new holder is a new tackle.
func _test_a_tackler_reacts_then_has_one_go() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var mid := Vector2(3.0, 2.0)
	var beside := mid + Vector2(0.0, 0.5)
	var never := NEXT_TO_NOTHING
	# A man beside him from the start, and one running in from 6 m.
	var there := [[24, mid, 50, 80], [6, beside, never, 50], [7, mid + Vector2(6.0, 0.0), never, 50]]
	var w = _tackle_world(24, there, {7: mid})
	if w == null:
		return
	var went := {}   # man -> the time after the gather he had his go
	var gap_then := {}
	var start := -1.0
	for n in 160:
		var had: Array = (w.gone_at as Array).duplicate()
		w.step()
		if start < 0.0:
			start = w.now()
		for k in w.gone_at:
			if not had.has(k):
				went[int(k)] = w.now() - start
				gap_then[int(k)] = (w.men[int(k)]["move"]).pos.distance_to(w.men[24]["move"].pos)
	var react := float(d.number("reaction_s"))
	_check(w.ok() and went.size() == 2 and absf(float(went.get(6, 0.0)) - react) < STEP_EPS,
			"the man beside him has his go %.3f s after the gather, the reaction %.1f s: %s" % [float(went.get(6, -1.0)), react,
			_said(w)])
	_check(float(went.get(7, 0.0)) > react and float(gap_then.get(7, 9.0)) <= 1.0 and float(gap_then.get(7, 0.0)) > 0.7,
			"the man running in has his as he gets within a metre: %.3f s, %.2f m off" % [float(went.get(7, -1.0)),
			float(gap_then.get(7, -1.0))])
	var broken: Array = (w.happenings as Array).filter(func(h): return str(h["kind"]) == "broken_tackle")
	_check((w.gone_at as Array).size() == 2 and broken.size() == 2 and int(w.caught_by) == -1,
			"each has one go in 4 s and he breaks both: %s, %d broken" % [str(w.gone_at), broken.size()])
	# He lets it go and gathers it again: another 0.7 s, and another go each.
	w.ball.roll(Vector2(0.0, 45.0), Vector2.ZERO)
	w.step()
	_check((w.gone_at as Array).is_empty() and int(w.caught_by) == -1, "with the ball gone nobody is tackling him")
	_hand_ball(w, 24)
	var again := -1
	for n in 40:
		w.step()
		if again < 0 and not (w.gone_at as Array).is_empty():
			again = n
	_check(again == w.react_steps and (w.gone_at as Array).size() == 2,
			"a ball gathered again is a new tackle, %d steps on: %s" % [again, str(w.gone_at)])
	# It passes straight to another man's hands: the same.
	_hand_ball(w, 25)
	(w.men[25]["move"]).pos = mid + Vector2(0.0, -0.6)
	(w.men[25]["move"]).set_target((w.men[25]["move"]).pos)
	w.step()
	_check((w.gone_at as Array).is_empty(), "a new man with it has not been tackled yet: %s" % str(w.gone_at))


## Caught, he cannot run on, whatever his mind wants, and the man who has him does not run on past him:
## while the ball is in his hands, 0.7 s, the two go on together at the pace they had between them as it landed,
## each man's counted by his share of their Strengths ("good.", to the stronger giving less,
## DIR-2026-12-21-STRENGTH), and pull up as quickly as a man brakes ("every turn and stop in the game is as quick as real players
## manage, and no quicker", DIR-2026-12-22-TURN), as far apart as they were. The log has the tackle by the
## man who caught him; the ball gone, he runs again. A man who breaks it runs on as if nobody had touched him.
func _test_a_tackler_and_the_man_he_has_pull_up_together() -> void:
	var d = _d()
	if d == null:
		return
	var from := Vector2(-20.0, 5.0)
	var way := Vector2(25.0, 0.0)
	var brake := float(d.need("braking_limit"))
	var sure := 1.0e12   # as much Pressure as makes the tackle stick, whatever the other's Strength
	# [what, how the man with it is going, where the tackler is from him and how he is going, their two Strengths]
	for c in [["run down from behind", Vector2(6.0, 0.0), Vector2(-0.8, 0.0), Vector2(8.0, 0.0), 60, 60],
			["met head on", Vector2(7.0, 0.0), Vector2(0.9, 0.0), Vector2(-6.0, 0.0), 60, 60],
			["taken from the side", Vector2(7.0, 0.0), Vector2(0.0, 0.8), Vector2(3.0, -4.0), 60, 60],
			["stood still, a man running onto him", Vector2.ZERO, Vector2(-0.8, 0.0), Vector2(6.0, 0.0), 60, 60],
			["met head on by a weaker man", Vector2(7.0, 0.0), Vector2(0.9, 0.0), Vector2(-3.0, 0.0), 90, 45],
			["met head on by a stronger man", Vector2(7.0, 0.0), Vector2(0.9, 0.0), Vector2(-3.0, 0.0), 45, 90]]:
		var w = _tackle_world(6, [[6, from, 50, c[4], NEXT_TO_NOTHING, NEXT_TO_NOTHING], [24, from + (c[2] as Vector2), sure, c[5]]],
				{6: from + way, 24: from + (c[2] as Vector2) + way})
		if w == null:
			return
		var him = w.men[6]["move"]
		var by = w.men[24]["move"]
		him.set_velocity(c[1])
		by.set_velocity(c[3])
		w._holder = 6
		w._held_from = w.steps - w.react_steps
		w._took_at = HELD_Z
		var ran: Array = [him.vel, by.vel]
		w.step()
		var pace: Vector2 = w._caught_pace
		# In the step it takes to land each of them has run on, no harder than a man can.
		var between: Vector2 = (ran[1] as Vector2).lerp(ran[0], float(c[4]) / float(c[4] + c[5]))
		_check(w.is_caught(6) and pace.distance_to(between) < 0.2,
				"%s: each man's pace by his share of their Strengths, %d and %d: %s, they ran at %s" % [c[0], c[4], c[5], str(pace), str(ran)])
		var at: Vector2 = him.pos
		var apart: Vector2 = by.pos - at
		var off := 0.0
		var held := 0
		while w.is_caught(6) and w.ok() and held < 80:
			var left := maxf(pace.length() - brake * w.step_s * held, 0.0)
			off = maxf(off, maxf(him.vel.distance_to(pace.normalized() * left), by.vel.distance_to(pace.normalized() * left)))
			off = maxf(off, (by.pos - him.pos).distance_to(apart))
			held += 1
			w.step()
		var secs: float = w.react_steps * w.step_s
		var stops := minf(secs, pace.length() / brake)
		var far := pace.length() * stops - brake * stops * stops * 0.5
		_check(w.ok() and held == w.react_steps and off < 1e-3 and absf(him.pos.distance_to(at) - far) < 0.1,
				"%s: from %.2f m/s they pull up as one, %.4f off it at most, and go %.2f m of %.2f in %d steps: %s" % [
				c[0], pace.length(), off, him.pos.distance_to(at), far, held, _said(w)])
	var runs: Array = []
	for case in ["caught", "broken", "nobody near"]:
		var pressure := 50.0 if case == "caught" else NEXT_TO_NOTHING
		var strength := NEXT_TO_NOTHING if case == "caught" else 80.0
		var off := Vector2(0.0, 0.6) if case != "nobody near" else Vector2(0.0, 12.0)
		var log = _log()
		var w = _tackle_world(6, [[6, from, 50, strength, NEXT_TO_NOTHING, NEXT_TO_NOTHING], [24, from + off, pressure, 50]],
				{6: from + way, 24: from + off + way}, log)
		if w == null:
			return
		var at_catch = null
		var pace := 0.0
		var moved := 0.0
		var held_for := 0
		for n in 80:
			w.step()
			if w.is_caught(6):
				held_for += 1
				if at_catch == null:
					at_catch = w.men[6]["move"].pos
					pace = (w.men[6]["move"]).vel.length()
					_check(int(w.caught_by) == 24 and not w.is_caught(24) and w.in_tackle(24) and w.in_tackle(6),
							"it is the tackler who has him")
				moved = maxf(moved, (w.men[6]["move"]).pos.distance_to(at_catch))
		var tackles: Array = log.rows().filter(func(x): return str(x.get("e", "")) == "tackle")
		runs.append((w.men[6]["move"]).pos)
		if case == "caught":
			_check(w.ok() and at_catch != null and held_for == w.react_steps and not w.is_caught(6)
					and (at_catch as Vector2).x > from.x + 1.0 and moved <= pace * pace / (2.0 * brake) + STEP_EPS,
					"caught on the run at %.2f m/s he goes no further than a man pulls up in, %.3f m in %d steps: %s" % [pace, moved, held_for, _said(w)])
			_check(tackles.size() == 1 and int(tackles[0]["i"]) == 24, "the log has the one tackle, by the man who made it: %s" % str(
					tackles))
			_check((w.men[6]["move"]).pos.x > (at_catch as Vector2).x + moved + 0.5 and w.over == "",
					"the ball gone, he runs again: %s" % str((w.men[6]["move"]).pos))
		else:
			_check(w.ok() and int(w.caught_by) == -1 and at_catch == null and tackles.is_empty()
					and (w.gone_at as Array).size() == (1 if case == "broken" else 0),
					"%s: nobody catches him: %s" % [case, str(w.gone_at)])
	# Another man runs into him once he is caught: shoved, neither of them picks up any pace of his own.
	var w = _tackle_world(6, [[6, from, 50, NEXT_TO_NOTHING], [24, from + Vector2(0.0, 0.6), 50, 50],
			[25, from + Vector2(5.0, 0.0), 50, 50]], {25: from + Vector2(-9.0, 0.0)})
	if w == null:
		return
	var quickest := 0.0
	var shoved := 0.0
	for n in 100:
		w.step()
		if w.is_caught(6):
			quickest = maxf(quickest, maxf((w.men[6]["move"]).vel.length(), (w.men[24]["move"]).vel.length()))
			shoved = maxf(shoved, (w.men[6]["move"]).pos.distance_to(from))
	_check(w.ok() and shoved > 0.01 and quickest == 0.0,
			"a caught man run into picks up no pace, nor the man who has him: %.2f m/s, shoved %.2f m" % [quickest, shoved])
	_check(runs.size() == 3 and (runs[1] as Vector2).distance_to(runs[2]) < 0.05,
			"a man who breaks a tackle runs on as if nobody had touched him: %s" % str(runs))


## When a tackler is due his go as the man is due to kick or handball it, the man gets it
## away first by his Contested ball's share of his Contested ball and the tackler's Pressure
## (DIR-2026-12-13-FIRST, "A. Contested ball v Pressure (Recommended)"), and so is caught as
## often as the box's table said. With two there the nearest counts. It is the same however
## long he has held it. A man who runs, or has nobody he can handball it to, always has
## to beat the tackle, and with nobody within a metre he always gets it away.
func _test_who_gets_there_first() -> void:
	var d = _d()
	if d == null:
		return
	var mid := Vector2(3.0, 2.0)
	var by := mid + Vector2(0.0, 0.7)
	var kick := {"ball": "kick", "at": Vector2(40.0, 0.0)}
	# [what, his Contested ball and Strength, [place, Pressure] of each of theirs, what he
	# means to do, steps he has held it past his 0.7 s, first in 100, caught in 100]
	for c in [["Daicos, Viney on him, kicks", 78, 50, [[by, 95]], kick, 0, 45, 36],
			["Daicos, Viney on him, handballs", 78, 50, [[by, 95]], {"ball": "handball", "to": 1}, 0, 45, 36],
			["Sidebottom, Viney on him", 39, 57, [[by, 95]], kick, 0, 29, 44], ["Neale, a usual presser", 90, 94, [[by, 67]], kick, 0, 57, 18],
			["Dangerfield, who has held it 1 s longer, Viney on him", 52, 69, [[by, 95]], kick, 40, 35, 37],
			["two there, the second on the list nearer", 78, 50, [[mid + Vector2(0.0, 0.9), 20], [mid - Vector2(0.0, 0.6), 95]], kick, 0, 45, -1],
			["he runs", 78, 50, [[by, 95]], {"ball": "run"}, 0, 0, 66],
			["nobody he can handball it to", 78, 50, [[by, 95]], {"ball": "handball", "to": 2}, 0, 0, 66],
			["Viney 1.1 m off", 78, 50, [[mid + Vector2(0.0, 1.1), 95]], kick, 0, 100, 0]]:
		for side in [1, -1]:
			var h := 6 if side == 1 else 24
			var o := 24 if side == 1 else 6
			var there := [[h, mid, 50, c[2], 50, c[1]], [h + 1, mid + Vector2(4.0, 0.0), 50, 50]]
			for n in (c[3] as Array).size():
				there.append([o + n, c[3][n][0], c[3][n][1], 50])
			for k in 36:
				if not there.any(func(t): return int(t[0]) == k):
					there.append([k, Vector2(-40.0 if k < 18 else 40.0, 20.0 - 2.5 * (k % 18)), 50, 50])
			var w = _tackle_world(h, there)
			if w == null:
				return
			w._minds[0].plays[h] = {"ball": c[4]["ball"], "to": h + int((c[4] as Dictionary).get("to", -1 - h)), "at": mid * 9.0}   # should he think again
			var first := 0
			var caught := 0
			var tangled := 0
			for n in TACKLES:
				_stand(w, there)
				_hand_ball(w, h)
				w._holder = h
				w._held_from = w.steps + 1 - w.react_steps - int(c[5])
				w._took_at = HELD_Z
				w.gone_at = []
				w.caught_by = -1
				w._plan = str((c[4] as Dictionary)["ball"])
				w._plan_by = h
				w._plan_to = h + int((c[4] as Dictionary).get("to", 0))
				w._plan_at = mid * 9.0
				var seen: int = (w.happenings as Array).size()
				w.step()
				var kinds: Array = (w.happenings as Array).slice(seen).map(func(e): return str(e["kind"]))
				var away: bool = kinds.has("kick") or kinds.has("handball")
				var gone: bool = kinds.has("tackle") or kinds.has("broken_tackle")
				first += 1 if away and not gone else 0
				caught += 1 if kinds.has("tackle") else 0
				tangled += 1 if (kinds.has("tackle") and away) or kinds.find("broken_tackle") > maxi(kinds.find("kick"), kinds.find("handball")) and away else 0
				w.over = ""
				w._meant_for = -1
				(w.happenings as Array).clear()
				w._heard.fill(0)
			var says := "%s, %s:" % ["home" if side == 1 else "away", c[0]]
			for q in [["gets it away first", first, c[6]], ["is caught", caught, c[7]]]:
				if int(q[2]) < 0:
					continue
				var p := float(q[2]) / 100.0
				# the box's figures are whole numbers: half of one either way, and the luck
				_check(absf(float(q[1]) - p * TACKLES) <= (0.005 * TACKLES if p > 0.0 and p < 1.0 else 0.0) + PACK_SPREADS * sqrt(TACKLES * p * (1.0 - p)),
						"%s he %s %d times in %d, told %d in 100" % [says, q[0], q[1], TACKLES, q[2]])
			_check(w.ok() and tangled == 0, "%s %d times he is tackled after it has gone, or gets it away caught %s" % [says, tangled, _said(w)])


## It is his by the Laws while it is out of his hands in a bounce, so they can tackle him, and he can
## neither kick nor handball it ("bouncing ... invites pressure", DIR-2026-12-22-REAL-RULES): caught
## then, it is holding the ball there and then, a free kick to the man who caught him (Law 18.6.2,
## body.json holding_the_ball), however good his hands and with a team-mate beside him. A man he breaks
## away from has had his go, and the ball comes back up to him.
func _test_a_man_caught_bouncing_it_is_penalised() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var from := Vector2(20.0, 5.0)
	for holds in [true, false]:
		var there := _and_the_rest([[24, from, 50, NEXT_TO_NOTHING if holds else 99, 99, 99],
				[6, from + Vector2(-3.7, 0.7), 99 if holds else NEXT_TO_NOTHING, 50], [25, from + Vector2(-3.5, -2.5), 50, 50]])
		var w = _tackle_world(24, there, {24: from + Vector2(-60.0, 0.0)})
		if w == null:
			return
		w._minds[0].plays[24] = {"ball": "run", "bounce": true}
		var from_step := -1
		var let_go := -1
		var gone := -1
		var out_then := false
		var back := -1
		var mv = w.men[24]["move"]
		for n in 60:
			var out: bool = w.ball.bouncing
			w.step()
			if from_step < 0:
				from_step = w._held_from
			if let_go < 0 and w.ball.bouncing:
				let_go = int(w.steps) - from_step
				w._minds[0].plays[24] = {"ball": "run"}
			if gone < 0 and not (w.gone_at as Array).is_empty():
				gone = int(w.steps) - from_step
				out_then = out
			if back < 0 and out and not w.ball.bouncing:
				back = int(w.steps) - from_step
			if w.over != "":
				break
		_check(w.ok() and let_go == w.react_steps and out_then and gone > let_go,
				"he lets it go once he has had his 0.7 s, step %d, and the man has his go with it out, step %d %s" % [let_go, gone, _said(w)])
		if holds:
			_check(w.over == "free" and _just_now(w) == [["tackle", 6], ["free", 6]] and int(w.ball.mode) == bb.Mode.DEAD
					and w.freed == {"to": 6, "by": 24, "why": "holding the ball", "at": mv.pos},
					"caught, it is a free kick at once: %s %s" % [str(_just_now(w)), str(w.freed)])
		else:
			_check(w.over == "" and int(w.caught_by) == -1 and int(w.ball.mode) == bb.Mode.HELD and int(w.ball.holder) == 24
					and back > gone and not (w.happenings as Array).any(func(h): return str(h["kind"]) == "spill"),
					"he breaks it and has the ball back in his hands at step %d: %s" % [back, w.over])


## Run into while it is out of his hands, he is not where he meant to be when it comes back up: he has lost
## it ("spill"), and on it goes by its own bounce, anybody's once their 0.7 s is up.
func _test_a_man_run_into_loses_his_bounce() -> void:
	var bb = _cls("BrainBall")
	if bb == null:
		return
	var from := Vector2(20.0, 5.0)
	# A stronger man standing dead in his way, whose tackle never holds.
	var there := _and_the_rest([[24, from, 50, 1], [6, from + Vector2(-3.1, 0.0), NEXT_TO_NOTHING, 99]])
	var w = _tackle_world(24, there, {24: from + Vector2(-60.0, 0.0)})
	if w == null:
		return
	w._minds[0].plays[24] = {"ball": "run", "bounce": true}
	var lost := -1.0
	var off := 0.0
	var taken := -1.0
	var goes := Vector3.ZERO
	for n in 200:
		var out: bool = w.ball.bouncing
		w.step()
		if w.ball.bouncing:
			w._minds[0].plays[24] = {"ball": "run"}
		if lost < 0.0 and _just_now(w).has(["spill", 24]):
			lost = w.now()
			off = Vector2(w.ball.pos.x, w.ball.pos.y).distance_to(w.men[24]["move"].pos)
			goes = w.ball.vel
			_check(out and int(w.ball.mode) == bb.Mode.FLIGHT and int(w.ball.holder) == -1 and int(w.caught_by) == -1 and w.over == "",
					"it is nobody's now: mode %d, holder %d" % [int(w.ball.mode), int(w.ball.holder)])
			w._minds[0].targets[6] = Vector2(w.ball.pos.x, w.ball.pos.y) + Vector2(goes.x, goes.y).normalized() * 2.0
		elif lost >= 0.0 and int(w.ball.mode) == bb.Mode.HELD:
			taken = w.now()
			break
	_check(w.ok() and lost > 0.0 and off > 0.5 and Vector2(goes.x, goes.y).length() > 1.0,
			"run into, he loses it: %.2f m off him, going %s %s" % [off, str(goes), _said(w)])
	_check(taken < 0.0 or taken >= lost + 0.7 - STEP_EPS, "nobody has it for 0.7 s: %.3f s" % (taken - lost))


## Caught once he has had his chance to get rid of it, he has to get the handball away, his Handballing
## against the tackler's Pressure as any caught man; and if he does not, held or knocked loose, it is
## holding the ball, a free kick to that tackler (Law 18.6.2, 18.1.1(d); body.json holding_the_ball): never
## a ball-up and never a spill, however good his Contested ball. He has had it once he runs on with it
## after his 0.7 s, or breaks a tackle; one caught as his 0.7 s is up has not.
func _test_holding_the_ball() -> void:
	if _cls("BrainBall") == null:
		return
	var mid := Vector2(3.0, 2.0)
	for c in [[24, 7, 73, 99, 95, Vector2(2.0, 0.0)], [6, 25, 40, 99, 60, Vector2(-2.0, 0.0)], [24, 7, 73, 99, 95, Vector2.INF]]:
		var h := int(c[0])
		var t := int(c[1])
		var there := [[h, mid, 50, 50, c[2], c[3]], [t, mid + Vector2(0.0, 0.6), c[4], 50]]
		var w = _tackle_world(h, there)
		if w == null:
			return
		var all := _and_the_rest(there)
		if c[5] != Vector2.INF:
			all.filter(func(x): return int(x[0]) == h + 1)[0][1] = mid + c[5]
		var got := {}
		w.steps = 10 * w.react_steps
		for n in TACKLES:
			_caught(w, h, t, all)
			w._had_chance_at = w._caught_from - 1
			w.over = ""
			w.step()
			var last: Array = _just_now(w).back()
			got[last[0]] = int(got.get(last[0], 0)) + 1
			if not w.ok() or (last[0] == "free" and (last[1] != t or w.freed["by"] != h or w.freed["why"] != "holding the ball" or w.over != "free")):
				_check(false, "%s %s %s" % [str(last), str(w.freed), _said(w)])
				return
			(w.happenings as Array).clear()
			w._heard.fill(0)
		var away: float = float(c[2]) / float(c[2] + c[4]) if c[5] != Vector2.INF else 0.0
		var ok := absf(float(got.get("handball", 0)) - away * TACKLES) <= PACK_SPREADS * sqrt(TACKLES * away * (1.0 - away)) + 0.5
		_check(ok and int(got.get("handball", 0)) + int(got.get("free", 0)) == TACKLES,
				"caught after his chance, %d times: %s, %.0f handballs expected and the rest free kicks" % [TACKLES, str(got), away * TACKLES])
	# As it comes about: [what, how far off the tacklers are, their Pressure].
	var from := Vector2(20.0, 5.0)
	var none := NEXT_TO_NOTHING
	# The second man of the third gets to him before he has looked round again: alone, it is no chance yet.
	for c in [["he ran on with it", [[Vector2(-6.0, 0.7), 99]], true], ["caught as his 0.7 s is up", [[Vector2(-1.2, 0.7), 99]], false],
			["he broke a tackle first", [[Vector2(-1.2, 0.7), none], [Vector2(-2.5, 0.7), 99]], true],
			["caught just after his 0.7 s", [[Vector2(-2.5, 0.7), 99]], false]]:
		var there := [[24, from, 50, none, none, 50]]
		for k in (c[1] as Array).size():
			there.append([6 + k, from + c[1][k][0], c[1][k][1], 50])
		var w = _tackle_world(24, _and_the_rest(there), {24: from + Vector2(-60.0, 0.0)})
		if w == null:
			return
		var by := 5 + (c[1] as Array).size()
		var caught := -1
		var ended := -1
		for n in 200:
			var before := int(w.steps)
			w.step()
			if caught < 0 and int(w.caught_by) >= 0:
				caught = w.steps
			if ended < 0 and caught >= 0 and _just_now(w).any(func(x): return x[0] in ["free", "ball_up", "spill", "handball"]):
				ended = w.steps
			if int(w.steps) == before or ended >= 0:
				break
		var how: Array = _just_now(w).back()
		_check(w.ok() and caught >= 0 and ended - caught == w.react_steps and (how == ["free", by]) == bool(c[2]) and (w.over == "free") == bool(c[2])
				and how[0] != "handball", "%s: %s, %d steps after he was caught %s %s" % [c[0], str(how), ended - caught, str(w.freed), _said(w)])


## Over HOLDER_SEEDS ball-ups of the game's own teams every one ends, in a kick, a ball-up or a free kick,
## and along the way men run with it, handball it when nobody has them, and are caught;
## nobody gets rid of it sooner than 0.7 s after he has it. How often each comes is printed,
## not tested.
func _test_every_ball_up_comes_to_an_end() -> void:
	if _cls("BrainPlayer") == null:
		return
	var two := _sides()
	var ends := {}
	var did := {}
	var took: Array = []
	var bad: Array = []
	var fast := INF
	var longest := 0.0
	for s in HOLDER_SEEDS:
		var w = _whole(_world(_players(two), RUCK_SEED + s, null, two, WORLD_GROUND, true), "to its end")
		if w == null:
			return
		var ran := {}
		for n in HOLDER_STEPS:
			w.step()
			if not w.ok() or w.over != "":
				break
			if w._plan == "run" and int(w.ball.holder) == w._plan_by:
				ran[int(w.ball.holder)] = true
		if not w.ok() or w.over == "":
			bad.append("seed %d: %s" % [RUCK_SEED + s, _said(w)])
			continue
		ends[w.over] = int(ends.get(w.over, 0)) + 1
		took.append(w.now() - float(w.throw_step) * float(w.step_s))
		did["run"] = int(did.get("run", 0)) + ran.size()
		var got := -1.0
		var caught := false
		for h in w.happenings:
			match str(h["kind"]):
				"gather":
					got = float(h["t"])
					caught = false
				"tackle":
					caught = true
				"handball", "kick":
					var what: String = ("a caught man's " if caught else "") + str(h["kind"])
					did[what] = int(did.get(what, 0)) + 1
					fast = minf(fast, float(h["t"]) - got)
	took.sort()
	print("  to its end (%d ball-ups): %s; %.2f s from the throw in the middle, %.2f-%.2f; along the way %s" % [
			took.size(), str(ends), _median(took), took[0] if not took.is_empty() else NAN, took.back() if not took.is_empty() else NAN, str(did)])
	_check(bad.is_empty() and took.size() == HOLDER_SEEDS, "every ball-up comes to an end: %s" % str(bad.slice(0, 4)))
	_check(ends.keys().all(func(k): return k in ["kick", "ball-up", "free"]) and ends.has("kick") and ends.has("ball-up")
			and did.has("handball") and did.has("a caught man's handball") and int(did.get("run", 0)) > 0 and not did.has("a caught man's kick"),
			"they end as they can, and men do all they can: %s %s" % [str(ends), str(did)])
	_check(fast >= 0.7 - 1e-6, "nobody gets rid of it sooner than 0.7 s after he has it: %.3f s" % fast)


## Hit to the first man holding the ball with every man's own mind, over
## HOLD_SEEDS ball-ups: every ball is gathered within HOLD_WAIT_S, only ever by
## a man whose job is at the ball (a ruck, a mid or the near wing). The times,
## who wins it and how many reach it together are printed beside the grand
## final's (a check across many ball-ups, DIR-2026-12-12-GF), not tested.
func _test_ball_won_by_the_men_at_it() -> void:
	var bb = _cls("BrainBall")
	var d = _d()
	if bb == null or d == null or _cls("BrainPlayer") == null:
		return
	var two := _sides()
	var times: Array = []
	var by := {}
	var sides := [0, 0]
	var tap_kept := 0
	var tapped := 0
	var packs := 0
	var near: Array = []
	var bad: Array = []
	for s in HOLD_SEEDS:
		var w = _whole(_world(_players(two), RUCK_SEED + s, null, two, WORLD_GROUND, true), "who wins it")
		if w == null:
			return
		for n in RUCK_MAX_STEPS + roundi(HOLD_WAIT_S / float(w.step_s)):
			w.step()
			if not w.ok() or int(w.ball.mode) == bb.Mode.HELD:
				break
		var who := int(w.ball.holder)
		if not w.ok() or who < 0:
			bad.append("seed %d: %s" % [RUCK_SEED + s, "not held" if w.ok() else _said(w)])
			continue
		var slot := str(w.men[who]["slot"])
		by[slot] = int(by.get(slot, 0)) + 1
		sides[0 if who < 18 else 1] += 1
		packs += int(w.pack_gathers)
		if not slot in ["RUCK", "C", "IL", "IR", "WL", "WR"]:
			bad.append("seed %d: gathered by %s" % [RUCK_SEED + s, slot])
		var hit := maxf(_time_of(w, "hitout"), _time_of(w, "no_hitout"))
		times.append(_time_of(w, "gather") - hit)
		for h in w.happenings:
			if str(h["kind"]) == "hitout":
				tapped += 1
				tap_kept += 1 if (int(h["i"]) < 18) == (who < 18) else 0
		var close := 0
		for m in w.men:
			close += 1 if (m["move"]).pos.distance_to(Vector2(w.ball.pos.x, w.ball.pos.y)) <= 10.0 else 0
		near.append(close)
	times.sort()
	near.sort()
	var gf: Array = d.range_of("hit_to_holder_s")
	print("  hit to first holder, every man his own job (%d ball-ups): %.2f s in the middle, %.2f-%.2f s (grand final %s); home %d away %d; the tapping side kept %d of %d; by %s; %d reached together; men within 10 m %d in the middle, %d-%d" % [
			times.size(), _median(times), times[0] if not times.is_empty() else NAN, times.back() if not times.is_empty() else NAN,
			str(gf), sides[0], sides[1], tap_kept, tapped, str(by), packs,
			near[near.size() / 2] if not near.is_empty() else 0, near[0] if not near.is_empty() else 0,
			near.back() if not near.is_empty() else 0])
	_check(bad.is_empty() and times.size() == HOLD_SEEDS, "every ball is won by a man whose job is at it, within %.0f s (%d ball-ups): %s" % [
			HOLD_WAIT_S, times.size(), str(bad.slice(0, 4))])


# Solid bodies (DIR-2026-12-13-SOLID, "A. Solid bodies (Recommended)"): two men
# stop at shoulder width, 44 cm, each gives way equally, and a man running past
# slides around.


## A world with nobody near the two men the test runs: man `a` at `at_a` and man
## `b` at `at_b`, each with his own target, everyone else standing where the
## setup put him. Null when it was not built.
func _two_men(a: int, at_a: Vector2, to_a: Vector2, b: int, at_b: Vector2, to_b: Vector2):
	var mind := PlanMind.new()
	mind.targets[a] = to_a
	mind.targets[b] = to_b
	var w = _whole(_world(mind), "two men meet")
	if w == null:
		return null
	for k in [[a, at_a, to_a], [b, at_b, to_b]]:
		var mv = w.men[k[0]]["move"]
		mv.pos = k[1]
		mv.set_target(k[2])
	return w


## Two men run straight at each other: they stop with their middles 0.44 m
## apart, halfway when they are as quick as each other, and never swap sides,
## even at a closing speed that would carry them through in one step. A man
## standing still gives as much as the man running into him.
func _test_two_men_meet_shoulder_to_shoulder() -> void:
	var d = _d()
	var bb = _cls("BrainBodies")
	var bm = _cls("BrainMovement")
	if d == null or bb == null or bm == null:
		return
	var wide := 2.0 * float(d.number("radius_m"))
	# On the wing, 60 m from any goal and clear of both teams.
	var w = _two_men(6, Vector2(-3.0, 45.0), Vector2(3.0, 45.0), 24, Vector2(3.0, 45.0), Vector2(-3.0, 45.0))
	if w == null:
		return
	for k in [6, 24]:
		var mv = w.men[k]["move"]
		mv.top = 8.0
		mv.tau = 1.0
	# As strong as each other too: the stronger gives less (tests/test_brain_dna.gd).
	w._strength[24] = w._strength[6]
	var least := INF
	var swapped := false
	for n in 120:
		w.step()
		var gap: float = (w.men[24]["move"]).pos.x - (w.men[6]["move"]).pos.x
		least = minf(least, gap)
		swapped = swapped or gap < 0.0
	var home: Vector2 = (w.men[6]["move"]).pos
	var away: Vector2 = (w.men[24]["move"]).pos
	_check(w.ok() and not swapped and least >= wide - SOLID_EPS and absf(home.distance_to(away) - wide) <= SOLID_EPS,
			"two men running at each other stop %.2f m apart: closest %.4f m, then %.4f m" % [wide, least, home.distance_to(away)])
	_check(absf(home.x + away.x) < 0.001, "as quick as each other, they stop halfway: %.4f and %.4f" % [home.x, away.x])
	# One step, by hand: he runs 0.15 m into a man standing still.
	var bodies = bb.new(d)
	var dt := float(d.number("move_step_s"))
	var runner = bm.new(80.0, d, Vector2(0.15, 0.0))
	var stander = bm.new(80.0, d, Vector2(wide + 0.05, 0.0))
	runner.set_velocity(Vector2(6.0, 0.0))
	bodies.part([runner, stander], PackedVector2Array([Vector2.ZERO, Vector2(wide + 0.05, 0.0)]), dt)
	_check(absf(runner.pos.x - 0.10) < 0.001 and absf(stander.pos.x - (wide + 0.10)) < 0.001,
			"each gives half of the 10 cm: the runner at %.4f, the man standing at %.4f" % [runner.pos.x, stander.pos.x])
	_check(absf(runner.vel.x - 3.0) < EPS and absf(stander.vel.x - 3.0) < EPS,
			"and half of the speed they met at: %.3f and %.3f m/s" % [runner.vel.x, stander.vel.x])
	# A man who runs into a ruck in the air gives it all: the contest has the ruck.
	var jumper = bm.new(60.0, d, Vector2(wide + 0.05, 0.0))
	var mid = bm.new(80.0, d, Vector2(0.15, 0.0))
	mid.set_velocity(Vector2(6.0, 0.0))
	bodies.part([mid, jumper], PackedVector2Array([Vector2.ZERO, Vector2(wide + 0.05, 0.0)]), dt, [1])
	_check(absf(mid.pos.x - 0.05) < 0.001 and absf(mid.vel.x) < EPS and jumper.pos == Vector2(wide + 0.05, 0.0)
			and jumper.vel == Vector2.ZERO, "a jumping ruck is not moved: the mid at %.4f, the ruck at %.4f" % [
			mid.pos.x, jumper.pos.x])
	var up = _whole(_world(PlanMind.new(), RUCK_SEED, null, [], WORLD_GROUND, true), "a man under a jumping ruck")
	if up == null:
		return
	while up.ok() and up.steps <= up.throw_step:
		up.step()
	var under = up.men[6]["move"]
	var rc = up.ruck_contest
	under.pos = (rc.place(0) as Vector2) + Vector2(-0.3, 0.0)
	under.set_target(under.pos)
	up.step()
	_check(up.ruck_contest == rc and (up.men[11]["move"]).pos.distance_to(rc.place(0)) < PLACE_EPS
			and under.pos.distance_to(rc.place(0)) >= wide - SOLID_EPS,
			"in a ball-up the ruck's jump goes on as it was and the man under him is moved: %.4f m off it, %.4f m apart" % [
			(up.men[11]["move"]).pos.distance_to(rc.place(0)), under.pos.distance_to(rc.place(0))])
	# The fastest two men there are, 0.44 m apart, flat out at each other: one
	# step would put each where the other was.
	var one = bm.new(99.0, d, Vector2(0.24, 0.001))
	var two = bm.new(99.0, d, Vector2(wide - 0.24, 0.0))
	one.set_velocity(Vector2(9.6, 0.0))
	two.set_velocity(Vector2(-9.6, 0.0))
	bodies.part([one, two], PackedVector2Array([Vector2.ZERO, Vector2(wide, 0.0)]), dt)
	_check(two.pos.x - one.pos.x >= wide - SOLID_EPS, "two men flat out at each other do not run through: %.4f and %.4f" % [
			one.pos.x, two.pos.x])
	# A man leaving the other behind is not held by him.
	var ahead = bm.new(80.0, d, Vector2(wide - 0.02, 0.0))
	var behind = bm.new(80.0, d, Vector2.ZERO)
	ahead.set_velocity(Vector2(7.0, 0.0))
	behind.set_velocity(Vector2(5.0, 0.0))
	bodies.part([behind, ahead], PackedVector2Array([Vector2(-0.12, 0.0), Vector2(wide - 0.19, 0.0)]), dt)
	_check(ahead.vel == Vector2(7.0, 0.0) and behind.vel == Vector2(5.0, 0.0), "two men drawing apart keep their speeds: %s and %s" % [
			str(behind.vel), str(ahead.vel)])
	# Nobody is pushed along faster than he can run: the quicker man behind is
	# held up instead.
	var from := PackedVector2Array([Vector2.ZERO, Vector2(wide, 0.0)])
	var quick = bm.new(99.0, d, from[0])
	var slow = bm.new(50.0, d, from[1])
	for mv in [quick, slow]:
		mv.set_velocity(Vector2(mv.top, 0.0))
		mv.pos += mv.vel * dt
	bodies.part([quick, slow], from, dt)
	_check(slow.pos.x - from[1].x <= slow.top * dt + EPS and slow.vel.length() <= slow.top + EPS
			and slow.pos.x - quick.pos.x >= wide - SOLID_EPS,
			"a slower man is not pushed past his top speed: he went %.4f m of %.4f, %.4f m clear" % [slow.pos.x - from[1].x,
			slow.top * dt, slow.pos.x - quick.pos.x])


## A man whose line runs past another's shoulder slides round him and gets where
## he was going, and the man who was only standing there goes back to his place.
## The straighter he runs at him the longer they lean on each other first: these two
## are told where to run, and a man with his eyes on a loose ball goes round nobody
## (BrainPlayer._go_round, which the other men do), so the near-straight lines are
## only held to getting past.
func _test_a_man_running_past_slides_round() -> void:
	var d = _d()
	if d == null or _cls("BrainBodies") == null:
		return
	var wide := 2.0 * float(d.number("radius_m"))
	var clear := -1.0
	var late: Array = []
	for off in [2.0, 0.3, 0.1, 0.02]:
		var from := Vector2(-6.0, 45.0)
		var to := Vector2(6.0, 45.0)
		var stands := Vector2(0.0, 45.0 + off)
		var w = _two_men(6, from, to, 24, stands, stands)
		if w == null:
			return
		var least := INF
		var there := -1.0
		for n in 400:
			w.step()
			least = minf(least, (w.men[6]["move"]).pos.distance_to((w.men[24]["move"]).pos))
			if there < 0.0 and (w.men[6]["move"]).pos == to:
				there = w.now()
		if off == 2.0:
			clear = there
			_check(there > 0.0, "with the way open he gets there, in %.3f s" % there)
			continue
		_check(there > 0.0 and least >= wide - SOLID_EPS and (w.men[24]["move"]).pos.distance_to(stands) < 0.001,
				"%.2f m off his line: past him in %.3f s (%.3f s with the way open), never nearer than %.4f m, and the other man back in his place" % [
				off, there, clear, least])
		late.append(there - clear)
	_check(late[0] < 0.5, "at the point of the shoulder he is hardly held up: %.3f s" % late[0])
	_check(late[0] < late[1] and late[1] < late[2], "the straighter he runs at a man the longer he is held: %s s" % str(late))


## Whoever is listed first gains nothing: the same pack in another order parts
## to the same places and speeds, and so does its mirror image.
func _test_a_pack_parts_the_same_in_any_order() -> void:
	var d = _d()
	var bb = _cls("BrainBodies")
	var bm = _cls("BrainMovement")
	if d == null or bb == null or bm == null:
		return
	var wide := 2.0 * float(d.number("radius_m"))
	var dt := float(d.number("move_step_s"))
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var worst := 0.0
	var mirror := 0.0
	var least := INF
	var met := 0
	var over := 0.0
	for k in PACK_TRIES:
		# Seven men round a ball, none inside another, all running in.
		var from := PackedVector2Array()
		while from.size() < 7:
			var at := Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9))
			var free := true
			for o in from:
				free = free and o.distance_to(at) >= wide
			if free:
				from.append(at)
		var speeds: Array = []
		for i in 7:
			speeds.append(Vector2.from_angle(rng.randf_range(-PI, PI)) * 1.5 - from[i].normalized() * rng.randf_range(0.0, 6.0))
		var runs: Array = []
		for how in 3:
			var order := range(7)
			if how == 1:
				order.reverse()
			var moves: Array = []
			var began := PackedVector2Array()
			for i in order:
				var flip := Vector2(-1.0, 1.0) if how == 2 else Vector2.ONE
				var mv = bm.new(80.0, d, from[i] * flip)
				mv.set_velocity((speeds[i] as Vector2) * flip)
				mv.pos += mv.vel * dt
				moves.append(mv)
				began.append(from[i] * flip)
			bb.new(d).part(moves, began, dt)
			if how == 1:
				moves.reverse()
			runs.append(moves)
		for i in 7:
			worst = maxf(worst, (runs[0][i].pos as Vector2).distance_to(runs[1][i].pos))
			worst = maxf(worst, (runs[0][i].vel as Vector2).distance_to(runs[1][i].vel))
			mirror = maxf(mirror, (runs[0][i].pos as Vector2).distance_to((runs[2][i].pos as Vector2) * Vector2(-1.0, 1.0)))
			over = maxf(over, (runs[0][i].pos as Vector2).distance_to(from[i]) - runs[0][i].top * dt)
			met += 1 if (runs[0][i].pos as Vector2) != from[i] + (speeds[i] as Vector2) * dt else 0
			for j in range(i + 1, 7):
				least = minf(least, (runs[0][i].pos as Vector2).distance_to(runs[0][j].pos))
	_check(met > PACK_TRIES, "the packs do meet: %d men moved by another" % met)
	_check(worst < 0.0001, "a pack parts the same listed backwards: %.6f at most" % worst)
	_check(mirror < 0.0001, "and the same in a mirror: %.6f at most" % mirror)
	_check(least >= wide - SOLID_EPS, "nobody in a pack of seven ends inside another: closest %.4f m" % least)
	_check(over <= EPS * 10.0, "nobody in it goes further in a step than he can run: %.6f m over" % over)


## In every ball-up, from the umpire's hand to 3 s after the ball is won, no man
## is inside another, none runs faster than he can, and the two rucks' own jump is
## untouched by anyone else.
func _test_nobody_inside_anybody_at_the_ball_up() -> void:
	var d = _d()
	if d == null or _cls("BrainBodies") == null or _cls("BrainPlayer") == null:
		return
	var wide := 2.0 * float(d.number("radius_m"))
	var least := INF
	var who := ""
	var fastest := -INF
	var left := 0
	var touched := 0
	var rucks_off := 0.0
	var ball_off := 0.0
	for s in SOLID_SEEDS:
		var w = _whole(_world(_players(), RUCK_SEED + s, null, [], WORLD_GROUND, true), "solid bodies")
		if w == null:
			return
		var after := 0
		while w.ok() and w.over == "" and w.steps < RUCK_MAX_STEPS + 240 and after < 120:
			var at: Array = w.men.map(func(m): return m["move"].pos)
			var rc = w.ruck_contest
			w.step()
			if w.ball.holder >= 0:
				after += 1
				if not w.ball.bouncing:
					ball_off = maxf(ball_off, Vector2(w.ball.pos.x, w.ball.pos.y).distance_to((w.men[w.ball.holder]["move"]).pos))
			for i in 36:
				var mv = w.men[i]["move"]
				var jumping: bool = rc != null and (i == 11 or i == 29)
				if jumping:
					rucks_off = maxf(rucks_off, (mv.pos as Vector2).distance_to(rc.place(0 if i == 11 else 1)))
				else:
					fastest = maxf(fastest, maxf(mv.vel.length() - mv.top, (mv.pos as Vector2).distance_to(at[i]) / w.step_s - mv.top))
				for j in range(i + 1, 36):
					if rc != null and i == 11 and j == 29:
						continue
					var gap: float = (mv.pos as Vector2).distance_to((w.men[j]["move"]).pos)
					if gap < least:
						least = gap
						who = "%s v %s, seed %d, %.3f s" % [w.men[i]["slot"], w.men[j]["slot"], RUCK_SEED + s, w.now()]
		left += int(w.bodies.left_inside)
		touched += int(w.bodies.meetings)
	print("  solid bodies (%d ball-ups): closest two men %.4f m (%s); two men touching in %d steps" % [SOLID_SEEDS, least, who, touched])
	_check(touched > SOLID_SEEDS, "men do meet at the ball-ups: %d steps of two men touching" % touched)
	_check(least >= wide - SOLID_EPS and left == 0, "nobody is inside anybody: closest %.4f m (%s), %d left so" % [least, who, left])
	_check(fastest <= 0.001, "nobody is pushed along faster than his own top speed: %.4f m/s over" % fastest)
	_check(ball_off < PLACE_EPS, "a man who is bumped keeps the ball with him: %.4f m off" % ball_off)
	_check(rucks_off < PLACE_EPS, "the rucks' own jump is the contest's alone: %.6f m off" % rucks_off)


## No setup stands a man inside another, on either ground.
func _test_nobody_starts_inside_anybody() -> void:
	var cs = _cls("BrainCentreSetup")
	var d = _d()
	if cs == null or d == null:
		return
	var wide := 2.0 * float(d.number("radius_m"))
	var two := _sides()
	var bad: Array = []
	for name in GROUNDS:
		var g = _ground(name)
		for s in SOLID_SETUPS / GROUNDS.size():
			var rng := RandomNumberGenerator.new()
			rng.seed = SEED_FROM + 20000 + s
			var r: Dictionary = cs.place(g, d, two[0], two[1], rng)
			var men: Array = r["men"]
			if men.size() != 36:
				bad.append("%s seed %d: %d men" % [name, rng.seed, men.size()])
			for i in men.size():
				for j in range(i + 1, men.size()):
					var gap: float = (men[i]["at"] as Vector2).distance_to(men[j]["at"])
					if gap < wide:
						bad.append("%s seed %d: %s and %s %.2f m apart" % [name, s, men[i]["slot"], men[j]["slot"], gap])
	_check(bad.is_empty(), "nobody starts inside anybody in %d setups: %d do, %s" % [SOLID_SETUPS, bad.size(), str(bad.slice(0, 3))])
