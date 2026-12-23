extends SceneTree
## godot --headless --fixed-fps 60 --path . --script tests/run_foot_plant_tests.gd
## The foot plant of the 3D match (Oval3DAnim._plant and _reach) on men backing away from the ball, side-stepping
## and running at it, each alone on a set line (no match is played). At a walk, any way he goes, the swinging foot
## skims the turf: held as if planted, it was dragged along with him and his knee snapped, up to 21 cm in one picture
## past the clip's own, once a stride (22 Dec 2026). What is drawn is measured: the knee against the clip's own (the same men with
## no foot held), the side it bends to and the foot.
## Seeded by design: the match behind the 36 men is seed 31 and every line here is written out.

const Ran := preload("res://tests/functions_ran.gd")
const FRAMES := 240
## The grounds the same men are played on at once: [name, pictures a second, the ground's end (Oval3D.set_ends turns it
## half round in the second and fourth quarters), m a knee may move in one picture over the clip's own].
const GROUNDS := [["first quarter", 60, 1.0, 0.05], ["second quarter", 60, -1.0, 0.05],
		["30 pictures a second", 30, -1.0, 0.08]]
## Seconds left out at the start: every man is put straight to his pace from a stand, and the quicker ones go through
## the slow gait on the way.
const START := 1.0
## Every man goes at this share of his pace for so long (s) first: a man at over 2.3 m/s at once turns side-on instead of
## backing off, one who builds up to it backs off. His first picture draws him TEMPO times as quick, so a quick one still
## starts side-on and keeps that for GAIT_HOLD: the build-up is longer than that.
const BUILD_UP := 0.9
const BUILD_FOR := 0.75
## The lines, m/s: straight back from the ball, towards it, and across it (each of these to his right and to his left).
## None on 0.6 (Oval3DAnim.WALK_FROM): there rounding picks whether he walks or stands and shuffles his feet.
const BACK := [0.65, 0.7, 0.9, 1.1, 1.3, 1.5, 1.8, 2.0, 2.2, 2.4, 2.5]
const FORWARD := [0.7, 1.1, 1.5, 2.0, 3.0, 5.0, 7.0, 9.0]
const ACROSS := [0.8, 1.1, 1.5, 1.9, 2.3, 2.8]
## At a jog and faster (m/s) his own knee goes up to 12 cm in a picture, and may go this much further over it (m).
const JOG := 4.0
const JOG_OVER := 0.01
## m: the furthest a knee may sit behind the line from hip to ankle (a foot turned out puts it a little behind).
const KNEE_BEHIND := 0.045
## m/s: the most a held foot slides, on average. Walking forward the clip's own stride slides 0.12 (22 Dec 2026).
const SLIDE := 0.1
const SLIDE_FORWARD := 0.15
## The least share of the pictures each foot is held on the turf: the plant is doing its work.
const HELD := 0.1
## Men sent back the way they came, each a picture later than the last so that every part of the stride is met: m/s, the
## picture the first one turns, and the pictures played. Each backs off for a tenth of a second on the way.
const TURN_PACE := 5.4
const TURN_AT := 60
const TURN_FRAMES := 170
## The most a knee may bend and straighten again (degrees, whichever is less) in one picture and the next, and the most
## a boot may move off his hip in one (m), as he turns.
const SNAP := 20.0
const BOOT_JUMP := 0.5
## Men running from the ball who pull up and come back at it, each a picture later than the last: m/s, how hard they pull
## up (m/s2) and the pictures played.
const PULL_PACE := 4.6
const PULL_UP := 9.0
const PULL_FRAMES := 180
## A boot is hung when it is this far off the turf (m) and no big joint of either leg turns this much (degrees) from one
## picture to the next; and the most pictures in a row it may be. The bought side-step hangs one for 11 at its own pace
## (1.0 m/s to his left; 10 at 1.2 to his right), so a man stepping through a dead stop does too (23 Dec 2026).
const HUNG_HIGH := 0.15
const HUNG_TURN := 4.0
const HUNG_FOR := 12
## Men who set off every way there is, half of them sent another way as they go, each a picture or two later than the
## last: the pictures played, the last picture one sets off in, and the pictures looked at once a start, a stop or a turn
## gives way to a gait (the ease between them is BLEND, 12).
const OFF_FRAMES := 330
const OFF_SPREAD := 9
const OFF_FOR := 18
## The furthest under the turf a boot may be in them (m).
const SUNK := 0.02
## Men standing and going every way as they are put somewhere else at once (m/s; the picture it happens in and the
## pictures played), and how much higher a boot may be than with no foot held, and further from its place (m).
const PUT_PACES := [0.0, 0.9, 1.5, 2.4, 5.0, 8.0]
const PUT_WAYS := [Vector2.UP, Vector2.DOWN, Vector2.RIGHT, Vector2.LEFT, Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]
const PUT_AT := 90
const PUT_FRAMES := 130
const PUT_UP := 0.25
const PUT_OFF := 0.8
const LEGS := [["thigh_l", "calf_l", "foot_l", "ball_l"], ["thigh_r", "calf_r", "foot_r", "ball_r"]]

