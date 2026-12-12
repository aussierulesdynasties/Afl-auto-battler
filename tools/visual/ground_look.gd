extends SceneTree
## Stills of one ground from cameras given in the MODEL's own metres (x east, y up, z south for a
## true-bearing model), for side-by-sides with Google Earth. Built as a match builds it.
##   godot --path . --rendering-method mobile --script tools/visual/ground_look.gd -- OUTDIR SLUG NAME:px,py,pz,tx,ty,tz[,fov] ...
## GROUND_LOOK_SIZE=WxH sets the frame (default 1280x720). Looks only.
## Edges are smoothed as on the game's High level; GROUND_LOOK_MSAA=0|1|2 (none, 2x, 4x) picks another level.
## GROUND_LOOK_LIGHTS="time/weather[/open|shut];..." draws every camera in each light, NAME_time_weather[_roof].png: a
## time of day (VignetteKickoff.TIMES) under the real sun over the ground in round 12, a weather (perfect, wet, windy,
## hot) and, at a ground whose roof moves, the roof open or shut.
## GROUND_LOOK_EXPOSURE=k (default 1) multiplies the drawn light by k before the film, as a camera opened up would.
## When fitting paint to a photo, set it to that photo's own exposure (photo 01 of the MCC, exposed for the shade, is
## 3.5: the approved board t66d, 11 Dec 2026); judge the match look at 1, the game's own exposure.


func _initialize() -> void:
	_run.call_deferred()
	create_timer(1800.0).timeout.connect(func(): print("TIMEOUT"); quit(1))


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out := str(args[0])
	DirAccess.make_dir_recursive_absolute(out)
	var slug := str(args[1])
	var size := Vector2i(1280, 720)
	var sz := OS.get_environment("GROUND_LOOK_SIZE")
	if sz != "":
		var p := sz.split("x")
		size = Vector2i(int(p[0]), int(p[1]))
	root.size = size
	# Edges smoothed as the game's High level smooths them (director, 9 Dec 2026), so a check shows what
	# players see; with none, thin slanted edges (the MARVEL letters' sides) read as stair-steps.
	root.msaa_3d = Oval3DQuality.preset(Oval3DQuality.HIGH)["msaa"] as Viewport.MSAA
	if OS.get_environment("GROUND_LOOK_MSAA") != "":
		root.msaa_3d = int(OS.get_environment("GROUND_LOOK_MSAA")) as Viewport.MSAA
	if OS.get_environment("GROUND_LOOK_NOLOD") != "":
		root.mesh_lod_threshold = 0.0
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	OS.low_processor_usage_mode = false
	var g := ""
	for name in GroundModels.grounds():
		if GroundModels.slug_for(name) == slug:
			g = name
	# No match is played (the dice are gone, row 233): the ground is drawn with no events.
	var res: Dictionary = {"home": "SYD", "away": "COL", "venue": g, "events": []}
	var d = load("res://scripts/ui/match/MatchDirector.gd").new()
	d.setup(res, res["events"])
	var oval = load("res://scripts/ui/match/Oval3D.gd").new()
	oval.ground = g
	root.add_child(oval)
	oval.build(d, "SYD", "COL")
	oval.set_process(false)
	for c in oval.find_children("Crowd", "", true, false):
		c.visible = false
	var fit := GroundModels.fit_transform(slug)
	var cam: Camera3D = oval.camera
	cam.far = maxf(4000.0, GroundModels.view_far(slug))
	cam.near = 0.1
	for i in 30:
		await process_frame
	var lights: Array = [""]
	if OS.get_environment("GROUND_LOOK_LIGHTS") != "":
		lights = Array(OS.get_environment("GROUND_LOOK_LIGHTS").split(";", false))
	for light in lights:
		var tag := ""
		if light != "":
			var l := str(light).split("/")
			var gr: Node = oval.get_node_or_null("Ground")
			if l.size() > 2 and gr != null and GroundModels.ROOFS.has(slug):
				GroundModels.set_roof(gr, slug, l[2] == "shut")
			oval.turf.follow_clock(l[1], Oval3DSunClock.for_match(g, "Round 12", l[0]))
			tag = "_" + "_".join(l)
			for i in 20:
				await process_frame
		var exposure := OS.get_environment("GROUND_LOOK_EXPOSURE")
		if exposure != "" and oval.turf.film != null:  # after each light, as t66d's capture set it
			oval.turf.film.set_shader_parameter("pre_gain", float(exposure))
		await _shoot(args, fit, cam, out, tag)
	quit(0)


func _shoot(args: PackedStringArray, fit: Transform3D, cam: Camera3D, out: String, tag: String) -> void:
	for spec in args.slice(2):
		var parts := str(spec).split(":")
		var v := parts[1].split_floats(",")
		var pos: Vector3 = fit * Vector3(v[0], v[1], v[2])
		var tgt: Vector3 = fit * Vector3(v[3], v[4], v[5])
		cam.global_position = pos
		var up := Vector3.UP if absf((tgt - pos).normalized().y) < 0.99 else fit.basis * Vector3(0, 0, -1)
		cam.look_at(tgt, up)
		cam.fov = v[6] if v.size() > 6 else 60.0
		for i in 10:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png(out.path_join("%s%s.png" % [parts[0], tag]))
		print("saved ", parts[0], tag)
