extends RefCounted
const Ovr := preload("res://tests/ovr.gd")
## The board, morale and the weekly event card. Run through
## tests/run_club_tests.gd.

## The screens' controls, by name, in one place (tests/screens).
const Coaching := preload("res://tests/screens/coaching.gd")

var failures: Array[String] = []
var checks := 0

## Every season and draft here is seeded (C15): a clock seed makes a different
## league each run.
const SUITE_SEED := 2027


## The suite runs as three suites of about 110 s on CI, not one of 330 s (CI
## audit, 2 Dec 2026). Each part runs its functions in this order from the same
## seeded start; every function that needs a season starts its own.
const PARTS := [
	# 1: the season, its end card, availability and the weekly events.
	[
		"_test_rules", "_test_season_flow", "_test_season_end_card_for_non_finalist",
		"_test_unavailable_not_left_out", "_test_events", "_test_event_tradeoffs", "_test_event_decisions",
	],
	# 2: backing a player, promised games and talks.
	[
		"_test_backing_rules", "_test_backing_flow", "_test_backing_card_guard", "_test_backing_named_side",
		"_test_backing_ask_closes_when_picked", "_test_run_offer_only_out_of_side",
		"_test_backing_suspended_named_side", "_test_promised_game_named_side", "_test_promise_no_room",
		"_test_auto_pick_keeps_promised", "_test_promise_keeps_trial_player",
		"_test_pushing_for_games_needs_no_games", "_test_fact_talks", "_test_backing_lasts_the_season",
	],
	# 3: firsts, the board, team form and the Coaching hub.
	[
		"_test_firsts_rules", "_test_firsts_flow", "_test_firsts_goals", "_test_first_goal_candidates",
		"_test_first_goal_any_player_once", "_test_sacking", "_test_board_patience", "_test_board_warning_line",
		"_test_team_form", "_test_board_confidence", "_test_coaching_hub", "_test_how_we_play_reads",
		"_test_how_we_play_quiet", "_test_how_we_play_unlocks_on_the_third_game",
		"_test_goal_follows_rank_by_clubs", "_test_board_goal_said_aloud",
	],
]


func run(part := 1) -> void:
	failures.clear()
	checks = 0
	GameState.replay_seed = SUITE_SEED
	# These fixtures (Geelong's second ruck off the 18, a club's 21st man) are about the rules, not
	GameDB.reload()
	for test in PARTS[part - 1]:
		_t(test)
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	var elsewhere := []
	for i in PARTS.size():
		if i != part - 1:
			elsewhere.append_array(PARTS[i])
	print(Ran.line("Club" if part == 1 else "Club part %d" % part, self, [], elsewhere))


## A sit-down card from the deck about `p`, opening on `case` with the facts
## in `info` (as GameState.talk_info gives them).
func _talk_card(p: Dictionary, case: String, info: Dictionary) -> Dictionary:
	var facts := ClubStories.player_fact(GameState, p, false, info, 99, 0)
	facts["talk_case"] = case
	facts["talk_text"] = ClubLife.talk_text(case, info)
	var deck := StoryDeck.all()
	return StoryEngine.build(deck, StoryDeck.by_id(deck, "selection_talk_" + case), facts, {},
			RandomNumberGenerator.new(), GameState.story_week())


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _test_rules() -> void:
	_check(str(ClubLife.board_goal(2, 3)["key"]) == "top4" and str(ClubLife.board_goal(17)["key"]) == "wins7",
			"The board expects more from a stronger list")
	# Bands match what a list of that rank reaches most years; only a top list
	# that finished top four last year is asked to do it again.
	var keys := []
	for r in [1, 2, 3, 7, 8, 12, 13, 18]:
		keys.append(str(ClubLife.board_goal(r)["key"]))
	_check(keys == ["finals", "finals", "finals", "finals", "top12", "top12", "wins7", "wins7"],
			"Board goals follow the list's rank (%s)" % str(keys))
	_check(str(ClubLife.board_goal(1, 4)["key"]) == "top4" and str(ClubLife.board_goal(1, 5)["key"]) == "finals"
			and str(ClubLife.board_goal(3, 1)["key"]) == "finals" and str(ClubLife.board_goal(1, 0)["key"]) == "finals",
			"Top four is asked only of a top list that was top four last year")
	_check(ClubLife.goal_met({"pos": 8}, 6, 12) and not ClubLife.goal_met({"pos": 8}, 10, 12)
			and ClubLife.goal_met({"wins": 7}, 15, 7), "Goals are judged on position or wins")
	_check(int(ClubLife.after_match(60, 45)["confidence"]) == 63 and int(ClubLife.after_match(60, -10)["confidence"]) == 58,
			"Wins lift the board, losses cost it, a thrashing counts one more")
	var star := Ovr.to({"id": "s",  "morale": 70}, 89)
	var kid := Ovr.to({"id": "k",  "morale": 70}, 71)
	ClubLife.morale_after_match([star, kid], {"k": true}, true)
	_check(int(star["morale"]) == 64 and int(kid["morale"]) == 74,
			"Playing and winning lifts morale; a star left out sulks")
	# Suspended, or healed only as the week ticked over: he could not play,
	# so he was not left out.
	var banned := Ovr.to({"id": "b",  "morale": 70}, 89)
	ClubLife.morale_after_match([banned], {"k": true}, true, {}, 0.0, {"b": true})
	_check(int(banned["morale"]) == 70, "A star who could not play this week does not sulk (%d)" % int(banned["morale"]))
	star["morale"] = 30
	var unhappy_price := Contracts.asking_salary(star)
	star["morale"] = 70
	_check(unhappy_price > Contracts.asking_salary(star), "An unhappy player asks more to re-sign")
	_check(ClubLife.form({"morale": 100}) > 0.0 and ClubLife.form({"morale": 20}) < 0.0,
			"Morale nudges match form")
	# The profile says so wherever it matters, in the same direction as the engine.
	for m in [20, 50, 70, 90, 100]:
		var said := ClubLife.mood_effect(m)
		var f := ClubLife.form({"morale": m})
		_check((said == "") == (absf(f) < 0.015) and (said.contains("lifting") == (f > 0.0) or said == ""),
				"The profile's word on morale %d matches its match effect (%s)" % [m, said])


func _test_season_flow() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	_check(GameState.board_goal_text() != "" and GameState.board_confidence() == ClubLife.START_CONFIDENCE,
			"A season starts with a board goal")
	# Settle this week's decision card first: some defaults move the board
	# (backing a player in the papers costs -4), and the season seed comes from
	# the clock, so which card appears varies run to run. Measure the match alone.
	GameState._settle_week_event()
	var before := GameState.board_confidence()
	var rival_before := {}
	for code in GameState.season.lists:
		if code != "GEE":
			for p in GameState.season.lists[code]:
				rival_before[str(p["id"])] = ClubLife.morale(p)
	GameState.advance()
	var res := GameState.last_match
	var side := 0 if str(res["home"]) == "GEE" else 1
	var margin := int(res["score"][side]) - int(res["score"][1 - side])
	var moved := GameState.board_confidence() - before
	_check((margin > 0 and moved > 0) or (margin < 0 and moved < 0) or margin == 0,
			"The board reacts to your result (%+d after a %+d game)" % [moved, margin])
	var changed := false
	for p in GameState.my_list:
		if ClubLife.morale(p) != ClubLife.MORALE_BASE:
			changed = true
	_check(changed, "Morale moves after a game")
	# Morale moves match form, so a rival's players take the week by the same
	# rule as yours: who played is lifted (more for a win), a fit player left
	# out loses some. Run for your club alone it was a free edge every week.
	var rival_ok := true
	var played_count := 0
	var left_out_count := 0
	for r in GameState.last_results:
		for s in range(2):
			var code := str(r["home"] if s == 0 else r["away"])
			if code == "GEE":
				continue
			var won := int(r["score"][s]) > int(r["score"][1 - s])
			# A Gambler senior coach adds his swing on top (row 119): +2 / -2.
			var swing := 0
			if str(CoachEffects.arch_of(code)[1]) == "GAMB":
				swing = Archetypes.SWING_WIN if won else Archetypes.SWING_LOSS
			var on := {}
			for row in (r["roster"] as Array)[s]:
				on[str(row["id"])] = true
			for p in GameState.season.lists[code]:
				var was := int(rival_before.get(str(p["id"]), ClubLife.MORALE_BASE))
				if on.has(str(p["id"])):
					# Then a step of drift towards his opinion of his coach (ClubLife.drift_morale).
					rival_ok = rival_ok and absi(ClubLife.morale(p) - clampi(was + (4 if won else 1) + swing, 5, 100)) <= ClubLife.DRIFT_STEP
					played_count += 1
				elif int(p.get("injury_weeks", 0)) <= 0 and was > 5:
					rival_ok = rival_ok and ClubLife.morale(p) <= was
					left_out_count += 1
	_check(rival_ok and played_count > 100 and left_out_count > 0,
			"Rival players' morale moves by your club's rule (%d played, %d left out)" % [played_count, left_out_count])
	_check(GameState.club_goals.size() == GameState.season.ladder.size() and GameState.club_goals.has("GEE"),
			"Every club gets a board goal")
	var goals_before := str(GameState.club_goals)
	_check(GameState.save_career() and GameState.load_career()
			and GameState.board_goal_text() != "", "The board survives a save and load")
	_check(str(GameState.club_goals) == goals_before, "Every club's board goal survives a save and load")
	# Last year's finish feeds the board: the top list, top four last year, is asked again.
	var saved_goals: Dictionary = GameState.club_goals.duplicate(true)
	var saved_board: Dictionary = GameState.board.duplicate(true)
	var ranked := []
	for code in GameState.season.ladder:
		ranked.append([Squad.new(str(code), GameState.season.lists[code], true, str(code)).strength(), code])
	ranked.sort_custom(func(a, b): return a[0] > b[0])
	var best := str(ranked[0][1])
	GameState._last_finish = {best: 2}
	GameState._open_board_season()
	_check(str(GameState.club_goals[best]["key"]) == "top4", "The best list, top four last year, is asked for top four again")
	GameState._last_finish = {}
	GameState._open_board_season()
	_check(str(GameState.club_goals[best]["key"]) == "finals", "Without that history the best list is asked for finals")
	GameState.club_goals = saved_goals
	GameState.board = saved_board
	var season = GameState.season
	season.round_index = season.fixture.size()
	GameState.ensure_finals()
	while not season.is_season_over():
		GameState.advance()
	var hist: Array = GameState.board.get("history", [])
	_check(hist.size() == 1 and str(GameState.board.get("verdict", "")) != "",
			"The board gives its verdict at season's end")
	# The one card the week your season ends (a Grand Final side's comes with
	# the last game) is allowed; nothing else.
	var after_cards := []
	for c in GameState.week_events:
		var t := StoryDeck.by_id(StoryDeck.all(), str(c.get("tid", "")))
		if not (t.get("phase", []) as Array).has("season_end"):
			after_cards.append(str(c.get("tid", "")))
	_check(after_cards.is_empty(), "No event cards once the season is over, bar the season-end one (%s, %s)" % [str(after_cards), GameState.my_finals_status()])


## A side that misses the finals gets its season-end card in the first
## finals week, so the club decks' losing-year cards (ladder_min) can be
## dealt: Brisbane last on the ladder may hear the whispers of going home.
func _test_season_end_card_for_non_finalist() -> void:
	GameState.reset()
	GameState.start_season("BRL", GameDB.club_list("BRL"))
	GameState._settle_week_event()
	var season = GameState.season
	for code in season.ladder:
		var row: Dictionary = season.ladder[code]
		row["w"] = 0 if str(code) == "BRL" else 10
		row["pts"] = int(row["w"]) * 4
	season.round_index = season.fixture.size()
	GameState.ensure_finals()
	_check(GameState.my_finals_status() == "", "Brisbane, last, are not in the finals")
	_check(ClubStories.season_end_due(GameState), "A side out of the finals is due its season-end card")
	var whispers := StoryDeck.by_id(StoryDeck.all(), "brl_go_home_whispers")
	var ctx: Dictionary = ClubStories.context(GameState, "season_end")
	var w := StoryEngine.week_abs(int(ctx.get("year", 2000)), int(ctx.get("week", 0)))
	_check(not whispers.is_empty() and not StoryEngine.eligible_subject(whispers, ctx, GameState.story, w, RandomNumberGenerator.new()).is_empty(),
			"Brisbane's losing-year card can be dealt from last place")
	var cards: Array = ClubStories.pick(GameState)
	var ids := []
	for c in cards:
		ids.append(str(c.get("tid", "")))
	var all_end := not ids.is_empty()
	for id in ids:
		if not (StoryDeck.by_id(StoryDeck.all(), id).get("phase", []) as Array).has("season_end"):
			all_end = false
	_check(all_end, "The card dealt is a season-end card (%s)" % str(ids))
	_check(not ClubStories.season_end_due(GameState), "Once a season: no second season-end card")


## Through a real round (GameState._after_round): a player whose injury or
## suspension runs out at this very round's tick could not play, so he is not
## "left out while fit", at your club or a rival's, and a game you promised
## him does not sting. Who was unavailable is read before the week ticks
## down; read after the tick, or not passed on, both stings come back.
func _test_unavailable_not_left_out() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	GameState._settle_week_event()
	var base := ClubLife.MORALE_BASE
	var promised := "You promised him a game and left him out"
	# Two of yours out for this game only, each promised a game: one in his
	# last week injured, one in his last week suspended.
	var mine := []
	var n := GameState.my_list.size()
	_check(n > 30, "Geelong has a full list (%d)" % n)
	for k in [["injury_weeks", n - 1], ["suspension_weeks", n - 2]]:
		var p: Dictionary = GameState.my_list[int(k[1])]
		p[str(k[0])] = 1
		p["morale"] = base
		p["expects_game"] = 12
		mine.append(p)
	# The same two at every rival club.
	var rivals := []
	for code in GameState.season.lists:
		if str(code) == "GEE":
			continue
		var list: Array = GameState.season.lists[code]
		for k in [["injury_weeks", list.size() - 1], ["suspension_weeks", list.size() - 2]]:
			var q: Dictionary = list[int(k[1])]
			q[str(k[0])] = 1
			q["morale"] = base
			rivals.append([str(code), q])
	# Geelong's match and two others: four rival clubs (eight of their men) are
	# enough to read, and the round's other matches are most of its time.
	var rm: Array = GameState.season.fixture[GameState.season.round_index]
	var others := 0
	for m in rm.duplicate():
		if str(m["home"]) != "GEE" and str(m["away"]) != "GEE":
			others += 1
			if others > 2:
				rm.erase(m)
	GameState.advance()
	var res := GameState.last_match
	var side := 0 if str(res["home"]) == "GEE" else 1
	var on := {}
	for row in (res["roster"] as Array)[side]:
		on[str(row["id"])] = true
	for p in mine:
		var id := str(p["id"])
		var why := []
		for r in Trust.reasons(GameState.relations, Trust.player_key(id)):
			why.append(str(r["why"]))
		_check(not on.has(id) and Backing.fit(p) and not p.has("expects_game"),
				"(setup) %s sat out, his week ran out at the tick, and the promise was settled" % id)
		# The round's drift (his opinion of you, a group he stands with) moves him
		# at most one step; a sting for being left out is bigger.
		_check(absi(ClubLife.morale(p) - base) <= ClubLife.DRIFT_STEP and not why.has(promised),
				"Out this week, so not left out: no sting, no broken promise (morale %d, trust %s)" % [ClubLife.morale(p), str(why)])
	# Rivals: only the clubs that played this round.
	var rosters := {}
	for r in GameState.last_results:
		for s in range(2):
			var ids := {}
			for row in (r["roster"] as Array)[s]:
				ids[str(row["id"])] = true
			rosters[str(r["home"] if s == 0 else r["away"])] = ids
	var seen := 0
	var stung := []
	for pair in rivals:
		if not rosters.has(pair[0]):
			continue
		var q: Dictionary = pair[1]
		seen += 1
		if (rosters[pair[0]] as Dictionary).has(str(q["id"])) or not Backing.fit(q) or absi(ClubLife.morale(q) - base) > ClubLife.DRIFT_STEP:
			stung.append("%s %s %d" % [pair[0], q["id"], ClubLife.morale(q)])
	# As for yours: the round's drift moves him at most one step, a sting more.
	_check(seen >= 8 and stung.is_empty(),
			"A rival's man out this week is not stung either (%d checked; wrong: %s)" % [seen, str(stung)])


