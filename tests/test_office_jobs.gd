extends RefCounted
## The list manager and the head of high performance on the coach market (row 191,
## rule 4.64a; grade, wage and effect: director, 2026-12-30, "Set them up this way").

const Ran := preload("res://tests/functions_ran.gd")
const Tap := preload("res://tests/tap.gd")

var failures: Array[String] = []
var checks := 0

## Every season here is seeded: a clock seed makes a different league each run.
const SUITE_SEED := 2027


func run() -> void:
	GameState.replay_seed = SUITE_SEED
	_t("_test_on_the_board")
	_t("_test_each_to_his_own_job")
	_t("_test_wage_and_cap")
	_t("_test_list_manager_moves_the_ask")
	_t("_test_fitness_moves_recovery")
	_t("_test_sign_one_out_of_work")
	_t("_test_approach_a_rivals")
	_t("_test_make_room")
	_t("_test_rivals_run_the_same_market")
	_t("_test_ten_off_seasons")
	_t("_test_old_save")
	await _t("_test_board_taps")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Office jobs", self))


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _career(club := "GEE") -> void:
	GameState.reset()
	GameState.start_season(club, GameDB.club_list(club))


## A career with its season over and the off-season open.
func _offseason(club := "GEE") -> void:
	_career(club)
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.season.finals = {"done": true, "premier": "BRL", "runner_up": "SYD", "weeks": [], "slots": {}}
	GameState.open_offseason()


## Every club has one of each, some are out of work, and the board shows each trade by itself.
func _test_on_the_board() -> void:
	_career()
	for job in Coaches.OFFICE_JOBS:
		var all := GameState.coach_board("all", job)
		var free := GameState.coach_board("free", job)
		_check(all.all(func(c): return Coaches.office(c) == job), "Only the %s market is on its page" % job)
		_check(all.size() - free.size() == 17 and free.size() == CoachMarket.OFFICE_POOL, "17 at rivals and %d out of work (%d, %d)" % [
				CoachMarket.OFFICE_POOL, all.size() - free.size(), free.size()])
		var grades := {}
		for c in all:
			grades[Coaches.grade(Coaches.skill(c, str(Coaches.OFFICE_SKILL[job])))] = true
			_check(str(c["generic_name"]) != "" and str(c["real_name"]) == "", "Nobody real is named")
		_check(grades.size() >= 3, "Their grades differ (%s)" % str(grades.keys()))
	_check(GameState.coach_board("all").all(func(c): return Coaches.office(c) == ""), "And neither is among the coaches")


## Nobody crosses between coaching and the two office jobs, up, down or across.
func _test_each_to_his_own_job() -> void:
	_offseason()
	var year := GameState.season_year
	var crossed := []
	for cid in GameState.coaches:
		var c: Dictionary = GameState.coaches[cid]
		for job in Coaches.ALL_JOBS:
			var his: bool = Coaches.office(c) == (job if Coaches.OFFICE_JOBS.has(job) else "")
			if not his and (CoachMarket.would_take(c, "CAR", job, year) or CoachMarket.would_listen(c, "CAR", job, year)):
				crossed.append([cid, job])
	_check(crossed.is_empty(), "Nobody would take a job that isn't his trade %s" % [crossed.slice(0, 3)])
	var sa: Dictionary = GameState.club_staff("CAR")["SA"]
	_check(CoachMarket.step_down_job(sa, ["LM", "HP"]) == "", "A senior assistant doesn't step down to list manager")
	_check(CoachMarket.club_answer(GameState.club_staff("CAR")["LM"]) == "stay", "A list manager isn't promised a coaching job")


## Paid as an assistant coach of the same rating is, inside a soft cap lifted to cover both.
func _test_wage_and_cap() -> void:
	_career()
	var rep := float(ClubMoney.REP_USUAL["assistant"])
	for job in Coaches.OFFICE_JOBS:
		var c := {"office": job, "skills": {str(Coaches.OFFICE_SKILL[job]): 72}, "rep": rep}
		var same := {"skills": {"teach": 72, "tactics": 72, "manage": 72}, "rep": rep}
		_check(ClubMoney.coach_ask(c, job) == ClubMoney.coach_ask(same, "SA") and absi(ClubMoney.coach_ask(c, job) - 400000) <= 20000,
				"A 72 %s asks about $400k, as an assistant does (%d)" % [job, ClubMoney.coach_ask(c, job)])
		var mine: Dictionary = GameState.club_staff("GEE")[job]
		_check(int(mine["wage"]) > 0 and mine.has("contract_to"), "Ours is on a wage and a contract")
	var staff := GameState.club_staff("GEE")
	var six := 0
	for job in ["SA", "MID", "FWD", "DEF", "DEV", "LM", "HP"]:
		six += int(staff[job]["wage"])
	_check(ClubMoney.wages(GameState, "GEE") == six + 520000, "Both are in the wage bill")
	var short := []
	for code in GameState.season.clubs:
		if ClubMoney.dial_room_m(GameState, code, GameState.season_year) < 3.0 * ClubBudget.cost_m(ClubBudget.STANDARD):
			short.append(code)
	_check(short.size() <= 2, "The lifted cap leaves clubs their three departments at Standard (short: %s)" % [short])


