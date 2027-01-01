extends RefCounted
## Run by tests/run_great_numbers_tests.gd (suite "great_numbers").
## A club great's old number (GreatNumbers.gd, director 2026-12-31): one real off-season in which
## Pendlebury finishes, the three kids his 10 could go to, giving it and leaving it for a year, what each of
## them makes of it, the news and his farewell page, being left out in it, a kid who goes and one who ends up
## a great, every other club, the pre-season's page, an older save, and the number a Club Forge player asks for.
## No match is played: the season is made up, the off-season is the game's own.

var _tree: SceneTree
var checks := 0
var failures: Array[String] = []

## Seeded: the career and its off-season run from SUITE_SEED.
const SUITE_SEED := 2027
const Ran := preload("res://tests/functions_ran.gd")
## The career as the off-season left it, with the 10 on the peg.
const PEG := "user://test_great_numbers_peg.save"
## Where a test saves its own.
const OTHER := "user://test_great_numbers.save"
var _great := ""
var _protege := ""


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
	GameState.save_path = PEG
	GameState.settings_path = "user://test_great_numbers.cfg"
	GameState.delete_saved_career()
	_t("_test_real_offseason")
	_t("_test_who")
	_t("_test_his_choice")
	_t("_test_against_him")
	_t("_test_put_off")
	_t("_test_left_out")
	_t("_test_he_goes")
	_t("_test_a_great_himself")
	_t("_test_hands_off")
	_t("_test_back_in_his_own")
	_t("_test_older_save")
	_t("_test_forge_number")
	await _t("_test_the_page")
	GameState.reset()
	for path in [PEG, OTHER]:
		GameState.save_path = path
		GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Great numbers", self))
	for f in failures:
		print("  FAIL: " + f)


func _p(id: String) -> Dictionary:
	return GameState.list_player(id)


func _row() -> Dictionary:
	return GreatNumbers.waiting(GameState)


## The career with the 10 on the peg, however the last test left it.
func _back() -> void:
	GameState.save_path = PEG
	_check(GameState.load_career(), "(setup) the career opens")


## Six kids the 10 could go to, made up on the list: only they are young enough.
func _kids() -> Array:
	var kids := []
	for p in GameState.my_list:
		if kids.size() < 6 and str(p["id"]) != _protege:
			kids.append(p)
		p["age"] = 26.0
		p["family"] = []
		p.erase("drafted_pick")
		p["fav_club"] = "GEE"
	for i in kids.size():
		kids[i]["age"] = 19.0
		kids[i]["career"] = {"games": 0, "goals": 0, "stints": [], "through": 2026, "unknown": []}
		kids[i]["potential"] = 80 - i
		kids[i]["role"] = "DEF"
	return kids


func _ids(could: Array) -> Array:
	return could.map(func(c): return [str(c["p"]["id"]), str(c["why"])])


func _news(words: String) -> Array:
	return GameState.news.filter(func(n): return str(n.get("kind", "")) == GreatNumbers.NEWS_KIND and (words == "" or str(n["text"]).contains(words)))


