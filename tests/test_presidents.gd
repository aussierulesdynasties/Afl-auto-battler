extends RefCounted
## Run by tests/run_presidents_tests.gd (suite "presidents").
## The club presidents (Presidents.gd, director 2026-12-31): every club has one by the same rules,
## each want is judged on what happened, two misses turn him and a third sacks you with the board's
## goal met, a flag protects you, the vote and the first meeting do what their cards say, a rival's
## president sacks a rival's coach, and an older save gets them without being judged on its past.
## No match is played: the season's results and tallies are staged.

const CLUB := "FRE"
const SEED := 4403
const Ran := preload("res://tests/functions_ran.gd")
const Made := preload("res://tests/made_season.gd")

var checks := 0
var failures: Array[String] = []


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func run(tree: SceneTree) -> void:
	await tree.process_frame
	GameState.delete_saved_career()
	_t("_test_everyone_has_one")
	_t("_test_each_want")
	_t("_test_turns_and_sacks")
	_t("_test_flag_protects")
	_t("_test_promise")
	_t("_test_vote")
	_t("_test_first_meeting")
	_t("_test_new_president")
	_t("_test_rival_sacked")
	_t("_test_cards_and_words")
	_t("_test_moves_with_you")
	_t("_test_feud_winner_takes_over")
	_t("_test_old_saves")
	await _t("_test_screens", [tree])
	GameState.reset()
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Presidents", self))
	for f in failures:
		print("  FAIL: " + f)


func _fresh() -> void:
	GameState.reset()
	GameState.career_seed = SEED
	GameState.replay_seed = SEED
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	GameState.tutorials = false


## Your president, wanting `want`, judging this season, with so many misses behind him.
func _him(want: String, misses := 0) -> Dictionary:
	var r := Presidents.of(GameState, CLUB)
	r.merge({"want": want, "rival": Presidents.rival_of(GameState, CLUB) if want == "enemy" else "", "from": _year(),
			"ends": _year() + 9, "coach": Presidents.YOU, "misses": misses, "got": [0, 0].slice(0, misses), "promise": 0,
			"vote": 0, "in": [], "out": [], "sack": 0}, true)
	return r


func _year() -> int:
	return int(GameState.season_year)


## Every club's president counts from next season, so only yours is judged.
func _rivals_wait() -> void:
	for code in GameState.season.clubs:
		if str(code) != CLUB:
			Presidents.of(GameState, str(code)).merge({"from": _year() + 1, "ends": _year() + 9, "misses": 0}, true)


## Judges the season as it stands. Returns what your board's confidence moved by.
func _judge() -> int:
	GameState.presidents.erase("judged")
	var before: int = GameState.board_confidence()
	Presidents.season_end(GameState)
	return GameState.board_confidence() - before


## The season played with your club in place `place` of the ladder.
func _finish(place: int) -> void:
	var order: Array = GameState.season.clubs.map(func(c): return str(c))
	order.erase(CLUB)
	order.insert(place - 1, CLUB)
	Made.finish(GameState, order)


func _test_everyone_has_one() -> void:
	_fresh()
	var names := {}
	for code in GameState.season.clubs:
		var r := Presidents.of(GameState, str(code))
		names[str(r["president"])] = true
		_check(Presidents.WANTS.has(str(r["want"])) and int(r["from"]) >= _year() and int(r["ends"]) > _year(), "%s: a president who wants something" % code)
		_check(str(r["want"]) != "enemy" or GameState.season.clubs.has(str(r["rival"])), "%s: his rival plays" % code)
		_check(Presidents.ask(GameState, str(code)) != "" and Presidents.offer_line(GameState, str(code)).find("%") < 0, "%s: he says what he wants" % code)
	_check(names.size() == GameState.season.clubs.size(), "No two share a name")
	for cid in GameState.coaches:
		_check(not names.has(GameDB.player_display_name(GameState.coaches[cid])), "Nor a coach's")
	_check(str(ClubArcs._st(GameState)["people"]["chairman"]) == Presidents.name_of(GameState, CLUB), "The cards name the same man")
	var was := JSON.stringify(GameState.presidents)
	_fresh()
	_check(JSON.stringify(GameState.presidents) == was, "The same career has the same presidents")


