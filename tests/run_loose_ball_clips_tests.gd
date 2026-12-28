extends SceneTree
## godot --headless --path . --script tests/run_loose_ball_clips_tests.gd
## The loose-ball moments read off footage (assets/oval3d/loose_ball_clips.json, Oval3D.LOOSE_BALL_GLB): every man's clip
## is on every player as it is in the file, every key of it (Godot's import thins clips out unless the file's .import says
## not to), men in one moment are on one clock, and the ball is where the hands are: in them from the second the entry
## gives, but for the time a fumble or a drop has it loose, on the fingers that tap or smother it, and on the boot that
## kicks it. A man who only watches has no ball in his entry. Nothing in a match plays them yet.
## Seeded by design: the teams are made on a fixed seed and nothing random runs after that.

const ENTRIES := "res://assets/oval3d/loose_ball_clips.json"
const MAN := 4
const OFF := 0.001                      # m: the furthest a joint may be from where the file itself has it
const PALM := 0.2                       # m: the furthest the middle of a held ball is from the wrist that holds it
## A ball taken by its end, fingers on it, is further from the wrist: these clips alone, and no further than this (m).
## (The break-out: two pictures, 0.208 and 0.211 m, as the director approved it, 27 Dec 2026.)
const BY_THE_END := {"loose_ball_snap_01": 0.22, "loose_ball_break_out_01": 0.212}
const TIP := 0.035                      # m: the furthest the skin of a held ball is from the hand's nearest joint
const HANDS_APART := 0.03               # m: the most the two hands may disagree on where the ball is
const BALL_STEP := 0.35                 # m a key: the most a ball in a running man's hands goes
const FINGERS := 0.17                   # m: from the middle of a ball to the last joint of a finger that taps it
const BOOT := 0.17                      # m: from the middle of a kicked ball to the line from ankle to toes
const TOES := 0.07                      # m: how far the toes of the boot reach past their joint
## Heights and weights the hold is tried at (cm, kg): the body as it is, a small forward, a ruckman.
const SIZES := [[], [171, 67], [201, 103]]

var _checks := 0
var _failures: Array[String] = []
var _oval
var _d
var _build
var _entries := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var gdb = root.get_node("GameDB")
	var squad = load("res://scripts/sim/Squad.gd")
	var res: Dictionary = load("res://scripts/sim/MatchSim.gd").new(squad.new("GCS", gdb.club_list("GCS"), true, "GCS"),
			squad.new("NTH", gdb.club_list("NTH"), false, "NTH"), 31).result()
	_d = load("res://scripts/ui/match/MatchDirector.gd").new()
	_d.setup(res, res["events"])
	_oval = load("res://scripts/ui/match/Oval3D.gd").new()
	root.add_child(_oval)
	_oval.build(_d, "GCS", "NTH")
	_oval.set_process(false)
	_build = load("res://scripts/ui/match/Oval3DBuild.gd")
	_entries = (load(ENTRIES) as JSON).data
	_t("_test_the_entries_and_the_files")
	for name: String in _entries:
		_t("_test_as_filmed", [name])
		var e: Dictionary = _entries[name]
		if e.has("touch") or (e.get("ball", {}) as Dictionary).has("hands"):
			_t("_test_the_ball_is_where_the_hands_are", [name])
		if (_entries[name] as Dictionary).has("kick"):
			_t("_test_the_ball_is_on_the_boot_that_kicks_it", [name])
	print(Ran.line("Loose-ball clips", self))
	quit(0 if _failures.is_empty() else 1)


## False, said out loud and counted as the check it stands for, where the private file is not on this machine.
func _has(name: String) -> bool:
	if (_oval.players[0]["anim"] as AnimationPlayer).has_animation((_entries[name]["men"] as Dictionary).keys()[0]):
		return true
	print("SKIP: the private clips of %s are not on this machine (docs/EPIC_ASSETS.md)" % name)
	_checks += 1
	return false


