extends SceneTree
## godot --headless --fixed-fps 60 --path . --script tests/run_foot_plant_tests.gd
## The foot plant of the 3D match (Oval3DAnim._plant and _reach) on men backing away from the ball, side-stepping
## and running at it, each alone on a set line (no match is played). Going backwards the swinging foot skims the
## turf: held as if planted, it was dragged along 45 cm in front of him and his knee folded backwards, 16 to 32 cm in
## one picture, once a stride (22 Dec 2026). What is drawn is measured: the knee, the side it bends to and the foot.
## Seeded by design: the match behind the 36 men is seed 31 and every line here is written out.

const Ran := preload("res://tests/functions_ran.gd")
const DT := 1.0 / 60.0
const FRAMES := 300
## Pictures left out at the start: every man is put straight to his pace from a stand.
const START := 30
## The lines, m/s: straight back from the ball, towards it, and across it.
const BACK := [0.7, 0.9, 1.1, 1.3, 1.5, 1.8, 2.0, 2.2, 2.4, 2.5]
const FORWARD := [1.5, 3.0, 5.0, 7.0]
const ACROSS := [0.8, 1.1, 1.5, 2.0]
## m: the most a knee moves about its hip in one picture backing off or side-stepping. The clips' own is 0.07.
const KNEE_STEP := 0.09
## m: the furthest a knee may sit behind the line from hip to ankle (a foot turned out puts it a little behind).
const KNEE_BEHIND := 0.03
## m/s: the most a held foot slides, on average.
const SLIDE := 0.1
## The least share of the pictures each foot is held on the turf: the plant is doing its work.
const HELD := 0.1
const LEGS := [["thigh_l", "calf_l", "foot_l", "ball_l"], ["thigh_r", "calf_r", "foot_r", "ball_r"]]

var _checks := 0
var _failures: Array[String] = []
var _oval
var _director
## The men, token by token: {way, speed}; and what was drawn of each: {knee: most it moved in a picture, behind: the
## furthest it sat behind the leg, slid: m the held feet moved, held: [pictures held, left and right]}.
var _men: Array = []
var _drawn: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_stage()
	await _play()
	_t("_test_the_knee_does_not_jump")
	_t("_test_the_knee_stays_in_front_of_the_leg")
	_t("_test_a_held_foot_stays_put")
	_t("_test_both_feet_are_held_in_turn")
	print(Ran.line("Foot plant", self))
	quit(0 if _failures.is_empty() else 1)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## 36 men on a plain oval, the ball far off one end; the men with no line stand out of the way.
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
	_director.ball["pos"] = Vector2(0.0, -190.0)
	_director.ball["h"] = 0.0
	for k in range(BACK.size()):
		_line("back", BACK[k], Vector2(-72.0 + 9.0 * k, -20.0), Vector2.DOWN)
	for k in range(FORWARD.size()):
		_line("forward", FORWARD[k], Vector2(20.0 + 9.0 * k, 50.0), Vector2.UP)
	for k in range(ACROSS.size()):
		_line("across", ACROSS[k], Vector2(-60.0, -60.0 - 6.0 * k), Vector2.RIGHT)
	for i in range(_men.size(), _director.tokens.size()):
		_put(i, Vector2(-70.0 + 6.0 * i, 70.0), Vector2.ZERO)


## The next man goes from `at` along `way` at `speed` m/s.
func _line(name: String, speed: float, at: Vector2, way: Vector2) -> void:
	_put(_men.size(), at, way * speed)
	_men.append({"way": name, "speed": speed})
	_drawn.append({"knee": 0.0, "behind": -INF, "slid": 0.0, "held": [0, 0]})


func _put(i: int, at: Vector2, vel: Vector2) -> void:
	_director.tokens[i]["pos"] = at
	_director.tokens[i]["vel"] = vel


func _play() -> void:
	var last := {}
	_oval.sync(0.0)
	for f in range(FRAMES):
		await process_frame
		for i in range(_men.size()):
			var vel: Vector2 = _director.tokens[i]["vel"]
			_put(i, (_director.tokens[i]["pos"] as Vector2) + vel * DT, vel)
		_oval.sync(DT)
		for i in range(_men.size()):
			for side in range(2):
				var now := _leg(i, side)
				if f >= START:
					_note(_drawn[i], side, now, last["%d %d" % [i, side]])
				last["%d %d" % [i, side]] = now


## One leg as drawn: where the knee is off the hip, how far behind the leg's line it is, the ball of the foot, and
## whether the foot is held.
func _leg(i: int, side: int) -> Dictionary:
	var skel: Skeleton3D = _oval.players[i]["skel"]
	var at := []
	for bone in LEGS[side]:
		at.append((skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone))).origin)
	var line := ((at[2] as Vector3) - (at[0] as Vector3)).normalized()
	var knee: Vector3 = (at[1] as Vector3) - (at[0] as Vector3)
	var front := Vector3.BACK.rotated(Vector3.UP, (_oval.players[i]["node"] as Node3D).rotation.y)
	var lock: Dictionary = _oval.anim._feet[i][side]
	return {"knee": knee, "behind": -(knee - line * knee.dot(line)).dot(front), "ball": at[3],
			"held": not lock.is_empty() and float(lock["w"]) >= 1.0}


func _note(d: Dictionary, side: int, now: Dictionary, was: Dictionary) -> void:
	d["knee"] = maxf(float(d["knee"]), (now["knee"] as Vector3).distance_to(was["knee"]))
	d["behind"] = maxf(float(d["behind"]), float(now["behind"]))
	if now["held"] and was["held"]:
		var move: Vector3 = (now["ball"] as Vector3) - (was["ball"] as Vector3)
		d["slid"] = float(d["slid"]) + Vector2(move.x, move.z).length()
		d["held"][side] += 1


func _name(i: int) -> String:
	return "%s at %.1f m/s" % [_men[i]["way"], _men[i]["speed"]]


## Backing off and side-stepping (the run's own knee lifts further than KNEE_STEP in a picture).
func _test_the_knee_does_not_jump() -> void:
	for i in range(_men.size()):
		if str(_men[i]["way"]) != "forward":
			_check(float(_drawn[i]["knee"]) < KNEE_STEP, "%s: a knee moved %.1f cm in one picture, over %.0f" % [
					_name(i), 100.0 * float(_drawn[i]["knee"]), 100.0 * KNEE_STEP])


func _test_the_knee_stays_in_front_of_the_leg() -> void:
	for i in range(_men.size()):
		_check(float(_drawn[i]["behind"]) < KNEE_BEHIND, "%s: a knee bent backwards, %.1f cm behind the leg" % [
				_name(i), 100.0 * float(_drawn[i]["behind"])])


func _test_a_held_foot_stays_put() -> void:
	for i in range(_men.size()):
		var held: Array = _drawn[i]["held"]
		var slide := float(_drawn[i]["slid"]) / (maxi(int(held[0]) + int(held[1]), 1) * DT)
		_check(slide < SLIDE, "%s: a held foot slid at %.2f m/s, over %.2f" % [_name(i), slide, SLIDE])


func _test_both_feet_are_held_in_turn() -> void:
	for i in range(_men.size()):
		for side in range(2):
			var share := float(_drawn[i]["held"][side]) / (FRAMES - START)
			_check(share > HELD, "%s: his %s foot is held in %.0f%% of the pictures, under %.0f" % [_name(i),
					["left", "right"][side], 100.0 * share, 100.0 * HELD])
