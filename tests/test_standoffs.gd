extends RefCounted
## A star who won't train until he is paid (Standoffs.gd); run by tests/run_standoffs_tests.gd.

var _gs: Node
var _db: Node
var _s
var _made
var _checks := 0
var _failures: Array[String] = []
const CLUB := "GEE"
const RIVAL := "CAR"
var _start := {}
var _over := {}


func run(tree: SceneTree) -> Array:
	_gs = tree.root.get_node("GameState")
	_db = tree.root.get_node("GameDB")
	_gs.autosave_enabled = false
	_gs.save_path = "user://test_standoffs.save"
	_gs.settings_path = "user://test_standoffs.cfg"
	_s = load("res://scripts/state/Standoffs.gd")
	_made = load("res://tests/made_season.gd")
	_gs.reset()
	_gs.replay_seed = 4242
	_gs.start_season(CLUB, _db.club_list(CLUB))
	_gs.tutorials = false
	_start = _gs._save_state().duplicate(true)
	_t("_test_who")
	_t("_test_never")
	_t("_test_one_a_summer")
	_t("_test_card")
	_t("_test_pay")
	_t("_test_no_room")
	_t("_test_wait")
	_t("_test_stubborn")
	_t("_test_never_answered")
	_t("_test_hands_off")
	_t("_test_rivals")
	_t("_test_save")
	_end()
	_t("_test_promise_kept")
	_t("_test_promise_broken")
	_t("_test_asks_out")
	_t("_test_comes_round")
	_t("_test_rivals_star_on_the_market")
	_t("_test_old_save")
	_gs.replay_seed = 0
	print(Ran.line("Standoffs", self))
	return _failures


func _fresh(from: Dictionary) -> void:
	_gs.reset()
	_gs._restore_career(from.duplicate(true))
	_gs.replay_seed = 4242
	_gs.standoffs = {}
	_gs.preseason = {}


func _id(p: Dictionary) -> String:
	return str(p["id"])


func _nm(p: Dictionary) -> String:
	return _db.player_display_name(p)


func _op(p: Dictionary) -> int:
	return _gs.opinion_of_you(_id(p))


## `club`'s best player who isn't on his first deal made badly underpaid, and a lesser man brought in on
## far more. Everyone else in the league is on a year's deal, so nobody else can. [star, newcomer]
func _stage(club: String, temper := ["mercenary"], from := _start) -> Array:
	_fresh(from)
	for code in _gs.season.lists:
		for p in _gs.season.lists[code]:
			p["contract_years"] = 1
	var men: Array = _s._ranked(_gs, club).filter(func(p): return not TradeRequests.first_contract(p, _gs.season_year) \
			and int(p.get("injury_weeks", 0)) == 0 and float(p["age"]) < 30.0)
	var star: Dictionary = men[0]
	star["temperament"] = temper
	star["contract_years"] = 3
	star["salary"] = 300000
	star.erase("wages")
	var over: Dictionary = men[12]
	over["joined"] = _gs.season_year - 1
	over["salary"] = 900000
	over.erase("wages")
	return [star, over]


## The pre-season opens on it, on the first career seed where he does it and `stubborn` is as asked. [star, newcomer, card]
func _opens(club: String, stubborn := false, from := _start) -> Array:
	var two := _stage(club, ["mercenary"], from)
	for k in 200:
		_gs.career_seed = 100 + k
		if not _s.pick(_gs).is_empty() and _s.is_stubborn(_gs, club, two[0]) == stubborn:
			_gs.open_preseason(false)
			return two + [_gs.week_events[0] if club == CLUB and not _gs.week_events.is_empty() else {}]
	_check(false, "no seed starts one at %s (stubborn %s)" % [club, stubborn])
	return []


func _choice(card: Dictionary, key: String) -> int:
	for i in (card["options"] as Array).size():
		if str(card["options"][i]["key"]) == key:
			return i
	return -1