## Every clip that is loaded has its entry, and each entry says what whoever plays it needs, in the order it happens.
func _test_the_entries_and_the_files() -> void:
	var clips := []
	for file: String in _oval.LOOSE_BALL_GLB:
		clips.append_array(_oval.LOOSE_BALL_GLB[file])
		_check(FileAccess.get_file_as_string(file + ".import").contains("\"optimizer/enabled\": false"),
				"%s.import: \"optimizer/enabled\" is false, or Godot drops keys as it imports the clip" % file)
	var named := []
	for name: String in _entries:
		var e: Dictionary = _entries[name]
		named.append_array((e["men"] as Dictionary).keys())
		var at := 0.0
		for moment in e["moments"]:
			_check(float(e["moments"][moment]) > at, "%s: %s comes after what is before it" % [name, moment])
			at = float(e["moments"][moment])
		_check(at < float(e["length_s"]), "%s: all of it is over before the clip is" % name)
		if not e.has("ball"):
			_check(not (e.has("comes") or e.has("leaves") or e.has("touch") or e.has("kick")), "%s: with no ball, nothing about one" % name)
			continue
		var b: Dictionary = e["ball"]
		var keys := roundi(float(e["length_s"]) * float(b["hz"])) + 1
		var seen := _first(b)
		_check((b["path"] as Array).size() == keys - seen, "%s: the ball has a place at every key from the first that shows it (%d of %d)" % [name, keys - seen, keys])
		_check((b["path"] as Array).all(func(row: Array) -> bool: return float(row[1]) > 0.0), "%s: and it is never under the grass" % name)
		_check(not e.has("kick") or e["moments"].has("kick_s") and e.has("leaves"), "%s: a kick has its second and the way the ball goes" % name)
		_check(b.has("hands") != e.has("touch") or (e.has("kick") and not b.has("hands")), "%s: the ball is held, tapped, or only kicked" % name)
		if b.has("hands"):
			for h in ["hand_l", "hand_r"]:
				_check((b[h] as Array).size() == keys - roundi(float(b["from_s"]) * float(b["hz"])), "%s: and a row a key against his %s" % [name, h])
	clips.sort()
	named.sort()
	_check(clips == named and not clips.is_empty(), "every loaded clip has its entry (%s, %s)" % [clips, named])


## The key the ball's path starts at: the clip's first, but where the film shows the ball only later.
func _first(b: Dictionary) -> int:
	return roundi(float(b.get("path_from_s", 0.0)) * float(b["hz"]))


## How many keys a second the file has.
func _rate(state: GLTFState) -> float:
	var hz := 0.0
	for a: Dictionary in state.json["animations"]:
		for s: Dictionary in a["samplers"]:
			var times: Dictionary = state.json["accessors"][int(s["input"])]
			if int(times["count"]) > 1:
				hz = maxf(hz, (float(times["count"]) - 1.0) / float(times["max"][0]))
	return float(roundi(hz))


