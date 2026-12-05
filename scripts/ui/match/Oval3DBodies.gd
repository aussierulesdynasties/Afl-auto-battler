class_name Oval3DBodies
extends RefCounted
## Real body contact on the 3D oval (director 2026-12-05: "i dont want any invisible barriers or fake
## contact, the models must have real physics and really collide and push"; he chose "B hybrid").
## A man near another (ON) has his bones made physical bodies in Godot's physics engine (Jolt): each
## body is driven, every physics tick, at the speed that takes it to where his clip puts that bone, so
## with nobody touching him he moves exactly as his clip does. Where two men's bodies meet, the engine
## parts them by their mass and speed (a heavier, faster man moves the other more), and the push on
## his hips is given back to his token, so where he is drawn is where the director has him. Away from
## everyone (beyond ON) his bones are animation only, as before.

## m between two men's hips at which both turn physical (director 2026-12-05, option B: "it would
## only switch on for men within 2 m of someone").
const ON := 2.0
## Bodies on his bones: [bone, end bone ("" for the head's ball), radius m, share of his weight].
## Radii as tools/oval3d/check_pair.gd (a footballer in kit). Weight shares from Winter, Biomechanics
## and Motor Control of Human Movement (4th ed. 2009), table 4.1: thorax 0.216; abdomen and pelvis
## 0.139 + 0.142; head and neck 0.081; thigh 0.100; leg 0.0465; foot 0.0145; upper arm 0.028;
## forearm and hand 0.016 + 0.006.
const PARTS := [
	["pelvis", "spine_03", 0.14, 0.281], ["spine_03", "neck_01", 0.14, 0.216], ["head", "", 0.11, 0.081],
	["thigh_l", "calf_l", 0.08, 0.100], ["thigh_r", "calf_r", 0.08, 0.100],
	["calf_l", "foot_l", 0.055, 0.0465], ["calf_r", "foot_r", 0.055, 0.0465],
	["foot_l", "ball_l", 0.045, 0.0145], ["foot_r", "ball_r", 0.045, 0.0145],
	["upperarm_l", "lowerarm_l", 0.05, 0.028], ["upperarm_r", "lowerarm_r", 0.05, 0.028],
	["lowerarm_l", "hand_l", 0.04, 0.022], ["lowerarm_r", "hand_r", 0.04, 0.022]]
## The head's ball sits this far above the head bone along the neck (check_pair.gd).
const HEAD_UP := 0.09
## kg for a man with no weight (the 2026 lists' average at 188 cm, Oval3DBuild.AVG_KG).
const KG := 83.5
## The most a body's drive may change its speed, m/s per s, and its turning speed, rad/s per s: the
## ruck clips' own fastest 1% of moves (99th percentile, measured at a centre bounce in the match,
## 2026-12-05). A body never moves harder than his clip does; where a man is in the way, the engine
## stops it and the rest goes into his hips (director 2026-12-05: "Clip limit").
const PULL := 396.0
const TWIST := 1443.0

var oval: Oval3D
var director: MatchDirector
## Per man (the players, then the umpires): {} until he is first near someone, then {"sim", "bodies": [[PhysicalBone3D, bone]],
## "on": bool, "hips": where his pelvis body would be after this tick untouched (xz), "off": the
## push given since the picture was last drawn, "shoved": the push drawn this frame}.
var _rig: Array = []


func _init(p_oval: Oval3D, p_director: MatchDirector) -> void:
	oval = p_oval
	director = p_director


## The picture is being drawn from the tokens again (Oval3D.sync): the pushes given are in the poses,
## and each man's is kept as this frame's shove (shoved).
func synced() -> void:
	for r in _rig:
		if not r.is_empty():
			var off: Vector3 = r["off"]
			r["shoved"] = Vector2(off.x, off.z)
			r["off"] = Vector3.ZERO


## How far the bodies' contact moved man `i` (xz) since the frame before this one was drawn: a shove
## moves him but is not a step of his, so he never turns to face it (director 2026-12-05, "a shove
## moves him but never turns him").
func shoved(i: int) -> Vector2:
	if i >= _rig.size() or (_rig[i] as Dictionary).is_empty():
		return Vector2.ZERO
	return (_rig[i] as Dictionary).get("shoved", Vector2.ZERO)


