extends RefCounted
## Brothers and best mates move clubs together (MateMoves.gd): who counts, who won't be traded without
## whom, who asks to follow and at what price, what it is worth to a free agent, and the save.
## Seeded by design: the career uses replay_seed 4242.

var _state: Node
var _db: Node
var _m
var _bonds
var _bens := "ESS"   # the club Ben McKay is at
var checks := 0
var failures: Array[String] = []


func run(tree: SceneTree) -> void:
	_state = tree.root.get_node("GameState")
	_state.autosave_enabled = false
	_state.save_path = "user://test_mates.save"
	_state.settings_path = "user://test_settings.cfg"
	_db = tree.root.get_node("GameDB")
	_m = load("res://scripts/state/MateMoves.gd")
	_bonds = load("res://scripts/sim/Bonds.gd")
	_state.replay_seed = 4242
	_state.reset()
	_state.start_season("COL", _db.club_list("COL"))
	_t("_test_who_counts")
	_t("_test_split_and_back")
	# The season is over (no match engine): the off-season opens on the real lists.
	_state.season.round_index = _state.season.fixture.size()
	_state.open_offseason()
	_state.trade_requests = {}
	_state.offseason_log = []
	# Rival clubs trade as the off-season opens, Ben McKay sometimes with them: go by the club he is at.
	for code in _state.season.lists:
		if (_state.season.lists[code] as Array).has(_named("Ben", "McKay")):
			_bens = str(code)
	_t("_test_wont_go")
	_t("_test_rivals_keep_them_together")
	_t("_test_brother_asks")
	_t("_test_mate_follows")
	_t("_test_full_price")
	_t("_test_free_agent")
	_t("_test_save")
	_state.delete_saved_career()
	_state.replay_seed = 0
	print(Ran.line("Mates", self))
	for f in failures:
		print("FAIL: ", f)


## A brother or twin counts, a cousin doesn't; one best mate each, the longest at full strength.
func _test_who_counts() -> void:
	var s: Dictionary = _bonds.ensure({})
	_bonds.form(s, "A", "B", "family", 3, 2027, "brother")
	_bonds.form(s, "A", "T", "family", 3, 2027, "twin brother")
	_bonds.form(s, "A", "C", "family", 3, 2027, "cousin")
	_bonds.form(s, "A", "M", "mate", 2, 2020)
	_check(_m.brothers(s, "A") == ["B", "T"], "His brother and his twin count, his cousin doesn't")
	_check(_m.best_mate(s, "A") == "", "A close mate short of full strength is no best mate")
	_bonds.form(s, "A", "N", "mate", 3, 2026)
	_bonds.form(s, "A", "O", "mate", 3, 2024)
	_check(_m.best_mate(s, "A") == "O", "His best mate is the one he has had longest")
	_check(_m.word(s, "A", "T") == "twin brother" and _m.word(s, "A", "B") == "brother" and _m.word(s, "A", "O") == "best mate",
			"Each is called what he is")
	var real := _named("Josh", "Daicos")
	_check(_m.brothers(_state.bonds, str(real["id"])) == [str(_named("Nick", "Daicos")["id"])], "The real Daicos brothers are tied")


## Split by a move, best mates stay best mates while the tie lasts; back together they are as they were.
func _test_split_and_back() -> void:
	var s: Dictionary = _bonds.ensure({})
	_bonds.form(s, "A", "M", "mate", 3, 2026)
	s["year"] = 2026
	var a := {"id": "A", "age": 25.0, "role": "MID"}
	var m := {"id": "M", "age": 25.0, "role": "FWD"}
	var saved = _bonds._cfg
	_bonds._cfg = {"per_player_cap": 4, "kinds": {}}
	_bonds.refresh(s, {"COL": [a], "ESS": [m]}, 2027, 1)
	_check(int(_bonds.of(s, "A")["M"]["s"]) == 2 and _m.best_mate(s, "A") == "M" and _m.best_mate(s, "M") == "A",
			"A season apart the tie fades, and they are still best mates")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(s))
	_check(_m.best_mate(kept, "A") == "M", "And after a save")
	_bonds.refresh(s, {"COL": [a, m], "ESS": []}, 2028, 1)
	_check(int(_bonds.of(s, "A")["M"]["s"]) == 3 and int(_bonds.of(s, "M")["A"]["s"]) == 3 and not _bonds.of(s, "A")["M"].has("was"),
			"Back at one club they are as close as they were")
	_bonds.refresh(s, {"COL": [a], "ESS": [m]}, 2031, 1)
	_check(_m.best_mate(s, "A") == "", "Three seasons apart and it is over")
	_bonds._cfg = saved


