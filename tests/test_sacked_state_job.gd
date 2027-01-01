extends RefCounted
## An AFL coach sacked at the season's close takes a state league job and fights
## his way back (TODO row 128): the jobs offered beside the AFL clubs', none
## with his second chance and his last go (tests/test_last_climb.gd) both used, the move (the old club, the board, the reprieve, the
## off-season run without him), the rollover, the save, a strong state season's
## letter, and the way back story and the full record at his next AFL club.
## No match engine is needed: tests/made_season.gd finishes each season.
## Run through tests/run_sacked_state_job_tests.gd.

const Made := preload("res://tests/made_season.gd")
const Ran := preload("res://tests/functions_ran.gd")
const S := preload("res://tests/screens/screen.gd")
const SEED := 4403
const CLUB := "RIC"

var failures: Array[String] = []
var checks := 0
## The state club he takes.
var _to := ""
var _tree: SceneTree


func run(tree: SceneTree) -> void:
	_tree = tree
	GameState.delete_saved_career()
	_t("_test_offers")
	_t("_test_no_second_chance")
	_t("_test_no_state_leagues")
	await _t("_test_hub_taps")
	_t("_test_retire_and_afl_job")
	_t("_test_take_state_job")
	_t("_test_next_season_and_save")
	_t("_test_way_back")
	GameState.delete_saved_career()
	print(Ran.line("Sacked state job", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## The season finished with `last` at the foot of the AFL ladder.
func _finish(last: String) -> void:
	var order: Array = (GameState.season.ladder as Dictionary).keys().filter(func(c): return str(c) != last)
	order.sort()
	order.append(last)
	Made.finish(GameState, order)


## Richmond's coach, last in 2026 and sacked by the game's own close.
func _sack() -> void:
	GameState.reset()
	GameState.replay_seed = SEED
	GameState.career_seed = SEED
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	_finish(CLUB)
	GameState.board["confidence"] = 0
	GameState.board["warned"] = true
	GameState._close_season_awards()


## The same sacking again, from the save _test_offers made (a career's start and
## close is most of the suite's time), closed afresh with `reprieves` left and
## his last go in a state league taken in `climbed` (0: never).
func _sacked_again(reprieves := 1, climbed := 0) -> void:
	_check(GameState.load_career() and GameState.is_sacked(), "(setup) the career loads back to the sacking")
	var st := ClubArcs._st(GameState)
	st["coach"]["reprieves"] = reprieves
	st["coach"]["climbed"] = climbed
	st["offers"] = []
	st["state_offers"] = []
	ClubMoves.season_close(GameState)


func _test_offers() -> void:
	_sack()
	_check(GameState.is_sacked(), "Last on the ladder with no confidence left, the board sacks him")
	var afl := ClubMoves.offers(GameState)
	var state := ClubMoves.state_offers(GameState)
	_check(afl.size() == ClubMoves.OFFERS, "The %d AFL jobs are still offered (%d)" % [ClubMoves.OFFERS, afl.size()])
	_check(state.map(func(o): return str(o["league"])) == GameDB.STATE_LEAGUE_IDS.map(func(i): return str(i)),
			"One job in each state league is offered beside them (%s)" % [state])
	for o in state:
		var code := str(o["code"])
		var alone := StateJob.standalone(str(o["league"]))
		var table: Array = (GameState.state_seasons[str(o["league"])] as StateSeason).ladder_sorted()
		var at := 0
		var below := 0
		for i in range(table.size()):
			if str(table[i]["code"]) == code:
				at = i + 1
			elif at > 0 and alone.has(str(table[i]["code"])):
				below += 1
		_check(alone.has(code) and below < ClubMoves.SACKED_FROM_BOTTOM,
				"%s is a club of its own near the foot of the %s (%d below)" % [o["name"], o["league"], below])
		_check(int(o["finish"]) == at and int(o["clubs"]) == table.size() and str(o["goal"]) != "",
				"%s's facts are the ladder's: %s" % [o["name"], o])
	_check(ClubMoves.choosing(GameState) and not ClubMoves.career_over(GameState), "He has a choice to make")
	GameState.open_offseason()
	_check(int(GameState.offseason_year) != int(GameState.season_year), "The off-season waits for his choice")
	var said: Array = GameState.news.filter(func(n): return str(n.get("text", "")).begins_with("Sacked by"))
	_check(not said.is_empty() and state.all(func(o): return str(said[0]["text"]).contains(str(o["name"]))),
			"The news names every job open to him (%s)" % [said.map(func(n): return n["text"])])
	var before := JSON.stringify(state)
	_check(GameState.save_career() and GameState.load_career() and JSON.stringify(ClubMoves.state_offers(GameState)) == before,
			"The state jobs save and load as they were")


## The ruling as it stands (Director Bible 5.2.21): with no second chance left, a coach who has
## already had his last go in a state league (LastClimb) is finished.
func _test_no_second_chance() -> void:
	_sacked_again(0, 2024)
	_check(GameState.is_sacked() and ClubMoves.offers(GameState).is_empty() and ClubMoves.state_offers(GameState).is_empty()
			and ClubMoves.career_over(GameState), "Sacked with no second chance left, nobody has a job for him: his career is over")


func _test_retire_and_afl_job() -> void:
	_sacked_again()
	_check(not ClubMoves.take_state_job(GameState, "RIC") and not ClubMoves.take_state_job(GameState, "NOBODY"),
			"Only a state job on offer can be taken")
	ClubMoves.retire_coach(GameState)
	_check(ClubMoves.state_offers(GameState).is_empty() and ClubMoves.career_over(GameState), "Retired, no state job is left open")
	_sacked_again()
	var to := str(ClubMoves.offers(GameState)[0]["code"])
	_check(ClubMoves.take_job(GameState, to) and str(GameState.my_club) == to and not StateJob.on(GameState)
			and ClubMoves.state_offers(GameState).is_empty(), "An AFL job is still taken as before, and the state jobs close")


## By real taps on a phone: the Hub's sacked card shows the state jobs with the
## way back, and Take the job opens the State Hub at his new club.
func _test_hub_taps() -> void:
	_sacked_again()
	GameState.event_sheets = false
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		GameState.set_setting("seen_%s_intro" % key, true)
	for key in ["training", "weekly_loop"]:
		GameState.set_setting("seen_%s_intro" % key, true)
	_tree.root.size = Vector2i(390, 844)
	var router: Node = _tree.root.get_node("Router")
	router.replace("hub")
	await _idle()
	var state := ClubMoves.state_offers(GameState)
	_check(state.size() == 3 and state.all(func(o): return S.find(_tree, "TakeJob_" + str(o["code"])) != null)
			and S.find(_tree, "StateJobWayBack") != null, "The Hub shows a Take the job for each state club, and the way back")
	_check(ClubMoves.offers(GameState).all(func(o): return S.find(_tree, "TakeJob_" + str(o["code"])) != null),
			"The AFL jobs are still there")
	var code := str(state[-1]["code"])
	var b := S.find(_tree, "TakeJob_" + code)
	var up: Node = b.get_parent()
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	(up as ScrollContainer).ensure_control_visible(b)
	await _idle()
	var why: String = await S.tap(_tree, "TakeJob_" + code)
	await _idle()
	_check(why == "" and router.current() == "state_hub" and StateJob.club(GameState) == code,
			"Take the job opens the State Hub at %s (%s, at %s)" % [code, why, router.current()])
	var line := S.find(_tree, "StateNewJob") as Label
	_check(line != null and line.text.contains(GameDB.club_name(code)), "It says who he coaches next (%s)" % (line.text if line != null else "none"))
	var titles: Array = _tree.root.find_children("*", "Label", true, false).map(func(l): return (l as Label).text)
	_check(titles.has("Your %d season at Richmond" % int(GameState.season_year)), "The season gone is said to be Richmond's")
	router.replace("main")
	await _idle()


## Waits until no screen transition is running.
func _idle(limit := 3000) -> void:
	for i in range(limit):
		if not S.busy(_tree):
			break
		await _tree.process_frame
	for i in range(8):
		await _tree.process_frame


func _test_take_state_job() -> void:
	_sacked_again()
	var state := ClubMoves.state_offers(GameState)
	if state.is_empty():
		_check(false, "There is a state job to take")
		return
	_to = str(state[0]["code"])
	var stale := [{"job": "MID", "reason": "left over"}]
	GameState.staff_vacancies = stale.duplicate(true)
	var left_behind := []
	for c in (GameState.club_staff(GameState.my_club) as Dictionary).values():
		if str(c.get("job", "")) != "SC":
			left_behind.append(str(c["cid"]))
	_check(ClubMoves.take_state_job(GameState, _to), "He takes the job at %s" % _to)
	_check(not left_behind.is_empty() and left_behind.all(func(cid): return GameState.relations.has("x:" + cid)),
			"The coaches he leaves behind keep their opinion of him (OldAssistants)")
	_check(StateJob.on(GameState) and StateJob.club(GameState) == _to and str(GameState.my_club) == "" and GameState.my_list.is_empty(),
			"He coaches %s with no AFL club" % _to)
	_check(not GameState.is_sacked() and GameState.resume_screen() == "state_hub", "The career goes on, on the State Hub")
	_check(int(GameState.state_job["reprieves"]) == 0 and ClubMoves.reprieves(GameState) == 0, "His second chance is spent")
	_check(StateJob.confidence(GameState) == ClubLife.START_CONFIDENCE and int(GameState.state_job["since"]) == int(GameState.season_year) + 1,
			"His new board starts afresh, from next season")
	var staff := Coaches.staff(GameState.coaches, CLUB)
	_check(Coaches.JOBS.all(func(j): return staff.has(j)), "Richmond have a senior coach and a full staff without him (%s)" % [staff.keys()])
	_check(int(GameState.offseason_year) == int(GameState.season_year) and GameState.staff_vacancies.is_empty()
			and GameState.trade_offers.is_empty() and GameState.week_events.is_empty(),
			"The off-season ran without him and nothing of Richmond's is left to answer")
	var clubs: Array = ClubArcs._st(GameState)["coach"]["clubs"]
	_check(not clubs.is_empty() and str(clubs[-1]["code"]) == CLUB and str(clubs[-1]["why_left"]) == "sacked"
			and int(clubs[-1]["to"]) == int(GameState.season_year), "Richmond is closed on his record: sacked (%s)" % [clubs])
	_check(int(ClubMoves.record(GameState)["seasons"]) == 1, "His AFL season is still on his record")
	_check(not ClubMoves.take_state_job(GameState, _to), "The job is taken once")


func _test_next_season_and_save() -> void:
	var year := int(GameState.season_year)
	_check(GameState.save_career() and GameState.load_career() and StateJob.club(GameState) == _to, "The career saves and loads at his state club")
	var did := StateJob.step(GameState)
	_check(did != "" and int(GameState.season_year) == year + 1 and StateJob.club(GameState) == _to and str(GameState.my_club) == "",
			"The draft and the rollover run and he starts %d at %s (%s)" % [year + 1, _to, did])
	var b: Dictionary = GameState.state_job["board"]
	_check(int(b.get("year", 0)) == year + 1 and str(b.get("goal", {}).get("text", "")) != "" and int(b.get("last_finish", 0)) > 0,
			"His board sets its goal from the club's own last finish (%s)" % [b])
	_check(ClubMoves._senior_coach(GameState, CLUB) != {}, "Richmond start %d with a senior coach" % (year + 1))
	_check(GameState.save_career() and GameState.load_career() and StateJob.club(GameState) == _to, "And saves and loads in season")


## A strong state season: the letter comes from a club that never sacked him,
## and taking it brings the way back story and his whole AFL record.
func _test_way_back() -> void:
	var year := int(GameState.season_year)
	_finish(CLUB)
	StateJob._season_end(GameState, StateJob.season_of(GameState))
	var h: Dictionary = (GameState.state_job["history"] as Array)[-1]
	h["met"] = true
	h["finals"] = true
	GameState.state_job["board"]["sacked"] = false
	GameState._close_season_awards()
	_check(StateJob.letter_open(GameState), "A strong state season brings an AFL board's letter")
	var code := str(StateJob.letter(GameState).get("code", ""))
	_check(code != "" and code != CLUB, "It is not from the club that sacked him (%s)" % code)
	# Whichever club the seed picks, Richmond is never in the draw: with no
	# other senior job open, it is one of the low clubs the letter is drawn from.
	var coaches_was: Dictionary = GameState.coaches.duplicate(true)
	for cid in GameState.coaches:
		for s in GameState.coaches[cid].get("stints", []):
			if str(s[1]) == "SC" and int(s[3]) == year:
				s[3] = year - 1
	var drawn := {}
	var seed_was := int(GameState.career_seed)
	for i in range(40):
		GameState.career_seed = seed_was + i
		GameState.state_job["letter"] = {}
		StateJob._letter(GameState)
		drawn[str(StateJob.letter(GameState).get("code", ""))] = true
	GameState.career_seed = seed_was
	GameState.coaches = coaches_was
	_check(drawn.size() > 1 and not drawn.has(CLUB), "Over 40 draws it is never them (%s)" % [drawn.keys()])
	GameState.state_job["letter"] = {}
	StateJob._letter(GameState)
	code = str(StateJob.letter(GameState)["code"])
	if ClubMoves.is_joining(GameState, code):
		_check(false, "(setup) the letter is from a club already playing (%s)" % code)
		return
	_check(StateJob.accept_letter(GameState) and str(GameState.my_club) == code and not StateJob.on(GameState), "He takes the %s job" % code)
	_check(GameState.start_next_season() and int(GameState.season_year) == year + 1, "The season rolls on")
	var st := ClubArcs._st(GameState)
	var back: Dictionary = st["active"].get("way_back", {})
	_check(str(back.get("mem", {}).get("old_code", "")) == CLUB,
			"The way back story starts, about the club that sacked him (%s)" % [st["active"].keys()])
	_check(int(st["coach"]["seasons"]) == 1 and int(ClubMoves.record(GameState)["seasons"]) == 1,
			"His first AFL season still counts (%s)" % [st["coach"]["seasons"]])
	_check((GameState.board.get("history", []) as Array).size() == 1, "Richmond's board's verdict on him is kept")
	_check(ClubMoves.reprieves(GameState) == 0, "He comes back on his last chance")


## A year with no state leagues in the game offers the AFL jobs alone.
func _test_no_state_leagues() -> void:
	_check(GameState.load_career() and GameState.is_sacked(), "(setup) the career loads back to the sacking")
	var st := ClubArcs._st(GameState)
	st["offers"] = []
	st["state_offers"] = []
	GameState.state_seasons = {}
	ClubMoves.season_close(GameState)
	_check(ClubMoves.offers(GameState).size() == ClubMoves.OFFERS and ClubMoves.state_offers(GameState).is_empty(),
			"With no state leagues, he is offered AFL jobs alone")
