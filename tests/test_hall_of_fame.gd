extends RefCounted
## The Australian Football Hall of Fame (HallOfFame.gd): who is good enough and how long he waits, at most two
## players and a coach a year, who misses out, your night and what each speech does, what the men you coached
## say, the coach before your heir, save and older saves, the night's sheet and the almanac. No match is played
## while the engine is off, so the careers and seasons here are made up.

var failures: Array[String] = []
var checks := 0

const SUITE_SEED := 2027
const Ran := preload("res://tests/functions_ran.gd")
const MINE := "CAR"


func run(tree: SceneTree) -> void:
	GameState.replay_seed = SUITE_SEED
	GameDB.reload()
	_t("_test_good_enough")
	_t("_test_real_men")
	_t("_test_wait_and_places")
	_t("_test_nobody")
	_t("_test_coaches")
	_t("_test_your_night")
	_t("_test_hardly_knew_you")
	_t("_test_speeches")
	_t("_test_remembers")
	_t("_test_never_forgave")
	_t("_test_not_yours")
	_t("_test_old_coach")
	_t("_test_real_retirement")
	_t("_test_save_and_old_save")
	_t("_test_words")
	await _t("_test_pages", [tree])
	GameState.reset()
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Hall of fame", self))


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


## A career at Carlton with seasons 2027 to `to` on the roll, yours from the start.
func _start(to := 2032) -> void:
	GameState.reset()
	GameState.autosave_enabled = false
	GameState.career_seed = SUITE_SEED
	GameState.coach_name = "Sam Doyle"
	GameState.start_season(MINE, GameDB.club_list(MINE))
	GameState.honour_roll = []
	GameState.club_eras = {"years": {}, "eras": {}}
	GameState.hall = {}
	GameState.news = []
	for code in GameState.season.clubs:
		GameState.coaches["c_" + str(code)] = {"cid": "c_" + str(code), "status": "club"}
	for y in range(2027, to + 1):
		_season(y, "HAW", "SYD")


func _season(year: int, flag: String, lost: String) -> Dictionary:
	var e := {"year": year, "premier": flag, "runner_up": lost, "my_club": MINE, "premier_side": [], "brownlow": [], "norm_smith": [],
			"coleman": [], "golden_fist": []}
	GameState.honour_roll.append(e)
	GameState.club_eras["years"][str(year)] = {}
	for code in GameState.season.clubs:
		GameState.club_eras["years"][str(year)][str(code)] = {"pos": 9, "of": 18, "end": "flag" if code == flag else ("gf" if code == lost else ""),
				"cid": "you" if code == MINE else "c_" + str(code), "coach": "Sam Doyle" if code == MINE else "Coach " + str(code)}
	return e


func _roll(year: int) -> Dictionary:
	return GameState.honour_roll.filter(func(e): return int(e["year"]) == year)[0]


## A finished player with `games` and `goals` at `club`, and `h` counted honours.
func _man(id: String, name: String, club: String, from: int, to: int, games: int, goals := 0, h := {}) -> Dictionary:
	var honours := {"bf": {}, "brownlow": 0, "aa": 0, "norm_smith": 0, "captain": {}, "through": to}
	honours.merge(h, true)
	return {"id": id, "generic_name": name, "first": name.get_slice(" ", 0), "last": name.get_slice(" ", 1), "club": club, "age": 33.0,
			"career": {"games": games, "goals": goals, "stints": [[club, from, to, games, goals]]}, "honours": honours}


func _leave(p: Dictionary, year: int) -> void:
	GameState.season_year = year
	HallOfFame.leave(GameState, p)


func _hold(year: int) -> Dictionary:
	GameState.season_year = year
	HallOfFame.hold(GameState)
	return HallOfFame.book(GameState)["night"]


func _ids(rows: Array) -> Array:
	return rows.map(func(r): return str(r["id"]))


func _told(words: String) -> Array:
	return GameState.news.filter(func(n): return str(n["kind"]) == HallOfFame.NEWS_KIND and str(n["text"]).contains(words))


func _great(id: String, name: String, club := "GEE", from := 2027, to := 2032) -> Dictionary:
	return _man(id, name, club, from, to, 300, 0, {"aa": 6, "bf": {club: 4}})


