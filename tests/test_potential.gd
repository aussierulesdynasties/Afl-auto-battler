extends RefCounted
const Ovr := preload("res://tests/ovr.gd")
## Potential (POT) regression suite: every player has a sane POT, recent
## history spots the injured stars (rehab year), draft pedigree lifts young
## high picks, the age curves and breakouts move ratings, a career's end
## takes them down,
## training is cheaper below POT, draft rank drives prospect POT, and POT
## survives a save (old saves get backfilled).
## Run through tests/run_potential_tests.gd.

var failures: Array[String] = []
var checks := 0

## Every season and draft here is seeded (C15): a clock seed makes a different
## league each run.
const SUITE_SEED := 2027
const BalanceGate := preload("res://tests/balance_gate.gd")


func run() -> void:
	failures.clear()
	checks = 0
	GameState.replay_seed = SUITE_SEED
	GameDB.reload()
	_t("_test_every_player_has_potential")
	_t("_test_history_and_pedigree")
	_t("_test_summer_adds_nothing")
	_t("_test_growth_pace")
	_t("_test_summer_fall")
	_t("_test_age_curves")
	_t("_test_breakouts")
	_t("_test_career_rolls")
	_t("_test_draftee_potential")
	_t("_test_draftee_bands")
	_t("_test_pick_values")
	_t("_test_save_and_backfill")
	_t("_test_fine_wine_real_players")
	_t("_test_fine_wine_draftee_rate")
	_t("_test_body_ends_careers")
	_t("_test_talked_round_by_durability")
	_t("_test_clubs_move_on")
	_t("_test_trade_prices")
	_t("_test_night_picks_at_list_price")
	_t("_test_club_labels_hold")
	_t("_test_super_draft_known")
	_t("_test_pick_values_remembered")
	_t("_test_legacy_hand_potentials")
	_t("_test_class_fills_lists")
	_t("_test_talk_round")
	_t("_test_best_offer_wins")
	_t("_test_rivals_use_their_scouts")
	_t("_test_picks_by_own_scouts")
	_t("_test_nobody_is_traded_twice")
	_t("_test_good_kids_where_a_club_is_full")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Potential", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _real(name: String) -> Dictionary:
	for p in GameDB.players:
		if str(p["real_name"]) == name:
			return p
	return {}


func _test_every_player_has_potential() -> void:
	var ok := true
	var capped := true
	for p in GameDB.players + GameDB.draftees:
		if not p.has("potential") or int(p["potential"]) < int(Ovr.of(p)) \
				or int(p["potential"]) > Potential.MAX_POT:
			ok = false
		# Real history and draft pedigree may go past the generated caps.
		if p.has("history") or p.has("drafted_pick"):
			continue
		var cap := int(Potential.ROLE_CAP.get(str(p["role"]), 99))
		if int(p["potential"]) > maxi(cap, int(Ovr.of(p))):
			capped = false
	_check(ok, "Every player and prospect has a POT between his rating and the max")
	_check(capped, "Generated POTs respect the position caps")
	var reid := _real("Harley Reid")
	var bont := _real("Marcus Bontempelli")
	_check(int(reid["potential"]) - int(Ovr.of(reid)) > int(bont["potential"]) - int(Ovr.of(bont)),
			"A 21-year-old has more headroom than a 30-year-old (Reid %d/%d, Bontempelli %d/%d)" % [
			int(Ovr.of(reid)), int(reid["potential"]), int(Ovr.of(bont)), int(bont["potential"])])
	var pot_a := int(reid["potential"])
	GameDB.reload()
	_check(int(_real("Harley Reid")["potential"]) == pot_a, "POT is stable across reloads")


func _test_history_and_pedigree() -> void:
	var have_history := 0
	for p in GameDB.players:
		if p.has("history"):
			have_history += 1
	_check(have_history > 500, "Most players carry rated past seasons (%d)" % have_history)
	# The injured stars: short 2026, strong recent seasons. His rating is his
	# 2026 attributes (the rebuild deletes Ratings.rate_on_record,
	# docs/RATING_REBUILD.md §1); his record shows in his POT, above it.
	# Darcy Moore left the list with the 3-season ratings (#2521): they count
	# his 2024 and 2025, so his rating already meets his POT (86, 86).
	for name in ["Connor Rozee", "Sam Darcy"]:
		var p := _real(name)
		_check(int(p["potential"]) > int(Ovr.of(p)),
				"%s's record lifts his POT above his short 2026 (%d now, POT %d)" % [
				name, int(Ovr.of(p)), int(p["potential"])])
	# The rehab year is for the one whose best season still sits well above
	# that record: Sam Darcy (96 in 2025 on 17 games, 82 the year before).
	var darcy := _real("Sam Darcy")
	_check(bool(darcy.get("rehab", false)) and int(darcy["potential"]) > int(Ovr.of(darcy)),
			"Sam Darcy is flagged for a rehab year (%d now, POT %d)" % [
			int(Ovr.of(darcy)), int(darcy["potential"])])
	# A full, healthy 2026 is not a rehab case, however good the history.
	var daicos := _real("Nick Daicos")
	_check(not daicos.has("rehab"), "A player with a full 2026 gets no rehab year")
	# Pedigree: the same young player with a top pick gets a higher ceiling.
	var young := {}
	for p in GameDB.players:
		if float(p["age"]) <= 21.0 and int(Ovr.of(p)) < 78 and not p.has("history"):
			young = p.duplicate(true)
			break
	if not young.is_empty():
		var plain := young.duplicate(true)
		plain.erase("potential")
		plain.erase("drafted_type")
		plain.erase("drafted_pick")
		Potential.assign(plain)
		var top := plain.duplicate(true)
		top.erase("potential")
		top["drafted_type"] = "national"
		top["drafted_pick"] = 1
		Potential.assign(top)
		var rookie := plain.duplicate(true)
		rookie.erase("potential")
		rookie["drafted_type"] = "rookie"
		rookie["drafted_pick"] = 1
		Potential.assign(rookie)
		_check(int(top["potential"]) > int(plain["potential"]),
				"A young pick-1 player has a higher ceiling (%d vs %d)" % [
				int(top["potential"]), int(plain["potential"])])
		_check(int(rookie["potential"]) == int(plain["potential"]),
				"A rookie-draft listing carries no pedigree bonus")


func _age_once(p: Dictionary, year := 2027) -> Dictionary:
	var copy: Dictionary = p.duplicate(true)
	Prospects.age_player(copy, year)
	return copy


## The summer adds nothing on its own (director 2026-11-17, the age jump and
## the free points removed): a player grows only from the XP he earns.
func _test_summer_adds_nothing() -> void:
	var moved := 0
	var young := 0
	for p in GameDB.players:
		if float(p["age"]) > 23.0:
			continue
		young += 1
		var after := _age_once(p)
		if after["attr"] != p["attr"]:
			moved += 1
	_check(young > 0 and moved == 0, "Ageing a year changes no young player's attributes (%d of %d moved)" % [moved, young])


## His pace (director 2026-11-17): a kid at 60 who plays every ordinary game
## reaches potential 65 / 70 / 75 / 80 / 85+ after 65 / 100 / 125 / 140 / 150
## games, the same rate for the same potential, the 65 rate below 65. On the
## 12 Dec scale: a kid at 70.8, potentials 74.4 / 78 / 81.6 / 85.2 / 88.8+; a
## whole POT between two rows reads its games off the straight line.
func _test_growth_pace() -> void:
	_check(Growth.PACE == [[74.4, 65], [78.0, 100], [81.6, 125], [85.2, 140], [88.8, 150]]
			and is_equal_approx(Growth.DRAFT_BASE, 70.8), "The pace table is his, on the 12 Dec scale (%s from %.2f)" % [
			str(Growth.PACE), Growth.DRAFT_BASE])
	# 75: 65 + 35 x 0.6 / 3.6; 82: 125 + 15 x 0.4 / 3.6; 85: 125 + 15 x 3.4 / 3.6.
	var want := {75: 70.83, 78: 100.0, 82: 126.67, 85: 139.17, 89: 150.0, 96: 150.0}
	var got := {}
	var pace_ok := true
	for pot in want:
		got[pot] = snappedf(Growth.games_to_potential(pot), 0.01)
		pace_ok = pace_ok and absf(Growth.games_to_potential(pot) - float(want[pot])) < 0.01
	_check(pace_ok, "Between rows the games fill in evenly, and 89 and up take 150 (%s)" % str(got))
	_check(Growth.points_per_game(71) == Growth.points_per_game(74), "Under 74.4 a game earns what a potential-74.4 game earns")
	_check(absf(Growth.points_per_game(96) * 150.0 - 25.2) < 0.01,
			"Potential 96 earns 25.2 points in 150 games (95 earned 35 on the 1 Dec scale)")
	# Played out with the real grant and spending: a potential-89 midfielder
	# at 71 gets there in about 150 games.
	var base: Dictionary = {}
	for p in GameDB.players:
		if str(p.get("role", "")) == "MID" and not (p.get("attr", {}) as Dictionary).is_empty():
			base = (p as Dictionary).duplicate(true)
			break
	base["id"] = "pace_mid"
	# A plain midfielder: the first one in the data may be a utility, whose
	# headline OVR carries Rating.UTILITY_BONUS on top of his attributes.
	base.erase("utility")
	base["gm"] = 18.0
	base["sample"] = 18.0
	Ovr.to(base, 71)
	base["potential"] = 89
	base["xp"] = 0.0
	base["xp_match"] = 0.0
	var games := 0
	while int(Rating.ovr(base)) < 89 and games < 400:
		Growth.play_games(base, 1)
		games += 1
	_check(games >= 140 and games <= 160, "A potential-89 midfielder from 71 reaches 89 after about 150 games (%d)" % games)


