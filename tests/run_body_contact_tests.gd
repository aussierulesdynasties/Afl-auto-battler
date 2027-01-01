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
## Pictures looked at to see that the run is on a fixed clock (_on_the_clock), after the first few: the engine's own
## clock is uneven for four pictures as it starts, fixed or not.
const CLOCK := 60
const STARTING := 10
const FRAMES := 190
const PART := 110
const LEAN := 0.45
## A clip that takes his hips metres on from the spot it began at; the picture it starts in, and how many later his boot
## meets the ball.
const KICK := "drop_punt_run_01"
const RUN := "jog"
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
## What the same tall man is doing as somebody first comes near him (_meet), and for how long (pictures) another then walks
## into him.
const DOING := ["standing", "running", "bent over", "lying curled up"]
const TALL := {"height_cm": 203.0, "weight_kg": 105.0}
const MEET := 70
## Two men in one clip each, all over each other: held from behind and wrapped up at three pairs of heights, a speccy,
## and both tackles again at 2.2 times the speed they were filmed at. [name, its place in PAIRS, their heights, cm, times
## the filmed speed].
const PAIRS := "res://tests/fixtures/two_man_clips.json"
const TWOS := [["held from behind", 0, 188, 188, 1.0], ["held from behind", 1, 171, 195, 1.0],
		["held from behind", 2, 195, 171, 1.0], ["wrapped up", 3, 188, 188, 1.0], ["wrapped up", 3, 171, 195, 1.0],
		["wrapped up", 3, 195, 171, 1.0], ["speccy", 4, 171, 195, 1.0], ["held from behind, fast", 0, 188, 188, 2.2],
		["wrapped up, fast", 3, 188, 188, 2.2]]
## A man stands with his right leg straight out and another comes onto it, hips first, stays, backs off and comes again
## (_rest), in a take whose entry says: nothing; to leave that leg to the clip (LEFT), from before it is in him to while it
## still is; the same, and the take is broken off with it in him; the same, with a third man coming onto the leg from the
## side; and rows that are not for this leg or this moment.
const RESTS := ["no row", "left to the clip", "broken off", "a third man", "other rows"]
const LEFT := {"who": "one", "parts": ["thigh_r", "calf_r", "foot_r"], "on": "other",
		"bones": ["pelvis", "spine_03", "thigh_l", "thigh_r"], "from_s": 0.305, "to_s": 1.105, "fix": "free"}
const OTHERS := [{"who": "one", "part": "calf_r", "on": "other", "bone": "pelvis", "from_s": 0.3, "to_s": 1.1, "in_s": 0.1,
		"out_s": 0.1, "fix": "lift"}, {"who": "one", "parts": ["calf_r"], "on": "other", "bones": ["pelvis"], "from_s": 9.0,
		"to_s": 9.5, "fix": "free"}]
## m between their hips, as [picture, m]; the picture the take is broken off in, and the one he comes again from.
const COMES := [[0, 1.7], [20, 1.7], [50, 0.8], [90, 0.8], [120, 1.7], [135, 1.7], [165, 0.8], [185, 0.8]]
const BROKEN := 60
## m the third man is to the side of the one.
const SIDE := [[0, 1.8], [30, 1.8], [55, 0.3], [60, 0.3], [64, 9.0]]
const AGAIN := 130
## m the skin of a limb a "free" row leaves to the clip may be in the other man on the film: flesh pressed together.
const SKIN := 0.02
## Lines are cast at skin in units of 1/FINE m: the engine's ray goes past any face smaller than about 5 of its square mm when
## the units are metres (it takes a face of under 0.00001 for one seen edge on), and a hand is made of those. After a hit the
## line goes on from STEP units past it.
const FINE := 100.0
const STEP := 0.002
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
## Per man of _play, per part: as _twos has them.
var _wrung := {}
var _ended := {}
var _reach := {}
## Per BESIDE, per picture with the ball his: how far (m) the ball is drawn from where each hand that has it on his clip has
## it, how far from where his clip has the ball, and how far his hands are off his clip; and the same at his boot.
var _held: Array = []
## Per DOING: his bodies as they were made, [his bone, one end, the other end] in the bone's own frame, and what they should
## be (_shapes); m from the far end of his hips' body to his chest as he does it; and per picture where his bones are drawn as the other man walks into him, from the spot he stands on.
var _bodies := []
var _made_for := []
var _from_chest := []
var _met := []
## Per TWOS row, per man, per part (its bone): [the most it is turned off his clip, the most of that round its own length,
## the most that turn changes from one picture to the next (deg), the furthest it is off (m), the pictures it was read in].
var _twos := []
## Per RESTS, a picture each from the second: m each man is drawn off his clip, and, as the engine has them, the pairs of
## bodies let through each other ("calf_r-pelvis"), those of LEFT that are inside each other, and how far at most.
var _rests := []
## m the leg's skin is in the other man at its furthest in, one value.
var _leg_in := []
## Per mesh, per surface: which of its faces are a lining (_lining_of).
var _linings := {}
## _ways, once made.
var _to_all_sides := []


## Reads a man's bones before the contact changes them: first in the row of modifiers on his skeleton, or last (drawn).
class Clip:
	extends SkeletonModifier3D
	var bones: PackedInt32Array
	## Per part of him: its bone, then its two ends in that bone's own frame (_shapes).
	var shapes: Array = []
	var at := PackedVector3Array()

	var legs: Array = []
	## The bones of `shapes` as they are turned, in the world, and their places.
	var turns: Array = []

	func _process_modification_with_delta(_delta: float) -> void:
		at = read()
		legs = joints()
		turns = facing()

	func facing() -> Array:
		var skel := get_skeleton()
		return shapes.map(func(s): return (skel.global_transform * skel.get_bone_global_pose(s[0])).orthonormalized())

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
	if not await _on_the_clock():
		quit(1)
		return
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
		_t("_test_no_running_man_is_spun_or_flicked")
		_t("_test_a_clip_ends_beside_another_man")
		_t("_test_bodies_are_on_by_where_men_are")
		_t("_test_men_who_meet_are_pushed_apart")
		_t("_test_back_on_the_clip_when_clear")
		_t("_test_an_umpire_run_into_is_pushed_on")
		_t("_test_a_push_in_a_clip_is_run_off")
		_t("_test_a_push_moves_a_man_on_the_ball_once")
	_t("_test_a_leg_is_drawn_where_the_engine_has_it")
	_t("_test_a_knee_goes_through_straight_smoothly")
	# (After the crashes, which then start the same whatever is done with the ball, and before other men take these men's places.)
	for sign: float in [1.0, -1.0]:
		_end = "home end" if sign > 0.0 else "ends changed"
		_oval.set_ends(sign)
		await _carry()
		_t("_test_a_touched_man_keeps_the_ball_in_his_hands")
		_t("_test_a_ball_out_of_a_moved_hand_meets_his_boot")
	_end = "whatever he was doing"
	await _meet()
	_t("_test_his_bodies_are_his_own_size_whatever_he_was_doing")
	_t("_test_he_is_moved_the_same_whatever_he_was_doing")
	_end = "two men in one clip"
	await _tangle()
	_t("_test_no_head_or_limb_is_spun_or_flicked")
	_end = "a limb left to the clip"
	await _rest()
	_t("_test_a_limb_no_row_names_is_solid")
	_t("_test_a_limb_left_to_the_clip_is_drawn_on_it")
	_t("_test_it_is_solid_again_once_they_are_clear")
	_t("_test_it_is_solid_to_a_third_man")
	_t("_test_the_way_out_of_skin_is_measured_through_every_face")
	_t("_test_a_limb_left_to_the_clip_only_touches_him")
	print(Ran.line("Body contact", self))
	quit(0 if _failures.is_empty() else 1)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append("%s, %s" % [_end, message])
		push_error("%s, %s" % [_end, message])