func _test_real_offseason() -> void:
	GameState.reset()
	GameState.start_season("COL", GameDB.club_list("COL"))
	GameState.tutorials = false
	var year := int(GameState.season_year)
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.honour_roll = [{"year": year, "my_club": "COL", "premier": "", "premier_side": []}]
	GameState.almanac = [{"year": year, "club": "COL", "legends": [], Almanac.PARTS_KEY: {}, Almanac.STORY_KEY: ""}]
	var kid := {}
	for p in GameState.my_list:
		if str(p["last"]) == "Pendlebury":
			p["age"] = 40.0
			_great = str(p["id"])
		elif kid.is_empty() and float(p["age"]) < 21.0 and int(Career.of(p).get("games", 0)) < 20:
			kid = p
	_protege = str(kid["id"])
	Bonds.sever(GameState.bonds, _great, _protege)
	Bonds.form(GameState.bonds, _great, _protege, "protege", 2, year)
	GameState.open_offseason()
	_check(GameState.begin_intake_draft(), "The draft opens")
	var guard := 0
	while not GameState.draft.is_finished() and guard < 500:
		guard += 1
		GameState.draft.auto_until_user_turn()
		if GameState.draft.is_user_turn():
			GameState.draft.pick_for_me()
	_check(GameState.finish_intake_draft(), "The rollover commits")
	var r := _row()
	_check(int(r.get("num", 0)) == 10 and str(r.get("id", "")) == _great, "His 10 is on the peg: %s" % r)
	_check((r.get("kids", []) as Array).has(_protege), "The kid he mentored is kept with it")
	_check(GameState.my_list.all(func(p): return int(p["num"]) != 10), "Nobody was handed it at the draft")
	_check(GameState.preseason_stop() == "number" and GameState.preseason_advance() == "number", "The pre-season waits on it first")
	for code in GameState.season.lists:
		var nums := {}
		for p in GameState.season.lists[code]:
			_check(not nums.has(int(p["num"])), "%s have two men in the %d" % [code, int(p["num"])])
			nums[int(p["num"])] = true
	var theirs: Array = GameState.great_numbers.filter(func(x): return str(x["club"]) != "COL")
	_check(not theirs.is_empty() and theirs.all(func(x): return str(x["kid"]) != ""), "Every rival's went to a kid: %d" % theirs.size())
	_check(_news("").size() == 1, "One of them makes the news: %s" % [_news("").map(func(n): return n["text"])])
	# Any other great of ours who finished with him waits his turn; the tests look at the 10 alone.
	GameState.great_numbers = GameState.great_numbers.filter(func(x): return str(x["club"]) != "COL" or int(x["num"]) == 10)
	_check(GameState.save_career() and GameState.load_career() and _row() == r, "It is the same after a save and reload")


func _test_who() -> void:
	_back()
	var kids := _kids()
	var r := _row()
	r["kids"] = []
	r["role"] = "MID"
	_check(_ids(GreatNumbers.candidates(GameState, r)) == [[str(kids[0]["id"]), "best"]], "One kid when nothing else singles one out")
	kids[3]["role"] = "MID"
	kids[4]["drafted_type"] = "national"
	kids[4]["drafted_pick"] = 30
	kids[1]["drafted_type"] = "national"
	kids[1]["drafted_pick"] = 5
	kids[2]["fav_club"] = "COL"
	_check(_ids(GreatNumbers.candidates(GameState, r)) == [[str(kids[3]["id"]), "position"], [str(kids[1]["id"]), "pick"],
			[str(kids[2]["id"]), "fan"]], "Where he played, the highest pick, one of ours: %s" % [_ids(GreatNumbers.candidates(GameState, r))])
	r["kids"] = [str(kids[1]["id"])]
	_check(_ids(GreatNumbers.candidates(GameState, r))[0] == [str(kids[1]["id"]), "mentor"]
			and _ids(GreatNumbers.candidates(GameState, r))[1] == [str(kids[4]["id"]), "pick"], "A kid is one of the three once")
	kids[5]["family"] = [{"relation": "son of", "id": _great, "club": "COL", "former": true}]
	_check(_ids(GreatNumbers.candidates(GameState, r))[2] == [str(kids[5]["id"]), "son"], "His son comes before the supporter")
	kids[1]["age"] = 23.0
	kids[4]["career"]["games"] = 50
	var left := _ids(GreatNumbers.candidates(GameState, r))
	_check(not left.any(func(x): return x[0] in [str(kids[1]["id"]), str(kids[4]["id"])]), "Too old, and 50 games in his own number: %s" % [left])
	for c in GreatNumbers.candidates(GameState, r):
		_check(CopyRules.check(GreatNumbers.why_line(GameState, r, c)).is_empty(), "The line keeps the copy rules")
	kids[0]["great_number"] = {"num": int(kids[0]["num"]), "id": "x", "club": "COL", "year": 2027}
	_check(not _ids(GreatNumbers.candidates(GameState, r)).any(func(x): return x[0] == str(kids[0]["id"])), "A kid with a great's number already isn't asked again")


