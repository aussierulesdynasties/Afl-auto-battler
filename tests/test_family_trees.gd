extends RefCounted
## Run by tests/run_family_trees_tests.gd (suite "family_trees").
## Footy families (FamilyTree.gd, FamilyPage.gd; director 2026-12-31): the real families a career opens
## with and their words, made-up fathers, sons and grandsons, what a man's card keeps when he goes, a card
## from an older save, no made-up brother for a man whose real family is known, and the page and the sheet
## by real taps. Families are staged on a real career's players; no match is played.

const SUITE_SEED := 2027
const CLUB := "COL"
const Ran := preload("res://tests/functions_ran.gd")
const Tap := preload("res://tests/tap.gd")
const Sheets := preload("res://tests/screens/sheets.gd")

var checks := 0
var failures: Array[String] = []
var _tree: SceneTree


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
	GameState.save_path = "user://test_family_trees.save"
	GameState.settings_path = "user://test_family_trees.cfg"
	GameState.delete_saved_career()
	for key in FirstVisitIntro.TEXT:
		GameState.set_setting("seen_%s_intro" % key, true)
	_tree.root.size = Vector2i(390, 844)
	GameState.reset()
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	GameState.tutorials = false
	_t("_test_real_families")
	_t("_test_words")
	_t("_test_no_made_up_brother")
	_t("_test_three_generations")
	_t("_test_lines_of_the_tree")
	_t("_test_kept_when_he_goes")
	_t("_test_older_save")
	_t("_test_who_is_left_out")
	await _t("_test_page")
	await _t("_test_sheet")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Family trees", self))
	for f in failures:
		print("  FAIL: " + f)


func _listed(name: String) -> Dictionary:
	for code in GameState.season.lists:
		for p in GameState.season.lists[code]:
			if GameDB.player_display_name(p) == name:
				return p
	return {}


## The family called `name` with a man called `first` in it.
func _family(name: String, first := "") -> Dictionary:
	for f in FamilyTree.all(GameState):
		if str(f["name"]) == name and (first == "" or (f["men"] as Array).any(func(m): return str(m[0]["first"]) == first)):
			return f
	return {}


## A family as text: each man's depth, name and tie.
func _drawn(f: Dictionary) -> Array:
	return (f.get("men", []) as Array).map(func(m): return "%d %s %s" % [m[1], m[0]["name"], m[0]["is"]])


## A man on our list made up for a test: a copy of one of ours with no family of his own.
func _man(id: String, name: String, born: int, family := []) -> Dictionary:
	var p: Dictionary = _listed("Scott Pendlebury").duplicate(true)
	p.merge({"id": id, "generated": true, "generic_name": name, "name": name, "real_name": "", "first": "", "last": "",
			"dob": "%d-03-01" % born, "family": family, "club": CLUB, "career": Career.fresh()}, true)
	return p


func _son(id: String) -> Array:
	return [{"relation": "son of", "id": id, "club": CLUB, "former": true}]


func _test_real_families() -> void:
	var all := FamilyTree.all(GameState)
	_check(all.size() >= 25, "a career opens with its real families (%d)" % all.size())
	_check(str(all[0]["name"]) == "Daicos" and bool(all[0]["ours"]), "ours come first, the biggest first")
	_check(_drawn(all[0]) == ["0 Peter Daicos ", "1 Josh Daicos Peter's son", "1 Nick Daicos Peter's son"], "Daicos: %s" % [_drawn(all[0])])
	_check(FamilyTree.first_names(all[0]) == "Peter, Josh and Nick", "who is in it: " + FamilyTree.first_names(all[0]))
	_check(_drawn(_family("King")) == ["0 Ben King ", "0 Max King Ben's twin brother"], "twins: %s" % [_drawn(_family("King"))])
	_check(_drawn(_family("Duursma")).size() == 3, "three brothers are one family")
	_check(_drawn(_family("Rioli")) == ["0 Maurice Rioli senior ", "1 Maurice Rioli junior Maurice's son"],
			"a father and son of one name are told apart: %s" % [_drawn(_family("Rioli"))])
	_check(bool(_family("Henry")["ours"]), "a man who played for us makes his family one of ours")
	_check(str(_family("De Koning").get("name", "")) == "De Koning", "a surname of two words is whole")
	var seen := {}
	var last := [true, 99]
	for f in all:
		var now := [bool(f["ours"]), (f["men"] as Array).size()]
		_check(not (now[0] and not last[0]) and (now[0] != last[0] or now[1] <= last[1]), "%s stands in its place" % f["name"])
		last = now
		for m in f["men"]:
			_check(not seen.has(m[0]["id"]), "%s is on one tree only" % m[0]["name"])
			seen[m[0]["id"]] = true
	var josh := _listed("Josh Daicos")
	_check(_drawn(FamilyTree.of(GameState, josh)) == _drawn(all[0]), "a man's own family is the same one")
	_check(FamilyTree.of(GameState, _listed("Scott Pendlebury")).is_empty(), "a man with nobody has none")
	# His own page names a father only the past fathers' file has.
	_check(PlayerRelations.line(_listed("Sam Darcy")).begins_with("Son of Luke Darcy (226 games, Western Bulldogs)"),
			"Sam Darcy's page: " + PlayerRelations.line(_listed("Sam Darcy")))


