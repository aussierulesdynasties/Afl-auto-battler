extends SceneTree
## Review clips for row 229 phase 4, on a phone, dark, at game speed. Through
## capture.yml with movie_maker (30 fps):
##   gh workflow run capture.yml -f tool=capture_club_night -f movie_maker=true -f resolution=390x844 -f args="--part club"
## A season really played from Round 1 (fixed seed) by a club that misses the
## finals, so every name, vote and stop is the game's own.
## --part club: after Round 24 (AFL Awards night seen) the hub opens your club's
##   best-and-fairest night by itself; the count is watched live for a few
##   games, tapped through with Next game, the last games watched live, then
##   Reveal winner, his beat, Continue to the top three, Done back to the hub.
##   Stills: opening, live, run_home, result, winner, top_three, hub_after.
## --part norm: the finals played week by week to Grand Final week (the nights
##   seen), then the Grand Final simmed from the hub: the Norm Smith Medal on the
##   dais with the siren, Continue, then the premiership cup.
##   Stills: before_gf, norm_smith, norm_rest, cup.
## Drives the controls by their handlers (the real taps are proven in
## tests/run_awards_night_tests.gd and tests/run_premiership_tests.gd). Never
## touches a real save.

var _w := 390
var _h := 844
var _club := "WCE"
var _part := "club"
var _out := "club_night"
var _gs: Node
var _film := ""   # while filming, every drawn frame is saved as <out>_fNNNN.png
var _frame := 0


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


## How far the count's page runs past its screen, in px (0 = it fits).
func _over() -> float:
	var n := _view()
	while n != null and not (n is ScrollContainer):
		n = n.get_parent()
	if n == null:
		return 0.0
	var sc := n as ScrollContainer
	return sc.get_v_scroll_bar().max_value - sc.size.y


## Filming (under the movie maker, which fixes the clock at 30 fps): the
## viewport itself, frame by frame, at the phone size the game drew it.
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


## Waits (at most 20 s) for a node named `name` under the root.
func _wait_for(name: String) -> Node:
	for i in range(600):
		var n := root.find_child(name, true, false)
		if n != null:
			return n
		await process_frame
	print("never came: ", name)
	return null


## One week on, the nights of that week seen, as a coach who watched them.
func _week(nights: Array) -> void:
	_gs.advance()
	if int(_gs.awards_nights.get("year", 0)) == int(_gs.season_year):
		for k in nights:
			if _gs.awards_nights.has(k):
				_gs.awards_nights[k] = "done"


func _quiet() -> void:
	_gs.week_events = []
	_gs.media_conference = {}
	_gs.event_sheets = false
	if not _gs.training_report.is_empty():
		_gs.training_report["dismissed"] = true


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		match str(a[i]):
			"--out":
				_out = str(a[i + 1])
			"--club":
				_club = str(a[i + 1])
			"--part":
				_part = str(a[i + 1])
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
	_gs.save_path = "user://capture_club_night.save"
	_gs.settings_path = "user://capture_club_night.cfg"
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_gs.set_setting("seen_%s_intro" % key, true)
	_gs.set_setting("seen_weekly_loop_intro", true)
	_gs.reset()
	_gs.career_seed = 2026
	_gs.replay_seed = 2026
	_gs.start_season(_club, db.club_list(_club))
	var cn: GDScript = load("res://scripts/ui/ClubNight.gd")
	var bn: GDScript = load("res://scripts/ui/BrownlowNight.gd")
	var guard := 0
	if _part == "norm":
		# To Grand Final week, every night of the way seen.
		while not bn.gf_week(_gs.season) and not _gs.season.is_season_over() and guard < 40:
			_week(["afl", "club", "brownlow"])
			guard += 1
		_gs.awards_nights["brownlow"] = "done"
		var top: Array = _gs.season.finals.get("top", [])
		print("season ", _gs.season_year, " gf week ", bn.gf_week(_gs.season), " ours in finals ", top.has(_club),
				" nights ", _gs.awards_nights)
	else:
		while not cn.opens_itself() and not _gs.season.is_season_over() and guard < 40:
			_week(["afl"])
			guard += 1
		print("season ", _gs.season_year, " club night ", cn.state(), " opens ", cn.opens_itself(),
				" rows ", cn.rows().map(func(r): return [str(r.get("name", r.get("id", ""))), int(r.get("bf", 0))]))
	_quiet()

	if Engine.get_write_movie_path() != "":
		_film = _out
		process_frame.connect(_save_frame)
	router.stack = ["main"]
	router.go("hub")
	if _part == "norm":
		await _on(router, "hub")
		await _secs(2.0)
		await _shot("before_gf")
		_press("SimFinalsWeek")
		await _wait_for("NormSmithBeat")
		await _secs(1.0)
		await _shot("norm_smith")
		await _secs(3.0)
		await _shot("norm_rest")
		_press("BeatContinue")
		await _wait_for("CeremonyContinue")
		await _secs(3.0)
		await _shot("cup")
		await _secs(3.0)
		quit()
		return

	# The hub opens the night by itself, the first time after your last game.
	await _on(router, "club_night")
	await _secs(2.5)
	await _shot("opening")
	# Watched live for a few games, with the stops.
	_press("CountWatch")
	while _view() != null and int(_view().current()) < 4:
		await process_frame
	await _secs(0.5)
	await _shot("live")
	print("live: page over by ", _over(), " px")
	if bool(_view().live):
		_press("CountWatch")
	# Tapped through to the last three games, which are watched live.
	while _view() != null and int(_view().get("rounds")) < int(_view().get("steps").size()) - 3:
		_press("AwardsNext")
		await _secs(0.4)
	if not bool(_view().live):
		_press("CountWatch")
	while _view() != null and not _view().done():
		await process_frame
	await _shot("run_home")
	print("run home: page over by ", _over(), " px")
	await _secs(2.0)
	await _shot("result")
	# The winner's beat, then the top three.
	_press("AwardsNext")
	await _wait_for("ClubWinnerBeat")
	await _secs(3.0)
	await _shot("winner")
	_press("BeatContinue")
	await _wait_for("ClubTopThree")
	await _secs(1.5)
	await _shot("top_three")
	await _secs(1.5)
	_press("AwardsNext")
	await _on(router, "hub")
	await _secs(2.0)
	await _shot("hub_after")
	quit()
