extends SceneTree
## godot --headless --path . --script tests/run_raids_tests.gd
## Going after a club's players when they give up on their coach (Raids.gd, director
## 2026-12-31): who can be got at, the two ways and their costs, the best offer when he
## names other clubs, a rival's raid on you, the price, the save and the trade page.
## The groups are staged: no season is played while there is no match engine (row 233).

const Ran := preload("res://tests/functions_ran.gd")
const S := preload("res://tests/screens/screen.gd")
const Tap := preload("res://tests/tap.gd")
const SUITE_SEED := 2027
const ME := "GEE"
const THEM := "SYD"

var _gs: Node
var _db: Node
var _raids: GDScript
var _ties: GDScript
var _requests: GDScript
var _opinion: GDScript
var _contracts: GDScript
var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _run() -> void:
	await process_frame
	_gs = root.get_node("GameState")
	_db = root.get_node("GameDB")
	_raids = load("res://scripts/state/Raids.gd")
	_ties = load("res://scripts/state/ClubTies.gd")
	_requests = load("res://scripts/sim/TradeRequests.gd")
	_opinion = load("res://scripts/sim/Opinion.gd")
	_contracts = load("res://scripts/sim/Contracts.gd")
	_gs.autosave_enabled = false
	_gs.save_path = "user://test_raids.save"
	_gs.settings_path = "user://test_raids.cfg"
	root.size = Vector2i(390, 844)
	_t("_test_who_can_be_got_at")
	_t("_test_what_counts")
	_t("_test_on_the_quiet")
	_t("_test_through_his_club")
	_t("_test_he_stays")
	_t("_test_no_cheaper")
	_t("_test_a_rival_raids_you")
	_t("_test_rivals_raid_each_other")
	_t("_test_rivals_raid_without_you")
	_t("_test_talked_round_is_settled")
	_t("_test_rivals_remember")
	_t("_test_without_a_group")
	_t("_test_save_and_old_save")
	_t("_test_rival_words")
	await _t("_test_trade_page")
	_gs.delete_saved_career()
	_gs.reset()
	print(Ran.line("Raids", self))
	quit(1 if not _failures.is_empty() else 0)


## A season at ME with its rounds over, not yet the off-season.
func _season() -> void:
	_gs.reset()
	_gs.replay_seed = SUITE_SEED
	_gs.career_seed = SUITE_SEED
	_gs.set_setting("seen_offseason_intro", true)
	_gs.start_season(ME, _db.club_list(ME))
	_gs.ensure_contracts()


## Six of `club`'s best 18, past their first deal, give up on their coach, and he breaks them up.
## Each is under contract for two more seasons. Their opinion of him is `opinion`.
func _stage(club: String, opinion := 0, how := "split", skip := 1) -> Array:
	var men := []
	for picked in load("res://scripts/sim/Ratings.gd").select_22(_gs.season.lists[club])["ground"]:
		var p: Dictionary = _gs._find_player(str(picked["id"]))  # select_22 hands back copies
		if float(p["age"]) > 30.0 or _requests.first_contract(p, _gs.season_year):
			continue
		if skip > 0:
			skip -= 1
			continue
		p["contract_years"] = 3
		men.append(p)
		if men.size() == 6:
			break
	var f := {"k": "senior", "members": men.map(func(p): return str(p["id"])), "leader": str(men[0]["id"]), "pressure": 80,
			"since": 1, "state": "ultimatum", "ult": 5, "refused": true}
	_gs.factions[club] = [f]
	_gs.faction_answer(club, f, how)
	for p in men:
		_gs.relations.erase(_opinion.player_key(str(p["id"])))
		_opinion.add_raw(_gs.relations, _opinion.player_key(str(p["id"])), "test", float(opinion - 50) if club != ME else -30.0,
				0.0, "selection", "Left out", _gs.season_year, "Round 1", club)
		if opinion < 10 and club != ME:
			_opinion.add_raw(_gs.relations, _opinion.player_key(str(p["id"])), "test2", -30.0, 0.0, "selection", "Left out", _gs.season_year, "Round 2", club)
	return men


