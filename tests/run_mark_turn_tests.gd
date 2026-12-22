extends SceneTree
## godot --headless --path . --script tests/run_mark_turn_tests.gd
## The mark, turn and handball in one take (director 22 Dec 2026: "uncontested mark, 180, handball"):
## MatchDirector stages it only when nobody contests the mark, the log says he hands it on and his
## teammate is behind him; Oval3DAnim plays the one clip from the mark to the handball, the ball in his
## right hand all the way round and gone from his fist toward the teammate.
## Seeded by design: the passage is written by hand (tools/visual/mark_turn_stage.gd).

const Ran := preload("res://tests/functions_ran.gd")
const DT := 1.0 / 60.0

var _checks := 0
var _failures: Array[String] = []
var _stage: Script


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_stage = load("res://tools/visual/mark_turn_stage.gd")
	_t("_test_when")
	_t("_test_its_files_agree")
	_t("_test_one_take")
	print(Ran.line("Mark turn", self))
	quit(0 if _failures.is_empty() else 1)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(what)
		print("FAIL ", what)


## Where the director has him turn and handball, whether his log word says so, and which way his teammate
## is: [the take is on, how the ball leaves him].
func _staged(way: float, then: String) -> Array:
	var st = _stage.new(root, way, 9.0, "", then)
	var on := false
	for i in 3600:
		st.step(DT)
		on = on or st.d.catch_due(st.ids[1]).has("then")
		var due: Dictionary = st.d.dispose_due(st.ids[1])
		if not due.is_empty():
			return [on, str(due["how"])]
	return [on, ""]


func _test_when() -> void:
	_check(_staged(131.0, "handball") == [true, "handball"], "A teammate behind him: he marks, turns and handballs in one")
	_check(_staged(178.0, "handball") == [true, "handball"], "Straight behind him too")
	_check(_staged(0.0, "handball") == [false, "handball"], "A teammate in front: an ordinary mark, then a handball")
	_check(_staged(-90.0, "handball") == [false, "handball"], "On his right: an ordinary mark, then a handball")
	_check(_staged(131.0, "") == [false, "kick"], "No word in the log that he hands it on: he marks and kicks, as before")
	# The kick to him put to the director's own question, as his side's, the other side's and an entry's.
	var st = _stage.new(root, 131.0, 9.0, "", "handball")
	var k := -1
	for i in (st.d.events as Array).size():
		if str((st.d.events[i] as Dictionary).get("kind", "")) == "mark":
			k = i
			break
	_check(k > 0, "There is a kick, then his mark")
	var before: Dictionary = st.d.events[k - 1]
	var land: Vector2 = st.LAND
	var from: Vector2 = land + st.back() * 30.0
	_check(st.d._turns(k, from, land) != Vector2.INF, "His own side's kick, nobody at him: he turns")
	before["side"] = 1
	_check(st.d._turns(k, from, land) == Vector2.INF, "The other side's kick, won from them: he does not")
	before["side"] = 0
	before["kind"] = "inside50"
	_check(st.d._turns(k, from, land) == Vector2.INF, "In the pack at an entry inside 50: he does not")


## The clip's marked moments, its ball and the director's own numbers for it say the same mark, handball and way.
func _test_its_files_agree() -> void:
	var clip: String = load("res://scripts/ui/match/Oval3DAnim.gd").TURN_CLIP
	var D = load("res://scripts/ui/match/MatchDirector.gd")
	var moment: Dictionary = (load("res://assets/oval3d/clip_moments.json") as JSON).data.get(clip, {})
	var ball: Dictionary = (load("res://assets/oval3d/clip_ball.json") as JSON).data.get(clip, {})
	_check(D.TURN_MOVE == clip, "The director and the figures name the same clip")
	_check(str(moment.get("kind", "")) == "mark", "Its first touch is a mark")
	_check(absf(float(ball["from"]) - float(moment["contact"])) < 0.001, "The ball sits in his hand from the mark")
	_check(absf(float(ball["out"]) - float(ball["back"]) - float(D.TURN_WAY)) < 0.02, "It leaves the way the director says")
	var span := float(ball["release"]) - float(ball["from"])
	_check(absf(span - float(D.TURN_LEAD)) < 0.02, "Mark to handball takes the time the director gives it")
	_check((ball["at"] as Array).size() == (ball["axis"] as Array).size() and (ball["at"] as Array).size() > 50, "Its ball is placed on every frame")


## The passage played through on the figures. Where the private clip is not on this machine only the football
## is checked: he still marks it and his teammate still gets it.
func _test_one_take() -> void:
	var O = load("res://scripts/ui/match/Oval3D.gd")
	var here := ResourceLoader.exists(O.TURN_GLB)
	if not here:
		print("  (no mark_turn_clips.glb here: the take itself is not checked)")
	var st = _stage.new(root, 131.0, 9.0, "plain")
	st.oval.set_ends(-1.0)    # the sides have changed ends: the ground and everyone on it is turned half round
	var who: int = st.ids[1]
	var anim = st.oval.anim
	var clip: String = anim.TURN_CLIP
	var rel := float((load("res://assets/oval3d/clip_ball.json") as JSON).data[clip]["release"])
	var seat_off := 0.0
	var jump := 0.0
	var askew := 0.0
	var last := Vector3.INF
	var held := 0
	var left_at := -1.0
	for i in 3600:
		st.step(DT)
		var o: Dictionary = anim._once[who]
		var ball: Vector3 = st.oval.ball.position
		if str(o.get("anim", "")) == clip and str(o.get("how", "")) == "handball" and not o.get("launched", false):
			held += 1
			seat_off = maxf(seat_off, ball.distance_to(anim.ball_at(who)))
			askew = maxf(askew, acos(minf(absf((st.oval.ball.quaternion * Vector3.BACK).dot(anim.ball_axis(who))), 1.0)))
			if last != Vector3.INF:
				jump = maxf(jump, ball.distance_to(last))
		elif held > 0:
			left_at = float(o.get("t", -1.0))
			break
		elif int(st.d.ball["holder"]) == st.ids[2]:
			break
		last = ball
	if here:
		_check(held > 45, "One clip from the mark to the handball (%d frames)" % held)
		_check(seat_off < 0.12, "The ball stays in his right hand all the way round (%.3f m off at most)" % seat_off)
		_check(askew < 0.05, "It lies in his hand as the clip has it, whichever way the sides kick (%.0f degrees off at most)" % rad_to_deg(askew))
		_check(jump < 0.45, "It never jumps (%.2f m in a frame at most)" % jump)
		_check(absf(left_at - rel) < 0.06, "It leaves as his fist goes through it (%.2f s, the clip's %.2f)" % [left_at, rel])
	for i in 240:
		st.step(DT)
		if int(st.d.ball["holder"]) == st.ids[2]:
			break
	_check(int(st.d.ball["holder"]) == st.ids[2], "His teammate has it")
	st.oval.queue_free()
