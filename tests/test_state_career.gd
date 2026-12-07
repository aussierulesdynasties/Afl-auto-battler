extends RefCounted
## A career coaching a standalone state club (TODO row 128, part two): the
## start with your Forge creations, his club's season with his matches on the
## full engine and his men training, saved and loaded mid-season, his board's
## verdict, the AFL letter taken and turned down, the state lists turned over
## at the rollover and saved, and a sacking with its offers, the reprieve and
## the end of the road. Run through tests/run_state_career_tests.gd.
## Seeded: the career sets its seed; one career runs through the suite, in order.

var failures: Array[String] = []
var checks := 0

const SEED := 4242
## Werribee: a standalone VFL club.
const CLUB := "WER"
## The 24 standalone clubs, 8 in each league (the approved slice).
const STANDALONE := {"VFL": 8, "SANFL": 8, "WAFL": 8}


func run() -> void:
	failures.clear()
	checks = 0
	GameDB.reload()
	_t("_test_start")
	_t("_test_live_match")
	_t("_test_his_season")
	_t("_test_board_verdict")
	_t("_test_letter_taken")
	_t("_test_letter_declined")
	_t("_test_lists_saved")
	_t("_test_sacked")
	print(Ran.line("State career", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## The start: real lists, the 2026 National Draft run by every club's own
## staff, your Forge club and prospect in, then the state job.
func _test_start() -> void:
	GameState.delete_saved_career()
	GameState.reset()
	GameState.replay_seed = SEED
	GameState.career_seed = SEED
	GameState.set_forge_club({"name": "Port Melbourne", "short": "Borough", "code": "PMB",
			"location": "port-melbourne", "primary": "#1B3A8C", "secondary": "#C8102E",
			"accent": "#FFFFFF", "design": "hoops", "kit": "p/s/a"})
	GameState.set_forge_player({"first": "Ted", "last": "Forge", "role": "FWD", "height_cm": 185,
			"style": "small_forward", "strengths": ["goalkicking"], "weaknesses": ["kicking"], "foot": "L"})
	_check(GameState.create_club(GameState.forge_club()) == "", "Your Forge club comes into the state career's start")
	_check(GameState.add_custom_prospect(GameState.forge_player()) == "", "Your Forge prospect comes into the state career's start")
	var prospect := str(GameState.custom_prospect_id)
	GameState.begin_real_lists()
	GameState.draft.start_for_user("")
	GameState.finish_intake_draft()
	_check(int(GameState.season_year) == 2027 and str(GameState.my_club) == "" and GameState.season != null,
			"The first season is 2027 with every AFL club run by its own staff (%d, '%s')" % [GameState.season_year, GameState.my_club])
	# The Forge club joins as a new club (row 172) and the prospect was drafted
	# by a club's staff or waits in the pool.
	var forge_in := (GameState.league_lists as Dictionary).has("PMB") or (GameState.expansion as Dictionary).has("PMB") \
			or (GameState.season.ladder as Dictionary).has("PMB")
	_check(forge_in, "Your Forge club is in the career")
	var found := false
	for code in GameState.league_lists:
		for p in GameState.league_lists[code]:
			found = found or str(p.get("id", "")) == prospect
	for p in GameState.draftee_pool:
		found = found or str(p.get("id", "")) == prospect
	_check(prospect != "" and found, "Your Forge prospect is in the career (%s)" % prospect)
	# Only the 24 standalone clubs can be taken.
	for id in STANDALONE:
		var n := StateJob.standalone(id).size()
		_check(n == int(STANDALONE[id]), "%s has %d standalone clubs (%d)" % [id, STANDALONE[id], n])
	var refused := []
	for code in GameDB.state_clubs:
		if str(GameDB.state_clubs[code].get("afl_club", "")) != "" and StateJob.begin(GameState, str(code)):
			refused.append(code)
	_check(refused.is_empty() and not StateJob.on(GameState), "An AFL club's state side cannot be taken (%s)" % [refused])
	_check(not StateJob.begin(GameState, "RIC"), "An AFL club is not a state job")
	_check(StateJob.begin(GameState, CLUB), "Werribee's job can be taken")
	_check(StateJob.club(GameState) == CLUB and StateJob.league(GameState) == "VFL" and str(GameState.my_club) == "",
			"He coaches Werribee in the VFL, with no AFL club")
	var b: Dictionary = GameState.state_job["board"]
	_check(int(b.get("clubs", 0)) == 22 and int(b.get("year", 0)) == 2027 and str(b.get("goal", {}).get("text", "")) != "",
			"His board sets a goal for 2027 among the VFL's 22 clubs (%s)" % [b.get("goal", {})])
	_check(not StateJob.begin(GameState, "SUB"), "A second state job cannot be taken on top")


## His match coached live (GameState.prepare_state_match, pending_phase
## "state") against the same week simmed (StateJob.step), from one save: the
## match set up is the one his league's season would decide, its result goes on
## the state ladder where the simmed one would, and the AFL week runs the same.
func _test_live_match() -> void:
	_check(GameState.coached_club() == CLUB and GameState.coached_list() == StateLists.men(GameState, CLUB)
			and GameState.coached_selection() == GameState.state_job.get("selection", {}),
			"In a state career the club he coaches is his state club, its men and his side")
	# To the first week he has a state match.
	var n := 0
	while n < 12 and StateJob.next_match(GameState).is_empty():
		StateJob.step(GameState)
		n += 1
	var m := StateJob.next_match(GameState)
	_check(not m.is_empty() and (str(m.get("home", "")) == CLUB or str(m.get("away", "")) == CLUB),
			"He has a state match to play within %d weeks (%s)" % [n, m])
	if m.is_empty():
		return
	_check(GameState.save_career(), "The career saves before his match")
	var s := StateJob.season_of(GameState)
	_check(s.next_match_of(CLUB, 1 << 20) == m,
			"With every round due (a save catching up) the match to coach is still his first outstanding one")
	var afl0: Dictionary = (GameState.season.ladder as Dictionary).duplicate(true)
	var afl_round0: int = GameState.season.round_index
	var state0: Dictionary = (s.ladder as Dictionary).duplicate(true)
	var state_round0 := s.round_index
	# Set up: nothing is recorded anywhere.
	_check(GameState.prepare_state_match(), "His state match is set up to be coached live")
	_check(GameState.pending_phase == "state" and GameState.pending_sim != null
			and str(GameState.pending_match.get("home", "")) == str(m["home"])
			and str(GameState.pending_match.get("away", "")) == str(m["away"])
			and int(GameState.pending_match.get("seed", 0)) == int(m["seed"]),
			"The match set up is his league's next match of his, on its seed (%s)" % [GameState.pending_match])
	var side := 0 if str(m["home"]) == CLUB else 1
	_check(GameState.pending_sim.moment_side == side and (GameState.pending_sim.squads[side] as Squad).code == CLUB,
			"The coach box is his club's")
	_check(GameState.season.ladder == afl0 and GameState.season.round_index == afl_round0
			and s.ladder == state0 and s.round_index == state_round0,
			"Setting the match up records nothing on the AFL or the state ladder")
	# Coached with every call left alone (the box's defaults).
	var live: Dictionary = GameState.pending_sim.run()
	GameState.finish_interactive_match(live)
	_check(GameState.pending_match.is_empty() and GameState.pending_sim == null and GameState.pending_phase == ""
			and GameState.state_played.is_empty(), "The match set up is cleared once it is finished")
	_check(GameState.season.round_index == afl_round0 + 1, "The AFL week is played with it (round %d)" % GameState.season.round_index)
	var his_live := _his_result(GameState.state_results)
	_check(not his_live.is_empty() and his_live.get("score", []) == live["score"] and bool(his_live.get("full", false))
			and his_live.get("goals", []) == live["goals"] and int(his_live.get("round", 0)) == int(m["round"]),
			"His league records the match he coached (%s, coached %s)" % [his_live.get("score", []), live["score"]])
	var row: Dictionary = s.ladder.get(CLUB, {})
	var row0: Dictionary = state0.get(CLUB, {})
	_check(int(row.get("w", 0)) + int(row.get("l", 0)) + int(row.get("d", 0))
			== int(row0.get("w", 0)) + int(row0.get("l", 0)) + int(row0.get("d", 0)) + 1,
			"His match counts once on the state ladder")
	var no_club := true
	for res in GameState.last_results:
		no_club = no_club and str(res["home"]) != CLUB and str(res["away"]) != CLUB
	_check(no_club and not (GameState.season.ladder as Dictionary).has(CLUB),
			"His match is nowhere in the AFL round or on the AFL ladder")
	var afl_live: Dictionary = (GameState.season.ladder as Dictionary).duplicate(true)
	var state_live: Dictionary = (s.ladder as Dictionary).duplicate(true)
	# The same week from the same save, the box left empty: the match set up
	# and run as a simulated match is the simmed one.
	_check(GameState.load_career(), "The career loads back to before his match")
	_check(GameState.prepare_state_match(), "His match is set up again from the save")
	GameState.pending_sim.moment_side = -1
	var unwatched: Dictionary = GameState.pending_sim.run()
	GameState.finish_interactive_match(unwatched)
	s = StateJob.season_of(GameState)
	var state_unwatched: Dictionary = (s.ladder as Dictionary).duplicate(true)
	var afl_unwatched: Dictionary = (GameState.season.ladder as Dictionary).duplicate(true)
	# Sim the week, from the same save.
	_check(GameState.load_career(), "The career loads back again")
	_check(StateJob.step(GameState) != "", "Sim the week plays the week")
	s = StateJob.season_of(GameState)
	var his_sim := _his_result(GameState.state_results)
	_check(his_sim.get("score", []) == unwatched["score"] and s.ladder == state_unwatched,
			"The match set up, played with no coach in the box, is the simmed match: the state ladder is the same (%s, simmed %s)"
			% [unwatched["score"], his_sim.get("score", [])])
	_check(GameState.season.ladder == afl_unwatched and GameState.season.ladder == afl_live,
			"The AFL ladder is the same whether his match is coached or simmed")
	print("State career: live match %s, coached with the box's defaults %s, simmed %s, state ladders equal %s"
			% [m, live["score"], his_sim.get("score", []), s.ladder == state_live])


## His club's result among `results` ({} for none).
func _his_result(results: Array) -> Dictionary:
	for res in results:
		if str(res.get("home", "")) == CLUB or str(res.get("away", "")) == CLUB:
			return res
	return {}


## His club's season: his matches on the full engine, every other on the quick
## model, his men training each week; saved and loaded halfway.
func _test_his_season() -> void:
	var s := StateJob.season_of(GameState)
	_check(s != null and s.league == "VFL", "His league's season is there")
	if s == null:
		return
	var steps := 0
	while steps < 10 and not s.is_season_over():
		StateJob.step(GameState)
		steps += 1
	# Saved and loaded halfway: the job, the board and his men come back.
	var job: Dictionary = (GameState.state_job as Dictionary).duplicate(true)
	var men: Array = (StateLists.men(GameState, CLUB) as Array).duplicate(true)
	var at := s.round_index
	_check(GameState.save_career() and GameState.load_career(), "A state career saves and loads mid-season")
	s = StateJob.season_of(GameState)
	_check(s != null and s.round_index == at, "His season comes back at round %d" % at)
	_check(GameState.state_job == job, "His job and board come back as saved")
	var back: Array = StateLists.men(GameState, CLUB)
	var same := back.size() == men.size()
	for i in range(mini(back.size(), men.size())):
		same = same and (back[i] as Dictionary) == (men[i] as Dictionary)
	_check(same, "His men come back as saved (%d of %d)" % [back.size(), men.size()])
	if s == null:
		return
	var spent0 := StateLeagues.spent_usec
	var his0 := StateLeagues.his_usec
	var t0 := Time.get_ticks_usec()
	while steps < 80 and not s.is_season_over():
		StateJob.step(GameState)
		steps += 1
	var t_all := Time.get_ticks_usec() - t0
	var t_his := StateLeagues.his_usec - his0
	var t_state := StateLeagues.spent_usec - spent0 - t_his
	print("State career: %d weeks %d ms, his matches %d ms, the state leagues %d ms (%.1f%%)"
			% [steps, t_all / 1000, t_his / 1000, t_state / 1000, 100.0 * t_state / maxf(1.0, t_all - t_state)])
	_check(s.is_season_over(), "His state season is played out (%d steps)" % steps)
	var his := []
	var quick_totals := []
	var others_full := 0
	for round in s.results:
		for res in round:
			var total := int(res["score"][0]) + int(res["score"][1])
			if str(res["home"]) == CLUB or str(res["away"]) == CLUB:
				his.append(res)
			else:
				quick_totals.append(total)
				others_full += 1 if bool(res.get("full", false)) else 0
	var all_full := his.all(func(r): return bool(r.get("full", false)) and not r.has("quick"))
	_check(his.size() == 18 and all_full, "His 18 home-and-away matches are played on the full engine (%d)" % his.size())
	_check(others_full == 0 and quick_totals.size() > 150, "Every other match is on the quick model")
	# The quick model was fitted on the full engine: his matches score alike.
	var his_mean: float = his.reduce(func(a, r): return a + int(r["score"][0]) + int(r["score"][1]), 0) / float(maxi(1, his.size()))
	var quick_mean: float = quick_totals.reduce(func(a, t): return a + t, 0) / float(maxi(1, quick_totals.size()))
	var sd := float(s.quick.get("total_sd", 25.0))
	_check(absf(his_mean - quick_mean) < sd, "His matches score like the quick model's (%.0f v %.0f a match, spread %.0f)" % [
			his_mean, quick_mean, sd])
	# His men played and trained each week he had a match (XP), and spent it.
	var games := his.size() + _his_finals(s)
	print("State career: Werribee %s, %d finals" % [s.ladder.get(CLUB, {}), games - his.size()])
	var trained := StateLists.men(GameState, CLUB).filter(func(p): return int(p.get("xp_games", 0)) == games)
	_check(trained.size() == StateLists.men(GameState, CLUB).size(),
			"Every Werribee man earned XP in each of the club's %d matches (%d of %d)" % [games, trained.size(),
			StateLists.men(GameState, CLUB).size()])
	# A league he does not coach develops once, at its season's end: until
	# then each man banks his club's matches (director 2026-12-06).
	var sa: StateSeason = GameState.state_seasons["SANFL"]
	var alone: Array = GameDB.league_clubs("SANFL").filter(
			func(c): return str(GameDB.state_clubs.get(c, {}).get("afl_club", "")) == "")
	var club := str(alone[0]) if not alone.is_empty() else ""
	var sa_games := 0
	for round in sa.results:
		for res in round:
			sa_games += 1 if str(res.get("home", "")) == club or str(res.get("away", "")) == club else 0
	for week in sa.finals.get("weeks", []):
		for m in week:
			sa_games += 1 if str(m.get("home", "")) == club or str(m.get("away", "")) == club else 0
	var sa_men: Array = StateLists.men(GameState, club)
	var counted := sa_men.filter(func(p): return int(p.get("xp_games", 0)) + int(p.get("dev_games", 0)) == sa_games)
	var banking := sa_men.filter(func(p): return p.has("dev_games"))
	_check(sa_games >= 18 and counted.size() == sa_men.size() and sa_men.size() > 30,
			"Each %s man has his club's %d SANFL matches, banked or paid (%d of %d)" % [club, sa_games,
			counted.size(), sa_men.size()])
	_check(banking.size() == (0 if sa.is_season_over() else sa_men.size()),
			"%s's men bank their weeks until the SANFL season ends (%d banking, over: %s)" % [club, banking.size(),
			sa.is_season_over()])


## His club's finals matches this season (each on the full engine).
func _his_finals(s: StateSeason) -> int:
	var n := 0
	for week in s.finals.get("weeks", []):
		for m in week:
			if str(m.get("home", "")) == CLUB or str(m.get("away", "")) == CLUB:
				n += 1
				_check(bool(m.get("full", false)), "His %s is played on the full engine" % str(m.get("label", "final")))
	return n


## His board's verdict when his state season ends.
func _test_board_verdict() -> void:
	var s := StateJob.season_of(GameState)
	var b: Dictionary = GameState.state_job["board"]
	var hist: Array = GameState.state_job["history"]
	_check(hist.size() == 1 and int(b.get("ended", 0)) == 2027 and str(b.get("verdict", "")) != "",
			"His board gives its verdict on 2027 (%s)" % [b.get("verdict", "")])
	if hist.is_empty() or s == null:
		return
	var h: Dictionary = hist[-1]
	var pos := 0
	var table: Array = s.ladder_sorted()
	for i in range(table.size()):
		if str(table[i]["code"]) == CLUB:
			pos = i + 1
	_check(str(h["club"]) == CLUB and int(h["position"]) == pos and int(h["clubs"]) == 22,
			"His season is on his record: %s, %d of %d" % [h["club"], int(h["position"]), int(h["clubs"])])
	_check(bool(h["met"]) == ClubLife.goal_met(b["goal"], pos, int(s.ladder[CLUB]["w"]), 22),
			"The goal is met or missed by the AFL board's rule")


## The AFL season closes: a strong state season brings a letter; he takes it.
func _test_letter_taken() -> void:
	# To the AFL Grand Final, where his state season closes (StateJob.season_close):
	# a weak season brings no letter to stop at, so stop at the close itself.
	var n := 0
	while n < 60 and not GameState.season.is_season_over():
		StateJob.step(GameState)
		n += 1
	_check(int(GameState.season_year) == 2027 and int(GameState.state_job["board"].get("ended", 0)) == 2027,
			"His 2027 season closes with the AFL's (%d)" % int(GameState.season_year))
	var h: Dictionary = (GameState.state_job["history"] as Array)[-1]
	var strong := bool(h["met"]) and bool(h["finals"]) and not bool(GameState.state_job["board"].get("sacked", false))
	_check(StateJob.letter_open(GameState) == strong,
			"A letter comes after a strong state season and only then (strong %s, letter %s)" % [strong, StateJob.letter_open(GameState)])
	if not strong:
		# The seed's season was not strong: the rule is checked above; the
		# rest needs a letter, so the season is marked strong for it.
		h["met"] = true
		h["finals"] = true
		StateJob._letter(GameState)
	_check(GameState.save_career(), "The career saves with the letter open")
	var l := StateJob.letter(GameState)
	var code := str(l.get("code", ""))
	_check(code != "" and (GameState.season.ladder as Dictionary).has(code) or ClubMoves.is_joining(GameState, code),
			"The letter is from an AFL club (%s)" % code)
	var gone := ClubMoves._senior_coach(GameState, code)
	_check(StateJob.accept_letter(GameState), "He takes the letter's job")
	while n < 120 and StateJob.on(GameState):
		StateJob.step(GameState)
		n += 1
	_check(str(GameState.my_club) == code and not StateJob.on(GameState),
			"He is the senior coach of %s and his state job has ended ('%s')" % [code, GameState.my_club])
	var c: Dictionary = ClubArcs._st(GameState)["coach"]
	_check(str(c.get("club", "")) == code and str(c.get("moved", {}).get("from", "")) == CLUB,
			"His coaching record shows the move from Werribee")
	var now := ClubMoves._senior_coach(GameState, code)
	_check(now.is_empty() and str(gone.get("status", "free")) != "club",
			"The club's senior coach made way (was %s, now %s, his status %s)" % [gone.get("name", "none"),
			now.get("name", "none"), gone.get("status", "")])
	_check((GameState.state_job["history"] as Array).size() == 1, "His state season stays on his record")
	# An AFL career: the club he coaches is his AFL club, and there is no state match to set up.
	_check(GameState.coached_club() == code and GameState.coached_list() == GameState.my_list
			and GameState.coached_selection() == GameState.my_selection(),
			"In an AFL career the club he coaches is his AFL club, its list and his side")
	_check(StateJob.next_match(GameState).is_empty() and not GameState.prepare_state_match()
			and GameState.pending_match.is_empty() and GameState.pending_phase == "",
			"An AFL career has no state match to set up")


## Loaded back to the letter, he turns it down: the off-season and draft run
## themselves and he starts 2028 at Werribee, his board's goal set again.
func _test_letter_declined() -> void:
	_check(GameState.load_career() and StateJob.letter_open(GameState), "The career loads back to the open letter")
	var before := {}
	for p in StateLists.men(GameState, CLUB):
		before[str(p["id"])] = float(p.get("age", 0.0))
	_check(StateJob.decline_letter(GameState), "He turns the letter down")
	var n := 0
	while n < 120 and int(GameState.season_year) == 2027:
		StateJob.step(GameState)
		n += 1
	_check(int(GameState.season_year) == 2028 and StateJob.club(GameState) == CLUB and str(GameState.my_club) == "",
			"He starts 2028 at Werribee (%d, %s)" % [GameState.season_year, StateJob.club(GameState)])
	var h: Dictionary = (GameState.state_job["history"] as Array)[-1]
	var b: Dictionary = GameState.state_job["board"]
	_check(int(b.get("year", 0)) == 2028 and int(b.get("last_finish", 0)) == int(h["position"]) and not b.has("verdict"),
			"His board sets 2028's goal from last year's finish (%d)" % int(b.get("last_finish", 0)))
	# The lists turned over: every man still there is a year older; each list
	# is back to its 2026 number of men.
	var older := 0
	var kept := 0
	for p in StateLists.men(GameState, CLUB):
		var id := str(p["id"])
		if before.has(id):
			kept += 1
			older += 1 if is_equal_approx(float(p["age"]), float(before[id]) + 1.0) else 0
	_check(kept > 0 and older == kept, "Every Werribee man still there is a year older (%d of %d)" % [older, kept])
	var short := []
	for code in StateLists.codes():
		if StateLists.men(GameState, code).size() < GameDB.state_rated(code).size():
			short.append(code)
	_check(short.is_empty(), "Every state list is topped up to its 2026 number (short: %s)" % [short])
	var fresh := []
	for code in StateLists.codes():
		fresh.append_array(StateLists.men(GameState, code).filter(func(p): return str(p["id"]).begins_with("st2028_")))
	_check(not fresh.is_empty() and fresh.all(func(p): return p.has("season_start_ov")),
			"The state leagues' %d new men start the season with their rating noted" % fresh.size())
	# The side his men are paid for is the side his match fields: his pick.
	var pool := StateLeagues.side_pool(GameState, CLUB)
	var auto := Ratings.select_side(pool)
	var auto_ids := {}
	for p in auto["ground"] + auto["bench"]:
		auto_ids[str(p["id"])] = true
	var left_out := {}
	for p in pool:
		if Ratings.available(p) and not auto_ids.has(str(p["id"])) and ["DEF", "FWD", "MID"].has(str(p["role"])):
			left_out = p
			break
	_check(not left_out.is_empty(), "Werribee have a fit man outside the game's pick")
	GameState.state_job["selection"] = {str(left_out.get("role", "FWD")): [str(left_out.get("id", ""))]}
	var picked := {}
	StateLeagues.strengths(GameState, [CLUB], picked)
	var sq := Squad.new("", pool.duplicate(true), true, CLUB, GameState.state_job["selection"])
	var fielded: Array = (sq.ground + sq.bench).map(func(p): return str(p["id"]))
	var paid: Array = picked.get(CLUB, [])
	fielded.sort()
	paid.sort()
	_check(paid == fielded and paid.has(str(left_out.get("id", ""))),
			"The men paid for his match are the side he picked (%d named)" % paid.size())
	GameState.state_job["selection"] = {}


## The turned-over state lists save and load as they are.
func _test_lists_saved() -> void:
	var was: Dictionary = (GameState.state_lists as Dictionary).duplicate(true)
	_check(GameState.save_career() and GameState.load_career(), "The career saves and loads after the rollover")
	var diff := []
	for code in was:
		var a: Array = was[code]
		var b: Array = StateLists.men(GameState, str(code))
		if a.size() != b.size():
			diff.append("%s size" % code)
			continue
		for i in range(a.size()):
			if (a[i] as Dictionary) != (b[i] as Dictionary):
				diff.append("%s %s" % [code, a[i].get("id", "")])
				break
	_check(was.size() == StateLists.codes().size() and diff.is_empty(), "Every state list comes back as saved (%s)" % [diff.slice(0, 3)])


## Sacked: offers from low standalone clubs in his league, one reprieve, then
## the end; a premiership restores the reprieve.
func _test_sacked() -> void:
	_check(GameState.load_career() and StateJob.club(GameState) == CLUB, "The career loads back at Werribee")
	var s := StateJob.season_of(GameState)
	if s == null:
		_check(false, "His season is there")
		return
	var sj: Dictionary = GameState.state_job
	sj["reprieves"] = 1
	StateJob._sacked(GameState)
	var offers: Array = StateJob.offers(GameState)
	var times := int(sj["sackings"])
	StateJob._sacked(GameState)
	_check(int(sj["sackings"]) == times and StateJob.offers(GameState) == offers,
			"A sacking counts once a year (%d)" % times)
	var table: Array = s.ladder_sorted()
	var finish := {}
	for i in range(table.size()):
		finish[str(table[i]["code"])] = i + 1
	var eligible: Array = StateJob.standalone("VFL").filter(func(c): return c != CLUB)
	eligible.sort_custom(func(a, b): return int(finish[a]) > int(finish[b]))
	var low: Array = eligible.slice(0, ClubMoves.SACKED_FROM_BOTTOM)
	var codes: Array = offers.map(func(o): return str(o["code"]))
	_check(offers.size() == mini(ClubMoves.OFFERS, low.size()) and codes.all(func(c): return low.has(c)),
			"Sacked, he has %d offers from the VFL's lowest standalone clubs (%s of %s)" % [ClubMoves.OFFERS, codes, low])
	var sorted := codes.duplicate()
	sorted.sort_custom(func(a, b): return int(finish[a]) < int(finish[b]))
	_check(sorted == codes and StateJob.waiting(GameState), "The offers come best finish first and wait for his answer")
	if codes.is_empty():
		return
	var to := str(codes[0])
	_check(StateJob.take_offer(GameState, to), "He takes the job at %s" % to)
	_check(StateJob.club(GameState) == to and int(sj["reprieves"]) == 0 and StateJob.offers(GameState).is_empty()
			and int(sj["board"]["confidence"]) == ClubLife.START_CONFIDENCE,
			"He coaches %s with his reprieve spent and a new board" % to)
	# Sacked again with no reprieve: his coaching career is over.
	StateJob._sacked(GameState)
	_check(StateJob.over(GameState) and StateJob.offers(GameState).is_empty() and StateJob.step(GameState) == "",
			"Sacked again with no reprieve, his career is over")
	_check(not StateJob.on(GameState) and StateJob.club(GameState) == "" and not StateJob.begin(GameState, CLUB),
			"Once his career is over he coaches nobody and no new job starts")
	# A premiership restores the reprieve (as in the AFL).
	sj["over"] = 0
	sj["reprieves"] = 0
	var h: Dictionary = (sj["history"] as Array)[-1]
	h["premier"] = true
	h["met"] = false
	sj["board"]["ended"] = int(GameState.season_year)
	sj["board"]["sacked"] = false
	StateJob.season_close(GameState)
	_check(int(sj["reprieves"]) == 1, "A premiership restores his reprieve")
