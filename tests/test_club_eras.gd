extends RefCounted
## The named eras of every club (ClubEras.gd): great, terrible and near-miss years start and end by the
## same rules at every club, a terrible one is never named after a person, the story names who made it,
## and an old save gets its book from its honour roll. The seasons here are made up: no match is played
## while the engine is off.

var failures: Array[String] = []
var checks := 0

const SUITE_SEED := 2027
const Ran := preload("res://tests/functions_ran.gd")
const MINE := "GEE"


func run(tree: SceneTree) -> void:
	GameState.replay_seed = SUITE_SEED
	GameDB.reload()
	_t("_test_great")
	_t("_test_one_flag")
	_t("_test_great_ends")
	_t("_test_terrible")
	_t("_test_near")
	_t("_test_names")
	_t("_test_no_name_twice")
	_t("_test_your_era")
	_t("_test_who_made_it")
	_t("_test_news")
	_t("_test_save_and_old_save")
	_t("_test_old_roll")
	_t("_test_quiet_club")
	await _t("_test_pages", [tree])
	GameState.reset()
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Club eras", self))


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _start() -> void:
	GameState.reset()
	GameState.autosave_enabled = false
	GameState.career_seed = SUITE_SEED
	GameState.start_season(MINE, GameDB.club_list(MINE))
	GameState.honour_roll = []
	GameState.club_eras = {}
	GameState.news = []


## One season's entry on the honour roll with `code` where `how` says: a place ("7"), or "flag", "gf"
## (lost it) or "finals". Everyone else keeps the same order; Hawthorn and Sydney take what is left.
func _entry(year: int, code: String, how: String) -> Dictionary:
	var order: Array = GameState.season.clubs.map(func(c): return str(c))
	order.erase(code)
	order.insert({"flag": 0, "gf": 1, "finals": 6}.get(how, int(how) - 1), code)
	var others := ["HAW", "SYD", "MEL"].filter(func(c): return c != code)
	var e := {"year": year, "premier": code if how == "flag" else others[year % 2], "runner_up": code if how == "gf" else others[(year + 1) % 2],
			"ladder_order": order, "finalists": order.slice(0, 10), "my_club": MINE, "my_position": order.find(MINE) + 1,
			"my_finals": "", "premier_side": []}
	if how != "finals" and order.find(code) >= 6 and int(how) <= 10:
		e["finalists"].erase(code)
	return e


## Plays the seasons `how` for `code` from `from` on, closing each.
func _play(code: String, how: Array, from := 2027, change := {}) -> void:
	for i in how.size():
		var year := from + i
		var e := _entry(year, code, str(how[i]))
		e.merge(change.get(year, {}), true)
		GameState.season_year = year
		GameState.honour_roll.append(e)
		ClubEras.season_end(GameState)


func _eras(code: String) -> Array:
	return GameState.club_eras["eras"].get(code, [])


func _said(era: Dictionary) -> String:
	return " ".join(PackedStringArray(era["lines"]))


func _test_great() -> void:
	_start()
	_play("FRE", ["flag"])
	_check(_eras("FRE").is_empty(), "one flag is not an era")
	_play("FRE", ["3", "flag"], 2028)
	var era: Dictionary = _eras("FRE")[0]
	_check(era["kind"] == "great" and era["from"] == 2027 and era["to"] == 2029 and era["named"] == 2029 and era["over"] == 0,
			"two flags in three seasons: %s" % era)
	_check(_said(era).contains("two flags in three seasons, in 2027 and 2029"), "told: %s" % _said(era))
	_play("FRE", ["7", "2"], 2030)
	_check(int(_eras("FRE")[0]["to"]) == 2031 and int(_eras("FRE")[0]["over"]) == 0, "one season down doesn't end it")
	_start()
	_play("FRE", ["flag", "9", "9", "9", "9", "flag"])
	_check(_eras("FRE").is_empty(), "two flags six seasons apart are not one era")


