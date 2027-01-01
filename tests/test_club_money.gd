extends RefCounted
## Club revenue, the football department's soft cap and tax, and coach wages (row 193).

const Ran := preload("res://tests/functions_ran.gd")
const Tap := preload("res://tests/tap.gd")

var failures: Array[String] = []
var checks := 0

## Every season here is seeded: a clock seed makes a different league each run.
const SUITE_SEED := 2027


func run() -> void:
	GameState.replay_seed = SUITE_SEED
	_t("_test_limits")
	_t("_test_revenue_moves")
	_t("_test_tax")
	_t("_test_coach_asks")
	_t("_test_every_club_fits")
	_t("_test_wage_fixed_at_signing")
	_t("_test_over_the_ask")
	_t("_test_rival_pays_over")
	_t("_test_drop_one_first")
	_t("_test_making_room_is_costed")
	_t("_test_auto_fill_is_costed")
	_t("_test_every_contract_is_costed")
	_t("_test_a_new_season")
	_t("_test_save_and_reload")
	_t("_test_old_save")
	_t("_test_before_the_soft_cap")
	_t("_test_new_clubs")
	await _t("_test_budget_screen")
	await _t("_test_offer_buttons")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Club money", self))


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
	GameState.season.finals = {"done": true, "premier": "BRL", "runner_up": "HAW", "slots": {"L_PF1": "COL", "L_PF2": "SYD"}}
	GameState.open_offseason()


## The agreed line: 92% of the soft cap for the smallest club, 112% for the largest.
func _test_limits() -> void:
	var league: Array = ClubMoney.REVENUE_2025.values()
	_check(ClubMoney.limit(int(league.min()), league) == int(round(ClubMoney.SOFT_CAP * 0.92)), "The smallest club may spend 92% of the soft cap")
	_check(ClubMoney.limit(int(league.max()), league) == int(round(ClubMoney.SOFT_CAP * 1.12)), "The largest may spend 112%")
	var mid := int((int(league.min()) + int(league.max())) / 2.0)
	_check(absi(ClubMoney.limit(mid, league) - int(ClubMoney.SOFT_CAP * 1.02)) < 10, "Halfway between earns halfway between")
	_check(ClubMoney.limit(5, [5, 5]) == ClubMoney.SOFT_CAP, "Clubs all the same size all spend the soft cap")


## Revenue moves with the finish, for every club, once.
func _test_revenue_moves() -> void:
	_career()
	var before := {}
	for code in GameState.season.clubs:
		before[code] = ClubMoney.revenue(GameState, code)
	GameState.season.finals = {"done": true, "premier": "BRL", "runner_up": "GEE", "slots": {"L_PF1": "COL", "L_PF2": "SYD"}}
	ClubMoney.settle_season(GameState)
	var ladder: Array = GameState.season.ladder_sorted().map(func(r): return str(r["code"]))
	var want := {"BRL": 1.03, "GEE": 1.02, "COL": 1.01, "SYD": 1.01}
	for code in ladder.slice(-4):
		if not want.has(code):
			want[code] = 0.99
	var wrong := []
	for code in before:
		if ClubMoney.revenue(GameState, code) != int(round(int(before[code]) * float(want.get(code, 1.0)))):
			wrong.append(code)
	_check(wrong.is_empty() and before.size() == 18, "Flag 3%%, runner-up 2%%, preliminary finalists 1%%, bottom four down 1%%, the rest level %s" % [wrong])
	_check(ClubMoney.revenue_line(GameState, "GEE", 2028).contains("up 2% for a losing Grand Final"), "Ours says why it moved")
	var now := ClubMoney.revenue(GameState, "BRL")
	ClubMoney.settle_season(GameState)
	_check(ClubMoney.revenue(GameState, "BRL") == now, "A season moves it once")


