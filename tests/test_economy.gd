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
	_t("_test_new_prices")
	_t("_test_loaded_deals")
	_t("_test_floor_and_carry_over")
	_t("_test_loaded_deals_later")
	_t("_test_breach_found_or_not")
	_t("_test_lost_pick_at_the_draft")
	_t("_test_over_the_cap_offer")
	_t("_test_afl_help_count")
	_t("_test_afl_help_pick")
	_t("_test_money_questions")
	_t("_test_help_money")
	_t("_test_raised_goals")
	_t("_test_last_season_sets_the_step")
	_t("_test_board_pitch")
	_t("_test_rival_pitches")
	_t("_test_rival_shapes")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Economy", self))


## Row 192: every rival splits its money from where it stands, and the
## split reaches its scouting, its young players and its legs.
func _test_rival_budgets() -> void:
	# The director's three choices, 2026-12-12 ("One step up"), written out.
	var up := ClubBudget.STANDARD + 1
	_check(int(ClubBudget.ai_allocation("contending")["high_performance"]) == up
			and int(ClubBudget.ai_allocation("rebuilding")["development"]) == up
			and int(ClubBudget.ai_allocation("building")["recruiting"]) == up,
			"A contender funds High performance, a rebuilder Development, the rest Recruiting")
	# 2026-12-13, "Second step if paid for", "Development next": two steps cost $6.75m.
	var one := {"recruiting": 1, "development": 1, "high_performance": 2}
	_check(ClubBudget.ai_allocation("contending", 6.75) == {"recruiting": 1, "development": 2, "high_performance": 2}
			and ClubBudget.ai_allocation("building", 6.75) == {"recruiting": 2, "development": 2, "high_performance": 1}
			and ClubBudget.ai_allocation("rebuilding", 6.75) == {"recruiting": 2, "development": 2, "high_performance": 1},
			"With the money a club takes a second step: Development, or Recruiting for a rebuilder")
	_check(ClubBudget.ai_allocation("contending", 6.7499) == one, "$100 short of two it keeps one")
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	_check(_rivals_off_their_phase(GameState.season_year).is_empty() and GameState.season.clubs.size() == 18,
			"At a career's start all 17 rivals fund what their phase calls for and their money allows %s" % [_rivals_off_their_phase(GameState.season_year)])
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.rival_budgets["MEL"] = {"recruiting": 0, "development": 0, "high_performance": 0}
	GameState.open_offseason()
	_check(_rivals_off_their_phase(GameState.season_year + 1, true).is_empty() and GameState.season.clubs.size() == 18
			and GameState.rival_budgets["MEL"] != {"recruiting": 0, "development": 0, "high_performance": 0},
			"The off-season sets all 17 rivals' splits afresh, Melbourne's stripped one included %s" % [_rivals_off_their_phase(GameState.season_year + 1, true)])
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


## A pick the league took is gone when the National Draft opens, at your club and a rival's,
## and every pick behind it is numbered one earlier.
func _test_lost_pick_at_the_draft() -> void:
	for club in ["GEE", "MEL"]:
		_career("GEE")
		GameState.season.round_index = GameState.season.fixture.size()
		GameState.open_offseason()
		var year := int(GameState.season_year)
		GameState.pick_owner = {}
		var last := str(GameState.intake_order()[-1])
		if last == club:
			last = str(GameState.intake_order()[-2])
		var was: int = GameState.draft_spot(year, 1, last)
		YearEvents.lose_pick(GameState, club, year, 1, "")
		_check(GameState.draft_spot(year, 1, last) == was - 1, "%s's lost pick moves the last pick of round one up one" % club)
		_check(GameState.begin_intake_draft(), "The National Draft opens (%s)" % club)
		if GameState.draft == null:
			continue
		var d = GameState.draft
		var own := 0
		for i in d.pick_sequence.size():
			if int(d.pick_rounds[i]) == 1 and str(d.pick_origin[i]) == club and d.comp_at(i).is_empty():
				own += 1
		_check(own == 0 and not d.pick_sequence.has(YearEvents.FORFEIT), "%s has no first-round pick of its own at the draft" % club)


## Sets every club's wins this season: `few` for those named, ten for the rest.
func _wins(few: Dictionary) -> void:
	for code in GameState.season.ladder:
		GameState.season.ladder[code]["w"] = int(few.get(str(code), 10))


