extends SceneTree
## godot --headless --fixed-fps 60 --path . --script tests/run_body_contact_tests.gd
## Real body contact on the 3D oval (Oval3DBodies). Men run past, beside and into each other by hand (no match is
## played), and what is drawn is measured against each man's own clip. Nobody touching him, a man is drawn exactly as
## his clip has him and nothing moves him, however near the next man is (22 Dec 2026: hands and feet were tens of cm
## off, and men were pushed who were never touched). Where bodies do meet they part, both men are pushed, and each is
## back on his clip when he is clear.
## Seeded by design: the match behind the 36 men is seed 31 and every run here is written out.

const Ran := preload("res://tests/functions_ran.gd")
const DT := 1.0 / 60.0
const FRAMES := 190
const PART := 110
const LEAN := 0.45
## A clip that takes his hips metres on from the spot it began at; the picture it starts in, and how many later his boot
## meets the ball.
const KICK := "drop_punt_run_01"
const START := {CLIP: 40, CLIP_PRESSED: 100}
const TO_BALL := 10
## [name, m between two men's lines, speed of each m/s (the second runs at the first)]; they meet after 1.5 s
## and at PART run off away from each other, so that they always get clear.
## "abreast": three men run side by side, that far apart. "pressed": two do, from that far apart, each leaning in at
## LEAN m/s, so that they run shoulder to shoulder. "clip": the first kicks on the run (KICK) with a man beside
## him; "clip, pressed": and the man beside him leaning on him as it ends.
const PASS := 0
const ABREAST := 1
const HEAD_ON := 2
const SHOULDER := 3
const STANDING := 4
const PRESSED := 5
const CLIP := 6
const CLIP_PRESSED := 7
const CASES := [["pass", 0.9, 5.0, 5.0], ["abreast", 1.25, 7.0, 7.0], ["head on", 0.0, 5.0, 5.0],
	["shoulder", 0.3, 5.0, 5.0], ["standing", 0.1, 5.0, 0.0], ["pressed", 1.2, 5.0, 5.0],
	["clip", 1.2, 5.6, 5.6], ["clip, pressed", 1.2, 5.6, 5.6]]
## The man with the ball (_carry): another man this far (m) to his side, near him and then, at the hand the ball is over,
## leaning on him; the pictures at
## which he runs on (m/s) and at which his boot meets the ball, how many before that the kick starts, and how many after it
## are watched. In KICK the ball is in both hands, then in the right one alone up to LET_GO s of the clip (kick_ball.json).
const BESIDE := [1.2, -0.4]
const RUN_ON := 24
const RUN_PACE := 5.6
const BOOT := 90
const RUN_UP := 30
const AFTER := 6
const LET_GO := 0.957
## Leg joints: [the bone above, the bone below, the bone at its far end, deg a touch may bend or turn it off the clip any
## way (Oval3DBodies.BEND, and 15 for what the clip itself moves in the picture)]. A knee only bends: 15 deg round or past
## straight.
const JOINTS := [["pelvis", "thigh", "calf", 60.0], ["thigh", "calf", "foot", 15.0], ["calf", "foot", "ball", 45.0]]
## Bones measured, and the bodies as they are drawn: [bone, end bone, radius m] (Oval3DBodies.PARTS).
const BONES := ["pelvis", "spine_03", "neck_01", "head", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r",
	"foot_r", "ball_r", "upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r"]

var _checks := 0
var _failures: Array[String] = []
var _oval
var _director
var _parts: Array = []
## Per case its men (tokens); per man, per picture: his bones as his clip has them and as they are drawn, the push he
## was given, and where his token is less where his own running took it.
var _men: Array = []
var _next := 0
## A man who runs into an umpire, and how far that had moved the umpire by PART (m on the ground).
var _runner := -1
var _umpire_moved := Vector2.ZERO
var _end := ""
var _clip := {}
var _drawn := {}
var _push := {}
var _astray := {}
## Per man, per picture: whether his bodies are on. Per clip case: the first picture after its clip, and how far his hips
## were from the spot it began at when it ended (m).
var _on := {}
## Per man, per picture: his leg joints as his clip has them and as they are drawn (Clip.joints).
var _bent := {}
var _ended := {}
var _reach := {}
## Per BESIDE, per picture with the ball his: how far (m) the ball is drawn from where each hand that has it on his clip has
## it, how far from where his clip has the ball, and how far his hands are off his clip; and the same at his boot.
var _held: Array = []


