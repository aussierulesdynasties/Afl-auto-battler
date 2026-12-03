extends RefCounted
## The OWASP pass's business-logic half (A01 and A06 for a single-player game):
## the recruiting rules under odd input, repeats and the wrong time of year, on
## one seeded career. Run through tests/run_owasp_logic_tests.gd.
## A row that cannot run on this career prints "SKIP: <reason>".

const Ran := preload("res://tests/functions_ran.gd")

var failures: Array[String] = []
var checks := 0

const SUITE_SEED := 2027
const BIG_SALARY := 9223372036854775807

## Expiring players already used by a test: each offer is made to a fresh one.
var _used := {}


func run() -> void:
	failures.clear()
	checks = 0
	GameDB.reload()
	GameState.replay_seed = SUITE_SEED
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	_t("_test_recruiting_refused_in_season")
	_t("_test_match_xp_granted_once")
	_to_offseason()
	_t("_test_offseason_is_open")
	_t("_test_contract_years_clamped")
	_t("_test_contract_salary_floored")
	_t("_test_huge_contract_salary_current")
	_t("_test_huge_contract_salary_intended")
	_t("_test_huge_free_agent_salary_refused")
	_t("_test_free_agent_signs_once")
	_t("_test_release_once")
	_t("_test_trade_offer_accepted_once")
	_t("_test_release_stops_at_min_list")
	GameState.reset()
	print(Ran.line("OWASP logic", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _skip(why: String) -> void:
	print("SKIP: %s" % why)
	_check(true, why)


func _to_offseason() -> void:
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.ensure_finals()
	while not GameState.season.is_season_over():
		GameState.advance()
	# A rival board's letter would hold the off-season open on his answer: he stays.
	ClubMoves.settle_letter(GameState)


## A fresh expiring player of yours: no talks yet, not re-signed, not retiring.
func _fresh_expiring() -> Dictionary:
	for p in Contracts.expiring(GameState.my_list):
		var id := str(p["id"])
		if _used.has(id) or bool(p.get("resigned", false)) or p.has("talks") or GameState.retiring_now(p):
			continue
		_used[id] = true
		return p
	return {}


## The seasons an answer names ("re-signs for 3 seasons", "over 1 season"), or -1.
func _years_in(reason: String) -> int:
	var re := RegEx.create_from_string("(?:for|over) (\\d+) season")
	var m := re.search(reason)
	return int(m.get_string(1)) if m != null else -1


# --- In season -----------------------------------------------------------------

func _test_recruiting_refused_in_season() -> void:
	_check(not GameState.offseason_open(), "The off-season is closed in round 1")
	var p: Dictionary = GameState.my_list[0]
	var id := str(p["id"])
	var r := GameState.offer_contract(id, Contracts.senior_min(), 1)
	_check(not bool(r["ok"]), "A contract offer is refused in season (%s)" % str(r["reason"]))
	r = GameState.release_player(id)
	_check(not bool(r["ok"]), "A release is refused in season (%s)" % str(r["reason"]))
	r = GameState.offer_free_agent(id, Contracts.senior_min(), 1)
	_check(not bool(r["ok"]), "A free-agent offer is refused in season (%s)" % str(r["reason"]))
	r = GameState.accept_trade_offer(0)
	_check(not bool(r["ok"]), "Accepting a trade offer is refused in season")
	_check(GameState.list_player(id) == p, "Nothing changed for the player asked about")


func _xp_games() -> int:
	var n := 0
	for p in GameState.my_list:
		n += int(p.get("xp_games", 0))
	return n


func _test_match_xp_granted_once() -> void:
	var other := ""
	for c in GameDB.CLUB_ORDER:
		if str(c) != GameState.my_club:
			other = str(c)
			break
	var res := {"round": 0, "label": "OWASP", "home": GameState.my_club, "away": other, "players": {}}
	var before := _xp_games()
	GameState._grant_match_xp(res)
	var once := _xp_games()
	_check(once > before, "A match grants XP (%d -> %d)" % [before, once])
	GameState._grant_match_xp(res.duplicate(true))
	_check(_xp_games() == once, "The same match given again grants no more XP")
	_check(GameState.save_career(), "The career saves")
	_check(GameState.load_career(), "The career loads back")
	GameState._grant_match_xp(res.duplicate(true))
	_check(_xp_games() == once, "After a save and reload the same match grants no more XP")


# --- Off-season ----------------------------------------------------------------

func _test_offseason_is_open() -> void:
	_check(GameState.offseason_open(), "The off-season opens after the Grand Final")
	_check(not Contracts.expiring(GameState.my_list).is_empty(), "Some of your players are out of contract")


func _test_contract_years_clamped() -> void:
	for asked in [0, -5, 999]:
		var want := clampi(asked, 1, Contracts.MAX_YEARS)
		var told := -1
		for tries in range(6):
			var p := _fresh_expiring()
			if p.is_empty():
				break
			var r := GameState.offer_contract(str(p["id"]), Contracts.asking_salary(p), asked)
			told = _years_in(str(r["reason"]))
			if told != -1:
				_check(told == want, "An offer of %d seasons is taken as %d (answer: %s)" % [asked, want, str(r["reason"])])
				break
		if told == -1:
			_skip("no expiring player answered an offer of %d seasons with a term" % asked)


func _test_contract_salary_floored() -> void:
	var floor_pay := Contracts.senior_min()
	for asked in [-1, 0]:
		var p := _fresh_expiring()
		if p.is_empty():
			_skip("no fresh expiring player for a salary of %d" % asked)
			continue
		var r := GameState.offer_contract(str(p["id"]), asked, 1)
		_check(int(p.get("salary", 0)) >= floor_pay, "After an offer of %d he is paid at least the minimum" % asked)
		if bool(r["ok"]):
			_check(int(p["salary"]) == floor_pay, "An accepted offer of %d is paid the minimum" % asked)
		_check(GameState.my_payroll() > 0, "The payroll stays positive after an offer of %d" % asked)


## A huge offer to a fresh expiring player: [result, payroll before, player].
func _huge_offer() -> Array:
	var p := _fresh_expiring()
	if p.is_empty():
		return []
	var pay_before := GameState.my_payroll()
	var r := GameState.offer_contract(str(p["id"]), BIG_SALARY, 1)
	return [r, pay_before, p]


## Puts back what a huge offer changed (Undo reverses an accepted re-signing).
func _undo_huge(got: Array) -> void:
	if bool(got[0]["ok"]):
		_check(bool(GameState.undo_recruit()["ok"]), "Undo reverses the huge re-signing")


func _test_huge_contract_salary_current() -> void:
	var got := _huge_offer()
	if got.is_empty():
		_skip("no fresh expiring player for a huge salary")
		return
	# F-066
	_check(bool(got[0]["ok"]), "F-066 current: a salary far past the cap can be agreed")
	_check(GameState.my_payroll() < int(got[1]), "F-066 current: the payroll reads lower after it")
	_undo_huge(got)
	_check(GameState.my_payroll() == int(got[1]), "After Undo the payroll is as it was")


func _test_huge_contract_salary_intended() -> void:
	var got := _huge_offer()
	if got.is_empty():
		_skip("no fresh expiring player for a huge salary")
		return
	var holds := not bool(got[0]["ok"]) and str(got[0]["reason"]).begins_with("Not enough cap room")
	_undo_huge(got)
	if holds:
		_check(false, "F-066 intended now passes: delete the characterization (a salary past the cap is refused)")
	else:
		print("SKIP: F-066 expected-fail: a salary far past the cap is refused for cap room")
		_check(true, "F-066 expected-fail")


func _test_huge_free_agent_salary_refused() -> void:
	if GameState.free_agents.is_empty():
		_skip("no free agents on this career")
		return
	var id := str(GameState.free_agents[0]["id"])
	var r := GameState.offer_free_agent(id, BIG_SALARY, 1)
	_check(not bool(r["ok"]), "A free-agent offer far past the cap is refused (%s)" % str(r["reason"]))
	_check(GameState.list_player(id).is_empty(), "A refused free agent does not join your list")


func _test_free_agent_signs_once() -> void:
	var ids := []
	for q in GameState.free_agents:
		ids.append(str(q["id"]))
	var answers := {}
	for id in ids.slice(0, 40):
		var r := GameState.sign_free_agent(id, 1)
		if str(r.get("answer", "")) == "counter":
			r = GameState.offer_free_agent(id, int(r["salary"]), 1)
		var said := "%s/%s" % [str(r["ok"]), str(r.get("answer", ""))]
		answers[said] = int(answers.get(said, 0)) + 1
		if not (bool(r["ok"]) and str(r.get("answer", "")) == "signed"):
			continue
		var again := GameState.sign_free_agent(id, 1)
		_check(not bool(again["ok"]), "Signing the same free agent twice is refused (%s)" % str(again["reason"]))
		var n := 0
		for p in GameState.my_list:
			if str(p["id"]) == id:
				n += 1
		_check(n == 1, "He is on your list once (%d)" % n)
		_check(GameState.free_agent(id).is_empty(), "He is off the free-agent list")
		return
	_skip("no free agent signed outright on this career (answers %s)" % JSON.stringify(answers))


func _test_release_once() -> void:
	for p in GameState.my_list.duplicate():
		if GameState.retiring_now(p) or ListStings.release_held(p, GameState.season_year + 1):
			continue
		var id := str(p["id"])
		var r := GameState.release_player(id)
		if not bool(r["ok"]):
			continue
		var again := GameState.release_player(id)
		_check(not bool(again["ok"]), "Releasing the same player twice is refused (%s)" % str(again["reason"]))
		var n := 0
		for q in GameState.free_agents:
			if str(q["id"]) == id:
				n += 1
		_check(n <= 1, "He is on the market at most once (%d)" % n)
		return
	_skip("no player of yours could be released on this career")


func _test_trade_offer_accepted_once() -> void:
	var open := GameState.open_trade_offers()
	if open.is_empty():
		_skip("no trade offer is open on this career")
		return
	var i := int(open[0])
	GameState.accept_trade_offer(i)
	var again := GameState.accept_trade_offer(i)
	_check(not bool(again["ok"]), "Accepting the same trade offer twice is refused (%s)" % str(again["reason"]))
	_check(not GameState.open_trade_offers().has(i), "The offer is off the table after it was answered")


func _test_release_stops_at_min_list() -> void:
	var refused := ""
	for n in range(80):
		var released := false
		for p in GameState.my_list.duplicate():
			if GameState.retiring_now(p) or ListStings.release_held(p, GameState.season_year + 1):
				continue
			var r := GameState.release_player(str(p["id"]))
			if bool(r["ok"]):
				released = true
				break
			refused = str(r["reason"])
			break
		if not released:
			break
	_check(refused.begins_with("Your list cannot go below"), "Releasing stops at the minimum list (%s)" % refused)
	_check(GameState.my_list.size() + GameState._draft_takes_ahead() >= Contracts.min_list(),
			"The list is never below the minimum (%d + %d to come, minimum %d)" % [
				GameState.my_list.size(), GameState._draft_takes_ahead(), Contracts.min_list()])
