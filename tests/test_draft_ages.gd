extends RefCounted
## The ages of made-up draft prospects (DraftAges.gd): each is his real age, from his birth date, on
## draft night, in his first season and after it, on the same rule as a real player; so is a real draft
## kid's in a career that starts in a past year; a listed player's age never moves; and an older save is put right when it loads. No match is played: a season is
## closed as it stands.

var failures: Array[String] = []
var checks := 0

const SUITE_SEED := 2027
const Ran := preload("res://tests/functions_ran.gd")


func run(_tree: SceneTree) -> void:
	GameState.replay_seed = SUITE_SEED
	GameDB.reload()
	_t("_test_birthdays")
	_t("_test_a_class")
	_t("_test_passed_over")
	_t("_test_two_seasons")
	_t("_test_old_save")
	_t("_test_real_kids")
	GameState.reset()
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Draft ages", self))


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


## Whole years on `day`, worked out here on its own.
func _years(dob: String, day: String) -> int:
	return int(day.left(4)) - int(dob.left(4)) - (1 if day.right(5) < dob.right(5) else 0)


func _test_birthdays() -> void:
	for row in [["2009-06-14", "2027-11-20", 18], ["2009-11-20", "2027-11-20", 18], ["2009-11-21", "2027-11-20", 17],
			["2009-01-05", "2027-11-20", 18], ["2009-03-01", "2028-03-01", 19], ["2009-03-02", "2028-03-01", 18],
			["2008-02-29", "2027-03-01", 19], ["2008-12-28", "2027-11-20", 18]]:
		var got := DraftAges.on_day(row[0], row[1])
		_check(int(got) == int(row[2]) and got < float(row[2]) + 1.0, "born %s, on %s he is %d (%.3f)" % [row[0], row[1], row[2], got])


func _test_a_class() -> void:
	GameState.reset()
	var pool: Array = GameState.draftee_pool
	_check(pool.size() > 100, "the 2027 class is in the pool (%d)" % pool.size())
	var by := {}
	for p in pool:
		var age := int(p["age"])
		by[age] = int(by.get(age, 0)) + 1
		_check(age == _years(str(p["dob"]), "2027-11-20"), "%s, born %s, shows %d" % [p["id"], p["dob"], age])
	print("CLASS|2027|", by)
	var spec := {"role": "MID", "height_cm": 184, "first": "Test", "last": "Kid", "dna": []}
	_check(GameState.add_custom_prospect(spec) == "", "the career's own prospect joins")
	var own: Dictionary = GameState.draftee_pool[-1]
	_check(int(own["age"]) == 18 and bool(own.get("user_created", false)), "and is 18 on draft night (%s)" % str(own["age"]))
	# A real class is its real age on the night too, and nobody is too old for his own draft.
	var real := LegacyRollover.real_class(1996)
	var aged: Array = Prospects.age_pool(real.duplicate(), 1996, {})
	_check(aged.size() == real.size() and real.size() > 50, "all of the real 1996 class can be drafted (%d)" % aged.size())
	for p in aged:
		_check(int(p["age"]) == _years(str(p["dob"]), "1996-11-20"), "%s, born %s, shows %d" % [p["real_name"], p["dob"], int(p["age"])])


func _test_passed_over() -> void:
	var cls := Prospects.generate_class(2030, 4)
	var pool: Array = Prospects.age_pool(cls, 2030, {})
	_check(pool.size() == cls.size(), "nobody is too old for his own draft (%d of %d)" % [pool.size(), cls.size()])
	for year in [2031, 2032, 2033, 2034, 2035]:
		pool = Prospects.age_pool(pool, year, {})
		var ok := true
		for p in pool:
			ok = ok and int(p["age"]) == _years(str(p["dob"]), "%d-11-20" % year) and int(p["age"]) < 22
		_check(ok, "passed over, each is his real age at the %d draft, and under 22 (%d left)" % [year, pool.size()])
	_check(pool.is_empty(), "and in time every one is past draft age")


## A real-lists career at the end of its first season.
func _start() -> void:
	GameState.reset()
	GameState.career_seed = SUITE_SEED
	GameState.replay_seed = SUITE_SEED
	GameState.real_after_draft = not GameDB.national_draft.is_empty()
	GameState.begin_real_lists()
	GameState.choose_real_club("FRE")
	GameState.draft.auto_until_user_turn()
	GameState.finish_intake_draft()


## Close the season as it stands, hold the draft, start the next one.
func _roll() -> bool:
	GameState.tutorials = false
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.open_offseason()
	if not GameState.begin_intake_draft():
		return false
	var guard := 0
	while not GameState.draft.is_finished() and guard < 500:
		guard += 1
		GameState.draft.auto_until_user_turn()
		if GameState.draft.is_user_turn():
			GameState.draft.pick_for_me()
	return GameState.finish_intake_draft()


## Every man on a list, with his club.
func _listed() -> Dictionary:
	var out := {}
	for code in GameState.season.lists:
		for p in GameState.season.lists[code]:
			out[str(p["id"])] = p
	return out


## Everyone made up on a list or a free agent, at his age as `year` starts; returns how many.
func _all_right(year: int) -> int:
	var n := 0
	for p in _listed().values() + GameState.free_agents:
		if DraftAges.is_ours(p):
			n += 1
			_check(int(p["age"]) == _years(str(p["dob"]), "%d-03-01" % year), "%s, born %s, shows %d as %d starts" % [
					p["id"], p["dob"], int(p["age"]), year])
	return n