## Reads a man's bones before the contact changes them: first in the row of modifiers on his skeleton, or last (drawn).
class Clip:
	extends SkeletonModifier3D
	var bones: PackedInt32Array
	## Per part of him: its bone, then its two ends in that bone's own frame (_shapes).
	var shapes: Array = []
	var at := PackedVector3Array()

	var legs: Array = []

	func _process_modification_with_delta(_delta: float) -> void:
		at = read()
		legs = joints()

	## Per leg joint: the turn of the bone below in the frame of the bone above, the way that bone runs in its own frame,
	## and for a knee the way the shin faces in it (from how he stands; zero for the others).
	func joints() -> Array:
		var skel := get_skeleton()
		var out := []
		for side: String in ["_l", "_r"]:
			for j: Array in JOINTS:
				var over := skel.find_bone(j[0] if j[0] == "pelvis" else j[0] + side)
				var bone := skel.find_bone(j[1] + side)
				var end := skel.find_bone(j[2] + side)
				var turn := skel.get_bone_global_pose(over).basis.get_rotation_quaternion().inverse() \
						* skel.get_bone_global_pose(bone).basis.get_rotation_quaternion()
				var rest := skel.get_bone_global_rest(bone).affine_inverse()
				var along := (rest * skel.get_bone_global_rest(end).origin).normalized()
				var front := Vector3.ZERO
				if j[1] == "calf":
					front = rest * skel.get_bone_global_rest(skel.find_bone("ball" + side)).origin
					front = (front - along * front.dot(along)).normalized()
				# (The way the bone above runs, in its own frame: his thigh from hip to knee.)
				var down := (skel.get_bone_global_rest(over).affine_inverse()
						* skel.get_bone_global_rest(bone).origin).normalized()
				out.append([turn, along, front, down])
		return out

	## Where each bone is, then both ends of each part.
	func read() -> PackedVector3Array:
		var skel := get_skeleton()
		var out := PackedVector3Array()
		for b in bones:
			out.append((skel.global_transform * skel.get_bone_global_pose(b)).origin)
		for s in shapes:
			var bone: Transform3D = skel.global_transform * skel.get_bone_global_pose(s[0])
			out.append(bone * (s[1] as Vector3))
			out.append(bone * (s[2] as Vector3))
		return out


## His hands and the hold of the ball in them: where his clip has it (told by _carry), then where all of it is drawn.
class Hands:
	extends SkeletonModifier3D
	var bones: PackedInt32Array
	var clip: Array[Transform3D] = []

	func _process_modification_with_delta(_delta: float) -> void:
		clip = read()

	func read() -> Array[Transform3D]:
		var skel := get_skeleton()
		var out: Array[Transform3D] = []
		for b in bones:
			out.append(skel.global_transform * skel.get_bone_global_pose(b))
		return out


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_stage()
	# The ground turns round as the ends change: a push has to go the right way at both.
	for sign: float in [1.0, -1.0]:
		_end = "home end" if sign > 0.0 else "ends changed"
		await _play(sign)
		_t("_test_untouched_men_are_drawn_as_their_clips")
		_t("_test_untouched_men_are_not_pushed")
		_t("_test_bodies_part")
		_t("_test_no_arm_goes_into_his_own_trunk")
		_t("_test_no_leg_bends_the_way_no_leg_goes")
		_t("_test_a_clip_ends_beside_another_man")
		_t("_test_bodies_are_on_by_where_men_are")
		_t("_test_men_who_meet_are_pushed_apart")
		_t("_test_back_on_the_clip_when_clear")
		_t("_test_an_umpire_run_into_is_pushed_on")
		_t("_test_a_push_in_a_clip_is_run_off")
		_t("_test_a_push_moves_a_man_on_the_ball_once")
	# (Last, so that the crashes above start the same whatever is done with the ball.)
	for sign: float in [1.0, -1.0]:
		_end = "home end" if sign > 0.0 else "ends changed"
		_oval.set_ends(sign)
		await _carry()
		_t("_test_a_touched_man_keeps_the_ball_in_his_hands")
		_t("_test_a_ball_out_of_a_moved_hand_meets_his_boot")
	print(Ran.line("Body contact", self))
	quit(0 if _failures.is_empty() else 1)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append("%s, %s" % [_end, message])
		push_error("%s, %s" % [_end, message])