## Every picture is 1/60 s and worth the same physics steps. Only --fixed-fps does that. Without it a picture gets as many as the PC
## finds time for (2.0 to 4.4 on average, 23 Dec 2026), and an arm pressed between two men came out 1.9 to 4.7 cm into his
## own trunk from run to run; with it, the same to a hundredth of a cm in every run.
func _on_the_clock() -> bool:
	var due := roundi(Engine.physics_ticks_per_second * DT)
	var off := 0
	for f in range(STARTING):
		await process_frame
	for f in range(CLOCK):
		var before := Engine.get_physics_frames()
		await process_frame
		off += int(Engine.get_physics_frames() - before != due or not is_equal_approx(root.get_process_delta_time(), DT))
	if off > 0:
		push_error("Body contact tests: not run. %d of %d pictures were not 1/60 s with %d physics steps: start it with --fixed-fps 60, as tools/run_tests.sh does" % [off, CLOCK, due])
	return off == 0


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
		_wrung[i] = {}
		clip.set_meta("man", {"read": clip, "of": _wrung[i], "before": []})
		skel.skeleton_updated.connect(func():
			last["at"] = clip.read()
			last["legs"] = clip.joints()
			clip.set_meta("drawn", clip.facing()))
		clip.set_meta("last", last)
	for f in range(FRAMES):
		await process_frame
		if f > 0:
			for i in go:
				_clip[i].append(clips[i].at)
				_drawn[i].append(clips[i].get_meta("last")["at"])
				_on[i].append(_director.bodied.has(i))
				_bent[i].append([clips[i].legs, clips[i].get_meta("last")["legs"]])
				_note(clips[i].get_meta("man"))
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


## The same man four times over, each on his own strip with another man beside him, and all four at something else as their
## bodies are made (DOING). Then everybody goes out of sight, comes back standing, and the other man walks into him.
func _meet() -> void:
	var gdb = root.get_node("GameDB")
	var build = load("res://scripts/ui/match/Oval3DBuild.gd")
	var glb: String = _oval.player_glb
	for p in _oval.players + _oval.umpires:
		(p["node"] as Node3D).visible = false
	for f in range(3):
		await process_frame
		_oval.bodies.synced()
	var kit = _oval._kit(gdb.club_guernsey("COL"))
	var men := []
	for k in range(DOING.size()):
		for side in range(2):
			var i := k + 18 * side
			var p: Dictionary = _oval._player(load(glb), kit, gdb.club_colours("COL"), "COL")
			build.apply(p, glb, TALL if side == 0 else {}, "")
			(p["node"] as Node3D).position = Vector3(-30.0 + 20.0 * k, 0.0, 1.5 * side)
			_oval.players[i] = p
			_oval.bodies._rig[i] = null
			_oval.anim._once[i] = {"clip": "still"}  # a take holds him to his spot: he is posed here, not by the match
			_do(p, DOING[k] if side == 0 else DOING[0])
			men.append(p)
	for f in range(4):
		await process_frame
		_oval.bodies.synced()
	for k in range(DOING.size()):
		var m = _oval.bodies._rig[k]
		_bodies.append([] if m == null else m.bodies.map(func(b): return [b.bone, b.mid - b.half, b.mid + b.half]))
		var his: Skeleton3D = _oval.players[k]["skel"]
		_made_for.append(_shapes(his))
		var chest := (his.global_transform * his.get_bone_global_pose(his.find_bone(str(_parts[0][1])))).origin
		var hips = null if m == null else m.bodies[0]
		_from_chest.append(INF if m == null else minf(chest.distance_to(hips.here * hips.half),
				chest.distance_to(hips.here * -hips.half)))
		_met.append([])
	for p in men:
		(p["node"] as Node3D).visible = false
	for f in range(3):
		await process_frame
		_oval.bodies.synced()
	for k in range(DOING.size()):
		var skel: Skeleton3D = _oval.players[k]["skel"]
		var node: Node3D = _oval.players[k]["node"]
		var clip := Clip.new()
		clip.bones = PackedInt32Array(BONES.map(func(b): return skel.find_bone(b)))
		skel.add_child(clip)
		skel.skeleton_updated.connect(func(): clip.set_meta("drawn", node.global_transform.affine_inverse() * clip.read()))
		men.append(clip)
	for p in men.slice(0, 2 * DOING.size()):
		_do(p, DOING[0])
		(p["node"] as Node3D).visible = true
	for f in range(MEET):
		await process_frame
		for k in range(DOING.size()):
			if f > 0:
				_met[k].append(men[2 * DOING.size() + k].get_meta("drawn"))
			(_oval.players[k + 18]["node"] as Node3D).position.z = maxf(1.5 - 1.5 * f * DT, 0.15)
		_oval.bodies.synced()


## Every pair of TWOS at once, each on ground of its own, from the first picture of its clip to the last.
func _tangle() -> void:
	var build = load("res://scripts/ui/match/Oval3DBuild.gd")
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PAIRS))
	var bones: Array = file["bones"]
	var glb: String = _oval.player_glb
	var kit = _oval._kit(root.get_node("GameDB").club_guernsey("COL"))
	for p in _oval.players + _oval.umpires:
		(p["node"] as Node3D).visible = false
	for f in range(3):
		await process_frame
		_oval.bodies.synced()
	var men := []
	var last := 0
	for k in range(TWOS.size()):
		var row: Array = TWOS[k]
		var clip: Dictionary = file["clips"][row[1]]
		last = maxi(last, ceili((int(clip["frames"]) - 1) * 2.0 / float(row[4])))
		_twos.append([{}, {}])
		for side in range(2):
			var i := k + 18 * side
			var cm := float(row[2 + side])
			var p: Dictionary = _oval._player(load(glb), kit, root.get_node("GameDB").club_colours("COL"), "COL")
			build.apply(p, glb, {"height_cm": cm, "weight_kg": build.avg_kg(cm)}, "")
			(p["anim"] as AnimationPlayer).stop()
			_oval.players[i] = p
			_oval.bodies._rig[i] = null
			_oval.anim._once[i] = {"clip": "still"}
			var skel: Skeleton3D = p["skel"]
			var one: Dictionary = clip["men"][side]
			var read := Clip.new()
			read.bones = PackedInt32Array([skel.find_bone("pelvis")])
			read.shapes = _shapes(skel)
			skel.add_child(read)
			skel.skeleton_updated.connect(func(): read.set_meta("drawn", read.facing()))
			men.append({"node": p["node"], "skel": skel, "read": read, "of": _twos[k][side], "pace": float(row[4]),
					"home": Vector3(-160.0 + 40.0 * k, 0.0, 0.0), "frames": int(clip["frames"]), "before": [],
					"bones": bones.map(func(b): return skel.find_bone(str(b))), "turns": Marshalls.base64_to_raw(one["turns"]),
					"hips": Marshalls.base64_to_raw(one["hips"]), "stands": Marshalls.base64_to_raw(one.get("stands", ""))})
	for f in range(-8, last + 1):
		for m in men:
			_pose(m, clampf(f / 2.0 * float(m["pace"]), 0.0, int(m["frames"]) - 1.0))
		await process_frame
		if f > 0:
			for m in men:
				_note(m)
		_oval.bodies.synced()


