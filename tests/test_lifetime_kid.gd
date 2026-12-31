extends RefCounted
## The once-in-a-lifetime kid (scripts/state/LifetimeKid.gd): when he comes; a
## piece a season from 15 with no name in it, every clue true of him and of two
## more; nothing about him to see before draft night; named once drafted, 99
## from then on; the picks in his draft, his price and his ask; the question at
## 25; saved, and started in an older save. No match is played: the rounds are
## staged. Seeded by design.

const SUITE_SEED := 26
## Made-up careers the class and the clues are read over.
const CAREERS := 25
const Ran := preload("res://tests/functions_ran.gd")
const MadeSeason := preload("res://tests/made_season.gd")

var failures: Array[String] = []
var _checks := 0
var _failures: Array[String]:
	get:
		return failures


func run(_tree: SceneTree) -> void:
	await _t("_test_when_he_comes")
	await _t("_test_class_and_clues")
	await _t("_test_a_piece_a_season")
	await _t("_test_nothing_to_see_before_the_draft")
	await _t("_test_draft_night_and_after")
	await _t("_test_picks_in_his_draft")
	await _t("_test_what_happened")
	await _t("_test_saves")
	await _t("_test_copy")
	GameState.delete_saved_career()
	print(Ran.line("Lifetime kid", self))
	for f in failures:
		print("  FAIL: " + f)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _start() -> void:
	GameState.reset()
	GameState.career_seed = SUITE_SEED
	GameState.replay_seed = SUITE_SEED
	GameState.start_season("FRE", GameDB.club_list("FRE"))


func _news() -> Array:
	return GameState.news.filter(func(n): return str(n.get("kind", "")) == LifetimeKid.KIND)


## The career's season is `year`, his class (drafted then) made and in the pool.
func _his_year(career_seed: int) -> Dictionary:
	GameState.season = null
	GameState.career_seed = career_seed
	GameState.replay_seed = career_seed
	GameState.lifetime_kid = {}
	GameState.season_year = 2027
	var year := int(LifetimeKid._book(GameState)["year"])
	var cls := Prospects.generate_class(year, career_seed)
	LifetimeKid.place(GameState, cls, year)
	GameDB.register_draftees(cls)
	GameState.season_year = year
	GameState.draftee_pool = Prospects.age_pool(cls, year, {})
	GameState.drafted_draftees = {}
	return LifetimeKid._find(cls, str(GameState.lifetime_kid["id"]))


func _test_when_he_comes() -> void:
	var seen := {}
	for s in range(1, 400):
		var y := LifetimeKid.first_year(s, 2027)
		seen[y] = true
		if y < 2030 or y > 2041 or Prospects.super_draft(s, y):
			_check(false, "Career %d: %d is season 4 to 15 and no super draft" % [s, y])
		var after := LifetimeKid.next_year(s, y)
		if after - y <= LifetimeKid.APART or Prospects.super_draft(s, after):
			_check(false, "Career %d: the next, %d, is over 30 seasons on and no super draft" % [s, after])
	_check(seen.size() == 12, "Any of the 12 seasons can be his (%d)" % seen.size())


