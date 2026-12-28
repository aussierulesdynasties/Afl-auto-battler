extends SceneTree
## Review capture for the Club Forge's Football DNA picks (director, 21 Dec 2026: "update club forge with dna
## options"; "He picks up to 4, dormant"; "He must pick one"; Tagger pickable). Needs a real renderer:
##   godot --path . --script tools/visual/capture_forge_dna.gd -- --out /tmp/forge_dna [--size 1280x720]
## Writes <out>_1.png ... : a midfielder's DNA page with none picked; Contested Bull and Playmaker picked; four
## picked (the fifth waits); a 194 cm key forward's page; the last page, Save waiting for a DNA; the front page
## after Save. Never touches a real save.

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


## Rebuilds the form for what was put in it, at the page `key`.
func _turn(scene: Node, key: String) -> void:
	scene._build()
	scene.find_child("ForgeTab_" + key, true, false).emit_signal("pressed")
	for i in range(3):
		await process_frame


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
	await _turn(scene, "dna")
	await _shot(out + "_1.png")
	s["dna"] = ["Contested Bull", "Playmaker"]
	await _turn(scene, "dna")
	await _shot(out + "_2.png")
	s["dna"] = ["Contested Bull", "Playmaker", "Tagger", "Engine"]
	await _turn(scene, "dna")
	await _shot(out + "_3.png")
	s["first"] = "Sam"
	s["last"] = "Petrakis"
	s["role"] = "FWD"
	s["height_cm"] = 194
	s["style"] = "key_forward"
	s["strengths"] = ["marking"]
	s["weaknesses"] = ["pressure"]
	s["dna"] = ["Aerial Threat"]
	await _turn(scene, "dna")
	await _shot(out + "_4.png")
	s["dna"] = []
	await _turn(scene, "look")
	await _shot(out + "_5.png")
	s["dna"] = ["Aerial Threat", "Sharpshooter"]
	scene._build()
	scene.find_child("ForgeSavePlayer", true, false).emit_signal("pressed")
	await _shot(out + "_6.png")
	state.set_forge_player({})
	quit(0)