func _open() -> void:
	_gs.season.round_index = _gs.season.fixture.size()
	_gs.open_offseason()


func _ids(men: Array) -> Array:
	return men.map(func(p): return str(p["id"]))


func _test_who_can_be_got_at() -> void:
	_season()
	var men := _stage(THEM)
	var g: Dictionary = _raids.group(_gs, THEM)
	_check(_ids(men) == g["ids"] and str(g["leader"]) == str(men[0]["id"]) and not bool(g["you"]), "The group is kept when it breaks up")
	_check(_raids.open(_gs).is_empty(), "Nobody can be rung before trades open")
	men[1]["contract_years"] = 1
	men[2]["drafted_year"] = _gs.season_year - 1
	(men[2]["career"] as Dictionary)["stints"] = []
	_open()
	var got := _ids(_raids.men(_gs, THEM))
	_check(_raids.open(_gs) == [THEM], "One club to go after (%s)" % str(_raids.open(_gs)))
	_check(not got.has(str(men[0]["id"])), "Never the leader: every club knows about him")
	_check(not got.has(str(men[1]["id"])), "Not a man who was out of contract (%d, %s)" % [int(men[1]["contract_years"]), str(men[1].get("resigned"))])
	_check(not got.has(str(men[2]["id"])), "nor a kid on his first deal")
	_check(got.has(str(men[3]["id"])) or _gs.trade_requests.has(str(men[3]["id"])) or _gs._traded_this_year().has(str(men[3]["id"])),
			"One of the others can be got at")
	var said: String = _raids.pitch(_gs, THEM)
	_check(said.contains("Sydney") and said.contains("A group of senior players"), "Your list manager says who (%s)" % said)
	_check(not bool(_raids.go(_gs, THEM, str(men[0]["id"]), "quiet")["ok"]) and _raids.yours(_gs).is_empty(), "Ringing the leader does nothing")


func _test_what_counts() -> void:
	_season()
	var side: Array = load("res://scripts/sim/Ratings.gd").select_22(_gs.season.lists[THEM])["ground"]
	var on := _ids(side)
	var off: Array = _ids(_gs.season.lists[THEM]).filter(func(i): return not on.has(i))
	var f := {"k": "senior", "members": off.slice(0, 4), "leader": off[0], "state": "ultimatum"}
	_raids.note(_gs, THEM, f)
	_check((_raids.group(_gs, THEM)["ids"] as Array) == off.slice(0, 4), "Senior men who aren't in the side count as well")
	_gs.raids = {}
	f["k"] = "broken_word"
	_check(_raids.turned(f), "So do men he broke his word to")
	f["k"] = "fringe"
	_raids.note(_gs, THEM, f)
	_check(not _raids.turned(f) and _raids.group(_gs, THEM).is_empty(), "Men who only want a game haven't turned on him")
	var factions: GDScript = load("res://scripts/sim/Factions.gd")
	var warns := func(turned: bool) -> bool:
		return factions.effect_parts("split", 5, true, turned).any(func(x): return str(x[1]).contains("Another club could try to trade"))
	_check(warns.call(true) and not warns.call(false), "The card that breaks yours up says what it can cost, only when it can")


