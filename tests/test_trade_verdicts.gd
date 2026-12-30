extends RefCounted
## Run by tests/run_trade_verdicts_tests.gd (suite "trade_verdicts").
## Who won your old trades (TradeVerdicts.gd, director 2026-12-31): a trade read
## back from how its players left, judged only on what they did for the clubs
## that got them, and told by the right journalist.

var _tree: SceneTree
var checks := 0
var failures: Array[String] = []

## Seeded: the career runs from SUITE_SEED.
const SUITE_SEED := 2027
const NAMES := {"FRE": "Fremantle", "GEE": "Geelong", "MEL": "Melbourne"}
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
	GameState.save_path = "user://test_trade_verdicts.save"
	GameState.settings_path = "user://test_trade_verdicts.cfg"
	GameState.delete_saved_career()
	_t("_test_trade_read_back")
	_t("_test_what_he_did_there")
	_t("_test_who_won")
	_t("_test_never_judged")
	_t("_test_words")
	_t("_test_filed_once")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Trade verdicts", self))
	for f in failures:
		print("  FAIL: " + f)


func _club(code: String) -> String:
	return str(NAMES.get(code, code))


func _who(id: String) -> String:
	return {"a": "Al Moss", "b": "Ben Reid", "c": "Cam Ott", "kid": "Joe Day"}.get(id, "")


## A player now at `ovr`, with a career so far.
func _man(id: String, club: String, ovr: int, games: int, aa := 0, age := 25.0) -> Dictionary:
	return {"id": id, "club": club, "age": age, "attr": _attrs(ovr), "career": {"games": games, "goals": 0},
			"honours": {"aa": aa, "bf": {}}}


## One flat number in every attribute that rates him `ovr`.
func _attrs(ovr: int) -> Dictionary:
	var a := {}
	for v in range(20, 260):
		for k in Rating.WEIGHTS["Midfielder"]:
			a[k] = v / 2.0
		if Rating.of_attrs(a, "Midfielder") >= ovr:
			break
	return a


## A trade: you (FRE) sent `gave` to Geelong for `got` after 2029. `then`: id -> numbers.
func _trade(gave: Array, got: Array, then: Dictionary) -> Dictionary:
	var s := {}
	for id in gave:
		if not str(id).begins_with("pick:"):
			Departures.add(s, id, 2029, "", "FRE", "traded", "GEE", {"coach": "you", "got": got.duplicate(),
					"with": gave.filter(func(x): return x != id), "then": then[id]})
	for id in got:
		if not str(id).begins_with("pick:"):
			Departures.add(s, id, 2029, "", "GEE", "traded", "FRE", {"coach": "coach_9", "buyer": "you", "got": gave.duplicate(),
					"with": got.filter(func(x): return x != id), "then": then[id]})
	return s


func _find(men: Array) -> Callable:
	return func(id): return men.filter(func(p): return p["id"] == id)[0] if men.any(func(p): return p["id"] == id) else {}


func _judge(s: Dictionary, men: Array, roll := []) -> Dictionary:
	var ts := TradeVerdicts.yours(s)
	return TradeVerdicts.judge(ts[0], s, roll, _find(men)) if ts.size() == 1 else {"bad": ts}


func _test_trade_read_back() -> void:
	var s := _trade(["a", "pick:2030:1:FRE#12"], ["b", "c"], {"a": [88, 100, 9, 1, 0], "b": [80, 40, 1, 0, 0], "c": [70, 3, 0, 0, 0]})
	Departures.add(s, "z", 2029, "", "MEL", "traded", "GEE", {"coach": "coach_1", "got": ["q"]})
	Departures.picks_used(s, {"2030:1:FRE": ["GEE", "kid", 13]})
	var ts := TradeVerdicts.yours(s)
	_check(ts.size() == 1 and ts[0]["us"] == "FRE" and ts[0]["them"] == "GEE" and ts[0]["y"] == 2029,
			"Three players' rows are one trade, and another club's isn't yours: %s" % [ts])
	_check((ts[0]["gave"] as Array).has("pick:2030:1:FRE#13=kid") and (ts[0]["got"] as Array).size() == 2,
			"The pick you gave says who it became: %s" % [ts[0]])
	_check(TradeVerdicts.trades(s).size() == 2, "Every club's trades can be read too")
	# Bought with a pick alone: the only row is his old club's.
	var t := _trade(["pick:2030:1:FRE#4"], ["b"], {"b": [85, 60, 0, 0, 0]})
	ts = TradeVerdicts.yours(t)
	_check(ts.size() == 1 and ts[0]["us"] == "FRE" and ts[0]["got"] == ["b"], "A player bought with a pick: %s" % [ts])