func _test_his_choice() -> void:
	_back()
	var r := _row()
	var could := GreatNumbers.candidates(GameState, r)
	_check(str(could[0]["p"]["id"]) == _protege, "The kid he mentored is his choice")
	var was := Trust.opinion(Trust.value(GameState.relations, Trust.player_key(_protege)))
	# One of them may already have cause to feel something (a mate traded that off-season).
	var before := could.map(func(c): return Opinion.live(GameState.relations, Opinion.player_key(str(c["p"]["id"]))))
	_check(GreatNumbers.give(GameState, r, _protege), "It is given")
	var now := Trust.opinion(Trust.value(GameState.relations, Trust.player_key(_protege)))
	_check(now == was + 10, "He rates you 10 higher: %d to %d" % [was, now])
	_check(int(_p(_protege)["num"]) == 10 and GameState.my_list.filter(func(p): return int(p["num"]) == 10).size() == 1, "He wears the 10, alone")
	for i in range(1, could.size()):
		var after := Opinion.live(GameState.relations, Opinion.player_key(str(could[i]["p"]["id"])))
		_check(roundi(after - float(before[i])) == -3, "The others feel it: %.1f to %.1f" % [before[i], after])
	_check(GameState.preseason_stop() == "meetings", "The meetings come next")
	var page: Array = (GameState.almanac[-1]["legends"] as Array).filter(func(l): return str(l["id"]) == _great)
	_check(str(page[0]["number"]).ends_with("now wears Scott Pendlebury's old number 10 jumper, which is what Pendlebury wanted."), "His page: %s" % [page[0].get("number")])
	_check(_news("and Collingwood fans love the choice.").size() == 1, "The fans have their say")
	var st := NewsFront.story(_news("Pendlebury's old number 10")[0], "COL")
	_check(str(st["headline"]).ends_with("will wear Scott Pendlebury's old number 10 jumper") and bool(st.get("mine", false)), "The headline: %s" % st)
	_check(not GreatNumbers.give(GameState, r, str(could[-1]["p"]["id"])), "It can't be given twice")
	_check(GreatNumbers.profile_line(GameState, _p(_protege)).ends_with(" wears Scott Pendlebury's old number 10 jumper."), "His profile says so")
	GameState.save_path = OTHER
	_check(GameState.save_career() and GameState.load_career() and not GreatNumbers.wears(_p(_protege)).is_empty(), "Kept by a save")


func _test_against_him() -> void:
	_back()
	var r := _row()
	var could := GreatNumbers.candidates(GameState, r)
	_check(could.size() >= 2, "(setup) there is another kid")
	var id := str(could[1]["p"]["id"])
	_check(GreatNumbers.give(GameState, r, id), "Another kid gets it")
	var page: Array = (GameState.almanac[-1]["legends"] as Array).filter(func(l): return str(l["id"]) == _great)
	_check(str(page[0]["number"]).ends_with("Pendlebury wanted %s to have the jumper." % GameDB.player_display_name(_p(_protege))), "His page: %s" % page[0]["number"])
	_check(_news("Scott Pendlebury wanted %s to have the jumper" % GameDB.player_display_name(_p(_protege))).size() == 1, "The news says whose choice it wasn't")


func _test_put_off() -> void:
	_back()
	var r := _row()
	_check(GreatNumbers.can_wait(r) and GreatNumbers.put_off(GameState, r), "It can stay on the peg")
	_check(_row().is_empty() and GameState.preseason_stop() == "meetings", "For this pre-season")
	_check(GameState._next_jumper_number([], "COL", {"number_pref": 10}) == 41, "Nobody is handed it meanwhile")
	GameState.season_year += 1
	_check(int(_row().get("num", 0)) == 10 and not GreatNumbers.can_wait(_row()) and not GreatNumbers.put_off(GameState, r),
			"The next year it comes up again and has to go")
	GameState.season_year -= 1


