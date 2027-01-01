extends RefCounted
## Run by tests/run_player_books_tests.gd (suite "player_books").
## Retired players' books about the coach they had (PlayerBooks.gd, director 2027-01-01): what is kept
## when it happens, who has a book in him, its tone, what it may say of an invented man and of a real one,
## when it comes out, what his mates make of it, the card after a bitter one, a rival coach's, and a save.
## Nothing here is played: each career is staged.

var _tree: SceneTree
var checks := 0
var failures: Array[String] = []

const SUITE_SEED := 2031
const CLUB := "FRE"
const RIVAL := "GEE"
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
	GameState.save_path = "user://test_player_books.save"
	GameState.settings_path = "user://test_player_books.cfg"
	GameState.delete_saved_career()
	_t("_test_reasons")
	GameState.reset()
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	GameState.tutorials = false
	_t("_test_kept")
	_t("_test_who")
	_t("_test_words_invented")
	_t("_test_words_real")
	_t("_test_when")
	_t("_test_mates_and_card")
	_t("_test_group_card")
	_t("_test_rival")
	_t("_test_save")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Player books", self))
	for f in failures:
		print("  FAIL: " + f)


# ---------------------------------------------------------------------------
# Staging
# ---------------------------------------------------------------------------

func _clear() -> void:
	GameState.player_books = {}
	GameState.news = []
	GameState.week_events = []


## Seasons `from` to `to` on the honour roll with you at CLUB; `flags` are the years it won with `side`.
func _roll(from: int, to: int, flags := [], side := []) -> void:
	GameState.honour_roll = []
	for y in range(from, to + 1):
		GameState.honour_roll.append({"year": y, "my_club": CLUB, "premier": CLUB if flags.has(y) else "SYD",
				"premier_side": side if flags.has(y) else []})
	GameState.season_year = to


## A man who played `games` for `club` from `from` to `to`, `goals` of them goals. Invented unless `real`.
func _man(id: String, name: String, club: String, from: int, to: int, games: int, goals := 60, real := false) -> Dictionary:
	GameState.career_facts.erase(id)
	GameState.relations.erase(Opinion.player_key(id))
	GameState.departed_names[id] = {"real_name": name if real else "", "generic_name": name,
			"first": name.get_slice(" ", 0), "last": name.get_slice(" ", 1)}
	return {"id": id, "generated": not real, "name": name, "generic_name": name, "first": name.get_slice(" ", 0), "last": name.get_slice(" ", 1),
			"club": club, "career": {"games": games, "goals": goals, "stints": [[club, from, to, games, goals]], "through": to, "unknown": []}}


func _felt(p: Dictionary, trust: int, why := "You took the armband off him", year := 2030) -> void:
	GameState.relations[Opinion.player_key(str(p["id"]))] = {"t": trust, "log": [{"y": year, "w": "Round 4", "d": signi(trust) * 16, "o": signi(trust) * 8, "why": why}]}


func _shelf(id: String) -> Dictionary:
	return PlayerBooks.store(GameState)["shelf"].get(id, {})


func _book(more := {}) -> Dictionary:
	var b := {"id": "pb_x", "real": false, "end": 2031, "out": 2033, "coach": "you", "club": CLUB, "games": 140, "flags": [], "feel": 50,
			"marks": [], "gone": [], "finals": [], "total": 160, "goals": 80, "whole": true, "clubs": 1, "hurt": ["", 0], "no_flag": false, "mates": []}
	b.merge(more, true)
	return b


func _clean(text: String, what: String) -> void:
	_check(CopyRules.check(text).is_empty(), "%s keeps the copy rules: %s" % [what, text])
	_check(not text.contains("{") and not text.contains("%") and not text.contains("  "), "%s is filled in: %s" % [what, text])


# ---------------------------------------------------------------------------
# The tests
# ---------------------------------------------------------------------------