## One physics tick: who is near whom, then every physical man's bodies driven at his clip's pose,
## and the push his hips took last tick handed to him. The umpires are men too (director 2026-12-05:
## his invisible barrier "replaced by a real body, like the players have"): after the players in
## _rig, umpire k at players + k.
func tick(dt: float) -> void:
	if dt <= 0.0:
		return
	var n: int = mini(oval.players.size(), director.tokens.size())
	var men: Array = oval.players.slice(0, n) + oval.umpires
	while _rig.size() < men.size():
		_rig.append({})
	var hips := []
	for p in men:
		var nd: Node3D = p["node"]
		hips.append(Vector2(nd.position.x, nd.position.z) if nd.visible else Vector2.INF)
	var near := {}
	for i in range(men.size()):
		if hips[i] == Vector2.INF:
			continue
		for j in range(i + 1, men.size()):
			if hips[j] != Vector2.INF and (hips[i] as Vector2).distance_to(hips[j]) < ON:
				near[i] = true
				near[j] = true
	var players := {}
	for i in near:
		if int(i) < n:
			players[i] = true
	director.bodied = players
	for i in range(men.size()):
		var on := near.has(i)
		var r: Dictionary = _rig[i]
		if on and r.is_empty():
			r = _build(men[i])
			_rig[i] = r
		if r.is_empty():
			continue
		if on and not bool(r["on"]):
			_place(men[i], r)
			(r["sim"] as PhysicalBoneSimulator3D).physical_bones_start_simulation()
			r["on"] = true
		elif not on and bool(r["on"]):
			(r["sim"] as PhysicalBoneSimulator3D).physical_bones_stop_simulation()
			r["on"] = false
		if bool(r["on"]):
			if i < n:
				_give_push(i, r)
			else:
				_push_umpire(men[i], r)
			_drive(men[i], r, dt)


## His bodies: one PhysicalBone3D per PARTS row under a simulator on his skeleton, pinned to the body
## above it, never touching his own other bodies, weighted from his kg.
func _build(p: Dictionary) -> Dictionary:
	var skel: Skeleton3D = p["skel"]
	var sim := PhysicalBoneSimulator3D.new()
	sim.name = "Bodies"
	skel.add_child(sim)
	var kg := float(p.get("kg", 0.0))
	if kg <= 0.0:
		kg = KG
	var pose := _pose(skel)
	var bodies := []
	for part in PARTS:
		var bone := skel.find_bone(str(part[0]))
		if bone < 0:
			continue
		var pb := PhysicalBone3D.new()
		pb.set("bone_name", str(part[0]))
		pb.joint_type = PhysicalBone3D.JOINT_TYPE_PIN if bodies.size() > 0 else PhysicalBone3D.JOINT_TYPE_NONE
		pb.mass = kg * float(part[3])
		pb.gravity_scale = 0.0
		pb.can_sleep = false
		pb.friction = 0.6
		pb.bounce = 0.0
		# No air drag: a body free of contact goes exactly where its drive sends it, so anything
		# else in where it ends up is the contact (_give_push).
		pb.linear_damp_mode = PhysicalBone3D.DAMP_MODE_REPLACE
		pb.linear_damp = 0.0
		pb.angular_damp_mode = PhysicalBone3D.DAMP_MODE_REPLACE
		pb.angular_damp = 0.0
		var shape := CollisionShape3D.new()
		var g: Transform3D = pose[bone]
		var a := g.origin
		var b: Vector3
		if str(part[1]) == "":
			var up := (a - (pose[skel.find_bone("neck_01")] as Transform3D).origin).normalized()
			a += up * HEAD_UP
			var ball := SphereShape3D.new()
			ball.radius = float(part[2])
			shape.shape = ball
			b = a
		else:
			b = (pose[skel.find_bone(str(part[1]))] as Transform3D).origin
			var cap := CapsuleShape3D.new()
			cap.radius = float(part[2])
			cap.height = a.distance_to(b) + 2.0 * float(part[2])
			shape.shape = cap
		# The shape in the bone's own frame: its centre midway along the bone, its long axis (y)
		# along it.
		var mid := g.affine_inverse() * ((a + b) * 0.5)
		var along := g.basis.inverse() * (b - a)
		var basis := Basis.IDENTITY
		if along.length() > 0.001:
			var y := along.normalized()
			var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
			basis = Basis(x, y, x.cross(y)).orthonormalized()
		shape.transform = Transform3D(basis, mid)
		pb.add_child(shape)
		sim.add_child(pb)
		bodies.append([pb, bone])
	for x in bodies:
		for y in bodies:
			if x != y:
				(x[0] as PhysicalBone3D).add_collision_exception_with(y[0])
	return {"sim": sim, "bodies": bodies, "on": false, "hips": Vector2.INF, "off": Vector3.ZERO, "shoved": Vector2.ZERO}