func _test_good_enough() -> void:
	_start()
	_leave(_man("a", "Joe Plain", "GEE", 2027, 2032, 250, 40, {"aa": 1}), 2032)
	_check(HallOfFame.book(GameState)["waiting"].is_empty(), "a good player isn't enough")
	_leave(_great("b", "Ned Farrant"), 2032)
	_leave(_man("c", "Luke Pascall", "RIC", 2027, 2032, 270, 900, {"aa": 5, "bf": {"RIC": 2}}), 2032)
	_check(_ids(HallOfFame.book(GameState)["waiting"]) == ["b", "c"], "a great and a goalkicker are: %s" % [_ids(HallOfFame.book(GameState)["waiting"])])
	_roll(2029)["brownlow"] = [{"id": "d", "club": "GEE"}]
	_roll(2030)["premier_side"] = ["d"]
	HallOfFame.book(GameState)["captains"]["2030"] = "d"
	var row := HallOfFame.row_of(GameState, _man("d", "Billy Hargrave", "HAW", 2027, 2032, 200))
	_check(row["brownlow"] == [2029] and row["flags"] == [[2030, "HAW"]] and row["as_captain"] == [2030], "medals and flags come off the honour roll: %s" % row)
	_leave(_great("b", "Ned Farrant"), 2032)
	_check(HallOfFame.book(GameState)["waiting"].size() == 2, "nobody is in the book twice")


func _test_real_men() -> void:
	_start()
	var p := {}
	for code in GameState.season.lists:
		for q in GameState.season.lists[code]:
			if str(q.get("real_name", "")) == "Scott Pendlebury":
				p = q
	_check(not p.is_empty(), "Scott Pendlebury is on a list")
	GameState.honour_roll = GameState.honour_roll.slice(0, 1)
	var row := HallOfFame.row_of(GameState, p)
	_check(row["norm_smith"] == [2010] and int(row["aa"]) >= 5 and float(row["score"]) >= HallOfFame.MARK, "his real medals count: %s" % row)
	_check(HallOfFame.real_flags()["Alastair Clarkson"].size() == 4, "a real coach's flags are on file")


func _test_wait_and_places() -> void:
	_start(2035)
	_leave(_great("a", "Ned Farrant"), 2032)
	_hold(2035)
	_check(HallOfFame.members(GameState).is_empty() and _told("").is_empty(), "three full seasons have to pass")
	_leave(_man("b", "Luke Pascall", "RIC", 2027, 2032, 300, 900, {"aa": 6, "bf": {"RIC": 4}}), 2032)
	_leave(_man("c", "Tim Gorman", "RIC", 2027, 2032, 300, 0, {"aa": 6, "bf": {"RIC": 3}}), 2032)
	_leave(_great("z", "Too Soon", "GEE", 2027, 2034), 2034)
	var n := _hold(2036)
	_check(n["in"] == ["b", "a"] and n["missed"] == "c", "the best two go in and the next one misses out: %s" % n)
	_check(HallOfFame.member(GameState, "c")["missed"] == [2036], "the year he missed is kept")
	_check(_told("Luke Pascall and Ned Farrant go into the Australian Football Hall of Fame").size() == 1, "the news says who")
	_check(_told("Tim Gorman misses out on the Australian Football Hall of Fame.").size() == 1, "and who missed out")
	n = _hold(2037)
	_check(n["in"] == ["c"] and n["missed"] == "", "he gets in the next year")
	_check(HallOfFame.members(GameState).size() == 3, "three are in")


func _test_nobody() -> void:
	_start()
	var n := _hold(2031)
	_check(n.is_empty() and _told("").is_empty() and not HallOfFame.waiting(GameState), "a year with nobody is quiet")
	# The week: once a year, in June.
	GameState.season_year = 2036
	_leave(_great("a", "Ned Farrant"), 2032)
	GameState.season_year = 2036
	GameState.hall["held"] = 0
	GameState.season.round_index = HallOfFame.ROUND - 2
	HallOfFame.week(GameState)
	_check(HallOfFame.members(GameState).is_empty(), "not before June")
	GameState.season.round_index = HallOfFame.ROUND - 1
	HallOfFame.week(GameState)
	_check(HallOfFame.members(GameState).size() == 1, "in June")
	_leave(_great("b", "Tim Gorman"), 2032)
	GameState.season_year = 2036
	HallOfFame.week(GameState)
	_check(HallOfFame.members(GameState).size() == 1, "once a year")
	GameState.season.round_index = 0