func _test_words() -> void:
	var f := _family("Daicos")
	_check(FamilyTree.told(f["men"][0][0]) == "Peter Daicos played 250 games for Collingwood. His last season was 1993.",
			FamilyTree.told(f["men"][0][0]))
	_check(FamilyTree.told(f["men"][1][0]) == "Josh Daicos has played 175 games for Collingwood and kicked 68 goals.",
			FamilyTree.told(f["men"][1][0]))
	_check(FamilyTree.told(_family("Darcy")["men"][0][0]).contains("for the Western Bulldogs."), "the Bulldogs take a the")
	var m := FamilyTree._person("x", "Tom Reed")
	m["club"] = "CAR"
	var said := func(change: Dictionary) -> String:
		var one: Dictionary = m.duplicate(true)
		one.merge(change, true)
		return FamilyTree.told(one)
	for row in [
			[{}, "Tom Reed is at Carlton and hasn't played a senior game yet."],
			[{"played": [["CAR", 1, 1]]}, "Tom Reed has played 1 game for Carlton and kicked 1 goal."],
			[{"played": [["CAR", 3, 0]]}, "Tom Reed has played 3 games for Carlton."],
			[{"played": [["GEE", 20, 4]]}, "Tom Reed has played 20 games for Geelong and kicked 4 goals. He is now at Carlton."],
			[{"played": [["GEE", 20, 4], ["CAR", 2, 0]]}, "Tom Reed has played 20 games for Geelong and 2 games for Carlton, and kicked 4 goals."],
			[{"played": [["GEE", 20, 0]], "free": true}, "Tom Reed has played 20 games for Geelong. He has no club at the moment."],
			[{"free": true}, "Tom Reed has no club at the moment and has never played a senior game."],
			[{"last": 2031}, "Tom Reed was at Carlton but never played a senior game. His last season was 2031."],
			[{"last": 2031, "sure": false}, "Tom Reed played for Carlton. His last season was 2031."],
			[{"last": 2031, "sure": false, "club": ""}, "Tom Reed has finished playing. His last season was 2031."],
			[{"last": 2031, "played": [["", 44, 12]]}, "Tom Reed played 44 games and kicked 12 goals. His last season was 2031."],
			[{"sure": false}, "Tom Reed plays for Carlton."],
			[{"kid": true}, "Tom Reed is hoping to be drafted."]]:
		_check(said.call(row[0]) == str(row[1]), "%s, not %s" % [row[1], said.call(row[0])])
	for f2 in FamilyTree.all(GameState):
		for one in f2["men"]:
			var line := FamilyTree.told(one[0])
			_check(line.begins_with(str(one[0]["name"])) and line.ends_with(".") and CopyRules.words_in(line).is_empty(), line)


## A man whose real father or brothers the game knows is never given a made-up brother; another real
## man still can be (director, 2026-12-31).
func _test_no_made_up_brother() -> void:
	for row in [["Nick Daicos", 0], ["Sam Darcy", 0], ["Max King", 0], ["Rhylee West", 0], ["Harry Sheezel", 1]]:
		var p := _listed(str(row[0]))
		_check(not p.is_empty(), "%s is in the game" % row[0])
		var made := 0
		for sd in range(12):
			var kids := []
			for i in range(60):
				kids.append({"id": "k%d" % i, "generated": true, "age": 18.4, "generic_name": "Kid Kidd"})
			made += FamilyTies.assign(kids, 2027, sd, FamilyTies.listed_entries([p], 0.0))
		_check((made > 0) == (int(row[1]) == 1), "%s was given %d made-up brothers" % [row[0], made])