## His last season (director 2026-11-17): from his last season on, the
## season's gains all go and he falls 1.44, then 2.16 (2 and 3 before the
## 12 Dec rescale), whole points 1 then 2. Before that the age curves
## move him (RATING_REBUILD §4, in place of the take-back past his peak).
func _test_summer_fall() -> void:
	var k := "kicking"
	# A Midfielder: a Mid-Forward's blended OVR can skip a number (Jordan
	# Dawson's 3-season attributes did, on the 1 Dec scale), so his fall
	# can't land on 2.
	var old: Dictionary = (_real("Zach Merrett") as Dictionary).duplicate(true)
	old["id"] = "falls"
	old["career_last"] = 2035.0
	old["season_gains"] = {k: 3}
	# His own position's OVR: the fall sets that one (a hybrid's headline can
	# move a point more or less).
	var ov := int(Rating.ovr_at_own(old))
	Growth.summer(old, 2035)
	var first := ov - int(Rating.ovr_at_own(old))
	# The game clears the season's gains each summer (GameState).
	old.erase("season_gains")
	var ov2 := int(Rating.ovr_at_own(old))
	Growth.summer(old, 2036)
	var second := ov2 - int(Rating.ovr_at_own(old))
	_check(first >= 1 and second == 2, "From his last season he falls: the season's gains and 1, then 2 (%d, %d)" % [first, second])
	var before: Dictionary = (_real("Jordan Dawson") as Dictionary).duplicate(true)
	before["id"] = "not_yet"
	before["career_last"] = 2035.0
	before["season_gains"] = {k: 3}
	var at: Dictionary = (before["attr"] as Dictionary).duplicate()
	Growth.summer(before, 2034)
	_check(before["attr"] == at, "Before his last season the summer keeps what he gained")
	var hurt: Dictionary = (_real("Jordan Dawson") as Dictionary).duplicate(true)
	hurt["id"] = "hurt"
	hurt["career_last"] = 2035.0
	hurt["games_missed_injured"] = 10
	Growth.summer(hurt, 2030)
	_check(float(hurt["career_last"]) == 2034.75, "A season with 10 games missed injured takes a quarter of a season off (%.2f)" % float(hurt["career_last"]))


## A player at 50 in every attribute, `age` and `pot` (0: no ceiling).
func _fifty(age: float, pot: int) -> Dictionary:
	var p: Dictionary = (_real("Jordan Dawson") as Dictionary).duplicate(true)
	p["id"] = "ages_%d" % int(age)
	for key in p["attr"]:
		p["attr"][key] = 50
	p["age"] = age
	p["potential"] = pot
	p.erase("age_carry")
	return p


## RATING_REBUILD §4, the age curves, a little each regular round: Speed holds
## to 26, -1.5 a season from 27 and -3 from 31; Strength holds to 31 and -1 a
## season from 32 (director 2026-11-25, "Blueprint curves"); the rest move by
## the real players' average at each age (data/age_curves.csv).
func _test_age_curves() -> void:
	_check(Growth.age_change("speed", 26) == 0.0 and Growth.age_change("speed", 27) == -1.5
			and Growth.age_change("speed", 30) == -1.5 and Growth.age_change("speed", 31) == -3.0,
			"Speed holds to 26, then -1.5 a season from 27 and -3 from 31")
	_check(Growth.age_change("strength", 31) == 0.0 and Growth.age_change("strength", 32) == -1.0,
			"Strength holds to 31, then -1 a season from 32")
	_check(Growth.age_change("kicking", 20) > 0.0 and Growth.age_change("endurance", 19) > 0.0
			and Growth.age_change("kicking", 60) == 0.0 and Growth.age_change("discipline", 25) == 0.0,
			"A young player's skills rise with age; an age or attribute with no curve moves nothing")
	# A season of rounds: each attribute moves its season's change, a whole point at a time.
	var young := _fifty(20.4, 0)
	for r in 24:
		Growth.age_step(young, 1.0 / 24.0)
	var season_ok := true
	for key in Attributes.KEYS:
		if absf(float(int(young["attr"][key]) - 50) - Growth.age_change(key, 20)) >= 1.0:
			season_ok = false
	_check(season_ok, "Over 24 rounds a 20-year-old moves each attribute its season's change, short of a part point (Endurance 50 to %d, %.2f a season)"
			% [int(young["attr"]["endurance"]), Growth.age_change("endurance", 20)])
	# At his POT the rises wait; the falls do not.
	var capped := _fifty(20.0, 0)
	capped["potential"] = int(Rating.ovr(capped))
	for r in 24:
		Growth.age_step(capped, 1.0 / 24.0)
	var rose := false
	for key in Attributes.KEYS:
		rose = rose or int(capped["attr"][key]) > 50
	var slows := _fifty(31.0, 0)
	slows["potential"] = int(Rating.ovr(slows))
	for r in 24:
		Growth.age_step(slows, 1.0 / 24.0)
	_check(not rose and int(slows["attr"]["speed"]) == 47 and int(slows["attr"]["strength"]) == 50,
			"At his POT a 20-year-old's rises wait, and a 31-year-old still slows (Speed 50 to %d, Strength 50 to %d)"
			% [int(slows["attr"]["speed"]), int(slows["attr"]["strength"])])
	# Every club's list ages the same way.
	var lists := {"AAA": [_fifty(33.0, 0)], "BBB": [_fifty(33.0, 0)]}
	Growth.age_round(lists, 1)
	_check(int(lists["AAA"][0]["attr"]["speed"]) == 47 and int(lists["BBB"][0]["attr"]["speed"]) == 47
			and int(lists["AAA"][0]["attr"]["strength"]) == 49,
			"A round ages every club's players: at 33 a whole season takes 3 Speed and 1 Strength")
	# A player made older than his first season carries the seasons in between.
	var aged := Growth.age_attrs({"kicking": 40, "speed": 60}, 19, 22)
	var want := int(round(40.0 + Growth.age_change("kicking", 19) + Growth.age_change("kicking", 20) + Growth.age_change("kicking", 21)))
	_check(int(aged["kicking"]) == want and int(aged["speed"]) == 60,
			"Made at 22, a player carries the changes at 19, 20 and 21 (Kicking 40 to %d) and Speed holds that young" % int(aged["kicking"]))


## Breakouts (director 2026-11-17 "Always 5 to 8", "75 and keeps it";
## 2026-12-16 "fix"): his OVR rises 5 to 8 and he keeps it, even past his
## potential; the points go to the three attributes his position weighs most.
func _test_breakouts() -> void:
	var top: Array = Growth.top_weighted("Midfielder")
	var w: Dictionary = Rating.WEIGHTS["Midfielder"]
	var heaviest := top.size() == 3
	for k in w:
		if not top.has(k) and top.size() == 3 and int(w[k]) > int(w[top[2]]):
			heaviest = false
	_check(heaviest and top[0] == "contested_ball",
			"A midfielder's breakout goes to the three attributes his position weighs most (%s)" % str(top))
	var jumps := {}
	var shape_ok := true
	var past_pot := false
	for year in range(2030, 2230):
		var p := _fifty(24.0, 0)
		p["id"] = "breaks_%d" % year
		p["apos"] = "Midfielder"
		for key in p["attr"]:
			p["attr"][key] = 54      # reads about OVR 80, inside the breakout band
		var ov := int(Rating.ovr(p))
		p["potential"] = ov       # already at his potential
		var was: Dictionary = (p["attr"] as Dictionary).duplicate()
		var got := Growth.breakouts("AAA", [p], year)
		if got.is_empty():
			continue
		var rise := int(Rating.ovr(p)) - ov
		jumps[rise] = true
		if rise < 5 or rise > 8 or int(got[0][1]) != rise or (p["breakouts"] as Array) != [[year, rise]]:
			shape_ok = false
		var moves := []
		for key in Attributes.KEYS:
			var moved := int(p["attr"][key]) - int(was[key])
			if key in top:
				moves.append(moved)
			elif moved != 0:
				shape_ok = false
		if moves.max() - moves.min() > 1 or moves.min() <= 0:
			shape_ok = false
		if int(Rating.ovr(p)) > int(p["potential"]):
			past_pot = true
	_check(not jumps.is_empty() and shape_ok,
			"A breakout lifts his OVR 5 to 8, spread evenly over those three and nothing else (rises seen %s)" % str(jumps.keys()))
	_check(jumps.size() >= 3, "Breakout rises vary across 5 to 8 (seen %s)" % str(jumps.keys()))
	_check(past_pot, "A breakout can pass his potential and he keeps it")
	# A player whose weighted attributes are all 99 can't rise: the lift stops.
	var top_p := _fifty(24.0, 0)
	top_p["apos"] = "Midfielder"
	for key in top_p["attr"]:
		top_p["attr"][key] = 99
	Growth.breakout_lift(top_p, 120)
	_check(int(Rating.ovr(top_p)) <= 99, "The breakout lift stops at 99")


