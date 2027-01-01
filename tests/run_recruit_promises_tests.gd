extends SceneTree
## godot --headless --path . --script tests/run_recruit_promises_tests.gd
## What you promise a free agent to land him, and keeping it (RecruitPromises.gd,
## director 2026-12-31): the offer, the refusal it lifts, the record, each promise
## kept, broken and lapsed, the captaincy, the two cards, a rival's own promises and
## an older save. No match is played: a season's results are made up
## (tests/made_season.gd) and each round's sides are set by hand.
## Seeded by design: career and replay seed 21.

const Ran := preload("res://tests/functions_ran.gd")
const Made := preload("res://tests/made_season.gd")
const CLUB := "FRE"
const RIVAL := "CAR"

var _gs: Node
var _db: Node
var _rp: GDScript
var _pr: GDScript
var _op: GDScript
var _con: GDScript
var _cap: GDScript
var _deck: GDScript
var _engine: GDScript
var _stories: GDScript
var _undo: GDScript
var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_gs = root.get_node("GameState")
	_db = root.get_node("GameDB")
	_gs.autosave_enabled = false
	_gs.save_path = "user://test_recruit_promises.save"
	_gs.settings_path = "user://test_settings.cfg"
	_rp = load("res://scripts/sim/RecruitPromises.gd")
	_pr = load("res://scripts/sim/Promises.gd")
	_op = load("res://scripts/sim/Opinion.gd")
	_con = load("res://scripts/sim/Contracts.gd")
	_cap = load("res://scripts/sim/Captaincy.gd")
	_deck = load("res://scripts/sim/StoryDeck.gd")
	_engine = load("res://scripts/sim/StoryEngine.gd")
	_stories = load("res://scripts/state/ClubStories.gd")
	_undo = load("res://scripts/state/RecruitUndo.gd")
	_offseason()
	await _t("_test_offer")
	await _t("_test_refusal_lifted")
	await _t("_test_stays_on_the_table")
	await _t("_test_signed_and_undone")
	await _t("_test_let_go")
	await _t("_test_rival_pitch")
	await _t("_test_save")
	_season()
	await _t("_test_games")
	await _t("_test_position")
	await _t("_test_broken_costs")
	await _t("_test_half_word")
	await _t("_test_asks_out")
	await _t("_test_captain")
	await _t("_test_captain_card")
	await _t("_test_games_card")
	await _t("_test_rivals_keep_and_break")
	await _t("_test_coach_gone")
	await _t("_test_words")
	_gs.replay_seed = 0
	print(Ran.line("Recruit promises", self))
	for f in _failures:
		print("FAIL: ", f)
	quit(0 if _failures.is_empty() else 1)


func _t(test: String, args := []) -> Variant:
	if _gs.offseason_year != _gs.season_year:
		_gs.season.round_index = 0   # each test of the season starts before Round 1
	return await Ran.one(self, test, args)


