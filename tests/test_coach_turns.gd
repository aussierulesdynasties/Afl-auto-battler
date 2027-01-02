extends RefCounted
## A rival coach changes with what happens to him (scripts/sim/CoachTurns.gd): players leave over it, he
## gets sacked, or he keeps losing. Groups and seasons are set up by hand and go through the game's own
## functions. No match is played. Run through tests/run_coach_turns_tests.gd.

const Ran := preload("res://tests/functions_ran.gd")
const SEED := 4040
const CLUB := "GEE"
const THEM := "SYD"
const NEXT := "ADE"

var failures: Array[String] = []
var checks := 0
var year := 0


func run() -> void:
	GameState.replay_seed = SEED
	GameState.autosave_enabled = false
	GameState.save_path = "user://test_coach_turns.save"
	_t("_test_players_leave")
	_t("_test_winning_changes_nothing")
	_t("_test_nobody_left")
	_t("_test_sacked")
	_t("_test_losing")
	_t("_test_a_new_club_is_a_new_start")
	_t("_test_yours_is_left_alone")
	_t("_test_saved_and_old_saves")
	_t("_test_archive_keeps_it")
	GameState.reset()
	GameState.replay_seed = 0
	print(Ran.line("Coach turns", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	GameState.reset()
	GameState.career_seed = SEED
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	year = GameState.season_year
	return await Ran.one(self, test, args)


func _boss(club: String) -> Dictionary:
	return ClubMoves._senior_coach(GameState, club)


## How hard he is: `hard` says no by his standing, else yes.
func _stand(club: String, hard: bool) -> void:
	var s := Promises.standing(GameState, true, club)
	s["respect"] = 30 if hard else 70
	s["authority"] = 70 if hard else 30


## A group at `club` asks, led by the man at `i`, and is answered by the game's own rule.
func _ask(club: String, i := 0, state := "demand", k := "fringe") -> String:
	var list: Array = GameState.season.lists[club]
	var ids := [str(list[i]["id"]), str(list[i + 10]["id"]), str(list[i + 11]["id"])]
	var f := {"k": k, "leader": ids[0], "ids": ids, "members": ids, "state": state, "pressure": 100, "since": year, "weeks": 3, "refused": state == "ultimatum"}
	var how := CoachTurns.answer(GameState, club, f)
	GameState.faction_answer(club, f, how)
	return how


## The season ends with `finals` in the finals, and the next one starts without `gone` at `club`.
func _next(club: String, finals: bool, gone := [], premier := "COL") -> void:
	GameState.honour_roll.append({"year": GameState.season_year, "premier": premier, "runner_up": "BRI", "ladder_order": [], "finalists": [premier, "BRI"] + ([club] if finals else [])})
	CoachTurns.season_end(GameState)
	Promises.season_end(GameState)
	for id in gone:
		var list: Array = GameState.season.lists[club]
		for p in list:
			if str(p["id"]) == id:
				list.erase(p)
				GameState.season.lists["COL"].append(p)
				break
	GameState.season_year += 1
	CoachTurns.season_start(GameState)


func _id(club: String, i: int) -> String:
	return str(GameState.season.lists[club][i]["id"])


func _news(since: int) -> Array:
	return GameState.news.slice(0, GameState.news.size() - since).map(func(n): return str(n["text"]))


## Two seasons of saying no, the man he told to go has gone: the next group is given what it wants, the
## league hears why, and he goes on saying yes.
func _test_players_leave() -> void:
	var c := _boss(THEM)
	var name := GameDB.player_display_name(c)
	var leader := _id(THEM, 0)
	var who := GameDB.player_display_name_by_id(leader)
	for i in 2:
		_stand(THEM, true)
		_check(_ask(THEM, i * 3) == "refuse", "(setup) he says no")
		_check(_ask(THEM, i * 3, "ultimatum") == "split", "(setup) and breaks the group up")
		if i == 0:
			_next(THEM, false, [leader])
	_next(THEM, false)
	_stand(THEM, true)
	var had := GameState.news.size()
	_check(_ask(THEM, 5) == "meet", "The next group to ask gets a yes")
	var said := _news(had)
	var want := "%s said no to Sydney's unhappy players in %d and %d, and one of them, %s, left the club. This season %s said yes to a group of fringe players who wanted a fair go at selection." % [
			name, year, year + 1, who, CoachTurns.surname(name)]
	_check(said.has(want), "The news says what changed him: %s, not %s" % [want, said])
	_check(said.filter(func(t): return str(t).contains(CoachTurns.surname(name)) or str(t).contains("coach has met")).size() == 1, "and says it once: %s" % [said])
	_stand(THEM, true)
	had = GameState.news.size()
	_check(_ask(THEM, 6) == "meet", "He goes on saying yes")
	_check(_news(had).is_empty(), "without another story about it: %s" % [_news(had)])
	_next(THEM, true)
	_stand(THEM, true)
	_check(_ask(THEM, 7) == "meet", "and still does the season after")
	var tale := RivalTale._turns({"club": THEM, "from": 2020, "to": 0, "name": CoachTurns.surname(name)}, RivalTale.context(c))
	_check(tale.size() == 1 and str(tale[0]["phrase"]) == "turn_heed", "His story has it: %s" % [tale])
	var lines := RivalTale._say(tale, CoachTurns.surname(name), Coaches.pronouns(c))
	_check(lines == ["%s said no to unhappy players in %d and %d, and one of them, %s, left the club. In %d %s started saying yes." % [
			CoachTurns.surname(name), year, year + 1, who, year + 2, CoachTurns.surname(name)]], "in these words: %s" % [lines])


## A coach who says no and keeps winning stays the same.
func _test_winning_changes_nothing() -> void:
	var leader := _id(THEM, 0)
	for i in 2:
		_stand(THEM, true)
		_ask(THEM, i * 3, "ultimatum")
		_next(THEM, true, [leader] if i == 0 else [])
	_stand(THEM, true)
	_check(_ask(THEM, 5) == "refuse", "He made the finals both years, so he still says no")
	# One bad season and a flag is winning too.
	var out := _id("CAR", 0)
	for i in 2:
		_stand("CAR", true)
		_ask("CAR", i * 3, "ultimatum")
		_next("CAR", i == 1, [out] if i == 0 else [], "CAR" if i == 1 else "COL")
	_check(str(_boss("CAR")[CoachTurns.KEY]["due"].get("k", "")) == "", "A coach who has just won the flag stays as he is")


## Nobody left: nothing has happened to him.
func _test_nobody_left() -> void:
	for i in 2:
		_stand(THEM, true)
		_ask(THEM, i * 3, "ultimatum")
		_next(THEM, false)
	_stand(THEM, true)
	_check(_ask(THEM, 5) == "refuse", "The men he told to go stayed, so he still says no")


## Sacked with his players against him: he starts softer at the next club, and the league hears why.
func _test_sacked() -> void:
	var c := _boss(THEM)
	var name := GameDB.player_display_name(c)
	var type := Promises.base_for(Promises._arch_p(THEM))
	_stand(THEM, true)
	_ask(THEM, 0, "ultimatum")
	c["sacked_by"] = {THEM: year}
	CoachMarket._leave_job(c, year)
	_next(THEM, false)
	# A season out of the game, then Adelaide.
	_next(THEM, false)
	CoachMarket._leave_job(_boss(NEXT), GameState.season_year)
	c["status"] = "club"
	c["club"] = NEXT
	c["job"] = "SC"
	_check(is_same(_boss(NEXT), c), "(setup) he has Adelaide's job")
	GameState.club_standing[NEXT] = {"cid": "someone else"}
	_next(THEM, false)
	var s := Promises.standing(GameState, true, NEXT)
	_check(int(s["base"][0]) >= int(s["base"][1]), "He starts with more Respect than Authority: %s, by type %s" % [s["base"], type])
	var had := GameState.news.size()
	_check(_ask(NEXT, 0, "demand", "senior") == "meet", "and says yes")
	var want := "Sydney sacked %s in %d after Sydney's players turned on %s. This season, at Adelaide, %s said yes to a group of senior players who wanted a say in how the side is picked." % [
			name, year, Coaches.pronouns(c)["him"], CoachTurns.surname(name)]
	_check(_news(had).has(want), "The news says why: %s, not %s" % [want, _news(had)])
	var back := CoachTurns.line(c, {"k": "sacked", "from": THEM, "club": THEM, "when": year, "who": "fringe"})
	_check(back.contains("This season, back at Sydney, "), "The club that sacked him can have him back: %s" % back)
	# Nothing is said years later when his first answer there was still no.
	c[CoachTurns.KEY]["due"] = {"k": "sacked", "from": THEM, "when": year}
	_stand(NEXT, true)
	_ask(NEXT, 4)
	_check((c[CoachTurns.KEY]["due"] as Dictionary).is_empty(), "A first answer that shows no change ends the story")
	# It is where he starts, not a rule: a standing that turns on him still says no.
	_stand(NEXT, true)
	_check(_ask(NEXT, 3) == "refuse", "He can still say no later")
	# Sacked for losing alone leaves him as he was.
	var d := _boss("CAR")
	_stand("CAR", false)
	_ask("CAR", 0)
	d["sacked_by"] = {"CAR": GameState.season_year}
	CoachMarket._leave_job(d, GameState.season_year)
	CoachTurns.season_end(GameState)
	_check(str(d[CoachTurns.KEY]["side"]) == "", "A coach whose players never turned on him isn't changed by the sack")


## Only ever yes, and no finals two years running: he starts saying no.
func _test_losing() -> void:
	var c := _boss(THEM)
	var name := GameDB.player_display_name(c)
	for i in 2:
		_stand(THEM, false)
		_check(_ask(THEM, i * 3) == "meet", "(setup) he says yes")
		_next(THEM, false)
	_stand(THEM, false)
	var had := GameState.news.size()
	_check(_ask(THEM, 7) == "refuse", "He says no")
	var want := "%s said yes to every group of Sydney players that asked for something in %d and %d, and Sydney missed the finals both years. This season %s said no to a group of fringe players who wanted a fair go at selection." % [
			name, year, year + 1, CoachTurns.surname(name)]
	_check(_news(had).has(want), "The news says why: %s, not %s" % [want, _news(had)])
	_check(_ask(THEM, 7, "ultimatum") == "split", "and means it")
	# One finals season in the two and he keeps his way.
	for i in 2:
		_stand("CAR", false)
		_ask("CAR", i * 3)
		_next("CAR", i == 1)
	_stand("CAR", false)
	_check(_ask("CAR", 7) == "meet", "A coach who made the finals in one of them still says yes")


## What he said at his last club doesn't count at the next.
func _test_a_new_club_is_a_new_start() -> void:
	var c := _boss(THEM)
	_stand(THEM, false)
	_ask(THEM, 0)
	_next(THEM, false)
	CoachMarket._leave_job(c, GameState.season_year)
	CoachMarket._leave_job(_boss(NEXT), GameState.season_year)
	c["status"] = "club"
	c["club"] = NEXT
	c["job"] = "SC"
	_stand(NEXT, false)
	_ask(NEXT, 0)
	_next(NEXT, false)
	_stand(NEXT, false)
	_check(_ask(NEXT, 5) == "meet", "One season of it at each club isn't two at one")


## Your club's groups come to you.
func _test_yours_is_left_alone() -> void:
	_check(CoachTurns.answered(GameState, CLUB, {"k": "fringe", "state": "demand"}, "refuse", {}) == "", "Nothing is said about your club")
	_check(CoachTurns.base(GameState, CLUB, [40, 60]) == [40, 60], "and your standing starts where your type puts it")
	_check(not _boss(CLUB).has(CoachTurns.KEY), "and nothing is kept on your coach")


## It is in the save, and a save from before it plays on.
func _test_saved_and_old_saves() -> void:
	for i in 2:
		_stand(THEM, false)
		_ask(THEM, i * 3)
		_next(THEM, false)
	var c := _boss(THEM)
	var was := JSON.stringify(c[CoachTurns.KEY])
	c[CoachTurns.KEY] = JSON.parse_string(was)   # numbers come back as floats
	_stand(THEM, false)
	var had := GameState.news.size()
	_check(_ask(THEM, 7) == "refuse", "He is the same man after a save and load")
	_check(not str(_news(had)).contains(".0"), "and the years read as years: %s" % [_news(had)])
	for cid in GameState.coaches:
		(GameState.coaches[cid] as Dictionary).erase(CoachTurns.KEY)
	_next(THEM, false)
	_stand(THEM, true)
	_check(_ask(THEM, 8) == "refuse", "A coach from an older save answers by his standing")


## His story outlives him in the archive.
func _test_archive_keeps_it() -> void:
	for i in 3:
		_stand(THEM, false)
		_ask(THEM, i * 3)
		_next(THEM, false)
	var c := _boss(THEM)
	var cid := str(c["cid"])
	CoachMarket._leave_job(c, GameState.season_year, "retired")
	c["former_sc"] = true
	CoachMarket._prune(GameState.coaches, GameState.coach_archive, GameState.season_year, CLUB, {"archived": 0, "pruned": 0})
	_check(CoachTurns.at_club(GameState.coach_archive.get(cid, {}), THEM, 2020, 0).size() == 1, "The archive keeps the change")
