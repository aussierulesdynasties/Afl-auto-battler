extends RefCounted
## Run by tests/run_heirs_tests.gd (suite "heirs").
## Playing on as your coach's heir (Heirs.gd, director 2026-12-31): the coach's age and his son, the
## card where the son asks for a job, retiring by choice and by age, who can take over, the clubs that
## want him, what carries on and what starts fresh, the first day, the state leagues and an older save.
## No match is played: the seasons are finished by tests/made_season.gd.

const CLUB := "CAR"
const SEED := 4403
const Ran := preload("res://tests/functions_ran.gd")
const Made := preload("res://tests/made_season.gd")

var checks := 0
var failures: Array[String] = []
var _tree: SceneTree


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func run(tree: SceneTree) -> void:
	_tree = tree
	await tree.process_frame
	GameState.delete_saved_career()
	_t("_test_age_and_son")
	_t("_test_son_asks")
	_t("_test_told_no")
	_t("_test_retires_to_son")
	_t("_test_carries_on")
	_t("_test_first_day")
	_t("_test_next_season")
	_t("_test_too_old")
	_t("_test_sacked_to_assistant")
	_t("_test_senior_coach")
	_t("_test_story_words")
	_t("_test_state_league")
	_t("_test_old_saves")
	await _t("_test_screens")
	GameState.reset()
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Heirs", self))
	for f in failures:
		print("  FAIL: " + f)


func _fresh(name := "Sam Doyle") -> void:
	GameState.reset()
	GameState.career_seed = SEED
	GameState.replay_seed = SEED
	GameState.coach_name = name
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	GameState.tutorials = false


func _year() -> int:
	return int(GameState.season_year)


## Makes your coach `years` old, his son with him, and the news said so far unsaid.
func _aged(years: int) -> void:
	var l := Heirs.line(GameState)
	l["born"] = _year() - years
	l["son"]["born"] = int(l["born"]) + Heirs.SON_YEARS
	l["told"] = {}


func _news(part: String) -> int:
	return GameState.news.filter(func(n): return str(n.get("text", "")).contains(part)).size()


## The season finished with your club `place`th, and closed.
func _close(place := 5) -> void:
	var order: Array = GameState.season.clubs.map(func(c): return str(c))
	order.erase(CLUB)
	order.insert(place - 1, CLUB)
	Made.finish(GameState, order)
	GameState._close_season_awards()


func _staff(job: String) -> Dictionary:
	return GameState.club_staff(CLUB).get(job, {})


func _test_age_and_son() -> void:
	_fresh()
	_check(Heirs.age(GameState) == Heirs.START_AGE and Heirs.last_season(GameState) == _year() + 24, "He starts at 45 and has 25 seasons")
	var s := Heirs.son(GameState)
	_check(str(s["name"]).ends_with(" Doyle") and Heirs.son_age(GameState) == 20, "His son has his surname and is 20 (%s)" % [s])
	_check(_news("Your son, %s, is 20" % Heirs.first_of(str(s["name"]))) == 1, "The news says there is a son")
	_check(Heirs.choices(GameState).all(func(c): return str(c["rel"]) == "assistant"), "At 20 he can't take over")
	_check(Heirs.future_line(GameState).contains("too young"), "And the Coaching page says so: " + Heirs.future_line(GameState))
	var was := str(s["name"])
	_fresh()
	_check(str(Heirs.son(GameState)["name"]) == was, "The same career has the same son")
	_fresh("Baggins")
	_check(str(Heirs.son(GameState)["name"]).ends_with(" Baggins"), "A one-word name is his surname")
	# A career that asks for his name only at the interview.
	_fresh("")
	GameState.news.clear()
	GameState.coach_arcs.erase("line")
	GameState.interview_due = true
	Heirs.season_start(GameState)
	_check(_news("Your son") == 0, "Nothing is said before he has a name")
	GameState.coach_name = "Sam Doyle"
	var picks := []
	picks.resize(Archetypes.QUESTIONS.size())
	picks.fill(0)
	GameState.finish_interview(picks)
	_check(_news("Your son, %s, is 20" % Heirs.first_of(str(Heirs.son(GameState)["name"]))) == 1, "Said once he has one")


