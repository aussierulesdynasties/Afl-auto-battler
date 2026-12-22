extends SceneTree
## Film (or measure) a man running with the ball on the real 3D ground: a short passage written by hand,
## staged by the match's own director while no match is played (row 233). He takes the ball out of the
## centre, runs it 29 m and handballs it to a teammate.
##   godot --fixed-fps 60 --path . --rendering-method mobile --script tools/visual/film_carry_run.gd -- OUTDIR [options]
##   godot --headless --fixed-fps 60 --path . --script tools/visual/film_carry_run.gd -- OUTDIR measure [options]
## Always --fixed-fps 60 (film_mark_turn.gd says why). Options:
##   measure      no pictures, only OUTDIR/track.json
##   old          the older carry (Oval3D.carry_glb off), the same passage: the before
##   cams=A,B     tv (the match's own camera), game (close, from the match camera's side), front (close, ahead
##                of him), hands (closer still, from the front); default tv,game,front
##   size=WxH     default 960x720        club=CODE  default GEE        man=CM,KG  his size, not his own
## Pictures: OUTDIR/<cam>_<nnnn>.jpg, one per 60 Hz step, so 60 a second is the game's speed.

const DT := 1.0 / 60.0
const GROUND := "M.C.G."
const FROM := Vector2(-22.0, 9.0)
const TO := Vector2(16.0, 4.0)         # where his teammate takes the handball
const AFTER := 0.35                    # s filmed after his handball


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
	var sz := _opt(args, "size", "960x720").split("x")
	root.size = Vector2i(int(sz[0]), int(sz[1]))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	OS.low_processor_usage_mode = false
	load("res://scripts/ui/match/Oval3DQuality.gd").apply_viewport("high", root)
	var O = load("res://scripts/ui/match/Oval3D.gd")
	if "old" in args:
		O.carry_glb = ""
	var home := _opt(args, "club", "GEE")
	var away := "FRE" if home != "FRE" else "STK"
	var gdb = root.get_node("GameDB")
	var Squad_ = load("res://scripts/sim/Squad.gd")
	var res: Dictionary = load("res://scripts/sim/MatchSim.gd").new(Squad_.new(home, gdb.club_list(home), true, home),
			Squad_.new(away, gdb.club_list(away), false, away), 31).result()
	var on: Array = ((res["roster"] as Array)[0] as Array).slice(0, 18)
	var mids := on.filter(func(p): return str(p["role"]) == "MID")
	var men := [mids[0], mids[1], on.filter(func(p): return str(p["role"]) == "FWD")[0]]
	var log: Array = []
	for e in [["handball", 0], ["kick", 1], ["mark", 2]]:
		var p: Dictionary = men[int(e[1])]
		log.append({"kind": e[0], "side": 0, "num": int(p["num"]), "name": str(p["name"]), "id": str(p["id"]),
				"fp": 0.0, "q": 1, "min": 0, "text": ""})
	res["events"] = log
	var d = load("res://scripts/ui/match/MatchDirector.gd").new()
	d.setup(res, log)
	var oval = O.new()
	oval.ground = "" if measure else GROUND
	root.add_child(oval)
	oval.build(d, home, away)
	oval.set_process(false)
	oval.turf.apply("", "day")
	d._locs[0] = FROM
	d._locs[1] = TO
	d._locs[2] = TO + Vector2(38.0, -6.0)
	var who := int(d._actor_id({"side": 0, "num": int(men[0]["num"])}))
	var pl: Dictionary = oval.players[who]
	var man := _opt(args, "man", "").split(",")
	if man.size() == 2:
		load("res://scripts/ui/match/Oval3DBuild.gd").apply(pl, O.player_glb, {"height_cm": float(man[0]), "weight_kg": float(man[1])}, "carry")
	var sk: Skeleton3D = pl["skel"]
	var tv = load("res://scripts/ui/match/Oval3DBroadcast.gd").new(oval)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.near = 0.2
	cam.far = 3000.0
	var cams := _opt(args, "cams", "tv,game,front").split(",")
	var t := 0.0
	var shot := 0
	var had := false
	var gone := -1.0
	var rows := []
	var look := Vector3.INF
	while t < 20.0 and (gone < 0.0 or t < gone + AFTER):
		await process_frame
		d.advance(DT)
		oval.sync(DT)
		t += DT
		if not measure:
			tv.frame(DT, DT)
			if shot == 0 and t < DT * 1.5:
				oval.camera.make_current()
				for i in 40:   # a new sky's light map takes about 30 frames
					await process_frame
		var his := int(d.ball["holder"]) == who
		had = had or his
		if had and gone < 0.0 and str(d.ball["mode"]) == "flight" and (d.ball["pos"] as Vector2).x > 0.0:
			gone = t
		# From the ball on its way to him.
		if not had and not (str(d.ball["mode"]) == "flight" and (d.ball["pos"] as Vector2).distance_to(d.tokens[who]["pos"]) < 6.0):
			continue
		rows.append(_row(oval, pl, sk, d, who, t))
		if measure:
			continue
		var hips := Vector3(sk.global_transform * sk.get_bone_global_pose(sk.find_bone("pelvis")).origin)
		look = hips if look == Vector3.INF else look.lerp(hips, 0.35)
		var ahead: Vector3 = (oval.global_transform.basis * Vector3(TO.x - FROM.x, 0.0, TO.y - FROM.y)).normalized()
		var tvd: Vector3 = oval.camera.global_position - hips
		tvd.y = 0.0
		for k in range(cams.size()):
			var name := str(cams[k])
			if k == 1:
				_physics(oval, false)   # the same step from the other cameras
			if name == "tv":
				oval.camera.make_current()
			else:
				var way := tvd.normalized() * 11.0
				if name != "game":
					way = ahead.rotated(Vector3.UP, deg_to_rad(28.0)) * (6.0 if name == "front" else 3.2)
				cam.fov = 17.0 if name == "game" else 25.0 if name == "front" else 20.0
				cam.global_position = Vector3(look.x, 0.0, look.z) + way + Vector3.UP * (2.2 if name == "game" else 1.4)
				cam.look_at(Vector3(look.x, 0.95 if name != "hands" else 1.1, look.z), Vector3.UP)
				cam.make_current()
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_jpg(out.path_join("%s_%04d.jpg" % [name, shot]), 0.93)
		_physics(oval, true)
		shot += 1
	var f := FileAccess.open(out.path_join("track.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"dt": DT, "gone": gone, "rows": rows}))
	f.close()
	print("DONE handballed %.2f, %d steps, %d pictures" % [gone, rows.size(), shot])
	quit(0 if gone >= 0.0 else 1)


## One step: his clip, and against his chest the ball (its middle and long axis) and every arm joint.
func _row(oval: Node, pl: Dictionary, sk: Skeleton3D, d: Object, who: int, t: float) -> Dictionary:
	var ap: AnimationPlayer = pl["anim"]
	var chest := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("spine_03"))).affine_inverse()
	var hold: Vector2 = oval.anim.carry_hold(pl)
	var row := {"t": snappedf(t, 0.0001), "clip": str(ap.current_animation), "ct": snappedf(ap.current_animation_position, 0.0001),
			"share": snappedf(hold.x, 0.001), "holder": int(d.ball["holder"]) == who, "mode": str(d.ball["mode"]),
			"speed": snappedf((d.tokens[who]["vel"] as Vector2).length(), 0.01),
			"ball": _v3(chest * oval.ball.global_position), "ball_w": _v3(oval.ball.global_position),
			"axis": _v3(chest.basis * oval.ball.global_transform.basis.z.normalized())}
	for s in ["l", "r"]:
		for b in ["hand_", "lowerarm_", "thumb_03_", "index_03_", "middle_03_", "ring_03_", "pinky_03_"]:
			row[b + s] = _v3(chest * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b + s)).origin))
	return row


func _physics(oval: Node, on: bool) -> void:
	PhysicsServer3D.set_active(on)
	oval.set_physics_process(on)


func _v3(v: Vector3) -> Array:
	return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)]