## 37.5c on each dollar over, 75c the second year running, always inside the limit.
func _test_tax() -> void:
	_check(ClubMoney.tax(ClubMoney.SOFT_CAP, false) == 0 and ClubMoney.tax(ClubMoney.SOFT_CAP + 766000, false) == 287250
			and ClubMoney.tax(ClubMoney.SOFT_CAP + 766000, true) == 574500, "$766k over costs $287k in tax, $575k the next year")
	_career("CAR")
	var year := GameState.season_year
	for again in [false, true]:
		(GameState.club_money["CAR"]["over"] as Array).clear()
		if again:
			GameState.club_money["CAR"]["over"] = [year - 1]
		var most := ClubMoney.spendable(GameState, "CAR", year)
		var bill := most + ClubMoney.tax_for(GameState, "CAR", year, most)
		_check(absi(bill - ClubMoney.limit_for(GameState, "CAR", year)) <= 2, "Carlton's spending and its tax fill the limit exactly (%d)" % bill)
	GameState.club_money["CAR"]["over"] = []
	var room := GameState.department_room_m()
	GameState.department_budget = ClubBudget.fit_to({"recruiting": 3, "development": 3, "high_performance": 3}, room)
	var book := ClubMoney.book(GameState, "CAR", year)
	_check(int(book["wages"]) + int(book["dials"]) + int(book["tax"]) + int(book["left"]) == int(book["limit"]) and int(book["left"]) >= 0,
			"The bar's parts add up to the limit %s" % [book])
	_check(int(book["tax"]) > 0, "Carlton can spend into the tax (%s)" % [book])
	GameState.club_money.erase("locked")
	ClubMoney.lock_season(GameState)
	_check(ClubMoney.repeated(GameState, "CAR", year + 1) and not ClubMoney.repeated(GameState, "CAR", year + 2),
			"Over this year means 75c next year, and a year under clears it")
	_check(not ClubMoney.repeated(GameState, "MEL", year + 1), "A club under the soft cap is not marked")


## Asks by rating and reputation, from the agreed examples.
func _test_coach_asks() -> void:
	var ask := func(rating: float, rep: float, job: String) -> int:
		return ClubMoney.coach_ask({"skills": {"teach": rating, "tactics": rating, "manage": rating}, "rep": rep}, job)
	var mid := float(ClubMoney.REP_USUAL["assistant"])
	var top := float(ClubMoney.REP_USUAL["SC"])

	_check(absi(ask.call(79.0, mid, "SA") - 540000) <= 20000 and absi(ask.call(72.0, mid, "SA") - 400000) <= 20000,
			"A 79 assistant asks about $540k and a 72 about $400k")
	_check(absi(ask.call(86.0, top, "SC") - 1100000) <= 20000, "An 86 senior coach asks about $1.1m")
	_check(ask.call(40.0, mid, "FWD") >= 150000 and ask.call(40.0, top, "SC") == 500000, "Never under $150k, or $500k for a senior coach")
	var high: int = ask.call(79.0, 100.0, "SA")
	var low: int = ask.call(79.0, 0.0, "SA")
	var usual: int = ask.call(79.0, mid, "SA")
	_check(absf(float(high) / usual - 1.15) < 0.03 and absf(float(low) / usual - 0.85) < 0.03,
			"Reputation moves it 15%% either way (%d, %d, %d)" % [low, usual, high])
	_check(ClubMoney.counted(1000000, "SC") == 800000 and ClubMoney.counted(1000000, "SA") == 1000000,
			"A fifth of a senior coach's wage sits outside the soft cap")


## A new career: all 18 clubs inside their limits, tax and all, with your wage in yours.
func _test_every_club_fits() -> void:
	_career()
	var year := GameState.season_year
	var over := []
	for code in GameState.season.clubs:
		var book := ClubMoney.book(GameState, code, year)
		if int(book["left"]) < 0:
			over.append(code)
	_check(over.is_empty() and GameState.season.clubs.size() == 18, "Every club fits its limit at a career's start %s" % [over])
	var theirs := ClubMoney.staff_wages(GameState.coaches, "GEE", "SC")
	_check(ClubMoney.wages(GameState, "GEE") == theirs + 520000, "You cost $520k of the soft cap, whoever you replaced")


## His wage is set when he signs, and nothing he does later moves it until he signs again.
func _test_wage_fixed_at_signing() -> void:
	_offseason()
	var c: Dictionary = GameState.club_staff("GEE")["FWD"]
	var wage := int(c["wage"])
	c["skills"]["teach"] = 95.0
	c["rep"] = 95
	_check(ClubMoney.coach_ask(c, "FWD") > wage and ClubMoney.paid_to(c) == wage, "A better season lifts his ask, not his wage")
	c["contract_to"] = GameState.season_year
	_check(GameState.expiring_staff().has(c), "His deal is up")
	GameState.resign_staff(str(c["cid"]))
	_check(int(c["wage"]) == ClubMoney.coach_ask(c, "FWD"), "Re-signed, he is on his new ask")
	GameState.release_staff(str(c["cid"]))
	_check(not c.has("wage") and ClubMoney.paid_to(c) == 0, "Out of work he costs nothing")


