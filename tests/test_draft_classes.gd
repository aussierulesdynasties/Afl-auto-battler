extends RefCounted
## Draft classes by name (DraftClasses.gd): the name comes from what the room could see and never
## from the class's hidden strength, it is kept as men leave the game, a class earns one lasting
## name, and an old save gets its book from who is left. The careers and medals here are made up:
## no match is played while the engine is off.

var failures: Array[String] = []
var checks := 0

const SUITE_SEED := 2027
const Ran := preload("res://tests/functions_ran.gd")


func run(_tree: SceneTree) -> void:
	GameState.replay_seed = SUITE_SEED
	GameDB.reload()
	_t("_test_names_from_the_night")
	_t("_test_name_never_reads_the_hidden")
	_t("_test_no_name_twice")
	_t("_test_copy_is_clean")
	_t("_test_career_start_and_save")
	_t("_test_a_man_who_leaves_is_kept")
	_t("_test_lasting_name")
	_t("_test_story")
	_t("_test_old_save")
	GameState.reset()
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Draft classes", self))


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


## Thirty made-up picks, none of which names a class but the first; `change` is {pick: {key: value}}.
func _night(change := {}) -> Array:
	var states := ["VICM", "SA", "WA", "VICC", "QLD"]
	var teams := ["Oakleigh Chargers", "Glenelg", "Claremont", "Geelong Falcons", "Suns Academy", "Northern Knights",
			"Sturt", "Subiaco", "Dandenong Stingrays", "Lions Academy"]
	var roles := ["MID", "DEF", "FWD", "DEF", "FWD"]
	var out := []
	for i in range(30):
		var p := {"id": "T%d" % i, "generic_name": "Kid Number%s" % char(65 + i % 26), "generated": true, "draft_rank": i + 1,
				"draft_state": states[i % 5], "draft_team": teams[i % 10], "role": roles[i % 5], "height_cm": 186.0}
		p.merge(change.get(i + 1, {}), true)
		out.append({"p": p, "pick": i + 1, "club": "CAR"})
	return out


## The same change to the picks in `picks`.
func _all(picks: Array, change: Dictionary) -> Dictionary:
	var out := {}
	for n in picks:
		out[n] = change
	return out


func _angle(rows: Array, known_super := false) -> String:
	return str(DraftClasses.first_name(rows, known_super)["angle"])


func _test_names_from_the_night() -> void:
	var plain := DraftClasses.first_name(_night(), false)
	_check(plain["name"] == "The NumberA draft" and str(plain["why"]).contains("Kid NumberA went first, to Carlton"),
			"an ordinary night is named for who went first: %s" % plain)
	_check(_angle(_night(), true) == "super", "a super draft everyone was told of says so")
	_check(_angle(_night(_all([5, 9, 12], {"tied_type": "FS", "tied_club": "CAR"}))) == "sons", "three sons name a class")
	_check(_angle(_night(_all([5, 9, 12], {"tied_type": "FS", "tied_club": "GEE"}))) == "first",
			"a son who went to another club is not one of them")
	_check(_angle(_night(_all([25, 28, 30], {"tied_type": "FS", "tied_club": "CAR"}))) == "first", "nor are sons taken late")
	var slid := DraftClasses.first_name(_night({16: {"draft_rank": 2}}), false)
	_check(slid["angle"] == "slid" and str(slid["why"]).ends_with("was ranked 2nd and lasted until pick 16."), "a slide: %s" % slid)
	_check(_angle(_night({16: {"draft_rank": 2, "generated": false}})) == "first", "a real kid is never called a slide")
	_check(_angle(_night({1: {"draft_rank": 11}})) == "bolter", "a kid ranked 11th who went first is a bolter")
	for t in [["tassie", "TAS", 3], ["sa", "SA", 5], ["wa", "WA", 3], ["north", "NSW", 3]]:
		var picks := [1, 4, 6, 9, 11, 14].slice(0, int(t[2]))
		_check(_angle(_night(_all(picks, {"draft_state": t[1], "draft_team": ""}))) == t[0], "the class from %s" % t[1])
	var club := DraftClasses.first_name(_night(_all([4, 6], {"draft_team": "Oakleigh Chargers"})), false)
	_check(club["name"] == "The Oakleigh draft" and club["why"] == "Four of the first 20 played for Oakleigh Chargers.", "one junior club: %s" % club)
	_check(_angle(_night(_all(range(1, 10), {"height_cm": 199.0}))) == "big", "nine big men name a class")
	_check(_angle(_night(_all(range(21, 31), {"height_cm": 199.0}))) == "first", "late picks don't count toward it")
	_check(_angle(_night(_all(range(1, 10), {"height_cm": 199.0})).slice(0, 15)) == "first", "nor does a draft too short for a first 20")


