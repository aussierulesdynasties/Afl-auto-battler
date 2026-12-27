extends SceneTree
## Review capture for the Club Forge's Football DNA picks (director, 21 Dec 2026: "update club forge with dna
## options"; "He picks up to 4, dormant"; "He must pick one"; Tagger pickable). Needs a real renderer:
##   godot --path . --script tools/visual/capture_forge_dna.gd -- --out /tmp/forge_dna [--size 1280x720]
## Writes <out>_1.png ... : a midfielder's DNA rows with none picked; Contested Bull and Playmaker picked; four
## picked (the fifth waits); a 194 cm key forward's rows; the foot of the form, Save waiting for a DNA; the home
## card after Save. Never touches a real save.

var W := 390
var H := 844


func _initialize() -> void:
	_run.call_deferred()


func _shot(path: String) -> void:
	for i in range(8):
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png(path)
	print("wrote ", path)


## Scrolls the form so `target` sits near the top.
func _scroll_to(scene: Node, node_name: String) -> void:
	for i in range(3):
		await process_frame
	var target := scene.find_child(node_name, true, false) as Control
	var sc: ScrollContainer = scene._scroll
	if target != null and sc != null:
		# A rebuild holds the old place (UiKit.restore_scroll) until the player scrolls: let it go.
		sc.remove_meta("scroll_place")
		sc.scroll_vertical = maxi(0, int(target.global_position.y - sc.global_position.y) - 40 + sc.scroll_vertical)


func _run() -> void:
	var out := "/tmp/forge_dna"
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		if str(a[i]) == "--out":
			out = str(a[i + 1])
		if str(a[i]) == "--size":
			var wh := str(a[i + 1]).split("x")
			W = int(wh[0])
			H = int(wh[1])
	await process_frame
	var state = root.get_node("GameState")
	state.autosave_enabled = false
	state.save_path = "user://capture_forge_dna.save"
	state.settings_path = "user://capture_forge_dna.cfg"
	state.reset()
	state.set_forge_player({})
	root.size = Vector2i(W, H)
	DisplayServer.window_set_size(Vector2i(W, H))
	var scene = load("res://scenes/ClubForgeScene.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.find_child("ForgeCreatePlayer", true, false).emit_signal("pressed")
	var s: Dictionary = scene._spec
	s["first"] = "Jack"
	s["last"] = "Mercer"
	s["style"] = "inside"
	s["strengths"] = ["contested"]
	s["weaknesses"] = ["marking"]
	scene._build()
	# The heading sits just above the first line; scroll to the intro's first line minus a little.
	await _scroll_to(scene, "ForgeDNACount")
	scene._scroll.scroll_vertical = maxi(0, scene._scroll.scroll_vertical - 150)
	await _shot(out + "_1.png")
	s["dna"] = ["Contested Bull", "Playmaker"]
	scene._build()
	await _scroll_to(scene, "ForgeDNACount")
	await _shot(out + "_2.png")
	s["dna"] = ["Contested Bull", "Playmaker", "Tagger", "Engine"]
	scene._build()
	await _scroll_to(scene, "ForgeDNARow_Engine")
	await _shot(out + "_3.png")
	s["first"] = "Sam"
	s["last"] = "Petrakis"
	s["role"] = "FWD"
	s["height_cm"] = 194
	s["style"] = "key_forward"
	s["strengths"] = ["marking"]
	s["weaknesses"] = ["pressure"]
	s["dna"] = ["Aerial Threat"]
	scene._build()
	await _scroll_to(scene, "ForgeDNACount")
	await _shot(out + "_4.png")
	s["dna"] = []
	scene._build()
	for i in range(3):
		await process_frame
	scene._scroll.remove_meta("scroll_place")
	scene._scroll.scroll_vertical = int(scene._scroll.get_v_scroll_bar().max_value)
	await _shot(out + "_5.png")
	s["dna"] = ["Aerial Threat", "Sharpshooter"]
	scene._build()
	scene.find_child("ForgeSavePlayer", true, false).emit_signal("pressed")
	await _shot(out + "_6.png")
	state.set_forge_player({})
	quit(0)
