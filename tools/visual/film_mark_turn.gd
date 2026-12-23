extends SceneTree
## Film the mark, turn and handball in one take (Oval3DAnim.TURN_CLIP) on the real 3D ground, or just
## measure it: the passage of mark_turn_stage.gd, staged by the match's own director (no match is played
## until the players' brain plays matches, row 233).
##   godot --fixed-fps 60 --path . --rendering-method mobile --script tools/visual/film_mark_turn.gd -- OUTDIR [options]
##   godot --headless --fixed-fps 60 --path . --script tools/visual/film_mark_turn.gd -- OUTDIR measure [options]
## Always --fixed-fps 60: the bodies' contact (Oval3DBodies) runs in the physics tick, one to a step in a match.
## Drawn slower, or with a camera's extra picture ticking too, near another man he jerks as he never does in play.
## Options:
##   measure     no pictures, only OUTDIR/track.json
##   way=DEG     how far round to his left the teammate is from the way he faces the ball (default 131,
##               the take's own; MatchDirector.TURN_WAY)
##   lead=DEG    how far off the ball's line he runs onto it (default the footage's, mark_turn_stage.LEAD)
##   gap=M       how far off the teammate is as the ball leaves his fist (default 9)
##   cams=A,B    tv (the match's own camera), zoom (its spot, three times closer), game (close, from its
##               side), front (close, on one spot in front of him as he marks it), both (him and the man he
##               handballs to, so that man's run and the handball leaving one and reaching the other are all in
##               one picture); default all five
##   size=WxH    default 1280x720
## Pictures: OUTDIR/<cam>_<nnnn>.jpg, one per 60 Hz step: 60 a second is the game's speed, 60 / TEMPO
## is real life's. OUTDIR/track.json: each step's clip second, ball, hands, hips, feet and token.

const DT := 1.0 / 60.0
const GROUND := "M.C.G."
const AFTER := 1.0    # s filmed after his handball leaves: he is away, and nobody has yet run past the lens
## The front camera stands this far (deg) round to his left from where the ball comes, half way round his turn: he
## takes the ball face on to it and turns away from it to handball (at 65 it saw what "game" sees, 15 degrees off).
const FRONT_WAY := 25.0
## The camera on both men stands this far off (m) from where the ball leaves his fist, this way (deg) off the
## handball's own, and turns to keep the two either side of the middle. Until they are near enough for that it keeps
## him this far (deg) from the middle at most, the other man coming in from that side.
const BOTH_FAR := 9.6
const BOTH_WAY := -91.0
const BOTH_HALF := 19.0
## How fast (per second) it turns after them.
const BOTH_TURN := 6.0
## How much closer than the match's own lens "zoom" is, from the same spot.
const ZOOM := 3.0


func _initialize() -> void:
	_run.call_deferred()
	create_timer(3000.0).timeout.connect(func(): print("TIMEOUT"); quit(1))


func _opt(args: Array, key: String, dflt: String) -> String:
	for a in args:
		if str(a).begins_with(key + "="):
			return str(a).substr(key.length() + 1)
	return dflt


