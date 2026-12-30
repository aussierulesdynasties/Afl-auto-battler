extends SceneTree
## The Inner Circle (row 215), staged: the club main screen with its button in the
## first week, then the Inner Circle at
## a phone's or a PC's size. Needs a real renderer:
##   godot --path . --script tools/visual/capture_inner_circle.gd -- --out /tmp/ic --size 390x844
## --size a phone's units (drawn at twice the pixels) or a PC window's pixels; --club CODE; --text 1.3
## (the text size); --start for the first week, else a career staged nine rounds in: men left out,
## promises kept and broken, advice taken and passed over, so every part has something to say.
## Writes <out>_hub.png and <out>_circle.png (a PC) or _council, _players and _groups (a phone).

var W := 390
var H := 844
var OUT := "/tmp/inner_circle"
var CLUB := "FRE"
var TEXT_SIZE := 1.0
var START := false


func _initialize() -> void:
	_run.call_deferred()


func _wait(n := 8) -> void:
	for i in n:
		await process_frame


func _shot(part: String) -> void:
	await _wait(12)
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png("%s_%s.png" % [OUT, part])
	print("wrote %s_%s.png" % [OUT, part])


func _open(path: String) -> Control:
	if current_scene != null:
		current_scene.queue_free()
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _wait(30)
	return scene


func _args() -> void:
	var a := OS.get_cmdline_user_args()
	START = a.has("--start")
	for i in range(a.size() - 1):
		match str(a[i]):
			"--out":
				OUT = str(a[i + 1])
			"--club":
				CLUB = str(a[i + 1])
			"--text":
				TEXT_SIZE = float(a[i + 1])
			"--size":
				W = int(str(a[i + 1]).get_slice("x", 0))
				H = int(str(a[i + 1]).get_slice("x", 1))


## Nine rounds in, by the game's own marks and its own faction rule.
func _stage(state: Node) -> void:
	var opinion = load("res://scripts/sim/Opinion.gd")
	var council = load("res://scripts/sim/Council.gd")
	var amb = load("res://scripts/sim/Ambitions.gd")
	var year: int = state.season_year
	state.season.round_index = 9
	var add := func(id: String, k: String, when: String) -> void:
		opinion.call("add", state.relations, opinion.call("player_key", id), k, year, when, CLUB)
	var by_ovr: Array = state.my_list.duplicate()
	var rating = load("res://scripts/sim/Rating.gd")
	by_ovr.sort_custom(func(a, b): return int(rating.call("ovr", a, 0)) > int(rating.call("ovr", b, 0)))
	for i in [1, 4]:
		add.call(str(by_ovr[i]["id"]), "promise_kept", "Round 6")
	add.call(str(by_ovr[7]["id"]), "picked_final", "Round 8")
	for i in range(24, 31):
		add.call(str(by_ovr[i]["id"]), "dropped_star", "Round 9")
		add.call(str(by_ovr[i]["id"]), "rival_picked", "Round 9")
	add.call(str(by_ovr[31]["id"]), "promise_broken", "Round 7")
	var men: Array = council.call("members", state, CLUB)
	for one in [[0, "advice_taken"], [0, "agenda_served"], [1, "advice_overruled"], [3, "agenda_crossed"], [4, "advice_taken"]]:
		opinion.call("add", state.relations, str(men[one[0]]["key"]), one[1], year, "Round 8", CLUB, 1.0, "card")
	for i in 5:
		opinion.call("add", state.relations, str(men[1]["key"]), "advice_overruled", year, "Round 8", CLUB, 1.0, "card%d" % i)
	var games := {}
	for p in state.my_list:
		games[str(p["id"])] = state.games_played(p)
		var a: Dictionary = amb.call("of", p, year)
		if str(a.get("k", "")) in ["bigger_role", "senior_spot", "win_now"]:
			a["have"] = 5 if str(a["k"]) != "senior_spot" else 6
			if str(a["k"]) == "senior_spot":
				a["state"] = "met"
		elif str(a.get("k", "")) == "milestone_push":
			a["have"] = mini(int(a["need"]) - 2, int(a["have"]) + 7)
	load("res://scripts/sim/Promises.gd").call("move", state, 6, -4, "Staged")
	for w in 8:
		load("res://scripts/sim/Factions.gd").call("round_tick", state, CLUB, state.my_list, true, games, state.story_week() - 7 + w)


func _run() -> void:
	_args()
	await process_frame
	var state = root.get_node("GameState")
	var db = root.get_node("GameDB")
	state.autosave_enabled = false
	state.save_path = "user://capture_inner_circle.save"
	state.settings_path = "user://capture_inner_circle.cfg"
	state.reset()
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		state.set_setting("seen_%s_intro" % key, true)
	var phone := W < H
	var real := Vector2i(W, H) * (2 if phone else 1)
	DisplayServer.window_set_size(real)
	root.size = real
	if phone:
		root.content_scale_factor = 2.0
	if TEXT_SIZE != 1.0:
		load("res://scripts/ui/UiKit.gd").set("text_scale", TEXT_SIZE)
	await _wait(3)
	state.replay_seed = 5512
	state.career_seed = 5512
	state.start_season(CLUB, db.club_list(CLUB))
	state.tutorials = false
	state.week_events = []
	await _open("res://scenes/HubScene.tscn")
	await _shot("hub")
	if not START:
		_stage(state)
	var scene := await _open("res://scenes/InnerCircleScene.tscn")
	if not phone:
		await _shot("circle")
	else:
		for page in ["council", "players", "groups"]:
			(scene.find_child("CircleTab_" + page, true, false) as Button).pressed.emit()
			await _wait(4)
			await _shot(page)
	quit()
