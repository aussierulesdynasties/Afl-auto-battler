extends SceneTree
## godot --headless --path . --script tests/run_offseason_truth_tests.gd
## The off-season bug hunt (2026-12-31): a Legacy career's first off-season is
## still open after a reload; the season wrap lists who really came and went;
## a coach arc says how a player really left; and a start that needs years
## played without you does not begin while they can't be played.
## Classes are reached through load() and autoload nodes (a --script runner
## compiles before the autoloads exist).

const Ran := preload("res://tests/functions_ran.gd")
const S := preload("res://tests/screens/screen.gd")
const NewCareer := preload("res://tests/screens/new_career.gd")
const PHONE := Vector2i(390, 844)
const SUITE_SEED := 2010
const CLUB := "STK"

var _gs: Node
var _db: Node
var _router: Node
var _arcs: GDScript
var _engine: GDScript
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
	_router = root.get_node("Router")
	_arcs = load("res://scripts/state/ClubArcs.gd")
	_engine = load("res://scripts/sim/CoachArcs.gd")
	_gs.autosave_enabled = false
	_gs.save_path = "user://test_offseason_truth.save"
	_gs.settings_path = "user://test_offseason_truth.cfg"
	root.size = PHONE
	_t("_test_first_offseason_survives_a_reload")
	_t("_test_wrap_lists_who_came_and_went")
	_t("_test_arc_says_how_he_left")
	await _t("_test_no_start_without_its_years")
	_gs.delete_saved_career()
	_gs.reset()
	print(Ran.line("Off-season truth", self))
	quit(1 if not _failures.is_empty() else 0)


## A 2010 career at CLUB, its first off-season open.
func _start_2010() -> void:
	_gs.reset("2010")
	_gs.replay_seed = SUITE_SEED
	_gs.career_seed = SUITE_SEED
	_gs.begin_real_lists()
	_gs.choose_real_club(CLUB)


func _test_first_offseason_survives_a_reload() -> void:
	_start_2010()
	_check(_gs.offseason_open(), "A 2010 career opens on its first off-season")
	var picks: Array = _gs.club_picks(CLUB).map(func(p): return str(p["id"]))
	var requests: Array = _gs.trade_requests.keys()
	var room := int(_gs.cap_room())
	var news := int(_gs.news.size())
	var contracts: GDScript = load("res://scripts/sim/Contracts.gd")
	_check(int(_gs.salary_cap) == int(contracts.salary_cap_for_year(2010)),
			"The first off-season's deals are under 2010's cap (%d), not last season's: %d" % [
			contracts.salary_cap_for_year(2010), _gs.salary_cap])
	_check(_gs.save_career() and _gs.load_career(), "Saved and loaded in the first off-season")
	_check(_gs.offseason_open(), "The first off-season is still open after a reload")
	_check(_gs.club_picks(CLUB).map(func(p): return str(p["id"])) == picks and _gs.trade_requests.keys() == requests,
			"Our picks and the trade requests come back as they were")
	_check(int(_gs.cap_room()) == room, "Our cap room is the same after a reload (%d, was %d)" % [_gs.cap_room(), room])
	_check(_gs.news.size() == news, "A reload makes no news (%d lines, was %d)" % [_gs.news.size(), news])
	# A career the old reload had already shut, saved that way, opens again.
	_gs.season.finals = {}
	_check(not _gs.offseason_open() and _gs.save_career() and _gs.load_career() and _gs.offseason_open(),
			"A save whose first off-season had been shut by a reload opens again")
	var out: Dictionary = _gs.my_list.back()
	var done: Dictionary = _gs.release_player(str(out["id"]))
	_check(bool(done["ok"]), "After a reload we can still delist a player (%s)" % str(done["reason"]))


## A 2027 career at Melbourne on the real lists, in its pre-season.
func _start_2027() -> void:
	_gs.reset()
	_gs.replay_seed = SUITE_SEED
	_gs.career_seed = SUITE_SEED
	_gs.start_season("MEL", _db.club_list("MEL"))


func _test_wrap_lists_who_came_and_went() -> void:
	_start_2027()
	var here: Array = _gs.my_list.map(func(p): return str(p["id"]))
	var away: Array = _gs.season.lists["GEE"].map(func(p): return str(p["id"]))
	# He tested free agency and re-signed; we signed him and traded him on.
	var stayed := str(here[0])
	var passed_through := str(away[0])
	# Really gone and really new, the last by a new club's must-trade pick.
	var gone := str(away[1])
	var signed := str(here[1])
	var forced := str(here[2])
	# Traded in for a pick, then delisted before the season.
	var in_and_out := str(away[2])
	_gs.offseason_log = [
		{"kind": "released", "club": "MEL", "id": stayed, "wanted": true},
		{"kind": "released", "club": "MEL", "id": gone, "wanted": false},
		{"kind": "signed", "club": "MEL", "id": stayed},
		{"kind": "signed", "club": "MEL", "id": passed_through},
		{"kind": "signed", "club": "MEL", "id": signed},
		{"kind": "trade", "in": [in_and_out], "out": [passed_through, "pick:2028:1:MEL"]},
		{"kind": "released", "club": "MEL", "id": in_and_out},
		{"kind": "ai_trade", "club": "MEL", "with": "GEE", "in": [forced], "out": ["pick:2028:2:MEL"], "text": "A trade."},
		{"kind": "ai_trade", "club": "COL", "with": "GEE", "in": [str(away[3])], "out": [], "text": "A rival trade."}]
	_gs._build_season_wrap(2028)
	var ins := {}
	for r in _gs.season_wrap["ins"]:
		ins[str(r["id"])] = str(r["how"])
	var outs := {}
	for r in _gs.season_wrap["outs"]:
		outs[str(r["id"])] = str(r["how"])
	_check(not ins.has(stayed) and not outs.has(stayed), "A player who tested free agency and re-signed is in neither list")
	_check(not ins.has(passed_through) and not outs.has(passed_through), "A player signed and traded on is in neither list")
	_check(not ins.has(in_and_out) and not outs.has(in_and_out), "A player traded in and delisted is in neither list")
	_check(ins == {signed: "free agent", forced: "trade"}, "The arrivals are the two new players, each once: %s" % str(ins))
	_check(outs == {gone: "delisted"}, "The one departure is the player who left: %s" % str(outs))


## The line arc `id` ends on for player `p` of ours, once he is off our list
## (`to` a rival's list, "" out of the game) with these answers given.
func _ends(id: String, p: Dictionary, to: String, flags: Array) -> String:
	var st: Dictionary = _arcs._st(_gs)
	st["active"].clear()
	st["done"].clear()
	var mem := {"name": _db.player_display_name(p), "first": str(p.get("first", "")), "games": 1}
	var rec: Dictionary = _engine.start(st, _engine.by_id(_engine.all(), id), int(_gs.season_year) - 1, 1, str(p["id"]), mem)
	for f in flags:
		rec["flags"][f] = 1
	_arcs.keep_games(_gs, st)
	_gs.my_list.erase(p)
	if to != "":
		_gs.season.lists[to].append(p)
	_gs.news = []
	_arcs.season_start(_gs)
	var said: Array = _gs.news.filter(func(n): return str(n.get("text", "")).contains(str(mem["name"])))
	if to != "":
		_gs.season.lists[to].erase(p)
	_gs.my_list.append(p)
	return str(said[-1]["text"]) if not said.is_empty() else ""


func _test_arc_says_how_he_left() -> void:
	_start_2027()
	var p: Dictionary = {}
	for q in _gs.my_list:
		if p.is_empty() or int(_gs.games_played(q)) > int(_gs.games_played(p)):
			p = q
	var games := "%d games" % int(_gs.games_played(p))
	var arc := "one_year_too_long"
	var line := _ends(arc, p, "GEE", ["send_off"])
	_check(not line.contains("retired") and line.contains("another club"), "A veteran we traded has not retired: %s" % line)
	line = _ends(arc, p, "GEE", ["dropped"])
	_check(not line.contains("retired"), "A dropped veteran who plays on elsewhere has not retired: %s" % line)
	line = _ends(arc, p, "", ["send_off"])
	_check(line.contains("retired after " + games) and line.contains("send-off"),
			"A veteran given his send-off retired with it, on his real %s: %s" % [games, line])
	line = _ends(arc, p, "", [])
	_check(line.contains("retired after " + games) and not line.contains("send-off"),
			"No send-off is claimed when none was given: %s" % line)
	line = _ends("star_wants_out", p, "GEE", [])
	_check(line.contains("play against him"), "A star at another club is one we play against: %s" % line)
	line = _ends("star_wants_out", p, "", [])
	_check(line != "" and not line.contains("against him"), "A star no club has is not: %s" % line)
	line = _ends("protege", p, "", [])
	_check(line != "" and not line.contains("somewhere else"), "A kid no club has does not play somewhere else: %s" % line)


## Tasmania 2028 and Canberra 2030 play the years before them without you.
## With no match engine and no fresh history there is nothing to play them
## with: Start gives the note every match button gives, and nothing begins.
func _test_no_start_without_its_years() -> void:
	var fresh: GDScript = load("res://scripts/state/PremadeHistory.gd")
	var sim: GDScript = load("res://scripts/sim/MatchSim.gd")
	for first in [2028, 2030]:
		_gs.delete_saved_career()
		_gs.reset()
		var can: bool = bool(sim.ENGINE_ON) or str(fresh.pick(first)) != ""
		_check(_gs.years_can_play(first) == can, "%d: the years can be played only with an engine or a fresh history" % first)
		_router.stack.clear()
		_router.go("main")
		await S.settle(self)
		var menu: Node = current_scene
		menu._on_pick_year(_start_id(menu, first))
		await S.settle(self)
		menu._on_start()
		await S.settle(self)
		if can:
			_check(NewCareer.sim_ahead_sheet(self) != null, "%d: Start warns that years play out without us" % first)
			continue
		_check(S.find(self, "NoMatchEngine") != null, "%d: Start says matches can't be played yet" % first)
		_check(NewCareer.sim_ahead_sheet(self) == null and _router.current() == "main" and not _gs.has_career(),
				"%d: no career starts (at %s)" % [first, _router.current()])
		var why := await S.tap(self, "NoMatchEngineOk")
		await S.settle(self)
		_check(why == "" and S.find(self, "NoMatchEngine") == null, "%d: OK goes back to the setup (%s)" % [first, why])


## The year step's id for a new club's start in `year`.
func _start_id(menu: Node, year: int) -> String:
	for id in menu.FUTURE_STARTS:
		if int(menu._start_year_of(str(id))) == year:
			return str(id)
	return ""