## One of the best 23 isn't traded without his brother; both together, a man who has asked out, and one
## who isn't getting a game all can be.
func _test_wont_go() -> void:
	var josh := _named("Josh", "Daicos")
	var nick := _named("Nick", "Daicos")
	var pick := str(_state.club_picks("CAR")[0]["id"])
	var v: Dictionary = _state.evaluate_trade("CAR", [str(josh["id"])], [pick])
	_check(not bool(v["ok"]) and str(v["code"]) == "trade_wont_split"
			and str(v["reason"]) == "Josh Daicos won't leave Collingwood unless his brother, Nick Daicos, goes with him.", "Ours says so (%s)" % str(v))
	_check(str(_state.evaluate_trade("CAR", [str(josh["id"]), str(nick["id"])], [pick])["code"]) != "trade_wont_split",
			"A deal for both is weighed like any other")
	_check(_m.holds_tag(_state, josh) == "He won't leave without his brother, Nick Daicos.", "His row on the trade page says it first")
	_state.trade_requests[str(josh["id"])] = {"club": "COL", "why": "home", "to": ["CAR"]}
	_check(_m.wont_split(_state, [josh]) == "" and _m.holds_tag(_state, josh) == "", "A man who has asked to leave goes alone")
	_state.trade_requests = {}
	# Theirs, the same rule.
	var jack := _named("Jack", "Henry")
	v = _state.evaluate_trade("GEE", [str(_state.club_picks("COL")[0]["id"])], [str(jack["id"])])
	_check(str(v["code"]) == "trade_wont_split", "And a rival's man (%s)" % str(v))
	_check(_state.ask_price("GEE", str(jack["id"]))["line"] == "Jack Henry won't leave Geelong unless his brother, Oliver Henry, goes with him.", "Asking his price says why")
	# The trade table: told at once, and the one listing he gets isn't spent.
	var r: Dictionary = _state.put_on_trade_table(str(josh["id"]))
	_check(not bool(r["ok"]) and str(r["reason"]).begins_with("Josh Daicos won't leave") and not _state.trade_table.has(str(josh["id"])),
			"The trade table says no at once")
	_check(_state.ask_around(str(josh["id"])).all(func(row): return str(row["kind"]) == "no" and str(row["line"]).contains("unless his brother, Nick Daicos, goes with him")),
			"Asking around gets the same answer")
	# Every club: only its best 23, only for a man on the same list, and a best mate about one time in three.
	var mates := 0
	var dug := 0
	for code in _state.season.lists:
		var held: Dictionary = _state.mates_held(str(code))
		var side := TradeValue.side_of(_state.season.lists[code])
		var ids := ((side["ground"] as Array) + (side["bench"] as Array)).map(func(q): return str(q["id"]))
		for id in held:
			_check(ids.has(str(id)), "Only one of a club's best 23 digs in")
			for o in held[id]:
				_check(str(_state._player_now(str(o))["club"]) == str(code), "Over a man on the same list")
		for id in ids:
			var mate: String = _m.best_mate(_state.bonds, id)
			if mate != "" and str(_state._player_now(mate).get("club", "")) == str(code):
				for y in 30:
					_state.season_year += 1
					mates += 1
					dug += 1 if _m._roll(_state, id, "stays with " + mate) < _m.MATE_HOLDS else 0
				_state.season_year -= 30
	_check(mates > 300 and absf(float(dug) / float(mates) - _m.MATE_HOLDS) < 0.06, "A best mate digs in about one time in three (%d of %d)" % [dug, mates])