## 36 men on a plain oval, out of the way until a case wants them.
func _stage() -> void:
	var gdb = root.get_node("GameDB")
	var squad = load("res://scripts/sim/Squad.gd")
	var res: Dictionary = load("res://scripts/sim/MatchSim.gd").new(squad.new("COL", gdb.club_list("COL"), true, "COL"),
			squad.new("CAR", gdb.club_list("CAR"), false, "CAR"), 31).result()
	var p: Dictionary = ((res["roster"] as Array)[0] as Array)[0]
	var log: Array = [{"kind": "kick", "side": 0, "num": int(p["num"]), "name": str(p["name"]), "id": str(p["id"]),
			"fp": 0.0, "q": 1, "min": 0, "text": ""}]
	res["events"] = log
	_director = load("res://scripts/ui/match/MatchDirector.gd").new()
	_director.setup(res, log)
	_oval = load("res://scripts/ui/match/Oval3D.gd").new()
	_oval.ground = ""
	root.add_child(_oval)
	_oval.build(_director, "COL", "CAR")
	_oval.set_process(false)
	_director.ball["mode"] = "loose"
	_director.ball["pos"] = Vector2(0.0, -60.0)
	_director.ball["h"] = 0.0
	_parts = load("res://scripts/ui/match/Oval3DBodies.gd").PARTS


## Man `i` at `at`, running at `vel` as he is drawn (m/s; a token's own speed is on the movement clock).
func _put(i: int, at: Vector2, vel: Vector2) -> void:
	_director.tokens[i]["pos"] = at
	_director.tokens[i]["vel"] = vel / _director.TEMPO


## Every case at once, each on its own strip of ground, at the end `sign` (Oval3D.set_ends), with men not used yet. All
## 36 stand apart first, so that nobody is moved into place while his bodies are still on from where he was.
func _play(sign: float) -> void:
	_oval.set_ends(sign)
	for i in range(_director.tokens.size()):
		_put(i, Vector2(-60.0 + 6.0 * (i % 18), 45.0 + 6.0 * floorf(i / 18.0)), Vector2.ZERO)
	_oval.sync(DT)
	_men.clear()
	_ended.clear()
	# The umpires out of the way (no match is played, so they walk nowhere by themselves), one on a strip of his own.
	var homes: Array = _oval.umpires.map(func(u): return (u["node"] as Node3D).position)
	for k in range(homes.size()):
		(_oval.umpires[k]["node"] as Node3D).position = Vector3(20.0 + 5.0 * k, 0.0, -55.0)
	var umpire: Node3D = _oval.umpires[0 if sign > 0.0 else 1]["node"]
	umpire.position = Vector3(56.0, 0.0, 0.0)
	for f in range(20):
		await process_frame
		_oval.sync(DT)
	var go := {}
	for c in range(CASES.size()):
		var at := Vector2(-56.0 + 14.0 * c, 0.0)
		var k: Array = CASES[c]
		var men := []
		for m in range(3 if c == ABREAST else 2):
			var i := _fresh()
			men.append(i)
			if c == ABREAST:
				go[i] = Vector2(0.0, float(k[2]))
				_put(i, at + Vector2(float(k[1]) * (m - 1), -10.0 + 0.4 * (m % 2)), go[i])
			elif c == PRESSED:
				var side := 1.0 if m == 0 else -1.0
				go[i] = Vector2(-side * LEAN, float(k[2]))
				_put(i, at + Vector2(side * float(k[1]) * 0.5, -8.0), go[i])
			elif c in START:
				go[i] = Vector2(-LEAN * m if c == CLIP_PRESSED else 0.0, float(k[2]))
				_put(i, at + Vector2(float(k[1]) * m, -9.0), go[i])
			else:
				var way := 1.0 if m == 0 else -1.0
				go[i] = Vector2(0.0, way * float(k[2 + m]))
				_put(i, at + Vector2(way * float(k[1]) * 0.5, -way * float(k[2 + m]) * 1.5), go[i])
		_men.append(men)
	_runner = _fresh()
	go[_runner] = Vector2(0.0, 5.0)
	_put(_runner, Vector2(56.1, -7.5), go[_runner])
	var clips := {}
	for i in go:
		var skel: Skeleton3D = _oval.players[i]["skel"]
		var clip := Clip.new()
		clip.bones = PackedInt32Array(BONES.map(func(b): return skel.find_bone(b)))
		clip.shapes = _shapes(skel)
		skel.add_child(clip)
		var contact := skel.get_node_or_null("BodiesDraw")
		if contact != null:
			# He has been near someone already: his clip is what he has just before the contact.
			skel.move_child(clip, contact.get_index())
		clips[i] = clip
		_clip[i] = []
		_drawn[i] = []
		_push[i] = []
		_astray[i] = []
		_on[i] = []
		_bent[i] = []
		var last := {}
		skel.skeleton_updated.connect(func():
			last["at"] = clip.read()
			last["legs"] = clip.joints())
		clip.set_meta("last", last)
	for f in range(FRAMES):
		await process_frame
		if f > 0:
			for i in go:
				_clip[i].append(clips[i].at)
				_drawn[i].append(clips[i].get_meta("last")["at"])
				_on[i].append(_director.bodied.has(i))
				_bent[i].append([clips[i].legs, clips[i].get_meta("last")["legs"]])
		if f == PART:
			_umpire_moved = Vector2(umpire.position.x - 56.0, umpire.position.z)
			go[_runner] = Vector2(0.0, 5.0 if (_director.tokens[_runner]["pos"] as Vector2).y > umpire.position.z else -5.0)
			for c in [HEAD_ON, SHOULDER, STANDING]:
				var a: int = _men[c][0]
				var b: int = _men[c][1]
				var way := 1.0 if (_director.tokens[a]["pos"] as Vector2).y > (_director.tokens[b]["pos"] as Vector2).y else -1.0
				go[a] = Vector2(0.0, way * float(CASES[c][2]))
				go[b] = Vector2(0.0, -way * float(CASES[c][3]))
		for i in go:
			var t: Dictionary = _director.tokens[i]
			t["vel"] = (go[i] as Vector2) / _director.TEMPO
			t["pos"] = (t["pos"] as Vector2) + (go[i] as Vector2) * DT
		for c in START:
			_kick(_men[c][0], f - int(START[c]))
		_oval.sync(DT)
		for c in START:
			var i: int = _men[c][0]
			if f > int(START[c]) and not _ended.has(c):
				if (_oval.anim._once[i] as Dictionary).is_empty():
					_ended[c] = f
				else:
					var hips: Vector3 = clips[i].at[0]
					_reach[c] = Vector2(hips.x, hips.z).distance_to(_flat(_oval.players[i]["node"]))
		for i in go:
			_push[i].append(_oval.bodies.shoved(i))
	_director.ball["mode"] = "loose"
	for k in range(homes.size()):
		(_oval.umpires[k]["node"] as Node3D).position = homes[k]