func _answer(key: String) -> String:
	return _gs.resolve_card(0, _choice(_gs.week_events[0], key))


## Presses on through `n` pre-season weeks the way a rival would take them.
func _weeks(n: int) -> void:
	var to: int = mini(_gs.preseason_week() + n, PreSeason.weeks())
	_gs.preseason["hands_off"] = true
	for i in 40:
		if not _gs.preseason_active() or (_gs.preseason_week() >= to and to < PreSeason.weeks()):
			return
		_gs._hands_off_cards()
		_gs._hands_off_stops(false)
		_gs.preseason_step_week()


func _told() -> Array:
	return _gs.news.filter(func(n): return str(n["kind"]) == _s.KIND).map(func(n): return str(n["text"]))


# ---------------------------------------------------------------------------

func _test_who() -> void:
	var two := _stage(CLUB)
	_check(_s.underpaid(_gs, CLUB, two[0]) and _s.newcomer(_gs, CLUB, two[0]) == two[1], "a star on far less than a lesser man his club just brought in")
	var hot: float = _s.chance(_gs, CLUB, two[0])
	two[0]["temperament"] = ["professional"]
	_check(_s.chance(_gs, CLUB, two[0]) < hot, "one who plays for the money is likelier to stay home")
	two[1]["joined"] = 0
	_check(_s.newcomer(_gs, CLUB, two[0]).is_empty(), "nobody new on more money: no spark")
	two[1]["new_deal"] = _gs.season_year - 1
	_check(_s.newcomer(_gs, CLUB, two[0]) == two[1], "a teammate just re-signed on more money is one")


func _test_never() -> void:
	var cases := {"a clubman": func(p): p["temperament"] = ["clubman", "fiery"], "a man paid what he's worth": func(p): p["salary"] = 3000000,
			"a man in his last season": func(p): p["contract_years"] = 1, "an injured man": func(p): p["injury_weeks"] = 4,
			"a kid on his first deal": func(p):
				p["drafted_year"] = _gs.season_year - 1
				p["career"] = {"stints": []}}
	for what in cases:
		var n := 0
		cases[what].call(_stage(CLUB)[0])
		for k in 25:
			_gs.career_seed = 100 + k
			n += int(not _s.pick(_gs).is_empty())
		_check(n == 0, "never %s (%d)" % [what, n])


func _test_one_a_summer() -> void:
	var got := _opens(CLUB)
	_check(_s.live(_gs).size() == 1, "one in the league")
	_gs.standoffs["past"] = {CLUB: _gs.season_year - 1}
	_check(_s.pick(_gs).is_empty(), "and not two summers running at a club")
	_gs.standoffs["past"] = {}
	_check(_s.pick(_gs).is_empty(), "nor twice by one man")
	got[0].erase("stood_out")
	_check(not _s.pick(_gs).is_empty(), "nothing else stops it")


func _test_card() -> void:
	var got := _opens(CLUB)
	var c: Dictionary = got[2]
	_check(_gs.preseason_stop() == "story" and str(c["tid"]) == _s.TID, "it waits for you on the first day")
	_check(str(c["title"]).contains(_nm(got[0])) and str(c["text"]).contains(_nm(got[1])) and str(c["text"]).contains("$300,000"), "who, and why: %s" % c["text"])
	_check(not str(c["text"]).contains("rings you.  "), "his manager is named: %s" % c["text"])
	_check((c["options"] as Array).map(func(o): return o["key"]) == ["pay", "promise", "wait"], "three answers")
	for o in c["options"]:
		var sides := {}
		for e in o["effects"]:
			sides[str(e["side"])] = true
			_check(str(e["words"]) != "" and str(e["line"]).ends_with("."), "every line reads whole: %s" % e["line"])
		_check(sides.has("gain") and sides.has("cost"), "each answer has a good side and a bad one: %s" % o["label"])
	_check(_s.away(got[0]) and not Ratings.available(got[0]) and not Backing.fit(got[0]), "he can't be picked while he stays home")
	_check(_told().size() == 1 and _told()[0].contains(_nm(got[0])), "the papers have it: %s" % [_told()])


