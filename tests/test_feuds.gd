extends RefCounted
## Teammates who can't stand each other (Feuds.gd); run by tests/run_feuds_tests.gd.

var _gs: Node
var _db: Node
var _f
var _bonds
var _opinion
var _made
var _checks := 0
var _failures: Array[String] = []
const CLUB := "GEE"
const RIVAL := "CAR"
var _start := {}


func run(tree: SceneTree) -> Array:
	_gs = tree.root.get_node("GameState")
	_db = tree.root.get_node("GameDB")
	_gs.autosave_enabled = false
	_gs.save_path = "user://test_feuds.save"
	_gs.settings_path = "user://test_feuds.cfg"
	_f = load("res://scripts/state/Feuds.gd")
	_bonds = load("res://scripts/sim/Bonds.gd")
	_opinion = load("res://scripts/sim/Opinion.gd")
	_made = load("res://tests/made_season.gd")
	_begin()
	_t("_test_starts_cold")
	_t("_test_grows_and_cools")
	_t("_test_calls_warm_it")
	_t("_test_training_fight")
	_t("_test_cards_never_undo_it")
	_t("_test_told_once")
	_t("_test_who_speaks")
	_end()
	_t("_test_card")
	_t("_test_new_coach_card")
	_t("_test_refuse")
	_t("_test_talk")
	_t("_test_promise_kept")
	_t("_test_promise_broken")
	_t("_test_let_him_go")
	_t("_test_never_answered")
	_t("_test_out_of_contract")
	_t("_test_next_year")
	_t("_test_rivals")
	_t("_test_raids")
	_t("_test_best_mates")
	_t("_test_quiet_after")
	_t("_test_save")
	_t("_test_old_save")
	_gs.replay_seed = 0
	print(Ran.line("Feuds", self))
	return _failures


func _begin() -> void:
	_gs.reset()
	_gs.replay_seed = 4242
	_gs.start_season(CLUB, _db.club_list(CLUB))
	_gs.tutorials = false
	_gs.season.round_index = 5


## The season ends on made-up results; the state just before the off-season opens is kept,
## so each test starts from it.
func _end() -> void:
	_gs.bonds["by"] = {}
	_gs.season.round_index = 0
	var order: Array = _gs.season.lists.keys()
	order.sort()
	_made.finish(_gs, order)
	_gs._close_season_awards()
	_start = _gs._save_state().duplicate(true)


## Back to the end of the season, off-season still to open.
func _season_over() -> void:
	_gs.reset()
	_gs._restore_career(_start.duplicate(true))
	_gs.replay_seed = 4242
	_gs.bonds["by"] = {}
	_gs.feuds = {}


func _mine() -> Array:
	return _regulars(CLUB)


## A club's best men who can move: off their first deal, contracted on, neither young nor old.
func _regulars(club: String) -> Array:
	var out: Array = (_gs.season.lists[club] as Array).filter(func(p): return not TradeRequests.first_contract(p, _gs.season_year) \
			and float(p["age"]) >= 21.0 and float(p["age"]) <= 29.0 and int(p.get("contract_years", 1)) > 1 and not _gs.retiring_now(p))
	out.sort_custom(func(a, b): return int(Rating.ovr(a, 0)) > int(Rating.ovr(b, 0)))
	return out


func _id(p: Dictionary) -> String:
	return str(p["id"])


func _nm(p: Dictionary) -> String:
	return _db.player_display_name(p)


## A feud at full heat: `who` feels wronged by `other`.
func _feud(who: Dictionary, other: Dictionary, why := "spot", h := 90.0) -> void:
	_bonds.sever(_gs.bonds, _id(who), _id(other))
	_bonds.form(_gs.bonds, _id(who), _id(other), "feud", 2, _gs.season_year)
	_f._warm(_gs, _id(who), _id(other), h, why, _id(who))


func _op(p: Dictionary) -> int:
	return _gs.opinion_of_you(_id(p))


