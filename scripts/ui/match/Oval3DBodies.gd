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
##
## A limb that rests on the other man in a two-man clip may be left to the clip, by a row in the entry's "contacts":
##   {"who": "leaper", "parts": ["thigh_r", "calf_r", "foot_r"], "on": "under", "bones": ["spine_03", "upperarm_l", "lowerarm_l"],
##   "from_s": 0.55, "to_s": 1.85, "fix": "free"}
## who / on: the pair's two roles. parts: the limb of `who`. bones: the parts of `on` it rests on. Both are names in PARTS.
## Only for a limb whose skin is clear of the other man on the film. These bodies are blunter than he is: a shin swung over
## a man's shoulder was 9 cm inside the body of his chest with the skin only touching, and the contact threw the boot up to
## 58 cm off the film (23 Dec 2026). Never to hide a limb that goes through him: tests/run_body_contact_tests.gd measures the
## skin of every such row. From from_s to to_s each of those parts is let through each of those bones, and nothing else is:
## the rest of the two men, and any other man, stay solid to it. After to_s, or when the clip ends or is broken off, they are
## solid again together, once every one of the parts is clear of every one of the bones, so nothing jumps (_let_through).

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
## His arms and his trunk: while another man is on him they are solid to each other, or an arm caught between the
## two of them is squeezed through his own chest (22 Dec 2026: a forearm up to 15 cm into it). Only an arm and a part of
## his trunk that his clip has clear of each other at that moment: one his clip holds against him (a ball tucked to his
## ribs, an arm round himself) is left to it, or the engine would push it off his clip.
const ARMS := ["upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r"]
const TRUNK := ["pelvis", "spine_03", "head"]
## m, and ticks: with nobody on him any more his arms are let through again once all of him is this near his clip, or
## after this long (half a second), so that nothing of his own can hold him off it.
const NEARLY := 0.02
const HELD := 60
## Contacts the engine tells of per body: his own arms' among them, up to four for each body that touches it.
const CONTACTS := 16
## m a joint's place in the body above it may move (his spine bends, his shoulders lift) before its pin follows.
const PIN_SLIP := 0.001
## deg a touch may bend or twist a joint off where his clip has it, by the part below the joint. Pinned only, a crash
## folded a forearm the way no elbow goes, spun a calf 145 deg round on its thigh and a foot back on its shin (23 Dec
## 2026). Neck, hip and ankle: the least they turn either way in the AAOS normal ranges (45, 45, ankle 30 between them).
const BEND := {"head": 45.0, "upperarm": 25.0, "lowerarm": 25.0, "thigh": 45.0, "foot": 30.0}
## deg his knee bends at most, and it only bends: never past straight, to a side, or round (AAOS: 0 to 135).
const KNEE := 135.0
## rad his clip may turn a joint before what holds it is set on it again (_hold_joints): each time costs, and the engine
## forgets how hard the joint was being held.
const JOINT_SLIP := 0.05
## s his hand takes on to the ball and off it while someone touches him (a handball's fist, the hand that leaves a kick).
const GRASP := 0.2
## Times the ball in a touched man's hands is put clear of his own trunk and back in his arms' reach, at the most.
const ROUNDS := 16
## Times they are then shifted for an arm that no turn of its elbow keeps out of it, at the most: the best of them is drawn.
const SHIFTS := 5
## Times as hard to turn, any way, as a loose rod of its weight and length: a man's muscles hold a part on its joint.
## Loose, a forearm or a boot turned up to 45 deg off his clip in a single picture as something touched it, and a tackler's
## face went to the sky and back (23 Dec 2026). His hips and chest less than his limbs: as hard, and never spun, a man who
## ran into another at 12 m/s was thrown 3 m off his line. His thighs and shins as loose as they were: a knee has to
## give. What he weighs, and so how he is pushed, is unchanged.
const FIRM := {"head": 10.0, "upperarm": 10.0, "lowerarm": 10.0, "foot": 10.0, "pelvis": 3.0, "spine_03": 3.0}
## The parts whose spin about their own length is always his clip's. A touch on a round part cannot say how it should be
## spun; it changes where the part is and where it points (23 Dec 2026: a tackler's forearm was spun 105 deg round while its
## ends had moved 7 cm). Not his trunk or his thighs: his hips and shoulders do come round, and a shin knocked sideways goes
## there by his hip rolling.
const OWN_SPIN := ["head", "upperarm", "lowerarm", "foot"]
## kg m2: so hard to spin that nothing does.
const NO_SPIN := 100.0


## One body of a man: a PARTS row. Its own frame sits at its middle (its centre of mass, where the
## engine takes a body's speed), turned as its bone is. Places are in the world.
class Body:
	var node: RigidBody3D
	var rid: RID
	## It is one of his arms; it is above his hips (his chest, his head, his arms).
	var arm := false
	var above := false
	## What was on it in the last tick, another man or his own trunk: [the place in its own frame, the way out, the part of
	## his own trunk (null: another man), the place in that part's frame].
	var faces: Array = []
	## Its joint to the body above it, that lets a touch bend it only so far (_hold_joints): how far any way (BEND, rad;
	## 0: as far as it likes), or, a calf's, the knee's own axis in its frame; where the joint sits in its own frame, and
	## where it was last set in the frame of the body above, with a knee's least and most bend then (rad).
	var most := 0.0
	var knee := Vector3.ZERO
	var joint := RID()
	var hinge := Transform3D.IDENTITY
	var held := Transform3D.IDENTITY
	var least := 0.0
	var full := 0.0
	## A left forearm's joint to the right one while both hands are on the ball (_clasp), and the right one's place from it.
	var clasp := RID()
	var clasped := Transform3D.IDENTITY
	var bone := -1
	## The bone its shape ends at where his back bends in between (his hips' body, at his chest), or -1: it is laid along the
	## line to that bone in every picture (Draw).
	var tip := -1
	## Its middle in the bone's own frame (laid along that line, where there is a tip), m.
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
	## Its bone's place in the world as Draw last read it, and its pose as Draw last set it.
	var at := Transform3D.IDENTITY
	var put := Transform3D.IDENTITY
	## Its shape in its own frame: from its middle to either end of its middle line (zero for the head), and its radius, m.
	var half := Vector3.ZERO
	var thick := 0.0
	## Its own length (his head's: up from his neck) in its own frame, where only his clip spins it about that (OWN_SPIN).
	var long := Vector3.ZERO
	## What the contact has done to it: its middle moved, and its turn.
	var moved := Vector3.ZERO
	var turned := Quaternion.IDENTITY
	## Where it is drawn, but for what keeps it out of what is on it (Draw).
	var drawn := Transform3D.IDENTITY


