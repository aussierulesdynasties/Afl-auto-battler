extends SceneTree
## godot --headless --path . --script tests/run_speccy_clips_tests.gd
## The speccies read off footage (assets/oval3d/speccy_pairs.json, Oval3D.SPECCY_GLB): both men's clips are on every player
## as they were filmed and on one clock, no tackle plays one, and the ball stays in his hands from the mark to the end, or,
## where it spills as he lands, goes out of them and back into them on its filmed path. Nothing in a match plays them yet.
## Seeded by design: the teams are made on a fixed seed and nothing random runs after that.

const PAIRS := "res://assets/oval3d/speccy_pairs.json"
const ROLES := ["leaper", "under"]
const LEAPER := 4
const UNDER := 24
## Heights and weights of the two (cm, kg), the leaper first: a small forward on a tall man, and the other way round.
const SIZES := [[171, 67, 195, 91], [195, 91, 171, 67]]
const PALM := 0.2                       # m: the furthest the middle of a held ball is from the wrist that holds it
const HANDS_APART := 0.03               # m: the most the two hands may disagree on where the ball is

var _checks := 0
var _failures: Array[String] = []
var _oval
var _d
var _build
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
	_build = load("res://scripts/ui/match/Oval3DBuild.gd")
	_pairs = (load(PAIRS) as JSON).data
	_t("_test_no_tackle_plays_one")
	_t("_test_the_entry_and_the_files")
	for name: String in _pairs:
		_t("_test_on_every_player", [name])
		_t("_test_ball_in_his_hands", [name])
	print(Ran.line("Speccy clips", self))
	quit(0 if _failures.is_empty() else 1)


## The two men of speccy `name` at the heights of `s` ([] = the 188 cm body).
func _men(name: String, s: Array) -> Dictionary:
	var men := {}
	for k in 2:
		var p: Dictionary = _oval.players[LEAPER if k == 0 else UNDER]
		_build.apply(p, _oval.player_glb, {} if s.is_empty() else {"height_cm": s[2 * k], "weight_kg": s[2 * k + 1]}, "")
		men[ROLES[k]] = {"p": p, "a": (p["anim"] as AnimationPlayer).get_animation("%s_%s" % [name, ROLES[k]])}
	return men


## False, said out loud and counted as the check it stands for, where the private file is not on this machine.
func _has(name: String) -> bool:
	if (_oval.players[0]["anim"] as AnimationPlayer).has_animation(name + "_leaper"):
		return true
	print("SKIP: the private clips of %s are not on this machine (docs/EPIC_ASSETS.md)" % name)
	_checks += 1
	return false


func _test_no_tackle_plays_one() -> void:
	_check(_oval.anim._pairs.size() >= 6, "The match has its tackles (%d)" % _oval.anim._pairs.size())
	for name: String in _oval.anim._pairs:
		_check(not name.begins_with("speccy_") and not _pairs.has(name), "%s is a tackle, not a speccy" % name)


## Every speccy has a file and every file its entry, and each names what whoever plays it needs, in the order it happens.
func _test_the_entry_and_the_files() -> void:
	var clips := []
	for file in _oval.SPECCY_GLB:
		clips.append_array(_oval.SPECCY_GLB[file])
	_check(clips.size() == 2 * _pairs.size(), "%d clips for %d speccies" % [clips.size(), _pairs.size()])
	for name: String in _pairs:
		var e: Dictionary = _pairs[name]
		for role in ROLES:
			_check(clips.has("%s_%s" % [name, role]), "%s_%s is read from a file" % [name, role])
		var at := 0.0
		for moment in ["take_off_s", "touch_s", "mark_s", "land_s", "up_s", "length_s"]:
			if moment == "up_s" and not e.has(moment):
				continue        # it ends with the leaper still on the ground
			_check(float(e[moment]) > at, "%s: %s comes after what is before it (%.3f s)" % [name, moment, float(e[moment])])
			at = float(e[moment])
		for r: Dictionary in e["contacts"]:
			_check(r["who"] in ROLES and r["on"] in ROLES and r["who"] != r["on"], "%s: a contact is between the two of them" % name)
		var b: Dictionary = e["ball"]
		for h in ["hand_l", "hand_r"]:
			_check((b[h] as Array).size() == roundi((float(e["length_s"]) - float(b["from_s"])) * float(b["hz"])) + 1, "%s: the ball has a row a key against his %s" % [name, h])
		var spills: bool = (b["hands"] as Array).any(func(r): return float(r[1]) + float(r[2]) == 0.0)
		_check(b.has("path") == spills and (b.get("path", []) as Array).size() == (roundi(float(e["length_s"]) * float(b["hz"])) + 1 if spills else 0), "%s: a ball that gets out of his hands has a place at every key, no other needs one" % name)