func _test_each_want() -> void:
	_fresh()
	_rivals_wait()
	var r := _him("kids")
	_check(_judge() == Presidents.MISSED and int(r["misses"]) == 1, "No debuts: he missed out")
	var kids: Array = GameState.my_list.filter(func(p): return GameState.games_played(p) == 0 and float(p["age"]) < 22.0).slice(0, 3)
	_check(kids.size() == 3, "(setup) three kids yet to play")
	for p in kids:
		GameState.season_tally[str(p["id"])] = {"games": 2}
	var old: Dictionary = GameState.my_list.filter(func(p): return GameState.games_played(p) > 50)[0]
	GameState.season_tally[str(old["id"])] = {"games": 20}
	_check(Presidents.debuts_at(GameState, CLUB) == 3, "A debut is his first senior game, and only a kid's counts")
	r = _him("kids", 1)
	_check(_judge() == Presidents.MET and int(r["misses"]) == 0, "Three debuts: he got it, and the misses are forgotten")

	r = _him("name")
	_check(_judge() == Presidents.MISSED, "Nobody came")
	r = _him("name")
	var star := {}
	for p in GameState.season.lists["GEE"]:
		if int(Rating.ovr(p, 0)) >= Presidents.STAR:
			star = p
	var plain: Dictionary = (GameState.season.lists["GEE"] as Array).filter(func(p): return int(Rating.ovr(p, 0)) < Presidents.STAR)[0]
	Presidents.came(GameState, CLUB, plain)
	_check((r["in"] as Array).is_empty(), "One rated under %d is no big name" % Presidents.STAR)
	Presidents.came(GameState, CLUB, star)
	_check(_judge() == Presidents.MET and (Presidents.of(GameState, CLUB)["in"] as Array).is_empty(), "A star came, and next year starts again")

	r = _him("loyal")
	_check(_judge() == Presidents.MET, "Nobody went")
	r = _him("loyal")
	var great: Dictionary = GameState.my_list.filter(func(p): return int(GameState.club_tally(p, CLUB)["games"]) >= Presidents.SERVED)[0]
	GameState.note_left(CLUB, great, "free_agent", "GEE")
	_check((r["out"] as Array).is_empty(), "One who walks out as a free agent isn't on you")
	GameState.note_left(CLUB, great, "traded", "GEE")
	_check(_judge() == Presidents.MISSED, "One of the club's own was traded")

	r = _him("books")
	ClubMoney.open(GameState)
	_check(_judge() == Presidents.MET, "No tax")
	_him("books")
	GameState.club_money[CLUB]["over"] = [_year()]
	_check(_judge() == Presidents.MISSED, "Over the soft cap")

	_fresh()
	_rivals_wait()
	_him("enemy")
	_check(str(Presidents.of(GameState, CLUB)["rival"]) == "WCE", "Fremantle's old enemy is West Coast")
	var order: Array = GameState.season.clubs.map(func(c): return str(c))
	order.erase("WCE")
	order.append("WCE")
	Made.finish(GameState, order)
	_check(Presidents.beat(GameState, CLUB, "WCE").begins_with("Round") and Presidents.beat(GameState, "WCE", CLUB) == "", "Beaten, and where")
	_check(_judge() == Presidents.MET, "He got his win")
	_him("glory")
	var goal: Dictionary = GameState.club_goals[CLUB]
	var up := ClubLife.GOAL_LADDER.find(str(Presidents.target(GameState, CLUB)["key"])) - ClubLife.GOAL_LADDER.find(str(goal["key"]))
	_check(up == 1 or str(goal["key"]) == "flag", "One step above the board's goal")
	_check(str(GameState.board["goal"]["key"]) == str(goal["key"]), "The board's own goal stays put")


