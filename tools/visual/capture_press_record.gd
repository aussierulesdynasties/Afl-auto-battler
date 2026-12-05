extends SceneTree
## The Stats Geek's record check on real press questions (P-43, row T7.R87), for QC at
## phone size. A seeded career is played a round at a time (GameState.advance), and the
## question the game itself deals after each match is filmed on the press screen: the
## gate (DIR/r<round>_<key>_gate.png) and, on a phone, the answers
## (DIR/r<round>_<key>_answers.png). Nothing is forced or typed in (CLAUDE.md, look sheets
## use real game screens). Each round's question, journalist, record and, where the check
## exists, each answer's verdict are printed.
##   godot --path . --script tools/visual/capture_press_record.gd -- --out DIR
##       [--club FRE] [--seed 7737] [--rounds 24] [--size 390x844] [--only 7,12]
## Without --only it films the first question the record check reads (a kids answer, the
## Stats Geek's, another journalist's); --only films the named rounds, so the same rounds
## can be filmed on main for a before-and-after. Never touches a real save.


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


## Waits for the question to show (the room hands over to it), up to ~6 s.
func _question_up() -> bool:
	for i in range(360):
		await process_frame
		if current_scene == null or current_scene.name != "PressScene" or current_scene.is_queued_for_deletion():
			continue
		if root.get_node("ScreenTransition").busy:
			continue
		var q: Control = current_scene.find_child("MediaQuestion", true, false)
		if q != null and q.is_visible_in_tree():
			await _frames(20)
			return true
	return false


func _shot(path: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(path)
	print("wrote ", path)


## How the answers page fits the screen (no scroll, director): its height against what shows.
func _fit_report(what: String) -> void:
	var col: Control = current_scene.find_child("MediaAnswers", true, false)
	var sc: Node = col
	while sc != null and not (sc is ScrollContainer):
		sc = sc.get_parent()
	if sc == null:
		return
	var page := (sc as ScrollContainer).get_child(0) as Control
	var shows := (sc as ScrollContainer).size.y
	print("FIT %s: page %d tall, %d shows: %s" % [what, int(page.size.y), int(shows),
			"fits" if page.size.y <= shows + 0.5 else "scrolls %d" % int(page.size.y - shows)])


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := "caps"
	var club := "FRE"
	var sd := 7737
	var rounds := 24
	var view := Vector2i(390, 844)
	var only := []
	for i in range(a.size() - 1):
		var v := str(a[i + 1])
		var k := str(a[i])
		if k == "--out":
			out = v
		elif k == "--club":
			club = v
		elif k == "--seed":
			sd = int(v)
		elif k == "--rounds":
			rounds = int(v)
		elif k == "--size":
			view = Vector2i(int(v.get_slice("x", 0)), int(v.get_slice("x", 1)))
		elif k == "--only":
			for r in v.split(","):
				only.append(int(r))
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	var state = root.get_node("GameState")
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	var MC = load("res://scripts/sim/MediaConference.gd")
	var checks_all: bool = MC.has_method("is_kids_claim")
	state.autosave_enabled = false
	state.save_path = "user://capture_press_record.save"
	state.settings_path = "user://capture_press_record.cfg"
	seed(sd)
	state.reset()
	state.career_seed = sd
	state.replay_seed = sd
	state.set_setting("seen_weekly_loop_intro", true)
	state.start_season(club, db.club_list(club))
	state.set_vignettes_on(true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(view)
	root.size = view
	await _frames(10)
	var layout = root.get_node("ScreenLayout")
	layout.ui_scale = 1.0 / maxf(1.0, layout.desktop_density(Vector2(root.size), DisplayServer.screen_get_scale(),
			DisplayServer.screen_get_dpi() if OS.get_name() == "Windows" else 0))
	layout._update_scale()
	await _frames(10)
	var want := {"kids": true, "stats": true, "other": true}
	for w in range(rounds):
		state.advance()
		if state.season == null or state.season.is_season_over():
			break
		var conf: Dictionary = state.media_conference
		if conf.is_empty():
			continue
		var rnd := int(conf.get("round", 0))
		var key := str(conf.get("key", ""))
		var j := str(conf.get("journalist", ""))
		var opts: Array = conf.get("options", [])
		var rec: Dictionary = state.press_record()
		var verdicts := []
		var kids := false
		for i in range(opts.size()):
			var kind: String = MC.kind_of(opts[i], i)
			verdicts.append(str(state.press_verdict(kind, i)) if checks_all else str(state.press_verdict(kind)))
			if checks_all and state._press_kids_claim(kind, i):
				kids = true
		print("%ds R%02d %s [%s] %d-%d pct %.1f young debuts %s | %s | verdicts %s | odds %s" % [int(Time.get_ticks_msec() / 1000.0), rnd, key, j,
				int(rec.get("w", 0)), int(rec.get("l", 0)), float(rec.get("pct", 0.0)), str(rec.get("young_debuts", "-")),
				state.press_question_text(), str(verdicts), str(range(opts.size()).map(func(i): return state.press_chance(i)))])
		print("    record line: ", state.press_record_line().replace("\n", " / "))
		var read := verdicts.has("supported") or verdicts.has("contradicted")
		var take := ""
		if not only.is_empty():
			take = "only" if only.has(rnd) else ""
		elif kids and read and want.has("kids"):
			take = "kids"
		elif j == "stats" and read and want.has("stats"):
			take = "stats"
		elif j != "stats" and read and want.has("other"):
			take = "other"
		if take == "":
			continue
		want.erase(take)
		router.stack = []
		router.go("press")
		if not await _question_up():
			print("FAIL R%02d: the question did not show" % rnd)
			continue
		var base := out.path_join("r%02d_%s" % [rnd, key])
		_shot(base + "_gate.png")
		var go: Button = current_scene.find_child("MediaAnswerGo", true, false)
		if go != null and go.is_visible_in_tree():
			go.emit_signal("pressed")
			await _frames(20)
			_shot(base + "_answers.png")
			_fit_report("R%02d %s" % [rnd, key])
		state.media_conference = conf
		router.stack = []
		router.go("hub")
		await _frames(30)
		if only.is_empty() and want.is_empty():
			break
	# Who could make a kids answer true: the list's players 21 or under, their games and debut.
	var kids_seen := 0
	for p in state.my_list:
		if MC.is_young(float(p.get("age", 30.0))):
			kids_seen += 1
			var d: Dictionary = (p.get("firsts", {}) as Dictionary).get("debut", {})
			print("    young %s age %.1f games %d complete %s debut %s" % [db.player_display_name(p), float(p.get("age", 0.0)),
					state.games_played(p), str(Career.complete(p)), str(d.get("year", "-"))])
	print("Players 21 or under: %d; young debuts this year: %s" % [kids_seen,
			str(state.young_debuts_this_year()) if checks_all else "-"])
	state.media_conference = {}
	quit(0)
