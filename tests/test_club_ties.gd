extends RefCounted
## Run by tests/run_club_ties_tests.gd (suite "club_ties").
## What each club thinks of the coaches it trades with (ClubTies.gd, director 2026-12-31): a fair
## trade makes it like you, a generous one earns a favour later, and a club you walked out on
## wants more until it gets over it.

var _tree: SceneTree
var checks := 0
var failures: Array[String] = []

## Seeded: the career runs from SUITE_SEED.
const SUITE_SEED := 2031
const ME := "MEL"
const THEM := "GEE"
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
	GameState.save_path = "user://test_club_ties.save"
	GameState.settings_path = "user://test_club_ties.cfg"
	GameState.delete_saved_career()
	_open()
	_t("_test_fade")
	_t("_test_new_faces")
	_t("_test_fair_trade")
	_t("_test_rung_behind")
	_t("_test_gift")
	_t("_test_favour")
	_t("_test_grudge")
	_t("_test_price_list_holds")
	_t("_test_rivals")
	_t("_test_words")
	_t("_test_save")
	_t("_test_walk_out")
	_t("_test_his_season_was_not_yours")
	_t("_test_same_hope_one_line")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Club ties", self))
	for f in failures:
		print("  FAIL: " + f)


## A career with the trade period open and no match played.
func _open() -> void:
	GameState.reset()
	GameState.start_season(ME, GameDB.club_list(ME))
	GameState.tutorials = false
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.open_offseason()
	GameState.club_ties = {}


func _mark(club: String, k: String, y: int, v: float, more := {}) -> Dictionary:
	var m := {"k": k, "y": y, "v": v, "club": ME, "got": ["Al Moss"], "gave": ["Ben Reid"]}
	m.merge(more, true)
	ClubTies._add(GameState, club, ClubTies.YOU, m)
	return m


func _year() -> int:
	return int(GameState.season_year)


## Players of `club` a deal can be done for, worst first.
func _men(club: String) -> Array:
	var out: Array = (GameState.season.lists[club] as Array).filter(func(p):
		return str(GameState._trade_assets([str(p["id"])], club)["error"]) == "" and not GameState.trade_requests.has(str(p["id"])))
	out.sort_custom(func(a, b): return int(Rating.ovr(a)) < int(Rating.ovr(b)))
	return out


## Every deal of one or two of yours for one of theirs, as they'd answer it: [[mine, theirs, verdict], ...].
func _deals() -> Array:
	var ours := []
	for pk in GameState.club_picks(ME):
		ours.append(str(pk["id"]))
	for p in _men(ME).slice(8, 26):
		ours.append(str(p["id"]))
	var out := []
	for p in _men(THEM).slice(10, 34):
		for id in ours:
			out.append([[id], [str(p["id"])], GameState.evaluate_trade(THEM, [id], [str(p["id"])])])
	return out


func _test_fade() -> void:
	var y := _year()
	_mark(THEM, "fair", y, 20.0)
	_check(is_equal_approx(ClubTies.score(GameState, THEM, ClubTies.YOU), 20.0) and ClubTies.band(GameState, THEM, ClubTies.YOU) == "likes",
			"A fair trade makes a club like you")
	var seen := []
	for k in range(1, 6):
		GameState.season_year = y + k
		seen.append(ClubTies.score(GameState, THEM, ClubTies.YOU))
	GameState.season_year = y
	_check(seen.map(func(v): return roundi(v)) == [16, 12, 8, 4, 0], "It fades the same amount each year, to nothing: %s" % [seen])
	_mark(THEM, "left", y, -200.0)
	_check(ClubTies.score(GameState, THEM, ClubTies.YOU) == -100.0, "It never goes past the end of the scale")
	GameState.club_ties = {}