## AFL help (row 195): three seasons running under five wins, counted from the real 2026
## ladder, yours and a rival's alike; help starts the count again.
func _test_afl_help_count() -> void:
	_career("ESS")
	GameState.start_mode = "real"
	_check(AflHelp.book(GameState)["bad"] == {"ESS": 1, "RIC": 1, "WCE": 1},
			"2026 counts: Essendon, Richmond and West Coast won under five %s" % AflHelp.book(GameState)["bad"])
	var helped := {}
	for year in range(2027, 2033):
		GameState.season_year = year
		_wins({"ESS": 4, "RIC": 4, "WCE": 5 if year == 2027 else 4})
		AflHelp.settle_season(GameState)
		AflHelp.settle_season(GameState)   # a second settle of one season changes nothing
		for code in AflHelp.helped(GameState, year):
			helped["%s %d" % [code, year]] = true
		if year == 2029:
			var before: Dictionary = GameState.afl_help.duplicate(true)
			_check(GameState.save_career() and GameState.load_career() and GameState.afl_help == before,
					"The count survives save and load")
			GameState.season_year = year
	var got := helped.keys()
	got.sort()
	_check(got == ["ESS 2028", "ESS 2031", "RIC 2028", "RIC 2031", "WCE 2030"],
			"Help lands after the third season and then every third; five wins starts the count again %s" % [got])
	_career("ESS")
	GameState.start_mode = "redraft"
	_check((AflHelp.book(GameState)["bad"] as Dictionary).is_empty(), "A redrafted league starts level")
	GameState.season_year = 1995
	AflHelp.settle_season(GameState)
	_check(GameState.afl_help.is_empty(), "Legacy seasons have no AFL help")


## The help pick is the last of round one at the National Draft, even when the league has
## taken a first-round pick, and pushes round two back.
func _test_afl_help_pick() -> void:
	for lost in ["", "COL"]:
		_career("ESS")
		GameState.season.round_index = GameState.season.fixture.size()
		_wins({"ESS": 3, "WCE": 2})
		GameState.afl_help = {"year": int(GameState.season_year) - 1, "bad": {"ESS": 2, "WCE": 2}, "given": {}}
		GameState.open_offseason()
		var year := int(GameState.season_year)
		GameState.pick_owner = {}
		GameState.compensation = []
		if lost != "":
			YearEvents.lose_pick(GameState, lost, year, 1, "")
		var order: Array = GameState.intake_order()
		var last_one := str(order[-1])
		var with_help := [GameState.draft_spot(year, 1, last_one), GameState.draft_spot(year, 2, str(order[0]))]
		var book: Dictionary = GameState.afl_help
		GameState.afl_help = {}
		var without := [GameState.draft_spot(year, 1, last_one), GameState.draft_spot(year, 2, str(order[0]))]
		GameState.afl_help = book
		var listed: Array = GameState.draft_list_spots()["picks"]
		_check(with_help == [without[0], int(without[1]) + 2], "Two help picks push round two back two and leave round one alone")
		_check(GameState.begin_intake_draft(), "The National Draft opens")
		if GameState.draft == null:
			continue
		var d = GameState.draft
		var want := ["ESS", "WCE"]
		want.sort_custom(func(a, b): return order.find(a) < order.find(b))
		var at := []
		var firsts := []   # every club's own first-round pick
		for k in d.pick_sequence.size():
			if bool(d.comp_at(k).get("afl_help", false)):
				at.append(k)
			elif d.comp_at(k).is_empty() and int(d.pick_rounds[k]) == 1:
				firsts.append(k)
		# Free agency settles as the draft opens: a compensation pick it puts in round one
		# moves the help picks back one from where the off-season had them.
		var comps: int = range(d.pick_sequence.size()).filter(func(k):
			var extra: Dictionary = d.comp_at(k)
			return int(d.pick_rounds[k]) == 1 and extra.has("player")).size()
		_check(firsts.size() == order.size() - (1 if lost != "" else 0) and at.size() == 2
				and at.map(func(k): return str(d.pick_sequence[k])) == want
				and at == [firsts[-1] + 1, firsts[-1] + 2] and int(d.pick_rounds[at[1] + 1]) == 2
				and at[0] == int(with_help[0]) + comps and listed.has(int(at[want.find("ESS")]) + 1 - comps),
				"The help picks come last in round one, the lower club first, at the numbers the off-season lists %s (%s lost)" % [listed, lost])