## A man of _tangle as his clip has him at frame `at`.
func _pose(m: Dictionary, at: float) -> void:
	var i := floori(at)
	var j := mini(i + 1, int(m["frames"]) - 1)
	var skel: Skeleton3D = m["skel"]
	var n: int = (m["bones"] as Array).size()
	var turns: PackedByteArray = m["turns"]
	for b in range(n):
		var q := []
		for f in [i, j]:
			var from: int = 8 * (n * int(f) + b)
			q.append(Quaternion(turns.decode_s16(from), turns.decode_s16(from + 2), turns.decode_s16(from + 4),
					turns.decode_s16(from + 6)).normalized())
		skel.set_bone_pose_rotation(m["bones"][b], (q[0] as Quaternion).slerp(q[1], at - i))
	skel.set_bone_pose_position(m["bones"][0], _spot(m["hips"], i).lerp(_spot(m["hips"], j), at - i))
	(m["node"] as Node3D).position = m["home"]
	if not (m["stands"] as PackedByteArray).is_empty():
		(m["node"] as Node3D).position += _spot(m["stands"], i).lerp(_spot(m["stands"], j), at - i)


func _spot(of: PackedByteArray, f: int) -> Vector3:
	return Vector3(of.decode_float(12 * f), of.decode_float(12 * f + 4), of.decode_float(12 * f + 8))


## What the contact did to each part of him in the picture just drawn, against the clip he had in the same picture.
func _note(m: Dictionary) -> void:
	var read: Clip = m["read"]
	var drawn: Array = read.get_meta("drawn")
	var now := []
	for k in range(_parts.size()):
		var part := str(_parts[k][0])
		var clip: Transform3D = read.turns[k]
		var turn := (clip.basis.inverse() * (drawn[k] as Transform3D).basis).get_rotation_quaternion()
		var ends: Array = read.shapes[k]
		var along: Vector3 = (ends[1] if ends[1] == ends[2] else ends[2] - ends[1]).normalized()
		var of: Array = (m["of"] as Dictionary).get_or_add(part, [0.0, 0.0, 0.0, 0.0, 0])
		of[0] = maxf(of[0], _deg(turn))
		of[1] = maxf(of[1], absf(rad_to_deg(wrapf(2.0 * atan2(Vector3(turn.x, turn.y, turn.z).dot(along), turn.w), -PI, PI))))
		if not (m["before"] as Array).is_empty():
			of[2] = maxf(of[2], _deg((m["before"][k] as Quaternion).inverse() * turn))
		of[3] = maxf(of[3], (clip * (ends[2] as Vector3)).distance_to((drawn[k] as Transform3D) * (ends[2] as Vector3)))
		of[4] += 1
		now.append(turn)
	m["before"] = now


## Every take of RESTS at once, each on ground of its own.
func _rest() -> void:
	var build = load("res://scripts/ui/match/Oval3DBuild.gd")
	var glb: String = _oval.player_glb
	var kit = _oval._kit(root.get_node("GameDB").club_guernsey("COL"))
	for p in _oval.players + _oval.umpires:
		(p["node"] as Node3D).visible = false
	for f in range(3):
		await process_frame
		_oval.bodies.synced()
	var men := []
	for k in range(RESTS.size()):
		men.append([])
		_rests.append([])
		for side in range(3 if RESTS[k] == "a third man" else 2):
			var i: int = k + [0, 18, 9][side]
			var p: Dictionary = _oval._player(load(glb), kit, root.get_node("GameDB").club_colours("COL"), "COL")
			build.apply(p, glb, {}, "")
			_do(p, "standing")
			if side == 0:
				_bend(p["skel"], "thigh_r", -80.0)
			(p["node"] as Node3D).position = Vector3(-80.0 + 40.0 * k, 0.0, 40.0)
			_oval.players[i] = p
			_oval.bodies._rig[i] = null
			_oval.anim._once[i] = {"clip": "still"}
			_oval.anim._in[i] = {}
			var skel: Skeleton3D = p["skel"]
			var read := Clip.new()
			read.bones = PackedInt32Array(BONES.map(func(b): return skel.find_bone(b)))
			skel.add_child(read)
			skel.skeleton_updated.connect(func(): read.set_meta("drawn", read.read()))
			men[k].append({"i": i, "node": p["node"], "skel": skel, "read": read})
		var pr := {"name": "rest_%d" % k, "who": k, "victim": k + 18, "c": 0.0,
				"roles": {k: {"anim": "rest_%d_one" % k}, k + 18: {"anim": "rest_%d_other" % k}}}
		_oval.anim._pairs[pr["name"]] = {"contacts": [[], [LEFT], [LEFT], [LEFT], OTHERS][k]}
		_oval.anim._in[k] = pr
		_oval.anim._in[k + 18] = pr
	for f in range(int(COMES[-1][0])):
		var apart := _way(COMES, f)
		for k in range(RESTS.size()):
			var one: Vector3 = (men[k][0]["node"] as Node3D).position
			(men[k][1]["node"] as Node3D).position = one + Vector3(-0.1, 0.0, apart)
			if men[k].size() > 2:
				# From the side onto his shin, and gone while the row still lasts.
				(men[k][2]["node"] as Node3D).position = one + Vector3(-_way(SIDE, f), 0.0, 0.45)
			for m in men[k]:
				# As the game does: his pose is set in every picture, so he is drawn in every one.
				(m["skel"] as Skeleton3D).set_bone_pose_rotation(0, (m["skel"] as Skeleton3D).get_bone_pose_rotation(0))
			if not (_oval.anim._in[k] as Dictionary).is_empty():
				_oval.anim._in[k]["c"] = f * DT
		if f == BROKEN:
			_oval.anim._in[2] = {}
			_oval.anim._in[20] = {}
			_leg_in = [_skin_in(_skin(men[0][1]["skel"]), _skin(men[0][0]["skel"]), LEFT["parts"], LEFT["bones"])]
		await process_frame
		if f > 0:
			for k in range(RESTS.size()):
				_rests[k].append(_looked_at(men[k]))
		_oval.bodies.synced()
	for k in range(RESTS.size()):
		_oval.anim._pairs.erase("rest_%d" % k)
		for m in men[k]:
			_oval.anim._in[m["i"]] = {}