## Opens the off-season with a feud between two of ours: [who, other, card].
## The market itself stays shut unless `whole`: a whole one takes seconds and only one test needs it.
func _head(why := "spot", years := 3, whole := false) -> Array:
	_season_over()
	var men := _mine()
	for p in _gs.my_list:
		p[Ambitions.KEY] = {"k": "", "y": _gs.season_year, "state": "met"}   # no match is played: nobody sours on his season
	var who: Dictionary = men[4]
	var other: Dictionary = men[5]
	who["contract_years"] = years
	_feud(who, other, why)
	if whole:
		ClubMoves.decline_letter(_gs)   # a premier's coach is wanted elsewhere
		_gs.open_offseason()
	else:
		_gs.offseason_year = _gs.season_year
		_f.season_end(_gs)
	return [_gs.list_player(_id(who)), _gs.list_player(_id(other)), _f.waiting(_gs)]


func _choice(card: Dictionary, key: String) -> int:
	for i in (card["options"] as Array).size():
		if str(card["options"][i]["key"]) == key:
			return i
	return -1


# ---------------------------------------------------------------------------

func _test_starts_cold() -> void:
	var n := 0
	for id in _gs.bonds["by"]:
		for o in _gs.bonds["by"][id]:
			n += int(str(_gs.bonds["by"][id][o]["k"]) == "feud")
	_check(n == 0, "nobody starts the career in a feud (%d)" % n)
	_check(_f.waiting(_gs).is_empty(), "and no card waits")


func _pair() -> Array:
	var men := _mine()
	var a: Dictionary = men[2]
	var b: Dictionary = men.filter(func(p): return p != a and str(p["role"]) == str(a["role"]))[0]   # rivals for the same spot
	_gs.bonds["by"] = {}
	_bonds.form(_gs.bonds, _id(a), _id(b), "rival", 1, _gs.season_year)
	return [a, b]


func _test_grows_and_cools() -> void:
	var two := _pair()
	var a := _id(two[0])
	var b := _id(two[1])
	_f.club_round(_gs, CLUB, {a: true}, true)
	var once: float = _f.heat(_gs, a, b)
	_check(once > 0.0 and is_equal_approx(once, _f.heat(_gs, b, a)), "one picked ahead of the other: it gets worse, on both sides (%.1f)" % once)
	_check(int(_bonds.of(_gs.bonds, b)[a]["g"]) == 1 and int(_bonds.of(_gs.bonds, a)[b].get("g", 0)) == 0, "the man left out is the one wronged")
	two[1]["injury_weeks"] = 3
	_f.club_round(_gs, CLUB, {a: true}, true)
	two[1]["injury_weeks"] = 0
	_check(_f.heat(_gs, a, b) <= once, "an injured man isn't left out")
	_f.club_round(_gs, CLUB, {a: true}, true, true)
	_check(_f.heat(_gs, a, b) > once * 3.0, "a final counts for more")
	var weeks := 0
	while _bonds.kind(_gs.bonds, a, b) == "rival" and weeks < 60:
		weeks += 1
		_f.club_round(_gs, CLUB, {a: true}, false)
	_check(_bonds.kind(_gs.bonds, a, b) == "feud" and _bonds.kind(_gs.bonds, b, a) == "feud", "left out long enough, it turns bitter (%d weeks more)" % weeks)
	var h: float = _f.heat(_gs, a, b)
	_f.club_round(_gs, CLUB, {a: true, b: true}, true)
	_check(_f.heat(_gs, a, b) < h, "winning together helps")
	_f.club_round(_gs, CLUB, {a: true, b: true}, true, true, true)
	_check(_f.heat(_gs, a, b) <= h - _f.FLAG_TOGETHER, "a flag together helps most")
	_f._warm(_gs, a, b, -100.0)
	_f._settle_kind(_gs, CLUB, a, b)
	_check(_bonds.kind(_gs.bonds, a, b) == "rival", "and then it is over")
	_f._warm(_gs, a, b, 50.0)
	_gs.feuds.erase("cooled")
	_f.new_season(_gs)
	_check(is_equal_approx(_f.heat(_gs, a, b), 50.0 * _f.SUMMER), "a summer apart takes heat out")
	_f.new_season(_gs)
	_check(is_equal_approx(_f.heat(_gs, a, b), 50.0 * _f.SUMMER), "once a year")