## A man with the ball stands, runs on and kicks it, another man beside him all the way (BESIDE).
func _carry() -> void:
	_held.clear()
	var i: int = _men[PASS][0]
	var j: int = _men[PASS][1]
	var skel: Skeleton3D = _oval.players[i]["skel"]
	var hands := Hands.new()
	hands.bones = PackedInt32Array([skel.find_bone("hand_l"), skel.find_bone("hand_r")])
	skel.add_child(hands)
	var whole := Clip.new()
	whole.bones = PackedInt32Array(BONES.map(func(b): return skel.find_bone(b)))
	whole.shapes = _shapes(skel)
	skel.add_child(whole)
	var contact := skel.get_node_or_null("BodiesDraw")
	if contact != null:
		skel.move_child(hands, contact.get_index())
		skel.move_child(whole, contact.get_index())
	var drawn := {}
	var look := func():
		drawn["hands"] = hands.read()
		drawn["ball"] = _oval.ball.global_transform
		drawn["at"] = whole.read()
	skel.skeleton_updated.connect(look)
	for side: float in BESIDE:
		for k in range(_director.tokens.size()):
			_put(k, Vector2(-60.0 + 6.0 * (k % 18), 45.0 + 6.0 * floorf(k / 18.0)), Vector2.ZERO)
		_director.contacts.clear()
		# (Out of the kick before this one first.)
		_director.ball["mode"] = "loose"
		for f in range(60):
			await process_frame
			_oval.sync(DT)
		_director.ball["mode"] = "held"
		_director.ball["holder"] = i
		var at := Vector2(-30.0, 0.0)
		var rows := []
		for f in range(BOOT + AFTER):
			var run := Vector2(RUN_PACE if f >= RUN_ON else 0.0, 0.0)
			at += run * DT
			_put(i, at, run)
			_put(j, at + Vector2(0.0, side), run)
			_director.ball["pos"] = at
			if f == BOOT - RUN_UP:
				_oval.anim._start_move(i, KICK, RUN_UP * DT, Vector2.INF, false)
			elif f == BOOT:
				_director.contacts.append({"who": i, "kind": &"kick", "at": at, "other": -1})
			_oval.sync(DT)
			var ball: Transform3D = _oval.ball.global_transform
			var once: Dictionary = _oval.anim._once[i]
			await process_frame
			# (A new holder's ball is still on its way into his hands: Oval3D.GATHER_TIME.)
			if f < 14 or hands.clip.is_empty() or not drawn.has("hands"):
				continue
			var kicking := not once.is_empty()
			var falling := kicking and float(once["t"]) >= LET_GO
			var row := {"off": 0.0, "moved": 0.0, "in": not falling, "kick": kicking, "boot": false,
					"ball": (_oval.players[i]["node"] as Node3D).global_transform.affine_inverse() * (drawn["ball"] as Transform3D).origin,
					"in him": _in_trunk(drawn["at"], (drawn["ball"] as Transform3D).origin) - maxf(_in_trunk(whole.at, ball.origin), 0.0),
					"apart": 0.0 if kicking else _hands_apart(i)}
			for k in range(2):
				var clip: Transform3D = hands.clip[k]
				var now: Transform3D = drawn["hands"][k]
				row["moved"] = maxf(row["moved"], clip.origin.distance_to(now.origin))
				if not falling and (k == 1 or not kicking):
					row["off"] = maxf(row["off"], (now * clip.affine_inverse() * ball.origin).distance_to((drawn["ball"] as Transform3D).origin))
			row["boot"] = falling and float(once["t"]) >= float(once["touch"]) - 0.001
			rows.append(row)
			if row["boot"]:
				break
		_held.append(rows)
	skel.skeleton_updated.disconnect(look)
	hands.queue_free()
	whole.queue_free()
	_director.ball["mode"] = "loose"
	_director.contacts.clear()