## His career length (director 2026-11-17): a retired real player keeps his
## real last season; anyone else rolls from real careers with a similar peak,
## never shorter than the seasons he has played plus one; a Fine Wine player
## rolls from Fine Wine careers, which run longer.
func _test_career_rolls() -> void:
	var real := {"id": "real_last", "real_last": 2010, "potential": 85}
	_check(Growth.career_last(real, 2005) == 2010.0, "A real player's own last season stands")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var plain := 0.0
	var fine := 0.0
	var short := 0
	# POT 78: about the 90th percentile of the real peaks in classes.csv on
	# the attributes' scale (RATING_REBUILD), as 85 was on the old one (70
	# before the 12 Dec rescale).
	for i in range(300):
		plain += float(Growth.roll_seasons(78, false, 1, rng))
		fine += float(Growth.roll_seasons(78, true, 1, rng))
		if Growth.roll_seasons(85, false, 12, rng) < 12:
			short += 1
	plain /= 300.0
	fine /= 300.0
	_check(short == 0, "A roll is never shorter than the seasons played plus one")
	_check(fine >= plain + 2.0, "Fine Wine careers run longer (%.1f seasons against %.1f)" % [fine, plain])


## Row 65 (director 4.Q9, 2026-11-04): picks 1-5 about 60-62 and picks 6-20 about
## 55-58 (70.8-72.6 and 67.2-69.36 on the 12 Dec scale), balance-gated: since the rating rebuild a draftee is his type's ranges
## at his talent (RATING_REBUILD §4), so the bands are measured here, not set.
## Bands by consensus rank, for twelve generated classes as a career drafts them
## (after their pool year) and the real 2026 class.
func _band_means(cls: Array) -> Dictionary:
	var acc := {"top_o": 0.0, "top_n": 0, "mid_o": 0.0, "mid_n": 0, "late_o": 0.0, "late_n": 0}
	for p in cls:
		var r := int(p["draft_rank"])
		var key := "top" if r <= 5 else ("mid" if r <= 20 else ("late" if r <= 40 else ""))
		if key == "":
			continue
		acc[key + "_o"] += float(Ovr.of(p))
		acc[key + "_n"] += 1
	return acc


func _classes() -> Array:
	var out: Array = []
	for y in range(2027, 2039):
		out.append_array(Prospects.age_pool(Prospects.generate_class(y, 900 + y), y, {}))
	return out


func _test_draftee_bands() -> void:
	_check(GameDB.draftees.size() >= 40, "The real 2026 class is loaded (%d)" % GameDB.draftees.size())
	for arm in [["generated", _classes()], ["real 2026", GameDB.draftees]]:
		var now := _band_means(arm[1])
		_check(int(now["top_n"]) >= 5 and int(now["mid_n"]) >= 15 and int(now["late_n"]) >= 20,
				"%s: every band has picks (%d, %d, %d)" % [arm[0], now["top_n"], now["mid_n"], now["late_n"]])
		var top: float = now["top_o"] / maxf(1.0, now["top_n"])
		var mid: float = now["mid_o"] / maxf(1.0, now["mid_n"])
		var late: float = now["late_o"] / maxf(1.0, now["late_n"])
		_check(top > mid and mid > late, "%s: talent runs in rank order (picks 1-5 %.1f, 6-20 %.1f, 21-40 %.1f)" % [arm[0], top, mid, late])
		_check(BalanceGate.held(top >= 70.8 and top <= 72.6, "picks 1-5 draftee band"), "%s: picks 1-5 start about 71-73 (%.1f)" % [arm[0], top])
		_check(BalanceGate.held(mid >= 67.2 and mid <= 69.36, "picks 6-20 draftee band"), "%s: picks 6-20 start about 67-69 (%.1f)" % [arm[0], mid])
	# The pool year (row 65): a generated class is drafted at the rating and the age it was made
	# with (DraftAges). Passed over, he plays no AFL games, so he earns no XP and stays
	# where he is (director 2026-11-17: a player grows only from the XP he earns).
	var fresh := Prospects.generate_class(2030, 4)
	var made: Dictionary = (fresh[0] as Dictionary).duplicate(true)
	var pooled: Array = Prospects.age_pool(fresh, 2030, {})
	var kid: Dictionary = pooled[0]
	_check(int(Ovr.of(kid)) == int(Ovr.of(made)) and int(kid["potential"]) == int(made["potential"])
			and is_equal_approx(float(kid["age"]), float(made["age"])),
			"His class's pool year leaves his age and his rating (%d v %d)" % [int(Ovr.of(kid)), int(Ovr.of(made))])
	var grew := 0
	for q in Prospects.age_pool(pooled.duplicate(true), 2031, {}):
		var was: Dictionary = {}
		for r in pooled:
			if str(r["id"]) == str(q["id"]):
				was = r
		if not was.is_empty() and int(Ovr.of(q)) > int(Ovr.of(was)):
			grew += 1
	_check(grew == 0, "Passed over, a prospect does not grow without games (%d of %d grew)" % [grew, pooled.size()])


## Director 2026-10-14, "hold pick values where they are" (today's values, 12 classes, a
## rebuilding club: pick 1 about 1.9, pick 10 about 1.3, pick 30 about 0.7), balance-gated.
func _pick_value_at(pick: int) -> float:
	var t := 0.0
	for c in range(12):
		var ranked: Array = TradeValue.rank_prospects(Prospects.generate_class(2027 + c, 700 + c))
		t += TradeValue.pick_value([[pick, 1.0]], ranked, "rebuilding")
	return t / 12.0


func _test_pick_values() -> void:
	var last := INF
	for e in [[1, 1.9], [10, 1.3], [30, 0.7]]:
		var now := _pick_value_at(int(e[0]))
		_check(now < last, "An earlier pick is worth more (pick %d %.2f)" % [int(e[0]), now])
		last = now
		_check(BalanceGate.held(absf(now - float(e[1])) <= 0.15, "rebuilding-club pick value"), "Pick %d is worth about %.1f to a rebuilding club (%.2f)" % [int(e[0]), float(e[1]), now])


func _test_draftee_potential() -> void:
	var top := []
	var late := []
	for p in GameDB.draftees:
		if int(p["draft_rank"]) <= 10:
			top.append(int(p["potential"]))
		elif int(p["draft_rank"]) > 40:
			late.append(int(p["potential"]))
	var avg := func(a: Array) -> float:
		var t := 0.0
		for x in a:
			t += float(x)
		return t / maxf(1.0, float(a.size()))
	_check(avg.call(top) > avg.call(late) + 3.6, "Top-10 picks carry more POT than late picks")
	var gen := Prospects.generate_class(2027)
	var all_ok := true
	for p in gen:
		if not p.has("potential") or int(p["potential"]) < int(Ovr.of(p)):
			all_ok = false
	_check(all_ok and not gen.is_empty(), "Generated draft classes get a POT")
	var d: Dictionary = GameDB.draftees[0].duplicate(true)
	var before := int(d["potential"])
	Prospects.project(d)
	_check(int(d["potential"]) == before, "Re-projecting a prospect keeps the same POT")


func _test_save_and_backfill() -> void:
	GameState.reset()
	GameState.start_season("WBD", GameDB.club_list("WBD"))
	# No round is played: what is saved is on every player from the first day.
	# Sam Darcy is the rehab case the record still leaves (_test_history_and_pedigree).
	var darcy := {}
	for q in GameState.my_list:
		if str(q["real_name"]) == "Sam Darcy":
			darcy = q
	var pot_before := int(darcy["potential"])
	GameState.save_career()
	GameState.load_career()
	var loaded := GameState.list_player(str(darcy["id"]))
	_check(int(loaded.get("potential", 0)) == pot_before and bool(loaded.get("rehab", false)),
			"POT and the rehab flag survive a save")
	_check(loaded.has("history") and loaded.has("drafted_pick"),
			"History and draft pedigree survive a save")
	# A save written before POT existed: strip it and reload.
	for code in GameState.season.lists:
		for p in GameState.season.lists[code]:
			p.erase("potential")
			p.erase("rehab")
	# An old save from before his first game: rated as the dataset has him.
	var orig: Dictionary = GameDB.player_by_id(str(darcy["id"]))
	var at_start := GameState.list_player(str(darcy["id"]))
	at_start["attr"] = (orig["attr"] as Dictionary).duplicate()
	Ovr.to(at_start, int(Ovr.of(orig)))
	GameState.save_career()
	GameState.load_career()
	var missing := 0
	for code in GameState.season.lists:
		for p in GameState.season.lists[code]:
			if not p.has("potential"):
				missing += 1
	_check(missing == 0, "Loading an old save fills in every POT")
	var back := GameState.list_player(str(darcy["id"]))
	_check(int(back.get("potential", 0)) == pot_before and bool(back.get("rehab", false)),
			"An old save picks up the dataset's POT and rehab year")


## Fine Wine (director, 2026-11-13): the real players named carry it, by their
## real careers; a created player with the same name does not.
func _test_fine_wine_real_players() -> void:
	for name in ["Scott Pendlebury", "Dayne Zorko", "Max Gawn"]:
		var p := _real(name)
		_check(not p.is_empty() and Traits.of(p).has("fine_wine"), "%s carries Fine Wine (%s)" % [name, str(Traits.of(p))])
	var young := _real("Nick Daicos")
	_check(not young.is_empty() and not Traits.fine_wine(young), "A young player does not have it")
	var namesake: Dictionary = _real("Scott Pendlebury").duplicate(true)
	namesake["generated"] = true
	_check(not Traits.fine_wine(namesake), "A created player who shares the name does not inherit it")
	# A Legacy start's veteran, by his real career (still listed at 40).
	_check(Traits.fine_wine({"real_name": "Dustin Fletcher", "dob": "1975-05-07"}), "Dustin Fletcher (143 games at 32+) has it")
	_check(Traits.fine_wine({"real_name": "Michael Tuck", "dob": "1953-06-24"}), "Michael Tuck (161 games at 32+) has it")
	var carriers := 0
	for p in GameDB.players:
		if Traits.fine_wine(p):
			carriers += 1
			_check(int(str(p["dob"]).substr(0, 4)) <= Prospects.FINE_WINE_RECORD_BORN,
					"%s has it only by a career old enough to show it" % str(p["real_name"]))
	print("Fine Wine on the 2026 lists: %d" % carriers)
	_check(carriers == 10, "The ten approved players on the 2026 lists have it (%d)" % carriers)
	var earn := str(Traits.EARNED["fine_wine"]["earn"])
	_check(earn.contains("1 draftee in %d" % int(round(1.0 / Traits.FINE_WINE_DRAFTEE_ODDS))),
			"The look-up states the draftee odds the game rolls (%s)" % earn)
	_check(Traits.label("fine_wine") == "Fine Wine", "Fine Wine reads Fine Wine")