func _test_on_the_quiet() -> void:
	_season()
	_stage(THEM)
	_open()
	var p: Dictionary = _raids.gettable(_gs, THEM)[-1]   # not their best man, whom we may have nothing for
	var id := str(p["id"])
	_check(_raids.stay_chance(_gs, p) == 0, "A man who can't stand his coach won't be talked round (%d%%)" % _raids.stay_chance(_gs, p))
	_gs.trade_offers.append({"club": THEM, "give": [str(_gs.season.lists[THEM][0]["id"])], "take": [str(_gs.my_list[0]["id"])], "status": "open"})
	var r: Dictionary = _raids.go(_gs, THEM, id, "quiet")
	_check(bool(r["ok"]) and not bool(r["stays"]), "He wants out (%s)" % str(r["reason"]))
	_check(_gs.trade_requests[id]["to"] == [ME], "He asks to come to you and nobody else")
	_check(str(_gs.trade_offers[-1]["status"]) == "withdrawn", "His club's offers to you are off")
	_check(_raids.open(_gs).is_empty(), "One raid an off-season")
	_check(_ties.band(_gs, THEM, _ties.YOU) == "sour", "His club likes you less")
	var other := str(_gs.season.lists[THEM].filter(func(q): return str(q["id"]) != id and not _gs.retiring_now(q) and not _gs.trade_requests.has(str(q["id"])))[0]["id"])
	var mine: Array = [str(_gs.my_list.filter(func(q): return not _gs.retiring_now(q) and not _gs.trade_requests.has(str(q["id"])))[0]["id"])]
	_check(str(_gs.evaluate_trade(THEM, mine, [other])["code"]) == "trade_shut", "His club won't deal for anyone else")
	_check(str(_gs.evaluate_trade(THEM, mine, [id, other])["code"]) == "trade_shut", "nor put another man in with him")
	_check(str(_gs.evaluate_trade(THEM, mine, [id])["code"]) != "trade_shut", "He himself is still for sale")
	_check(str(_gs.evaluate_trade("CAR", mine, [str(_gs.season.lists["CAR"][0]["id"])]).get("code", "")) != "trade_shut", "Other clubs still deal")
	var price: Dictionary = _gs.ask_price(THEM, id)
	_check(bool(price["ok"]), "His club names a price for him (%s)" % str(price["line"]))
	if bool(price["ok"]):
		var done: Dictionary = _gs.make_trade(THEM, price["mine"], [id])
		_check(bool(done["ok"]) and _ids(_gs.my_list).has(id), "The deal is done (%s)" % str(done["reason"]))
		_check(bool(_raids.last_call(_gs, THEM)["got"]), "They remember that you got him")
		_check(_ties.band(_gs, THEM, _ties.YOU) == "sour" and _ties.marks(_gs, THEM, _ties.YOU).size() == 1, "and his club is no happier for the deal")
		_check(str(_gs.evaluate_trade(THEM, [str(_gs.my_list.filter(func(q): return not _gs.retiring_now(q) and str(q["id"]) != id and not _gs.trade_requests.has(str(q["id"])))[0]["id"])], [other])["code"]) == "trade_shut",
				"and are still shut to you after it")
	_gs.season_year += 1
	_check(not _raids.shut(_gs, THEM), "By the next off-season they deal again")
	_gs.season_year -= 1


func _test_through_his_club() -> void:
	var beaten := 0
	var closed := 0
	for at in 3:
		_season()
		_stage(THEM, 0, "broken")
		_open()
		if _raids.gettable(_gs, THEM).size() <= at or beaten > 0:
			continue
		var id := str(_raids.gettable(_gs, THEM)[-1 - at]["id"])
		var r: Dictionary = _raids.go(_gs, THEM, id, "front")
		var to: Array = _gs.trade_requests[id]["to"]
		_check(to.size() == 3 and to[0] == ME and not to.has(THEM), "He names you and two others (%s)" % str(to))
		_check(not _raids.shut(_gs, THEM), "No hard feelings: his club still deals with you")
		var bid: Dictionary = _raids.rival_bid(_gs)
		if bid.is_empty():
			_check(str(r["reason"]).contains("No other club"), "With no other offer you are told so (%s)" % str(r["reason"]))
			continue
		_check(str(r["reason"]).contains(_db.club_name(str(bid["club"]))), "You are told the offer to beat (%s)" % str(r["reason"]))
		var v := {"ok": true, "in": float(bid["gain"]) + 1.0, "out": 1.01}
		_check(_raids.outbid(_gs, THEM, [id], v) != "", "Less than their offer is turned down")
		v["in"] += 0.1
		_check(_raids.outbid(_gs, THEM, [id], v) == "", "More is not")
		beaten += 1
		_raids.close(_gs)
		closed += 1 if _ids(_gs.season.lists[str(bid["club"])]).has(id) else 0
	_check(beaten > 0 and closed == beaten, "Left alone, he goes to the best of the others when trades close (%d of %d)" % [closed, beaten])