## The three money questions (director 2026-12-13), each from the facts and each with three answers.
func _test_money_questions() -> void:
	var base := {"club": "GEE", "opponent_name": "Carlton", "round": 5, "year": 2029,
			"result": {"home": "GEE", "away": "CAR", "score": [90, 75]}}
	var cases := [
		[{"breach": "$1.1m"}, "over_cap", "$1.1m"],
		[{"afl_help": {"name": "Geelong", "mine": true}}, "afl_help", "gave you"],
		[{"afl_help": {"name": "West Coast", "mine": false}}, "afl_help", "West Coast got"],
		[{"contract": {"name": "Sam Reid", "wage": "$1.2m", "great": true}}, "big_contract", "best today"],
		[{"contract": {"name": "Sam Reid", "wage": "$1.2m", "great": false}}, "big_contract", "good enough"],
	]
	_check(MediaConference.pick(base, {}).is_empty(), "With no money news an ordinary win asks nothing")
	for c in cases:
		var ctx: Dictionary = base.merged(c[0])
		var q := MediaConference.pick(ctx, {})
		_check(str(q.get("key", "")) == c[1] and str(q.get("question", "")).contains(c[2])
				and (q.get("options", []) as Array).map(func(o): return o["kind"]) == ["criticise", "method", "back"],
				"%s is asked with the three usual answers (%s)" % [c[1], q.get("question", "")])
		var again := MediaConference.pick(ctx.merged({"round": 15}, true), {str(c[1]): {"year": 2029, "round": 5}})
		_check(again.is_empty() == (str(c[1]) != "big_contract"), "%s: the off-season's news is asked once a season" % c[1])
	# The facts come from the career itself.
	_career("GEE")
	var year := int(GameState.season_year)
	_check(GameState._press_breach() == "" and GameState._press_help().is_empty(), "No breach and no help: nothing to ask")
	GameState.cap_book["GEE"] = {"year": year, "bank": {}, "fine": 1100000, "over": 0}
	GameState.afl_help = {"year": year - 1, "bad": {}, "given": {"WCE": year - 1}}
	_check(GameState._press_breach() == "$1.1m" and GameState._press_help() == {"name": GameDB.club_name("WCE"), "mine": false},
			"Last season's fine and a rival's help reach the press")
	var men: Array = GameState.my_list.slice(0, 22)
	for p in men:
		p["salary"] = 400000
	var roster := []
	var stats := {}
	for i in men.size():
		roster.append({"id": str(men[i]["id"]), "name": "x"})
		stats[str(men[i]["id"])] = {"disposals": 40 - i}
	var res := {"roster": [roster, []], "players": stats}
	var asked := []
	for i in [0, 10, 21]:
		men[i]["salary"] = 1200000
		asked.append(GameState._press_contract(res, 0, {}).get("great", "none"))
		men[i]["salary"] = 400000
	for i in [18, 21]:
		men[i]["salary"] = 1000000 + i * 100000
	_check(GameState._press_contract(res, 0, {}).get("wage", "") == Contracts.money(int(men[21]["salary"])),
			"Two big earners among the worst: the lowest rated is asked about")
	_check(GameState._press_contract(res, 0, {str(men[21]["id"]): true, str(men[18]["id"]): true}).is_empty(),
			"A player hurt in the match is never asked about as poor")
	_check(asked == [true, "none", false], "A $1.2m player is asked about when he's best or among the worst, not in between %s" % [asked])


## AFL help's money: on the limit for the one season after, a rival's split set from it.
func _test_help_money() -> void:
	_career("ESS")
	_wins({"ESS": 3, "WCE": 2})
	GameState.afl_help = {"year": int(GameState.season_year) - 1, "bad": {"ESS": 2, "WCE": 2}, "given": {}}
	var next := int(GameState.season_year) + 1
	GameState.open_offseason()
	for club in ["ESS", "WCE", "GEE"]:
		var want := 0 if club == "GEE" else AflHelp.MONEY
		_check(AflHelp.money(GameState, club, next) == want and AflHelp.money(GameState, club, next - 1) == 0
				and AflHelp.money(GameState, club, next + 1) == 0, "%s: %d of help, that one season" % [club, want])
	var with_help := ClubMoney.limit_for(GameState, "ESS", next)
	var rival: Dictionary = GameState.rival_budgets["WCE"]
	_check(ClubBudget.total_m(rival) <= ClubMoney.dial_room_m(GameState, "WCE", next) + 0.001, "West Coast's split fits its money")
	var dial := ClubMoney.dial_room_m(GameState, "WCE", next)
	GameState.afl_help["given"] = {}
	_check(ClubMoney.dial_room_m(GameState, "WCE", next) < dial - 0.25, "Help leaves West Coast's departments more to spend")
	_check(with_help - ClubMoney.limit_for(GameState, "ESS", next) == 500000, "Help is $500k on our limit")


## Each goal has one above it, up to the flag; the steps over top four are finals results.
func _test_raised_goals() -> void:
	var g := ClubLife.board_goal(18, 0, 19, 10)
	var keys := []
	for i in 7:
		keys.append(g["key"])
		g = ClubLife.raised(g, 19, 10)
	_check(keys == ClubLife.GOAL_LADDER and str(g["key"]) == "flag", "Each yes asks one step more, the flag at most %s" % [keys])
	var finishes := ["", "prelim", "grand_final", "flag"]
	for i in 3:
		var goal := ClubLife.raised({"key": ClubLife.GOAL_LADDER[3 + i]}, 19, 10)
		_check(finishes.map(func(f): return ClubLife.goal_met(goal, 1, 22, 19, f)) == range(4).map(func(k): return k > i),
				"%s is met by that finals result or better" % goal["text"])
		_check(ClubLife.goal_met(goal, 4, 14, 19) and not ClubLife.goal_met(goal, 5, 14, 19), "Before the finals it reads as top four")
		_check(ClubLife.goal_steps(goal) == [2, -3] and ClubLife.goal_phrase(goal) != "the season's goal"
				and ClubLife.goal_reason(goal, 3, 19).contains("asks more"), "It has its own words")


