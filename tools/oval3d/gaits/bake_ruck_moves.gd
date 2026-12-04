extends SceneTree
## Bakes the centre-bounce ruck contest as two moves (MatchMotion's moves: the token runs the clip's
## own ground path, so the player physics holds the two men apart, director 2026-12-05 "Yes, wire it"):
##   ruck_win:  ruck_jump_01 (player_mh.glb) whole.
##   ruck_loss: ruck_jump_01 to LOSS_AT, then over BLEND_S into ruck_swat (the Mixamo swat, retargeted)
##              from SWAT_AT, its hips turned and moved to carry on from the jump's at the switch
##              (both falling through about 1.34 m there), to SWAT_END.
## Each is taken out of the body as the moves are (tools/oval3d/gaits/retarget_bvh.py :move): the hips'
## ground path and the facing, smoothed over about one step (0.3 s), come out of the pelvis and are kept
## as the move's path [ahead, right, yaw_left] from where it begins, ahead along his facing at the start.
## Writes assets/oval3d/ruck_clips.res (an AnimationLibrary) and assets/oval3d/ruck_clips.moves.json,
## both private (docs/EPIC_ASSETS.md).
##   godot --headless --path . --script tools/oval3d/gaits/bake_ruck_moves.gd -- --swat path/to/ruck_solo.glb
const FPS := 30.0
const SMOOTH := 9                 # frames: the path smoothed over about one step (0.3 s)
const JUMP := "ruck_jump_01"
const SWAT := "ruck_swat"
const LOSS_AT := 1.467            # s in the jump: hips 1.35 m, falling
const SWAT_AT := 0.433            # s in the swat: hips 1.33 m, falling
const BLEND_S := 0.12             # s
## s in the swat where it ends: swing and landing, then the match takes him on (director 2026-12-05 "Cut after
## landing"; past it the actor turns round and walks back to his mark).
const SWAT_END := 1.0
const TAP := 1.167                # s in the jump: the tapping palm at its highest
const OUT_RES := "res://assets/oval3d/ruck_clips.res"
const OUT_JSON := "res://assets/oval3d/ruck_clips.moves.json"