func _test_three_generations() -> void:
	var list: Array = GameState.season.lists[CLUB]
	var nick := _listed("Nick Daicos")
	var added := [_man("t_ned", "Ned Daicos", 2028, _son(str(nick["id"]))),
			_man("t_sid", "Sid Daicos", 2030, [{"relation": "brother", "id": "t_ned", "club": CLUB, "former": false}]),
			_man("t_ira", "Ira Daicos", 2055, _son("t_sid"))]
	list.append_array(added)
	_check(_drawn(_family("Daicos")) == ["0 Peter Daicos ", "1 Josh Daicos Peter's son", "1 Nick Daicos Peter's son",
			"2 Ned Daicos Nick's son", "2 Sid Daicos Nick's son", "3 Ira Daicos Sid's son"],
			"a grandson, his brother and a great-grandson: %s" % [_drawn(_family("Daicos"))])
	_check(FamilyTree.first_names(_family("Daicos")) == "Peter, Josh, Nick and 3 more", FamilyTree.first_names(_family("Daicos")))
	for p in added:
		list.erase(p)
	# A made-up son of a past great, and a tie to somebody the game no longer knows.
	var kids := [_man("t_bux", "Lee Buckley", 2010, _son("past_Nathan_Buckley")), _man("t_lost", "Lee Lost", 2010, _son("nobody"))]
	list.append_array(kids)
	_check(_drawn(_family("Buckley")) == ["0 Nathan Buckley ", "1 Lee Buckley Nathan's son"], "a past great: %s" % [_drawn(_family("Buckley"))])
	kids.append(_man("t_wat", "Ned Watson", 2012, _son("past_Jobe_Watson")))
	list.append(kids[-1])
	_check(_drawn(_family("Watson")) == ["0 Tim Watson ", "1 Jobe Watson Tim's son", "2 Ned Watson Jobe's son"],
			"a past great's own father stands over him: %s" % [_drawn(_family("Watson"))])
	_check(_family("Lost").is_empty(), "a tie to somebody unknown makes no family")
	for p in kids:
		list.erase(p)


## A line runs past a man only while another of its generation is still to come under the same father.
func _test_lines_of_the_tree() -> void:
	var men := [0, 1, 2, 2, 1].map(func(d): return [{}, d])
	var runs := range(5).map(func(i): return FamilyPage._runs(men, i))
	_check(runs == [[false], [false, true], [false, true, true], [false, true, false], [false, false]], "lines: %s" % [runs])
	_check(FamilyPage._runs([[{}, 0], [{}, 0]], 0) == [true], "brothers with no father are joined")


func _test_kept_when_he_goes() -> void:
	var list: Array = GameState.season.lists[CLUB]
	var dad := _man("t_dad", "Bill Hart", 2008)
	var son := _man("t_son", "Alf Hart", 2035, _son("t_dad"))
	Career.add_season(dad, 2030, "GEE", 20, 5)
	Career.add_season(dad, 2031, CLUB, 22, 9)
	Career.add_season(son, 2056, CLUB, 3, 0)
	list.append_array([dad, son])
	var before := _drawn(_family("Hart"))
	for p in [dad, son]:
		list.erase(p)
		GameState._career_over(p)
	var after := _family("Hart")
	_check(before.size() == 2 and _drawn(after) == before, "the family stays once both have gone: %s" % [_drawn(after)])
	var year := int(GameState.season_year)
	_check(FamilyTree.told(after["men"][0][0]) == "Bill Hart played 20 games for Geelong and 22 games for Collingwood, and kicked 14 goals. His last season was %d." % year,
			FamilyTree.told(after["men"][0][0]))
	# A made-up son of a real man keeps that man's surname once he has gone.
	var ned := _man("t_ned2", "Ned Smith", 2030, _son("past_Nathan_Buckley"))
	ned["family_real_last"] = "Buckley"
	GameState._career_over(ned)
	_check(_drawn(_family("Buckley")) == ["0 Nathan Buckley ", "1 Ned Buckley Nathan's son"], "his name goes with him: %s" % [_drawn(_family("Buckley"))])
	GameState.departed_names.erase("t_ned2")
	_check(GameState.save_career() and GameState.load_career(), "the career saves and loads")
	_check(_drawn(_family("Hart")) == before and FamilyTree.told(_family("Hart")["men"][0][0]) == FamilyTree.told(after["men"][0][0]),
			"and its families with it")
	_check(_drawn(_family("Daicos")).size() == 3, "the real ones too")


## A card from before it kept a man's ties and games: he stands with what is known, the draft book's
## total where it has him.
func _test_older_save() -> void:
	for id in ["t_dad", "t_son"]:
		(GameState.departed_names[id] as Dictionary).erase("played")
	GameState.departed_names["t_son"].erase("family")
	_check(_family("Hart").is_empty(), "a tie the older save never kept is not guessed at")
	GameState.season.lists[CLUB].append(_man("t_new", "Cec Hart", 2036, _son("t_dad")))
	var f := _family("Hart")
	_check(FamilyTree.told(f["men"][0][0]).begins_with("Bill Hart played for Collingwood. His last season was"), FamilyTree.told(f["men"][0][0]))
	GameState.draft_classes["1999"] = {"year": 1999, "men": [{"id": "t_dad", "pick": 1, "club": CLUB, "at": CLUB, "games": 42, "goals": 14}]}
	_check(FamilyTree.told(_family("Hart")["men"][0][0]).begins_with("Bill Hart played 42 games and kicked 14 goals."),
			FamilyTree.told(_family("Hart")["men"][0][0]))
	GameState.draft_classes.erase("1999")
	GameState.season.lists[CLUB].pop_back()


