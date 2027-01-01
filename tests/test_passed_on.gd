extends RefCounted
## Run by tests/run_passed_on_tests.gd (suite "passed_on").
## The kid you passed on (PassedOn.gd, director 2026-12-31): who counts as a star you could have had, the
## papers both ways, and the card from the player you took instead. The drafts are the game's own; no match
## can be played, so the honours are made up on the players here.

var _tree: SceneTree
var checks := 0
var failures: Array[String] = []

## Seeded: the career runs from SUITE_SEED.
const SUITE_SEED := 2031
const CARD := "passed_on_pick_him_again"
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
	GameState.save_path = "user://test_passed_on.save"
	GameState.settings_path = "user://test_passed_on.cfg"
	GameState.delete_saved_career()
	_t("_test_who_is_a_star")
	_t("_test_who_you_took_instead")
	_t("_test_words")
	_t("_test_card_is_valid")
	_career()
	_t("_test_missed_told_once")
	_t("_test_card_comes_once")
	_t("_test_choices")
	_t("_test_found")
	_t("_test_not_your_draft")
	_t("_test_older_save")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Passed on", self))
	for f in failures:
		print("  FAIL: " + f)


# ---------------------------------------------------------------------------
# The rules
# ---------------------------------------------------------------------------
func _row(id: String, pick: int, club: String, more := {}) -> Dictionary:
	var r := {"id": id, "pick": pick, "club": club, "on": club, "tied": false, "name": id.capitalize(), "games": 31,
			"aa": 0, "brownlow": 0, "norm_smith": 0, "coleman": 0}
	r.merge(more, true)
	return r


func _test_who_is_a_star() -> void:
	var players := {}
	for id in ["a", "b", "c", "d", "e"]:
		players[id] = {"id": id, "honours": {"aa": 1}}
	players["d"]["honours"]["aa"] = 2
	var aw := {"brownlow": [{"id": "a", "votes": 30}, {"id": "b", "votes": 12}], "brownlow_winners": [{"id": "a", "votes": 30}], "norm_smith": {"id": "c"},
			"coleman": [{"id": "e", "goals": 70}, {"id": "d", "goals": 60}], "all_australian": [{"id": "a"}, {"id": "b"}, {"id": "d"}, {"id": "gone"}]}
	var got := PassedOn.season_stars(aw, players)
	_check(got == {"a": "brownlow", "c": "norm_smith", "e": "coleman", "b": "all_australian"},
			"The biggest honour each, a first All-Australian jumper only, nobody who has left: %s" % got)


func _test_who_you_took_instead() -> void:
	var rows := [_row("one", 1, "MEL"), _row("ours", 5, "FRE"), _row("ours2", 20, "FRE"), _row("gee", 21, "GEE"),
			_row("star", 24, "BRL"), _row("late", 45, "BRL"), _row("found", 60, "FRE"), _row("last", 61, "MEL")]
	_check(PassedOn.before(rows[4], rows, "FRE", "missed")["id"] == "ours2", "Your last pick before he went")
	_check(PassedOn.before(rows[5], rows, "FRE", "missed").is_empty(), "Not one who went more than a round later")
	_check(PassedOn.before(rows[0], rows, "FRE", "missed").is_empty(), "Not one who went before your first pick")
	_check(PassedOn.before(rows[6], rows, "FRE", "found")["id"] == "late", "The other club's pick just before yours")
	_check(PassedOn.side_of(rows[4], "FRE") == "missed" and PassedOn.side_of(rows[6], "FRE") == "found", "Which side of it he is on")
	_check(PassedOn.side_of(_row("x", 9, "BRL", {"on": "FRE"}), "FRE") == "", "One you have since brought to your club is no miss")
	_check(PassedOn.side_of(_row("x", 9, "FRE", {"on": "BRL"}), "FRE") == "", "One you drafted and lost isn't told as a win")
	_check(PassedOn.side_of(_row("x", 9, "BRL", {"tied": true}), "FRE") == "", "A father-son at his own club was never there for you")
	rows[2]["tied"] = true
	_check(PassedOn.before(rows[4], rows, "FRE", "missed").is_empty(), "Your own father-son wasn't taken instead of anyone")
	rows[2]["tied"] = false
	rows[2]["aa"] = 1
	_check(PassedOn.before(rows[4], rows, "FRE", "missed").is_empty(), "A star of your own was no mistake")
	var a := {"did": "brownlow", "star": rows[4], "man": rows[1], "year": 2027}
	var b := {"did": "all_australian", "star": rows[4], "man": rows[2], "year": 2027}
	_check(PassedOn.bigger(a, b) and not PassedOn.bigger(b, a), "A Brownlow is told before an All-Australian jumper")


