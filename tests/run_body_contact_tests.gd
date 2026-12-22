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
## [name, m between two men's lines, speed of each m/s (the second runs at the first)]; they meet after 1.5 s.
## "abreast": three men run side by side, that far apart.
const PASS := 0
const ABREAST := 1
const HEAD_ON := 2
const SHOULDER := 3
const STANDING := 4
const CASES := [["pass", 0.9, 5.0, 5.0], ["abreast", 1.25, 7.0, 7.0], ["head on", 0.0, 5.0, 5.0],
	["shoulder", 0.4, 5.0, 5.0], ["standing", 0.1, 5.0, 0.0]]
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
var _clip := {}
var _drawn := {}
var _push := {}
var _astray := {}


## Reads a man's bones before the contact changes them: first in the row of modifiers on his skeleton, or last (drawn).
class Clip:
	extends SkeletonModifier3D
	var bones: PackedInt32Array
	var at := PackedVector3Array()

	func _process_modification_with_delta(_delta: float) -> void:
		at = read(get_skeleton(), bones)

	static func read(skel: Skeleton3D, from: PackedInt32Array) -> PackedVector3Array:
		var out := PackedVector3Array()
		for b in from:
			out.append((skel.global_transform * skel.get_bone_global_pose(b)).origin)
		return out


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_stage()
	await _play()
	_t("_test_untouched_men_are_drawn_as_their_clips")
	_t("_test_untouched_men_are_not_pushed")
	_t("_test_bodies_part")
	_t("_test_men_who_meet_are_pushed_apart")
	_t("_test_back_on_the_clip_when_clear")
	print(Ran.line("Body contact", self))
	quit(0 if _failures.is_empty() else 1)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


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
	for i in range(_director.tokens.size()):
		_put(i, Vector2(-60.0 + 6.0 * (i % 18), 45.0 + 6.0 * floorf(i / 18.0)), Vector2.ZERO)
	_director.ball["mode"] = "loose"
	_director.ball["pos"] = Vector2(0.0, -60.0)
	_director.ball["h"] = 0.0
	_parts = load("res://scripts/ui/match/Oval3DBodies.gd").PARTS


func _put(i: int, at: Vector2, vel: Vector2) -> void:
	_director.tokens[i]["pos"] = at
	_director.tokens[i]["vel"] = vel


## Every case at once, each on its own strip of ground. All 36 stand apart first, so that nobody is moved into place
## while his bodies are still on from where he was built.
func _play() -> void:
	for f in range(20):
		await process_frame
		_oval.sync(DT)
	var next := [0, 18]
	var go := {}
	for c in range(CASES.size()):
		var at := Vector2(-40.0 + 16.0 * c, 0.0)
		var k: Array = CASES[c]
		var men := []
		for m in range(3 if c == ABREAST else 2):
			var i: int = next[m % 2]
			next[m % 2] += 1
			men.append(i)
			if c == ABREAST:
				go[i] = Vector2(0.0, float(k[2]))
				_put(i, at + Vector2(float(k[1]) * (m - 1), -10.0 + 0.4 * (m % 2)), go[i])
			else:
				var way := 1.0 if m == 0 else -1.0
				go[i] = Vector2(0.0, way * float(k[2 + m]))
				_put(i, at + Vector2(way * float(k[1]) * 0.5, -way * float(k[2 + m]) * 1.5), go[i])
		_men.append(men)
	var clips := {}
	for i in go:
		var skel: Skeleton3D = _oval.players[i]["skel"]
		var clip := Clip.new()
		clip.bones = PackedInt32Array(BONES.map(func(b): return skel.find_bone(b)))
		skel.add_child(clip)
		clips[i] = clip
		_clip[i] = []
		_drawn[i] = []
		_push[i] = []
		_astray[i] = []
		var last := {}
		skel.skeleton_updated.connect(func(): last["at"] = Clip.read(skel, clip.bones))
		clip.set_meta("last", last)
	for f in range(FRAMES):
		await process_frame
		if f > 0:
			for i in go:
				_clip[i].append(clips[i].at)
				_drawn[i].append(clips[i].get_meta("last")["at"])
		for i in go:
			var t: Dictionary = _director.tokens[i]
			t["vel"] = go[i]
			t["pos"] = (t["pos"] as Vector2) + (go[i] as Vector2) * DT
		_oval.sync(DT)
		for i in go:
			_push[i].append(_oval.bodies.shoved(i))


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


func _ends(at: PackedVector3Array) -> Array:
	var out := []
	for part in _parts:
		var from := at[BONES.find(str(part[0]))]
		var to := from
		if str(part[1]) == "":
			from += (from - at[BONES.find("neck_01")]).normalized() * 0.09
			to = from
		else:
			to = at[BONES.find(str(part[1]))]
		out.append([from, to, part[2]])
	return out


## Men passing 0.9 m apart and three running abreast: within 2 m of each other for a while, never touching.
func _test_untouched_men_are_drawn_as_their_clips() -> void:
	for c in [PASS, ABREAST]:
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
	for c in [PASS, ABREAST]:
		var pushed := 0.0
		for i in _men[c]:
			for by: Vector2 in _push[i]:
				pushed += by.length()
		_check(pushed == 0.0, "%s: nobody is pushed by a man who never touched him (%.2f m)" % [CASES[c][0], pushed])


## Two men who run into each other touch, and are never drawn far into each other: a hand's thickness at the hit.
func _test_bodies_part() -> void:
	for c in [HEAD_ON, SHOULDER, STANDING]:
		var least := INF
		for f in range(FRAMES - 1):
			if _hips_apart(_men[c][0], _men[c][1], f) < 2.0:
				least = minf(least, _gap(_men[c][0], _men[c][1], f))
		_check(least < 0.02, "%s: the two men met (nearest %.1f cm)" % [CASES[c][0], least * 100.0])
		_check(least > -0.08, "%s: they are not drawn through each other (%.1f cm in)" % [CASES[c][0], -least * 100.0])


## A man run into is moved the way the other was going, and the man who ran into him is held up.
func _test_men_who_meet_are_pushed_apart() -> void:
	for c in [HEAD_ON, STANDING]:
		var by := []
		for i in _men[c]:
			var sum := Vector2.ZERO
			for step: Vector2 in _push[i]:
				sum += step
			by.append(sum)
		_check(by[0].y < -0.1 and by[1].y > 0.1, "%s: each is pushed back the way he came (%.2f m, %.2f m)"
				% [CASES[c][0], -by[0].y, by[1].y])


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
