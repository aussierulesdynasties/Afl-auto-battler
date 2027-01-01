extends RefCounted
## Run by tests/run_departures_tests.gd (suite "departures").
## How every player left a club, kept for good (Departures.gd, director
## 2026-12-31): the record's own rules, the words his story and the one who got
## away say from it, and one real off-season in which everyone who leaves any
## club is on record with where he went, through a delisting undone, a trade of
## yours, a save and an older save with no such rows.

var _tree: SceneTree
var checks := 0
var failures: Array[String] = []

## Seeded: the career and its off-season run from SUITE_SEED.
const SUITE_SEED := 2027
const NAMES := {"FRE": "Fremantle", "GEE": "Geelong", "MEL": "Melbourne", "STK": "St Kilda"}
const Ran := preload("res://tests/functions_ran.gd")


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func run(tree: SceneTree) -> void:
	_tree = tree
	await _tree.process_frame
	GameState.replay_seed = SUITE_SEED
	GameState.autosave_enabled = false
	GameState.save_path = "user://test_departures.save"
	GameState.settings_path = "user://test_departures.cfg"
	GameState.delete_saved_career()
	_t("_test_where_he_went")
	_t("_test_career_over")
	_t("_test_what_a_pick_became")
	_t("_test_trade_words")
	_t("_test_story_says_how")
	_t("_test_one_who_got_away")
	_t("_test_real_offseason")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Departures", self))
	for f in failures:
		print("  FAIL: " + f)


func _club(code: String) -> String:
	return str(NAMES.get(code, code))


func _who(id: String) -> String:
	return {"a": "Al Moss", "b": "Ben Reid", "c": "Cam Ott", "kid": "Joe Day"}.get(id, "")


func _test_where_he_went() -> void:
	var s := {}
	Departures.add(s, "p", 2029, "", "FRE", "delisted", "", {"coach": Departures.YOU, "asked": ""})
	Departures.joined(s, "p", "GEE", 2029)
	Departures.joined(s, "p", "GEE", 2031)
	var r := Departures.last_from(s, "p", "FRE")
	_check(r["to"] == "GEE" and r["coach"] == "you" and r["how"] == "delisted" and r["y"] == 2029,
			"A delisted man's record says who took him, once: %s" % r)
	_check(not (s["p"][0][CareerFacts.MORE] as Dictionary).has("asked"), "Nothing empty is saved")
	Departures.add(s, "p", 2032, "", "GEE", "free_agent")
	Departures.joined(s, "p", "GEE", 2032)
	_check(Departures.all(s, "p").size() == 1, "Testing the market and staying is not leaving")
	Departures.add(s, "p", 2033, "", "GEE", "delisted")
	Departures.joined(s, "p", "GEE", 2033)
	_check(Departures.last_from(s, "p", "GEE")["to"] == "GEE", "Delisted and taken back is kept")
	_check(Departures.last_from(s, "p", "STK").is_empty() and Departures.all(s, "nobody").is_empty(),
			"A club he never left, or a man with no record, has none")
	CareerFacts.add(s, "q", CareerFacts.row(2029, "Round 2", "injury", "FRE", "", "knee"))
	Departures.joined(s, "q", "GEE", 2029)
	_check(s["q"].size() == 1 and Departures.all(s, "q").is_empty(), "Other facts are left alone")
	Departures.add(s, "r", 2029, "", "", "retired")
	_check(not s.has("r"), "A man at no club leaves none")