## Every reason a book can tell is one the game still writes, and both ways of telling it read cleanly.
func _test_reasons() -> void:
	var written := ""
	for path in ["res://scripts/state/GameState.gd", "res://scripts/state/PlayerCalls.gd", "res://scripts/sim/Promises.gd", "res://data/arcs/coach_arcs.json"]:
		written += FileAccess.get_file_as_string(path)
	for t in StoryDeck.all():
		written += JSON.stringify(t)
	for why in PlayerBooks.WROTE:
		_check(written.contains(why), "The game still writes: %s" % why)
		_check(str(PlayerBooks.WROTE[why]).contains("{y}") or why == "You held his debut back so his family could be there", "It says when: %s" % why)
		_clean(PlayerBooks._wrote(why, 2031), why)
		_check(PlayerBooks.told(why, "Mabey").contains("Mabey"), "A real man's version names him: %s" % PlayerBooks.told(why, "Mabey"))
		_check(not PlayerBooks.told(why, "Mabey").contains(" when "), "It follows a \"when\", so it has none of its own: %s" % PlayerBooks.told(why, "Mabey"))
	for k in PlayerBooks.TITLES:
		for title in PlayerBooks.TITLES[k]:
			_clean(str(title).replace("{pick}", "58"), "A title")


## What fades is kept when it happens: a final a regular was left out of, and a card that moved him.
func _test_kept() -> void:
	_clear()
	_roll(2026, 2031)
	var p := _man("pb_kept", "Lachie Brandt", CLUB, 2026, 2031, 130)
	GameState.season_tally["pb_kept"] = {"games": 4}
	PlayerBooks.left_out_of_final(GameState, p, CLUB, "Grand Final", false)
	_check(PlayerBooks.store(GameState)["kept"].is_empty(), "A man who hardly played that season keeps nothing")
	GameState.season_tally["pb_kept"] = {"games": 20}
	for y in [2028, 2029, 2030, 2031]:
		GameState.season_year = y
		PlayerBooks.left_out_of_final(GameState, p, CLUB, "Grand Final", false)
	var k: Dictionary = PlayerBooks.store(GameState)["kept"]["pb_kept"]
	_check((k["finals"] as Array).size() == PlayerBooks.KEEP and int(k["finals"][-1][0]) == 2031 and str(k["finals"][-1][2]) == "you", "The last finals are kept: %s" % [k])
	PlayerBooks.deed(GameState, p, 6, "You gave him his chance", "Round 3")
	PlayerBooks.deed(GameState, p, 10, "You made the tea", "Round 3")
	_check(not k.has("deeds"), "A small move and a reason no book can tell are not kept")
	for d in [8, -10, 12, 8]:
		PlayerBooks.deed(GameState, p, d, "You gave him his chance", "Round 3")
	_check((k["deeds"] as Array).map(func(r): return int(r[0])) == [12, -10, 8], "The biggest are kept: %s" % [k["deeds"]])
	GameState.season_tally.erase("pb_kept")