func _test_what_he_did_there() -> void:
	var s := _trade(["a"], ["b"], {"a": [80, 100, 50, 1, 0], "b": [80, 40, 0, 0, 0]})
	var roll := [{"year": 2029, "brownlow": [{"id": "a"}]}, {"year": 2031, "brownlow": [{"id": "a"}], "premier": "GEE", "premier_side": ["a"]},
			{"year": 2032, "premier": "GEE", "premier_side": ["a"]}]
	Departures.add(s, "a", 2031, "", "GEE", "traded", "MEL", {"got": ["x"], "then": [90, 144, 70, 3, 1]})
	var d := TradeVerdicts.did("a", "GEE", 2029, s, roll, _find([_man("a", "MEL", 95, 166, 4)]))
	_check(d["games"] == 44 and d["goals"] == 20 and d["aa"] == 2 and d["bf"] == 1 and d["now"] == 90 and d["left"]["to"] == "MEL",
			"What he did after he left them isn't theirs: %s" % d)
	_check(d["brownlow"] == [2031] and d["flags"] == [2031], "Nor is a medal from before the trade, or a flag after he left: %s" % d)
	d = TradeVerdicts.did("b", "FRE", 2029, s, roll, _find([_man("b", "FRE", 84, 100)]))
	_check(d["games"] == 60 and (d["left"] as Dictionary).is_empty() and d["then"] == 80 and d["now"] == 84, "Still there: %s" % d)
	_check(TradeVerdicts.did("pick:2030:2:GEE", "FRE", 2029, s, roll, _find([])).is_empty(), "A pick not used can't be judged")
	Departures.ended(s, "b", 2032, "", "FRE", "retired", "you", [78, 101, 0, 0, 0])
	d = TradeVerdicts.did("b", "FRE", 2029, s, roll, _find([]))
	_check(d["games"] == 61 and d["left"]["how"] == "retired", "Retired and gone from the game, his games there are still known: %s" % d)


func _test_who_won() -> void:
	var then := {"a": [85, 100, 0, 0, 0], "b": [85, 100, 0, 0, 0]}
	var cases := [
		["us", _man("a", "GEE", 72, 110), _man("b", "FRE", 90, 166, 2)],
		["them", _man("a", "GEE", 90, 166, 2), _man("b", "FRE", 72, 110)],
		["both", _man("a", "GEE", 88, 166), _man("b", "FRE", 88, 160)],
		["neither", _man("a", "GEE", 66, 106, 0, 33.0), _man("b", "FRE", 66, 104, 0, 33.0)],
	]
	for c in cases:
		var j := _judge(_trade(["a"], ["b"], then), [c[1], c[2]])
		_check(str(j.get("who", "")) == c[0], "Who won, want %s: %s" % [c[0], j])
	# The rule is the same whichever side you were on.
	var a := _judge(_trade(["a"], ["b"], then), [cases[0][1], cases[0][2]])
	var b := _judge(_trade(["b"], ["a"], then), [_man("a", "FRE", 72, 110), _man("b", "GEE", 90, 166, 2)])
	_check(a["who"] == "us" and b["who"] == "them" and is_equal_approx(a["size"], b["size"]), "Both clubs are judged alike")
	# His potential is never read.
	var kid := _man("a", "GEE", 72, 110)
	kid["potential"] = 99
	_check(_judge(_trade(["a"], ["b"], then), [kid, cases[0][2]])["sums"] == a["sums"], "Potential changes nothing")


func _test_never_judged() -> void:
	var small := _judge(_trade(["a"], ["b"], {"a": [70, 9, 0, 0, 0], "b": [66, 9, 0, 0, 0]}), [_man("a", "GEE", 74, 60), _man("b", "FRE", 64, 12)])
	_check(small.is_empty(), "A small trade isn't worth a story: %s" % small)
	var open := _trade(["a"], ["pick:2031:1:GEE"], {"a": [88, 9, 0, 0, 0]})
	_check(_judge(open, [_man("a", "GEE", 90, 60)]).is_empty(), "Nor is one with a first-rounder still to be used")
	var old := _trade(["a"], ["b"], {"a": [], "b": []})
	_check(_judge(old, [_man("a", "GEE", 90, 60), _man("b", "FRE", 64, 12)]).is_empty(), "A trade kept without the day's numbers is left alone")