func _test_events() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	var ctx := ClubStories.context(GameState)
	ctx["club"]["losing_run"] = 3
	var story := StoryEngine.new_state()
	var seen := {}
	var quiet := 0
	for r in range(1, 60):
		ctx["week"] = r
		var cards := StoryEngine.pick_week(StoryDeck.all(), ctx, story)
		if cards.is_empty():
			quiet += 1
			continue
		var e: Dictionary = cards[0]
		# A big week deals two cards; the board's may be the second.
		for c in cards:
			seen[str((c as Dictionary)["key"])] = true
		var opts: Array = e["options"]
		if not (opts.size() >= 2 and int(e["default"]) < opts.size()):
			_check(false, "Event %s offers a real choice" % e["key"])
	_check(quiet > 5 and quiet < 35, "Some weeks are quiet (%d of 59)" % quiet)
	_check(seen.has("board_wants_answers"), "Losing streaks bring the board to your door (%s)" % str(seen.keys()))
	# The extra session is one card of a big deck: it must be dealable on a
	# losing run, not drawn inside these 59 weeks (more cards, fewer draws each).
	var extra := StoryDeck.by_id(StoryDeck.all(), "training_extra_session")
	_check(not extra.is_empty() and not StoryEngine.eligible_subject(extra, ctx, StoryEngine.new_state(),
			StoryEngine.week_abs(int(ctx.get("year", 2000)), 5), RandomNumberGenerator.new()).is_empty(),
			"A losing run can bring the extra training session")
	# Resolving: rest a sore star and he sits out. The deck walk above read a
	# context copy and its own story state, so the same fresh career serves.
	var star: Dictionary = GameState.my_list[0]
	GameState.week_event = GameState.story_card("health_pulled_up_sore", star)
	GameState.resolve_week_event(0)
	var side: Dictionary = GameState.current_side()
	var picked := false
	for k in side:
		if (side[k] as Array).has(str(star["id"])):
			picked = true
	_check(bool(star.get("rested", false)) and not picked, "Resting a sore star keeps him out of the side")
	_advance_mine()
	_check(not star.has("rested"), "He is back for the next week")
	# An unanswered card gives nothing for free: a training card left alone
	# is a normal week (no XP, no morale, no fresh legs) ...
	var ev := GameState.story_card("training_extra_session")
	GameState.week_event = ev
	var xp_before := {}
	var morale_before := {}
	for q in GameState.my_list:
		xp_before[str(q["id"])] = int(q.get("xp", 0))
		morale_before[str(q["id"])] = ClubLife.morale(q)
	GameState._settle_week_event()
	var untouched := true
	for q in GameState.my_list:
		untouched = untouched and int(q.get("xp", 0)) == int(xp_before[str(q["id"])]) \
				and ClubLife.morale(q) == int(morale_before[str(q["id"])]) and not q.has("fresh") and not q.has("heavy_legs")
	_check(bool(ev.get("resolved", false)) and int(ev["choice"]) == -1 and untouched,
			"An unanswered training card changes nothing")
	_advance_mine()
	# ... but not acting has its consequences: a sore star nobody rested
	# plays sore, and silence over an incident costs the board's confidence.
	var sore_star: Dictionary = {}
	for q in GameState.my_list:
		if int(q.get("injury_weeks", 0)) == 0 and not q.has("rested"):
			sore_star = q  # a fit player: an injured one is "ruled out anyway"
			break
	GameState.week_event = GameState.story_card("health_pulled_up_sore", sore_star)
	GameState._settle_week_event()
	_check(bool(sore_star.get("sore", false)) and not bool(sore_star.get("rested", false)),
			"A sore star nobody rests plays sore")
	var conf_before := GameState.board_confidence()
	var paper_man: Dictionary = GameState.my_list[2]
	var paper_morale := ClubLife.morale(paper_man)
	GameState.week_event = GameState.story_card("media_in_the_papers", paper_man)
	var silence: Dictionary = GameState.week_event["unanswered"]
	var paper_trust := Trust.value(GameState.relations, Trust.player_key(str(paper_man["id"])))
	_check(int(silence["trust"]) == -2 and str(silence.get("hint", "")).contains("opinion of you"),
			"The card says what saying nothing costs: %s" % str(silence.get("hint", "")))
	GameState._settle_week_event()
	_check(GameState.board_confidence() == conf_before and ClubLife.morale(paper_man) == paper_morale
			and Trust.value(GameState.relations, Trust.player_key(str(paper_man["id"]))) < paper_trust,
			"Saying nothing about the papers costs his trust, not the board, and lifts nobody")
	_advance_mine()
	var heavy := GameState.story_card("training_extra_session")
	GameState.week_event = heavy
	GameState.resolve_week_event(0)
	var p3: Dictionary = GameState.my_list[3]
	_check(bool(p3.get("heavy_legs", false)), "A heavy week leaves heavy legs for game day")
	var sim := MatchSim.new(GameState.my_squad(), Squad.new("COL", GameDB.club_list("COL"), false, "COL"), 5)
	var legs_ok := true
	for p in sim.squads[0].ground:
		if float(sim.energy[str(p["id"])]) > 88.0:
			legs_ok = false
	_check(legs_ok, "Heavy legs start the match below full energy")


## Every card is a trade-off: neither answer is all upside.
func _test_event_tradeoffs() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	_check(GameState.story_card("training_extra_session")["options"].size() == 2, "No free 'normal week' beside a free recovery week")
	# A kid pushing for games: a development week tells him he isn't ready
	# (director 2026-11-10): his opinion of you falls, and with it his odds of
	# re-signing; missing a game he wasn't picked for is no cost, so the card
	# doesn't call it one.
	var kid: Dictionary = GameState.my_list[30]
	kid["morale"] = 70
	kid["xp"] = 0
	var kid_card := GameState.story_card("training_kid_pushing", kid)
	var dev_lines := str(kid_card["options"][1]["detail"])
	_check(dev_lines.contains(" opinion of you down") and not dev_lines.contains("His opinion")
			and not dev_lines.contains("{name_s}") and dev_lines.contains("re-sign with us")
			and not dev_lines.contains("misses this week's game"),
			"A development week costs his opinion of you and says what it does to his re-signing (%s)" % dev_lines)
	var opinion_was := GameState.opinion_of_you(str(kid["id"]))
	GameState.week_event = kid_card
	GameState.resolve_week_event(1)
	_check(GameState.opinion_of_you(str(kid["id"])) < opinion_was,
			"A development week lowers his opinion of you (%d -> %d)" % [opinion_was, GameState.opinion_of_you(str(kid["id"]))])
	_check(bool(kid.get("rested", false)) and not Ratings.available(kid),
			"A development week takes him out of this week's game")
	_check(ClubLife.morale(kid) == 70, "A development week is not a free morale lift")
	_check(ClubLife.DEV_WEEK_XP + GameState.XP_SQUAD < GameState.XP_SENIOR_GAME
			and ClubLife.DEV_WEEK_XP + GameState.XP_SQUAD > GameState.reserves_xp(),
			"A development week is worth less than a senior game and more than the reserves")
	# ...or his chance: he expects to be picked.
	var kid2: Dictionary = GameState.my_list[31]
	kid2["morale"] = 70
	GameState.week_event = GameState.story_card("training_kid_pushing", kid2)
	GameState.resolve_week_event(0)
	_check(Ratings.available(kid2) and ClubLife.morale(kid2) == 75 and int(kid2.get("expects_game", 0)) == 10,
			"Giving him a game: thrilled, available, and he expects to be picked")
	# On auto-pick he is named on the ground, without you touching the side.
	var on_ground := false
	for p in GameState.my_squad().ground:
		if str(p["id"]) == str(kid2["id"]):
			on_ground = true
	_check(on_ground, "Auto-pick names the kid you gave a game (%s)" % GameState.week_event.get("outcome", ""))
	_check(str(GameState.week_event.get("outcome", "")).contains("in the side this week"),
			"The outcome says auto-pick has him")
	kid2.erase("expects_game")
	# An unhappy player: sitting down with him commits you to a game.
	var sulk: Dictionary = GameState.my_list[26]
	sulk["morale"] = 30
	GameState.week_event = GameState.story_card("selection_unhappy", sulk)
	GameState.resolve_week_event(0)
	_check(ClubLife.morale(sulk) == 45 and bool(sulk.get("expects_game", false)), "A talk lifts him, and he expects a game")
	# Your own side that leaves him out: the promise is broken, and it sours.
	var side: Dictionary = GameState.current_side()
	for k in side:
		(side[k] as Array).erase(str(sulk["id"]))
	side["OUT"] = [str(sulk["id"])]
	GameState.set_selection(side)
	var before := ClubLife.morale(sulk)
	_advance_mine()
	GameState.set_selection({})
	if int(sulk.get("injury_weeks", 0)) <= 0:
		_check(ClubLife.morale(sulk) <= before - 12 + 2, "Left out after the talk, it sours (%d -> %d)" % [before, ClubLife.morale(sulk)])
	else:
		print("SKIP: he was injured this week, so being left out says nothing")
	_check(not sulk.has("expects_game"), "The expectation lasts one week")
	var sulk2: Dictionary = GameState.my_list[27]
	var mate: Dictionary = GameState.my_list[0]
	sulk2["morale"] = 30
	mate["morale"] = 70
	GameState.week_event = GameState.story_card("selection_unhappy", sulk2)
	GameState.resolve_week_event(1)
	# His dip is sized by how he takes being dropped (Temperament, Card Pass 1).
	var dip := maxi(1, roundi(5.0 * Temperament.scale(sulk2, "dropped")))
	_check(ClubLife.morale(sulk2) == 30 - dip and ClubLife.morale(mate) == 72, "Earn it: he dips, the group lifts")

## Each card is a decision, not a good button and a bad one: both options
## carry a cost, the costs are real, and nothing repeats every week.
func _test_event_decisions() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	# --- Contract: a real premium for certainty, only when affordable ------
	var star: Dictionary = GameState.my_list[2]
	Ovr.to(star, 85)
	star["contract_years"] = 1
	star["morale"] = 70
	star["age"] = 24.0
	var ask := Contracts.asking_salary(star)
	var early := ClubLife.early_price(star)
	_check(early >= ask + 1 and float(early) >= float(ask) * 1.12,
			"Extending early costs materially more than today's price (%d v %d)" % [early, ask])
	_check(ClubLife.extension_wanted(star, {}), "A star out of contract asks to extend")
	var good: Dictionary = star.duplicate(true)   # deep: OVR is read from his attr dict
	Ovr.to(good, ClubLife.EXTENSION_MIN_OVR - 3)
	# His headline is his best line (decision 3): bring down what only his
	# other positions weigh, so no line of his reads star level.
	var own_w: Dictionary = Rating.WEIGHTS[Rating.apos_of(good)]
	for _i in 99:
		if int(Rating.ovr(good, 0)) < ClubLife.EXTENSION_MIN_OVR:
			break
		for k in (good["attr"] as Dictionary).keys():
			if not own_w.has(k):
				good["attr"][k] = maxi(1, int(good["attr"][k]) - 1)
	_check(int(Rating.ovr(good, 0)) < ClubLife.EXTENSION_MIN_OVR and not ClubLife.extension_wanted(good, {}),
			"A good player below star level waits for the off-season (headline %d)" % int(Rating.ovr(good, 0)))
	_check(not ClubLife.extension_wanted(star, {"extension|someone_else": true}),
			"Only one star asks to extend early in a season")
	_check(bool(ClubStories.player_fact(GameState, star, false, {}, 1, 999999999)["extension_ok"])
			and not bool(ClubStories.player_fact(GameState, star, false, {}, 1, -50)["extension_ok"]),
			"No extension card when the cap cannot carry it")
	_check(not ClubLife.extension_wanted(star, {"extension|" + str(star["id"]): true}),
			"He asks once a season, not every week")
	GameState.salary_cap = 999999999
	var sal_before := int(star["salary"])
	GameState.week_event = GameState.story_card("contracts_wants_to_extend", star)
	GameState.resolve_week_event(1)
	_check(int(star["contract_years"]) == 1 and int(star["salary"]) == sal_before and ClubLife.morale(star) == 65,
			"Waiting commits nothing and costs a little morale")
	# Waiting's upside and its risk, sized from the price curve (bible §4).
	var flat := Ovr.to({"id": "w_flat",  "age": 26.0, "morale": 70}, 88)
	var up := flat.duplicate(true)   # deep: OVR is read from his attr dict
	Ovr.to(up, 88 + 2)
	var rise := Contracts.asking_salary(up) - Contracts.asking_salary(flat)
	var waits := ClubLife.wait_words(flat, 2)
	_check(waits.contains("about 2 points") and waits.contains(Contracts.money(rise))
			and ClubLife.wait_words(flat, 0) == ClubLife.WAIT_FLAT
			and RegEx.create_from_string("[0-9]").search(ClubLife.WAIT_LIFT + ClubLife.WAIT_FLAT) == null,
			"Waiting says how far his development should lift his price this season (%s)" % waits)
	var wait_card: Dictionary = GameState.story_card("contracts_wants_to_extend", star)
	var wait_opt: Dictionary = (wait_card.get("options", []) as Array)[1] if (wait_card.get("options", []) as Array).size() > 1 else {}
	_check(str(wait_opt.get("detail", "")).contains("At the off-season he asks") and not str(wait_opt.get("detail", "")).contains("{"),
			"The Wait answer on the card carries what waiting can cost (%s)" % str(wait_opt.get("detail", "")))
	GameState.week_event = GameState.story_card("contracts_wants_to_extend", star)
	GameState.resolve_week_event(0)
	_check(int(star["salary"]) == early and int(star["contract_years"]) == 3,
			"Extending locks in the early price for three seasons (young)")
	var vet: Dictionary = GameState.my_list[3]
	vet["contract_years"] = 1
	vet["age"] = 31.0
	_check(ClubLife.early_years(vet) == 2, "An older player extends for less time")
	# Already re-signed when the card resolves: nothing changes.
	var signed: Dictionary = GameState.my_list[4]
	signed["contract_years"] = 3
	var s_sal := int(signed["salary"])
	GameState.week_event = GameState.story_card("contracts_wants_to_extend", signed)
	GameState.resolve_week_event(0)
	_check(int(signed["salary"]) == s_sal and int(signed["contract_years"]) == 3,
			"An extension card for a player already signed changes nothing")
	# The cap filled up since the card was drawn: no extension, no punishment.
	var late: Dictionary = GameState.my_list[5]
	late["contract_years"] = 1
	late["morale"] = 70
	GameState.salary_cap = 0
	GameState.week_event = GameState.story_card("contracts_wants_to_extend", late)
	GameState.resolve_week_event(0)
	_check(int(late["contract_years"]) == 1 and ClubLife.morale(late) == 70,
			"No cap room at resolution: he waits, and is not punished for it")
	GameState.salary_cap = 999999999
	# --- Sore player: playing is a real risk, resting a real cost ----------
	var sore: Dictionary = GameState.my_list[1]
	var base_risk := Injuries.chance(sore)
	GameState.week_event = GameState.story_card("health_pulled_up_sore", sore)
	GameState.resolve_week_event(1)
	var risk := Injuries.chance(sore)
	_check(is_equal_approx(risk, base_risk * ClubLife.SORE_RISK) and risk > 0.15 and risk < 0.4,
			"Playing him sore: a real but not certain breakdown risk (%.2f)" % risk)
	_check(is_equal_approx(MatchSim._start_energy(sore), ClubLife.SORE_LEGS), "...and he starts short of a gallop")
	# --- Training: development against freshness ---------------------------
	var q: Dictionary = GameState.my_list[6]
	var r0 := Injuries.chance(q)
	GameState.week_event = GameState.story_card("training_extra_session")
	GameState.resolve_week_event(0)
	_check(Injuries.chance(q) > r0 and float(MatchSim._start_energy(q)) < 100.0,
			"A heavy week: heavier legs and more soft-tissue risk")
	_advance_mine()
	var q2: Dictionary = GameState.my_list[6]
	var m0 := ClubLife.morale(q2)
	var r1 := Injuries.chance(q2)
	GameState.week_event = GameState.story_card("training_extra_session")
	GameState.resolve_week_event(1)
	_check(Injuries.chance(q2) < r1 and ClubLife.morale(q2) >= mini(100, m0 + 3),
			"A recovery week: fewer injuries and a lift")
	# --- Board pressure: once a losing run, not every week of it -----------
	var fires := {}
	var board_card := StoryDeck.by_id(StoryDeck.all(), "board_wants_answers")
	var bctx := ClubStories.context(GameState)
	for losses in [3, 4, 5, 6]:
		bctx["club"]["losing_run"] = losses
		fires[losses] = not StoryEngine.eligible_subject(board_card, bctx, StoryEngine.new_state(), 10,
				RandomNumberGenerator.new()).is_empty()
	_check(fires[3] and not fires[4] and not fires[5] and fires[6],
			"The board calls at three and six straight losses, not every week (%s)" % str(fires))
	# --- Unhappy: not the same player again straight away; never injured --
	var sad: Dictionary = GameState.my_list[20]
	sad["morale"] = 20
	var mood_card := StoryDeck.by_id(StoryDeck.all(), "selection_unhappy")
	var uctx := ClubStories.context(GameState)
	# He comes on a low opinion of you and a short fuse (row 214), not on his mood.
	var dirty := ClubStories.player_fact(GameState, sad, false, {}, 21, 0)
	dirty["trust"] = -30
	dirty["temperament"] = ["fiery"]
	uctx["players"] = [dirty]
	var recent := StoryEngine.new_state()
	recent["subj"][str(sad["id"])] = 8
	var rng := RandomNumberGenerator.new()
	_check(StoryEngine.eligible_subject(mood_card, uctx, recent, 10, rng).is_empty()
			and not StoryEngine.eligible_subject(mood_card, uctx, StoryEngine.new_state(), 10, rng).is_empty(),
			"The same unhappy player does not come back two weeks later")
	sad["injury_weeks"] = 3
	uctx["players"] = [ClubStories.player_fact(GameState, sad, false, {}, 99, 0)]
	_check(StoryEngine.eligible_subject(mood_card, uctx, StoryEngine.new_state(), 10, rng).is_empty(),
			"No 'sit down with him' card for an injured player you cannot pick")
	sad["injury_weeks"] = 0
	# The promise resolves once.
	sad["morale"] = 30
	GameState.week_event = GameState.story_card("selection_unhappy", sad)
	GameState.resolve_week_event(0)
	_advance_mine()
	var after_one := ClubLife.morale(sad)
	# Only the promise is measured: next week's card (settled with its
	# default when left unanswered) can move the whole group's morale.
	GameState.week_event = {}
	_advance_mine()
	_check(not sad.has("expects_game") and absi(ClubLife.morale(sad) - after_one) <= 6,
			"A promised game is judged once, not every week after")
	# --- Repetition: never the same card two weeks running with others about
	var repeats := 0
	var last := ""
	var rctx := ClubStories.context(GameState)
	var rstory := StoryEngine.new_state()
	for r in range(1, 80):
		rctx["week"] = r
		var cards := StoryEngine.pick_week(StoryDeck.all(), rctx, rstory)
		var k := str((cards[0] as Dictionary).get("key", "")) if not cards.is_empty() else ""
		if k != "" and k == last:
			repeats += 1
		last = k
	_check(repeats == 0, "No card twice in a row (%d repeats)" % repeats)
	# --- A player who has left before the card resolves ---------------------
	var gone := Ovr.to({"id": "gone_player",  "attr": {"durability": 50}}, 85)
	GameState.week_event = GameState.story_card("health_pulled_up_sore", gone)
	var outcome := GameState.resolve_week_event(1)
	_check(outcome.begins_with("The moment has passed"), "A card about a departed player resolves harmlessly")


