extends RefCounted
## The economy (rows 192-195): every club's money by the same rules as yours.

const Ran := preload("res://tests/functions_ran.gd")

var failures: Array[String] = []
var checks := 0

## Every season here is seeded: a clock seed makes a different league each run.
const SUITE_SEED := 2027


func run() -> void:
	GameState.replay_seed = SUITE_SEED
	_t("_test_rival_budgets")
	_t("_test_rival_budget_fine")
	_t("_test_rival_scouts_at_the_draft")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Economy", self))


## Row 192: every rival splits the same $10.5m from where it stands, and the
## split reaches its scouting, its young players and its legs.
func _test_rival_budgets() -> void:
	# The director's three choices, 2026-12-12 ("One step up"), written out.
	var up := ClubBudget.STANDARD + 1
	_check(int(ClubBudget.ai_allocation("contending")["high_performance"]) == up
			and int(ClubBudget.ai_allocation("rebuilding")["development"]) == up
			and int(ClubBudget.ai_allocation("building")["recruiting"]) == up,
			"A contender funds High performance, a rebuilder Development, the rest Recruiting")
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	_check(_rivals_fit_their_phase() == 17, "At a career's start all 17 rivals have one area a step up, by where they stand")
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.rival_budgets["MEL"] = {"recruiting": 0, "development": 0, "high_performance": 0}
	GameState.open_offseason()
	_check(_rivals_one_step_up() == 17,
			"The off-season sets all 17 rivals' splits afresh, Melbourne's stripped one included")
	var before: Dictionary = GameState.rival_budgets.duplicate(true)
	_check(GameState.save_career() and GameState.load_career() and GameState.rival_budgets == before,
			"Rivals' splits survive save and load")

	var kid := {"id": "kid", "age": 20.0, "attr": {}}
	var old := {"id": "old", "age": 28.0, "attr": {}}
	var base := {}
	for level in 4:
		# Three different levels, so an area feeding the wrong effect shows.
		var scouts := (level + 1) % 4
		var legs := (level + 2) % 4
		GameState.rival_budgets["MEL"] = {"recruiting": scouts, "development": level, "high_performance": legs}
		var kid_x: float = GameState._club_mult("MEL", kid, {}, true, "steady")
		var old_x: float = GameState._club_mult("MEL", old, {}, true, "steady")
		if level == 0:
			base = {"kid": kid_x / ClubBudget.development_mult(0), "old": old_x}
		_check(is_equal_approx(kid_x, float(base["kid"]) * ClubBudget.development_mult(level))
				and is_equal_approx(old_x, float(base["old"])),
				"Melbourne's Development level %d reaches its 20-year-old and not its 28-year-old" % level)
		_check(GameState.fitness_hp_level("MEL") == legs
				and is_equal_approx(GameState.club_scouting_mult("MEL"), ClubBudget.scouting_mult(scouts)),
				"Melbourne's High performance %d drives its legs and its Recruiting %d its scouts" % [legs, scouts])
	GameState.rival_budgets = {}
	_check(GameState.club_budget_level("MEL", "recruiting") == ClubBudget.STANDARD,
			"An old save's rivals run Standard until the next off-season")


## On draft night each rival's scouts read at its own Recruiting level.
func _test_rival_scouts_at_the_draft() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.open_offseason()
	GameState.rival_budgets["MEL"] = {"recruiting": 0, "development": 1, "high_performance": 1}
	GameState.rival_budgets["ESS"] = {"recruiting": 3, "development": 0, "high_performance": 0}
	_check(GameState.begin_intake_draft(), "The National Draft opens")
	if GameState.draft == null:
		return
	var mults: Dictionary = GameState.draft.scouting_mults
	_check(is_equal_approx(float(mults.get("MEL", -1.0)), ClubBudget.scouting_mult(0))
			and is_equal_approx(float(mults.get("ESS", -1.0)), ClubBudget.scouting_mult(3))
			and is_equal_approx(float(mults.get("GEE", -1.0)), GameState.recruiting_uncertainty_mult()),
			"Melbourne's scouts read wide, Essendon's sharp and yours by your own budget")


## How many rivals have one area a step over Standard, spending the whole budget.
func _rivals_one_step_up() -> int:
	var n := 0
	for code in GameState.season.clubs:
		if str(code) == GameState.my_club:
			continue
		var levels: Array = (GameState.rival_budgets.get(str(code), {}) as Dictionary).values()
		levels.sort()
		if levels == [ClubBudget.STANDARD, ClubBudget.STANDARD, ClubBudget.STANDARD + 1]:
			n += 1
	return n


## How many rivals hold exactly the split their phase calls for, inside the budget.
func _rivals_fit_their_phase() -> int:
	var n := 0
	for code in GameState.season.clubs:
		if str(code) == GameState.my_club:
			continue
		var got: Dictionary = GameState.rival_budgets.get(str(code), {})
		var area: String = ClubBudget.PHASE_AREA[GameState._club_phase(str(code))]
		var want := ClubBudget.defaults()
		want[area] = ClubBudget.STANDARD + 1
		if got == want and is_equal_approx(ClubBudget.total_m(got), ClubBudget.ANNUAL_M):
			n += 1
	return n


func _test_rival_budget_fine() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	YearEvents._penalty(GameState, {"op": "fine", "club": "MEL", "amount": 500000})
	var year: int = GameState.season_year + 1
	var cut := YearEvents.rival_cut_m(GameState, "MEL", year)
	GameState._set_rival_budgets(year)
	_check(cut > 0.0 and is_equal_approx(YearEvents.rival_cut_m(GameState, "ESS", year), 0.0)
			and is_equal_approx(YearEvents.budget_cut_m(GameState, year), 0.0),
			"A fine on Melbourne cuts Melbourne's budget and no one else's")
	_check(ClubBudget.total_m(GameState.rival_budgets["MEL"]) <= ClubBudget.ANNUAL_M - cut + 0.001
			and is_equal_approx(ClubBudget.total_m(GameState.rival_budgets["ESS"]), ClubBudget.ANNUAL_M),
			"Melbourne's split fits what the fine leaves")
	# Fined after the off-season has set next year's splits.
	GameState.department_budget_year = year
	YearEvents._penalty(GameState, {"op": "fine", "club": "ESS", "amount": 500000})
	_check(ClubBudget.total_m(GameState.rival_budgets["ESS"])
			<= ClubBudget.ANNUAL_M - YearEvents.rival_cut_m(GameState, "ESS", year) + 0.001,
			"A fine that lands after the splits are set still comes off Essendon's")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