## Last season sets the step: one better than the finish, and one step up at the least.
func _test_last_season_sets_the_step() -> void:
	for case in [[19, 3, "", "top12"], [17, 7, "", "top12"], [13, 9, "", "finals"], [8, 12, "", "top4"], [4, 14, "", "prelim"],
			[6, 13, "prelim", "grand_final"], [2, 16, "grand_final", "flag"], [1, 18, "flag", "flag"]]:
		var got := ClubLife.one_better(case[0], case[1], 19, 10, case[2])
		_check(got == case[3], "%s with %d wins, finals '%s': one better is %s (got %s)" % [case[0], case[1], case[2], case[3], got])
	for case in [["top4", "grand_final", "grand_final"], ["finals", "flag", "flag"], ["finals", "top12", "top4"], ["top4", "", "prelim"]]:
		_check(ClubLife.raised({"key": case[0]}, 19, 10, case[1])["key"] == case[2], "Normally %s, at least %s: the goal is %s" % case)
	_career("GEE")
	GameState.season.finals = {"done": true, "premier": "HAW", "runner_up": "GEE", "slots": {"L_PF1": "COL"}, "week": 5}
	_check(BoardPitch.least(GameState, "GEE") == "flag" and BoardPitch.least(GameState, "COL") == "grand_final"
			and BoardPitch.least(GameState, "HAW") == "flag", "Read from the finals, yours and a rival's alike")


## Your pitch: the board's confidence is the chance, a no costs 5, a yes is $500k and a goal
## one step up for one season; once an off-season, and a reload can't change the answer.
func _test_board_pitch() -> void:
	_career("GEE")
	_check(not GameState.can_pitch_board() and GameState.pitch_board().is_empty(), "No pitch during the season")
	GameState.open_offseason()
	var next := int(GameState.season_year) + 1
	var before := ClubMoney.limit_for(GameState, "GEE", next)
	GameState.board["confidence"] = 0
	var no := GameState.pitch_board()
	_check(not no["yes"] and GameState.board_confidence() == 0 and ClubMoney.limit_for(GameState, "GEE", next) == before,
			"No confidence: no money, and it can't fall below 0")
	_check(not GameState.can_pitch_board() and GameState.pitch_board().is_empty(), "One ask an off-season")
	var yeses := 0
	for i in 400:
		GameState.career_seed = i
		GameState.board_pitch = {}
		GameState.board["confidence"] = 60
		var a := GameState.pitch_board()
		yeses += 1 if a["yes"] else 0
		if i < 12:
			var after := GameState.board_confidence()
			GameState.board["confidence"] = 60
			var again := BoardPitch.ask(GameState, "GEE", next)
			_check(after == (60 if a["yes"] else 55) and again["yes"] == a["yes"],
					"A yes keeps confidence, a no costs 5, and asking again gives the same answer")
	_check(absi(yeses - 240) < 40, "60%% confidence is a 60%% chance (%d of 400)" % yeses)
	GameState.board_pitch = {}
	GameState.board["confidence"] = 100
	_check(GameState.pitch_board()["yes"] and ClubMoney.limit_for(GameState, "GEE", next) == before + 500000, "A yes is $500k on our limit")
	var kept: Dictionary = GameState.board_pitch.duplicate(true)
	_check(GameState.save_career() and GameState.load_career() and BoardPitch.granted(GameState, "GEE", next)
			and GameState.board_pitch.keys() == kept.keys() and not GameState.can_pitch_board(), "The answer survives save and load")
	var plain := {}
	for year in [next, next + 1]:
		GameState.season_year = year
		GameState._open_board_season()
		plain[year] = GameState.board["goal"]
	_check(bool(plain[next].get("raised", false)) and not plain[next + 1].has("raised")
			and ClubLife.GOAL_LADDER.find(plain[next]["key"]) == maxi(ClubLife.GOAL_LADDER.find(plain[next + 1]["key"]) + 1,
					ClubLife.GOAL_LADDER.find(str(kept["asked"]["GEE"]["least"]))),
			"The goal is up that season and back to normal the next (%s, %s)" % [plain[next]["text"], plain[next + 1]["text"]])
	_check(ClubMoney.limit_for(GameState, "GEE", next + 1) == before, "The money is for one season")


