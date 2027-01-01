extends RefCounted
## What the story features do to each other over a long career (30 made-up seasons, 1 January 2027):
## how hard every rival coach gets, a new coach inheriting the old one's name for it, and an injured
## captain who took over from himself. No match is played. Run through tests/run_stories_together_tests.gd.

const Ran := preload("res://tests/functions_ran.gd")
const SEED := 3030
const CLUB := "GEE"
const THEM := "SYD"

var failures: Array[String] = []
var checks := 0


func run() -> void:
	GameState.replay_seed = SEED
	GameState.autosave_enabled = false
	GameState.save_path = "user://test_stories_together.save"
	GameState.reset()
	GameState.career_seed = SEED
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	_t("_test_dropping_has_a_limit")
	_t("_test_new_rival_coach_starts_again")
	_t("_test_captain_never_replaces_himself")
	_t("_test_bulldogs")
	GameState.reset()
	GameState.replay_seed = 0
	print(Ran.line("Stories together", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## Every side changes a man or two a week. That alone never makes a coach as hard as the game allows.
func _test_dropping_has_a_limit() -> void:
	for club in [THEM, "COL", CLUB]:
		var s := Promises.standing(GameState, true, club)
		var base := int((s["base"] as Array)[1])
		var list: Array = GameState.my_list if club == CLUB else GameState.season.lists[club]
		for p in list:
			p["injury_weeks"] = 0
		for week in 40:
			var side := {}
			for i in 22:
				side[str(list[(i + week * 2) % list.size()]["id"])] = true
			if club == CLUB:
				GameState.season.selections[CLUB] = {"FF": side.keys()}   # a side you named: staff picks drop nobody on your say-so
			Promises.after_match(GameState, side, {}, "" if club == CLUB else club)
		var now := Promises.authority(GameState, "" if club == CLUB else club)
		_check(now <= base + Promises.DROP_LIFT, "%s: 40 weeks of dropping players lifts Authority from %d to %d" % [club, base, now])
		_check(club == CLUB or now == base + Promises.DROP_LIFT, "%s: and it does build it" % club)
	# Harder calls still take him further.
	var a := Promises.authority(GameState, THEM)
	Promises.move(GameState, 0, 3, "You broke up a group of fringe players", THEM)
	_check(Promises.authority(GameState, THEM) == a + 3, "Breaking up a group still counts on top")


## A rival's new senior coach isn't answerable for the last one.
func _test_new_rival_coach_starts_again() -> void:
	Promises.season_end(GameState)
	var s := Promises.standing(GameState, true, THEM)
	s["respect"] = 20
	s["authority"] = 95
	Promises.season_end(GameState)
	_check(Promises.authority(GameState, THEM) > 80, "The same coach keeps most of it (%d)" % Promises.authority(GameState, THEM))
	var old := ClubMoves._senior_coach(GameState, THEM)
	CoachMarket._leave_job(old, GameState.season_year)
	CoachMarket.fill_club_job(GameState.coaches, THEM, "SC", GameState.season_year, SEED)
	_check(str(ClubMoves._senior_coach(GameState, THEM).get("cid", "")) != str(old["cid"]), "(setup) Sydney have a new coach")
	Promises.season_end(GameState)
	var now := Promises.standing(GameState, false, THEM)
	_check(now["respect"] == now["base"][0] and now["authority"] == now["base"][1], "The new one starts on his own (%s)" % [now])


## A captain out for months hands over to somebody else.
func _test_captain_never_replaces_himself() -> void:
	GameState._captaincy_refresh()
	var roster: Array = GameState.season.lists[THEM]
	var best: Dictionary = roster.filter(func(p): return str(p["id"]) == str(Captaincy.by_rule(roster)[0]["id"]))[0]
	GameState.captaincy[THEM]["slots"] = [{"id": str(best["id"]), "role": "captain"}]
	best["injury_weeks"] = 13
	GameState.season.round_index = 1
	GameState.news = []
	GameState._captaincy_week()
	var said := GameState.news.filter(func(n): return str(n["text"]).contains("stood down as Sydney captain")).map(func(n): return str(n["text"]))
	var who := GameDB.player_display_name(best)
	_check(said.size() == 1 and str(said[0]).begins_with(who), "%s stands down (%s)" % [who, said])
	_check(not said.is_empty() and said[0].ends_with(" takes over.") and not said[0].ends_with("%s takes over." % who), "and somebody else takes over")
	best["injury_weeks"] = 0


func _test_bulldogs() -> void:
	_check(StoryEngine.fill("{opp}'s assistant has had a crack", {"opp": "Western Bulldogs"}) == "Western Bulldogs' assistant has had a crack", "Western Bulldogs' assistant")
	_check(StoryEngine.fill("{opp}'s assistant has had a crack", {"opp": "West Coast"}) == "West Coast's assistant has had a crack", "West Coast's assistant")
