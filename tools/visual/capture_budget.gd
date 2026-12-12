extends SceneTree
## Visual review tool for the football department's money (row 193), on a phone
## (390x844) and a PC (1600x900):
##   godot --path . --script tools/visual/capture_budget.gd -- --out /tmp/budget [--club COL]
## Writes <out>_phone.png (the Budget tab a screen at a time, then after Raise on
## High performance), <out>_pc.png, <out>_board.png (the last frame short of money),
## <out>_staff.png and <out>_hub.png (rivals after our coaches, phone), and prints the
## book each was taken on.

const W := 390
const H := 844


func _initialize() -> void:
	_run.call_deferred()


func _shot() -> Image:
	for i in range(6):
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


## A real tap where it lands; the capture window's scaling can put the tap
## off the button (the real-tap proof is in tests/test_workload.gd), so a
## missed tap falls back to pressing the button, and says so.
func _press(Tap, scene: Node, name: String) -> void:
	var b := scene.find_child(name, true, false) as Button
	if b == null:
		print(name, ": missing")
		return
	var why: String = await Tap.tap(b)
	if why != "":
		print(name, ": tap missed (", why, "), pressed instead")
		b.emit_signal("pressed")
	else:
		print(name, ": tapped")
	for i in range(4):
		await process_frame


func _run() -> void:
	var out := "/tmp/budget"
	var club := "GEE"
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		if str(a[i]) == "--out":
			out = str(a[i + 1])
		elif str(a[i]) == "--club":
			club = str(a[i + 1])
	await process_frame
	var Tap = load("res://tests/tap.gd")
	var state = root.get_node("GameState")
	var db = root.get_node("GameDB")
	state.autosave_enabled = false
	state.save_path = "user://capture.save"
	state.settings_path = "user://capture_settings.cfg"
	state.reset()
	state.replay_seed = 2027
	state.start_season(club, db.club_list(club))
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		state.set_setting("seen_%s_intro" % key, true)
	# A scaled desktop would otherwise lay the phone out narrower than it is.
	var sl = root.get_node("ScreenLayout")
	sl.ui_scale = 96.0 / maxf(96.0, float(DisplayServer.screen_get_dpi()))
	root.size = Vector2i(W, H)
	DisplayServer.window_set_size(Vector2i(W, H))
	sl.call("_update_scale")
	state.season.round_index = state.season.fixture.size()
	state.season.finals = {"done": true, "premier": "GEE", "runner_up": "HAW"}
	state.open_offseason()
	print("book: ", load("res://scripts/sim/ClubMoney.gd").book(state, club, state.money_year()))
	var scene = load("res://scenes/OffseasonScene.tscn").instantiate()
	root.add_child(scene)
	for i in range(4):
		await process_frame
	await _press(Tap, scene, "Tab_budget")
	var shots: Array = await _pages(scene)
	await _press(Tap, scene, "BudgetRaise_high_performance")
	for n in scene.find_children("*", "Control", true, false):
		var r: Rect2 = n.get_global_rect()
		if r.size.x > 0 and r.end.x > root.get_visible_rect().size.x + 1.0:
			print("past the edge: ", n.name, " ", n.get_class(), " min ", n.get_combined_minimum_size().x, " ", r)
	print("levels after Raise: ", state.department_budget)
	_to_top(scene)
	shots.append(await _shot())
	_sheet(shots, out + "_phone.png")
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	sl.call("_update_scale")
	for i in 10:
		await process_frame
	shots = await _pages(scene, 3)
	for i in shots.size():
		_sheet([shots[i]], "%s_pc%d.png" % [out, i + 1])
	scene.queue_free()
	root.size = Vector2i(W, H)
	DisplayServer.window_set_size(Vector2i(W, H))
	sl.call("_update_scale")
	# Two jobs open: one line coach gone, the senior assistant's filled (making room).
	var staff: Dictionary = state.club_staff(club)
	state.release_staff(str(staff["FWD"]["cid"]))
	var s = load("res://scenes/StaffScene.tscn").instantiate()
	root.add_child(s)
	for i in range(4):
		await process_frame
	_sheet(await _pages(s, 5), out + "_staff.png")
	s.queue_free()
	await process_frame
	s = load("res://scenes/CoachBoardScene.tscn").instantiate()
	root.add_child(s)
	for i in range(4):
		await process_frame
	shots = []
	# A coach out of work, then a rival's: his three offers, for an open job or a filled one.
	for kind in ["BoardSign_", "BoardApproach_", "BoardRoom_"]:
		for b in s.find_children(kind + "*", "Button", true, false):
			var cid: String = str(b.name).trim_prefix(kind).substr(0, str(b.name).trim_prefix(kind).rfind("_"))
			if kind != "BoardSign_" and str(state.coaches[cid]["status"]) != "club":
				continue
			var spot: String = b.name
			if kind != "BoardSign_":
				b.emit_signal("pressed")
				for i in range(4):
					await process_frame
				spot = "Offers_" + cid
			var at := s.find_child(spot, true, false) as Control
			if at != null:
				_list(s).scroll_vertical += int(at.global_position.y) - 400
			shots.append(await _shot())
			break
	# The same board with our coaches on more than leaves room for another.
	for job in state.club_staff(club):
		if job != "SC":
			state.club_staff(club)[job]["wage"] = 900000
	s.queue_free()
	await process_frame
	s = load("res://scenes/CoachBoardScene.tscn").instantiate()
	root.add_child(s)
	for i in range(4):
		await process_frame
	for b in s.find_children("BoardApproach_*", "Button", true, false):
		b.emit_signal("pressed")
		for i in range(4):
			await process_frame
		var offers := s.find_child("Offers_*", true, false) as Control
		if offers != null:
			_list(s).scroll_vertical += int(offers.global_position.y) - 400
		shots.append(await _shot())
		break
	_sheet(shots, out + "_board.png")
	s.queue_free()
	await _hub(state, db, club, out)
	quit(0)


