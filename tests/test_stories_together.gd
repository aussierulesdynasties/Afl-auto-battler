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
	_t("_test_the_game_it_was")
	_t("_test_who_you_supported")
	_t("_test_a_drought_after_a_flag")
	_t("_test_no_headlines_after_your_season")
	_t("_test_named_once_a_season")
	_t("_test_a_new_leader")
	_t("_test_who_is_fringe")
	_t("_test_once_a_season")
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

## The papers' last word on meeting your old club comes at season's end, when you may have met it
## again: the line says which game it was.
func _test_the_game_it_was() -> void:
	var st := {"active": {"reunion": {"flags": {}, "mem": {"old_club": "Sydney", "old_code": THEM}}}}
	var before: Array = GameState.season.results
	GameState.season.results = [[{"home": CLUB, "away": THEM, "score": [60, 90]}]]
	ClubMoves.record_reunion(GameState, st)
	var rec: Dictionary = st["active"]["reunion"]
	var when := "in %s, %d" % [GameState.season.round_name(0), GameState.season_year]
	_check((rec["flags"] as Dictionary).has("lost") and str(rec["mem"]["old_met"]) == when, "It remembers the game: %s" % str(rec["mem"]))
	GameState.season.results = before
	var def := CoachArcs.by_id(CoachArcs.all(), "reunion")
	for key in def["endings"]:
		_check(str(def["endings"][key]["line"]).contains("{old_met}"), "The '%s' line says which game" % str(key))
	var facts := {"old_club": "Sydney", "old_met": when}
	var line := StoryEngine.fill(str(def["endings"]["enjoyed"]["line"]), facts)
	_check(line == "Sydney got the better of their old coach %s, and enjoyed every minute of it." % when, line)


## You support the man running against your president and he wins. The news a week later names him,
## not whoever might run against him next.
func _test_who_you_supported() -> void:
	var ran := Presidents.challenger(GameState, CLUB)
	var rec := {"id": "president_vote", "mem": {"ran": ran}, "start": GameState.season_year, "flags": {}}
	Presidents.take_over(GameState, CLUB, true)
	_check(Presidents.name_of(GameState, CLUB) == ran and Presidents.challenger(GameState, CLUB) != ran, "%s is president now" % ran)
	var facts := ClubArcs._facts(GameState, ClubArcs._st(GameState), rec, {"club": GameDB.club_name(CLUB), "opp": ""})
	var line := StoryEngine.fill(str(CoachArcs.by_id(CoachArcs.all(), "president_vote")["endings"]["backed"]["line"]), facts)
	_check(line == "You supported %s in the vote for president of %s." % [ran, GameDB.club_name(CLUB)], line)


## A coach can have a drought at a club he has won a flag at: no line says he never won one.
func _test_a_drought_after_a_flag() -> void:
	var def := CoachArcs.by_id(CoachArcs.all(), "drought")
	for line in [str(def["start_line"]), str(def["season_line"]), str(def["endings"]["goes_on"]["line"])]:
		var said := StoryEngine.fill(line, {"club": "Geelong", "drought": 5, "chairman": "Kevin Mitchell"})
		_check(not said.contains("no flag") and said.contains("without a flag") and said.contains("Geelong"), said)


## The papers don't say the cameras are outside training in Grand Final week when you finished 16th.
func _test_no_headlines_after_your_season() -> void:
	var before: Dictionary = GameState.season.finals
	GameState.season.finals = {}
	_check(not CultureCrisis._played_out(GameState), "Your season is still on before the finals are drawn")
	GameState.season.finals = {"top": [THEM, "COL"], "slots": {}}
	_check(CultureCrisis._played_out(GameState), "You missed the finals")
	GameState.season.finals = {"top": [THEM, CLUB], "slots": {}}
	_check(not CultureCrisis._played_out(GameState), "You are in the finals")
	GameState.season.finals = before


# ---------------------------------------------------------------------------
# Unhappy groups (Factions.gd)
# ---------------------------------------------------------------------------