func _test_words() -> void:
	var s := {"year": 2027, "did": "all_australian", "star": _row("s", 24, "BRL", {"name": "Leon Scott"}),
			"man": _row("m", 20, "FRE", {"name": "Dominic Cross"})}
	var w := PassedOn.words(s, "missed", "FRE")
	_check(w["headline"] == "Fremantle could have had Leon Scott", w["headline"])
	_check(w["standfirst"] == "Gary Haddon, The Siren: \"Leon Scott made the All-Australian team this year. "
			+ "Fremantle took Dominic Cross ahead of him with pick 20 in the 2027 draft, and %s grabbed Scott four picks later. " % PassedOn.paper("BRL")
			+ "Cross has played 31 games.\"", w["standfirst"])
	s = {"year": 2027, "did": "coleman", "star": _row("s", 31, "FRE", {"name": "Khaled El Souki"}),
			"man": _row("m", 30, "WBD", {"name": "Caleb Cooke", "games": 0})}
	w = PassedOn.words(s, "found", "FRE")
	_check(w["headline"] == "The Bulldogs could have had Khaled El Souki", w["headline"])
	_check(w["standfirst"] == "Kev Pollard, Outer Wing Radio: \"Fremantle can thank the Bulldogs for Khaled El Souki. "
			+ "The Bulldogs took Caleb Cooke with pick 30 in the 2027 draft, and Fremantle grabbed El Souki with the very next pick. "
			+ "El Souki won the Coleman this year. Cooke is yet to play a game.\"", w["standfirst"])
	_check(PassedOn.last("Leon Scott", "Tom Scott") == "Leon Scott", "Two of one surname keep their full names")
	for t in [[{"games": 1}, "Cross has played one game."], [{"games": 9, "on": "GEE"}, "Cross is now at Geelong and has played nine games."],
			[{"games": 9, "on": ""}, "Cross played nine games and is no longer in the AFL."], [{"games": 0, "on": ""}, "Cross never played a game."],
			[{"games": 0, "on": "GWS"}, "Cross is now at the Giants and is yet to play a game."]]:
		var said := PassedOn.games_line(_row("m", 20, "FRE", t[0]), "Cross")
		_check(said == t[1], said)
	for by in PassedOn.WRITER.values():
		_check(MediaConference.JOURNALISTS.has(by), "%s is one of the journalists" % by)


func _test_card_is_valid() -> void:
	var deck := StoryDeck.all()
	_check(StoryDeck.validate(deck).is_empty(), "The whole deck is valid: %s" % str(StoryDeck.validate(deck)))
	var t := StoryDeck.by_id(deck, CARD)
	_check(not t.is_empty(), "The card is in the deck")
	var said := [t["title"], t["text"]] + (t["choices"] as Array).map(func(c): return [c["label"], c["result"]])
	_check(CopyRules.check(JSON.stringify(said).replace("_", " ")).is_empty(), "It keeps the copy rules")


# ---------------------------------------------------------------------------
# A career: two real drafts, then honours made up
# ---------------------------------------------------------------------------
func _career() -> void:
	GameState.reset()
	GameState.career_seed = SUITE_SEED
	GameState.start_season("FRE", GameDB.club_list("FRE"))
	GameState.tutorials = false
	for n in range(2):
		GameState.season.round_index = GameState.season.fixture.size()
		GameState.offseason_year = GameState.season_year
		GameState.honour_roll.append({"year": GameState.season_year, "my_club": "FRE"})
		GameState.begin_intake_draft()
		var d: Draft = GameState.draft
		var guard := 0
		d.auto_until_user_turn()
		while not d.is_finished() and guard < 500:
			guard += 1
			# No cap room for the pick: Pick for me has nobody to take, and the coach passes.
			if not d.pick_for_me():
				d.user_pass()
			d.auto_until_user_turn()
		GameState.finish_intake_draft()
	_check(GameState.save_career(), "(setup) the career saves")


## Back to the career as _career left it.
func _fresh() -> void:
	_check(GameState.load_career(), "(setup) the career loads")


## Both drafts' rows, as the story reads them.
func _rows() -> Array:
	return GameState.draft_classes["2027"]["men"] + GameState.draft_classes["2028"]["men"]