## The Hub with rivals after two of our coaches: one at his ask, one paying 20% over it.
func _hub(state, db, club: String, out: String) -> void:
	state.reset()
	state.start_season(club, db.club_list(club))
	state.season.round_index = state.season.fixture.size()
	var staff: Dictionary = state.club_staff(club)
	var rival := "MEL" if club != "MEL" else "ESS"
	state.coach_approaches = [
		{"cid": str(staff["MID"]["cid"]), "from_job": "MID", "club": rival, "job": "SA", "over": 0.0},
		{"cid": str(staff["FWD"]["cid"]), "from_job": "FWD", "club": rival, "job": "SA", "over": 0.2}]
	state.set_setting("seen_weekly_loop_intro", true)
	var h = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(h)
	for i in range(6):
		await process_frame
	# The week's event cards sit over the Hub: put each one off.
	for n in 6:
		for b in h.find_children("*", "Button", true, false):
			if (b as Button).text == "Later":
				b.emit_signal("pressed")
				break
		for i in range(40):
			await process_frame
	var card := h.find_child("CoachApproaches", true, false) as Control
	if card == null:
		print("CoachApproaches: missing")
		return
	var sc := _list(h)
	if sc != null:
		sc.scroll_vertical += int(card.global_position.y) - 100
	var shots := [await _shot()]
	if sc != null:
		sc.scroll_vertical += 700
		shots.append(await _shot())
	_sheet(shots, out + "_hub.png")


## The scene's main list a screenful at a time, at most `most` frames.
func _pages(scene: Node, most := 8) -> Array:
	var shots := []
	_to_top(scene)
	var at := 0
	for i in most:
		shots.append(await _shot())
		var sc := _list(scene)
		if sc == null or at + sc.size.y >= sc.get_v_scroll_bar().max_value:
			break
		at += int(sc.size.y) - 40
		sc.scroll_vertical = at
	return shots


func _list(scene: Node) -> ScrollContainer:
	var best: ScrollContainer = null
	for n in scene.find_children("*", "ScrollContainer", true, false):
		var s := n as ScrollContainer
		if s.is_visible_in_tree() and (best == null or s.size.y > best.size.y):
			best = s
	return best


func _to_top(scene: Node) -> void:
	var sc := _list(scene)
	if sc != null:
		sc.scroll_vertical = 0


func _sheet(shots: Array, path: String) -> void:
	var w: int = shots[0].get_width()
	var h: int = shots[0].get_height()
	var sheet := Image.create(w * shots.size(), h, false, Image.FORMAT_RGBA8)
	for i in range(shots.size()):
		sheet.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i(i * w, 0))
	sheet.save_png(path)
	print("wrote ", path)