func _test_he_stays() -> void:
	for how in ["quiet", "front"]:
		_season()
		_stage(THEM)
		_open()
		var p: Dictionary = _raids.gettable(_gs, THEM)[0]
		var id := str(p["id"])
		_gs.relations.erase(_opinion.player_key(id))
		for i in 2:
			_opinion.add_raw(_gs.relations, _opinion.player_key(id), "up%d" % i, 30.0, 0.0, "praise", "Backed", _gs.season_year, "Round 1", THEM)
		var r: Dictionary = _raids.go(_gs, THEM, id, how)
		_check(bool(r["stays"]) and not _gs.trade_requests.has(id), "His coach talks him round (%s)" % str(r["reason"]))
		_check(_raids.shut(_gs, THEM) == (how == "quiet"), "His club is shut to you only if you rang behind its back (%s)" % how)
		_check(_ties.band(_gs, THEM, _ties.YOU) == ("sour" if how == "quiet" else ""), "and only then likes you less")
		_check(_raids.open(_gs).is_empty(), "That was your one for the off-season")
		_check(_raids.last_call(_gs, THEM).is_empty() == (how == "front"), "and only a quiet call is remembered")


func _test_no_cheaper() -> void:
	_season()
	_stage(THEM)
	_open()
	var id := str(_raids.gettable(_gs, THEM)[0]["id"])
	var mine: Array = [str(_gs.my_list.filter(func(q): return not _gs.retiring_now(q) and not _gs.trade_requests.has(str(q["id"])))[0]["id"])]
	var before: Dictionary = _gs.evaluate_trade(THEM, mine, [id])
	_raids.go(_gs, THEM, id, "quiet")
	var raided: Dictionary = _gs.evaluate_trade(THEM, mine, [id])
	_gs.raids = {}
	_gs.trade_requests[id] = {"why": "unsettled", "to": [ME], "club": THEM}
	var asked: Dictionary = _gs.evaluate_trade(THEM, mine, [id])
	_check(before.has("out") and is_equal_approx(float(raided["out"]), float(asked["out"])) and str(raided["code"]) == str(asked["code"]),
			"A man you raid costs what any man who asks out costs (%s, %s)" % [str(raided.get("out")), str(asked.get("out"))])


func _test_a_rival_raids_you() -> void:
	_season()
	var men := _stage(ME)
	_open()
	var r: Dictionary = _raids.theirs(_gs)
	_check(not r.is_empty(), "A group gives up on you and a rival rings one of them")
	if r.is_empty():
		return
	var id := str(r["id"])
	_check(_ids(men).has(id) and id != str(men[0]["id"]), "He is one of the group, not its leader")
	_check(_gs.trade_requests[id]["to"] == [str(r["club"])], "He asks to go there and nowhere else")
	_check(_gs.trade_offers.any(func(o): return str(o["club"]) == str(r["club"]) and (o["take"] as Array).has(id)), "Their offer is on the table")
	_check(_gs.can_ask_to_stay(id), "You get your one try to keep him")
	_check(_gs.my_trade_requests().has(id) and _gs.news.any(func(n): return str(n["text"]).contains("now he has asked to be traded to")), "You hear about it")
	var first := str(r["club"])
	# The clubs you rang behind go first.
	var back := 0
	for club in ["SYD", "CAR", "ESS", "ADE", "MEL", "COL"]:
		if club == first:
			continue
		_season()
		_gs.raids["past"] = [{"y": _gs.season_year - 1, "by": ME, "club": club, "id": "x", "name": "Tom Papley", "got": true}]
		_stage(ME)
		_open()
		r = _raids.theirs(_gs)
		if str(r.get("club", "")) == club:
			back += 1
			var said: String = _raids.on_you_line(_gs, _gs._find_player(str(r["id"])))
			_check(bool(r["back"]) and said.contains("you pinched Tom Papley from them in %d" % (_gs.season_year - 1)), "They say why (%s)" % said)
			break
	_check(back > 0, "A club you raided gets in first")
	# A man you marked untouchable, and a group that gave up on the coach before you.
	_season()
	men = _stage(ME)
	for p in men:
		_gs.untouchable[str(p["id"])] = true
	_open()
	_check(_raids.theirs(_gs).is_empty(), "Nobody rings a man you marked untouchable")
	_season()
	_stage(ME)
	_gs.raids["groups"][ME]["you"] = false
	_open()
	_check(_raids.theirs(_gs).is_empty(), "The last coach's mess is not yours")