## The draftee roll lands near the set odds, and generated classes carry it.
func _test_fine_wine_draftee_rate() -> void:
	var total := 0
	var hits := 0
	for b in range(400):
		var cls := []
		for i in range(50):
			cls.append({"generated": true})
		Prospects.roll_fine_wine(cls, "test-%d" % b)
		for p in cls:
			total += 1
			hits += 1 if bool(p.get("fine_wine", false)) else 0
	var rate := float(hits) / float(total)
	print("Fine Wine draftee roll: %d of %d (%.2f%%)" % [hits, total, 100.0 * rate])
	_check(absf(rate - Traits.FINE_WINE_DRAFTEE_ODDS) < 0.003,
			"Draftees roll Fine Wine at about the set odds (%.2f%% of %d, set %.2f%%)" % [
			100.0 * rate, total, 100.0 * Traits.FINE_WINE_DRAFTEE_ODDS])
	# A real draftee rolls; a real player whose career could already show it does not.
	var kids := []
	var veterans := []
	for i in range(4000):
		kids.append({"dob": "2008-05-01"})
		veterans.append({"dob": "1985-05-01"})
	Prospects.roll_fine_wine(kids, "kids")
	Prospects.roll_fine_wine(veterans, "veterans")
	_check(kids.any(func(p): return bool(p.get("fine_wine", false))) and not veterans.any(func(p): return bool(p.get("fine_wine", false))),
			"A real draftee rolls; a real veteran's record decides")
	var in_classes := 0
	var prospects := 0
	for year in range(2027, 2067):
		for p in Prospects.generate_class(year, 7):
			prospects += 1
			in_classes += 1 if Traits.of(p).has("fine_wine") else 0
	print("Fine Wine in generated classes: %d of %d prospects over 40 drafts" % [in_classes, prospects])
	_check(in_classes > 0 and in_classes < prospects / 20,
			"Generated classes carry it, rarely (%d of %d prospects over 40 drafts)" % [in_classes, prospects])


## His body ends careers (director 2026-12-13: "His body decides: he retires"):
## from 28, the lower his durability the likelier he retires after a season, at
## rates set on the real 2012-2025 lists (Prospects.BODY_CHANCE), the same for every club.
func _test_body_ends_careers() -> void:
	# Aged 32 at the rollover, he was 31 in the season just played.
	for row in [[32.0, 25, 0.65], [32.0, 30, 0.43], [32.0, 60, 0.43], [32.0, 70, 0.08],
			[29.0, 25, 0.49], [33.0, 25, 0.87], [28.0, 5, 0.0], [24.0, 5, 0.0]]:
		var share := _share_retiring(float(row[0]), int(row[1]))
		_check(absf(share - float(row[2])) < 0.04, "Aged %d with durability %d, %.0f%% retire (wanted %.0f%%)" % [
				int(row[0]) - 1, int(row[1]), share * 100.0, float(row[2]) * 100.0])
	# At 35 the age rule's 70% stands where his body's chance is smaller: the two never add.
	var old := _share_retiring(35.0, 80)
	_check(absf(old - 0.70) < 0.04, "A durable 35-year-old keeps the age rule's 70%% (%.0f%%)" % (old * 100.0))


## The share of 2000 men rated 80, `age` at the rollover, who retire at it.
func _share_retiring(age: float, durability: int) -> float:
	var gone := 0
	for i in 2000:
		var p := Ovr.to({"id": "body_%d" % i, "age": age}, 80)
		p["attr"]["durability"] = durability
		gone += 1 if Prospects.should_retire(p, 2030) else 0
	return gone / 2000.0


## Fit, happy and playing, he mostly says yes to one more year, by his durability
## (director 2026-12-13: "Mostly yes, by durability"), whichever club asks.
func _test_talked_round_by_durability() -> void:
	for row in [[25, 0.30], [50, 0.60], [75, 0.90], [1, 0.05], [99, 0.95]]:
		var p := Ovr.to({"id": "ask_%d" % int(row[0]), "age": 33.0}, 80)
		p["attr"]["durability"] = int(row[0])
		_check(is_equal_approx(ListStings.yes_chance(p), float(row[1])),
				"Durability %d says yes %.0f times in 100" % [int(row[0]), float(row[1]) * 100.0])
		_check(bool(Retirement.answer(p, 2030, 20, {}, float(row[1]) - 0.01)["stays"])
				and not bool(Retirement.answer(p, 2030, 20, {}, float(row[1]) + 0.01)["stays"]),
				"Durability %d: his answer turns at that chance" % int(row[0]))
	var yes := 0
	for i in 400:
		var p := Ovr.to({"id": "rival_%d" % i, "age": 33.0}, 80)
		p["attr"]["durability"] = 50
		GameState.season_tally[str(p["id"])] = {"games": 20}
		var first: Dictionary = GameState._asked_again(p)
		yes += 1 if bool(first["stays"]) else 0
		if i < 20:
			_check(first == GameState._asked_again(p), "Asked twice in a year, he gives the same answer")
		GameState.season_tally.erase(str(p["id"]))
	_check(absf(yes / 400.0 - 0.60) < 0.08, "The one rule every club asks by is a roll, not always yes (%d of 400)" % yes)


## Every attribute at 60, for a made-up player whose ruck work is read too.
func _flat() -> Dictionary:
	var out := {}
	for k in Attributes.KEYS:
		out[k] = 60
	return out


## Clubs move on from fringe men of 23 to 27 and never cut a high-POT kid by
## choice (director 2026-12-13: "tune to real"; "make sure they arent
## delisting high pot, low ovr young players").
func _test_clubs_move_on() -> void:
	var list: Array = []
	for role in ["RUCK", "RUCK", "MID", "MID", "MID", "MID", "MID", "MID", "MID", "MID", "MID",
			"DEF", "DEF", "DEF", "DEF", "DEF", "DEF", "DEF", "DEF", "DEF", "DEF",
			"FWD", "FWD", "FWD", "FWD", "FWD", "FWD", "FWD", "FWD", "FWD", "FWD"]:
		list.append(Ovr.to({"id": "side_%d" % list.size(), "role": role, "age": 27.0, "salary": 0, "potential": 80, "attr": _flat()}, 80))
	var room := 1 << 40
	# [age, OVR, POT, durability, is he let go]
	for row in [[21.0, 64, 84, 20, false], [25.0, 64, 84, 20, false], [24.0, 70, 74, 40, true],
			[24.0, 70, 74, 61, false], [26.0, 70, 84, 60, true], [27.9, 70, 70, 20, true],
			[22.0, 70, 74, 20, false], [28.0, 70, 70, 20, false]]:
		var p := Ovr.to({"id": "fringe", "role": "MID", "age": float(row[0]), "salary": 0, "attr": _flat()}, int(row[1]))
		p["potential"] = int(row[2])
		p["attr"]["durability"] = int(row[3])
		var all := list + [p]
		# A replacement worth less than him: only moving on can cost him his spot.
		_check((Contracts.ai_release_reason(p, all, room, 0.0) == "delist") == bool(row[4]),
				"Aged %d, OVR %d, POT %d, durability %d: %s" % [int(row[0]), int(row[1]), int(row[2]), int(row[3]), "let go" if row[4] else "kept"])
		_check(Contracts.ai_years(p) == (1 if int(row[0]) >= 23 else 2), "Outside the best 22 at %d: his usual term" % int(row[0]))
		_check(Contracts.ai_release_reason(p, all, room) == "", "With nobody to come in, he is kept")
	var kid := Ovr.to({"id": "kid", "role": "MID", "age": 20.0, "salary": 0, "attr": _flat()}, 62)
	kid["potential"] = 86
	_check(Contracts.ai_release_reason(kid, list + [kid], room, 99.0) == "",
			"A 62 with POT 86 is never cut for a better player today")
	# [age, OVR, durability, hardly ever fit and only a bench man]
	for row in [[26.0, 76, 22, true], [26.0, 76, 30, false], [26.0, 95, 22, false], [28.0, 76, 22, false], [22.0, 76, 22, false]]:
		var q := Ovr.to({"id": "frail", "role": "MID", "age": float(row[0]), "salary": 0, "attr": _flat()}, int(row[1]))
		q["potential"] = int(row[1])
		q["attr"]["durability"] = int(row[2])
		_check(Contracts.rarely_fit(q, list + [q]) == bool(row[3]), "Aged %d, OVR %d, durability %d: %s" % [
				int(row[0]), int(row[1]), int(row[2]), "hardly ever fit" if row[3] else "judged as any other"])


## A generated class is as big as a real year's new players (2013-2025: 113).
func _test_class_fills_lists() -> void:
	var total := 0
	for y in range(2030, 2040):
		var n := Prospects.generate_class(y, 900 + y).size()
		total += n
		_check(n >= 108 and n <= 125, "The %d class has %d prospects" % [y, n])
	_check(absf(total / 10.0 - 113.0) <= 5.0, "About 113 a year (%.1f)" % (total / 10.0))