## Who has a book in him, and its tone.
func _test_who() -> void:
	_clear()
	_roll(2026, 2031, [2029], ["pb_flag"])
	var short := _man("pb_short", "Sam Short", CLUB, 2029, 2031, 50)
	PlayerBooks.leave(GameState, short)
	_check(_shelf("pb_short").is_empty(), "Fifty games and no flag: no book")
	var flag := _man("pb_flag", "Toby Raines", CLUB, 2028, 2031, 60)
	_felt(flag, 50, "You gave him the final he'd missed")
	PlayerBooks.leave(GameState, flag)
	var b := _shelf("pb_flag")
	_check(not b.is_empty() and b["flags"] == [2029] and PlayerBooks.tone(b) == "kind", "A flag together is enough: %s" % [b])
	_check(int(b.get("out", 0)) >= 2031 + PlayerBooks.FIRST and int(b.get("out", 0)) <= 2031 + PlayerBooks.LAST, "It comes out two to five years on: %s" % b.get("out"))
	var sore := _man("pb_sore", "Lachie Brandt", CLUB, 2020, 2031, 200)
	_felt(sore, -40)
	PlayerBooks.leave(GameState, sore)
	b = _shelf("pb_sore")
	_check(PlayerBooks.tone(b) == "bitter" and int(b["games"]) == 100, "Only the games under you count, 6 of his 12 seasons: %s" % [b])
	var level := _man("pb_level", "Mitch Sorrell", CLUB, 2026, 2031, 120, 3)
	PlayerBooks.leave(GameState, level)
	_check(PlayerBooks.tone(_shelf("pb_level")) == "funny", "No strong feeling: a funny one")
	var cold := _man("pb_cold", "Ned Cold", CLUB, 2026, 2031, 120)
	GameState.relations[Opinion.player_key("pb_cold")] = {"t": -60}
	PlayerBooks.leave(GameState, cold)
	_check(PlayerBooks.tone(_shelf("pb_cold")) == "funny", "Nothing on record against you: never a bitter one")
	# One who fell out with you seldom gets to a hundred games: fifty are enough for him.
	var half := _man("pb_half", "Jed Half", CLUB, 2029, 2031, 50)
	_felt(half, -40)
	PlayerBooks.leave(GameState, half)
	_check(PlayerBooks.tone(_shelf("pb_half")) == "bitter", "Fifty games and a grievance: a bitter one")
	# One you traded, who finished somewhere else: his book is still about you.
	var gone := _man("pb_gone", "Jai Pope", RIVAL, 2026, 2031, 150)
	gone["career"]["stints"] = [[CLUB, 2026, 2030, 120, 40], [RIVAL, 2031, 2031, 20, 5]]
	Departures.add(GameState.career_facts, "pb_gone", 2030, "", CLUB, "traded", RIVAL, {"coach": "you", "view": {"o": 30, "you": true, "marks": []}})
	PlayerBooks.leave(GameState, gone)
	b = _shelf("pb_gone")
	_check(PlayerBooks.tone(b) == "bitter" and b["gone"] == ["traded", 2030, RIVAL], "Traded by you, and he minds: %s" % [b])
	# One who asked to go has no complaint about being traded.
	var asked := _man("pb_asked", "Kye Lowe", RIVAL, 2026, 2031, 150)
	asked["career"]["stints"] = gone["career"]["stints"]
	Departures.add(GameState.career_facts, "pb_asked", 2030, "", CLUB, "traded", RIVAL, {"coach": "you", "asked": "home", "view": {"o": 30, "you": true}})
	PlayerBooks.leave(GameState, asked)
	_check(PlayerBooks.tone(_shelf("pb_asked")) == "funny", "He asked for the trade himself")


## An invented player in his own words.
func _test_words_invented() -> void:
	_clear()
	GameState.season_year = 2034
	_man("pb_x", "Lachie Brandt", CLUB, 2026, 2031, 160)
	var hurt := [[2030, "Grand Final", "you", false]]
	var w := PlayerBooks.words(GameState, _book({"feel": 20, "finals": hurt}))
	_check(w["headline"] == "Lachie Brandt has a go at you in his new book", w["headline"])
	_check(str(w["standfirst"]).contains("Brandt writes: \"I was fit for the 2030 Grand Final, and my coach left me out of the side. We lost."), w["standfirst"])
	w = PlayerBooks.words(GameState, _book({"feel": 20, "finals": [[2030, "Grand Final", "you", true]]}))
	_check(str(w["standfirst"]).contains("The boys won it without me."), w["standfirst"])
	w = PlayerBooks.words(GameState, _book({"feel": 80, "pick": [58, 2028], "flags": [2030], "marks": [[10, "You kept him in when the papers wanted him out", 2029, "Round 4"]]}))
	_check(w["headline"] == "Lachie Brandt thanks you in his new book", w["headline"])
	_check(str(w["standfirst"]).contains("In the 2028 draft, 57 blokes were picked before me. In 2029 the papers wanted me dropped, and my coach kept picking me. My coach and I won the 2030 flag together."), w["standfirst"])
	for g in [0, 1, 3]:
		w = PlayerBooks.words(GameState, _book({"goals": g, "total": 214}))
		_check(str(w["standfirst"]).contains(["I kicked no goals at all in those 214 games.", "I kicked one goal in those 214 games.", "I kicked three goals in those 214 games."][[0, 1, 3].find(g)]), w["standfirst"])
	var kinds := [{"hurt": ["hamstring", 5]}, {"clubs": 3}, {"no_flag": true}, {}]
	for i in kinds.size():
		_check(PlayerBooks.joke_kind(_book(kinds[i])) == ["hurt", "clubs", "no_flag", "games"][i], "The joke his career tells: %s" % [kinds[i]])
	# Every reason, every joke, every ending reads cleanly.
	for why in PlayerBooks.WROTE:
		for feel in [20, 80]:
			var b := _book({"feel": feel, "marks": [[-10 if feel == 20 else 10, why, 2030, "Round 4"]]})
			_clean(str(PlayerBooks.words(GameState, b, true)["standfirst"]), why)
	for m in kinds:
		_clean(str(PlayerBooks.words(GameState, _book(m), true)["standfirst"]), "A joke")
	for how in ["traded", "delisted"]:
		_clean(str(PlayerBooks.words(GameState, _book({"feel": 20, "gone": [how, 2030, RIVAL]}), true)["standfirst"]), how)
	# The endings and titles take turns.
	_clear()
	var said := {}
	for i in PlayerBooks.LAST_BITTER.size():
		var s := str(PlayerBooks.words(GameState, _book({"id": "pb_%d" % i, "feel": 20, "finals": hurt}), true)["standfirst"])
		said[s.get_slice("We lost. ", 1)] = true
	_check(said.size() == PlayerBooks.LAST_BITTER.size(), "No ending twice until all have been read: %s" % [said.keys()])