## The clip on a player is the file's own, joint for joint and key for key: nothing between them has thinned it or bent it.
func _test_as_filmed(name: String) -> void:
	if not _has(name):
		return
	var file := ""
	var men: Array = (_entries[name]["men"] as Dictionary).keys()
	for f in _oval.LOOSE_BALL_GLB:
		if (_oval.LOOSE_BALL_GLB[f] as Array).has(men[0]):
			file = f
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	_check(doc.append_from_file(ProjectSettings.globalize_path(file), state) == OK, "%s opens" % file)
	# Every track kept, the still ones too: without its own, a finger holds the bend the clip before left it in.
	var hz := _rate(state)
	var raw := doc.generate_scene(state, hz, false, false)
	root.add_child(raw)
	var ap: AnimationPlayer = raw.find_children("*", "AnimationPlayer", true, false)[0]
	var sk: Skeleton3D = raw.find_children("*", "Skeleton3D", true, false)[0]
	var p: Dictionary = _oval.players[MAN]
	_build.apply(p, _oval.player_glb, {}, "")
	(p["node"] as Node3D).transform = Transform3D.IDENTITY
	var on: AnimationPlayer = p["anim"]
	var skel: Skeleton3D = p["skel"]
	for clip: String in men:
		var without := 0
		for q: Dictionary in _oval.players:
			without += int(not (q["anim"] as AnimationPlayer).has_animation(clip))
		_check(_oval.players.size() >= 36 and without == 0, "%s is on all %d players (%d without)" % [clip, _oval.players.size(), without])
		var a := on.get_animation(clip)
		_check(absf(a.length - float(_entries[name]["length_s"])) < 0.002 and a.loop_mode == Animation.LOOP_NONE, "%s is as long as its entry says and plays once" % clip)
		var worst := 0.0
		var where := ""
		var keys := roundi(a.length * hz) + 1
		ap.play(clip)
		on.play(clip)
		# Half way between keys too: a key the import drops shows there first.
		for k in range(2 * keys - 1):
			ap.seek(k / (2.0 * hz), true)
			on.seek(k / (2.0 * hz), true)
			for b in sk.get_bone_count():
				var i := skel.find_bone(sk.get_bone_name(b))
				var off := (sk.get_bone_global_pose(b).basis.get_rotation_quaternion()).angle_to(skel.get_bone_global_pose(i).basis.get_rotation_quaternion())
				off = maxf(off * 0.1, sk.get_bone_global_pose(b).origin.distance_to(skel.get_bone_global_pose(i).origin))
				if off > worst:
					worst = off
					where = "%s at %.3f s" % [sk.get_bone_name(b), k / (2.0 * hz)]
		print("%s: within %.2f mm of the file over %d keys (%s)" % [clip, worst * 1000.0, keys, where])
		_check(keys > 10 and worst < OFF, "%s is the file's, every key of it (%.1f mm, %s): if not, \"optimizer/enabled\" false and animation/fps=%d in its .import, and import again" % [clip, worst * 1000.0, where, roundi(hz)])
		on.play("idle")
	raw.queue_free()


func _test_the_ball_is_where_the_hands_are(name: String) -> void:
	if not _has(name):
		return
	if _entries[name]["ball"].has("hands"):
		for s: Array in SIZES:
			_held(name, s)
	else:
		_tapped(name)