func _test_sacking() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	# The Fair board's rule (warned on one poor season, sacked on the next); every
	# step's rule is _test_board_patience's.
	GameState.board_patience = "fair"
	GameState.board["goal"] = {"key": "top4", "text": "Finish in the top four", "pos": 0}
	GameState.board["confidence"] = 10
	# The board's season-end judgement on a home and away season that left GEE
	# last, built by hand: the real season's close (finals, verdict) is
	# _test_season_flow's; this is the warning-then-sack rule.
	var season = GameState.season
	var codes: Array = season.ladder.keys()
	codes.sort()
	codes.erase("GEE")
	codes.append("GEE")
	for i in range(codes.size()):
		var row: Dictionary = season.ladder[codes[i]]
		row["w"] = 20 - i
		row["l"] = 3 + i
		row["d"] = 0
		row["p"] = 23
		row["pf"] = 2400 - i * 20
		row["pa"] = 2000
	season.round_index = season.fixture.size()
	season.recalc_ladder()
	_check(GameState.my_position() == codes.size() and GameState.premier() != "GEE",
			"GEE finish last and win no flag (%d)" % GameState.my_position())
	GameState._board_season_end()
	_check(bool(GameState.board.get("warned", false)) and not GameState.is_sacked(),
			"A first bad season brings a final warning")
	GameState.board["confidence"] = 10
	GameState._board_season_end()
	_check(GameState.is_sacked(), "A second one and you are sacked")


## Board patience: how many poor seasons the board puts up with before it
## warns you and then moves on you. The same poor career is warned in a
## different season on Patient and on Ruthless.
func _test_board_patience() -> void:
	var patient := DifficultyDials.step("board_patience", "patient")
	var fair := DifficultyDials.step("board_patience", "fair")
	var ruthless := DifficultyDials.step("board_patience", "ruthless")
	# The rule on its own: a poor season under each step, then the next.
	var p1 := ClubLife.season_end(10, false, false, 0, patient)
	var p2 := ClubLife.season_end(10, false, bool(p1["warned"]), int(p1["poor_seasons"]), patient)
	var p3 := ClubLife.season_end(10, false, bool(p2["warned"]), int(p2["poor_seasons"]), patient)
	_check(not bool(p1["warned"]) and not bool(p1["sacked"]) and int(p1["confidence"]) == 10
			and bool(p2["warned"]) and not bool(p2["sacked"]) and int(p2["confidence"]) >= 35
			and bool(p3["sacked"]), "Patient: the first poor season is forgiven, the second warns, the third sacks")
	var f1 := ClubLife.season_end(10, false, false, 0, fair)
	var f2 := ClubLife.season_end(10, false, bool(f1["warned"]), int(f1["poor_seasons"]), fair)
	_check(bool(f1["warned"]) and not bool(f1["sacked"]) and bool(f2["sacked"]),
			"Fair: the first poor season warns and the second sacks, as before the dials")
	_check(str(f1["verdict"]) == "Final warning: end next season with the board's confidence under %d%% and you are gone." % int(fair.get("poor_season_below", ClubLife.WARN_LINE)),
			"The final warning names what sacks you: the board's confidence at season's end (%s)" % str(f1["verdict"]))
	_check(ClubLife.season_end(34, false, false, 0, fair)["warned"] == false
			and ClubLife.season_end(34, false, false, 0, ruthless)["warned"] == true,
			"Ruthless counts a season that only scrapes by as poor; Fair does not")
	var met := ClubLife.season_end(60, true, true, 2, patient)
	_check(not bool(met["warned"]) and int(met["poor_seasons"]) == 0,
			"A season that meets the goal clears the warning and the count")
	# The same poor career through the real season end, seeded.
	var warned_in := {}
	var sacked_in := {}
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	for step in ["patient", "fair", "ruthless"]:
		_board_dial(step)
		warned_in[step] = 0
		sacked_in[step] = 0
		for n in range(1, 5):
			GameState.board["goal"] = {"key": "top4", "text": "Finish in the top four", "pos": 0}
			GameState.board["confidence"] = 10
			GameState._board_season_end()
			if int(warned_in[step]) == 0 and bool(GameState.board.get("warned", false)):
				warned_in[step] = n
			if GameState.is_sacked():
				sacked_in[step] = n
				break
	_check(int(warned_in["patient"]) == 2 and int(sacked_in["patient"]) == 3
			and int(warned_in["ruthless"]) == 1 and int(sacked_in["ruthless"]) == 2
			and int(warned_in["fair"]) == 1 and int(sacked_in["fair"]) == 2,
			"The same poor career is warned in season 2 on Patient and season 1 on Ruthless (warned %s, sacked %s)" % [str(warned_in), str(sacked_in)])
	# Patient said so in the board's words, and the count survives a save.
	_board_dial("patient")
	GameState.board["goal"] = {"key": "top4", "text": "Finish in the top four", "pos": 0}
	GameState.board["confidence"] = 10
	GameState._board_season_end()
	_check(GameState.board_why() == "The board is losing patience." and int(GameState.board.get("poor_seasons", 0)) == 1,
			"A forgiven poor season is reported in the board's words: %s" % GameState.board_why())
	_check(GameState.save_career() and GameState.load_career() and int(GameState.board.get("poor_seasons", 0)) == 1
			and GameState.board_patience == "patient", "The count of poor seasons and the dial survive a save")
	GameState.set_new_career_dial("board_patience", "fair")
	GameState.delete_saved_career()


## The hub's warning fires the moment confidence is under ClubLife.POOR_LINE
## (40) on every board type, and not at or above it. The board's words keep
## each dial's own season line, and the copy carries the real lines (director
## 2026-10-18, ch. 30 row 34: "Warn at 40, labels keep their line").
func _test_board_warning_line() -> void:
	var line := ClubLife.POOR_LINE
	_check(line == 40, "The warning line is 40")
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	for step in ["patient", "fair", "ruthless"]:
		_board_dial(step)
		var rules := GameState.difficulty_rules()
		# The board's words keep the dial's own season line: at 35 Patient and Fair are
		# "Under pressure", Ruthless (line 40) is "In trouble"; all three warn.
		GameState.board["confidence"] = 35
		GameState.board["warned"] = false
		var want := "In trouble" if step == "ruthless" else "Under pressure"
		_check(GameState.board_state() == want and GameState.board_warning() != "",
				"%s at 35: the board reads '%s' and the hub warns (%s)" % [step, want, GameState.board_state()])
		# Walk confidence down one point at a time: the first warning is the first week under 40.
		var first_warned := -1
		var above_clean := true
		for c in range(60, 20, -1):
			GameState.board["confidence"] = c
			GameState.board["warned"] = false
			if GameState.board_warning() != "":
				if first_warned < 0:
					first_warned = c
			elif c < line:
				above_clean = false
			if c >= line and GameState.board_warning() != "":
				above_clean = false
		_check(first_warned == line - 1 and above_clean,
				"%s: the warning first fires at %d and never at %d or above (first %d)" % [step, line - 1, line, first_warned])
		GameState.board["goal"] = {"key": "top4", "text": "Finish in the top four", "pos": 4}
		GameState.board["confidence"] = 38
		GameState.board["poor_seasons"] = 0
		var text := GameState.board_warning()
		_check(text.begins_with("Board confidence is poor (38%). ") and text.contains("%d%%" % int(rules["poor_season_below"])),
				"%s: the copy carries the confidence and the season line (%s)" % [step, text])
		GameState.board["warned"] = true
		_check(GameState.board_warning().ends_with("and you are sacked."),
				"%s: on a final warning the copy says the next poor season is the sack" % step)
	# Patient: the first poor season is forgiven, so the copy does not promise a warning yet.
	_board_dial("patient")
	GameState.board["confidence"] = 38
	GameState.board["poor_seasons"] = 0
	var forgiving := GameState.board_warning()
	GameState.board["poor_seasons"] = 1
	_check(not forgiving.contains("final warning") and GameState.board_warning().contains("final warning"),
			"Patient: the first poor season is marked against you, the second brings the warning")
	GameState.set_new_career_dial("board_patience", "fair")
	GameState.delete_saved_career()


## This career's board on dial `step`, as a new career on it starts: no
## warning, no poor seasons counted, not sacked.
func _board_dial(step: String) -> void:
	GameState.set_new_career_dial("board_patience", step)
	GameState.board_patience = step
	for k in ["warned", "poor_seasons", "sacked"]:
		GameState.board.erase(k)


## Team form: bounded, saturating, quick to turn, neutral by default, and
## narrow in the engine (composure only).
func _test_team_form() -> void:
	var f := func(r: String) -> float:
		var arr := []
		for c in r:
			arr.append(c)
		return ClubLife.team_form(arr)
	_check(is_zero_approx(f.call("")), "No games: neutral form")
	_check(is_zero_approx(f.call("WLWLW") - 0.30 + 0.25 - 0.20 + 0.15 - 0.10) and absf(f.call("WLWLW")) < 0.25,
			"Alternating results stay near neutral (%.2f)" % f.call("WLWLW"))
	_check(f.call("LLLWW") > 0.0 and f.call("LLLWW") < 0.25, "Two wins after a poor run: a small lift (%.2f)" % f.call("LLLWW"))
	_check(is_equal_approx(f.call("WWWWW"), 1.0) and is_equal_approx(f.call("WWWWWWWWWW"), 1.0),
			"Five straight wins hits the cap; more wins add nothing")
	_check(f.call("WWWW") > f.call("WW") and f.call("WWWWW") - f.call("WWWW") < f.call("WW") - f.call("W"),
			"Each extra win in a streak adds less")
	_check(is_equal_approx(f.call("WWWWWL"), 0.40) and is_equal_approx(f.call("WWWWWLL"), -0.10),
			"A streak turns quickly: one loss to +0.40, two to -0.10")
	_check(is_equal_approx(f.call("LLLLLLLL"), -1.0) and is_equal_approx(f.call("LLLLLW"), -0.40),
			"Losing runs are capped the same way and turn as fast")
	_check(ClubLife.team_form_label(f.call("WLDW")) == "Good" and ClubLife.team_form_label(f.call("LWDL")) == "Poor"
			and ClubLife.team_form_label(f.call("WWLWW")) == "Hot",
			"Forms landing exactly on a threshold get that label (WLDW %.17f)" % f.call("WLDW"))
	_check(ClubLife.team_form_label(1.0) == "Hot" and ClubLife.team_form_label(0.0) == "Steady"
			and ClubLife.team_form_label(-1.0) == "Cold", "Form reads Hot / Steady / Cold")

	# The engine: neutral form is the old engine exactly.
	var a := Squad.new("RIC", GameDB.club_list("RIC"), true, "RIC")
	var b := Squad.new("SYD", GameDB.club_list("SYD"), false, "SYD")
	var plain := MatchSim.new(a, b, 99).run()
	var a0 := Squad.new("RIC", GameDB.club_list("RIC"), true, "RIC")
	var b0 := Squad.new("SYD", GameDB.club_list("SYD"), false, "SYD")
	a0.form = 0.0
	b0.form = 0.0
	var zero := MatchSim.new(a0, b0, 99).run()
	_check(zero["events"] == plain["events"] and zero["score"] == plain["score"],
			"Neutral form changes nothing in a match")
	_check(not (plain["impact"][0] as Dictionary).has("form"), "Neutral form is credited nothing")
	# Hot form: a few fewer clangers, credited to team form, nothing else.
	var hot_cl := 0.0
	var cold_cl := 0.0
	var credit := 0.0
	for i in range(40):
		for sign in [1.0, -1.0]:
			var h := Squad.new("RIC", GameDB.club_list("RIC"), false, "RIC")
			var o := Squad.new("RIC", GameDB.club_list("RIC"), false, "RIC")
			h.form = sign
			var r := MatchSim.new(h, o, 300 + i).run()
			var cl := float(r["team"][0].get("clangers", 0))
			if sign > 0.0:
				hot_cl += cl
				credit += float((r["impact"][0] as Dictionary).get("form", 0.0))
			else:
				cold_cl += cl
	_check(hot_cl < cold_cl, "A side in form makes fewer clangers than one out of form (%d v %d)" % [int(hot_cl), int(cold_cl)])
	_check(credit / 40.0 > 0.5 and credit / 40.0 < 5.0,
			"Full form is worth a few points a game, not a landslide (%.2f)" % (credit / 40.0))

	# The season: form comes from the club's own results and survives a save.
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	_check(is_zero_approx(GameState.season.club_form("GEE")), "Every club starts the season steady")
	# Six results of GEE's own, built by hand: form reads the club's results,
	# not how the matches were played.
	var sea = GameState.season
	var made := [[90, 60], [50, 80], [70, 70], [100, 40], [66, 99], [88, 77]]
	for i in range(made.size()):
		var g := {"home": "GEE", "away": "SYD", "score": made[i], "round": i + 1}
		sea.record_regular(g)
		sea.results.append([g])
		sea.round_index += 1
	sea.recalc_ladder()
	var res: Array = GameState.season.club_results("GEE")
	_check(res == ["W", "L", "D", "W", "L", "W"], "GEE's own results, in order (%s)" % str(res))
	_check(res.size() == 6, "Six rounds give six results (%d)" % res.size())
	var info := GameState.club_form_info("GEE")
	# By hand (ClubLife.FORM_WEIGHTS 0.30, 0.25, 0.20, 0.15, 0.10, newest first):
	# W +0.30, L -0.25, W +0.20, D 0, L -0.10 = 0.15; the last five are L D W L W.
	_check(is_equal_approx(float(info["value"]), 0.15)
			and str(info["last"]) == "LDWLW", "The hub shows the last five and the form they give (%.2f, %s)" % [float(info["value"]), str(info["last"])])
	_check(GameState.form_line(info).begins_with("Form: " + str(info["label"])), "Form line reads Form: <label>")
	var before := GameState.season.club_form("GEE")
	GameState.save_career()
	GameState.load_career()
	_check(is_equal_approx(GameState.season.club_form("GEE"), before), "Form survives a save (it is derived from results)")


## How we play, read from a made-up league at 3, 6, 12 and 22 games: a
## point or two is never a trait, an early read needs a big gap, a real
## trait firms up, and a points source is not said next to its total.
func _test_how_we_play_reads() -> void:
	GameState.reset()
	var base := {"for": 85.0, "against": 85.0, "clearances": 37.0, "inside50": 50.0,
		"pressure_acts": 60.0, "marks": 90.0, "clangers": 50.0, "hitouts": 36.0,
		"from_turnover": 40.0, "from_stoppage": 30.0, "conceded_turnover": 40.0, "conceded_stoppage": 30.0}
	var read := func(delta: Dictionary, games: int) -> Array:
		GameState.season_team = {}
		for i in range(17):
			var row := {"games": games}
			for k in base:
				row[k] = float(base[k]) * games
			GameState.season_team["C%d" % i] = row
		var mine := {"games": games}
		for k in base:
			mine[k] = (float(base[k]) + float(delta.get(k, 0.0))) * games
		GameState.season_team["ME"] = mine
		return GameState._style_found("ME")
	var keys := func(found: Array) -> Array:
		return found.map(func(f): return str(f["k"]))
	var small_ok := true
	var floor_ok := true
	var said_ok := true
	for g in [3, 6, 12, 22]:
		if not (read.call({"for": 1.0, "against": -2.0, "clearances": 1.0, "hitouts": 3.0}, g) as Array).is_empty():
			small_ok = false
		for f in read.call({"for": 30.0, "against": 12.0, "marks": 7.0, "clangers": -5.0, "hitouts": 12.0}, g):
			if float(f["rel"]) < 1.0:
				floor_ok = false
		var style: Dictionary = GameState.how_we_play("ME")
		if (style["win"] as Array).size() > 2 or (style["beaten"] as Array).size() > 2:
			said_ok = false
	_check(small_ok, "A point or two a game is never how you play, early or late")
	_check(floor_ok, "Every trait said clears its own smallest worthwhile gap")
	_check(said_ok, "At most two lines each way, however many traits there are")
	var firm := {"for": 15.0}
	var early: Array = keys.call(read.call(firm, 3)) + keys.call(read.call(firm, 6))
	var late: Array = keys.call(read.call(firm, 12)) + keys.call(read.call(firm, 22))
	_check(not early.has("for") and late.count("for") == 2,
			"A real two-goal edge waits for the season to confirm it (%s / %s)" % [early, late])
	var loud: Array = read.call({"for": 30.0}, 3)
	_check(keys.call(loud) == ["for"] and int(loud[0]["n"]) >= 25,
			"A big early gap is said at once, with the real margin (%s)" % str(loud))
	var dup: Array = keys.call(read.call({"for": 15.0, "from_stoppage": 12.0, "conceded_stoppage": 10.0}, 22))
	_check(dup.has("for") and not dup.has("from_stoppage") and dup.has("conceded_stoppage"),
			"Where points come from is not repeated next to the total (%s)" % str(dup))
	# Turnover points differ by a point or two between clubs, never a goal:
	# they are not a line at all (territory, clangers and pressure say it).
	var turnover: Array = keys.call(read.call({"from_turnover": 20.0, "conceded_turnover": 20.0}, 22))
	_check(not GameState.STYLE_LINES.has("from_turnover") and not GameState.STYLE_LINES.has("conceded_turnover")
			and turnover.is_empty(), "Points from turnovers are not a how-we-play line (%s)" % str(turnover))
	GameState.reset()