## Rivals: their boards move by your rules, and a club asks when the money buys a step.
func _test_rival_pitches() -> void:
	_career("GEE")
	var club := "NTH"
	GameState.club_goals[club] = {"key": "finals", "text": "Make the finals", "pos": 10}
	BoardPitch.after_round(GameState, [{"home": club, "away": "GEE", "score": [50, 100]}])
	var yours := ClubLife.after_match(ClubLife.START_CONFIDENCE, -50, [2, -2], 1)
	_check(BoardPitch.confidence(GameState, club) == int(yours["confidence"]) and int(yours["confidence"]) < 80,
			"A thrashing moves North's board as it would yours")
	_check(not (GameState.board_pitch["boards"] as Dictionary).has("GEE"), "Yours is the board itself")
	_check(GameState.save_career() and GameState.load_career() and BoardPitch.confidence(GameState, club) == int(yours["confidence"])
			and int(BoardPitch.rival_board(GameState, club)["losing"]) == 1, "A rival's board survives save and load")
	_rival_season_end(club)
	for cid in GameState.coaches:
		var c: Dictionary = GameState.coaches[cid]
		if str(c.get("club", "")) == club and str(c.get("job", "")) == "SC":
			c["status"] = "free"
	_check(BoardPitch.confidence(GameState, club) == ClubLife.START_CONFIDENCE, "A new senior coach starts with a fresh board")
	var asks := 0
	for seed in 3:
		_career("GEE")
		GameState.career_seed = seed
		GameState.open_offseason()
		var next := int(GameState.season_year) + 1
		var wrong := []
		for code in GameState.season.clubs:
			if code == "GEE":
				continue
			var a := BoardPitch.asked(GameState, code, next)
			var split: Dictionary = GameState.rival_budgets[code]
			if ClubBudget.total_m(split) > ClubMoney.dial_room_m(GameState, code, next) + 0.001:
				wrong.append(code + " over its money")
			if a.is_empty():
				continue
			asks += 1
			var kept: Dictionary = GameState.board_pitch["asked"]
			var mine: Dictionary = kept[code]
			kept.erase(code)
			var bought := BoardPitch.buys_a_step(GameState, code, GameState._club_phase(code), next)
			var without := ClubBudget.total_m(ClubBudget.ai_allocation(GameState._club_phase(code), ClubMoney.dial_room_m(GameState, code, next)))
			kept[code] = mine
			if not bought or (ClubBudget.total_m(split) > without + 0.001) != bool(a["yes"]):
				wrong.append("%s %s" % [code, a])
		_check(wrong.is_empty(), "Every rival that asked needed it, a yes bought the step and a no didn't %s" % [wrong])
	_check(asks > 0, "Some rivals ask (%d over three off-seasons)" % asks)


## A rival's board at season's end: its goal by its finals when it was raised that far,
## the flag's bonus, and as patient as yours (called from _test_rival_pitches).
func _rival_season_end(club: String) -> void:
	var was: Dictionary = GameState.season.finals.duplicate(true)
	for code in GameState.season.ladder:
		GameState.season.ladder[code]["pts"] = 88 if str(code) == club else 40
	var goal := {"key": "grand_final", "text": "Make the Grand Final", "pos": 4, "finish": "grand_final", "raised": true}
	GameState.club_goals[club] = goal
	for case in [["", 25, false], ["L_PF1", 25, false], ["runner_up", 70, true], ["premier", 100, true]]:
		var f := {"done": true, "premier": "GEE", "runner_up": "HAW", "slots": {}, "week": 5}
		if str(case[0]).begins_with("L_"):
			f["slots"] = {case[0]: club}
		elif str(case[0]) != "":
			f[case[0]] = club
		GameState.season.finals = f
		GameState.board_pitch["boards"] = {club: BoardPitch.rival_board(GameState, "none").merged(
				{"conf": 50, "coach": BoardPitch.rival_board(GameState, club)["coach"]}, true)}
		BoardPitch.after_season(GameState)
		var end := ClubLife.season_end(int(case[1]), case[2], false, 0, GameState.difficulty_rules())
		_check(BoardPitch.confidence(GameState, club) == int(end["confidence"]),
				"Grand Final goal, finish '%s': the board goes from 50 to %d (got %d)" % [case[0], end["confidence"], BoardPitch.confidence(GameState, club)])
	GameState.season.finals = was