func _test_son_asks() -> void:
	_fresh()
	_check(Heirs.son_card(GameState).is_empty(), "He doesn't ask at 20")
	_aged(51)
	var spot := Heirs.job_for_son(GameState)
	var held := _staff(str(spot["job"]))
	var out := GameDB.player_display_name(held)
	var before := OldAssistants.opinion(GameState, held)
	GameState.week_events = []
	Heirs.week(GameState)
	_check(GameState.week_events.size() == 1 and str(GameState.week_events[0]["tid"]) == Heirs.TID_JOB, "At 26 he asks (%s)" % [GameState.week_events.map(func(c): return c["title"])])
	var card: Dictionary = GameState.week_events[0]
	_check((card["options"][0]["effects"] as Array).any(func(e): return str(e["text"]) == "You sack %s to make room." % out), "The card names the man who makes way (%s)" % [card["options"][0]["effects"]])
	var said: String = GameState.resolve_card(0, 0)
	var c := Heirs.son_coach(GameState)
	_check(str(c.get("club", "")) == CLUB and str(c.get("job", "")) == str(spot["job"]), "He has the job (%s)" % [c])
	_check(said.contains(out) and str(held["status"]) == "free", "The other man is out: " + said)
	_check(OldAssistants.opinion(GameState, held) < before, "And holds it against you")
	_check(Heirs.son_opinion(GameState) == 50 + Heirs.HIRED, "The son thinks more of you (%d)" % Heirs.son_opinion(GameState))
	_check(GameState.club_staff(CLUB).size() == Coaches.ALL_JOBS.size() - 1, "The staff is whole (%d)" % GameState.club_staff(CLUB).size())
	Heirs.line(GameState)["told"].erase("asked")
	_check(Heirs.son_card(GameState).is_empty(), "He asks once")


func _test_told_no() -> void:
	_fresh()
	_aged(51)
	GameState.week_events = [Heirs.son_card(GameState)]
	var said: String = GameState.resolve_card(0, 1)
	var c := Heirs.son_coach(GameState)
	_check(said.contains("another club") and str(c["status"]) == "free" and Heirs.son_opinion(GameState) == 50 + Heirs.TURNED_DOWN, "Told no, he looks elsewhere and it hurts")
	c["unemployed_since"] = _year() - 9
	Heirs.season_start(GameState)
	_check(int(c["unemployed_since"]) == _year(), "He never drops out of the game")
	_fresh()
	_aged(51)
	GameState.week_events = [Heirs.son_card(GameState)]
	GameState._settle_week_event()
	_check(not Heirs.son_coach(GameState).is_empty(), "Left unanswered, he looks elsewhere too")