## The How we play read opens the moment your third game is done, played
## live or simmed, and stays open through a save and load.
func _test_how_we_play_unlocks_on_the_third_game() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	var counts := []
	for i in range(3):
		# Only GEE's game is under test: the round's other matches are left out.
		_mine_only()
		if i == 1:
			GameState.advance()
		elif GameState.prepare_interactive_match():
			var sim: MatchSim = GameState.pending_sim
			var res := {}
			while sim.current_quarter <= 4:
				res = sim.run_quarter()
			res["home"] = GameState.pending_match["home"]
			res["away"] = GameState.pending_match["away"]
			res["label"] = GameState.pending_match["label"]
			GameState.finish_interactive_match(res)
		counts.append(int(GameState.how_we_play()["games"]))
	_check(counts == [1, 2, 3], "Every game of yours counts, live or simmed (%s)" % str(counts))
	_check(GameState.save_career() and GameState.load_career()
			and int(GameState.how_we_play()["games"]) == 3,
			"Three games still read as three after a reload")
	GameState.reset()


## Coaching hub: the standing game plan reaches every match of yours, form
## reads your players' last three games against their season, and how we
## play is read from the season's team numbers.
func _test_coaching_hub() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	_check(GameState.club_plan == "balanced", "A career starts on a balanced plan")
	GameState.set_club_plan("nonsense")
	_check(GameState.club_plan == "balanced", "Only a real plan can be chosen")
	GameState.set_club_plan("defensive")
	_check(GameState.season.plans.get("GEE", "") == "defensive" and GameState.season.plans.size() == 1,
			"Your plan is yours alone: other clubs keep theirs")
	# A simmed match of yours runs on it from the first bounce.
	var sim_plan := ""
	var fx: Array = GameState.season.fixture[GameState.season.round_index]
	for m in fx:
		if m["home"] == "GEE" or m["away"] == "GEE":
			var res := GameState.season.simulate(str(m["home"]), str(m["away"]), 77)
			var side := 0 if m["home"] == "GEE" else 1
			var hist: Array = res.get("tactics_history", [])
			if not hist.is_empty():
				sim_plan = str(((hist[0]["plans"] as Array)[side] as Dictionary).get("gameplan", ""))
	_check(sim_plan == "defensive", "A simmed match of yours starts on your plan (%s)" % sim_plan)
	# Three rounds: no style read yet before three games, then one appears.
	_check(int(GameState.how_we_play()["games"]) == 0 and (GameState.how_we_play()["win"] as Array).is_empty(),
			"Nothing is said about how you play before a game")
	# Full rounds (the read compares you with the league), as few as reach the third game.
	var rounds := 0
	while int(GameState.how_we_play()["games"]) < 3 and rounds < 6:
		GameState.advance()
		rounds += 1
	var style := GameState.how_we_play()
	_check(int(style["games"]) >= 3 and (style["win"] as Array).size() <= 2 and (style["beaten"] as Array).size() <= 2,
			"After a few games, at most two lines each on how you win and get beaten (%s)" % str(style))
	var mine: Dictionary = GameState.season_team["GEE"]
	_check(mine.has("from_turnover") and mine.has("conceded_stoppage")
			and float(mine["from_turnover"]) + float(mine["from_stoppage"]) <= float(mine["for"]) + 0.01,
			"Where our points come from, both ways, is kept for the season")
	var odd_lines := []
	for line in (style["win"] as Array) + (style["beaten"] as Array):
		if not str(line).contains("a game"):
			odd_lines.append(str(line))
	_check(odd_lines.is_empty(), "Every style line is football words and a number (%s)" % str(odd_lines))
	# Form: last three against his season, only with five games behind him.
	var some: String = GameState.form_log.keys()[0] if not GameState.form_log.is_empty() else ""
	_check(some != "" and (GameState.form_log[some]["last"] as Array).size() <= 3,
			"Each player's form keeps only his last three games")
	GameState.form_log = {"X1": {"last": [120, 110, 130], "sum": 600, "n": 8},
			"X2": {"last": [20, 30, 25], "sum": 600, "n": 8},
			"X3": {"last": [120, 110, 130], "sum": 360, "n": 3}}
	var keep := GameState.my_list
	GameState.my_list = [{"id": "X1"}, {"id": "X2"}, {"id": "X3"}]
	var form := GameState.player_form()
	GameState.my_list = keep
	_check((form["hot"] as Array).size() == 1 and str(form["hot"][0]["id"]) == "X1"
			and int(form["hot"][0]["recent"]) == 120 and int(form["hot"][0]["season"]) == 75,
			"In form: well above his own season (%s)" % str(form))
	_check((form["cold"] as Array).size() == 1 and str(form["cold"][0]["id"]) == "X2",
			"Out of form: well below it; too few games says nothing")
	_check(GameState.save_career() and GameState.load_career() and GameState.club_plan == "defensive"
			and GameState.form_log.has("X1") and not GameState.season_team.is_empty(),
			"The plan, form and season numbers survive a save")
	_check(GameState.season.plans.get("GEE", "") == "defensive", "A loaded career plays on its plan")
	# The own plan is gone (director 2026-11-15: "remove custom gameplans from
	# the game ... for now"): no picker offers it, and a save that played one,
	# yours or a rival's, loads on Balanced with nothing of it left.
	var pickers := {"How we play": GameState.CLUB_PLANS, "the rival read": RivalRead.ORDER,
			"a break": load("res://scripts/ui/MatchScene.gd").GAMEPLANS.map(func(g): return g[0]),
			"Sim orders": (SkipOrders.questions()[0]["options"] as Array).map(func(o): return o["key"])}
	var offers := []
	for where in pickers:
		if (pickers[where] as Array).has("custom") or (pickers[where] as Array).size() != 5:
			offers.append("%s: %s" % [where, str(pickers[where])])
	_check(offers.is_empty() and not CoachReport.PLAN_NAMES.has("custom") and not CoachReport.PLAN_PARTS.has("custom"),
			"No plan picker offers an own plan: the five plans only (%s)" % str(offers))
	GameState.set_club_plan("custom")
	_check(GameState.club_plan == "defensive", "An own plan cannot be chosen")
	var old := GameState._save_state()
	old["club_plan"] = "custom"
	old["custom_plan"] = {"name": "The Squeeze", "s": "clean", "c": "slow"}
	var rp: Dictionary = (old.get("rival_plans", {}) as Dictionary).duplicate(true)
	var rival := "COL"
	rp["custom"] = {rival: {"name": "", "s": "sharp", "c": "slow"}}
	if rp.get("usual") is Dictionary:
		(rp["usual"] as Dictionary)[rival] = "custom"
	old["rival_plans"] = rp
	_check(GameState._restore_career(old) and GameState.club_plan == "balanced"
			and str(GameState.season.plans.get("GEE", "balanced")) == "balanced",
			"A save on your own plan loads on Balanced (%s)" % GameState.club_plan)
	_check(not GameState.rival_plans.has("custom") and str(CoachEffects.usual.get(rival, "")) != "custom",
			"A rival's own plan in a save is dropped: the coach settles on one of the five (%s)"
			% str(CoachEffects.usual.get(rival, "")))
	var sq := GameState.my_coached_squad()
	_check(MatchSim.plan_key("custom") == "balanced" and not MatchSim.PLANS.has("custom")
			and not ("custom_plan" in sq),
			"A plan named own plays Balanced; a squad holds no own plan")
	GameState.set_club_plan("balanced")
	GameState.delete_saved_career()


## ARD-M6-003: the board is read in words, moves slowly against what the
## season's goal asks, and says why it moved.
func _test_board_confidence() -> void:
	var top4 := ClubLife.board_goal(2, 1)
	var battler := ClubLife.board_goal(17)
	var w_top := int(ClubLife.after_match(60, 12, ClubLife.goal_steps(top4))["delta"])
	var l_top := int(ClubLife.after_match(60, -12, ClubLife.goal_steps(top4))["delta"])
	var w_bat := int(ClubLife.after_match(60, 12, ClubLife.goal_steps(battler))["delta"])
	var l_bat := int(ClubLife.after_match(60, -12, ClubLife.goal_steps(battler))["delta"])
	_check(w_top < w_bat and l_top < l_bat and absi(l_top) > w_top and absi(l_bat) < w_bat,
			"A loss costs a top-four side more and a win earns it less than a side asked to win seven (%d/%d v %d/%d)" % [w_top, l_top, w_bat, l_bat])
	_check(absi(l_top) <= 3 and w_bat <= 3, "One ordinary result never moves the board more than three")
	var run := int(ClubLife.after_match(60, -12, ClubLife.goal_steps(top4), 4)["delta"])
	_check(run < l_top, "A long losing run starts to tell")
	_check(int(ClubLife.after_match(60, 0, ClubLife.goal_steps(top4))["delta"]) == 0, "A draw leaves the board where it was")
	var states := []
	for c in [90, 70, 50, 35, 10]:
		states.append(ClubLife.board_state(c))
	_check(states == ["Very secure", "Secure", "Stable", "Under pressure", "In trouble"],
			"The board reads in words (%s)" % str(states))
	_check(ClubLife.board_state(ClubLife.START_CONFIDENCE) == "Very secure", "A new coach starts very secure")
	_check(ClubLife.match_reason(top4, "Carlton", -5, 1) == "The loss to Carlton puts a top-four finish under threat."
			and ClubLife.match_reason(battler, "Carlton", 20, 0) == "The win over Carlton keeps seven wins in reach."
			and ClubLife.match_reason(top4, "Carlton", -5, 4).begins_with("Four losses in a row"),
			"The board says why it moved, in football words")
	# In a career: after a round the reason is there and the words show.
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	GameState._settle_week_event()
	GameState.week_event = {}
	_advance_mine()
	_check(GameState.board_why() != "" and GameState.board_state() != "", "After a match the board has a mood and a reason")
	GameState.delete_saved_career()


# ---------------------------------------------------------------------------
# Backing a young player: a promised run (Backing.gd)
# ---------------------------------------------------------------------------
## A list player made ready to be backed: a career on record in full with
## `games` senior games, fit, settled, and no run on.
func _kid(p: Dictionary, games: int) -> Dictionary:
	p["career"] = {"games": games, "goals": 0, "stints": [],
			"through": GameState.season_year - 1, "unknown": []}
	for key in ["backed", "expects_game", "injury_weeks", "injury_kind", "suspension_weeks", "rested"]:
		p.erase(key)
	p["morale"] = 70
	return p


## The lowest-rated player on your list who is not a ruck: one auto-pick would
## not name on his own.
func _spare_kid(skip := []) -> Dictionary:
	var best := {}
	for p in GameState.my_list:
		if str(p["role"]) == "RUCK" or skip.has(str(p["id"])):
			continue
		if best.is_empty() or int(Ovr.of(p)) < int(Ovr.of(best)):
			best = p
	return best


func _in_side(side: Dictionary, p: Dictionary) -> bool:
	for k in side:
		if (side[k] as Array).has(str(p["id"])):
			return true
	return false


## Plays the coming round with only `code`'s match in it: the other matches
## are not under test where a check reads only your own club's week, and they
## are most of a round's time.
func _advance_mine(code := "GEE") -> void:
	_mine_only(code)
	GameState.advance()


func _mine_only(code := "GEE") -> void:
	var s = GameState.season
	if s == null or s.round_index >= s.fixture.size():
		return
	var rm: Array = s.fixture[s.round_index]
	for m in rm.duplicate():
		if str(m["home"]) != code and str(m["away"]) != code:
			rm.erase(m)


func _fresh_season() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	GameState._settle_week_event()
	GameState.week_event = {}


## The rules: who can be backed, how a run moves and ends, what it says.
func _test_backing_rules() -> void:
	_fresh_season()
	var kid := _kid(GameState.my_list[30], 3)
	_check(Backing.can_back(kid, 3), "A player with few senior games can be backed")
	_check(not Backing.can_back(kid, Backing.FEW_GAMES) and not Backing.can_back(kid, 80),
			"A player with ten senior games is established, not a kid to back")
	var unknown := _kid(GameState.my_list[29], 3)
	unknown["career"]["unknown"] = [[2020, 2022]]
	_check(not Backing.can_back(unknown, 3), "A career not on record in full cannot be counted")
	var hurt := _kid(GameState.my_list[28], 3)
	hurt["injury_weeks"] = 2
	_check(not Backing.can_back(hurt, 3), "An injured player cannot be backed")
	var run := Backing.start(kid, 2027, 7, 0)
	_check(Backing.is_active(kid) and int(run["games"]) == Backing.RUN_GAMES and int(run["played"]) == 0
			and bool(run["debut"]) and int(run["round"]) == 7, "A run starts active, and on his debut")
	_check(not Backing.can_back(kid, 3), "No second run while one is on")
	_check(Backing.note(kid) == "You promised %s a run: game one of three." % GameDB.player_display_name(kid),
			"The reminder reads plainly (%s)" % Backing.note(kid))
	_check(Backing.after_match(kid, true, true) == "active" and int(run["played"]) == 1
			and Backing.note(kid).ends_with("game two of three."),
			"A game played counts, and the reminder moves on")
	kid["injury_weeks"] = 1
	_check(Backing.after_match(kid, false, false) == "active" and int(run["played"]) == 1
			and Backing.note(kid).ends_with("game two of three, when available."),
			"Unable to play, the run waits and says so")
	kid.erase("injury_weeks")
	_check(Backing.after_match(kid, true, true) == "active" and Backing.after_match(kid, true, true) == "done"
			and not Backing.is_active(kid) and Backing.note(kid) == "", "Three games complete the run")
	var kid2 := _kid(GameState.my_list[27], 5)
	Backing.start(kid2, 2027, 3, 5)
	_check(not bool(Backing.ledger(kid2)[0]["debut"]), "A player with games behind him is not on debut")
	_check(Backing.after_match(kid2, false, true) == "broken" and not Backing.is_active(kid2)
			and Backing.after_match(kid2, false, true) == "",
			"Left out while fit breaks the promise, once, and the run is over")
	var kid3 := _kid(GameState.my_list[26], 5)
	Backing.start(kid3, 2027, 20, 5)
	Backing.lapse(kid3)
	_check(str(Backing.ledger(kid3)[0]["state"]) == "lapsed" and not Backing.is_active(kid3),
			"A run unfinished at the end of the season lapses")
	Backing.start(kid2, 2028, 2, 5)
	_check(Backing.ledger(kid2).size() == 2 and str(Backing.ledger(kid2)[0]["state"]) == "broken"
			and Backing.is_active(kid2), "The ledger keeps what you did, and a new run can follow")
	# What became of each run is remembered, and a named side that leaves him out says so.
	_check(Backing.note(kid2, false).ends_with("game one of three. Not named: leave him out and the promise breaks.")
			and Backing.note(kid2, true).ends_with("game one of three."),
			"Not named while fit: the reminder says the promise breaks (%s)" % Backing.note(kid2, false))
	_check(Backing.memory_bits(kid2) == ["Promised a run in 2027, left out before he played a game of it."],
			"A broken run is remembered; the one on now is not (%s)" % str(Backing.memory_bits(kid2)))
	_check(Backing.memory_bits(kid3) == ["Promised a run in 2027; the season ended with three games to go."],
			"A lapsed run is remembered (%s)" % str(Backing.memory_bits(kid3)))
	var kid4 := _kid(GameState.my_list[25], 5)
	Backing.start(kid4, 2028, 4, 5)
	Backing.after_match(kid4, true, true)
	Backing.after_match(kid4, true, true, {"year": 2028, "label": "Round 5"})
	Backing.after_match(kid4, false, true, {"year": 2028, "label": "Round 6"})
	_check(Backing.memory_bits(kid4) == ["Promised a run in 2028, left out after two games."]
			and not Backing.ended_in(kid4, 2028, "Round 6", "broken").is_empty(),
			"Left out after two games is said as it happened (%s)" % str(Backing.memory_bits(kid4)))
	var lines := Firsts.match_lines({"roster": [[]], "label": "Round 6"}, 0, 2028,
			func(_id): return {}, [kid4])
	_check(lines == ["%s was left out. The run you promised him is over." % GameDB.player_display_name(kid4)],
			"Full time says a promise broken that day (%s)" % str(lines))
	_check(Firsts.match_lines({"roster": [[]], "label": "Round 7"}, 0, 2028, func(_id): return {}, [kid4]).is_empty(),
			"...and only that day")
	var moved: Dictionary = kid4.duplicate(true)
	moved["club"] = "NOT_" + str(kid4.get("club", ""))
	_check(Backing.memory_bits(moved).is_empty() and not Backing.memory_bits(kid4).is_empty(),
			"A run promised at one club is not remembered on his line at another (%s)" % str(Backing.memory_bits(moved)))
	var kid5 := _kid(GameState.my_list[24], 5)
	Backing.start(kid5, 2028, 4, 5)
	for i in range(Backing.RUN_GAMES):
		Backing.after_match(kid5, true, true)
	# The sit-down when a run ends: what he did with it, on his job's numbers
	# (director: a key back is not rated on goals), and how he took it.
	var back := {"id": "kb", "name": "Sam Tall", "role": "DEF", "height_cm": 196}
	var small := {"id": "sd", "name": "Sam Quick", "role": "DEF", "height_cm": 180}
	var ruck := {"id": "rk", "name": "Sam Big", "role": "RUCK", "height_cm": 203}
	_check(Backing.kpi_kind(back) == "key_back" and Backing.kpi_kind(small) == "def"
			and Backing.kpi_kind(ruck) == "ruck", "Each player is judged on his job")
	var kb_run := {"state": "done", "games": 3, "played": 3, "tot": {"goals": 0, "spoils": 18, "marks": 9}}
	var kb: Dictionary = Backing.talk(back, kb_run)
	_check(kb["lines"] == ["Three games: 6 spoils and 3 marks a game.",
			"He feels he showed you something, and he wants more of it."],
			"A key back is rated on spoils and marks, not goals (%s)" % str(kb["lines"]))
	_check(Backing.kpi_line("key_fwd", 3, {"goals": 4, "marks": 18}) == "Three games: four goals, 6 marks a game."
			and Backing.kpi_line("ruck", 2, {"hitouts": 50, "clearances": 4}) == "Two games: 25 hit-outs and 2 clearances a game.",
			"Goals read as a count, everything else a game")
	_check(Backing.kpi_verdict("def", 3, {"disposals": 21, "rebounds": 2}) == "quiet"
			and Backing.kpi_verdict("def", 3, {"disposals": 40, "rebounds": 6}) == ""
			and Backing.kpi_verdict("mid", 3, {"disposals": 66, "clearances": 3}) == "good",
			"Quiet only when both numbers are low; good when either is high")
	_check(Backing.talk(small, {"state": "broken", "games": 3, "played": 1, "tot": {"disposals": 9, "rebounds": 1}})["lines"]
			== ["One game: 9 disposals and 1 rebound 50 a game.",
			"You told him three games and he got one. He wants to know where he stands."],
			"A broken promise is said plainly")
	_check(Backing.talk(back, {"state": "lapsed", "played": 1}).is_empty()
			and Backing.talk(back, {"state": "active"}).is_empty(), "No sit-down for a run still on or lapsed")
	var kid6 := _kid(GameState.my_list[23], 5)
	Backing.start(kid6, 2028, 4, 5)
	Backing.after_match(kid6, true, true, {}, {"goals": 2, "disposals": 11, "spoils": 1})
	Backing.after_match(kid6, false, false)
	Backing.after_match(kid6, true, true, {}, {"goals": 0, "disposals": 15})
	var tot6: Dictionary = Backing.ledger(kid6)[0]["tot"]
	_check(int(tot6["goals"]) == 2 and int(tot6["disposals"]) == 26 and int(tot6["spoils"]) == 1,
			"The run keeps what he did in the games he played")
	_check(Backing.memory_bits(kid5) == ["Given a three-game run in 2028."],
			"A run kept is remembered (%s)" % str(Backing.memory_bits(kid5)))
	# Auto-pick treats a run as a promise, ruck included.
	var list := []
	for p in GameDB.club_list("COL"):
		list.append((p as Dictionary).duplicate(true))
	var rucks := []
	for p in list:
		if Ratings.plays_role(p, "RUCK"):
			rucks.append(p)
	rucks = Ratings.by_ruck(rucks)
	if rucks.size() >= 2:
		var backup: Dictionary = rucks[1]
		var before := Ratings.select_22(list)
		_check(str((before["ground"] as Array)[0]["id"]) == str((rucks[0] as Dictionary)["id"]),
				"With no promise the better ruck takes the ruck spot")
		Backing.start(backup, 2027, 1, 0)
		var after := Ratings.select_22(list)
		_check(str((after["ground"] as Array)[0]["id"]) == str(backup["id"]),
				"A ruck on a run takes the ruck spot, as every other position's promise does")
	else:
		print("SKIP: COL has no second ruck to back")