func _test_new_faces() -> void:
	var y := _year()
	ClubTies.new_offseason(GameState)
	_mark(THEM, "left", y - 1, -60.0)
	_mark(THEM, "fair", y - 1, 20.0)
	_mark("COL", "left", y - 1, -60.0)
	_mark(THEM, "fair", y - 5, 20.0)
	GameState.club_ties["office"][THEM][1] = "someone else"
	ClubTies.new_offseason(GameState)
	var left := ClubTies.marks(GameState, THEM, ClubTies.YOU)
	_check(left.size() == 2 and float(left[0]["v"]) == -30.0 and float(left[1]["v"]) == 20.0,
			"A new list manager halves the grudge, keeps the good, and what has faded is gone: %s" % [left])
	_check(float(ClubTies.marks(GameState, "COL", ClubTies.YOU)[0]["v"]) == -60.0, "A club with the same two people keeps its grudge")
	ClubTies.new_offseason(GameState)
	_check(float(ClubTies.marks(GameState, THEM, ClubTies.YOU)[0]["v"]) == -30.0, "It halves once for each change")
	_mark("SYD", "left", y, -60.0)
	GameState.club_ties["office"]["SYD"][0] = ""
	ClubTies.new_offseason(GameState)
	_check(float(ClubTies.marks(GameState, "SYD", ClubTies.YOU)[0]["v"]) == -60.0, "The coach who replaces you doesn't cool this year's anger")
	GameState.club_ties = {}


func _test_fair_trade() -> void:
	var usual := float(GameState.difficulty_rules()["trade_margin"])
	var even := []   # deals they turn down only for being even
	var deals := _deals()
	for d in deals:
		var v: Dictionary = d[2]
		if not bool(v["ok"]) and v.has("in") and ClubTies.OVER_VALUE.has(str(v["code"])) and float(v["in"]) >= float(v["out"]):
			even.append(d)
	_check(usual > 0.0 and not even.is_empty(), "A club with no view of you turns down some even trades: %d of %d" % [even.size(), deals.size()])
	_mark(THEM, "fair", _year(), 20.0)
	var took := even.filter(func(d): return bool(GameState.evaluate_trade(THEM, d[0], d[1])["ok"]))
	_check(not took.is_empty(), "One that likes you takes an even trade: %d of %d" % [took.size(), even.size()])
	_check(took.all(func(d): return str(GameState.evaluate_trade(THEM, d[0], d[1])["code"]) == "trade_accept"), "And it isn't a favour")
	_check(deals.all(func(d): return not bool(d[2]["ok"]) or bool(GameState.evaluate_trade(THEM, d[0], d[1])["ok"])),
			"It takes everything it took before")
	GameState.club_ties = {}


## The first deal they'd take where they come out ahead by at least `least` times what they give and under `most`.
func _deal(least: float, most: float) -> Array:
	for d in _deals():
		var v: Dictionary = d[2]
		if bool(v["ok"]) and float(v["in"]) >= float(v["out"]) * least and float(v["in"]) < float(v["out"]) * most:
			return d
	return []