## What a club asks for a player (director 2026-12-13, TradePrice): his price
## list, one piece of his level back, double for a franchise player.
func _test_trade_prices() -> void:
	var man := func(id: String, ovr: int, role := "MID", age := 27.0) -> Dictionary:
		var flat := {}
		for k in Attributes.KEYS:
			flat[k] = 60
		var p := Ovr.to({"id": id, "role": role, "age": age, "salary": 0, "attr": flat}, ovr)
		p["potential"] = ovr
		return p
	var pick := func(at: int) -> Dictionary: return {"id": "pick:%d" % at, "pick": true, "positions": [[at, 1.0]]}
	# One who asked out goes for less, never for lesser players (found in a
	# ten-season run, 2026-12-13: a 90 went for an 83 and a 62).
	var out: Dictionary = man.call("out", 90)
	for cheap in [[83, 62], [82, 80], [83, 80]]:
		_check(not TradePrice.refuses([out], cheap.map(func(o): return man.call("b%d" % o, o)), {}, {"out": true}).is_empty(),
				"A 90 who asked out does not go for %s" % str(cheap))
	_check(TradePrice.refuses([out], [man.call("c", 87)], {}, {"out": true}).is_empty(), "He goes for an 87 on his own")
	# The director's "All those trades are unacceptable" (2026-12-30), and the
	# one he called "arguably a decent trade". [him, POT, his kind of franchise
	# player, asked out, [[back, POT, comeback year], ...], picks back, goes]
	var made := func(id: String, ovr: int, pot: int, back_from: bool, age: float) -> Dictionary:
		var p: Dictionary = man.call(id, ovr, "MID", age)
		p["potential"] = pot
		p["rehab"] = back_from
		p["career"] = {"games": 60}
		return p
	for row in [
		["Georgiades for Clark", 87, 90, "key_forward", true, [[70, 84, true]], [], false],
		["Georgiades for Clark and a late third", 87, 90, "key_forward", true, [[70, 84, true]], [50], false],
		["Bontempelli for pick 3 and Tsatas", 96, 96, "best", true, [[83, 83, false]], [3], false],
		["Worrell for Langford and Lever", 91, 91, "", true, [[81, 94, false], [80, 84, false]], [], false],
		["Davies-Uniacke for Reid and Voss", 90, 91, "", false, [[80, 92, false], [77, 87, false]], [], false],
		["Horne-Francis for Swadling and Buller", 86, 90, "", false, [[74, 87, true], [74, 77, false]], [], true],
		["Weitering for Swadling, asked out (54d)", 90, 90, "", true, [[73, 87, true]], [], true],
	]:
		var him: Dictionary = made.call("him", int(row[1]), int(row[2]), false, 25.0)
		var back := []
		for i in (row[5] as Array).size():
			back.append(made.call("k%d" % i, int(row[5][i][0]), int(row[5][i][1]), bool(row[5][i][2]), 21.0))
		for at in row[6]:
			back.append(pick.call(int(at)))
		var no := TradePrice.refuses([him], back, {"him": str(row[3])} if str(row[3]) != "" else {}, {"him": true} if bool(row[4]) else {})
		_check(no.is_empty() == bool(row[7]), "%s: %s (%s)" % [str(row[0]), "yes" if row[7] else "no", str(no)])
	var star: Dictionary = man.call("star", 91)
	# [who he is, what comes back, is he let go, why]
	for row in [
		[95, [84, 74], [], false, "Andrews for an 84 and a 74"],
		[91, [83, 82], [], false, "Walsh for an 83 and an 82: no package loopholes"],
		[91, [88], [17], false, "a 91 for an 88 and pick 17 is short of three firsts"],
		[91, [90], [], true, "a 91 for a 90 and change"],
		[91, [], [3, 8, 11], true, "a 91 for three firsts in the top 12"],
		[91, [], [14, 15, 16], false, "a 91 for three late firsts"],
		[84, [], [9, 16], true, "an 84 for picks 9 and 16"],
		[84, [], [14, 15], false, "an 84 for two firsts in the teens"],
		[84, [79, 79, 79], [], false, "an 84 for three 79s"],
		[74, [], [21], true, "a 74 for an early second"],
		[74, [], [45], false, "a 74 for a third"],
		[64, [], [50], true, "a role player for a third"],
	]:
		var him: Dictionary = man.call("him", int(row[0]))
		var back := []
		for i in (row[1] as Array).size():
			back.append(man.call("b%d" % i, int(row[1][i])))
		for at in row[2]:
			back.append(pick.call(int(at)))
		if str(row[4]).ends_with("and change"):
			back.append(pick.call(20))
		var no := TradePrice.refuses([him], back, {}, {})
		_check(no.is_empty() == bool(row[3]), "%s: %s (%s)" % [str(row[4]), "yes" if row[3] else "no", str(no)])
	# A club holds its own pick to the same list (director 2026-12-30, "Hold picks to it").
	# [the pick it gives, who comes back, picks that come back, does it go, why]
	for row in [
		[1, [75], [], false, "pick 1 for a 75 (Zac Taylor, 4 games, in a test season)"],
		[1, [80], [], false, "pick 1 for an 80"],
		[1, [90], [], true, "pick 1 for a 90"],
		[1, [80, 74], [], true, "pick 1 for an 80 and a 74"],
		[2, [71], [], false, "pick 2 for a 71 (Luke Trainor, 30th on Richmond's list)"],
		[5, [80], [], true, "pick 5 for an 80"],
		[8, [77, 77], [], false, "pick 8 for two 77s: no package loopholes"],
		[8, [], [12, 30], true, "pick 8 for picks 12 and 30"],
		[8, [], [24, 25, 26], false, "pick 8 for three seconds"],
		[11, [79], [], false, "pick 11 for a 79 on his own"],
		[13, [79], [], true, "pick 13, a late first, for a 79"],
		[15, [71], [], false, "pick 15 for a 71"],
		[19, [70], [], true, "pick 19, an early second, for a 70"],
		[18, [74], [], true, "pick 18, a late first, for a 74"],
		[18, [69, 69, 69], [], false, "pick 18 for three 69s"],
		[21, [74], [], true, "pick 21 for a 74"],
		[50, [64], [], true, "a third for a role player"],
	]:
		var mine: Dictionary = pick.call(int(row[0]))
		var back := []
		for i in (row[1] as Array).size():
			back.append(man.call("p%d" % i, int(row[1][i])))
		for at in row[2]:
			back.append(pick.call(int(at)))
		var no := TradePrice.refuses([mine], back, {}, {})
		_check(no.is_empty() == bool(row[3]) and (bool(row[3]) or str(no["code"]) == "trade_pick_price"),
				"%s: %s (%s)" % [str(row[4]), "yes" if row[3] else "no", str(no)])
	_check(TradePrice.refuses([pick.call(3), pick.call(8), pick.call(11)], [star], {}, {}).is_empty(),
			"The club paying three firsts for a 91 is buying: it asks for nothing")
	var on_the_night: Dictionary = pick.call(1)   # on the clock, but it is pick 36
	on_the_night["spot"] = 36
	_check(is_equal_approx(TradePrice.asset_points(on_the_night), TradePrice.asset_points(pick.call(36))),
			"On draft night a pick is priced by its number, not by how soon it comes")
	_check(TradePrice.pick_words(pick.call(1)) == "a star" and TradePrice.pick_words(pick.call(5)) == "an elite player"
			and TradePrice.pick_words(pick.call(25)) == "a good player" and TradePrice.pick_words(pick.call(60)) == "a role player",
			"A pick's price in words")
	var firsts := [pick.call(3), pick.call(8), pick.call(11)]
	_check(str(TradePrice.refuses([star], firsts, {"star": "best"}, {}).get("code", "")) == "trade_franchise",
			"A franchise player costs double")
	_check(TradePrice.refuses([star], firsts, {"star": "best"}, {"star": true}).is_empty(), "Not once he has asked out")
	var old: Dictionary = man.call("old", 91, "MID", 34.0)
	_check(is_equal_approx(TradePrice.points(old), TradePrice.points(star)), "Age never cuts the price")
	var kid: Dictionary = man.call("kid", 72, "MID", 20.0)
	kid["potential"] = 95
	var held := TradePrice.franchise_of([star, kid, man.call("ruck", 81, "RUCK"), man.call("cap", 70), man.call("other", 85)], ["cap"])
	_check(str(held) == str({"star": "best", "kid": "generational", "ruck": "ruck", "cap": "captain"}) or held.size() == 4
			and held.has_all(["star", "kid", "ruck", "cap"]), "Best player, elite ruck, captain, generational talent (%s)" % str(held))


## Draft night by the price list (director 2026-12-30, "Hold picks to it"):
## rivals still trade picks with each other, each for its price, and an offer
## for yours is within a tenth of it and one the rival stands by.
func _test_night_picks_at_list_price() -> void:
	# About one draft in seven brings no offer for yours, so up to four are held.
	var seen := []
	for draft_seed in [3, 4, 5, 6]:
		seen = _night(draft_seed)
		if seen.size() == 3 and int(seen[2]) > 0:
			break
	_check(seen.size() == 3 and int(seen[2]) > 0, "Rivals offer for our picks on the night")


