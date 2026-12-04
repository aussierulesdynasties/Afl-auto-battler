extends RefCounted
## Pressure: who applies it (by zone, so forwards tackle), pressure acts
## (tackles plus rushed disposals and forced turnovers), the team Pressure
## Rating and pressure in the Player Rating. Run through
## tests/run_pressure_tests.gd.
## Seeded by design: every MatchSim takes an explicit seed.

var failures: Array[String] = []
var checks := 0
## Seeded matches per measure. The effects are large in every single match
## (16 seeds measured: a forward's acts 5-15 at 40 Pressure, 25-43 at 95; a
## side's rating 75-88, 97-100 lifted 25; acts four times tackles), so four
## paired seeds show each one without the other twelve.
const MATCHES := 4
const BalanceGate := preload("res://tests/balance_gate.gd")


func run() -> void:
	failures.clear()
	checks = 0
	GameDB.reload()
	_t("_test_zones")
	_t("_test_acts_and_reconcile")
	_t("_test_role_pressure_matters")
	_t("_test_high_pressure_forward")
	_t("_test_pick_power")
	_t("_test_rating_formula")
	_t("_test_player_rating")
	_t("_test_creating")
	_t("_test_live_path")
	_t("_test_set_kick_protected")
	_t("_test_play_on_chance")
	print(Ran.line("Pressure", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _lists() -> Array:
	var out := []
	for code in ["GEE", "COL"]:
		var l: Array = []
		for p in GameDB.club_list(code):
			l.append(p.duplicate(true))
		out.append(l)
	return out


## GEE v COL with `edit` applied to COL's squad after selection.
func _sim(seed: int, edit := Callable()) -> MatchSim:
	var lists := _lists()
	var home := Squad.new("GEE", lists[0], true, "GEE")
	var away := Squad.new("COL", lists[1], false, "COL")
	if edit.is_valid():
		edit.call(away)
		away._aggregate()
	return MatchSim.new(home, away, seed)


func _test_zones() -> void:
	_check(MatchSim._press_zone(-60.0) == 0 and MatchSim._press_zone(0.0) == 1
			and MatchSim._press_zone(60.0) == 2, "The ball's position picks the pressing zone")
	var z0: Dictionary = MatchSim.PRESS_ZONES[0]
	var z2: Dictionary = MatchSim.PRESS_ZONES[2]
	_check(float(z0["FWD"]) > float(z0["DEF"]) and float(z2["DEF"]) > float(z2["FWD"]),
			"Forwards press when the opposition comes out of defence, defenders when it goes forward")


## Tackles are pressure acts; most pressure acts are not tackles; every
## team total is the sum of its players'. Where they happen (_press_where,
## for the balance harness): some but not all in the presser's defensive half,
## some but not all of the tackles inside his forward 50.
func _test_acts_and_reconcile() -> void:
	var dhalf := 0.0
	var i50 := 0.0
	var within := true
	var fwd_tackles := 0.0
	var acts := 0.0
	var tackles := 0.0
	var reconciled := true
	var forced := false
	for i in range(MATCHES):
		var sim := _sim(300 + i)
		var res := sim.run()
		for side in range(2):
			var team: Dictionary = res["team"][side]
			var sum_pa := 0.0
			var sum_tk := 0.0
			for r in res["roster"][side]:
				var st: Dictionary = res["players"].get(str(r["id"]), {})
				sum_pa += float(st.get("pressure_acts", 0.0))
				sum_tk += float(st.get("tackles", 0.0))
				if str(r["role"]) == "FWD":
					fwd_tackles += float(st.get("tackles", 0.0))
			reconciled = reconciled and is_equal_approx(sum_pa, float(team.get("pressure_acts", 0.0))) \
					and is_equal_approx(sum_tk, float(team.get("tackles", 0.0)))
			acts += float(team.get("pressure_acts", 0.0))
			tackles += float(team.get("tackles", 0.0))
			dhalf += float(team.get("pressure_acts_dhalf", 0.0))
			i50 += float(team.get("tackles_i50", 0.0))
			within = within and float(team.get("pressure_acts_dhalf", 0.0)) <= float(team.get("pressure_acts", 0.0)) 					and float(team.get("tackles_i50", 0.0)) <= float(team.get("tackles", 0.0))
		for ev in res["events"]:
			if str(ev.get("kind", "")) == "pressure":
				forced = true
	_check(fwd_tackles > 0.0, "Forwards record tackles (%d in %d matches)" % [fwd_tackles, MATCHES])
	_check(reconciled, "Every team's pressure acts and tackles are the sum of its players'")
	_check(BalanceGate.held(acts > tackles * 2.0, "pressure acts exceed twice tackles"), "Most pressure acts are not tackles (%d acts, %d tackles)" % [acts, tackles])
	_check(forced, "Pressure can force a turnover without a tackle")
	_check(within and dhalf > 0.0 and dhalf < acts and i50 > 0.0 and i50 < tackles,
			"Pressure acts in the defensive half (%d of %d) and tackles inside 50 (%d of %d) are counted"
			% [dhalf, acts, i50, tackles])


## Lifting one line's Pressure lifts the side's pressure: midfield and
## defence both matter now, not just the defenders. Asked of the rule itself:
## the chance a carrier is pressured comes from MatchSim._zone_pressure of the
## side pressing him (each zone's role weights times each man's Pressure), so
## a line lifted 30 must lift it in every zone. _test_rating_formula plays the
## matches and shows a harder-pressing side's acts follow.
func _test_role_pressure_matters() -> void:
	var base_sim := _sim(700)
	var base := []
	for zone in range(MatchSim.PRESS_ZONES.size()):
		base.append(base_sim._zone_pressure(1, zone))
	_check(base.size() == 3, "Three pressing zones (%d)" % base.size())
	for role in ["MID", "DEF", "FWD"]:
		var sim := _sim(700, func(sq: Squad):
			for p in sq.ground:
				if str(p["role"]) == role:
					p["attr"]["pressure"] = minf(99.0, float(p["attr"]["pressure"]) + 30.0))
		for zone in range(base.size()):
			var lifted := sim._zone_pressure(1, zone)
			_check(lifted > float(base[zone]),
					"%s Pressure raises the side's pressure in zone %d (%.2f -> %.2f)" % [role, zone, base[zone], lifted])


## A forward with elite Pressure produces more pressure acts than he did at
## ordinary Pressure - without producing all of them.
func _test_high_pressure_forward() -> void:
	var target := ""
	var probe := _sim(1)
	for p in probe.squads[1].ground:
		if str(p["role"]) == "FWD":
			target = str(p["id"])
			break
	# Sixty-four matches (director 2026-11-26, "64 matches"): sixteen read x1.24
	# once the centre-clearance tackler came from the four at the bounce (a
	# forward isn't there), where sixty-four read x1.42 (x1.44 before), so the
	# sixteen-match figure was the luck of the seeds. Under-10-games ratings
	# (director 2026-11-17): the kids around him rate lower, so he already
	# presses more at 40.
	var ordinary := _player_acts(target, 40.0, 64)
	var elite := _player_acts(target, 95.0, 64)
	_check(elite > ordinary * 1.3,
			"A high-Pressure forward generates far more pressure acts (%.1f -> %.1f a game)" % [ordinary, elite])
	_check(elite < 40.0, "...but not every one on the ground (%.1f a game)" % elite)


## Who applies the pressure goes by his tackler score (Pressure 60, speed 20,
## Durability 20: the director's ruling 25, 2026-11-15) to the power
## PRESS_PICK_POW, and the balance harness's tune key (in capitals, like every
## other) moves it.
func _test_pick_power() -> void:
	var sim := _sim(5)
	var mids: Array = sim.squads[1].ground.filter(func(p): return str(p["role"]) == "MID")
	var hi: Dictionary = mids[0]
	var lo: Dictionary = mids[1]
	hi["attr"]["pressure"] = 90.0
	lo["attr"]["pressure"] = 45.0
	var ar := sim._tackler_score(hi) / sim._tackler_score(lo)
	var mr := sim._tactic_player_mult(1, hi, "tackler") / sim._tactic_player_mult(1, lo, "tackler")
	var seen := _pick_ratio(sim, str(hi["id"]), str(lo["id"]))
	var want := pow(ar, MatchSim.PRESS_PICK_POW) * mr
	_check(absf(seen / want - 1.0) < 0.1,
			"A 90-Pressure mid is picked to press %.2f times as often as a 45 (%.2f expected)" % [seen, want])
	MatchSim.tune["PRESS_PICK_POW"] = 2.0
	var tuned := _pick_ratio(sim, str(hi["id"]), str(lo["id"]))
	MatchSim.tune.erase("PRESS_PICK_POW")
	var want2 := pow(ar, 2.0) * mr
	_check(absf(tuned / want2 - 1.0) < 0.1,
			"The PRESS_PICK_POW tune key moves it (%.2f at 2.0, %.2f expected)" % [tuned, want2])


func _pick_ratio(sim: MatchSim, hi: String, lo: String) -> float:
	var n_hi := 0
	var n_lo := 0
	for i in range(30000):
		var id := str((sim._pick_presser(1, 1) as Dictionary)["id"])
		if id == hi:
			n_hi += 1
		elif id == lo:
			n_lo += 1
	return float(n_hi) / float(maxi(1, n_lo))


func _player_acts(id: String, pressure: float, matches := MATCHES) -> float:
	var total := 0.0
	for i in range(matches):
		var res := _sim(900 + i, func(sq: Squad):
			for p in sq.ground:
				if str(p["id"]) == id:
					p["attr"]["pressure"] = pressure).run()
		total += float((res["players"].get(id, {}) as Dictionary).get("pressure_acts", 0.0))
	return total / matches


func _test_rating_formula() -> void:
	var a := {"pressure_acts": 180.0, "pressure_wins": 40.0, "disposals": 350.0}
	var b := {"pressure_acts": 160.0, "pressure_wins": 30.0, "disposals": 380.0}
	_check(MatchSim.pressure_rating(a, b) == roundi(100.0 * 220.0 / 380.0),
			"Pressure rating: acts plus stopped moves per 100 opposition disposals")
	# The same acts against fewer opposition disposals is a better rating.
	var fewer := b.duplicate()
	fewer["disposals"] = 300.0
	_check(MatchSim.pressure_rating(a, fewer) > MatchSim.pressure_rating(a, b),
			"More pressure per opposition disposal rates higher, not just more acts")
	_check(MatchSim.pressure_rating(a, {"disposals": 0.0}) == 0, "No opposition ball, no rating")
	# Across real matches the rating tracks the side's pressure personnel.
	var base := _mean_rating(Callable())
	var lifted := _mean_rating(func(sq: Squad):
		for p in sq.ground:
			p["attr"]["pressure"] = minf(99.0, float(p["attr"]["pressure"]) + 25.0))
	_check(lifted > base + 2.0, "A harder-pressing side earns a better pressure rating (%.1f -> %.1f)" % [base, lifted])


func _mean_rating(edit: Callable) -> float:
	var total := 0.0
	for i in range(MATCHES):
		var res := _sim(1100 + i, edit).run()
		total += MatchSim.pressure_rating(res["team"][1], res["team"][0])
	return total / MATCHES


## A tackle is also a pressure act: 2 + 1 = 3 in all, as before. Pressure
## without a tackle is worth 1.
func _test_player_rating() -> void:
	_check(MatchNotes.rating({"tackles": 1, "pressure_acts": 1}) == 3, "A tackle is worth 3 in all, not 4")
	_check(MatchNotes.rating({"pressure_acts": 1}) == 1, "A pressure act without a tackle is worth 1")
	_check(MatchNotes.rating({"pressure_acts": 25}) < 30,
			"Pressure alone does not make a big game (%d for 25 acts)" % MatchNotes.rating({"pressure_acts": 25}))


## The inside-50 kick's Creating lifts the shot, within a narrow band
## (below the Playmaker threshold, which adds its own 5%).
func _test_creating() -> void:
	var sim := _sim(5)
	var shooter: Dictionary = sim.squads[0].ground.filter(func(p): return str(p["role"]) == "FWD")[0]
	var low := {"id": "f_low", "role": "MID", "attr": {"vision": 30.0}}
	# One under the Playmaker line (Vision 70 since the rebuild), so the trait's
	# own lift stays out of this ratio.
	var high := {"id": "f_high", "role": "MID", "attr": {"vision": float(Traits.DEFS["playmaker"]["min"]) - 1.0}}
	var p_low := sim.shot_chance(0, shooter, true, false, false, low)
	var p_high := sim.shot_chance(0, shooter, true, false, false, high)
	_check(p_high > p_low, "A creative inside-50 kick makes a better shot")
	_check(p_high / p_low < 1.10, "...by a restrained amount (%.3f x)" % (p_high / p_low))


## Watched matches (quarter by quarter, with moments) run the same pressure.
func _test_live_path() -> void:
	var sim := _sim(21)
	sim.moment_side = 0
	while sim.current_quarter <= 4:
		sim.begin_quarter()
		while not sim.continue_quarter():
			sim.resolve_moment(int(sim.pending_moment.get("default", 0)))
		sim.end_quarter()
	var res := sim.result()
	var fwd_tackles := 0.0
	for side in range(2):
		for r in res["roster"][side]:
			if str(r["role"]) == "FWD":
				fwd_tackles += float((res["players"].get(str(r["id"]), {}) as Dictionary).get("tackles", 0.0))
	_check(float(res["team"][0].get("pressure_acts", 0.0)) > float(res["team"][0].get("tackles", 0.0))
			and fwd_tackles > 0.0, "A watched match credits pressure acts and forward tackles the same way")


## The laws (director, 2026-12-04): a man who has marked it or been paid a free
## takes his kick untouched (no tackle, no rushed turnover, no smother) unless he
## plays on; once he plays on he can be. Read off the log: each tackle, forced
## turnover or smother against the run of events of the man it was on.
func _test_set_kick_protected() -> void:
	var on_set := 0
	var on_played := 0
	var yes := 0
	var no := 0
	for i in range(MATCHES):
		var res := _sim(300 + i).run()
		var run := []
		for ev in res["events"]:
			var k := str(ev.get("kind", ""))
			if k in ["sub", "moment", "injury"]:
				continue
			if k in ["tackle", "pressure", "smother"] and not run.is_empty():
				var got_set := false
				for r in run:
					got_set = got_set or (str(r.get("kind", "")) in ["mark", "free", "fifty"]
							and int(r.get("side", -1)) != int(ev.get("side", -1)))
				if got_set:
					if bool((run[run.size() - 1] as Dictionary).get("play_on", false)):
						on_played += 1
					else:
						on_set += 1
			if ev.has("play_on") and not bool(ev.get("kick_in", false)):
				if bool(ev["play_on"]):
					yes += 1
				else:
					no += 1
			var pid := str(ev.get("player_id", ""))
			if run.is_empty() or str((run[run.size() - 1] as Dictionary).get("player_id", "")) != pid:
				run = []
			run.append(ev)
	_check(on_set == 0, "Nobody tackles, rushes or smothers a man taking his kick after a mark or free (%d did)" % on_set)
	_check(on_played > 0, "A man who plays on can be tackled or pressured (%d were)" % on_played)
	var share := float(yes) / maxf(1.0, float(yes + no))
	_check(yes + no > 300 and share > 0.18 and share < 0.34,
			"About 1 in 4 marks and frees are played on (%d of %d)" % [yes, yes + no])


## The play-on chance: 25.6% under Balanced at the league's average Speed (62),
## the plan's own figure under Attack Corridor (35%) and Controlled Tempo (15%),
## 10% under Slow it down, all scaled by his Speed over 62.
func _test_play_on_chance() -> void:
	var sim := _sim(300)
	var p: Dictionary = (sim.squads[0] as Squad).ground[0]
	var sp := sim._skill(p, "speed")
	var at := func(): return sim.play_on_chance(0, p)
	(sim.tactics[0] as Dictionary)["gameplan"] = "balanced"
	_check(is_equal_approx(at.call(), clampf(0.256 * sp / 62.0, 0.0, 1.0)), "Balanced: 25.6% x Speed / 62")
	(sim.tactics[0] as Dictionary)["gameplan"] = "attacking"
	_check(is_equal_approx(at.call(), clampf(0.35 * sp / 62.0, 0.0, 1.0)), "Attack Corridor: 35% x Speed / 62")
	(sim.tactics[0] as Dictionary)["gameplan"] = "controlled"
	_check(is_equal_approx(at.call(), clampf(0.15 * sp / 62.0, 0.0, 1.0)), "Controlled Tempo: 15% x Speed / 62")
	(sim.bursts[0] as Dictionary)["hold"] = 5
	_check(is_equal_approx(at.call(), clampf(0.10 * sp / 62.0, 0.0, 1.0)), "Slow it down: 10% x Speed / 62")