func _test_turns_and_sacks() -> void:
	_fresh()
	_rivals_wait()
	_him("name")
	_finish(1)
	GameState.season.finals["premier"] = "GEE"
	_judge()
	_check(Presidents.standing(GameState).contains("is unhappy with you") and not Presidents.at_risk(GameState), "After one miss he says what the next does")
	_judge()
	var r := Presidents.of(GameState, CLUB)
	_check(int(r["misses"]) == Presidents.TURNS and str(GameState.news[0]["text"]).contains("has turned on you") and str(GameState.news[0]["text"]).contains("If we let"), "Two misses and he turns, and the news says what a third does")
	_check(Presidents.at_risk(GameState) and Presidents.standing(GameState).contains("he will sack you"), "And you're told where you stand")
	r["vote"] = _year()   # the members have voted and he stayed
	_judge()
	_check(Presidents.sacks(GameState, CLUB), "A third and he sacks you")
	GameState._board_season_end()
	_check(GameState.is_sacked() and str(GameState.board["verdict"]) == Presidents.sack_verdict(GameState), "The board's verdict is his")
	_check(bool((GameState.board["history"] as Array)[-1]["met"]), "With the board's goal met")
	_check(str(load("res://scripts/ui/HubScene.gd")._sack_reason()).contains("down three seasons running, so he sacked you."), "The sacked page says why")


func _test_flag_protects() -> void:
	_fresh()
	_rivals_wait()
	var r := _him("name", 2)
	r["vote"] = _year()
	GameState.honour_roll = [{"year": _year() - 2, "my_club": CLUB, "premier": CLUB}]
	_check(not Presidents.at_risk(GameState) and Presidents.standing(GameState).contains("so soon after a premiership"), "The flag protects you, and he says so")
	_judge()
	_check(not Presidents.sacks(GameState, CLUB) and int(r["misses"]) == 3 and str(r["said"]).contains("so soon after a premiership"), "A flag two years ago saves you")
	GameState.honour_roll[0]["year"] = _year() - 3
	_judge()
	_check(Presidents.sacks(GameState, CLUB), "One three years ago doesn't")


func _test_promise() -> void:
	_fresh()
	_rivals_wait()
	var r := _him("kids")
	Presidents.act(GameState, "promise")
	_check(int(r["promise"]) == _year(), "Debuts are promised for this season")
	_check(_judge() == Presidents.MISSED_PROMISE and int(r["promise"]) == 0, "A broken promise costs more, once")
	_check(_judge() == Presidents.MISSED, "The next miss is an ordinary one")
	_him("name")
	Presidents.act(GameState, "promise")
	_check(int(r["promise"]) == _year() + 1, "A big name is promised for the next off-season")


func _test_vote() -> void:
	_fresh()
	var won := 0
	var stayed := 0
	for i in range(40):
		GameState.career_seed = SEED + i
		var r := _him("kids", 2)
		r["tries"] = 0
		GameState.board["confidence"] = 40
		var ran := Presidents.challenger(GameState, CLUB)
		var old := str(r["president"])
		if Presidents.vote(GameState, CLUB, true):
			won += 1
			var now := Presidents.of(GameState, CLUB)
			_check(str(now["president"]) == ran and str(now["want"]) != "kids" and int(now["from"]) == _year() + 1 and int(now["misses"]) == 0,
					"The challenger is the president, wants something else and starts next season")
			_check(GameState.board_confidence() == Presidents.NEW_BOARD, "You start with him on at least %d" % Presidents.NEW_BOARD)
		else:
			stayed += 1
			_check(Presidents.name_of(GameState, CLUB) == old and GameState.board_confidence() == 40 + Presidents.LOST_VOTE, "He stays and holds it against you")
			_check(Presidents.challenger(GameState, CLUB) != ran, "Another man runs next time")
	_check(won > 8 and stayed > 8, "It goes both ways: %d to %d" % [won, stayed])
	_check(Presidents.odds(GameState, CLUB, true) == Presidents.odds(GameState, CLUB) + Presidents.VOTE_BACKED, "Your backing helps")


## The vote's card in the week it comes up, and the first meeting's.
func _card(arc: String, round_no: int) -> Dictionary:
	var st := ClubArcs._st(GameState)
	st["active"] = {}
	for d in CoachArcs.all():
		if str(d["id"]) != arc:
			st["done"][str(d["id"])] = {"ending": "faded", "year": _year() + 50, "times": 1}
	GameState.season.round_index = round_no
	GameState.preseason["year"] = _year()
	GameState.preseason["done"] = true
	GameState.week_events = []
	ClubArcs.week(GameState)
	for c in GameState.week_events:
		if str(c.get("coach_arc", "")) == arc:
			return c
	return {}


