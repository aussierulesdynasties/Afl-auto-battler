extends RefCounted
## Run by tests/run_farewell_tests.gd (suite "farewell").
## A club great's goodbye (Farewell.gd, director 2026-12-31): the words, what he
## won before the career (PastHonours), each kind of goodbye, what is said of you
## and him, that nothing off the record is claimed, and one real off-season in
## which a great of yours finishes: his goodbye is on the almanac's page, on the
## wrap, and the same after a save and reload. No match is played: the seasons are
## made up, the off-season is the game's own.

var _tree: SceneTree
var checks := 0
var failures: Array[String] = []

## Seeded: the career and its off-season run from SUITE_SEED.
const SUITE_SEED := 2027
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
	GameState.save_path = "user://test_farewell.save"
	GameState.settings_path = "user://test_farewell.cfg"
	GameState.delete_saved_career()
	_t("_test_words")
	_t("_test_past_honours")
	_t("_test_one_club")
	_t("_test_came_back")
	_t("_test_fell_out")
	_t("_test_no_flag_claims")
	_t("_test_you_and_him")
	_t("_test_real_offseason")
	await _t("_test_on_the_screens")
	GameState.reset()
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Farewell", self))
	for f in failures:
		print("  FAIL: " + f)


## A real player of today's lists, as a copy.
func _man(club: String, last: String) -> Dictionary:
	for p in GameDB.club_list(club):
		if str(p.get("last", "")) == last:
			return p.duplicate(true)
	_check(false, "(setup) no %s at %s" % [last, club])
	return {}


func _seasons(p: Dictionary, club: String, from: int, to: int, games: int, goals := 0) -> void:
	for y in range(from, to + 1):
		Career.add_season(p, y, club, games, goals, {"games": games, "s": {}})


func _ctx(p: Dictionary, roll := [], rel := {}, facts := {}, last_year := 2033) -> Dictionary:
	var coached := {}
	for e in roll:
		coached[int(e["year"])] = str(e.get("my_club", ""))
	return {"name": GameDB.player_display_name(p), "honour_roll": roll, "coached": coached, "relations": rel,
			"facts": facts, "year": 2034, "club": "", "last_year": last_year, "medical": false,
			"club_name": func(c): return GameDB.club_name(c), "player_name": func(i): return "Sam Hill" if i == "k1" else ""}


## A roll of seasons you coached `club` in, `flags` {year: side} the ones it won.
func _roll(club: String, from: int, to: int, flags := {}) -> Array:
	var out := []
	for y in range(from, to + 1):
		out.append({"year": y, "my_club": club, "premier": club if flags.has(y) else "", "premier_side": flags.get(y, [])})
	return out


func _said(told: Dictionary) -> String:
	return " ".join(PackedStringArray(told.get("paras", [])))


func _test_words() -> void:
	_check(CareerTale.validate(Farewell.bank()).is_empty(), "Every phrase uses only its slots: %s" % [CareerTale.validate(Farewell.bank())])
	for part in Farewell.bank():
		for ph in Farewell.bank()[part]["coach"]:
			_check(CopyRules.check(str(ph).replace("_", "")).is_empty() and not str(ph).contains("—"),
					"\"%s\" keeps the copy rules" % ph)
	for k in ["fell_out", "came_back", "one_club", "premier", "no_flag", "games"]:
		_check(Farewell.bank().has("title_" + k), "A %s goodbye has a headline" % k)


