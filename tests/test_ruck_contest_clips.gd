extends RefCounted
## The centre-bounce ruck contest read off footage (director 23 Dec 2026: "Approve the look"), as the game loads it: both
## clips reach the footballer as approved, and their ground paths and tap agree with them. Nothing plays them yet.
## Run through tests/run_ruck_contest_clips_tests.gd.

const Ran := preload("res://tests/functions_ran.gd")
const PATHS := "res://assets/oval3d/ruck_contest_clips.moves.json"
const FPS := 30.0

var failures: Array[String] = []
var checks := 0


func run() -> void:
	if not ResourceLoader.exists(Oval3D.RUCK_CONTEST_RES):
		print("SKIP: the ruck contest's private clips are not here (docs/EPIC_ASSETS.md)")
		return
	for test in ["_test_every_key", "_test_loaded_as_approved", "_test_paths"]:
		await Ran.one(self, test, [])
	print(Ran.line("Ruck contest clips", self))


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		push_error("FAIL: " + what)
		print("FAIL: " + what)


func _frames(a: Animation) -> int:
	return roundi(a.length * FPS) + 1


## Every bone has a key on every frame: a clip thinned out on its way into the game puts hands and boots centimetres off.
func _test_every_key() -> void:
	var lib: AnimationLibrary = load(Oval3D.RUCK_CONTEST_RES)
	for name in Oval3D.RUCK_CONTEST:
		_check(lib.has_animation(name), name + " is in the file")
		var a := lib.get_animation(name)
		_check(a.get_track_count() == 53, "%s: 52 bones' turns and the hips' place (%d tracks)" % [name, a.get_track_count()])
		_check(range(a.get_track_count()).all(func(t): return a.track_get_key_count(t) == _frames(a)), "%s: a key on each of its %d frames" % [name, _frames(a)])


## The footballer has both clips, playing once, every bone they turn is his, and the joint limits leave them alone.
func _test_loaded_as_approved() -> void:
	var lib: AnimationLibrary = load(Oval3D.RUCK_CONTEST_RES)
	var body: Node = (load(Oval3D.PLAYER_GLB) as PackedScene).instantiate()
	var skel: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	var clips := Oval3D._loop_anims(NodePath("Skeleton3D"))
	var ap := AnimationPlayer.new()
	var mine := AnimationLibrary.new()
	ap.add_animation_library("", mine)
	for name in Oval3D.RUCK_CONTEST:
		_check(clips.has(name), name + " is loaded")
		if clips.has(name):
			mine.add_animation(name, (clips[name] as Animation).duplicate(true))
	ClipLimits.apply(ap, skel)
	for name in mine.get_animation_list():
		var a := mine.get_animation(name)
		var was := lib.get_animation(name)
		_check(a.loop_mode == Animation.LOOP_NONE, name + ": plays once")
		var worst := 0.0
		for t in a.get_track_count():
			var bone := str(a.track_get_path(t)).get_slice(":", 1)
			_check(skel.find_bone(bone) >= 0, "%s: he has the bone %s" % [name, bone])
			if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				for k in a.track_get_key_count(t):
					worst = maxf(worst, rad_to_deg((a.track_get_key_value(t, k) as Quaternion).angle_to(was.track_get_key_value(t, k))))
		_check(worst < 0.2, "%s: every joint as approved (%.2f deg off)" % [name, worst])
	ap.free()
	body.free()


## One place on the ground for each frame, measured from the ball; one tap, at one height, for both.
func _test_paths() -> void:
	var d: Dictionary = (load(PATHS) as JSON).data
	var lib: AnimationLibrary = load(Oval3D.RUCK_CONTEST_RES)
	var at := []
	for name in Oval3D.RUCK_CONTEST:
		_check(d.has(name), name + " has its ground path")
		var m: Dictionary = d[name]
		var tap := roundi(float(m["tap"]) * FPS)
		_check((m["path"] as Array).size() == _frames(lib.get_animation(name)), name + ": a place for each frame")
		_check(is_equal_approx(float(m["tap"]), 1.4) and is_equal_approx(float(m["tap_h"]), 2.898), name + ": the tap as filmed")
		at.append(Vector2(m["path"][tap][0], m["path"][tap][1]))
		_check((at.back() as Vector2).length() < 1.0, "%s: under the ball at the tap (%.2f m)" % [name, (at.back() as Vector2).length()])
	print("RUCKS apart along their own paths at the tap: ", at)