## Sam Doyle, 55, whose son works for him, retires; the save is kept for the tests after it.
func _test_retires_to_son() -> void:
	_fresh()
	_aged(55)
	GameState.week_events = [Heirs.son_card(GameState)]
	GameState.resolve_card(0, 0)
	_check(Heirs.retire_year(GameState) == _year(), "During a season he retires after it")
	Heirs.set_plan(GameState, true)
	Heirs.set_plan(GameState, false)
	_check(Heirs.plan(GameState) == 0, "He can change his mind")
	Heirs.set_plan(GameState, true)
	# Two players with something to say, one for him and one against.
	var list: Array = GameState.my_list
	Opinion.change(GameState.relations, Opinion.player_key(str(list[0]["id"])), -20, "You promised him a game and left him out", _year(), "Round 5")
	Opinion.change(GameState.relations, Opinion.player_key(str(list[0]["id"])), -20, "You took the armband off him", _year(), "Round 6")
	Opinion.change(GameState.relations, Opinion.player_key(str(list[1]["id"])), 20, "You backed him", _year(), "Round 5")
	Opinion.change(GameState.relations, Opinion.player_key(str(list[1]["id"])), 20, "You backed him", _year(), "Round 6")
	_close()
	_check(ClubMoves.career_over(GameState) and ClubMoves.retired(GameState), "At the close he has retired")
	_check(int(GameState.offseason_year) != _year(), "The off-season waits for his heir")
	_check(str(ClubMoves.record(GameState)["clubs"][-1]["why"]) == "retired" and int(ClubMoves.record(GameState)["clubs"][-1]["to"]) == _year(), "His record says he retired")
	var all := Heirs.choices(GameState)
	_check(str(all[0]["id"]) == "son" and all.size() == 1 + Heirs.MOST_OLD, "His son and three assistants can carry on (%s)" % [all.map(func(c): return c["name"])])
	for c in all:
		_check(str(c["why"]).contains("Sam Doyle") and int(c["age"]) <= Heirs.OLDEST, "%s: %s %s" % [c["name"], c["job"], c["why"]])
	_check(not Heirs.pick(GameState, "son") and not Heirs.picked(GameState).is_empty(), "The son needs a club")
	var jobs := Heirs.offers(GameState)
	_check(jobs.size() == ClubMoves.OFFERS and str(jobs[0]["code"]) == CLUB, "His dad's club comes first (%s)" % [jobs.map(func(o): return o["code"])])
	_check(str(jobs[0]["why_open"]).contains("Sam Doyle has retired"), str(jobs[0]["why_open"]))
	_check(GameState.save_career() and GameState.load_career() and Heirs.offers(GameState).size() == jobs.size(), "A reload has the same choice")