func _test_pay() -> void:
	var got := _opens(CLUB)
	var p: Dictionary = got[0]
	var before := _op(p)
	var ask: int = _s.worth(_gs, CLUB, p)
	# Another star as badly paid.
	var said := _answer("pay")
	_check(int(p["salary"]) == ask and int(p["contract_years"]) >= 3, "he gets what he is worth: %s" % said)
	_check(not _s.away(p) and Ratings.available(p) and _op(p) > before, "he trains, and he likes you for it")
	_check(_s.live(_gs).is_empty() and not p.has("pay_out"), "and it is over")
	_weeks(4)
	_check(_told().size() == 2, "the papers say so, and no more: %s" % [_told()])


func _test_no_room() -> void:
	var two := _stage(CLUB)
	two[1]["salary"] = 900000
	_gs.my_list[-1]["salary"] = 30000000
	for k in 80:
		_gs.career_seed = 100 + k
		if not _s.pick(_gs).is_empty():
			break
	_gs.open_preseason(false)
	var c: Dictionary = _gs.week_events[0]
	_check(str(c.get("tid", "")) == _s.TID and (c["options"] as Array).map(func(o): return o["key"]) == ["promise", "wait"], "no room under the cap: you can't pay him")
	_check(str(c["text"]).contains("salary cap"), "and the card says why: %s" % c["text"])


func _test_wait() -> void:
	var got := _opens(CLUB)
	var p: Dictionary = got[0]
	var mate: Dictionary = _gs.my_list.filter(func(q): return q != p and q != got[1])[5]
	_gs.bonds["by"] = {}
	Bonds.form(_gs.bonds, _id(p), _id(mate), "mate", 3, _gs.season_year)
	var before := [_op(p), _op(mate), Promises.respect(_gs)]
	var said := _answer("wait")
	_check(_s.away(p) and _op(p) < before[0] and _op(mate) < before[1], "he stays home, and he and his mate think less of you: %s" % said)
	_check(Promises.respect(_gs) == before[2] + _s.RESPECT, "the players respect you for it")
	_weeks(1)
	_check(_told().any(func(t): return t.contains("Gary Haddon")), "one journalist takes his side: %s" % [_told()[0]])
	_weeks(1)
	_check(_told().any(func(t): return t.contains("Kev Pollard")), "another takes yours: %s" % [_told().filter(func(t): return t.contains("Kev Pollard"))])
	_weeks(1)
	_check(not _s.away(p) and int(p["salary"]) == 300000, "within three weeks he is back for nothing: %s" % [_told()[0]])
	_check(ListStings.legs(p) > 1.0 and int(p["short_prep"]) == _s.SHORT, "short of fitness")
	for i in _s.SHORT:
		_s.after_round(_gs, true)
	_check(ListStings.legs(p) == 1.0, "until he has caught up")
	_check(_s.out_of(_gs, CLUB, p).get("how", "") == "waited", "and he will ask to leave when the season ends")


func _test_stubborn() -> void:
	var got := _opens(CLUB, true)
	var p: Dictionary = got[0]
	_answer("wait")
	var rounds := int(_s.live(_gs)[CLUB]["rounds"])
	_weeks(8)
	_check(not _gs.preseason_active() and _s.away(p), "a stubborn one is still home when the season starts")
	_check(rounds >= 1 and rounds <= _s.MISSES, "for %d rounds" % rounds)
	for i in rounds:
		_check(_s.away(p), "round %d without him" % (i + 1))
		_s.after_round(_gs, true)
	_check(not _s.away(p) and int(p["short_prep"]) == _s.SHORT_STUBBORN, "then he is back: %s" % [_told()[0]])


