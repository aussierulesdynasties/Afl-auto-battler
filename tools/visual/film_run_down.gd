extends SceneTree
## Films the run-down tackle that knocks the ball loose (run_down_stage.gd: no match is played), prints a line a picture:
##   godot --path . --script tools/visual/film_run_down.gd -- [--out DIR] [--views game,front,side,behind] [--side 0|1]
##         [--held] [--filmed-pace] [--run M] [--from S] [--to S] [--size WxH]
## Headless, or without --out, it only prints. Pictures go to DIR/<view>_NNNN.png, 30 a second of play:
##   game    the match's own coverage (Oval3DBroadcast)       front   ahead of the two of them, looking back at them
##   side    square on to the run, on the ground's near side   behind  the other side of them, from higher up
## --from, --to: seconds before and after the contact (1.5 and 3). --held: the tackle sticks and the umpire balls it up.
## --filmed-pace: from the contact the take plays at the pace it was filmed at (see the stage).

const FAR := 9.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.low_processor_usage_mode = false
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out := _opt(args, "--out", "")
	var draw := DisplayServer.get_name() != "headless" and out != ""
	var views := _opt(args, "--views", "game,front,side").split(",")
	var size := _opt(args, "--size", "960x540").split("x")
	var before := float(_opt(args, "--from", "1.5"))
	var after := float(_opt(args, "--to", "3"))
	# When the contact comes, from a run of the director's and the drawing's numbers alone.
	var hit := -1
	for pass_ in range(2):
		var s = load("res://tools/visual/run_down_stage.gd").new()
		s.filmed_pace = "--filmed-pace" in args
		s.stage(int(_opt(args, "--side", "0")), not "--held" in args, float(_opt(args, "--run", "14")))
		var world := SubViewport.new()
		world.own_world_3d = true
		world.size = Vector2i(int(size[0]), int(size[1]))
		world.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(world)
		s.build(world)
		var tv = load("res://scripts/ui/match/Oval3DBroadcast.gd").new(s.oval)
		var way := Vector3.ZERO
		var last := Vector3.ZERO
		var n := 0
		for f in range(1800):
			s.step()
			tv.frame(s.DT, s.DT)
			var hips: Vector3 = (s.bone(s.who, "pelvis") + s.bone(s.victim, "pelvis")) * 0.5
			if pass_ == 0:
				if s.beat() == s.TACKLE and s.phase() == "down":
					hit = f
					break
				continue
			if f == hit - int((before + 0.5) * s.FPS):
				last = hips
			if f < hit - int(before * s.FPS) or (f - hit) % 2 != 0:
				continue
			if way == Vector3.ZERO:
				way = Vector3(hips.x - last.x, 0.0, hips.z - last.z).normalized()
			if f > hit + int(after * s.FPS):
				break
			print("P %d at %.3f %s/%s take %s %.3f T %s C %s ball %s %s" % [n, (f - hit) / s.FPS, s.beat(), s.phase(), s.take(s.victim),
					s.take_t(s.victim), _v(s.bone(s.who, "pelvis")), _v(s.bone(s.victim, "pelvis")), _v(s.oval.ball.global_position), s.director.ball["mode"]])
			if draw:
				var c: Camera3D = s.oval.camera
				var own := [c.global_transform, c.fov]
				for v in views:
					DirAccess.make_dir_recursive_absolute(out)
					if v != "game":
						var look := Vector3(hips.x, 0.8, hips.z)
						c.fov = 34.0
						c.global_position = look + _from(v, way) * FAR
						c.look_at(look, Vector3.UP)
					world.render_target_update_mode = SubViewport.UPDATE_ONCE
					await RenderingServer.frame_post_draw
					world.get_texture().get_image().save_png("%s/%s_%04d.png" % [out, v, n])
					c.global_transform = own[0]
					c.fov = own[1]
			n += 1
		s.oval.queue_free()
		world.queue_free()
		await process_frame
	print("DONE %d ms" % Time.get_ticks_msec())
	quit()


## The way view `v` looks from, off the way they run.
func _from(v: String, way: Vector3) -> Vector3:
	match v:
		"front":
			return (way + Vector3.UP * 0.12).normalized()
		"behind":
			return (way.cross(Vector3.UP) * -1.0 + Vector3.UP * 0.5).normalized()
	return (way.cross(Vector3.UP) + Vector3.UP * 0.12).normalized()


func _opt(args: PackedStringArray, name: String, other: String) -> String:
	var at := args.find(name)
	return args[at + 1] if at >= 0 and at + 1 < args.size() else other


func _v(p: Vector3) -> String:
	return "%.2f,%.2f,%.2f" % [p.x, p.y, p.z]