## What `way` ([picture, value], in order) comes to in picture `f`, evenly from each to the next.
func _way(way: Array, f: int) -> float:
	for n in range(1, way.size()):
		if f <= int(way[n][0]):
			return lerpf(way[n - 1][1], way[n][1], inverse_lerp(float(way[n - 1][0]), float(way[n][0]), f))
	return way[-1][1]


## A picture of _rests: {"off": per man, "through": the pairs let through, "in": those of LEFT inside each other, "deep": m}.
func _looked_at(men: Array) -> Dictionary:
	var off := []
	for m in men:
		var clip: PackedVector3Array = (m["read"] as Clip).at
		var drawn: PackedVector3Array = m["read"].get_meta("drawn")
		var most := 0.0
		for b in range(BONES.size()):
			most = maxf(most, clip[b].distance_to(drawn[b]))
		off.append(most)
	var out := {"off": off, "through": [], "in": [], "deep": 0.0}
	var one = _oval.bodies._rig[men[0]["i"]]
	for m in men.slice(1):
		var other = _oval.bodies._rig[m["i"]]
		if one == null or other == null:
			continue
		for a in one.bodies:
			for b in other.bodies:
				var part: String = men[0]["skel"].get_bone_name(a.bone)
				var bone: String = m["skel"].get_bone_name(b.bone)
				var pair := part + "-" + bone + ("" if m == men[1] else " of the third man")
				var let: bool = b.node in a.node.get_collision_exceptions()
				if let != (a.node in b.node.get_collision_exceptions()):
					pair += ", one way only"
				if let:
					(out["through"] as Array).append(pair)
				var deep: float = -_oval.bodies._skins_apart(a, a.node.global_transform, b, b.node.global_transform)
				if m == men[1] and part in LEFT["parts"] and bone in LEFT["bones"] and deep > 0.0:
					(out["in"] as Array).append(pair)
					out["deep"] = maxf(out["deep"], deep)
	return out


func _deg(turn: Quaternion) -> float:
	return rad_to_deg(2.0 * acos(minf(absf(turn.w), 1.0)))


## A man posed by hand: standing and running from the match's own clips, bent over and lying curled up from how he stands.
func _do(p: Dictionary, what: String) -> void:
	var ap: AnimationPlayer = p["anim"]
	var skel: Skeleton3D = p["skel"]
	ap.play(RUN if what == "running" else "idle")
	ap.seek(0.2, true)
	if what == "bent over":
		for bone in ["spine_01", "spine_02", "spine_03"]:
			_bend(skel, bone, 28.0)
	elif what == "lying curled up":
		_bend(skel, "pelvis", 80.0)
		for bone in ["spine_01", "spine_02", "spine_03", "neck_01"]:
			_bend(skel, bone, 25.0)
		for side in ["_l", "_r"]:
			_bend(skel, "thigh" + side, -100.0)
			_bend(skel, "calf" + side, 90.0)


## A bone and all below it turned `deg` forward, about the line across him.
func _bend(skel: Skeleton3D, bone: String, deg: float) -> void:
	var b := skel.find_bone(bone)
	var front := skel.get_bone_global_rest(skel.find_bone("ball_l")).origin - skel.get_bone_global_rest(skel.find_bone("foot_l")).origin
	var over := skel.get_bone_parent(b)
	var up := skel.get_bone_global_pose(over) if over >= 0 else Transform3D.IDENTITY
	var at := up * skel.get_bone_pose(b)
	at.basis = Basis(Vector3.UP.cross(Vector3(front.x, 0.0, front.z)).normalized(), deg_to_rad(deg)) * at.basis
	skel.set_bone_pose_rotation(b, (up.basis.inverse() * at.basis).get_rotation_quaternion())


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
## From how he is made, as his bodies are, not from what he is doing at the time. (His hips' part ends at his chest
## wherever that is: _ends.)
func _shapes(skel: Skeleton3D) -> Array:
	var out := []
	for part in _parts:
		var bone := skel.find_bone(str(part[0]))
		var g := skel.get_bone_global_rest(bone)
		var from := g.origin
		var to := from
		if str(part[1]) == "":
			from += (from - skel.get_bone_global_rest(skel.find_bone("neck_01")).origin).normalized() * 0.09
			to = from
		else:
			to = skel.get_bone_global_rest(skel.find_bone(str(part[1]))).origin
		out.append([bone, g.affine_inverse() * from, g.affine_inverse() * to])
	return out



## Each part of a man as he is drawn, his bones and the ends of his parts at `at` (Clip.read): [one end, the other, radius].
## His back bends between his hips and his chest, so his hips' part runs to where his chest is.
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


## A shin that leans 3 degrees sideways, bent from 5 degrees to 5 past straight: the knee is read as bent just that much.
func _test_a_knee_goes_through_straight_smoothly() -> void:
	var code = load("res://scripts/ui/match/Oval3DBodies.gd")
	var thigh = code.Body.new()
	var shin = code.Body.new()
	thigh.half = Vector3(0.0, -0.2, 0.0)
	shin.half = Vector3(0.0, -0.2, 0.0)
	shin.knee = Vector3.RIGHT
	var worst := 0.0
	for k in range(-10, 11):
		var bent := 0.5 * k
		var by := Basis(Vector3.BACK, deg_to_rad(3.0)) * Basis(shin.knee, deg_to_rad(-bent))
		worst = maxf(worst, absf(rad_to_deg(code._bend(by, shin, thigh)) - bent))
	_check(worst < 0.1, "a knee going through straight is read as bent as it is (%.1f deg out)" % worst)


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


## Bent and twisted at once by a touch, each less than its joint lets it, a leg is drawn where the engine has it, or he is
## drawn into the man the engine keeps it clear of; past that, no further than the joint goes.
func _test_a_leg_is_drawn_where_the_engine_has_it() -> void:
	var bodies: GDScript = load("res://scripts/ui/match/Oval3DBodies.gd")
	for part: String in ["thigh", "foot"]:
		var most: float = bodies.BEND[part]
		for deg: float in [most * 0.9, most * 1.4]:
			var over = bodies.Body.new()
			over.turned = Quaternion(Vector3.UP, 0.4)
			over.drawn = Transform3D(Basis(over.turned), Vector3.ZERO)
			var leg = bodies.Body.new()
			leg.most = deg_to_rad(most)
			leg.half = Vector3(0.0, 0.2, 0.0)
			leg.mid = leg.half
			var by := func(a: float) -> Quaternion:
				return Quaternion(Vector3.RIGHT, deg_to_rad(a)) * Quaternion(Vector3.UP, deg_to_rad(a))
			leg.turned = over.turned * by.call(deg)
			var want: Quaternion = over.turned * by.call(minf(deg, most))
			var off := rad_to_deg((bodies._leg(leg, over) as Transform3D).basis.get_rotation_quaternion().angle_to(want))
			_check(off < 0.1, "a %s bent and twisted %.0f deg by a touch is drawn so, up to %.0f each (%.1f deg off)" % [part, deg, most, off])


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