## An Elite list manager takes 3% off what our players ask to re-sign, a poor one adds 3%, and
## a free agent's price never moves.
func _test_list_manager_moves_the_ask() -> void:
	_offseason()
	var lm: Dictionary = GameState.club_staff("GEE")["LM"]
	var p := {}
	for q in GameState.my_list:
		if p.is_empty() or Contracts.asking_salary(q) > Contracts.asking_salary(p):
			p = q
	var ask := Contracts.asking_salary(p)
	for pair in [[86, 0.03], [92, 0.03], [70, 0.0], [54, -0.03]]:
		lm["skills"]["list"] = pair[0]
		var off := GameState.resign_off("GEE")
		_check(is_equal_approx(off, float(pair[1])), "At %d he takes %.0f%% off (%.4f)" % [pair[0], float(pair[1]) * 100.0, off])
		_check(absi(Contracts.asking_salary(p, off) - int(ask * (1.0 - float(pair[1])))) <= 500, "%d asks %d" % [ask, Contracts.asking_salary(p, off)])
	_check(int(round(730000 * (1.0 - 0.03) / 1000.0)) == 708, "A $730k man asks $708k")
	lm["skills"]["list"] = 86
	var off := GameState.resign_off("GEE")
	_check(Contracts.lowest(p, 3, off) < Contracts.lowest(p, 3), "The least he takes falls with it")
	_check(Contracts.asking_salary(p) == ask, "Anywhere else his price is the same")
	# A deal at his lower ask is no haggle.
	p["contract_years"] = 1
	p.erase("resigned")
	p.erase("haggle_points")
	GameState._resign(p, 3, Contracts.asking_salary(p, off), -1, "even", off)
	_check(not p.has("haggle_points") and int(p["salary"]) == Contracts.asking_salary(p, off), "He signs at it with no sting")
	_check(GameState.resign_off("CAR") == CoachEffects.list_off(GameState.club_staff("CAR")), "Carlton's list manager does the same for Carlton")


## An Elite head of high performance has players recover 5% faster, a poor one 5% slower.
func _test_fitness_moves_recovery() -> void:
	_career()
	var staff := GameState.club_staff("GEE")
	var hp: Dictionary = staff["HP"]
	for pair in [[86, 1.05], [70, 1.0], [54, 0.95]]:
		hp["skills"]["fitness"] = pair[0]
		_check(is_equal_approx(CoachEffects.fitness_mult(staff), float(pair[1])), "At %d recovery is x%.2f" % pair)
	staff.erase("HP")
	_check(CoachEffects.fitness_mult(staff) < 1.0, "With nobody in the job it is slower")
	# Through a real week: the same tired list, rested under each.
	var left := []
	for v in [86, 54]:
		hp["skills"]["fitness"] = v
		var list := [GameState.my_list[0].duplicate(true)]
		list[0]["workload"] = 60.0
		Workload.advance_week({"GEE": list}, [], "2027|R|1", {"GEE": CoachEffects.fitness_mult(GameState.club_staff("GEE"))})
		left.append(float(list[0]["workload"]))
	_check(left[0] < left[1], "A tired player is fresher after a week under the better one (%.1f, %.1f)" % left)


## Ours goes, and one out of work signs from the board, on his ask.
func _test_sign_one_out_of_work() -> void:
	_offseason()
	for job in Coaches.OFFICE_JOBS:
		var old: Dictionary = GameState.club_staff("GEE")[job]
		GameState.release_staff(str(old["cid"]))
		_check(GameState._vacancy_open(job) and not GameState.club_staff("GEE").has(job), "Released, his job opens for us to fill")
		_check(Council.ensure(GameState) == 0 and not GameState.club_staff("GEE").has(job), "Nobody is slipped into it")
		_check(GameState.staff_shortlist(job).size() == 4, "A shortlist of four (%d)" % GameState.staff_shortlist(job).size())
		var pick := ""
		for c in GameState.coach_board("free", job):
			if GameState.coach_sign_jobs(str(c["cid"])) == [job] and GameState.coach_short(str(c["cid"]), job) == 0:
				pick = str(c["cid"])
				break
		_check(pick != "" and pick != str(old["cid"]), "Someone out of work would take it, not the man we let go")
		if pick == "":
			continue
		_check(GameState.sign_free_coach(pick, job), "He signs")
		var c := GameState.coach(pick)
		_check(str(GameState.club_staff("GEE")[job]["cid"]) == pick and int(c["wage"]) == ClubMoney.coach_ask(c, job), "He has the job, on his ask")
		_check(str(GameState.news[0]["text"]).ends_with("as our %s." % Coaches.job_name(job)), "The news says so: %s" % GameState.news[0]["text"])
		var seated := Council.members(GameState, "GEE").filter(func(m): return str(m["id"]) == pick)
		_check(seated.size() == 1 and Council.loyalty(GameState, seated[0]) == 50, "He sits at our table, level with us")