var _checks := 0
var _failures: Array[String] = []
## The match behind the men, and its log of one kick.
var _res: Dictionary = {}
var _log: Array = []
## The men, token by token: {way, speed}.
var _men: Array = []
## The grounds: {name, rate, over, oval, director, last: his legs in the last picture, drawn: what was drawn of each man:
## {jump: the most a knee moved over the clip's own in a picture, behind: the furthest it sat behind the leg, slid: m the
## held feet moved, held: [pictures held, left and right]}}; and the clip alone for each number of pictures a second.
var _grounds: Array = []
var _clips: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_stage()
	await _play()
	_t("_test_the_game_s_own_clips_are_measured")
	_t("_test_each_man_goes_the_way_he_was_put")
	_t("_test_the_knee_does_not_jump")
	_t("_test_the_knee_stays_in_front_of_the_leg")
	_t("_test_a_held_foot_stays_put")
	_t("_test_both_feet_are_held_in_turn")
	await _t("_test_a_man_sent_back_does_not_jump")
	await _t("_test_a_man_pulling_up_does_not_hang_on_one_leg")
	await _t("_test_no_boot_sinks_as_a_man_comes_out_of_a_start_a_stop_or_a_turn")
	await _t("_test_a_man_put_somewhere_else_takes_his_feet_with_him", ["the ends change"])
	await _t("_test_a_man_put_somewhere_else_takes_his_feet_with_him", ["he runs on from the gate"])
	print(Ran.line("Foot plant", self))
	quit(0 if _failures.is_empty() else 1)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


func _stage() -> void:
	var gdb = root.get_node("GameDB")
	var squad = load("res://scripts/sim/Squad.gd")
	_res = load("res://scripts/sim/MatchSim.gd").new(squad.new("COL", gdb.club_list("COL"), true, "COL"),
			squad.new("CAR", gdb.club_list("CAR"), false, "CAR"), 31).result()
	var p: Dictionary = ((_res["roster"] as Array)[0] as Array)[0]
	_log = [{"kind": "kick", "side": 0, "num": int(p["num"]), "name": str(p["name"]), "id": str(p["id"]),
			"fp": 0.0, "q": 1, "min": 0, "text": ""}]
	_res["events"] = _log
	for speed in BACK:
		_men.append({"way": "back", "speed": speed})
	for speed in FORWARD:
		_men.append({"way": "forward", "speed": speed})
	for speed in ACROSS:
		_men.append({"way": "right", "speed": speed})
		_men.append({"way": "left", "speed": speed})
	for l in GROUNDS:
		_grounds.append(_ground(l[0], l[1], l[2], l[3]))
		if not _clips.has(l[1]):
			_clips[l[1]] = _ground("clip", l[1], 1.0, 0.0)
			# No legs to hold: the clip alone.
			_clips[l[1]]["oval"].anim._legs = []


