extends SceneTree
## The DNA on the player screens (director, 18 Dec 2026: "Build the screens that show each player's
## DNA and tier, and bring me the look before anything merges"). Phone portrait 390x844, a fresh
## Western Bulldogs career that never touches a real save:
##   godot --path . --script tools/visual/capture_dna_screens.gd -- --out <prefix> [--only a,b]
## Writes <prefix>_<state>.png for: bont (Bontempelli, a Legend), richards (Ed Richards, four DNA),
## sellwood (one active, one dormant), treloar (dormant only), west (Gold and Silver), each with <name>_tap (the tap on his first DNA),
## training, selection.

const CLUB := "WBD"
var _out := "dna_screens"
var _only: PackedStringArray = []
var _state: Node
var _db: Node
var _router: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		if str(a[i]) == "--out":
			_out = str(a[i + 1])
		elif str(a[i]) == "--only":
			_only = str(a[i + 1]).split(",")
	await process_frame
	_state = root.get_node("GameState")
	_db = root.get_node("GameDB")
	_router = root.get_node("Router")
	_state.autosave_enabled = false
	_state.save_path = "user://capture_dna_screens.save"
	_state.settings_path = "user://capture_dna_screens.cfg"
	load("res://scripts/ui/UiKit.gd").apply_palette()
	root.size = Vector2i(390, 844)
	DisplayServer.window_set_size(Vector2i(390, 844))
	var intro_keys: Array = load("res://scripts/ui/FirstVisitIntro.gd").TEXT.keys()
	_fresh(intro_keys)

	for pair in [["bont", "Bontempelli"], ["richards", "Richards"], ["sellwood", "Sellwood"], ["treloar", "Treloar"], ["west", "West"]]:
		if not _want(str(pair[0])):
			continue
		var p := _named(str(pair[1]))
		if p.is_empty():
			print("missing ", pair[1])
			continue
		print("%s dna %s" % [pair[1], str(p.get("dna", []))])
		var sheet: Control = await _sheet(p)
		await _scroll_to(sheet, "DNA")
		await _shot(str(pair[0]))
		# The tap on his first DNA: how it plays, in the director's words.
		if _want(str(pair[0]) + "_tap"):
			var dna: GDScript = load("res://scripts/sim/PlayerDNA.gd")
			var first: Dictionary = dna.of(p)[0]
			var row: Control = sheet.find_child("DNA_" + dna.name_of(first).replace(" ", ""), true, false)
			load("res://scripts/ui/TraitLink.gd").open(row, dna.key(first))
			await _frames(20)
			await _shot(str(pair[0]) + "_tap")

	for scene in ["training", "selection"]:
		if not _want(scene):
			continue
		_router.stack = []
		_router.go(scene)
		await _frames(90)
		await _shot(scene)

	quit()


func _want(state: String) -> bool:
	return _only.is_empty() or _only.has(state) or (state.ends_with("_tap") and _only.has(state.trim_suffix("_tap")))


func _named(last: String) -> Dictionary:
	for q in _state.my_list:
		if str(q.get("last", "")) == last:
			return q
	return {}


func _fresh(intro_keys: Array) -> void:
	_state.reset()
	_state.career_seed = 4402
	_state.replay_seed = 4402
	_state.start_season(CLUB, _db.club_list(CLUB))
	_state.tutorials = false
	_state.week_events = []
	for key in intro_keys:
		_state.set_setting("seen_%s_intro" % key, true)


## Opens My list through the router, then the player's profile over it.
func _sheet(p: Dictionary) -> Control:
	_router.stack = []
	_router.go("main")
	var guard := 0
	while not _on("Main") and guard < 600:
		await process_frame
		guard += 1
	_router.go("list")
	guard = 0
	while not _on("List") and guard < 600:
		await process_frame
		guard += 1
	await _frames(30)
	var sheet: Control = load("res://scripts/ui/PlayerSheet.gd").open(current_scene, p)
	await _frames(20)
	return sheet


## Scrolls the sheet so the named part sits a third of the way down.
func _scroll_to(ui: Node, node_name: String) -> void:
	await _frames(8)
	var target: Control = ui.find_child(node_name, true, false)
	if target == null:
		print("missing ", node_name)
		return
	var sc: Node = target.get_parent()
	while sc != null and not (sc is ScrollContainer):
		sc = sc.get_parent()
	if sc != null:
		(sc as ScrollContainer).scroll_vertical = int(target.global_position.y - (sc as Control).global_position.y
				+ (sc as ScrollContainer).scroll_vertical - 260.0)
	await _frames(8)


func _on(scene: String) -> bool:
	return current_scene != null and current_scene.scene_file_path.contains(scene)


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _shot(name: String) -> void:
	await _frames(3)
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("%s_%s.png" % [_out, name])
	print("wrote %s_%s.png" % [_out, name])
