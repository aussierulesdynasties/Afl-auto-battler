class_name Oval3DBodies
extends RefCounted
## Real body contact on the 3D oval (director 2026-12-05: "i dont want any invisible barriers or fake
## contact, the models must have real physics and really collide and push"; he chose "B hybrid").
## A man near another (ON) has his bones made physical bodies in Godot's physics engine (Jolt). With
## nobody touching him they ride exactly on his clip and he is drawn as his clip has him. Where two
## men's bodies meet, the engine parts them by their mass and speed (a heavier, faster man moves the
## other more): what that does to each of his bodies is drawn on top of his clip, and the push on his
## hips is given back to his token, so where he is drawn is where the director has him. His bodies are
## then driven back to his clip. Away from everyone (beyond ON) his bones are animation only.
##
## Measured before 22 Dec 2026: the bodies themselves were drawn, and near another man with nobody
## touching him they lagged his clip by two pictures and could not turn a running leg as fast as it does
## (PULL): his hands were up to 57 cm and his feet 131 cm off it, and the lag of his limbs, read as a
## push, moved the men 3.8 m in 3.6 s. So what is drawn is his clip, plus only what a touch did.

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
## m, and rad: a man nobody touches any more is back on his clip once every body of his is this close.
const BACK := 0.005
const BACK_TURN := 0.03
## m a joint's place in the body above it may move (his spine bends, his shoulders lift) before its pin follows.
const PIN_SLIP := 0.001


## One body of a man: a PARTS row. Its own frame sits at its middle (its centre of mass, where the
## engine takes a body's speed), turned as its bone is. Places are in the world.
class Body:
	var node: RigidBody3D
	var rid: RID
	var bone := -1
	## Its middle in the bone's own frame, m.
	var mid := Vector3.ZERO
	## The body above it (its place in Man.bodies; -1 for the pelvis), the pin to it, and where that
	## pin sits in the upper body's frame.
	var up := -1
	var pin: PinJoint3D
	var seat := Vector3.INF
	## Where his clip had it in the picture before, where it has it in this one, and where it will have it
	## in the next at the speed it is going: his bodies are sent there, so a contact is worked out for
	## the picture it is drawn in.
	var was := Transform3D.IDENTITY
	var here := Transform3D.IDENTITY
	var want := Transform3D.IDENTITY
	## Where this tick takes it on its way there with nobody touching him, and the speed and turning
	## speed his clip has it at.
	var aim := Transform3D.IDENTITY
	var go := Vector3.ZERO
	var spin := Vector3.ZERO
	## What the contact has done to it: its middle moved, and its turn.
	var moved := Vector3.ZERO
	var turned := Quaternion.IDENTITY


## One man's bodies.
class Man:
	var i := -1
	var p := {}
	var bodies: Array[Body] = []
	var draw: Draw
	## His bodies are wanted (someone is near); they are in the engine (his clip's pose has been seen);
	## and a step has been taken since they were last read.
	var on := false
	var live := false
	var stepped := false
	## Someone's body has touched him and he is not yet back on his clip.
	var touched := false
	## The push given since the picture was last drawn, and the push drawn this frame (xz).
	var off := Vector2.ZERO
	var shoved := Vector2.ZERO
	## In a take that holds his place whatever his token does (_on_take): how much of the move of his
	## hips his token has been given (xz).
	var given := Vector2.ZERO


