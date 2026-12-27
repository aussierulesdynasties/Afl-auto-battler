extends SceneTree
## godot --headless --path . --script tests/run_fend_off_clips_tests.gd
## The don't argues read off footage (assets/oval3d/fend_off_pairs.json, Oval3D.FEND_OFF_GLB): both men's clips are on every
## player as they are in the file, every key of it (Godot's import thins clips out unless the file's .import says not to), and
## on one clock, no tackle plays one, the palm is on the defender's chest from the second the
## entry gives to the second it lets go, and the ball stays in the carrier's other hand. Nothing in a match plays them yet.
## Seeded by design: the teams are made on a fixed seed and nothing random runs after that.

const PAIRS := "res://assets/oval3d/fend_off_pairs.json"
const ROLES := ["carrier", "defender"]
const CARRIER := 4
const DEFENDER := 24
const OFF := 0.001                      # m: the furthest a joint may be from where the file itself has it
const PALM := 0.2                       # m: the furthest the middle of a held ball is from the wrist that holds it
const ON_CHEST := 0.29                  # m: from the fending wrist to the middle of the chest bone, palm on the chest
const BALL_STEP := 0.35                 # m a key: the most the ball in a running man's arm goes

var _checks := 0
var _failures: Array[String] = []
var _oval
var _d
var _pairs := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var gdb = root.get_node("GameDB")
	var squad = load("res://scripts/sim/Squad.gd")
	var res: Dictionary = load("res://scripts/sim/MatchSim.gd").new(squad.new("WBD", gdb.club_list("WBD"), true, "WBD"),
			squad.new("SYD", gdb.club_list("SYD"), false, "SYD"), 31).result()
	_d = load("res://scripts/ui/match/MatchDirector.gd").new()
	_d.setup(res, res["events"])
	_oval = load("res://scripts/ui/match/Oval3D.gd").new()
	root.add_child(_oval)
	_oval.build(_d, "WBD", "SYD")
	_oval.set_process(false)
	_pairs = (load(PAIRS) as JSON).data
	_t("_test_no_tackle_plays_one")
	_t("_test_the_entry_and_the_files")
	for name: String in _pairs:
		_t("_test_on_every_player", [name])
		_t("_test_palm_on_his_chest_and_ball_in_hand", [name])
	print(Ran.line("Fend-off clips", self))
	quit(0 if _failures.is_empty() else 1)


## False, said out loud and counted as the check it stands for, where the private file is not on this machine.
func _has(name: String) -> bool:
	if (_oval.players[0]["anim"] as AnimationPlayer).has_animation(name + "_carrier"):
		return true
	print("SKIP: the private clips of %s are not on this machine (docs/EPIC_ASSETS.md)" % name)
	_checks += 1
	return false


func _test_no_tackle_plays_one() -> void:
	_check(_oval.anim._pairs.size() >= 6, "The match has its tackles (%d)" % _oval.anim._pairs.size())
	for name: String in _oval.anim._pairs:
		_check(not name.begins_with("fend_off_") and not _pairs.has(name), "%s is a tackle, not a don't argue" % name)


## Every don't argue has a file and every file its entry, and each names what whoever plays it needs, in the order it happens.
func _test_the_entry_and_the_files() -> void:
	var clips := []
	for file in _oval.FEND_OFF_GLB:
		clips.append_array(_oval.FEND_OFF_GLB[file])
	_check(clips.size() == 2 * _pairs.size(), "%d clips for %d don't argues" % [clips.size(), _pairs.size()])
	for name: String in _pairs:
		var e: Dictionary = _pairs[name]
		for role in ROLES:
			_check(clips.has("%s_%s" % [name, role]), "%s_%s is read from a file" % [name, role])
		var at := 0.0
		for moment in ["touch_s", "palm_s", "off_feet_s", "palm_off_s", "length_s"]:
			_check(float(e[moment]) > at, "%s: %s comes after what is before it (%.3f s)" % [name, moment, float(e[moment])])
			at = float(e[moment])
		for r: Dictionary in e["contacts"]:
			_check(r["who"] in ROLES and r["on"] in ROLES and r["who"] != r["on"], "%s: a contact is between the two of them" % name)
			_check(float(r["from_s"]) < float(r["to_s"]) and float(r["to_s"]) <= float(e["length_s"]), "%s: a contact ends after it starts, inside the clip" % name)
		_check(e["fend"] != e["ball_hand"], "%s: he fends with the hand the ball is not in" % name)
		_check((e["ball"][e["ball_hand"]] as Array).size() == roundi(float(e["length_s"]) * float(e["ball"]["hz"])) + 1, "%s: the ball has a row a key" % name)