## What one man's bodies hang from. It lets his joints go as it is freed, before the bodies they hold: left to this record of
## them, which can outlive the physics engine, the game crashed as it closed (23 Dec 2026).
class Home:
	extends Node3D
	var bodies: Array[Body] = []

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			for b in bodies:
				if b.joint.is_valid():
					PhysicsServer3D.free_rid(b.joint)
					b.joint = RID()
				if b.clasp.is_valid():
					PhysicsServer3D.free_rid(b.clasp)
					b.clasp = RID()


## A "free" row being kept to (_let_through): the two men, and [body of the one, body of the other] for each part and bone in it.
class Through:
	var men: Array[Man] = []
	var pairs: Array = []


## One of a man's arms and a part of his trunk (ARMS, TRUNK), and whether they are solid to each other now.
class Fold:
	var arm: Body
	var trunk: Body
	var solid := false
	## m between the two where his clip has them in this picture (_apart).
	var gap := 0.0


## A hand that may have the ball: its arm's two bodies, its bone, the pose Draw last gave it, and where the ball sits in it.
class Hand:
	var upper: Body
	var lower: Body
	var bone := -1
	var put := Transform3D.IDENTITY
	var seat := Vector3.ZERO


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
	## His arms against his trunk, whether any of them are solid to each other now (_hold_arms), and the ticks since
	## someone's body was on his.
	var folds: Array[Fold] = []
	var solid := false
	var clear := 0
	## Worked out once for the picture, and kept until something of his changes: Fold.gap, and what Draw made of him (it runs
	## twice a picture).
	var gapped := false
	var made := false
	## His own bodies by their place in the engine, to tell them from another man's.
	var own := {}
	## His hands, left and right; how much each is to be on the ball, and is (0 to 1): a touch moves the two of them and the
	## ball as one (holds). The ball while it is his (null: it is not), where his clip has it, the place in the world his
	## hands hold it at, and how much of its way there it has come.
	var hands: Array[Hand] = []
	var want := Vector2.ZERO
	var grip := Vector2.ZERO
	var ball: Node3D
	var lies := Transform3D.IDENTITY
	var held := Vector3.ZERO
	var share := 0.0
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
		var made := man.made
		for b in man.bodies:
			var w := g * skel.get_bone_global_pose(b.bone)
			if man.made and w == b.at:
				continue
			made = false
			b.at = w
			var turn := w.basis.orthonormalized()
			if b.tip >= 0:
				var line := (g * skel.get_bone_global_pose(b.tip)).origin - w.origin
				turn = Basis(Quaternion((turn * b.mid).normalized(), line.normalized())) * turn
			b.here = Transform3D(turn, w.origin + turn * b.mid)
			if not seen:
				b.was = b.here
			# (Godot runs this twice a picture: b.was is the last picture's, kept by synced().)
			b.want = Transform3D(Basis(Oval3DBodies._turn(b.was.basis, turn)) * turn, b.here.origin * 2.0 - b.was.origin)
		seen = true
		if not made:
			man.gapped = false
		man.made = true
		if not man.touched:
			return
		var holds := man.grip != Vector2.ZERO
		if made:
			for b in man.bodies:
				skel.set_bone_pose(b.bone, b.put)
			if holds:
				for h in man.hands:
					skel.set_bone_pose(h.bone, h.put)
			return
		var palms: Array[Transform3D] = []
		if holds:
			for h in man.hands:
				palms.append(g * skel.get_bone_global_pose(h.bone))
		# Each bone is set by its own turn and place on the bone above it, which rides on the body above: set by its place on
		# the whole man, each has the engine work every bone below it out again.
		var rides: Array[Transform3D] = []
		var outs := PackedVector3Array()
		for b in man.bodies:
			var w := b.at
			b.drawn = Oval3DBodies._leg(b, man.bodies[b.up]) if b.up >= 0 and not b.above \
					else Transform3D(Basis(b.turned) * b.here.basis, b.here.origin + b.moved)
			# Where his clip did not go as it was going, what was on him is not where it was worked out: he is drawn no
			# further into it than the engine left him. His head and his arms go with his chest, and it with his hips.
			var out := outs[b.up] if b.above else Vector3.ZERO
			for f in b.faces:
				var its := Vector3.ZERO if f[2] == null else Oval3DBodies._jump(f[2], f[3])
				var jump: float = (Oval3DBodies._jump(b, f[0]) + out - its).dot(f[1])
				if jump < 0.0:
					out -= (f[1] as Vector3) * jump
			outs.append(out)
			var to := b.drawn * (b.here.affine_inverse() * w)
			to.origin += out
			var above := w * skel.get_bone_pose(b.bone).affine_inverse()
			if b.up >= 0:
				above = rides[b.up] * above
			rides.append(to * w.affine_inverse())
			b.put = above.affine_inverse() * to
			skel.set_bone_pose(b.bone, b.put)
		if holds:
			Oval3DBodies._on_the_ball(man, skel, palms, rides)