## One draft night: [rival deals, bids they would make for our picks, offers they made us].
func _night(draft_seed: int) -> Array:
	GameState.reset()
	GameState.replay_seed = draft_seed
	GameState.career_seed = draft_seed
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.open_offseason()
	_check(GameState.begin_intake_draft(), "The National Draft opens")
	var d: Draft = GameState.draft
	if d == null:
		return []
	var bids := 0
	var offers := 0
	var guard := 0
	while not d.is_finished() and guard < 4000:
		guard += 1
		d.auto_until_user_turn()
		if not d.is_user_turn():
			continue
		var mine: Dictionary = GameState.pick_asset(GameState.pick_id(GameState.season_year,
				int(d.pick_rounds[d.pick_index]), str(d.pick_origin[d.pick_index])))
		if not mine.is_empty():
			var price := TradePrice.asset_points(mine)
			for club in GameState.season.lists:
				var pkg: Array = [] if str(club) == GameState.my_club else GameState._pick_bid(str(club), mine, 1.2)
				if not pkg.is_empty():
					bids += 1
					var paid := 0.0
					for a in pkg:
						paid += TradePrice.asset_points(a)
					_check(paid >= price and paid <= price * 1.2, "%s bid %.0f for a pick worth %.0f" % [club, paid, price])
			GameState.make_night_offers()
			for i in GameState.open_trade_offers():
				var o: Dictionary = GameState.trade_offers[i]
				var paid := 0.0
				for id in o["give"]:
					paid += TradePrice.asset_points(GameState.pick_asset(str(id)))
				offers += 1
				_check(paid >= price * 0.9 and bool(GameState.evaluate_trade(str(o["club"]), o["take"], o["give"])["ok"]),
						"%s offer %.0f for our pick worth %.0f and stand by it" % [str(o["club"]), paid, price])
		if not d.pick_for_me():
			d.user_pass()
	var at := {}
	for t in d.night_trades:
		_check(not at.has(int(t["at"])), "Pick %d changes hands once on the night" % int(t["at"]))
		at[int(t["at"])] = true
	_check(d.night_trades.size() > 0 and bids > 0, "Rivals trade on the night (%d deals, %d bids)" % [d.night_trades.size(), bids])
	var deals := d.night_trades.size()
	GameState.reset()
	return [deals, bids, offers]


## A club's label is set once its trades and draft are done and no trade moves
## it (director 2026-12-13); the real premiers open 2027 contending.
func _test_club_labels_hold() -> void:
	GameState.replay_seed = 11
	GameState.start_mode = "real"
	GameState.start_season("COL", GameDB.club_list("COL"))
	_check(GameState.club_phase("BRL") == "contending", "Brisbane, 2026 premiers, start 2027 contending (%s)" % GameState.club_phase("BRL"))
	var list: Array = GameState.season.lists["BRL"]
	var were := list.duplicate()
	list.sort_custom(func(a, b): return Ovr.of(a) > Ovr.of(b))
	for i in 5:
		list.pop_front()
	_check(GameState.club_phase("BRL") == "contending", "Losing its five best moves nothing until next season")
	list.assign(were)


## A player who asks out (director 2026-12-13, "Opinion, plus why he asked"):
## his club gets one try, the same odds at yours and at a rival.
func _test_talk_round() -> void:
	_check(TradeRequests.stay_chance("unsettled", 40) == 40 and TradeRequests.stay_chance("home", 40) == 20
			and TradeRequests.stay_chance("games", 40) == 20, "Opinion 40: 40% after falling out, 20% to go home or get a game")
	_check(TradeRequests.stay_chance("unsettled", 100) == 100 and TradeRequests.stay_chance("unsettled", 0) == 0
			and TradeRequests.stay_chance("story", 100) == 0, "The ends of the scale hold, and a Legacy story move is not talked round")
	GameState.replay_seed = 11
	GameState.start_mode = "real"
	GameState.start_season("COL", GameDB.club_list("COL"))
	GameState.offseason_year = GameState.season_year
	GameState.season.round_index = GameState.season.regular_rounds()
	_check(GameState.offseason_open(), "Trades are open")
	var stayed := {"COL": 0, "BRL": 0}
	var offer_gone := true
	for club in stayed:
		for p in GameState.season.lists[club]:
			var id := str(p["id"])
			GameState.trade_requests = {id: {"club": club, "why": "unsettled", "to": ["CAR"]}}
			GameState.trade_offers = [{"club": "CAR", "give": [], "take": [id], "status": "open"}]
			_check(GameState.request_stay_chance(id) == 50, "He starts with an opinion of 50 at %s" % club)
			if club == "COL":
				var r := GameState.talk_into_staying(id)
				_check(bool(r["ok"]) and bool(r["stays"]) == (not GameState.trade_requests.has(id)), "The answer matches what he does")
				_check(not bool(GameState.talk_into_staying(id)["ok"]), "One try an off-season")
				offer_gone = offer_gone and (str(GameState.trade_offers[0]["status"]) == "open") == (not bool(r["stays"]))
			else:
				_check(not bool(GameState.talk_into_staying(id)["ok"]), "You can't talk round a rival's player")
				GameState._rivals_talk_round()
			stayed[club] += 0 if GameState.trade_requests.has(id) else 1
	_check(offer_gone, "Every offer for him goes if he stays, and only then")
	_check(Contracts.signing_years({"age": 24.0}) == 3 and Contracts.signing_years({"age": 28.0}) == 2
			and Contracts.signing_years({"age": 31.0}) == 1, "A new club still signs men for longer than a year")
	for club in stayed:
		var n: int = (GameState.season.lists[club] as Array).size()
		_check(absf(float(stayed[club]) / n - 0.5) < 0.25, "About half stay at %s (%d of %d)" % [club, stayed[club], n])
	GameState.trade_requests = {}
	GameState.trade_offers = []


## Every club he named bids the most he is worth to it and his club takes the
## best (director 2026-12-13, "All three bid, best wins"): never a worse
## return than any one of them bidding alone, and the order he named them in
## changes nothing.
func _test_best_offer_wins() -> void:
	GameState.replay_seed = 11
	GameState.start_mode = "real"
	GameState.start_season("COL", GameDB.club_list("COL"))
	GameState.offseason_year = GameState.season_year
	GameState.season.round_index = GameState.season.regular_rounds()
	var prospects := {}   # every club by its own scouts, as the market runs
	var contested := 0
	var dearer := 0
	for p in (GameState.season.lists["BRL"] as Array).duplicate():
		if contested >= 4:
			break
		var id := str(p["id"])
		if Ovr.of(p) < 74 or GameState.retiring_now(p):
			continue
		GameState.trade_requests = {id: {"club": "BRL", "why": "games", "to": ["CAR", "ESS", "GEE"], "talked": true}}
		var alone := {}
		for buyer in ["CAR", "ESS", "GEE"]:
			var most := GameState._worth_to(buyer, p, prospects) / (1.0 + Contracts.TRADE_MARGIN)
			var bids := GameState._bids(buyer, most, prospects)
			var pkg := GameState._negotiate(buyer, "BRL", p, bids, prospects, true)
			if pkg.is_empty():
				continue
			alone[buyer] = _rated(p, buyer, pkg, prospects)
			var cheap := GameState._negotiate(buyer, "BRL", p, bids, prospects)
			if not cheap.is_empty() and float(alone[buyer]) > _rated(p, buyer, cheap, prospects) + 0.001:
				dearer += 1
		if alone.size() < 2:
			continue
		contested += 1
		var best := str(alone.keys().reduce(func(a, b): return a if float(alone[a]) >= float(alone[b]) else b))
		for order in [["CAR", "ESS", "GEE"], ["GEE", "ESS", "CAR"]]:
			var won := _winner(id, order, prospects)
			_check(won == best, "%s goes to the best offer, %s (%s; %s)" % [str(p.get("real_name", id)), best, won, str(alone)])
			GameState.start_season("COL", GameDB.club_list("COL"))
			GameState.pick_owner = {}   # a winner that paid with a pick has it again
			GameState.club_ties = {}   # and no club remembers the trade
			GameState.offseason_log = []   # and its players can be bid again
			GameState.offseason_year = GameState.season_year
			GameState.season.round_index = GameState.season.regular_rounds()
	_check(contested > 0, "Some players have two clubs bidding (%d)" % contested)
	_check(dearer > 0, "Bidding against others costs more than the old cheapest price (%d)" % dearer)
	GameState.trade_requests = {}


## A trade period on the real lists, with you at Collingwood.
func _open_trades() -> void:
	GameState.replay_seed = 11
	GameState.start_mode = "real"
	GameState.start_season("COL", GameDB.club_list("COL"))
	GameState.offseason_year = GameState.season_year
	GameState.season.round_index = GameState.season.regular_rounds()


## `p` with the POT `club` reads him at (your own pot_view's draw) in place of his.
func _as_read(p: Dictionary, club: String) -> Dictionary:
	var q := p.duplicate()
	q["potential"] = int(DraftScouting.pot_read(p, club, GameState.career_seed, GameState.club_read_mult(club))["mid"])
	return q