func _test_class_and_clues() -> void:
	GameState.reset()
	for s in range(1, CAREERS + 1):
		var p := _his_year(s)
		_check(not p.is_empty(), "Career %d has him in the class" % s)
		if p.is_empty():
			continue
		var year := int(GameState.season_year)
		_check(int(p["draft_rank"]) >= 2 and int(p["draft_rank"]) <= 5, "He is ranked 2 to 5 (%d)" % int(p["draft_rank"]))
		_check(int(str(p["dob"]).left(4)) == year - 18 and int(str(p["dob"]).substr(5, 2)) <= 6, "Born in the first half of the year he needs (%s)" % p["dob"])
		_check(str(p.get("tied_club", "")) == "" and not p.has("intl"), "No club has first call on him")
		var teams: Array = LifetimeKid.REGIONS[GameState.lifetime_kid["region"]].map(func(t): return t[0])
		_check(teams.has(str(p["draft_team"])), "He plays where the caller said (%s)" % p["draft_team"])
		var a := LifetimeKid.piece(GameState, 18)
		_check(not a.is_empty(), "Career %d has a Combine piece" % s)
		if a.is_empty():
			continue
		# Read the clue back off its own words and count who it fits.
		var said := str(a["standfirst"])
		var top := 0
		for n in LifetimeKid.TOPS:
			if said.contains("in the top %s of" % LifetimeKid._word(n)):
				top = n
		var tests := Combine.TESTS.map(func(t): return str(t[0])).filter(func(k): return said.contains(LifetimeKid._test_name(k)))
		_check(tests.size() in [1, 2] and said.contains("both") == (tests.size() == 2), "It names one test or two (%s)" % said)
		var fit := []
		for q in GameState.draftee_pool:
			if not said.contains("18-year-old %s from" % LifetimeKid.LINES[str(q["role"])]):
				continue
			if tests.all(func(k): return _place(q, k) < top):
				fit.append(q)
		_check(said.contains("from %s, and" % LifetimeKid.FROM[GameState.lifetime_kid["region"]]), "It says where he is from")
		_check(fit.has(p), "The clue is true of him (%s)" % said)
		var close := fit.filter(func(q): return teams.has(str(q["draft_team"])) and int(q["age"]) == 18 and str(q["dob"]).left(4) == str(year - 18))
		_check(close.size() >= 3, "Three kids fit every clue (%d)" % close.size())
		_check(fit.size() <= top, "No more than %d of them (%d)" % [top, fit.size()])
		_check(said.contains(". %s %s" % [LifetimeKid._cap(LifetimeKid._word(fit.size())), LifetimeKid.LINES[str(p["role"])]]), "It says how many did it (%d: %s)" % [fit.size(), said])


## How many others did as well as him or better in a test, 999 when he did not sit it.
func _place(p: Dictionary, key: String) -> int:
	var seed := GameState.prospect_read_seed()
	var mine := Combine.result(p, key, seed)
	if mine < 0.0:
		return 999
	var low := bool(Combine.test(key)[3])
	return Combine.field(GameState.draftee_pool, key, seed).filter(func(r): return r <= mine if low else r >= mine).size() - 1


func _test_a_piece_a_season() -> void:
	_start()
	LifetimeKid.check(GameState)
	var year := int(GameState.lifetime_kid["year"])
	_check(year == 2030 and _news().is_empty(), "Drafted in 2030, and nothing before the round it runs (%d)" % year)
	GameState.season.round_index = 18
	LifetimeKid.check(GameState)
	LifetimeKid.check(GameState)
	_check(_news().size() == 1 and str(_news()[0]["by"]).begins_with("Kev Pollard"), "At 15, once: Kev Pollard")
	_check(str(_news()[0]["text"]).contains("15-year-old") and not LifetimeKid.hyped(GameState, year), "A 15-year-old, and no pick is dearer for it")
	GameState.season_year = year - 2
	GameState.season.round_index = 15
	LifetimeKid.check(GameState)
	_check(_news().size() == 1, "A year on, nothing until its round")
	GameState.season.round_index = 16
	LifetimeKid.check(GameState)
	_check(_news().size() == 2 and str(_news()[0]["by"]).begins_with("Gary Haddon") and str(_news()[0]["text"]).contains("%d National Draft" % year),
			"At 16: Gary Haddon, with the draft clubs are after")
	_check(LifetimeKid.hyped(GameState, year) and not LifetimeKid.hyped(GameState, year + 1), "Its first-rounders are dearer from then")
	GameState.season_year = year - 1
	GameState.season.round_index = MidseasonDraft.CARNIVAL_AFTER
	LifetimeKid.check(GameState)
	_check(_news().size() == 3 and str(_news()[0]["by"]).begins_with("Margaret Ashby"), "At 17, in carnival week: Margaret Ashby")