## Runs last on his skeleton each picture: reads where his clip (his look at the ball with it) has each
## body, and turns and moves the bones by what a touch did. Untouched, it changes nothing.
class Draw:
	extends SkeletonModifier3D
	var man: Man
	## His pose has been read since his bodies were switched on.
	var seen := false

	func _process_modification_with_delta(_delta: float) -> void:
		var skel := get_skeleton()
		var g := skel.global_transform
		var at: Array[Transform3D] = []
		for b in man.bodies:
			var w := g * skel.get_bone_global_pose(b.bone)
			var turn := w.basis.orthonormalized()
			b.here = Transform3D(turn, w.origin + turn * b.mid)
			if not seen:
				b.was = b.here
			# (Godot runs this twice a picture: b.was is the last picture's, kept by synced().)
			b.want = Transform3D(Basis(Oval3DBodies._turn(b.was.basis, turn)) * turn, b.here.origin * 2.0 - b.was.origin)
			at.append(w)
		seen = true
		if not man.touched:
			return
		var inv := g.affine_inverse()
		for k in range(at.size()):
			var b := man.bodies[k]
			var w := at[k]
			var from := b.turned * (b.here.origin - w.origin)
			skel.set_bone_global_pose(b.bone, inv * Transform3D(Basis(b.turned) * w.basis,
					b.here.origin + b.moved - from))


var oval: Oval3D
var director: MatchDirector
## Per man (the players, then the umpires): his Man, null until he is first near someone.
var _rig: Array = []
## Physics ticks since the picture was last drawn, and between the two pictures before it: his bodies
## take that many ticks from one picture's pose to the next (at 60 pictures a second, two).
var _ticks := 0
var _per := 1


func _init(p_oval: Oval3D, p_director: MatchDirector) -> void:
	oval = p_oval
	director = p_director


## The picture is being drawn from the tokens again (Oval3D.sync): the last tick's contact is read, so
## the pushes given are in the poses, and each man's is kept as this frame's shove (shoved).
func synced() -> void:
	if _ticks > 0:
		_per = _ticks
	_ticks = 0
	for m: Man in _rig:
		if m != null:
			_read(m)
			m.shoved = m.off
			m.off = Vector2.ZERO
			for b in m.bodies:
				b.was = b.here


## How far the bodies' contact moved man `i` (xz) since the frame before this one was drawn: a shove
## moves him but is not a step of his, so he never turns to face it (director 2026-12-05, "a shove
## moves him but never turns him").
func shoved(i: int) -> Vector2:
	if i >= _rig.size() or _rig[i] == null:
		return Vector2.ZERO
	return (_rig[i] as Man).shoved


## One physics tick: who is near whom, then what the last one did to every physical man (_read), and
## his bodies sent on along his clip (_send). The umpires are men too (director 2026-12-05: his
## invisible barrier "replaced by a real body, like the players have"): after the players in _rig,
## umpire k at players + k.
func tick(dt: float) -> void:
	if dt <= 0.0:
		return
	var n: int = mini(oval.players.size(), director.tokens.size())
	var men: Array = oval.players.slice(0, n) + oval.umpires
	while _rig.size() < men.size():
		_rig.append(null)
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
	var left := maxi(_per - _ticks, 1)
	_ticks += 1
	for i in range(men.size()):
		var m: Man = _rig[i]
		# A man just knocked clear is still on his way back to his clip.
		var on: bool = near.has(i) or (m != null and m.touched and hips[i] != Vector2.INF)
		if m == null:
			if not on:
				continue
			m = _build(men[i])
			m.i = i
			_rig[i] = m
		if on != m.on:
			_switch(m, on)
		if on and m.draw.seen:
			if m.live:
				_read(m)
			else:
				_start(m)
			_send(m, dt, left)


