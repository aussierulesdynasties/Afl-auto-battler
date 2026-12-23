extends SceneTree
## godot --headless --path . --script tests/run_set_off_tests.gd
## How every man on the ground sets off, turns and stops (MatchMotion's one-off moves, drawn by Oval3DAnim): 36 men with
## no ball near them, each off his own way, turned right round, run back and stopped. As a running start ended the
## whole man was thrown 32 to 40 cm back in one picture, and a boot he had down slid 37 cm (2026-12-23).
## Seeded by design: nobody plays here, the men are moved by set_goal alone.

const Ran := preload("res://tests/functions_ran.gd")
const DT := 1.0 / 60.0
const TURF := 0.035    # m: a boot whose ball is under this is on the turf

var _checks := 0
var _failures: Array[String] = []
var _here := false      # the private clips are on this machine
var _men: Array = []    # a picture each: 36 of [the move he is in, hips, left boot, right boot]
var _moved: Array = []  # the same, from the picture all 36 are put somewhere else in one go


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_here = not load("res://scripts/ui/match/MatchMotion.gd").moves().is_empty()
	if _here:
		await _play()
	else:
		print("SKIP: the players' starts, turns and stops are not on this machine (tools/epic_assets.sh fetch)")
	_t("_test_a_start_keeps_its_pace")
	_t("_test_he_leaves_it_at_its_speed")
	_t("_test_nobody_is_thrown_back")
	_t("_test_boots_stay_down")
	_t("_test_boots_go_with_him")
	print(Ran.line("Set off", self))
	quit(0 if _failures.is_empty() else 1)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(what)
		print("FAIL ", what)


## Every start's ground path runs to its last frame at the pace he has built: all 18 fell to half of it over the last
## four, up to 0.45 m behind his body (tools/oval3d/gaits/retarget_bvh.py).
func _test_a_start_keeps_its_pace() -> void:
	if not _here:
		_check(true, "skipped")
		return
	var moves: Dictionary = load("res://scripts/ui/match/MatchMotion.gd").moves()
	var starts := moves.keys().filter(func(n): return str(n).begins_with("start_"))
	_check(starts.size() == 18, "All 18 starts are there (%d)" % starts.size())
	for name in starts:
		var pts: PackedVector3Array = moves[name]["pts"]
		var n := pts.size()
		var built := Vector2(pts[n - 5].x - pts[n - 7].x, pts[n - 5].y - pts[n - 7].y).length() / 2.0
		var last := Vector2(pts[n - 1].x - pts[n - 5].x, pts[n - 1].y - pts[n - 5].y).length() / 4.0
		_check(last > 0.9 * built, "%s ends at the pace it has built (%.2f of it)" % [name, last / built])


## He runs out of every start at the speed the clip has built (one stride before its end), whatever the way he set off:
## MatchMotion takes it from the path's last 0.1 s, so a path that slowed there sent him off at half of it.
func _test_he_leaves_it_at_its_speed() -> void:
	if not _here:
		_check(true, "skipped")
		return
	var Motion = load("res://scripts/ui/match/MatchMotion.gd")
	var step: float = DT * float(load("res://scripts/ui/match/MatchDirector.gd").TEMPO)
	var moves: Dictionary = Motion.moves()
	var tried := 0
	for name in moves:
		if not str(name).begins_with("start_"):
			continue
		tried += 1
		var t: Dictionary = Motion.make_token(Vector2.ZERO, 8.5, 0.0)
		Motion.set_goal(t, Vector2(40.0, 0.0), 0.5, true)
		t["move"] = {"name": name, "c": 0.0, "h": Vector2.RIGHT, "rate": 1.0, "goal": t["goal"]}
		var steps := 0
		while t.has("move") and steps < 400:
			Motion.step(t, step)
			steps += 1
		var pts: PackedVector3Array = moves[name]["pts"]
		var n := pts.size()
		var built := Vector2(pts[n - 5].x - pts[n - 8].x, pts[n - 5].y - pts[n - 8].y).length() * float(moves[name]["fps"]) / 3.0
		var speed := (t["vel"] as Vector2).length()
		_check(absf(speed / built - 1.0) < 0.15, "%s: he leaves it at %.1f m/s, the clip has built %.1f" % [name, speed, built])
	_check(tried == 18, "All 18 starts tried (%d)" % tried)


