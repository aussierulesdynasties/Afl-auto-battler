extends SceneTree
## Visual review tool for the cap tools on the contract talks sheet (row 194): an even
## deal, a front-loaded one, a back-loaded one, and one that goes past the cap. Windowed:
##   godot --windowed --path . --script tools/visual/capture_cap_tools.gd -- --out <prefix> --size 390x844
## Writes <prefix>_top.png, _even.png, _front.png, _back.png, _over.png, _book.png. Hawthorn at the
## off-season, its best player out of contract. Never touches a real save.

var _w := 390
var _h := 844


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _run() -> void:
	var out := "cap_tools"
	var a := OS.get_cmdline_user_args()
	for i in range(a.size()):
		match str(a[i]):
			"--out":
				out = str(a[i + 1])
			"--size":
				var wh := str(a[i + 1]).split("x")
				_w = int(wh[0])
				_h = int(wh[1])
	await process_frame
	var state = root.get_node("GameState")
	var db = root.get_node("GameDB")
	var UK = load("res://scripts/ui/UiKit.gd")
	var feel = load("res://scripts/ui/Feel.gd")
	var CR = load("res://scripts/sim/CapRules.gd")
	var CT = load("res://scripts/sim/Contracts.gd")
	state.autosave_enabled = false
	state.save_path = "user://capture_cap_tools.save"
	state.settings_path = "user://capture_cap_tools.cfg"
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		state.set_setting("seen_%s_intro" % key, true)
	UK.apply_palette()
	root.size = Vector2i(_w, _h)
	# No hover tooltips from the idle mouse: the tool drives the screen by calls.
	root.gui_disable_input = true
	DisplayServer.window_set_size(Vector2i(_w, _h))
	feel.force_phone = _w < _h
	state.reset()
	state.career_seed = 2026
	state.replay_seed = 2026
	state.start_season("HAW", db.club_list("HAW"))
	state.tutorials = false
	state.season.round_index = state.season.fixture.size()
	state.open_offseason()
	var best := {}
	for p in state.my_list:
		if int(p.get("contract_years", 1)) <= 1 and not state.retiring_now(p) and not state.resign_refused(p) \
				and (best.is_empty() or int(CT.wants(p)["salary"]) > int(CT.wants(best)["salary"])):
			best = p
	var id := str(best["id"])
	print("CAPTOOLS %s asks %s" % [id, CT.wants(best)])
	var bg := ColorRect.new()
	bg.color = UK.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var off = load("res://scenes/OffseasonScene.tscn").instantiate()
	root.add_child(off)
	off.set("_tab", "contracts")
	off.call("_build")
	await _frames(6)
	await _save("%s_top.png" % out)
	off.call("_open_talks", id)
	for shape in ["even", "front", "back"]:
		off.set("_offer_years", 4)
		off.set("_offer_shape", shape)
		off.call("_show_talks")
		await _shot(off, "NextYearCap", "Shape_even", "%s_%s.png" % [out, shape])
	# 3% past the cap: what an old deal left on the books.
	off.set("_offer_shape", "even")
	var first: int = int(off.get("_offer_salary")) - int(best.get("salary", 0))
	var gap: int = int(int(state.salary_cap) * 0.029) - CR.over_after(state, "HAW", first, CT.next_size(state.my_list))
	state.dead_cap["HAW"] = {"year": state.season_year + 1, "amount": state.dead_for("HAW") + gap}
	off.call("_show_talks")
	await _shot(off, "OverFine", "Shape_even", "%s_over.png" % out)
	state.cap_book["HAW"]["bank"] = {"2027": 400000}
	CR.choose_over(state, "HAW", int(int(state.salary_cap) * 0.029))
	state.dead_cap["HAW"]["amount"] += state.cap_room() + int(int(state.salary_cap) * 0.029)
	off.call("_close_talks")
	off.call("_build")
	await _frames(6)
	await _save("%s_book.png" % out)
	quit(0)


## Scroll so `last` sits near the bottom with `first` in view, then save.
func _shot(off: Node, last: String, first: String, path: String) -> void:
	await _frames(8)
	var target: Control = null
	if last.contains("/"):
		var holder := off.find_child(last.get_slice("/", 0), true, false)
		target = holder.find_child(last.get_slice("/", 1), true, false) if holder != null else null
	else:
		target = off.find_child(last, true, false)
	var top: Control = off.find_child(first, true, false)
	print("CAPTOOLS %s found=%s" % [last, str(target != null)])
	var box: ScrollContainer = null
	var up: Node = target
	while up != null and box == null:
		up = up.get_parent()
		box = up as ScrollContainer
	if target != null and box != null:
		# `first` at the top if `last` still fits below it, else `last` at the bottom.
		var y0 := box.global_position.y - box.scroll_vertical
		var s := (top if top != null else target).global_position.y - y0 - 8
		var bottom := target.global_position.y + target.size.y - y0
		if bottom - s > box.size.y - 8:
			s = bottom - box.size.y + 8
		box.scroll_vertical = maxi(0, int(s))
	await _frames(8)
	await _save(path)


func _save(path: String) -> void:
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	if img.save_png(path) != OK:
		push_error("could not save " + path)
	print("wrote ", path)