func _run() -> void:
	await process_frame
	var args := Array(OS.get_cmdline_user_args())
	var out := str(args[0])
	DirAccess.make_dir_recursive_absolute(out)
	var measure := "measure" in args
	var sz := _opt(args, "size", "1280x720").split("x")
	root.size = Vector2i(int(sz[0]), int(sz[1]))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	OS.low_processor_usage_mode = false
	# The picture as the match draws it: without its edge smoothing the players' hair does not draw.
	load("res://scripts/ui/match/Oval3DQuality.gd").apply_viewport("high", root)
	var st = load("res://tools/visual/mark_turn_stage.gd").new(root, float(_opt(args, "way", "131")),
			float(_opt(args, "gap", "9")), "plain" if measure else GROUND)
	st.lead = float(_opt(args, "lead", str(st.LEAD)))
	var d = st.d
	var oval = st.oval
	var who := int(st.ids[1])
	var land: Vector2 = st.LAND
	var back: Vector2 = st.back()
	print("MEN ", (st.ids as Array).map(func(i): return "%d %s" % [i, d.tokens[i].get("name", "")]))
	var anim = oval.anim
	print("CLIP %s has=%s moment=%s" % [anim.TURN_CLIP, (oval.players[who]["anim"] as AnimationPlayer).has_animation(anim.TURN_CLIP),
			anim._moments.get(anim.TURN_CLIP, {})])
	var tv = load("res://scripts/ui/match/Oval3DBroadcast.gd").new(oval)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.near = 0.3
	cam.far = 3000.0
	var cams := _opt(args, "cams", "tv,zoom,game,front,both").split(",")
	var t := 0.0
	var step := 0
	var track := []
	var shot := 0
	var kicked := -1.0
	var gone := -1.0
	var both_yaw := INF
	while t < 60.0:
		await process_frame   # its physics tick is done: the step comes next, then the picture, as in a match
		var placed: bool = st.step(DT)
		t += DT
		step += 1
		if not measure:
			tv.frame(DT, DT)
		if cam.current == false and step == 1 and not measure:
			for i in 40:   # a new sky's light map takes about 30 frames
				await process_frame
		if kicked < 0.0 and placed and str(d.ball["mode"]) == "flight":
			kicked = t
		if gone < 0.0 and kicked >= 0.0 and int(d.cursor) >= 3 and str(d.ball["mode"]) == "flight":
			gone = t
		if gone >= 0.0 and t >= gone + AFTER:
			break
		if not placed:
			continue
		var pl: Dictionary = oval.players[who]
		var sk: Skeleton3D = pl["skel"]
		var o: Dictionary = anim._once[who]
		var row := {"t": snappedf(t, 0.0001), "clip": str(o.get("anim", (pl["anim"] as AnimationPlayer).current_animation)), "ct": float(o.get("t", -1.0)),
				"how": str(o.get("how", "")), "rate": float(o.get("rate", 0.0)), "mode": str(d.ball["mode"]), "holder": int(d.ball["holder"]),
				"beat": int(d._beat.get("k", -1)), "tok": _v2(d.tokens[who]["pos"]), "ball": _v3(oval.ball.global_position),
				"axis": _v3(-oval.ball.global_transform.basis.z.normalized())}
		for b in ["pelvis", "head", "hand_l", "hand_r", "foot_l", "foot_r", "ball_l", "ball_r", "upperarm_l", "upperarm_r"]:
			row[b] = _v3(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b)).origin)
		if str(o.get("anim", "")) == anim.TURN_CLIP and str(o.get("how", "")) == "handball":
			row["seat"] = _v3(oval.to_global((pl["node"] as Node3D).transform * (anim._turn_seat(pl, float(o["t"]))[0] as Vector3)))
		track.append(row)
		if measure:
			continue
		var hips: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("pelvis")).origin
		for k in range(cams.size()):
			var name := str(cams[k])
			if k == 1:
				_physics(oval, false)   # the same step from the other cameras
			if name == "tv":
				oval.camera.make_current()
			else:
				# Each stands still on its spot and turns after him ("both": after the two), as a cameraman does. Every man's place
				# each step was worked out first: nobody is between a camera and him, or close by it.
				var on := {"game": land, "front": st.off.lerp(land, 0.5), "both": st.off, "zoom": land}
				var on_to: Vector2 = (st.to - st.off).normalized()
				var eye: Vector2 = on[name]
				var at := Vector3(hips.x, 1.05, hips.z)
				var tvd: Vector3 = oval.to_local(oval.camera.global_position)
				if name == "zoom":
					eye = Vector2(tvd.x, tvd.z)
				elif name == "game":
					eye += (Vector2(tvd.x, tvd.z) - land).normalized() * 13.0
				elif name == "front":
					eye += back.rotated(deg_to_rad(-FRONT_WAY)) * 7.5
				else:
					eye += on_to.rotated(deg_to_rad(BOTH_WAY)) * BOTH_FAR
					var him: Vector3 = oval.to_local(hips)
					var mate: Vector3 = oval.to_local((oval.players[int(st.ids[2])]["node"] as Node3D).global_position)
					var to_him := (Vector2(him.x, him.z) - eye).angle()
					var half := angle_difference(to_him, (Vector2(mate.x, mate.z) - eye).angle()) * 0.5
					var yaw := to_him + clampf(half, -deg_to_rad(BOTH_HALF), deg_to_rad(BOTH_HALF))
					both_yaw = yaw if both_yaw == INF else lerp_angle(both_yaw, yaw, 1.0 - exp(-BOTH_TURN * DT))
					var ahead := eye + Vector2.from_angle(both_yaw) * 10.0
					at = oval.to_global(Vector3(ahead.x, 1.1, ahead.y))
				cam.fov = float({"game": 24.0, "front": 28.0, "both": 31.0, "zoom": oval.camera.fov / ZOOM}[name])
				cam.global_position = oval.to_global(Vector3(eye.x, float({"game": 2.6, "front": 1.7, "both": 2.2, "zoom": tvd.y}[name]), eye.y))
				cam.look_at(at, Vector3.UP)
				cam.make_current()
				if shot % 30 == 0:
					print("EYE %s %d %s" % [name, shot, eye])
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_jpg(out.path_join("%s_%04d.jpg" % [name, shot]), 0.93)
		_physics(oval, true)
		shot += 1
		if shot % 30 == 0:
			print("FRAME %d t=%.2f" % [shot, t])
	var f := FileAccess.open(out.path_join("track.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"dt": DT, "who": who, "kicked": kicked, "gone": gone, "land": _v2(land), "to": _v2(st.to), "off": _v2(st.off), "rows": track}))
	f.close()
	print("DONE kicked %.2f handballed %.2f, %d steps, %d pictures" % [kicked, gone, track.size(), shot])
	quit(0 if gone >= 0.0 else 1)


func _physics(oval: Node, on: bool) -> void:
	PhysicsServer3D.set_active(on)
	oval.set_physics_process(on)


func _v2(v: Vector2) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001)]


func _v3(v: Vector3) -> Array:
	return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)]