## Through a season: the card, the tap, auto-pick, three games, a broken
## promise, an injury that waits, and what the screen is told.
func _test_backing_flow() -> void:
	_fresh_season()
	# The card: back him for three games.
	var kid := _kid(GameState.my_list[31], 0)
	GameState.week_event = GameState.story_card("training_kid_pushing", kid)
	GameState.resolve_week_event(0)
	_check(Backing.is_active(kid) and ClubLife.morale(kid) == 70 + Backing.THRILL
			and int(kid.get("expects_game", 0)) == Backing.STING and bool(Backing.current(kid)["debut"]),
			"Backing a kid on the card starts a run on his debut: thrilled, and he expects to be picked")
	_check(str(GameState.week_event.get("outcome", "")).contains("run of three games")
			and str(GameState.week_event.get("outcome", "")).contains("in the side this week"),
			"The card says it is a run, and that auto-pick has him")
	# The tap: a player auto-pick would not name.
	var low := _kid(_spare_kid([str(kid["id"])]), 2)
	_check(not _in_side(GameState.current_side(), low), "Auto-pick leaves the lowest-rated player out")
	_check(GameState.can_back(low), "A player with two senior games can be backed from Selection")
	var said := GameState.back_player(str(low["id"]))
	_check(said.begins_with("%s has your word for three games. He's in the side this week, in place of " % GameDB.player_display_name(low)),
			"The tap says what changed, and who makes way (%s)" % said)
	_check(_in_side(GameState.current_side(), low), "Auto-pick names a player on a run, ahead of better players")
	_check(not GameState.can_back(low) and GameState.back_player(str(low["id"])) == "",
			"A player on a run cannot be backed again")
	var vet := _kid(GameState.my_list[3], 120)
	_check(not GameState.can_back(vet) and GameState.back_player(str(vet["id"])) == "" and not Backing.is_active(vet),
			"A player with a long record is not backed from Selection")
	var notes := GameState.backing_notes()
	var texts := []
	for n in notes:
		texts.append(str(n["text"]))
	_check(notes.size() == 2 and texts.has(Backing.note(kid)) and texts.has(Backing.note(low)),
			"Selection is told each run in a line (%s)" % str(texts))
	# A promised player you set OUT is not named: the reminder says the promise breaks.
	var mine_sel := GameState.my_selection()
	GameState.set_selection({"OUT": [str(low["id"])]})
	var out_text := ""
	for n in GameState.backing_notes():
		if str(n["player_id"]) == str(low["id"]):
			out_text = str(n["text"])
	GameState.set_selection(mine_sel)
	_check(out_text.ends_with("the promise breaks."), "Set OUT while fit: the reminder says the promise breaks (%s)" % out_text)
	# Three games: both play every week (healed between rounds so the run is
	# not at the mercy of a random injury) and the runs are done.
	for i in range(Backing.RUN_GAMES):
		_advance_mine()
		for q in [kid, low]:
			for key in ["injury_weeks", "injury_kind", "suspension_weeks"]:
				q.erase(key)
	var kl: Dictionary = Backing.ledger(kid)[0]
	var ll: Dictionary = Backing.ledger(low)[0]
	_check(str(kl["state"]) == "done" and int(kl["played"]) == 3 and str(ll["state"]) == "done" and int(ll["played"]) == 3,
			"Three games complete each run (%s %d, %s %d)" % [kl["state"], kl["played"], ll["state"], ll["played"]])
	_check(not kid.has("expects_game") and not low.has("expects_game") and GameState.backing_notes().is_empty(),
			"A finished run leaves no expectation and no line")

	# Left out while fit: the promise breaks and it stings, once.
	_fresh_season()
	var k2 := _kid(_spare_kid(), 4)
	var control := _kid(_spare_kid([str(k2["id"])]), 4)
	GameState.back_player(str(k2["id"]))
	var side := GameState.current_side()
	for key in side:
		(side[key] as Array).erase(str(k2["id"]))
		(side[key] as Array).erase(str(control["id"]))
	side["OUT"] = [str(k2["id"]), str(control["id"])]
	GameState.set_selection(side)
	var m0 := ClubLife.morale(k2)
	var c0 := ClubLife.morale(control)
	_advance_mine()
	var m1 := ClubLife.morale(k2)
	var c1 := ClubLife.morale(control)
	_check(str(Backing.ledger(k2)[0]["state"]) == "broken" and not Backing.is_active(k2) and not k2.has("expects_game"),
			"Left out while fit, the run is broken")
	_check((m0 - m1) - (c0 - c1) >= 5,
			"Breaking the promise costs more than being left out (%d v %d)" % [m0 - m1, c0 - c1])
	_advance_mine()
	var m2 := ClubLife.morale(k2)
	var c2 := ClubLife.morale(control)
	_check((m1 - m2) - (c1 - c2) <= 2, "It stings once: a second week costs no more than for anyone else left out")
	GameState.set_selection({})

	# Hurt: the run waits, even when the injury ends with this very round.
	_fresh_season()
	var k3 := _kid(_spare_kid(), 1)
	GameState.back_player(str(k3["id"]))
	k3["injury_weeks"] = 1
	var run3: Dictionary = Backing.ledger(k3)[0]
	var mm0 := ClubLife.morale(k3)
	_advance_mine()
	# The ordinary drift for a player not on the field is allowed; the sting is not.
	_check(str(run3["state"]) == "active" and int(run3["played"]) == 0 and ClubLife.morale(k3) >= mm0 - 5,
			"An injury that ends with the round does not break the run (%d -> %d)" % [mm0, ClubLife.morale(k3)])
	_check(Backing.note(k3) != "" and not Backing.note(k3).contains("when available"),
			"Fit again, the reminder is back to the plain line")
	_advance_mine()
	_check(int(run3["played"]) == 1, "Named again when he is fit, he plays game one")
	GameState.delete_saved_career()


## The young-gun card is not for a player who is already on a run.
func _test_backing_card_guard() -> void:
	_fresh_season()
	var list := []
	for i in range(8):
		var p: Dictionary = (GameState.my_list[i] as Dictionary).duplicate(true)
		p["age"] = 28.0
		p.erase("injury_weeks")
		list.append(p)
	var young: Dictionary = (GameState.my_list[8] as Dictionary).duplicate(true)
	young["age"] = 19.0
	young["potential"] = int(Ovr.of(young)) + 9
	young.erase("injury_weeks")
	list.append(young)
	var kid_card := StoryDeck.by_id(StoryDeck.all(), "training_kid_pushing")
	var kctx := ClubStories.context(GameState)
	kctx["players"] = [ClubStories.player_fact(GameState, young, false, {}, 30, 0)]
	var drawn := 0 if StoryEngine.eligible_subject(kid_card, kctx, StoryEngine.new_state(), 10,
			RandomNumberGenerator.new()).is_empty() else 1
	Backing.start(young, 2027, 6, 0)
	kctx["players"] = [ClubStories.player_fact(GameState, young, false, {}, 30, 0)]
	var drawn_backed := 0 if StoryEngine.eligible_subject(kid_card, kctx, StoryEngine.new_state(), 10,
			RandomNumberGenerator.new()).is_empty() else 1
	_check(drawn > 0 and drawn_backed == 0,
			"The kid-pushing-for-games card is not drawn for a player on a run (%d v %d)" % [drawn, drawn_backed])


## A side you named that leaves a fit young player out: the kid's ask, with
## the lowest-rated other player of his line as the one who makes way.
func _named_side_without(kid: Dictionary) -> Dictionary:
	var side := GameState.current_side()
	for k in side:
		(side[k] as Array).erase(str(kid["id"]))
	GameState.set_selection(side)
	return side


func _named_ids(sel: Dictionary) -> Dictionary:
	var out := {}
	for k in sel:
		if k == "OUT" or k == "DUAL_RUCK" or k == "TRIAL":
			continue
		for id in sel[k]:
			out[str(id)] = true
	return out


## Director, 2026-11-10: "if u accept, the player is not automatically in the
## team even though he should be". With a side you named, backing him on the
## card puts him in it at once, for the whole run; the card names who makes
## way, before and after you answer.
func _test_backing_named_side() -> void:
	_fresh_season()
	var kid := _kid(_spare_kid(), 0)
	kid["age"] = 19.0
	_named_side_without(kid)
	_check(not _in_side(GameState.current_side(), kid), "Named side: the kid is out")
	var card := GameState.story_card("training_kid_pushing", kid)
	var detail := str(card["options"][0]["detail"])
	_check(detail.contains("goes straight into the side, in place of "),
			"Back him: the Gain/Cost line says who makes way (%s)" % detail)
	GameState.week_event = card
	var out := GameState.resolve_week_event(0)
	_check(_in_side(GameState.current_side(), kid), "Accepted: he is in this week's side (%s)" % out)
	var sel := GameState.my_selection()
	_check(_named_ids(sel).has(str(kid["id"])), "Accepted: he is named in your side, not left to a gap")
	var gone := ""
	for id in sel.get("OUT", []):
		gone = str(id)
	_check(gone != "" and not _named_ids(sel).has(gone), "The player who makes way is left out")
	var gone_name := GameDB.player_display_name(GameState.list_player(gone)) if gone != "" else "?"
	_check(out.contains("in place of %s" % gone_name) and detail.contains("in place of %s" % gone_name),
			"The card and its result name the same player (%s / %s)" % [detail, out])
	# The whole run: three rounds, and he plays every one.
	for i in range(Backing.RUN_GAMES):
		kid.erase("injury_weeks")
		kid.erase("suspension_weeks")
		_check(_in_side(GameState.current_side(), kid), "Round %d of the run: he is in the side" % (i + 1))
		GameState.week_events = []
		_advance_mine()
	var run: Dictionary = Backing.ledger(kid).back() if not Backing.ledger(kid).is_empty() else {}
	_check(str(run.get("state", "")) == "done" and int(run.get("played", 0)) == Backing.RUN_GAMES,
			"The run is played out in full (%s)" % str(run))


## Director, 2026-11-10: "often theyre already in the team". A card drawn after
## the match asking for his chance closes once you name him in the side.
func _test_backing_ask_closes_when_picked() -> void:
	_fresh_season()
	var kid := _kid(_spare_kid(), 0)
	kid["age"] = 19.0
	var side := _named_side_without(kid)
	GameState.week_events = [GameState.story_card("training_kid_pushing", kid)]
	var line := str(kid["role"])
	var arr: Array = side.get(line, [])
	arr[arr.size() - 1] = str(kid["id"])
	side[line] = arr
	GameState.set_selection(side)
	var c: Dictionary = GameState.week_events[0]
	_check(bool(c.get("resolved", false)) and not Backing.is_active(kid),
			"Picked by you: his ask is answered, and no run is promised (%s)" % str(c.get("outcome", "")))
	GameState.week_events = []


## Director, 2026-11-12: "the game is asking if i wanna give a run of games to
## a player already in the team". Every card that can promise a run offers it
## only to a player out of the side, or (a captain's slump, about a picked
## player) says what it means without offering him a run he already has.
func _test_run_offer_only_out_of_side() -> void:
	for t in StoryDeck.all():
		var where: Dictionary = (t.get("subject", {}) as Dictionary).get("where", {})
		for c in t.get("choices", []):
			var runs := false
			for e in (c as Dictionary).get("effects", []):
				runs = runs or str((e as Dictionary).get("op", "")) == "start_backing"
			if not runs:
				continue
			var cw: Dictionary = (c as Dictionary).get("when", {})
			var out_only := (where.has("selected") and not bool(where["selected"])) 					or (cw.has("selected") and not bool(cw["selected"]))
			var picked_only := where.has("selected") and bool(where["selected"])
			_check(out_only or (picked_only and not str(c.get("label", "")).to_lower().contains("run")),
					"%s/%s: a run is offered only to a player out of the side, or worded for a picked one" % [
						str(t["id"]), str(c.get("key", ""))])
	_fresh_season()
	var kid := _kid(_spare_kid(), 0)
	kid["age"] = 19.0
	_named_side_without(kid)
	var learn := GameState.story_card("intl_learning_the_game", kid)
	_check(_keys(learn).has("back"), "Out of the side: the international may be backed with a run")
	GameState.week_events = [learn]
	var side := GameState.my_selection()
	var line := str(kid["role"])
	var arr: Array = side.get(line, [])
	arr[arr.size() - 1] = str(kid["id"])
	side[line] = arr
	GameState.set_selection(side)
	var c: Dictionary = GameState.week_events[0]
	_check(not bool(c.get("resolved", false)) and not _keys(c).has("back") and _keys(c) == ["skills", "twos"]
			and int(c.get("default", -1)) == 0,
			"Named in the side after the card came: the run goes, the card's other choices stay (%s)" % str(_keys(c)))
	_check(not _keys(GameState.story_card("intl_learning_the_game", kid)).has("back"),
			"In the side: the international's card offers no run")
	_check(not _keys(GameState.story_card("media_papers_breakout", kid)).has("talk_up"),
			"In the side: the papers' tip offers no run in the side")
	GameState.week_events = []


func _keys(card: Dictionary) -> Array:
	var out := []
	for o in card.get("options", []):
		out.append(str((o as Dictionary).get("key", "")))
	return out


## A suspended kid backed while a side is named: named at once, the run waits
## out the suspension (he could not play), then he plays.
func _test_backing_suspended_named_side() -> void:
	_fresh_season()
	var kid := _kid(_spare_kid(), 0)
	kid["age"] = 19.0
	_named_side_without(kid)
	kid["suspension_weeks"] = 1
	GameState.week_event = GameState.story_card("training_kid_pushing", kid)
	GameState.resolve_week_event(0)
	_check(_named_ids(GameState.my_selection()).has(str(kid["id"])), "Suspended: he is still named for his run")
	_check(not _in_side(GameState.current_side(), kid), "Suspended: he does not take the field this week")
	GameState.week_events = []
	_advance_mine()
	_check(Backing.is_active(kid) and int(Backing.current(kid).get("played", -1)) == 0,
			"The run waits out the suspension, unbroken")
	kid.erase("suspension_weeks")
	kid.erase("injury_weeks")
	_check(_in_side(GameState.current_side(), kid), "Free again: he is in the side")