func _test_two_seasons() -> void:
	_start()
	var real := {}
	for p in _listed().values():
		real[str(p["id"])] = float(p["age"])
	_check(_roll() and GameState.season_year == 2028, "the 2027 class is drafted and 2028 starts")
	var n := _all_right(2028)
	_check(n > 50, "clubs took made-up kids (%d)" % n)
	var ok := true
	var seen := 0
	for p in _listed().values():
		if real.has(str(p["id"])):
			seen += 1
			ok = ok and is_equal_approx(float(p["age"]), float(real[str(p["id"])]) + 1.0)
	_check(ok and seen > 500, "every real man is exactly a year older (%d)" % seen)
	for p in GameState.draftee_pool:
		if DraftAges.is_ours(p):
			_check(int(p["age"]) == _years(str(p["dob"]), "2028-11-20"), "%s waits at his age for the 2028 draft" % p["id"])
	# One passed over joins during the season: his age on a list, not the draft's.
	var left: Array = GameState._passed_over_prospects().filter(func(p): return DraftAges.is_ours(p))
	_check(not left.is_empty(), "some were passed over")
	if not left.is_empty():
		var p: Dictionary = left[0]
		GameState.draftee_pool.erase(p)
		GameState._join("GEE", p)
		_check(int(p["age"]) == _years(str(p["dob"]), "2028-03-01"), "signed mid-season, he shows %d (born %s)" % [int(p["age"]), p["dob"]])
	_check(_roll() and GameState.season_year == 2029, "2029 starts")
	_check(_all_right(2029) > n, "and everyone made up is his age again")


## Add the years the old rule gave: one in the pool, and draft night's age carried into the season.
func _old_way() -> void:
	for p in _listed().values() + GameState.free_agents:
		if DraftAges.is_ours(p):
			p["age"] = float(p["age"]) + 1.72
	for p in GameState.draftee_pool:
		if DraftAges.is_ours(p):
			p["age"] = float(p["age"]) + 1.0


func _test_old_save() -> void:
	_start()
	_check(_roll(), "a season in")
	var right := {}
	for p in _listed().values() + GameState.draftee_pool + GameState.free_agents:
		right[str(p["id"])] = float(p["age"])
	_old_way()
	var state: Dictionary = GameState._save_state()
	_check(int(state.get("class_ages", 0)) == 2, "a save from this build says its ages are right")
	state.erase("class_ages")
	_check(CareerSave.write(state, GameState._save_meta(), GameState.save_path) and GameState.load_career(), "an older save loads")
	var ok := true
	var ours := 0
	for p in _listed().values() + GameState.draftee_pool + GameState.free_agents:
		ours += 1 if DraftAges.is_ours(p) else 0
		if absf(float(p["age"]) - float(right[str(p["id"])])) > 0.001:
			ok = false
			_check(false, "%s %.3f, not %.3f" % [p["id"], float(p["age"]), float(right[str(p["id"])])])
	_check(ok and ours > 150, "every made-up kid has his right age and nobody else moved (%d)" % ours)
	# Saved again, it is left alone.
	var kid: Dictionary = _listed().values().filter(func(p): return DraftAges.is_ours(p))[0]
	kid["age"] = 30.5
	_check(GameState.save_career() and GameState.load_career(), "saved and loaded again")
	_check(is_equal_approx(float(_listed()[str(kid["id"])]["age"]), 30.5), "a save already put right is loaded as written")


## A career from 1990: the real kids it drafts, and a save from before they were put right.
func _test_real_kids() -> void:
	GameState.reset("1990")
	GameState.career_seed = SUITE_SEED
	GameState.replay_seed = SUITE_SEED
	GameState.begin_real_lists()
	GameState.choose_real_club("GEE")
	GameState.draft.auto_until_user_turn()
	GameState.finish_intake_draft()
	var hird := func(where: Array) -> Dictionary:
		var got := where.filter(func(p): return str(p.get("real_name", "")) == "James Hird")
		return got[0] if got.size() == 1 else {}
	if GameState.season_year == 1990:
		_check(int(hird.call(GameState.draftee_pool).get("age", 0)) == 17, "James Hird, born 4 February 1973, is 17 at the 1990 draft")
	var first := {}
	for p in _listed().values():
		first[str(p["id"])] = float(p["age"])
	for year in [1991, 1992]:
		_check(_roll() and GameState.season_year == year, "%d starts" % year)
		_check(_all_right(year) > 20, "clubs took real kids")
		var him: Dictionary = hird.call(_listed().values())
		var hart: Array = _listed().values().filter(func(p): return str(p.get("real_name", "")) == "Ben Hart")
		_check(hart.size() == 1 and int(hart[0]["age"]) == year - 1975, "Ben Hart of Adelaide, born 9 July 1974, is %s as %d starts" % [
				str(hart[0]["age"]) if hart.size() == 1 else "missing", year])
		_check(him.is_empty() or int(him["age"]) == year - 1973, "James Hird is %s as %d starts" % [him.get("age", ""), year])
		for p in _listed().values():
			if first.has(str(p["id"])):
				_check(is_equal_approx(float(p["age"]), float(first[str(p["id"])]) + float(year - 1990)), "%s is a year older" % p["real_name"])
	# A save made with only the made-up kids put right.
	var right := {}
	for p in _listed().values() + GameState.draftee_pool + GameState.free_agents:
		right[str(p["id"])] = float(p["age"])
	for p in _listed().values() + GameState.draftee_pool + GameState.free_agents:
		if DraftAges.is_ours(p):
			p["age"] = float(p["age"]) + 1.0
	var state: Dictionary = GameState._save_state()
	state["class_ages"] = 1
	_check(CareerSave.write(state, GameState._save_meta(), GameState.save_path) and GameState.load_career(), "the older save loads")
	for p in _listed().values() + GameState.draftee_pool + GameState.free_agents:
		_check(absf(float(p["age"]) - float(right[str(p["id"])])) < 0.001, "%s is %.3f, not %.3f" % [p["id"], float(p["age"]), float(right[str(p["id"])])])
