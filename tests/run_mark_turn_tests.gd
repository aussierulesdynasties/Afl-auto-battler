extends SceneTree
## godot --headless --path . --script tests/run_mark_turn_tests.gd
## The mark, turn and handball in one take (director 22 Dec 2026: "uncontested mark, 180, handball"):
## MatchDirector stages it only when nobody contests the mark, the log says he hands it on and his
## teammate is behind him; Oval3DAnim plays the one clip from the mark to the handball, the ball in his
## right hand all the way round and gone from his fist toward the teammate.
## Seeded by design: the passage is written by hand (tools/visual/mark_turn_stage.gd).

const Ran := preload("res://tests/functions_ran.gd")
const DT := 1.0 / 60.0
const BALL_WIDE := 0.09    # m: half the ball's width and length as drawn
const BALL_LONG := 0.09 * 1.6

var _checks := 0
var _failures: Array[String] = []
var _stage: Script
var _ran := []    # a frame each: [in the take, [hips, left boot, right boot], the way his hips face] (_note)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_stage = load("res://tools/visual/mark_turn_stage.gd")
	_t("_test_when")
	_t("_test_its_files_agree")
	_t("_test_no_key_dropped")
	_t("_test_one_take")
	_t("_test_from_the_side")
	_t("_test_pulling_up")
	for way in [131.0, 95.0, 178.0]:
		_t("_test_the_teammate", [way])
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


## One frame of him for _joins: whether he is in the take, and where his hips and the balls of his feet are drawn.
func _note(st, who: int, clip: String) -> void:
	var p: Dictionary = st.oval.players[who]
	var skel: Skeleton3D = p["skel"]
	var at := []
	for bone in ["pelvis", "ball_l", "ball_r"]:
		at.append(st.oval.to_local(skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone)).origin))
	_ran.append([str((st.oval.anim._once[who] as Dictionary).get("anim", "")) == clip, at,
			st.oval.anim._yaw_of(st.oval.anim._hips_world(p).basis)])


## How much farther over the ground his hips go in frame `i` than in the one before.
func _hips_jerk(i: int) -> float:
	var by: Vector3 = (_ran[i][1][0] - _ran[i - 1][1][0]) - (_ran[i - 1][1][0] - _ran[i - 2][1][0])
	return Vector2(by.x, by.z).length()


## On his way to it a boot on the turf stays where it is (one went 0.34 m in a frame as his starting step gave way
## to the run), and he never jumps (his hips went 0.34 m back in the frame the starting clip ended). Into the take
## and out of it he runs on: his hips never change pace in one frame (they went 27 cm in a frame, then 9), and the
## boot he has down as it ends stays down (it skated a metre).
func _joins() -> void:
	var a := -1
	var b := -1
	for i in _ran.size():
		if _ran[i][0]:
			a = i if a < 0 else a
			b = i
	_check(a > 10 and b + 20 < _ran.size(), "He runs into the take and out of it")
	if a <= 10 or b + 20 >= _ran.size():
		return
	var jumped := 0.0
	for i in range(1, a):
		for foot in [1, 2]:
			var now: Vector3 = _ran[i][1][foot]
			var was: Vector3 = _ran[i - 1][1][foot]
			if maxf(now.y, was.y) < 0.035:
				jumped = maxf(jumped, Vector2(now.x - was.x, now.z - was.z).length())
	_check(jumped < 0.15, "No boot he has down jumps as he runs to it (%.2f m in a frame at most)" % jumped)
	var jerk := 0.0
	for i in range(2, a):
		jerk = maxf(jerk, _hips_jerk(i))
	_check(jerk < 0.08, "He never jumps forward or back on his way to it (%.3f m more in one frame than the last at most)" % jerk)
	for join in [["in", a], ["out", b + 1]]:
		var worst := 0.0
		for i in range(int(join[1]) - 5, int(join[1]) + 15):
			worst = maxf(worst, _hips_jerk(i))
		_check(worst < 0.05, "His hips keep their pace on the way %s (%.3f m more in one frame than the last at most)" % [join[0], worst])
	# Through the join he keeps running: sent to stand where the ball comes down, he had all but stopped (0.9 m/s)
	# half a second before the mark, where the man filmed goes 4 (2026-12-23).
	var slowest := INF
	for i in range(a - 5, a + 18):
		var by: Vector3 = _ran[i][1][0] - _ran[i - 1][1][0]
		slowest = minf(slowest, Vector2(by.x, by.z).length() / DT / load("res://scripts/ui/match/MatchDirector.gd").TEMPO)
	_check(slowest > 2.8, "He runs onto the ball and never pulls up for it (%.1f m/s at the slowest)" % slowest)
	_check(_brakes(a) < 1.6, "Nor brakes on his way to it (%.1f m/s off his pace in four frames at most)" % _brakes(a))
	var slid := 0.0
	for i in range(b + 1, b + 16):
		for foot in [1, 2]:
			var now: Vector3 = _ran[i][1][foot]
			var was: Vector3 = _ran[i - 1][1][foot]
			if maxf(now.y, was.y) < 0.06:
				slid += Vector2(now.x - was.x, now.z - was.z).length()
	_check(slid < 0.15, "The boot he has down as it ends stays down (it slid %.2f m)" % slid)
	_never_wild(b)