## His bodies are the man himself: each runs from its bone to the next one as he is made, whatever he was doing when somebody
## first came near him (23 Dec 2026: made while he lay curled up, his hips' body missed his chest by 11 to 17 cm for the
## rest of the match).
func _test_his_bodies_are_his_own_size_whatever_he_was_doing() -> void:
	for k in range(DOING.size()):
		_check(_bodies[k].size() == _parts.size(), "%s: he has all his bodies (%d)" % [DOING[k], _bodies[k].size()])
		var worst := 0.0
		for n in range(_bodies[k].size()):
			var his: Array = _bodies[k][n]
			var should: Array = _made_for[k][n]
			var a: float = maxf((his[1] as Vector3).distance_to(should[1]), (his[2] as Vector3).distance_to(should[2]))
			var b: float = maxf((his[2] as Vector3).distance_to(should[1]), (his[1] as Vector3).distance_to(should[2]))
			worst = maxf(worst, minf(a, b))
		_check(worst < 0.001, "%s: his bodies are as long as he is (%.1f cm out)" % [DOING[k], worst * 100.0])
		_check(_from_chest[k] < 0.03, "%s: his hips' body reaches his chest (%.1f cm off)" % [DOING[k], _from_chest[k] * 100.0])


## The same man walks into him standing: it moves him the same, whatever he was doing when his bodies were made.
func _test_he_is_moved_the_same_whatever_he_was_doing() -> void:
	var moved := 0.0
	for at: PackedVector3Array in _met[0]:
		moved = maxf(moved, at[0].distance_to(_met[0][0][0]))
	_check(moved > 0.02, "he is walked into and his hips are moved (%.1f cm)" % (moved * 100.0))
	for k in range(1, DOING.size()):
		var worst := 0.0
		for f in range(_met[k].size()):
			for n in range(BONES.size()):
				worst = maxf(worst, (_met[k][f][n] as Vector3).distance_to(_met[0][f][n]))
		_check(worst < 0.005, "%s: walked into, he is drawn as the man made standing is (%.1f cm off)" % [DOING[k], worst * 100.0])


## A tackler's face went to the sky and back and his forearm was wrung round like a cloth while his joints hardly moved
## (23 Dec 2026), so distances never showed it. How far each part may be turned off his clip, how far round its own length,
## and how much of that may come or go in one picture (deg): two men in one clip at the speed it was filmed at, then at 2.2
## times that; and men who run into each other, at up to 10 m/s. Set outside the worst of seven, seven and eight runs that
## began a few mm to 3 cm apart. (A thigh in a crash: 69 deg in one picture at the most of sixteen, on the new running
## loops, 24 Dec 2026; the crash does it, its clip turned 13 in that picture.)
const MOST_TURN := [["head", [8.0, 2.0, 6.0], [28.0, 3.0, 22.0], [65.0, 15.0, 52.0]],
		["spine_03", [18.0, 10.0, 10.0], [18.0, 10.0, 14.0], [33.0, 33.0, 28.0]],
		["pelvis", [32.0, 32.0, 18.0], [32.0, 32.0, 18.0], [32.0, 15.0, 18.0]],
		["upperarm", [32.0, 3.0, 20.0], [32.0, 3.0, 28.0], [44.0, 6.0, 30.0]],
		["lowerarm", [38.0, 3.0, 28.0], [38.0, 3.0, 28.0], [65.0, 16.0, 44.0]],
		["thigh", [36.0, 30.0, 20.0], [48.0, 48.0, 38.0], [80.0, 62.0, 80.0]],
		["calf", [36.0, 30.0, 20.0], [48.0, 48.0, 38.0], [98.0, 72.0, 75.0]],
		["foot", [30.0, 6.0, 22.0], [48.0, 10.0, 40.0], [108.0, 25.0, 78.0]]]


func _test_no_head_or_limb_is_spun_or_flicked() -> void:
	_check(_twos.size() == TWOS.size(), "%d of %d pairs played" % [_twos.size(), TWOS.size()])
	var bent := 0.0
	for speed in range(2):
		var men := {}
		for k in range(_twos.size()):
			if (float(TWOS[k][4]) > 1.0) == (speed == 1):
				for side in range(2):
					men["%s, %d on %d, man %d" % [TWOS[k][0], TWOS[k][2], TWOS[k][3], side + 1]] = _twos[k][side]
		for row: Array in MOST_TURN:
			bent = maxf(bent, _turned_most(men, str(row[0]), row[1 + speed]))
	_check(bent > 5.0, "nobody gave at all as two men wrapped each other up: %.1f deg" % bent)


## No part `bone` of any of `men` (name: _twos' measures) turned more than `most`; the most any was.
func _turned_most(men: Dictionary, bone: String, most: Array) -> float:
	var worst := [0.0, 0.0, 0.0]
	var who := ["", "", ""]
	for man: String in men:
		for part: String in men[man]:
			if part.trim_suffix("_l").trim_suffix("_r") != bone:
				continue
			var of: Array = men[man][part]
			_check(int(of[4]) > 50, "%s: %s read in %d pictures" % [man, part, of[4]])
			for x in range(3):
				if of[x] > worst[x]:
					worst[x] = of[x]
					who[x] = "%s, %s" % [man, part]
	print("  %-9s turned %3.0f deg off the clip (%s), %3.0f round itself, %3.0f in one picture" % [bone, worst[0], who[0],
			worst[1], worst[2]])
	_check(worst[0] <= float(most[0]), "%s: turned %.0f deg off his clip" % [who[0], worst[0]])
	_check(worst[1] <= float(most[1]), "%s: spun %.0f deg about its own length" % [who[1], worst[1]])
	_check(worst[2] <= float(most[2]), "%s: flicked %.0f deg in one picture" % [who[2], worst[2]])
	return worst[0]


## Running past and beside each other, nobody touching: nothing is turned. Into and against each other: no more than the
## crash turns it.
func _test_no_running_man_is_spun_or_flicked() -> void:
	for touching in range(2):
		var men := {}
		for c in range(CASES.size()):
			if (c in [PASS, ABREAST, CLIP]) == (touching == 0):
				for m in range((_men[c] as Array).size()):
					men["%s, man %d" % [CASES[c][0], m + 1]] = _wrung[_men[c][m]]
		_check(men.size() > 6, "%d men looked at" % men.size())
		for row: Array in MOST_TURN:
			_turned_most(men, str(row[0]), [0.5, 0.5, 0.5] if touching == 0 else row[3])


## No row for that leg at that moment: nothing at all is let through, in any picture, and the leg is thrown.
func _test_a_limb_no_row_names_is_solid() -> void:
	for k: int in [0, 4]:
		var let := 0
		var off := 0.0
		for of in _rests[k]:
			let += (of["through"] as Array).size()
			off = maxf(off, of["off"][0])
		_check(_rests[k].size() > 150 and let == 0, "%s: %d pairs let through in %d pictures" % [RESTS[k], let, _rests[k].size()])
		_check(off > 0.05, "%s: his leg is thrown off the clip by the man he meets (%.1f cm)" % [RESTS[k], off * 100.0])