func _test_calls_warm_it() -> void:
	var men := _mine()
	_gs.bonds["by"] = {}
	_f.captain_named(_gs, _id(men[0]), [_id(men[1])])
	_check(_bonds.kind(_gs.bonds, _id(men[0]), _id(men[1])) == "rival" and _f.heat(_gs, _id(men[0]), _id(men[1])) == _f.PASSED,
			"made captain over a teammate: the two are rivals")
	_check(int(_bonds.of(_gs.bonds, _id(men[1]))[_id(men[0])]["g"]) == 1, "and he is the one wronged")
	_bonds.form(_gs.bonds, _id(men[2]), _id(men[3]), "mate", 3, _gs.season_year)
	_f.captain_named(_gs, _id(men[2]), [_id(men[3])])
	_check(_bonds.kind(_gs.bonds, _id(men[2]), _id(men[3])) == "mate", "close mates get past it")
	var two := _pair()
	var h: float = _f.heat(_gs, _id(two[0]), _id(two[1]))
	_f.backed(_gs, _id(two[0]))
	_check(_f.heat(_gs, _id(two[0]), _id(two[1])) == h + _f.BACKED, "backing one of them makes it worse")


func _test_training_fight() -> void:
	var men := _mine()
	_gs.bonds["by"] = {}
	_gs.news = []
	_f._fight(_gs, CLUB, _id(men[0]), _id(men[1]))
	_check(_f.heat(_gs, _id(men[0]), _id(men[1])) == _f.FIGHT and _gs.news.size() == 1, "two of yours fight at training, and you hear of it: %s" % [_gs.news])
	_bonds.form(_gs.bonds, _id(men[2]), _id(men[3]), "mate", 2, _gs.season_year)
	_f._fight(_gs, CLUB, _id(men[2]), _id(men[3]))
	_check(_bonds.kind(_gs.bonds, _id(men[2]), _id(men[3])) == "mate" and _gs.news.size() == 1, "close mates don't")


func _test_cards_never_undo_it() -> void:
	var men := _mine()
	_gs.bonds["by"] = {}
	_feud(men[0], men[1])
	var h: float = _f.heat(_gs, _id(men[0]), _id(men[1]))
	_f.card_rivals(_gs, _id(men[0]), _id(men[1]), 1, "selection_reserves_form")
	_check(_bonds.kind(_gs.bonds, _id(men[0]), _id(men[1])) == "feud" and _f.heat(_gs, _id(men[0]), _id(men[1])) >= h, "a card never turns a feud back into a rivalry")
	_f.card_rivals(_gs, _id(men[2]), _id(men[3]), 1, "training_match_sim_heated")
	_check(_f.heat(_gs, _id(men[2]), _id(men[3])) == _f.FIGHT and str(_bonds.of(_gs.bonds, _id(men[2]))[_id(men[3])]["why"]) == "fight",
			"a fight at training is remembered as one")


func _test_told_once() -> void:
	var men := _mine()
	for why in _f.CAUSES:
		_gs.bonds["by"] = {}
		_gs.news = []
		_f.clash(_gs, _id(men[0]), _id(men[1]), 70.0, why, _id(men[1]) if why != "fight" else "")
		var lines: Array = _gs.news.map(func(n): return str(n.get("text", ""))).filter(func(t): return t.contains("aren't speaking"))
		_check(lines.size() == 1 and lines[0].contains(_nm(men[0])) and lines[0].contains(_nm(men[1])), "you are told once (%s): %s" % [why, lines])
		_f.clash(_gs, _id(men[0]), _id(men[1]), 5.0, why)
		_check(_gs.news.filter(func(n): return str(n.get("text", "")).contains("aren't speaking")).size() == 1, "and not again (%s)" % why)