## No rival offers or goes after a man who won't go, and no package pays with one of a pair.
func _test_rivals_keep_them_together() -> void:
	var seen := 0
	_state._freeze_league(true)
	for code in _state.season.lists:
		var held: Dictionary = _state.mates_held(str(code))
		for id in held:
			for buyer in _state.season.lists:
				if buyer != code:
					_check(not _state._trade_pool(str(buyer), str(code)).any(func(q): return str(q["id"]) == str(id)), "He isn't on the market")
		if held.is_empty():
			continue
		for b in _state._bids(str(code), INF, {}):
			for a in b[0]:
				if held.has(str(a["id"])):
					seen += 1
					_check((held[str(a["id"])] as Array).all(func(o): return (b[0] as Array).any(func(x): return str(x["id"]) == str(o))),
							"A package takes both or neither")
	_state._freeze_league(false)
	# A pair at the end of a list: a package can hold both of them, never one.
	var in_side := {}
	var side := TradeValue.side_of(_state.season.lists["CAR"])
	for q in (side["ground"] as Array) + (side["bench"] as Array):
		in_side[str(q["id"])] = true
	var pairs: Array = _state._bids("CAR", INF, {}).map(func(b): return b[0]).filter(func(b): return b.size() == 2 \
			and b.all(func(a): return in_side.has(str(a["id"])) and _bonds.of(_state.bonds, str(a["id"])).is_empty()))
	_check(not pairs.is_empty(), "Carlton would part with two of its best 23")
	var one: Dictionary = pairs[0][0]
	var two: Dictionary = pairs[0][1]
	var keep: Dictionary = _state.bonds.duplicate(true)
	_bonds.form(_state.bonds, str(one["id"]), str(two["id"]), "family", 3, 2027, "brother")
	_check(_state.mates_held("CAR").has(str(one["id"])), "The new pair is tied at once")
	var with := func(b, p): return (b[0] as Array).any(func(a): return str(a["id"]) == str(p["id"]))
	var bids: Array = _state._bids("CAR", INF, {})
	_check(bids.any(func(b): return with.call(b, one) and with.call(b, two)), "Both can be part of what a club pays")
	_check(not bids.any(func(b): return with.call(b, one) != with.call(b, two)), "One of them can't")
	_state.bonds = keep


## A man whose brother plays elsewhere asks for that one club, now and then, only if it would play him.
func _test_brother_asks() -> void:
	var ben := _named("Ben", "McKay")
	var harry := _named("Harry", "McKay")
	ben["contract_years"] = 3
	harry["contract_years"] = 3
	var bars := _bars()
	var asked := 0
	var seed0: int = _state.career_seed
	for n in 200:
		_state.career_seed = 1000 + n
		if not _m._ask(_state, ben, _bens, _men(), bars).is_empty():
			asked += 1
	_state.career_seed = seed0
	_check(TradeValue.fit(ben, bars["CAR"]) >= _m.GETS_A_GAME, "Ben McKay would get a game at Carlton")
	_check(absf(float(asked) / 200.0 - _m.BROTHER_ASKS) < 0.1, "He asks about as often as set (%d of 200)" % asked)
	var ask := _ask_somehow(ben, _bens, bars)
	_check(str(ask["why"]) == "brother" and ask["to"] == ["CAR"], "For Carlton alone (%s)" % str(ask))
	_state.trade_requests[str(ben["id"])] = ask
	_check(_state.trade_request_line(str(ben["id"])) == "Ben McKay (%s) has asked for a trade to Carlton so he can play with his twin brother, Harry McKay." % _db.club_name(_bens),
			"The news says it (%s)" % _state.trade_request_line(str(ben["id"])))
	_check(_ask_somehow(harry, "CAR", bars).is_empty(), "Only one of a pair asks")
	_state.trade_requests = {}
	harry["contract_years"] = 1
	_check(_ask_somehow(ben, _bens, bars).is_empty(), "Nobody follows a man who is out of contract himself")
	harry["contract_years"] = 3
	ben["contract_years"] = 1
	_check(_ask_somehow(ben, _bens, bars).is_empty(), "A man out of contract goes to the market, not the trade table")
	ben["contract_years"] = 3
	var high := bars.duplicate(true)
	for k in high["CAR"]:
		high["CAR"][k] = 99
	_check(_ask_somehow(ben, _bens, high).is_empty(), "He doesn't ask for a club that wouldn't play him")


