extends SceneTree
## What the two men of the run-down tackle (run_down_stage.gd: no match is played) do as the take lets them go, a line a
## picture (30 a second of play) for each, then how far his hips turned at most in one picture:
##   godot --headless --path . --fixed-fps 60 --script tools/visual/let_go_probe.gd -- [--side 0|1] [--pace X] [--run M]
##         [--rolls M] [--across M] [--clear M] [--held] [--pictures N]
## The options are film_run_down.gd's own, --pictures how many after the let-go (25).
## A line: the man (T the tackler, C the man he caught) and the step, seconds into the take (-1 once it is over), the way his
## hips face and how far they turned since the picture before, the way his node faces, how fast he is drawn moving and which
## way, his token's speed and way, how far he is drawn off his spot, the clip, the start or stop he is in, the rest left
## before the next one, the distance to where the play sends him and how hard, his head's height. Ways are in degrees, m, m/s.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var s = load("res://tools/visual/run_down_stage.gd").new()
	s.pace_of_film = float(_opt(args, "--pace", "0"))
	s.clear = float(_opt(args, "--clear", "0"))
	s.stage(int(_opt(args, "--side", "0")), not "--held" in args, float(_opt(args, "--run", "14")),
			float(_opt(args, "--rolls", "12")), Vector2.ZERO, float(_opt(args, "--across", "1")))
	s.build(root)
	var pictures := int(_opt(args, "--pictures", "25"))
	var men := {}
	for w in [["T", s.who], ["C", s.victim]]:
		men[w[1]] = {"name": w[0], "after": -1, "was": NAN, "most": 0.0}
	for f in range(1800):
		await process_frame
		s.step()
		if f % 2 != 0:
			continue
		for i in men:
			_line(s, i, men[i], f, pictures)
		if men.values().all(func(m): return m["after"] >= pictures):
			break
	for m in men.values():
		print("%s: his hips turned %.0f degrees in a picture at most" % [m["name"], m["most"]])
	quit()


func _line(s, i: int, m: Dictionary, f: int, pictures: int) -> void:
	var into: float = s.take_t(i)
	if into >= 0.0:
		m["after"] = 0
	elif m["after"] >= 0:
		m["after"] += 1
	var p: Dictionary = s.oval.players[i]
	var skel: Skeleton3D = p["skel"]
	var hips := rad_to_deg(s.oval.anim._yaw_of(skel.global_transform.basis * skel.get_bone_global_pose(skel.find_bone("pelvis")).basis))
	var by := 0.0 if is_nan(m["was"]) else wrapf(hips - float(m["was"]), -180.0, 180.0)
	m["was"] = hips
	# From the last tenth of a second of the take.
	var up: float = s.oval.anim._pairs[s.take(i)].get("up_s", INF) if into >= 0.0 else 0.0
	if m["after"] < 0 or m["after"] > pictures or into < up - 0.1 and into >= 0.0:
		return
	m["most"] = maxf(m["most"], absf(by))
	var t: Dictionary = s.director.tokens[i]
	var pace: Vector2 = s.oval.anim._pace[i]
	var vel: Vector2 = t["vel"]
	var ap: AnimationPlayer = p["anim"]
	print("%s %d take %.2f hips %.0f (%+.0f) node %.0f drawn %.1f>%.0f token %.1f>%.0f off %.2f %s@%.2f move %s rest %.2f to %.1f at %.2f head %.2f" % [m["name"], f, into,
			hips, by, rad_to_deg((p["node"] as Node3D).rotation.y), pace.length(), rad_to_deg(atan2(pace.x, pace.y)), vel.length(), rad_to_deg(atan2(vel.x, vel.y)),
			(s.oval.anim._gap[i] as Vector2).length(), ap.current_animation, ap.current_animation_position, (t.get("move", {}) as Dictionary).get("name", "-"),
			float(t.get("move_rest", 0.0)), (t["goal"] as Vector2).distance_to(t["pos"]), float(t["urgency"]), s.bone(i, "head").y])


func _opt(args: PackedStringArray, name: String, other: String) -> String:
	var at := args.find(name)
	return args[at + 1] if at >= 0 and at + 1 < args.size() else other