## A rival's moves across only with a year or less left, and his club gets another.
func _test_approach_a_rivals() -> void:
	_offseason()
	var year := GameState.season_year
	GameState.release_staff(str(GameState.club_staff("GEE")["LM"]["cid"]))
	var came := false
	var stayed := 0
	for c in GameState.coach_board("rivals", "LM"):
		var cid := str(c["cid"])
		var ends := int(c["contract_to"]) <= year + 1
		if came:
			break   # the job is filled
		_check((GameState.coach_approach_jobs(cid) == ["LM"]) == ends, "He listens only with a year or less left (%s, %d)" % [cid, c["contract_to"]])
		if not ends:
			continue
		var home := str(c["club"])
		var weighs := GameState.coach_offer_weight(cid, "LM")
		var out := GameState.approach_coach(cid, "LM")
		_check(bool(out.get("joined", false)) == (weighs < 50), "He answers as he weighed it (%d)" % weighs)
		if bool(out.get("joined", false)):
			came = true
			_check(str(GameState.club_staff(home)["LM"]["cid"]) != cid, "%s has a new list manager" % home)
		else:
			stayed += 1
	_check(came or stayed > 0, "At least one was open to us")


## With the job filled, going after another says what ours would do, and does it.
func _test_make_room() -> void:
	_offseason()
	var ours := str(GameState.club_staff("GEE")["HP"]["cid"])
	var done := false
	for c in GameState.coach_board("free", "HP"):
		var cid := str(c["cid"])
		if GameState.coach_room_job(cid) != "HP" or GameState.coach_short(cid, "HP") > 0:
			continue
		var said := str(GameState.coach_room_answer("HP")["line"])
		_check(said.contains("head of high performance") and said.contains("leave the club"), "We are told ours would leave: %s" % said)
		var out := GameState.coach_room_go(cid, "HP")
		_check(bool(out.get("joined", false)) and str(GameState.club_staff("GEE")["HP"]["cid"]) == cid, "The new man has the job")
		_check(str(GameState.coach(ours).get("status", "")) == "free", "And ours is out of work")
		done = true
		break
	_check(done, "Someone out of work would take the job")


## A rival short of one fills it from the market, the best it can get first.
func _test_rivals_run_the_same_market() -> void:
	_career()
	var year := GameState.season_year
	var lm: Dictionary = GameState.club_staff("CAR")["LM"]
	CoachMarket._leave_job(lm, year)
	CoachMarket._not_renewed(lm, "CAR", year)
	var ctx := GameState._coach_market_ctx(GameState.coaches, {})
	var out := CoachMarket.offseason(ctx)
	var staff := Coaches.staff(GameState.coaches, "CAR")
	_check(staff.has("LM") and str(staff["LM"]) != str(lm["cid"]), "Carlton hires another list manager")
	for code in GameState.season.clubs:
		var had := Coaches.staff(GameState.coaches, str(code))
		_check(str(code) == "GEE" or (had.has("LM") and had.has("HP")), "%s has both" % code)
	_check((out["vacancies"] as Array).all(func(v): return Coaches.ALL_JOBS.has(str(v["job"]))), "Ours wait for us")


## Ten off-seasons: they change clubs, their grades hold, and the market never runs dry.
func _test_ten_off_seasons() -> void:
	_career()
	var coaches: Dictionary = GameState.coaches.duplicate(true)
	var start := GameState.season_year
	var moves := 0
	for i in 10:
		var year := start + i
		var before := {}
		for cid in coaches:
			if Coaches.office(coaches[cid]) != "" and str(coaches[cid]["status"]) == "club":
				before[cid] = str(coaches[cid]["club"])
		var ctx := GameState._coach_market_ctx(coaches, {})
		ctx["year"] = year
		ctx["my_club"] = ""
		CoachMarket.offseason(ctx)
		for cid in before:
			if not coaches.has(cid) or str(coaches[cid].get("club", "")) != before[cid]:
				moves += 1
		for job in Coaches.OFFICE_JOBS:
			var them := coaches.values().filter(func(c): return Coaches.office(c) == job)
			var free := them.filter(func(c): return str(c["status"]) == "free").size()
			var mean := 0.0
			for c in them:
				mean += Coaches.skill(c, str(Coaches.OFFICE_SKILL[job]))
			mean /= them.size()
			_check(free >= CoachMarket.OFFICE_POOL and mean > 66.0 and mean < 74.0,
					"%d %s: %d out of work, average %.1f" % [year, job, free, mean])
	_check(moves >= 5, "They change clubs (%d in ten off-seasons)" % moves)
	_check(coaches.values().all(func(c): return Coaches.office(c) == "" or (c["skills"] as Dictionary).size() == 1), "None picks up a coach's skills")