func _test_first_meeting() -> void:
	for pick in 2:
		_fresh()
		var r := _him("kids")
		_check(_card(Presidents.ARC_MEETS, 1).is_empty(), "One who was there before you asks for no meeting")
		r["new"] = true
		var card := _card(Presidents.ARC_MEETS, 1)
		_check(not card.is_empty() and str(card.get("text", "")).contains("our new president") and str(card["text"]).contains("three of our players aged 21 or under"), "He says what he wants: %s" % str(card.get("text", "")))
		if card.is_empty():
			return
		var before: int = GameState.board_confidence()
		card["outcome"] = ClubStories.apply_choice(GameState, card, pick)
		ClubArcs.answered(GameState, card, pick)
		_check(GameState.board_confidence() - before == (3 if pick == 0 else -3), "The board moves as the card said")
		_check(int(r["promise"]) == (_year() if pick == 0 else 0) and not bool(r["new"]), "Your word is kept, and he only asks once")


func _test_new_president() -> void:
	_fresh()
	_rivals_wait()
	var r := _him("kids")
	r["ends"] = _year()
	_finish(1)
	var old := str(r["president"])
	_judge()
	var now := Presidents.of(GameState, CLUB)
	_check(str(now["president"]) != old and str(now["want"]) != "kids" and bool(now["new"]), "His time is up: a new man who wants something else")
	_check(str(GameState.news[0]["text"]).contains("stepped down") and str(GameState.news[0]["text"]).contains(str(now["president"])), "And the news says so")
	_check(str(GameState.coach_arcs["people"]["chairman"]) == str(now["president"]), "The cards follow")
	_check(int(now["ends"]) - _year() >= int(Presidents.TERM[0]), "He is there a while")


func _test_rival_sacked() -> void:
	_fresh()
	_rivals_wait()
	_finish(9)
	var club := str(GameState.season.ladder_sorted()[2]["code"])
	var cid := str(Coaches.staff(GameState.coaches, club)["SC"])
	var r := Presidents.of(GameState, club)
	r.merge({"want": "name", "from": _year(), "misses": 2, "vote": _year(), "coach": cid, "in": []}, true)
	GameState.coaches[cid]["sc_since"] = _year() - 4
	GameState.coaches[cid]["fail_streak"] = 0
	GameState.coaches[cid]["protect_to"] = 0
	GameState.season.finals["premier"] = "" if club == GameState.premier() else GameState.season.finals["premier"]
	GameState.presidents.erase("judged")
	Presidents.season_end(GameState)
	_check(Presidents.sacks(GameState, club), "A rival's president turns on his coach by the same rule")
	GameState._coaching_offseason()
	_check(str(Coaches.staff(GameState.coaches, club).get("SC", "")) != cid, "And he is sacked, third on the ladder")
	_check(GameState.news.any(func(n): return str(n["text"]).contains("sacked senior coach") and str(n["text"]).contains(str(r["president"]))), "The news says whose doing it was")
	GameState.presidents.erase("judged")
	Presidents._sync(GameState, club, r)
	_check(int(r["misses"]) == 0, "The next coach starts level")


func _test_cards_and_words() -> void:
	var errs: Array = CoachArcs.validate(CoachArcs.all())
	_check(errs.is_empty(), "The arcs are fit to play: %s" % [errs.slice(0, 5)])
	_fresh()
	var r := _him("kids", 2)
	_check(_card(Presidents.ARC_VOTE, 4).is_empty(), "No vote early in the year")
	var card := _card(Presidents.ARC_VOTE, 14)
	_check(not card.is_empty(), "The vote comes in the second half of the season")
	if card.is_empty():
		return
	var win := Presidents.odds(GameState, CLUB, true)
	var words := JSON.stringify(StoryEngine.stakes_chips(card["options"][0]["effects"], card["facts"]))
	_check(words.contains("%d%% chance" % win) and words.contains(Presidents.challenger(GameState, CLUB)), "The odds are on the card: %s" % words)
	_check(not JSON.stringify(card).contains("{chair") and not str(card["text"]).contains("{"), "Its names are filled in")
	ClubArcs.answered(GameState, card, -1)
	_check(int(Presidents.of(GameState, CLUB)["vote"]) == _year(), "Unanswered, the members vote anyway")
	for want in Presidents.WANTS:
		for m in 4:
			_him(want, m)
			for line in [Presidents.progress(GameState), Presidents.standing(GameState), Presidents.ask(GameState, CLUB), Presidents._says(GameState, r), Presidents.offer_line(GameState, "GEE"), Presidents.warning(GameState)]:
				_check(not str(line).contains("%"), "No sums outside a choice: %s" % line)