## Left to the clip, neither man is moved off it at all, from the first touch until the leg is out of him, though the row or
## the take is over with it still in him. All the row's pairs are let through while it lasts, and no other pair ever is.
func _test_a_limb_left_to_the_clip_is_drawn_on_it() -> void:
	var named := []
	for a: String in LEFT["parts"]:
		for b: String in LEFT["bones"]:
			named.append("%s-%s" % [a, b])
	for k: int in [1, 2]:
		var off := 0.0
		var deep := 0.0
		var wrong := []
		for n in range(AGAIN):
			var of: Dictionary = _rests[k][n]
			var let: Array = of["through"]
			var at := (n + 1) * DT
			var on: bool = at > float(LEFT["from_s"]) and at < float(LEFT["to_s"]) and (k == 1 or n + 1 < BROKEN)
			off = maxf(off, maxf(of["off"][0], of["off"][1]))
			deep = maxf(deep, of["deep"])
			if (on and let.size() != named.size()) or (at < float(LEFT["from_s"]) and not let.is_empty()) \
					or not let.all(func(pair): return pair in named):
				wrong.append("%.2f s: %s" % [at, let])
		_check(deep > 0.04, "%s: his leg is in the other man (%.1f cm)" % [RESTS[k], deep * 100.0])
		_check(off < 0.001, "%s: both are drawn on the clip throughout (%.1f cm off)" % [RESTS[k], off * 100.0])
		_check(wrong.is_empty(), "%s: not the row's pairs, or not at its time: %s" % [RESTS[k], wrong.slice(0, 3)])


## The row over, or the take: no pair is solid while the one is in the other, all are once the leg is out, and when he comes
## again it is thrown as any other.
func _test_it_is_solid_again_once_they_are_clear() -> void:
	for k: int in [1, 2]:
		var still := 0
		var early := []
		var left := 0
		var off := 0.0
		for n in range(_rests[k].size()):
			var of: Dictionary = _rests[k][n]
			if n < AGAIN:
				early += (of["in"] as Array).filter(func(pair): return not pair in of["through"])
				if n + 1 > (BROKEN if k == 2 else ceili(float(LEFT["to_s"]) / DT)):
					still += (of["through"] as Array).size()
			else:
				left += (of["through"] as Array).size()
				off = maxf(off, of["off"][0])
		_check(still > 0, "%s: it is over with the leg still in the other man" % RESTS[k])
		_check(early.is_empty(), "%s: solid with the one in the other: %s" % [RESTS[k], early.slice(0, 3)])
		_check(left == 0, "%s: %d pairs still let through once they are clear" % [RESTS[k], left])
		_check(off > 0.05, "%s: when he comes again his leg is thrown (%.1f cm)" % [RESTS[k], off * 100.0])


## A third man comes from the side onto the same leg while the row lasts: it meets him, and gives way as any leg does.
func _test_it_is_solid_to_a_third_man() -> void:
	var off := 0.0
	var let := 0
	for n in range(BROKEN):
		var of: Dictionary = _rests[3][n]
		off = maxf(off, of["off"][0])
		let += (of["through"] as Array).filter(func(pair): return "third" in str(pair)).size()
	_check(let == 0, "%d of his bodies let through" % let)
	_check(off > 0.03, "the leg meets him (%.1f cm)" % (off * 100.0))


## Skin with a known way out: corners 8 and 30 mm under the top of a box 10 cm each way: as it is; with that top made of faces of
## half a square mm; with that and a slab of cloth 4 mm thick lying 0.1 mm over it; and with a lined cloth for its top, as
## the guernsey is round the armholes. They are 8 and 30 mm in each time, the one flesh pressed together and the other a fault
## (SKIN), and 1 mm over the top, or over the slab, is out. Under a lined cloth 12 mm over skin they are 20 and 42 mm in, and
## halfway between the two 6. By the edge of an armhole (_armpit) 8 and 25 mm under the bare skin are that, and 3 mm off it
## is out. Flesh by the cloth's hem never reads less than it is deep (it can read more, by the cloth over it), and 1 mm
## outside the hem, all of it turned, is out. The last shape is a KNOWN MISS, right only as what the check does: 4 mm
## inside the hem, 6 under the cloth and over the skin, is in the gap between the two and should be 6, and reads 0
## (_depth). As this was measured until 28 Dec 2026 three did not come out right: cast in metres the engine's ray goes
## past the tiny faces and gives the way out through the next side; going on 0.2 mm after a hit it goes past the under
## side of the slab and gives the way out of that; and 3 mm off an armpit's skin was in him (_depth).
func _test_the_way_out_of_skin_is_measured_through_every_face() -> void:
	var box := _box(-0.05, 0.05, 100)
	var top := Vector3(0.0003, 0.05, 0.0004)
	var pit := Vector3(0.0403, 0.05, 0.0004)
	# (Its faces, the spot on its skin the corners are under, and {mm under that spot: mm it is in}, under 0 for over it.)
	var shapes := {"bare skin": [_box(-0.05, 0.05, 1), top, {8: 8, 30: 30, -1: 0}],
		"tiny faces": [box, top, {8: 8, 30: 30, -1: 0}],
		"a slab close over them": [box + _box(0.0501, 0.0541, 1), top, {8: 8, 30: 30, -5: 0}],
		"a lined cloth": [box.slice(0, 30) + _lined(0.05), top, {8: 8, 30: 30, -1: 0}],
		"a lined cloth over skin": [box + _lined(0.062), top, {8: 20, 30: 42, -6: 6, -13: 0}],
		"the edge of an armhole": [_armpit(), pit, {8: 8, 25: 25, -3: 0}],
		"known miss, 4 mm inside a loose hem": [box + _lined(0.062), Vector3(0.046, 0.05, 0.0004), {-6: 0}]}
	for shape: String in shapes:
		var faces: PackedVector3Array = shapes[shape][0]
		var skin := {"faces": faces, "lining": _lining_of(faces), "mesh": _to_cast_at(faces, FINE)}
		var due: Dictionary = shapes[shape][2]
		for under: int in due:
			var deep := 1000.0 * _depth((shapes[shape][1] as Vector3) + Vector3.DOWN * under / 1000.0, skin)
			print("  %s: %d mm under the skin is %.1f mm in" % [shape, under, deep])
			_check(absf(deep - due[under]) < 0.4 and (deep > SKIN * 1000.0) == (due[under] >= 20),
				"%s: %d mm under the skin is %.1f mm in, not %d" % [shape, under, deep, due[under]])
	var turned := Basis.from_euler(Vector3(0.0, deg_to_rad(15.0), deg_to_rad(75.0)))
	var hem: PackedVector3Array = Transform3D(turned, Vector3.ZERO) * (_box(-0.05, 0.05, 1) + _lined(0.062))
	var off := _depth(turned * Vector3(0.0513, 0.056, 0.0004),
		{"faces": hem, "lining": _lining_of(hem), "mesh": _to_cast_at(hem, FINE)})
	_check(off == 0.0, "1 mm outside a loose hem, turned, is out (%.1f mm in)" % (off * 1000.0))
	var chest: PackedVector3Array = Transform3D(Basis.from_scale(Vector3(2.0, 1.0, 1.0)), Vector3(0.05, 0.0, 0.0)) * _box(-0.05, 0.05, 1)
	chest = Transform3D(turned, Vector3.ZERO) * (chest + _lined(0.062))
	var body := {"faces": chest, "lining": _lining_of(chest), "mesh": _to_cast_at(chest, FINE)}
	for deep: float in [0.008, 0.022]:
		for from_hem: float in [0.0003, 0.004, 0.01]:
			var reads := _depth(turned * Vector3(0.05 - from_hem, 0.05 - deep, 0.0004), body)
			_check(reads > deep - 0.0004, "%.0f mm in the flesh, %.1f mm from a hem, reads %.1f mm" % [deep * 1000.0, from_hem * 1000.0,
				reads * 1000.0])
	# (As it was measured before, both the units and the step.)
	for old: Array in [["tiny faces", 1.0, 0.0002], ["a slab close over them", FINE, 0.02]]:
		var faces: PackedVector3Array = shapes[old[0]][0]
		var was := _depth(top + Vector3.DOWN * 0.008,
			{"faces": faces, "lining": _lining_of(faces), "mesh": _to_cast_at(faces, old[1])}, old[1], old[2])
		print("  %s, as it was measured before: 8 mm in was %.1f mm" % [old[0], was * 1000.0])
		_check(absf(was - 0.008) > 0.002, "%s: the old way gets this wrong, or the shape shows nothing" % old[0])


