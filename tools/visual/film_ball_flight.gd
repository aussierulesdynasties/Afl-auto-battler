extends SceneTree
## Films kicks through the real match view (ball_flight_stage.gd: no match is played) and prints a line a picture:
##   godot --path . --fixed-fps 60 --script tools/visual/film_ball_flight.gd -- [--out DIR] [--kicks lead,over,...] [--views side,game]
##         [--from S] [--to S] [--size WxH]
## Headless, or without --out, it only prints. Pictures go to DIR/<kick>_<view>_NNNN.jpg, 30 a second of play, and an AT
## line says where the ball is in each and how many pixels a metre is there:
##   side   square on to the kick from the ground's near side, the whole of its flight, bounce and roll in the picture
##   game   the match's own coverage (Oval3DBroadcast)
## --from, --to: seconds before the ball leaves his boot and after it stops (or is taken).
## --fixed-fps 60 always, as film_run_down.gd says.

## Metres of room round the ball's way in the side view, and how high it always takes in.
const ROOM := 5.0
const TALL := 6.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.low_processor_usage_mode = false
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out := _opt(args, "--out", "")
	var draw := DisplayServer.get_name() != "headless" and out != ""
	var views := _opt(args, "--views", "side,game").split(",")
	var size := _opt(args, "--size", "960x540").split("x")
	var before := float(_opt(args, "--from", "0.7"))
	var after := float(_opt(args, "--to", "0.8"))
	var stage = load("res://tools/visual/ball_flight_stage.gd")
	if draw:
		DirAccess.make_dir_recursive_absolute(out)
	for which in _opt(args, "--kicks", ",".join(stage.KICKS.keys())).split(","):
		# Once to see where the ball goes and when, once to film it.
		var way: Array[Vector3] = []
		var kicked := -1
		var over := -1
		for turn in 2:
			var s = stage.new()
			s.stage(which)
			var world := SubViewport.new()
			world.own_world_3d = true
			world.size = Vector2i(int(size[0]), int(size[1]))
			world.render_target_update_mode = SubViewport.UPDATE_DISABLED
			root.add_child(world)
			s.build(world)
			var tv = load("res://scripts/ui/match/Oval3DBroadcast.gd").new(s.oval)
			var eye := _side_eye(way.slice(maxi(kicked, 0)), world.size) if turn == 1 else []
			var n := 0
			for f in range(3000):
				await process_frame      # one physics tick
				s.step()
				tv.frame(s.DT, s.DT)
				var b: Dictionary = s.director.ball
				if turn == 0:
					way.append(s.oval.ball.global_position)
					if kicked < 0 and s._put and b["mode"] == "flight":
						kicked = f
					# Over once somebody has it again, or it lies still.
					elif kicked >= 0 and (b["mode"] in ["held", "carry", "dead"] or (b["mode"] == "loose" and not s.director._ball_going())):
						over = f
						break
					continue
				if f < kicked - int(before * s.FPS) or (f - kicked) % 2 != 0:
					continue
				if f > over + int(after * s.FPS):
					break
				print("P %s %d at %.3f (%.2f s of the match) %s %d/%s ball %s taken by %d" % [which, n, (f - kicked) / s.FPS,
						(f - kicked) / s.FPS * s.director.TEMPO, b["mode"], s.beat(), s.phase(),
						_v(s.oval.ball.global_position), int(b["holder"])])
				if draw:
					var c: Camera3D = s.oval.camera
					var own := [c.global_transform, c.fov, c.near]
					for v in views:
						if v == "side":
							c.global_position = eye[0]
							c.look_at(eye[1], Vector3.UP)
							c.fov = eye[2]
						world.render_target_update_mode = SubViewport.UPDATE_ONCE
						await RenderingServer.frame_post_draw
						world.get_texture().get_image().save_jpg("%s/%s_%s_%04d.jpg" % [out, which, v, n], 0.92)
						var mid: Vector3 = s.oval.ball.global_position
						var px := c.unproject_position(mid)
						print("AT %s %s %d %.1f %.1f %s %.1f" % [which, v, n, px.x, px.y, "behind" if c.is_position_behind(mid) else "seen",
								c.unproject_position(mid + c.global_basis.y).distance_to(px)])
						PhysicsServer3D.set_active(false)
						s.oval.set_physics_process(false)
						c.global_transform = own[0]
						c.fov = own[1]
						c.near = own[2]
					PhysicsServer3D.set_active(true)
					s.oval.set_physics_process(true)
				n += 1
			s.oval.queue_free()
			world.queue_free()
			await process_frame
		print("KICK %s left %d over %d" % [which, kicked, over])
	print("DONE %d ms" % Time.get_ticks_msec())
	quit()


## Where to stand, look and how wide, to have all of `way` in a picture of `size` from the side: [eye, look, fov].
func _side_eye(way: Array[Vector3], size: Vector2i) -> Array:
	var a := way[0]
	var far := a
	var top := TALL
	for p in way:
		top = maxf(top, p.y)
		if Vector2(p.x - a.x, p.z - a.z).length() > Vector2(far.x - a.x, far.z - a.z).length():
			far = p
	var on := Vector3(far.x - a.x, 0.0, far.z - a.z)
	var mid := Vector3((a.x + far.x) * 0.5, 0.0, (a.z + far.z) * 0.5)
	var across := on.normalized().cross(Vector3.UP)
	if across.z < 0.0:
		across = -across
	var wide := maxf(on.length() + 2.0 * ROOM, (top + 3.0) * size.x / size.y)
	var fov := 24.0
	var back := wide * 0.5 / (tan(deg_to_rad(fov * 0.5)) * size.x / size.y)
	var look := mid + Vector3.UP * wide * 0.5 * size.y / size.x * 0.8
	return [mid + across * back + Vector3.UP * 5.0, look, fov]


func _opt(args: PackedStringArray, name: String, other: String) -> String:
	var at := args.find(name)
	return args[at + 1] if at >= 0 and at + 1 < args.size() else other


func _v(p: Vector3) -> String:
	return "%.2f,%.2f,%.2f" % [p.x, p.y, p.z]