## The 36 men through it, one picture a step.
func _play() -> void:
	var Motion = load("res://scripts/ui/match/MatchMotion.gd")
	var Director = load("res://scripts/ui/match/MatchDirector.gd")
	var gdb = root.get_node("GameDB")
	var squad = load("res://scripts/sim/Squad.gd")
	var res: Dictionary = load("res://scripts/sim/MatchSim.gd").new(squad.new("COL", gdb.club_list("COL"), true, "COL"),
			squad.new("CAR", gdb.club_list("CAR"), false, "CAR"), 31).result()
	var p: Dictionary = ((res["roster"] as Array)[0] as Array)[0]
	var log := [{"kind": "kick", "side": 0, "num": int(p["num"]), "name": str(p["name"]), "id": str(p["id"]), "fp": 0.0, "q": 1,
			"min": 0, "text": ""}]
	res["events"] = log
	var d = Director.new()
	d.setup(res, log)
	var oval = load("res://scripts/ui/match/Oval3D.gd").new()
	oval.ground = ""
	root.add_child(oval)
	oval.build(d, "COL", "CAR")
	oval.set_process(false)
	d.ball["mode"] = "loose"    # far off: they face it before they set off, every one of them another way round
	d.ball["pos"] = Vector2(0.0, -190.0)
	d.ball["h"] = 0.0
	var homes := PackedVector2Array()
	var ways := PackedVector2Array()
	for i in 36:
		homes.append(Vector2(-60.0 + 24.0 * (i % 6), -45.0 + 18.0 * floorf(i / 6.0)))
		ways.append(Vector2.UP.rotated(TAU * i / 18.0 + 0.05))
		d.tokens[i]["pos"] = homes[i]
		d.tokens[i]["vel"] = Vector2.ZERO
		Motion.set_goal(d.tokens[i], homes[i], 0.0, true)
	oval.sync(0.0)
	for f in roundi(9.0 / DT):
		await process_frame    # the bodies' contact runs in the physics tick, one to a step as in a match
		var at := f * DT
		for i in 36:
			if at >= 0.7:
				# Off he goes, then back past where he began, and he stops there.
				Motion.set_goal(d.tokens[i], homes[i] + ways[i] * (30.0 if at < 2.9 else 0.0), 0.9 if i < 18 else 0.25, true)
			Motion.step(d.tokens[i], DT * Director.TEMPO)
		oval.sync(DT)
		_men.append(_picture(d, oval))
	for i in 36:
		# Each is put on another spot, 40 m off. (The ends changing turns the whole ground instead: not covered here.)
		d.tokens[i]["pos"] = homes[i] + ways[i] * 40.0
		d.tokens[i]["vel"] = Vector2.ZERO
		Motion.set_goal(d.tokens[i], d.tokens[i]["pos"], 0.0, true)
	for f in 30:
		await process_frame
		oval.sync(DT)
		_moved.append(_picture(d, oval))
	oval.queue_free()


## Where all 36 are drawn: [the move he is in, hips, left boot, right boot] each.
func _picture(d, oval) -> Array:
	var row := []
	for i in 36:
		var skel: Skeleton3D = oval.players[i]["skel"]
		var man := [str((d.tokens[i].get("move", {}) as Dictionary).get("name", ""))]
		for bone in ["pelvis", "ball_l", "ball_r"]:
			man.append(skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone)).origin)
		row.append(man)
	return row


## Every picture in which a man's move has just ended: [the move's name, the picture, the man].
func _ends(kind: String) -> Array:
	var out := []
	for f in range(6, _men.size() - 6):
		for i in 36:
			if str(_men[f - 1][i][0]).begins_with(kind) and _men[f][i][0] == "":
				out.append([str(_men[f - 1][i][0]), f, i])
	return out


func _over_ground(from: Vector3, to: Vector3) -> Vector2:
	return Vector2(to.x - from.x, to.z - from.z)


## As a start ends he goes on the way he was running, at no less than half the pace of the picture before.
func _test_nobody_is_thrown_back() -> void:
	if not _here:
		_check(true, "skipped")
		return
	var worst := {}
	for e in _ends("start_run"):
		var f: int = e[1]
		var i: int = e[2]
		var before := _over_ground(_men[f - 2][i][1], _men[f - 1][i][1])
		var share := _over_ground(_men[f - 1][i][1], _men[f][i][1]).dot(before) / maxf(before.length_squared(), 0.0001)
		worst[e[0]] = minf(share, float(worst.get(e[0], INF)))
	_check(worst.size() == 9, "Men set off at a run in all 9 directions (%d)" % worst.size())
	for name in worst:
		_check(worst[name] > 0.5, "Nobody is thrown back as %s ends (%.2f of the step before it)" % [name, worst[name]])


## A boot he has down as the move ends stays down where it is while the run or stand takes over.
func _test_boots_stay_down() -> void:
	if not _here:
		_check(true, "skipped")
		return
	for kind in ["start_", "turn_", "stop_"]:
		var ends := _ends(kind)
		var worst := 0.0
		for e in ends:
			for f in range(int(e[1]), int(e[1]) + 6):
				for foot in [2, 3]:
					var was: Vector3 = _men[f - 1][e[2]][foot]
					var now: Vector3 = _men[f][e[2]][foot]
					if maxf(was.y, now.y) < TURF:
						worst = maxf(worst, _over_ground(was, now).length())
		_check(ends.size() > 20, "Enough men come out of a %s*: %d" % [kind, ends.size()])
		_check(worst < 0.05, "No boot he has down slides as a %s* ends (%.3f m in one picture at most)" % [kind, worst])


## A man put somewhere else in one go takes his boots with him: one held down where he was pulled his leg out
## straight towards it, and he sat in the air with both legs out for ten pictures (2026-12-23).
func _test_boots_go_with_him() -> void:
	if not _here:
		_check(true, "skipped")
		return
	_check(_moved.size() == 30, "All 36 are put somewhere else and drawn there (%d pictures)" % _moved.size())
	var worst := 0.0
	var high := 0.0
	for row in _moved:
		for man in row:
			for foot in [2, 3]:
				worst = maxf(worst, _over_ground(man[1], man[foot]).length())
				high = maxf(high, (man[foot] as Vector3).y)
	_check(worst < 0.5, "Every boot is under him from the first picture (%.2f m from his hips at most)" % worst)
	_check(high < 0.25, "No boot hangs in the air (%.2f m up at most)" % high)