## Rivals know what you know (row 219, director 2026-12-30, "Same as you"): a
## club's own men exactly, anyone else's POT only as its scouts read it.
func _test_rivals_use_their_scouts() -> void:
	_open_trades()
	var mine := GameState.scouts_of("COL")
	var off := 0
	var men := 0
	var apart := 0
	for club in GameState.season.lists:
		var eyes := GameState.scouts_of(club)
		for p in GameState.season.lists[club]:
			men += 1
			_check(str(p["club"]) == str(club), "%s is on the list of the club he plays for" % p["id"])
			var pot := maxi(int(Ovr.of(p)), int(p["potential"]))
			off += 0 if DraftScouting.pot_for(p, eyes) == pot else 1
			off += 0 if DraftScouting.pot_for(p, mine) == int(GameState.pot_view(p)["mid"]) else 1
			if club == "COL":
				apart += 1 if DraftScouting.pot_for(p, GameState.scouts_of("CAR")) != DraftScouting.pot_for(p, GameState.scouts_of("GEE")) else 0
	_check(men > 600 and off == 0, "Every club knows its own men, and yours reads the rest as your screens show them (%d of %d off)" % [off, men])
	_check(apart > 20, "Two rivals disagree on plenty of your men (%d)" % apart)
	# A rival's price is the one it would put on the man its scouts see, never on
	# his true POT; his own club's is on the man himself.
	var moved := 0
	var priced := 0
	for p in GameState.season.lists["COL"]:
		var seen := _as_read(p, "CAR")
		var ctx := {"phase": GameState.club_phase("CAR"), "bars": TradeValue.selection_bars(GameState.season.lists["CAR"]),
				"proj": TradeValue.selection_bars(GameState.season.lists["CAR"], true), "scouts": GameState.scouts_of("CAR")}
		var blind := ctx.duplicate()
		blind.erase("scouts")
		var v := float(TradeValue.value(p, ctx)["total"])
		_check(is_equal_approx(v, float(TradeValue.value(seen, blind)["total"])), "Carlton price %s on their read" % p["id"])
		_check(TradePrice.seen_by([p], ctx["scouts"])[str(p["id"])] == TradePrice.rated(seen), "So does their price list")
		moved += 0 if is_equal_approx(v, float(TradeValue.value(p, blind)["total"])) else 1
		var own := {"phase": "building", "bars": blind["bars"], "scouts": mine}
		_check(is_equal_approx(float(TradeValue.value(p, own)["total"]), float(TradeValue.value(p, {"phase": "building", "bars": blind["bars"]})["total"])),
				"Your club prices its own man on the truth")
		# The whole verdict, both sides, by the same rule.
		var theirs: Dictionary = (GameState.season.lists["CAR"] as Array).reduce(func(a, b):
			return a if absi(int(a.get("salary", 0)) - int(p.get("salary", 0))) <= absi(int(b.get("salary", 0)) - int(p.get("salary", 0))) else b)
		var real := GameState._club_verdict("CAR", "COL", [theirs], [p], 0.0, {})
		if real.has("in"):
			priced += 1
			var told := GameState.trade_context("CAR")
			told.erase("scouts")
			told["prospects"] = GameState.trade_prospects("CAR")
			var by_read := Contracts.evaluate_trade(GameState.season.lists["CAR"], [theirs], [seen], 1000000000,
					(GameState.season.lists["COL"] as Array).map(func(q): return seen if q == p else q), 1000000000, 0.0, told)
			_check(is_equal_approx(float(real["in"]), float(by_read["in"])), "A verdict on %s is on their read" % p["id"])
	_check(moved > 10, "The read moves their price on %d of your men" % moved)
	_check(priced > 10, "Whole verdicts were read (%d)" % priced)
	# The same with the market frozen, when bars and reads are remembered.
	var kid: Dictionary = GameState.my_list.reduce(func(a, b): return a if float(a["age"]) <= float(b["age"]) else b)
	var loose := {}
	for club in ["CAR", "GEE", "BRL"]:
		loose[club] = GameState._worth_to(club, kid, {})
	GameState._freeze_league(true)
	for club in loose:
		_check(is_equal_approx(GameState._worth_to(club, kid, {}), float(loose[club])), "Frozen or not, %s price him the same" % club)
	GameState._freeze_league(false)


## A rival prices this year's picks on the class as its own scouts read it, the
## read it drafts with, and so does your club.
func _test_picks_by_own_scouts() -> void:
	_open_trades()
	if GameState._open_class(GameState.season_year).is_empty():
		GameState.draftee_pool = GameState._first_class(GameState.season_year)
	var year := str(GameState.season_year)
	var truth := {}
	for p in GameState._open_class(GameState.season_year):
		truth[str(p["id"])] = p
	var seed := GameState.prospect_read_seed()
	var shown := GameState.prospect_reads(truth.values())
	for club in ["COL", "CAR", "GEE"]:
		var read: Array = GameState.trade_prospects(club)[year]
		var off := 0
		for q in read:
			var p: Dictionary = truth[str(q["id"])]
			var view := DraftScouting.projection(p, club, seed, GameState.club_read_mult(club))
			off += 0 if int(q["potential"]) == int(view["potential_mid"]) \
					and absi(int(Ovr.of(q)) - int(view["overall_mid"])) <= 1 else 1
			if club == "COL":
				var rg: Array = shown[str(q["id"])]["potential"]
				_check(int(q["potential"]) >= int(rg[0]) and int(q["potential"]) <= int(rg[1]), "Your read is inside the range you are shown")
			_check(q["attr"].get("durability") == p["attr"].get("durability"), "A read moves how good he is, not how often he is fit")
		_check(read.size() == truth.size() and read.size() > 40 and off == 0, "%s read the class by their own scouts (%d of %d off)" % [club, off, read.size()])
		_check(is_same(read, GameState.trade_prospects(club)[year]), "Read once, then kept")
	var a := GameState._worth_to("CAR", GameState.club_picks("CAR")[0], {})
	_check(is_equal_approx(a, GameState._worth_to("CAR", GameState.club_picks("CAR")[0], GameState.trade_prospects("CAR"))),
			"A pick is priced on that read")
	var kid: Dictionary = truth.values()[0]
	kid["potential"] = int(kid["potential"]) - 9
	_check((GameState.trade_prospects("CAR")[year] as Array).any(func(q):
			return str(q["id"]) == str(kid["id"]) and int(q["potential"]) == int(DraftScouting.projection(kid, "CAR", seed, GameState.club_read_mult("CAR"))["potential_mid"])),
			"A class that changes is read again")


## Nobody is traded twice in one off-season (AFL Rules 9.5; director 2026-12-30,
## "And fix"; Jhye Clark went Geelong, Essendon, Brisbane, Port Adelaide): not
## by a rival, not in a package, not by or to you.
func _test_nobody_is_traded_twice() -> void:
	_open_trades()
	var tried := 0
	for pair in [["CAR", "BRL"], ["ESS", "HAW"], ["GEE", "GWS"], ["GCS", "ADE"], ["STK", "FRE"], ["NTH", "SYD"], ["PAD", "WBD"],
			["RIC", "BRL"], ["WCE", "GEE"], ["MEL", "GCS"], ["BRL", "STK"], ["HAW", "CAR"]]:
		var club: String = pair[0]
		var seller: String = pair[1]
		GameState.offseason_log = []
		var target := GameState._trade_target(club, GameState.season.lists[seller], {})
		if target.is_empty():
			continue
		var id := str(target["id"])
		var most := GameState._worth_to(club, target, {}) / (1.0 + Contracts.TRADE_MARGIN)
		var bids := GameState._bids(club, most, {})
		# He came to `seller` from anyone at all: `club` looks elsewhere.
		GameState.offseason_log = [{"kind": "ai_trade", "club": seller, "with": "TAS", "in": [id], "out": []}]
		_check(str(GameState._trade_target(club, GameState.season.lists[seller], {}).get("id", "")) != id, "%s look elsewhere" % club)
		_check(GameState._negotiate(club, seller, target, bids, {}).is_empty(), "And no deal moves him again")
		var men := []
		for b in bids:
			for a in b[0]:
				if not Contracts.is_pick(a) and not men.has(str(a["id"])):
					men.append(str(a["id"]))
		if men.is_empty():
			continue
		tried += 1
		GameState.offseason_log = [{"kind": "trade", "club": "TAS", "in": men, "out": []}]
		_check(not GameState._bids(club, most, {}).any(func(b): return (b[0] as Array).any(func(a): return men.has(str(a["id"])))),
				"%s never pay with a man who has just been traded" % club)
	_check(tried > 0, "Some bids had a player in them (%d)" % tried)
	# Yours: a man you got this off-season can't go on, nor can one a rival got come to you.
	GameState.offseason_log = []
	var rival := "BRL" if GameState.my_club != "BRL" else "CAR"
	var mine := str(GameState.my_list[-1]["id"])
	var theirs := str((GameState.season.lists[rival] as Array)[-1]["id"])
	_check(str(GameState.evaluate_trade(rival, [mine], [theirs]).get("code", "")) != "trade_moved", "Neither has moved yet")
	for id in [mine, theirs]:
		GameState.offseason_log = [{"kind": "trade", "club": "TAS", "in": [id], "out": ["pick:x"]}]
		var no := GameState.evaluate_trade(rival, [mine], [theirs])
		_check(not bool(no["ok"]) and str(no.get("code", "")) == "trade_moved" and "already been traded this year" in str(no["reason"]), str(no))
	_check(GameState._traded_this_year() == {theirs: true}, "Picks may change hands again")
	GameState.offseason_log = []


## What Brisbane rate `pkg` from `buyer` at, for `p`.
func _rated(p: Dictionary, buyer: String, pkg: Array, prospects: Dictionary) -> float:
	return float(GameState._club_verdict("BRL", buyer, [p], pkg, Contracts.TRADE_MARGIN, prospects)["in"])


## The club that gets `id` from Brisbane when he names `order`; "" for none.
func _winner(id: String, order: Array, prospects: Dictionary) -> String:
	GameState.offseason_log = []
	GameState.trade_requests = {id: {"club": "BRL", "why": "games", "to": order, "talked": true}}
	GameState._requested_trades(prospects)
	return "" if GameState.offseason_log.is_empty() else str(GameState.offseason_log[0]["club"])


