extends SceneTree
## godot --headless --path . --script tests/run_mark_punt_clips_tests.gd
## The mark and drop punt off the spot in one take, and its left-foot mirror (director 22 Dec 2026:
## "uncontested mark, drop punt on the spot"): both are on the figures with every key they were made with, and
## the catch, the ball and the ground path that go with them say the same thing. Nothing in play chooses them yet.
## Seeded by design: it reads two clips on the figures; nothing random runs.

const Ran := preload("res://tests/functions_ran.gd")
const FPS := 30.0

var _checks := 0
var _failures: Array[String] = []
var _oval: Script


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_oval = load("res://scripts/ui/match/Oval3D.gd")
	_t("_test_on_the_figures")
	_t("_test_left_as_approved")
	_t("_test_its_files_agree")
	print(Ran.line("Mark punt clips", self))
	quit(0 if _failures.is_empty() else 1)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(what)
		print("FAIL ", what)


func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


## Both clips are loaded with the rest, once through, every joint with a key on every frame: Godot's import thins
## them out unless the file's import settings say not to (mark_punt_clips.glb.import, "optimizer/enabled": false).
func _test_on_the_figures() -> void:
	var here := ResourceLoader.exists(_oval.PUNT_GLB)
	var anims: Dictionary = _oval._loop_anims(NodePath("Skeleton3D"))
	for clip in _oval.PUNT_CLIPS:
		_check(anims.has(clip) == here, "%s: on the figures where its file is on this machine" % clip)
		if not anims.has(clip):
			print("  (no mark_punt_clips.glb here: only its data is checked)")
			continue
		var an: Animation = anims[clip]
		var frames := roundi(an.length * FPS)
		var fewest := 9999
		var joints := 0
		for i in an.get_track_count():
			if an.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				joints += 1
				fewest = mini(fewest, an.track_get_key_count(i))
		_check(joints > 40 and fewest >= frames, "%s: a key on every frame for every joint (%d at the fewest of %d, %d joints)" % [clip, fewest, frames, joints])
		_check(an.loop_mode == Animation.LOOP_NONE, "%s: it plays once" % clip)
		var ball: Dictionary = _json("res://assets/oval3d/kick_ball.json")[clip]
		_check(an.length > float(ball["boot_at"]) + 0.5, "%s: it runs on well after the kick" % clip)


## The joint limits every other clip is held to leave these as he approved them.
func _test_left_as_approved() -> void:
	var limits: Script = load("res://scripts/ui/match/ClipLimits.gd")
	for clip in _oval.PUNT_CLIPS:
		_check(limits.kept(clip), "%s: left exactly as approved" % clip)


## Its catch, its ball and its ground path say the same mark and kick, and the left foot's are the right's in a mirror.
func _test_its_files_agree() -> void:
	var moments := _json("res://assets/oval3d/clip_moments.json")
	var balls := _json("res://assets/oval3d/kick_ball.json")
	for clip in _oval.PUNT_CLIPS:
		var m: Dictionary = moments.get(clip, {})
		var b: Dictionary = balls.get(clip, {})
		var side := "l" if str(clip).ends_with("_left") else "r"
		_check(str(m.get("kind", "")) == "mark", "%s: its first touch is a mark" % clip)
		_check(str(b["foot"]) == "ball_" + side and str(b["hand"]) == "hand_" + side, "%s: from the hand and off the boot of his own foot" % clip)
		_check(float(b["from"]) < float(m["contact"]) and float(m["contact"]) < float(b["release"]) and float(b["release"]) < float(b["boot_at"]), "%s: taken, let go, then kicked" % clip)
		_check(float(m["still"]) < float(m["contact"]), "%s: he steps to the ball before he takes it" % clip)
		var rows := (b["path"] as Array).size()
		_check((b["off"] as Array).size() == rows and (b["axis"] as Array).size() == rows, "%s: the ball has a place and a lie on every frame" % clip)
		_check(absf(float(b["from"]) + (rows - 1) / float(b["hz"]) - float(b["boot_at"])) < 0.04, "%s: its ball lasts until the boot meets it" % clip)
	var r: Dictionary = balls[_oval.PUNT_CLIPS[0]]
	var l: Dictionary = balls[_oval.PUNT_CLIPS[1]]
	var off := 0.0
	for i in (r["path"] as Array).size():
		var p: Array = r["path"][i]
		var q: Array = l["path"][i]
		off = maxf(off, Vector3(p[0], p[1], p[2]).distance_to(Vector3(-float(q[0]), q[1], q[2])))
	_check(off < 0.002, "The left foot's ball is the right's in a mirror (%.4f m off at most)" % off)
	var path := str(_oval.PUNT_GLB).replace(".glb", ".moves.json")
	if FileAccess.file_exists(path):
		var moves := _json(path)
		for clip in _oval.PUNT_CLIPS:
			_check(moves.has(clip) and (moves[clip]["path"] as Array).size() > 60, "%s: his path on the ground is with it" % clip)