func _test_nothing_to_see_before_the_draft() -> void:
	GameState.reset()
	# The class of a year is the same in every career; he is not.
	var names := {}
	for s in [35, 37, 41, 43, 47, 49]:
		names[GameDB.player_display_name(_his_year(s))] = true
	_check(GameState.season_year == 2030 and names.size() >= 5, "Six careers, one draft year, another name in each (%s)" % str(names.keys()))
	for s in range(1, 9):
		var p := _his_year(s)
		var plain := Prospects.generate_class(int(GameState.season_year), s)
		var was := LifetimeKid._find(plain, str(p["id"]))
		Potential.assign(p)
		Potential.assign(was)
		_check(int(p["potential"]) == int(was["potential"]) and int(p["potential"]) < 95 and p["attr"] == was["attr"],
				"On the board he is what his place made him (%d)" % int(p["potential"]))
		var more := p.keys().filter(func(k): return not was.has(k))
		_check(more.is_empty(), "Nothing on him marks him out (%s)" % str(more))


func _test_draft_night_and_after() -> void:
	_start()
	var p := _his_year(SUITE_SEED).duplicate(true)
	_start()
	var year := GameState.season_year
	GameState.lifetime_kid = {"from": 2027, "year": year, "region": "bush", "told": [15, 16, 17, 18], "id": str(p["id"]), "men": []}
	Potential.assign(p)
	GameState.season.lists["CAR"].append(p)
	GameState.drafted_draftees[str(p["id"])] = "CAR"
	var row := func(n: int, club: String, id: String) -> Dictionary: return {"pick": n, "club": club, "player_id": id}
	var history := [row.call(1, "MEL", "a"), row.call(2, "GEE", "b"), row.call(3, "MEL", "c"), row.call(4, "CAR", str(p["id"])),
			row.call(5, "SYD", "d")]
	LifetimeKid.draft_night(GameState, history)
	var line := str(_news()[0]["standfirst"])
	_check(line == ("Recruiters first talked about %s in %d, when he was 15, but they kept his name secret until the draft. "
			+ "Carlton drafted him with pick 4. Two other clubs picked before Carlton, and both chose someone else.") % [GameDB.player_display_name(p), year - 3], "Named, with who passed (%s)" % line)
	_check(str(LifetimeKid.named(GameState, year + 1).get("line", "")) == line and LifetimeKid.named(GameState, year).is_empty(),
			"The wrap before the next season has it, and no other's")
	_check(int(p["potential"]) == 99 and bool(p["lifetime"]), "He can reach 99 from then on")
	_check(int(GameState.lifetime_kid["year"]) > year + 30 and str(GameState.lifetime_kid["id"]) == "", "The next is over 30 seasons away")
	# Not a star yet: an ordinary first contract and an ordinary price.
	LifetimeKid.season_end(GameState)
	_check(not p.has("top_ask") and not TradePrice.made(p), "He has made nothing yet")
	# A star: the best paid man there is, and twice a franchise player's price.
	p["attr"] = Rating.shift_to(p["attr"], Rating.apos_of(p), 93.0)
	var twin := p.duplicate(true)
	twin["id"] = "twin"
	twin.erase("lifetime")
	LifetimeKid.season_end(GameState)
	var top := 0
	for code in GameState.season.lists:
		for q in GameState.season.lists[code]:
			top = maxi(top, int(q.get("salary", 0)))
	_check(Contracts.asking_salary(p) > top, "He asks for more than anyone is on (%d over %d)" % [Contracts.asking_salary(p), top])
	_check(is_equal_approx(TradePrice.points(p, true), 2.0 * TradePrice.points(twin, true)), "He costs twice a franchise player")
	_check(TradePrice.franchise_of([p, twin], []).has(str(p["id"])), "His club treats him as one at any age")
	_check(TradePrice.words(p, true) != TradePrice.words(twin, true), "And says so (%s)" % TradePrice.words(p, true))