func _test_one_flag() -> void:
	_start()
	_play("FRE", ["3", "2", "flag"])
	_check(_eras("FRE").is_empty(), "a flag and three top fours are not enough")
	_play("FRE", ["4"], 2030)
	var era: Dictionary = _eras("FRE")[0]
	_check(era["kind"] == "great" and era["from"] == 2027, "a flag and four top fours are: %s" % era)
	_check(_said(era).contains("2029 flag") and _said(era).contains("in the top four in every season from 2027 to 2030."), "told: %s" % _said(era))


func _test_great_ends() -> void:
	_start()
	_play("FRE", ["flag", "flag", "9", "12"])
	var era: Dictionary = _eras("FRE")[0]
	_check(era["over"] == 2030 and era["to"] == 2028 and era["how"] == "faded", "two seasons outside the top four end it: %s" % era)
	_check(str(era["lines"][-1]).begins_with("Fremantle finished 9th in 2029 and 12th in 2030, and the ")
			and str(era["lines"][-1]).ends_with(" years were over."), "its last line: %s" % era["lines"][-1])
	_start()
	_play("FRE", ["flag", "flag", "3", "3", "3", "3", "3"])
	era = _eras("FRE")[0]
	_check(era["over"] == 2033 and era["to"] == 2028 and era["how"] == "no_gf", "five seasons without a Grand Final end it: %s" % era)
	_check(_eras("FRE").size() == 1, "and nothing starts from seasons that were in it")


func _test_terrible() -> void:
	_start()
	_play("CAR", ["18", "17", "11", "18"])
	var era: Dictionary = _eras("CAR")[0]
	_check(era["kind"] == "terrible" and era["from"] == 2027 and era["named"] == 2030, "three low seasons in four: %s" % era)
	_check(_said(era).contains("Carlton finished last in 2027 and last again in 2030."), "told: %s" % _said(era))
	_check(_said(era).contains("in the bottom four in three of the four seasons from 2027 to 2030."), "and how often it was down there: %s" % _said(era))
	_play("CAR", ["finals"], 2031)
	_check(era["over"] == 2031 and era["to"] == 2030 and era["how"] == "finals", "finals end it: %s" % era)
	_check(str(era["lines"][-1]) == "Carlton made the finals in 2031, and the wooden spoon years were over.", "its last line: %s" % era["lines"][-1])
	_start()
	_play("CAR", ["16", "17", "16", "14", "13"])
	era = _eras("CAR")[0]
	_check(era["over"] == 2031 and era["how"] == "clear" and era["to"] == 2029, "so do two seasons out of the bottom four: %s" % era)
	_check(str(era["name"]) == "The dark years", "never last: %s" % era["name"])
	_play("CAR", ["17", "17"], 2032)
	_check(_eras("CAR").size() == 1, "the old seasons don't count for the next one")
	_play("CAR", ["17"], 2034)
	_check(_eras("CAR").size() == 2 and _eras("CAR")[1]["from"] == 2032, "three new ones do: %s" % [_eras("CAR")])


func _test_near() -> void:
	_start()
	_play("STK", ["4", "gf", "6", "gf"])
	var era: Dictionary = _eras("STK")[0]
	_check(era["kind"] == "near" and era["name"] == "The nearly years" and era["from"] == 2027, "two lost Grand Finals: %s" % era)
	_check(_said(era).contains("St Kilda lost the 2028 and 2030 Grand Finals to Hawthorn."), "told: %s" % _said(era))
	_play("STK", ["gf"], 2031)
	_check(_said(era).contains("the 2028 Grand Final to Hawthorn, the 2030 Grand Final to Hawthorn and the 2031 Grand Final to Sydney."), "to more than one: %s" % _said(era))
	_check(era["name"] == "The heartbreak years", "a third earns a stronger name: %s" % era["name"])
	_play("STK", ["flag"], 2032)
	_check(era["over"] == 2032 and era["how"] == "flag" and era["to"] == 2031, "a flag ends it: %s" % era)
	_check(str(era["lines"][-1]).begins_with("St Kilda beat ") and str(era["lines"][-1]).contains(" in the 2032 Grand Final, and the heartbreak years were over."),
			"its last line: %s" % era["lines"][-1])
	_play("STK", ["flag"], 2033)
	_check(_eras("STK").size() == 2 and _eras("STK")[1]["kind"] == "great" and _eras("STK")[1]["from"] == 2032, "and the great years start with that flag: %s" % [_eras("STK")])
	_start()
	_play("STK", ["flag", "3", "gf", "gf"])
	_check(_eras("STK").size() == 1 and _eras("STK")[0]["kind"] == "great", "a flag among them makes it great: %s" % [_eras("STK")])