var oval: Oval3D
var director: MatchDirector
## Per man (the players, then the umpires): his Man, null until he is first near someone.
var _rig: Array = []
## Physics ticks since the picture was last drawn, and between the two pictures before it: his bodies
## take that many ticks from one picture's pose to the next (at 60 pictures a second, two).
var _ticks := 0
var _per := 1
## Where every man's hips are in this picture (xz, in the world), Vector2.INF for one who is not drawn, and who (his
## place in _rig) has another man near him.
var _hips: Array = []
var _near := {}
## The "free" rows being kept to: [the one, the other, the row] to its Through.
var _through := {}


func _init(p_oval: Oval3D, p_director: MatchDirector) -> void:
	oval = p_oval
	director = p_director


## Man `i` has the ball in this picture (-1: no man has it in his hands): how much each hand is on it (left, right), where
## his clip has it (`lies`) and has his hands hold it (`held`), in the world, and how much of its way into them it has come.
func holds(i: int, grip: Vector2, lies: Transform3D, held: Vector3, share: float, dt: float) -> void:
	for m: Man in _rig:
		if m == null:
			continue
		var his := m.i == i and grip != Vector2.ZERO
		m.want = grip if his else Vector2.ZERO
		m.ball = oval.ball if his else null
		m.lies = lies
		m.held = held
		m.share = share
		if m.on and m.touched:
			m.grip = m.grip.move_toward(m.want, dt / GRASP * sqrt(2.0))
		else:
			m.grip = m.want


## The picture is being drawn from the tokens again (Oval3D.sync): the last tick's contact is read, so
## the pushes given are in the poses, and each man's is kept as this frame's shove (shoved).
func synced() -> void:
	if _ticks > 0:
		_per = _ticks
	_ticks = 0
	for m: Man in _rig:
		if m != null:
			_read(m)
			m.made = false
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
	return _on_ground((_rig[i] as Man).shoved)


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
	# Read once a picture: between two pictures nobody's clip moves.
	if _ticks == 0 or _hips.size() != men.size():
		_hips = men.map(_hips_of)
		_near = _who_is_near(_hips)
	var hips := _hips
	var near := _near
	var players := {}
	for i in near:
		if int(i) < n:
			players[i] = true
	director.bodied = players
	var left := maxi(_per - _ticks, 1)
	var fresh := _ticks == 0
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
	if fresh:
		_let_through()


## The men with another within ON of them, by their hips.
static func _who_is_near(hips: Array) -> Dictionary:
	var near := {}
	for i in range(hips.size()):
		if hips[i] == Vector2.INF:
			continue
		for j in range(i + 1, hips.size()):
			if hips[j] != Vector2.INF and (hips[i] as Vector2).distance_to(hips[j]) < ON:
				near[i] = true
				near[j] = true
	return near


## Where his clip has his hips (xz, in the world). Not where he stands: a clip that runs on (a handball on the run, a
## tackle) takes his hips up to 2 m from the spot it began at, and his bodies were off while a man was beside him.
func _hips_of(p: Dictionary) -> Vector2:
	if not (p["node"] as Node3D).visible:
		return Vector2.INF
	var skel: Skeleton3D = p["skel"]
	var at := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(str(PARTS[0][0]))).origin
	return Vector2(at.x, at.z)


## His bodies: one RigidBody3D per PARTS row, pinned to the body above it, never touching his own
## other bodies, weighted from his kg. Out of play until they are switched on.
func _build(p: Dictionary) -> Man:
	var skel: Skeleton3D = p["skel"]
	var m := Man.new()
	m.p = p
	var home := Home.new()
	home.name = "Bodies"
	home.top_level = true
	home.bodies = m.bodies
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
	var trunk: Array[Body] = []
	for part in PARTS:
		var bone := skel.find_bone(str(part[0]))
		if bone < 0:
			continue
		var b := Body.new()
		b.bone = bone
		b.node = _solid(kg * float(part[3]), skin)
		b.rid = b.node.get_rid()
		m.own[b.rid] = b
		var shape := _shape(b, part, skel)
		var tip := skel.find_bone(str(part[1])) if str(part[1]) != "" else -1
		if tip >= 0 and skel.get_bone_parent(tip) != bone:
			b.tip = tip
		b.node.add_child(shape)
		home.add_child(b.node)
		b.node.global_transform = skel.global_transform.orthonormalized() \
				* Transform3D((pose[bone] as Transform3D).basis.orthonormalized(), (pose[bone] as Transform3D) * b.mid)
		var over := skel.get_bone_parent(bone)
		while over >= 0 and not of.has(over):
			over = skel.get_bone_parent(over)
		b.up = int(of.get(over, -1))
		b.above = part[0] == "spine_03" or part[0] == "head" or ARMS.has(part[0])
		var name := str(part[0]).trim_suffix("_l").trim_suffix("_r")
		b.most = deg_to_rad(float(BEND.get(name, 0.0)))
		if name == "calf":
			b.knee = _knee(skel, str(part[0]).right(2))
		var along := (b.half if b.half != Vector3.ZERO else b.mid).normalized()
		if OWN_SPIN.has(name):
			b.long = along
		if FIRM.has(name):
			b.node.inertia = _firm(b, float(FIRM[name]), along)
		if b.most > 0.0 or name == "calf":
			var out := b.knee
			if out == Vector3.ZERO:
				out = along.cross(Vector3.FORWARD if absf(along.z) < 0.9 else Vector3.RIGHT).normalized()
			b.hinge = Transform3D(Basis(along, out.cross(along), out), -b.mid)
		of[bone] = m.bodies.size()
		m.bodies.append(b)
		if TRUNK.has(part[0]):
			trunk.append(b)
		elif ARMS.has(part[0]):
			b.arm = true
			for t: Body in trunk:
				var f := Fold.new()
				f.arm = b
				f.trunk = t
				m.folds.append(f)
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
	for side: String in ["_l", "_r"]:
		var h := Hand.new()
		h.bone = skel.find_bone("hand" + side)
		for b in m.bodies:
			if b.bone == skel.find_bone("upperarm" + side):
				h.upper = b
			elif b.bone == skel.find_bone("lowerarm" + side):
				h.lower = b
		m.hands.append(h)
	m.draw = Draw.new()
	m.draw.name = "BodiesDraw"
	m.draw.man = m
	m.draw.active = false
	skel.add_child(m.draw)
	return m