## Every place in a side you named is held by a player owed a game: backing
## another kid does not claim he is in (a sixth bench name would not make the
## 23), says there was no room, and leaving him out of that match breaks nothing.
func _test_promise_no_room() -> void:
	_fresh_season()
	var kid := _kid(_spare_kid(), 0)
	kid["age"] = 19.0
	var side := _named_side_without(kid)
	var held := 0
	for k in side:
		for id in side[k]:
			var q := GameState.list_player(str(id))
			q.erase("injury_weeks")
			q.erase("suspension_weeks")
			q.erase("rested")
			q["expects_game"] = 12
			held += 1
	_check(held == 18 + Ratings.bench_size, "(setup) all 23 named and owed a game (%d)" % held)
	var said := GameState.back_player(str(kid["id"]))
	_check(said.contains(GameState.NO_ROOM_WORDS) and not said.contains("He's in the side"),
			"No room: the answer says so and does not claim a place (%s)" % said)
	_check(not _named_ids(GameState.my_selection()).has(str(kid["id"]))
			and (GameState.my_selection().get("BENCH", []) as Array).size() == Ratings.bench_size,
			"...he is not a sixth bench name")
	# The promise's own cost is permanent (Trust.base); a fading mark from the
	# round (a mate left out, a group's mood) is not the promise breaking.
	var trust := Trust.base(GameState.relations, Trust.player_key(str(kid["id"])))
	GameState.week_events = []
	_advance_mine()
	_check(Backing.is_active(kid) and int(Backing.current(kid).get("played", -1)) == 0,
			"Left out of a match he could not be named in: the run waits, unbroken (%s)" % str(Backing.current(kid)))
	_check(Trust.base(GameState.relations, Trust.player_key(str(kid["id"]))) >= trust,
			"...and his opinion of you does not fall for it")


## Every Selection pick keeps a promised player in, as the weekly auto-pick
## (select_22) does: your Best 23, Rest the tired ones, and Blood youth.
func _test_auto_pick_keeps_promised() -> void:
	_fresh_season()
	var kid := _kid(_spare_kid(), 0)
	kid["age"] = 19.0
	GameState.best23 = _named_side_without(kid).duplicate(true)
	kid["expects_game"] = 12
	var mine := GameState.auto_pick("mine")
	_check(_named_ids(mine["side"]).has(str(kid["id"])) and str(mine["note"]).contains("Kept in as promised"),
			"Best 23: a player you promised a game is kept in (%s)" % str(mine["note"]))
	# Rest: a tired starter owed a game is not rested.
	GameState.set_selection({})
	var starter := {}
	var side := GameState.current_side()
	for q in GameState.my_list:
		if starter.is_empty() and str(q["id"]) != str(kid["id"]) and _in_side(side, q) and str(q["role"]) != "RUCK":
			starter = q
	starter["workload"] = Workload.NEEDS_BREAK + 10.0
	starter["expects_game"] = 12
	var rest := GameState.auto_pick("rest")
	_check(_named_ids(rest["side"]).has(str(starter["id"])) and not str(rest["note"]).contains(GameDB.player_display_name(starter)),
			"Rest: a tired player you promised a game plays (%s)" % str(rest["note"]))
	# Blood youth: the oldest, weakest starter of every line is owed a game, so
	# none of them makes way for a youngster.
	var owed := []
	for line in ["DEF", "MID", "WING", "FWD"]:
		var weak := {}
		for id in side.get(line, []):
			var q := GameState.list_player(str(id))
			if not GameState.is_young(q) and (weak.is_empty() or int(Ovr.of(q)) < int(Ovr.of(weak))):
				weak = q
		if not weak.is_empty():
			weak["expects_game"] = 12
			owed.append(weak)
	var youth := GameState.auto_pick("youth")
	for q in owed:
		_check(_named_ids(youth["side"]).has(str(q["id"])), "Blood youth: %s, promised a game, stays in (%s)" % [
				GameDB.player_display_name(q), str(youth["note"])])
	for q in GameState.my_list:
		q.erase("expects_game")
	starter.erase("workload")


## The player on a role trial never makes way for a promised player: the
## trial needs him in the side.
func _test_promise_keeps_trial_player() -> void:
	_fresh_season()
	GameState.set_selection(GameState.current_side())
	var t := {}
	for q in GameState.my_list:
		if t.is_empty() and _in_side(GameState.current_side(), q) and ClubStories.trial_role(q) != "" \
				and GameState.start_role_trial(q, 3) != "":
			t = q
	if t.is_empty():
		_check(false, "(setup) someone in the side can start a role trial")
		return
	var line := ""
	var sel := GameState.my_selection()
	for k in sel:
		if k != "OUT" and (sel[k] as Array).has(str(t["id"])):
			line = str(k)
	_check(line != "" and line != "BENCH", "(setup) the trial player is named on the ground (%s)" % line)
	var own := int(Ovr.of(t))
	Ovr.to(t, 1)   # the lowest-rated in his line: the one who would make way
	var kid := _kid(_spare_kid([str(t["id"])]), 0)
	kid["age"] = 19.0
	for k in sel:
		(sel[k] as Array).erase(str(kid["id"]))
	GameState.set_selection(sel)
	kid["role"] = "MID" if line == "WING" else line
	GameState.back_player(str(kid["id"]))
	_check(_named_ids(GameState.my_selection()).has(str(t["id"])) and str(GameState.role_trial.get("id", "")) == str(t["id"]),
			"The trial player keeps his place and his trial (%s)" % str(GameState.role_trial))
	_check(_named_ids(GameState.my_selection()).has(str(kid["id"])), "...and the promised kid is named in place of another")
	Ovr.to(t, own)


## "Pushing for games" (and the finals-gone run home) is only for a kid who is
## not getting senior games: never one picked every week, even on a week the
## side for the coming round leaves him out (director, 2026-11-07: "Harry dean
## already plays every game").
func _test_pushing_for_games_needs_no_games() -> void:
	_fresh_season()
	GameState.season.round_index = 6
	var y := int(GameState.season_year)
	var make := func(src: Dictionary, id: String, played: int, last_round: int) -> Dictionary:
		var p: Dictionary = src.duplicate(true)
		p["id"] = id
		p["age"] = 20.0
		p["potential"] = int(Ovr.of(p)) + 9
		p.erase("injury_weeks")
		p.erase("backing")
		if last_round > 0:
			p["last_game"] = [y, last_round]
		else:
			p.erase("last_game")
		GameState.season_tally[id] = {"games": played}
		return p
	var regular: Dictionary = make.call(GameState.my_list[8], "t_regular", 6, 6)
	var rested: Dictionary = make.call(GameState.my_list[9], "t_rested", 5, 5)
	var kid: Dictionary = make.call(GameState.my_list[10], "t_kid", 0, 0)
	var fringe: Dictionary = make.call(GameState.my_list[11], "t_fringe", 2, 4)
	# Picked in Rounds 1-3, hurt in Round 3, missed three weeks, fit again:
	# a regular who lost his spot to injury, not a kid pushing for games.
	var mended: Dictionary = make.call(GameState.my_list[12], "t_mended", 3, 3)
	CareerFacts.add(GameState.career_facts, "t_mended",
			CareerFacts.row(y, "Round 3", "injury", GameState.my_club, "", "hamstring"))
	# His one senior game was Round 3 and he was hurt in it; fit again and
	# still out: the injury did not cost him a regular spot.
	var fringe_hurt: Dictionary = make.call(GameState.my_list[13], "t_fringe_hurt", 1, 3)
	CareerFacts.add(GameState.career_facts, "t_fringe_hurt",
			CareerFacts.row(y, "Round 3", "injury", GameState.my_club, "", "ankle"))
	GameState.last_side = ["t_regular"]
	var ctx := ClubStories.context(GameState)
	for id in ["training_kid_pushing", "finals_gone"]:
		var card := StoryDeck.by_id(StoryDeck.all(), id)
		var drawn := func(p: Dictionary) -> bool:
			# "selected" false for all: the coming round's side can leave out a
			# regular (the reported bug); his recent games still count.
			ctx["players"] = [ClubStories.player_fact(GameState, p, false, {}, 30, 0)]
			if id == "training_kid_pushing":
				return not StoryEngine.eligible_subject(card, ctx, StoryEngine.new_state(), 10,
						RandomNumberGenerator.new()).is_empty()
			return StoryEngine.meets(ctx["players"][0], (card["subject"] as Dictionary)["where"], {})
		_check(not drawn.call(regular), "%s: never a kid picked every week" % id)
		_check(not drawn.call(rested), "%s: never a regular who sat out one week" % id)
		_check(not drawn.call(mended), "%s: never a regular back from injury" % id)
		_check(drawn.call(kid), "%s: a fit young player left out all season can be" % id)
		_check(drawn.call(fringe), "%s: a young player out of the last two sides can be" % id)
		_check(drawn.call(fringe_hurt), "%s: a fringe player back from injury can be" % id)
	for tid in ["t_regular", "t_rested", "t_kid", "t_fringe", "t_mended", "t_fringe_hurt"]:
		GameState.season_tally.erase(tid)
		GameState.career_facts.erase(tid)
	GameState.last_side = []


## A run is saved with the career, waits out a long injury, and lapses with the
## season: it never carries into the next one.
func _test_backing_lasts_the_season() -> void:
	_fresh_season()
	var ranked := GameState.my_list.duplicate()
	ranked.sort_custom(func(a, b): return int(Ovr.of(a)) > int(Ovr.of(b)))
	var kid := _kid(ranked[10], 2)
	kid["age"] = 20.0
	var id := str(kid["id"])
	_check(GameState.back_player(id) != "", "A mid-list young player can be backed")
	kid["injury_weeks"] = 60
	_advance_mine()
	GameState.save_career()
	_check(GameState.load_career(), "The career loads")
	var again: Dictionary = GameState.list_player(id)
	_check(not again.is_empty() and Backing.is_active(again) and int(Backing.current(again)["played"]) == 0
			and Backing.note(again).ends_with("when available."),
			"The run is saved with the career, waiting on his injury")
	# Two more rounds out injured prove the run waits; the rest of the home and
	# away season is skipped (only the finals are played), which keeps this
	# test to seconds instead of a full season of matches.
	for i in range(2):
		_advance_mine()
	_check(Backing.is_active(GameState.list_player(id)) and int(Backing.current(GameState.list_player(id))["played"]) == 0,
			"A long injury keeps the run waiting, round after round")
	var season: Season = GameState.season
	season.round_index = season.fixture.size()
	GameState.ensure_finals()
	var guard := 0
	while not season.is_season_over() and guard < 60:
		guard += 1
		GameState.advance()
	_check(Backing.is_active(GameState.list_player(id)), "A long injury keeps the run waiting through the season")
	# The roll-over itself (GameState._start_next_season, which the intake
	# draft's finish also runs) is what lapses the run: the draft's picks are
	# not under test here.
	_check(GameState.start_next_season(), "The season rolls over")
	var next: Dictionary = GameState.list_player(id)
	if next.is_empty():
		print("SKIP: he left the list in the roll-over, so there is no run to lapse")
	else:
		_check(not Backing.is_active(next) and str(Backing.ledger(next)[0]["state"]) == "lapsed"
				and not next.has("expects_game"), "The run lapses with the season")
	GameState.delete_saved_career()


# ---------------------------------------------------------------------------
# The payoff: what a player did first for you (Firsts.gd)
# ---------------------------------------------------------------------------
## The rules and the words: written once, said where it happened, and "on your
## say-so" only when a promise was kept.
func _test_firsts_rules() -> void:
	var p := {"id": "kid", "name": "Ari Bramble"}
	_check(not Firsts.has(p, "debut") and Firsts.with_us_bits(p).is_empty(),
			"A player with nothing on record has nothing to say")
	_check(Firsts.note(p, "debut", 2028, "Round 7") and not Firsts.note(p, "debut", 2029, "Round 1"),
			"A first is written once")
	_check(Firsts.in_match(p, "debut", 2028, "Round 7") and not Firsts.in_match(p, "debut", 2028, "Round 8")
			and not Firsts.in_match(p, "debut", 2029, "Round 7") and not Firsts.in_match(p, "goal", 2028, "Round 7"),
			"...and which match it was")
	for row in [["Round 7", "in Round 7, 2028"], ["Grand Final", "in the Grand Final, 2028"],
			["Semi Final 2", "in a Semi Final, 2028"], ["Elimination Final 1", "in an Elimination Final, 2028"],
			["Qualifying Final 1", "in a Qualifying Final, 2028"], ["Wildcard Final 2", "in a Wildcard Final, 2028"],
			["", "in 2028"]]:
		var said := Firsts.when_text({"year": 2028, "label": row[0]})
		_check(said == row[1], "\"%s\" reads \"%s\" (%s)" % [row[0], row[1], said])
	_check(Firsts.with_us_bits(p) == ["Debuted in Round 7, 2028."], "A debut says where, and nothing about a promise")
	Firsts.note(p, "goal", 2028, "Round 9")
	_check(Firsts.with_us_bits(p) == ["Debuted in Round 7, 2028.", "First goal in Round 9, 2028."],
			"The first goal follows the debut (%s)" % str(Firsts.with_us_bits(p)))
	var q := {"id": "kid2", "name": "Ben Carter"}
	Firsts.note(q, "debut", 2028, "Round 7")
	Firsts.note(q, "goal", 2028, "Round 7")
	_check(Firsts.with_us_bits(q) == ["Debuted in Round 7, 2028.", "First goal on debut."],
			"A goal in the debut game is one thing, not two (%s)" % str(Firsts.with_us_bits(q)))
	Backing.start(q, 2028, 7, 0)
	_check(Firsts.with_us_bits(q)[0] == "Debuted in Round 7, 2028.", "A promise not yet kept is not his say-so")
	Backing.after_match(q, true, true)
	_check(Firsts.with_us_bits(q)[0] == "Debuted in Round 7, 2028, on your say-so.",
			"He debuted on the run you promised: on your say-so")
	var vet := {"id": "vet", "name": "Dan Old"}
	Backing.start(vet, 2028, 7, 40)
	Backing.after_match(vet, true, true)
	Firsts.note(vet, "debut", 2028, "Round 7")
	_check(not Backing.debuted_on_run(vet) and not str(Firsts.with_us_bits(vet)[0]).contains("say-so"),
			"A run for a player with games behind him is not a debut on a promise")
	_check(Firsts.debut_line("Ari Bramble", 0) == "Ari Bramble debuted."
			and Firsts.debut_line("Ari Bramble", 1) == "Ari Bramble kicked a goal on debut."
			and Firsts.debut_line("Ari Bramble", 2) == "Ari Bramble kicked two on debut.",
			"A debut is said with its goals, in words")
	# Where a run ended: only the match that finished it.
	var r := {"id": "run"}
	Backing.start(r, 2028, 5, 0)
	Backing.after_match(r, true, true, {"year": 2028, "label": "Round 5"})
	Backing.after_match(r, false, false, {"year": 2028, "label": "Round 6"})
	_check(not Backing.ledger(r)[0].has("ended"), "A run that is still on has not ended anywhere")
	Backing.after_match(r, true, true, {"year": 2028, "label": "Round 7"})
	Backing.after_match(r, true, true, {"year": 2028, "label": "Round 8"})
	_check(not Backing.finished_in(r, 2028, "Round 8").is_empty() and Backing.finished_in(r, 2028, "Round 7").is_empty()
			and Backing.finished_in(r, 2029, "Round 8").is_empty(),
			"A finished run knows the match that finished it")
	var b := {"id": "brk"}
	Backing.start(b, 2028, 5, 3)
	Backing.after_match(b, false, true, {"year": 2028, "label": "Round 5"})
	_check(str(Backing.ledger(b)[0]["state"]) == "broken" and Backing.ledger(b)[0].has("ended")
			and Backing.finished_in(b, 2028, "Round 5").is_empty(),
			"A broken run keeps where it broke, and is not a finished one")
	# Full time: a debut on your promise, a run done, any debut, a first goal;
	# three at most, and silence for a match that settled nothing.
	var people := {}
	for row in [["a", "Ari Bramble"], ["b", "Ben Carter"], ["c", "Cal Dunn"], ["d", "Dev Evans"], ["e", "Eli Frost"]]:
		people[row[0]] = {"id": row[0], "name": row[1]}
	Firsts.note(people["a"], "debut", 2028, "Round 7")
	Backing.start(people["a"], 2028, 7, 0)
	Backing.after_match(people["a"], true, true)
	Firsts.note(people["b"], "goal", 2028, "Round 7")
	Backing.start(people["c"], 2028, 5, 6)
	for label in ["Round 5", "Round 6", "Round 7"]:
		Backing.after_match(people["c"], true, true, {"year": 2028, "label": label})
	Firsts.note(people["d"], "debut", 2028, "Round 7")
	var res := {"home": "GEE", "away": "COL", "label": "Round 7",
			"roster": [[{"id": "a"}, {"id": "b"}, {"id": "c"}, {"id": "d"}, {"id": "e"}], []],
			"players": {"a": {"goals": 2}, "b": {"goals": 1}, "d": {"goals": 0}}}
	var find := func(id): return people.get(id, {})
	var lines := Firsts.match_lines(res, 0, 2028, find)
	_check(lines == ["Ari Bramble kicked two on debut.", "Cal Dunn's three-game run is done.", "Dev Evans debuted."],
			"A debut on your promise, a finished run, then a debut; three at most (%s)" % str(lines))
	people.erase("d")
	lines = Firsts.match_lines(res, 0, 2028, find)
	_check(lines == ["Ari Bramble kicked two on debut.", "Cal Dunn's three-game run is done.", "First AFL goal for Ben Carter."],
			"A first goal is said when there is room (%s)" % str(lines))
	var other := res.duplicate()
	other["label"] = "Round 8"
	_check(Firsts.match_lines(other, 0, 2028, find).is_empty() and Firsts.match_lines(res, 0, 2029, find).is_empty()
			and Firsts.match_lines(res, 1, 2028, find).is_empty() and Firsts.match_lines(res, -1, 2028, find).is_empty(),
			"Another match, another year, the other side, or none of yours: silence")