## A club that finds out you rang its player behind its back likes you less, and so does one a rival rings behind.
func _test_rung_behind() -> void:
	GameState.club_ties = {}
	GameState.raids = {}
	var y := _year()
	ClubTies.rang(GameState, THEM, ME, "Al Moss")
	_check(ClubTies.band(GameState, THEM, ClubTies.YOU) == "sour", "A club with no view of you is unhappy with you")
	_check(ClubTies.stance(GameState, THEM, ME)["ask"] == ClubTies.SOUR_ASK, "and wants more in a trade")
	_check(ClubTies.trade_line(GameState, THEM) == "You rang Al Moss in %d without telling Geelong. Geelong are unhappy with you, and want more from us than they would from another club." % y,
			ClubTies.trade_line(GameState, THEM))
	_check(ClubTies.trade_line(GameState, THEM, true) == "Geelong are unhappy with you, and will want more from us than they would from another club.", ClubTies.trade_line(GameState, THEM, true))
	GameState.season_year = y + 2
	_check(ClubTies.band(GameState, THEM, ClubTies.YOU) == "sour", "Two years on it still is")
	ClubTies.rang(GameState, THEM, ME, "Cam Dow", true)
	_check(ClubTies.band(GameState, THEM, ClubTies.YOU) == "hates", "Do it again and it can't stand you")
	_check(ClubTies.reasons(GameState, THEM)[0] == "You rang Cam Dow's manager in %d without telling Geelong." % (y + 2), str(ClubTies.reasons(GameState, THEM)))
	GameState.season_year = y + 7
	_check(ClubTies.score(GameState, THEM, ClubTies.YOU) == 0.0, "Grudges die")
	GameState.season_year = y
	_mark("COL", "gift", y, 45.0)
	_mark("COL", "gift", y, 45.0)
	ClubTies.rang(GameState, "COL", ME, "Al Moss")
	_check(ClubTies.band(GameState, "COL", ClubTies.YOU) == "sour", "A club that was close to you is unhappy with you as well")
	ClubTies.rang(GameState, ME, "COL", "Al Moss")
	_check(ClubTies.marks(GameState, ME, ClubTies.who(GameState, "COL")).is_empty(), "Your own club keeps no view: who you deal with is your call")
	ClubTies.rang(GameState, "SYD", "CAR", "Al Moss")
	_check(ClubTies.stance(GameState, "SYD", "CAR")["ask"] == ClubTies.SOUR_ASK and ClubTies.band(GameState, "SYD", ClubTies.YOU) == "",
			"A club a rival rings behind holds it against that rival's coach, not you")
	# What it gets for the man you rang doesn't make up for it.
	var man := str(_men(THEM)[20]["id"])
	GameState.raids = {"past": [{"y": y, "by": ME, "club": THEM, "id": man, "name": "Al Moss", "got": false}]}
	var mine: Array = [GameState._find_player(str(_men(ME)[-1]["id"]))]
	_check(ClubTies._of_trade(GameState, THEM, ME, [GameState._find_player(man)], mine).is_empty()
			and not ClubTies._of_trade(GameState, THEM, ME, [GameState._find_player(str(_men(THEM)[19]["id"]))], mine).is_empty(),
			"No thanks for a deal it was pushed into, only for one it wanted")
	GameState.raids = {}
	GameState.club_ties = {}


func _test_gift() -> void:
	var fair := _deal(1.0, 1.15)
	_check(not fair.is_empty(), "There is a fair trade to do")
	var r := GameState.make_trade(THEM, fair[0], fair[1])
	var all := ClubTies.marks(GameState, THEM, ClubTies.YOU)
	_check(str(r["reason"]) == "Trade done." and all.size() == 1 and str(all[0]["k"]) == "fair" and float(all[0]["v"]) <= ClubTies.FAIR,
			"A fair trade is remembered as one: %s" % [all])
	_check(not GameState.club_ties["of"].has(ME), "Your own club keeps no view of anyone")
	var big := _deal(1.5, 99.0)
	_check(not big.is_empty(), "There is a generous trade to do")
	r = GameState.make_trade(THEM, big[0], big[1])
	all = ClubTies.marks(GameState, THEM, ClubTies.YOU)
	_check((all[1]["ids"] as Array).has(str(big[1][0])), "The players in it are kept with it")
	_check(all.size() == 2 and str(all[1]["k"]) == "gift" and float(all[1]["extra"]) >= ClubTies.GIFT_LEAST
			and str(r["reason"]) == "Trade done. Geelong are very happy with it.", "A generous one is too, and they say so: %s %s" % [all, r])
	_open()