func _test_carries_on() -> void:
	var flags: int = GameState.honour_roll.size()
	var a := str(GameState.my_list[0]["id"])
	var b := str(GameState.my_list[1]["id"])
	var son := Heirs.son(GameState).duplicate()
	var job := str(Heirs.son_coach(GameState)["job"])
	# What Sam did: a player he traded, a manager he upset and a prospect whose dad he delisted.
	var cid := str(son["cid"])
	Departures.add(GameState.career_facts, "TRADED_BY_SAM", _year() - 1, "", CLUB, "traded", "GEE",
			{"coach": Departures.YOU, "view": {"o": 30, "you": true}})
	Departures.add(GameState.career_facts, "CUT_BY_THE_SON", _year() - 1, "", "GEE", "delisted", "", {"coach": cid, "view": {"o": 30}})
	GameState.relations[PlayerManagers.key("tully", Departures.YOU)] = {"t": -40, "log": []}
	var kid: Dictionary = GameState.draftee_pool[0]
	kid["son"] = {"dad": "TRADED_BY_SAM", "start": 30}
	GameState.relations[Opinion.player_key(str(kid["id"]))] = {"t": -40, "log": []}
	# A player with years under Sam, one who changed under him, and one the son coached himself.
	var c_id := str(GameState.my_list[2]["id"])
	var c_key := Opinion.player_key(c_id)
	GameState.relations[c_key] = {"t": 0, "log": [], "mods": []}
	Opinion.add_raw(GameState.relations, c_key, GoodYears.SEASONS, 20.0, 0.0, "", "You picked him regularly", _year(), "Off-season", CLUB, GoodYears.YOU)
	var changed: Array = [_year(), "Round 5", TemperTurns.KIND, CLUB, "clubman", "mercenary", {"why": "word", "coach": TemperTurns.YOU}]
	GameState.career_facts["CHANGED"] = [changed]
	GameState.my_list[2][TemperTurns.CARD] = {"x": 1}
	GameState.my_list[2][PassedOn.KEY] = {"x": 1}
	GameState.club_eras = {"years": {str(_year()): {CLUB: {"year": _year(), "cid": "you", "coach": "Sam Doyle"}, "ESS": {"year": _year(), "cid": cid, "coach": "Jack Doyle"}}},
			"eras": {CLUB: [{"lines": ["You coached Carlton to the 2030 flag.", "Tim Clarke coached Carlton until 2027, and you took over in 2028."]}],
			"ESS": [{"lines": ["Jack Doyle coached Essendon to the 2031 flag.", "Essendon sacked Jack Doyle after the 2033 season."]}]}}
	GameState.club_ties = {"of": {"GEE": {ClubTies.YOU: [{"k": "left", "y": _year(), "v": -60.0}]}, "ESS": {cid: [{"k": "gift", "y": _year(), "v": 45.0}]}}, "office": {}}
	var foe := str(Nemesis.rec(GameState).get("cid", ""))
	if foe == "":
		for c in GameState.coaches.values():
			if str(c.get("status", "")) == "club" and str(c.get("club", "")) != CLUB:
				foe = str(c["cid"])
				GameState.coach_arcs["nemesis"] = {"cid": foe, "name": "Foe", "over": CLUB, "year": _year(), "sc": "", "ever": false, "state": "on", "log": []}
				break
	GameState.coaches[foe]["shuns"] = CLUB
	_check(Heirs.take(GameState, "son", CLUB), "The son takes his dad's club")
	_check(Opinion.value(GameState.relations, c_key) == 20 and not (GameState.relations[c_key] as Dictionary).get("mods", []).any(func(m): return str(m["k"]) == GoodYears.SEASONS),
			"Half of what his good years with Sam were worth (%s)" % [GameState.relations[c_key]])
	_check(str(changed[CareerFacts.MORE]["coach"]) == "was_you_0" and not GameState.my_list.any(func(p): return p.has(TemperTurns.CARD)), "The man Sam changed is Sam's doing")
	var eras: Dictionary = GameState.club_eras["eras"]
	_check(eras[CLUB][0]["lines"] == ["Sam Doyle coached Carlton to the 2030 flag.", "Tim Clarke coached Carlton until 2027, and Sam Doyle took over in 2028."], "Sam's era stays Sam's (%s)" % [eras[CLUB]])
	_check(eras["ESS"][0]["lines"] == ["You coached Essendon to the 2031 flag.", "Essendon sacked you after the 2033 season."], "His own era is his (%s)" % [eras["ESS"]])
	_check(str(GameState.club_eras["years"][str(_year())][CLUB]["cid"]) == "was_you_0", "(%s)" % [GameState.club_eras["years"]])
	GameState.club_eras = {}
	_check(ClubTies.score(GameState, "GEE", ClubTies.YOU) == 0.0 and ClubTies.score(GameState, "ESS", ClubTies.YOU) > 0.0, "A club angry with Sam isn't angry with him, and what he did himself counts")
	_check(not GameState.my_list.any(func(p): return p.has(PassedOn.KEY)) and not PassedOn.yours(GameState, _year() - 1), "He passed on nobody in Sam's drafts")
	var n := Nemesis.rec(GameState)
	_check(str(n.get("cid", "")) == foe and str(n["heir"]["of"]) == "Sam Doyle" and Nemesis.whom(n) == "your dad", "Sam's nemesis comes after his son (%s)" % [n])
	_check(Nemesis.stand(n) == "first" and str(GameState.coaches[foe].get("shuns", "")) == CLUB, "Their count starts again, and he won't work for him")
	_check(OldAssistants.opinion(GameState, GameState.coaches[foe]) <= Nemesis.START_OPINION, "He can't stand him either")
	for case in [["settled", "x"], ["gone", "x"], ["on", foe]]:
		var old := n.duplicate(true)
		old["state"] = case[0]
		_check(Nemesis.carry_on(GameState, old, 0, {"rel": "son", "of": "Sam Doyle", "year": _year()}, str(case[1])).is_empty(), "It ends there: %s" % [case])
	_check(Nemesis.whom(Nemesis.carry_on(GameState, n, -100, {"rel": "assistant", "of": "Mitch", "year": _year()}, "x")) == "Sam Doyle", "A second heir hears the first man's name")
	_check(str(Departures.all(GameState.career_facts, "TRADED_BY_SAM")[0]["coach"]) == "was_you_0", "Sam's trade is still Sam's")
	_check(Sons.dad_left(GameState, "TRADED_BY_SAM", Departures.YOU).is_empty(), "You never had the man Sam traded")
	_check(Comebacks.owed(GameState.career_facts, "TRADED_BY_SAM", Departures.YOU).is_empty(), "He isn't hurt with you if he comes back")
	_check(str(Departures.all(GameState.career_facts, "CUT_BY_THE_SON")[0]["coach"]) == Departures.YOU, "What the son did as a coach is yours")
	_check(not GameState.relations.has(PlayerManagers.key("tully", Departures.YOU)), "The managers start fresh with him")
	_check(not kid.has("son") and not GameState.relations.has(Opinion.player_key(str(kid["id"]))), "The prospect has nothing against him")
	_check(GameState.coach_name == str(son["name"]) and str(GameState.my_club) == CLUB and not GameState.is_sacked(), "You are the son now")
	_check(not GameState.coaches.has(str(son["cid"])), "And no longer one of the coaches")
	_check(GameState.staff_vacancies.any(func(v): return str(v["job"]) == job), "His old job is open (%s)" % [GameState.staff_vacancies])
	_check(GameState.honour_roll.size() == flags, "Every record carries on")
	_check(Opinion.value(GameState.relations, Opinion.player_key(a)) == -20 and Opinion.value(GameState.relations, Opinion.player_key(b)) == 20, "Half of what they thought of his dad")
	var why := str(Opinion.reasons(GameState.relations, Opinion.player_key(a))[0]["why"])
	_check(why == "He didn't get on with your dad", why)
	_check(ClubMoves.reprieves(GameState) == 1 and GameState.board_confidence() == ClubLife.START_CONFIDENCE and GameState.interview_due, "A fresh board, a second chance and the press to meet")
	_check(int(ClubMoves.record(GameState)["seasons"]) == 0, "His own record is empty")
	var past := Heirs.past(GameState)
	_check(past.size() == 1 and str(past[0]["name"]) == "Sam Doyle" and not (past[0]["record"] as Array).is_empty(), "Sam's is kept (%s)" % [past])
	_check(Heirs.since(GameState) == _year() + 1, "What came before is Sam's")
	_check(int(GameState.offseason_year) == _year(), "The off-season is open")
	_check(Heirs.age(GameState) == 30, "He is 30 (%d)" % Heirs.age(GameState))
	_check(_news("He is the son of Sam Doyle") == 1, "The news says who he is")
	_check(GameState.save_career() and GameState.load_career() and Heirs.past(GameState).size() == 1, "It is all in the save")