## His bodies: one RigidBody3D per PARTS row, pinned to the body above it, never touching his own
## other bodies, weighted from his kg. Out of play until they are switched on.
func _build(p: Dictionary) -> Man:
	var skel: Skeleton3D = p["skel"]
	var m := Man.new()
	m.p = p
	var home := Node3D.new()
	home.name = "Bodies"
	home.top_level = true
	skel.add_child(home)
	home.global_transform = Transform3D.IDENTITY
	var kg := float(p.get("kg", 0.0))
	if kg <= 0.0:
		kg = KG
	var skin := PhysicsMaterial.new()
	skin.friction = 0.6
	skin.bounce = 0.0
	var pose := _pose(skel)
	var of := {}
	for part in PARTS:
		var bone := skel.find_bone(str(part[0]))
		if bone < 0:
			continue
		var b := Body.new()
		b.bone = bone
		b.node = _solid(kg * float(part[3]), skin)
		b.rid = b.node.get_rid()
		var shape := _shape(b, part, skel, pose)
		b.node.add_child(shape)
		home.add_child(b.node)
		b.node.global_transform = skel.global_transform.orthonormalized() \
				* Transform3D((pose[bone] as Transform3D).basis.orthonormalized(), (pose[bone] as Transform3D) * b.mid)
		var over := skel.get_bone_parent(bone)
		while over >= 0 and not of.has(over):
			over = skel.get_bone_parent(over)
		b.up = int(of.get(over, -1))
		of[bone] = m.bodies.size()
		m.bodies.append(b)
	for b in m.bodies:
		for c in m.bodies:
			if b != c:
				b.node.add_collision_exception_with(c.node)
		if b.up >= 0:
			b.pin = PinJoint3D.new()
			home.add_child(b.pin)
			b.pin.global_position = b.node.global_transform * -b.mid
			b.pin.node_a = b.pin.get_path_to(m.bodies[b.up].node)
			b.pin.node_b = b.pin.get_path_to(b.node)
			PhysicsServer3D.pin_joint_set_local_b(b.pin.get_rid(), -b.mid)
	m.draw = Draw.new()
	m.draw.name = "BodiesDraw"
	m.draw.man = m
	m.draw.active = false
	skel.add_child(m.draw)
	return m


## A body of `kg`, out of play (_switch).
func _solid(kg: float, skin: PhysicsMaterial) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.mass = kg
	body.gravity_scale = 0.0
	body.can_sleep = false
	# A running leg goes further than its own width in a tick: it stops at what is in its way.
	body.continuous_cd = true
	body.physics_material_override = skin
	# No air drag: a body free of contact goes exactly where it is sent, so anything else in where it
	# ends up is the contact (_read).
	body.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	body.linear_damp = 0.0
	body.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	body.angular_damp = 0.0
	body.max_contacts_reported = 1
	body.freeze = true
	body.collision_layer = 0
	body.collision_mask = 0
	return body


## The shape of PARTS row `part` for body `b`, and the body's middle: midway along the bone, the
## shape's long axis (y) along it.
func _shape(b: Body, part: Array, skel: Skeleton3D, pose: Array) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var g: Transform3D = pose[b.bone]
	var from := g.origin
	var to: Vector3
	if str(part[1]) == "":
		from += (from - (pose[skel.find_bone("neck_01")] as Transform3D).origin).normalized() * HEAD_UP
		var ball := SphereShape3D.new()
		ball.radius = float(part[2])
		shape.shape = ball
		to = from
	else:
		to = (pose[skel.find_bone(str(part[1]))] as Transform3D).origin
		var cap := CapsuleShape3D.new()
		cap.radius = float(part[2])
		cap.height = from.distance_to(to) + 2.0 * float(part[2])
		shape.shape = cap
	b.mid = g.affine_inverse() * ((from + to) * 0.5)
	var along := g.basis.inverse() * (to - from)
	if along.length() > 0.001:
		var y := along.normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		shape.basis = Basis(x, y, x.cross(y)).orthonormalized()
	return shape


## His pose from the animation: every bone's transform in his skeleton's frame.
func _pose(skel: Skeleton3D) -> Array:
	var out := []
	out.resize(skel.get_bone_count())
	for b in range(skel.get_bone_count()):
		var par := skel.get_bone_parent(b)
		var local := skel.get_bone_pose(b)
		out[b] = (out[par] as Transform3D) * local if par >= 0 else local
	return out