func _test_favour() -> void:
	var y := _year()
	_mark(THEM, "gift", y, 60.0, {"extra": 5000.0})
	_check(ClubTies.favour(GameState, THEM, ClubTies.YOU).is_empty(), "The favour comes in a later trade period, not this one")
	GameState.club_ties = {}
	for club in GameState.season.lists:
		if club != ME:
			_mark(club, "gift", y - 1, 60.0, {"extra": 5000.0})
	var told: int = GameState.news.size()
	ClubTies.new_offseason(GameState)
	_check(GameState.news.size() == told + 1 and str(GameState.news[0]["text"]).ends_with(
			" did very well out of trades you made with them, and might give us good deals in return."), "One line of news for them all: %s" % GameState.news[0])
	GameState.club_ties = {}
	var ready := 0
	for k in 200:
		GameState.career_seed = 1000 + k
		_mark(THEM, "gift", y - 1, 60.0, {"extra": 5000.0})
		ready += 0 if ClubTies.favour(GameState, THEM, ClubTies.YOU).is_empty() else 1
		GameState.club_ties = {}
	_check(ready > 115 and ready < 165, "Not every year: %d of 200" % ready)
	for k in 40:
		GameState.career_seed = 1000 + k
		_mark(THEM, "gift", y - 1, 60.0, {"extra": 5000.0})
		if not ClubTies.favour(GameState, THEM, ClubTies.YOU).is_empty():
			break
		GameState.club_ties = {}
	var got := []
	var asked := _deals()
	for d in asked:
		if str(d[2]["code"]) == "trade_favour":
			got.append(d)
	_check(not got.is_empty(), "A club that owes you one does a deal it wouldn't do for others")
	_check(got.all(func(d): return float(d[2]["in"]) >= float(d[2]["out"]) * (1.0 - ClubTies.FAVOUR) - 0.001 and float(d[2]["in"]) < float(d[2]["out"])),
			"It gives up a little, never more than its limit")
	_check(got.all(func(d): return str(d[2]["reason"]) == "Geelong accept. They are giving us a good deal, because you gave them one in %d." % (y - 1)),
			"And says why: %s" % str(got[0][2]["reason"]))
	# A favour is one to anybody's eye: a club that wins the deal, or is robbed in it, isn't doing one.
	var not_one := 0
	for d in asked:
		var gives: Array = GameState._trade_assets(d[1], THEM)["assets"]
		var gets: Array = GameState._trade_assets(d[0], ME)["assets"]
		var ratio := ClubTies.plain(GameState, THEM, gives) / ClubTies.plain(GameState, THEM, gets)
		if str(d[2]["code"]) == "trade_favour":
			_check(ratio > 1.0 and ratio <= ClubTies.FAVOUR_MOST, "What it gives is worth more to anyone, and not by too much: %.2f %s" % [ratio, d])
		elif d[2].has("in") and str(d[2]["code"]) in ["trade_value_close", "trade_value_gap"] and ratio <= 1.0 \
				and float(d[2]["in"]) >= float(d[2]["out"]) * (1.0 - ClubTies.FAVOUR) and ClubTies.favour_share(ClubTies.stance(GameState, THEM, ME), gives) > 0.0:
			not_one += 1
	_check(not_one > 0, "Deals it wins but has no room for are no favour: %d" % not_one)
	var star := {"id": "star", "age": 22.0, "potential": 96, "attr": {}}
	for v in range(40, 140):
		for k in Attributes.KEYS:
			star["attr"][k] = v
		if int(Rating.ovr(star)) >= 84:
			break
	var how := ClubTies.stance(GameState, THEM, ME)
	_check(ClubTies.favour_share(how, [star]) == 0.0
			and ClubTies.favour_share(how, [GameState._find_player(str(got[0][1][0]))]) > 0.0, "No favour stretches to a star in the making (%d)" % TradePrice.rated(star))
	# Nobody goes easy on a deal that sends a man straight back.
	ClubTies.marks(GameState, THEM, ClubTies.YOU)[0]["ids"] = [str(got[0][1][0])]
	_check(not bool(GameState.evaluate_trade(THEM, got[0][0], got[0][1])["ok"]), "No favour to get back a man you just traded them")
	ClubTies.marks(GameState, THEM, ClubTies.YOU)[0].erase("ids")
	# What it gives back is never more than it was given.
	ClubTies.marks(GameState, THEM, ClubTies.YOU)[0]["extra"] = 1.0
	var small := got.filter(func(d): return float(d[2]["in"]) < float(d[2]["out"]) * 0.99)
	_check(small.all(func(d): return not bool(GameState.evaluate_trade(THEM, d[0], d[1])["ok"])), "A small gift earns a small favour")
	ClubTies.marks(GameState, THEM, ClubTies.YOU)[0]["extra"] = 5000.0
	var r := GameState.make_trade(THEM, got[0][0], got[0][1])
	var all := ClubTies.marks(GameState, THEM, ClubTies.YOU)
	_check(bool(r["ok"]) and int(all[0]["back"]) == y and ClubTies.favour(GameState, THEM, ClubTies.YOU).is_empty()
			and ClubTies.band(GameState, THEM, ClubTies.YOU) == "likes", "Once it is returned you are square: %s" % [all])
	_open()