func _test_who_speaks() -> void:
	var men := _mine()
	_gs.bonds["by"] = {}
	_feud(men[0], men[1])
	_check(_f._speaker(_gs, men[0], men[1]) == men[0] and _f._speaker(_gs, men[1], men[0]) == men[0], "the man who was wronged is the one who speaks")
	var kids: Array = _gs.my_list.filter(func(p): return TradeRequests.first_contract(p, _gs.season_year))
	if not kids.is_empty():
		_feud(kids[0], men[2])
		_check(_f._speaker(_gs, kids[0], men[2]).is_empty(), "a kid on his first contract gives nobody an ultimatum")
	_feud(men[3], men[4], "spot", 50.0)
	_bonds.sever(_gs.bonds, _id(men[0]), _id(men[1]))
	_check(_f.coming_to_a_head(_gs, CLUB).is_empty(), "a feud that isn't hot enough stays a feud")


# ---------------------------------------------------------------------------

func _test_card() -> void:
	for why in _f.CAUSES:
		var got := _head(why)
		var c: Dictionary = got[2]
		_check(not c.is_empty() and (c["options"] as Array).size() == 3, "the season ends and he wants an answer (%s)" % why)
		if c.is_empty():
			continue
		_check(str(c["title"]).contains(_nm(got[0])) and str(c["title"]).contains(_nm(got[1])), "the title names both in full: %s" % c["title"])
		_check(str(c["text"]).begins_with(_f.surname(got[0], got[1]) + " walks") and str(c["text"]).contains(_nm(got[1])), "then he is called by surname, and says who: %s" % c["text"])
		for o in c["options"]:
			var sides := {}
			for e in o["effects"]:
				sides[str(e["side"])] = true
				_check(str(e["words"]) != "" and str(e["line"]).ends_with("."), "every line reads whole: %s" % e["line"])
			_check(sides.has("gain") and sides.has("cost"), "each answer has a good side and a bad one: %s" % o["label"])
	_check(not _gs.trade_requests.has(str(_f.waiting(_gs)["player_id"])), "he hasn't asked for a trade yet")
	var one := {"id": "x", "first": "Sam", "last": "De Hill", "name": "Sam De Hill"}
	var two := {"id": "y", "first": "Tom", "last": "De Hill", "name": "Tom De Hill"}
	_check(_f.surname(one, two) == _nm(one) and _f.surname(one, {"id": "z", "first": "A", "last": "Fox", "name": "A Fox"}) == "De Hill",
			"two men with one surname keep their full names: %s, %s" % [_f.surname(one, two), _nm(one)])


## You took the club over when its season ended: he doesn't say you picked the other man.
func _test_new_coach_card() -> void:
	for why in ["spot", "captain"]:
		var got := _head(why)
		_check(str(got[2]["text"]).contains(" You ") or str(got[2]["text"]).contains("since you "), "your own club, your own calls: %s" % got[2]["text"])
		var c: Dictionary = ClubArcs._st(_gs)["coach"]
		c["moved"] = {"year": _gs.season_year, "why": "poached", "from": "MEL", "to": str(_gs.my_club)}
		var said: String = _f._card(_gs, got[0], got[1])["text"]
		c["moved"] = {}
		_check(not said.contains(" You ") and not said.contains("since you "), "a club you have just joined: %s" % said)


func _test_refuse() -> void:
	var got := _head("spot", 3, true)
	var before := [_op(got[0]), _op(got[1])]
	var out: String = _f.answer(_gs, _choice(got[2], "refuse"))
	var ask: Dictionary = _gs.trade_requests.get(_id(got[0]), {})
	_check(str(ask.get("why", "")) == "feud" and str(ask.get("with", "")) == _id(got[1]), "told no, he asks for a trade: %s" % out)
	_check(_op(got[0]) < before[0] and _op(got[1]) > before[1], "the man you kept thinks more of you, the other less")
	_check(_gs.can_ask_to_stay(_id(got[0])) and _gs.request_stay_chance(_id(got[0])) > 0, "you get your usual one try at talking him round")
	_check(_gs.trade_request_line(_id(got[0])).contains(_nm(got[1])), "his request says why: %s" % _gs.trade_request_line(_id(got[0])))
	_check(_gs.trade_offers.any(func(o): return bool(o.get("request", false)) and (o["take"] as Array).has(_id(got[0]))), "the clubs he named make their offers now")
	_check(_f.waiting(_gs).is_empty() and _f.answer(_gs, 0) == "", "he asks once")