func _test_first_day() -> void:
	var l := Heirs.line(GameState)
	var son_name: String = GameState.coach_name
	_check(Heirs.first_day_card(GameState).is_empty(), "Not in the off-season")
	l["heir"]["year"] = _year() - 1
	var p: Dictionary = GameState.my_list[0]
	var card := Heirs.first_day_card(GameState)
	_check(not card.is_empty() and str(card["player_id"]) == str(p["id"]), "The player his dad let down stops him (%s)" % [card])
	_check(str(card["text"]).contains("Your dad made me a promise in %d" % _year()) or str(card["text"]).contains("captaincy off me in %d" % _year()), str(card["text"]))
	_check(_news("was the best coach I ever had") == 1, "And the one he looked after says so")
	var key := Opinion.player_key(str(p["id"]))
	var was := Opinion.opinion(Opinion.value(GameState.relations, key))
	GameState.week_events = [card]
	GameState.resolve_card(0, 0)
	_check(Opinion.opinion(Opinion.value(GameState.relations, key)) == was + Heirs.SORRY, "Sorry helps")
	_check(son_name != "" and Heirs.first_day_card(GameState).is_empty(), "Once")
	l["told"].erase("first_day")
	was = Opinion.opinion(Opinion.value(GameState.relations, key))
	GameState.week_events = [Heirs.first_day_card(GameState)]
	GameState.resolve_card(0, 1)
	var now := Opinion.opinion(Opinion.value(GameState.relations, key))
	_check(now == was + Heirs.JUDGE_YES or now == was + Heirs.JUDGE_NO, "The gamble goes one way or the other (%d to %d)" % [was, now])
	for why in ["You promised him a game and left him out", "You broke your word on his run of games", "You took the armband off him",
			"You passed him over for the captaincy", "You left him out of the final", "You ruled him out of a final against his word"]:
		_check(Heirs.grievance(why, 2034).contains("2034"), why)