## The season after best mates are split, the one left behind may follow; the one who went never asks to come back.
func _test_mate_follows() -> void:
	var keep: Dictionary = _state.bonds.duplicate(true)
	var facts: Dictionary = _state.career_facts.duplicate(true)
	var stays: Dictionary = {}
	for p in _state.season.lists["COL"]:
		if float(p["age"]) >= 22.0 and float(p["age"]) < 29.0 and _m.brothers(_state.bonds, str(p["id"])).is_empty() \
				and (stays.is_empty() or int(Rating.ovr(p)) > int(Rating.ovr(stays))):
			stays = p
	var went: Dictionary = _state.season.lists["FRE"].filter(func(q): return float(q["age"]) < 29.0 and float(q["age"]) > 21.0)[0]
	stays["contract_years"] = 3
	went["contract_years"] = 3
	for q in [stays, went]:
		for o in _bonds.of(_state.bonds, str(q["id"])).keys():
			_bonds.sever(_state.bonds, str(q["id"]), str(o))
	_bonds.form(_state.bonds, str(stays["id"]), str(went["id"]), "mate", 2, 2024)
	for pair in [[stays, went], [went, stays]]:
		_state.bonds["by"][str(pair[0]["id"])][str(pair[1]["id"])]["was"] = 3
	var bars := _bars()
	_check(_ask_somehow(stays, "COL", bars).is_empty(), "With no split on record nobody follows")
	var year: int = _state.season_year
	var how := {"traded": "You traded %s to Fremantle last year.", "delisted": "You delisted %s last year.",
			"free_agent": "%s left Collingwood last year."}
	for h in how:
		_state.career_facts = facts.duplicate(true)
		Departures.add(_state.career_facts, str(went["id"]), year - 1, "", "COL", h, "FRE", {})
		var ask := _ask_somehow(stays, "COL", bars)
		_check(str(ask.get("why", "")) == "mate" and ask["to"] == ["FRE"], "He asks to follow him (%s)" % h)
		_state.trade_requests[str(stays["id"])] = ask
		var line: String = _state.trade_request_line(str(stays["id"]))
		_check(line == "%s (Collingwood) has asked for a trade to Fremantle so he can play with his best mate, %s. " % [
				_db.player_display_name(stays), _db.player_display_name(went)] + how[h] % _db.player_display_name(went),
				"The line says how he went (%s)" % line)
		_check(_state.request_stay_chance(str(stays["id"])) == roundi(_state.opinion_of_you(str(stays["id"])) * 0.5),
				"You get one try to talk him round, at half his opinion of you")
		_state.trade_requests = {}
	_check(_ask_somehow(went, "FRE", bars).is_empty(), "The man who went doesn't ask to come back")
	_state.season_year += 1
	_check(_ask_somehow(stays, "COL", bars).is_empty(), "It is the season after, or never")
	_state.season_year -= 1
	_state.bonds = keep
	_state.career_facts = facts


## He costs what he cost before he asked: no 60% for a man who isn't unhappy.
func _test_full_price() -> void:
	var ben := _named("Ben", "McKay")
	var id := str(ben["id"])
	# Something of ours the two lists and caps can take, so his club gets as far as weighing him.
	var give := []
	for p in _state.my_list:
		if _state.evaluate_trade(_bens, [str(p["id"])], [id]).has("out"):
			give = [str(p["id"])]
			break
	var before := float(_state.evaluate_trade(_bens, give, [id]).get("out", -1.0))
	var out := {}
	for why in ["brother", "mate", "games"]:
		_state.trade_requests = {id: {"club": _bens, "why": why, "to": ["COL"], "who": str(_named("Harry", "McKay")["id"])}}
		out[why] = float(_state.evaluate_trade(_bens, give, [id]).get("out", -2.0))
	_state.trade_requests = {}
	_check(before > 0.0 and is_equal_approx(out["brother"], before) and is_equal_approx(out["mate"], before),
			"His club counts him in full (%.3f, %.3f, %.3f)" % [before, out["brother"], out["mate"]])
	_check(out["games"] < before, "A man who wants a game still goes for less")
	_check(TradeRequests.kept({id: true}, id) == TradeRequests.KEEP and TradeRequests.kept({id: 1.0}, id) == 1.0 and TradeRequests.kept({}, id) == 1.0,
			"The share his club asks")
	# The price list too: a star who only wants to join his brother isn't cheaper than one who doesn't.
	var star := {"id": "S", "age": 25.0, "role": "MID", "name": "S", "potential": 84}
	star["attr"] = _named("Josh", "Daicos")["attr"]
	star["role"] = _named("Josh", "Daicos")["role"]
	var pay := [ben]
	_check(TradePrice.refuses([star], pay, {}, {"S": 1.0}) == TradePrice.refuses([star], pay, {}, {}), "Nor on the price list")


