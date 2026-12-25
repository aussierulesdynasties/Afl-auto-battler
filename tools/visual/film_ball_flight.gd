extends SceneTree
## Films kicks through the real match view (ball_flight_stage.gd: no match is played) and prints a line a picture:
##   godot --path . --fixed-fps 60 --script tools/visual/film_ball_flight.gd -- [--out DIR] [--kicks lead,over,...] [--views side,game]
##         [--from S] [--to S] [--rate 60|30] [--size WxH] [--ground NAME] [--eye X,Y,Z,X,Y,Z,FOV] [--close X,Y,Z]
## Headless, or without --out, it only prints. Pictures go to DIR/<kick>_<view>_NNNN.jpg, 60 a second of play, and an AT
## line says where the ball is in each and how many pixels a metre is there:
##   side   square on to the kick from the near side, inside the fence, the whole of its flight, bounce and roll in the picture
##   close  on the ball all the way with a long lens, from one spot on the near side of where it comes down
##   game   the match's own coverage (Oval3DBroadcast)
## --eye, --close: where the side view stands, looks and how wide, and where the close one stands, as the EYE and CLOSE
## lines of an earlier film have it: the same kick before and after a change from the same spots.
## --rate: at 30 a second a ball going end over end turns a quarter of the way round from one picture to the next, and as it
## is the same both ends it looks as if it slides on its side.
## --from, --to: seconds before the ball leaves his boot and after it stops (or is taken).
## --fixed-fps 60 always, as film_run_down.gd says.

## Metres of room round the ball's way in the side view, and how high it always takes in.
const ROOM := 5.0
const TALL := 6.0
## The close view: how far to the near side of where the ball comes down it stands and how high (m), how much it takes in
## from top to bottom at the ball (m), and how low it looks, for a hop to show against the grass.
const CLOSE_BACK := 13.0
const CLOSE_UP := 2.4
const CLOSE_TALL := 3.6
const CLOSE_LOW := 1.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.low_processor_usage_mode = false
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out := _opt(args, "--out", "")
	var draw := DisplayServer.get_name() != "headless" and out != ""
	var views := _opt(args, "--views", "side,close,game").split(",")
	var size := _opt(args, "--size", "960x540").split("x")
	var before := float(_opt(args, "--from", "0.7"))
	var after := float(_opt(args, "--to", "0.8"))
	var every := int(60.0 / float(_opt(args, "--rate", "60")))
	var stage = load("res://tools/visual/ball_flight_stage.gd")
	if draw:
		DirAccess.make_dir_recursive_absolute(out)
	for which in _opt(args, "--kicks", ",".join(stage.KICKS.keys())).split(","):
		# Once to see where the ball goes and when, once to film it.
		var way: Array[Vector3] = []
		var kicked := -1
		var down := -1
		var over := -1
		for turn in 2:
			var s = stage.new()
			s.stage(which)
			var world := SubViewport.new()
			world.own_world_3d = true
			world.size = Vector2i(int(size[0]), int(size[1]))
			world.render_target_update_mode = SubViewport.UPDATE_DISABLED
			root.add_child(world)
			s.build(world, _opt(args, "--ground", ""))
			var tv = load("res://scripts/ui/match/Oval3DBroadcast.gd").new(s.oval)
			var eyes := {}
			if turn == 1:
				eyes["side"] = _side_eye(way.slice(maxi(kicked, 0)), world.size)
				if args.has("--eye"):
					var e := _opt(args, "--eye", "").split_floats(",")
					eyes["side"] = [Vector3(e[0], e[1], e[2]), Vector3(e[3], e[4], e[5]), e[6]]
				print("EYE %s %s,%s,%.2f" % [which, _v(eyes["side"][0]), _v(eyes["side"][1]), eyes["side"][2]])
				var near := (way[down if down >= 0 else over - 1] + way[over]) * 0.5 + Vector3(0.0, 0.0, CLOSE_BACK)
				near.y = CLOSE_UP
				if args.has("--close"):
					var e := _opt(args, "--close", "").split_floats(",")
					near = Vector3(e[0], e[1], e[2])
				print("CLOSE %s %s" % [which, _v(near)])
				eyes["close"] = [near, near, 0.0]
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
					elif kicked >= 0 and down < 0 and b["mode"] != "flight":
						down = f
					# Over once somebody has it again, or it lies still.
					if kicked >= 0 and (f > kicked) and (b["mode"] in ["held", "carry", "dead"] or (b["mode"] == "loose" and not s.director._ball_going())):
						over = f
						break
					continue
				if f < kicked - int(before * s.FPS) or (f - kicked) % every != 0:
					continue
				if f > over + int(after * s.FPS):
					break
				print("P %s %d at %.3f (%.2f s of the match) %s %d/%s ball %s taken by %d" % [which, n, (f - kicked) / s.FPS,
						(f - kicked) / s.FPS * s.director.TEMPO, b["mode"], s.beat(), s.phase(),
						_v(s.oval.ball.global_position), int(b["holder"])])
				if draw:
					var c: Camera3D = s.oval.camera
					var own := [c.global_transform, c.fov, c.near, c.keep_aspect]
					var on: Vector3 = s.oval.ball.global_position
					eyes["close"][1] = Vector3(on.x, maxf(on.y, CLOSE_LOW), on.z)
					eyes["close"][2] = rad_to_deg(2.0 * atan(CLOSE_TALL * 0.5 / (eyes["close"][0] as Vector3).distance_to(on)))
					for v in views:
						if eyes.has(v):
							c.keep_aspect = Camera3D.KEEP_HEIGHT
							c.global_position = eyes[v][0]
							c.look_at(eyes[v][1], Vector3.UP)
							c.fov = eyes[v][2]
							c.near = 0.5      # the match's own is far off: from this close it cut the turf away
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
						c.keep_aspect = own[3]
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
	var back := wide * 0.5 / (tan(deg_to_rad(32.0 * 0.5)) * size.x / size.y)
	# On the ground, never in the stands behind it (their backs hid a whole shot at goal, 24 Dec 2026): nearer and wider.
	while back > 10.0 and _outside(mid + across * back):
		back -= 1.0
	var fov := rad_to_deg(2.0 * atan(wide * 0.5 / back * size.y / size.x))
	var look := mid + Vector3.UP * wide * 0.5 * size.y / size.x * 0.8
	return [mid + across * back + Vector3.UP * 5.0, look, fov]


func _outside(p: Vector3) -> bool:
	return Vector2(p.x, p.z).length() > GroundModels.signs_r(atan2(p.z, p.x)) - 2.0


func _opt(args: PackedStringArray, name: String, other: String) -> String:
	var at := args.find(name)
	return args[at + 1] if at >= 0 and at + 1 < args.size() else other


func _v(p: Vector3) -> String:
	return "%.2f,%.2f,%.2f" % [p.x, p.y, p.z]