func _test_coaches() -> void:
	_start(2030)   # Hawthorn win all four flags, Sydney lose all four Grand Finals
	GameState.coaches["c_SYD"] = {"cid": "c_SYD", "status": "retired"}
	_check(HallOfFame.finished_coaches(GameState).is_empty(), "not while he coaches, and four lost Grand Finals aren't enough")
	GameState.coaches.erase("c_HAW")
	GameState.coach_archive["c_HAW"] = {"cid": "c_HAW"}
	var n := _hold(2031)
	_check(n["in"] == ["c_HAW"], "he goes in the year after he finishes: %s" % n)
	_check(str(n["state"]) == "none", "he was nothing to you, so it is news only")
	_check(HallOfFame.coached(HallOfFame.member(GameState, "c_HAW")) == "Coach HAW coached Hawthorn to four flags.", HallOfFame.coached(HallOfFame.member(GameState, "c_HAW")))
	GameState.club_eras["years"]["2030"]["NTH"]["coach"] = "Alastair Clarkson"
	GameState.club_eras["years"]["2030"]["NTH"]["cid"] = "c_clarko"   # in neither book: he has left the game
	_check(_ids(HallOfFame.finished_coaches(GameState)) == ["c_clarko"] and HallOfFame.finished_coaches(GameState)[0]["flags"].size() == 4,
			"a real coach's real flags count")


## Billy Hargrave captained you to the 2031 flag, won the Norm Smith and rates you, but you left him out of a
## final once; Corey Vance hates you.
func _carlton() -> void:
	_start(2043)
	var e := _roll(2031)
	e["premier"] = MINE
	e["premier_side"] = ["bh", "cv"]
	e["norm_smith"] = [{"id": "bh", "club": MINE}]
	HallOfFame.book(GameState)["captains"]["2031"] = "bh"
	GameState.relations = {}
	Opinion.change(GameState.relations, "p:bh", -8, "You left him out of a final", 2029, "Semi Final")
	for i in 3:
		Opinion.change(GameState.relations, "p:bh", 20, "You won a flag together", 2031, "Grand Final")
	for i in 3:
		Opinion.change(GameState.relations, "p:cv", -20, "You traded him", 2031, "Off-season")
	var b := _man("bh", "Billy Hargrave", MINE, 2027, 2040, 284, 120, {"aa": 6, "bf": {MINE: 3}})
	b.merge({"drafted_club": MINE, "drafted_year": 2027, "drafted_pick": 34})
	_leave(b, 2040)
	_roll(2029)["brownlow"] = [{"id": "cv", "club": MINE}]
	var c := _man("cv", "Corey Vance", MINE, 2027, 2040, 271, 0, {"aa": 6, "bf": {MINE: 1}})
	c["career"]["stints"] = [[MINE, 2027, 2031, 102, 0], ["GEE", 2032, 2040, 169, 0]]
	_leave(c, 2040)
	Departures.add(GameState.career_facts, "cv", 2031, "", MINE, "traded", "GEE", {"coach": Departures.YOU})
	GameState.season_year = 2044
	for p in GameState.my_list:
		p["career"] = Career.fresh()
		p["career"].merge({"games": 60, "stints": [[MINE, 2042, 2043, 40, 0]]}, true)
		p["age"] = 26.0
	GameState.my_list[0]["career"]["stints"] = [[MINE, 2036, 2043, 120, 0]]
	GameState.my_list[1]["career"]["stints"] = [[MINE, 2038, 2043, 100, 0]]
	GameState.my_list[2]["age"] = 19.5


func _test_your_night() -> void:
	_carlton()
	var n := _hold(2044)
	_check(str(n["state"]) == "due" and HallOfFame.waiting(GameState) and HallNight.opens_itself(), "your night waits: %s" % n)
	_check(n["asks"] == "bh", "the one who rates you asks")
	_check(n["options"].map(func(o): return o["kind"]) == ["best", "hard", "start"], "three things to talk about: %s" % [n["options"]])
	_check(str(n["options"][0]["words"]) == "Talk about the 2031 Grand Final" and str(n["options"][0]["about"]) == "Hargrave won the Norm Smith Medal that day.", str(n["options"][0]))
	_check(str(n["options"][1]["about"]) == "In 2029 you left Hargrave out of a final.", str(n["options"][1]))
	_check(str(n["options"][2]["about"]) == "Carlton drafted Hargrave with pick 34 in 2027.", str(n["options"][2]))
	HallOfFame.season_end(GameState)
	_check(not HallOfFame.waiting(GameState), "it is over once the season is")