## 36 men on a plain oval, the ball far off one end; the men with no line stand out of the way.
func _ground(name: String, rate: int, end: float, over: float) -> Dictionary:
	var director = load("res://scripts/ui/match/MatchDirector.gd").new()
	director.setup(_res, _log)
	var oval = load("res://scripts/ui/match/Oval3D.gd").new()
	oval.ground = ""
	root.add_child(oval)
	oval.build(director, "COL", "CAR")
	oval.set_process(false)
	oval.set_ends(end)
	director.ball["mode"] = "loose"
	director.ball["pos"] = Vector2(0.0, -190.0)
	director.ball["h"] = 0.0
	var drawn := []
	var k := {"back": 0, "forward": 0, "right": 0, "left": 0}
	for i in range(director.tokens.size()):
		if i >= _men.size():
			_put(director, i, Vector2(-70.0 + 6.0 * i, 70.0), Vector2.ZERO)
			continue
		var way := str(_men[i]["way"])
		var speed := float(_men[i]["speed"]) * BUILD_UP
		var n := int(k[way])
		k[way] = n + 1
		if way == "back":
			_put(director, i, Vector2(-72.0 + 8.0 * n, -20.0), Vector2.DOWN * speed)
		elif way == "forward":
			_put(director, i, Vector2(20.0 + 9.0 * n, 50.0), Vector2.UP * speed)
		else:
			var to := 1.0 if way == "right" else -1.0
			_put(director, i, Vector2(-60.0 * to, -60.0 - 6.0 * n), Vector2.RIGHT * to * speed)
		drawn.append({"jump": 0.0, "behind": -INF, "slid": 0.0, "held": [0, 0]})
	oval.sync(0.0)
	return {"name": name, "rate": rate, "over": over, "oval": oval, "director": director, "last": {}, "now": {}, "drawn": drawn}


func _put(director, i: int, at: Vector2, vel: Vector2) -> void:
	director.tokens[i]["pos"] = at
	director.tokens[i]["vel"] = vel


func _play() -> void:
	for f in range(FRAMES):
		await process_frame
		for g in _clips.values() + _grounds:
			if f == int(BUILD_FOR * int(g["rate"])):
				for i in range(_men.size()):
					g["director"].tokens[i]["vel"] = (g["director"].tokens[i]["vel"] as Vector2) / BUILD_UP
			_picture(g)
		for g in _grounds:
			if f < int(START * int(g["rate"])):
				continue
			for i in range(_men.size()):
				for side in range(2):
					_note(g, i, side)


## The ground's next picture, and every leg on it.
func _picture(g: Dictionary) -> void:
	var dt := 1.0 / int(g["rate"])
	for i in range(_men.size()):
		var vel: Vector2 = g["director"].tokens[i]["vel"]
		_put(g["director"], i, (g["director"].tokens[i]["pos"] as Vector2) + vel * dt, vel)
	g["oval"].sync(dt)
	g["last"] = g["now"]
	g["now"] = {}
	for i in range(_men.size()):
		for side in range(2):
			g["now"][_key(i, side)] = _leg(g["oval"], i, side)


func _key(i: int, side: int) -> int:
	return i * 2 + side


## One leg as drawn: where the knee is off the hip, how far behind the leg's line it is, the ball of the foot, and
## whether the foot is held (not on one of the shuffle steps of a man standing or creeping).
func _leg(oval, i: int, side: int) -> Dictionary:
	var skel: Skeleton3D = oval.players[i]["skel"]
	var at := []
	for bone in LEGS[side]:
		at.append((skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone))).origin)
	var line := ((at[2] as Vector3) - (at[0] as Vector3)).normalized()
	var knee: Vector3 = (at[1] as Vector3) - (at[0] as Vector3)
	var front := ((oval.players[i]["node"] as Node3D).global_basis * Vector3.BACK).normalized()
	var lock: Dictionary = oval.anim._feet[i][side]
	return {"joints": [0, 1].map(func(k: int) -> Quaternion: return skel.get_bone_pose_rotation(skel.find_bone(LEGS[side][k]))),
			"bend": rad_to_deg(knee.angle_to((at[2] as Vector3) - (at[1] as Vector3))),
			"boot": (at[3] as Vector3) - (at[0] as Vector3), "knee": knee, "behind": -(knee - line * knee.dot(line)).dot(front), "ball": at[3],
			"held": not lock.is_empty() and float(lock["w"]) >= 1.0 and float(lock["step"]) < 0.0}