## m the ball at `ball` is in the trunk of the man whose bones are at `at`; below zero, it is that far clear.
func _in_trunk(at: PackedVector3Array, ball: Vector3) -> float:
	var worst := -INF
	var all := _ends(at)
	for b in range(_parts.size()):
		if str(_parts[b][0]) in ["pelvis", "spine_03", "head"]:
			var near := Geometry3D.get_closest_point_to_segment(ball, all[b][0], all[b][1])
			worst = maxf(worst, float(all[b][2]) + _oval.BALL_R - near.distance_to(ball))
	return worst


## m between where the engine's push on man `i`'s left forearm takes the ball he holds and where that on his right does.
func _hands_apart(i: int) -> float:
	var man = _oval.bodies._rig[i]
	if man == null or not man.touched:
		return 0.0
	var at := []
	for part in ["lowerarm_l", "lowerarm_r"]:
		var b = man.bodies[_parts.find(_parts.filter(func(p): return p[0] == part)[0])]
		at.append(Transform3D(Basis(b.turned), b.here.origin + b.moved) * (_oval.ball.global_position - b.here.origin))
	return (at[0] as Vector3).distance_to(at[1])


## The next man no case has used: one from each side in turn.
func _fresh() -> int:
	_next += 1
	return floori((_next - 1) / 2.0) + 18 * ((_next - 1) % 2)


func _flat(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z)


## Man `i` kicks on the run, `f` pictures after his clip starts. The ball stays his, or the clip would be cut short.
func _kick(i: int, f: int) -> void:
	if f == 0:
		_director.ball["mode"] = "held"
		_director.ball["holder"] = i
		_oval.anim._start_move(i, KICK, TO_BALL * DT, Vector2.INF, false)
	elif f == TO_BALL:
		_director.contacts.append({"who": i, "kind": &"kick", "at": _director.tokens[i]["pos"], "other": -1})


## The furthest any bone of man `i` is drawn from where his clip has it in picture `f`, m.
func _off(i: int, f: int) -> float:
	var worst := 0.0
	for k in range(BONES.size()):
		worst = maxf(worst, (_clip[i][f][k] as Vector3).distance_to(_drawn[i][f][k]))
	return worst


func _hips_apart(i: int, j: int, f: int) -> float:
	var a: Vector3 = _drawn[i][f][0]
	var b: Vector3 = _drawn[j][f][0]
	return Vector2(a.x - b.x, a.z - b.z).length()


## m between the drawn bodies of men `i` and `j` in picture `f`; below zero, they are that far into each other.
func _gap(i: int, j: int, f: int) -> float:
	var least := INF
	var a := _ends(_drawn[i][f])
	var b := _ends(_drawn[j][f])
	for x in a:
		for y in b:
			var near := Geometry3D.get_closest_points_between_segments(x[0], x[1], y[0], y[1])
			least = minf(least, near[0].distance_to(near[1]) - float(x[2]) - float(y[2]))
	return least


## Each part of a man (Oval3DBodies.PARTS) fixed to its own bone, as his skin is: [bone, from, to] in the bone's frame.
func _shapes(skel: Skeleton3D) -> Array:
	var out := []
	for part in _parts:
		var bone := skel.find_bone(str(part[0]))
		var g := skel.get_bone_global_pose(bone)
		var from := g.origin
		var to := from
		if str(part[1]) == "":
			from += (from - skel.get_bone_global_pose(skel.find_bone("neck_01")).origin).normalized() * 0.09
			to = from
		else:
			to = skel.get_bone_global_pose(skel.find_bone(str(part[1]))).origin
		out.append([bone, g.affine_inverse() * from, g.affine_inverse() * to])
	return out



