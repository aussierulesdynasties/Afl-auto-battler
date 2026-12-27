extends SceneTree
## godot --headless --path . --script tests/run_loop_clips_tests.gd
## The loops a man walks, jogs, sprints, backs off and side-steps on in the 3D match, as he is given them
## (Oval3D._loop_anims): each closes on itself, so nothing jumps as it comes round, and neither boot is ever thrown
## across in one picture. Our conversion once pinned the swinging boot of a walk and held each loop's first pose, and a
## man backing off had a boot jump 0.6 m once a stride, while the bought clips were clean (23 Dec 2026,
## tools/oval3d/gaits/footlock.py).
## And each has every key its file has: Godot leaves some out as it imports a clip unless the file's .import says not to.
## Seeded by design: the clips are read off the files and nothing random runs.

const Ran := preload("res://tests/functions_ran.gd")
const RATE := 60.0
## The bones read: the hips, then each boot's ankle and the ball of its foot, which swings further.
const BONES := ["pelvis", "foot_l", "foot_r", "ball_l", "ball_r"]
const BOOTS := 4
## The standing loop: he hardly moves, so a held picture is no fault.
const STAND := "idle"
## m: the most any bone may be out where a loop meets its own start.
const CLOSED := 0.002
## A boot's biggest move in one picture against its biggest inside the loop: over the join, no more than this many times it.
const JOIN := 1.15
## m/s: the most a boot's speed against the hips may change from one picture to the next, for each m/s of the loop's own pace.
const KICK := 1.0
## m/s: and never held under this, for the slow walks.
const KICK_LEAST := 2.5
## A boot is planted while the ball of its foot is within DOWN (m) of its lowest and goes back with the turf to within WITH
## (m/s). Between two planted pictures no more than GAP pictures apart it must be planted all the way: it can't have stepped.
const DOWN := 0.02
const WITH := 0.5
const GAP := 6

var _checks := 0
var _failures: Array[String] = []
## Each loop: {length, gap: m its end is off its start, steps: the boots' moves (BONES after the hips) picture by picture, once round
## and on over the join, pace: m/s its low boots go back at, slips: [left, right] the furthest a planted boot leaves the turf's
## speed for a few pictures in the middle of its step, m/s, planted: [left, right] pictures planted, keys: the fewest any of its
## tracks has}.
var _loops: Dictionary = {}
## The fewest keys any track of the sprint as filmed has in the game; 0 when it is missing or would loop.
var _once_keys := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_read()
	_t("_test_every_loop_is_there")
	_t("_test_no_key_is_lost_on_the_way_in")
	_t("_test_each_loop_closes_on_itself")
	_t("_test_nothing_jumps_as_it_comes_round")
	_t("_test_no_boot_is_thrown")
	_t("_test_a_planted_boot_does_not_jerk")
	_t("_test_no_picture_is_held")
	print(Ran.line("Loop clips", self))
	quit(0 if _failures.is_empty() else 1)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


func _names() -> Array:
	return ["jog", STAND, "sprint", "sprint_flat_out_stride"] + Array(load("res://scripts/ui/match/ClipLimits.gd").GAITS)


func _read() -> void:
	var o3 = load("res://scripts/ui/match/Oval3D.gd")
	var man: Node3D = (load(o3.PLAYER_GLB) as PackedScene).instantiate()
	root.add_child(man)
	var skel: Skeleton3D = man.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = man.find_children("*", "AnimationPlayer", true, false)[0]
	var given: Dictionary = o3._loop_anims(ap.get_node(ap.root_node).get_path_to(skel))
	var once: Animation = given.get(o3.FILM_RUN)
	if once != null and once.loop_mode == Animation.LOOP_NONE:
		_once_keys = range(once.get_track_count()).map(func(t: int) -> int: return once.track_get_key_count(t)).min()
	var lib := AnimationLibrary.new()
	for n: String in _names():
		if given.has(n):
			lib.add_animation(n, given[n])
	ap.add_animation_library("loops", lib)
	for n: String in lib.get_animation_list():
		_loops[n] = _measure(ap, skel, "loops/" + n)
		var a := lib.get_animation(n)
		_loops[n]["keys"] = range(a.get_track_count()).map(func(t: int) -> int: return a.track_get_key_count(t)).min()