## The .glb itself, read past Godot's import: its scene, with every key of its clips.
func _film(file: String) -> Node:
	var state := GLTFState.new()
	var doc := GLTFDocument.new()
	return doc.generate_scene(state) if doc.append_from_file(file, state) == OK else null


## The furthest any joint is, in metres, between two scenes of the same clip, at each of its keys and halfway between them.
func _joints_apart(a: Node, b: Node, clip: String, keys: Array) -> float:
	var worst := 0.0
	var skels := []
	var aps := []
	for n: Node in [a, b]:
		skels.append(n.find_children("*", "Skeleton3D", true, false)[0])
		aps.append(n.find_children("*", "AnimationPlayer", true, false)[0])
		aps[-1].play(clip)
	for k in range(2 * keys.size() - 1):
		var t: float = keys[k / 2] if k % 2 == 0 else (float(keys[k / 2]) + float(keys[k / 2 + 1])) / 2.0
		for ap: AnimationPlayer in aps:
			ap.seek(t, true)
		for bone in skels[0].get_bone_count():
			var other: int = skels[1].find_bone(skels[0].get_bone_name(bone))
			worst = maxf(worst, skels[0].get_bone_global_pose(bone).origin.distance_to(skels[1].get_bone_global_pose(other).origin))
	return worst


## As they are in the file: the import has dropped no key, nothing after it has bent a joint (ClipLimits), and it plays once.
func _test_on_every_player(name: String) -> void:
	if not _has(name):
		return
	var file := ""
	for f in _oval.FEND_OFF_GLB:
		if (_oval.FEND_OFF_GLB[f] as Array).has(name + "_carrier"):
			file = f
	var film := _film(file)
	_check(film != null, "%s can be read" % file)
	if film == null:
		return
	var game: Node = (load(file) as PackedScene).instantiate()
	root.add_child(film)
	root.add_child(game)
	var clock := []
	for role: String in ROLES:
		var clip := "%s_%s" % [name, role]
		var was: Animation = (film.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation(clip)
		var keys := range(was.track_get_key_count(0)).map(func(k): return was.track_get_key_time(0, k))
		clock.append(keys)
		var without := 0
		for p: Dictionary in _oval.players:
			without += int(not (p["anim"] as AnimationPlayer).has_animation(clip))
		_check(_oval.players.size() >= 36 and without == 0, "%s is on all %d players (%d without)" % [clip, _oval.players.size(), without])
		var a: Animation = (_oval.players[CARRIER]["anim"] as AnimationPlayer).get_animation(clip)
		_check(absf(a.length - float(_pairs[name]["length_s"])) < 0.002, "%s is as long as its entry says (%.3f s)" % [clip, a.length])
		_check(a.loop_mode == Animation.LOOP_NONE, "%s plays once" % clip)
		# Track by track, by bone: every key there, and none of them turned.
		var mine := {}
		for t in a.get_track_count():
			mine["%s %d" % [a.track_get_path(t).get_concatenated_subnames(), a.track_get_type(t)]] = t
		var short := []
		var count := 0
		var bent := 0.0
		for t in was.get_track_count():
			var bone := was.track_get_path(t).get_concatenated_subnames()
			var m: int = mine.get("%s %d" % [bone, was.track_get_type(t)], -1)
			if m < 0 or a.track_get_key_count(m) != was.track_get_key_count(t):
				short.append(bone)
				continue
			count += was.track_get_key_count(t)
			if was.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				for k in was.track_get_key_count(t):
					bent = maxf(bent, (a.track_get_key_value(m, k) as Quaternion).angle_to(was.track_get_key_value(t, k)))
		_check(short.is_empty() and count > 900, "%s has every key of its file (%d keys; the import thinned out %d tracks: %s)" % [clip, count, short.size(), short])
		_check(rad_to_deg(bent) < 0.1, "%s is bent nowhere (%.2f degrees out)" % [clip, rad_to_deg(bent)])
		var apart := _joints_apart(film, game, clip, keys)
		_check(apart < OFF, "%s: every joint is where the file has it (%.1f mm out at most)" % [clip, apart * 1000.0])
	_check(clock[0].size() > 15 and clock[0] == clock[1], "%s: both men are on one clock, key for key (%d, %d)" % [name, clock[0].size(), clock[1].size()])
	film.free()
	game.free()


## Bone `bone` of p in the world, its axes at length one.
func _bone(p: Dictionary, bone: String) -> Transform3D:
	var skel: Skeleton3D = p["skel"]
	return (skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone))).orthonormalized()