## The hidden strength and every hidden number can change and the name doesn't.
func _test_name_never_reads_the_hidden() -> void:
	for sd in range(1, 9):
		var year := 2027 + sd
		var cls: Array = Prospects.generate_class(year, sd)
		var rows := []
		for i in range(40):
			rows.append({"p": cls[i], "pick": i + 1, "club": "CAR"})
		var before := DraftClasses.first_name(rows, false)
		for r in rows:
			for k in ["potential", "overall", "class_shift", "class_ceiling", "generational", "attr"]:
				(r["p"] as Dictionary).erase(k)
		_check(DraftClasses.first_name(rows, false) == before, "class %d is named without its hidden numbers" % year)
	GameState.reset()
	GameState.career_seed = SUITE_SEED
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	for tier in ["weak", "below", "strong"]:
		GameState.class_tiers[str(GameState.season_year)] = tier
		_check(not GameState.super_draft_known(GameState.season_year), "a %s class is never announced" % tier)


func _test_no_name_twice() -> void:
	var rows := _night()
	var used := {}
	for i in range(3):
		var called := str(DraftClasses.first_name(rows, false, used)["name"])
		if i < 2:
			_check(not used.has(called), "a name is not used twice: %s" % called)
		used[called] = true
	_check(used.has("The Kid NumberA draft"), "the second draft led by the same surname takes his whole name")


## Every name and reason passes the game's banned words, on made-up classes.
func _test_copy_is_clean() -> void:
	for sd in range(1, 21):
		var cls: Array = Prospects.generate_class(2027 + sd, sd)
		var rows := []
		for i in range(40):
			rows.append({"p": cls[i], "pick": i + 1, "club": "CAR"})
		for a in DraftClasses.angles(rows, sd % 5 == 0):
			_check(CopyRules.check("%s %s" % [a["name"], a["why"]]).is_empty() and not str(a["name"]).contains("  "),
					"clean copy: %s %s" % [a["name"], a["why"]])


## A real-lists career: the real 2026 draft is in the book from the start, and the book is saved.
func _start() -> void:
	GameState.reset()
	GameState.career_seed = SUITE_SEED
	GameState.replay_seed = SUITE_SEED
	GameState.real_after_draft = not GameDB.national_draft.is_empty()
	GameState.begin_real_lists()
	GameState.choose_real_club("FRE")
	GameState.draft.auto_until_user_turn()
	GameState.finish_intake_draft()


func _test_career_start_and_save() -> void:
	_start()
	var cls: Dictionary = GameState.draft_classes.get("2026", {})
	_check(not cls.is_empty() and (cls.get("men", []) as Array).size() >= 55, "the 2026 draft is in the book")
	_check(int(cls["men"][0]["pick"]) == 1 and str(cls["men"][0]["club"]) == "PAD", "from pick 1")
	_check(not GameState.news.any(func(n): return str(n.get("kind", "")) == "draft_class"), "a draft held before the career is not news")
	var kept := GameState.draft_classes.duplicate(true)
	_check(GameState.save_career(), "the career saves")
	GameState.draft_classes = {}
	_check(GameState.load_career(), "and loads")
	_check(JSON.stringify(GameState.draft_classes) == JSON.stringify(kept), "with the book as it was")


## Gives a man of the class a career.
func _played(id: String, games: int, more := {}) -> Dictionary:
	var p := GameState._any_player(id)
	p["career"] = {"games": games, "goals": 3, "stints": [[str(p["club"]), 2027, 2034, games, 3]], "through": 2034, "unknown": []}
	p["honours"] = {"bf": {}, "brownlow": 0, "aa": 0, "norm_smith": 0, "captain": {}, "through": 2034}
	(p["honours"] as Dictionary).merge(more, true)
	return p


func _rows(cls: Dictionary) -> Array:
	return DraftClasses.standing(GameState, cls, DraftClasses.everyone(GameState), DraftClasses.medals(GameState.honour_roll))