## As they were filmed: nothing between the file and the player has bent a joint (ClipLimits), and it plays once.
func _test_on_every_player(name: String) -> void:
	if not _has(name):
		return
	var film: Dictionary = {}
	for file in _oval.SPECCY_GLB:
		if (_oval.SPECCY_GLB[file] as Array).has(name + "_leaper"):
			var n: Node = (load(file) as PackedScene).instantiate()
			var src: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
			for role in ROLES:
				film[role] = src.get_animation("%s_%s" % [name, role])
			n.free()
	var clock := []
	for role: String in ROLES:
		var one: Animation = film[role]
		clock.append(range(one.track_get_key_count(0)).map(func(k): return one.track_get_key_time(0, k)))
	_check(clock[0].size() == roundi(film["leaper"].length * float(_pairs[name]["ball"]["hz"])) + 1 and clock[0] == clock[1], "%s: both men are on one clock, every key of the film still there (%d, %d)" % [name, clock[0].size(), clock[1].size()])
	for role: String in ROLES:
		var clip := "%s_%s" % [name, role]
		var without := 0
		for p: Dictionary in _oval.players:
			without += int(not (p["anim"] as AnimationPlayer).has_animation(clip))
		_check(_oval.players.size() >= 36 and without == 0, "%s is on all %d players (%d without)" % [clip, _oval.players.size(), without])
		var a: Animation = (_oval.players[LEAPER]["anim"] as AnimationPlayer).get_animation(clip)
		_check(absf(a.length - float(_pairs[name]["length_s"])) < 0.002, "%s is as long as its entry says (%.3f s)" % [clip, a.length])
		_check(a.loop_mode == Animation.LOOP_NONE, "%s plays once" % clip)
		var was: Animation = film[role]
		var keys := 0
		var bent := 0.0
		for t in a.get_track_count():
			if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				for k in a.track_get_key_count(t):
					keys += 1
					bent = maxf(bent, (a.track_get_key_value(t, k) as Quaternion).angle_to(was.track_get_key_value(t, k)))
		_check(keys > 1000 and rad_to_deg(bent) < 0.1, "%s is the film's, joint for joint (%d keys, %.2f degrees out)" % [clip, keys, rad_to_deg(bent)])


## The ball at clip second t off the hands that hold it: [its middle by each hand, their shares, how far each is from it].
func _ball(p: Dictionary, e: Dictionary, t: float) -> Array:
	var b: Dictionary = e["ball"]
	var skel: Skeleton3D = p["skel"]
	var k := clampi(roundi((t - float(b["from_s"])) * float(b["hz"])), 0, (b["hand_l"] as Array).size() - 1)
	var rows: Array = b["hands"]
	var i := 0
	while i < rows.size() - 2 and float(rows[i + 1][0]) <= t:
		i += 1
	var u := clampf(inverse_lerp(float(rows[i][0]), float(rows[i + 1][0]), t), 0.0, 1.0)
	var out := [[], [], []]
	for h in 2:
		var r: Array = b[["hand_l", "hand_r"][h]][k]
		var hand := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(["hand_l", "hand_r"][h]))
		var off := Vector3(r[0], r[1], r[2])
		out[0].append(hand.origin + hand.basis.orthonormalized() * off)
		out[1].append(lerpf(float(rows[i][h + 1]), float(rows[i + 1][h + 1]), u))
		out[2].append(off.length())
	return out


func _test_ball_in_his_hands(name: String) -> void:
	if not _has(name):
		return
	var e: Dictionary = _pairs[name]
	var b: Dictionary = e["ball"]
	for s: Array in [[]] + SIZES:
		var p: Dictionary = _men(name, s)["leaper"]["p"]
		var ap: AnimationPlayer = p["anim"]
		(p["node"] as Node3D).transform = Transform3D.IDENTITY
		ap.play(name + "_leaper")
		var apart := 0.0
		var far := 0.0
		var step := 0.0
		var off := 0.0
		var last := Vector3.INF
		var both := 0
		var n := (b["hand_l"] as Array).size()
		for k in range(n):
			var t := float(b["from_s"]) + k / float(b["hz"])
			ap.seek(t, true)
			var at := _ball(p, e, t)
			var w: Array = at[1]
			if w[0] + w[1] < 0.01:
				last = Vector3.INF      # out of his hands, on its path
				continue
			var mid: Vector3 = (at[0][0] * w[0] + at[0][1] * w[1]) / (w[0] + w[1])
			for h in 2:
				if w[h] > 0.99:
					far = maxf(far, at[2][h])
			if minf(w[0], w[1]) > 0.99:
				both += 1
				apart = maxf(apart, (at[0][0] as Vector3).distance_to(at[0][1]))
			if last != Vector3.INF:
				step = maxf(step, mid.distance_to(last))
			last = mid
			if b.has("path") and s.is_empty():
				var r: Array = b["path"][(b["path"] as Array).size() - n + k]
				off = maxf(off, mid.distance_to(Vector3(r[0], r[1], r[2])))
		_check(n > 20 and both > 5 and far < PALM, "%s, %s: a hand that holds the ball is on it (%.3f m to the wrist at most, %d keys, %d in both)" % [name, s, far, n, both])
		_check(apart < (0.001 if s.is_empty() else HANDS_APART), "%s, %s: in both hands it is one ball (%.4f m apart)" % [name, s, apart])
		_check(step < 0.35, "%s, %s: it never jumps from hand to hand (%.3f m in a key)" % [name, s, step])
		_check(off < 0.001, "%s: its path goes out of his hands and back into them (%.4f m off)" % [name, off])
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
