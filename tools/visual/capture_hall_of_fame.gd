extends SceneTree
## The Australian Football Hall of Fame (HallOfFame.gd, HallNight.gd): the night over the Hub, its speech,
## what happened after it, the news and the Club Almanac. The careers are staged, since no match is played
## while the engine is off. Needs a real renderer:
##   godot --path . --script tools/visual/capture_hall_of_fame.gd -- --out /tmp/hall [--pc]
## Writes <out>_<n>_<what>.png, one phone screen each (a 1280x720 window with --pc).

const W := 390
const H := 844

var out := "/tmp/hall"
var gs: Node


func _initialize() -> void:
	_run.call_deferred()


func _wait(n := 8) -> void:
	for i in range(n):
		await process_frame


func _shot(what: String) -> void:
	await _wait(40)
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png("%s_%s.png" % [out, what])
	print("wrote ", what)


func _open(path: String) -> Node:
	var old := root.get_tree().current_scene
	if old != null:
		old.queue_free()
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	root.get_tree().current_scene = scene
	await _wait(60)
	return scene


func _find(what: String) -> Control:
	for c in root.find_children(what, "", true, false):
		if c is Control and c.is_visible_in_tree():
			return c
	return null


func _show(what: String, top := false) -> void:
	var c := _find(what)
	if c == null:
		print("not found: ", what)
		return
	var up := c.get_parent()
	while up != null and not (up is ScrollContainer):
		up = up.get_parent()
	if up is ScrollContainer:
		(up as ScrollContainer).ensure_control_visible(c)
		if top:
			(up as ScrollContainer).scroll_vertical += int(c.global_position.y - (up as ScrollContainer).global_position.y)


func _press(what: String) -> void:
	var b := _find(what)
	if b == null:
		print("not found: ", what)
		return
	b.emit_signal("pressed")
	await _wait(20)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		if str(a[i]) == "--out":
			out = str(a[i + 1])
	await process_frame
	gs = root.get_node("GameState")
	gs.autosave_enabled = false
	gs.save_path = "user://capture_hall.save"
	gs.settings_path = "user://capture_hall.cfg"
	gs.reset()
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		gs.set_setting("seen_%s_intro" % key, true)
	var pc := a.has("--pc")
	var big := Vector2i(1280, 720) if pc else Vector2i(W, H) * 2
	DisplayServer.window_set_size(big)
	root.content_scale_factor = 1.0 if pc else 2.0
	root.size = big
	await _wait(3)
	var t = load("res://tests/test_hall_of_fame.gd").new()
	t._carlton()
	t._leave(t._man("lp", "Luke Pascall", "RIC", 2027, 2040, 231, 700, {"aa": 6, "bf": {"RIC": 2}}), 2040)
	gs.tutorials = false
	var hall: GDScript = load("res://scripts/state/HallOfFame.gd")
	for m in [["a", "Ned Farrant", "GEE", 2042], ["b", "Tim Gorman", "FRE", 2042], ["c", "Shane Whitlock", "WBD", 2043]]:
		var r: Dictionary = hall.row_of(gs, t._man(m[0], m[1], m[2], 2026, 2038, 268, 90, {"aa": 5, "bf": {m[2]: 4}}))
		r["inducted"] = m[3]
		hall.book(gs)["in"].append(r)
	t._hold(2044)
	gs.season.round_index = 12
	gs.interview_due = false
	gs.week_events = []
	await _open("res://scenes/HubScene.tscn")
	await _shot("1_night")
	_show("HallAsks", true)
	await _shot("2_speech")
	await _press("HallLater")
	await _shot("3_hub_button")
	await _press("HallNightButton")
	await _press("HallSpeak_1")
	_show("HallSaid")
	await _shot("4_after")
	await _press("HallDone")
	await _open("res://scenes/AlmanacScene.tscn")
	await _press("AlmanacView_records")
	_show("HallOfFame", true)
	await _shot("5_almanac")
	quit()