## His clip's pose: every bone's transform in his skeleton's frame, from the animation's own bone
## poses (what the clip, the foot locks and the look set; not what the bodies last wrote).
func _pose(skel: Skeleton3D) -> Array:
	var out := []
	out.resize(skel.get_bone_count())
	for b in range(skel.get_bone_count()):
		var par := skel.get_bone_parent(b)
		var local := skel.get_bone_pose(b)
		out[b] = (out[par] as Transform3D) * local if par >= 0 else local
	return out


## Each body set where his clip has it before the physics takes him (no jump as it starts).
func _place(p: Dictionary, r: Dictionary) -> void:
	var skel: Skeleton3D = p["skel"]
	var pose := _pose(skel)
	for x in r["bodies"]:
		var pb: PhysicalBone3D = x[0]
		pb.global_transform = skel.global_transform * (pose[int(x[1])] as Transform3D)
		pb.linear_velocity = Vector3.ZERO
		pb.angular_velocity = Vector3.ZERO
	r["hips"] = Vector2.INF
	r["off"] = Vector3.ZERO


## Every body driven at the speed that brings it to his clip's pose in one tick; what the engine does
## with that (a man in the way) is the contact.
func _drive(p: Dictionary, r: Dictionary, dt: float) -> void:
	var skel: Skeleton3D = p["skel"]
	var pose := _pose(skel)
	var g := skel.global_transform
	for x in r["bodies"]:
		var pb: PhysicalBone3D = x[0]
		var want: Transform3D = g * (pose[int(x[1])] as Transform3D)
		want.origin += r["off"] as Vector3
		var now := pb.global_transform
		var need := (want.origin - now.origin) / dt - pb.linear_velocity
		var lim := PULL * dt
		if need.length() > lim:
			need = need.normalized() * lim
		pb.apply_central_impulse(need * pb.mass)
		if x == r["bodies"][0]:
			# Where his hips' body will be after this tick if nothing touches it: its speed, as
			# the drive has just set it, for one tick. Short of the clip's pose when the drive
			# could not get there in a tick: that lag is his, not a push.
			var h := now.origin + (pb.linear_velocity + need) * dt
			r["hips"] = Vector2(h.x, h.z)
		var q := (want.basis.orthonormalized() * now.basis.orthonormalized().inverse()).get_rotation_quaternion()
		if q.w < 0.0:
			q = -q
		var ang := q.get_angle()
		var spin := q.get_axis() * ang / dt if ang > 0.0001 else Vector3.ZERO
		var turn := spin - pb.angular_velocity
		if turn.length() > TWIST * dt:
			turn = turn.normalized() * TWIST * dt
		pb.angular_velocity += turn


## An umpire has no token: the push on his hips moves him where he stands (Oval3D._move_umpires
## walks him on from there), and his clip's pose moves with him at once, so nothing is carried.
func _push_umpire(u: Dictionary, r: Dictionary) -> void:
	if r["hips"] == Vector2.INF:
		return
	var pb: PhysicalBone3D = (r["bodies"][0] as Array)[0]
	var push: Vector2 = Vector2(pb.global_position.x, pb.global_position.z) - (r["hips"] as Vector2)
	if push.length() > 0.0005:
		(u["node"] as Node3D).position += Vector3(push.x, 0.0, push.y)


## The contact's push on his hips (where his pelvis body is against where it would have been
## untouched, _drive) moves his token: he is where the bodies put him, and the director carries on from there.
func _give_push(i: int, r: Dictionary) -> void:
	if r["hips"] == Vector2.INF:
		return
	var pb: PhysicalBone3D = (r["bodies"][0] as Array)[0]
	var got := Vector2(pb.global_position.x, pb.global_position.z)
	var push: Vector2 = got - (r["hips"] as Vector2)
	if push.length() > 0.0005:
		var t: Dictionary = director.tokens[i]
		t["pos"] = (t["pos"] as Vector2) + push
		# Until the picture is next drawn from his token, his clip's pose is still where it was:
		# what he has been pushed is carried on it, so no tick gives the same push twice.
		r["off"] += Vector3(push.x, 0.0, push.y)