var _ap: AnimationPlayer
var _skel: Skeleton3D
var _pelvis := -1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var swat_glb := ""
	var a := OS.get_cmdline_user_args()
	for i in range(a.size()):
		if str(a[i]) == "--swat":
			swat_glb = str(a[i + 1])
	var scene: Node3D = (load("res://assets/oval3d/player_mh.glb") as PackedScene).instantiate()
	root.add_child(scene)
	_ap = scene.find_children("*", "AnimationPlayer", true, false)[0]
	_skel = scene.find_children("*", "Skeleton3D", true, false)[0]
	_ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_pelvis = _skel.find_bone("pelvis")
	var key := str(_ap.get_node(_ap.root_node).get_path_to(_skel))
	# The swat, its tracks pointed at this skeleton by bone name.
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(swat_glb, st) != OK:
		push_error("no swat glb: " + swat_glb)
		quit(1)
		return
	var n := doc.generate_scene(st)
	var src: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	var sw: Animation = src.get_animation(SWAT).duplicate(true)
	for t in range(sw.get_track_count()):
		var path := sw.track_get_path(t)
		var bone := path.get_concatenated_subnames()
		if bone == "":
			bone = str(path.get_name(path.get_name_count() - 1))
		sw.track_set_path(t, NodePath(key + ":" + bone))
	sw.loop_mode = Animation.LOOP_NONE
	n.free()
	var lib := AnimationLibrary.new()
	lib.add_animation(SWAT, sw)
	_ap.add_animation_library("x", lib)
	print("RIG skeleton global %s  pelvis parent %d" % [_skel.global_transform, _skel.get_bone_parent(_pelvis)])

	var jump_len := _ap.get_animation(JUMP).length
	var swat_len := sw.length
	# The swat's pelvis turned and moved (in the skeleton's space) so that at SWAT_AT his hips are where
	# the jump's are at LOSS_AT, facing the same way.
	var fj := _pose(JUMP, LOSS_AT)
	var fs := _pose("x/" + SWAT, SWAT_AT)
	var hj := _hips_world(fj)
	var hs := _hips_world(fs)
	var th := _yaw(fj) - _yaw(fs)
	var W := Transform3D(Basis(), Vector3(hj.origin.x, 0, hj.origin.z)) * Transform3D(Basis(Vector3.UP, th), Vector3.ZERO) \
			* Transform3D(Basis(), -Vector3(hs.origin.x, 0, hs.origin.z))
	print("ALIGN swat turned %.1f deg; jump hips %.2f at %.3f, swat %.2f at %.3f" % [rad_to_deg(th), hj.origin.y, LOSS_AT, hs.origin.y, SWAT_AT])

	var frames := {"ruck_win": [], "ruck_loss": []}
	var k := 0
	while k / FPS <= jump_len + 0.0001:
		frames["ruck_win"].append(_pose(JUMP, k / FPS))
		k += 1
	var loss_len := LOSS_AT + (minf(SWAT_END, swat_len) - SWAT_AT)
	k = 0
	while k / FPS <= loss_len + 0.0001:
		var t := k / FPS
		var f: Dictionary
		if t < LOSS_AT:
			f = _pose(JUMP, t)
		else:
			var s := _aligned(_pose("x/" + SWAT, SWAT_AT + (t - LOSS_AT)), W)
			if t < LOSS_AT + BLEND_S:
				f = _mix(_pose(JUMP, minf(t, jump_len)), s, (t - LOSS_AT) / BLEND_S)
			else:
				f = s
		frames["ruck_loss"].append(f)
		k += 1

	var out_lib := AnimationLibrary.new()
	var paths := {}
	for name in frames:
		var r := _in_place(frames[name], key)
		out_lib.add_animation(name, r["anim"])
		paths[name] = {"fps": FPS, "path": r["path"], "tap": TAP if name == "ruck_win" else -1.0}
		var last: Array = r["path"][-1]
		print("MOVE %s: %d frames (%.2f s), ends %.2f m ahead %.2f m right, turned %.1f deg" % [name,
				(r["path"] as Array).size(), ((r["path"] as Array).size() - 1) / FPS, last[0], last[1], rad_to_deg(last[2])])
	ResourceSaver.save(out_lib, OUT_RES)
	var fh := FileAccess.open(OUT_JSON, FileAccess.WRITE)
	fh.store_string(JSON.stringify(paths))
	fh.close()
	print("WROTE ", OUT_RES, " ", OUT_JSON)
	quit(0)


## Every bone's local pose (rotation; pelvis position too) in `anim` at t.
func _pose(anim: String, t: float) -> Dictionary:
	if _ap.current_animation != anim:
		_ap.play(anim)
	_ap.seek(t, true)
	_ap.advance(0.0)
	_skel.force_update_all_bone_transforms()
	var rot := {}
	for b in range(_skel.get_bone_count()):
		rot[b] = _skel.get_bone_pose_rotation(b)
	return {"rot": rot, "pos": _skel.get_bone_pose_position(_pelvis)}


## The pelvis in world space for pose f (the scene sits at the origin).
func _hips_world(f: Dictionary) -> Transform3D:
	return _skel.global_transform * _above(f) * Transform3D(Basis(f["rot"][_pelvis]), f["pos"])


## The pelvis's parent chain in pose f (its own rotations; their positions do not move).
func _above(f: Dictionary) -> Transform3D:
	var g := Transform3D()
	var b := _skel.get_bone_parent(_pelvis)
	while b >= 0:
		g = Transform3D(Basis(f["rot"][b]), _skel.get_bone_pose_position(b)) * g
		b = _skel.get_bone_parent(b)
	return g


## The way his hips face (rotation.y, a figure facing +z at 0), from the thighs (children of the pelvis).
func _yaw(f: Dictionary) -> float:
	var hw := _hips_world(f)
	var r := hw.basis * (_skel.get_bone_pose_position(_skel.find_bone("thigh_r")) - _skel.get_bone_pose_position(_skel.find_bone("thigh_l")))
	r.y = 0.0
	var fw := Vector3.UP.cross(r).normalized()
	return atan2(fw.x, fw.z)


