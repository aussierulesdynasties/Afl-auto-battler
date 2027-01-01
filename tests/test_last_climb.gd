extends RefCounted
## One last go in a state league for a coach sacked with no second chance (LastClimb.gd, TODO row 128):
## who gets it, the state league jobs alone beside the heirs, a strong season that isn't enough, the
## premiership that is, the AFL job with no second chance, once only, and the sack that ends it there.
## No match engine is needed: tests/made_season.gd finishes each season.
## Run through tests/run_last_climb_tests.gd.

const Made := preload("res://tests/made_season.gd")
const Ran := preload("res://tests/functions_ran.gd")
const S := preload("res://tests/screens/screen.gd")
const SEED := 4403
const CLUB := "RIC"

var failures: Array[String] = []
var checks := 0
var _to := ""
var _tree: SceneTree
## The save made at the sacking: a career's start and close is most of the suite's time.
var _sacking := PackedByteArray()
## The save made once he is back in the AFL.
var _back := PackedByteArray()


func run(tree: SceneTree) -> void:
	_tree = tree
	GameState.delete_saved_career()
	_t("_test_offer")
	_t("_test_who_gets_none")
	await _t("_test_hub")
	_t("_test_heir_now")
	_t("_test_take_it")
	_t("_test_strong_season_is_not_enough")
	_t("_test_premiership")
	await _t("_test_letter_fits")
	_t("_test_once_only")
	_t("_test_sacked_there")
	_t("_test_second_chance_is_unchanged")
	GameState.delete_saved_career()
	print(Ran.line("Last climb", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _finish(last: String) -> void:
	var order: Array = (GameState.season.ladder as Dictionary).keys().filter(func(c): return str(c) != last)
	order.sort()
	order.append(last)
	Made.finish(GameState, order)


## The career loaded back to the sacking, closed afresh with what he has left.
func _sacked(reprieves := 0, climbed := 0, born := 0) -> void:
	var f := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	f.store_buffer(_sacking)
	f.close()
	_check(GameState.load_career() and GameState.is_sacked(), "(setup) the career loads back to the sacking")
	var st := ClubArcs._st(GameState)
	st["coach"]["reprieves"] = reprieves
	st["coach"]["climbed"] = climbed
	st["offers"] = []
	st["state_offers"] = []
	if born > 0:
		Heirs.line(GameState)["born"] = born
	GameState.news = []
	ClubMoves.season_close(GameState)


## Every line of news and every rule of plain copy it keeps.
func _news(part: String) -> bool:
	return GameState.news.any(func(n): return str(n.get("text", "")).contains(part) and CopyRules.check(str(n["text"])).is_empty())


func _test_offer() -> void:
	GameState.reset()
	GameState.replay_seed = SEED
	GameState.career_seed = SEED
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	_check(ClubMoves.reprieve_line(GameState).contains("one more chance"), "With a second chance left, the board's warning says so")
	ClubArcs._st(GameState)["coach"]["reprieves"] = 0
	_check(ClubMoves.reprieve_line(GameState) == LastClimb.warning(), "With none, it says what a sacking would leave him")
	_finish(CLUB)
	GameState.board["confidence"] = 0
	GameState.board["warned"] = true
	GameState._close_season_awards()
	_check(GameState.is_sacked() and LastClimb.choosing(GameState) and not ClubMoves.career_over(GameState), "Sacked with no second chance, he still has a choice")
	_check(ClubMoves.offers(GameState).is_empty(), "No AFL club wants him")
	var jobs := ClubMoves.state_offers(GameState)
	_check(jobs.map(func(o): return str(o["league"])) == GameDB.STATE_LEAGUE_IDS.map(func(i): return str(i)), "One job in each state league (%s)" % [jobs])
	for o in jobs:
		var alone := StateJob.standalone(str(o["league"]))
		var table: Array = (GameState.state_seasons[str(o["league"])] as StateSeason).ladder_sorted().map(func(r): return str(r["code"]))
		var below := table.slice(table.find(str(o["code"])) + 1).filter(func(c): return alone.has(c)).size()
		_check(below < LastClimb.FROM_BOTTOM, "%s is one of the lowest clubs in the %s (%d below)" % [o["name"], o["league"], below])
	_check(_news("Richmond have sacked you, and no other AFL club will hire you.") and jobs.all(func(o): return _news(str(o["name"]))), "The news says so and names the three clubs")
	_check(int(GameState.offseason_year) != int(GameState.season_year), "The off-season waits for his choice")
	_check(GameState.save_career() and GameState.load_career() and LastClimb.choosing(GameState), "The choice saves and loads")
	_sacking = FileAccess.get_file_as_bytes(GameState.save_path)
	# A save from before this knows nothing of a last go: he has had none.
	GameState.coach_arcs["coach"].erase("climbed")
	CoachArcs.ensure(GameState.coach_arcs)
	_check(int(GameState.coach_arcs["coach"]["climbed"]) == 0, "An older save gets the key")


func _test_who_gets_none() -> void:
	_sacked(0, 2024)
	_check(ClubMoves.career_over(GameState) and ClubMoves.state_offers(GameState).is_empty(), "A coach who has had his last go is finished")
	var year := int(GameState.season_year)
	_sacked(0, 0, year + 1 - Heirs.RETIRE_BY + 1)
	_check(ClubMoves.career_over(GameState), "So is one too old to take an AFL job after winning a premiership (%d)" % Heirs.age(GameState))
	_sacked(0, 0, year + 2 - Heirs.RETIRE_BY + 1)
	_check(LastClimb.choosing(GameState), "A year younger still has time (%d)" % Heirs.age(GameState))


## By real taps on a phone: the jobs, the terms, the heirs and back, then the State Hub.
func _test_hub() -> void:
	_sacked()
	GameState.event_sheets = false
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		GameState.set_setting("seen_%s_intro" % key, true)
	for key in ["training", "weekly_loop"]:
		GameState.set_setting("seen_%s_intro" % key, true)
	_tree.root.size = Vector2i(390, 844)
	var router: Node = _tree.root.get_node("Router")
	router.replace("hub")
	await _idle()
	var jobs := ClubMoves.state_offers(GameState)
	_check(jobs.all(func(o): return S.find(_tree, "TakeJob_" + str(o["code"])) != null), "A Take the job for each state club")
	_check(S.find(_tree, "JobOffersHead") == null and S.find(_tree, "ReprieveLine") == null, "No AFL jobs heading and no second chance line")
	var way := S.find(_tree, "StateJobWayBack") as Label
	_check(way != null and way.text == LastClimb.terms(), "It says what wins him an AFL job and what ends his career")
	_check(S.find(_tree, "RetireCoach") != null and S.find(_tree, "CarryOn") != null, "He can retire, or carry on as someone else")
	await _tap("CarryOn")
	_check(S.find(_tree, "HeirPage") != null and (S.find(_tree, "HeirIntro") as Label).text.contains("never coach again"), "The heirs' page says it ends his career")
	# He looks at an heir's clubs, comes back and takes the state job: nothing of that is left.
	Heirs.line(GameState)["pick"] = str(Heirs.choices(GameState)[0]["id"])
	Heirs.line(GameState)["offers"] = [{"code": "GEE"}]
	router.replace("main")
	await _idle()
	router.replace("hub")
	await _idle()
	var code := str(jobs[-1]["code"])
	await _tap("TakeJob_" + code)
	_check(router.current() == "state_hub" and StateJob.club(GameState) == code, "Take the job opens the State Hub at %s" % code)
	_check(Heirs.offers(GameState).is_empty() and not Heirs.line(GameState).has("pick"), "The heir he looked at is forgotten")
	var aim := S.find(_tree, "StateLastClimb") as Label
	_check(aim != null and aim.text == LastClimb.aim(GameState), "The State Hub says what he has to win")
	router.replace("main")
	await _idle()


func _tap(node_name: String) -> void:
	var b := S.find(_tree, node_name)
	if b == null:
		_check(false, "%s is on the page" % node_name)
		return
	var up: Node = b.get_parent()
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	if up != null:
		(up as ScrollContainer).ensure_control_visible(b)
	await _idle()
	var why: String = await S.tap(_tree, node_name)
	_check(why == "", "%s taps (%s)" % [node_name, why])
	await _idle()


func _idle(limit := 3000) -> void:
	for i in range(limit):
		if not S.busy(_tree):
			break
		await _tree.process_frame
	for i in range(8):
		await _tree.process_frame


## He can hand over straight away instead of taking a state league job.
func _test_heir_now() -> void:
	_sacked()
	_check(Heirs.choosing(GameState), "Someone can carry on already")
	var who: Dictionary = Heirs.choices(GameState)[0]
	Heirs.pick(GameState, str(who["id"]))
	if str(Heirs.line(GameState).get("heir", {}).get("of", "")) == "":
		_check(Heirs.take(GameState, str(who["id"]), str(Heirs.offers(GameState)[0]["code"])), "He takes an AFL club")
	_check(str(GameState.my_club) != "" and not GameState.is_sacked() and ClubMoves.state_offers(GameState).is_empty(), "The heir coaches %s and the state jobs are gone" % GameState.my_club)
	_check(ClubMoves.reprieves(GameState) == 1 and int(ClubArcs._st(GameState)["coach"]["climbed"]) == 0, "He starts with a second chance and a last go of his own")


func _take() -> void:
	_sacked()
	_to = str(ClubMoves.state_offers(GameState)[1]["code"])
	_check(ClubMoves.take_state_job(GameState, _to), "He takes the job at %s" % _to)


func _test_take_it() -> void:
	_take()
	_check(LastClimb.on(GameState) and StateJob.club(GameState) == _to, "He is on his last go")
	_check(int(ClubArcs._st(GameState)["coach"]["climbed"]) == int(GameState.season_year) and int(GameState.state_job["reprieves"]) == 0, "It is on his record, with no second chance")
	_check(not Heirs.choosing(GameState), "Nobody takes over while he is there")
	_check(GameState.save_career() and GameState.load_career() and LastClimb.on(GameState), "It saves and loads")
	_check(StateJob.step(GameState) != "" and LastClimb.on(GameState), "He starts the next season there")
	_check(GameState.save_career(), "(setup) saved in his first season there")


## His state season finished and closed with the result given.
func _season(premier: bool, met := true, finals := true, sacked := false) -> void:
	_finish(CLUB)
	StateJob._season_end(GameState, StateJob.season_of(GameState))
	var h: Dictionary = (GameState.state_job["history"] as Array)[-1]
	h["met"] = met
	h["finals"] = finals
	h["premier"] = premier
	GameState.state_job["board"]["sacked"] = sacked
	GameState.news = []
	GameState._close_season_awards()


func _test_strong_season_is_not_enough() -> void:
	_check(GameState.load_career() and LastClimb.on(GameState), "(setup) his first season there")
	_season(false)
	_check(not StateJob.letter_open(GameState) and StateJob.on(GameState), "The goal met and finals played bring no letter: he needs the premiership")


func _test_premiership() -> void:
	_check(GameState.load_career() and LastClimb.on(GameState), "(setup) his first season there")
	var year := int(GameState.season_year)
	_season(true)
	_check(StateJob.letter_open(GameState), "A premiership brings an AFL club's letter")
	_check(int(GameState.state_job["reprieves"]) == 0, "And no second chance")
	_check(_news("%s have won the %d %s premiership, a year after Richmond sacked you." % [GameDB.club_name(_to), year, StateJob.league(GameState)]), "The news tells it (%s)" % [GameState.news.map(func(n): return n["text"]).slice(0, 4)])
	var code := str(StateJob.letter(GameState)["code"])
	_check(code != CLUB, "It is not from the club that sacked him")
	var l := StateJob.letter(GameState)
	_check(LastClimb.offer_line(l).begins_with("%s president, %s, offers you" % [CopyRules.possessive(str(l["name"])), str(l["president"])]) and not LastClimb.offer_line(l).contains("their"), "The letter names the club it is from (%s)" % LastClimb.offer_line(l))
	for line in [LastClimb.offer_line(l), LastClimb.letter_risk(GameState, GameDB.club_name(code)), LastClimb.won_line(GameState), LastClimb.aim(GameState), LastClimb.terms(), LastClimb.warning(), LastClimb.second_chance_line(), LastClimb.spent_line(), LastClimb.heir_line("Sam Doyle"), LastClimb.sacked_line("Richmond", 3)]:
		_check(CopyRules.check(line).is_empty(), "Plain copy: %s %s" % [line, CopyRules.check(line)])
	_check(GameState.save_career(), "(setup) saved with the letter open")
	_check(StateJob.decline_letter(GameState) and LastClimb.on(GameState), "He can turn it down and stay")
	_check(GameState.load_career(), "(setup) the letter again")
	if ClubMoves.is_joining(GameState, code):
		_check(false, "(setup) the letter is from a club already playing (%s)" % code)
		return
	_check(StateJob.accept_letter(GameState) and str(GameState.my_club) == code, "He takes the %s job" % code)
	_check(ClubMoves.reprieves(GameState) == 0 and not LastClimb.possible(GameState), "With no second chance, and no more goes in a state league")
	_check(ClubMoves.reprieve_line(GameState).contains("your coaching career is over"), "And the board's warning says so")
	_check(GameState.start_next_season(), "The season rolls on")
	_check(str(ClubArcs._st(GameState)["active"].get("way_back", {}).get("mem", {}).get("old_code", "")) == CLUB, "The way back story starts, about Richmond")
	_check(GameState.save_career(), "(setup) saved back in the AFL")
	_back = FileAccess.get_file_as_bytes(GameState.save_path)


## The letter's two buttons stay inside a phone's page whatever the clubs are called.
func _test_letter_fits() -> void:
	_sacked()
	ClubMoves.take_state_job(GameState, str(ClubMoves.state_offers(GameState)[0]["code"]))
	GameState.state_job["club"] = "PTM"
	GameState.state_job["letter"] = {"year": int(GameState.season_year), "code": "NTH", "name": GameDB.club_name("NTH"), "answer": "", "president": "Sam Doyle",
			"finish": 12, "clubs": 18, "goal": "Make the finals", "list": ""}
	var router: Node = _tree.root.get_node("Router")
	for wide in [360, 390]:
		_tree.root.size = Vector2i(wide, 844)
		router.replace("state_hub")
		await _idle()
		for n in ["StateLetterStay", "StateLetterTake", "StateLetterRisk", "StateHubNews"]:
			var c := S.find(_tree, n) as Control
			_check(c != null and c.get_global_rect().end.x <= UiKit.view_width(c) - 12.0, "%s fits across a %d page (%s)" % [n, wide, c.get_global_rect() if c != null else "missing"])
		router.replace("main")
		await _idle()
	_check(StateJob.letter_open(GameState), "(setup) the letter was open")
	# Back to the save the next test reads.
	var f := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	f.store_buffer(_back)
	f.close()


func _test_once_only() -> void:
	_check(GameState.load_career() and str(GameState.my_club) != "", "(setup) back in the AFL")
	_finish(str(GameState.my_club))
	GameState.board["confidence"] = 0
	GameState.board["warned"] = true
	GameState._close_season_awards()
	_check(GameState.is_sacked() and ClubMoves.career_over(GameState), "Sacked again, his career is over")
	_check(Heirs.choosing(GameState), "And someone can carry on")
	# An AFL flag would have earned him a second chance as ever.
	var st := ClubArcs._st(GameState)
	st["coach"]["reprieves"] = 1
	ClubMoves.season_close(GameState)
	_check(ClubMoves.offers(GameState).size() > 0 and not LastClimb.choosing(GameState), "With a second chance earned, AFL clubs want him again")


func _test_sacked_there() -> void:
	_take()
	_check(StateJob.step(GameState) != "", "(setup) his first season there")
	_season(false, false, false, true)
	_check(StateJob.over(GameState) and StateJob.offers(GameState).is_empty(), "Sacked by his state league club, his career is over")
	_check(Heirs.choosing(GameState), "Someone can carry on")
	var who: Array = Heirs.choices(GameState).filter(func(c): return str(c["club"]) == "")
	if not who.is_empty():
		Heirs.pick(GameState, str(who[0]["id"]))
		var at := str(GameState.state_job["league"])
		_check(not Heirs.offers(GameState).is_empty() and Heirs.offers(GameState).all(func(o): return str(o.get("league", "")) == at), "At a club in that state league")


## A coach who takes a state league job with his second chance needs no premiership.
func _test_second_chance_is_unchanged() -> void:
	_sacked(1)
	_check(ClubMoves.offers(GameState).size() == ClubMoves.OFFERS and not LastClimb.choosing(GameState), "With a second chance, the AFL jobs are there")
	_to = str(ClubMoves.state_offers(GameState)[1]["code"])
	_check(ClubMoves.take_state_job(GameState, _to) and not LastClimb.on(GameState) and int(ClubArcs._st(GameState)["coach"]["climbed"]) == 0, "The state job he takes is not his last go")
	_check(StateJob.step(GameState) != "", "(setup) his first season there")
	_season(false)
	_check(StateJob.letter_open(GameState), "The goal met and finals played still bring a letter")