func _note(g: Dictionary, i: int, side: int) -> void:
	var d: Dictionary = g["drawn"][i]
	var now: Dictionary = g["now"][_key(i, side)]
	var was: Dictionary = g["last"][_key(i, side)]
	var clip: Dictionary = _clips[g["rate"]]
	var own := (clip["now"][_key(i, side)]["knee"] as Vector3).distance_to(clip["last"][_key(i, side)]["knee"])
	d["jump"] = maxf(float(d["jump"]), (now["knee"] as Vector3).distance_to(was["knee"]) - own)
	d["behind"] = maxf(float(d["behind"]), float(now["behind"]))
	if now["held"] and was["held"]:
		var move: Vector3 = (now["ball"] as Vector3) - (was["ball"] as Vector3)
		d["slid"] = float(d["slid"]) + Vector2(move.x, move.z).length()
		d["held"][side] += 1


func _name(g: Dictionary, i: int) -> String:
	return "%s, %s at %.2f m/s" % [g["name"], _men[i]["way"], _men[i]["speed"]]


## Without the private clips imported the older ones play in their place, and every number here is of a walk the game
## does not have (docs/EPIC_ASSETS.md).
func _test_the_game_s_own_clips_are_measured() -> void:
	var path: String = load("res://scripts/ui/match/Oval3D.gd").MOBILITY_GLB
	_check(ResourceLoader.exists(path), "%s is not imported: run tools/epic_assets.sh fetch, then godot --import" % path)


## A man too quick for a side-step turns and jogs, and then nothing below is about stepping sideways.
func _test_each_man_goes_the_way_he_was_put() -> void:
	var ways: Dictionary = load("res://scripts/ui/match/Oval3DAnim.gd").GAIT_WAY
	var seen := {}
	for i in range(_men.size()):
		var clip := str((_grounds[0]["oval"].players[i]["anim"] as AnimationPlayer).current_animation)
		var way := str(_men[i]["way"])
		_check((float(ways.get(clip, 0.0)) == 0.0) == (way == "forward"), "%s: he is in the %s" % [_name(_grounds[0], i), clip])
		seen[clip] = true
		if way == "back":
			_check(clip.begins_with("back"), "%s: he is in the %s" % [_name(_grounds[0], i), clip])
		elif way != "forward":
			_check(clip.ends_with("_" + way[0]), "%s: he is in the %s" % [_name(_grounds[0], i), clip])
	for gait in ways:
		_check(seen.has(gait), "no man is in the %s, so nothing here is about it" % gait)


## The knee moves as the clip has it.
func _test_the_knee_does_not_jump() -> void:
	for g in _grounds:
		for i in range(_men.size()):
			var jump := float(g["drawn"][i]["jump"])
			var over := float(g["over"]) + (JOG_OVER if float(_men[i]["speed"]) > JOG else 0.0)
			_check(jump < over, "%s: a knee moved %.1f cm more than the clip's in one picture, over %.0f" % [
					_name(g, i), 100.0 * jump, 100.0 * over])


func _test_the_knee_stays_in_front_of_the_leg() -> void:
	for g in _grounds:
		for i in range(_men.size()):
			var behind := float(g["drawn"][i]["behind"])
			_check(behind < KNEE_BEHIND, "%s: a knee bent backwards, %.1f cm behind the leg" % [_name(g, i), 100.0 * behind])