## Someone is near him, or nobody is any more. Switched on, his bodies wait for the next picture's
## pose (_start).
func _switch(m: Man, on: bool) -> void:
	m.on = on
	m.live = false
	m.stepped = false
	m.touched = false
	m.given = Vector2.ZERO
	m.draw.seen = false
	m.draw.active = on
	if not on:
		for b in m.bodies:
			b.node.freeze = true
			b.node.collision_layer = 0
			b.node.collision_mask = 0


## His bodies into the engine, each where his clip has it.
func _start(m: Man) -> void:
	m.live = true
	for b in m.bodies:
		b.node.freeze = false
		b.node.collision_layer = 1
		b.node.collision_mask = 1
	_place(m)


## His bodies put where his clip has them, still: as they start, or when the play sets him down
## somewhere else.
func _place(m: Man) -> void:
	m.touched = false
	m.given = Vector2.ZERO
	for b in m.bodies:
		b.want = b.here
		b.aim = b.here
		b.go = Vector3.ZERO
		b.spin = Vector3.ZERO
		b.moved = Vector3.ZERO
		b.turned = Quaternion.IDENTITY


## What the last tick did to him. Nobody's body on his, and none since he was last on his clip: nothing.
## Otherwise each body's move and turn away from where it would be untouched (Body.aim) is the contact,
## and what it did to his hips moves him (_push).
func _read(m: Man) -> void:
	if not m.stepped:
		return
	m.stepped = false
	var hit := false
	for b in m.bodies:
		if PhysicsServer3D.body_get_direct_state(b.rid).get_contact_count() > 0:
			hit = true
			break
	if not hit and not m.touched:
		return
	m.touched = true
	for b in m.bodies:
		var now: Transform3D = PhysicsServer3D.body_get_state(b.rid, PhysicsServer3D.BODY_STATE_TRANSFORM)
		b.moved = now.origin - b.aim.origin
		b.turned = _turn(b.aim.basis, now.basis)
	_push(m)
	if hit:
		return
	for b in m.bodies:
		if b.moved.length() > BACK or b.turned.get_angle() > BACK_TURN:
			return
	# Back on his clip.
	m.touched = false
	_give(m, -m.given)
	m.given = Vector2.ZERO


## The contact's push on his hips moves his token (an umpire has none: it moves him where he stands,
## and Oval3D._move_umpires walks him on from there): he is where the bodies put him, and the director
## carries on from there. His whole clip moves with it. In a take that holds his place, his clip cannot
## move: his hips stay moved off it until it ends, and his token goes and comes with them.
func _push(m: Man) -> void:
	var by := Vector2(m.bodies[0].moved.x, m.bodies[0].moved.z)
	if _on_take(m):
		_give(m, by - m.given)
		m.given = by
		return
	if m.given != Vector2.ZERO:
		# The take is over: he stands where his hips were put.
		if m.i < oval.players.size():
			oval.anim.put(m.i, m.given)
		_shift(m, m.given)
		by -= m.given
		m.given = Vector2.ZERO
	if by.length() > 0.0005:
		_give(m, by)
		_shift(m, by)


## True while something other than his token (an umpire: his own walk) says where he is drawn.
func _on_take(m: Man) -> bool:
	if m.i >= oval.players.size():
		return m.p.has("routine") or m.p.has("clip") or m.p.has("out")
	return oval.anim.on_take(m.i) or (oval.injury != null and oval.injury.owns(m.i))


## Moves his token (an umpire: himself) by `by`, m on the ground.
func _give(m: Man, by: Vector2) -> void:
	if by == Vector2.ZERO:
		return
	if m.i < oval.players.size():
		var t: Dictionary = director.tokens[m.i]
		t["pos"] = (t["pos"] as Vector2) + by
	elif not _on_take(m):
		(m.p["node"] as Node3D).position += Vector3(by.x, 0.0, by.y)