func _pose(ap: AnimationPlayer, skel: Skeleton3D, at: float) -> Array:
	ap.seek(at, true)
	return BONES.map(func(b): return (skel.global_transform * skel.get_bone_global_pose(skel.find_bone(b))).origin)


func _measure(ap: AnimationPlayer, skel: Skeleton3D, clip: String) -> Dictionary:
	ap.play(clip)
	var length := ap.current_animation_length
	var first := _pose(ap, skel, 0.0)
	# The very end: a hair short of it, as a loop asked for its end gives its start.
	var last := _pose(ap, skel, length - 0.00001)
	var gap := 0.0
	for i in range(BONES.size()):
		gap = maxf(gap, (first[i] as Vector3).distance_to(last[i]))
	var n := roundi(length * RATE)
	var poses := []
	for k in range(n + 3):
		poses.append(_pose(ap, skel, fmod(k / RATE, length)))
	var steps := []
	var low := [INF, INF, INF, INF]
	for k in range(n):
		for f in range(BOOTS):
			low[f] = minf(low[f], (poses[k][f + 1] as Vector3).y)
	var back := []
	for k in range(n + 2):
		var row := []
		for f in range(BOOTS):
			var a: Vector3 = (poses[k][f + 1] as Vector3) - poses[k][0]
			var b: Vector3 = (poses[k + 1][f + 1] as Vector3) - poses[k + 1][0]
			row.append(b - a)
			var over: Vector3 = (poses[k + 1][f + 1] as Vector3) - poses[k][f + 1]
			if f >= 2 and k < n - 1 and (poses[k][f + 1] as Vector3).y < low[f] + DOWN:
				back.append(Vector2(over.x, over.z).length() * RATE)
		steps.append(row)
	back.sort()
	@warning_ignore("integer_division")
	var pace := float(back[back.size() / 2]) if not back.is_empty() else 0.0
	var out := {"length": length, "gap": gap, "n": n, "steps": steps, "pace": pace, "slips": [], "planted": []}
	var turf := _turf(poses, n, low)
	for f in [3, 4]:
		var off := []
		for k in range(n):
			var over: Vector3 = ((poses[k + 1][f] as Vector3) - poses[k][f]) * RATE
			off.append(Vector2(over.x, over.z).distance_to(turf) if (poses[k][f] as Vector3).y < float(low[f - 1]) + DOWN else INF)
		out["planted"].append(n - off.count(INF))
		out["slips"].append(_slip(off, poses, f, turf))
	return out


## The way and speed the turf goes back under him: the middle of the low boots'.
func _turf(poses: Array, n: int, low: Array) -> Vector2:
	var x := []
	var z := []
	for k in range(n - 1):
		for f in [3, 4]:
			if (poses[k][f] as Vector3).y < float(low[f - 1]) + DOWN:
				var over: Vector3 = ((poses[k + 1][f] as Vector3) - poses[k][f]) * RATE
				x.append(over.x)
				z.append(over.z)
	x.sort()
	z.sort()
	@warning_ignore("integer_division")
	return Vector2(x[x.size() / 2], z[z.size() / 2])


## The furthest boot f leaves the turf's speed between two pictures it is planted in, no more than GAP apart, round the loop.
## off: picture by picture, how far its speed is off the turf's (INF: not low).
func _slip(off: Array, poses: Array, f: int, turf: Vector2) -> float:
	var n := off.size()
	var worst := 0.0
	for k in range(n):
		if float(off[k]) >= WITH:
			continue
		for gap in range(2, GAP + 2):
			if float(off[(k + gap) % n]) < WITH:
				for j in range(k + 1, k + gap):
					var at := j % n
					var over: Vector3 = ((poses[at + 1][f] as Vector3) - poses[at][f]) * RATE
					worst = maxf(worst, Vector2(over.x, over.z).distance_to(turf))
				break
	return worst