func _ends(at: PackedVector3Array) -> Array:
	var out := []
	for k in range(_parts.size()):
		out.append([at[BONES.size() + 2 * k], at[BONES.size() + 2 * k + 1], _parts[k][2]])
	# (His spine bends between his hips and his chest: the hips' part ends where his chest is.)
	out[0][1] = at[BONES.find(str(_parts[0][1]))]
	return out


## Men passing 0.9 m apart, three running abreast and a man kicking beside another: within 2 m of each other for a
## while, never touching.
func _test_untouched_men_are_drawn_as_their_clips() -> void:
	for c in [PASS, ABREAST, CLIP]:
		var near := 0
		var worst := 0.0
		for f in range(FRAMES - 1):
			for i in _men[c]:
				worst = maxf(worst, _off(i, f))
				for j in _men[c]:
					if j > i and _hips_apart(i, j, f) < 1.9:
						near += 1
		_check(near >= 15, "%s: the men came within 2 m of each other (%d pictures)" % [CASES[c][0], near])
		_check(worst < 0.005, "%s: with nobody touching him a man is drawn as his clip has him (worst %.1f cm off)"
				% [CASES[c][0], worst * 100.0])


func _test_untouched_men_are_not_pushed() -> void:
	for c in [PASS, ABREAST, CLIP]:
		var pushed := 0.0
		for i in _men[c]:
			for by: Vector2 in _push[i]:
				pushed += by.length()
		_check(pushed == 0.0, "%s: nobody is pushed by a man who never touched him (%.2f m)" % [CASES[c][0], pushed])


## Two men who run into each other touch, and are never drawn far into each other: a hand's thickness at the hit.
func _test_bodies_part() -> void:
	for c in [HEAD_ON, SHOULDER, STANDING, PRESSED, CLIP_PRESSED]:
		var least := INF
		for f in range(FRAMES - 1):
			if _hips_apart(_men[c][0], _men[c][1], f) < 2.0:
				least = minf(least, _gap(_men[c][0], _men[c][1], f))
		_check(least < 0.02, "%s: the two men met (nearest %.1f cm)" % [CASES[c][0], least * 100.0])
		_check(least > -0.08, "%s: they are not drawn through each other (%.1f cm in)" % [CASES[c][0], -least * 100.0])


## m the deepest of a man's arms is in his own trunk, his bones at `at`; below zero, they are that far clear of it.
func _in_himself(at: PackedVector3Array) -> float:
	var worst := -INF
	var all := _ends(at)
	for a in range(_parts.size()):
		if not str(_parts[a][0]).contains("arm"):
			continue
		for b in range(_parts.size()):
			if str(_parts[b][0]) in ["pelvis", "spine_03", "head"]:
				var near := Geometry3D.get_closest_points_between_segments(all[a][0], all[a][1], all[b][0], all[b][1])
				worst = maxf(worst, float(all[a][2]) + float(all[b][2]) - near[0].distance_to(near[1]))
	return worst


## An arm caught between two men stays outside the man whose arm it is.
func _test_no_arm_goes_into_his_own_trunk() -> void:
	for c in [HEAD_ON, SHOULDER, STANDING, PRESSED, CLIP_PRESSED]:
		var worst := -INF
		for f in range(FRAMES - 1):
			for i in _men[c]:
				worst = maxf(worst, _in_himself(_drawn[i][f]) - maxf(_in_himself(_clip[i][f]), 0.0))
		_check(worst < 0.04, "%s: no arm is drawn into the man's own trunk (%.1f cm in)" % [CASES[c][0], worst * 100.0])


## A touch may push a leg off his clip, never round at the knee, back past straight, or a foot back on its shin.
func _test_no_leg_bends_the_way_no_leg_goes() -> void:
	for k in range(JOINTS.size()):
		var knee: bool = JOINTS[k][1] == "calf"
		var most := 0.0
		var past := 0.0
		for c in [HEAD_ON, SHOULDER, STANDING, PRESSED, CLIP_PRESSED]:
			for i in _men[c]:
				for f in range(FRAMES - 1):
					for n in [k, k + JOINTS.size()]:
						var clip: Array = _bent[i][f][0][n]
						var drawn: Array = _bent[i][f][1][n]
						var off: Quaternion = (clip[0] as Quaternion).inverse() * (drawn[0] as Quaternion)
						var along: Vector3 = clip[1]
						var round := absf(wrapf(2.0 * atan2(Vector3(off.x, off.y, off.z).dot(along), off.w), -PI, PI))
						most = maxf(most, round if knee else maxf(round, (off * along).angle_to(along)))
						if knee:
							past = maxf(past, _past_straight(drawn) - maxf(_past_straight(clip), 0.0))
		var what: String = {"thigh": "hip", "calf": "knee", "foot": "ankle"}[JOINTS[k][1]]
		_check(rad_to_deg(most) < float(JOINTS[k][3]), "a touch turns no %s further than it goes (%.0f deg)" % [what, rad_to_deg(most)])
		if knee:
			_check(rad_to_deg(past) < float(JOINTS[k][3]), "a touch bends no knee back past straight (%.0f deg)" % rad_to_deg(past))