## How hard a body is to turn about each of its own lines (kg m2, zero: as the engine has it from its shape): `times` a rod of
## its weight and length (FIRM), and about its own length not at all where only his clip spins it (OWN_SPIN).
static func _firm(b: Body, times: float, along: Vector3) -> Vector3:
	var out := Vector3.ONE * times * b.node.mass * pow(2.0 * (b.half.length() + b.thick), 2.0) / 12.0
	if b.long != Vector3.ZERO:
		out[along.abs().max_axis_index()] = NO_SPIN
	return out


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
	body.max_contacts_reported = CONTACTS
	body.freeze = true
	body.collision_layer = 0
	body.collision_mask = 0
	return body


## The shape of PARTS row `part` for body `b`, and the body's middle: midway along the bone, the
## shape's long axis (y) along it. From how he is made (his skeleton at rest, at his own size: Oval3DBuild), never from
## what he is doing as somebody first comes near him: made while he lay curled up, his hips' body missed his chest by up
## to 13 cm for the rest of the match, and the next touch drew him up to 21 cm off his clip (23 Dec 2026). His back bends
## with what he does, so that body is his own size and is laid from his hips to his chest in each picture (Body.tip).
func _shape(b: Body, part: Array, skel: Skeleton3D) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var g := skel.get_bone_global_rest(b.bone)
	var from := g.origin
	var to: Vector3
	if str(part[1]) == "":
		from += (from - skel.get_bone_global_rest(skel.find_bone("neck_01")).origin).normalized() * HEAD_UP
		var ball := SphereShape3D.new()
		ball.radius = float(part[2])
		shape.shape = ball
		to = from
	else:
		to = skel.get_bone_global_rest(skel.find_bone(str(part[1]))).origin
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
		b.half = y * from.distance_to(to) * 0.5
	b.thick = float(part[2])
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
	m.made = false
	m.given = Vector2.ZERO
	_hold_arms(m, false)
	m.draw.seen = false
	m.draw.active = on
	if not on:
		m.want = Vector2.ZERO
		_clasp(m)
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
	m.made = false
	_hold_arms(m, false)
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
		if _met(m, b):
			hit = true
	if not hit and not m.touched:
		return
	m.touched = true
	m.made = false
	m.clear = 0 if hit else m.clear + 1
	for b in m.bodies:
		var now: Transform3D = PhysicsServer3D.body_get_state(b.rid, PhysicsServer3D.BODY_STATE_TRANSFORM)
		b.moved = now.origin - b.aim.origin
		if b.long == Vector3.ZERO:
			b.turned = _turn(b.aim.basis, now.basis)
			continue
		b.turned = Quaternion(b.aim.basis * b.long, now.basis * b.long)
		now.basis = Basis(b.turned) * b.aim.basis
		PhysicsServer3D.body_set_state(b.rid, PhysicsServer3D.BODY_STATE_TRANSFORM, now)
	_push(m)
	if hit:
		_hold_arms(m, true)
		return
	var off := 0.0
	var turn := 0.0
	for b in m.bodies:
		off = maxf(off, b.moved.length())
		turn = maxf(turn, b.turned.get_angle())
	if off < NEARLY:
		m.clear = HELD
	_hold_arms(m, m.clear < HELD)
	if off > BACK or turn > BACK_TURN:
		return
	# Back on his clip.
	m.touched = false
	_give(m, -m.given)
	m.given = Vector2.ZERO


## His joints bend no further than BEND from where his clip has them now, whichever way, and his knees as knees do. Held
## before anyone touches him: left until he had been, the hit itself spun a shin past a quarter turn round on its thigh,
## and it was then held there (23 Dec 2026).
func _hold_joints(m: Man) -> void:
	var ps := PhysicsServer3D
	for b in m.bodies:
		if b.most == 0.0 and b.knee == Vector3.ZERO:
			continue
		var over := m.bodies[b.up]
		var at := over.aim.affine_inverse() * (b.aim * b.hinge)
		var least := 0.0
		var full := 0.0
		if b.knee != Vector3.ZERO:
			# A knee's joint is set as his leg is straight, and counts from there, the way the knee bends.
			var bent := _bend(over.aim.basis.inverse() * b.aim.basis, b, over)
			at.basis = at.basis * Basis(Vector3.BACK, bent)
			least = minf(bent, 0.0)
			full = maxf(bent, deg_to_rad(KNEE))
		if b.joint.is_valid() and at.origin.distance_to(b.held.origin) < PIN_SLIP \
				and _turn(b.held.basis, at.basis).get_angle() < JOINT_SLIP \
				and absf(least - b.least) < JOINT_SLIP and absf(full - b.full) < JOINT_SLIP:
			continue
		if not b.joint.is_valid():
			b.joint = ps.joint_create()
		b.held = at
		b.least = least
		b.full = full
		if b.knee != Vector3.ZERO:
			ps.joint_make_hinge(b.joint, over.rid, at, b.rid, b.hinge)
			ps.hinge_joint_set_param(b.joint, ps.HINGE_JOINT_LIMIT_LOWER, least)
			ps.hinge_joint_set_param(b.joint, ps.HINGE_JOINT_LIMIT_UPPER, full)
			ps.hinge_joint_set_flag(b.joint, ps.HINGE_JOINT_FLAG_USE_LIMIT, true)
		else:
			ps.joint_make_cone_twist(b.joint, over.rid, at, b.rid, b.hinge)
			ps.cone_twist_joint_set_param(b.joint, ps.CONE_TWIST_JOINT_SWING_SPAN, b.most)
			ps.cone_twist_joint_set_param(b.joint, ps.CONE_TWIST_JOINT_TWIST_SPAN, b.most)


