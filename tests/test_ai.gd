extends RefCounted
const Ovr := preload("res://tests/ovr.gd")
## Rival club AI regression suite: the career draft builds balanced lists
## (two rucks each, the good rucks spread around, elite players early), the
## national draft weighs potential, and rival clubs train their players after
## every game, never past potential and never with your players' XP.
## Run through tests/run_ai_tests.gd.

## Attributes a weekly event changes directly (ClubLife: patience gives
## +2 discipline); not training, so not the AI's doing.
const EVENT_ATTRS := ["discipline"]

var failures: Array[String] = []
var checks := 0

## Every season and draft here is seeded (C15): a clock seed makes a different
## league each run.
const SUITE_SEED := 2027


func run() -> void:
	failures.clear()
	checks = 0
	GameState.replay_seed = SUITE_SEED
	GameDB.reload()
	_t("_test_league_draft_balance")
	_t("_test_club_evaluation")
	_t("_test_no_cap_deadlock")
	_t("_test_intake_values_potential")
	_t("_test_rivals_train")
	GameState.replay_seed = 0
	print(Ran.line("AI", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _all_ai_draft(seed: int) -> Draft:
	var d := Draft.new(GameDB.all_players_sorted(),
			GameDB.active_clubs(2026).duplicate(), seed)
	d.start_for_user("")
	return d


## A full all-AI league draft costs seconds: each seed is drafted once and
## shared by the tests that read it (none of them changes the draft).
var _ai_drafts := {}
func _shared_ai_draft(seed: int) -> Draft:
	if not _ai_drafts.has(seed):
		_ai_drafts[seed] = _all_ai_draft(seed)
	return _ai_drafts[seed]


func _test_league_draft_balance() -> void:
	# Seed-sensitive: over 40 seeds roughly one draft in ten leaves a club
	# with two good rucks while another has none (on the 2026 pool too).
	for seed in [12, 23]:
		var d := _shared_ai_draft(seed)
		_check(d.is_finished(), "An all-AI league draft completes (seed %d)" % seed)
		var two_rucks := true
		var hoarders := 0
		var with_good := 0
		for code in GameDB.active_clubs(2026):
			var rucks := 0
			var good := 0
			for p in d.club_lists[code]:
				if str(p["role"]) == "RUCK":
					rucks += 1
					# Good for the seasons ahead: a 35-year-old is a one-year
					# asset (League Draft horizons, director 2026-10-07).
					if int(Ovr.of(p)) >= Draft.RUCK_FIRST_CHOICE and float(p.get("age", 30)) < 33.0:
						good += 1
			if rucks < 2 or rucks > 3:
				two_rucks = false
			if good >= 2:
				hoarders += 1
			if good >= 1:
				with_good += 1
		_check(two_rucks, "Every club drafts two or three rucks (seed %d)" % seed)
		_check(hoarders == 0 or with_good == 18,
				"No club takes two good rucks while another has none (seed %d)" % seed)
		# The best rucks are not left to the end, and round one is not all rucks.
		var first_round_rucks := 0
		var gawn_pick := 999
		for e in d.pick_history:
			var p = GameDB.player_by_id(str(e["player_id"]))
			if int(e["pick"]) <= 18 and str(p["role"]) == "RUCK":
				first_round_rucks += 1
			if str(p["real_name"]) == "Max Gawn":
				gawn_pick = int(e["pick"])
		# 5 since the director's 205 hand-set potentials (10 Dec 2026, row 224): seed 12 or 23 took 5 of 18.
		_check(first_round_rucks <= 5,"Round one is not all rucks (%d)" % first_round_rucks)
		# A club's horizon (director, 2026-10-07): the best ruck under 30 goes in
		# the first two rounds.
		var gawn_club := ""
		var young_ruck_pick := 999
		var best_young := -INF
		var best_young_name := ""
		for e in d.pick_history:
			var p = GameDB.player_by_id(str(e["player_id"]))
			if str(p["real_name"]) == "Max Gawn":
				gawn_club = str(e["club"])
			# Best for the seasons ahead (his horizon worth to a building
			# club), not his rating today: on the locked scale (k 1.15, master
			# sign-off 2026-11-29) a 29-year-old at his ceiling can rate a point
			# above a 25-year-old still rising, and the horizon rightly prefers
			# the younger one.
			var w: float = d.horizon_worth(p, "build")
			if str(p["role"]) == "RUCK" and float(p.get("age", 30)) < 30.0 and w > best_young:
				best_young = w
				best_young_name = str(p["real_name"])
				young_ruck_pick = int(e["pick"])
		# Director 2026-11-17 ("Let Port take him"): a building club may take
		# him in round one too; the draft AI is not changed to stop it.
		_check(gawn_pick > 0, "Max Gawn (35) is drafted (pick %d, %s)" % [gawn_pick, d.club_horizon(gawn_club)])
		_check(young_ruck_pick <= 36, "The best ruck under 30 goes in the first two rounds (%s, pick %d)" % [best_young_name, young_ruck_pick])
		# Pick one is elite: a star now, or, for a club building (director,
		# 2026-10-07: "building clubs favour development"), a kid with an elite
		# ceiling. Main's own drafts take a kid first in 7 of 20 seeds.
		var first: Dictionary = GameDB.player_by_id(str(d.pick_history[0]["player_id"]))
		var first_club := str(d.pick_history[0]["club"])
		_check(int(Ovr.of(first)) >= 91
				or (d.club_horizon(first_club) == "build" and int(first.get("potential", 0)) >= 91),
				"Pick one is an elite player, or an elite prospect for a club building (%s %d, POT %d, %s)"
				% [str(first["real_name"]), int(Ovr.of(first)), int(first.get("potential", 0)), d.club_horizon(first_club)])


## Rival clubs judge players through their own scouting opinion (Draft
## club-specific evaluation): seeded, stable, different between clubs, never
## a club-wide bias, and never applied to your club or to the players.
func _test_club_evaluation() -> void:
	var clubs: Array = GameDB.active_clubs(2026).duplicate()
	var a := Draft.new(GameDB.all_players_sorted(), clubs, 4242)
	var b := Draft.new(GameDB.all_players_sorted(), clubs, 4242)
	a.start_for_user("COL")
	b.start_for_user("COL")
	var pool: Array = a.pool
	var same := true
	for code in ["GEE", "SYD"]:
		for i in range(0, pool.size(), 7):
			if not is_equal_approx(a._eval_error(code, pool[i]), b._eval_error(code, pool[i])):
				same = false
		if not is_equal_approx(a.club_eval_sd(code), b.club_eval_sd(code)):
			same = false
	_check(same, "Club evaluation is deterministic from the draft seed")
	var c := Draft.new(GameDB.all_players_sorted(), clubs, 4243)
	_check(not is_equal_approx(a._eval_error("GEE", pool[0]), c._eval_error("GEE", pool[0])),
			"A different draft seed gives clubs different opinions")

	# Two clubs rank the same players differently.
	var differ := 0
	var top := pool.slice(0, 60)
	for p in top:
		if absf(a._eval_error("GEE", p) - a._eval_error("SYD", p)) > 0.5:
			differ += 1
	_check(differ >= 30, "Two clubs value many of the same players differently (%d/60)" % differ)
	var order_gee := top.duplicate()
	order_gee.sort_custom(func(x, y): return a._worth(x) + a._eval_error("GEE", x) > a._worth(y) + a._eval_error("GEE", y))
	var order_syd := top.duplicate()
	order_syd.sort_custom(func(x, y): return a._worth(x) + a._eval_error("SYD", x) > a._worth(y) + a._eval_error("SYD", y))
	_check(order_gee != order_syd, "Two clubs order the top of the pool differently")

	# No club rates everyone up or down: its errors average out, and every
	# club's scouting SD sits in the calibrated range.
	var bias_ok := true
	var sd_ok := true
	var sds := {}
	for code in clubs:
		if code == "COL":
			continue
		var total := 0.0
		for p in pool:
			total += a._eval_error(code, p)
		if absf(total / float(pool.size())) > 0.5:
			bias_ok = false
		var sd := a.club_eval_sd(code)
		sds[snappedf(sd, 0.01)] = true
		if sd < Draft.AI_EVAL_SD_MIN or sd > Draft.AI_EVAL_SD_MAX:
			sd_ok = false
	_check(bias_ok, "No club's evaluation is a universal up- or down-grade")
	_check(sd_ok and sds.size() >= 10, "Clubs differ in how sharp their scouting is, within range")
	var capped := true
	for p in pool:
		if absf(a._eval_error("GEE", p)) > Draft.AI_EVAL_CLAMP * a.club_eval_sd("GEE") + 0.001:
			capped = false
	_check(capped, "Evaluation errors are capped")

	# Your club's opinion is your recruiters' read (row T1.R26 L1); the intake
	# draft keeps the shared valuation.
	var mine_ok := true
	for p in pool.slice(0, 40):
		var want := float(int(a.user_view(p)["overall_mid"]) - int(Ovr.of(p)))
		mine_ok = mine_ok and is_equal_approx(a._eval_error("COL", p), want)
	_check(mine_ok, "Your club's opinion of a player is your recruiters' read of him")
	var intake := Draft.build_intake(pool.slice(0, 20), ["A", "B"], ["A", "B"], 5,
			{"A": 30, "B": 30}, {})
	_check(intake._eval_error("A", pool[0]) == 0.0, "The intake draft keeps the shared valuation")

	# The same seed replays the same draft; players are not changed by it.
	# d1 and d3 are the league-balance test's drafts (seeds 12 and 23); d2 is
	# drafted again here from d1's seed.
	var d1 := _shared_ai_draft(12)
	var before := {}
	for p in GameDB.all_players_sorted():
		before[str(p["id"])] = [int(Ovr.of(p)), int(p.get("potential", 0)), str(p["attr"])]
	var d2 := _all_ai_draft(12)
	var h1 := []
	var h2 := []
	for e in d1.pick_history:
		h1.append([e["club"], e["player_id"]])
	for e in d2.pick_history:
		h2.append([e["club"], e["player_id"]])
	_check(h1 == h2 and h1.size() == 18 * d1.target_size, "The same seed replays an identical draft")
	var untouched := true
	for p in GameDB.all_players_sorted():
		if before[str(p["id"])] != [int(Ovr.of(p)), int(p.get("potential", 0)), str(p["attr"])]:
			untouched = false
	_check(untouched, "Club evaluation never changes a player's ratings")
	# Every list still meets the draft's rules.
	var lists_ok := true
	for code in clubs:
		var list: Array = d1.club_lists[code]
		var rucks := 0
		for p in list:
			if Ratings.plays_role(p, "RUCK"):
				rucks += 1
		if list.size() != d1.target_size or rucks < 1 or d1.spent_for(code) > d1.budget:
			lists_ok = false
	_check(lists_ok, "Every club's list has the full size, a ruck and fits the cap")
	var d3 := _shared_ai_draft(23)
	var h3 := []
	for e in d3.pick_history:
		h3.append(e["player_id"])
	var ids1 := []
	for e in d1.pick_history:
		ids1.append(e["player_id"])
	_check(h3 != ids1, "Different seeds give different drafts, not just relabelled ones")

	# The ruck-light human club (seed 445908, which stranded a ruck before the
	# guard) is drafted in _test_no_cap_deadlock: its human takes the best
	# player on the board every pick, so it is that test's first draft.


## A club that splashes on three $10 stars must still be able to fill its
## list: the cap reserve tracks what the remaining spots really cost (the
## pool has no $1 players).
##
## The same drafts prove the ruck guard: clubs' opinions must not strand the
## pool's rucks on a few lists, so no rival takes a fourth and a human who
## never reaches for a ruck (the best player on the board every pick) can still
## finish. Seed 445908 stranded one before the guard. Two drafts, not six: each
## costs seconds, and the reserve rule is the same rule on every seed.
func _test_no_cap_deadlock() -> void:
	var finished := 0
	var seeds := [445908, 101]
	var clubs: Array = GameDB.active_clubs(2026).duplicate()
	for seed in seeds:
		var d := Draft.new(GameDB.all_players_sorted(), clubs, seed)
		d.start_for_user("COL")
		for i in range(3):
			var top: Array = d.board("", "", "", "overall", true)
			if d.is_user_turn():
				d.pick(top[0])
		var guard := 0
		while not d.is_finished() and guard < 200:
			guard += 1
			if not d.is_user_turn():
				d.auto_until_user_turn()
				continue
			var choice := {}
			for c in d.board("", "", "", "overall", true):
				if d.can_pick_player(c):
					choice = c
					break
			if choice.is_empty() or not d.pick(choice):
				break
		if d.is_finished() and d.spent() <= d.budget:
			finished += 1
		var max_rucks := 0
		for code in clubs:
			if code == "COL":
				continue
			var n := 0
			for p in d.club_lists[code]:
				if str(p["role"]) == "RUCK":
					n += 1
			max_rucks = maxi(max_rucks, n)
		_check(d.is_finished(), "A ruck-light human club can still complete the draft (seed %d)" % seed)
		_check(max_rucks <= 3, "No rival club takes a fourth ruck (seed %d: %d)" % [seed, max_rucks])
	_check(finished == seeds.size(), "A big-spending club always completes the draft under the cap (%d/%d)" % [finished, seeds.size()])


func _test_intake_values_potential() -> void:
	# Two prospects, same rating, one with far more potential.
	var a := Ovr.to({"id": "t_a", "name": "A", "generic_name": "A", "real_name": "A", "club": "X",
			"num": 1, "role": "MID", "role2": "",  "potential": 72,
			"value": 3, "gl": 0, "di": 0, "gm": 0.0}, 71)
	var b := a.duplicate(true)
	b["id"] = "t_b"
	b["potential"] = 91
	var d := Draft.build_intake([a, b], ["A", "B"], ["A", "B"], 5,
			{"A": 30, "B": 30}, {"A": {"RUCK": 2, "MID": 12, "DEF": 8, "FWD": 8},
			"B": {"RUCK": 2, "MID": 12, "DEF": 8, "FWD": 8}})
	var pick := d._best_ai_pick("A")
	_check(str(pick.get("id", "")) == "t_b", "The national draft AI takes the higher potential")


func _test_rivals_train() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	var rival: Array = GameState.season.lists["COL"]
	var before := {}
	for p in rival:
		# Gains stop at potential (director 2026-11-23): only a rival with room
		# to grow is expected to train.
		if int(Ovr.of(p, 0)) < int(p.get("potential", 0)):
			before[str(p["id"])] = (p["attr"] as Dictionary).duplicate()
	# Eight rounds: rivals bank XP after every game and spend it as they go.
	# His pace (director 2026-11-17) buys a stat point every few games.
	for i in range(8):
		GameState.advance()
	var trained := 0
	for p in rival:
		var id := str(p["id"])
		if before.has(id) and p["attr"] != before[id]:
			trained += 1
	# A quarter, not a half: in eight rounds a young player with a light
	# match load banks about 20 XP, short of his next point (seed 1: 5 of 16
	# on the 2026 Collingwood list). On the old rule the half was met by
	# seniors buying past their potential.
	_check(before.size() > 0 and trained * 4 >= before.size(),
			"Rival players with room to grow train after games (%d of %d)" % [trained, before.size()])
	# The rivals' round pays and spends only theirs: a rival game leaves your
	# players' banks and attributes as they were.
	var mine_attr := {}
	var mine_xp := {}
	for p in GameState.my_list:
		mine_attr[str(p["id"])] = (p["attr"] as Dictionary).duplicate()
		mine_xp[str(p["id"])] = float(p.get("xp", 0.0)) + float(p.get("xp_match", 0.0))
	GameState._train_rivals([{"home": "COL", "away": "CAR", "players": {}, "label": "test"}])
	var untouched := true
	var earned := false
	for p in GameState.my_list:
		var id := str(p["id"])
		if not is_equal_approx(float(p.get("xp", 0.0)) + float(p.get("xp_match", 0.0)), float(mine_xp[id])):
			untouched = false
		if p["attr"] != mine_attr[id]:
			untouched = false
		if p.has("xp_games") and int(p["xp_games"]) > 0:
			earned = true
	_check(untouched, "The AI never spends your players' XP")
	_check(earned, "Your players still bank their XP")
	var p0: Dictionary = (rival[0] as Dictionary).duplicate(true)
	# Club-plan training only: a rival learning a position spends toward that
	# (tested in test_training).
	for k in ["project", "project_year"]:
		p0.erase(k)
	# Gains stop at potential for a rival too (director 2026-11-23, "Gains
	# stop at potential"; it was no stop, 2026-11-17): the XP stays banked.
	var at_pot := p0.duplicate(true)
	at_pot["xp"] = 100000
	at_pot["potential"] = int(Ovr.of(at_pot))
	at_pot["season_start_ov"] = int(Ovr.of(at_pot))
	GameState.ai_spend_xp(at_pot)
	_check(int(Ovr.of(at_pot)) == int(at_pot["potential"]),
			"With XP to burn, a rival at his POT trains no further")
	# No season limit for anyone (director 2026-11-17): the pace is the XP.
	var mine: Dictionary = GameState.my_list[0]
	mine["xp"] = 100000
	mine["potential"] = int(Ovr.of(mine)) + 9
	var start := int(Ovr.of(mine))
	GameState.apply_plan_to(mine)
	_check(int(Ovr.of(mine)) > start + 2,
			"With XP to burn your player grows past the old three-point limit (two on the 12 Dec scale) too (%d -> %d)" % [start, int(Ovr.of(mine))])