func _test_a_held_foot_stays_put() -> void:
	for g in _grounds:
		for i in range(_men.size()):
			var held: Array = g["drawn"][i]["held"]
			var slide := float(g["drawn"][i]["slid"]) * int(g["rate"]) / maxi(int(held[0]) + int(held[1]), 1)
			var most := SLIDE_FORWARD if str(_men[i]["way"]) == "forward" else SLIDE
			_check(slide < most, "%s: a held foot slid at %.2f m/s, over %.2f" % [_name(g, i), slide, most])


func _test_both_feet_are_held_in_turn() -> void:
	for g in _grounds:
		for i in range(_men.size()):
			for side in range(2):
				var share := float(g["drawn"][i]["held"][side]) / (FRAMES - int(START * int(g["rate"])))
				_check(share > HELD, "%s: his %s foot is held in %.0f%% of the pictures, under %.0f" % [_name(g, i),
						["left", "right"][side], 100.0 * share, 100.0 * HELD])


## A gait that gives way to another before he has eased into it: he goes on from the pose he is drawn in. He went on from
## the gait he had hardly begun, and a boot jumped 72 cm in one picture, his leg pulled out straight after it (23 Dec
## 2026).
func _test_a_man_sent_back_does_not_jump() -> void:
	var men := _men
	_men = []
	var g := _ground("sent back", 60, 1.0, 0.0)
	var tokens: Array = g["director"].tokens
	var bends := []
	var boots := []
	for i in range(tokens.size()):
		_put(g["director"], i, Vector2(-54.0 + 3.0 * i, 0.0), Vector2(0.0, TURN_PACE))
		_men.append({"way": "sent back", "speed": TURN_PACE})
		bends.append([[], []])
		boots.append([[], []])
	g["oval"].sync(0.0)
	for f in range(TURN_FRAMES):
		await process_frame
		for i in range(tokens.size()):
			if f == TURN_AT + i:
				tokens[i]["vel"] = Vector2(0.0, -TURN_PACE)
		_picture(g)
		for i in range(tokens.size()):
			for side in range(2):
				var leg: Dictionary = g["now"][_key(i, side)]
				bends[i][side].append(leg["bend"])
				boots[i][side].append(leg["boot"])
	_check(tokens.size() == 36, "%d men are sent back, not 36" % tokens.size())
	for i in range(tokens.size()):
		var snap := 0.0
		var jump := 0.0
		for side in range(2):
			var bend: Array = bends[i][side]
			for f in range(TURN_AT + i, TURN_FRAMES - 1):
				var out := float(bend[f]) - float(bend[f - 1])
				var back := float(bend[f]) - float(bend[f + 1])
				if out * back > 0.0:
					snap = maxf(snap, minf(absf(out), absf(back)))
				jump = maxf(jump, (boots[i][side][f] as Vector3).distance_to(boots[i][side][f - 1]))
		_check(snap < SNAP, "man %d sent back: a knee went %.0f degrees and back in one picture, over %.0f" % [i, snap, SNAP])
		_check(jump < BOOT_JUMP, "man %d sent back: a boot moved %.0f cm off his hip in one picture, over %.0f" % [i,
				100.0 * jump, 100.0 * BOOT_JUMP])
	_men = men
	g["oval"].queue_free()