## Both his hands on the ball, his forearms are held to each other as his clip has them, so what pushes one hand takes the
## ball and the other with it. Let go as either hand leaves it.
func _clasp(m: Man) -> void:
	var ps := PhysicsServer3D
	var l := m.hands[0].lower
	var r := m.hands[1].lower
	if m.want.x < 1.0 or m.want.y < 1.0:
		if l.clasp.is_valid():
			ps.free_rid(l.clasp)
			l.clasp = RID()
		return
	var by := l.aim.affine_inverse() * r.aim
	if l.clasp.is_valid() and by.origin.distance_to(l.clasped.origin) < PIN_SLIP \
			and _turn(l.clasped.basis, by.basis).get_angle() < JOINT_SLIP:
		return
	if not l.clasp.is_valid():
		l.clasp = ps.joint_create()
	l.clasped = by
	var at := Transform3D(Basis.IDENTITY, l.here.affine_inverse() * m.held)
	ps.joint_make_generic_6dof(l.clasp, l.rid, at, r.rid, by.affine_inverse() * at)
	# (Made on the server, it holds nothing until each way is told to: its limits start at nought, and off.)
	for axis: Vector3.Axis in [Vector3.AXIS_X, Vector3.AXIS_Y, Vector3.AXIS_Z]:
		ps.generic_6dof_joint_set_flag(l.clasp, axis, ps.G6DOF_JOINT_FLAG_ENABLE_LINEAR_LIMIT, true)
		ps.generic_6dof_joint_set_flag(l.clasp, axis, ps.G6DOF_JOINT_FLAG_ENABLE_ANGULAR_LIMIT, true)


## A touched man with the ball in his hands: the ball and both hands (`palms`: where his clip has them) are drawn moved as
## one, by what the touch did to his forearms (`rides`: how each of his bodies is drawn moved), each hand by as much as it
## is on the ball, and his elbows bend to it.
static func _on_the_ball(man: Man, skel: Skeleton3D, palms: Array[Transform3D], rides: Array[Transform3D]) -> void:
	var held := man.held
	if man.ball != null:
		for k in range(2):
			man.hands[k].seat = palms[k].affine_inverse() * held
	else:
		held = (palms[0] * man.hands[0].seat + palms[1] * man.hands[1].seat) * 0.5
	var l := rides[man.bodies.find(man.hands[0].lower)]
	var r := rides[man.bodies.find(man.hands[1].lower)]
	var w := man.grip.y / (man.grip.x + man.grip.y)
	var turn := Basis(l.basis.get_rotation_quaternion().slerp(r.basis.get_rotation_quaternion(), w))
	var to := (l * held).lerp(r * held, w)
	var arms := []
	for k in range(2):
		var h := man.hands[k]
		var up := rides[man.bodies.find(h.upper)]
		var shoulder := up * h.upper.at.origin
		var elbow := h.lower.at.origin
		arms.append([shoulder, elbow, h.upper.at.origin.distance_to(elbow), elbow.distance_to(palms[k].origin)])
	# Neither the ball nor a wrist goes into his own trunk, or no further in than his clip has it; nor further than his arms
	# reach. What puts one right may put another wrong, so round it goes until nothing has to move.
	var trunk := []
	var clear := []
	for b in man.bodies:
		if b.arm or not (b.above or b.up < 0):
			continue
		# (His spine bends between his hips and his chest: the hips' end is where his chest is, not where it was when his
		# bodies were made.)
		var up: Body = null
		for c in man.bodies:
			if b.up < 0 and c.above and not c.arm and man.bodies[c.up] == b:
				up = c
		var clip := [b.here * -b.half, b.here * b.half]
		var ride := rides[man.bodies.find(b)]
		var now := [ride * clip[0], ride * clip[1]]
		if up != null:
			clip[1] = up.at.origin
			now[1] = rides[man.bodies.find(up)] * up.at.origin
		var gaps := []
		clear.append([now, held, minf(b.thick + Oval3D.BALL_R, _from_line(held, clip).length()), 1.0])
		for k in range(2):
			var h := man.hands[k]
			var elbow := h.lower.at.origin
			var wrist := palms[k].origin
			clear.append([now, wrist, minf(b.thick + h.lower.thick, _from_line(wrist, clip).length()), man.grip[k]])
			gaps.append([minf(b.thick + h.upper.thick, _between(h.upper.at.origin, elbow, clip)),
					minf(b.thick + h.lower.thick, _between(elbow, wrist, clip))])
		trunk.append([now, gaps])
	var elbows := []
	var goes := to
	var least := INF
	for go in range(SHIFTS):
		var bends := [Vector3.ZERO, Vector3.ZERO]
		for n in range(ROUNDS):
			var was := to
			for c: Array in clear:
				var way := _from_line(to + turn * ((c[1] as Vector3) - held), c[0])
				to += way.normalized() * maxf(float(c[2]) - way.length(), 0.0) * float(c[3])
			for k in range(2):
				var wrist := to + turn * (palms[k].origin - held)
				var off: Vector3 = wrist - (arms[k][0] as Vector3)
				to -= off.normalized() * maxf(off.length() - (arms[k][2] + arms[k][3]) * 0.999, 0.0) * man.grip[k]
			if to.distance_to(was) < 0.001:
				break
		# (An arm straight across his chest is clear of it by no turn of the elbow: hands and ball go out with it.)
		var out := Vector3.ZERO
		for k in range(2):
			if man.grip[k] <= 0.0:
				continue
			var h := man.hands[k]
			var shoulder: Vector3 = arms[k][0]
			var a: float = arms[k][2]
			var b: float = arms[k][3]
			var way := to + turn * (palms[k].origin - held) - shoulder
			var far := clampf(way.length(), absf(a - b) + 0.001, a + b)
			way = way.normalized()
			var bent := (l if k == 0 else r) * h.lower.at.origin - shoulder
			bent = (bent - way * bent.dot(way)).normalized()
			var on := (a * a - b * b + far * far) / (2.0 * far)
			bends[k] = _elbow(trunk, k, shoulder, shoulder + way * on, bent * sqrt(maxf(a * a - on * on, 0.0)), shoulder + way * far)
			var by := _way_out(trunk, k, shoulder, bends[k], shoulder + way * far) * man.grip[k]
			if by.length() > out.length():
				out = by
		if out.length() < least:
			least = out.length()
			goes = to
			elbows = bends
		if least < BACK:
			break
		to += out
	to = goes
	for k in range(2):
		if man.grip[k] <= 0.0:
			continue
		var h := man.hands[k]
		var up := rides[man.bodies.find(h.upper)]
		var low := l if k == 0 else r
		var shoulder: Vector3 = arms[k][0]
		var wrist := to + turn * (palms[k].origin - held)
		var elbow: Vector3 = elbows[k]
		var upper := up * h.upper.at
		var lower := low * h.lower.at
		var hand := low * palms[k]
		var above := upper * h.upper.put.affine_inverse()
		var upper_to := _swung(upper, h.upper.at.affine_inverse() * h.lower.at.origin, shoulder, elbow)
		var lower_to := _swung(lower, h.lower.at.affine_inverse() * palms[k].origin, elbow, wrist)
		var hand_to := Transform3D(turn * palms[k].basis, wrist)
		upper = upper.interpolate_with(upper_to, man.grip[k])
		lower = lower.interpolate_with(lower_to, man.grip[k])
		hand = hand.interpolate_with(hand_to, man.grip[k])
		h.upper.put = above.affine_inverse() * upper
		h.lower.put = upper.affine_inverse() * lower
		h.put = lower.affine_inverse() * hand
		skel.set_bone_pose(h.upper.bone, h.upper.put)
		skel.set_bone_pose(h.lower.bone, h.lower.put)
	for h in man.hands:
		if man.grip[man.hands.find(h)] <= 0.0:
			h.put = skel.get_bone_pose(h.bone)
		skel.set_bone_pose(h.bone, h.put)
	if man.ball != null:
		# (Into moved hands it goes as they close on it.)
		var share := man.share * maxf(man.grip.x, man.grip.y)
		var part := Basis(Quaternion.IDENTITY.slerp(turn.get_rotation_quaternion(), share))
		man.ball.global_transform = Transform3D(part * man.lies.basis, man.lies.origin + (to - held) * share)