## The most pace (m/s) his hips lose in four frames on the way to the take and into it: from a standing start he was
## going 6 with time in hand, and lost 2.9 with both boots off the turf (2026-12-23).
func _brakes(a: int) -> float:
	var pace := []
	for i in range(12, a + 18):
		var by: Vector3 = _ran[i][1][0] - _ran[i - 1][1][0]
		pace.append(Vector2(by.x, by.z).length() / DT / load("res://scripts/ui/match/MatchDirector.gd").TEMPO)
	var most := 0.0
	for i in range(4, pace.size()):
		most = maxf(most, float(pace[i - 4]) - float(pace[i]))
	return most


## Where the ball is from the spine of man `who`, over the ground (m): [how far, how far in front of him].
func _off_spine(st, who: int) -> Array:
	var skel: Skeleton3D = st.oval.players[who]["skel"]
	var low: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("pelvis")).origin
	var high: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("neck_01")).origin
	var ball: Vector3 = st.oval.ball.global_position
	var by := low.lerp(high, clampf((ball.y - low.y) / (high.y - low.y), 0.0, 1.0))
	var yaw: float = st.oval.global_rotation.y + st.oval.anim.hips_yaw(st.oval.players[who])
	var off := Vector2(ball.x - by.x, ball.z - by.z)
	return [off.length(), off.dot(Vector2(sin(yaw), cos(yaw)))]


## He never whips round in one frame (he spun 159 degrees as the take ended, when it had broken into a stop) and
## neither boot goes under the grass (10 cm, part way from his run into the take).
func _never_wild(b: int) -> void:
	var spun := 0.0
	var low := 1.0
	for i in range(1, mini(b + 20, _ran.size())):
		spun = maxf(spun, absf(angle_difference(_ran[i - 1][2], _ran[i][2])))
		low = minf(low, minf(_ran[i][1][1].y, _ran[i][1][2].y))
	_check(spun < deg_to_rad(20.0), "He never whips round (%.0f degrees in a frame at most)" % rad_to_deg(spun))
	_check(low > -0.01, "Neither boot goes under the grass (%.3f m at the lowest)" % low)


## The shortest man on the ground and the tallest meet the ball with their hands and send it off their fist where
## the code puts it: their legs carry them less far and farther through the take than the man it was measured on.
## The spots are kept from the hips of the man it was measured on, so a shorter arm leaves a few centimetres
## (0.09 m at most over the 36 men, half a degree of aim at 9 m); 0.12 m is the ball-in-hand check's own limit.
func _sizes(st, clip: String, rel: float) -> void:
	var anim = st.oval.anim
	var m: Dictionary = anim._moments[clip]
	var by: Array = range(36)
	by.sort_custom(func(a: int, b: int) -> bool: return st.oval.players[a]["skel"].motion_scale < st.oval.players[b]["skel"].motion_scale)
	_check(st.oval.players[by[35]]["skel"].motion_scale - st.oval.players[by[0]]["skel"].motion_scale > 0.03, "The men differ in size")
	for i in [by[0], by[35]]:
		var p: Dictionary = st.oval.players[i]
		var off := []
		for at in [[float(m["contact"]), anim._contact(i, m)], [rel, Vector3(anim._fist(i).x, 0.0, anim._fist(i).y)]]:
			p["anim"].play(clip)
			p["anim"].seek(at[0], true)
			var seat: Vector3 = anim._turn_seat(p, at[0])[0]
			off.append(Vector2(seat.x - at[1].x, seat.z - at[1].z).length())
		_check(off[0] < 0.12, "A man of size %.2f marks it in his hands (%.3f m off)" % [p["skel"].motion_scale, off[0]])
		_check(off[1] < 0.12, "And it leaves his fist where it should (%.3f m off)" % off[1])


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


