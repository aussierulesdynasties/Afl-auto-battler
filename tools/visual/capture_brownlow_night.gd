extends SceneTree
## Review clip for row 229 phase 3: Brownlow night in Grand Final week, on a
## phone, dark, at game speed. Through capture.yml with movie_maker (30 fps):
##   gh workflow run capture.yml -f tool=capture_brownlow_night -f movie_maker=true -f resolution=390x844
## A season really played from Round 1 (fixed seed) to Grand Final week, so every
## name, vote and stop is the game's own. The hub opens the night by itself, as it
## does for a coach; the count is watched live from Round 1 (rounds at a glance),
## a few rounds are tapped through with Next round, the last round is watched a
## game at a time, then Skip to the result, the medallist's walk-on and sparkles,
## and Done back to the hub. Drives the controls by their handlers (the real taps
## are proven in tests/run_awards_count_tests.gd). Also writes <out>_<shot>.png
## stills: opening, live, run_home, result, medallist, hub_after. Never touches a
## real save. `--full 1` watches the whole count live instead (no taps), so the
## clip shows the pace of every round.

var _w := 390
var _h := 844
var _club := "GEE"
var _out := "brownlow_night"
var _gs: Node
var _film := ""   # while filming, every drawn frame is saved as <out>_fNNNN.png
var _frame := 0
var _full := false  # --full 1: the whole count live, no rounds tapped through


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _secs(s: float) -> void:
	await create_timer(s).timeout


func _shot(shot: String) -> void:
	await _frames(2)
	var img := root.get_viewport().get_texture().get_image()
	if img == null:
		print("no renderer: ", shot)
		return
	img.convert(Image.FORMAT_RGBA8)
	img.save_png("%s_%s.png" % [_out, shot])
	print("wrote ", _out, "_", shot, ".png")


func _press(name: String) -> bool:
	var b := root.find_child(name, true, false) as Button
	if b == null or not b.is_visible_in_tree():
		print("missing button ", name)
		return false
	b.emit_signal("pressed")
	return true


func _view() -> Node:
	return root.find_child("AwardsCount", true, false)


## Filming (under the movie maker, which fixes the clock at 30 fps): the
## viewport itself, frame by frame, at the phone size the game drew it
## (capture.yml makes the clip from these, with the movie's sound).
func _save_frame() -> void:
	if _film == "":
		return
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s_f%04d.png" % [_film, _frame])
		_frame += 1


## Waits (at most 60 s) for the router to show `key` with its cover gone.
func _on(router: Node, key: String) -> void:
	var wipe := root.get_node_or_null("ScreenTransition")
	for i in range(1800):
		if router.call("current") == key and current_scene != null and current_scene.is_node_ready() \
				and (wipe == null or not bool(wipe.get("busy"))):
			break
		await process_frame
	print("on ", key, ": ", router.call("current"))


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		match str(a[i]):
			"--out":
				_out = str(a[i + 1])
			"--club":
				_club = str(a[i + 1])
			"--full":
				_full = str(a[i + 1]) == "1"
			"--size":
				var wh := str(a[i + 1]).split("x")
				_w = int(wh[0])
				_h = int(wh[1])
	root.size = Vector2i(_w, _h)
	DisplayServer.window_set_size(Vector2i(_w, _h))
	await process_frame
	_gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	load("res://scripts/ui/UiKit.gd").apply_palette()
	_gs.autosave_enabled = false
	_gs.save_path = "user://capture_brownlow_night.save"
	_gs.settings_path = "user://capture_brownlow_night.cfg"
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_gs.set_setting("seen_%s_intro" % key, true)
	_gs.set_setting("seen_weekly_loop_intro", true)
	_gs.reset()
	_gs.career_seed = 2026
	_gs.replay_seed = 2026
	_gs.start_season(_club, db.club_list(_club))
	var bn: GDScript = load("res://scripts/ui/BrownlowNight.gd")
	var guard := 0
	while not bn.opens_itself() and not _gs.season.is_season_over() and guard < 40:
		_gs.advance()
		if int(_gs.awards_nights.get("year", 0)) == int(_gs.season_year):
			_gs.awards_nights["afl"] = "done"
		guard += 1
	print("season ", _gs.season_year, " night ", _gs.awards_nights, " gf week ", bn.gf_week(_gs.season))
	_gs.week_events = []
	_gs.media_conference = {}
	_gs.event_sheets = false

	# The hub: the night opens by itself, the first time in Grand Final week.
	if Engine.get_write_movie_path() != "":
		_film = _out
		process_frame.connect(_save_frame)
	router.stack = ["main"]
	router.go("hub")
	await _on(router, "brownlow_night")
	await _secs(2.5)
	await _shot("opening")
	# Watched live from Round 1: its rounds read at a glance, with the stops.
	_press("CountWatch")
	while _view() != null and int(_view().current()) < 6:
		await process_frame
	await _secs(0.5)
	await _shot("live")
	await _secs(1.0)
	# A few rounds tapped through, then on to the run home (unless --full).
	if not _full:
		if bool(_view().live):
			_press("CountWatch")
		for i in range(3):
			await _secs(1.6)
			_press("AwardsNext")
		while _view() != null and int(_view().get("rounds")) < int(_view().get("steps").size()) - 1:
			_press("AwardsNext")
			await _frames(2)
		await _secs(1.2)
	# The last round, a game at a time.
	if not bool(_view().live):
		_press("CountWatch")
	while _view() != null and not _view().done():
		await process_frame
	await _shot("run_home")
	await _secs(2.0)
	await _shot("result")
	# The medallist walks on; the sparkles play once.
	_press("AwardsNext")
	await _secs(1.5)
	await _shot("medallist")
	await _secs(4.0)
	_press("AwardsNext")
	await _on(router, "hub")
	await _secs(2.0)
	await _shot("hub_after")
	quit()