func _test_past_honours() -> void:
	var cripps := PastHonours.of(_man("CAR", "Cripps"))
	_check(cripps["brownlow"] == [2022, 2024], "Cripps's Brownlows: %s" % [cripps["brownlow"]])
	var wines := PastHonours.of(_man("PAD", "Wines"))
	_check(wines["brownlow"] == [2021] and (wines["bf"].get("PAD", []) as Array).has(2021), "Port's code reads: %s" % wines)
	var pend := PastHonours.of(_man("COL", "Pendlebury"))
	_check(pend["norm_smith"] == [2010] and pend["flags"].has([2010, "COL"]) and pend["flags"].has([2023, "COL"]),
			"Pendlebury's Norm Smith and flags: %s" % pend)
	var bont := _man("WBD", "Bontempelli")
	_seasons(bont, "WBD", 2026, 2027, 20)
	var h := PastHonours.of(bont)
	_check((h["bf"]["WBD"] as Array).size() == 7 and (h["aa"] as Array).has(2026), "2026 counts, as a career starts after it: %s" % h)
	h = PastHonours.of(bont, [{"year": 2026}])
	_check((h["bf"]["WBD"] as Array).size() == 6 and not (h["aa"] as Array).has(2026), "A season on the career's roll is not read twice")
	# A Port man of the same name as nobody: another club's honour is never his.
	var fake := {"first": "Patrick", "last": "Cripps", "career": {"games": 9, "goals": 0, "stints": [["GEE", 2022, 2024, 9, 0]], "through": 2024, "unknown": []}}
	h = PastHonours.of(fake)
	_check((h["brownlow"] as Array).is_empty() and (h["bf"] as Dictionary).is_empty(), "A namesake at another club has none of it")
	_check((PastHonours.of({"first": "New", "last": "Kid"})["flags"] as Array).is_empty(), "A kid who had not played has nothing")


func _test_one_club() -> void:
	var p := _man("WBD", "Bontempelli")
	var id := str(p["id"])
	_seasons(p, "WBD", 2026, 2029, 23, 15)
	p["honours"] = {"bf": {"WBD": 1}, "aa": 1, "captain": {"WBD": 3}}
	p["talked_round"] = true
	p["play_on"] = 2029
	var roll := _roll("WBD", 2027, 2029, {2028: [id]})
	roll[1]["brownlow"] = [{"id": id, "votes": 30}]
	var told := Farewell.tell(p, "WBD", _ctx(p, roll, {}, {}, 2029))
	var said := _said(told)
	_check(told["title"] == "%d games, one club" % int(Almanac.club_totals(p, "WBD")["games"]), "One club leads: %s" % told["title"])
	for want in ["every one of them for us", "pick 4 in 2013", "here for the 2016 flag and played in the 2028 premiership",
			"won the 2028 Brownlow and the Charles Sutton Medal eight times", "captained us for three years",
			"You coached him for three years", "a year ago", "23 games"]:
		_check(said.contains(want), "Bontempelli's goodbye says \"%s\": %s" % [want, said])
	p["play_on"] = 2028
	_check(not _said(Farewell.tell(p, "WBD", _ctx(p, roll, {}, {}, 2029))).contains("one more"), "Only the season he was talked into is told as one")
	# Cunningham was a 2011 rookie moved up at pick 107 the next year, his debut season.
	var c := _man("SYD", "Cunningham")
	_check(not _said(Farewell.tell(c, "SYD", _ctx(c))).contains("pick"), "A rookie moved up is not told as a late pick")
	c = _man("SYD", "Lloyd")
	_check(not _said(Farewell.tell(c, "SYD", _ctx(c))).contains("draft"), "Nor is a veteran put back on the rookie list told as found there")
	var r := _man("FRE", "Ryan")
	_check(_said(Farewell.tell(r, "FRE", _ctx(r))).contains("pick 66 in 2016, after 65 other blokes"), "A late pick is")
	_check(Farewell.tell(p, "GEE", _ctx(p)).is_empty(), "No goodbye from a club he never played for")