func _test_career_over() -> void:
	var s := {}
	Departures.ended(s, "a", 2030, "", "FRE", "retired", "you")
	Departures.ended(s, "a", 2030, "", "FRE", "retired", "you")
	_check(Departures.all(s, "a").size() == 1 and Departures.all(s, "a")[0]["how"] == "retired", "He retires once")
	Departures.add(s, "b", 2030, "", "FRE", "delisted")
	Departures.ended(s, "b", 2031, "", "FRE", "delisted")
	_check(Departures.all(s, "b").size() == 1 and Departures.all(s, "b")[0]["to"] == "",
			"Delisted and never signed is one departure, to nobody")
	Departures.add(s, "c", 2030, "", "FRE", "delisted")
	Departures.ended(s, "c", 2030, "", "FRE", "retired")
	_check(Departures.all(s, "c").size() == 1 and Departures.all(s, "c")[0]["how"] == "retired",
			"Let go as he retires, he retired")
	Departures.add(s, "d", 2028, "", "FRE", "traded", "GEE")
	Departures.ended(s, "d", 2030, "Round 9", "GEE", "medical")
	var rows := Departures.all(s, "d")
	_check(rows.size() == 2 and rows[1]["club"] == "GEE" and rows[1]["at"] == "Round 9",
			"His career ends at his last club, the trade still on record: %s" % [rows])


func _test_what_a_pick_became() -> void:
	var s := {}
	Departures.add(s, "x", 2029, "", "FRE", "traded", "GEE", {"got": ["pick:2029:1:GEE#4", "pick:2030:2:STK", "a"]})
	Departures.picks_used(s, {"2029:1:GEE": ["FRE", "kid", 5], "2030:2:STK": ["MEL", "b", 30]})
	var got: Array = Departures.last_from(s, "x", "FRE")["got"]
	_check(got == ["pick:2029:1:GEE#5=kid", "pick:2030:2:STK", "a"],
			"A pick says who it became only when the club that got it used it: %s" % [got])
	var p := Departures.pick(got[0])
	_check(p["year"] == 2029 and p["round"] == 1 and p["from"] == "GEE" and p["at"] == 5 and p["became"] == "kid"
			and Departures.pick("a").is_empty(), "A kept pick reads back: %s" % p)


func _test_trade_words() -> void:
	var cases := [
		[["pick:2029:1:GEE#5=kid", "a"], "GEE", "", "pick 5 (Joe Day) and Al Moss"],
		[["pick:2030:1:GEE"], "GEE", "", "a 2030 first-round pick"],
		[["pick:2030:2:STK"], "GEE", "", "St Kilda's 2030 second-round pick"],
		[["a", "b", "c", "gone"], "GEE", "", "Al Moss, Ben Reid and 2 more"],
		[["a"], "GEE", "him", "him and Al Moss"],
		[[], "GEE", "him", "him"],
		[["gone"], "GEE", "", ""],
	]
	for c in cases:
		var said := Departures.words(c[0], _who, _club, c[1], c[2])
		_check(said == c[3], "Trade words: got \"%s\", want \"%s\"" % [said, c[3]])


func _ctx(facts: Dictionary, year := 2034, club := "FRE") -> Dictionary:
	var coached := {}
	for y in range(2027, year):
		coached[y] = club
	return {"name": "Sam Kerr", "honour_roll": [], "milestones": {}, "coached": coached, "year": year, "club": club,
			"club_name": _club, "skip": {}, "facts": facts, "player_name": _who}