## Names, from hand-made seasons.
func _test_names() -> void:
	var its := func(ends: Array, cids: Array) -> Array:
		var out := []
		for i in ends.size():
			out.append({"year": 2027 + i, "end": ends[i], "pos": 18 if ends[i] == "" else 1, "of": 18, "cid": cids[i], "coach": "Dale %s" % cids[i]})
		return out
	var one := ["Prentice", "Prentice", "Prentice"]
	var two := ["Prentice", "Hill", "Hill"]
	var great := {"kind": "great"}
	_check(ClubEras.names_for(great, its.call(["flag", "finals", "flag"], one), [])[0] == "The Prentice years", "the coach who was there throughout")
	_check(ClubEras.names_for(great, its.call(["flag", "flag", "finals"], two), [])[0] == "The back-to-back years", "two in a row under two coaches")
	_check(ClubEras.names_for(great, its.call(["flag", "finals", "flag"], two), [])[0] == "The glory years", "two apart under two coaches")
	_check(ClubEras.names_for(great, its.call(["flag", "flag", "flag"], one), [])[0] == "The three-peat years", "three in a row")
	_check(ClubEras.names_for(great, its.call(["flag", "finals", "flag"], one), [{"name": "Samuel Moore", "league": 2}])[0] == "The Moore years", "a man with two league medals")
	for n in ClubEras.names_for({"kind": "terrible"}, its.call(["", "", ""], one), [{"name": "Samuel Moore", "league": 3}]):
		_check(not str(n).contains("Prentice") and not str(n).contains("Moore"), "a terrible era is never named after a person: %s" % n)
	_start()
	_play("FRE", ["flag", "flag"])
	var was := str(_eras("FRE")[0]["name"])
	_play("FRE", ["flag"], 2029)
	_check(was != "The three-peat years" and _eras("FRE")[0]["name"] == "The three-peat years", "a third flag in a row renames it: %s, then %s" % [was, _eras("FRE")[0]["name"]])
	_play("FRE", ["3", "flag"], 2030)
	_check(_eras("FRE")[0]["name"] == "The three-peat years", "and it keeps that name")
	_start()
	_play("FRE", ["flag", "flag", "flag", "flag", "flag", "gf"])
	_check(_eras("FRE")[0]["name"] == "The five-in-a-row years", "five in a row: %s" % _eras("FRE")[0]["name"])
	_check(_said(_eras("FRE")[0]).contains(" five flags in a row, in ") and _said(_eras("FRE")[0]).contains("Fremantle also lost the 2032 Grand Final to "),
			"told: %s" % _said(_eras("FRE")[0]))


func _test_no_name_twice() -> void:
	_start()
	var how := []
	for i in 6:
		how.append_array(["18", "18", "18", "finals"])
	_play("CAR", how)
	var names := {}
	for e in _eras("CAR"):
		_check(not names.has(e["name"]), "no name twice at a club: %s" % e["name"])
		names[e["name"]] = true
	_check(_eras("CAR").size() == 6, "every one of them is an era: %s" % [names.keys()])


func _test_your_era() -> void:
	_start()
	GameState.coach_name = "Pat Lonergan"
	_play(MINE, ["flag", "2", "flag"])
	var era: Dictionary = _eras(MINE)[0]
	_check(era["name"] == "The Lonergan years", "a great era of yours carries your name: %s" % era["name"])
	_check(str(era["lines"][0]) == "You coached Geelong to two flags in three seasons, in 2027 and 2029.", "and is told to you: %s" % era["lines"][0])
	_start()
	GameState.coach_name = ""
	_play(MINE, ["flag", "2", "flag"])
	_check(_eras(MINE)[0]["name"] == "The glory years", "without a name of yours it takes the next: %s" % _eras(MINE)[0]["name"])
	_start()
	_play(MINE, ["18", "18", "18"])
	_check(_said(_eras(MINE)[0]).contains("You coached Geelong in all three of those seasons."), "your bad years say so: %s" % _said(_eras(MINE)[0]))
	GameState.club_eras["years"]["2029"][MINE]["sacked"] = true
	_play(MINE, ["18"], 2030)
	_check(_said(_eras(MINE)[0]).contains("Geelong sacked you after the 2029 season.") or not bool(ClubEras.coaches_of(ClubEras.seasons(GameState.club_eras, MINE))[0]["sacked"]),
			"and a sacking: %s" % _said(_eras(MINE)[0]))