func _test_left_out() -> void:
	_back()
	var p := _p(_protege)
	_check(GreatNumbers.heavy(p, GameState.season_year) == 1.0, "Any kid")
	var plain := RelationsView.drop_preview(GameState, p, {})
	GreatNumbers.give(GameState, _row(), _protege)
	var year := int(GameState.season_year)
	_check(GreatNumbers.heavy(p, year) == 1.5 and GreatNumbers.heavy(p, year + 1) == 1.5 and GreatNumbers.heavy(p, year + 2) == 1.0,
			"Half as much again, for two seasons")
	var now := RelationsView.drop_preview(GameState, p, {})
	_check(int(now["opinion"]) < int(plain["opinion"]), "The preview says so: %s, was %s" % [now["opinion"], plain["opinion"]])
	GameState._opinion_after_round([{"home": "COL", "away": "GEE", "roster": [[], []]}])
	var mark: Array = Opinion.mods(GameState.relations, Opinion.player_key(_protege)).filter(func(m): return str(m["k"]).begins_with("dropped"))
	var size := absf(float(Opinion.def(str(mark[0]["k"]))["v"])) * Temperament.scale(p, "dropped") * 1.5 if not mark.is_empty() else 0.0
	_check(mark.size() == 1 and absf(absf(float(mark[0]["v"])) - size) < 0.01, "And the round does it: %s" % [mark])


func _test_he_goes() -> void:
	_back()
	GreatNumbers.give(GameState, _row(), _protege)
	var p := _p(_protege)
	GameState._join("COL", p)
	_check(int(p["num"]) == 10, "Signing again, he keeps it")
	(GameState.season.lists["COL"] as Array).erase(p)
	GameState._join("CAR", p)
	(GameState.season.lists["CAR"] as Array).append(p)
	_check(int(p["num"]) != 10 and GreatNumbers.wears(p).is_empty(), "At Carlton he has a number like anyone's")
	_check(_news("before moving to Carlton").size() == 1, "The news: %s" % [_news("").map(func(n): return n["text"])])
	_check(int(_row().get("num", 0)) == 10, "It is on the peg, and yours to give again")
	var next := str(GreatNumbers.candidates(GameState, _row())[0]["p"]["id"])
	GreatNumbers.give(GameState, _row(), next)
	var page: Array = (GameState.almanac[-1]["legends"] as Array).filter(func(l): return str(l["id"]) == _great)
	_check(str(page[0]["number"]).begins_with(GameDB.player_display_name(_p(next)) + " now wears"), "His page keeps up: %s" % page[0]["number"])
	# One let go is missed when the next pre-season opens.
	GameState.free_agents.append(_p(next))
	(GameState.season.lists["COL"] as Array).erase(_p(next))
	GameState.season_year += 1
	GreatNumbers.open(GameState)
	_check(int(_row().get("num", 0)) == 10 and _news("is no longer on Collingwood's list").size() == 1, "And again when he is let go")
	_check(str(page[0]["number"]).begins_with("Nobody at Collingwood wears"), "His page says so: %s" % page[0]["number"])
	GameState.season_year -= 1


func _test_a_great_himself() -> void:
	_back()
	GreatNumbers.give(GameState, _row(), _protege)
	var p := _p(_protege)
	for y in range(2027, 2038):
		Career.add_season(p, y, "COL", 22, 5, {"games": 22, "s": {}})
	var ctx := Farewell.context(p)
	var said := " ".join(PackedStringArray(Farewell.tell(p, "COL", ctx).get("paras", [])))
	_check(said.contains("wore the number 10 jumper that used to be Scott Pendlebury's.") and not said.contains("You gave him Scott"),
			"His goodbye: %s" % said)
	GreatNumbers.leave(GameState, p, "retired")
	var rows: Array = GameState.great_numbers.filter(func(r): return str(r["club"]) == "COL" and int(r["num"]) == 10)
	_check(rows.size() == 1 and str(rows[0]["id"]) == _protege and str(rows[0]["kid"]) == "", "The 10 is his to hand on now: %s" % [rows])
	_back()
	GreatNumbers.give(GameState, _row(), _protege)
	GreatNumbers.leave(GameState, _p(_protege), "retired")
	_check(not GreatNumbers.held(GameState, "COL").has(10), "One who never became a great frees it")
	for n in _news(""):
		_check(not str(n["text"]).contains("the 10") and CopyRules.check(str(n["text"])).is_empty(), "Every line says what the number is: %s" % n["text"])