func _test_next_season() -> void:
	GameState.load_career()
	GameState.interview_due = false
	if GameState.begin_intake_draft():
		GameState.draft.start_for_user("")
		GameState.finish_intake_draft()
	else:
		GameState.start_next_season()
	_check(str(GameState.my_club) == CLUB and GameState.season.round_index == 0, "The next season starts under him")
	_check(_news("hated your dad, and now he is after you") == 1, "The news says his dad's nemesis is after him")
	_check(GameState.save_career() and GameState.load_career() and Nemesis.whom(Nemesis.rec(GameState)) == "your dad", "It is in the save")
	_check(int(ClubArcs._st(GameState)["coach"]["start"]) == _year() and int(ClubArcs._st(GameState)["coach"]["seasons"]) == 0, "His first")
	_check(_news("Your son, ") <= 1, "A baby makes no news")
	_close()
	_check(not GameState.is_sacked() and int(ClubMoves.record(GameState)["seasons"]) == 1, "And goes on his own record (%s)" % [ClubMoves.record(GameState)])


func _test_too_old() -> void:
	_fresh()
	_aged(66)
	Heirs.season_start(GameState)
	_check(_news("Your last season will be %d" % (_year() + 3)) == 1, "He is told three seasons out")
	_aged(69)
	Heirs.season_start(GameState)
	_check(_news("This is your last season as a coach") == 1, "And in his last")
	_check(Heirs.future_line(GameState).contains("is your last"), Heirs.future_line(GameState))
	_close(1)
	_check(ClubMoves.retired(GameState) and Heirs.choosing(GameState), "A premier at 69 still has to finish")


## Sacked for good: his old assistants can carry on, at another club.
func _test_sacked_to_assistant() -> void:
	_fresh()
	var sa := _staff("SA")
	sa["rep"] = 95
	sa["real_name"] = "Real Person"
	ClubArcs._st(GameState)["coach"]["reprieves"] = 0
	ClubArcs._st(GameState)["coach"]["climbed"] = 2024
	GameState.board["confidence"] = 0
	GameState.board["warned"] = true
	_close(18)
	_check(GameState.is_sacked() and ClubMoves.career_over(GameState) and Heirs.choosing(GameState), "Sacked with no chance left, someone can carry on")
	var cid := str(sa["cid"])
	_check(Heirs.choices(GameState).any(func(c): return str(c["id"]) == cid), "His senior assistant is one of them")
	Heirs.pick(GameState, cid)
	var jobs := Heirs.offers(GameState)
	_check(jobs.size() >= 2 and jobs.all(func(o): return str(o["code"]) != CLUB), "The club that sacked him isn't asking")
	var to := str(jobs[0]["code"])
	_check(Heirs.take(GameState, cid, to) and str(GameState.my_club) == to, "He takes %s" % to)
	_check(not ClubMoves._senior_coach(GameState, CLUB).is_empty() and CoachMarket._open_jobs(GameState.coaches, CLUB).is_empty(), "The old club has a full staff (%s)" % [CoachMarket._open_jobs(GameState.coaches, CLUB)])
	_check(ClubMoves._senior_coach(GameState, to).is_empty(), "And the new one has only him")
	_check(Heirs.son(GameState).is_empty(), "A real person is given no son")
	_check(GameState.my_list.size() > 20 and GameState.my_list == GameState.season.lists[to], "Its list is his")