func _test_came_back() -> void:
	var p := _man("FRE", "Serong")
	var id := str(p["id"])
	_seasons(p, "FRE", 2026, 2028, 23)
	_seasons(p, "CAR", 2029, 2030, 22)
	_seasons(p, "FRE", 2031, 2033, 20)
	var facts := {}
	Departures.add(facts, id, 2028, "", "FRE", "traded", "CAR", {"coach": "you", "asked": "home", "got": ["pick:2028:1:CAR#5=k1"]})
	var told := Farewell.tell(p, "FRE", _ctx(p, _roll("FRE", 2027, 2033, {2033: [id]}), {}, facts))
	var said := _said(told)
	_check(told["kind"] == "came_back", "He came back: %s" % told["kind"])
	_check(said.contains("He wanted to go home, so we traded him to Carlton in 2028 for pick 5 (Sam Hill). He came back in 2031, and won a flag with us in 2033."),
			"How he left, and what he came back for: %s" % said)
	_check(said.count("2033") == 1, "The flag he came back for is said once: %s" % said)
	_check(said.contains("You coached him for five years"), "The two years at Carlton are not yours: %s" % said)
	for how in [["delisted", "We delisted him in 2028, and Carlton took him."], ["free_agent", "He walked to Carlton as a free agent in 2028."],
			["traded", "We traded him to Carlton in 2028 for Sam Hill."]]:
		facts = {}
		Departures.add(facts, id, 2028, "", "FRE", how[0], "CAR", {"coach": "you", "got": ["k1"] if how[0] == "traded" else []})
		said = _said(Farewell.tell(p, "FRE", _ctx(p, [], {}, facts)))
		_check(said.contains(how[1]), "%s: %s" % [how[0], said])
	# A real move nobody wrote down: where and when, never why.
	var g := _man("HAW", "Gunston")
	said = _said(Farewell.tell(g, "HAW", _ctx(g)))
	_check(said.contains("He came to us from Adelaide in 2012. He left for Brisbane after 2022. He came back in 2024."), "Gunston's real moves: %s" % said)


func _test_fell_out() -> void:
	var p := _man("FRE", "Brayshaw")
	var id := str(p["id"])
	_seasons(p, "FRE", 2026, 2033, 21)
	var key := Opinion.player_key(id)
	var rel := {}
	Opinion.change(rel, key, -20, "You took the armband off him", 2030, "Round 9")
	Opinion.change(rel, key, -16, "You left him out of the final", 2031, "Grand Final")
	var told := Farewell.tell(p, "FRE", _ctx(p, _roll("FRE", 2027, 2033, {2031: ["zz"]}), rel))
	var said := _said(told)
	_check(told["title"] == "He never forgot it", "The falling out leads: %s" % told["title"])
	_check(said.contains("You took the armband off him in 2030. You left him out of the final in 2031, and we won the flag without him. He never forgot it."),
			"What you did, in order, and how it ended: %s" % said)
	_check(said.count("flag") == 1, "The flag he missed is said once: %s" % said)
	_check(not said.contains("never got a flag"), "He was there when the club won one")
	Opinion.change(rel, key, -20, "You called him out in the press", 2032, "Round 2")
	Opinion.change(rel, key, -20, "You called him out in the press", 2033, "Round 5")
	said = _said(Farewell.tell(p, "FRE", _ctx(p, _roll("FRE", 2027, 2033), rel)))
	_check(said.count("called him out") == 1 and said.contains("stopped listening to you"), "Twice is said once: %s" % said)