## Where the elbow of arm `k` goes with its shoulder and wrist where they are: `mid` + `out`, or as little further round the
## line between the two as keeps the arm out of his own trunk (`trunk`: per part of it
## its drawn ends, and how near each arm may come to it above and below the elbow).
static func _elbow(trunk: Array, k: int, shoulder: Vector3, mid: Vector3, out: Vector3, wrist: Vector3) -> Vector3:
	var least := _sunk(trunk, k, shoulder, mid + out, wrist)
	if least < BACK or shoulder.distance_to(wrist) < 0.01:
		return mid + out
	var way := (wrist - shoulder).normalized()
	var best := 0.0
	for n in range(1, 10):
		for side: float in [1.0, -1.0]:
			var turn := side * deg_to_rad(10.0 * n)
			var sunk := _sunk(trunk, k, shoulder, mid + out.rotated(way, turn), wrist)
			if sunk < least - 0.001:
				least = sunk
				best = turn
		if least < BACK:
			break
	# (Between that step and the one before it, just where it comes clear.)
	if least < BACK:
		var near := best - signf(best) * deg_to_rad(10.0)
		for n in range(4):
			var half := (near + best) * 0.5
			if _sunk(trunk, k, shoulder, mid + out.rotated(way, half), wrist) < BACK:
				best = half
			else:
				near = half
	return mid + out.rotated(way, best)


## m arm `k`, drawn from `shoulder` by `elbow` to `wrist`, is into his own trunk, further than his clip has it.
static func _sunk(trunk: Array, k: int, shoulder: Vector3, elbow: Vector3, wrist: Vector3) -> float:
	var worst := 0.0
	for part: Array in trunk:
		var near: Array = part[1][k]
		worst = maxf(worst, maxf(float(near[0]) - _between(shoulder, elbow, part[0]), float(near[1]) - _between(elbow, wrist, part[0])))
	return worst


## How far the wrist of arm `k` has to go, and which way, for the arm to come out of his own trunk where it is in the
## deepest: the nearer his shoulder that is, the further the wrist goes for it.
static func _way_out(trunk: Array, k: int, shoulder: Vector3, elbow: Vector3, wrist: Vector3) -> Vector3:
	var worst := 0.0
	var out := Vector3.ZERO
	for part: Array in trunk:
		for n in range(2):
			var p := Geometry3D.get_closest_points_between_segments(shoulder if n == 0 else elbow, elbow if n == 0 else wrist, part[0][0], part[0][1])
			var sunk: float = float(part[1][k][n]) - p[0].distance_to(p[1])
			if sunk > worst:
				worst = sunk
				var far := shoulder.distance_to(wrist)
				out = (p[0] - p[1]).normalized() * sunk * far / maxf(p[0].distance_to(shoulder), far * 0.33)
	return out