func _test_no_key_dropped() -> void:
	# Godot's import thins an animation's keys unless the .glb.import says not to: one in seven of the moving ones went, and his
	# fingers were up to 3 cm off the clip as it was baked (2026-12-23).
	var O: GDScript = load("res://scripts/ui/match/Oval3D.gd")
	var set_to := FileAccess.get_file_as_string(O.TURN_GLB + ".import")
	_check(set_to.contains("\"optimizer/enabled\": false"), "The import is told to keep every key")
	if not ResourceLoader.exists(O.TURN_GLB):
		return
	var n: Node = (load(O.TURN_GLB) as PackedScene).instantiate()
	var player: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	var a := player.get_animation(load("res://scripts/ui/match/Oval3DAnim.gd").TURN_CLIP)
	var frames := roundi(a.length * 30.0)
	var short := 0
	for t in range(a.get_track_count()):
		short += int(a.track_get_key_count(t) < frames)
	_check(a.get_track_count() > 40 and short == 0, "Every bone has a key for every frame (%d of %d short of %d)" % [short, a.get_track_count(), frames])
	n.free()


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
	var met := INF
	_ran.clear()
	for i in 3600:
		if st.step(DT):
			_note(st, who, clip)
		var o: Dictionary = anim._once[who]
		var ball: Vector3 = st.oval.ball.position
		if str(o.get("anim", "")) == clip and str(o.get("how", "")) == "handball" and not o.get("launched", false):
			held += 1
			if held == 1:
				met = Vector2(ball.x, ball.z).distance_to(st.LAND)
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
		_check(met < 0.25, "He takes it where it comes down (%.2f m from there)" % met)
		_check(jump < 0.45, "It never jumps (%.2f m in a frame at most)" % jump)
		_check(absf(left_at - rel) < 0.06, "It leaves as his fist goes through it (%.2f s, the clip's %.2f)" % [left_at, rel])
	var got := false
	var paces := [INF, 0.0]
	var inside := INF
	for i in 60:
		var was: Vector3 = st.oval.ball.position
		st.step(DT)
		_note(st, who, clip)
		got = got or int(st.d.ball["holder"]) == st.ids[2]
		if st.oval._hands_apart(st.oval.players[st.ids[2]]) > st.oval.MEET_HANDS:   # until his hands are on it
			inside = minf(inside, _off_spine(st, st.ids[2])[0])
		if i in range(2, 20):
			var pace: float = st.oval.ball.position.distance_to(was) / DT / load("res://scripts/ui/match/MatchDirector.gd").TEMPO
			paces = [minf(paces[0], pace), maxf(paces[1], pace)]
	_check(got, "His teammate has it")
	_check(inside > 0.25, "The ball meets him at his front and is never inside him (%.2f m from his spine)" % inside)
	if here:
		_check(paces[0] > 11.0 and paces[1] < 13.0, "It leaves at the footage's pace (%.1f to %.1f m/s)" % paces)
		_joins()
		_sizes(st, clip, rel)
	st.oval.queue_free()