## Both men on the 188 cm body the clips were made on, played together from the origin the two clips share.
func _test_palm_on_his_chest_and_ball_in_hand(name: String) -> void:
	if not _has(name):
		return
	var e: Dictionary = _pairs[name]
	var men := {}
	for role: String in ROLES:
		var p: Dictionary = _oval.players[CARRIER if role == "carrier" else DEFENDER]
		load("res://scripts/ui/match/Oval3DBuild.gd").apply(p, _oval.player_glb, {}, "")
		(p["node"] as Node3D).transform = Transform3D.IDENTITY
		(p["anim"] as AnimationPlayer).play("%s_%s" % [name, role])
		men[role] = p
	var rows: Array = e["ball"][e["ball_hand"]]
	var on := []
	var off := 0.0
	var far := 0.0
	var step := 0.0
	var last := Vector3.INF
	var hips := 0.0
	for k in rows.size():
		var t := k / float(e["ball"]["hz"])
		for role: String in ROLES:
			(men[role]["anim"] as AnimationPlayer).seek(t, true)
		var gap := _bone(men["carrier"], e["fend"]).origin.distance_to(_bone(men["defender"], "spine_03").origin)
		if t > float(e["palm_s"]) - 0.001 and t < float(e["palm_off_s"]) + 0.001:
			on.append(gap)
		off = maxf(off, gap)
		var r: Array = rows[k]
		var held := Vector3(r[0], r[1], r[2])
		var ball := _bone(men["carrier"], e["ball_hand"]) * held
		far = maxf(far, held.length())
		if last != Vector3.INF:
			step = maxf(step, ball.distance_to(last))
		last = ball
		hips = _bone(men["defender"], "pelvis").origin.y
	_check(on.size() >= 10 and on.max() < ON_CHEST, "%s: his palm is on the chest while the entry says so (%.3f m to the bone at most, %d keys)" % [name, on.max(), on.size()])
	_check(off > on.max() + 0.05, "%s: and it lets go (%.3f m at the furthest)" % [name, off])
	_check(rows.size() > 15 and far < PALM and step < BALL_STEP, "%s: the ball stays in his hand (%.3f m to the wrist, %.3f m a key)" % [name, far, step])
	_check(bool(e["lands"]) == (hips < 0.3), "%s: the entry says whether the defender has landed (hips %.2f m up at the end)" % [name, hips])
	for role: String in ROLES:
		(men[role]["anim"] as AnimationPlayer).play("idle")


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
