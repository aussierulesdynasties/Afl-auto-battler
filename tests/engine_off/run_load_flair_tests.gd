extends SceneTree
const Ovr := preload("res://tests/ovr.gd")
## godot --headless --path . --script tests/run_load_flair_tests.gd
## The load screens (row 121): the logo and the set shot go up on every wait with
## a line and on no plain wipe; the ball really flies and turns, and every kick
## crosses the goal line in the goals or the behinds; Reduced motion leaves it on
## the ground; the beats through the rollover change nothing in the results; the
## boot splash is ours; a finger still reaches the screen after the cover.
## Classes are reached through load() and autoload nodes.

var _state: Node
var _router: Node
var _db: Node
var _wipe: Node
var _season: GDScript
var _checks := 0
var _failures: Array[String] = []

const SUITE_SEED := 2027
## Home-and-away rounds _test_async_weeks_change_nothing plays before the finals.
const HOME_AWAY_WEEKS := 1
const Tap := preload("res://tests/tap.gd")


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_router = root.get_node("Router")
	_db = root.get_node("GameDB")
	_wipe = root.get_node("ScreenTransition")
	_season = load("res://scripts/sim/Season.gd")
	_state.autosave_enabled = false
	_state.event_sheets = false
	_state.save_path = "user://test_load_flair.save"
	_state.settings_path = "user://test_load_flair.cfg"
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_state.set_setting("seen_%s_intro" % key, true)
	_state.set_confirm_sim_round(false)
	await _t("_test_flair_only_with_a_line")
	await _t("_test_cover_shown_before_work")
	await _t("_test_stack_fits", [Vector2i(390, 844)])
	await _t("_test_stack_fits", [Vector2i(320, 568)])
	await _t("_test_stack_fits", [Vector2i(1280, 720)])
	# A 16:9 PC window (960x540 or 1280x720 on a high-density screen: the short
	# side capped at 320 units, ScreenLayout): the logo and shot shrink.
	await _t("_test_stack_fits", [Vector2i(569, 320)])
	_t("_test_every_kick_is_a_set_shot")
	_t("_test_ball_flies_and_turns")
	_t("_test_reduced_motion_rests")
	_t("_test_web_ball_rests")
	_t("_test_no_frames_by_hand_headless")
	_t("_test_boot_splash_is_ours")
	_t("_test_lines")
	_t("_test_logo_named_in_one_place")
	await _t("_test_beats_change_nothing")
	await _t("_test_async_weeks_change_nothing")
	await _t("_test_async_preseason_changes_nothing")
	await _t("_test_tap_after_cover")
	await _t("_test_browser_loads_under_the_line")
	await _t("_test_hub_warms_behind_the_menu")
	print(Ran.line("Load flair", self))
	if not _failures.is_empty():
		for f in _failures:
			print("FAIL: ", f)
		quit(1)
		return
	quit(0)


## Row V9: the logo file is named in GameLogo and nowhere else, and GameLogo says
## whether it is still the stand-in. Both screens that show it read it from there.
func _test_logo_named_in_one_place() -> void:
	var logo: GDScript = load("res://scripts/ui/GameLogo.gd")
	var file := str(logo.TEXTURE.resource_path).get_file()
	_check(file != "" and logo.TEXTURE.get_width() > 0, "the logo file loads (%s)" % file)
	_check(logo.PLACEHOLDER == file.contains("placeholder"),
			"GameLogo says the logo is a stand-in exactly while the file is one (%s)" % file)
	_check(Rect2(Vector2.ZERO, logo.TEXTURE.get_size()).encloses(logo.REGION),
			"the lettering's crop is inside the file")
	var named: Array[String] = []
	var users: Array[String] = []
	var dirs := ["res://scripts", "res://tests", "res://tools"]
	while not dirs.is_empty():
		var at: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(at):
			dirs.append(at.path_join(sub))
		for f in DirAccess.get_files_at(at):
			if not f.ends_with(".gd"):
				continue
			var text := FileAccess.get_file_as_string(at.path_join(f))
			if text.contains(file.get_basename()):
				named.append(at.path_join(f))
			if at.begins_with("res://scripts") and text.contains("GameLogo.art()"):
				users.append(f)
	_check(named == ["res://scripts/ui/GameLogo.gd"],
			"only GameLogo names the logo file (found in %s)" % [named])
	users.sort()
	_check(users == ["LoadFlair.gd", "Main.gd"],
			"the title screen and the load screens take the logo from GameLogo (%s)" % [users])