func _test_a_man_who_leaves_is_kept() -> void:
	_start()
	var cls: Dictionary = GameState.draft_classes["2026"]
	var id := str(cls["men"][4]["id"])
	var p := _played(id, 77, {"aa": 1, "bf": {"WCE": 2}})
	var shown := GameDB.player_display_name(p)
	GameState._career_over(p, "retired")
	for lists in [GameState.season.lists, GameState.league_lists]:
		for code in lists:
			(lists[code] as Array).erase(p)
	var row: Dictionary = _rows(cls).filter(func(r): return str(r["id"]) == id)[0]
	_check(not bool(row["here"]) and int(row["games"]) == 77 and int(row["aa"]) == 1 and int(row["bf"]) == 2 and row["name"] == shown,
			"his career stays on his line after he retires: %s" % row)
	# Let go, drafted again years later, and gone for good: still a man of the class he came from.
	p["drafted_year"] = 2031
	p["drafted_type"] = "rookie"
	p["career"]["games"] = 90
	DraftClasses.leave(GameState, p)
	_check(int(cls["men"][4]["games"]) == 90, "a man drafted again keeps his line in his first class")


func _test_lasting_name() -> void:
	_start()
	var cls: Dictionary = GameState.draft_classes["2026"]
	var men: Array = cls["men"]
	_check(DraftClasses.later_name(cls, _rows(cls), [], 2028).is_empty(), "nothing is earned in two seasons")
	# The flag: four of a club's own picks in its premiership side.
	var by := {}
	for m in men:
		by[m["club"]] = by.get(m["club"], []) + [str(m["id"])]
	var most := ""
	for c in by:
		if most == "" or (by[c] as Array).size() > (by[most] as Array).size():
			most = c
	var roll := [{"year": 2029, "premier": most, "premier_side": by[most]}]
	var flag := DraftClasses.later_name(cls, _rows(cls), roll, 2029)
	_check((flag.get("angle", "") == "flag") == ((by[most] as Array).size() >= DraftClasses.FLAG_MEN), "a flag its men won: %s" % flag)
	roll[0]["premier_side"] = (by[most] as Array).slice(0, DraftClasses.FLAG_MEN - 1)
	_check(DraftClasses.later_name(cls, _rows(cls), roll, 2029).is_empty(), "too few of them in the side")
	# The star.
	GameState.honour_roll = [{"year": 2030, "premier": "", "premier_side": [], "brownlow": [{"id": men[20]["id"]}]}]
	_played(str(men[20]["id"]), 80)
	var star := DraftClasses.later_name(cls, _rows(cls), GameState.honour_roll, 2030)
	_check(star.get("angle", "") == "star" and str(star.get("why", "")).ends_with("He won a Brownlow."), "a Brownlow names the class: %s" % star)
	GameState.season_year = 2030
	DraftClasses.season_end(GameState)
	_check(str(cls["later"]["name"]) == str(star["name"]) and str(GameState.news[0]["kind"]) == "draft_class", "it is written and is news")
	GameState.honour_roll = []
	var before := GameState.news.size()
	DraftClasses.season_end(GameState)
	_check(GameState.news.size() == before and cls["later"]["name"] == star["name"], "once only")
	# A class nobody came out of.
	cls.erase("later")
	_check(DraftClasses.later_name(cls, _rows(cls), [], 2033).is_empty(), "no class is judged before its time")
	_check(DraftClasses.later_name(cls, _rows(cls), [], 2034).get("angle", "") == "dud", "a class that gave nothing")
	cls["super"] = true
	_check(DraftClasses.later_name(cls, _rows(cls), [], 2034).get("name", "") == "The super draft that wasn't", "and a super one")


func _test_story() -> void:
	_start()
	var cls: Dictionary = GameState.draft_classes["2026"]
	var men: Array = cls["men"]
	_check(DraftClasses.story(cls, _rows(cls), 2027).is_empty(), "no story before anyone has played")
	_played(str(men[1]["id"]), 150)
	_played(str(men[50]["id"]), 120)
	var told := DraftClasses.story(cls, _rows(cls), 2034)
	_check(told.size() >= 3 and str(told[0]).contains("150 games") and str(told[1]).contains("steal"), "the best and the steal: %s" % [told])
	_played(str(men[9]["id"]), 101)
	var more := DraftClasses.story(cls, _rows(cls), 2034)
	_check(more.any(func(l): return str(l).ends_with(" came good too.")), "who else came good: %s" % [more])
	_check(told.has("Two of the %d made it." % men.size()), "how many made it: %s" % [told])
	for line in told:
		_check(CopyRules.check(str(line)).is_empty(), "clean copy: %s" % line)


func _test_old_save() -> void:
	_start()
	_check(GameState.save_career(), "saved")
	GameState.draft_classes = {}
	DraftClasses.backfill(GameState)
	var cls: Dictionary = GameState.draft_classes.get("2026", {})
	_check(bool(cls.get("part", false)) and (cls.get("men", []) as Array).size() >= 55, "an older save's book is written from who is left")
	_check(str(cls.get("angle", "")) == "first", "and named only for who went first: %s" % cls.get("name", ""))
