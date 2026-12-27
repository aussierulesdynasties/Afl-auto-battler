extends SceneTree
## Visual review tool for a player who asks out (director 2026-12-13): the trade tab's
## "Asked to be traded" rows before a talk, after a no and after a yes, with every bid.
## Windowed (C:/kt/gpu_slot.sh):
##   godot --windowed --path . --script tools/visual/capture_requests.gd -- --out <prefix> --size 390x844
## Never touches a real save.

var _out := "requests"
var _w := 390
var _h := 844


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save(tag: String) -> void:
	await _frames(10)
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var path := "%s_%s.png" % [_out, tag]
	if img.save_png(path) != OK:
		push_error("could not save " + path)
	print("wrote ", path)


## Brings a named node near the top of its scroll box.
func _to(under: Node, node_name: String) -> void:
	var t: Control = under.find_child(node_name, true, false)
	print("REQCAP %s found=%s" % [node_name, str(t != null)])
	var up: Node = t
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	if up != null:
		var box: ScrollContainer = up
		box.scroll_vertical = maxi(0, int(t.global_position.y - box.global_position.y + box.scroll_vertical - 70))
	await _frames(4)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		match str(a[i]):
			"--out":
				_out = str(a[i + 1])
			"--size":
				_w = int(str(a[i + 1]).get_slice("x", 0))
				_h = int(str(a[i + 1]).get_slice("x", 1))
	await process_frame
	var state = root.get_node("GameState")
	var db = root.get_node("GameDB")
	var UK = load("res://scripts/ui/UiKit.gd")
	state.autosave_enabled = false
	state.save_path = "user://capture_requests.save"
	state.settings_path = "user://capture_requests.cfg"
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		state.set_setting("seen_%s_intro" % key, true)
	UK.apply_palette()
	root.size = Vector2i(_w, _h)
	root.gui_disable_input = true
	DisplayServer.window_set_size(Vector2i(_w, _h))
	load("res://scripts/ui/Feel.gd").force_phone = _w < _h
	state.reset()
	state.career_seed = 2026
	state.replay_seed = 2026
	state.start_season("BRL", db.club_list("BRL"))
	state.tutorials = false
	var bg := ColorRect.new()
	bg.color = UK.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	state.season.round_index = state.season.fixture.size()
	state.open_offseason()
	var Rate = load("res://scripts/core/Rating.gd") if ResourceLoader.exists("res://scripts/core/Rating.gd") else load("res://scripts/sim/Rating.gd")
	var men: Array = state.my_list.filter(func(q): return not state.retiring_now(q))
	men.sort_custom(func(x, y): return int(Rate.ovr(x)) > int(Rate.ovr(y)))
	# One fell out with the coach, one wants to go home; both name three clubs.
	state.trade_requests = {
		str(men[4]["id"]): {"club": "BRL", "why": "unsettled", "to": ["CAR", "COL", "GEE"]},
		str(men[9]["id"]): {"club": "BRL", "why": "home", "to": ["STK", "ESS", "HAW"]},
	}
	state.trade_offers = []
	state.call("_make_trade_offers", state.trade_prospects())
	var off = load("res://scenes/OffseasonScene.tscn").instantiate()
	root.add_child(off)
	await _shot(off, "before", str(men[4]["id"]))
	for k in [4, 9]:
		print("REQCAP talk ", state.talk_into_staying(str(men[k]["id"])))
	await _shot(off, "after", str(men[4]["id"]))
	print("REQCAP offers ", state.trade_offers.size())
	quit()


func _shot(off: Node, tag: String, id: String) -> void:
	off.set("_tab", "trade")
	off.call("_build")
	await _frames(6)
	if off.find_child("Request_" + id, true, false) == null:   # a phone: behind their tile
		off.call("_show_waiting", "requests")
		await _frames(24)
	await _to(off, "Request_" + id)
	await _save(tag)
