extends SceneTree
## Films the run-down tackle that knocks the ball loose (run_down_stage.gd: no match is played), prints a line a picture:
##   godot --path . --fixed-fps 60 --script tools/visual/film_run_down.gd -- [--out DIR] [--views game,stay,close,front,side,behind] [--side 0|1]
##         [--held] [--pace X] [--run M] [--rolls M] [--across M] [--behind M] [--clear M] [--heights CM,CM] [--from S] [--to S] [--size WxH]
## Headless, or without --out, it only prints. Pictures go to DIR/<view>_NNNN.png, 30 a second of play:
##   game    the match's own coverage (Oval3DBroadcast)       front   ahead of the two of them, looking back at them
##   stay    the match's own until the contact, then from there it stays on the two of them (the match's goes with the ball)
##   close   from the match camera's own place, zoomed in on the two of them
##   side    square on to the run, on the ground's near side   behind  the other side of them, from higher up
## Every line ends with how much of the two of them other men hide from the match camera ("hid", 0 to 1), and where the two
## are in the pictures of "game" and of "stay" ("on x,y x,y", px), then how high the two heads are (m).
## --from, --to: seconds before and after the contact (1.5 and 3). --held: the tackle sticks and the umpire balls it up.
## --fixed-fps 60 always: the men's bodies (Oval3DBodies) then take one physics tick a step, as in a match at 60 pictures a
## second; without it a slow film shoves them many times over.
## --pace: from the contact the take plays X times as fast as it was filmed (1.65 as fast as the match plays everything);
## without it the two men are up as the match has them (see the stage).
## --run: metres the man with the ball runs before he is caught. --rolls: metres past that spot the ball stops, --across: how far
## across the ground (he is caught at 3).
## --behind: metres behind him the tackler starts the chase (without it, wherever the match has him).
## --clear: metres the other men are kept away from the two of them (without it, wherever the match has them).
## --heights: how tall the tackler and the tackled man are (without it, as the squads have them).
## The other men are hidden in every view but "game" and "stay", or they stand in front of the two; so is the ball once one of
## them has picked it up, or it floats by with nobody at it.

const FAR := 9.0
## Metres across the picture at the two of them in the "close" view.
const CLOSE := 8.0

var _hid: Array[Node3D] = []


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
	# The way they run into it: over the half second before the contact (earlier the chase may not have begun).
	var way := Vector3.ZERO
	var ran: Array[Vector3] = []
	for pass_ in range(2):
		var s = load("res://tools/visual/run_down_stage.gd").new()
		s.pace_of_film = float(_opt(args, "--pace", "0"))
		s.clear = float(_opt(args, "--clear", "0"))
		s.stage(int(_opt(args, "--side", "0")), not "--held" in args, float(_opt(args, "--run", "14")),
				float(_opt(args, "--rolls", "12")), Vector2(float(_opt(args, "--behind", "0")), 0.0), float(_opt(args, "--across", "1")))
		var world := SubViewport.new()
		world.own_world_3d = true
		world.size = Vector2i(int(size[0]), int(size[1]))
		world.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(world)
		s.build(world)
		var tall := _opt(args, "--heights", "").split(",", false)
		for i in tall.size():
			var p: Dictionary = s.oval.players[[s.who, s.victim][i]]
			load("res://scripts/ui/match/Oval3DBuild.gd").apply(p, s.oval.player_glb, {"height_cm": float(tall[i])}, str(p.get("pid", "")))
		var tv = load("res://scripts/ui/match/Oval3DBroadcast.gd").new(s.oval)
		var n := 0
		var loose := false      # knocked out of his hands
		var gone := false       # and picked up by one of the others
		var stay := []          # the match camera at the contact: its place, its view, and the way from it to the two
		for f in range(1800):
			await process_frame      # one physics tick
			s.step()
			tv.frame(s.DT, s.DT)
			var hips: Vector3 = (s.bone(s.who, "pelvis") + s.bone(s.victim, "pelvis")) * 0.5
			if pass_ == 0:
				ran.append(hips)
				if s.beat() == s.TACKLE and s.phase() == "down":
					hit = f
					var last := ran[maxi(0, f - int(0.5 * s.FPS))]
					way = Vector3(hips.x - last.x, 0.0, hips.z - last.z).normalized()
					break
				continue
			if f > hit:
				loose = loose or s.director.ball["mode"] == "loose"
				gone = loose and (gone or s.director.ball["mode"] != "loose")
			if f < hit - int(before * s.FPS) or (f - hit) % 2 != 0:
				continue
			if f > hit + int(after * s.FPS):
				break
			var c: Camera3D = s.oval.camera
			var own := [c.global_transform, c.fov, c.near]
			var two := hips + Vector3.UP * 0.6
			if f <= hit:
				stay = [c.global_transform, c.fov, two - c.global_position]
			var on := c.unproject_position(two)
			_stay(c, stay, two)
			var on2 := c.unproject_position(two)
			c.global_transform = own[0]
			c.fov = own[1]
			print("P %d at %.3f %s/%s take %s %.3f T %s C %s ball %s %s hid %.2f on %.0f,%.0f %.0f,%.0f heads %.2f,%.2f" % [n, (f - hit) / s.FPS, s.beat(), s.phase(), s.take(s.victim),
					s.take_t(s.victim), _v(s.bone(s.who, "pelvis")), _v(s.bone(s.victim, "pelvis")), _v(s.oval.ball.global_position), s.director.ball["mode"], hidden(s, c),
					on.x, on.y, on2.x, on2.y, s.bone(s.who, "head").y, s.bone(s.victim, "head").y])
			if draw:
				# The other views are of this same moment: the bodies wait for them.
				for v in views:
					DirAccess.make_dir_recursive_absolute(out)
					var look := Vector3(hips.x, 0.8, hips.z)
					_others(s, v in ["game", "stay"], gone)
					if v == "stay":
						_stay(c, stay, two)
					elif v == "close":
						c.look_at(look, Vector3.UP)
						c.fov = rad_to_deg(2.0 * atan(CLOSE * 0.5 * world.size.y / world.size.x / c.global_position.distance_to(look)))
					elif v != "game":
						c.fov = 34.0
						c.near = 0.1      # the match camera's own is metres out: it would cut away everything here
						c.global_position = look + _from(v, way) * FAR
						c.look_at(look, Vector3.UP)
					world.render_target_update_mode = SubViewport.UPDATE_ONCE
					await RenderingServer.frame_post_draw
					world.get_texture().get_image().save_png("%s/%s_%04d.png" % [out, v, n])
					PhysicsServer3D.set_active(false)
					s.oval.set_physics_process(false)
					c.global_transform = own[0]
					c.fov = own[1]
					c.near = own[2]
				_others(s, true)
				PhysicsServer3D.set_active(true)
				s.oval.set_physics_process(true)
			n += 1
		s.oval.queue_free()
		world.queue_free()
		await process_frame
	print("DONE %d ms" % Time.get_ticks_msec())
	quit()