## The rivals not holding the split their phase calls for: a step up in one area, a
## second where its money covers one, stepped down only when coach wages leave too little
## for it. `any_phase`: any phase's split will do, for once retirements have moved where a
## club stands since its split was set.
func _rivals_off_their_phase(year: int, any_phase := false) -> Array:
	var off := []
	for code in GameState.season.clubs:
		if str(code) == GameState.my_club:
			continue
		var room := ClubMoney.dial_room_m(GameState, str(code), year)
		var phases: Array = ClubBudget.PHASE_AREA.keys() if any_phase else [GameState._club_phase(str(code))]
		var wants := phases.map(func(ph): return ClubBudget.ai_allocation(ph, room))
		var got: Dictionary = GameState.rival_budgets.get(code, {})
		if not wants.has(got) or ClubBudget.total_m(got) > room + 0.001:
			off.append(code)
	return off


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
	_check(ClubBudget.total_m(GameState.rival_budgets["MEL"]) <= ClubMoney.dial_room_m(GameState, "MEL", year) + 0.001
			and ClubMoney.limit_for(GameState, "MEL", year) == ClubMoney.limit_for(GameState, "MEL", year + 1) - int(round(cut * 1000000.0)),
			"Melbourne's split fits what the fine leaves")
	# Fined after the off-season has set next year's splits.
	GameState.department_budget_year = year
	YearEvents._penalty(GameState, {"op": "fine", "club": "ESS", "amount": 500000})
	_check(ClubBudget.total_m(GameState.rival_budgets["ESS"])
			<= ClubMoney.dial_room_m(GameState, "ESS", year) + 0.001,
			"A fine that lands after the splits are set still comes off Essendon's")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## The agreed prices, the league's bill at them, and prices that grow with the cap.
func _test_new_prices() -> void:
	# On the 12 Dec rating scale, and scaled again to 97% of the caps on those ratings.
	var agreed := {95: 1725000, 92: 1425000, 90: 1265000, 88: 1130000, 86: 975000, 84: 830000,
			82: 730000, 79: 575000, 77: 480000, 75: 380000}
	for ovr in agreed:
		_check(Ratings.market_value(ovr) == agreed[ovr], "A %d costs %d (%d)" % [ovr, agreed[ovr], Ratings.market_value(ovr)])
	_career("GEE")
	var bill := 0
	for code in GameState.season.lists:
		for p in GameState.season.lists[code]:
			bill += Ratings.market_value(int(Rating.ovr(p, 64)))
	var share := float(bill) / float(Contracts.CAP_2027 * GameState.season.lists.size())
	_check(share > 0.95 and share < 0.99, "All the lists at the new prices cost about 97%% of the caps (%.3f)" % share)
	var held := Contracts.money_year
	Contracts.money_year = 2027
	var now := Contracts.market_price(90)
	var start := float(Contracts.pay(now)) / Contracts.salary_cap_for_year(2027)
	Contracts.money_year = 2036
	_check(absf(float(Contracts.pay(now)) / Contracts.salary_cap_for_year(2036) - start) < 0.0005,
			"A 90 costs the same share of the cap in 2036 as in 2027")
	_check(Contracts.senior_min() > Contracts.SENIOR_MIN_2027, "The minimum wage grows with it")
	Contracts.money_year = 2010
	_check(Contracts.market_price(90) == Ratings.salary_value(90), "A Legacy season keeps its old curve")
	Contracts.money_year = held


## Watson's deal from the agreed plan: $1.33m a season over four years.
func _test_loaded_deals() -> void:
	Contracts.money_year = 2028
	var front := CapRules.schedule(1330000, 4, "front")
	var back := CapRules.schedule(1330000, 4, "back")
	var total := func(a: Array) -> int: return a.reduce(func(t, w): return t + int(w), 0)
	_check(total.call(front) == 5320000 and total.call(back) == 5320000, "A loaded deal pays the same total (%s, %s)" % [front, back])
	_check(front.size() == 4 and front[0] > front[1] and front[1] > front[2] and front[2] > front[3], "Front-loaded falls each season %s" % [front])
	_check(absi(front[0] - 1662500) <= 1000 and absi(front[3] - 997500) <= 2000 and absi(back[0] - 997500) <= 1000,
			"No season is more than 25%% off the average")
	_check(not CapRules.can_load(1330000, 1) and not CapRules.can_load(160000, 3), "One season, or a wage near the minimum, can't be loaded")
	var p := {"contract_years": 5}
	CapRules.sign(p, 1330000, 4, "back")
	_check(p["salary"] == back[0] and CapRules.average(p) == 1330000 and CapRules.still_owed(p) == 5320000, "He signs on the first season's wage")
	_check(CapRules.wage_ahead(p, 1) == back[1] and CapRules.wage_ahead(p, 3) == back[3] and CapRules.wage_ahead(p, 4) == 0,
			"Each later season's wage is known, and none after the deal")
	var paid := []
	for i in 4:
		paid.append(p["salary"])
		CapRules.season_over([p])
	_check(paid == back and not p.has("wages"), "He is paid the deal as written, season by season %s" % [paid])
	CapRules.sign(p, 1330000, 4, "front")
	p["salary"] = 900000   # a later rewrite: an extension, an upgrade
	CapRules.season_over([p])
	_check(p["salary"] == 900000 and not p.has("wages"), "A rewritten deal drops the old one's seasons")


