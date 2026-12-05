extends SceneTree
## Review capture for row 229 phase 2: AFL Awards night on a phone, dark.
## Needs a real renderer and a window (windowed, through C:/kt/gpu_slot.sh, off
## screen via override.cfg), or capture.yml:
##   godot --path . --script tools/visual/capture_awards_night.gd -- --size 390x844 --out <prefix> [--club GEE]
## A season really played from Round 1 (fixed seed), so every winner, number and
## line is the game's own. Drives the controls by their handlers (the real taps
## are proven in tests/run_awards_night_tests.gd). Writes <out>_<shot>.png:
## hub (the night's button over the week, after the night was opened and left),
## beat1_reveal (the first beat part way through its reveal), beat<N>_<art> (each
## beat's final frame, the All-Australian finale last), results and
## results_lower (the results sheet), brownlow_opening and brownlow_skipped
## (Brownlow night after the Grand Final: no Coleman line, no Rising Star break).
## Never touches a real save.

var _w := 390
var _h := 844
var _club := "GEE"
var _out := "awards_night"
var _gs: Node
var _host: Control


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _secs(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _shot(shot: String) -> void:
	await _frames(4)
	var img := root.get_viewport().get_texture().get_image()
	if img == null:
		print("no renderer: ", shot)
		return
	img.convert(Image.FORMAT_RGBA8)
	img.save_png("%s_%s.png" % [_out, shot])
	print("wrote ", _out, "_", shot, ".png")


func _press(c: Node, name: String) -> void:
	var b := c.find_child(name, true, false) as Button
	if b == null:
		print("missing button ", name)
		return
	b.emit_signal("pressed")
	await _frames(3)


func _scroll(c: Node, to: int) -> void:
	for n in c.find_children("*", "ScrollContainer", true, false):
		(n as ScrollContainer).scroll_vertical = to
	await _frames(6)


## Waits (at most 60 s) for the router to show `key` with its cover gone: a
## software renderer takes seconds to load the hub.
func _on(router: Node, key: String) -> void:
	var wipe := root.get_node_or_null("ScreenTransition")
	for i in range(3600):
		if router.call("current") == key and current_scene != null and current_scene.is_node_ready() 				and (wipe == null or not bool(wipe.get("busy"))):
			break
		await process_frame
	print("on ", key, ": ", router.call("current"), " ", current_scene)
	await _secs(1.0)


func _clear_host() -> void:
	for n in _host.get_children():
		n.free()
	await _frames(2)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		match str(a[i]):
			"--out":
				_out = str(a[i + 1])
			"--club":
				_club = str(a[i + 1])
			"--size":
				var wh := str(a[i + 1]).split("x")
				_w = int(wh[0])
				_h = int(wh[1])
	await process_frame
	_gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	load("res://scripts/ui/UiKit.gd").apply_palette()
	_gs.autosave_enabled = false
	_gs.save_path = "user://capture_awards_night.save"
	_gs.settings_path = "user://capture_awards_night.cfg"
	root.size = Vector2i(_w, _h)
	DisplayServer.window_set_size(Vector2i(_w, _h))
	_gs.reset()
	_gs.career_seed = 2026
	_gs.replay_seed = 2026
	_gs.start_season(_club, db.club_list(_club))
	var guard := 0
	while not _gs.season.is_regular_done() and guard < 40:
		_gs.advance()
		guard += 1
	var night_script: GDScript = load("res://scripts/ui/AwardsNight.gd")
	var beats: Array = night_script.beats(int(_gs.season_year))
	print("season ", _gs.season_year, " night ", _gs.awards_nights, " beats ",
			beats.map(func(b: Variant) -> String: return str((b as Dictionary)["award"])))

	# The hub after the night was opened and left: its button over the week.
	_gs.awards_nights["afl"] = "opened"
	_gs.week_events = []
	_gs.media_conference = {}
	router.stack = ["main"]
	router.go("hub")
	await _on(router, "hub")
	for s in root.find_children("EventSheet", "", true, false):
		var later := s.find_child("EventLater", true, false) as Button
		if later != null:
			later.emit_signal("pressed")
	load("res://scripts/ui/TrainingReportSheet.gd").close_top(current_scene)
	await _secs(1.0)
	# The hub's first-visit guide ("Our week") put away, as a coach would.
	for b in root.find_children("*", "Button", true, false):
		if (b as Button).text == "Got it" and (b as Button).is_visible_in_tree():
			(b as Button).emit_signal("pressed")
	await _secs(1.0)
	await _shot("hub")
	router.stack = ["main"]
	router.go("main")
	await _secs(1.0)

	_host = Control.new()
	root.add_child(_host)
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# The night from its first beat: one frame part way through the reveal,
	# then each beat's final frame.
	_gs.awards_nights["afl_beat"] = 0
	var n: Control = night_script.open(_host)
	await _secs(1.7)
	await _shot("beat1_reveal")
	var i := 1
	while n.get("beat") != null and is_instance_valid(n.get("beat")):
		var b: Control = n.get("beat")
		b.call("jump_to_rest")
		await _secs(0.6)
		await _shot("beat%d_%s" % [i, str((b.get("data") as Dictionary).get("art", ""))])
		await _press(b, "BeatContinue")
		await _frames(4)
		i += 1
	await _secs(0.6)
	await _shot("results")
	await _scroll(n, 100000)
	await _shot("results_lower")
	await _clear_host()

	# Played on to the Grand Final: Brownlow night without what the AFL night presented.
	guard = 0
	while not _gs.season.is_season_over() and guard < 10:
		_gs.advance()
		guard += 1
	var c: Control = load("res://scripts/ui/SeasonAwards.gd").open(_host)
	await _frames(8)
	await _shot("brownlow_opening")
	await _press(c, "CountSkipAll")
	await _secs(1.0)
	await _shot("brownlow_skipped")
	quit(0)
