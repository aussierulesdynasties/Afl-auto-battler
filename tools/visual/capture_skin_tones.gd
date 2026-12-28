extends SceneTree
## Every skin tone (Appearance.SKIN) on the 3D footballer, front on, beside its swatch: in Create a
## player's preview (PlayerPreview) and on the match's turf (Oval3D). Needs a real renderer:
##   godot --path . --script tools/visual/capture_skin_tones.gd -- --out DIR [--match] [--lights 0.5,0.6]
## Saves DIR/forge_<tone>.png (the Look page on a phone), DIR/preview_<tone>.png (the preview alone, large) and with --match
## DIR/match_<slot>.png (the six side by side). Prints, for each picture, his bare skin's middle colour, the share of it
## with a colour channel at its limit, and how far apart its lights and darks are; then the clothes' middle colour.
## With --lights, once for each share of light (PlayerPreview.SKIN_LIGHT), into DIR/<share>/.
## His skin is found as the pixels that change between the lightest and the deepest tone.

const PHONE := Vector2i(390, 844)
const LARGE := Vector2i(1000, 1000)

var out := "user://skin_tones"
var lights := []
var light := 1.0


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _picture(view: Viewport) -> Image:
	await _frames(4)
	var img := view.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		if str(a[i]) == "--out":
			out = str(a[i + 1])
		elif str(a[i]) == "--lights":
			lights = Array(str(a[i + 1]).split(","))
	DirAccess.make_dir_recursive_absolute(out)
	OS.low_processor_usage_mode = false
	await process_frame
	await _probe()
	var top := out
	for s in lights if not lights.is_empty() else [load("res://scripts/ui/PlayerPreview.gd").SKIN_LIGHT]:
		light = float(s)
		out = top.path_join(str(s)) if not lights.is_empty() else top
		DirAccess.make_dir_recursive_absolute(out)
		print("LIGHT ", light)
		await _forge()
		await _preview()
	out = top
	if "--match" in a:
		await _match()
	quit(0)


## Whether a per-figure colour reaches the shader as the colour it is: the same colour on two
## unshaded squares, one as a plain shader colour, one per figure.
func _probe() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(64, 32)
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.0
	cam.position.z = 2.0
	v.add_child(cam)
	for k in 2:
		var sh := Shader.new()
		sh.code = "shader_type spatial; render_mode unshaded; %suniform vec4 c : source_color; void fragment() { ALBEDO = c.rgb; }" % ("instance " if k == 1 else "")
		var m := ShaderMaterial.new()
		m.shader = sh
		var q := MeshInstance3D.new()
		q.mesh = QuadMesh.new()
		q.position.x = k - 0.5
		q.material_override = m
		v.add_child(q)
		if k == 0:
			m.set_shader_parameter("c", Appearance.SKIN[2])
		else:
			q.set_instance_shader_parameter("c", Appearance.SKIN[2])
	var img := await _picture(v)
	print("PROBE asked #%s plain #%s per-figure #%s" % [Appearance.SKIN[2].to_html(false), img.get_pixel(16, 16).to_html(false), img.get_pixel(48, 16).to_html(false)])
	v.queue_free()


