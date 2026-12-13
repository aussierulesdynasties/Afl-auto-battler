extends RefCounted
## The overall rating is read from the attributes and nothing else (Director
## Bible 4.2.30a, docs/RATING_REBUILD.md §2-§3): each position's weights add to
## 100, a flat 60 reads 60 everywhere, an attribute moves only the positions
## that weigh it, there is no out-of-position cut (ruling on #2344, 30 Nov
## 2026), selection and pay read the same derived number, and a save never
## carries an OVR of its own. Run through tests/run_ratings_tests.gd.

var failures: Array[String] = []
var checks := 0

## Every season here is seeded (C15): a clock seed makes a different league
## each run.
const SUITE_SEED := 2027


func run() -> void:
	failures.clear()
	checks = 0
	GameState.replay_seed = SUITE_SEED
	_t("_test_weights")
	_t("_test_flat_reads_flat")
	_t("_test_stretch")
	_t("_test_weighted_only")
	_t("_test_better_never_lower")
	_t("_test_derived_not_stored")
	_t("_test_out_of_position")
	_t("_test_match_reads_the_cut")
	_t("_test_dual_roles")
	_t("_test_team_strength_reads_the_cut")
	_t("_test_work_rate_in_match")
	_t("_test_worth_economy")
	_t("_test_ageing_clean_up")
	_t("_test_draftee_hybrids")
	_t("_test_selection_and_pay_read_it")
	_t("_test_save_carries_no_ovr")
	_t("_test_utilities")
	_t("_test_player_roles")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Ratings", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## The OVR `a` makes at `apos` read from the scale: a dual role, the blend of
## its two positions' (Rating.BLENDS).
func _scale(a: Dictionary, apos: String) -> int:
	if Rating.BLENDS.has(apos):
		var pair: Array = Rating.BLENDS[apos]
		return int(round(Rating.BLEND_MAIN * _scale(a, str(pair[0])) + (1.0 - Rating.BLEND_MAIN) * _scale(a, str(pair[1]))))
	return int(round(Rating.stretch(Rating.raw_of(a, apos), apos)))


## Every attribute at `x`.
func _flat(x: int) -> Dictionary:
	var a := {}
	for k in Attributes.KEYS:
		a[k] = x
	return a


## Nine positions (the two dual roles blends of two; the Wing, director 12
## Dec 2026, a midfield position), each weighting real attributes, each
## adding to 100.
func _test_weights() -> void:
	_check(Rating.POSITIONS.size() == 9, "nine AFL positions (%d)" % Rating.POSITIONS.size())
	_check(Rating.line_of("Wing") == "MID" and (Rating.LINE_POSITIONS["MID"] as Array).has("Wing")
			and Rating.natural_lines("Wing") == ["MID"], "a Wing is a midfield position")
	_check(Rating.spot_position("Wing", "DEF") == "Gen. Defender" and Rating.spot_position("Wing", "FWD") == "Mid-Forward",
			"a Wing in the back line counts as a general defender, up forward as a Mid-Forward")
	for apos in Rating.POSITIONS:
		var w: Dictionary = Rating.WEIGHTS.get(apos, {})
		var total := 0.0
		var known := true
		for k in w:
			total += float(w[k])
			known = known and Attributes.KEYS.has(k)
		_check(absf(total - 100.0) < 0.01, "%s's weights add to 100 (%.1f)" % [apos, total])
		_check(known, "%s weighs only the 18 attributes" % apos)
		_check(not w.has("durability"), "%s gives Durability no share of OVR (it is priced in Worth)" % apos)


## The weights are shares: every attribute at 60 is a weighted sum of 60 at
## every position, which the scale reads at that position.
func _test_flat_reads_flat() -> void:
	for x in [30, 60, 90]:
		for apos in Rating.POSITIONS:
			_check(is_equal_approx(Rating.raw_of(_flat(x), apos), float(x))
					and Rating.of_attrs(_flat(x), apos) == _scale(_flat(x), apos),
					"a flat %d is a weighted sum of %d as a %s, OVR %d" % [x, x, apos, Rating.of_attrs(_flat(x), apos)])