func _test_words() -> void:
	var s := _trade(["a"], ["pick:2030:1:GEE", "b"], {"a": [88, 100, 0, 0, 0], "b": [70, 5, 0, 0, 0]})
	Departures.picks_used(s, {"2030:1:GEE": ["FRE", "kid", 9]})
	Departures.ended(s, "b", 2031, "", "FRE", "delisted", "you", [68, 14, 0, 0, 0])
	var j := _judge(s, [_man("a", "GEE", 91, 164, 2), _man("kid", "FRE", 70, 20)], [{"year": 2032, "premier": "GEE", "premier_side": ["a"]}])
	var w := TradeVerdicts.words(j, 2032, _who, _club)
	_check(w["headline"] == "Geelong won the Moss trade" and w["by"] == "muckraker", "Headline: %s" % w)
	_check(w["standfirst"] == "Gary Haddon, The Siren: \"Three years ago Fremantle sent Al Moss to Geelong for pick 9 (Joe Day) and Ben Reid. "
			+ "Moss has played 64 games, been All-Australian twice and won the 2032 flag. Day has played 20 games. "
			+ "Geelong won it, and it wasn't close.\" Rated then and now: Moss 88 and 91, Day 70.", "The story: %s" % w["standfirst"])
	var none := TradeVerdicts.record({"games": 0, "left": {}, "aa": 0, "flags": []}, "Reid")
	_check(none == "Reid hasn't played a game.", none)
	none = TradeVerdicts.record({"games": 0, "left": {"how": "delisted"}, "aa": 0, "flags": []}, "Reid")
	_check(none == "Reid never played a game there and was delisted.", none)
	_check(TradeVerdicts.record({"games": 9, "left": {"how": "delisted"}, "aa": 0, "flags": []}, "Reid")
			== "Reid played nine games before he was delisted.", "Let go after nine games")
	_check(TradeVerdicts.record({"games": 50, "left": {}, "aa": 1, "flags": [], "age": 21, "now": 86}, "Day")
			== "Day has played 50 games and been All-Australian, and he's only 21.", "A young star has his age told")
	for who in TradeVerdicts.WRITER:
		_check(MediaConference.JOURNALISTS.has(TradeVerdicts.WRITER[who]), "A real journalist writes %s" % who)


## A real trade of yours in a real off-season, judged three seasons on: once, on the news page, and
## still told after a save. No match is played here: the seasons since are made up on the players.
func _test_filed_once() -> void:
	GameState.reset()
	GameState.start_season("MEL", GameDB.club_list("MEL"))
	GameState.tutorials = false
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.open_offseason()
	var star: Dictionary = {}
	for p in GameState.my_list:
		if star.is_empty() or int(Rating.ovr(p)) > int(Rating.ovr(star)):
			star = p
	var club := "GEE"
	var theirs: Array = GameState.season.lists[club]
	var back: Dictionary = theirs[theirs.size() - 1]
	for p in theirs:
		if int(Rating.ovr(p)) < int(Rating.ovr(back)):
			back = p
	# Straight to the swap: whether they'd accept it is another suite's business.
	GameState._execute_trade("MEL", club, [star], [back])
	var kept := Departures.last_from(GameState.career_facts, str(star["id"]), "MEL")
	_check(kept["then"] == GameState.numbers_now(star) and int((kept["then"] as Array)[0]) == int(Rating.ovr(star)),
			"The day's numbers are kept with the trade: %s" % kept)
	_check(Departures.last_from(GameState.career_facts, str(back["id"]), club)["buyer"] == Departures.YOU, "And that you made it")
	var before: int = GameState.news.size()
	GameState._trade_verdict_news()
	_check(GameState.news.size() == before, "Nobody judges it on the day")
	GameState.season_year = int(GameState.season_year) + TradeVerdicts.AFTER
	star["career"]["games"] = int(star["career"]["games"]) + 66
	GameState.board["confidence"] = 60
	GameState.board["why"] = "Goal met."
	GameState._trade_verdict_news()
	_check(GameState.board_confidence() == 57 and GameState.board_why().begins_with("Goal met. Gary Haddon")
			and GameState.board_why().ends_with("The board's confidence in you drops 3%."),
			"The board reads it, and says so: %d, %s" % [GameState.board_confidence(), GameState.board_why()])
	var item: Dictionary = GameState.news[0]
	_check(GameState.news.size() == before + 1 and item["kind"] == "trade_verdict" and item["by"] == "muckraker"
			and str(item["standfirst"]).contains("has played 66 games"), "Three seasons on it is judged: %s" % item)
	var st := NewsFront.story(item, "MEL")
	_check(st["mine"] and st["headline"] == item["headline"] and int(st["weight"]) > 80 and int(st["weight"]) < 90,
			"It sits under the Brownlow and over the other awards: %s" % st)
	_check(GameState.save_career() and GameState.load_career(), "The career saves")
	GameState._trade_verdict_news()
	_check(GameState.news.size() == before + 1 and GameState.board_confidence() == 57, "And it is told once")
	# At another club by then: still your story, but not your new board's business.
	(GameState.milestone_log["told"] as Dictionary).clear()
	GameState.my_club = "FRE"
	GameState._trade_verdict_news()
	_check(GameState.news.size() == before + 2 and GameState.board_confidence() == 57
			and not str(GameState.news[0]["standfirst"]).contains("board"), "A new club's board doesn't mind")
	GameState.my_club = "MEL"
	for c in [["us", 3, "rises 3%"], ["them", -3, "drops 3%"], ["both", 0, ""], ["neither", 0, ""]]:
		var move := TradeVerdicts.board_move({"who": c[0]})
		_check(move == c[1] and (TradeVerdicts.board_line(move) == "" if c[2] == "" else TradeVerdicts.board_line(move).contains(c[2])),
				"The board when %s won: %d" % [c[0], move])