## Room between the floor and the cap moves on once; under the floor nothing extra does.
func _test_floor_and_carry_over() -> void:
	_career("GEE")
	var year := int(GameState.season_year)
	var cap := int(GameState.salary_cap)
	_pay_bill("GEE", cap - 400000)
	_pay_bill("ESS", int(cap * 0.80))
	_pay_bill("MEL", cap)
	GameState.cap_book["MEL"] = {"year": year, "bank": {str(year - 4): 300000, str(year - 1): 200000}, "fine": 0, "over": 0}
	GameState.cap_book["GEE"] = {"year": year, "bank": {str(year - 2): 300000}, "fine": 0, "over": 0}
	GameState.cap_book["COL"] = {"year": year, "bank": {str(year - 2): 300000, str(year - 1): 200000}, "fine": 0, "over": 0}
	_pay_bill("COL", cap + 350000)
	GameState.cap_book["HAW"] = {"year": year, "bank": {str(year - 1): cap}, "fine": 0, "over": 0}
	_check(GameState.cap_for("MEL") == cap + 500000, "Banked room adds to this season's cap")
	_check(GameState.cap_for("HAW") == cap + int(cap * 0.05), "Never past 105%% of the cap (%d)" % GameState.cap_for("HAW"))
	GameState.open_offseason()
	var next := Contracts.salary_cap_for_year(year + 1)
	_check(absi(GameState.cap_for("GEE") - next - 700000) < 50, "Geelong's spare $400k joins its bank (%d)" % (GameState.cap_for("GEE") - next))
	var col: Dictionary = GameState.cap_book["COL"]["bank"]
	_check(not col.has(str(year - 2)) and absi(int(col.get(str(year - 1), 0)) - 150000) < 50, "Banked room is spent oldest first (%s)" % [col])
	_check(absi(GameState.cap_for("ESS") - next - int(cap * 0.05)) < 50,
			"A club under the floor banks only the room above it (%d)" % (GameState.cap_for("ESS") - next))
	_check(GameState.cap_for("MEL") == next + 200000, "Room four seasons old runs out (%d)" % (GameState.cap_for("MEL") - next))
	var before: Dictionary = GameState.cap_book.duplicate(true)
	_check(GameState.save_career() and GameState.load_career() and GameState.cap_book == before, "The book survives a save and reload")
	Contracts.money_year += 1
	_check(GameState.cap_for("GEE") == int(GameState.salary_cap), "The book is for one season only")


## Loaded deals: a delisting owes the wages still to come, and a back-loaded deal must fit later caps.
func _test_loaded_deals_later() -> void:
	_career("GEE")
	var p: Dictionary = GameState.my_list[0]
	CapRules.sign(p, 800000, 4, "back")
	p["contract_years"] = 4
	var wages: Array = p["wages"]
	_check(CapRules.owed_after(p, 3) == 3200000 - int(wages[0]), "Three seasons after this one owe the rest of the deal")
	_check(CareerEnd._dead(p) == int(round((3200000 - int(wages[0])) * 0.5)), "The delist card quotes half of it (%d)" % CareerEnd._dead(p))
	p["wages"] = []
	_check(CareerEnd._dead(p) == int(round(int(p["salary"]) * 3 * 0.5)), "An even deal is as before")
	GameState.open_offseason()
	for q in GameState.my_list:
		q["contract_years"] = 6
		q.erase("wages")
		q["salary"] = int(GameState.salary_cap / GameState.my_list.size())
	_check(CapRules.later_line(GameState, "GEE", {}, 2000000, 4, "back") != "", "A back-loaded deal past a later cap is refused, with the reason")
	_check(CapRules.later_line(GameState, "GEE", {}, 2000000, 4, "even") == "", "Only a back-loaded deal is held to it")
	_check(CapRules.rival_shape(GameState, "GEE", 2000000, 4, 1600000) == "", "A rival is held to it too")
	for q in GameState.my_list:
		q["contract_years"] = 1
	_check(CapRules.later_line(GameState, "GEE", {}, 2000000, 4, "back") == "", "With later caps clear it is allowed")
	var lines := CapRules.over_lines(GameState, 500000)
	_check(lines.size() == 4 and str(lines[0]).contains("we sign him") and str(lines[3]).contains(Contracts.money(1000000)),
			"The breach says its gain, odds, pick and fine %s" % [lines])
	_check(Contracts.salary_score(1800000) > Contracts.salary_score(1600000), "A dearer offer counts as dearer past $1.49m")