func _test_talk() -> void:
	var seen := {}
	for s in 40:
		if seen.size() == 2:
			break
		var got := _head()
		_gs.career_seed = 1000 + s
		var before := _op(got[1])
		var out: String = _f.answer(_gs, _choice(got[2], "talk"))
		if _gs.trade_requests.has(_id(got[0])):
			seen["no"] = true
			_check(_op(got[1]) < before, "it fails and both think less of you: %s" % out)
		else:
			seen["yes"] = true
			_check(_bonds.kind(_gs.bonds, _id(got[0]), _id(got[1])) == "rival" and _f.heat(_gs, _id(got[0]), _id(got[1])) == 0.0, "it works and it is over: %s" % out)
	_check(seen.size() == 2, "it can go either way (%s)" % [seen.keys()])
	var g := _head()
	var low: int = _f.peace_chance(_gs, CLUB, g[0], g[1])
	for k in 5:
		_opinion.change(_gs.relations, _opinion.player_key(_id(g[0])), 20, "Test", _gs.season_year, "Off-season")
	_check(_f.peace_chance(_gs, CLUB, g[0], g[1]) > low, "better odds with a man who trusts you (%d to %d)" % [low, _f.peace_chance(_gs, CLUB, g[0], g[1])])


func _test_promise_kept() -> void:
	var got := _head()
	var before := _op(got[0])
	_f.answer(_gs, _choice(got[2], "promise"))
	_check(_op(got[0]) > before, "he likes what he hears")
	_check(Promises.of(_gs, _id(got[0])).any(func(x): return str(x["text"]).contains(_nm(got[1]))), "his profile says what you owe him")
	_gs._execute_trade(CLUB, RIVAL, [got[1]], [_gs.season.lists[RIVAL][-1]])
	var kept := int(_gs.coach_word["kept"])
	_f.close(_gs)
	_check(int(_gs.coach_word["kept"]) == kept + 1 and not _gs.feuds.has("promise"), "traded in time: you kept your word")
	_check(not got[0].has("feud_out"), "and he stays")


func _test_promise_broken() -> void:
	var got := _head()
	_f.answer(_gs, _choice(got[2], "promise"))
	var before := _op(got[0])
	var r: int = Promises.respect(_gs)
	_f.close(_gs)
	_check(_op(got[0]) < before and Promises.respect(_gs) < r, "trades close and the other man is still here: it costs you")
	var out: Dictionary = got[0].get("feud_out", {})
	_check(int(out.get("y", 0)) == _gs.season_year + 1 and bool(out.get("shut", false)), "he will ask to leave when trades next open")


func _test_let_him_go() -> void:
	_season_over()
	var men := _mine()
	men[5]["contract_years"] = 1
	_feud(men[4], men[5])
	_gs.offseason_year = _gs.season_year
	_f.season_end(_gs)
	var c: Dictionary = _f.waiting(_gs)
	_check(str(c.get("text", "")).contains("Let him go when his contract ends"), "the other man's contract is up: he is let go, not traded: %s" % c.get("text", ""))
	_f.answer(_gs, _choice(c, "promise"))
	_f.close(_gs)
	_check(bool((men[5].get("talks", {}) as Dictionary).get("walked", false)) and not men[4].has("feud_out"), "you sign nothing, he goes, and you kept your word")


func _test_never_answered() -> void:
	var got := _head()
	var t: int = Culture.value(_gs.relations, CLUB, "together")
	_f.close(_gs)
	_check(Culture.value(_gs.relations, CLUB, "together") < t, "say nothing and the whole team is less united")
	_check(int((got[0].get("feud_out", {}) as Dictionary).get("y", 0)) == _gs.season_year + 1, "and he has made up his mind")
	_check(_f.waiting(_gs).is_empty(), "the card is gone")