## Held: in the hands that hold it at three heights, one ball in both, and on the filmed path at the body's own height.
## Hands that share nothing of it (0,0) have fumbled or dropped it: until they have it again it is on the path, away from
## both. How far it goes in a key is read up to a kick.
func _held(name: String, s: Array) -> void:
	var b: Dictionary = _entries[name]["ball"]
	var p: Dictionary = _oval.players[MAN]
	_build.apply(p, _oval.player_glb, {} if s.is_empty() else {"height_cm": s[0], "weight_kg": s[1]}, "")
	(p["node"] as Node3D).transform = Transform3D.IDENTITY
	var ap: AnimationPlayer = p["anim"]
	var skel: Skeleton3D = p["skel"]
	ap.play((_entries[name]["men"] as Dictionary).keys()[0])
	var far := 0.0
	var reach := 0.0
	var apart := 0.0
	var step := 0.0
	var off := 0.0
	var both := 0
	var grip := 0
	var loose := 0
	var away := 0.0
	var last := Vector3.INF
	var rows: Array = b["hands"]
	var two := rows.any(func(row: Array) -> bool: return float(row[1]) + float(row[2]) > 1.99)
	var n := (b["hand_l"] as Array).size()
	var first := (b["path"] as Array).size() - n
	var kicked := float(_entries[name]["moments"].get("kick_s", INF)) if _entries[name].has("kick") else INF
	for k in range(n):
		var t := (_first(b) + first + k) / float(b["hz"])
		ap.seek(t, true)
		var i := 0
		while i < rows.size() - 2 and float(rows[i + 1][0]) <= t:
			i += 1
		var u := clampf(inverse_lerp(float(rows[i][0]), float(rows[i + 1][0]), t), 0.0, 1.0)
		var at := []
		var mid := Vector3.ZERO
		var held := 0.0
		for h in 2:
			var r: Array = b[["hand_l", "hand_r"][h]][k]
			var hand := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(["hand_l", "hand_r"][h]))
			var seat := Vector3(r[0], r[1], r[2])
			var share := lerpf(float(rows[i][h + 1]), float(rows[i + 1][h + 1]), u)
			at.append(hand.origin + hand.basis.orthonormalized() * seat)
			mid += at[h] * share
			held += share
			if share > 0.99:
				far = maxf(far, seat.length())
				reach = maxf(reach, _off_the_skin(skel, "_" + "lr"[h], at[h], hand.basis.orthonormalized() * Vector3(r[3], r[4], r[5])))
		var way: Array = b["path"][first + k]
		if held < 0.01:
			loose += 1
			mid = Vector3(way[0], way[1], way[2])
			if s.is_empty():
				away = maxf(away, minf(mid.distance_to(skel.global_transform * skel.get_bone_global_pose(skel.find_bone("hand_l")).origin),
						mid.distance_to(skel.global_transform * skel.get_bone_global_pose(skel.find_bone("hand_r")).origin)))
				if t < kicked + 0.001:
					step = maxf(step, mid.distance_to(last))
			last = mid if s.is_empty() else Vector3.INF
			continue
		mid /= held
		grip += int(held > 0.99)
		if held > 1.99:
			both += 1
			apart = maxf(apart, (at[0] as Vector3).distance_to(at[1]))
		if s.is_empty():
			off = maxf(off, mid.distance_to(Vector3(way[0], way[1], way[2])))
		if last != Vector3.INF:
			step = maxf(step, mid.distance_to(last))
		last = mid
	print("%s, %s: %.3f m from ball to wrist, %.1f mm from its skin to the nearest joint, %.1f mm between the hands, %.1f mm off the path" % [name, s, far, reach * 1000.0, apart * 1000.0, off * 1000.0])
	_check(grip > 4 and (both > 5 or not two) and far < float(BY_THE_END.get(name, PALM)), "%s, %s: a hand that holds the ball is on it (%.3f m to the wrist, %d keys, %d in both)" % [name, s, far, grip, both])
	_check(reach < TIP, "%s, %s: and its fingers are (%.1f mm from the nearest joint to the ball's skin)" % [name, s, reach * 1000.0])
	if s.is_empty() and loose > 0:
		_check(away > 2.0 * PALM, "%s: loose, it is away from both his hands (%.2f m, %d keys)" % [name, away, loose])
	_check(apart < (0.001 if s.is_empty() else HANDS_APART), "%s, %s: in both hands it is one ball (%.4f m apart)" % [name, s, apart])
	_check(off < 0.001, "%s: the ball's path runs into his hands (%.4f m off)" % [name, off])
	_check(step < BALL_STEP, "%s, %s: it never jumps in them (%.3f m in a key)" % [name, s, step])
	ap.play("idle")


## How far the nearest joint of the hand on that side ("_l" or "_r") is from the skin of a ball at that place, its long axis
## that way; under 0 it is inside it.
func _off_the_skin(skel: Skeleton3D, side: String, middle: Vector3, way: Vector3) -> float:
	var near := INF
	for finger in ["hand", "thumb_02", "thumb_03", "index_02", "index_03", "middle_02", "middle_03", "ring_02", "ring_03", "pinky_02", "pinky_03"]:
		var to := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(finger + side)).origin - middle
		var along := absf(to.normalized().dot(way.normalized()))
		var skin: float = _oval.BALL_R / sqrt(1.0 - along * along + pow(along / float(_oval.BALL_LONG), 2.0))
		near = minf(near, to.length() - skin)
	return near


