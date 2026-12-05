extends SceneTree
## Film the one-off moves (starts, stops, turns: moves_clips.glb + its .moves.json path) on the match
## body, the node carried along each move's own ground path and facing, turf marked every 0.5 m.
## Measures planted-foot drift (a ball bone under FOOT_DOWN and under STILL m/s that moves over the turf).
##   godot --path . --rendering-method mobile --script tools/oval3d/gaits/film_moves.gd -- CLIPS_GLB OUT_DIR [CLIP ...]
## Writes OUT_DIR/<clip>_<view>_<n>.png (view g: high game angle from the side, f: front), 15 a second.

const GLB := "res://assets/oval3d/player_mh.glb"
const FOOT_DOWN := 0.045
const STILL := 0.5   # m/s over the turf


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.low_processor_usage_mode = false
	create_timer(1800.0).timeout.connect(func(): print("TIMEOUT"); quit(1))
	await process_frame
	var args := OS.get_cmdline_user_args()
	var clips := str(args[0])
	var out := str(args[1])
	var only := args.slice(2)
	var draw := DisplayServer.get_name() != "headless"
	var paths: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(clips.get_basename() + ".moves.json"))
	root.size = Vector2i(480, 640)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.62, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	root.add_child(sun)
	var turf := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	turf.mesh = pm
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.25, 0.45, 0.22)
	turf.material_override = tm
	root.add_child(turf)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.95, 0.95, 0.95)
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k in range(-60, 61):
		for across in [false, true]:
			var l := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.012, 0.002, 60.0) if not across else Vector3(60.0, 0.002, 0.012)
			l.mesh = bm
			l.material_override = lm
			l.position = Vector3(k * 0.5, 0.001, 0.0) if not across else Vector3(0.0, 0.001, k * 0.5)
			root.add_child(l)
	var scene: Node3D = (load(GLB) as PackedScene).instantiate()
	root.add_child(scene)
	var ap: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	var sk: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var key := str(ap.get_node(ap.root_node).get_path_to(sk))
	var gs := GLTFState.new()
	var gd := GLTFDocument.new()
	gd.append_from_file(clips, gs)
	var src_scene: Node = gd.generate_scene(gs)
	var src: AnimationPlayer = src_scene.find_children("*", "AnimationPlayer", true, false)[0]
	var lib := AnimationLibrary.new()
	var names := []
	for name in src.get_animation_list():
		if not only.is_empty() and not only.has(str(name)):
			continue
		var a: Animation = src.get_animation(name).duplicate(true)
		for t in range(a.get_track_count()):
			var path := a.track_get_path(t)
			var bone := path.get_concatenated_subnames()
			if bone == "":
				bone = str(path.get_name(path.get_name_count() - 1))
			a.track_set_path(t, NodePath(key + ":" + bone))
		a.loop_mode = Animation.LOOP_NONE
		lib.add_animation(name, a)
		names.append(str(name))
	ap.add_animation_library("m", lib)
	var cam := Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	cam.current = true
	DirAccess.make_dir_recursive_absolute(out)
	names.sort()
	for name in names:
		var mp: Dictionary = paths[name]
		var pts: Array = mp["path"]
		var fps := float(mp["fps"])
		var length := (pts.size() - 1) / fps
		ap.play("m/" + name)
		var down := {}
		var last := {}
		var slides := []
		var lo := INF
		var views := ["g", "f"] if draw else ["x"]
		for view in views:
			var n := 0
			var t := 0.0
			while t <= length + 1e-4:
				ap.seek(t, true)
				ap.pause()
				var fi := t * fps
				var i0 := mini(int(fi), pts.size() - 1)
				var i1 := mini(i0 + 1, pts.size() - 1)
				var w := fi - i0
				var q0: Array = pts[i0]
				var q1: Array = pts[i1]
				var ahead := lerpf(q0[0], q1[0], w)
				var right := lerpf(q0[1], q1[1], w)
				var yaw := lerpf(q0[2], q1[2], w)
				# Faces +Z at yaw 0 (as the match: rotation.y = atan2(vel.x, vel.z)); his right is -X.
				scene.position = Vector3(-right, 0.0, ahead)
				scene.rotation.y = yaw
				if view == "x" or view == "g":
					for f in ["ball_l", "ball_r"]:
						var p := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(f)).origin
						lo = minf(lo, p.y)
						# planted = low and still over the turf (as footlock.py's STILL), not a low swing
						var sp := INF if not last.has(f) else Vector2(p.x - (last[f] as Vector3).x, p.z - (last[f] as Vector3).z).length() * 15.0
						last[f] = p
						if p.y < FOOT_DOWN and sp < STILL:
							if not down.has(f):
								down[f] = p
							else:
								slides.append(Vector2(p.x - (down[f] as Vector3).x, p.z - (down[f] as Vector3).z).length())
						else:
							down.erase(f)
				if draw:
					var hips := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("pelvis")).origin
					var aim := Vector3(hips.x, 0.8, hips.z)
					if view == "g":   # high, from his left at the start, like the broadcast camera
						cam.position = aim + Vector3(7.0, 4.5, 0.0)
					else:             # front: the way he faces at the start
						cam.position = aim + Vector3(0.0, 0.6, 6.0)
					cam.look_at(aim, Vector3.UP)
					await process_frame
					await process_frame
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("%s/%s_%s_%03d.png" % [out, name, view, n])
				n += 1
				t += 1.0 / 15.0
		slides.sort()
		var med := 0.0 if slides.is_empty() else float(slides[slides.size() / 2])
		var worst := 0.0 if slides.is_empty() else float(slides[-1])
		print("MOVE %-15s %.2f s, planted-foot drift median %.3f m worst %.3f m, ball bone lowest %+.3f m"
				% [name, length, med, worst, lo])
	src_scene.free()
	quit()