func _test_out_of_contract() -> void:
	var got := _head("captain", 1)
	_check(not got[2].is_empty() and str(got[2]["text"]).contains("won't sign another contract"), "out of contract, that is what he threatens: %s" % got[2].get("text", ""))
	_f.answer(_gs, _choice(got[2], "refuse"))
	_check(bool((got[0]["talks"] as Dictionary)["walked"]) and not _gs.trade_requests.has(_id(got[0])), "told no, he won't re-sign")
	_check(not bool(_gs.offer_contract(_id(got[0]), 5000000, 3)["ok"]), "whatever you offer")
	_check(_f.walked_out(got[0]), "he is on his way out as a free agent")
	got[0]["faction_out"] = _gs.season_year
	_gs._collect_trade_requests()
	_check(not _gs.trade_requests.has(_id(got[0])), "so he doesn't ask for a trade as well")


func _test_next_year() -> void:
	_season_over()
	var men := _mine()
	_feud(men[4], men[5])
	_f._wants_out(men[4], men[5], "asked", _gs.season_year, true)
	_gs.offseason_year = _gs.season_year
	_gs._collect_trade_requests()
	var ask: Dictionary = _gs.trade_requests.get(_id(men[4]), {})
	_check(str(ask.get("why", "")) == "feud", "a year on he asks for his trade")
	_check(not _gs.can_ask_to_stay(_id(men[4])) and _gs.request_stay_chance(_id(men[4])) == 0, "and won't be talked out of it")
	_season_over()
	men = _mine()
	_f._wants_out(men[4], (_gs.season.lists[RIVAL] as Array)[0], "asked", _gs.season_year, true)
	_check(_f.out_of(_gs, CLUB, men[4]).is_empty(), "unless the other man has gone")
	_f._wants_out(men[4], men[5], "asked", _gs.season_year, true)
	men[4]["contract_years"] = 1
	_f.season_end(_gs)
	_check(bool((men[4].get("talks", {}) as Dictionary).get("walked", false)), "and with his contract up he just won't sign")


func _test_rivals() -> void:
	var how := {}
	for k in 6:
		_season_over()
		_gs.career_seed = 300 + k
		var men := _regulars(RIVAL)
		var who: Dictionary = men[1 if k % 2 == 0 else 7]
		var other: Dictionary = men[7 if k % 2 == 0 else 1]
		_feud(who, other)
		_f.season_end(_gs)
		_check(not _gs.feuds.has("card") and int((_gs.feuds["last"] as Dictionary)[RIVAL]) == _gs.season_year, "a rival's feud is its own coach's to settle")
		if who.has("feud_out"):
			how["asked"] = true
			_check(TradePrice.points(other) >= TradePrice.points(who), "it keeps the better player")
		elif other.has("feud_out"):
			how["told"] = true
			_check(TradePrice.points(other) < TradePrice.points(who), "it sends the lesser player")
		else:
			how["peace"] = true
			_check(_bonds.kind(_gs.bonds, _id(who), _id(other)) == "rival", "or they make peace")
	_check(how.has("asked") and how.has("told"), "it goes by the player, not by who spoke (%s)" % [how.keys()])
	_season_over()
	var m := _regulars(RIVAL)
	_f._wants_out(m[9], m[1], "asked", _gs.season_year)
	_gs.feuds["last"] = {RIVAL: _gs.season_year}
	_gs._collect_trade_requests()
	_check(str((_gs.trade_requests.get(_id(m[9]), {}) as Dictionary).get("why", "")) == "feud", "he asks for a trade like anyone else")
	_check(_gs.news.any(func(n): return str(n.get("text", "")).contains(_nm(m[9])) and str(n.get("text", "")).contains(_nm(m[1]))), "and the news says who he can't stand")
	# On the record, one who wouldn't play with a teammate asked to go; one told to go didn't.
	_f._wants_out(m[8], m[1], "told", _gs.season_year)
	_gs._collect_trade_requests()
	for x in [[m[9], "feud"], [m[8], ""]]:
		_check(_gs.trade_requests.has(_id(x[0])), "both are on the market")
		_gs.note_left(RIVAL, x[0], "traded", CLUB)
		var left: Array = Departures.all(_gs.career_facts, _id(x[0]))
		_check(str(left[-1]["asked"]) == x[1], "his record says whether he asked: %s" % [left[-1]["asked"]])