## A real player: never quoted, no title, no family, only the record.
func _test_words_real() -> void:
	_clear()
	GameState.season_year = 2034
	_man("pb_x", "Patrick Cripps", CLUB, 2026, 2031, 160, 60, true)
	var cases := [
		[{"feel": 20, "finals": [[2030, "Grand Final", "you", false]], "gone": ["traded", 2031, RIVAL]},
				"The book covers the 2030 Grand Final, when you left Cripps out of the side. It also covers 2031, when you traded Cripps to Geelong."],
		[{"feel": 20, "marks": [[-16, "You took the armband off him", 2029, "Round 2"]]}, "The book covers 2029, when you took the captaincy off Cripps."],
		[{"feel": 80, "flags": [2029, 2030]}, "The book covers the 2029 and 2030 flags that Cripps won with you."],
		[{"feel": 80, "pick": [58, 2027]}, "The book covers the 2027 draft, when 57 players were picked before Cripps."],
		[{"feel": 80, "flags": [2029], "flag_told": true, "marks": [[10, "You backed him over his coach", 2030, "Round 4"]]}, "The book covers 2030, when you backed Cripps in an argument with his line coach."],
		[{"feel": 80, "flags": [2029], "flag_told": true}, "The book covers the 2029 flag that Cripps won with you."],
		[{"goals": 2}, "The book covers all 160 of Cripps' games and both of Cripps' goals."],
		[{"goals": 3}, "The book covers all 160 of Cripps' games and all three of Cripps' goals."],
		[{"goals": 0}, "The book covers all 160 of Cripps' games. Cripps never kicked a goal, so that chapter is short."],
		[{"no_flag": true}, "The book covers Cripps' 160 games. It doesn't have a chapter on winning a flag."],
		[{"hurt": ["hamstring", 5]}, "The book covers Cripps' 160 games and the five times Cripps hurt his hamstring."]]
	for c in cases:
		var b := _book(c[0])
		b["real"] = true
		var w := PlayerBooks.words(GameState, b)
		_check(w["standfirst"] == c[1], w["standfirst"])
		_check(not str(w["standfirst"]).contains("\"") and not str(w["headline"]).contains("\"") and not str(w["headline"]).contains("has a go")
				and not str(w["headline"]).contains("thanks"), "No quote and no feeling put on a real man: %s" % [w])
		_clean(w["standfirst"], "A real man's book")
	# His family stays out of it, whatever is on record.
	for why in ["You asked him to play while his dad was in hospital", "You asked him to play the week his first child was born"]:
		var b := _book({"real": true, "feel": 20, "marks": [[-10, why, 2030, "Round 4"]]})
		_check(PlayerBooks.tone(b) == "", "Nothing to be bitter about in print: %s" % why)
	for why in ["You told him to be there for the birth", "You let him be best man at his brother's wedding"]:
		var b := _book({"real": true, "feel": 80, "marks": [[10, why, 2030, "Round 4"]]})
		_check(PlayerBooks.tone(b) == "", "Left out: %s" % why)