## The man he handballs to is running onto it, not standing for it: it meets him in front, comes along with him into
## his hands, and he runs on with it. (Standing, it stopped dead against his hip. On the run, it was half a metre
## behind his back before his hands had it, and he lost 2 m/s in the one picture his run with the ball began in, 23 Dec 2026.)
func _test_the_teammate(way: float) -> void:
	var st = _stage.new(root, way, 9.0, "plain")
	var who: int = st.ids[2]
	var skel: Skeleton3D = st.oval.players[who]["skel"]
	var last := Vector3.INF
	var paces := []
	var behind := INF
	var gone := 0
	var held := []
	for i in 3600:
		if not st.step(DT):
			continue
		var at: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("pelvis")).origin
		if int(st.d.ball.get("hand_to", -1)) == who or gone > 0:
			gone += 1
			paces.append(Vector2(at.x - last.x, at.z - last.z).length() / DT / st.d.TEMPO)
			if str(st.d.ball["mode"]) != "flight" or int(st.d.ball["holder"]) == who:
				behind = minf(behind, _off_spine(st, who)[1])
			held.append(_in_hands(st, who))
		last = at
		if gone > 60:
			break
	_check(gone > 60 and int(st.d.ball["holder"]) == who, "Turning %d degrees, his teammate has it" % int(way))
	var jolt := 0.0
	for i in range(1, paces.size()):
		jolt = maxf(jolt, absf(paces[i] - paces[i - 1]))
	_check(not paces.is_empty() and paces.min() > 3.0, "He is running all the while (%.1f m/s at the slowest)" % (0.0 if paces.is_empty() else paces.min()))
	_check(jolt < 1.0, "And never jolts (%.1f m/s from one picture to the next at most)" % jolt)
	_check(behind > 0.05 and behind < 1.0, "The ball is in front of him from the moment it arrives (%.2f m at the least)" % behind)
	if ResourceLoader.exists(load("res://scripts/ui/match/Oval3D.gd").TURN_GLB):
		_takes_it(held)
	st.oval.queue_free()


## One picture of a man and the ball: [it is in the air, how far each palm is from its middle (the farther), how far
## the nearest of his forearms and wrists is into it (0: clear; 1: at its middle), his hands from his hips, how far
## it is to one side of the middle between them (m) once they have it, where it is from that middle, and the way from
## one hand to the other].
func _in_hands(st, who: int) -> Array:
	var p: Dictionary = st.oval.players[who]
	var skel: Skeleton3D = p["skel"]
	var node: Transform3D = (p["node"] as Node3D).global_transform
	var ball: Node3D = st.oval.ball
	var hips: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("pelvis")).origin
	var palms: Array = st.oval.anim._palms(p)
	var off := 0.0
	var hands := []
	for q in palms:
		off = maxf(off, (node * (q as Vector3)).distance_to(ball.global_position))
		hands.append(node * (q as Vector3) - hips)
	var into := 0.0
	for side in ["l", "r"]:
		var elbow: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("lowerarm_" + side)).origin
		var wrist: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("hand_" + side)).origin
		for k in range(9):
			var at := ball.global_transform.basis.orthonormalized().inverse() * (elbow.lerp(wrist, k / 8.0) - ball.global_position)
			into = maxf(into, 1.0 - (at / Vector3(BALL_WIDE, BALL_WIDE, BALL_LONG)).length())
	var gap: Vector3 = node.basis * ((palms[1] as Vector3) - (palms[0] as Vector3))
	var to_it := ball.global_position - node * (((palms[0] as Vector3) + (palms[1] as Vector3)) * 0.5)
	var flies := str(st.d.ball["mode"]) == "flight"
	var aside := absf(to_it.dot(gap.normalized())) if to_it.length() < 0.4 and not flies else 0.0
	return [flies, off, into, hands, aside, to_it, gap.normalized()]