## A raid (Raids.gd) and an ultimatum in one off-season.
func _test_raids() -> void:
	var got := _head()
	var ids := _mine().slice(0, 12).map(func(p): return _id(p))
	for p in _mine().slice(0, 12):
		p["contract_years"] = 3
	_gs.raids["groups"] = {CLUB: {"y": _gs.season_year, "k": "leaders", "leader": ids[11], "ids": ids, "you": true}}
	var open := Raids.men(_gs, CLUB).map(func(p): return _id(p))
	_check(not open.is_empty() and not open.has(_id(got[0])) and not open.has(_id(got[1])), "no club rings either of them while he waits for your answer")
	# You rang one of RIVAL's players behind its back: it won't trade with you.
	_gs.raids["yours"] = {"y": _gs.season_year, "by": CLUB, "club": RIVAL, "id": "x", "how": "quiet", "stays": false}
	_f.answer(_gs, _choice(got[2], "refuse"))
	var ask: Dictionary = _gs.trade_requests.get(_id(got[0]), {})
	_check(not ask.is_empty() and not (ask["to"] as Array).has(RIVAL), "he never asks for a club that won't trade with you: %s" % [ask.get("to", [])])
	_gs.raids = {}


## A man on the card with a brother at the club, and one elsewhere (MateMoves.gd).
func _test_best_mates() -> void:
	var got := _head()
	var bro: Dictionary = _mine()[0]
	for x in [[_id(got[1]), _id(bro)], [_id(bro), _id(got[1])]]:
		_gs.bonds["by"].get_or_add(x[0], {})[x[1]] = {"k": "family", "s": 3, "y": _gs.season_year, "rel": "brother"}
	_check(MateMoves.wont_split(_gs, [got[1]]) != "", "he won't leave without his brother")
	_f.answer(_gs, _choice(got[2], "promise"))
	_check(MateMoves.wont_split(_gs, [got[1]]) == "", "but you promised he would go, and that promise can be kept")
	got = _head()
	var away: Dictionary = _gs.season.lists[RIVAL][3]
	away["contract_years"] = 3
	got[0]["age"] = 26.0
	for x in [[_id(got[0]), _id(away)], [_id(away), _id(got[0])]]:
		_gs.bonds["by"].get_or_add(x[0], {})[x[1]] = {"k": "family", "s": 3, "y": _gs.season_year, "rel": "brother"}
	var asked := 0
	for k in 60:
		_gs.career_seed = 7000 + k
		_gs.trade_requests = {}
		_gs._collect_mate_requests()
		asked += int(_gs.trade_requests.has(_id(got[0])))
	_check(asked == 0, "he asks for nothing else while he waits for your answer")
	_gs.trade_requests = {}


func _test_quiet_after() -> void:
	_season_over()
	var men := _mine()
	_feud(men[4], men[5])
	_gs.feuds["last"] = {CLUB: _gs.season_year - 1}
	_check(_f.coming_to_a_head(_gs, CLUB).is_empty(), "never two in a row at a club")
	_gs.feuds["last"] = {CLUB: _gs.season_year - _f.QUIET}
	_check(_f.coming_to_a_head(_gs, CLUB).size() == 2, "but it can happen again")


func _test_save() -> void:
	var got := _head()
	var words := str(got[2]["text"])
	_check(_gs.save_career() and _gs.load_career(), "the career saves and loads")
	var c: Dictionary = _f.waiting(_gs)
	_check(str(c.get("text", "")) == words, "the card still waits")
	_f.answer(_gs, _choice(c, "promise"))
	_gs.save_career()
	_gs.load_career()
	_check(_f.promise_line(_gs, _id(got[0])) != "" and _bonds.kind(_gs.bonds, _id(got[0]), _id(got[1])) == "feud", "and so do the promise and the feud")
	_gs.delete_saved_career()


func _test_old_save() -> void:
	var old := _start.duplicate(true)
	old.erase("feuds")
	_gs.reset()
	_check(_gs._restore_career(old), "a save from before this loads")
	_check(_gs.feuds.is_empty(), "with no feuds")
	ClubMoves.decline_letter(_gs)
	_gs.open_offseason()
	_check(_f.waiting(_gs).is_empty(), "and its off-season opens as it always did")
	_check(_gs.offseason_open(), "with trades open")


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