## m between the lines from `a` to `b` and between the two `ends`.
static func _between(a: Vector3, b: Vector3, ends: Array) -> float:
	var p := Geometry3D.get_closest_points_between_segments(a, b, ends[0], ends[1])
	return p[0].distance_to(p[1])


## From the nearest point of the line between the two `ends` to `at`.
static func _from_line(at: Vector3, ends: Array) -> Vector3:
	return at - Geometry3D.get_closest_point_to_segment(at, ends[0], ends[1])


## Bone `b` moved to start at `from` and turned, the short way, so that `end` (in its own frame) lies toward `to`.
static func _swung(b: Transform3D, end: Vector3, from: Vector3, to: Vector3) -> Transform3D:
	var now := (b.basis * end).normalized()
	return Transform3D(Basis(Quaternion(now, (to - from).normalized())) * b.basis, from)


## The axis of his knee on `side` ("_l", "_r") in his calf's own frame: across his shin and the way his toes point as he
## stands. Turned the engine's way about it, the shin goes back.
static func _knee(skel: Skeleton3D, side: String) -> Vector3:
	var at := func(bone: String) -> Transform3D: return skel.get_bone_global_rest(skel.find_bone(bone + side))
	var calf: Transform3D = at.call("calf")
	var foot: Transform3D = at.call("foot")
	var ball: Transform3D = at.call("ball")
	var axis := (foot.origin - calf.origin).cross(ball.origin - foot.origin)
	var own := calf.basis.orthonormalized().inverse() * axis
	var along := (calf.basis.orthonormalized().inverse() * (foot.origin - calf.origin)).normalized()
	return (own - along * own.dot(along)).normalized()


## What was on body `b` of his in the last tick (Body.faces); true if another man's body was.
func _met(m: Man, b: Body) -> bool:
	var state := PhysicsServer3D.body_get_direct_state(b.rid)
	var n := state.get_contact_count()
	b.faces.clear()
	if n == 0:
		return false
	var other := false
	var inv := state.transform.affine_inverse()
	for k in range(n):
		var by := state.get_contact_collider(k)
		var at := state.get_contact_local_position(k)
		var trunk: Body = m.own.get(by)
		if trunk == null:
			other = true
			b.faces.append([inv * at, state.get_contact_local_normal(k), null, Vector3.ZERO])
		elif b.arm:
			var on: Transform3D = PhysicsServer3D.body_get_state(by, PhysicsServer3D.BODY_STATE_TRANSFORM)
			b.faces.append([inv * at, state.get_contact_local_normal(k), trunk, on.affine_inverse() * at])
	return other


## His arms and his trunk solid to each other, wherever his clip has the two apart (`on`), or let through each other.
func _hold_arms(m: Man, on: bool) -> void:
	if not on and not m.solid:
		return
	m.solid = false
	if on and not m.gapped:
		m.gapped = true
		for f in m.folds:
			f.gap = _apart(f.arm, f.trunk)
	for f in m.folds:
		var solid := on and (f.gap > 0.0 or _knocked(f.arm, f.trunk) > NEARLY - f.gap)
		m.solid = m.solid or solid
		if solid == f.solid:
			continue
		f.solid = solid
		if solid:
			f.arm.node.remove_collision_exception_with(f.trunk.node)
			f.trunk.node.remove_collision_exception_with(f.arm.node)
		else:
			f.arm.node.add_collision_exception_with(f.trunk.node)
			f.trunk.node.add_collision_exception_with(f.arm.node)


## Once a picture: the pairs of bodies a two-man clip's entry leaves to the clip at this moment (its "free" rows, at the top)
## are let through each other. When a row's time is up its pairs are solid again together, once all of them are clear of each
## other, both where the clip has them and where they are: with his shin still over a man's shoulder, the boot behind that
## man's back is clear of him but has to come back the way it went.
func _let_through() -> void:
	var now := {}
	for take: Dictionary in _takes():
		for r: Dictionary in take["contacts"]:
			if str(r.get("fix", "")) != "free" or float(take["at"]) < float(r["from_s"]) or float(take["at"]) > float(r["to_s"]):
				continue
			var a: Man = _rig[int(take["men"][str(r["who"])])]
			var b: Man = _rig[int(take["men"][str(r["on"])])]
			if a == null or b == null:
				continue
			var row := [a, b, r]
			now[row] = true
			if _through.has(row):
				continue
			var by := Through.new()
			by.men = [a, b]
			for part: String in r["parts"]:
				for bone: String in r["bones"]:
					var pair := [_part(a, part), _part(b, bone)]
					if pair[0] != null and pair[1] != null:
						by.pairs.append(pair)
						_stop(pair, false)
			_through[row] = by
	for row: Array in _through.keys():
		var by: Through = _through[row]
		if now.has(row) or (by.men[0].on and by.men[1].on and not by.pairs.all(_clear)):
			continue
		_through.erase(row)
		for pair: Array in by.pairs:
			if not _through.values().any(func(other: Through) -> bool: return other.pairs.has(pair)):
				_stop(pair, true)


## The two bodies of `pair` stop each other, or are let through each other.
static func _stop(pair: Array, on: bool) -> void:
	for k in range(2):
		var node: RigidBody3D = (pair[k] as Body).node
		if on:
			node.remove_collision_exception_with((pair[1 - k] as Body).node)
		else:
			node.add_collision_exception_with((pair[1 - k] as Body).node)


## The two-man clips being played whose entry says how the two touch (Oval3DAnim.takes).
func _takes() -> Array:
	return oval.anim.takes() if oval.anim != null else []