## One who already coaches a rival takes it straight away, with the standing he has there.
func _test_senior_coach() -> void:
	_fresh()
	var sa := _staff("SA")
	var cid := str(sa["cid"])
	Heirs.set_plan(GameState, true)
	_close()
	var there := ClubMoves._senior_coach(GameState, "GEE")
	CoachMarket._leave_job(there, _year())
	OldAssistants.gone(GameState, cid, "let_go")
	sa["stints"][-1][3] = _year()
	CoachMarket._appoint(sa, "GEE", "SC", _year(), SEED)
	var row: Array = Heirs.choices(GameState).filter(func(c): return str(c["id"]) == cid)
	_check(row.size() == 1 and str(row[0]["club"]) == "GEE", "The rival coach is a choice (%s)" % [row])
	_check(str(row[0]["why"]).contains("sacked") , str(row[0]["why"]))
	_check(Heirs.pick(GameState, cid) and str(GameState.my_club) == "GEE", "Picking him takes his club")
	_check(not ClubMoves._senior_coach(GameState, CLUB).is_empty(), "Carlton find a new coach")


func _test_story_words() -> void:
	_check(Heirs.about("You finished 12th, and they sacked you.", "Sam Doyle") == "Sam finished 12th, and they sacked him.", "The sack")
	_check(Heirs.about("You beat Tim Clarke in five of your eight games against each other.", "Sam Doyle") == "Sam beat Tim Clarke in five of their eight games against each other.", "The count")
	_check(Heirs.about("Tim Clarke wanted the job too, and he became your rival when Carlton chose you.", "Sam Doyle") == "Tim Clarke wanted the job too, and he became Sam's rival when Carlton chose Sam.", "The nemesis")
	_check(Heirs.about("Carlton gave you your first job in 2027.", "Sam Doyle") == "Carlton gave him his first job in 2027.", "The first job")
	_check(Heirs.about("After 2051 you gave it away, on your own terms.", "Sam Doyle") == "After 2051 Sam gave it away, on his own terms.", "The end")
	for angle in CoachTale.bank()["angles"]:
		for v in CoachTale.bank()["angles"][angle].values():
			if v is Array:
				for text in v:
					var out := Heirs.about(str(text), "Sam Doyle")
					_check(not RegEx.create_from_string("(?i)\\byou").search(out), "%s: %s" % [angle, out])
					if RegEx.create_from_string("(\\w+) Sam[.,]").search(out) != null and not out.contains("chose Sam."):
						_check(false, "%s has him as the object: %s" % [angle, out])


func _test_state_league() -> void:
	GameState.reset()
	GameState.career_seed = SEED
	GameState.replay_seed = SEED
	GameState.coach_name = "Sam Doyle"
	GameState.start_season("", [])
	var code := str(StateJob.standalone("VFL")[0])
	if not StateJob.begin(GameState, code):
		_check(false, "(setup) a state job at %s" % code)
		return
	_aged(55)
	Heirs.season_start(GameState)
	_check(not Heirs.son_coach(GameState).is_empty(), "A state coach's son finds his own way")
	Heirs.set_plan(GameState, true)
	var order: Array = GameState.season.clubs.map(func(c): return str(c))
	Made.finish(GameState, order)
	GameState._close_season_awards()
	_check(StateJob.over(GameState) and Heirs.choosing(GameState), "He retires, and his son can carry on")
	Heirs.pick(GameState, "son")
	var jobs := Heirs.offers(GameState)
	_check(not jobs.is_empty() and jobs.all(func(o): return str(o.get("league", "")) == "VFL"), "At a club in that league (%s)" % [jobs])
	if jobs.is_empty():
		return
	_check(Heirs.take(GameState, "son", str(jobs[0]["code"])) and StateJob.on(GameState) and StateJob.club(GameState) == str(jobs[0]["code"]), "He takes it")
	_check((Heirs.past(GameState)[0]["record"] as Array).size() == 1, "His dad's season is kept")
	_check(GameState.save_career() and GameState.load_career() and StateJob.on(GameState), "And saves")