func _test_picks_in_his_draft() -> void:
	_start()
	MadeSeason.finish(GameState, GameState.season.ladder.keys())
	GameState.open_offseason()
	GameState.lifetime_kid = {"from": 2027, "year": 2029, "region": "bush", "told": [15], "id": "", "men": []}
	var id := "pick:2029:1:GEE"
	var second := "pick:2029:2:GEE"
	_check(not GameState.pick_asset(id).is_empty() and float(GameState._worth_to("SYD", GameState.pick_asset(id), {})) > 0.0, "The pick can be traded")
	var before := [TradePrice.asset_points(GameState.pick_asset(id)), GameState._worth_to("SYD", GameState.pick_asset(id), {}),
			TradePrice.asset_points(GameState.pick_asset(second))]
	GameState.lifetime_kid["told"] = [15, 16]
	var after := [TradePrice.asset_points(GameState.pick_asset(id)), GameState._worth_to("SYD", GameState.pick_asset(id), {}),
			TradePrice.asset_points(GameState.pick_asset(second))]
	_check(is_equal_approx(after[0], before[0] * 1.15), "A first-rounder in his draft costs 15%% more (%.0f to %.0f)" % [before[0], after[0]])
	_check(is_equal_approx(after[1], before[1] * 1.15), "And is worth that to a rival (%.1f to %.1f)" % [before[1], after[1]])
	_check(is_equal_approx(after[2], before[2]), "A second-rounder is as it was")


func _test_what_happened() -> void:
	_start()
	var p: Dictionary = GameState.season.lists["CAR"][20]
	var man := {"id": str(p["id"]), "name": GameDB.player_display_name(p), "year": GameState.season_year - 7, "since": 2017, "club": "CAR", "pick": 4, "asked": false}
	GameState.lifetime_kid = {"from": 2027, "year": 2060, "region": "bush", "told": [], "id": "", "men": [man]}
	p["attr"] = Rating.shift_to(p["attr"], Rating.apos_of(p), 70.0)
	LifetimeKid.season_end(GameState)
	LifetimeKid.season_end(GameState)
	_check(_news().size() == 1 and str(_news()[0]["headline"]) == "Why didn't %s become a star?" % man["name"], "Asked once, at 25")
	man["asked"] = false
	p["attr"] = Rating.shift_to(p["attr"], Rating.apos_of(p), 91.0)
	LifetimeKid.season_end(GameState)
	_check(_news().size() == 1, "Never of one who came good")
	man["asked"] = false
	man["id"] = "gone"
	GameState.departed_names["gone"] = {"age": 23.4}
	LifetimeKid.season_end(GameState)
	_check(str(_news()[0]["text"]).contains("ended when he was 23"), "One who is out of it (%s)" % str(_news()[0]["text"]))


func _test_saves() -> void:
	_start()
	GameState.season.round_index = 18
	LifetimeKid.check(GameState)
	var kept := GameState.lifetime_kid.duplicate(true)
	_check(GameState.save_career(), "The career saves")
	GameState.lifetime_kid = {}
	_check(GameState.load_career() and JSON.stringify(GameState.lifetime_kid) == JSON.stringify(kept), "And loads with him in it")
	LifetimeKid.check(GameState)
	_check(_news().size() == 1, "Nothing runs twice for it")
	# A save from before he was in the game.
	GameState.lifetime_kid = {}
	GameState.season_year = 2040
	LifetimeKid.check(GameState)
	var year := int(GameState.lifetime_kid["year"])
	_check(year >= 2043 and year <= 2054, "An older save gets one in its next 15 seasons (%d)" % year)


func _test_copy() -> void:
	GameState.reset()
	for s in range(1, 13):
		var p := _his_year(s)
		if p.is_empty():
			continue
		for age in [15, 16, 17, 18]:
			var a := LifetimeKid.piece(GameState, age)
			var text := "%s %s" % [a.get("headline", ""), a.get("standfirst", "")]
			_check(CopyRules.check(text).is_empty(), "In the game's words (%s: %s)" % [str(CopyRules.check(text)), text])
			_check(not text.contains(GameDB.player_display_name(p)) and not text.contains(str(p["last"])), "Never his name (%s)" % text)
			_check(not text.contains(str(p["draft_team"])), "Nor his club (%s)" % text)
			var s2 := NewsFront.story({"kind": LifetimeKid.KIND, "text": text, "headline": a["headline"], "standfirst": a["standfirst"]})
			_check(str(s2["headline"]) == str(a["headline"]) and str(s2["standfirst"]) == str(a["standfirst"]), "The news page draws both halves")