## Camera c where it was as `stay` was noted, turned (never rolled) to have `two` where they were in its picture then.
func _stay(c: Camera3D, stay: Array, two: Vector3) -> void:
	c.global_transform = stay[0]
	c.fov = stay[1]
	var was: Vector3 = stay[2]
	var now := two - c.global_position
	var flat := Vector2(was.x, was.z).length()
	c.global_basis = Basis(Vector3.UP, atan2(now.x, now.z) - atan2(was.x, was.z)) * c.global_basis
	c.global_basis = Basis(c.global_basis.x.normalized(), atan2(now.y, Vector2(now.x, now.z).length()) - atan2(was.y, flat)) * c.global_basis


## Hides everybody but the tackler and his man (and the ball, if one of the others has it), or shows those it hid again.
func _others(s, shown: bool, ball := false) -> void:
	if shown:
		for m in _hid:
			m.visible = true
		_hid.clear()
		return
	for p in s.oval.players + s.oval.umpires:
		var m: Node3D = p["node"]
		if m.visible and p != s.oval.players[s.who] and p != s.oval.players[s.victim]:
			m.visible = false
			_hid.append(m)
	if ball and s.oval.ball.visible:
		s.oval.ball.visible = false
		_hid.append(s.oval.ball)


## How much of the box round the tackler and his man is behind other men's bodies, from camera c (0 to 1).
func hidden(s, c: Camera3D) -> float:
	var two := [s.oval.players[s.who], s.oval.players[s.victim]]
	var pair := _box(two[0], c).merge(_box(two[1], c))
	var near := minf(_deep(two[0], c), _deep(two[1], c))
	const N := 12
	var covered := 0
	var men := []
	for p in s.oval.players + s.oval.umpires:
		if not p in two and (p["node"] as Node3D).visible and _deep(p, c) > 0.5 and _deep(p, c) < near:
			men.append(_box(p, c))
	for x in range(N):
		for y in range(N):
			var p := pair.position + pair.size * Vector2((x + 0.5) / N, (y + 0.5) / N)
			if men.any(func(b): return (b as Rect2).has_point(p)):
				covered += 1
	return float(covered) / (N * N)


## Where a man's bone is, player or umpire.
func _bone(p: Dictionary, b: String) -> Vector3:
	var skel: Skeleton3D = p["skel"]
	return skel.global_transform * skel.get_bone_global_pose(skel.find_bone(b)).origin


## How far a man's hips are in front of camera c.
func _deep(p: Dictionary, c: Camera3D) -> float:
	return -(c.global_transform.affine_inverse() * _bone(p, "pelvis")).z


## The box round a man as camera c sees it (sideways and up over the distance).
func _box(p: Dictionary, c: Camera3D) -> Rect2:
	var inv := c.global_transform.affine_inverse()
	var r := Rect2()
	for b in ["head", "pelvis", "hand_l", "hand_r", "foot_l", "foot_r"]:
		var q: Vector3 = inv * _bone(p, b)
		var at := Vector2(q.x, q.y) / maxf(-q.z, 0.1)
		r = Rect2(at, Vector2.ZERO) if b == "head" else r.expand(at)
	return r.grow(0.12 / maxf(_deep(p, c), 0.1))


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