func _flair() -> Control:
	return _wipe.call("flair")


func _fresh() -> void:
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("FRE", _db.club_list("FRE"))
	_state.tutorials = false


func _test_flair_only_with_a_line() -> void:
	_wipe.set("test_cover", true)
	var seen := {"line": false, "plain": false, "logo_ok": false, "hook": false}
	await _wipe.call("run", "Playing Round 7...", func():
		await process_frame
		seen["line"] = _flair().visible
		var logo: TextureRect = _flair().get_node("LoadLogo")
		var art := logo.texture as AtlasTexture
		seen["logo_ok"] = art != null and art.atlas != null \
				and art.atlas == load("res://scripts/ui/GameLogo.gd").TEXTURE 				and art.region == load("res://scripts/ui/GameLogo.gd").REGION
		seen["hook"] = (_season.get("wait_hook") as Callable).is_valid())
	_check(seen["line"], "a wait with a line has the flair on it")
	_check(seen["logo_ok"], "the logo on it is the game's wordmark, not a fallback")
	_check(seen["hook"], "while it is up, blocking work can keep the ball moving")
	await _down()
	_check(not _flair().visible, "the flair leaves with the cover")
	_check(not (_season.get("wait_hook") as Callable).is_valid(), "and blocking work stops drawing")
	var done := [false]
	_wipe.call("cover", func():
		await process_frame
		seen["plain"] = _flair().visible
		done[0] = true)
	while not done[0]:
		await process_frame
	await _down()
	_check(not seen["plain"], "a plain wipe between screens stays plain: no flair")
	_wipe.set("test_cover", false)


## The set shot reaches the screen before the work starts (director,
## 2026-11-10: "a grey screen for a few seconds then for a split second the
## anim"): the frame that drew it has returned before the work runs, so a
## browser has shown it; and a screen building itself under the cover gives the
## ball a chance to move with every node it adds.
func _test_cover_shown_before_work() -> void:
	_wipe.set("test_cover", true)
	var seen := {}
	await _wipe.call("run", "Loading our list...", func():
		seen["frame"] = Engine.get_process_frames()
		seen["line_frame"] = int(_wipe.get("line_frame"))
		seen["shot"] = _flair().visible and bool(_wipe.call("line_visible"))
		seen["hooked"] = root.get_tree().node_added.is_connected(Callable(_wipe, "_on_node_added"))
		var beats: int = int(_wipe.get("node_beats"))
		var box := VBoxContainer.new()
		for i in range(5):
			box.add_child(Label.new())
		root.add_child(box)
		seen["beats"] = int(_wipe.get("node_beats")) - beats
		box.queue_free())
	await _down()
	_check(seen.get("shot", false), "the work starts with the line and the set shot up")
	_check(int(seen.get("frame", -1)) > int(seen.get("line_frame", 0)),
			"and after the frame that drew them returned (line in frame %s, work in %s)" % [
			seen.get("line_frame"), seen.get("frame")])
	_check(seen.get("hooked", false), "while the line is up, a screen adding nodes keeps the ball moving")
	_check(int(seen.get("beats", 0)) == 6, "one chance per node added (%s)" % seen.get("beats"))
	_check(not root.get_tree().node_added.is_connected(Callable(_wipe, "_on_node_added")),
			"and the hook comes off with the cover")
	_wipe.set("test_cover", false)


func _down() -> void:
	var t0 := Time.get_ticks_msec()
	while bool(_wipe.get("busy")) and Time.get_ticks_msec() - t0 < 20000:
		await process_frame