## Through real rounds: the debut is kept when he plays it, "on your say-so"
## follows the promise, full time says the run is done the day it was, and a
## veteran or a career not on record in full is given nothing.
func _test_firsts_flow() -> void:
	_fresh_season()
	var year := GameState.season_year
	var kid := _kid(GameState.my_list[31], 0)
	GameState.week_event = GameState.story_card("training_kid_pushing", kid)
	GameState.resolve_week_event(0)
	var vet := _kid(GameState.my_list[3], 120)
	var unknown := _kid(GameState.my_list[29], 0)
	unknown["career"]["unknown"] = [[2020, 2022]]
	Backing.start(unknown, year, 0, 0)
	var who := GameDB.player_display_name(kid)
	var kid_id := str(kid["id"])
	_advance_mine()
	var d := Firsts.get_one(kid, "debut")
	_check(not d.is_empty() and int(d["year"]) == year and str(d["label"]) == "Round 1",
			"His first game is kept when he plays it (%s)" % str(d))
	_check(not Firsts.has(vet, "debut") and not Firsts.has(unknown, "debut"),
			"A veteran, and a career not on record in full, have no debut to keep")
	var sheet := GameState.with_us_text(kid)
	_check(sheet.contains("Debuted in Round 1, %d, on your say-so." % year),
			"His sheet says he debuted, where, and on your say-so (%s)" % sheet)
	var said_debut := false
	for l in GameState.payoff_lines(GameState.last_match):
		if str(l).begins_with(who) and str(l).contains("debut"):
			said_debut = true
	_check(said_debut, "Full time says he debuted (%s)" % str(GameState.payoff_lines(GameState.last_match)))
	for i in range(Backing.RUN_GAMES - 1):
		for key in ["injury_weeks", "injury_kind", "suspension_weeks"]:
			kid.erase(key)
		_advance_mine()
	# Named as the season names it ("Round 3 · Gather Round" when it is one).
	var last_round: String = GameState.season.round_label(Backing.RUN_GAMES - 1)
	_check(not Backing.finished_in(kid, year, last_round).is_empty(),
			"The run knows it was finished in %s" % last_round)
	_check(GameState.payoff_lines(GameState.last_match).has("%s's three-game run is done." % who),
			"Full time says the run is done, the day it was (%s)" % str(GameState.payoff_lines(GameState.last_match)))
	_check(str(Firsts.get_one(kid, "debut")["label"]) == "Round 1", "The debut stays where it happened")

	# The facts are saved with the career.
	var before := GameState.with_us_text(kid)
	GameState.save_career()
	_check(GameState.load_career(), "The career loads")
	var again := GameState.list_player(kid_id)
	_check(not again.is_empty() and GameState.with_us_text(again) == before and Firsts.has(again, "debut"),
			"What he did first is saved with the career (%s)" % before)
	GameState.delete_saved_career()


## A first goal, by the same rule as the league news: a career on record in full
## with none before the match. The season's tally holds the match once counted.
func _test_firsts_goals() -> void:
	_fresh_season()
	var year := GameState.season_year
	var scorer := _kid(GameState.my_list[30], 4)
	var veteran := _kid(GameState.my_list[3], 120)
	veteran["career"]["goals"] = 50
	var debutant := _kid(GameState.my_list[29], 0)
	var unknown := _kid(GameState.my_list[28], 0)
	unknown["career"]["unknown"] = [[2020, 2022]]
	var opp_id := str((GameDB.club_list("COL")[0] as Dictionary)["id"])
	var sid := str(scorer["id"])
	var res := {"home": "GEE", "away": "COL", "label": "Round 9",
			"roster": [[{"id": sid}, {"id": str(veteran["id"])}, {"id": str(debutant["id"])},
					{"id": str(unknown["id"])}], [{"id": opp_id}]],
			"players": {sid: {"goals": 2}, str(veteran["id"]): {"goals": 1}, str(debutant["id"]): {"goals": 1},
					str(unknown["id"]): {"goals": 1}, opp_id: {"goals": 3}}}
	_check(GameState.career_goals_before(scorer) == 0 and GameState.career_goals_before(veteran) == 50,
			"Career goals before a match: the record, and nothing counted twice")
	Awards.tally_match(GameState.season_tally, res, true)
	_check(GameState.career_goals_before(scorer, 2) == 0 and GameState.career_goals_before(veteran, 1) == 50,
			"...once the match is in the tally, its goals are taken back out")
	GameState._note_firsts([res])
	_check(Firsts.in_match(scorer, "goal", year, "Round 9") and not Firsts.has(scorer, "debut"),
			"A first goal is kept, and no debut for a player with games behind him")
	_check(not Firsts.has(veteran, "goal") and not Firsts.has(veteran, "debut"),
			"A goal for a player with goals behind him is no first")
	_check(Firsts.in_match(debutant, "debut", year, "Round 9") and Firsts.in_match(debutant, "goal", year, "Round 9"),
			"A debut and a goal in the same game are both kept")
	_check(not Firsts.has(unknown, "goal") and not Firsts.has(unknown, "debut"),
			"A career not on record in full is never given a first")
	var opp := GameState._find_player(opp_id)
	_check(not opp.is_empty() and not Firsts.has(opp, "goal") and not Firsts.has(opp, "debut"),
			"Only your own players are given one")
	_check(GameState.with_us_text(debutant).contains("Debuted in Round 9, %d. First goal on debut." % year),
			"His sheet: a debut, and a goal in it (%s)" % GameState.with_us_text(debutant))
	var told := GameState.payoff_lines(res)
	_check(told.has("First AFL goal for %s." % GameDB.player_display_name(scorer))
			and told.has("%s kicked a goal on debut." % GameDB.player_display_name(debutant)) and told.size() == 2,
			"Full time says a first goal, and a goal on debut once (%s)" % str(told))
	# A second match: the first goal stays where it was, and nothing new is a first.
	var res2 := {"home": "GEE", "away": "COL", "label": "Round 10",
			"roster": [[{"id": sid}], []], "players": {sid: {"goals": 1}}}
	Awards.tally_match(GameState.season_tally, res2, true)
	GameState._note_firsts([res2])
	_check(str(Firsts.get_one(scorer, "goal")["label"]) == "Round 9" and GameState.payoff_lines(res2).is_empty(),
			"A later goal is no first, and the first stays where it was")
	GameState.delete_saved_career()


## Who the live feed can say a first goal for: yours in the match about to be
## played, with a career on record in full and no goal yet this career or season.
func _test_first_goal_candidates() -> void:
	_fresh_season()
	_check(GameState.first_goal_candidates().is_empty(), "Nothing to say before a match is set up")
	var fresh_kid := _kid(GameState.my_list[30], 4)
	var scorer := _kid(GameState.my_list[3], 120)
	scorer["career"]["goals"] = 50
	var unknown := _kid(GameState.my_list[29], 0)
	unknown["career"]["unknown"] = [[2020, 2022]]
	var this_year := _kid(GameState.my_list[28], 10)
	GameState.season_tally[str(this_year["id"])] = {"club": "GEE", "games": 2, "goals": 1, "goals_ha": 1}
	# A run has auto-pick name them, so each is in the side.
	for p in [fresh_kid, scorer, unknown, this_year]:
		Backing.start(p, GameState.season_year, 0, 0)
	_check(GameState.prepare_interactive_match(), "A live match is set up")
	var cand := GameState.first_goal_candidates()
	var mine := {}
	for p in GameState.my_list:
		mine[str(p["id"])] = p
	var all_mine := not cand.is_empty()
	for id in cand:
		if not mine.has(id):
			all_mine = false
	_check(all_mine, "Only your own players are candidates")
	_check(cand.has(str(fresh_kid["id"])), "A player with no goals on a complete career is a candidate")
	_check(not cand.has(str(scorer["id"])) and not cand.has(str(unknown["id"])) and not cand.has(str(this_year["id"])),
			"Not a goalkicker, a career not on record in full, or a goal already this season")
	GameState.delete_saved_career()


## Row 106 (T5.Q8): the first-goal line is for any player at your club, backed
## or not, and said once in his career. A player you never backed kicks his first:
## the feed says it once, it is kept on him through a save and reload, and the
## next live match does not offer it again.
func _test_first_goal_any_player_once() -> void:
	_fresh_season()
	_mine_only()
	_check(GameState.prepare_interactive_match(), "A live match is set up (row 106)")
	var me := 0 if str(GameState.pending_match["home"]) == GameState.my_club else 1
	var ground: Array = GameState.pending_sim.squads[me].ground
	_check(ground.size() >= 18, "Your side is named (%d on the ground)" % ground.size())
	var pid := str((ground[0] as Dictionary)["id"])
	var p := _kid(GameState.list_player(pid), 4)
	GameState.season_tally.erase(pid)
	_check(Backing.current(p).is_empty(), "He was never backed: no run on him")
	var cand := GameState.first_goal_candidates()
	_check(cand.has(pid), "A player you never backed is a candidate for the line")
	var who := GameDB.player_display_name(p)
	var goal := {"kind": "goal", "q": 1, "min": 4, "side": me, "player_id": pid, "name": who, "score": [6, 0]}
	var mem := {"first_goal": cand}
	_check(MatchNotes.story_feed_line(mem, goal) == "First AFL goal for %s." % who,
			"The feed says it for him (%s)" % who)
	_check(MatchNotes.story_feed_line(mem, goal) != "First AFL goal for %s." % who,
			"...once in the match")
	# The match is recorded: the goal is his, and the first is kept on him.
	var res := {"home": str(GameState.pending_match["home"]), "away": str(GameState.pending_match["away"]),
			"label": "Round 1", "roster": [[], []], "players": {pid: {"goals": 1}}}
	(res["roster"] as Array)[me] = [{"id": pid}]
	Awards.tally_match(GameState.season_tally, res, true)
	GameState._note_firsts([res])
	_check(Firsts.in_match(p, "goal", GameState.season_year, "Round 1"), "His first goal is kept on him")
	# Through a save and reload, the record and the tally both hold it.
	GameState.save_career()
	_check(GameState.load_career(), "The career loads (row 106)")
	var back := GameState.list_player(pid)
	_check(Firsts.in_match(back, "goal", GameState.season_year, "Round 1"),
			"The first goal survives a save and reload")
	_check(GameState.career_goals_before(back) == 1, "...and so does the goal itself")
	# The next live match: he is no longer a candidate, so the line is never said twice.
	_mine_only()
	_check(GameState.prepare_interactive_match(), "The next live match is set up")
	var me2 := 0 if str(GameState.pending_match["home"]) == GameState.my_club else 1
	var named := []
	for row in GameState.pending_sim.squads[me2].ground + GameState.pending_sim.squads[me2].bench:
		named.append(str(row["id"]))
	_check(named.has(pid), "He is named again, so the next check is about his record")
	_check(Career.complete(GameState.list_player(pid)), "...and his career is still fully on record")
	var again := GameState.first_goal_candidates()
	_check(not again.has(pid), "Once said, never again in his career")
	_check(MatchNotes.story_feed_line({"first_goal": again}, goal) != "First AFL goal for %s." % who,
			"...and his next goal gets no first-goal line")
	GameState.delete_saved_career()


## An empty How we get beaten says "yet" only early; past half a season a
## side with no material weakness is told so, not left waiting.
func _test_how_we_play_quiet() -> void:
	var cs = load("res://scripts/ui/CoachingScene.gd")
	_check(cs._quiet_line("beaten", 4) == "Nothing stands out yet.", "Early on, an empty read is provisional")
	var settled: String = cs._quiet_line("beaten", 12)
	_check(not settled.contains("yet") and settled.contains("costing us"),
			"Half a season in, no weakness is said plainly (%s)" % settled)
	_check(not str(cs._quiet_line("win", 12)).contains("yet"), "...and so is no stand-out strength")


## RPG-003 slice 1 (director, 2026-10-09): the unhappy card opens on what
## actually happened - a veteran dropped while fit, a player back from injury
## and not picked, a fit kid waiting five weeks - with three honest answers,
## kept as a career fact and settled after your next match. A low mood with
## no fact behind it is still the fallback card.
func _test_fact_talks() -> void:
	# The cases, each way.
	var vet := {"games": 120, "in_last_side": true, "selected": false, "age": 30.0, "weeks_without": 0, "injury": ""}
	_check(ClubLife.talk_case({}, vet) == "dropped", "A veteran in your last side, left out fit: dropped")
	var kept := vet.duplicate()
	kept["selected"] = true
	_check(ClubLife.talk_case({}, kept) == "", "Named this week: nothing to talk about")
	var young_vet := vet.duplicate()
	young_vet["games"] = 60
	_check(ClubLife.talk_case({}, young_vet) == "", "Under 100 games, left out: not a dropped veteran")
	var back := {"games": 40, "in_last_side": false, "selected": false, "age": 25.0, "weeks_without": 2, "injury": "hamstring"}
	_check(ClubLife.talk_case({}, back) == "back", "Back from a hamstring and not picked: back")
	back["injury"] = ""
	_check(ClubLife.talk_case({}, back) == "", "No injury since his last game: not back")
	var kid := {"games": 3, "in_last_side": false, "selected": false, "age": 20.0, "weeks_without": 5, "injury": ""}
	_check(ClubLife.talk_case({}, kid) == "waiting", "A fit kid five weeks without a game: waiting")
	kid["weeks_without"] = 4
	_check(ClubLife.talk_case({}, kid) == "", "Four weeks: not yet")
	kid["weeks_without"] = -1
	_check(ClubLife.talk_case({}, kid) == "", "An older save that cannot say: never guessed")
	kid["weeks_without"] = 9
	kid["age"] = 23.0
	_check(ClubLife.talk_case({}, kid) == "", "Over 21: not the kid's card")
	# The card opens on the fact, with three answers and his numbers.
	_fresh_season()
	var p: Dictionary = GameState.my_list[3]
	var info := vet.duplicate()
	info["kpi"] = "Seven games: 12 disposals and 1 clearance a game."
	info["job"] = "midfielder"
	info["need"] = "disposals and clearances"
	var card := _talk_card(p, "dropped", info)
	var keys := []
	for o in card["options"]:
		keys.append(str(o["key"]))
	_check(str(card["text"]).begins_with("120 games, fit, and dropped") and keys == ["explain", "talk", "call"]
			and str((card["options"][0] as Dictionary)["detail"]).contains("12 disposals"),
			"The card opens on what happened and offers his season in plain numbers (%s)" % str(card["text"]))
	_check(str((card["options"][0] as Dictionary)["label"]) == "Talk %s through his season" % GameDB.player_display_name(p).split(" ")[0],
			"The label is neutral: it neither argues for nor against your call")
	info["kpi"] = ""
	var none_yet := _talk_card(p, "waiting", info)
	_check(str((none_yet["options"][0] as Dictionary)["label"]) == "Tell %s what he has to show" % GameDB.player_display_name(p).split(" ")[0]
			and str((none_yet["options"][0] as Dictionary)["detail"]).begins_with("What a midfielder has to show: disposals and clearances."),
			"With no game this season, it is what his job has to show, in a coach's words")
	_check(GameState._explain_outcome("Rogers", {"kpi": "Three games: 29 disposals and 7 clearances a game.", "verdict": "good"})
			.contains("He doesn't see why he's out"), "Good numbers are never spun as a poor season")
	_check(not GameState._explain_outcome("Rogers", {"kpi": "Three games: 9 disposals and 0 clearances a game.", "verdict": "quiet"})
			.contains("doesn't see why"), "...and quiet numbers are just stated")
	var said := ""
	for o in card["options"]:
		said += (str(o["label"]) + " " + str(o["detail"])).to_lower() + " "
	_check(not said.contains("best") and not said.contains("you should"), "The answers never tell you what to do")
	# A fact comes first; a man who is dirty on you and quick to blow is the fallback (row 214).
	var sad: Dictionary = GameState.my_list[5]
	sad["morale"] = 20
	var tctx := ClubStories.context(GameState)
	tctx["players"] = [ClubStories.player_fact(GameState, p, false, vet, 4, 0),
			ClubStories.player_fact(GameState, sad, false, {}, 6, 0)]
	tctx["players"][1]["trust"] = -30
	tctx["players"][1]["temperament"] = ["mercurial"]
	var opened_on := ""
	var fallback := ""
	for tid in ["selection_talk_dropped", "selection_unhappy"]:
		var who := StoryEngine.eligible_subject(StoryDeck.by_id(StoryDeck.all(), tid), tctx,
				StoryEngine.new_state(), 10, RandomNumberGenerator.new())
		if str(who.get("id", "")) == str(p["id"]):
			opened_on = str(who.get("talk_case", ""))
		elif str(who.get("id", "")) == str(sad["id"]):
			fallback = "mood"
	_check(opened_on == "dropped", "When something happened, the card opens on it (%s)" % opened_on)
	_check(fallback == "mood", "With nothing behind it, a low opinion of you still brings the old card")
	# Real matches: the round he last played, weeks without a game, his numbers.
	_advance_mine()
	_advance_mine()
	var played_id := str(GameState.last_side[0]) if not GameState.last_side.is_empty() else ""
	var pl := GameState.list_player(played_id)
	var lg: Array = pl.get("last_game", []) if not pl.is_empty() else []
	_check(lg.size() == 2 and int(lg[0]) == GameState.season_year and int(lg[1]) >= 1
			and int(lg[1]) <= GameState.season.round_index,
			"Each player who plays keeps the round of his last game (%s)" % str(lg))
	_check(GameState.weeks_without_game(pl) == GameState.season.round_index - int(lg[1]) if lg.size() == 2 else false,
			"...and his weeks without a game count from it")
	_check(GameState._kpi_text(pl).contains("game"), "His season, on his job's numbers (%s)" % GameState._kpi_text(pl))
	var benched := {}
	for q in GameState.my_list:
		if not GameState.last_side.has(str(q["id"])) and int(q.get("injury_weeks", 0)) <= 0 \
				and GameState.season_tally.get(str(q["id"]), {}).is_empty():
			benched = q
			break
	_check(not benched.is_empty() and GameState.weeks_without_game(benched) == GameState.season.round_index
			and GameState._kpi_text(benched) == "",
			"A player with no game this season is that many weeks without one")
	# Back from injury: an injury since his last game, fit now.
	if not benched.is_empty():
		CareerFacts.add(GameState.career_facts, str(benched["id"]),
				CareerFacts.row(GameState.season_year, "Round 1", "injury", GameState.my_club, "", "hamstring"))
		_check(GameState._back_from(benched) == "hamstring", "Hurt since his last game and fit: back from the hamstring")
	# The answer is a career fact, settled after your next match with a line.
	var vid := str(pl["id"])
	GameState.week_event = _talk_card(pl, "dropped", GameState.talk_info({})[vid])
	GameState.resolve_week_event(1)
	var f: Array = CareerFacts.of(GameState.career_facts, vid, "talk")
	_check(not f.is_empty() and str(f[-1]["d"]) == "dropped|promise" and str(f[-1]["out"]) == "",
			"Your answer is kept as a career fact (%s)" % str(f))
	GameState.set_selection({})
	_advance_mine()
	f = CareerFacts.of(GameState.career_facts, vid, "talk")
	var news_said := ""
	for n in GameState.news.slice(0, 12):
		news_said += str(n["text"]) + " | "
	# Branch on whether he was picked, not on his injury after the round:
	# a man hurt in the match itself still played.
	if GameState.last_side.has(vid):
		_check(str(f[-1]["out"]) == "played" and news_said.contains("back in the side, as you told him"),
				"Promised a game and picked: it says so (%s)" % news_said.left(200))
	elif int(GameState.list_player(vid).get("injury_weeks", 0)) > 0:
		_check(str(f[-1]["out"]) == "injured", "Hurt before the game: kept as that")
	else:
		_check(str(f[-1]["out"]) == "waiting", "Left out and fit: still waiting (%s)" % str(f[-1]))
	# Left out after an explanation: still waiting.
	# A fit player with games this season, so there are numbers to go through
	# (which of the list has played moves with the seeded matches).
	var other: Dictionary = {}
	for q in GameState.my_list:
		if str(q["id"]) != vid and int(q.get("injury_weeks", 0)) <= 0 				and (other.is_empty() or GameState._kpi_text(q) != "" or GameState._kpi_text(other) == ""):
			other = q
	var oid := str(other["id"])
	var other_kpi: String = GameState._kpi_text(other)
	_check(other_kpi != "", "A fit player of yours has played this season (%s)" % GameDB.player_display_name(other))
	GameState.week_event = _talk_card(other, "waiting", GameState.talk_info({})[oid])
	GameState.resolve_week_event(0)
	_check(other_kpi != "" and str(GameState.week_event.get("outcome", "")).contains(other_kpi),
			"Explaining it says his numbers (%s)" % str(GameState.week_event.get("outcome", "")))
	var side: Dictionary = GameState.current_side()
	for k in side:
		(side[k] as Array).erase(oid)
	side["OUT"] = [oid]
	GameState.set_selection(side)
	_advance_mine()
	GameState.set_selection({})
	var of := CareerFacts.of(GameState.career_facts, oid, "talk")
	if int(other.get("injury_weeks", 0)) <= 0:
		_check(str(of[-1]["d"]) == "waiting|explain" and str(of[-1]["out"]) == "waiting",
				"Explained and left out: still waiting (%s)" % str(of))
	else:
		_check(str(of[-1]["out"]) == "injured", "Hurt that week: kept as that")
	# The round he last played and the facts survive a save.
	var sig := str(GameState.career_facts) + str(GameState.list_player(vid).get("last_game"))
	_check(GameState.save_career() and GameState.load_career()
			and str(GameState.career_facts) + str(GameState.list_player(vid).get("last_game")) == sig,
			"Sit-downs and the last game come back from a save")


