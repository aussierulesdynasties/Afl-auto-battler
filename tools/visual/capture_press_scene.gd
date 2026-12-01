extends SceneTree
## The full-screen press conference (row 105, item 7), for QC at phone size:
##   godot --path . --resolution 390x844 --windowed --script tools/visual/capture_press_scene.gd -- --out DIR [--club FRE] [--size 1920x1080]
## Writes DIR/press_muckraker_gate.png (a heavy loss, a fourth answer naming a
## player), DIR/press_rules_open.png (its rules tapped open),
## DIR/press_stats_gate.png (a close game, the record read on the gate)
## and DIR/press_result.png (the Muckraker answered). Vignettes on, so the room
## shows; each gate is saved once the question is up. On a phone the gate is
## the room's stage, and "Answer" leads on to DIR/press_muckraker_answers.png
## and DIR/press_stats_answers.png. Seeded; never touches a real save.


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


## Waits for the question to show (the room hands over to it), up to ~6 s.
func _question_up() -> bool:
	for i in range(360):
		await process_frame
		var q: Control = root.find_child("MediaQuestion", true, false)
		if q != null and q.is_visible_in_tree():
			await _frames(20)
			return true
	return false


## A phone's "Answer" pressed (the room's stage to the answers); false where
## there is none (a PC, or the room off).
func _to_answers() -> bool:
	var go: Button = root.find_child("MediaAnswerGo", true, false)
	if go == null or not go.is_visible_in_tree():
		return false
	go.emit_signal("pressed")
	await _frames(20)
	return true


func _shot(path: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(path)
	print("wrote ", path)


## How the gate's page fits the screen (no scroll, director): its height against
## what shows, then each piece's height, so a squeeze can be measured.
func _fit_report(what: String) -> void:
	var col: Control = root.find_child("MediaAnswers", true, false)
	var sc: Node = col
	while sc != null and not (sc is ScrollContainer):
		sc = sc.get_parent()
	if sc == null:
		return
	var page := (sc as ScrollContainer).get_child(0) as Control
	var shows := (sc as ScrollContainer).size.y
	print("%s: page %d tall, %d shows: %s" % [what, int(page.size.y), int(shows),
			"fits" if page.size.y <= shows + 0.5 else "scrolls %d" % int(page.size.y - shows)])
	# The screen's own pieces (bar, room band, pinned line, page), so the band's
	# height shows.
	for c in sc.get_parent().get_children():
		print("  screen %s %d%s" % [c.name, int((c as Control).size.y), "" if (c as Control).visible else " (hidden)"])
	for c in page.get_children():
		print("  %s %d" % [c.name, int((c as Control).size.y)])
	for c in col.get_children():
		print("    %s %d" % [c.name, int((c as Control).size.y)])


func _run() -> void:
	var out := "caps"
	var a := OS.get_cmdline_user_args()
	for i in range(a.size()):
		if str(a[i]).begins_with("--out="):
			out = str(a[i]).substr(6)
		elif str(a[i]) == "--out" and i + 1 < a.size():
			out = str(a[i + 1])
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	var state = root.get_node("GameState")
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	var MC = load("res://scripts/sim/MediaConference.gd")
	var club := "COL"
	var view := Vector2i(390, 844)
	for i in range(a.size() - 1):
		if str(a[i]) == "--club":
			club = str(a[i + 1])
		elif str(a[i]) == "--size":
			var wh := str(a[i + 1]).split("x")
			view = Vector2i(int(wh[0]), int(wh[1]))
	state.autosave_enabled = false
	state.save_path = "user://capture_press_scene.save"
	state.settings_path = "user://capture_press_scene.cfg"
	seed(2031)
	state.reset()
	state.career_seed = 2031
	state.replay_seed = 2031
	state.set_setting("seen_weekly_loop_intro", true)
	state.start_season(club, db.club_list(club))
	state.set_vignettes_on(true)
	# The canvas a player's screen gives the game: ScreenLayout would scale it by
	# this machine's display density, so undo that (as capture_story_card does).
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(view)
	root.size = view
	await _frames(10)
	var layout = root.get_node("ScreenLayout")
	layout.ui_scale = 1.0 / maxf(1.0, layout.desktop_density(Vector2(root.size), DisplayServer.screen_get_scale(),
			DisplayServer.screen_get_dpi() if OS.get_name() == "Windows" else 0))
	layout._update_scale()
	await _frames(10)
	# The Muckraker after a heavy loss; the fourth answer names a player.
	var named: Dictionary = state.my_list[3]
	state.media_conference = MC.pick({"club": club, "opponent_name": "Carlton", "round": 8,
			"year": int(state.season_year), "result": {"home": club, "away": "CAR", "score": [55, 101]},
			"named": {"heavy_loss": {"id": str(named["id"]), "name": str(db.player_display_name(named))}}}, {})
	state.media_conference["opp"] = "Carlton"
	router.stack = []
	router.go("press")
	if not await _question_up():
		push_error("capture_press_scene: the Muckraker's question did not show")
		quit(1)
		return
	_shot(out.path_join("press_muckraker_gate.png"))
	_fit_report("muckraker gate")
	# The rules paragraph opened by its tap (row 167), then put away again.
	var see: Button = root.find_child("MediaRulesTap", true, false)
	if see != null:
		see.emit_signal("pressed")
		await _frames(20)
		_shot(out.path_join("press_rules_open.png"))
		see.emit_signal("pressed")
		await _frames(10)
	if await _to_answers():
		_shot(out.path_join("press_muckraker_answers.png"))
		_fit_report("muckraker answers")
	# The answer that names him, scrolled into view, then answered for the result screen.
	var ans: Button = root.find_child("MediaAnswer_3", true, false)
	if ans == null:
		push_error("capture_press_scene: no fourth answer")
		quit(1)
		return
	var sc: Node = ans.get_parent()
	while sc != null and not (sc is ScrollContainer):
		sc = sc.get_parent()
	if sc != null:
		(sc as ScrollContainer).scroll_vertical = 100000
	await _frames(20)
	_shot(out.path_join("press_muckraker_named.png"))
	ans.emit_signal("pressed")
	# The room comes back on a phone and its camera settles.
	await _frames(60)
	if root.find_child("MediaOutcomeLine", true, false) == null:
		push_error("capture_press_scene: the result did not show")
		quit(1)
		return
	_shot(out.path_join("press_result.png"))
	# The Stats Geek after a close game, eight games in so the record reads.
	var row: Dictionary = state.season.ladder[club]
	row["w"] = 5
	row["l"] = 3
	row["pct"] = 104.2
	state.media_conference = MC.pick({"club": club, "opponent_name": "Carlton", "round": 9,
			"year": int(state.season_year), "result": {"home": club, "away": "CAR", "score": [80, 83],
			"team": [{"inside50": 54, "clearances": 36}, {"inside50": 41, "clearances": 38}]}}, {})
	state.media_conference["opp"] = "Carlton"
	router.stack = []
	router.go("hub")
	await _frames(10)
	router.stack = []
	router.go("press")
	if not await _question_up():
		push_error("capture_press_scene: the Stats Geek's question did not show")
		quit(1)
		return
	_shot(out.path_join("press_stats_gate.png"))
	if await _to_answers():
		_shot(out.path_join("press_stats_answers.png"))
	state.media_conference = {}
	quit(0)