## rad a knee (Clip.joints) is bent the wrong way: how far his hip is in front of the line of his shin.
func _past_straight(knee: Array) -> float:
	return asin(clampf(((knee[0] as Quaternion).inverse() * -(knee[3] as Vector3)).dot(knee[2]), -1.0, 1.0))


## As a clip ends he goes from the spot it began at to the one his hips are over, in one picture: drawn, he runs
## straight on.
func _test_a_clip_ends_beside_another_man() -> void:
	for c in START:
		var i: int = _men[c][0]
		var end: int = _ended.get(c, 0)
		_check(end > 0 and end < FRAMES - 12, "%s: his kick ends (picture %d)" % [CASES[c][0], end])
		_check(_reach[c] > 1.5, "%s: it ends with his hips well away from where it began (%.2f m)" % [CASES[c][0], _reach[c]])
		var touched := 0.0
		var step := 0.0
		for f in range(maxi(end - 3, 1), mini(end + 10, FRAMES - 1)):
			var by: Vector3 = _drawn[i][f][0] - _drawn[i][f - 1][0]
			step = maxf(step, Vector2(by.x, by.z).length())
			if absi(f - end) < 2:
				touched = maxf(touched, _off(i, f))
		_check(step < 0.2, "%s: he is drawn running on as it ends (at most %.2f m in a picture)" % [CASES[c][0], step])
		if c == CLIP_PRESSED:
			_check(touched > 0.01, "%s: the man beside him is on him as it ends (%.1f cm off his clip)"
					% [CASES[c][0], touched * 100.0])


## Two men's bodies are on while their hips are within 2 m of each other, whatever their clips do, and off when not.
func _test_bodies_are_on_by_where_men_are() -> void:
	for c in [PASS, CLIP, CLIP_PRESSED]:
		var near := 0
		var wrong := 0
		for f in range(FRAMES - 1):
			var apart := _hips_apart(_men[c][0], _men[c][1], f)
			for i in _men[c]:
				if apart < 1.9:
					near += 1
					wrong += 0 if _on[i][f] else 1
				elif apart > 2.1 and c == PASS:
					wrong += 1 if _on[i][f] else 0
		_check(near >= 30, "%s: the men came within 2 m of each other (%d)" % [CASES[c][0], near])
		_check(wrong == 0, "%s: their bodies are on only while they are near each other (%d pictures wrong)"
				% [CASES[c][0], wrong])


## A man run into is moved the way the other was going, and the man who ran into him is held up.
func _test_men_who_meet_are_pushed_apart() -> void:
	for c in [HEAD_ON, STANDING]:
		var by := []
		for i in _men[c]:
			var sum := Vector2.ZERO
			for step: Vector2 in _push[i].slice(0, PART):
				sum += step
			by.append(sum)
		_check(by[0].y < -0.1 and by[1].y > 0.1, "%s: each is pushed back the way he came (%.2f m, %.2f m)"
				% [CASES[c][0], -by[0].y, by[1].y])


## The umpires have bodies too: one who is run into goes the way the man was going, and holds him up.
func _test_an_umpire_run_into_is_pushed_on() -> void:
	var back := 0.0
	for step: Vector2 in _push[_runner].slice(0, PART):
		back -= step.y
	_check(_umpire_moved.y > 0.05, "a man runs into an umpire: the umpire is pushed on (%.2f m)" % _umpire_moved.y)
	_check(back > 0.05, "a man runs into an umpire: the man is held up (%.2f m)" % back)


## Pushed 0.5 m while a clip held him, a man runs that off as he does the clip's own way (Oval3DAnim.GAP_EASE), however
## little of his own there was to make up: at the slow end of his pace it took 2.3 s.
func _test_a_push_in_a_clip_is_run_off() -> void:
	var i: int = _men[PASS][0]
	_put(i, Vector2(-40.0, 60.0), Vector2.ZERO)
	for f in range(60):
		_oval.sync(DT)
	_oval.anim._close[i] = 0.1
	_oval.anim.put(i, Vector2(0.5, 0.0))
	var took := 0
	while took < 180 and _oval.anim._gap[i] != Vector2.ZERO:
		_oval.sync(DT)
		took += 1
	_check(took > 5 and took < 36, "a man pushed 0.5 m during a clip has run it off in %.2f s" % (took * DT))