## A super draft is known from the last home-and-away round of the season
## before, to every club at once, and its picks are worth far more from then
## (director 2026-12-13).
## A good kid who would hold a place in a club's side once he is grown counts there in full,
## however many older men are in front of him today; a kid who wouldn't, and anyone past 26, is
## still one more spare player (TradeValue.makes_it).
func _test_good_kids_where_a_club_is_full() -> void:
	var base: Array = GameDB.club_list("GEE").duplicate()
	var fwd := func(id: String, age: float, ovr: int, pot: int) -> Dictionary:
		var p: Dictionary = (base.filter(func(q): return str(q["role"]) == "FWD")[0] as Dictionary).duplicate(true)
		p.merge({"id": id, "role2": "", "apos": "Gen. Forward", "age": age, "potential": pot, "career": {"games": 60},
				"rehab": false, "draft_pick": 0}, true)
		return Ovr.to(p, ovr)
	# Seven forwards of 32 and 84, so no kid gets a game there now.
	var old := base.filter(func(q): return str(q["role"]) != "FWD")
	for i in 7:
		old.append(fwd.call("t_old%d" % i, 32.0, 84, 84))
	var kids := old.duplicate()
	for i in 7:
		kids.append(fwd.call("t_young%d" % i, 20.0, 80, 95))
	var worth := func(p: Dictionary, list: Array, phase: String) -> float:
		return float(TradeValue.value(p, {"phase": phase, "bars": TradeValue.selection_bars(list),
				"proj": TradeValue.selection_bars(list, true)})["total"])
	var kid: Dictionary = fwd.call("t_kid", 20.0, 75, 88)
	_check(TradeValue.fit(kid, TradeValue.selection_bars(old)) < 0.7, "He wouldn't start in front of seven 84s")
	_check(TradeValue.grown_bars(old)["FWD"] == 0.0, "Seven 32-year-olds are all gone in four seasons")
	_check(TradeValue.makes_it(kid, TradeValue.selection_bars(old)) == 1.0
			and TradeValue.makes_it(kid, TradeValue.selection_bars(kids)) == 0.0,
			"He will start once they have gone, and not if seven better kids are there too")
	for phase in TradeValue.PHASES:
		_check(worth.call(kid, old, phase) > worth.call(kid, kids, phase) * 1.1,
				"A %s club full of old forwards wants him more than one full of better kids" % phase)
	# Its own good kid, with no game there yet, isn't let go for an older man a few points better.
	var vet: Dictionary = fwd.call("t_vet", 32.0, 77, 77)
	var bars := TradeValue.selection_bars(old)
	var ctx := {"phase": "contending", "bars": bars, "proj": TradeValue.selection_bars(old, true)}
	_check(float(TradeValue.value(kid, ctx.merged({"own": true}))["total"]) > 1.2 * float(TradeValue.value(kid, ctx)["total"]),
			"A contender guards a good kid of its own")
	_check(is_equal_approx(float(TradeValue.value(vet, ctx.merged({"own": true}))["total"]), float(TradeValue.value(vet, ctx)["total"])),
			"Nobody guards a 32-year-old")
	var older: Dictionary = fwd.call("t_27", 27.0, 75, 80)
	_check(TradeValue.makes_it(older, TradeValue.selection_bars(old)) == 0.0
			and is_equal_approx(TradeValue.room(older, TradeValue.selection_bars(old)), TradeValue.fit(older, TradeValue.selection_bars(old))),
			"A 27-year-old with no game there counts as he always has")
	var at24: Dictionary = fwd.call("t_24", 24.0, 75, 88)
	_check(is_equal_approx(TradeValue.makes_it(at24, TradeValue.selection_bars(old)), 0.5), "At 24 half of it is left")
	# The market's remembered answers are the same ones.
	var loose := TradeValue.selection_bars(base)
	TradeValue.remember_bars(true)
	_check(str(TradeValue.selection_bars(base)) == str(loose), "The bars are the same remembered as worked out afresh")
	TradeValue.remember_bars(false)


func _test_super_draft_known() -> void:
	GameState.replay_seed = 11
	GameState.reset()
	var seed := 1
	while Prospects.class_tier(seed, GameDB.START_YEAR + 1) != "super" or Prospects.class_tier(seed, GameDB.START_YEAR) != "normal":
		seed += 1
	GameState.career_seed = seed
	GameState.start_season("COL", GameDB.club_list("COL"))
	if GameState._open_class(GameState.season_year).is_empty():
		GameState.draftee_pool = GameState._first_class(GameState.season_year)
	GameState.class_tiers[str(GameState.season_year)] = "normal"
	var season: Season = GameState.season
	var year: int = GameState.season_year + 1
	var told := func() -> int: return GameState.news.filter(func(n): return str(n.get("kind", "")) == "superdraft").size()
	season.round_index = season.regular_rounds() - 2
	GameState._draft_class_news()
	_check(not GameState.super_draft_known(year) and int(told.call()) == 0, "Nobody knows with two rounds left")
	var now := GameState._forecast_class(TradeValue.rank_prospects(GameState._open_class(GameState.season_year)), year)
	season.round_index += 1
	GameState._draft_class_news()
	GameState._draft_class_news()
	_check(GameState.super_draft_known(year) and int(told.call()) == 1, "The word is out, once, for the last round")
	_check(not GameState.super_draft_known(year + 1), "Only next year's draft is ever known")
	_check(GameState._pick_name(year, 1, "BRL", 0).contains("super draft"), "Its picks say so")
	var then := GameState._forecast_class(TradeValue.rank_prospects(GameState._open_class(GameState.season_year)), year)
	_check(now.size() > 40 and int(then[0]["potential"]) >= 95, "Clubs expect a generational talent (POT %d)" % int(then[0]["potential"]))
	var rows := []
	for at in [1, 5, 10, 15, 20, 25, 30, 36]:
		var r := TradeValue.pick_value([[at, 1.0]], then, "building") / TradeValue.pick_value([[at, 1.0]], now, "building")
		rows.append("%d: %.2f" % [at, r])
		_check(r > 1.2, "Pick %d is worth far more in a super draft (x%.2f)" % [at, r])
	print("SUPER PICK RATIOS ", ", ".join(rows))
	GameState.class_tiers[str(GameState.season_year)] = "super"
	GameState.career_seed = 0
	while Prospects.class_tier(GameState.career_seed, year) == "super":
		GameState.career_seed += 1
	var after := GameState._forecast_class(now, year)
	_check(TradeValue.pick_value([[20, 1.0]], after, "building") < TradeValue.pick_value([[20, 1.0]], now, "building"),
			"A super draft never makes the next one look super")


## While the market is frozen a class is valued once (TradeValue._class_best):
## every pick must come out exactly as it does worked out afresh.
func _test_pick_values_remembered() -> void:
	var ranked := TradeValue.rank_prospects(GameState._open_class(GameState.season_year))
	var asks := []
	for phase in ["contending", "building", "rebuilding"]:
		for at in [1, 7, 18, 40, ranked.size(), ranked.size() + 5]:
			asks.append([[[at, 1.0]], phase])
		asks.append([[[3, 0.5], [12, 0.3], [30, 0.2]], phase])
	var fresh := asks.map(func(a): return TradeValue.pick_value(a[0], ranked, a[1]))
	TradeValue.remember_bars(true)
	var kept := asks.map(func(a): return TradeValue.pick_value(a[0], ranked, a[1]))
	var shorter := ranked.slice(5)
	var other := TradeValue.pick_value([[1, 1.0]], shorter, "building")
	TradeValue.remember_bars(false)
	_check(ranked.size() > 40 and kept == fresh, "A remembered class gives every pick the same value")
	_check(other == TradeValue.pick_value([[1, 1.0]], shorter, "building"), "Another class never reads this one's values")


## A real draftee in a Legacy career can reach the director's own potential
## for him when it is above his best real season (director 2026-12-13).
func _test_legacy_hand_potentials() -> void:
	var cls := LegacyRollover.real_class(2018)
	_check(cls.size() > 50, "2018 has a real class (%d)" % cls.size())
	for row in [["Sam Walsh", 92], ["Izak Rankine", 93], ["Bailey Smith", 92], ["Nick Blakey", 92], ["Zak Butters", 93]]:
		var found := cls.filter(func(p): return str(p["real_name"]) == str(row[0]))
		# Never under what he rates today (director 2026-12-13): Smith's 93 is past the 92 set for him.
		var want := maxi(int(row[1]), int(found[0].get("rating_now", 0))) if found.size() == 1 else 0
		_check(found.size() == 1 and int(found[0]["potential"]) == want,
				"%s is drafted with the potential set for him, %d, or what he rates today (%s)" % [row[0], row[1], str(found.map(func(p): return p["potential"]))])
	var low := 0
	var rated := 0
	for year in [2018, 2021]:
		for p in LegacyRollover.real_class(year):
			if p.has("rating_now"):
				rated += 1
				low += int(int(p["potential"]) < int(p["rating_now"]))
	_check(rated > 40 and low == 0, "No real draftee's ceiling is under what he rates today (%d of %d)" % [low, rated])
	var jones := LegacyRollover.rating_now("Arthur Jones", "2003")
	_check(jones > 70 and jones == Ovr.of(_real("Arthur Jones")), "Arthur Jones's floor is what he rates today (%d)" % jones)
	var briggs := cls.filter(func(p): return str(p["real_name"]) == "Kieren Briggs")
	_check(briggs.size() == 1 and int(briggs[0]["potential"]) >= 84, "A better real season still counts")
	_check(LegacyRollover.hand_pot("Max King", "1995-09-24") == 0 and LegacyRollover.hand_pot("Max King", "2000-07-07") > 0,
			"The Max King drafted in 2013 is not the one at St Kilda")