## A free agent counts his brother's club about $120k a season more, his best mate's about $60k, yours included.
func _test_free_agent() -> void:
	var ben := _named("Ben", "McKay")
	var id := str(ben["id"])
	var harry := _named("Harry", "McKay")
	(_state.season.lists[_bens] as Array).erase(ben)
	_state.free_agents.append(ben)
	ben.erase("offers")
	var terms := {"salary": 600000, "years": 3}
	_state._add_offer(ben, "CAR", terms, "ground", 0.5)
	_state._add_offer(ben, "GEE", {"salary": 675000, "years": 3}, "ground", 0.5)
	var car: Dictionary = _state._offer_of(ben, "CAR")
	var gee: Dictionary = _state._offer_of(ben, "GEE")
	for o in [car, gee]:
		o.erase("amb")
	_check(float(car.get("tie", 0.0)) == 1.0 and str(car["tie_with"]) == "twin brother, Harry McKay" and not gee.has("tie"), "Carlton's offer has his twin in it")
	var bare := car.duplicate()
	bare.erase("tie")
	_check(absi(Contracts.worth_to_him(ben, car) - Contracts.worth_to_him(ben, bare) - 120000) <= 10000, "Worth about $120k a season")
	_check(Contracts.best_offer(ben, [car, gee]) == car and Contracts.best_offer(ben, [bare, gee]) == gee, "It can win him for less money")
	_check(str(Contracts.prefers_why(ben, car, gee)[1]) == "fa_tie" and Contracts.offer_view(ben, car, gee, "Carlton") == "His twin brother, Harry McKay, plays for Carlton.",
			"And he says so")
	_check(AiReasons.line("fa_tie", {"player": "Ben McKay", "club": "Carlton", "with": str(car["tie_with"])}) == "Ben McKay chose Carlton so he could play with his twin brother, Harry McKay.", "So does the wrap")
	_state.fa_lost = [{"id": str(ben["id"]), "name": "Ben McKay", "club": "CAR", "code": "fa_tie", "with": str(car["tie_with"])}]
	_check(str(_state.fa_lost_lines()[0]["text"]).ends_with("with his twin brother, Harry McKay."), "The wrap's list names him")
	_state.fa_lost = []
	var facts: Array = _m.pull_facts(_state, ben)
	_check(facts.size() >= 1 and str(facts[0][0]).begins_with("Ben McKay would take $") \
			and str(facts[0][0]).ends_with(" less a season to play with his twin brother, Harry McKay, at Carlton.") and absi(int(facts[0][1]) - 120000) <= 10000, "The talks show it (%s)" % str(facts))
	# Our own offer, for a man whose best mate is with us.
	var keep: Dictionary = _state.bonds.duplicate(true)
	var ours: Dictionary = _state.my_list[0]
	var plain: int = _state.fa_offer_worth(id, 600000, 3)
	for o in _bonds.of(_state.bonds, id).keys():
		if str(_bonds.of(_state.bonds, id)[o]["k"]) != "family":
			_bonds.sever(_state.bonds, id, str(o))
	_bonds.form(_state.bonds, id, str(ours["id"]), "mate", 3, 2027)
	_check(absi(_state.fa_offer_worth(id, 600000, 3) - plain - 60000) <= 10000, "His best mate at our club is worth about $60k to him")
	_state.bonds = keep
	_check(not harry.is_empty(), "Harry McKay is at Carlton")
	_state.free_agents.erase(ben)
	ben.erase("offers")
	(_state.season.lists[_bens] as Array).append(ben)


## A request and a tie's old strength come back from a save, and the answers with them.
func _test_save() -> void:
	var ben := _named("Ben", "McKay")
	var id := str(ben["id"])
	_state.trade_requests = {id: _ask_somehow(ben, _bens, _bars())}
	var line: String = _state.trade_request_line(id)
	var held := JSON.stringify(_state.mates_held("COL"))
	_check(_state.save_career() and _state.load_career(), "The career saves and loads")
	_check(line != "" and _state.trade_request_line(id) == line, "The request reads the same")
	_check(JSON.stringify(_state.mates_held("COL")) == held and held.length() > 2, "And the same men won't go")


func _named(first: String, last: String) -> Dictionary:
	for code in _state.season.lists:
		for p in _state.season.lists[code]:
			if _db.player_display_name(p) == "%s %s" % [first, last]:
				return p
	for p in _state.free_agents:
		if _db.player_display_name(p) == "%s %s" % [first, last]:
			return p
	_check(false, "%s %s is in the league" % [first, last])
	return {}


func _men() -> Dictionary:
	var out := {}
	for code in _state.season.lists:
		for p in _state.season.lists[code]:
			out[str(p["id"])] = p
	return out


func _bars() -> Dictionary:
	var out := {}
	for code in _state.season.lists:
		out[str(code)] = TradeValue.selection_bars(_state.season.lists[code])
	return out


## His request in the first of 60 careers whose roll has him ask, {} when none does.
func _ask_somehow(p: Dictionary, club: String, bars: Dictionary) -> Dictionary:
	var keep: int = _state.career_seed
	var out := {}
	for n in 60:
		_state.career_seed = 5000 + n
		out = _m._ask(_state, p, club, _men(), bars)
		if not out.is_empty():
			break
	_state.career_seed = keep
	return out


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