## His body on `bone` (a name in PARTS), null when he has none.
func _part(m: Man, bone: String) -> Body:
	var at := (m.p["skel"] as Skeleton3D).find_bone(bone)
	for b in m.bodies:
		if b.bone == at:
			return b
	return null


## The two bodies of `pair` are out of each other, both where their clips have them and where the engine does.
static func _clear(pair: Array) -> bool:
	var a: Body = pair[0]
	var b: Body = pair[1]
	var ps := PhysicsServer3D
	return _apart(a, b) > 0.0 and _skins_apart(a, ps.body_get_state(a.rid, ps.BODY_STATE_TRANSFORM),
			b, ps.body_get_state(b.rid, ps.BODY_STATE_TRANSFORM)) > 0.0


## m the end of arm `a` that a touch has moved the most is off his clip, less what it did to his trunk `b`.
static func _knocked(a: Body, b: Body) -> float:
	var half := a.aim.basis * a.half
	var turn := a.turned * half - half
	var by := a.moved - b.moved
	return maxf((by + turn).length(), (by - turn).length())


## m between two of his bodies' skins where his clip has them; below zero, his clip has them that far into each other.
static func _apart(a: Body, b: Body) -> float:
	return _skins_apart(a, a.here, b, b.here)


## m between the skins of body `a` lying at `at` and body `b` lying at `on`; below zero, they are that far into each other.
static func _skins_apart(a: Body, at: Transform3D, b: Body, on: Transform3D) -> float:
	var p := Geometry3D.get_closest_points_between_segments(at * -a.half, at * a.half, on * -b.half, on * b.half)
	return p[0].distance_to(p[1]) - a.thick - b.thick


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
			oval.anim.put(m.i, _on_ground(m.given))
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


## Moves his token (an umpire: himself) by `by`, m in the world.
func _give(m: Man, by: Vector2) -> void:
	if by == Vector2.ZERO:
		return
	var on := _on_ground(by)
	if m.i < oval.players.size():
		var t: Dictionary = director.tokens[m.i]
		t["pos"] = (t["pos"] as Vector2) + on
	elif not _on_take(m):
		(m.p["node"] as Node3D).position += Vector3(on.x, 0.0, on.y)


## A move in the world, where his bodies are, as one on the ground, where his token is: the ground turns
## round as the ends change (Oval3D.set_ends).
func _on_ground(by: Vector2) -> Vector2:
	var on := oval.global_transform.basis.inverse() * Vector3(by.x, 0.0, by.y)
	return Vector2(on.x, on.z)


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
			if b.long != Vector3.ZERO:
				var along := b.aim.basis * b.long
				var now := b.turned * along
				to_spin += now * (spin.dot(along) - to_spin.dot(now))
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
	_hold_joints(m)
	_clasp(m)
	m.stepped = true


## How far his clip took the place `at` of body `b` from where it was sent, m.
static func _jump(b: Body, at: Vector3) -> Vector3:
	return b.drawn * at - (Basis(b.turned) * (b.aim.basis * at) + b.aim.origin + b.moved)


## Where a touched man's thigh, shin or foot `b` is drawn: from `over`, the body above it, bent off his clip by as much
## as the touch bent that joint, a knee only the way it bends. Turned each by itself, a leg came apart into a twisted
## knee whenever his clip did not go as it was going (23 Dec 2026).
static func _leg(b: Body, over: Body) -> Transform3D:
	var clip := over.here.basis.inverse() * b.here.basis
	var sent := over.aim.basis.inverse() * b.aim.basis
	var real := (Basis(over.turned) * over.aim.basis).inverse() * (Basis(b.turned) * b.aim.basis)
	var by := sent.inverse() * real
	if b.knee == Vector3.ZERO:
		# His hip or ankle no further than its joint lets it, bent and twisted each by itself as the engine has it: held to
		# the two together, a leg at the end of both was drawn up to 27 cm off where the engine kept it clear of the other
		# man (23 Dec 2026).
		var turned := _turn(Basis.IDENTITY, by)
		var along := b.half.normalized()
		var round_it := along * Vector3(turned.x, turned.y, turned.z).dot(along)
		var twist := Quaternion(round_it.x, round_it.y, round_it.z, turned.w).normalized()
		var swing := turned * twist.inverse()
		if swing.get_angle() > b.most or twist.get_angle() > b.most:
			by = Basis(_no_further(swing, b.most) * _no_further(twist, b.most))
	else:
		var bent := _bend(clip, b, over)
		var to := clampf(bent + _bend(real, b, over) - _bend(sent, b, over), minf(bent, 0.0), maxf(bent, deg_to_rad(KNEE)))
		by = Basis(b.knee, bent - to)
	var turn := over.drawn.basis * clip * by
	var joint := over.drawn * (over.here.affine_inverse() * (b.here * -b.mid))
	return Transform3D(turn, joint + turn * b.mid)


## The turn `by`, or as much of it as `most` rad.
static func _no_further(by: Quaternion, most: float) -> Quaternion:
	return Quaternion(by.get_axis().normalized(), most) if by.get_angle() > most else by


## rad the knee of shin `b` is bent, turned `by` in the frame of the thigh `over`: only the way a knee bends. A shin leans
## a few degrees sideways too, and with that counted in a leg going through straight jumped from 3 degrees to -3, which
## was drawn as a touch: a boot 6 cm off for one picture with nobody on it (Heeney's hanger, 23 Dec 2026).
static func _bend(by: Basis, b: Body, over: Body) -> float:
	var thigh := by.inverse() * over.half
	return -(thigh - b.knee * thigh.dot(b.knee)).signed_angle_to(b.half - b.knee * b.half.dot(b.knee), b.knee)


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