func _fresh() -> void:
	GameState.factions = {}
	GameState.relations = {}
	for code in GameState.season.lists:
		for p in GameState.season.lists[code]:
			p.erase("faction_out")


## `n` of a club's players, fit and with nothing in their temperament that leans either way.
func _men(code: String, n: int) -> Array:
	var out: Array = GameState.season.lists[code].slice(0, n)
	for p in out:
		p["injury_weeks"] = 0
		p["temperament"] = ["competitor"]
	return out


func _sour(p: Dictionary, v: float, tag: String, club: String) -> void:
	Opinion.add_raw(GameState.relations, Opinion.player_key(str(p["id"])), "test_" + tag, v, 0.0, tag, "Left out", GameState.season_year, "Round 1", club)


func _tick(code: String, week: int) -> Array:
	return Factions.round_tick(GameState, code, GameState.season.lists[code], code == CLUB, {}, week)


## A man whose group is broken up twice in a season is in the papers once.
func _test_named_once_a_season() -> void:
	_fresh()
	var code := "COL"
	for p in _men(code, 4):
		_sour(p, -12.0, "selection", code)
	var f: Dictionary = _tick(code, 100)[0]["f"]
	var said := func() -> int: return GameState.news.filter(func(n): return str(n.get("text", "")).contains("is expected to ask for a trade")).size()
	GameState.faction_answer(code, f.duplicate(true), "split")
	_check(said.call() == 1, "The league hears that he is expected to ask for a trade")
	GameState.faction_answer(code, f.duplicate(true), "split")
	_check(said.call() == 1, "and isn't told again the same season (%d)" % said.call())


## The same man doesn't lead his club's unhappy players year after year.
func _test_a_new_leader() -> void:
	_fresh()
	var men := _men("COL", 4)
	for p in men:
		_sour(p, -12.0, "selection", "COL")
	var first := str(_tick("COL", 100)[0]["f"]["leader"])
	GameState.factions = {}
	GameState._find_player(first)["faction_out"] = GameState.season_year - 1
	var next := str(_tick("COL", 101)[0]["f"]["leader"])
	_check(next != first and next != "", "He was told last year that he could go: another man speaks up")
	GameState.factions = {}
	for p in men:
		p["faction_out"] = GameState.season_year - 1
	_check(str(_tick("COL", 102)[0]["f"]["leader"]) == first, "unless they all were")


## The fringe players are men who want a game, not stars who hoped for something else.
func _test_who_is_fringe() -> void:
	_fresh()
	var men := _men(CLUB, 3)
	for p in men:
		_sour(p, -12.0, "ambition", CLUB)
	var fringe := func(p: Dictionary, k: String) -> bool:
		p[Ambitions.KEY] = {"k": k, "y": GameState.season_year, "state": "soured"}
		return Factions.fits(GameState, p, "fringe", 50)
	_check(not fringe.call(men[0], "win_now") and not fringe.call(men[0], "leadership_role"), "A man sour because the club isn't winning, or because he isn't a leader, is no fringe player")
	_check(fringe.call(men[1], "bigger_role") and fringe.call(men[1], "senior_spot"), "A man who hoped for games and didn't get them is")
	_sour(men[2], -12.0, "selection", CLUB)
	_check(fringe.call(men[2], "win_now"), "and so is a man left out of the side, whatever he hoped for")


## Broken up in Round 4, it isn't back in Round 15 and again in the finals.
func _test_once_a_season() -> void:
	_fresh()
	for p in _men("COL", 4):
		_sour(p, -12.0, "selection", "COL")
	var f: Dictionary = _tick("COL", 100)[0]["f"]
	GameState.faction_answer("COL", f, "split")
	for p in _men("COL", 4):
		_sour(p, -12.0, "selection", "COL")
	var back := 0
	for week in range(101, 128):
		back += _tick("COL", week).filter(func(e): return str(e["e"]) == "formed" and str(e["f"]["k"]) == "fringe").size()
	_check(back == 0, "A group comes to a head once a season (%d more)" % back)
	GameState.factions = {}
	_check(_tick("COL", 130).any(func(e): return str(e["e"]) == "formed"), "Next season is another matter")