## Each 10% over his ask takes 5 points off what holds him, and the wage follows him in.
func _test_over_the_ask() -> void:
	_check(ClubMoney.over_ask_points(0.0) == 0 and ClubMoney.over_ask_points(0.1) == 5 and ClubMoney.over_ask_points(0.2) == 10
			and ClubMoney.over_ask_points(0.5) == 10, "5 points for each 10% over, 10 at most")
	_offseason("COL")
	GameState.release_staff(str(GameState.club_staff("COL")["FWD"]["cid"]))
	GameState.release_staff(str(GameState.club_staff("COL")["SA"]["cid"]))
	var turned := {}
	var steady := true
	var seen := 0
	for c in GameState.coach_board("rivals"):
		for job in GameState.coach_approach_jobs(str(c["cid"])):
			var w := []
			for over in CoachMarket.OVER_STEPS:
				w.append(GameState.coach_offer_weight(str(c["cid"]), job, over))
			seen += 1
			if w[2] > 0 and (absi(w[0] - w[1] - 5) > 1 or absi(w[1] - w[2] - 5) > 1):
				steady = false
			if turned.is_empty() and w[0] >= 50 and w[2] < 50:
				turned = {"cid": str(c["cid"]), "job": job, "w": w}
	_check(seen > 0 and steady, "Every approach weighs 5 points less for each 10%% (%d coaches and jobs)" % seen)
	if turned.is_empty():
		# No club's hold lands in the last ten points this season: put one there.
		for c in GameState.coach_board("rivals"):
			var jobs := GameState.coach_approach_jobs(str(c["cid"]))
			if jobs.is_empty() or GameState.coach_offer_weight(str(c["cid"]), jobs[0]) < 50:
				continue
			while GameState.coach_offer_weight(str(c["cid"]), jobs[0]) > 59:
				c["broken"] = {str(c["club"]): int((c.get("broken", {}) as Dictionary).get(str(c["club"]), 0)) + 1}
			if GameState.coach_offer_weight(str(c["cid"]), jobs[0]) >= 50:
				turned = {"cid": str(c["cid"]), "job": jobs[0]}
				break
	_check(not turned.is_empty(), "Someone stays at his ask and comes for 20% more")
	if turned.is_empty():
		return
	var c := GameState.coach(str(turned["cid"]))
	var ask := ClubMoney.coach_ask(c, str(turned["job"]))
	_check(GameState.coach_short(str(turned["cid"]), str(turned["job"]), 0.2) == 0, "Collingwood can pay him")
	var out := GameState.approach_coach(str(turned["cid"]), str(turned["job"]), 0.2)
	_check(bool(out.get("joined", false)) and int(c["wage"]) == ClubMoney.offer(ask, 0.2),
			"At 20%% over he comes, on that wage (%d of an ask of %d)" % [int(c.get("wage", 0)), ask])


## A rival goes over the ask only as far as it takes, and never past its money.
func _test_rival_pays_over() -> void:
	_offseason()
	var year := GameState.season_year
	var found := {}
	for c in GameState.coach_board("rivals"):
		if str(c["job"]) == "SC" or found.size() == 2:
			continue
		var trial: Dictionary = c.duplicate(true)
		for n in 8:
			trial["broken"] = {str(trial["club"]): n}
			var need := CoachMarket.over_needed(trial, "SA", year, {}, 100000000, 0)
			if need > 0.0:
				found["pays"] = true
				var points := ClubMoney.over_ask_points(need)
				_check(not CoachMarket.stays(trial, CoachMarket.club_answer(trial), "SA", year, 0, {}, points)
						and CoachMarket.stays(trial, CoachMarket.club_answer(trial), "SA", year, 0, {}, points - 5),
						"A rival pays %d%% over because less would not have done it" % int(need * 100))
				_check(CoachMarket.over_needed(trial, "SA", year, {}, 100000, 0) == -1.0, "Without the money it doesn't get him")
				break
		if not found.is_empty():
			break
	_check(not found.is_empty(), "Somewhere a rival has cause to pay over the ask")


