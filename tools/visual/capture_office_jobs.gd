extends SceneTree
## The list manager and the head of high performance on the coach market (row 191, rule
## 4.64a): the coach board's page for each, our staff with both in it, one's profile, the
## shortlist for an open job, and the same on a PC. A fresh career in its off-season; never
## touches a real save.
##   godot --path . --script tools/visual/capture_office_jobs.gd -- --out <prefix>


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "office_jobs"
	var a := OS.get_cmdline_user_args()
	for i in range(a.size()):
		if str(a[i]) == "--out":
			out = str(a[i + 1])
	await process_frame
	var state = root.get_node("GameState")
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	state.autosave_enabled = false
	state.save_path = "user://capture_office_jobs.save"
	state.settings_path = "user://capture_office_jobs.cfg"
	state.replay_seed = 2027
	state.reset()
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		state.set_setting("seen_%s_intro" % key, true)
	state.start_season("GEE", db.club_list("GEE"))
	state.tutorials = false
	state.season.round_index = state.season.fixture.size()
	state.season.finals = {"done": true, "premier": "BRL", "runner_up": "SYD", "weeks": [], "slots": {}}
	state.open_offseason()
	for pair in [["phone", Vector2i(390, 844)], ["pc", Vector2i(1280, 720)]]:
		root.size = pair[1]
		var at := "%s_%s" % [out, pair[0]]
		router.stack = []
		router.go_over("hub", "staff")
		await _frames(60)
		_save(at + "_staff.png")
		_scroll_to(root.find_child("StaffRow_HP", true, false))
		await _frames(10)
		_save(at + "_staff_low.png")
		var row := root.find_child("StaffRow_LM", true, false) as Button
		if row != null:
			row.emit_signal("pressed")
			await _frames(20)
			_save(at + "_profile.png")
		router.go("coach_board")
		await _frames(40)
		_save(at + "_board_coaches.png")
		for job in ["LM", "HP"]:
			(root.find_child("BoardTrade_" + job, true, false) as Button).emit_signal("pressed")
			await _frames(20)
			_save("%s_board_%s.png" % [at, job])
	# Ours let go: his job is open, for us to fill.
	state.release_staff(str(state.club_staff("GEE")["LM"]["cid"]))
	for pair in [["phone", Vector2i(390, 844)], ["pc", Vector2i(1280, 720)]]:
		root.size = pair[1]
		var at := "%s_%s" % [out, pair[0]]
		router.stack = []
		router.go_over("hub", "staff")
		await _frames(60)
		_save(at + "_shortlist.png")
		router.go("coach_board")
		await _frames(40)
		(root.find_child("BoardTrade_LM", true, false) as Button).emit_signal("pressed")
		await _frames(5)
		(root.find_child("BoardFilter_free", true, false) as Button).emit_signal("pressed")
		await _frames(20)
		_save(at + "_board_open.png")
	# A created club hires all seven.
	state.reset()
	state.create_club({"name": "Port Melbourne", "short": "Borough", "code": "PMB",
			"location": "port-melbourne", "primary": "#1B3A8C", "secondary": "#C8102E",
			"accent": "#FFFFFF", "design": "hoops", "kit": "p/s/a"})
	state.start_season("PMB", db.club_list("CAR").duplicate(true))
	state.tutorials = false
	router.stack = []
	router.go_over("hub", "staff")
	await _frames(60)
	_save(out + "_pc_first_staff.png")
	quit()


func _scroll_to(c: Control) -> void:
	for sc in root.find_children("*", "ScrollContainer", true, false):
		if c != null and (sc as ScrollContainer).is_ancestor_of(c):
			(sc as ScrollContainer).ensure_control_visible(c)
			return


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save(path: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(path)