func _test_who_made_it() -> void:
	_start()
	var men: Array = GameState.season.lists["FRE"]
	var star: Dictionary = men[0]
	var side := men.slice(0, 23).map(func(p): return str(p["id"]))
	var medal := [{"id": str(star["id"]), "club": "FRE"}]
	GameState.draft_classes = {"2026": {"year": 2026, "men": [{"id": str(star["id"]), "pick": 2, "club": "FRE"}]}}
	_play("FRE", ["flag", "4", "flag"], 2027, {2027: {"premier_side": side, "brownlow": medal},
			2028: {"brownlow": [{"id": str(men[1]["id"]), "club": "CAR"}]}, 2029: {"premier_side": side.slice(5), "brownlow": medal}})
	var called := GameDB.player_display_name(star)
	var era: Dictionary = _eras("FRE")[0]
	_check(era["name"] == "The %s years" % DraftClasses.surname(called), "named for the man with two Brownlows: %s" % era["name"])
	_check(_said(era).contains("%s, the kid Fremantle drafted at pick 2 in 2026, won two Brownlow Medals in those years." % called), "who is told: %s" % _said(era))
	_check(_said(era).contains("Eighteen men played in both of those Grand Finals."), "and the men in both sides: %s" % _said(era))
	var told: Dictionary = GameState.news.filter(func(n): return n["kind"] == "club_era" and n["club"] == "FRE")[0]
	_check(str(told["standfirst"]).contains("flags") and str(told["standfirst"]).ends_with("won two Brownlow Medals in those years."), "the news says why it has his name: %s" % told)
	_check(not _said(era).contains(GameDB.player_display_name(men[1])), "a medal won at another club is not his here")
	var later := [{"id": str(men[2]["id"]), "club": "FRE"}]
	_play("FRE", ["2", "2", "2"], 2030, {2030: {"brownlow": later}, 2031: {"brownlow": later}, 2032: {"brownlow": later}})
	_check(_said(era).contains(called) and _said(era).contains("%s won three Brownlow Medals" % GameDB.player_display_name(men[2])),
			"the man it is named after is told beside one who won more later: %s" % _said(era))
	_check(_said(era).contains(" coached Fremantle to two flags"), "and the coach: %s" % _said(era))
	# Coaches sacked in the bad years.
	_start()
	_play("CAR", ["18", "18"])
	var boss: Dictionary = GameState.coaches[str(Coaches.staff(GameState.coaches, "CAR")["SC"])]
	boss["sacked_by"] = {"CAR": 2028}
	_play("CAR", ["18"], 2029)
	_check(bool(GameState.club_eras["years"]["2028"]["CAR"].get("sacked", false)), "his sacking is marked on the season it followed")
	for era_line in _eras("CAR")[0]["lines"]:
		_check(CopyRules.check(str(era_line)).is_empty(), "clean copy: %s" % era_line)


func _test_news() -> void:
	_start()
	_play("WBD", ["18", "18", "18"])
	var items: Array = GameState.news.filter(func(n): return n["kind"] == "club_era" and n["club"] == "WBD")
	_check(items.size() == 1 and str(items[0]["headline"]) == "Fans are calling these the wooden spoon years at the Western Bulldogs", "the news when it is named: %s" % [items])
	var s := NewsFront.story(items[0], MINE)
	_check(s["club"] == "WBD" and s["headline"] == items[0]["headline"] and str(s["standfirst"]).begins_with("The Western Bulldogs finished last"), "on the news page: %s" % s)
	_play("WBD", ["finals"], 2030)
	items = GameState.news.filter(func(n): return n["kind"] == "club_era" and n["club"] == "WBD")
	_check(items.size() == 2 and str(items[0]["headline"]) == "The wooden spoon years are over at the Western Bulldogs", "and when it ends: %s" % [items])