## "You drop one first": no coach until there is room, and nothing drops by itself.
func _test_drop_one_first() -> void:
	_offseason("GCS")
	GameState.release_staff(str(GameState.club_staff("GCS")["SA"]["cid"]))
	var pick := ""
	for c in GameState.staff_shortlist("SA"):
		pick = str(c["cid"])
		break
	_check(pick != "", "Someone would take our senior assistant job")
	if pick == "":
		return
	# Spend until he doesn't fit.
	var c := GameState.coach(pick)
	for job in ["MID", "FWD", "DEF", "DEV"]:
		var held: Dictionary = GameState.club_staff("GCS").get(job, {})
		if not held.is_empty():
			held["wage"] = 620000
	GameState.department_budget = ClubBudget.defaults()
	_check(GameState.coach_short(pick, "SA") > 0, "We can't pay him with every department at Standard")
	var split: Dictionary = GameState.department_budget.duplicate()
	GameState.appoint_staff("SA", pick)
	_check(str(c.get("club", "")) != "GCS" and GameState.department_budget == split, "So he doesn't sign, and no department drops by itself")
	var tries := 0
	while GameState.coach_short(pick, "SA") > 0 and tries < 3:
		GameState.set_department_budget(ClubBudget.AREA_ORDER[tries], 0)
		tries += 1
	_check(tries > 0 and GameState.coach_short(pick, "SA") == 0, "Lowering %d departments makes the room" % tries)
	GameState.appoint_staff("SA", pick)
	_check(str(c.get("club", "")) == "GCS" and int(ClubMoney.book(GameState, "GCS", GameState.money_year())["left"]) >= 0,
			"Now he signs, inside the limit")
	_check(not bool(GameState.set_department_budget("recruiting", 3).get("ok", true)), "And the department can't go back up past what is left")


## What a signing leaves is what it really leaves, the man who steps down to make room included,
## and when the newcomer held the same job at his old club.
func _test_making_room_is_costed() -> void:
	_offseason("COL")
	var staff := GameState.club_staff("COL")
	GameState.release_staff(str(staff["FWD"]["cid"]))
	var sa: Dictionary = staff["SA"]
	sa["rep"] = 0   # he would step down
	_check(str(GameState.coach_room_answer("SA").get("move", "")) == "FWD", "Our senior assistant would step down to forwards coach")
	var tried := 0
	for c in GameState.coach_board("rivals"):
		var cid := str(c["cid"])
		if str(c["job"]) != "SA" or GameState.coach_room_job(cid) != "SA" or GameState.coach_offer_weight(cid, "SA") >= 50:
			continue
		var said := GameState.coach_left(cid, "SA")
		var out := GameState.coach_room_go(cid, "SA")
		_check(bool(out.get("joined", false)) and str(sa["job"]) == "FWD", "A rival's senior assistant takes the job and ours steps down")
		_check(int(ClubMoney.book(GameState, "COL", GameState.money_year())["left"]) == said, "What is left is what the offer said")
		tried += 1
		break
	_check(tried == 1, "A rival's senior assistant would come")


## Auto-fill takes only a coach we can pay. Left open to Round 1 the club fills the job, the
## money still adds up, and the news says which department paid.
func _test_auto_fill_is_costed() -> void:
	_offseason("GCS")
	var staff := GameState.club_staff("GCS")
	GameState.release_staff(str(staff["SA"]["cid"]))
	_check(GameState.can_auto_fill("SA"), "With money left Auto-fill has someone")
	(staff["MID"] as Dictionary)["wage"] = 1500000
	var room := GameState.department_room_m()
	staff["MID"]["wage"] = int(staff["MID"]["wage"]) + int((room - ClubBudget.total_m(GameState.department_budget)) * 1000000.0) - 20000
	_check(not GameState.can_auto_fill("SA"), "With $20k left it has nobody")
	var before := ClubBudget.total_m(GameState.department_budget)
	GameState._fill_open_staff()
	_check(GameState.club_staff("GCS").has("SA") and ClubBudget.total_m(GameState.department_budget) < before
			and int(ClubMoney.book(GameState, "GCS", GameState.money_year())["left"]) >= 0, "The club fills it and a department pays")
	_check(GameState.news.any(func(n): return str(n.get("text", "")).contains("to pay the coaches the club signed for us")), "The news says which")