## A kick or a handball goes where his spot goes, so a push that moves his spot has moved his clip: counted on his bodies
## as well it was given twice, and again each picture, and he ran off at 41 cm a picture (23 Dec 2026).
func _test_a_push_moves_a_man_on_the_ball_once() -> void:
	var i: int = _men[CLIP_PRESSED][0]
	var man = _oval.bodies._rig[i]
	_check(man != null, "the man pressed at his kick had bodies")
	if man == null:
		return
	_put(i, Vector2(-60.0, 60.0), Vector2.ZERO)
	for f in range(60):
		_oval.sync(DT)
	_kick(i, 0)
	for f in range(4):
		_oval.sync(DT)
	_oval.sync(0.0)
	var from: Vector2 = _oval.anim._drawn(i)
	man.stepped = false
	man.given = Vector2.ZERO
	man.bodies[0].moved = Vector3(0.1, 0.0, 0.0)
	_oval.bodies._push(man)
	_oval.sync(0.0)
	var off: Vector3 = man.bodies[0].moved
	var by: Vector2 = _oval.anim._drawn(i) + _oval.bodies._on_ground(Vector2(off.x, off.z)) - from
	_check(not (_oval.anim._once[i] as Dictionary).is_empty(), "he is still at his kick")
	_check(absf(by.length() - 0.1) < 0.005, "pushed 10 cm at his kick, he is moved %.1f cm" % (by.length() * 100.0))


func _test_back_on_the_clip_when_clear() -> void:
	for c in [HEAD_ON, SHOULDER, STANDING]:
		var i: int = _men[c][0]
		var j: int = _men[c][1]
		var met := false
		var worst := 0.0
		var clear := 0
		for f in range(FRAMES - 1):
			met = met or _off(i, f) > 0.01
			clear = clear + 1 if met and _hips_apart(i, j, f) > 2.0 else 0
			if clear > 20:
				worst = maxf(worst, maxf(_off(i, f), _off(j, f)))
		_check(clear > 20, "%s: they met and got clear of each other (%d pictures clear)" % [CASES[c][0], clear])
		_check(worst < 0.005, "%s: a third of a second clear, each is back on his clip (%.1f cm off)"
				% [CASES[c][0], worst * 100.0])


## Someone leaning on the man with the ball moves his hands: the ball goes with them, in the hands his clip has it in, as he
## stands, runs and starts his kick (23 Dec 2026: it was left where his clip had it, one hand up to 28 cm off it). Nobody
## touching him, hands and ball are where his clip has them.
func _test_a_touched_man_keeps_the_ball_in_his_hands() -> void:
	for n in range(BESIDE.size()):
		var held: Array = (_held[n] as Array).filter(func(row): return row["in"])
		var worst := 0.0
		var moved := 0.0
		var apart := 0.0
		var inside := 0.0
		for row in held:
			apart = maxf(apart, row["apart"])
			inside = maxf(inside, row["in him"])
			worst = maxf(worst, row["off"])
			moved = maxf(moved, row["moved"])
		_check(held.size() > 50 and held.any(func(row): return row["kick"]), "%.1f m beside him: he had the ball and began his kick (%d pictures)"
				% [BESIDE[n], held.size()])
		if n == 0:
			_check(moved < 0.005 and worst < 0.005, "nobody touching him, hands and ball are on his clip (%.1f cm, %.1f cm off)"
					% [moved * 100.0, worst * 100.0])
		else:
			_check(moved > 0.05, "leaned on, his hands are moved (%.1f cm)" % (moved * 100.0))
			_check(worst < 0.02, "leaned on, the ball stays in the hands that have it (%.1f cm off)" % (worst * 100.0))
			_check(apart < 0.12, "leaned on, a push on one hand takes the other with it (%.1f cm apart)" % (apart * 100.0))
			_check(inside < 0.02, "leaned on, the ball is not pushed into his own chest (%.1f cm in)" % (inside * 100.0))


## Let go out of a hand that had been moved, the ball starts its fall from that hand and is back on its way to his boot by
## the time the boot is there: where and when he kicks it does not change.
func _test_a_ball_out_of_a_moved_hand_meets_his_boot() -> void:
	for n in range(BESIDE.size()):
		var rows: Array = _held[n]
		var last: Dictionary = rows.back()
		_check(last["boot"], "%.1f m beside him: his boot met the ball" % BESIDE[n])
		var off: float = (last["ball"] as Vector3).distance_to((_held[0] as Array).back()["ball"])
		_check(off < 0.02, "%.1f m beside him: the ball is where his boot meets it with nobody on him (%.1f cm off)"
				% [BESIDE[n], off * 100.0])