## The scale (director, master sign-off on #2344, 2026-11-29): one shared
## slope K, each position on its own average MU. A position's average regular
## reads 78 everywhere, ten weighted points more read 86.28 (a Key Forward at
## 0.80 of the slope, 84.62), never down, and the same line run backwards,
## within 46-99 (70, 81.5, 79.2 and 25-99 before the 12 Dec rescale).
func _test_stretch() -> void:
	_check(is_equal_approx(Rating.K, 0.828), "the shared slope is 0.828, 1.15 x 0.72 (%.3f)" % Rating.K)
	for apos in Rating.POSITIONS:
		var mu := float(Rating.MU[apos])
		_check(is_equal_approx(Rating.stretch(mu, apos), 78.0), "a %s's average regular reads 78" % apos)
		var k := 0.8 if apos == "Key Forward" else 1.0
		_check(is_equal_approx(Rating.stretch(mu + 10.0, apos), 78.0 + 8.28 * k), "a %s ten weighted points above average reads %.2f" % [apos, 78.0 + 8.28 * k])
		_check(is_equal_approx(Rating.stretch(mu + 20.0, apos), 78.0 + 16.56 * k), "a %s twenty above reads %.2f" % [apos, 78.0 + 16.56 * k])
	var up := true
	var back := true
	var last := -1.0
	for i in range(100, 990):
		var raw := float(i) / 10.0
		var o := Rating.stretch(raw, "Ruck")
		up = up and o >= last
		last = o
		if o > Rating.OVR_MIN and o < Rating.OVR_MAX:
			back = back and absf(Rating.unstretch(o, "Ruck") - raw) < 0.001
	_check(up, "the scale never reads a bigger sum lower")
	_check(back, "unstretch runs it backwards")
	_check(Rating.stretch(1.0, "Midfielder") == 46.0 and Rating.stretch(99.0, "Midfielder") == 99.0, "it stays within 46-99")


## Raising an attribute lifts a position by its weight, and leaves a position
## that gives it no weight exactly where it was.
func _test_weighted_only() -> void:
	var lifted := 0
	var still := 0
	for apos in Rating.POSITIONS:
		var w: Dictionary = Rating.WEIGHTS[apos]
		for k in Attributes.KEYS:
			var a := _flat(50)
			a[k] = 90
			var got := Rating.of_attrs(a, apos)
			var want := _scale(a, apos)
			if got != want:
				_check(false, "%s at 90 makes a %s %d, want %d" % [k, apos, got, want])
			elif w.has(k):
				lifted += 1
			else:
				still += 1
	_check(lifted > 50 and still > 30, "each attribute moves exactly the positions that weigh it (%d lifted, %d unmoved)" % [lifted, still])


## A better player never rates lower: every attribute up one never takes
## OVR down, at any position.
func _test_better_never_lower() -> void:
	var mono := true
	for apos in Rating.POSITIONS:
		var last := -1
		for x in range(1, 100):
			var y := Rating.of_attrs(_flat(x), apos)
			mono = mono and y >= last
			last = y
	_check(mono, "a better player never rates lower")


## OVR is worked out when it is read: a player dictionary has no "overall",
## and one written there by mistake is ignored.
func _test_derived_not_stored() -> void:
	var players: Array = GameDB.players
	_check(players.size() > 500, "the league has its players (%d)" % players.size())
	var stored := 0
	var wrong := 0
	for p in players:
		if (p as Dictionary).has("overall"):
			stored += 1
		if int(Rating.ovr(p)) != Rating.of_attrs(p["attr"], Rating.apos_of(p)):
			wrong += 1
	_check(stored == 0, "no real player carries a stored OVR (%d do)" % stored)
	_check(wrong == 0, "every real player's OVR is his attributes at his own position (%d differ)" % wrong)
	var p: Dictionary = (players[0] as Dictionary).duplicate(true)
	var right := int(Rating.ovr(p))
	p["overall"] = 99
	_check(int(Rating.ovr(p)) == right, "a stray stored 99 does not change his OVR (%d)" % int(Rating.ovr(p)))
	_check(Rating.ovr({}) == null and Rating.ovr({}, 56) == 56, "no attributes reads the fallback")