func _test_no_flag_claims() -> void:
	var p := _man("CAR", "Cripps")
	var told := Farewell.tell(p, "CAR", _ctx(p))
	_check(told["title"] == "Everything but a flag" and _said(told).contains("He never got a flag. He won the 2022 and 2024 Brownlows"),
			"A great without one: %s" % told)
	var ryan := _man("FRE", "Ryan")
	_check(Farewell.tell(ryan, "FRE", _ctx(ryan))["title"] == "%d games, no flag" % int(Almanac.club_totals(ryan, "FRE")["games"]),
			"A best and fairest and two All-Australian sides are not everything")
	(Career.of(p)["unknown"] as Array).append([2027, 2028])
	_check(not _said(Farewell.tell(p, "CAR", _ctx(p))).contains("never got a flag"), "Seasons off the record: nothing is claimed")
	# One at another club, none with us.
	p = _man("CAR", "Cripps")
	_seasons(p, "GEE", 2026, 2027, 20)
	_seasons(p, "CAR", 2028, 2029, 20)
	var roll := [{"year": 2027, "my_club": "CAR", "premier": "GEE", "premier_side": [str(p["id"])]}]
	var said := _said(Farewell.tell(p, "CAR", _ctx(p, roll)))
	_check(said.contains("He was at Geelong for their 2027 flag, but he never got one with us."), "A flag elsewhere: %s" % said)
	# Seasons you never coached him: nothing about you.
	_check(not said.contains("You "), "You never coached him, so nothing is said of you: %s" % said)


func _test_you_and_him() -> void:
	var p := _man("FRE", "Brayshaw")
	_seasons(p, "FRE", 2026, 2033, 21)
	var key := Opinion.player_key(str(p["id"]))
	var roll := _roll("FRE", 2027, 2033, {2028: [str(p["id"])]})
	var good := {}
	Opinion.change(good, key, 20, "You gave him his chance to play in the Grand Final", 2028, "Grand Final")
	var said := _said(Farewell.tell(p, "FRE", _ctx(p, roll, good)))
	_check(said.contains("Grand Final in 2028, and we won it. He goes out trusting you."), "A chance that paid: %s" % said)
	var mended := {}
	Opinion.change(mended, key, -12, "You promised him a game and left him out", 2027, "Round 3")
	for i in 4:
		Opinion.change(mended, key, 12, "Something of his own", 2030, "Round %d" % i)
	said = _said(Farewell.tell(p, "FRE", _ctx(p, roll, mended)))
	_check(said.contains("left him out in 2027. He got past it, and he goes out trusting you.") and not said.contains("Something"),
			"A hurt he got past: %s" % said)
	# The captaincy costs little trust and is a big part of his story.
	var cap := {}
	Opinion.change(cap, key, Captaincy.STRIPPED_TRUST, "You took the armband off him", 2029, "Round 9")
	for i in 3:
		Opinion.change(cap, key, -6, "You did reason %d" % i, 2030, "Round %d" % i)
	_check(_said(Farewell.tell(p, "FRE", _ctx(p, roll, cap))).contains("You took the armband off him in 2029."), "The armband is always said")
	# A final he was left out of is a live mark, not a logged reason.
	var out := {}
	Opinion.add_raw(out, key, "dropped_final", -26.0, 0.4, "selection", "Left out of a final while fit", 2032, "Semi Finals", "FRE")
	Opinion.add_raw(out, key, "coach_left", -2.6, 0.5, "staff", "His coach left the club", 2032, "", "FRE")
	var told := Farewell.tell(p, "FRE", _ctx(p, roll, out))
	_check(_said(told).ends_with("You left him out of a final in 2032. By the end he'd stopped listening to you.") and told["kind"] == "fell_out",
			"The final still hurts: %s" % _said(told))
	said = _said(Farewell.tell(p, "FRE", _ctx(p, roll)))
	_check(said.ends_with("You coached him for seven years."), "Nothing between you: only the years: %s" % said)
	var ctx := _ctx(p, roll)
	ctx["medical"] = true
	_check(_said(Farewell.tell(p, "FRE", ctx)).contains("The doctors ended it, not his footy."), "The medical panel's man")