func _test_grudge() -> void:
	var before := _deals()
	_mark(THEM, "left", _year(), ClubTies.LEFT, {"to": ME})
	var lost := 0
	for d in before:
		var v := GameState.evaluate_trade(THEM, d[0], d[1])
		if bool(d[2]["ok"]) and not bool(v["ok"]):
			lost += 1
			_check(str(v["code"]) == "trade_grudge" and str(v["reason"]).begins_with("Geelong said no: they are still angry with you"),
					"It says it is the grudge: %s" % v)
		elif bool(v["ok"]):
			_check(bool(d[2]["ok"]) and float(v["in"]) >= float(v["out"]) * 1.2, "What it still takes pays it over the odds: %s" % v)
		else:
			_check(str(v["code"]) != "trade_grudge", "A deal it never liked is no grudge: %s" % v)
	_check(lost > 0, "It turns down deals another club would take: %d" % lost)
	# Its price for a player goes up too.
	# The first from its 13th-lowest rated man up that it names a price for either way: one who won't leave
	# without his brother has none, whatever it thinks of you.
	var angry: Dictionary = GameState.club_ties
	var id := ""
	var dear := {"ok": false, "line": "", "mine": []}
	var usual := dear
	for p in _men(THEM).slice(12):
		id = str(p["id"])
		GameState.club_ties = angry
		dear = GameState.ask_price(THEM, id)
		GameState.club_ties = {}
		usual = GameState.ask_price(THEM, id)
		if bool(dear["ok"]) and bool(usual["ok"]):
			break
	_check(bool(usual["ok"]) and bool(dear["ok"]) and dear["mine"] != usual["mine"]
			and float(GameState.evaluate_trade(THEM, dear["mine"], [id])["in"]) > float(GameState.evaluate_trade(THEM, usual["mine"], [id])["in"]),
			"It names a dearer price: %s, usually %s" % [dear["line"], usual["line"]])


## Bible 54a to 54g and 4.55: nobody, however close, goes under the price list.
func _test_price_list_holds() -> void:
	var y := _year()
	for k in 40:
		GameState.career_seed = 3000 + k
		_mark(THEM, "gift", y - 1, 90.0, {"extra": 90000.0})
		if not ClubTies.favour(GameState, THEM, ClubTies.YOU).is_empty():
			break
		GameState.club_ties = {}
	var franchise := GameState.franchise_players(THEM)
	var under := 0
	for d in _deals():
		var gives: Array = GameState._trade_assets(d[1], THEM)["assets"]
		var back: Array = GameState._trade_assets(d[0], ME)["assets"]
		if not TradePrice.refuses(gives, back, franchise, {}, TradePrice.seen_by(back, GameState.scouts_of(THEM))).is_empty():
			under += 1
			_check(not bool(d[2]["ok"]), "The closest club turns down a deal under the price list: %s" % [d])
	_check(under > 20, "Plenty of deals were under it: %d" % under)
	GameState.club_ties = {}