## When: not early, never two about you within REST seasons, a different kind next time, never too late.
func _test_when() -> void:
	_clear()
	_roll(2026, 2031)
	GameState.season_year = 2032
	var st := PlayerBooks.store(GameState)
	for r in [["pb_a", 20, 2033], ["pb_b", 20, 2033], ["pb_c", 80, 2033], ["pb_d", 20, 2036]]:
		_man(r[0], "Alf %s" % str(r[0]).right(1).to_upper(), CLUB, 2026, 2031, 160)
		st["shelf"][r[0]] = _book({"id": r[0], "feel": r[1], "out": r[2], "finals": [[2030, "Grand Final", "you", false]], "marks": [[10, "You gave him his chance", 2029, "Round 1"]]})
	PlayerBooks.open(GameState)
	_check(_mine().is_empty(), "None before its year")
	GameState.season_year = 2033
	PlayerBooks.open(GameState)
	_check(_mine().size() == 1 and str(st["last"]["you"][1]) == "bitter", "One book about you: %s" % [st["last"]])
	for y in [2034, 2035]:
		GameState.season_year = y
		PlayerBooks.open(GameState)
	_check(_mine().size() == 1, "And no other for three seasons")
	GameState.season_year = 2036
	PlayerBooks.open(GameState)
	_check(_mine().size() == 2 and str(st["last"]["you"][1]) == "kind", "Then a different kind first: %s" % [st["last"]])
	GameState.season_year = 2037
	PlayerBooks.open(GameState)
	_check((st["shelf"] as Dictionary).is_empty(), "One nobody published in five years never comes out: %s" % [st["shelf"].keys()])


func _mine() -> Array:
	return GameState.news.filter(func(n): return str(n["kind"]) == PlayerBooks.NEWS_KIND and bool(n["mine"]))


## His mates at your club read it, and the card after a bitter one.
func _test_mates_and_card() -> void:
	for choice in [0, 1, 2]:
		_clear()
		GameState.season_year = 2034
		_man("pb_x", "Lachie Brandt", CLUB, 2026, 2031, 160)
		var mate: Dictionary = GameState.my_list[0]
		var key := Opinion.player_key(str(mate["id"]))
		GameState.relations.erase(key)
		PlayerBooks.store(GameState)["shelf"]["pb_x"] = _book({"feel": 20, "finals": [[2030, "Grand Final", "you", false]], "mates": [str(mate["id"])]})
		GameState.preseason = {}
		PlayerBooks.open(GameState)
		var name := GameDB.player_display_name(mate)
		_check(Opinion.coach_opinion(GameState.relations, key, true) == 47, "He thinks a bit less of you: %d" % Opinion.coach_opinion(GameState.relations, key, true))
		_check(str(_mine()[0]["standfirst"]).ends_with("%s, who used to play with Brandt, thinks a bit less of you now." % name), _mine()[0]["standfirst"])
		GameState.week_events = [{"tid": "other", "resolved": false}]
		GameState._preseason_opener()
		var card: Dictionary = GameState.week_events[0]
		_check(str(card["tid"]) == PlayerBooks.TID and bool(GameState.preseason.get("story_pending", false)) and GameState.preseason.has("round1"), "The card waits in the pre-season")
		_check(card["text"] == "Lachie Brandt has a go at you in his new book. The book covers the 2030 Grand Final, when you left Brandt out of the side. Gary Haddon from The Siren asks what you have to say about it.", card["text"])
		for o in card["options"]:
			for e in o["effects"]:
				_clean(str(e["text"]), "An answer")
		var was := [Promises.respect(GameState), Promises.authority(GameState)]
		var out := GameState.resolve_card(0, choice)
		_clean(out, "What happened")
		_check(Opinion.coach_opinion(GameState.relations, key, true) == [53, 43, 47][choice], "What he thinks after answer %d: %d" % [choice, Opinion.coach_opinion(GameState.relations, key, true)])
		_check([Promises.respect(GameState) - int(was[0]), Promises.authority(GameState) - int(was[1])] == [[0, -2], [0, 2], [0, 0]][choice], "Your standing after answer %d" % choice)
		_check(PlayerBooks.card(GameState).is_empty(), "Asked once")
	# A kind one has no card, and lifts him.
	_clear()
	var fan: Dictionary = GameState.my_list[1]
	GameState.relations.erase(Opinion.player_key(str(fan["id"])))
	PlayerBooks.store(GameState)["shelf"]["pb_x"] = _book({"feel": 80, "mates": [str(fan["id"])]})
	PlayerBooks.open(GameState)
	_check(Opinion.coach_opinion(GameState.relations, Opinion.player_key(str(fan["id"])), true) == 53 and PlayerBooks.card(GameState).is_empty(), "A kind book lifts his mate and asks nothing")