## One who rates you but hardly played for you thanks you, and asks for no speech.
func _test_hardly_knew_you() -> void:
	_carlton()
	HallOfFame.member(GameState, "bh")["spells"] = [["GEE", 2027, 2038, 240, 100], [MINE, 2039, 2040, 44, 20]]
	var n := _hold(2044)
	_check(str(n["asks"]) == "" and (n["options"] as Array).is_empty(), "two seasons is too few to ask: %s" % n)
	_check(str(n["state"]) == "due" and HallOfFame.thanks(GameState, HallOfFame.member(GameState, "bh")).begins_with("Hargrave thanked you in his speech."), "he thanks you")


func _test_speeches() -> void:
	for kind in ["best", "hard", "start"]:
		_carlton()
		_hold(2044)
		var i := ["best", "hard", "start"].find(kind)
		var row := HallOfFame.member(GameState, "bh")
		var them := _ids(HallOfFame.audience(GameState, row, kind))
		_check(them.size() == (1 if kind == "start" else 2), "%s reaches the right players: %s" % [kind, them])
		var respect := Promises.respect(GameState)
		_check(HallOfFame.speak(GameState, i) != "", "the speech is given")
		var want := {"best": 3.0, "hard": -2.0, "start": 2.0}[kind] as float
		for p in GameState.my_list:
			_check(is_equal_approx(Opinion.live(GameState.relations, Opinion.player_key(str(p["id"]))), want if them.has(str(p["id"])) else 0.0),
					"%s moves only them" % kind)
		_check(Promises.respect(GameState) - respect == (HallOfFame.HONEST if kind == "hard" else 0), "%s and your Respect" % kind)
		_check(HallOfFame.speak(GameState, i) == "" and not HallOfFame.waiting(GameState), "once only")


func _test_never_forgave() -> void:
	_carlton()
	_hold(2044)
	var said := HallOfFame.thanks(GameState, HallOfFame.member(GameState, "cv"))
	_check(said.begins_with("You traded Vance to Geelong in 2031. Vance has never forgiven you. \""), said)
	_check(HallOfFame.thanks(GameState, HallOfFame.member(GameState, "bh")).begins_with("Hargrave thanked you in his speech."), "one who rates you")
	HallOfFame.member(GameState, "bh")["thought"] = 50
	_check(not HallOfFame.thanks(GameState, HallOfFame.member(GameState, "bh")).contains("you"), "one with no view either way")


## The good years he had with you are wiped when he leaves the club or retires (Opinion.drop_other_clubs). He
## still remembers them on his night.
func _test_remembers() -> void:
	for how in ["retired", "traded"]:
		_carlton()
		GameState.relations = {}
		HallOfFame.book(GameState)["waiting"] = HallOfFame.book(GameState)["waiting"].filter(func(r): return str(r["id"]) != "bh")
		var p := _man("bh", "Billy Hargrave", MINE, 2027, 2040, 284, 120, {"aa": 6, "bf": {MINE: 3}})
		GameState.season_year = 2040
		for i in 14:
			Opinion.grow(GameState.relations, "p:bh", "good_years", 2027 + i, "Off-season", MINE, 1.0, "you", func(_k, _n): return "")
		var before := Opinion.opinion(Opinion.value(GameState.relations, "p:bh"))
		_check(before >= HallOfFame.RATES_YOU, "good years win him over: %d" % before)
		GameState.season.lists[MINE].append(p)
		if how == "traded":
			HallOfFame.remember(GameState)
			p["club"] = "GEE"
		GameState.season.lists[MINE].erase(p)
		if how == "retired":
			HallOfFame.leave(GameState, p)
		Opinion.drop_other_clubs(GameState.relations, {})
		if how == "traded":
			HallOfFame.leave(GameState, p)
		_check(Opinion.opinion(Opinion.value(GameState.relations, "p:bh")) == 50, "the marks are gone")
		_check(int(HallOfFame.member(GameState, "bh").get("thought", -1)) == before, "%s: he remembers" % how)
		_check(not (HallOfFame.book(GameState)["thoughts"] as Dictionary).has("bh"), "%s: kept once" % how)
		GameState.season_year = 2044
		_check(str(_hold(2044)["asks"]) == "bh", "%s: he asks you to speak" % how)