## Your great finishes in the game's own off-season: a goodbye on the page, once.
func _test_real_offseason() -> void:
	GameState.reset()
	GameState.start_season("COL", GameDB.club_list("COL"))
	GameState.tutorials = false
	var year := int(GameState.season_year)
	var season: Season = GameState.season
	season.round_index = season.fixture.size()   # no match is played: the season is over
	GameState.honour_roll = [{"year": year, "my_club": "COL", "premier": "", "premier_side": []}]
	GameState.almanac = [{"year": year, "club": "COL", "legends": [], Almanac.PARTS_KEY: {}, Almanac.STORY_KEY: ""}]
	var great := {}
	for p in GameState.my_list:
		if str(p["last"]) == "Pendlebury":
			great = p
	great["age"] = 40.0
	Opinion.change(GameState.relations, Opinion.player_key(str(great["id"])), 20, "You gave him his chance to play in the Grand Final", year, "Grand Final")
	GameState.open_offseason()
	_check(GameState.retiring_now(great), "(setup) he finishes this off-season")
	_check(GameState.begin_intake_draft(), "The draft opens")
	var guard := 0
	while not GameState.draft.is_finished() and guard < 500:
		guard += 1
		GameState.draft.auto_until_user_turn()
		if GameState.draft.is_user_turn():
			GameState.draft.pick_for_me()
	_check(GameState.finish_intake_draft(), "The rollover commits")
	var gone := Almanac.goodbyes(GameState.almanac, int(GameState.season_year), "COL")
	var his := gone.filter(func(l): return str(l["id"]) == str(great["id"]))
	_check(his.size() == 1, "His goodbye is written once: %s" % [gone.map(func(l): return l["name"])])
	if his.is_empty():
		return
	var said := _said(his[0]["farewell"])
	_check(said.get_slice(".", 0).contains("Scott Pendlebury") and said.contains("2010 Norm Smith")
			and said.contains("You coached him for one year. You gave him his chance"), "His whole goodbye: %s" % said)
	_check(gone.all(func(l): return not (l["why"] as Array).is_empty()), "Greats only")
	_check(Almanac.goodbyes(GameState.almanac, int(GameState.season_year) + 1, "COL").is_empty()
			and Almanac.goodbyes(GameState.almanac, int(GameState.season_year), "GEE").is_empty(),
			"It is for this off-season and this club")
	var was := JSON.stringify(GameState.almanac)
	_check(GameState.save_career() and GameState.load_career() and JSON.stringify(GameState.almanac) == was,
			"The goodbye is the same after a save and reload")


## The farewells on the almanac's newest season: behind its poster, which is opened first, or straight
## on the page where the posters can't be drawn.
func _newest_page() -> Node:
	var small: Button = _tree.root.find_child("SeasonPoster_%d" % int(GameState.almanac[-1]["year"]), true, false)
	if small != null:
		small.pressed.emit()
	return _tree.root.find_child("Farewells", true, false)


## The wrap before Round 1 and the almanac's page both show it, and an older page without one still opens.
func _test_on_the_screens() -> void:
	var gone := Almanac.goodbyes(GameState.almanac, int(GameState.season_year), str(GameState.my_club))
	if gone.is_empty():
		_check(false, "(setup) the off-season left a goodbye")
		return
	var title := str(gone[0]["farewell"]["title"])
	GameState.tutorials = false
	_tree.change_scene_to_file("res://scenes/HubScene.tscn")
	for i in 8:
		await _tree.process_frame
	var wrap := _tree.root.find_child("WrapGoodbyes", true, false)
	_check(wrap != null and _shows(wrap, title), "The wrap shows the goodbye")
	_tree.change_scene_to_file("res://scenes/AlmanacScene.tscn")
	for i in 8:
		await _tree.process_frame
	var page := _newest_page()
	_check(page != null and _shows(page, title), "The almanac's page keeps it")
	for l in GameState.almanac[-1]["legends"]:
		l.erase("farewell")
	_tree.reload_current_scene()
	for i in 8:
		await _tree.process_frame
	page = _newest_page()
	_check(page != null and _shows(page, str(gone[0]["name"])) and not _shows(page, title), "An older page still says who left")


func _shows(under: Node, words: String) -> bool:
	return under.find_children("*", "Label", true, false).any(func(l): return (l as Label).text.contains(words))