## Pose f with its pelvis moved by world transform w.
func _aligned(f: Dictionary, w: Transform3D) -> Dictionary:
	var hw := w * _hips_world(f)
	var loc := _to_local(hw, f)
	var rot: Dictionary = (f["rot"] as Dictionary).duplicate()
	rot[_pelvis] = loc.basis.get_rotation_quaternion()
	return {"rot": rot, "pos": loc.origin}


## A pelvis world transform back to the pelvis bone's own space.
func _to_local(hw: Transform3D, f: Dictionary) -> Transform3D:
	return (_skel.global_transform * _above(f)).affine_inverse() * hw


func _mix(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	var rot := {}
	for bone in a["rot"]:
		rot[bone] = (a["rot"][bone] as Quaternion).slerp(b["rot"][bone], u)
	return {"rot": rot, "pos": (a["pos"] as Vector3).lerp(b["pos"], u)}


## The frames with the smoothed hips' ground path and facing taken out of the pelvis (he plays in place,
## facing +z), and that path from where he began.
func _in_place(fr: Array, key: String) -> Dictionary:
	var n := fr.size()
	var gx := PackedFloat32Array(); var gz := PackedFloat32Array(); var gy := PackedFloat32Array()
	var prev := 0.0
	for i in range(n):
		var hw := _hips_world(fr[i])
		gx.append(hw.origin.x)
		gz.append(hw.origin.z)
		var y := _yaw(fr[i])
		if i > 0:
			y = prev + wrapf(y - prev, -PI, PI)   # unwrapped
		prev = y
		gy.append(y)
	var sx := _smooth(gx); var sz := _smooth(gz); var sy := _smooth(gy)
	# The path's frame: the way his hips travel from the start to the tap (he runs at the ball; his
	# hips open side-on as he goes up), so "ahead" is his run.
	var kt := mini(roundi(TAP * FPS), n - 1)
	var y0 := atan2(sx[kt] - sx[0], sz[kt] - sz[0])
	var ys := ""
	for i in range(0, n, 6):
		ys += " %.2f:%.0f" % [i / FPS, rad_to_deg(sy[i] - y0)]
	print("YAW", ys)
	var f0 := Vector2(sin(y0), cos(y0))       # ahead, on the ground (x, z)
	var r0 := Vector2(-cos(y0), sin(y0))      # his right
	var path := []
	var an := Animation.new()
	an.length = (n - 1) / FPS
	an.loop_mode = Animation.LOOP_NONE
	var tracks := {}
	for b in range(_skel.get_bone_count()):
		var t := an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(t, NodePath(key + ":" + _skel.get_bone_name(b)))
		tracks[b] = t
	var tp := an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(tp, NodePath(key + ":pelvis"))
	for i in range(n):
		var d := Vector2(sx[i] - sx[0], sz[i] - sz[0])
		path.append([snappedf(d.dot(f0), 0.0001), snappedf(d.dot(r0), 0.0001), snappedf(sy[i] - y0, 0.0001)])
		# Node at the path's point, turned by its yaw: the pelvis seen from there.
		var nd := Transform3D(Basis(Vector3.UP, sy[i]), Vector3(sx[i], 0.0, sz[i]))
		var loc := _to_local(nd.affine_inverse() * _hips_world(fr[i]), fr[i])
		var f: Dictionary = fr[i]
		for b in tracks:
			var q: Quaternion = loc.basis.get_rotation_quaternion() if b == _pelvis else f["rot"][b]
			an.rotation_track_insert_key(tracks[b], i / FPS, q)
		an.position_track_insert_key(tp, i / FPS, loc.origin)
	return {"anim": an, "path": path}


func _smooth(v: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var h := SMOOTH / 2
	for i in range(v.size()):
		var s := 0.0
		var c := 0
		for j in range(i - h, i + h + 1):
			s += v[clampi(j, 0, v.size() - 1)]
			c += 1
		out.append(s / c)
	return out