func _player(id: String) -> Dictionary:
	return DraftClasses.everyone(GameState).get(id, {})


## One of the drafts' picks the story could be told of, on `side`: his row.
func _pick_star(side: String) -> Dictionary:
	var rows := _rows()
	for r in rows:
		var p := _player(str(r["id"]))
		if p.is_empty() or str(p.get("tied_club", "")) == str(r["club"]) or (str(r["club"]) == "FRE") != (side == "found") \
				or (side == "found" and not GameState.my_list.has(p)):
			continue
		_honour(p)
		var got := PassedOn.stories(GameState)
		if got.has(side):
			return got[side]
		p.erase("honours")
	return {}


## This season's only honour: `p` in the All-Australian team for the first time.
func _honour(p: Dictionary) -> void:
	p["honours"] = {"aa": 1, "bf": {}}
	GameState.season_awards = {"brownlow": [], "coleman": [], "all_australian": [{"id": str(p["id"]), "club": str(p.get("club", ""))}]}


func _papers() -> Array:
	return GameState.news.filter(func(n): return str(n["kind"]) == PassedOn.KEY)


func _test_missed_told_once() -> void:
	_fresh()
	GameState.season_awards = {}
	PassedOn.season_end(GameState)
	_check(_papers().is_empty(), "No honours, no story")
	var s := _pick_star("missed")
	_check(not s.is_empty() and str(s["man"]["club"]) == "FRE" and str(s["star"]["club"]) != "FRE"
			and int(s["star"]["pick"]) > int(s["man"]["pick"]) and int(s["star"]["pick"]) - int(s["man"]["pick"]) <= PassedOn.WITHIN,
			"A real pick of ours before a real pick of theirs: %s" % s)
	PassedOn.season_end(GameState)
	_check(_papers().size() == 1, "The papers have it")
	var item: Dictionary = _papers()[0]
	_check(str(item["headline"]) == "Fremantle could have had %s" % s["star"]["name"] and item["by"] == "muckraker", str(item))
	var st := NewsFront.story(item, "FRE")
	_check(st["mine"] and st["headline"] == item["headline"] and st["standfirst"] == item["standfirst"] and int(st["weight"]) == 82,
			"The news page shows it as yours: %s" % st)
	var man := _player(str(s["man"]["id"]))
	_check(man.has(PassedOn.KEY), "And our player will ask about it")
	PassedOn.season_end(GameState)
	_check(_papers().size() == 1, "The papers tell it once")
	# Other stars, the seasons after: the papers leave it alone for a while, and never name our player twice.
	GameState.season_year = int(GameState.season_year) + PassedOn.REST - 1
	_check(_pick_star("missed").is_empty(), "Not another one so soon")
	GameState.season_year = int(GameState.season_year) + 1
	var next := _pick_star("missed")
	_check(not next.is_empty() and str(next["man"]["id"]) != str(s["man"]["id"]) and str(next["star"]["id"]) != str(s["star"]["id"]),
			"Then another star, over another of our players: %s" % next)
	GameState.season_year = int(GameState.season_year) - PassedOn.REST
	_check(not bool(PassedOn.facts(man, int(GameState.season_year), "FRE")["passed_new"]), "He doesn't ask before the next season")


func _next_season() -> void:
	GameState.season_year = int(GameState.season_year) + 1
	StoryEngine.new_season(GameState.story)


## The card dealt in the first week `phase` could deal it, {} for none.
func _dealt(phase := "regular", week := 1) -> Dictionary:
	var ctx := ClubStories.context(GameState, phase)
	ctx["week"] = week
	for c in StoryEngine.pick_week(StoryDeck.all(), ctx, GameState.story):
		if str(c["tid"]) == CARD:
			return c
	return {}