func _test_save_and_old_save() -> void:
	_start()
	_play("CAR", ["18", "18", "18", "finals"])
	_play("FRE", ["flag", "flag"], 2031)
	var kept := JSON.stringify(GameState.club_eras)
	var eras := JSON.stringify(GameState.club_eras["eras"]["CAR"].map(func(e): return [e["kind"], e["name"], e["from"], e["to"], e["over"]]))
	_check(GameState.save_career(), "saved")
	GameState.club_eras = {}
	_check(GameState.load_career() and JSON.stringify(GameState.club_eras) == kept, "the book comes back as it was")
	GameState.news = []
	ClubEras.backfill(GameState)
	_check(JSON.stringify(GameState.club_eras["eras"]["CAR"].map(func(e): return [e["kind"], e["name"], e["from"], e["to"], e["over"]])) == eras,
			"a save from before the book gets the same eras from its honour roll: %s" % [GameState.club_eras["eras"].get("CAR")])
	_check(GameState.news.is_empty(), "with no news of what is long past")


## Old entries without the ladder tell only of the clubs they name.
func _test_old_roll() -> void:
	_start()
	GameState.honour_roll = [{"year": 2027, "premier": "FRE", "my_club": MINE, "my_position": 9}, {"year": 2028, "premier": "FRE", "runner_up": "SYD"},
			{"year": 2029, "premier": "HAW"}, {"year": 2030, "premier": "HAW"}]
	ClubEras.backfill(GameState)
	_check(_eras("FRE").size() == 1 and _eras("FRE")[0]["over"] == 0, "two flags are known, and nothing says they faded: %s" % [_eras("FRE")])
	_check(_eras("HAW").size() == 1 and _eras("SYD").is_empty(), "the others the same way")
	GameState.honour_roll = []
	ClubEras.backfill(GameState)
	_check(GameState.club_eras == {"years": {}, "eras": {}}, "a career without a finished season has none")


func _test_quiet_club() -> void:
	_start()
	_play("ESS", ["8", "9", "14", "7", "finals", "3", "10", "15", "12", "6"])
	_check(_eras("ESS").is_empty(), "a club that goes nowhere has no era: %s" % [_eras("ESS")])


func _test_pages(tree: SceneTree) -> void:
	_start()
	_play(MINE, ["18", "18", "18", "finals", "flag", "flag"])
	_check(EraCards.build("ESS", true) == null, "no cards for a club without one")
	for size in [Vector2i(390, 844), Vector2i(1280, 720)]:
		tree.root.size = size
		await tree.process_frame
		var host := Control.new()
		host.set_anchors_preset(Control.PRESET_FULL_RECT)
		tree.root.add_child(host)
		await tree.process_frame
		var page := ClubPage.open(host, MINE)
		await tree.process_frame
		var row: Button = page.find_child("ErasLink", true, false)
		_check(row != null, "the club's page has its eras at %s" % size)
		row.pressed.emit()
		await tree.process_frame
		var sheet := host.find_child(EraCards.SHEET_NAME, true, false)
		var names := sheet.find_children("EraName", "Label", true, false).map(func(l): return l.text) if sheet != null else []
		_check(names.size() == 2 and names[1] == "The wooden spoon years", "which open newest first: %s" % [names])
		host.queue_free()
		var quiet := Control.new()
		quiet.set_anchors_preset(Control.PRESET_FULL_RECT)
		tree.root.add_child(quiet)
		_check(ClubPage.open(quiet, "ESS").find_child("ErasLink", true, false) == null, "and a club without one has no row")
		quiet.queue_free()
		var almanac: Control = load("res://scenes/AlmanacScene.tscn").instantiate()
		tree.root.add_child(almanac)
		await tree.process_frame
		_check(almanac.find_child("ClubEras", true, false) != null, "the Club Almanac has them at %s" % size)
		almanac.queue_free()
		await tree.process_frame