## A club that chose to go over is found, or not, at the odds shown, like any other.
func _test_breach_found_or_not() -> void:
	var cap := 18990000
	_check(CapRules.found_chance(int(cap * 0.03), cap) == 30 and CapRules.found_chance(int(cap * 0.05), cap) == 50
			and CapRules.found_chance(0, cap) == 0, "Each 1% over is a 10% chance")
	var seen := {}
	for club in ["GEE", "MEL"]:   # yours, then a rival's
		for seed in range(1, 60):
			if seen.has(club + "found") and seen.has(club + "missed"):
				break
			_career("GEE")
			GameState.career_seed = seed
			var year := int(GameState.season_year)
			var over := int(GameState.salary_cap * 0.04)
			_pay_bill(club, int(GameState.salary_cap) + over)
			CapRules.choose_over(GameState, club, over)
			CapRules.settle_season(GameState)
			var e: Dictionary = GameState.cap_book[club]
			var lost: bool = GameState.pick_owner_of(year, 1, club) == YearEvents.FORFEIT
			if int(e["fine"]) > 0:
				seen[club + "found"] = true
				_check(absi(int(e["fine"]) - 2 * over) < 100 and lost,
						"%s found: twice the overspend and the next first-round pick" % club)
			else:
				seen[club + "missed"] = true
				_check(not lost, "%s not found: nothing is lost" % club)
	_check(seen.size() == 4, "Both outcomes happen at both clubs %s" % [seen.keys()])
	_career("GEE")
	_pay_bill("GEE", int(GameState.salary_cap * 1.04))
	CapRules.settle_season(GameState)
	_check(int(GameState.cap_book["GEE"]["fine"]) == 0, "A club that never chose to go over is never punished for it")


## Past the cap an offer needs your say-so, and never goes past 5%.
func _test_over_the_cap_offer() -> void:
	_career("GEE")
	GameState.open_offseason()
	var p := {}
	for q in Contracts.expiring(GameState.my_list):
		if not GameState.retiring_now(q) and not GameState.resign_refused(q) and int(Contracts.wants(q)["salary"]) > 400000:
			p = q
			break
	_check(not p.is_empty(), "Someone is out of contract")
	if p.is_empty():
		return
	var want := Contracts.wants(p)
	var ask := int(want["salary"])
	var years := int(want["years"])
	# The bill that leaves him 2% of the cap short.
	var short := int(GameState.salary_cap * 0.02)
	var fits := GameState.cap_room() + int(p["salary"]) - GameState.held_room(Contracts.next_size(GameState.my_list))
	GameState.dead_cap["GEE"] = {"year": GameState.season_year + 1, "amount": GameState.dead_for("GEE") + fits - ask + short}
	var id := str(p["id"])
	_check(not bool(GameState.offer_contract(id, ask, years)["ok"]) and CapRules.chosen_over(GameState, "GEE") == 0,
			"Without your say-so the offer is turned back")
	var r := GameState.offer_contract(id, ask, years, "even", true)
	_check(bool(r["ok"]) and absi(CapRules.chosen_over(GameState, "GEE") - short) <= 1, "With it he signs, and the book holds how far over (%s)" % [r])
	GameState.undo_recruit()
	_check(CapRules.chosen_over(GameState, "GEE") == 0, "Undo takes the breach back too")
	GameState.dead_cap["GEE"]["amount"] += int(GameState.salary_cap * 0.04)
	_check(not bool(GameState.offer_contract(id, ask, years, "even", true)["ok"]), "Nobody goes more than 5% over")


## A rival back-loads to fit, front-loads money it must pay anyway, and otherwise pays evenly.
func _test_rival_shapes() -> void:
	_career("GEE")
	GameState.open_offseason()
	_check(CapRules.rival_shape(GameState, "MEL", 800000, 3, 650000) == "back", "Only a back-loaded deal fits")
	_check(CapRules.rival_shape(GameState, "MEL", 800000, 3, 550000) == "" and CapRules.rival_shape(GameState, "MEL", 800000, 1, 650000) == "",
			"Nothing fits too little room, or a one-season deal")
	_pay_bill("MEL", int(GameState.salary_cap * 0.80))
	_check(CapRules.rival_shape(GameState, "MEL", 800000, 3, 3000000) == "front", "Under the floor it pays him early")
	_pay_bill("MEL", int(GameState.salary_cap * 0.96))
	_check(CapRules.rival_shape(GameState, "MEL", 800000, 3, 3000000) == "even", "Over the floor it pays him evenly")


## Sets `code`'s wage bill to `total` this season.
func _pay_bill(code: String, total: int) -> void:
	var list: Array = GameState.season.lists[code]
	for p in list:
		p["salary"] = total / list.size()
		p.erase("retiring")
	list[0]["salary"] = int(list[0]["salary"]) + total - Contracts.payroll(list) - GameState.dead_for(code)


## A career at `club` with every home-and-away round behind it and contracts written.
func _career(club: String) -> void:
	GameState.reset()
	GameState.start_season(club, GameDB.club_list(club))
	GameState.ensure_contracts()
	GameState.season.round_index = GameState.season.fixture.size()