## No out-of-position cut (ruling on #2344, 30 Nov 2026): in another line he
## is rated at the spot's position with his own attributes, and the match
## plays them as they are.
func _test_out_of_position() -> void:
	var kd := {"apos": "Key Defender", "attr": _flat(80)}
	_check(Rating.at_line(kd, "MID") == Rating.of_attrs(_flat(80), "Midfielder"),
			"a key defender in the midfield is rated a Midfielder on his own attributes (%d)" % Rating.at_line(kd, "MID"))
	_check(Rating.at_line(kd, "DEF") == Rating.ovr(kd), "in his own line he reads his own OVR (%d)" % Rating.at_line(kd, "DEF"))
	_check(Rating.spot_position("Key Defender", "FWD") == "Key Forward", "a key defender up forward plays key forward (the closest)")
	_check(Rating.spot_position("Gen. Defender", "FWD") == "Mid-Forward", "a general defender up forward plays the nearest forward spot")


## The match plays no cut either (mandate 2: the same 80 Kicking kicks the
## same for everyone, changed only by live state): a key defender picked in
## the midfield kicks and runs as he does at home.
func _test_match_reads_the_cut() -> void:
	var sim := MatchSim.new(Squad.new("GEE", GameDB.club_list("GEE"), true, "GEE"),
			Squad.new("COL", GameDB.club_list("COL"), false, "COL"), SUITE_SEED)
	var home := {"id": "cut_home", "apos": "Key Defender", "role": "DEF", "attr": _flat(80)}
	var away := home.duplicate(true)
	away["id"] = "cut_away"
	away["role"] = "MID"
	var kick: float = sim._a(away, "kicking") / sim._a(home, "kicking")
	var run: float = sim._a(away, "speed") / sim._a(home, "speed")
	_check(is_equal_approx(kick, 1.0), "his kicking plays the same in the midfield (x%.2f)" % kick)
	_check(is_equal_approx(run, 1.0), "his speed plays the same (x%.2f)" % run)