func _test_not_yours() -> void:
	_carlton()
	for e in GameState.honour_roll:
		e["my_club"] = "SYD"
	var n := _hold(2044)
	_check(str(n["state"]) == "none" and not HallOfFame.waiting(GameState) and _told("go into the").size() == 1, "men you never coached are only news")
	_carlton()
	GameState.coach_arcs = CoachArcs.new_state() if not (GameState.coach_arcs is Dictionary) or GameState.coach_arcs.is_empty() else GameState.coach_arcs
	GameState.coach_arcs["past"] = [{"name": "Old Coach", "from": 2027, "to": 2041, "why": "retired", "record": [], "story": []}]
	_check(HallOfFame.years_with_you(GameState, HallOfFame.member(GameState, "bh")).is_empty(), "an heir never coached the old coach's men")


func _test_old_coach() -> void:
	_start(2035)
	for y in [2029, 2031]:
		GameState.club_eras["years"][str(y)][MINE]["end"] = "flag"
	for y in GameState.club_eras["years"]:
		GameState.club_eras["years"][y]["HAW"]["end"] = ""
		if int(y) <= 2034:
			GameState.club_eras["years"][y][MINE].merge({"cid": "was_you_0", "coach": "Sam Doyle"}, true)
	GameState.coach_name = "Jack Doyle"
	var l := Heirs.line(GameState)
	l["n"] = 1
	l["heir"] = {"rel": "son", "of": "Sam Doyle", "year": 2034}
	GameState.coach_arcs["past"] = [{"name": "Sam Doyle", "from": 2027, "to": 2034, "why": "retired", "record": [], "story": []}]
	var n := _hold(2035)
	_check(n["in"] == ["was_you_0"] and n["asks"] == "was_you_0" and str(n["state"]) == "due", "your old coach goes in and his heir speaks: %s" % n)
	_check(HallOfFame.ask_line(GameState, HallOfFame.member(GameState, "was_you_0")).begins_with("Your dad has asked you"), "asked by his dad")
	_check(str(n["options"][0]["about"]) == "Sam Doyle coached Carlton to the 2029 and 2031 flags.", str(n["options"]))
	_check(HallOfFame.speak(GameState, 0) != "", "he speaks")


## A man really retires through the game's own rollover path, and the book has him.
func _test_real_retirement() -> void:
	_start(2027)
	var p := {}
	for q in GameState.season.lists["COL"]:
		if str(q.get("real_name", "")) == "Scott Pendlebury":
			p = q
	GameState._career_over(p)
	_check(_ids(HallOfFame.book(GameState)["waiting"]) == [str(p["id"])], "a great goes in the book as he retires")


func _test_save_and_old_save() -> void:
	_carlton()
	_hold(2044)
	GameState.season_year = 2044
	_check(GameState.save_career() and GameState.load_career(), "saved and loaded")
	_check(HallOfFame.waiting(GameState) and HallOfFame.members(GameState).size() == 2 and str(HallOfFame.book(GameState)["night"]["asks"]) == "bh", "the night is kept")
	_check(HallOfFame.speak(GameState, 0) != "", "and can be answered")
	# A save from before it: the men who had gone, from what it kept.
	_start(2035)
	_roll(2029)["brownlow"] = [{"id": "old", "club": "GEE"}]
	_roll(2030)["brownlow"] = [{"id": "old", "club": "GEE"}]
	_roll(2032)["brownlow"] = [{"id": "old", "club": "GEE"}]
	_roll(2031)["coleman"] = [{"id": "old", "club": "GEE"}]
	GameState.departed_names["old"] = {"generic_name": "Ned Farrant", "first": "Ned", "last": "Farrant", "year": 2032, "club": "GEE", "played": [["GEE", 290, 350]]}
	GameState.departed_names["ok"] = {"generic_name": "Joe Plain", "year": 2032, "club": "GEE", "played": [["GEE", 150, 20]]}
	HallOfFame.backfill(GameState)
	_check(_ids(HallOfFame.book(GameState)["waiting"]) == ["old"], "an older save's greats wait too: %s" % [_ids(HallOfFame.book(GameState)["waiting"])])
	_check(_hold(2036)["in"] == ["old"], "and go in")
	# One from before the games were kept: a real man's games are the ones he had when the career began.
	GameState.hall = {}
	GameState.departed_names = {}
	for p in GameDB.players:
		if str(p.get("real_name", "")) == "Scott Pendlebury":
			GameState.departed_names[str(p["id"])] = {"real_name": "Scott Pendlebury", "first": "Scott", "last": "Pendlebury", "year": 2028, "club": "COL"}
	GameState.honour_roll = GameState.honour_roll.slice(0, 2)
	HallOfFame.backfill(GameState)
	var old: Array = HallOfFame.book(GameState)["waiting"]
	_check(old.size() == 1 and HallOfFame.about(old[0]).begins_with("Scott Pendlebury played more than 425 games for Collingwood"), "an older save: %s" % [old])


