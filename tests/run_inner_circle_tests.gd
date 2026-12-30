extends SceneTree
## godot --headless --path . --script tests/run_inner_circle_tests.gd
## The Inner Circle (InnerCircleScene, row 215): opened from the hub's foot by a finger, what it
## lists held against the live systems (Council, Factions, Ambitions, Opinion, Bonds), a phone's
## tabs and a PC's columns, Back, no change to the career from looking, and every line inside the
## screen at the largest text. Seeded by design: the career uses replay_seed 4242.

const Tap := preload("res://tests/tap.gd")
const S := preload("res://tests/screens/screen.gd")
const Hub := preload("res://tests/screens/hub.gd")
const Circle := preload("res://tests/screens/inner_circle.gd")
const CLUB := "FRE"

var _state: Node
var _db: Node
var _view
var _council
var _opinion
var _factions
var _kit
var _copy
var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_state.autosave_enabled = false
	_state.save_path = "user://test_inner_circle.save"
	_state.settings_path = "user://test_inner_circle.cfg"
	_db = root.get_node("GameDB")
	_view = load("res://scripts/ui/RelationsView.gd")
	_council = load("res://scripts/sim/Council.gd")
	_opinion = load("res://scripts/sim/Opinion.gd")
	_factions = load("res://scripts/sim/Factions.gd")
	_kit = load("res://scripts/ui/UiKit.gd")
	_copy = load("res://scripts/core/CopyRules.gd")
	_t("_test_players_listed")
	_t("_test_groups_said")
	_t("_test_ties_once")
	await _t("_test_opens_from_hub")
	await _t("_test_phone_pages")
	await _t("_test_open_job")
	await _t("_test_pc_columns")
	await _t("_test_looking_changes_nothing")
	await _t("_test_words")
	await _t("_test_fits")
	print(Ran.line("Inner Circle", self))
	quit(1 if not _failures.is_empty() else 0)


## A fresh career at CLUB, the tips seen.
func _career() -> void:
	_state.reset()
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_state.set_setting("seen_%s_intro" % key, true)
	_state.replay_seed = 4242
	_state.career_seed = 4242
	_state.start_season(CLUB, _db.club_list(CLUB))
	_state.tutorials = false
	_state.week_events = []


## Leaves `n` of our players sore at being left out, and gives the groups a round each to `rounds`.
func _sour(n: int, rounds: int) -> Array:
	var men := []
	for p in _state.my_list.slice(20, 20 + n):
		men.append(str(p["id"]))
		_opinion.call("add_raw", _state.relations, _opinion.call("player_key", str(p["id"])), "left_out_again", -20.0, 0.0,
				"selection", "Left out again", _state.season_year, "Round 1", CLUB)
	_tick(rounds)
	return men


func _tick(rounds: int, from := 0) -> void:
	for i in rounds:
		_factions.call("round_tick", _state, CLUB, _state.my_list, true, {}, _state.story_week() + from + i)


## The players: everyone with an ambition or a moved opinion, once, the lowest opinion first, and the
## rest counted.
func _test_players_listed() -> void:
	_career()
	var men := _sour(3, 0)
	var said: Dictionary = _view.call("players", _state)
	var rows: Array = said["rows"]
	_check(rows.size() + int(said["rest"]) == _state.my_list.size(), "Every player is listed or counted")
	_check(rows.size() > 3 and int(said["rest"]) > 0, "Some hold ambitions, some have nothing to say")
	var last := -1
	var ids := {}
	for r in rows:
		var id := str(r["p"]["id"])
		ids[id] = true
		_check(int(r["opinion"]) >= last, "The lowest opinion leads")
		last = int(r["opinion"])
		_check(int(r["opinion"]) == _opinion.call("opinion", _opinion.call("value", _state.relations, _opinion.call("player_key", id))),
				"The opinion is the one the game holds")
		_check(not (r["want"] as Dictionary).is_empty() or str(r["word"]) != "", "Nobody is listed with nothing to say")
		_check((str(r["why"]) != "") == (str(r["word"]) != ""), "An opinion with a word says why")
	_check(ids.size() == rows.size(), "Nobody is listed twice")
	for id in men:
		_check(ids.has(id), "A man left out is listed")
	_check(str(rows[0]["word"]) == "Wary of you", "At 30 he is wary (%s)" % str(rows[0]["word"]))
	_check(int(said["low"]) == 50 and int(said["high"]) == 50, "The rest sit at 50 when a season opens")
	# A small dip (a man left out once) stays in the one line for the rest.
	for p in _state.my_list:
		if not ids.has(str(p["id"])):
			_opinion.call("add", _state.relations, _opinion.call("player_key", str(p["id"])), "dropped", _state.season_year, "Round 1", CLUB)
			break
	var after: Dictionary = _view.call("players", _state)
	_check((after["rows"] as Array).size() == rows.size() and int(after["low"]) == 46, "A small dip adds no row (from %d)" % int(after["low"]))


## A group at each of its three stages, in words, with what comes next from its own rules.
func _test_groups_said() -> void:
	_career()
	_check((_view.call("groups", _state) as Array).is_empty(), "No groups when a season opens")
	_sour(5, 1)
	var g: Array = _view.call("groups", _state)
	_check(g.size() == 1 and str(g[0]["state"]) == "forming" and str(g[0]["want"]) == "", "A new group asks for nothing yet")
	var f: Dictionary = _factions.call("of_club", _state, CLUB)[0]
	_check(str(g[0]["next"]) == "Pressure %d out of 100. At %d they ask for something." % [int(f["pressure"]), _factions.call("num", "demand_at")],
			"Its pressure is the group's own: %s" % str(g[0]["next"]))
	_check((g[0]["ids"] as Array).size() == (f["members"] as Array).size() and str(g[0]["leader"]) == str(f["leader"]),
			"Its men and its leader")
	f["state"] = "demanding"
	g = _view.call("groups", _state)
	_check(str(g[0]["want"]) == "They want %s." % str(_factions.call("kind_cfg", str(f["k"]))["demand"]), "Demanding, it says what it wants")
	_check(str(g[0]["word"]) == "Want an answer", "It waits on you")
	# Knocked back: it asks no more, and at its line its final word is what comes.
	f["pressure"] = 52
	_factions.call("answer", _state, CLUB, f, "refuse", _state.season_year, "Round 1", _state.story_week())
	g = _view.call("groups", _state)
	_check(str(g[0]["word"]) == "Knocked back" and str(g[0]["next"]) == "Pressure 77 out of 100. Their final word is close.",
			"Knocked back, it no longer waits: %s, %s" % [g[0]["word"], g[0]["next"]])
	f["state"] = "ultimatum"
	f["ult"] = _state.story_week() - 3
	var leader: Dictionary = _state.list_player(str(f["leader"]))
	leader.erase("drafted_year")
	g = _view.call("groups", _state)
	_check(str(g[0]["next"]) == "1 round to answer. Then %s asks to be traded." % _db.player_display_name(leader), "One round left: %s" % str(g[0]["next"]))
	leader["drafted_year"] = _state.season_year
	leader["career"] = {}
	g = _view.call("groups", _state)
	_check(str(g[0]["next"]) == "1 round to answer. Then they give up on you.", "A man on his first contract never asks out: %s" % str(g[0]["next"]))
	_state.season.round_index = _state.season.regular_rounds()
	f["ult"] = _state.story_week()
	g = _view.call("groups", _state)
	_check(str(g[0]["next"]).contains("or until the season ends"), "In the finals the season's end counts: %s" % str(g[0]["next"]))
	_state.season.finals = {"done": true}
	g = _view.call("groups", _state)
	_check(str(g[0]["next"]).begins_with("The season is over, so "), "Season over: %s" % str(g[0]["next"]))


## The ties: only between our own players, each pair once, the mentor named first.
func _test_ties_once() -> void:
	_career()
	var seen := {}
	var n := 0
	for t in _view.call("club_ties", _state):
		for pair in t["pairs"]:
			n += 1
			var two := [str(pair[0]), str(pair[1])]
			_check(not _state.list_player(two[0]).is_empty() and not _state.list_player(two[1]).is_empty(), "Both are ours")
			if str(t["kind"]) == "mentor":
				_check(float(_state.list_player(two[0])["age"]) > float(_state.list_player(two[1])["age"]), "The mentor stands first")
			two.sort()
			_check(not seen.has(str(two)), "A pair is listed once")
			seen[str(two)] = true
	_check(n >= 5, "A club opens with ties (%d)" % n)


## The hub's foot has its button; a finger opens it, and Back returns to the hub.
func _test_opens_from_hub() -> void:
	_career()
	root.size = Vector2i(390, 844)
	S.router(self).go("hub")
	_check(await S.at(self, "hub"), "At the hub")
	var b := Hub.circle_button(self)
	_check(b != null and (b as Button).text == "Inner Circle" and Hub.footer(self).is_ancestor_of(b), "Its button is in the hub's bottom row")
	var why := await Tap.tap(b)
	_check(why == "" and await S.at(self, "inner_circle"), "One tap opens it (%s, at %s)" % [why, S.router(self).current()])
	why = await S.tap(self, "TopBarBack")
	_check(why == "" and await S.at(self, "hub"), "Back returns to the hub (%s)" % why)
	current_scene.queue_free()
	await S.settle(self)


## The screen on its own at `size`.
func _open(size: Vector2i) -> Control:
	root.size = size
	var scene: Control = load("res://scenes/InnerCircleScene.tscn").instantiate()
	root.add_child(scene)
	await S.settle(self, 6)
	return scene


func _close(scene: Node) -> void:
	scene.queue_free()
	await S.settle(self)


## A phone: a page under each tab, the Council's loyalties, and a name that opens his profile, which
## Back closes before the screen.
func _test_phone_pages() -> void:
	_career()
	_sour(5, 1)
	var scene := await _open(Vector2i(390, 844))
	var rows := Circle.council_rows(self, scene)
	var men: Array = _council.call("members", _state, CLUB)
	_check(rows.size() == men.size() and rows.size() == 7, "Seven people round the table (%d)" % rows.size())
	for i in mini(rows.size(), men.size()):
		_check(Circle.words(rows[i], "PersonName") == str(men[i]["name"]) and Circle.words(rows[i], "Figure") == str(_council.call("loyalty", _state, men[i])),
				"%s and his loyalty" % str(men[i]["name"]))
	_check(await Tap.tap(rows[0]) == "" and scene.call("handle_back"), "A coach opens his profile, and Back closes it")
	await S.settle(self)
	_check(await Tap.tap(Circle.tab(self, "players", scene)) == "", "The players' tab")
	await S.settle(self)
	_check(Circle.page(self, "Council", scene) == null and Circle.player_rows(self, scene).size() == (_view.call("players", _state)["rows"] as Array).size(),
			"A row for every player with something to say")
	_check(await Tap.tap(Circle.player_rows(self, scene)[0]) == "" and scene.call("handle_back"), "A player opens his profile, and Back closes it")
	await S.settle(self)
	_check(not scene.call("handle_back"), "Then Back leaves")
	var t := Circle.tab(self, "groups", scene) as Button
	_check(t.text == "Groups · 1", "The tab counts the groups (%s)" % t.text)
	_check(await Tap.tap(t) == "", "The groups' tab")
	await S.settle(self)
	_check(Circle.group_rows(self, scene).size() == 1 and Circle.ties(self, scene).size() > 0, "The group, then the ties")
	await _close(scene)


## A coach gone: his seat says the job is open and a tap goes to its shortlist.
func _test_open_job() -> void:
	_career()
	var c: Dictionary = _state.club_staff(CLUB)["MID"]
	c["status"] = "free"
	c["club"] = ""
	_state.staff_vacancies = [{"job": "MID", "reason": ""}]
	S.router(self).go("inner_circle")
	_check(await S.at(self, "inner_circle"), "At the Inner Circle")
	var row := S.find(self, "Vacant_MID")
	_check(row != null and Circle.words(row, "PersonName") == "Midfield coach" and Circle.words(row, "Mood") == "Job open", "The open seat is on the page")
	_check(S.find(self, "Council_MID") == null and Circle.council_rows(self).size() == 6, "And the six who are left")
	_check(await Tap.tap(row) == "" and await S.at(self, "staff"), "A tap goes to the shortlist")
	current_scene.queue_free()
	await S.settle(self)


## A PC has all three side by side, with no tabs.
func _test_pc_columns() -> void:
	_career()
	var scene := await _open(Vector2i(1280, 720))
	_check(Circle.tab(self, "council", scene) == null, "No tabs on a PC")
	var left := -1.0
	for key in ["Council", "Players", "Groups"]:
		var page := Circle.page(self, key, scene)
		_check(page != null and page.get_global_rect().position.x > left, "%s stands in its own column" % key)
		if page != null:
			left = page.get_global_rect().position.x
	_check(S.find(self, "NoGroups", scene) != null, "With no groups it says so")
	await _close(scene)


## Looking is free: opening every page leaves the career as it was.
func _test_looking_changes_nothing() -> void:
	_career()
	_sour(5, 1)
	var now := func() -> int: return hash([_state.relations, _state.factions, _state.bonds, _state.council, _state.coach_standing, _state.my_list])
	# The first read makes old saves whole (Council, Bonds); after it nothing moves.
	await _close(await _open(Vector2i(1280, 720)))
	var before: int = now.call()
	await _close(await _open(Vector2i(1280, 720)))
	_check(now.call() == before, "Nothing in the career moved")


## Every line follows the copy rules.
func _test_words() -> void:
	_career()
	_sour(5, 6)
	var scene := await _open(Vector2i(1280, 720))
	var labels := scene.find_children("*", "Label", true, false)
	_check(labels.size() > 40, "The page has its lines (%d)" % labels.size())
	for l: Label in labels:
		var bad: Array = _copy.call("check", l.text)
		_check(bad.is_empty(), "\"%s\": %s" % [l.text, bad])
	await _close(scene)


## The largest text on small phones: the hub's five buttons and every line of the screen stay inside.
func _test_fits() -> void:
	_career()
	_sour(6, 6)
	var was: float = _kit.get("text_scale")
	for case in [[Vector2i(390, 844), 1.0], [Vector2i(360, 740), 1.0], [Vector2i(390, 844), 1.3], [Vector2i(360, 740), 1.3], [Vector2i(960, 540), 1.0]]:
		_kit.set("text_scale", case[1])
		var at := "%s at %s" % [case[0], case[1]]
		root.size = case[0]
		var hub: Control = load("res://scenes/HubScene.tscn").instantiate()
		root.add_child(hub)
		await S.settle(self, 6)
		for b: Button in Hub.footer(self, hub).get_children():
			_check(b.get_global_rect().end.x <= float(case[0].x) + 0.5 and b.get_global_rect().end.y <= float(case[0].y) + 0.5,
					"%s stays on the hub, %s" % [b.text, at])
			_check(b.size.y >= 44.0, "%s is a thumb high, %s" % [b.text, at])
		await _close(hub)
		var scene := await _open(case[0])
		for key in (["council", "players", "groups"] if case[0].x < 700 else [""]):
			if key != "":
				(Circle.tab(self, key, scene) as Button).pressed.emit()
				await S.settle(self, 6)
			for l: Label in scene.find_children("*", "Label", true, false):
				if l.is_visible_in_tree():
					_check(l.get_global_rect().end.x <= float(case[0].x) + 0.5, "\"%s\" stays on the page, %s" % [l.text, at])
		await _close(scene)
	_kit.set("text_scale", was)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