## With none of his mates left, the whole group judges the answer.
func _test_group_card() -> void:
	for choice in [0, 1]:
		_clear()
		PlayerBooks.store(GameState)["shelf"]["pb_x"] = _book({"feel": 20, "real": true, "marks": [[-16, "You took the armband off him", 2029, "Round 2"]]})
		PlayerBooks.open(GameState)
		GameState.week_events = [PlayerBooks.card(GameState)]
		_check(str(GameState.week_events[0]["text"]).begins_with("Lachie Brandt has written a book about playing for you. The book covers 2029, when you took the captaincy off Brandt."), GameState.week_events[0]["text"])
		var was := [Promises.respect(GameState), Promises.authority(GameState)]
		GameState.resolve_card(0, choice)
		_check([Promises.respect(GameState) - int(was[0]), Promises.authority(GameState) - int(was[1])] == [[2, -2], [-2, 2]][choice], "Respect moves instead: %d" % choice)


## A rival coach by the same rules: his player's book, his mates, his answer, and the biggest makes the news.
func _test_rival() -> void:
	_clear()
	GameState.season_year = 2034
	var cid := str(Coaches.staff(GameState.coaches, RIVAL).get("SC", ""))
	_check(PlayerBooks.coached_by(GameState, RIVAL, 2034) == cid and cid != "", "Who coaches them is on record")
	var mate: Dictionary = GameState.season.lists[RIVAL][0]
	var key := Opinion.player_key(str(mate["id"]))
	GameState.relations.erase(key)
	_man("pb_x", "Lachie Brandt", RIVAL, 2026, 2031, 160)
	_man("pb_y", "Alf Small", "SYD", 2026, 2031, 160)
	var st := PlayerBooks.store(GameState)
	st["shelf"]["pb_x"] = _book({"coach": cid, "club": RIVAL, "feel": 20, "finals": [[2030, "Grand Final", cid, false]], "mates": [str(mate["id"])]})
	st["shelf"]["pb_y"] = _book({"id": "pb_y", "coach": str(Coaches.staff(GameState.coaches, "SYD")["SC"]), "club": "SYD"})
	PlayerBooks.open(GameState)
	var said := GameState.news.filter(func(n): return str(n["kind"]) == PlayerBooks.NEWS_KIND)
	var coach := GameDB.player_display_name(GameState.coaches[cid])
	_check(said.size() == 1 and str(said[0]["headline"]) == "Lachie Brandt has a go at %s in his new book" % coach, "The biggest one makes the news: %s" % [said])
	_check((st["last"] as Dictionary).size() == 2 and (st["card"] as Dictionary).is_empty(), "Both came out, and neither is yours to answer")
	var felt := Opinion.coach_opinion(GameState.relations, key, false)
	_check(felt in [47, 53, 43], "His mate judges the rival coach the same way: %d" % felt)
	_check(NewsFront.story(said[0], CLUB)["mine"] == false and NewsFront.story(said[0], CLUB)["headline"] == said[0]["headline"], "The front page reads it")
	# The real man's version names the coach.
	var b := _book({"real": true, "coach": cid, "feel": 20, "finals": [[2030, "Grand Final", cid, false]]})
	_check(PlayerBooks.words(GameState, b)["standfirst"] == "The book covers the 2030 Grand Final, when %s left Brandt out of the side." % coach, PlayerBooks.words(GameState, b)["standfirst"])


## Through a save, and a save from before there were books.
func _test_save() -> void:
	_clear()
	GameState.season_year = 2034
	_man("pb_x", "Lachie Brandt", CLUB, 2026, 2031, 160)
	var st := PlayerBooks.store(GameState)
	st["shelf"]["pb_x"] = _book({"feel": 20, "out": 2036, "finals": [[2030, "Grand Final", "you", false]]})
	st["last"]["you"] = [2033, "kind"]
	var kept := JSON.stringify(st)
	GameState.save_career()
	GameState.player_books = {}
	_check(GameState.load_career() and JSON.stringify(PlayerBooks.store(GameState)) == kept, "The books come back from a save")
	GameState.player_books = {}
	PlayerBooks.open(GameState)
	_check(GameState.news.filter(func(n): return str(n["kind"]) == PlayerBooks.NEWS_KIND).is_empty(), "A save without any opens a pre-season as before")