## A chest (a box) with a raised arm (a box 20 cm high) beside it, bare where the two meet, and a lined cloth 1 cm off the
## chest's under side and the arm's far one: from the corner between them most lines go in through skin and out through skin
## and cloth.
func _armpit() -> PackedVector3Array:
	var arm := Transform3D(Basis.from_scale(Vector3(1.0, 2.0, 1.0)), Vector3(0.095, 0.05, 0.0)) * _box(-0.05, 0.05, 1)
	var under := Transform3D(Basis(Vector3.RIGHT, PI).scaled_local(Vector3(4.0, 1.0, 4.0)), Vector3(0.0, -0.06, 0.0)) * _lined(0.0)
	var beside := Transform3D(Basis(Vector3.BACK, -PI / 2.0).scaled_local(Vector3(4.0, 1.0, 4.0)), Vector3(0.155, 0.0, 0.0)) * _lined(0.0)
	return _box(-0.05, 0.05, 1) + arm + under + beside


## A flat cloth 10 cm each way at height `high` (m) with its lining after it, as Oval3D's _line makes the guernsey's.
func _lined(high: float) -> PackedVector3Array:
	var out := _box(high - 0.01, high, 10).slice(30)
	for c in range(0, out.size(), 3):
		out.append_array(PackedVector3Array([out[c], out[c + 2], out[c + 1]]))
	return out