func _test_never_answered() -> void:
	var got := _opens(CLUB)
	_gs._end_preseason_cards()
	_check(_s.away(got[0]) and str(_s.live(_gs)[CLUB]["how"]) == "wait", "say nothing and he waits at home")
	_check(_gs.preseason_stop() == "meetings", "and the pre-season goes on")


func _test_hands_off() -> void:
	var got := _opens(CLUB)
	_gs.preseason_sim_to_round1()
	_check(not _gs.preseason_active() and not _s.away(got[0]) and _s.live(_gs).is_empty(), "sim to Round 1 and it runs its course")
	_check(_gs.week_events.all(func(c): return not str(c.get("tid", "")).begins_with(_s.TID)), "no card of it is left behind")


func _test_rivals() -> void:
	var how := {}
	for k in 60:
		if how.size() == 3:
			break
		var two := _stage(RIVAL)
		_gs.career_seed = 400 + k
		if _s.pick(_gs).is_empty() or how.has(_s.rival_call(_gs, RIVAL, two[0]).replace("wait", "waited").replace("promise", "promised")):
			continue
		_gs.open_preseason(false)
		var p: Dictionary = two[0]
		_check(_gs.week_events.all(func(c): return str(c.get("tid", "")) != _s.TID), "a rival's is its own coach's to answer")
		_weeks(1)
		var what := "pay" if int(p["salary"]) > 300000 else str((p.get("pay_out", {}) as Dictionary).get("how", ""))
		if not how.has(what):
			how[what] = _told()[0]
			_check(_s.away(p) == (what == "waited"), "only one made to wait stays home (%s)" % what)
			_check(_told()[0].contains(_nm(p)), "you read about it: %s" % _told()[0])
	_check(how.size() == 3, "a rival may pay, promise a trade or wait (%s)" % [how.keys()])


func _test_save() -> void:
	var got := _opens(CLUB)
	_check(_gs.save_career() and _gs.load_career(), "the career saves and loads")
	_check(str(_gs.week_events[0].get("tid", "")) == _s.TID and _s.away(_gs.list_player(_id(got[0]))), "the card still waits and he is still home")
	_answer("promise")
	_gs.save_career()
	_gs.load_career()
	_check(Promises.of(_gs, _id(got[0])).any(func(x): return str(x["kind"]) == "trade_him"), "his profile says what you owe him")
	_gs.delete_saved_career()


# ---------------------------------------------------------------------------

## The season ends on made-up results, off-season still to open.
func _end() -> void:
	_fresh(_start)
	var order: Array = _gs.season.lists.keys()
	order.sort()
	_made.finish(_gs, order)
	_gs._close_season_awards()
	_over = _gs._save_state().duplicate(true)


## The season is over on a star who stayed home before it: [star, newcomer].
func _season_over(club: String, how: String) -> Array:
	var two := _stage(club, ["mercenary"], _over)
	two[0]["pay_out"] = {"y": _gs.season_year, "club": club, "how": how}
	if how == "promised" and club == CLUB:
		_gs.standoffs["promise"] = {"y": _gs.season_year, "club": CLUB, "id": _id(two[0])}
	_gs.offseason_year = _gs.season_year
	_s.season_end(_gs)
	_gs._collect_trade_requests()
	return two


func _test_promise_kept() -> void:
	var two := _season_over(CLUB, "promised")
	var p: Dictionary = two[0]
	var ask: Dictionary = _gs.trade_requests.get(_id(p), {})
	_check(str(ask.get("why", "")) == "pay" and not _gs.can_ask_to_stay(_id(p)), "the season ends and he wants the trade you promised: %s" % _gs.trade_request_line(_id(p)))
	var pays := int(p["wants_pay"])
	_gs._execute_trade(CLUB, RIVAL, [p], [_gs.season.lists[RIVAL][-1]])
	_check(int(p["salary"]) == pays and pays > 300000, "his new club pays him what he asked")
	_check(not p.has("pay_out") and not p.has("wants_pay"), "and he has nothing left to ask for")
	var kept := int(Promises.word(_gs)["kept"])
	_s.close(_gs)
	_check(int(_gs.coach_word["kept"]) == kept + 1 and not _gs.standoffs.has("promise"), "you kept your word")