## Logo, shot and line on screen, in that order, overlapping nothing.
func _test_stack_fits(view: Vector2i) -> void:
	root.size = view
	await process_frame
	_wipe.set("test_cover", true)
	var at := {}
	await _wipe.call("run", "Playing the qualifying and elimination finals...", func():
		await process_frame
		var logo: Control = _flair().get_node("LoadLogo")
		var stage: Control = _flair().get_node("LoadStage")
		var line: Label = _wipe.get_node("CoverLine")
		at["logo"] = logo.get_global_rect()
		at["stage"] = stage.get_global_rect()
		at["line_top"] = line.get_global_rect().position.y
		at["line_h"] = line.get_minimum_size().y)
	await _down()
	_wipe.set("test_cover", false)
	var who := "%dx%d" % [view.x, view.y]
	var logo: Rect2 = at["logo"]
	var stage: Rect2 = at["stage"]
	var window := Rect2(Vector2.ZERO, Vector2(view))
	_check(window.encloses(logo), "%s: the logo is on screen (%s)" % [who, logo])
	_check(window.encloses(stage), "%s: the shot is on screen (%s)" % [who, stage])
	_check(logo.end.y <= stage.position.y, "%s: the logo sits clear above the shot" % who)
	_check(stage.end.y <= float(at["line_top"]), "%s: the line sits clear below the shot" % who)
	_check(float(at["line_top"]) + float(at["line_h"]) <= float(view.y), "%s: the longest line fits, wrapped" % who)
	var aspect: float = load("res://scripts/ui/GameLogo.gd").aspect()
	var full_logo_h := roundf(minf(420.0, float(view.x) - 64.0) * aspect)
	if logo.size.y >= full_logo_h:
		_check(stage.size.x >= 120.0, "%s: the shot is big enough to read" % who)
	else:
		# Too short for both at full size (director, 2026-11-25: "shrink to
		# fit"): they shrink together, and only as far as the line needs.
		var full_stage_h := roundf(minf(minf(float(view.x) - 64.0, 300.0) * 0.68, float(view.y) * 0.3))
		_check(absf(stage.size.y / logo.size.y - full_stage_h / full_logo_h) < 0.02,
				"%s: the logo and shot shrink together (%.3f vs %.3f)" % [who, stage.size.y / logo.size.y, full_stage_h / full_logo_h])
		_check(logo.position.y <= 17.0, "%s: shrunk just enough: the stack starts at the top margin (%s)" % [who, logo.position.y])


func _test_every_kick_is_a_set_shot() -> void:
	var flair := _flair()
	flair.call("open", "FRE", false)
	var from: Array = flair.get("KICK_FROM")
	var to: Array = flair.get("KICK_TO")
	_check(from.size() == to.size() and to.size() == 6, "six kicks in the loop")
	var goals := 0
	for k in range(to.size()):
		var w: float = absf(float(to[k]))
		_check(w < 3.0, "kick %d crosses the goal line inside the behind posts" % k)
		if w < 1.0:
			goals += 1
		else:
			_check(w > 1.15, "kick %d is clear of the goal post" % k)
	_check(goals == 5, "five goals and one behind (%d)" % goals)
	flair.set("hand_clock_ms", -1)
	flair.call("close")


func _test_ball_flies_and_turns() -> void:
	var flair := _flair()
	flair.call("open", "FRE", false)
	flair.set("_still", false)
	var steps := []
	for ms in [100, 400, 700, 1000, 1300]:
		flair.set("hand_clock_ms", ms)
		flair.call("tick")
		var f: Dictionary = flair.call("flight", float(ms) / 1500.0, 0)
		steps.append({"at": flair.get("ball_at"), "turn": flair.get("ball_turn"), "half": f["half_len"], "gap":
				(f["shadow_at"] as Vector2).y - (f["at"] as Vector2).y})
	_check(steps.size() == 5, "five moments of one kick")
	for i in range(1, steps.size()):
		_check(steps[i]["at"] != steps[i - 1]["at"], "the ball moves between moments %d and %d" % [i - 1, i])
		_check(float(steps[i]["turn"]) > float(steps[i - 1]["turn"]), "it keeps turning (%d)" % i)
		_check(float(steps[i]["half"]) < float(steps[i - 1]["half"]), "it shrinks going away (%d)" % i)
	for i in range(steps.size()):
		_check(float(steps[i]["gap"]) > 0.0, "it is above its own shadow, in the air (%d)" % i)
	var turns: float = float(flair.get("TURNS"))
	_check(turns >= 2.0, "end over end, at least twice a kick (%s)" % turns)
	# After the flight, before the next kick: no ball left hanging.
	flair.set("hand_clock_ms", 1600)
	var moved_to: Vector2 = flair.get("ball_at")
	flair.call("tick")
	_check(flair.get("ball_at") == moved_to, "between kicks the ball is not moved")
	flair.set("hand_clock_ms", -1)
	flair.call("close")