func _test_hands_off() -> void:
	_back()
	GameState._hands_off_cards()
	_check(int(_p(_protege)["num"]) == 10 and _row().is_empty(), "A pre-season without you gives it to his choice")


## Let go to test the market and signed again by the same club, he wears the number he had.
func _test_back_in_his_own() -> void:
	_back()
	var me: String = GameState.my_club
	var list: Array = GameState.my_list
	var held := GreatNumbers.held(GameState, me)
	var p: Dictionary = list.filter(func(q): return int(q.get("num", 0)) > 0 and int(q["num"]) < 40 and not held.has(int(q["num"])) \
			and list.filter(func(o): return int(o.get("num", 0)) == int(q["num"])).size() == 1)[0]
	var num := int(p["num"])
	GameState._release(me, p, false)
	_check(str(p.get("released_by", "")) == me, "(setup) his club let him go")
	GameState._join(me, p)
	_check(int(p["num"]) == num, "He comes back in the %d (%d)" % [num, int(p["num"])])
	GameState._release(me, p, false)
	(list[0] if str(list[0]["id"]) != str(p["id"]) else list[1])["num"] = num
	GameState._join(me, p)
	_check(int(p["num"]) != num, "but not if a teammate has taken it")


func _test_older_save() -> void:
	_back()
	GameState.great_numbers = []
	GameState.save_path = OTHER
	GameState.save_career()
	_check(GameState.load_career() and _row().is_empty() and GameState.preseason_stop() == "meetings", "A save with none goes on as it did")
	GreatNumbers.open(GameState)
	_check(GameState.great_numbers.is_empty(), "Nothing is made up for it")


func _test_forge_number() -> void:
	var list := [{"id": "a", "num": 7}]
	_check(GameState._next_jumper_number(list, "FRE", {"id": "b", "number_pref": 23}) == 23, "A free number he asked for is his")
	_check(GameState._next_jumper_number(list, "FRE", {"id": "b", "number_pref": 7}) == 41, "One in use isn't")
	_check(GameState._next_jumper_number(list, "FRE", {"id": "b"}) == 41, "Nobody else changes")


func _test_the_page() -> void:
	_back()
	GameState.season_wrap["seen"] = true
	_tree.change_scene_to_file("res://scenes/PreSeasonScene.tscn")
	for i in 8:
		await _tree.process_frame
	var page := _tree.root.find_child("GreatNumber", true, false)
	_check(page != null and _tree.root.find_child("NumberPutOff", true, false) != null, "The page asks, and it can wait")
	var words := []
	for l in _tree.root.find_child("PreSeasonScene", true, false).find_children("*", "Label", true, false):
		words.append((l as Label).text)
	_check(words.has("Who gets Pendlebury's number 10 jumper?") and words.all(func(w): return CopyRules.check(str(w)).is_empty()), "Its words: %s" % [words])
	var give := _tree.root.find_child("GiveNumber_" + _protege, true, false) as Button
	_check(give != null, "Each kid has his button")
	if give != null:
		give.pressed.emit()
		for i in 8:
			await _tree.process_frame
	_check(int(_p(_protege)["num"]) == 10 and _tree.root.find_child("GreatNumber", true, false) == null
			and (_tree.root.find_child("PreSeasonHero", true, false) as Label).text == "Player meetings", "A tap gives it and the meetings follow")