## The Look page as the game shows it.
func _forge() -> void:
	var state = root.get_node("GameState")
	state.autosave_enabled = false
	state.save_path = "user://capture.save"
	state.settings_path = "user://capture_settings.cfg"
	state.reset()
	state.set_forge_player({})
	root.size = PHONE
	DisplayServer.window_set_size(PHONE)
	var scene = load("res://scenes/ClubForgeScene.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.find_child("ForgeCreatePlayer", true, false).emit_signal("pressed")
	await _frames(20)
	for t in Appearance.SKIN.size():
		scene._spec["look"]["skin"] = t
		scene._build()
		scene._open("look")   # the page that picks his skin, close up on him
		await _frames(2)
		var p = scene.find_child("ForgePlayerPreview", true, false)
		p.skin_light = light
		p._look_key = ""
		await _frames(4)
		(await _picture(root.get_viewport())).save_png(out.path_join("forge_%d.png" % t))
	scene.queue_free()
	await process_frame


## The preview alone and large, held still so only the tone changes between pictures.
func _preview() -> void:
	root.size = LARGE
	DisplayServer.window_set_size(LARGE)
	var scaled := root.content_scale_mode
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var p = load("res://scripts/ui/PlayerPreview.gd").new()
	p.size = Vector2(LARGE)
	p.skin_light = light
	p.spec = {"height_cm": 186, "number_pref": 7, "look": {"skin": 0, "hair": 1, "hair_style": "short_crop"}}
	root.add_child(p)
	await _frames(20)
	p.set_process(false)
	var shots: Array = []
	for t in Appearance.SKIN.size():
		p.spec["look"]["skin"] = t
		p._apply()
		var img: Image = await _picture(p._view)
		shots.append(img)
		img.save_png(out.path_join("preview_%d.png" % t))
	_report("preview", shots)
	p.queue_free()
	root.content_scale_mode = scaled
	await process_frame


## The six on the match's own turf, in its light, by day and at night.
func _match() -> void:
	var gdb = root.get_node("GameDB")
	var Squad_ = load("res://scripts/sim/Squad.gd")
	var res: Dictionary = load("res://scripts/sim/MatchSim.gd").new(Squad_.new("SYD", gdb.club_list("SYD"), true, "SYD"),
			Squad_.new("WCE", gdb.club_list("WCE"), false, "WCE"), 31).result()
	var d = load("res://scripts/ui/match/MatchDirector.gd").new()
	d.setup(res, res["events"])
	var oval = load("res://scripts/ui/match/Oval3D.gd").new()
	root.add_child(oval)
	oval.build(d, "SYD", "WCE")
	oval.set_physics_process(false)
	oval.set_process(false)
	for i in oval.players.size():
		var node: Node3D = oval.players[i]["node"]
		node.visible = i < 6
		if i < 6:
			node.position = Vector3((i - 2.5) * 0.85, 0.0, 0.0)
			node.rotation = Vector3.ZERO
			(oval.players[i]["anim"] as AnimationPlayer).play("idle")
			(oval.players[i]["anim"] as AnimationPlayer).seek(0.0, true)
	root.size = LARGE
	DisplayServer.window_set_size(LARGE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var cam: Camera3D = oval.camera
	cam.near = 0.05
	cam.fov = 46.0
	cam.global_position = Vector3(0.0, 1.4, 6.5)
	cam.look_at(Vector3(0.0, 1.15, 0.0), Vector3.UP)
	for slot in ["day", "night"]:
		oval.turf.apply("", slot)
		var by_tone: Array = []
		for t in [0, 5, -1]:   # all lightest, all deepest (to find the skin), then one of each
			for i in 6:
				oval.look(oval.players[i], {"skin": i if t < 0 else t, "hair": 1, "hair_style": "short_crop"})
			await _frames(20)
			by_tone.append(await _picture(root.get_viewport()))
		(by_tone[2] as Image).save_png(out.path_join("match_%s.png" % slot))
		for i in 6:
			var x: float = cam.unproject_position(Vector3((i - 2.5) * 0.85, 1.0, 0.0)).x
			var w: float = cam.unproject_position(Vector3((i - 2.5) * 0.85 + 0.42, 1.0, 0.0)).x - x
			var box := Rect2i(int(x - w), 0, int(2.0 * w), LARGE.y)
			_line("match_%s" % slot, i, (by_tone[2] as Image).get_region(box), _mask((by_tone[0] as Image).get_region(box), (by_tone[1] as Image).get_region(box)))
	oval.queue_free()


func _report(what: String, shots: Array) -> void:
	var mask := _mask(shots[0], shots[5])
	for t in shots.size():
		_line(what, t, shots[t], mask)


## 1 his skin, 2 his clothes (drawn, and the same whatever his tone), 0 neither.
func _mask(light: Image, deep: Image) -> PackedByteArray:
	var m := PackedByteArray()
	for y in range(0, light.get_height(), 2):
		for x in range(0, light.get_width(), 2):
			var a := light.get_pixel(x, y)
			var b := deep.get_pixel(x, y)
			var gap := absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
			m.append(1 if gap > 0.5 else (2 if gap < 0.01 and a.a > 0.99 else 0))
	return m


func _line(what: String, tone: int, img: Image, mask: PackedByteArray) -> void:
	var ch := [[], [], []]
	var cloth := [[], [], []]
	var lum: Array = []
	var full := 0
	var i := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var k := mask[i]
			i += 1
			if k == 0:
				continue
			var c := img.get_pixel(x, y)
			for j in 3:
				(ch if k == 1 else cloth)[j].append(c[j])
			if k == 1:
				lum.append(c.get_luminance())
				full += int(maxf(c.r, maxf(c.g, c.b)) > 0.985)
	if lum.is_empty():
		print("SKIN %s %d: no skin found" % [what, tone])
		return
	lum.sort()
	print("SKIN %s tone %d swatch #%s seen #%s at limit %.0f%% dark %.2f light %.2f clothes #%s" % [what, tone, Appearance.SKIN[tone].to_html(false),
			_mid(ch).to_html(false), 100.0 * full / lum.size(), lum[lum.size() / 10], lum[lum.size() * 9 / 10], _mid(cloth).to_html(false)])


func _mid(ch: Array) -> Color:
	var c := Color.BLACK
	for j in 3:
		if ch[j].is_empty():
			return c
		ch[j].sort()
		c[j] = ch[j][ch[j].size() / 2]
	return c