func _test_rivals_raid_each_other() -> void:
	_season()
	var groups := {THEM: _stage(THEM), "CAR": _stage("CAR"), "ESS": _stage("ESS", 100)}
	_open()
	_check(_raids.between(_gs).is_empty(), "No rival rings anyone while you can")
	for club in groups:
		var left: Array = groups[club].filter(func(p): return _raids._held(_gs)["ids"].has(str(p["id"])))
		_check(_raids.open(_gs).has(club) and left.size() >= 3 and left.all(func(p): return _gs.season.lists[club].has(p)),
				"The men you could ring are all still at %s (%d)" % [club, left.size()])
		_check(_gs._trade_ban_breaks("GCS", club, [], [left[0]]), "No rival trades for him before you've had your chance")
		_check(not _gs._trade_ban_breaks(ME, club, [], [left[0]]), "but you can")
	_check(_gs.save_career() and _gs.load_career() and not _raids._held(_gs).is_empty(), "A save keeps them waiting")
	var dealt: int = _gs.offseason_log.size()
	_gs._close_free_agency()
	_check(_raids._held(_gs).is_empty(), "Trades close, and they have waited long enough")
	var raids: Array = _raids.between(_gs)
	_check(raids.size() >= 2, "Rivals ring each other's players (%d raids)" % raids.size())
	var rang := {}
	var rung := {}
	for e in raids:
		var by := str(e["by"])
		var club := str(e["club"])
		var id := str(e["id"])
		_check(float(_ties.stance(_gs, club, by)["ask"]) > 0.0, "His club likes that coach less (%s, %s)" % [by, club])
		_check(by != ME and club != ME and by != club and not rang.has(by) and not rung.has(club), "A club rings once and is rung once, and neither is you (%s, %s)" % [by, club])
		rang[by] = true
		rung[club] = true
		_check(_ids(groups[club]).has(id) and id != str(groups[club][0]["id"]), "He is one of the group, not its leader")
		var line: String = _raids.between_line(_gs, e)
		_check(_gs.news.any(func(n): return str(n["text"]) == line), "It is in the news (%s)" % line)
		var asking: bool = _gs.trade_requests.has(id)
		var man: Dictionary = _gs._find_player(id)
		var other: Dictionary = _gs.season.lists[club].filter(func(p): return str(p["id"]) != id and not _gs.trade_requests.has(str(p["id"])))[0]
		_check(_gs._trade_ban_breaks(by, club, [], [other]) and _gs._trade_ban_breaks(club, by, [], [other]), "The two clubs don't trade for anyone else")
		if bool(e["got"]):
			_check(_gs.season.lists[by].any(func(p): return str(p["id"]) == id) and line.contains(" traded "), "He went to the club that rang him (%s)" % line)
		elif asking:
			_check(line.contains("couldn't agree on a trade"), "Trades have closed, and he is still there (%s)" % line)
			_check(_gs.trade_requests[id]["to"] == [by] and not _gs._trade_ban_breaks(by, club, [], [man]), "He asks to go there alone, and still can")
		else:
			_check(line.contains("into staying") and _gs._trade_ban_breaks("GCS" if by != "GCS" else "ADE", club, [], [man]), "Talked round, he stays (%s)" % line)
		for t in _gs.offseason_log.slice(dealt).filter(func(x): return str(x.get("kind", "")) == "ai_trade" and [x["club"], x["with"]].has(by) and [x["club"], x["with"]].has(club)):
			_check(t["in"] == [id], "No other trade between them (%s)" % str(t["text"]))
	_check(not raids.any(func(e): return str(e["club"]) == "ESS" and (bool(e["got"]) or _gs.trade_requests.has(str(e["id"])))), "A man who loves his coach is talked round")
	# With nobody for you to ring, they don't wait.
	_season()
	_stage(THEM)
	_gs.raids["yours"] = {"y": _gs.season_year, "by": ME, "club": "CAR", "id": "x", "how": "quiet"}
	_open()
	_check(_raids.between(_gs).size() == 1 and _raids._held(_gs).is_empty(), "With nobody for you to ring, they ring as trades open")