## A rival re-signs a coach, and we promote one, only when the money covers it.
func _test_every_contract_is_costed() -> void:
	_career("GEE")
	var coaches: Dictionary = GameState.coaches
	var sa: Dictionary = GameState.club_staff("CAR")["SA"]
	var bill := ClubMoney.staff_wages(coaches, "CAR", "SA") + ClubMoney.coach_ask(sa, "SA")
	_check(CoachMarket._can_keep(coaches, sa, {"CAR": {"most": bill, "easy": bill}}), "Carlton keeps him with the exact money")
	_check(not CoachMarket._can_keep(coaches, sa, {"CAR": {"most": bill - 1, "easy": bill}}), "A dollar short, it can't")
	_check(CoachMarket._can_keep(coaches, sa, {}), "With no soft cap he is kept")
	var staff := GameState.club_staff("GEE")
	CoachMarket.release(coaches, str(staff["SA"]["cid"]), GameState.season_year)
	GameState.coach_approaches = [{"cid": str(staff["MID"]["cid"]), "from_job": "MID", "club": "CAR", "job": "SA",
			"over": 0.0, "choice": "", "text": ""}]
	_check(GameState.approach_promote_block(0) == "", "We can promote him")
	staff["FWD"]["wage"] = 6000000
	_check(GameState.approach_promote_block(0) != "", "With $6m already on one coach we can't")
	_check(GameState.answer_approach(0, "promote") != "" and str(staff["MID"]["job"]) == "MID", "And nothing moves")


## Every rival's coaches and departments fit its money once the market has run.
func _test_a_new_season() -> void:
	_offseason()
	var year := GameState.money_year()
	var over := []
	for code in GameState.season.clubs:
		if int(ClubMoney.book(GameState, code, year)["left"]) < 0:
			over.append(code)
	_check(over.is_empty(), "After the coaching market every club fits next year's limit %s" % [over])
	_check(int(GameState.club_money.get("settled", 0)) == GameState.season_year and ClubMoney.revenue(GameState, "BRL") == int(round(78810000 * 1.03)),
			"Revenue moved before the departments were set")


func _test_save_and_reload() -> void:
	_offseason()
	GameState.club_money["COL"]["over"] = [GameState.season_year]
	var book: Dictionary = GameState.club_money.duplicate(true)
	var wages := ClubMoney.wages(GameState, "GEE")
	var split: Dictionary = GameState.department_budget.duplicate()
	_check(GameState.save_career() and GameState.load_career(), "The career saves and loads")
	var same := ClubMoney.revenue(GameState, "BRL") == int(book["BRL"]["revenue"]) and ClubMoney.repeated(GameState, "COL", GameState.season_year + 1)
	_check(same and int(GameState.club_money["settled"]) == int(book["settled"]), "Revenue and last year's tax survive it")
	_check(ClubMoney.wages(GameState, "GEE") == wages and GameState.department_budget == split, "So do the wages and the split")


## A save from before clubs had money: revenue opens, coaches are paid what they ask, and the season's split stands.
func _test_old_save() -> void:
	_career()
	GameState.season.round_index = 5
	GameState.department_budget = {"recruiting": 3, "development": 2, "high_performance": 2}
	GameState.department_budget_year = GameState.season_year
	_check(GameState.save_career(), "The career saves")
	var state := CareerSave.read(GameState.save_path)
	state.erase("club_money")
	for cid in state["coaches"]:
		(state["coaches"][cid] as Dictionary).erase("wage")
	_check(CareerSave.write(state, CareerSave.read_meta(GameState.save_path), GameState.save_path) and GameState.load_career(), "The old save loads")
	_check(ClubMoney.revenue(GameState, "GEE") == ClubMoney.start_revenue("GEE") and ClubMoney.staff_wages(GameState.coaches, "MEL") > 1000000,
			"Every club has revenue and every coach a wage")
	_check(GameState.department_budget == {"recruiting": 3, "development": 2, "high_performance": 2}, "This season's split is left alone")
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.season.finals = {"done": true, "premier": "BRL", "runner_up": "HAW"}
	GameState.open_offseason()
	_check(int(ClubMoney.book(GameState, "GEE", GameState.money_year())["left"]) >= 0, "The next one fits our money")


## Legacy before 2015: no soft cap and no tax, the same limit by revenue, in that year's dollars.
func _test_before_the_soft_cap() -> void:
	_career()
	_check(not ClubMoney.capped(2014) and ClubMoney.capped(2015), "The soft cap starts in 2015")
	_check(ClubMoney.tax_for(GameState, "CAR", 2014, 20000000) == 0 and ClubMoney.tax_for(GameState, "CAR", 2015, 20000000) > 0, "No tax before it")
	_check(ClubMoney.spendable(GameState, "CAR", 2014) == ClubMoney.limit_for(GameState, "CAR", 2014), "Before it a club may spend its whole limit")
	_check(DepartmentMoney.cap_line(GameState, "CAR", 2014).contains("starts in 2015"), "The screen says so")