## A kid nobody has drafted is on no tree but the one his own page opens.
func _test_who_is_left_out() -> void:
	var kid := _man("t_kid", "Vic Hart", 2036, _son("t_dad"))
	kid["club"] = ""
	GameState.draftee_pool.append(kid)
	_check(_family("Hart").is_empty(), "a kid still to be drafted brings no family in")
	var f := FamilyTree.of(GameState, kid)
	_check(_drawn(f) == ["0 Bill Hart ", "1 Vic Hart Bill's son"] and FamilyTree.told(f["men"][1][0]) == "Vic Hart is hoping to be drafted.",
			"his own page has it: %s" % [_drawn(f)])
	GameState.draftee_pool.erase(kid)


func _settle(n := 6) -> void:
	for i in range(n):
		await _tree.process_frame


func _test_page() -> void:
	var old := _tree.current_scene
	var page: Control = load("res://scenes/AlmanacScene.tscn").instantiate()
	_tree.root.add_child(page)
	_tree.current_scene = page
	await _settle()
	var tab := page.find_child("AlmanacView_families", true, false) as Button
	_check(tab != null, "the almanac has a Families tab")
	_check(await Tap.tap(tab) == "", "a tap opens it")
	await _settle()
	var ours := page.find_child("OurFamilies", true, false)
	var card := ours.get_child(0) as Control
	_check((card.find_child("FamilyName", true, false) as Label).text == "Daicos", "our biggest family is first")
	var tree := card.find_child("FamilyTree", true, false) as Control
	_check(not tree.visible, "its tree starts closed")
	_check(await Tap.tap(card.find_child("FamilyHead", true, false)) == "", "a tap on the family lands")
	await _settle()
	_check(tree.visible and tree.find_children("ManTold", "", true, false).size() == 3, "and opens three men")
	for l in tree.find_children("*", "Control", true, false):
		_check((l as Control).get_global_rect().end.x <= 391.0, "%s stays on a phone's screen" % l.name)
	var names := tree.find_children("ManName", "", true, false)
	_check(names[0] is Label and names[1] is Button, "a man still in the game is a tap from his page, a past great is not")
	_check(await Tap.tap(names[2]) == "", "a tap on Nick Daicos lands")
	await _settle()
	_check(page.find_child(NameLink.SHEET_NAME, true, false) != null, "and opens his profile")
	# More families than a page's worth wait behind the button.
	var many := []
	for i in range(FamilyPage.PAGE + 5):
		var f := _family("King").duplicate(true)
		f["key"] = "k%d" % i
		many.append(f)
	var list := FamilyPage.families(page, many, false)
	page.add_child(list)
	var rows := list.find_child("OtherFamilies", true, false)
	_check(rows.get_child_count() == FamilyPage.PAGE, "a page of families first")
	(list.find_child("OtherFamiliesMore", true, false) as Button).pressed.emit()
	_check(rows.get_child_count() == many.size() and list.find_child("OtherFamiliesMore", true, false) == null, "then the rest")
	_check(FamilyPage.families(page, [], false) == null, "with no families there is no tab")
	page.queue_free()
	_tree.current_scene = old
	await _settle()


func _test_sheet() -> void:
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tree.root.add_child(host)
	var sheet := PlayerSheet.open(host, _listed("Nick Daicos"))
	await _settle()
	var link := sheet.find_child("FamilyTreeLink", true, false) as Button
	_check(link != null, "his profile has the way in")
	await Sheets.turn_profile(_tree, "club", sheet)
	_check(await Tap.tap(link) == "", "a tap on it lands")
	await _settle(20)
	var tree := host.find_child("FamilySheet", true, false) as Control
	_check(tree != null and tree.find_children("ManTold", "", true, false).size() == 3, "and opens his family over the profile")
	_check(await Tap.tap(tree.find_child("FamilyClose", true, false)) == "", "Close lands")
	await _settle()
	_check(host.find_child("FamilySheet", true, false) == null and is_instance_valid(sheet), "and leaves the profile as it was")
	_check(FamilyPage.open(host, _listed("Scott Pendlebury")) == null, "a man with no family opens nothing")
	host.queue_free()
	await _settle()