## You are coaching in a state league: your club isn't one of theirs, and they still raid each other.
func _test_rivals_raid_without_you() -> void:
	_season()
	for club in [THEM, "CAR"]:
		_stage(club)
	_gs.my_club = ""
	_raids.rivals(_gs)
	var raids: Array = _raids.between(_gs)
	_gs.my_club = ME
	_check(not raids.is_empty(), "Rivals ring each other's players with no club of yours in the league (%d raids)" % raids.size())


## He asked to go, his coach talked him into staying, and that is the end of it for the off-season.
func _test_talked_round_is_settled() -> void:
	_season()
	_stage(ME)
	_gs.offseason_year = _gs.season_year
	var men: Array = _raids.men(_gs, ME)
	_check(men.size() > 1, "(setup) some of the group can be rung (%d)" % men.size())
	if men.size() < 2:
		return
	var id := str(men[0]["id"])
	_gs.trade_requests[id] = {"why": "unsettled", "to": [THEM], "club": ME}
	_gs.relations.erase(_opinion.player_key(id))
	for i in 2:
		_opinion.add_raw(_gs.relations, _opinion.player_key(id), "up%d" % i, 30.0, 0.0, "praise", "Backed", _gs.season_year, "Round 1", ME)
	_check(_gs._ask_to_stay(id) and not _gs.trade_requests.has(id), "A man who loves his coach is talked round")
	var left := _ids(_raids.men(_gs, ME))
	_check(not left.has(id) and left.has(str(men[1]["id"])), "Nobody rings him again this off-season, only the others")
	_gs.season_year += 1
	_check(_raids._talked(_gs).is_empty(), "Next year is another year")
	_gs.season_year -= 1


func _test_rivals_remember() -> void:
	_season()
	_stage(THEM)
	_raids.rivals(_gs)
	var first := str(_raids.between(_gs)[0]["by"])
	var back := ""
	for club in ["CAR", "ADE", "MEL", "COL", "ESS"]:
		if club == first or back != "":
			continue
		_gs.trade_requests = {}
		_gs.raids["past"] = [{"y": _gs.season_year - 1, "by": THEM, "club": club, "id": "x", "name": "Tom Papley", "got": true, "rival": true}]
		_raids.rivals(_gs)
		var e: Dictionary = _raids.between(_gs)[0]
		if str(e["by"]) == club:
			back = club
			var said: String = _raids.between_line(_gs, e)
			_check(said.contains("are still angry that Sydney pinched Tom Papley from them in %d" % (_gs.season_year - 1)), "They say why (%s)" % said)
	_check(back != "", "A club that was rung behind goes first when its turn comes")
	_check(_raids.last_call(_gs, back).is_empty(), "It holds that against its rival, not against you")
	for i in range(60):
		_raids._remember(_gs, {"y": 1990 + i, "by": "CAR", "club": "ESS", "id": str(i), "rival": true}, "X")
	_raids._remember(_gs, {"y": 1980, "by": ME, "club": "ESS", "id": "mine"}, "Y")
	_raids._remember(_gs, {"y": 2060, "by": "CAR", "club": "ESS", "id": "z", "rival": true}, "Z")
	_check(_raids._past(_gs).size() == _raids.RIVALS_KEPT + 1 and str(_raids.last_call(_gs, "ESS")["id"]) == "mine", "The rivals' raids never crowd yours out")