func _test_promise_broken() -> void:
	var two := _season_over(CLUB, "promised")
	var p: Dictionary = two[0]
	var before := [_op(p), Promises.respect(_gs)]
	_s.close(_gs)
	_check(_op(p) < before[0] and Promises.respect(_gs) < before[1], "trades close and he is still here: it costs you")
	_check(int(p["pay_out"]["y"]) == _gs.season_year + 1 and int(p["salary"]) == 300000, "he will ask again next year, on the same money")
	_gs.season_year += 1
	_gs.trade_requests = {}
	_gs._collect_trade_requests()
	_check(_gs.trade_request_line(_id(p)).contains("didn't do it"), "and says why: %s" % _gs.trade_request_line(_id(p)))


func _test_asks_out() -> void:
	var two := _season_over(CLUB, "waited")
	var p: Dictionary = two[0]
	_check(str((_gs.trade_requests.get(_id(p), {}) as Dictionary).get("why", "")) == "pay", "made to wait, he asks for a trade: %s" % _gs.trade_request_line(_id(p)))
	_check(_gs.can_ask_to_stay(_id(p)), "you get your usual one try at talking him round")
	# The club that wants him has to fit what he asks.
	var theirs: Dictionary = _gs.season.lists[RIVAL][-1]
	_check(Contracts.raise_due([p]) == int(p["wants_pay"]) - 300000 and Contracts.raise_due([theirs]) == 0, "his new wage counts for the club that gets him")
	var list: Array = _gs.season.lists[RIVAL]
	var room := int(p["wants_pay"]) - 1 - int(theirs["salary"])
	var v: Dictionary = Contracts.evaluate_trade(_gs.my_list, [p], [theirs], 99000000, list, Contracts.payroll(list) + room)
	_check(str(v.get("code", "")) == "trade_your_cap", "a club that can't fit it can't have him (%s)" % v.get("code", ""))
	_gs._ask_to_stay(_id(p))
	if not _gs.trade_requests.has(_id(p)):
		_check(not p.has("wants_pay"), "talked round, he stays on what he is on")


func _test_comes_round() -> void:
	_stage(CLUB, ["mercenary"], _over)
	var p: Dictionary = _s._ranked(_gs, CLUB).filter(func(q): return int(q["contract_years"]) == 3)[0]
	p["pay_out"] = {"y": _gs.season_year, "club": CLUB, "how": "waited"}
	for k in 8:
		Opinion.change(_gs.relations, Opinion.player_key(_id(p)), 20, "Test", _gs.season_year, "Off-season")
	_gs.offseason_year = _gs.season_year
	_s.season_end(_gs)
	_check(_s.out_of(_gs, CLUB, p).is_empty() and _told()[0].contains("wants to stay"), "a man you have won back wants to stay: %s" % [_told()])


func _test_rivals_star_on_the_market() -> void:
	var two := _season_over(RIVAL, "waited")
	var p: Dictionary = two[0]
	_check(_gs.my_trade_requests().has(_id(p)), "a rival's star who wants more money will come to you")
	_check(_gs.news.any(func(n): return str(n.get("text", "")).contains(_nm(p)) and str(n["kind"]) == "trade"), "and you hear about it: %s" % _gs.trade_request_line(_id(p)))


func _test_old_save() -> void:
	var old := _start.duplicate(true)
	old.erase("standoffs")
	_gs.reset()
	_check(_gs._restore_career(old), "a save from before this loads")
	_check(_gs.standoffs.is_empty(), "with none")
	_gs.preseason = {}
	_gs.open_preseason(false)
	_gs.preseason_sim_to_round1()
	_check(not _gs.preseason_active(), "and its pre-season runs as it always did")


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