func _test_reduced_motion_rests() -> void:
	var flair := _flair()
	flair.call("open", "FRE", true)
	var a: Vector2 = flair.get("ball_at")
	flair.call("tick")
	_check(flair.get("ball_at") == a, "Reduced motion: the ball does not move")
	var stage: Control = flair.get_node("LoadStage")
	_check(a.y > stage.size.y * 0.8, "and it sits on the ground, not in the air (%s of %s)" % [a.y, stage.size.y])
	flair.call("close")


## A browser shows stills for a blocking wait (a skip draws one a week): the
## ball rests on the turf there, so no still has it hanging in the air.
func _test_web_ball_rests() -> void:
	var flair := _flair()
	var stage: Control = flair.get_node("LoadStage")
	flair.set("web_still", true)
	flair.call("open", "FRE", false)
	var a: Vector2 = flair.get("ball_at")
	flair.call("tick")
	_check(flair.get("ball_at") == a and a.y > stage.size.y * 0.8,
			"in a browser the ball sits still on the ground (%s of %s)" % [a.y, stage.size.y])
	flair.set("web_still", false)
	flair.call("close")
	flair.set("hand_clock_ms", 500)
	flair.call("open", "FRE", false)
	_check((flair.get("ball_at") as Vector2).y < stage.size.y * 0.8, "elsewhere it is kicked (%s)" % flair.get("ball_at"))
	flair.set("hand_clock_ms", -1)
	flair.call("close")


func _test_no_frames_by_hand_headless() -> void:
	var before: int = int(_wipe.get("pumped_frames"))
	_wipe.call("keep_moving")
	_check(int(_wipe.get("pumped_frames")) == before, "no cover up: no frame is drawn by hand")


func _test_boot_splash_is_ours() -> void:
	var path := str(ProjectSettings.get_setting("application/boot_splash/image", ""))
	_check(path.ends_with("boot_splash.png") and FileAccess.file_exists(path), "the boot splash is our image (%s)" % path)
	# The square stands in the middle of the window, the rest painted in bg_color: the picture's own
	# edge is that colour all the way round, so no window shows where it ends.
	var picture := Image.new()
	var read := picture.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	var bg: Color = ProjectSettings.get_setting("application/boot_splash/bg_color", Color.BLACK)
	var off: Array[String] = []
	var far := picture.get_size() - Vector2i.ONE
	for i in 21:
		var along := Vector2i(Vector2(far) * float(i) / 20.0)
		for at in [Vector2i(along.x, 0), Vector2i(along.x, far.y), Vector2i(0, along.y), Vector2i(far.x, along.y)]:
			var edge := picture.get_pixelv(at)
			if absf(bg.r - edge.r) >= 0.01 or absf(bg.g - edge.g) >= 0.01 or absf(bg.b - edge.b) >= 0.01:
				off.append("%s %s" % [at, edge.to_html(false)])
	_check(read == OK and off.is_empty(), "its edge is the window's colour round it, %s (%s)" % [bg.to_html(false), ", ".join(off.slice(0, 4))])


func _test_lines() -> void:
	var lines: Dictionary = _router.get("LINES")
	_check(lines.has("draft"), "draft night has its own line on the cover")


## The whole of a rollover with something on the hook is the same league as
## without it, and the hook was called through it.
func _test_beats_change_nothing() -> void:
	# The first career in a process comes out different from every one after it,
	# hook or no hook (measured: none A, none B, hook B, none B), so it is played
	# and thrown away and the comparison is between two later ones.
	_rollover()
	var without: String = _rollover()
	var calls := [0]
	var hook := func(): calls[0] += 1
	_season.set("wait_hook", hook)
	var with_hook: String = _rollover()
	_season.set("wait_hook", Callable())
	_check(calls[0] >= 10, "the rollover beats through its steps (%d)" % calls[0])
	_check(without != "" and without == with_hook, "the same league either way (%s / %s)" % [without, with_hook])


## Sim the week and a skip play the week's matches on threads while frames
## draw (advance_async): every score of a season, finals too, and the ladder
## come out exactly as advance() plays them.
func _test_async_weeks_change_nothing() -> void:
	var played_sync: String = await _season_scores(false)
	var played_async: String = await _season_scores(true)
	_check(played_sync != "" and played_sync == played_async,
			"the same season either way (%s / %s)" % [played_sync.md5_text(), played_async.md5_text()])
	_check(played_async.contains("GF"), "the finals were played too")