## Saves from before there were heirs: one under way, and one whose career had already ended.
func _test_old_saves() -> void:
	_fresh("")
	GameState.coach_arcs.erase("line")
	GameState.coach_arcs.erase("past")
	GameState.season_year += 40
	GameState.coach_arcs["coach"]["start"] = 2027
	_check(Heirs.age(GameState) == Heirs.OLD_SAVE_AGE, "After 40 seasons he is 60, not 85 (%d)" % Heirs.age(GameState))
	_check(str(Heirs.son(GameState)["name"]).contains(" "), "A coach who never gave a name has a son with one")
	_fresh("")
	ClubArcs._st(GameState)["coach"]["reprieves"] = 0
	ClubArcs._st(GameState)["coach"]["climbed"] = 2024
	GameState.board["confidence"] = 0
	GameState.board["warned"] = true
	_close(18)
	# As the last build left it: the off-season already open at the old club.
	GameState.coach_arcs.erase("line")
	GameState.coach_arcs.erase("past")
	var sacked: Dictionary = GameState.board
	GameState.board = GameState.board.duplicate()
	GameState.board["sacked"] = false
	GameState.open_offseason()
	GameState.board = sacked
	_check(int(GameState.offseason_year) == _year() and GameState.save_career() and GameState.load_career(), "(setup) a finished career, saved with its off-season open")
	_check(Heirs.choosing(GameState), "It can be carried on now")
	var who: Dictionary = Heirs.choices(GameState)[0]
	Heirs.pick(GameState, str(who["id"]))
	if str(GameState.my_club) == CLUB:
		_check(Heirs.take(GameState, str(who["id"]), str(Heirs.offers(GameState)[0]["code"])), "At another club")
	_check(str(GameState.my_club) != CLUB and not GameState.is_sacked(), "He is on his way at %s" % GameState.my_club)
	GameState.interview_due = false
	if GameState.begin_intake_draft():
		GameState.draft.start_for_user("")
		GameState.finish_intake_draft()
	else:
		GameState.start_next_season()
	_check(GameState.season.round_index == 0 and int(GameState.season_year) == int(ClubArcs._st(GameState)["coach"]["start"]), "And the next season starts")


func _find(node: Node, name: String) -> Node:
	return node.find_child(name, true, false)


func _test_screens() -> void:
	_fresh()
	_aged(55)
	GameState.week_events = [Heirs.son_card(GameState)]
	GameState.resolve_card(0, 0)
	var page: Control = load("res://scenes/CoachingScene.tscn").instantiate()
	_tree.root.add_child(page)
	await _tree.process_frame
	var b: Button = _find(page, "RetireToggle")
	_check(b != null and b.text == "Retire after the %d season" % _year(), "The Coaching page lets him retire")
	if b != null:
		b.pressed.emit()
		await _tree.process_frame
	_check(Heirs.plan(GameState) == _year() and _find(page, "RetiringPlan") != null, "And says so")
	page.queue_free()
	_close()
	var hub: Control = load("res://scenes/HubScene.tscn").instantiate()
	_tree.root.add_child(hub)
	await _tree.process_frame
	await _tree.process_frame
	var on: Button = _find(hub, "CarryOn")
	_check(on != null, "The career's end has a way on")
	if on != null:
		on.pressed.emit()
		await _tree.process_frame
		await _tree.process_frame
		_check(_find(hub, "Heir_son") != null, "His son is on the page")
		var pick: Button = _find(hub, "HeirPick_son")
		pick.pressed.emit()
		await _tree.process_frame
		await _tree.process_frame
		_check(_find(hub, "TakeJob_%s" % CLUB) != null, "And his dad's club")
		(_find(hub, "HeirUnpick") as Button).pressed.emit()
		await _tree.process_frame
		await _tree.process_frame
		_check(_find(hub, "Heir_son") != null, "He can choose again")
	hub.queue_free()
	await _tree.process_frame
	Heirs.take(GameState, "son", CLUB)
	var box := VBoxContainer.new()
	_tree.root.add_child(box)
	CoachStory.before(box, box)
	_check(_find(box, "CoachBefore_0") != null and (_find(box, "CoachBefore_0") as Button).text == "Sam Doyle, %d" % _year(), "Sam's story can be read")
	(_find(box, "CoachBefore_0") as Button).pressed.emit()
	_check(_find(_tree.root, "PastCoachSheet") != null, "In a sheet")
	box.queue_free()
