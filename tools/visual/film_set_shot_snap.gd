extends SceneTree
## Films the set shot snap (set_shot_stage.gd: no match is played) and prints a line a frame:
##   godot --path . --script tools/visual/film_set_shot_snap.gd -- [--out DIR] [--side 0|1] [--right] [--left-foot]
##         [--view front] [--from N] [--after N] [--run-in]
## Headless, or without --out, it only prints. Pictures go to DIR/<view>_NNNN.png, 30 a second of play:
##   game   the match's own coverage (Oval3DBroadcast)          front  from in front of him
##   tv     from the wing side, high                            side   from his kicking foot's side
## --after: how many pictures after the ball leaves his boot it goes on (45; the match's goal replay needs 230).
## --from: the first picture saved.
## --right marks it in the right pocket: a right-footer kicks a drop punt from there, a left-footer (--left-foot) snaps.
## --run-in: his next kick on the run is the run-in drop punt (Oval3DAnim.RUN_KICKS), so with --right it is his shot.

const FROM_THE_FRONT := 9.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.low_processor_usage_mode = false
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out := _opt(args, "--out", "")
	var draw := DisplayServer.get_name() != "headless" and out != ""
	var view := _opt(args, "--view", "game")
	var s = load("res://tools/visual/set_shot_stage.gd").new()
	s.foot = "L" if "--left-foot" in args else ""
	s.stage(int(_opt(args, "--side", "0")), "--right" in args)
	var world := SubViewport.new()
	world.own_world_3d = true
	world.size = Vector2i(960, 540)
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(world)
	s.build(world)
	var tv = load("res://scripts/ui/match/Oval3DBroadcast.gd").new(s.oval) if view == "game" else null
	if draw:
		DirAccess.make_dir_recursive_absolute(out)
	print("BUILT %d ms, shooter %s" % [Time.get_ticks_msec(), s.shooter["name"]])
	var saved := 0
	var after := -1
	var look := Vector3.INF
	var aim := Vector3.INF   # between him and the man on the mark, so that both are in the picture
	var fwd := Vector3.ZERO
	var was := Quaternion.IDENTITY
	for frame in range(1500):
		if "--run-in" in args and not s.clip().begins_with("drop_punt_run_01"):
			var kicks: Array = s.oval.anim.RUN_KICKS["L" if s.foot == "L" else "R"]
			s.oval.anim._kicks[s.who] = posmod(kicks.find("drop_punt_run_01_left" if s.foot == "L" else "drop_punt_run_01") - int(s.who), kicks.size())
		s.step()
		if tv != null:
			tv.frame(1.0 / 30.0, 1.0 / 30.0)
		var beat: String = s.beat()
		var t := str(s.phase().get("t", ""))
		if after < 0 and beat == "goal" and t == "flight":
			after = frame
		if after > 0 and frame > after + int(_opt(args, "--after", "45")):
			break
		if not (beat == "goal" or beat == "mark" or after > 0):
			continue
		# How the ball turned in this frame: degrees, and the line it turned about.
		var lies: Quaternion = s.oval.ball.global_basis.get_rotation_quaternion()
		var turn := (lies * was.inverse()).normalized()
		was = lies
		var b := {}
		for name in ["pelvis", "head", "ball_l", "ball_r"]:
			b[name] = s.bone(name)
		print("F %d pic %d %s/%s clip %s %.3f yaw %.0f hips %s ball %s %s toes %s %s head %s turn %.0f about %s" % [frame, saved, beat, t,
				s.clip() if s.clip() != "" else "(" + str(s.oval.players[s.who]["anim"].current_animation) + ")",
				s.clip_t(), rad_to_deg(s.yaw()), _v(b["pelvis"]), _v(s.oval.ball.global_position),
				str(s.director.ball["mode"]), _v(b["ball_l"]), _v(b["ball_r"]), _v(b["head"]),
				rad_to_deg(turn.get_angle()), _v(turn.get_axis())])
		if look == Vector3.INF and is_finite(float(s.phase().get("yaw", INF))) or look == Vector3.INF and "--right" in args and beat == "goal":
			# Held on where he lines up, so the cameras don't move with him.
			var to: Vector2 = s.director.tokens[s.who]["goal"]
			look = Vector3(to.x, 1.0, to.y)
			var way := float(s.phase().get("yaw", s.yaw()))
			fwd = Vector3(sin(way), 0.0, cos(way))
			print("LINE UP %s facing %s" % [_v(look), _v(fwd)])
			var place := _place(view, look, fwd, s.side, s.foot)
			aim = look
			if int((s.director._snap_man as Dictionary).get("who", -1)) >= 0:
				var spot: Vector2 = s.director._snap_man["spot"]
				aim = look.lerp(Vector3(spot.x, look.y, spot.y), 0.45)
				print("MAN ON THE MARK %s" % _v(Vector3(spot.x, 0.0, spot.y)))
			print("CAMERA %s from %s aims %s fov %.0f" % [view, _v(place[0]), _v(aim), place[1]])
		if view == "game" and (beat == "goal" or tv.replaying) and saved % 10 == 0:
			var c: Camera3D = s.oval.camera
			print("GAME CAMERA pic %d %s%s from %s aims %s fov %.1f" % [saved, tv.shot, " REPLAY" if tv.replaying else "", _v(c.global_position),
					_v(c.global_position - c.global_basis.z * 30.0), c.fov])
		if look == Vector3.INF:
			continue
		if not draw or saved < int(_opt(args, "--from", "0")):
			saved += 1
			continue
		if view != "game":
			# The match's own camera, moved: its film look covers any other camera's picture.
			var at := _place(view, look, fwd, s.side, s.foot)
			s.oval.camera.fov = at[1]
			s.oval.camera.global_position = at[0]
			s.oval.camera.look_at(aim, Vector3.UP)
		await RenderingServer.frame_post_draw
		world.get_texture().get_image().save_png("%s/%s_%04d.png" % [out, view, saved])
		saved += 1
	print("DONE %d ms, %d pictures a view" % [Time.get_ticks_msec(), saved])
	quit()


## Where view `v` is filmed from, and its fov.
func _place(v: String, look: Vector3, fwd: Vector3, side: int, foot: String) -> Array:
	var way := 1.0 if side == 0 else -1.0
	match v:
		"front":
			return [look + fwd * FROM_THE_FRONT + Vector3.UP * 0.6, 32.0]
		"side":
			return [look + fwd.rotated(Vector3.UP, PI * (0.5 if foot == "L" else -0.5)) * FROM_THE_FRONT + Vector3.UP * 0.6, 32.0]
	return [look + Vector3(-6.0 * way, 14.0, 34.0), 11.0]


func _opt(args: PackedStringArray, name: String, other: String) -> String:
	var at := args.find(name)
	return args[at + 1] if at >= 0 and at + 1 < args.size() else other


func _v(p: Vector3) -> String:
	return "%.2f,%.2f,%.2f" % [p.x, p.y, p.z]