func _season_scores(threaded_frames: bool) -> String:
	_fresh()
	seed(SUITE_SEED)
	var frames := [0]
	var count := func(): frames[0] += 1
	process_frame.connect(count)
	var weeks := 0
	while not _state.season.is_season_over():
		# One home-and-away round, then straight to the finals: both kinds of
		# week are played both ways, without a whole season of matches.
		if weeks == HOME_AWAY_WEEKS and not _state.season.is_regular_done():
			_state.season.round_index = _state.season.fixture.size()
		if threaded_frames:
			await _state.advance_async()
		else:
			_state.advance()
		weeks += 1
	process_frame.disconnect(count)
	if threaded_frames:
		# At least one frame for each week played (the full season's 24 for 27 weeks).
		_check(weeks > HOME_AWAY_WEEKS and frames[0] >= weeks, "frames drew while the weeks played (%d frames, %d weeks)" % [frames[0], weeks])
	var bits := PackedStringArray()
	for week in _state.season_log:
		bits.append("%s %s %s %s" % [week.get("tag", week.get("round", "")), week["home"], week["away"], str(week["score"])])
	for code in _state.season.ladder:
		bits.append("%s %s" % [code, str(_state.season.ladder[code])])
	return "\n".join(bits)


## Sim to Round 1 in a browser hands frames back week by week, the practice
## matches on threads: the same pre-season as the plain call, to the player.
func _test_async_preseason_changes_nothing() -> void:
	var plain: String = await _preseason_print(false)
	var framed: String = await _preseason_print(true)
	_check(plain != "" and plain == framed,
			"the same pre-season either way (%s / %s)" % [plain.md5_text(), framed.md5_text()])
	_check(framed.contains("practice:"), "the practice matches were played too")


func _preseason_print(threaded_frames: bool) -> String:
	_fresh()
	_state.career_seed = SUITE_SEED
	_state.open_preseason()
	if not _state.preseason_active():
		return ""
	seed(SUITE_SEED)
	var frames := [0]
	var count := func(): frames[0] += 1
	process_frame.connect(count)
	if threaded_frames:
		await _state.preseason_sim_to_round1_async()
	else:
		_state.preseason_sim_to_round1()
	process_frame.disconnect(count)
	if threaded_frames:
		_check(frames[0] >= 8, "frames drew while the pre-season played (%d)" % frames[0])
	var bits := PackedStringArray()
	bits.append("practice: %s" % JSON.stringify(_state.preseason_practice(), "", true))
	bits.append("conditioning: %s" % JSON.stringify(_state.conditioning, "", true))
	for item in _state.news:
		bits.append(str(item))
	for code in _state.season.lists:
		for p in _state.season.lists[code]:
			bits.append(JSON.stringify(p, "", true))
	return "\n".join(bits)


## The rollover is what is under test, not the matches before it: the season is
## taken straight to the end of its rounds (start_next_season rolls over a
## season whose rounds are done), so the hook's calls are the rollover's own.
func _rollover() -> String:
	_fresh()
	seed(SUITE_SEED)
	_state.season.round_index = _state.season.fixture.size()
	var year: int = _state.season_year
	_check(_state.start_next_season() and _state.season_year == year + 1, "the season rolls over (%d)" % _state.season_year)
	var bits := PackedStringArray()
	for code in _state.league_lists:
		var sum := 0
		for p in _state.league_lists[code]:
			sum += int(Ovr.of(p)) + hash(str(p["id"])) % 1000
		bits.append("%s:%d:%d" % [code, (_state.league_lists[code] as Array).size(), sum])
	bits.sort()
	return str(hash(",".join(bits)))