func _test_rivals() -> void:
	_open()
	var a := "COL"
	var b := "SYD"
	var coach := str(GameState.club_staff(b)["SC"]["cid"])
	var give: Dictionary = _men(a)[12]
	var got: Dictionary = _men(b)[12]
	ClubTies._add(GameState, a, coach, {"k": "fair", "y": _year(), "v": 20.0, "club": b, "got": [], "gave": []})
	_check(bool(ClubTies.stance(GameState, a, b)["fair"]) and not bool(ClubTies.stance(GameState, b, a)["fair"]),
			"A rival remembers another rival's coach by the same rules, each its own way")
	GameState.club_ties = {}
	GameState._execute_trade(a, b, [give], [got])
	var kept := 0
	for side in [[a, b], [b, a]]:
		kept += ClubTies.marks(GameState, side[0], str(GameState.club_staff(side[1])["SC"]["cid"])).size()
	_check(kept >= 1, "A trade between rivals is remembered: %s" % GameState.club_ties)
	_check(ClubTies.marks(GameState, a, ClubTies.YOU).is_empty(), "But not against you")
	_open()


func _test_words() -> void:
	var y := _year()
	_check(ClubTies.view_line(GameState, THEM) == "" and ClubTies.trade_line(GameState, THEM) == "" and ClubTies.reasons(GameState, THEM).is_empty(),
			"No view, no words")
	_mark(THEM, "left", y, -60.0, {"to": "COL"})
	_mark(THEM, "fair", y - 1, 20.0)
	_check(ClubTies.view_line(GameState, THEM) == "Geelong can't stand you.", ClubTies.view_line(GameState, THEM))
	_check(ClubTies.trade_line(GameState, THEM) == "You walked out on Geelong in %d to coach Collingwood. Geelong can't stand you, and want more from us than they would from another club." % y,
			ClubTies.trade_line(GameState, THEM))
	_check(ClubTies.reasons(GameState, THEM) == ["You walked out on Geelong in %d to coach Collingwood." % y,
			"In %d Geelong traded Ben Reid to Melbourne for Al Moss, and thought it was a fair trade." % (y - 1)],
			"The reasons, what weighs most first: %s" % [ClubTies.reasons(GameState, THEM)])
	GameState.club_ties = {}
	_mark(THEM, "fair", y, 20.0)
	_check(ClubTies.trade_line(GameState, THEM) == "Geelong like dealing with you, and will take an even trade from us.", ClubTies.trade_line(GameState, THEM))
	_check(ClubTies.favour_line(THEM, {"y": 2030}) == "Geelong did very well out of the trade you made with them in 2030, and might give us a good deal in return.",
			ClubTies.favour_line(THEM, {"y": 2030}))
	GameState.club_ties = {}
	_mark(THEM, "gift", y - 2, 20.0, {"back": y - 1, "gave": ["Ben Reid", "a 2030 second-round pick"]})
	_check(ClubTies.reasons(GameState, THEM) == ["In %d Geelong traded Ben Reid and a 2030 second-round pick to Melbourne for Al Moss and did very well out of it. They returned the favour in %d." % [y - 2, y - 1]],
			"A favour returned: %s" % [ClubTies.reasons(GameState, THEM)])
	for code in ["trade_grudge", "trade_favour"]:
		var said := AiReasons.line(code, {"club": "Geelong", "year": 2030})
		_check(said.begins_with("Geelong") and not said.contains("{"), "%s: %s" % [code, said])
	GameState.club_ties = {}


func _test_save() -> void:
	_mark(THEM, "left", _year(), -60.0, {"to": ME})
	var was := GameState.club_ties.duplicate(true)
	_check(GameState.save_career() and GameState.load_career(), "The career saves and loads")
	_check(ClubTies.score(GameState, THEM, ClubTies.YOU) == -60.0 and GameState.club_ties.keys() == was.keys(), "And the clubs still remember")
	var state := GameState._save_state().duplicate(true)
	state.erase("club_ties")
	_check(GameState._restore_career(state) and GameState.club_ties.is_empty() and ClubTies.view_line(GameState, THEM) == "",
			"A career saved before this starts with no club holding a view")
	_check(bool(GameState.evaluate_trade(THEM, [], [])["ok"]) == false, "And its trades still work")
	_open()


