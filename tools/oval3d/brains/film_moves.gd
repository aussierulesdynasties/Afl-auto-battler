extends SceneTree
## Kept as the record of the stopped BrainsMoves work (docs/HANDOFF_brains_moves.md): films the brains passage (GEE v HAW, seed 16) on the 3D oval at real pace,
## around a moment the men's own decisions begin the pack's turns. The camera is fixed, worked out
## from pass A's drawn positions: every subject inside the frame margins on every kept frame, the
## heading with the fewest other men between the lens and a subject, then the closest; eye inside the
## fence. CAM_YAW (deg) forces the heading (a front view).
##   godot --path . --script res://tools/oval3d/brains/film_moves.gd -- OUTDIR FROM TO ID,ID,...
const W := 1600
const H := 900
const DT := 1.0 / 24.0
var BD
var OV
var E
var _db


func _initialize() -> void:
	_run.call_deferred()


func _director():
	var d = BD.new()
	d.setup_brains([E.line_up(_db.club_list("GEE")), E.line_up(_db.club_list("HAW"))], 16)
	return d


func _run() -> void:
	await process_frame
	_db = root.get_node("GameDB")
	_db.reload()
	BD = load("res://scripts/ui/match/BrainsDirector.gd")
	OV = load("res://scripts/ui/match/Oval3D.gd")
	E = load("res://scripts/sim/brains/BrainsEngine.gd")
	OS.low_processor_usage_mode = false
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(W, H)
	DisplayServer.window_set_size(Vector2i(W, H))
	var args := OS.get_cmdline_user_args()
	var out := str(args[0])
	var t_from := float(args[1])
	var t_to := float(args[2])
	var subj := []
	for s in str(args[3]).split(","):
		subj.append(int(s))

	# Pass A: where every man is drawn on every frame of the window.
	var d = _director()
	var ov0 = OV.new()
	root.add_child(ov0)
	ov0.build(d, "GEE", "HAW")
	var win := []
	while not d.idle() and d.et <= t_to:
		d.advance(DT)
		ov0.sync(DT)
		if d.et >= t_from:
			var dr := []
			for i in range(d.tokens.size()):
				dr.append(ov0.anim._drawn(i))
			win.append(dr)
	ov0.queue_free()
	print("pass A frames ", win.size())

	# The eye: per heading, the closest distance fitting every subject (feet and head) in the margins
	# on every frame; blocked = frames where another man stands within 0.6 m of the ground line from
	# the eye to a subject, nearer the eye than the subject.
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 30.0
	var mid := Vector2.ZERO
	for f in win:
		for s in subj:
			mid += f[s]
	mid /= float(win.size() * subj.size())
	var best := [INF, INF, 0.0, Vector3.ZERO]
	var forced := OS.get_environment("CAM_YAW")
	for k in range(24):
		var yaw := deg_to_rad(15.0 * k)
		if forced != "":
			yaw = deg_to_rad(float(forced))
		var dir := Vector2(cos(yaw), sin(yaw))
		var r := 10.0
		var fits := false
		while r < 90.0 and not fits:
			var eye := Vector3(mid.x + dir.x * r, 0.35 * r, mid.y + dir.y * r)
			cam.global_position = eye
			cam.look_at(Vector3(mid.x, 1.0, mid.y), Vector3.UP)
			fits = true
			for f in win:
				for s in subj:
					var p: Vector2 = f[s]
					for hgt in [0.05, 2.0]:
						var q := Vector3(p.x, hgt, p.y)
						var sc := cam.unproject_position(q)
						if cam.is_position_behind(q) or sc.x < W * 0.1 or sc.x > W * 0.9 or sc.y < H * 0.12 or sc.y > H * 0.9:
							fits = false
			if not fits:
				r += 1.0
		var e2 := mid + dir * r
		if not fits or not MatchMotion.inside_oval(e2, 1.0):
			if forced != "":
				print("forced heading does not fit or is outside the fence: r %.0f" % r)
			if forced == "":
				continue
		var blocked := 0
		for f in win:
			for s in subj:
				var p: Vector2 = f[s]
				var seg := p - e2
				for m in range((f as Array).size()):
					if m == s:
						continue
					var o: Vector2 = f[m]
					var u := clampf((o - e2).dot(seg) / seg.length_squared(), 0.0, 1.0)
					if u < 0.97 and (e2 + seg * u).distance_to(o) < 0.6:
						blocked += 1
		if blocked < best[0] or (blocked == best[0] and r < best[1]):
			best = [blocked, r, rad_to_deg(yaw), Vector3(e2.x, 0.35 * r, e2.y)]
		if forced != "":
			break
	print("EYE heading %.0f deg, %.0f m out, blocked frames %d, eye %s, looks at %s" % [best[2], best[1], best[0], str(best[3]), str(mid)])
	cam.queue_free()

	# Pass B: the film.
	var oval = OV.new()
	root.add_child(oval)
	d = _director()
	oval.build(d, "GEE", "HAW")
	var c3 := Camera3D.new()
	root.add_child(c3)
	c3.fov = 30.0
	c3.near = 0.1
	c3.global_position = best[3]
	c3.look_at(Vector3(mid.x, 1.0, mid.y), Vector3.UP)
	c3.make_current()
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var cap := Label.new()
	cap.position = Vector2(20, 14)
	cap.add_theme_font_size_override("font_size", 24)
	cap.add_theme_color_override("font_color", Color.WHITE)
	cap.add_theme_color_override("font_outline_color", Color.BLACK)
	cap.add_theme_constant_override("outline_size", 8)
	layer.add_child(cap)
	DirAccess.make_dir_recursive_absolute(out)
	var n := 0
	var skip := 3
	var i := 0
	while not d.idle() and d.et <= t_to:
		d.advance(DT)
		oval.sync(DT)
		i += 1
		var line := "Brains engine, Geelong v Hawthorn, real pace. t %.2f s" % d.et
		var log := "et %.3f" % d.et
		for s in subj:
			var mv: Dictionary = d.tokens[s].get("move", {})
			var nm := str(d.tokens[s].get("surname", s))
			var what := "%s %.2f" % [str(mv["name"]), float(mv["c"])] if not mv.is_empty() else "-"
			line += "\n%s: %s" % [nm, what]
			var dr: Vector2 = oval.anim._drawn(s)
			var sp := c3.unproject_position(Vector3(dr.x, 1.0, dr.y))
			log += " | %d %s %s scr %.0f,%.0f" % [s, nm, what, sp.x, sp.y]
		cap.text = line
		await RenderingServer.frame_post_draw
		if i <= skip or d.et < t_from:
			continue
		print(log)
		root.get_viewport().get_texture().get_image().save_png(out.path_join("f%04d.png" % n))
		n += 1
	print("FILMED %d frames to %s" % [n, out])
	quit(0)