## Sent back at the ball as he runs from it, he goes side-on as he pulls up. Kept in the side-run down to a stand, it
## played at a third of its pace and he hung on one leg for 24 pictures, a boot cocked behind him (23 Dec 2026).
func _test_a_man_pulling_up_does_not_hang_on_one_leg() -> void:
	var men := _men
	_men = []
	var g := _ground("pulling up", 60, 1.0, 0.0)
	var tokens: Array = g["director"].tokens
	var run := []
	var most := []
	var side_on := 0
	for i in range(tokens.size()):
		_put(g["director"], i, Vector2(-54.0 + 3.0 * i, 0.0), Vector2(0.0, PULL_PACE))
		_men.append({"way": "pulling up", "speed": PULL_PACE})
		run.append(0)
		most.append(0)
	g["oval"].sync(0.0)
	for f in range(PULL_FRAMES):
		await process_frame
		for i in range(tokens.size()):
			if f >= TURN_AT + i:
				tokens[i]["vel"] = (tokens[i]["vel"] as Vector2).move_toward(Vector2(0.0, -PULL_PACE), PULL_UP / 60.0)
		_picture(g)
		for i in range(tokens.size()):
			if f < TURN_AT + i:
				continue
			side_on += int(str(g["oval"].players[i]["anim"].current_animation).begins_with("side_run"))
			run[i] = int(run[i]) + 1 if _hung(g, i) else 0
			most[i] = maxi(int(most[i]), int(run[i]))
	_check(tokens.size() == 36, "%d men pull up, not 36" % tokens.size())
	_check(side_on > 0, "no man pulling up went side-on, so the hang was not looked for")
	for i in range(tokens.size()):
		_check(int(most[i]) <= HUNG_FOR, "man %d pulling up hung on one leg for %d pictures, over %d" % [i, most[i], HUNG_FOR])
	_men = men
	g["oval"].queue_free()


## Part way from a start, a stop or a turn to the gait after it, a leg hangs straighter than in either and put his boot
## through the turf, up to 11 cm (23 Dec 2026).
func _test_no_boot_sinks_as_a_man_comes_out_of_a_start_a_stop_or_a_turn() -> void:
	var men := _men
	_men = []
	var g := _ground("setting off", 60, 1.0, 0.0)
	var oval = g["oval"]
	var motion = load("res://scripts/ui/match/MatchMotion.gd")
	var tempo := float(load("res://scripts/ui/match/MatchDirector.gd").TEMPO)
	var tokens: Array = g["director"].tokens
	g["director"].ball["pos"] = Vector2(0.0, 62.0)
	var since := []
	var low := []
	var looked := 0
	for i in range(tokens.size()):
		_put(g["director"], i, Vector2(-50.0 + 20.0 * (i % 6), -40.0 + 16.0 * floorf(i / 6.0)), Vector2.ZERO)
		motion.set_goal(tokens[i], tokens[i]["pos"], 0.0, true)
		since.append(OFF_FOR)
		low.append(0.0)
	for f in range(40):
		await process_frame
		oval.sync(1.0 / 60.0)
	for f in range(OFF_FRAMES):
		await process_frame
		for i in range(tokens.size()):
			var t: Dictionary = tokens[i]
			if f == i % OFF_SPREAD:
				var to := Vector2.from_angle(deg_to_rad(45.0 * (i % 8))) * (9.0 + 0.37 * i)
				motion.set_goal(t, (t["pos"] as Vector2) + to, [0.0, 0.5, 1.0][int(i / 8.0) % 3], true)
			if f == 70 + 2 * (i % 11) and i % 2 == 0 and (t["vel"] as Vector2).length() > 0.5:
				var on := (t["vel"] as Vector2).normalized().rotated([PI, PI / 2.0, -PI / 2.0][int(i / 2.0) % 3])
				motion.set_goal(t, (t["pos"] as Vector2) + on * (8.0 + 0.3 * i), 0.7, true)
			motion.step(t, tempo / 60.0)
		oval.sync(1.0 / 60.0)
		for i in range(tokens.size()):
			since[i] = 0 if not (tokens[i].get("move", {}) as Dictionary).is_empty() else int(since[i]) + 1
			if int(since[i]) == 0 or int(since[i]) >= OFF_FOR:
				continue
			looked += 1
			for side in range(2):
				var ball: Vector3 = _leg(oval, i, side)["ball"]
				var under := float(oval.anim.foot_floor(i, side)) * float(oval.players[i].get("leg", 1.0)) \
						- (ball.y - (oval.players[i]["node"] as Node3D).global_position.y)
				low[i] = maxf(float(low[i]), under)
	_check(tokens.size() == 36, "%d men set off, not 36" % tokens.size())
	_check(looked > 36 * OFF_FOR, "only %d pictures of men coming out of a start, a stop or a turn were looked at" % looked)
	for i in range(tokens.size()):
		_check(float(low[i]) < SUNK, "man %d setting off: a boot was %.1f cm under the turf, over %.1f" % [i, 100.0 * float(low[i]),
				100.0 * SUNK])
	_men = men
	oval.queue_free()


