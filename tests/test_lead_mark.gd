extends RefCounted
## A key forward's uncontested mark on the lead (Oval3D.LEAD_CLIP, solved off film): the clip loads on the
## footballer and plays once, the game's joint limits leave it as approved, the ball meets both hands
## overhead at the catch and stays in his left, and its ground path goes with it.
## Nothing in play chooses the clip yet, so no match is played and nothing here is random.
## Run through tests/run_lead_mark_tests.gd.

const Ran := preload("res://tests/functions_ran.gd")
const BALL := "res://assets/oval3d/lead_mark_ball.json"
const PATH := "res://assets/oval3d/lead_mark_clips.moves.json"
const BODY := "res://assets/oval3d/player_mh.glb"
const HANDS := ["hand_l", "hand_r"]
## Bones that turn in every picture of the film: each keeps a key for each.
const BUSY := ["pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r", "upperarm_l", "upperarm_r",
		"lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]

var failures: Array[String] = []
var checks := 0
var _clip: Animation
var _skel: Skeleton3D
var _ap: AnimationPlayer
var _m: Dictionary


func run() -> void:
	if not ResourceLoader.exists(Oval3D.LEAD_GLB):
		print("SKIP: the private lead mark clip is not on this machine (docs/EPIC_ASSETS.md)")
		return
	var body: Node = (load(BODY) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(body)
	_skel = body.find_children("*", "Skeleton3D", true, false)[0]
	_clip = Oval3D._loop_anims(NodePath("Skel")).get(Oval3D.LEAD_CLIP)
	_m = (load(Oval3DAnim.MOMENTS) as JSON).data.get(Oval3D.LEAD_CLIP, {})
	await _t("_test_loads")
	if _clip != null:
		await _t("_test_every_key")
		_play(Oval3D.LEAD_CLIP)
		await _t("_test_limits")
		await _t("_test_catch")
		await _t("_test_carry")
		await _t("_test_path", [Oval3D.LEAD_CLIP])
	print(Ran.line("Lead mark", self))
	body.queue_free()


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		push_error("FAIL: " + what)
		print("FAIL: " + what)


## The clip on the body's own skeleton, as Oval3D gives it to a figure.
func _play(clip: String) -> void:
	_skel.name = "Skel"
	_ap = AnimationPlayer.new()
	_skel.get_parent().add_child(_ap)
	var lib := AnimationLibrary.new()
	lib.add_animation(clip, _clip)
	_ap.add_animation_library("", lib)
	_ap.play(clip)


## A bone's place in the figure's space at clip second t.
func _bone(bone: String, t: float) -> Transform3D:
	_ap.seek(t, true)
	return _skel.transform * _skel.get_bone_global_pose(_skel.find_bone(bone))


## The filmed ball at clip second t, from where it is in the hand that keeps it.
func _ball(t: float) -> Vector3:
	var b: Dictionary = (load(BALL) as JSON).data.values()[0]
	var rows: Array = b["at"]
	var k := clampf((t - float(b["from"])) * float(b["hz"]), 0.0, rows.size() - 1.0)
	var a: Array = rows[int(k)]
	var c: Array = rows[mini(int(k) + 1, rows.size() - 1)]
	return _bone(str(b["hand"]), t) * Vector3(a[0], a[1], a[2]).lerp(Vector3(c[0], c[1], c[2]), k - int(k))


func _test_loads() -> void:
	_check(_clip != null, "the clip loads")
	_check(not _m.is_empty(), "it has its moments")
	if _clip == null or _m.is_empty():
		return
	_check(_clip.loop_mode == Animation.LOOP_NONE, "it plays once")
	_check(absf(_clip.length - 2.3) < 0.02, "it is the approved 2.3 s (%.3f)" % _clip.length)
	_check(float(_m["end"]) <= _clip.length and float(_m["contact"]) < float(_m["end"]), "its moments fall inside it")
	var lost := []
	for t in _clip.get_track_count():
		if _skel.find_bone(_clip.track_get_path(t).get_concatenated_subnames()) < 0:
			lost.append(str(_clip.track_get_path(t)))
	_check(_clip.get_track_count() > 50 and lost.is_empty(), "every track moves one of his bones: %s" % [lost])


## Godot's import thins a clip's keys unless its .import file says not to, and then his limbs drift off the film.
func _test_every_key() -> void:
	var want := roundi(_clip.length * 30.0) + 1
	for bone in BUSY:
		var keys := 0
		for t in _clip.get_track_count():
			if _clip.track_get_type(t) == Animation.TYPE_ROTATION_3D and _clip.track_get_path(t).get_concatenated_subnames() == bone:
				keys = _clip.track_get_key_count(t)
		_check(keys >= want, "%s keeps all its keys (%d of %d)" % [bone, keys, want])


func _test_limits() -> void:
	var was := _clip.duplicate(true) as Animation
	ClipLimits.apply(_ap, _skel)
	var worst := 0.0
	var where := ""
	for t in _clip.get_track_count():
		if _clip.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		for k in _clip.track_get_key_count(t):
			var off := rad_to_deg((was.track_get_key_value(t, k) as Quaternion).angle_to(_clip.track_get_key_value(t, k)))
			if off > worst:
				worst = off
				where = "%s at %.2f s" % [_clip.track_get_path(t), _clip.track_get_key_time(t, k)]
	_check(worst < 0.5, "the joint limits leave the approved clip alone (%.1f deg, %s)" % [worst, where])


func _test_catch() -> void:
	var c := float(_m["contact"])
	var ball := _ball(c)
	var at: Array = _m["at"]
	_check(ball.distance_to(Vector3(at[0], at[1], at[2])) < 0.06, "the ball is where the moments say at the catch (%s)" % ball)
	_check(ball.y > _bone("head", c).origin.y, "he takes it overhead")
	for hand in HANDS:
		_check(ball.distance_to(_bone(hand, c).origin) < 0.24, "%s is on the ball at the catch" % hand)


func _test_carry() -> void:
	var c := float(_m["contact"])
	var was := _ball(c)
	var t := c
	while t < float(_m["end"]) - 0.034:
		t += 1.0 / 30.0
		var now := _ball(t)
		_check(now.distance_to(_bone("hand_l", t).origin) < 0.24, "the ball is in his left hand at %.2f s" % t)
		_check(now.distance_to(was) < 0.45, "the ball doesn't jump at %.2f s" % t)
		was = now


func _test_path(clip: String) -> void:
	_check(ResourceLoader.exists(PATH), "its ground path is there")
	if not ResourceLoader.exists(PATH):
		return
	var e: Dictionary = (load(PATH) as JSON).data[clip]
	var rows: Array = e["path"]
	var last: Array = rows[-1]
	_check(absf((rows.size() - 1) / float(e["fps"]) - (_clip.length - float(_m["contact"]))) < 0.05,
			"it runs from the catch to the end of the clip")
	var a := _bone("pelvis", float(_m["contact"])).origin
	var b := _bone("pelvis", _clip.length).origin
	_check(absf(Vector2(b.x - a.x, b.z - a.z).length() - Vector2(last[0], last[1]).length()) < 0.25,
			"it goes as far as he does (%.2f m)" % Vector2(b.x - a.x, b.z - a.z).length())
