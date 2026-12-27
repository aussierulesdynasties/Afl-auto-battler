extends SceneTree
## Review capture for row V7 (navigation icons), phone 390 x 844: every word on
## the hub's foot with its icon, on the screens the game shows them: the hub in
## season, the pre-season week and the hub once the season is over. My list's
## player wears the club's guernsey, so --clubs films the in-season hub for each.
## --scale 3 films a 3x phone (1170 x 2532 pixels, the same 390 x 844 layout).
## Needs a real renderer:
##   godot --path . --rendering-method gl_compatibility --script tools/visual/capture_nav_icons.gd -- --out <dir> [--clubs MEL,COL] [--scale 3] [--season-only]
## Writes <dir>/nav_<club>_<screen>.png. A fresh career; never touches a real save.

const W := 390
const H := 844

var _out := "."
var _clubs := ["MEL"]
var _scale := 1
var _season_only := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	for i in range(a.size()):
		match str(a[i]):
			"--out":
				_out = str(a[i + 1])
			"--clubs":
				_clubs = str(a[i + 1]).split(",")
			"--scale":
				_scale = maxi(1, int(a[i + 1]))
			"--season-only":
				_season_only = true
	await process_frame
	var state = root.get_node("GameState")
	load("res://scripts/ui/UiKit.gd").apply_palette()
	state.autosave_enabled = false
	state.save_path = "user://capture_nav_icons.save"
	state.settings_path = "user://capture_nav_icons.cfg"
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(W, H) * _scale)
	await _frames(10)
	var layout = root.get_node("ScreenLayout")
	var density: float = layout.desktop_density(Vector2(root.size), DisplayServer.screen_get_scale(),
			DisplayServer.screen_get_dpi() if OS.get_name() == "Windows" else 0)
	layout.ui_scale = float(_scale) / maxf(1.0, density)
	layout._update_scale()
	await _frames(10)
	print("canvas ", root.get_visible_rect().size, " window ", root.size)

	for club in _clubs:
		# The hub in season: Training, My list, Coaching, Sim the week.
		_fresh(state, club)
		await _each("%s_season" % club, "Hub")
	if _season_only:
		quit(0)
		return

	# The pre-season's week: Sim to Round 1, My list, Training.
	_fresh(state, _clubs[0])
	state.open_preseason()
	load("res://tests/preseason_press.gd").to("week")
	await _each("%s_preseason" % _clubs[0], "PreSeason")

	# The hub once the season is over: Season review, Training, Coaching, Main menu.
	_fresh(state, _clubs[0])
	# The season below is played week by week: none is until the players' brain plays matches
	# (the dice are gone, row 233), so this loop would never end. Stop here, plainly.
	if not load("res://scripts/sim/MatchSim.gd").ENGINE_ON:
		push_error("capture_nav_icons: needs played matches; none until the players' brain plays matches (row 233)")
		quit(1)
		return
	while not state.season.is_regular_done():
		state.advance()
	state.ensure_finals()
	while not state.season.is_season_over():
		state.advance()
	state.season_awards["presentation_seen"] = true
	await _each("%s_over" % _clubs[0], "Hub")
	quit(0)


## A new career at the club, every first-visit intro already answered.
func _fresh(state, club: String) -> void:
	var db = root.get_node("GameDB")
	state.reset()
	state.career_seed = 2026
	state.replay_seed = 2026
	state.set_setting("seen_weekly_loop_intro", true)
	state.set_setting("seen_training_intro", true)
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		state.set_setting("seen_%s_intro" % key, true)
	state.start_season(club, db.club_list(club))
	state.tutorials = false


## The screen, reached from the main menu as a player would.
func _each(tag: String, scene: String) -> void:
	root.get_node("Router").stack = []
	root.get_node("Router").go("main")
	await _frames(6)
	root.get_node("Router").go("hub")
	await _settle(scene)
	await _close_popups()
	# A card's sheet can open a moment late: close that too.
	await _frames(30)
	await _close_popups()
	await _shot("%s/nav_%s.png" % [_out, tag])


func _settle(scene: String) -> void:
	var guard := 0
	while (current_scene == null or not current_scene.scene_file_path.contains(scene)) and guard < 600:
		await process_frame
		guard += 1
	await _frames(20)


## Close what the hub opened on arrival (a card's sheet, a note) the way a
## player would, with its own Later, Done or Close, so the foot is clear to see. The
## card itself stays on the hub, unanswered.
func _close_popups() -> void:
	for attempt in range(8):
		var shut := false
		for b in root.find_children("*", "Button", true, false):
			var button := b as Button
			if button.is_visible_in_tree() and button.text in ["Later", "Done", "Close"]:
				button.pressed.emit()
				shut = true
				break
		if not shut:
			return
		await _frames(30)


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _shot(path: String) -> void:
	# Wait out the screen change (the dot wipe) and any fade, then film.
	var wipe := root.get_node_or_null("ScreenTransition")
	var guard := 0
	while wipe != null and bool(wipe.get("busy")) and guard < 600:
		await process_frame
		guard += 1
	await _frames(60)
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	if img.save_png(path) != OK:
		push_error("could not save " + path)
	print("wrote ", path, " scene ", current_scene.name if current_scene != null else "-")
