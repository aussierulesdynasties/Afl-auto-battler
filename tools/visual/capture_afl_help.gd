extends SceneTree
## Visual review tool for AFL help (row 195): the off-season line, the draft board's picks
## and the five money questions on the press screen. Windowed (C:/kt/gpu_slot.sh):
##   godot --windowed --path . --script tools/visual/capture_afl_help.gd -- --out <prefix> --size 390x844
## Essendon, helped with West Coast after the 2027 season. Never touches a real save.

var _out := "afl_help"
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
	print("HELPCAP %s found=%s" % [node_name, str(t != null)])
	var up: Node = t
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	if up != null:
		var box: ScrollContainer = up
		box.scroll_vertical = maxi(0, int(t.global_position.y - box.global_position.y + box.scroll_vertical - 70))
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
	state.save_path = "user://capture_afl_help.save"
	state.settings_path = "user://capture_afl_help.cfg"
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		state.set_setting("seen_%s_intro" % key, true)
	UK.apply_palette()
	root.size = Vector2i(_w, _h)
	root.gui_disable_input = true
	DisplayServer.window_set_size(Vector2i(_w, _h))
	load("res://scripts/ui/Feel.gd").force_phone = _w < _h
	state.reset()
	state.career_seed = 2026
	state.replay_seed = 2026
	state.start_season("ESS", db.club_list("ESS"))
	state.tutorials = false
	var bg := ColorRect.new()
	bg.color = UK.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	await _press(state, db)
	state.season.round_index = state.season.fixture.size()
	for code in state.season.ladder:
		state.season.ladder[code]["w"] = {"ESS": 3, "WCE": 2}.get(str(code), 10)
	state.afl_help = {"year": int(state.season_year) - 1, "bad": {"ESS": 2, "WCE": 2}, "given": {}}
	state.open_offseason()
	for item in state.news:
		if str(item["text"]).contains("The AFL gives"):
			print("NEWS ", item["text"])
	var off = load("res://scenes/OffseasonScene.tscn").instantiate()
	root.add_child(off)
	off.set("_tab", "contracts")
	off.call("_build")
	await _frames(6)
	await _to(off, "AflHelpPick")
	await _save("offseason")
	off.queue_free()
	await _frames(4)
	# Room on the list, so the night stops at our picks.
	for i in range(8):
		state.my_list.pop_back()
	state.season.lists["ESS"] = state.my_list
	state.draft_meeting_year = int(state.season_year)
	print("DRAFT ", state.begin_intake_draft())
	var draft = load("res://scenes/DraftScene.tscn").instantiate()
	root.add_child(draft)
	await _frames(10)
	for tab in ["order", "squad"]:
		draft.call("_show_board")
		await _frames(6)
		draft.call("_select_tab", tab)
		await _frames(10)
		# How a pick was got stands behind its row: a tap shows it.
		var row: Node = draft.find_child("CompPick", true, false) if tab == "order" else null
		while row != null and not str(row.name).begins_with("OrderRow_"):
			row = row.get_parent()
		if row != null:
			(row as Button).emit_signal("pressed")
			await _frames(6)
		await _to(draft, "CompPick" if tab == "order" else "MyPicks")
		await _save("draft_" + tab)
	for l in draft.find_children("*", "Label", true, false):
		if (l as Label).text.contains("AFL help"):
			print("BOARD ", (l as Label).text, " visible=", (l as Label).is_visible_in_tree())
	quit(0)


func _press(state, db) -> void:
	var MC = load("res://scripts/sim/MediaConference.gd")
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var man: Dictionary = state.my_list[0]
	var who: String = db.player_display_name(man)
	var cases := {
		"press_cap": {"breach": "$1.1m"},
		"press_help_us": {"afl_help": {"name": db.club_name("ESS"), "mine": true}},
		"press_help_rival": {"afl_help": {"name": db.club_name("WCE"), "mine": false}},
		"press_great": {"contract": {"name": who, "wage": "$1.2m", "great": true}},
		"press_poor": {"contract": {"name": who, "wage": "$1.2m", "great": false}},
	}
	for tag in cases:
		var ctx := {"club": "ESS", "opponent_name": db.club_name("CAR"), "round": 5, "year": int(state.season_year),
				"result": {"home": "ESS", "away": "CAR", "goals": [13, 11], "behinds": [12, 9], "score": [90, 75],
				"quarters": [[20, 18], [25, 20], [22, 19], [23, 18]]}}
		ctx.merge(cases[tag])
		var conf: Dictionary = MC.pick(ctx, {})
		conf["opp"] = db.club_name("CAR")
		conf["lead"] = MC.lead_in(str(conf["journalist"]), state.press_standing(str(conf["journalist"])))
		state.media_conference = conf
		var press = load("res://scripts/ui/PressScene.gd").embed(host)
		await _frames(6)
		var scene = root.find_child("MediaConferenceVignette", true, false)
		if scene != null:
			scene.call("finish_now")
		await _frames(30)
		await _save(tag)
		var go: Button = press.get("_answer_go")
		if tag == "press_poor" and go != null:
			go.pressed.emit()
			await _frames(30)
			await _save(tag + "_answers")
		press.queue_free()
		state.media_conference = {}
		await _frames(4)
	host.queue_free()
