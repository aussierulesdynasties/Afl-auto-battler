extends SceneTree
## Visual review tool for the board pitch and AFL help's money (row 195) on the off-season
## Budget tab: before asking, after a yes and a no, and a club that pays tax on it. Windowed:
##   godot --windowed --path . --script tools/visual/capture_board_pitch.gd -- --out <prefix> --size 390x844
## Never touches a real save.

var _out := "board_pitch"
var _w := 390
var _h := 844


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save(tag: String) -> void:
	await _frames(10)
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var path := "%s_%s.png" % [_out, tag]
	if img.save_png(path) != OK:
		push_error("could not save " + path)
	print("wrote ", path)


## Brings a named node near the top of its scroll box.
func _to(under: Node, node_name: String) -> void:
	var t: Control = under.find_child(node_name, true, false)
	print("PITCHCAP %s found=%s" % [node_name, str(t != null)])
	var up: Node = t
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	if up != null:
		var box: ScrollContainer = up
		box.scroll_vertical = maxi(0, int(t.global_position.y - box.global_position.y + box.scroll_vertical - 10))
	await _frames(4)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		match str(a[i]):
			"--out":
				_out = str(a[i + 1])
			"--size":
				_w = int(str(a[i + 1]).get_slice("x", 0))
				_h = int(str(a[i + 1]).get_slice("x", 1))
	await process_frame
	var state = root.get_node("GameState")
	var db = root.get_node("GameDB")
	var UK = load("res://scripts/ui/UiKit.gd")
	state.autosave_enabled = false
	state.save_path = "user://capture_board_pitch.save"
	state.settings_path = "user://capture_board_pitch.cfg"
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		state.set_setting("seen_%s_intro" % key, true)
	UK.apply_palette()
	root.size = Vector2i(_w, _h)
	root.gui_disable_input = true
	DisplayServer.window_set_size(Vector2i(_w, _h))
	# A scaled desktop would otherwise lay the screen out narrower than it is.
	var sl = root.get_node("ScreenLayout")
	sl.ui_scale = 96.0 / maxf(96.0, float(DisplayServer.screen_get_dpi()))
	sl.call("_update_scale")
	load("res://scripts/ui/Feel.gd").force_phone = _w < _h
	var bg := ColorRect.new()
	bg.color = UK.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	for shot in [["ESS", "ask", 62, 0], ["ESS", "yes", 62, 1], ["ESS", "no", 62, -1], ["COL", "taxed", 80, 0]]:
		await _shot(state, db, shot)
	quit(0)


## One club's Budget tab: [club, tag, confidence, 0 before asking / 1 a yes / -1 a no].
func _shot(state, db, shot: Array) -> void:
	state.reset()
	state.career_seed = 2026
	state.replay_seed = 2026
	state.start_season(shot[0], db.club_list(shot[0]))
	state.tutorials = false
	state.season.round_index = state.season.fixture.size()
	for code in state.season.ladder:
		state.season.ladder[code]["w"] = {"ESS": 3}.get(str(code), 10)
		state.season.ladder[code]["pts"] = 4 * int(state.season.ladder[code]["w"])
	state.afl_help = {"year": int(state.season_year) - 1, "bad": {"ESS": 2}, "given": {}}
	state.open_offseason()
	state.board["confidence"] = shot[2]
	for item in state.news:
		if str(item["text"]).contains("more for football"):
			print("NEWS ", item["text"])
	while int(shot[3]) != 0:
		var a: Dictionary = state.pitch_board()
		if bool(a["yes"]) == (int(shot[3]) == 1):
			break
		state.board_pitch.erase("asked")
		state.board["confidence"] = shot[2]
		state.career_seed += 1
	print("WHY ", state.board_why())
	var off = load("res://scenes/OffseasonScene.tscn").instantiate()
	root.add_child(off)
	off.set("_tab", "budget")
	off.call("_build")
	await _frames(6)
	await _save(str(shot[1]) + "_money")
	await _to(off, "BudgetPitch")
	# Before we ask it is a row: its page has the odds and both sides of asking.
	var ask := off.find_child("BudgetPitch", true, false) as Button
	if ask != null:
		ask.pressed.emit()
		await _frames(24)
	await _save(str(shot[1]))
	off.queue_free()
	await _frames(4)