## The ground turns half round under the men as the ends change, and a man coming on is drawn at the gate from one picture
## to the next. A foot held where he had been pulled his leg out flat after it, the boot 97 cm up for 0.4 s (23 Dec 2026).
func _test_a_man_put_somewhere_else_takes_his_feet_with_him(how: String) -> void:
	var men := _men
	_men = []
	var g := _ground(how, 60, 1.0, 0.0)
	var clip := _ground("clip", 60, 1.0, 0.0)
	clip["oval"].anim._legs = []
	for i in range(g["director"].tokens.size()):
		_men.append({"way": how, "speed": PUT_PACES[i % 6]})
	for x in [g, clip]:
		for i in range(_men.size()):
			# Clear of the umpires, who are put on their spots as the ends change and move the men near them.
			_put(x["director"], i, Vector2(-54.0 + 3.0 * i, 25.0), (PUT_WAYS[int(i / 6.0)] as Vector2).normalized() * PUT_PACES[i % 6])
		x["oval"].sync(0.0)
	var up := []
	var off := []
	up.resize(_men.size())
	off.resize(_men.size())
	up.fill(0.0)
	off.fill(0.0)
	for f in range(PUT_FRAMES):
		await process_frame
		for x in [g, clip]:
			if f == PUT_AT and how == "the ends change":
				x["oval"].set_ends(-1.0)
			elif f == PUT_AT:
				for i in range(_men.size()):
					x["oval"].anim.run_on(i, x["oval"]._gate())
			_picture(x)
		if f < PUT_AT:
			continue
		for i in range(_men.size()):
			for side in range(2):
				# From his hip, the way he faces: he turns a little slower with a foot held.
				var a := _from_him(g, i, side)
				var b := _from_him(clip, i, side)
				up[i] = maxf(up[i], a.y - b.y)
				off[i] = maxf(off[i], Vector2(a.x - b.x, a.z - b.z).length())
	_check(_men.size() == 36, "%d men were put somewhere else, not 36" % _men.size())
	for i in range(_men.size()):
		var who := "%s: man %d, at %.1f m/s, has a boot" % [how, i, _men[i]["speed"]]
		_check(up[i] < PUT_UP, "%s %.0f cm up, over %.0f" % [who, 100.0 * up[i], 100.0 * PUT_UP])
		_check(off[i] < PUT_OFF, "%s %.0f cm from its place, over %.0f" % [who, 100.0 * off[i], 100.0 * PUT_OFF])
	print("%s: a boot at most %.0f cm up and %.0f cm from its place" % [how, 100.0 * up.max(), 100.0 * off.max()])
	for x in [g, clip]:
		x["oval"].queue_free()
	_men = men


func _from_him(g: Dictionary, i: int, side: int) -> Vector3:
	return (g["oval"].players[i]["node"] as Node3D).global_basis.inverse() * (g["now"][_key(i, side)]["boot"] as Vector3)


## Whether man i stands on one leg with the other boot in the air and neither leg going anywhere.
func _hung(g: Dictionary, i: int) -> bool:
	var high := 0.0
	var turn := 0.0
	for side in range(2):
		var now: Dictionary = g["now"][_key(i, side)]
		high = maxf(high, (now["ball"] as Vector3).y)
		for k in range(2):
			turn = maxf(turn, rad_to_deg((now["joints"][k] as Quaternion).angle_to(g["last"][_key(i, side)]["joints"][k])))
	return high > HUNG_HIGH and turn < HUNG_TURN