func _test_moves_with_you() -> void:
	_fresh()
	var there := Presidents.name_of(GameState, "GEE")
	_him("kids", 2)
	ClubArcs.week(GameState)
	ClubArcs._count_last_season(GameState, ClubArcs._st(GameState))
	ClubArcs._st(GameState)["move"] = {"to": "GEE", "why": "sacked"}
	ClubMoves.apply_move(GameState)
	ClubArcs._people(GameState, ClubArcs._st(GameState))
	_check(GameState.my_club == "GEE" and str(ClubArcs._st(GameState)["people"]["chairman"]) == there, "The man who gave you the job is the man you work for")
	GameState.presidents.erase("judged")
	Presidents._sync(GameState, "GEE", Presidents.of(GameState, "GEE"))
	_check(str(Presidents.of(GameState, "GEE")["coach"]) == Presidents.YOU and Presidents.standing(GameState) == "", "And you start level")


func _test_feud_winner_takes_over() -> void:
	_fresh()
	var st := ClubArcs._st(GameState)
	var def := CoachArcs.by_id(CoachArcs.all(), "board_feud")
	var rec := CoachArcs.start(st, def, _year(), GameState.story_week(), "", {})
	var ran := Presidents.challenger(GameState, CLUB)
	ClubArcs._end(GameState, st, def, rec, "won_over", "Season start")
	_check(Presidents.name_of(GameState, CLUB) == ran and str(st["people"]["chairman"]) == ran, "The challenger you backed in the feud is the president")


func _test_old_saves() -> void:
	_fresh()
	GameState.season.round_index = 9
	ClubArcs._st(GameState)["people"]["chairman"] = "Neil Sheehan"
	GameState.presidents = {}
	Presidents.ensure(GameState)
	_check(Presidents.name_of(GameState, CLUB) == "Neil Sheehan", "An older save keeps the name it had")
	_check(GameState.season.clubs.all(func(c): return int(Presidents.of(GameState, str(c))["from"]) == _year() + 1), "Nobody is judged on what he didn't see")
	_him("kids", 1)
	var was := JSON.stringify(GameState.presidents)
	_check(GameState.save_career() and GameState.load_career() and JSON.stringify(GameState.presidents) == was, "Saved and loaded the same")
	# The saves this version still opens (an older format is refused before the presidents see it).
	for file in ["career_v4_2026-11-26"]:
		var path := "user://old_presidents.save"
		var bytes := FileAccess.get_file_as_bytes("res://tests/fixtures/%s.save.gz" % file)
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_buffer(bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
		f.close()
		GameState.reset()
		var mine: String = GameState.save_path
		GameState.save_path = path
		var ok: bool = GameState.load_career()
		GameState.save_path = mine
		_check(ok and GameState.season != null and GameState.season.clubs.all(func(c): return GameState.presidents.has(str(c))), "%s loads with a president at every club" % file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://old_presidents.save"))


## The coach page and the hub say what he wants and when he has turned.
func _test_screens(tree: SceneTree) -> void:
	_fresh()
	_him("kids", 2)
	for pair in [["res://scenes/CoachingScene.tscn", "President"], ["res://scenes/HubScene.tscn", "PresidentWarning"]]:
		var scene: Control = load(pair[0]).instantiate()
		tree.root.add_child(scene)
		for i in range(4):
			await tree.process_frame
		_check(scene.find_child(str(pair[1]), true, false) != null, "%s shows him" % pair[0])
		scene.queue_free()
		await tree.process_frame