## Dual roles (director 2026-11-28, decisions 1-2; 1 Dec 2026): a
## Mid-Forward plays forward too; a ruck who kicks goals and a key forward who
## rucks get the other line; in a second or learned line he counts as the
## line's position he rates best at; his headline OVR is his own position's
## (director, 1 Dec 2026), and his card shows each line.
func _test_dual_roles() -> void:
	var by := {}
	for p in GameDB.players:
		by[str(p["id"])] = p
	var wright: Dictionary = by.get("ESS_20", {})
	var jackson: Dictionary = by.get("FRE_9", {})
	var thilthorpe: Dictionary = by.get("ADE_7", {})
	_check(str(wright.get("apos", "")) == "Key Forward" and str(wright.get("role2", "")) == "RUCK",
			"Peter Wright is a key forward with a second line in the ruck (director, 1 Dec)")
	var kf := Rating.of_attrs(wright["attr"], "Key Forward")
	var ruck := Rating.best_in_line(wright["attr"], "RUCK")
	_check(Rating.at_line(wright, "RUCK") == ruck, "in the ruck he counts as a ruck (%d)" % Rating.at_line(wright, "RUCK"))
	_check(int(Rating.ovr(wright)) == kf, "his headline OVR is his key forward OVR (%d)" % int(Rating.ovr(wright)))
	var card := PlayerSheet.line_ratings_text(wright)
	_check(card == "Forward %d, Ruck %d." % [kf, ruck] or card == "Ruck %d, Forward %d." % [ruck, kf],
			"his card shows both lines, best first (%s)" % card)
	_check(str(jackson.get("role2", "")) == "FWD",
			"Luke Jackson's goals (%s in %s games) make him a ruck-forward" % [jackson.get("gl"), jackson.get("gm")])
	_check(str(thilthorpe.get("role2", "")) == "RUCK",
			"Riley Thilthorpe's hitouts (%s in %s games) make him a forward-ruck" % [thilthorpe.get("ho"), thilthorpe.get("gm")])
	var mf := 0
	var mf_fwd := 0
	for p in GameDB.players:
		if str(p.get("apos", "")) in ["Mid-Forward", "Forward-Mid"]:
			mf += 1
			if Ratings.positions(p).has("FWD") and Ratings.positions(p).has("MID") and Traits.plays(p, "FWD"):
				mf_fwd += 1
	_check(mf > 30 and mf_fwd == mf, "every Mid/Fwd and Fwd/Mid can be picked in the midfield and forward (%d of %d)" % [mf_fwd, mf])
	var mid := {"id": "learn_mid", "apos": "Midfielder", "role": "MID", "learned": ["DEF"], "attr": _flat(70)}
	mid["attr"]["reading_play"] = 90
	_check(Rating.at_line(mid, "DEF") == maxi(Rating.of_attrs(mid["attr"], "Key Defender"), Rating.of_attrs(mid["attr"], "Gen. Defender")),
			"in a learned line he counts as the line's position he rates best at")
	_check(GameState.rating_as(mid, "FWD") == Rating.best_in_line(mid["attr"], "FWD"),
			"learning a line is judged at the line's best (%d)" % GameState.rating_as(mid, "FWD"))
	# The blend: a Mid-Forward is 70% Midfielder and 30% Gen. Forward.
	var a := _flat(60)
	a["contested_ball"] = 90
	_check(Rating.of_attrs(a, "Mid-Forward") == int(round(0.7 * Rating.of_attrs(a, "Midfielder") + 0.3 * Rating.of_attrs(a, "Gen. Forward"))),
			"a Mid/Fwd reads 70%% his Midfielder OVR and 30%% his Gen. Forward OVR (%d)" % Rating.of_attrs(a, "Mid-Forward"))
	_check(Rating.of_attrs(a, "Forward-Mid") == int(round(0.7 * Rating.of_attrs(a, "Gen. Forward") + 0.3 * Rating.of_attrs(a, "Midfielder"))),
			"a Fwd/Mid reads 70%% his Gen. Forward OVR and 30%% his Midfielder OVR (%d)" % Rating.of_attrs(a, "Forward-Mid"))


## Team strength reads no cut: a key defender in the midfield adds his full
## contested ball.
func _test_team_strength_reads_the_cut() -> void:
	var kd := {"id": "ts_kd", "apos": "Key Defender", "role": "MID", "attr": _flat(80)}
	var mid := {"id": "ts_mid", "apos": "Midfielder", "role": "MID", "attr": _flat(80)}
	var v_kd := Squad._mean([kd], "contested_ball")
	var v_mid := Squad._mean([mid], "contested_ball")
	_check(is_equal_approx(v_kd, 80.0) and is_equal_approx(v_mid, 80.0),
			"a key defender's 80 contested ball counts 80 in the midfield, as a midfielder's (%.1f, %.1f)" % [v_kd, v_mid])


## Work Rate plays (plan step 2): a hard-running side presses a chain's
## second disposal on harder, and its own runners take the pressure off an
## uncontested receive. A side of league-average runners plays as before.
func _test_work_rate_in_match() -> void:
	# Measured first, before the sides below change their players. The neutral
	# point is the picked sides' average, not the list's (issue #2344): the 18
	# clubs' auto-picked 18 average 39.8 before the day's tiredness since pressure acts
	# were counted once (2026-11-29; 41.9 before).
	var total := 0.0
	var count := 0
	for code in GameDB.club_order:
		if GameDB.club_list(code).is_empty():
			continue
		for q in Squad.new(code, GameDB.club_list(code), false, code).ground:
			total += float(q["attr"].get("work_rate", 50))
			count += 1
	var picked := total / float(maxi(1, count))
	_check(absf(picked - MatchSim.WORK_RATE_LEAGUE) < 1.0, "the Work Rate anchor sits at the picked sides' average (%.2f vs %.1f)" % [picked, MatchSim.WORK_RATE_LEAGUE])
	var make := func(home_wr: float, away_wr: float) -> MatchSim:
		var sim := MatchSim.new(Squad.new("GEE", GameDB.club_list("GEE"), true, "GEE"),
				Squad.new("COL", GameDB.club_list("COL"), false, "COL"), SUITE_SEED)
		for side in range(2):
			for q in (sim.squads[side] as Squad).ground:
				var a: Dictionary = (q["attr"] as Dictionary).duplicate()
				a["work_rate"] = home_wr if side == 0 else away_wr
				q["attr"] = a
		return sim
	var avg: MatchSim = make.call(MatchSim.WORK_RATE_LEAGUE, MatchSim.WORK_RATE_LEAGUE)
	var hard: MatchSim = make.call(MatchSim.WORK_RATE_LEAGUE, 80.0)
	var soft: MatchSim = make.call(MatchSim.WORK_RATE_LEAGUE, 10.0)
	_check(absf(avg._work_press(0, 1, 1, 3, "up") - 1.0) < 0.005, "league-average runners (attributes are whole numbers) change next to nothing (%.3f)" % avg._work_press(0, 1, 1, 3, "up"))
	_check(is_equal_approx(hard._work_press(0, 1, 1, 1, ""), 1.0), "a chain's first disposal takes no repeat pressure")
	var h := hard._work_press(0, 1, 1, 3, "")
	var l := soft._work_press(0, 1, 1, 3, "")
	_check(h > 1.0 and l < 1.0, "the hard-running side presses the third kick harder, the soft side less (%.3f, %.3f)" % [h, l])
	var up: MatchSim = make.call(80.0, MatchSim.WORK_RATE_LEAGUE)
	_check(up._work_press(0, 1, 1, 1, "up") < 1.0, "our own runners ease an uncontested receive (%.3f)" % up._work_press(0, 1, 1, 1, "up"))


## Worth (plan step 5, RATING_REBUILD.md Economy): 0.50 OVR + 0.20 Form +
## 0.30 POT, less 1.08 a year past 29 (1.5 before the 12 Dec rescale), times
## the durability factor on the part above Rating.SCALE_ZERO; asking
## salary from Worth; the trade value reads the same durability factor.
func _test_worth_economy() -> void:
	_check(is_equal_approx(Contracts.durability_factor(20.0), 0.85) and is_equal_approx(Contracts.durability_factor(75.0), 1.0)
			and is_equal_approx(Contracts.durability_factor(95.0), 1.05), "durability 20, 75, 95 is 0.85, 1.00, 1.05")
	_check(is_equal_approx(Contracts.durability_factor(0.0), 0.85) and is_equal_approx(Contracts.durability_factor(99.0), 1.05),
			"and holds past the ends")
	var p := {"id": "w_1", "apos": "Midfielder", "role": "MID", "age": 31.0, "potential": 85, "attr": _flat(70)}
	p["attr"]["durability"] = 75
	var ov := float(Rating.ovr(p))
	_check(is_equal_approx(Contracts.form(p), ov), "under five games his Form is his OVR")
	for i in range(12):
		Contracts.note_form(p, 50.0 + i)
	_check((p["worth_form"] as Array).size() == Contracts.FORM_GAMES and is_equal_approx(Contracts.form(p), 56.5),
			"Form is his last ten games (%.1f)" % Contracts.form(p))
	var want := 0.5 * ov + 0.2 * 56.5 + 0.3 * maxf(ov, 85.0) - 1.08 * 2.0
	_check(is_equal_approx(Contracts.worth(p), want), "Worth is the plan's blend (%.2f, %.2f)" % [Contracts.worth(p), want])
	var frail := p.duplicate(true)
	frail["attr"]["durability"] = 20
	_check(is_equal_approx(Contracts.worth(frail), (want - Rating.SCALE_ZERO) * 0.85 + Rating.SCALE_ZERO),
			"an injury-prone man is worth 15% less, on the part above Rating.SCALE_ZERO")
	_check(Contracts.asking_salary(p) == Contracts.asking_at(p, roundi(want)), "he asks the price of his Worth")
	_check(Contracts.asking_salary(frail) < Contracts.asking_salary(p), "and the frail one asks less")
	var tv_frail := float(TradeValue.value(frail, {"phase": "rebuilding", "games": -1})["total"])
	var tv := float(TradeValue.value(p, {"phase": "rebuilding", "games": -1})["total"])
	var tc_frail := float(TradeValue.value(frail, {"phase": "contending", "games": -1})["total"])
	var tc := float(TradeValue.value(p, {"phase": "contending", "games": -1})["total"])
	_check(is_equal_approx(tv_frail / tv, 0.85) and is_equal_approx(tc_frail / tc, 0.85),
			"a trade takes the same 15%% off his whole value, rebuilder or contender (%.3f, %.3f)" % [tv_frail / tv, tc_frail / tc])


## The ageing clean-up (plan step 4): past 34 every attribute takes the pooled
## old-age change, never a rise; Fine Wine never ages faster than a normal
## player; a rehab player comes back toward his potential at the summer.
func _test_ageing_clean_up() -> void:
	var rises := []
	for k in Attributes.KEYS:
		for age in [35, 37, 40]:
			if Growth.season_change(k, age, false) > 0.0:
				rises.append("%s %d" % [k, age])
	_check(rises.is_empty(), "no attribute rises past 34 (%s)" % ", ".join(rises))
	var faster := []
	for k in Attributes.KEYS:
		for age in range(27, 38):
			if Growth.season_change(k, age, true) < Growth.season_change(k, age, false) - 0.0001:
				faster.append("%s %d" % [k, age])
	_check(faster.is_empty(), "Fine Wine never ages faster than normal (%s)" % ", ".join(faster))
	var r := {"id": "rb_1", "apos": "Midfielder", "role": "MID", "age": 24.0, "potential": 85, "rehab": true, "attr": _flat(50)}
	var before := int(Rating.ovr(r))
	Growth.rehab_bounce(r)
	_check(not r.has("rehab") and int(Rating.ovr(r)) > before, "a rehab player comes back higher (%d to %d)" % [before, int(Rating.ovr(r))])
	_check(int(Rating.ovr(r)) <= 85, "never past his potential (%d)" % int(Rating.ovr(r)))
	# A retiring hybrid falls from his own position, not his headline
	# (independent review, 2026-11-28): Peter Wright, ruck 47 and forward 65.
	var wright := {}
	for q in GameDB.players:
		if str(q.get("real_name", "")) == "Peter Wright":
			wright = (q as Dictionary).duplicate(true)
	_check(not wright.is_empty(), "Peter Wright is on a list")
	if not wright.is_empty():
		wright["career_last"] = 2000.0
		var head := int(Rating.ovr(wright))
		var own := int(Rating.ovr_at_own(wright))
		Growth.summer(wright, 2027)
		_check(int(Rating.ovr(wright)) < head and int(Rating.ovr_at_own(wright)) < own,
				"his last summer brings him down, both lines (%d to %d, ruck %d to %d)" % [head, int(Rating.ovr(wright)), own, int(Rating.ovr_at_own(wright))])


## Selection rates a man at a slot by Rating.at_line, and the salary curve
## prices his derived OVR.
## Generated draftees get a second line about as often as real players do, and
## only in pairs real players of their position have (director review
## 2026-11-28, issue #2344: "plausible hybrid archetypes", tighten if over 30%).
func _test_draftee_hybrids() -> void:
	var real_pairs := {
		"Gen. Defender": ["MID", "FWD"], "Key Defender": ["FWD", "RUCK"],
		"Gen. Forward": ["MID", "DEF"], "Key Forward": ["RUCK", "DEF"],
		"Midfielder": ["DEF", "FWD"], "Ruck": ["FWD", "DEF"]}
	var n := 0
	var hybrids := 0
	var odd := []
	for y in range(2027, 2032):
		var pool: Array = Prospects.generate_class(y, 11)
		pool.append_array(Prospects.generate_expansion_list("TAS", y, 36, "t%d" % y))
		for p in pool:
			n += 1
			var r2 := str(p.get("role2", ""))
			if r2 == "":
				continue
			hybrids += 1
			var apos := Rating.apos_of(p)
			if not (real_pairs.get(apos, []) as Array).has(r2):
				odd.append("%s+%s" % [apos, r2])
	var rate := float(hybrids) / float(maxi(1, n))
	_check(n >= 300 and rate >= 0.15 and rate <= 0.30, "draftees with a second line: %.1f%% of %d" % [rate * 100.0, n])
	_check(odd.is_empty(), "draftee second lines are real pairs (%s)" % ", ".join(odd))


func _test_selection_and_pay_read_it() -> void:
	var n := 0
	var same := true
	var paid := true
	for p in GameDB.players:
		n += 1
		for line in ["DEF", "MID", "FWD", "RUCK"]:
			same = same and is_equal_approx(Ratings.line_rating(p, line), float(Rating.at_line(p, line)))
		paid = paid and Ratings.value_of(p) == Ratings.salary_value(int(Rating.ovr(p)))
	_check(n > 500, "rated the league (%d)" % n)
	_check(same, "selection's rating at a slot is Rating.at_line")
	_check(paid, "his value is the salary curve at his derived OVR")


## A save writes attributes, never an OVR, and a loaded player reads the same
## OVR he had.
func _test_save_carries_no_ovr() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	var p: Dictionary = GameState.my_list[0]
	var id := str(p["id"])
	var right := int(Rating.ovr(p))
	p["overall"] = right - 7          # as an older build might have written it
	GameState.save_career()
	_check(FileAccess.file_exists(GameState.save_path), "the career saved")
	GameState.load_career()
	var q := GameState.list_player(id)
	_check(not q.is_empty() and not q.has("overall"), "the stray OVR is not written, so a loaded player has none")
	_check(int(Rating.ovr(q)) == right, "his OVR reads the same after a load (%d, was %d)" % [int(Rating.ovr(q)), right])


## The utilities (director 2026-12-13): 20 hand-picked players, each +2 on his
## headline OVR and pickable in each of his lines. Keyed by club and name, so
## West Coast's Bailey Williams (a ruck) is not the Bulldogs' half back.
func _test_utilities() -> void:
	var found := {}
	var holmes := {}
	var wce_williams := {}
	for p in GameDB.players:
		var key := "%s|%s %s" % [str(p.get("data_club", "")), str(p["first"]), str(p["last"])]
		if p.has("utility"):
			found[key] = p
		if key == "GEE|Max Holmes":
			holmes = p
		if key == "WCE|Bailey Williams":
			wce_williams = p
	_check(found.size() == GameDB.UTILITIES.size() and GameDB.UTILITIES.size() == 20,
			"All 20 utilities load at the start (%d found)" % found.size())
	_check(not holmes.is_empty() and not holmes.has("utility"), "Max Holmes, a pure mid, is not a utility")
	_check(not wce_williams.is_empty() and not wce_williams.has("utility"),
			"West Coast's Bailey Williams is not the Bulldogs' utility")
	var daicos: Dictionary = found.get("COL|Nick Daicos", {})
	_check(not daicos.is_empty() and int(Rating.ovr(daicos)) == mini(99, int(Rating.ovr_at_own(daicos)) + 2),
			"Nick Daicos's headline OVR is 2 over his midfield one (%s)" % str(Rating.ovr(daicos, -1)))
	_check(Ratings.positions(daicos).has("DEF") and Ratings.positions(daicos).has("FWD"),
			"Daicos can be picked at half back and forward (%s)" % str(Ratings.positions(daicos)))
	_check(Rating.at_line(daicos, "DEF") == Rating.best_in_line(daicos["attr"], "DEF"),
			"In defence he rates his best there")
	_check(int(daicos.get("potential", 0)) >= int(Rating.ovr(daicos)), "His POT is at least his OVR")
	var fake := {"first": "Nick", "last": "Daicos", "data_club": "COL", "generated": true}
	GameDB.mark_utilities([fake])
	_check(not fake.has("utility"), "A generated player who shares the name is not one")
	var old_save := {"first": "Jordan", "last": "Dawson", "data_club": "ADE", "apos": "Midfielder",
			"attr": daicos["attr"].duplicate(), "potential": int(Rating.ovr_at_own(daicos))}
	GameDB.mark_utilities([old_save])
	_check(old_save.has("utility") and int(old_save["potential"]) == int(Rating.ovr(old_save)),
			"A save from before: his POT comes up to his new OVR (%d)" % int(old_save["potential"]))
	# Taken off the list (director 2026-12-13: "Zorko: not a utility").
	var dropped := {"first": "Dayne", "last": "Zorko", "data_club": "BRL", "utility": ["DEF", "MID"]}
	GameDB.mark_utilities([dropped])
	_check(not dropped.has("utility"), "Zorko, taken off the list, loses it in an old save")
	_check(GameDB.UTILITIES.get("GEE|Mark Blicavs", []) == ["MID", "RUCK"],
			"Blicavs's lines are the director's: inside mid, wing and ruck")


## The director's player roles (13 Dec 2026, data/player_roles_2026.csv):
## every real player has a primary from his 17, a second role is one of the
## 17 or Utility, and Utility is exactly the 20 in GameDB.UTILITIES.
func _test_player_roles() -> void:
	_check(GameDB.PLAYER_ROLES.size() == 17, "The director's 17 roles (%d)" % GameDB.PLAYER_ROLES.size())
	var rows := GameDB._read_dicts("res://data/player_roles_2026.csv")
	_check(rows.size() == 724, "Every rated 2026 player has a row (%d)" % rows.size())
	var utilities := {}
	var bad := []
	for row in rows:
		var key := "%s|%s %s" % [str(row["club"]), str(row["first"]), str(row["last"])]
		var r1 := str(row.get("role", ""))
		var r2 := str(row.get("role2", ""))
		if not GameDB.PLAYER_ROLES.has(r1):
			bad.append("%s: %s" % [key, r1])
		if r2 != "" and (r2 == r1 or not (GameDB.PLAYER_ROLES.has(r2) or r2 == "Utility")):
			bad.append("%s: %s/%s" % [key, r1, r2])
		if r2 == "Utility":
			utilities[key] = true
	_check(bad.is_empty(), "Every row's roles are the director's (%s)" % str(bad.slice(0, 5)))
	var same := utilities.size() == GameDB.UTILITIES.size()
	for key in GameDB.UTILITIES:
		same = same and utilities.has(key)
	_check(same, "Utility is the second role of exactly the 20 utilities (%d)" % utilities.size())
	var missing := []
	var by_key := {}
	for p in GameDB.players:
		var key := "%s|%s %s" % [str(p.get("data_club", "")), str(p["first"]), str(p["last"])]
		by_key[key] = p
		var roles: Array = p.get("roles", [])
		if roles.is_empty() or not GameDB.PLAYER_ROLES.has(str(roles[0])):
			missing.append(key)
	_check(missing.is_empty(), "Every listed player has a primary role from the 17 (%s)" % str(missing.slice(0, 5)))
	var examples := {
		"GWS|Clayton Oliver": ["Inside mid"],
		"MEL|Ed Langdon": ["Wing", "Utility"],
		"WBD|Marcus Bontempelli": ["Inside mid", "Playmaker"],
		"COL|Nick Daicos": ["Playmaker", "Utility"],
		"SYD|Tom Papley": ["Goal sneak", "High half forward"],
	}
	for who in examples:
		var q: Dictionary = by_key.get(who, {})
		_check(q.get("roles", []) == examples[who],
				"%s is %s (%s)" % [who, "/".join(PackedStringArray(examples[who])), str(q.get("roles", []))])
	var traded := {"first": "Max", "last": "Gawn", "data_club": "MEL", "club": "COL"}
	GameDB.mark_player_roles([traded])
	_check(traded.get("roles", []) == ["Tap ruck"], "A save from before: Gawn gets Tap ruck wherever he now plays")
	var fake := {"first": "Max", "last": "Gawn", "data_club": "MEL", "generated": true}
	GameDB.mark_player_roles([fake])
	_check(not fake.has("roles"), "A generated player who shares the name gets none")