func _test_story_says_how() -> void:
	var p := {"id": "k", "drafted_year": 2028, "drafted_type": "national", "drafted_pick": 6, "drafted_club": "FRE", "club": "STK",
			"career": {"games": 99, "goals": 0, "unknown": [], "stints": [["FRE", 2029, 2031, 14, 3], ["GEE", 2032, 2033, 1, 0]]}}
	var cases := [
		["traded", {"got": ["pick:2031:1:GEE#4=kid"], "with": ["a"]}, "GEE", "We traded him and Al Moss to Geelong in 2031 after 14 games, for pick 4 (Joe Day)."],
		["traded", {"got": ["b"], "asked": "home"}, "GEE", "He wanted to go home, so we traded him to Geelong in 2031 after 14 games, for Ben Reid."],
		["delisted", {}, "GEE", "We delisted him in 2031 after 14 games, and Geelong took him."],
		["delisted", {}, "", "We delisted him in 2031 after 14 games."],
		["free_agent", {}, "GEE", "He left us as a free agent in 2031 after 14 games and signed with Geelong."],
		["free_agent", {"why": "refused"}, "GEE", "He turned down a new deal with us in 2031 after 14 games and signed with Geelong."],
	]
	for c in cases:
		var s := {}
		Departures.add(s, "k", 2031, "", "FRE", c[0], c[2], c[1])
		var said := CareerTale.text(CareerTale.tell(p, _ctx(s)))
		_check(said == "We took Sam at pick 6 in the 2028 national draft. " + str(c[3])
				or said == "Sam came to us at pick 6 in the 2028 national draft. " + str(c[3]),
				"His story, %s: %s" % [c[0], said])
	# Two clubs on: Geelong's one game, and a move that brings him to you.
	var s := {}
	Departures.add(s, "k", 2033, "", "GEE", "traded", "FRE", {"got": ["pick:2034:2:FRE"], "asked": "games"})
	Departures.add(s, "k", 2034, "", "FRE", "delisted", "STK")
	var story := CareerTale.tell(p, _ctx(s, 2035)).map(func(x): return x["text"])
	_check(story.has("He wanted a game, so Geelong traded him to us in 2033 after 1 game, for a 2034 second-round pick."),
			"A trade that brought him to us: %s" % [story])
	var none := {}
	Departures.add(none, "k", 2031, "", "FRE", "traded", "GEE", {"got": ["b"]})
	Departures.add(none, "k", 2034, "", "FRE", "delisted", "")
	story = CareerTale.tell(p, _ctx(none, 2035)).map(func(x): return x["text"])
	_check(story.has("We delisted him in 2034 before he played a game for us."),
			"A second spell with no game does not count the first one's: %s" % [story])
	_check(CareerTale.text(CareerTale.tell(p, _ctx({}))).ends_with("He played 14 games for us and left after 2031."),
			"With nothing on record (an older save) his story is as it was")


func _test_one_who_got_away() -> void:
	var p := {"id": "k", "club": "GEE", "career": {"stints": [["FRE", 2027, 2029, 142, 3], ["GEE", 2030, 2032, 40, 0]]}}
	var cases := [
		["traded", {}, 2029, "Sam Kerr, 142 games for us until we traded him in 2029, now plays for Geelong."],
		["traded", {"asked": "home"}, 2029, "Sam Kerr, 142 games for us until he asked out in 2029, now plays for Geelong."],
		["delisted", {}, 2029, "Sam Kerr, 142 games for us until we delisted him in 2029, now plays for Geelong."],
		["free_agent", {}, 2029, "Sam Kerr, 142 games for us until he left as a free agent in 2029, now plays for Geelong."],
		["free_agent", {"why": "refused"}, 2029, "Sam Kerr, 142 games for us until he turned down a new deal in 2029, now plays for Geelong."],
		["traded", {}, 2032, "Sam Kerr, traded to Geelong last year, lines up against us."],
	]
	for c in cases:
		var s := {}
		Departures.add(s, "k", c[2], "", "FRE", c[0], "GEE", c[1])
		var rows := FormerPlayers.against([p], "FRE", 2033, {}, {}, [], s)
		var said := FormerPlayers.poster_line(rows[0], "Sam Kerr", "Geelong") if rows.size() == 1 else ""
		_check(said == c[3], "The one who got away: got \"%s\", want \"%s\"" % [said, c[3]])
	var old := FormerPlayers.against([p], "FRE", 2033, {"year": 2033, "outs": [{"id": "k", "how": "trade"}]})
	_check(old.size() == 1 and str(old[0]["how"]) == "traded" and bool(old[0]["moved"])
			and FormerPlayers.poster_line(old[0], "Sam Kerr", "Geelong").contains("last year"),
			"An older save still reads last off-season's wrap")