func _test_card_comes_once() -> void:
	_fresh()
	var s := _pick_star("missed")
	PassedOn.season_end(GameState)
	_check(_dealt().is_empty(), "Not in the season it was in the papers")
	GameState.save_path = "user://test_passed_on_2.save"
	_check(GameState.save_career() and GameState.load_career(), "(setup) it saves")
	GameState.delete_saved_career()
	GameState.save_path = "user://test_passed_on.save"
	_next_season()
	var card := _dealt()
	_check(not card.is_empty(), "It comes the first week of the next season, after a save and a load")
	_check(card["title"] == "%s asks if you'd pick him again" % s["man"]["name"], str(card["title"]))
	_check(str(card["text"]) == "%s made the All-Australian team last season. We could have drafted him in %d, but we took %s instead. %s has seen the papers, and he wants to know if you'd still pick him." % [
			s["star"]["name"], int(s["year"]), s["man"]["name"], str(s["man"]["name"]).get_slice(" ", 0)], str(card["text"]))
	StoryEngine.record_choice(GameState.story, card, 0, int(card["week"]))
	_check(_dealt("regular", 2).is_empty(), "Answered, it is over")
	_next_season()
	_check(_dealt().is_empty(), "And it doesn't come back the year after")
	# He has left the club: nobody to ask.
	_fresh()
	s = _pick_star("missed")
	PassedOn.season_end(GameState)
	GameState.my_list.erase(_player(str(s["man"]["id"])))
	_next_season()
	_check(_dealt().is_empty(), "No card once he has left")


func _test_choices() -> void:
	for want in [["back", 1, 1, -1, 0], ["own", -1, 0, 1, 0], ["prove", 0, -1, 0, 1]]:
		_fresh()
		var s := _pick_star("missed")
		PassedOn.season_end(GameState)
		_next_season()
		var p := _player(str(s["man"]["id"]))
		p["morale"] = 60
		GameState.board["confidence"] = 60
		var key := Opinion.player_key(str(p["id"]))
		var was := [Opinion.value(GameState.relations, key), ClubLife.morale(p), GameState.board_confidence(), int(p.get("xp", 0))]
		var card := ClubStories.card_for(GameState, CARD, p)
		for i in (card["options"] as Array).size():
			if str(card["options"][i]["key"]) == want[0]:
				ClubStories.apply_choice(GameState, card, i)
				var o: Dictionary = card["options"][i]
				_check(not (str(o["label"]) + str(o["detail"]) + str(o["result"])).contains("{"), "Every word is filled in: %s" % o)
				var why: Array = Opinion.reasons(GameState.relations, key).map(func(r): return str(r["why"]))
				_check((want[0] == "prove") != why.any(func(w): return w.begins_with("You told the papers") and not w.contains("{")),
						"What you said stays on his record in full: %s" % [why])
		var now := [Opinion.value(GameState.relations, key), ClubLife.morale(p), GameState.board_confidence(), int(p.get("xp", 0))]
		for i in range(4):
			_check(signi(int(now[i]) - int(was[i])) == want[i + 1], "%s: %s to %s" % [want[0], was, now])
		var lines := "\n".join(StoryEngine.stakes_lines(StoryDeck.by_id(StoryDeck.all(), CARD)["choices"][["back", "own", "prove"].find(want[0])]["effects"], card["facts"]))
		_check(lines.contains(StoryEngine.GAIN_MARK) and lines.contains(StoryEngine.COST_MARK), "%s states a gain and a cost: %s" % [want[0], lines])


func _test_found() -> void:
	_fresh()
	var s := _pick_star("found")
	_check(not s.is_empty() and str(s["star"]["club"]) == "FRE" and str(s["man"]["club"]) != "FRE", "A real pick of ours after a real pick of theirs: %s" % s)
	PassedOn.season_end(GameState)
	_check(_papers().size() == 1 and _papers()[0]["by"] == "bogan" and str(_papers()[0]["headline"]).ends_with("could have had %s" % s["star"]["name"]),
			"The papers have a go at the other club: %s" % [_papers()])
	_check(not GameState.my_list.any(func(p): return p.has(PassedOn.KEY)), "Nobody at your club has anything to ask")


func _test_not_your_draft() -> void:
	_fresh()
	_check(PassedOn.yours(GameState, 2027), "The draft you ran is yours")
	_check(not PassedOn.yours(GameState, 2020), "One from before your time isn't")
	_pick_star("missed")
	for e in GameState.honour_roll:
		e["my_club"] = "GEE"
	_check(PassedOn.stories(GameState).is_empty(), "Nor is one another coach ran at this club")
	_fresh()
	GameState.real_after_draft = true
	_check(not PassedOn.yours(GameState, GameDB.DATA_SEASON), "The real 2026 draft was over before you got the job")


## A save from before the book of classes: the book is made again from the players still in the game.
func _test_older_save() -> void:
	_fresh()
	GameState.draft_classes = {}
	DraftClasses.backfill(GameState)
	var s := _pick_star("missed")
	_check(not s.is_empty(), "An older save still knows who you took")
	PassedOn.season_end(GameState)
	_check(_papers().size() == 1, "And the papers can tell it")