## A save from before they joined the market: they keep their seats, names, agendas and loyalty.
func _test_old_save() -> void:
	_career("COL")
	var office := {}
	for code in GameState.season.lists:
		office[code] = {}
		for job in Coaches.OFFICE_JOBS:
			var c: Dictionary = GameState.club_staff(str(code))[job]
			GameState.coaches.erase(c["cid"])
			office[code][job] = {"id": "O_%s_%s_7" % [code, job], "name": "Old %s" % code, "job": job, "since": 2027,
					"agenda": "youth", "manner": "warm"}
	for cid in GameState.coaches.keys():
		if Coaches.office(GameState.coaches[cid]) != "":
			GameState.coaches.erase(cid)
	GameState.council = {"office": office, "hired": 36}
	Opinion.add_raw(GameState.relations, "s:O_COL_LM_7", "test_up", 20, 0, "council", "Test", 2027, "Round 1")
	_check(GameState.save_career() and GameState.load_career(), "It loads")
	var lm: Dictionary = GameState.club_staff("COL")["LM"]
	_check(str(lm["cid"]) == "O_COL_LM_7" and GameDB.player_display_name(lm) == "Old COL", "Our list manager is still ours")
	var m: Dictionary = Council.members(GameState, "COL").filter(func(x): return str(x["job"]) == "LM")[0]
	_check(str(m["agenda"]) == "youth" and str(m["manner"]) == "warm" and Council.loyalty(GameState, m) > 50, "He wants what he wanted and is as loyal")
	_check(int(lm["wage"]) > 0 and lm.has("contract_to") and Coaches.skill(lm, "list") >= 55, "He has a grade, a wage and a contract now")
	_check(GameState.coach_board("free", "HP").size() == CoachMarket.OFFICE_POOL, "And there are others to go after")
	var one := JSON.stringify(lm)
	_check(GameState.save_career() and GameState.load_career() and JSON.stringify(GameState.club_staff("COL")["LM"]) == one,
			"The next save changes nothing about him")


## By finger at phone size: the list managers' page, its one grade, and Sign.
func _test_board_taps() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_offseason()
	GameState.release_staff(str(GameState.club_staff("GEE")["LM"]["cid"]))
	tree.root.size = Vector2i(390, 844)
	var scene: Control = load("res://scenes/CoachBoardScene.tscn").instantiate()
	tree.root.add_child(scene)
	for i in 3:
		await tree.process_frame
	var tab := scene.find_child("BoardTrade_LM", true, false) as Control
	_check(tab != null, "The board has a page for list managers")
	var why: String = await Tap.tap(tab)
	_check(why == "", "A finger's tap opens it (%s)" % why)
	for i in 2:
		await tree.process_frame
	var rows := scene.find_children("BoardRow_*", "", true, false)
	_check(rows.size() == GameState.coach_board("all", "LM").size(), "A row for every list manager (%d)" % rows.size())
	_check(scene.find_children("Skill_list", "", true, false).size() == rows.size() and scene.find_children("Skill_teach", "", true, false).is_empty(),
			"Each with the one grade")
	var wide := 0.0
	for r in rows:
		wide = maxf(wide, (r as Control).get_global_rect().end.x)
	_check(wide <= 390.0, "Every row fits a 390 px phone (%.0f)" % wide)
	var pick := ""
	for c in GameState.coach_board("free", "LM"):
		if GameState.coach_short(str(c["cid"]), "LM") == 0 and not GameState.coach_sign_jobs(str(c["cid"])).is_empty():
			pick = str(c["cid"])
			break
	var b := scene.find_child("BoardSign_%s_LM" % pick, true, false) as Button
	_check(b != null and b.text == "Sign as list manager", "One out of work has a Sign button")
	if b != null:
		why = await Tap.tap(b)
		_check(why == "" and str(GameState.club_staff("GEE").get("LM", {}).get("cid", "")) == pick, "A tap signs him (%s)" % why)
	scene.queue_free()
	await tree.process_frame