## Three corners a face, clockwise seen from outside: a box 10 cm wide and deep round zero from height `low` to `high` (m), its top cut into `cuts` squares
## each way.
func _box(low: float, high: float, cuts: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var side := func(mid: Vector3, u: Vector3, v: Vector3, n: int) -> void:
		for a in range(n):
			for b in range(n):
				var c: Array = [[a, b], [a + 1, b], [a + 1, b + 1], [a, b + 1]].map(func(k):
					return mid + u * (2.0 * k[0] / n - 1.0) + v * (2.0 * k[1] / n - 1.0))
				out.append_array(PackedVector3Array([c[0], c[2], c[1], c[0], c[3], c[2]]))
	var x := Vector3.RIGHT * 0.05
	var y := Vector3.UP * (high - low) / 2.0
	var z := Vector3.BACK * 0.05
	var mid := Vector3.UP * (high + low) / 2.0
	side.call(mid + x, y, z, 1)
	side.call(mid - x, z, y, 1)
	side.call(mid + z, x, y, 1)
	side.call(mid - z, y, x, 1)
	side.call(mid - y, x, z, 1)
	side.call(mid + y, z, x, cuts)
	return out


## Every "free" row of every take in the game, and of the loose-ball moments (loose_ball_clips.json: on the players, nothing
## plays them yet): its limb's skin is clear of the other man on the film, both men as big as the film was made for. Prints
## the skin's depth all through the row. The leg of _rest, which goes right into the other man's hips, shows that this
## would see it.
func _test_a_limb_left_to_the_clip_only_touches_him() -> void:
	_check(_leg_in.size() == 1 and _leg_in[0] > 0.05, "a leg in a man's hips is seen to be in him: %s m" % [_leg_in])
	var names: Array = _parts.map(func(p): return str(p[0]))
	var takes: Dictionary = _oval.anim._pairs.duplicate()
	var loose: Dictionary = (load("res://assets/oval3d/loose_ball_clips.json") as JSON).data
	for name: String in loose:
		if not (loose[name] as Dictionary).has("contacts"):
			continue
		if (_oval.players[0]["anim"] as AnimationPlayer).has_animation((loose[name]["men"] as Dictionary).keys()[0]):
			takes[name] = loose[name]
		else:
			print("SKIP: the private clips of %s are not on this machine (docs/EPIC_ASSETS.md)" % name)
	for name: String in takes:
		for r: Dictionary in (takes[name] as Dictionary).get("contacts", []):
			if str(r.get("fix", "")) != "free":
				continue
			var what := "%s, %s of %s" % [name, r["parts"], r["who"]]
			_check(r["parts"].all(func(b): return b in names) and r["bones"].all(func(b): return b in names)
					and float(r["from_s"]) < float(r["to_s"]), "%s: the row names bodies he has, and a time" % what)
			var men: Array = [r["who"], r["on"]].map(func(role): return _in_take(name, str(role)))
			var worst := 0.0
			var line := []
			for n in range(ceili((float(r["to_s"]) - float(r["from_s"])) * 15.0) + 1):
				var at := minf(float(r["from_s"]) + n / 15.0, float(r["to_s"]))
				for p in men:
					(p["anim"] as AnimationPlayer).seek(at, true)
				var deep := _skin_in(_skin(men[1]["skel"]), _skin(men[0]["skel"]), r["parts"], r["bones"])
				worst = maxf(worst, deep)
				line.append("%.2f s %.1f" % [at, deep * 100.0])
			print("  %s: cm of skin in the other man: %s" % [what, ", ".join(line)])
			_check(worst < SKIN, ("%s: his skin is %.1f cm inside the other man on the film (a failure near a hem or armhole can read "
				+ "8 mm too deep or more: look at a cut-through before calling it real)") % [what, worst * 100.0])
			for p in men:
				(p["node"] as Node3D).queue_free()
			_linings.clear()


## A man as big as the films are made for, playing `role` of take `name`.
func _in_take(name: String, role: String) -> Dictionary:
	var db = root.get_node("GameDB")
	var p: Dictionary = _oval._player(load(_oval.player_glb), _oval._kit(db.club_guernsey("COL")), db.club_colours("COL"), "COL")
	load("res://scripts/ui/match/Oval3DBuild.gd").apply(p, _oval.player_glb, {}, "")
	_check((p["anim"] as AnimationPlayer).has_animation(name + "_" + role), "%s has a clip for its %s" % [name, role])
	(p["anim"] as AnimationPlayer).play(name + "_" + role)
	return p


## His skin as he is posed now: {"at": its corners in the world, "part": the body (Oval3DBodies.PARTS) each goes with, "faces":
## three corners in a row for each face, "lining": 1 for a face that is only the inside of another, "mesh": the faces for casting
## rays at}.
func _skin(skel: Skeleton3D) -> Dictionary:
	var at := PackedVector3Array()
	var part := PackedStringArray()
	var faces := PackedVector3Array()
	var lining := PackedByteArray()
	var names: Array = _parts.map(func(p): return str(p[0]))
	for mi: MeshInstance3D in skel.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or not mi.visible:
			continue
		var to: Array[Transform3D] = []
		var of := []
		for b in range(mi.skin.get_bind_count()):
			var bone := mi.skin.get_bind_bone(b)
			bone = bone if bone >= 0 else skel.find_bone(mi.skin.get_bind_name(b))
			to.append(skel.global_transform * skel.get_bone_global_pose(bone) * mi.skin.get_bind_pose(b))
			while bone > 0 and not skel.get_bone_name(bone) in names:
				bone = skel.get_bone_parent(bone)
			of.append(skel.get_bone_name(bone))
		for s in range(mi.mesh.get_surface_count()):
			var made := mi.mesh.surface_get_arrays(s)
			var corners: PackedVector3Array = made[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = PackedInt32Array(made[Mesh.ARRAY_BONES])
			var weights: PackedFloat32Array = PackedFloat32Array(made[Mesh.ARRAY_WEIGHTS])
			var per := floori(float(bones.size()) / corners.size())
			var first := at.size()
			for c in range(corners.size()):
				var sum := Vector3.ZERO
				var all := 0.0
				var most := per * c
				for x in range(per * c, per * c + per):
					var w := weights[x]
					if w > 0.0:
						sum += to[bones[x]] * corners[c] * w
						all += w
						if w > weights[most]:
							most = x
				at.append(sum / all)
				part.append(of[bones[most]])
			for c in (made[Mesh.ARRAY_INDEX] as PackedInt32Array):
				faces.append(at[first + c])
			if not _linings.has([mi.mesh, s]):
				var still := PackedVector3Array()
				for c in (made[Mesh.ARRAY_INDEX] as PackedInt32Array):
					still.append(corners[c])
				_linings[[mi.mesh, s]] = _lining_of(still)
			lining.append_array(_linings[[mi.mesh, s]])
	return {"at": at, "part": part, "faces": faces, "lining": lining, "mesh": _to_cast_at(faces, FINE)}


## Per face (three corners in a row), 1 when one before it has the same three corners: the guernsey's lining lies so on its
## outside, added after it and looking the other way (Oval3D's _line; only the shader draws it a millimetre lower).
func _lining_of(faces: PackedVector3Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(floori(faces.size() / 3.0))
	var seen := {}
	for f in range(out.size()):
		var three := [faces[f * 3], faces[f * 3 + 1], faces[f * 3 + 2]]
		three.sort()
		out[f] = 1 if seen.has(three) else 0
		seen[three] = true
	return out


## `faces` (m) for casting rays at, in units of 1/`fine` m.
func _to_cast_at(faces: PackedVector3Array, fine: float) -> TriangleMesh:
	var mesh := TriangleMesh.new()
	mesh.create_from_faces(Transform3D(Basis.from_scale(Vector3.ONE * fine), Vector3.ZERO) * faces)
	return mesh


## m the skin of `one`'s `parts` is inside `other`, or that of `other`'s `bones` inside those parts, whichever is the deeper.
func _skin_in(other: Dictionary, one: Dictionary, parts: Array, bones: Array) -> float:
	var deep := 0.0
	for way: Array in [[one, parts, other], [other, bones, one]]:
		var box := AABB()
		for c in range(one["at"].size()):
			if one["part"][c] in parts:
				box = box.expand(one["at"][c]) if box.has_surface() else AABB(one["at"][c], Vector3.ONE * 0.001)
		for c in range(way[0]["at"].size()):
			if way[0]["part"][c] in way[1] and box.has_point(way[0]["at"][c]):
				deep = maxf(deep, _depth(way[0]["at"][c], way[2]))
	return deep


## m from `at` to the nearest way out of `skin`, 0 when it is outside. Each way a line goes from it to all sides, the six
## straight ones first. A line that meets skin from outside first is a way that is open: what is behind that is not over
## the corner (from the armpit a line goes in through bare skin and out through skin and guernsey, one more out than in).
## The others go out through the skin so often more than in as it is layers (shorts over a thigh) under. It is inside when
## 8 of the 26 ways are not open: beside a hem or an armhole up to 7 are not, with nothing over the corner, and between a
## loose guernsey and the chest under it only 9. So near a hem or an armhole a corner in the gap between cloth and skin
## can read 0: 6 mm under the cloth up to 6 mm in from the edge, 9 up to 8, 16 (a cloth 20 mm off the skin) up to 15. One
## in the flesh there has 13 or more, and is never read as less than it is in the flesh; but a failure near a hem or
## armhole can read too deep, up to 6 mm under a cloth 12 mm off the skin and 8 seen under shorts 20 mm off it (the
## shortest way out goes past the edge, between two of the 26): look at a cut-through before calling it real. The mouth is
## a hollow in the head and counts as a way out: a corner in the flesh beside it can read too shallow (seen: 11 mm for one
## 19 from the outside of the chin). The guernsey is one layer of cloth, its outside is his skin there; the ray gives the
## outside or the lining on it, whichever it meets first, and either is that one layer.
func _depth(at: Vector3, skin: Dictionary, fine := FINE, step := STEP) -> float:
	var least := INF
	var inside := 0
	var ways := 0
	for to: Vector3 in _ways():
		var way := (to + Vector3(0.013, 0.007, 0.011)).normalized()
		var from := at * fine
		var hits := []
		var under := 0
		while hits.size() < 40:
			var hit: Dictionary = (skin["mesh"] as TriangleMesh).intersect_ray(from, way)
			if hit.is_empty():
				break
			var c := 3 * int(hit["face_index"])
			# 1 out of him, -1 into him: the corners of a face go round clockwise seen from outside.
			var side := -signf((skin["faces"][c + 1] - skin["faces"][c]).cross(skin["faces"][c + 2] - skin["faces"][c]).dot(way))
			if skin["lining"][int(hit["face_index"])] == 1:
				side = -side
			if hits.is_empty() and side < 0.0:
				break
			under += int(side)
			hits.append([(at * fine).distance_to(hit["position"]) / fine, int(side)])
			from = hit["position"] + way * step
		ways += 1
		if ways == 6 and inside == 0 and under == 0:
			return 0.0
		if under == 0:
			continue
		inside += 1
		for hit in hits:
			under -= hit[1]
			if under == 0:
				least = minf(least, hit[0])
				break
	return least if inside >= 8 else 0.0


## The 26 ways to the sides, edges and corners of a box, its six sides first.
func _ways() -> Array:
	if _to_all_sides.is_empty():
		for much in [1, 2, 3]:
			for x in range(-1, 2):
				for y in range(-1, 2):
					for z in range(-1, 2):
						if absi(x) + absi(y) + absi(z) == much:
							_to_all_sides.append(Vector3(x, y, z))
	return _to_all_sides