func _check(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(message)


## Fremantle's first off-season, open, with room on the list and under the cap.
func _offseason() -> void:
	_gs.reset()
	_gs.replay_seed = 21
	_gs.career_seed = 21
	_gs.start_season(CLUB, _db.club_list(CLUB))
	var order: Array = (_gs.season.ladder as Dictionary).keys()
	order.sort()
	Made.finish(_gs, order)
	_gs._close_season_awards()
	load("res://scripts/state/ClubMoves.gd").decline_letter(_gs)
	_gs.open_offseason()
	_gs.my_list.sort_custom(func(a, b): return _ovr(a) > _ovr(b))
	while _gs.my_list.size() > 34:
		_gs.my_list.pop_back()
	for p in _gs.my_list:
		p["salary"] = int(int(p["salary"]) * 0.6)


## The next season, before Round 1.
func _season() -> void:
	_gs.note_coach_move("fa_bid", "x")   # you worked your list
	_gs.start_next_season()
	_gs.preseason = {}
	for code in _gs.season.lists:
		for p in _gs.season.lists[code]:
			p.erase("recruit_promise")


func _ovr(p: Dictionary) -> int:
	return int(load("res://scripts/sim/Rating.gd").ovr(p, 0))


## The free agents rivals chase, best first; `role` is what they would be here.
func _chased(role := "") -> Array:
	var out: Array = _gs.free_agents.filter(func(p): return not _rp.open_to(_gs, p, CLUB).is_empty() \
			and (role == "" or _gs.fa_role(p, CLUB) == role))
	out.sort_custom(func(a, b): return _ovr(a) > _ovr(b))
	return out


func _opinion_of(p: Dictionary) -> int:
	return _op.opinion(_op.value(_gs.relations, _op.player_key(str(p["id"]))))


## `p` signed on promise `k`, for this season, by `club`.
func _owe(p: Dictionary, k: String, club := CLUB) -> Dictionary:
	p["recruit_promise"] = {"k": k, "club": club, "y": _gs.season_year, "line": str(p["role"]), "mine": club == CLUB,
			"state": "open", "have": 0, "benched": 0, "moved": 0}
	_gs.relations.erase(_op.player_key(str(p["id"])))
	return p["recruit_promise"]


## One round for `club`: `p` in the side at `line` ("" for left out).
func _round(club: String, p: Dictionary, line: String, n: int, unfit := false) -> Array:
	_gs.season.round_index = n
	var row := [{"id": str(p["id"]), "role": line}] if line != "" else []
	return _rp.after_round(_gs, [{"home": club, "away": "nobody", "score": [80, 70], "roster": [row, []]}],
			{str(p["id"]): true} if unfit else {})


func _test_offer() -> void:
	var bare: Dictionary = _gs.free_agents[0].duplicate(true)
	bare["offers"] = []
	_check(_rp.open_to(_gs, bare, CLUB).is_empty(), "No rival's offer, no promise to make")
	var kid: Dictionary = _chased("depth")[0]
	_check(_rp.open_to(_gs, kid, CLUB) == ["games", "position"], "A man short of the Leadership is never promised the captaincy: %s" % [_rp.open_to(_gs, kid, CLUB)])
	var lead: Dictionary = _chased().filter(func(p): return _rp.can_captain(p))[0]
	_check(_rp.open_to(_gs, lead, CLUB).has("captain"), "A leader can be")
	var id := str(lead["id"])
	var none: int = _gs.fa_offer_worth(id, 700000, 2)
	for k in _rp.KINDS:
		var up: int = _gs.fa_offer_worth(id, 700000, 2, k) - none
		var want: int = _con.points_money(_rp.points(_gs, lead, CLUB, k, _gs.fa_role(lead, CLUB)))
		_check(up > 0 and absi(up - want) <= 10000, "Promise %s is worth what the talks say: %d and %d" % [k, up, want])
	var spot: int = _con.points_money(float(_con.ROLE_WEIGHT["ground"]))
	_check(_con.points_money(_rp.points(_gs, kid, CLUB, "games", "depth")) == spot, "Games to a depth man are worth a best-23 spot")


func _test_refusal_lifted() -> void:
	var kid: Dictionary = _chased("depth")[0]
	var id := str(kid["id"])
	_check(bool(_gs.free_agent_terms(id)["refuse"]), "A man who wouldn't make our 23 turns us down")
	_check(bool(_gs.free_agent_terms(id, "position")["refuse"]), "His position doesn't change that")
	_check(not bool(_gs.free_agent_terms(id, "games")["refuse"]), "Ten games does")


func _test_stays_on_the_table() -> void:
	var p: Dictionary = _chased("ground")[0]
	var id := str(p["id"])
	var snap: Dictionary = _undo.snapshot(_gs, id)
	var want: Dictionary = _con.wants(p)
	var r: Dictionary = _gs.offer_free_agent(id, int(want["salary"]), int(want["years"]), "even", true, "position")
	_check(str(r["answer"]) == "table", "The offer goes on the table: %s" % r)
	_check(_gs.fa_my_promise(id) == "position", "With its promise")
	_gs.offer_free_agent(id, int(want["salary"]) * 2, int(want["years"]), "even", true, "games")
	var got: Dictionary = p.get("recruit_promise", {})
	_check(str(got.get("k", "")) == "position", "A second offer can't swap it: %s" % got)
	_undo.restore(_gs, snap)


func _test_signed_and_undone() -> void:
	var p: Dictionary = _chased("ground")[0]
	var id := str(p["id"])
	var word: Dictionary = _gs.coach_word.duplicate(true)
	var want: Dictionary = _con.wants(p)
	for i in range(2):
		if str(p["club"]) != CLUB:
			_gs.offer_free_agent(id, int(want["salary"]) * 2, int(want["years"]), "even", true, "games")
	var r: Dictionary = _rp.of(p)
	_check(str(r.get("k", "")) == "games" and str(r.get("state", "")) == "open" and bool(r["mine"]), "He signs on it: %s" % r)
	_check(int(r.get("y", 0)) == int(_gs.season_year) + 1, "For his first season, the next one")
	_check(int(_pr.word(_gs)["made"]) == int(word.get("made", 0)) + 1, "It's on the coach's record")
	_check(_pr.of(_gs, id).any(func(x): return str(x["text"]).contains(" 10 senior games in ")), "And on his profile: %s" % [_pr.of(_gs, id)])
	_gs.undo_recruit()
	_check(_rp.of(p).is_empty() and int(_pr.word(_gs)["made"]) == int(word.get("made", 0)), "Undo takes it all back")


func _test_let_go() -> void:
	var p: Dictionary = _gs.my_list[20]
	_owe(p, "position")["y"] = _gs.season_year + 1
	_check(_rp.part_words(_gs, p) != "", "The release sheet warns you")
	var before: int = _pr.respect(_gs)
	var was := _opinion_of(p)
	_rp.left(_gs, CLUB, p)
	_check(str(_rp.of(p)["state"]) == "broken" and _pr.respect(_gs) == before - 6, "Moved on, the promise is broken")
	_check(_opinion_of(p) < was, "And he remembers")
	p.erase("recruit_promise")
	(_gs.coach_standing as Dictionary).erase("recruit_broke")


func _test_rival_pitch() -> void:
	var pitched := 0
	for p in _chased("ground"):
		for o in p["offers"]:
			var lead := {"club": "ZZZ", "salary": int(o["salary"]) + _con.salary_step(), "years": int(o["years"]), "role": str(o["role"]),
					"finish_t": float(o["finish_t"])}
			var before := JSON.stringify(o)
			var r: Dictionary = _rp.rival_pitch(_gs, p, o, lead, _gs.offer_max(p, o))
			_check(JSON.stringify(o) == before, "Thinking about it changes nothing")
			if r.is_empty():
				continue
			pitched += 1
			var trial: Dictionary = o.duplicate()
			_rp.put(_gs, p, trial, str(r["k"]))
			trial["salary"] = int(r["salary"])
			trial["years"] = int(r["years"])
			_check(_con.prefers(p, trial, lead) and int(r["salary"]) <= _gs.offer_max(p, o), "A rival promises only what gets it in front, inside its limit")
			o["promise"] = str(r["k"])
			_check(_rp.rival_pitch(_gs, p, o, lead, _gs.offer_max(p, o)).is_empty() and _rp._used(_gs, str(o["club"])), "One promise a club")
			o.erase("promise")
	_check(pitched > 0, "Some rival promises something")
	var mine := {"club": CLUB, "salary": 500000, "years": 2, "role": "ground", "finish_t": 0.5}
	_check(_rp.rival_pitch(_gs, _chased()[0], mine, mine, 900000).is_empty(), "Nobody gives your word for you")


func _test_save() -> void:
	var p: Dictionary = _gs.my_list[3]
	var id := str(p["id"])
	_owe(p, "captain")
	_gs.coach_standing["recruit_broke"] = 2027
	_gs.autosave_enabled = true
	_check(_gs.save_career() and _gs.load_career(), "The career saves and loads")
	_gs.autosave_enabled = false
	var q: Dictionary = _gs.list_player(id)
	_check(str(_rp.of(q).get("k", "")) == "captain" and _rp.broke_year(_gs, CLUB) == 2027, "The promise and the broken word come back")
	q.erase("recruit_promise")
	_gs.coach_standing.erase("recruit_broke")
	# A save from before promises has none of it: nothing is owed, nothing breaks.
	_check(_rp.share(_gs, CLUB) == 1.0 and _rp.after_round(_gs, [], {}).is_empty() and _rp.season_end(_gs).is_empty()
			and _rp.round_one(_gs).is_empty(), "A save with no promises runs as it did")


func _test_games() -> void:
	var rounds := int(_gs.season.regular_rounds())
	var p: Dictionary = _gs.my_list[25]
	var line := str(p["role"])
	var r := _owe(p, "games")
	for n in range(1, 11):
		_round(CLUB, p, line, n)
	_check(str(r["state"]) == "kept" and int(r["have"]) == 10, "Ten games and it's kept: %s" % r)
	_check(_opinion_of(p) > 50, "He thinks more of you")
	r = _owe(p, "games")
	var out := ""
	for n in range(1, rounds + 1):
		for e in _round(CLUB, p, "", n):
			out = "%s at %d" % [e["out"], n]
	_check(out == "broken at %d" % (rounds - 9), "Left out while fit, it breaks the week he can't get there: %s of %d" % [out, rounds])
	r = _owe(p, "games")
	out = ""
	for n in range(1, rounds + 1):
		for e in _round(CLUB, p, "" if n > 3 else line, n, n > 3):
			out = str(e["out"])
	_check(out == "lapsed" and _opinion_of(p) == 50, "Injured, it lapses and costs nothing: %s" % out)
	r = _owe(p, "games")
	for n in range(1, 9):
		_round(CLUB, p, line, n)
	_check(str(r["state"]) == "open", "Eight isn't ten")
	_gs.season.round_index = 0
	p.erase("recruit_promise")


func _test_position() -> void:
	var p: Dictionary = _gs.my_list.filter(func(q): return str(q["role"]) == "DEF")[0]
	var r := _owe(p, "position")
	_round(CLUB, p, "FWD", 1)
	_round(CLUB, p, "DEF", 2)
	_round(CLUB, p, "FWD", 3)
	_check(str(r["state"]) == "open" and _rp.line(_gs, p).contains("named him somewhere else twice"), "Twice is a warning: %s" % _rp.line(_gs, p))
	_round(CLUB, p, "MID", 4)
	_check(str(r["state"]) == "broken", "The third time breaks it")
	r = _owe(p, "position")
	_round(CLUB, p, "DEF", 5)
	_rp.season_end(_gs)
	_check(str(r["state"]) == "kept", "A season in his own line keeps it")
	r = _owe(p, "position")
	_rp.season_end(_gs)
	_check(str(r["state"]) == "lapsed", "A season he never played settles nothing")
	p.erase("recruit_promise")


func _test_broken_costs() -> void:
	var p: Dictionary = _gs.my_list.filter(func(q): return str(q["role"]) == "MID")[0]
	p["temperament"] = ["competitor"]
	_owe(p, "games")
	var before: int = _pr.respect(_gs)
	var mate: Dictionary = _pr.witnesses(_gs, p)[0]
	_gs.relations.erase(_op.player_key(str(mate["id"])))
	_rp.settle(_gs, CLUB, p, "broken")
	_check(_opinion_of(p) == 42, "His opinion falls 8: %d" % _opinion_of(p))
	_check(_pr.respect(_gs) == before - 6, "Respect falls 6")
	_check(_opinion_of(mate) < 50, "His line-mates saw it")
	for i in range(40):
		_op.fade_round(_gs.relations)
	_check(_opinion_of(p) == 42, "He never gets over it")
	p["temperament"] = ["clubman"]
	_check(_rp.cost_words(p, "games", 0).contains("opinion of you falls 10 points"), "A clubman takes it harder, and the talks say so: %s" % _rp.cost_words(p, "games", 0))
	# The card in a later season that brings it up can read the reason (Grudges).
	var g: Dictionary = load("res://scripts/sim/Grudges.gd").of(_gs.relations, str(p["id"]), "word", _gs.season_year + 1)
	_check(str(g.get("did", "")) == "broke your promise to give him 10 senior games", "A later card can quote it: %s" % g)
	p.erase("recruit_promise")


func _test_half_word() -> void:
	var y := int(_gs.season_year)
	_gs.coach_standing["recruit_broke"] = y
	var p: Dictionary = _gs.my_list[0]
	var got := []
	for k in range(3):
		_gs.season_year = y + k
		got.append(_rp.points(_gs, p, CLUB, "position", "ground"))
	_gs.season_year = y
	_check(got == [0.25, 0.25, 0.5], "Half for two off-seasons, then whole again: %s" % [got])
	_gs.coach_standing.erase("recruit_broke")


func _test_asks_out() -> void:
	var yes := 0
	for i in range(400):
		var p := {"id": "x%d" % i, "club": CLUB, "recruit_promise": {"k": "games", "club": CLUB, "state": "broken", "ended": 2028}}
		yes += 1 if _rp.asks_out(p, 2028) else 0
		_check(not _rp.asks_out(p, 2029), "Only that off-season")
	_check(yes > 170 and yes < 230, "About half ask out: %d of 400" % yes)
	var p: Dictionary = {}
	for q in _gs.season.lists[RIVAL]:
		if float(q["age"]) > 24.0 and not load("res://scripts/sim/TradeRequests.gd").first_contract(q, _gs.season_year):
			_owe(q, "games", RIVAL)
			q["recruit_promise"].merge({"state": "broken", "ended": _gs.season_year}, true)
			if _rp.asks_out(q, _gs.season_year):
				p = q
				break
			q.erase("recruit_promise")
	_gs._collect_trade_requests()
	var ask: Dictionary = _gs.trade_requests.get(str(p["id"]), {})
	_check(str(ask.get("word", "")) == "10 senior games", "He asks for a trade over it: %s" % ask)
	_check(_gs._request_line(p, ask).contains(" broke their promise to give him 10 senior games. He wants to go to "), _gs._request_line(p, ask))
	p.erase("recruit_promise")
	_gs.trade_requests = {}


## A leader who isn't captain, and the captain.
func _leaders() -> Array:
	_gs.captaincy.erase(CLUB)
	_gs._captaincy_refresh()
	var cap_id := str(_cap.ids(_gs.captaincy_record(CLUB), "captain")[0])
	var p: Dictionary = _gs.my_list.filter(func(q): return str(q["id"]) != cap_id and _rp.can_captain(q))[0]
	for id in [cap_id, str(p["id"])]:
		_gs.relations.erase(_op.player_key(id))
	return [p, _gs.list_player(cap_id)]


func _test_captain() -> void:
	var two := _leaders()
	var p: Dictionary = two[0]
	var old: Dictionary = two[1]
	var slots := [{"id": str(p["id"]), "role": "captain"}]
	_check(int((_gs.captaincy_preview(slots)["trust"] as Dictionary).get(str(old["id"]), 0)) >= _cap.PASSED_TRUST, "Before Round 1 a change costs what it always did")
	_owe(p, "captain")
	_check(int((_gs.captaincy_preview(slots)["trust"] as Dictionary)[str(old["id"])]) == _rp.HANDED_TRUST, "Unless it was promised to a recruit")
	_gs.set_captaincy(slots)
	_check(_opinion_of(old) == 46, "The old captain thinks less of you: %d" % _opinion_of(old))
	_rp.round_one(_gs)
	_check(str(_rp.of(p)["state"]) == "kept", "Captain at Round 1 keeps it")
	_check(not "\n".join(_gs.captaincy_preview(slots)["lines"]).contains("Overlooking %s " % _db.player_display_name(old)), "The old captain is charged once, not twice")
	var back := [{"id": str(old["id"]), "role": "captain"}]
	_check("\n".join(_gs.captaincy_preview(back)["lines"]).contains("You promised %s the captaincy when he signed" % _db.player_display_name(p)), "Taking it back is warned about")
	_gs.set_captaincy(back)
	_check(str(_rp.of(p)["state"]) == "broken", "And breaks it")
	two = _leaders()
	_owe(two[0], "captain")
	_rp.round_one(_gs)
	_check(str(_rp.of(two[0])["state"]) == "broken", "Never named, it breaks at Round 1")
	two[0].erase("recruit_promise")
	# At a rival, the club names him itself.
	var q: Dictionary = _gs.season.lists[RIVAL].filter(func(x): return _cap.role_of(_gs.captaincy_record(RIVAL), str(x["id"])) == "")[0]
	_owe(q, "captain", RIVAL)
	_gs._captaincy_refresh()
	_check(_cap.role_of(_gs.captaincy_record(RIVAL), str(q["id"])) == "captain", "A rival names the man it promised")
	_check(str(_gs.news[0]["text"]).contains("They promised him the captaincy when he signed."), "And it makes the news: %s" % _gs.news[0]["text"])
	_rp.round_one(_gs)
	_check(str(_rp.of(q)["state"]) == "kept", "And keeps its word")
	q.erase("recruit_promise")


func _choose(card: Dictionary, key: String) -> void:
	for i in range((card["options"] as Array).size()):
		if str(card["options"][i].get("key", "")) == key:
			_gs.week_events = [card]
			_gs.resolve_card(0, i)
			return
	_check(false, "No choice %s on %s" % [key, card.get("tid", "")])


func _test_captain_card() -> void:
	_check(_deck.validate(_deck.all()).is_empty(), "The deck is fit to play")
	for key in ["hand", "share", "keep"]:
		var two := _leaders()
		var p: Dictionary = two[0]
		_owe(p, "captain")
		_gs.preseason = {}
		_gs.standoffs = {"past": {CLUB: int(_gs.season_year)}}   # nobody here stays home over his pay, so his card comes up
		_gs.open_preseason(false)
		_gs.week_events = []
		_gs._recruit_captain_card()
		_check(_gs.week_events.size() == 1 and str(_gs.preseason_stop()) == "story", "The pre-season stops on the card")
		if _gs.week_events.is_empty():
			continue
		var card: Dictionary = _gs.week_events[0]
		_check(not str(card["text"]).contains("{") and str(card["text"]).contains(_db.player_display_name(two[1])), "It names the captain: %s" % card["text"])
		_choose(card, key)
		_rp.round_one(_gs)
		var state := str(_rp.of(p)["state"])
		_check(state == ("broken" if key == "keep" else "kept"), "%s: the promise is %s" % [key, state])
		_check(_opinion_of(two[1]) == {"hand": 46, "share": 48, "keep": 50}[key], "%s: the captain's opinion is %d" % [key, _opinion_of(two[1])])
		_gs._recruit_captain_card()
		p.erase("recruit_promise")
	_gs.preseason = {}
	_gs.week_events = []


func _test_games_card() -> void:
	var side: Dictionary = _gs.current_side()
	var in_it := {}
	for k in side:
		for id in side[k]:
			in_it[str(id)] = true
	var p: Dictionary = _gs.my_list.filter(func(q): return not in_it.has(str(q["id"])) and int(q.get("injury_weeks", 0)) <= 0)[0]
	var r := _owe(p, "games")
	r["have"] = 4
	r["benched"] = 9
	_gs.preseason = {"year": _gs.season_year, "done": true}
	var rounds := int(_gs.season.regular_rounds())
	_gs.season.round_index = rounds - 10
	_check(_deal("selection_promised_games").is_empty(), "With rounds to spare he says nothing")
	_gs.season.round_index = rounds - 6
	var card := _deal("selection_promised_games")
	_check(str(card.get("text", "")).contains("He has played four games so far. There are six rounds left"), "Then he comes: %s" % card.get("text", ""))
	if card.is_empty():
		return
	_choose(card, "play")
	_check(_rp.must_play(p) and _gs.in_current_side(p), "Told he plays, he's in the side and stays there")
	_check(_deal("selection_promised_games").is_empty(), "And doesn't ask twice")
	r.erase("hold")
	_gs.story["season"] = {}
	card = _deal("selection_promised_games")
	_choose(card, "break")
	_check(str(r["state"]) == "broken", "Told he hasn't earned them, it's broken there and then")
	p.erase("recruit_promise")
	_gs.season.round_index = 0


## Deals only this card, the way the week does. {} when it does not come.
func _deal(tid: String) -> Dictionary:
	for s in range(12):
		var ctx: Dictionary = _stories.context(_gs)
		ctx["seed"] = 900 + s
		_gs.story["last"] = {}
		_gs.story["cats"] = []
		var got: Array = _engine.pick_week([_deck.by_id(_deck.all(), tid)], ctx, _gs.story)
		if not got.is_empty():
			return got[0]
	return {}


func _test_rivals_keep_and_break() -> void:
	_gs.documentary = {}   # no TV crew at the club: its coach would answer for it on camera as well (Documentary)
	var list: Array = _gs.season.lists[RIVAL]
	var p: Dictionary = list.filter(func(q): return str(q["role"]) == "MID")[0]
	_owe(p, "position", RIVAL)
	var before: int = _pr.respect(_gs, RIVAL)
	for n in range(1, 4):
		_round(RIVAL, p, "FWD", n)
	_check(str(_rp.of(p)["state"]) == "broken" and _pr.respect(_gs, RIVAL) == before - 6, "A rival's coach pays the same Respect")
	var key: String = _op.player_key(str(p["id"]))
	_check(_op.coach_opinion(_gs.relations, key, false) <= 45, "His player thinks less of him: %d" % _op.coach_opinion(_gs.relations, key, false))
	_gs.coach_standing.erase("recruit_broke")
	_check(_rp.share(_gs, RIVAL) == 0.5 and _rp.share(_gs, CLUB) == 1.0, "And its next promises count for half, not ours")
	_check(_rp.news(_gs, RIVAL, p, "broken").contains("promised"), "The papers have it: %s" % _rp.news(_gs, RIVAL, p, "broken"))
	p.erase("recruit_promise")
	_gs.relations.erase(key)
	_owe(p, "games", RIVAL)["have"] = 9
	_round(RIVAL, p, "MID", 12)
	_check(str(_rp.of(p)["state"]) == "kept" and _pr.respect(_gs, RIVAL) == before - 2, "Kept, he gets 4 back")
	p.erase("recruit_promise")
	_gs.season.round_index = 0


func _test_coach_gone() -> void:
	var p: Dictionary = _gs.my_list[10]
	_owe(p, "games")["mine"] = false
	var before: int = _pr.respect(_gs)
	_round(CLUB, p, str(p["role"]), 1)
	_check(str(_rp.of(p)["state"]) == "lapsed" and _pr.respect(_gs) == before, "A promise the last coach made isn't yours")
	p.erase("recruit_promise")
	_gs.season.round_index = 0


func _test_words() -> void:
	var copy: GDScript = load("res://scripts/core/CopyRules.gd")
	var p: Dictionary = _gs.my_list[1]
	var lines := []
	for k in _rp.KINDS:
		_owe(p, k)
		lines.append_array([_rp.line(_gs, p), _rp.stake_words(k, p, 0, 2028), _rp.pledge_words(k, p, 2028), _rp.cost_words(p, k, 0), _rp.part_words(_gs, p)])
		for how in ["kept", "broken", "lapsed"]:
			lines.append_array([_rp.news(_gs, CLUB, p, how), _rp.news(_gs, RIVAL, p, how)])
	p.erase("recruit_promise")
	for l in lines:
		_check(not str(l).contains("{") and (not str(l).contains("%") or str(l).contains("50%")), "Filled in: %s" % l)
		_check(copy.check(str(l)).is_empty(), "Copy rules: %s: %s" % [l, copy.check(str(l))])