## You leave for another club: the one you left is mad, and won't offer you a job.
func _test_walk_out() -> void:
	var st := ClubArcs._st(GameState)
	st["move"] = {"to": THEM, "why": "poached", "from": ME, "year": _year()}
	ClubMoves.apply_move(GameState)
	_check(str(GameState.my_club) == THEM and ClubTies.band(GameState, ME, ClubTies.YOU) == "hates", "The club you left can't stand you")
	_check(GameState.news.any(func(n): return str(n["text"]) == "Melbourne are furious with you for leaving to coach Geelong."), "And the news says so")
	_check(not ClubMoves._jobs_after_sack(GameState, st).any(func(o): return str(o["code"]) == ME), "It has no job for you if you are sacked")
	var said := ClubTies.reasons(GameState, ME)
	_check(said == ["You walked out on Melbourne in %d to coach Geelong." % _year()], "Its reason: %s" % [said])
	GameState.club_ties = {}
	st["move"] = {"to": "COL", "why": "sacked", "from": THEM, "year": _year()}
	ClubMoves.apply_move(GameState)
	_check(ClubTies.band(GameState, THEM, ClubTies.YOU) == "", "A club that sacked you has nothing to be mad about")


## You join a club when its season is over: what its players missed out on, and who was picked each week, was
## with the coach before you.
func _test_his_season_was_not_yours() -> void:
	_open()
	var st := ClubArcs._st(GameState)
	for club in [ME, THEM]:
		for p in _men(club).slice(0, 2):
			p[Ambitions.KEY] = {"k": "leadership_role", "y": _year(), "state": "active", "have": 0, "need": 1}
			p["injury_weeks"] = 0
			GameState.season_tally[str(p["id"])] = {"club": club, "games": 20}
	_check(not ClubMoves.just_arrived(GameState), "Nobody has moved yet")
	st["move"] = {"to": THEM, "why": "poached", "from": ME, "year": _year()}
	ClubMoves.apply_move(GameState)
	_check(ClubMoves.just_arrived(GameState), "You have just joined Geelong")
	var said := {}
	for ev in Ambitions.season_end(GameState):
		said["%s %s" % [ev["club"], ev["e"]]] = int(said.get("%s %s" % [ev["club"], ev["e"]], 0)) + 1
	_check(int(said.get(THEM + " lapsed", 0)) >= 2 and not said.has(THEM + " soured"), "Nobody at your new club holds last season against you (%s)" % [said])
	_check(int(said.get(ME + " soured", 0)) >= 2, "The men you left still missed out")
	GoodYears.season_end(GameState)
	var p: Dictionary = _men(THEM)[0]
	_check(not Opinion.mods(GameState.relations, Opinion.player_key(str(p["id"]))).any(func(m): return str(m["k"]) == GoodYears.SEASONS), "and you never picked them")
	GameState.season_year += 1
	_check(not ClubMoves.just_arrived(GameState), "Next season is yours")
	GameState.season_year -= 1


## Ten players can give up on the same thing in the same week: that is one line, not ten.
func _test_same_hope_one_line() -> void:
	_open()
	var men := _men(ME)
	var evs := []
	for i in 4:
		men[i][Ambitions.KEY] = {"k": "senior_spot" if i < 3 else "leadership_role", "y": _year(), "state": "soured"}
		evs.append({"club": ME, "p": men[i], "e": "soured"})
	men[4][Ambitions.KEY] = {"k": "senior_spot", "y": _year(), "state": "met"}
	evs.append({"club": ME, "p": men[4], "e": "met"})
	GameState.news = []
	GameState._ambition_news(evs)
	var n := men.map(func(p): return GameDB.player_display_name(p))
	var said: Array = GameState.news.map(func(x): return str(x["text"]))
	said.reverse()   # the newest comes first
	_check(said == [
			"%s, %s and %s have given up on a senior spot this season, and hold it against you." % [n[0], n[1], n[2]],
			"%s has given up on a leadership role this season, and holds it against you." % n[3],
			"%s got what he wanted this season: a senior spot." % n[4]], "Three men, one line (%s)" % [said])