## Everyone who leaves any club in one off-season is on record, with where he
## went, and nobody else is.
func _test_real_offseason() -> void:
	GameState.reset()
	GameState.start_season("MEL", GameDB.club_list("MEL"))
	GameState.tutorials = false
	var year := int(GameState.season_year)
	var season: Season = GameState.season
	season.round_index = season.fixture.size()   # no match is played: the season is over
	var before := {}
	for code in season.lists:
		for p in season.lists[code]:
			before[str(p["id"])] = str(code)
	GameState.open_offseason()
	var mine: Array = GameState.my_list.duplicate()
	mine.sort_custom(func(x, y): return int(Rating.ovr(x)) < int(Rating.ovr(y)))
	var cut := str(mine[0]["id"])
	_check(bool(GameState.release_player(cut)["ok"]) and Departures.all(GameState.career_facts, cut).size() == 1,
			"(setup) a player of yours is let go, and it is on record")
	_check(bool(RecruitUndo.undo(GameState)["ok"]) and Departures.all(GameState.career_facts, cut).is_empty(),
			"A delisting undone never happened")
	GameState.release_player(cut)
	var offers: Array = GameState.open_trade_offers()
	var sold := []
	if not offers.is_empty():
		var o: Dictionary = GameState.trade_offers[offers[0]]
		if bool(GameState.accept_trade_offer(offers[0])["ok"]):
			sold = (o["take"] as Array).filter(func(id): return not str(id).begins_with("pick:"))
			for id in sold:
				var d := Departures.last_from(GameState.career_facts, str(id), "MEL")
				_check(d.get("to", "") == str(o["club"]) and d["coach"] == Departures.YOU
						and (d["got"] as Array).size() == (o["give"] as Array).size(), "Your trade: %s" % d)
	_check(not sold.is_empty(), "(setup) an offer for one of yours was taken")
	_check(GameState.begin_intake_draft(), "The draft opens")
	var guard := 0
	while not GameState.draft.is_finished() and guard < 500:
		guard += 1
		GameState.draft.auto_until_user_turn()
		if GameState.draft.is_user_turn():
			GameState.draft.pick_for_me()
	_check(GameState.finish_intake_draft(), "The rollover commits")
	var now := {}
	for code in GameState.season.lists:
		for p in GameState.season.lists[code]:
			now[str(p["id"])] = str(code)
	var gone := 0
	var hows := {}
	var wrong := []
	for id in before:
		var rows := Departures.all(GameState.career_facts, id)
		var here := str(now.get(id, ""))
		if here == before[id]:
			# Still there: only a man let go and taken back, or traded away and back, has a record.
			if not rows.is_empty() and str(rows[-1]["to"]) != here:
				wrong.append([id, before[id], rows])
			continue
		gone += 1
		if rows.is_empty() or str(rows[0]["club"]) != before[id] or str(rows[-1]["to"]) != here \
				or rows.any(func(r): return r["y"] != year or not Departures.HOW.has(r["how"]) or r["coach"] == ""):
			wrong.append([id, before[id], here, rows])
			continue
		hows[str(rows[-1]["how"])] = true
	_check(gone > 50 and wrong.is_empty(), "Every one of %d departures is on record: %s" % [gone, wrong.slice(0, 5)])
	for how in ["traded", "delisted", "free_agent", "retired"]:
		_check(hows.has(how), "The off-season has a man %s" % how)
	var was := JSON.stringify(GameState.career_facts)
	_check(GameState.save_career() and GameState.load_career() and JSON.stringify(GameState.career_facts) == was,
			"The record is the same after a save and reload")
	# An older save has none of these rows.
	for id in GameState.career_facts.keys():
		GameState.career_facts[id] = (GameState.career_facts[id] as Array).filter(func(r): return str(r[CareerFacts.K]) != Departures.KIND)
	_check(GameState.save_career() and GameState.load_career(), "A save with no record loads")
	var told := 0
	for code in GameState.season.lists:
		for row in GameState.former_players(code):
			told += 1
			_check(not FormerPlayers.poster_line(row, "X", "Y").contains(" until "), "No year is guessed for an older move")
	_check(told > 0, "Its former players are still named (%d)" % told)