## His clip moves by `by` with him: until the picture is next drawn, the pose his bodies follow is
## still where it was, so it is carried on it, and no tick gives the same push twice.
func _shift(m: Man, by: Vector2) -> void:
	var to := Vector3(by.x, 0.0, by.y)
	m.off += by
	for b in m.bodies:
		b.here.origin += to
		b.want.origin += to
		b.aim.origin += to
		b.moved -= to


## His bodies sent on for one tick, `left` ticks from where his clip will have them. Untouched, each
## rides on his clip: put where the last tick should have left it, at the speed that takes it on along
## his clip. Touched, each is driven on from where it is, as hard as PULL and TWIST let it, or as his
## clip itself is moving it where that is harder (a running leg); what the engine does with that (a man
## in the way) is the contact.
func _send(m: Man, dt: float, left: int) -> void:
	var step := m.bodies[0].want.origin - m.bodies[0].aim.origin
	if step.length() > 2.0 * Oval3DAnim.JUMP * dt * float(left):
		_place(m)
	var ps := PhysicsServer3D
	for b in m.bodies:
		var go := (b.want.origin - b.aim.origin) / (dt * float(left))
		var spin := _spin(b.aim.basis, b.want.basis) / (dt * float(left))
		var to_go := go
		var to_spin := spin
		if m.touched:
			var is_go: Vector3 = ps.body_get_state(b.rid, ps.BODY_STATE_LINEAR_VELOCITY)
			var is_spin: Vector3 = ps.body_get_state(b.rid, ps.BODY_STATE_ANGULAR_VELOCITY)
			to_go = is_go + (go - _back(b.moved, PULL, dt) - is_go).limit_length(
					maxf(PULL * dt, (go - b.go).length()))
			to_spin = is_spin + (spin - _back(b.turned.get_axis() * b.turned.get_angle(), TWIST, dt) - is_spin) \
					.limit_length(maxf(TWIST * dt, (spin - b.spin).length()))
		else:
			ps.body_set_state(b.rid, ps.BODY_STATE_TRANSFORM, b.aim)
		ps.body_set_state(b.rid, ps.BODY_STATE_LINEAR_VELOCITY, to_go)
		ps.body_set_state(b.rid, ps.BODY_STATE_ANGULAR_VELOCITY, to_spin)
		b.go = go
		b.spin = spin
		b.aim = Transform3D(_by(spin * dt) * b.aim.basis, b.aim.origin + go * dt).orthonormalized()
		if b.pin != null:
			# His spine bends and his shoulders lift between two bodies: the pin sits where his clip has
			# the joint, or it would hold him off it.
			var seat := m.bodies[b.up].aim.affine_inverse() * (b.aim * -b.mid)
			if seat.distance_to(b.seat) > PIN_SLIP:
				b.seat = seat
				ps.pin_joint_set_local_a(b.pin.get_rid(), seat)
	m.stepped = true


## The speed a body `off` its clip (m, or rad) goes back to it at: there in one tick, or, further off,
## no faster than it can stop from in time (`pull`, its hardest change of speed), so it never swings
## past.
static func _back(off: Vector3, pull: float, dt: float) -> Vector3:
	return (off / dt).limit_length(sqrt(2.0 * pull * off.length()))


## The turn that takes `a` to `b`, the short way.
static func _turn(a: Basis, b: Basis) -> Quaternion:
	var q := (b.orthonormalized() * a.orthonormalized().inverse()).get_rotation_quaternion()
	return -q if q.w < 0.0 else q


## The same turn as an axis times its angle, rad.
static func _spin(a: Basis, b: Basis) -> Vector3:
	var q := _turn(a, b)
	var ang := q.get_angle()
	return q.get_axis() * ang if ang > 0.0001 else Vector3.ZERO


## The turn of `spin` (an axis times its angle, rad).
static func _by(spin: Vector3) -> Basis:
	var ang := spin.length()
	return Basis(spin / ang, ang) if ang > 0.0001 else Basis.IDENTITY