func _test_without_a_group() -> void:
	_season()
	_open()
	_check(_raids.open(_gs).is_empty() and _raids.theirs(_gs).is_empty() and _raids.yours(_gs).is_empty(), "No group, no raid, either way")
	_check(not _gs.trade_requests.values().any(func(a): return a.has("raid")), "and nobody asks out over one")
	_check(_raids.between(_gs).is_empty(), "nor do the rivals ring each other")


func _test_save_and_old_save() -> void:
	_season()
	_stage(THEM)
	_open()
	var id := str(_raids.gettable(_gs, THEM)[0]["id"])
	_raids.go(_gs, THEM, id, "quiet")
	_check(_gs.save_career() and _gs.load_career(), "Saved and loaded")
	_check(_raids.shut(_gs, THEM) and str(_raids.yours(_gs)["id"]) == id and _raids.open(_gs).is_empty(), "The raid comes back as it was")
	_check(_gs.trade_requests[id]["to"] == [ME], "and so does his ask")
	var state: Dictionary = _gs._save_state()
	state.erase("raids")
	var problem: String = load("res://scripts/state/CareerSave.gd").field_problem(state)
	_check(problem == "", "A save from before raids reads (%s)" % problem)
	_gs._restore_career(state)
	_check(_gs.raids == {} and _raids.open(_gs).is_empty() and not _raids.shut(_gs, THEM), "with none in it")


func _test_rival_words() -> void:
	var factions: GDScript = load("res://scripts/sim/Factions.gd")
	for k in factions.kinds():
		var said: String = factions.news_line("Sydney", {"k": k, "state": "ultimatum"}, "split", "Sam Day")
		_check(said.contains("at Sydney have turned on their coach") and not said.contains(" you"), "The papers never call a rival's coach you (%s)" % said)


func _test_trade_page() -> void:
	_season()
	_stage(THEM)
	_open()
	var id := str(_raids.gettable(_gs, THEM)[0]["id"])
	var off: Node = load("res://scenes/OffseasonScene.tscn").instantiate()
	root.add_child(off)
	off.set("_tab", "trade")
	off.call("_build")
	for i in 6:
		await process_frame
	var tile: Button = off.find_child("TradeRaids", true, false)
	_check(tile != null, "The trade page says a rival's players want out")
	if tile != null:
		tile.pressed.emit()
		for i in 6:
			await process_frame
		var man: Button = off.find_child("RaidMan_" + id, true, false)
		_check(man != null and off.find_child("RaidWays_" + id, true, false) == null, "Each man is a row, the ways wait for a pick")
		if man != null:
			man.pressed.emit()
			for i in 6:
				await process_frame
			var ring: Button = off.find_child("Raid_quiet_" + id, true, false)
			_check(ring != null and off.find_child("Raid_front_" + id, true, false) != null, "Picked, he shows both ways")
			if ring != null:
				ring.pressed.emit()
				for i in 6:
					await process_frame
				_check(_raids.shut(_gs, THEM) and off.find_child("TradeRaids", true, false) == null, "One tap rings him, and the tile is gone")
				off.set("_trade_club", THEM)
				var says: Node = off.call("_partner_says")
				var view: Label = says.find_child("TradeClubView", true, false)
				_check(view != null and view.text.contains("without telling Sydney") and view.text.ends_with("Sydney are unhappy with you, and will want more from us than they would from another club."),
						"Their trade page says both (%s)" % (view.text if view != null else ""))
				says.free()
	off.queue_free()
	await process_frame