## The flair takes no touch, and a finger reaches the screen after the cover.
## The screen under it is a plain button where the hub's Sim the week sits:
## the cover and the flair are what a touch has to pass, on any screen, and
## opening a real screen first costs seconds.
func _test_tap_after_cover() -> void:
	root.size = Vector2i(390, 844)
	await process_frame
	var flair := _flair()
	_check(flair.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the flair lets touches through")
	for c in flair.get_children():
		_check((c as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s lets touches through" % c.name)
	var sim := Button.new()
	sim.text = "Sim the week"
	sim.position = Vector2(220, 760)
	sim.size = Vector2(150, 56)
	var pressed := [0]
	sim.pressed.connect(func(): pressed[0] += 1)
	root.add_child(sim)
	_wipe.set("test_cover", true)
	await _wipe.call("run", "Loading our list...", func(): await process_frame)
	await _down()
	_wipe.set("test_cover", false)
	var why: String = await Tap.tap(sim)
	_check(why == "" and pressed[0] == 1, "a finger's tap reaches the button under the cover after it lifts (%s, %d)" % [why, pressed[0]])
	sim.queue_free()


## A browser build loads the next screen straight away on the main thread (it
## never queues it: the queued match screen sat at 0% for over a minute in a
## browser, 2026-11-24). That blocks, so it must not start while the dots sweep
## in (they would freeze half way), only once the cover and a line are on screen.
func _test_browser_loads_under_the_line() -> void:
	var path := "res://scenes/StatsHubScene.tscn"
	await _down()   # no cover left over from the tests before
	# Headless runs have no motion, so the cover would skip its sweep and go
	# straight to held: turn motion on so there is a sweep to load during.
	var feel = load("res://scripts/ui/Feel.gd")
	feel.test_motion = true
	_router.set("test_main_thread_load", true)
	_wipe.set("test_cover", true)
	var loads_before := int(_router.get("direct_loads"))
	_router.go("stats")
	var during_sweep := ResourceLoader.load_threaded_get_status(path)
	var loads_then := int(_router.get("direct_loads"))
	var phase_then := int(_wipe.get("_phase"))
	var t0 := Time.get_ticks_msec()
	while int(_router.get("direct_loads")) == loads_before and Time.get_ticks_msec() - t0 < 10000:
		await process_frame
	await process_frame
	var under_line := bool(_router.get("direct_load_under_line"))
	var loads_after := int(_router.get("direct_loads"))
	var queued := ResourceLoader.load_threaded_get_status(path)
	await _down()
	feel.test_motion = false
	_router.set("test_main_thread_load", false)
	_wipe.set("test_cover", false)
	_check(phase_then == 1 and loads_then == loads_before and during_sweep == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,
			"no load while the dots sweep in (phase %d, loads %d, status %d)" % [phase_then, loads_then - loads_before, during_sweep])
	_check(loads_after == loads_before + 1 and under_line, "the line is up before the load starts (loads %d, line %s)" % [loads_after - loads_before, under_line])
	_check(queued == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "the screen is loaded straight away, never queued (status %d)" % queued)
	_check(current_scene != null and current_scene.scene_file_path == path,
			"and the screen still opens (%s)" % (current_scene.scene_file_path if current_scene else "none"))


## The main menu starts loading the Hub in the background (bug bash M-9), so
## Continue opens it without the 3-6 s load. A browser starts nothing (it loads
## on the main thread), nor does a headless run unless a test asks.
func _test_hub_warms_behind_the_menu() -> void:
	var path := str(_router.SCENES["hub"])
	_check(not ResourceLoader.has_cached(path), "(setup) the Hub is not loaded yet")
	_router.set("test_warm", true)
	_router.set("test_main_thread_load", true)
	_router.warm("hub")
	var browser := ResourceLoader.load_threaded_get_status(path)
	_router.set("test_main_thread_load", false)
	_router.set("test_warm", false)
	_router.warm("hub")
	var headless := ResourceLoader.load_threaded_get_status(path)
	_check(browser == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE and headless == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,
			"a browser, and a headless run, start no background load (status %d, %d)" % [browser, headless])
	_router.set("test_warm", true)
	_router.warm("hub")
	_router.set("test_warm", false)
	var started := ResourceLoader.load_threaded_get_status(path)
	var t0 := Time.get_ticks_msec()
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	var done := ResourceLoader.load_threaded_get_status(path)
	var scene := ResourceLoader.load_threaded_get(path) as PackedScene
	_check(started != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE and done == ResourceLoader.THREAD_LOAD_LOADED and scene != null,
			"elsewhere the Hub loads in the background, ready to open (status %d then %d)" % [started, done])
	var main_src := FileAccess.get_file_as_string("res://scripts/ui/Main.gd")
	_check(main_src.contains("Router.warm(\"hub\")"), "the main menu starts it")