## He takes the handball with both hands (it went past his elbow to his stomach while his arms swung on, 2026-12-23):
## they are out for it as it gets to him, on it from then on, and no forearm goes through it.
func _takes_it(held: Array) -> void:
	var b := held.find_custom(func(h): return not h[0])
	_check(b > 5 and held.size() > b + 25, "It is in the air, then in his hands")
	if b <= 5 or held.size() <= b + 25:
		return
	_check(held[b - 1][1] < 0.45, "Both hands are out for it as it gets to him (%.2f m from it)" % held[b - 1][1])
	var off := 0.0
	var into := 0.0
	for i in range(b, held.size()):
		off = maxf(off, held[i][1] if i > b + 1 else 0.0)
		into = maxf(into, held[i][2])
	_check(off < 0.18, "And on it from then on (%.2f m from its middle at the most)" % off)
	_check(into < 0.05, "No forearm goes through it (%.2f of the way in at the most)" % into)
	# As it gets to them, along the way it was coming (still a picture short of them it is off to a side when it comes in
	# at an angle: 6.3 cm there and 0 between his hands, 24 Dec 2026).
	var near: Vector3 = held[b - 1][5]
	var came: Vector3 = near - (held[b - 2][5] as Vector3)
	var there := near + came * maxf(-near.dot(came) / came.length_squared(), 0.0)
	var aside := maxf(absf(there.dot(held[b - 1][6])), held.map(func(h): return h[4]).max())
	_check(aside < 0.06, "It comes in between his hands, not through one of them (%.2f m off the middle at the most)" % aside)
	var whip := 0.0
	for i in range(1, held.size()):
		for k in range(2):
			whip = maxf(whip, (held[i][3][k] as Vector3).distance_to(held[i - 1][3][k]))
	_check(whip < 0.2, "His hands never jump (%.2f m from one picture to the next at most)" % whip)


## Running in from well off the take's own line (45 degrees), he comes round onto it: his hips never go the take's
## way all at once (they did for one frame, with his token, 2026-12-23).
func _test_from_the_side() -> void:
	var here := ResourceLoader.exists(load("res://scripts/ui/match/Oval3D.gd").TURN_GLB)
	for way in [95.0, 178.0]:
		var st = _stage.new(root, way, 9.0, "plain")
		var who: int = st.ids[1]
		var clip: String = st.oval.anim.TURN_CLIP
		var a := -1
		_ran.clear()
		for i in 3600:
			if not st.step(DT):
				continue
			_note(st, who, clip)
			a = _ran.size() - 1 if a < 0 and _ran[-1][0] else a
			if (a >= 0 and _ran.size() > a + 20) or _ran.size() > 400:
				break
		_check(not here or a > 10, "Turning %d degrees he runs into the take" % int(way))
		if here and a > 10:
			var worst := 0.0
			for i in range(a - 5, a + 15):
				worst = maxf(worst, _hips_jerk(i))
			_check(worst < 0.05, "And comes round onto its line (%.3f m more in one frame than the last at most)" % worst)
		st.oval.queue_free()


## The ball comes as he is pulling up, there before it: the take breaks into his stop, and he is still himself as it ends.
func _test_pulling_up() -> void:
	var st = _stage.new(root, 131.0, 9.0, "plain")
	st.early = true
	st.lead_from = 9.35    # m: near enough to be there first
	var who: int = st.ids[1]
	var clip: String = st.oval.anim.TURN_CLIP
	var here := ResourceLoader.exists(load("res://scripts/ui/match/Oval3D.gd").TURN_GLB)
	_ran.clear()
	var was := ""
	var b := -1
	var down := -1    # the frame the ball comes down to him in, and the one he has it in
	var has := -1
	for i in 3600:
		var doing := str((st.d.tokens[who].get("move", {}) as Dictionary).get("name", ""))
		if not st.step(DT):
			continue
		_note(st, who, clip)
		if _ran[-1][0]:
			was = doing if b < 0 else was
			b = _ran.size() - 1
			down = _ran.size() if down < 0 and str(st.d.ball["mode"]) != "flight" else down
		if down >= 0 and has < 0 and int(st.d.ball["holder"]) == who:
			has = _ran.size()
		if (b >= 0 and _ran.size() > b + 20) or _ran.size() > 400:
			break
	_check(not here or was.begins_with("stop_"), "He is pulling up as the ball reaches him (%s)" % was)
	if here:
		# (Run on along the take's path from under the ball, he was past it and had it 26 frames late, 2026-12-23.)
		_check(has >= 0 and has - down <= 3, "He is there for it as it comes down (frame %d, his at %d)" % [down, has])
		_never_wild(b)
	st.oval.queue_free()