## Tasmania and a made-up club start on the middle club's revenue.
func _test_new_clubs() -> void:
	var all: Array = ClubMoney.REVENUE_2025.values()
	all.sort()
	var middle := int((int(all[8]) + int(all[9])) / 2.0)
	_check(all.size() == 18 and ClubMoney.start_revenue("TAS") == middle and ClubMoney.start_revenue("FORGE1") == middle,
			"A club with no record starts on the middle club's revenue ($%d)" % middle)


## The Budget tab on a phone: every figure comes from the book and the banned words stay out.
func _test_budget_screen() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for club in ["GCS", "CAR"]:
		_offseason(club)
		for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
			GameState.set_setting("seen_%s_intro" % key, true)
		tree.root.size = Vector2i(360, 800)
		var scene: Control = load("res://scenes/OffseasonScene.tscn").instantiate()
		scene._tab = "budget"
		tree.root.add_child(scene)
		for i in 4:
			await tree.process_frame
		var year := GameState.money_year()
		var book := ClubMoney.book(GameState, club, year)
		for key in ["wages", "dials", "left"]:
			var row := scene.find_child("Budget_part_" + key, true, false)
			_check(row != null and (row.find_child("Figure", true, false) as Label).text == ClubMoney.text(int(book[key]), year),
					"%s: the %s figure is the book's" % [club, key])
		var bad := []
		for l in scene.find_children("*", "Label", true, false):
			bad.append_array(CopyRules.check((l as Label).text))
		# Every club's money is a tap away on a phone.
		var open := scene.find_child("OpenEveryClub", true, false) as Button
		var why: String = await Tap.tap(open) if open != null else "no row for every club"
		for i in 4:
			await tree.process_frame
		var rows := 0
		for code in GameState.season.clubs:
			rows += 1 if scene.find_child("Club_" + str(code), true, false) != null else 0
		_check(why == "" and rows == 18, "All 18 clubs' departments show, a tap away (%s)" % why)
		for l in scene.find_children("*", "Label", true, false):
			bad.append_array(CopyRules.check((l as Label).text))
		_check(bad.is_empty(), "No banned words %s" % [bad])
		var wide := (scene.find_child("BudgetClubs", true, false) as Control).get_global_rect().end.x
		_check(wide <= scene.get_viewport_rect().size.x, "It fits a 360 phone (%.0f)" % wide)
		scene.queue_free()
		await tree.process_frame


## The coach board shows a rival's coach three offers with their cost and weighing, and makes the one pressed.
func _test_offer_buttons() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_offseason("COL")
	GameState.release_staff(str(GameState.club_staff("COL")["SA"]["cid"]))
	var cid := ""
	for c in GameState.coach_board("rivals"):
		if GameState.coach_approach_jobs(str(c["cid"])).has("SA"):
			cid = str(c["cid"])
			break
	_check(cid != "", "A rival's coach would listen")
	if cid == "":
		return
	tree.root.size = Vector2i(390, 844)
	var scene: Control = load("res://scenes/CoachBoardScene.tscn").instantiate()
	tree.root.add_child(scene)
	for i in 3:
		await tree.process_frame
	(scene.find_child("BoardApproach_%s_SA" % cid, true, false) as Button).emit_signal("pressed")
	await tree.process_frame
	var ask := ClubMoney.coach_ask(GameState.coach(cid), "SA")
	var right := 0
	for i in 3:
		var row := scene.find_child("Offer_%s_%d" % [cid, i], true, false)
		if row == null:
			continue
		var over: float = CoachMarket.OVER_STEPS[i]
		if (row.find_child("OfferCost", true, false) as Label).text.contains(ClubMoney.text(ClubMoney.offer(ask, over), GameState.money_year())) \
				and (row.find_child("OfferOdds", true, false) as Label).text.contains(str(GameState.coach_offer_weight(cid, "SA", over))):
			right += 1
	_check(right == 3, "Three offers, each with its cost and how he weighs it (%d)" % right)
	var comes := GameState.coach_offer_weight(cid, "SA", 0.2) < 50
	(scene.find_child("OfferGo_%s_2" % cid, true, false) as Button).emit_signal("pressed")
	await tree.process_frame
	_check((str(GameState.coach(cid).get("club", "")) == "COL") == comes, "He answers as the screen said he would")
	scene.queue_free()
	await tree.process_frame