## The biggest a boot moves in one picture: inside the loop, or over the join (the picture that ends on its start and the next).
func _most(l: Dictionary, join: bool) -> float:
	var most := 0.0
	for k in range((l["steps"] as Array).size()):
		var over := k >= int(l["n"]) - 1
		if over == join:
			for f in range(BOOTS):
				most = maxf(most, (l["steps"][k][f] as Vector3).length())
	return most


func _test_every_loop_is_there() -> void:
	for n: String in _names():
		_check(_loops.has(n), "%s is missing: run tools/epic_assets.sh fetch, then godot --import" % n)


## Left to itself the import thinned the bought clips, and read the sprint at half its rate: a boot was up to 2.5 cm off
## (23 Dec 2026). `optimizer/enabled` false and `animation/fps` in the three files' .import keep every key.
func _test_no_key_is_lost_on_the_way_in() -> void:
	var o3 = load("res://scripts/ui/match/Oval3D.gd")
	var file := _file_keys(o3.MOBILITY_GLB)
	file.merge(_file_keys(o3.SPRINT_GLB))
	file.merge(_file_keys(o3.FILM_RUN_GLB))
	_check(file.has(o3.FILM_RUN) and _once_keys == int(file[o3.FILM_RUN]), "%s: a bone has %d keys in the game, the clip's file has %d" % [o3.FILM_RUN, _once_keys, file.get(o3.FILM_RUN, 0)])
	for n: String in _names():
		_check(file.has(n) and _loops.has(n) and int(_loops[n]["keys"]) >= int(file[n]),
				"%s: a bone has %d keys in the game, the clip's file has %d" % [n, _loops.get(n, {}).get("keys", 0), file.get(n, 0)])


## Each clip in a .glb, and the keys its fullest track has.
func _file_keys(path: String) -> Dictionary:
	var out := {}
	var b := FileAccess.get_file_as_bytes(path)
	if b.size() < 20:
		return out
	var gltf: Dictionary = JSON.parse_string(b.slice(20, 20 + b.decode_u32(12)).get_string_from_utf8())
	for a: Dictionary in gltf["animations"]:
		var most := 0
		for s: Dictionary in a["samplers"]:
			most = maxi(most, int(gltf["accessors"][int(s["input"])]["count"]))
		out[str(a["name"])] = most
	return out


func _test_each_loop_closes_on_itself() -> void:
	for n: String in _loops:
		var gap := float(_loops[n]["gap"])
		_check(gap < CLOSED, "%s ends %.1f cm off where it starts" % [n, 100.0 * gap])


func _test_nothing_jumps_as_it_comes_round() -> void:
	for n: String in _loops:
		var over := _most(_loops[n], true)
		var inside := _most(_loops[n], false)
		_check(over <= inside * JOIN + 0.001, "%s: a boot moves %.1f cm in the picture where it comes round, %.1f at most in any other" % [
				n, 100.0 * over, 100.0 * inside])


func _test_no_boot_is_thrown() -> void:
	for n: String in _loops:
		var l: Dictionary = _loops[n]
		var steps: Array = l["steps"]
		var most := 0.0
		for k in range(steps.size() - 1):
			for f in range(BOOTS):
				most = maxf(most, ((steps[k + 1][f] as Vector3) - steps[k][f]).length() * RATE)
		var limit := maxf(KICK_LEAST, KICK * float(l["pace"]))
		_check(most < limit, "%s: a boot's speed changes by %.1f m/s in one picture, over %.1f" % [n, most, limit])


func _test_a_planted_boot_does_not_jerk() -> void:
	for n: String in _loops:
		for f in range(2):
			var side: String = ["left", "right"][f]
			_check(int(_loops[n]["planted"][f]) > 2, "%s: the %s boot is never on the turf" % [n, side])
			var slip := float(_loops[n]["slips"][f])
			_check(slip < WITH * 1.5, "%s: the %s boot jerks %.2f m/s off the turf in the middle of its planted step" % [n, side, slip])


func _test_no_picture_is_held() -> void:
	for n: String in _loops:
		if n == STAND:
			continue
		var held := 0
		for row: Array in _loops[n]["steps"]:
			held += 1 if row.all(func(m: Vector3) -> bool: return m.length() < 0.0002) else 0
		_check(held == 0, "%s: both boots are still against his hips in %d pictures" % [n, held])