func _test_words() -> void:
	_carlton()
	_leave(_man("lp", "Luke Pascall", "RIC", 2027, 2040, 231, 700, {"aa": 6, "bf": {"RIC": 2}}), 2040)
	var n := _hold(2044)
	_check(n["missed"] == "lp", "Pascall misses out")
	var lines := [HallOfFame.about(HallOfFame.member(GameState, "bh")), HallOfFame.about(HallOfFame.member(GameState, "cv")), HallOfFame.missed_line(HallOfFame.member(GameState, "lp"))]
	_check(lines[0] == "Billy Hargrave played 284 games for Carlton. Hargrave made the All-Australian team six times, captained Carlton to the 2031 flag and won a Norm Smith Medal.", lines[0])
	_check(lines[2] == "Luke Pascall kicked 700 goals for Richmond, but he missed out.", lines[2])
	for o in n["options"]:
		lines += [o["words"], o["about"], o["said"]]
		for side in HallOfFame.does(GameState, HallOfFame.member(GameState, "bh"), o["kind"]).values():
			for s in side:
				lines += [s[1], s[2]]
	for id in n["in"]:
		lines.append(HallOfFame.thanks(GameState, HallOfFame.member(GameState, id)))
	for item in _told(""):
		lines += [item["headline"], item["standfirst"]]
	lines.append(HallOfFame.ask_line(GameState, HallOfFame.member(GameState, "bh")))
	for l in lines:
		print("  ", l)
		_check(CopyRules.check(str(l)).is_empty(), "the copy rules: %s %s" % [CopyRules.check(str(l)), l])
		_check(not str(l).contains("Hall of Fame") or str(l).contains(HallOfFame.CALLED), "always its full name: %s" % l)


func _test_pages(tree: SceneTree) -> void:
	for size in [Vector2i(390, 844), Vector2i(1280, 720)]:
		_carlton()
		_hold(2044)
		tree.root.size = size
		var host := Control.new()
		host.set_anchors_preset(Control.PRESET_FULL_RECT)
		tree.root.add_child(host)
		var seen := [0]
		HallNight.open(host, func(): seen[0] += 1)
		await tree.process_frame
		_check(host.find_child("HallSpeak_2", true, false) != null and host.find_child("HallThanks", true, false) != null, "the night's sheet at %s" % size)
		_check(not HallNight.opens_itself() and HallOfFame.waiting(GameState), "opened by itself once")
		_check(HallNight.back(host) and seen[0] == 1, "Back closes it")
		await tree.process_frame
		HallNight.open(host, func(): seen[0] += 1)
		await tree.process_frame
		(host.get_node(HallNight.SHEET).find_child("HallSpeak_0", true, false) as Button).pressed.emit()
		await tree.process_frame
		await tree.process_frame
		_check(host.find_child("HallSaid", true, false) != null, "what happened is said")
		(host.get_node(HallNight.SHEET).find_child("HallDone", true, false) as Button).pressed.emit()
		_check(seen[0] == 2 and not HallOfFame.waiting(GameState), "Done ends it")
		host.queue_free()
		var almanac: Control = load("res://scenes/AlmanacScene.tscn").instantiate()
		tree.root.add_child(almanac)
		await tree.process_frame
		_check(almanac.find_child("HallOfFame", true, false) != null and almanac.find_child("HallYear_2044", true, false) != null, "the Club Almanac has it at %s" % size)
		almanac.queue_free()
		await tree.process_frame