## Tapped: at the second the entry gives, and only about then, the ball is on the fingers of the hand that taps it. Where
## the entry has a second it is off them ("off_s"), it is on them all the way from the one to the other, and gone after.
func _tapped(name: String) -> void:
	var e: Dictionary = _entries[name]
	var p: Dictionary = _oval.players[MAN]
	_build.apply(p, _oval.player_glb, {}, "")
	(p["node"] as Node3D).transform = Transform3D.IDENTITY
	var ap: AnimationPlayer = p["anim"]
	var skel: Skeleton3D = p["skel"]
	ap.play((e["men"] as Dictionary).keys()[0])
	var side := str(e["touch"]).right(2)
	var path: Array = e["ball"]["path"]
	var near := INF
	var when := 0.0
	var due := float(e["moments"]["smother_s" if e["moments"].has("smother_s") else "tap_s"])
	var off := float(e["moments"].get("off_s", due))
	var on_them := 0.0
	var gone := INF
	for k in range(10 * (path.size() - 1)):
		var t := k / 10.0
		ap.seek(t / float(e["ball"]["hz"]), true)
		var a: Array = path[int(t)]
		var c: Array = path[int(t) + 1]
		var ball := Vector3(a[0], a[1], a[2]).lerp(Vector3(c[0], c[1], c[2]), t - int(t))
		var now := INF
		for finger in ["index", "middle", "ring", "pinky"]:
			now = minf(now, (skel.global_transform * skel.get_bone_global_pose(skel.find_bone(finger + "_03" + side)).origin).distance_to(ball))
		var at := t / float(e["ball"]["hz"])
		if now < near:
			near = now
			when = at
		if at >= due and at <= off:
			on_them = maxf(on_them, now)
		elif at > off + 0.05:
			gone = minf(gone, now)
	print("%s: the ball is nearest a finger at %.3f s, %.3f m" % [name, when, near])
	_check(near < FINGERS, "%s: the ball is on the fingers that tap it (%.3f m)" % [name, near])
	_check(when > due - 0.05 and when < off + 0.05, "%s: at the second the entry gives (%.3f s)" % [name, when])
	if off > due:
		print("%s: from %.3f to %.3f s it is within %.3f m of a finger, and %.3f m from them after" % [name, due, off, on_them, gone])
		_check(on_them < FINGERS and gone > FINGERS, "%s: it is on his fingers until %.3f s (%.3f m), then off them (%.3f m)" % [name, off, on_them, gone])
	ap.play("idle")


## Kicked: once his hands have let it go the ball is nearest the boot the entry names at the second it gives, and on it. A
## ball met with the toes on the run stays on the boot a while: until the entry's "off_s".
func _test_the_ball_is_on_the_boot_that_kicks_it(name: String) -> void:
	if not _has(name):
		return
	var e: Dictionary = _entries[name]
	var p: Dictionary = _oval.players[MAN]
	_build.apply(p, _oval.player_glb, {}, "")
	(p["node"] as Node3D).transform = Transform3D.IDENTITY
	var ap: AnimationPlayer = p["anim"]
	var skel: Skeleton3D = p["skel"]
	ap.play((e["men"] as Dictionary).keys()[0])
	var path: Array = e["ball"]["path"]
	var hz := float(e["ball"]["hz"])
	var near := INF
	var when := 0.0
	for k in range(path.size()):
		var t := (_first(e["ball"]) + k) / hz
		ap.seek(t, true)
		var ankle := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(str(e["kick"]))).origin
		var toes := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("ball" + str(e["kick"]).right(2))).origin
		toes += (toes - ankle).normalized() * TOES
		var ball := Vector3(path[k][0], path[k][1], path[k][2])
		var off := ball.distance_to(Geometry3D.get_closest_point_to_segment(ball, ankle, toes))
		if off < near:
			near = off
			when = t
	print("%s: the ball is nearest his boot at %.3f s, %.3f m" % [name, when, near])
	_check(near < BOOT, "%s: the ball is on the boot that kicks it (%.3f m)" % [name, near])
	var due := float(e["moments"]["kick_s"])
	_check(when > due - 0.02 and when < float(e["moments"].get("off_s", due)) + 0.02, "%s: at the second the entry gives (%.3f s)" % [name, when])
	ap.play("idle")


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