## Row 115 (T5.r117): the board goal follows the list's pre-season rank, and
## the middle band scales with the number of clubs. The bands checked here are
## the director's T9.Q20 ruling (2026-11-10, row 148): the middle goal is 12th or
## better at 18 clubs, worded "Stay out of the bottom six" (13th of 20 and 14th of
## 21 are "the bottom seven"), never a third of the ladder; the finals
## band stays at the top seven lists, seven wins unscaled.
func _test_goal_follows_rank_by_clubs() -> void:
	var want := {
		18: {1: "Make the finals", 7: "Make the finals", 8: "Stay out of the bottom six", 12: "Stay out of the bottom six",
			13: "Win at least 7 games", 18: "Win at least 7 games"},
		20: {7: "Make the finals", 8: "Stay out of the bottom seven", 13: "Stay out of the bottom seven", 14: "Win at least 7 games"},
		21: {1: "Make the finals", 7: "Make the finals", 8: "Stay out of the bottom seven", 12: "Stay out of the bottom seven",
			14: "Stay out of the bottom seven", 15: "Win at least 7 games", 21: "Win at least 7 games"},
	}
	var cases := 0
	var wrong := []
	for clubs in want:
		for rank in want[clubs]:
			cases += 1
			var g := ClubLife.board_goal(int(rank), 0, int(clubs))
			if str(g["text"]) != str(want[clubs][rank]):
				wrong.append("%d of %d: %s" % [rank, clubs, g["text"]])
	_check(cases == 17, "Every rank case is checked (%d)" % cases)
	_check(wrong.is_empty(), "The goal follows the rank at 18, 20 and 21 clubs (%s)" % str(wrong))
	# The goal's ladder place matches its words, so the season is judged on what was said.
	_check(int(ClubLife.board_goal(14, 0, 21)["pos"]) == 14 and int(ClubLife.board_goal(12, 0, 18)["pos"]) == 12
			and ClubLife.goal_met(ClubLife.board_goal(10, 0, 21), 14, 9, 21)
			and not ClubLife.goal_met(ClubLife.board_goal(10, 0, 21), 15, 9, 21),
			"At 21 clubs, 14th meets the middle goal and 15th misses it")
	# Every rank of every size gets one band, in order: never a lower demand for a better list.
	var order := {"top4": 0, "finals": 1, "top12": 2, "wins7": 3}
	var monotone := true
	for clubs in [18, 21]:
		var last := 0
		for rank in range(1, clubs + 1):
			var k := int(order[str(ClubLife.board_goal(rank, 0, clubs)["key"])])
			monotone = monotone and k >= last
			last = k
	_check(monotone, "A weaker list is never asked for more than a stronger one, at 18 or 21 clubs")
	_check(str(ClubLife.board_goal(2, 3, 21)["key"]) == "top4" and str(ClubLife.board_goal(3, 1, 21)["key"]) == "finals",
			"Top four is still asked only of a top-two list that was top four last year, at 21 clubs")
	_check(ClubLife.board_goal(12) == ClubLife.board_goal(12, 0, 18), "Without a club count the board reads 18 clubs")
	# Said aloud: the reason names the rank and the field, in the board's words.
	var r6 := ClubLife.goal_reason(ClubLife.board_goal(6, 0, 18), 6, 18)
	var r14 := ClubLife.goal_reason(ClubLife.board_goal(14, 0, 21), 14, 21)
	var r21 := ClubLife.goal_reason(ClubLife.board_goal(21, 0, 21), 21, 21)
	var r1 := ClubLife.goal_reason(ClubLife.board_goal(1, 2, 18), 1, 18)
	_check(r6.begins_with("Going into the season our list ranked 6th of 18 on paper") and r6.contains("finals"),
			"The board says where the list ranks (%s)" % r6)
	_check(r14 == "Going into the season our list ranked 14th of 21 on paper, in the middle of the pack: the board wants it out of the bottom seven.",
			"At 21 clubs the middle goal says why: out of the bottom seven (%s)" % r14)
	var r10 := ClubLife.goal_reason(ClubLife.board_goal(10, 0, 18), 10, 18)
	var r13 := ClubLife.goal_reason(ClubLife.board_goal(13, 0, 20), 13, 20)
	_check(r10 == "Going into the season our list ranked 10th of 18 on paper, in the middle of the pack: the board wants it out of the bottom six.",
			"At 18 clubs the board wants the list out of the bottom six (%s)" % r10)
	_check(r13 == "Going into the season our list ranked 13th of 20 on paper, in the middle of the pack: the board wants it out of the bottom seven.",
			"At 20 clubs the board wants the list out of the bottom seven (%s)" % r13)
	# The words are true to the number: the places named are exactly the ones that miss the goal.
	var true_words := true
	for size in [[18, 12, "six"], [20, 13, "seven"], [21, 14, "seven"]]:
		var g := ClubLife.board_goal(8, 0, int(size[0]))
		true_words = (true_words and int(g["pos"]) == int(size[1]) and str(g["text"]) == "Stay out of the bottom %s" % size[2]
				and ClubLife.bottom_places(int(size[0])) == "the bottom %s" % size[2]
				and int(size[0]) - int(g["pos"]) == {"six": 6, "seven": 7}[size[2]]
				and ClubLife.goal_met(g, int(size[1]), 0, int(size[0])) and not ClubLife.goal_met(g, int(size[1]) + 1, 22, int(size[0])))
	_check(true_words, "The middle goal is 12th of 18, 13th of 20 and 14th of 21, and the bottom six or seven are the places that miss it")
	# No player-facing line in the scripts or data still uses the old wording (comments are not player-facing).
	var old_words := "bottom " + "third"
	var stale := []
	var scanned := 0
	var dirs := ["res://scripts", "res://data"]
	while not dirs.is_empty():
		var dir_path: String = dirs.pop_back()
		for sub_dir in DirAccess.get_directories_at(dir_path):
			dirs.append(dir_path + "/" + sub_dir)
		for file_name in DirAccess.get_files_at(dir_path):
			if not (file_name.get_extension() in ["gd", "json", "tres", "tscn", "txt", "csv", "cfg"]):
				continue
			scanned += 1
			var line_no := 0
			for line in FileAccess.get_file_as_string(dir_path + "/" + file_name).split("\n"):
				line_no += 1
				var code := str(line).strip_edges()
				if file_name.get_extension() == "gd" and code.begins_with("#"):
					continue
				if code.to_lower().contains(old_words):
					stale.append("%s/%s:%d" % [dir_path, file_name, line_no])
	_check(scanned > 100, "The scripts and data were read for the old wording (%d files)" % scanned)
	_check(stale.is_empty(), "No player-facing line still says the old middle-goal wording (%s)" % str(stale))
	_check(r21.contains("21st of 21") and r1.contains("1st of 18") and r1.contains("top four last year"),
			"Edges read right: %s / %s" % [r1, r21])
	var preachy := []
	for r in [r6, r14, r21, r1]:
		for w in ["should", "best option", "recommend", "you must"]:
			if str(r).to_lower().contains(w):
				preachy.append(r)
	_check(preachy.is_empty(), "The board states its view; it never tells the coach what to do (%s)" % str(preachy))
	_check(not ClubLife.goal_reason({"key": "top12", "pos": 12}, 0, 0).contains("on paper"),
			"No rank on record: the old sentence, no made-up rank")
	# After a match the board names the middle goal in the goal's own words, at every size.
	var weekly := []
	for size in [[18, "six"], [20, "seven"], [21, "seven"]]:
		var g := ClubLife.board_goal(10, 0, int(size[0]))
		var aim := "the bottom %s" % size[1]
		if (ClubLife.match_reason(g, "Geelong", 12, 0) != "The win over Geelong keeps the club clear of %s." % aim
				or ClubLife.match_reason(g, "Geelong", -12, 1) != "The loss to Geelong drags the club towards %s." % aim
				or ClubLife.match_reason(g, "Geelong", -12, 4) != "Four losses in a row: the board is getting restless about %s." % aim):
			weekly.append(ClubLife.match_reason(g, "Geelong", 12, 0))
		for margin in [12, -12]:
			for streak in [0, 4]:
				var said := ClubLife.match_reason(g, "Geelong", margin, streak)
				if said.contains("top-") or not said.contains(str(g["text"]).trim_prefix("Stay out of ")):
					weekly.append(said)
	_check(weekly.is_empty(), "After a match the board names the middle goal as the goal line does, never a top-N finish (%s)" % str(weekly))
	_check(ClubLife.match_reason({"key": "top12", "text": "Finish 12th or better", "pos": 12}, "Geelong", 12, 0).contains("a top-12 finish"),
			"A goal set before the new words keeps naming its ladder place, as its goal line does")


## Row 115: the season's goal is set from every club's list rank among the
## clubs actually in the competition, said aloud on the Coaching board, and an
## existing career keeps the goal it was set for the season it is in.
func _test_board_goal_said_aloud() -> void:
	GameState.reset()
	GameState.replay_seed = SUITE_SEED
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	var n: int = GameState.season.ladder.size()
	_check(n == 18 and int(GameState.board.get("clubs", 0)) == 18, "An 18-club season: the board counts 18 (%d)" % n)
	var off := []
	for code in GameState.club_goals:
		var g: Dictionary = ClubLife.board_goal(int(GameState.club_expect[code]), int(GameState._last_finish.get(code, 0)), n)
		if g != GameState.club_goals[code]:
			off.append(code)
	_check(GameState.club_goals.size() == n and off.is_empty(), "Every club's goal follows its rank of %d (%s)" % [n, str(off)])
	var rank := int(GameState.board["rank"])
	var said := GameState.board_goal_reason()
	_check(said.begins_with("Going into the season our list ranked %s of 18 on paper" % PreSeason.ordinal(rank)),
			"The board says where your list ranks (%s)" % said)
	# Three more clubs in the competition (copies of real lists, as a created
	# club or the expansion sides would be): the goals are set out of 21.
	var saved_ladder: Dictionary = GameState.season.ladder.duplicate(true)
	var saved_lists: Dictionary = GameState.season.lists.duplicate()
	var donors: Array = GameState.season.ladder.keys().slice(0, 3)
	for i in range(donors.size()):
		var code := "ZZ%d" % i
		var donor := str(donors[i])
		GameState.season.ladder[code] = (GameState.season.ladder[donor] as Dictionary).duplicate(true)
		GameState.season.lists[code] = GameState.season.lists[donor]
	GameState._open_board_season()
	var n21: int = GameState.season.ladder.size()
	off = []
	var mids := 0
	for code in GameState.club_goals:
		var r := int(GameState.club_expect[code])
		var g: Dictionary = ClubLife.board_goal(r, int(GameState._last_finish.get(code, 0)), n21)
		if g != GameState.club_goals[code]:
			off.append(code)
		if str(g["key"]) == "top12":
			mids += 1
			if int(g["pos"]) != 14:
				off.append(code + " pos")
	_check(n21 == 21 and int(GameState.board["clubs"]) == 21 and GameState.club_goals.size() == 21,
			"With 21 clubs the board ranks 21 lists (%d)" % n21)
	_check(off.is_empty() and mids == 7, "At 21 clubs ranks 8-14 are asked for the top 14 (%d, %s)" % [mids, str(off)])
	_check(GameState.board_goal_reason().contains("of 21 on paper"), "The board says it out of 21 (%s)" % GameState.board_goal_reason())
	GameState.season.ladder = saved_ladder
	GameState.season.lists = saved_lists
	GameState._open_board_season()
	# The Coaching board says it aloud, under the goal.
	var cs = load("res://scripts/ui/CoachingScene.gd").new()
	var panel: Control = cs._board()
	var why: Label = Coaching.board_goal_why(_tree(), panel, true) if panel != null else null
	_check(why != null and why.text == GameState.board_goal_reason() and why.text.contains("on paper"),
			"The Coaching board shows where the list ranks (%s)" % (why.text if why != null else "missing"))
	if panel != null:
		panel.free()
	cs.free()
	# An existing career keeps this season's goal, set under the old rule, through a save and load;
	# a board saved without a club count still says the rank, out of the clubs it ranked.
	GameState.board["goal"] = {"key": "top12", "text": "Finish in the top 12", "pos": 12}
	GameState.board.erase("clubs")
	_check(GameState.save_career() and GameState.load_career(), "The career saves and loads")
	_check(GameState.board_goal_text() == "Finish in the top 12" and int((GameState.board["goal"] as Dictionary)["pos"]) == 12,
			"A saved season keeps the goal it was set")
	_check(GameState.board_goal_reason().contains("of 18 on paper"),
			"An old board with no club count reads it from the season's rankings (%s)" % GameState.board_goal_reason())
	GameState.delete_saved_career()


## Director, 2026-11-12: "he should show as on the team the moment you accept
## the event". A card's "a game this week" with a side you named: he is named
## in it the moment you answer, and plays that game.
func _test_promised_game_named_side() -> void:
	_fresh_season()
	var kid := _kid(_spare_kid(), 4)
	_named_side_without(kid)
	var card := GameState.story_card("selection_talk_dropped", kid)
	var pick := -1
	var opts: Array = card.get("options", [])
	for i in range(opts.size()):
		if pick < 0 and str((opts[i] as Dictionary).get("label", "")).begins_with("Promise"):
			pick = i
	_check(pick >= 0, "The talk has a promise of a game (%s)" % str(opts.map(func(o): return o.get("label", ""))))
	if pick < 0:
		return
	GameState.week_events = [card]
	var out := GameState.resolve_card(0, pick)
	_check(_in_side(GameState.current_side(), kid) and _named_ids(GameState.my_selection()).has(str(kid["id"])),
			"Promised a game: he is named in your side at once (%s)" % out)
	_check(out.contains("He's in the side this week"), "...and the answer says so (%s)" % out)
	kid.erase("injury_weeks")
	kid.erase("suspension_weeks")
	GameState.week_events = []
	_advance_mine()
	_check(GameState.last_side.has(str(kid["id"])), "...and he plays that game")


## The scene tree the screens' getters look in.
func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree
