extends SceneTree
## godot --headless --path . --script tests/run_ball_clips_tests.gd
## A kick, handball or mark in the 3D match is drawn on the touch (scripts/ui/match/Oval3DAnim.gd): the
## clip's contact pose is on screen in the frame the ball leaves (or reaches) him, once and with no
## hang, and his body never lurches going into the clip or out of it. The running drop punt also keeps
## the film's own ball (assets/oval3d/kick_ball.json): in his guiding hand, falling, on his boot. His run
## falls in with the kick's stride whichever foot he is on, and his head is the film's until the clip ends.
## The jogging handball, which nothing plays yet, is on every man with its filmed ball: in his right hand until his
## left fist goes through it.
## No match is played: this script runs one man at a steady pace and sends the ball off him.
## Seeded by design: the teams are made on a fixed seed and nothing random runs after that.

const DT := 1.0 / 60.0
const KICK_AT := 1.6                    # s of run before the touch
const FROM := Vector2(-14.0, 18.0)
const WHO := 4
const BALL_STEP := 0.2                  # m a frame: the most a dropped ball goes, on the run, before the boot
## Each touch: {how, foot, nth (his next in RUN_KICKS), pace (m/s, movement clock), aim, clip expected}, and
## for a kick straight after his mark, off: how far (m) the mark's clip left him from his spot.
const TOUCHES := {
	"run-in drop punt": {"how": "kick", "foot": "R", "nth": 1, "pace": 3.8, "aim": Vector2(36, 14), "clip": "drop_punt_run_01"},
	"run-in drop punt, left foot": {"how": "kick", "foot": "L", "nth": 1, "pace": 3.8, "aim": Vector2(36, 14), "clip": "drop_punt_run_01_left"},
	"run-in drop punt, just off his mark": {"how": "kick", "foot": "R", "nth": 1, "pace": 3.8, "aim": Vector2(36, 14), "clip": "drop_punt_run_01", "off": Vector2(0.06, -0.08)},
	"older kick on the run": {"how": "kick", "foot": "R", "nth": 0, "pace": 3.8, "aim": Vector2(36, 14), "clip": "kick_on_run_03"},
	"older kick on the run, left foot": {"how": "kick", "foot": "L", "nth": 0, "pace": 3.8, "aim": Vector2(36, 14), "clip": "kick_on_run_02_run"},
	"short standing punt": {"how": "kick", "foot": "R", "nth": 0, "pace": 0.01, "aim": Vector2(4, 16), "clip": "drop_punt_short_01"},
	"handball on the run": {"how": "handball", "foot": "R", "nth": 0, "pace": 3.8, "aim": Vector2(2, 14), "clip": "handball_on_run_01"},
	"standing handball": {"how": "handball", "foot": "R", "nth": 0, "pace": 0.01, "aim": Vector2(-4, 14), "clip": "handball_stand_01"},
	"overhead mark": {"how": "mark", "foot": "R", "nth": 0, "pace": 3.8, "aim": Vector2(0, 18), "clip": "overhead_mark_01"},
}

var _checks := 0
var _failures: Array[String] = []
var _oval
var _d
var _logs := {}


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
	for n: String in TOUCHES:
		_logs[n] = await _play(TOUCHES[n])
	_t("_test_contact_on_the_touch")
	_t("_test_running_punt_is_smooth")
	_t("_test_kick_off_his_mark_starts_on_time")
	_t("_test_running_punt_ball")
	_t("_test_run_falls_in_with_the_kick")
	_t("_test_running_punt_head")
	_t("_test_jogging_handball_clip")
	print(Ran.line("Ball clips", self))
	quit(0 if _failures.is_empty() else 1)


## One touch played out, a row a frame: his clip and its time, whether the ball has gone, and where his
## hips, palms, toes and the ball are drawn.
func _play(s: Dictionary) -> Array:
	var tempo: float = _d.TEMPO
	var how: String = s["how"]
	var mark := how == "mark"
	var aim: Vector2 = s["aim"]
	var run := (aim - FROM).normalized()
	var step: Vector2 = run * float(s["pace"]) * tempo
	var from: Vector2 = aim - step * KICK_AT if mark else FROM
	var tok: Dictionary = _d.tokens[WHO]
	var p: Dictionary = _oval.players[WHO]
	var anim = _oval.anim
	p["foot"] = s["foot"]
	anim._kicks[WHO] = int(s["nth"])
	anim._once[WHO] = {}
	tok["pos"] = from
	tok["vel"] = run * float(s["pace"])
	# The others off his line: men within 2 m push each other off their clips (Oval3DBodies).
	for k in range(_d.tokens.size()):
		if k != WHO:
			_d.tokens[k]["pos"] = Vector2(-40.0 + 2.5 * k, -30.0)
	var b: Dictionary = _d.ball
	b.merge({"mode": "held", "holder": WHO, "pos": from, "h": 1.0}, true)
	_d._beat = {"k": 0, "kind": how}
	_d._phases = [{"t": "hold", "who": WHO, "dur": KICK_AT * tempo, "how": how, "aim": aim}]
	if mark:
		b.merge({"mode": "flight", "holder": -1, "to": aim, "from": Vector2(30, 18), "pos": Vector2(30, 18)}, true)
		_d._phases = [{"t": "flight", "to": aim, "dur": KICK_AT * tempo, "apex": 12.0, "recv": WHO, "how": "kick"}]
	_d._pi = 0
	_d._pt = 0.0
	var rows := []
	var gone := false
	var left_at := from
	var shape := Vector2.ONE
	for f in range(1, int((KICK_AT + 0.8) / DT)):
		await process_frame
		var t := f * DT
		tok["pos"] = (tok["pos"] as Vector2) + step * DT
		if not gone and t < KICK_AT - 1e-4:
			_d._pt = t * tempo
			b["pos"] = tok["pos"]
			if mark:
				var u := t / KICK_AT
				b["pos"] = (b["from"] as Vector2).lerp(aim, u)
				b["h"] = lerpf(1.0, 2.3, u) + 48.0 * u * (1.0 - u)
		elif not gone:
			gone = true
			left_at = tok["pos"]
			shape = _d._flight_shape("kick" if mark else how, maxf(left_at.distance_to(aim), 5.0))
			_d.contacts.append({"who": WHO, "kind": StringName(how), "at": left_at, "other": -1})
			b.merge({"mode": "flight", "holder": -1, "to": aim, "from": left_at}, true)
			_d._phases = [{"t": "flight", "to": aim, "dur": shape.x, "apex": shape.y, "recv": -1, "how": "kick"}]
			_d._pt = 0.0
		if gone and mark:
			b.merge({"mode": "held", "holder": WHO, "pos": tok["pos"], "h": 1.0}, true)
			_d._phases = []
		elif gone:
			_d._pt = (t - KICK_AT) * tempo
			var u := clampf(_d._pt / shape.x, 0.0, 1.0)
			b["pos"] = left_at.lerp(aim, u)
			b["h"] = 1.0 - u + 4.0 * shape.y * u * (1.0 - u)
		if s.has("off") and f == int((KICK_AT - 0.6) / DT):
			# Under 0.1 s before his kick is due to begin: still easing back to his spot (GAP_EASE).
			anim._gap[WHO] = s["off"]
			anim._close[WHO] = (s["off"] as Vector2).length() / anim.GAP_EASE
		_oval.sync(DT)
		var sk: Skeleton3D = p["skel"]
		var at := func(n: String) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n)).origin
		var o: Dictionary = anim._once[WHO]
		var palms: Array = anim._palms(p)
		var node: Node3D = p["node"]
		var ease: Dictionary = anim._blend[WHO]
		rows.append({"eyes": float(anim._eyes[WHO]), "run": str(ease["src"]) if ease.has("fit") else "", "run_t": float(ease.get("st", 0.0)),
				"rate": float(ease.get("rate", 1.0)), "clip": str(o.get("anim", "")), "t": float(o.get("t", -1.0)), "gone": gone, "hips": at.call("pelvis"),
				"toes": [at.call("ball_l"), at.call("ball_r")], "ball": _oval.ball.global_position,
				"palms": [node.global_transform * (palms[0] as Vector3), node.global_transform * (palms[1] as Vector3)]})
	return rows


func _touch_row(rows: Array) -> int:
	for k in range(rows.size()):
		if rows[k]["gone"]:
			return k
	return -1


func _test_contact_on_the_touch() -> void:
	var moments: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/oval3d/clip_moments.json"))
	for n: String in TOUCHES:
		var rows: Array = _logs[n]
		var g := _touch_row(rows)
		var clip: String = TOUCHES[n]["clip"]
		_check(str(rows[g]["clip"]) == clip, "%s: plays %s (%s)" % [n, clip, rows[g]["clip"]])
		var c := float((moments[clip] as Dictionary)["contact"])
		_check(absf(float(rows[g]["t"]) - c) < 0.002,
				"%s: the contact pose is on screen as the ball is touched (clip at %.3f s, contact %.3f s)" % [n, rows[g]["t"], c])
		var step := 1.65 * DT
		for k in [g - 1, g, g + 1]:
			var went := float(rows[k + 1]["t"]) - float(rows[k]["t"]) if k < g + 1 else step
			_check(went > 0.5 * step and went < 1.6 * step, "%s: the clip neither hangs nor jumps round the touch (%.3f s in a frame)" % [n, went])


func _test_running_punt_is_smooth() -> void:
	for n in ["run-in drop punt", "run-in drop punt, left foot"]:
		var rows: Array = _logs[n]
		var lo := INF
		var hi := 0.0
		var from := rows.size()
		for k in range(1, rows.size()):
			if str(rows[k]["clip"]) != "" and from > k:
				from = k
			if k >= from:
				var a: Vector3 = rows[k - 1]["hips"]
				var b: Vector3 = rows[k]["hips"]
				var sp := Vector2(b.x - a.x, b.z - a.z).length() / DT
				lo = minf(lo, sp)
				hi = maxf(hi, sp)
		# He runs 6.3 m/s on screen; before the fixes his hips went 3.8 then 11.2 round the touch.
		_check(lo > 4.0 and hi < 8.5, "%s: his hips keep running, never stop or dart (%.1f to %.1f m/s)" % [n, lo, hi])


## A few centimetres off his spot after his mark, he starts his kick when a man on his spot does, from where
## he is drawn. It used to wait for them: he kicked six frames late and whipped round into it (2026-12-23).
func _test_kick_off_his_mark_starts_on_time() -> void:
	var on := _clip_from(_logs["run-in drop punt"])
	var rows: Array = _logs["run-in drop punt, just off his mark"]
	var from := _clip_from(rows)
	_check(on > 0 and absi(from - on) <= 1, "his kick starts on time off his mark (frame %d, on his spot %d)" % [from, on])
	var hi := 0.0
	for k in range(maxi(from, 1), _touch_row(rows) + 1):
		var a: Vector3 = rows[k - 1]["hips"]
		var b: Vector3 = rows[k]["hips"]
		hi = maxf(hi, Vector2(b.x - a.x, b.z - a.z).length() / DT)
	_check(from > 0 and hi < 8.5, "and he doesn't jump back to his spot (%.1f m/s at most)" % hi)


func _clip_from(rows: Array) -> int:
	for k in range(rows.size()):
		if str(rows[k]["clip"]) != "":
			return k
	return -1


func _test_running_punt_ball() -> void:
	var film: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/oval3d/kick_ball.json"))
	for n in ["run-in drop punt", "run-in drop punt, left foot"]:
		var rows: Array = _logs[n]
		var side := 0 if str(TOUCHES[n]["foot"]) == "L" else 1
		var g := _touch_row(rows)
		var toe := (rows[g]["ball"] as Vector3).distance_to(rows[g]["toes"][side])
		_check(toe < 0.25, "%s: the ball leaves off his boot (%.2f m from his toes)" % [n, toe])
		var held := 0
		var far := 0.0
		for r: Dictionary in rows:
			if str(r["clip"]) != "" and float(r["t"]) > 0.6 and float(r["t"]) < 0.9:
				held += 1
				far = maxf(far, (r["ball"] as Vector3).distance_to(r["palms"][side]))
		_check(held > 5 and far < 0.2, "%s: his guiding hand stays on the ball until he lets it go (%.2f m at most)" % [n, far])
		var drop := (rows[g - 6]["ball"] as Vector3).y - (rows[g]["ball"] as Vector3).y
		_check(drop > 0.2, "%s: the ball falls to his boot (%.2f m in the last 0.1 s)" % [n, drop])
		# Every frame from the last in his hand to the boot meeting it: his run and the fall, never a jump on to the boot.
		var leap := 0.0
		var fell := 0
		for k in range(1, g + 1):
			if str(rows[k]["clip"]) != "" and float(rows[k]["t"]) >= float(film[TOUCHES[n]["clip"]]["release"]):
				fell += 1
				leap = maxf(leap, (rows[k]["ball"] as Vector3).distance_to(rows[k - 1]["ball"]))
		_check(fell > 5 and leap < BALL_STEP, "%s: the ball never jumps on its way to his boot (%.3f m in a frame at most, %d frames)" % [n, leap, fell])


## The last frame of the ease into each kick on the run: the run still under it is at the place in its loop
## where his legs are nearest the kick's, within a sixth of a stride.
func _test_run_falls_in_with_the_kick() -> void:
	var anim = _oval.anim
	var p: Dictionary = _oval.players[WHO]
	for n in ["run-in drop punt", "run-in drop punt, left foot", "older kick on the run", "older kick on the run, left foot"]:
		var eased: Array = (_logs[n] as Array).filter(func(r: Dictionary) -> bool: return str(r["run"]) != "")
		_check(eased.size() > 5, "%s: his run eases into the kick (%d frames)" % [n, eased.size()])
		if eased.is_empty():
			continue
		var r: Dictionary = eased[-1]
		var stride: float = (p["anim"] as AnimationPlayer).get_animation(r["run"]).length / float(anim._cycles.get(r["run"], 1))
		var there: float = anim._in_step(p, r["clip"], r["t"], r["run"], r["rate"])
		var off := absf(wrapf(float(r["run_t"]) - there, -0.5 * stride, 0.5 * stride)) / stride
		_check(off < 1.0 / 6.0, "%s: his run is on the kick's stride as it hands over (%.2f of a stride out)" % [n, off])


func _test_running_punt_head() -> void:
	for n in ["run-in drop punt", "run-in drop punt, left foot"]:
		var turned := 0.0
		var most := 0.0
		var was := float(_logs[n][0]["eyes"])   # still turned to the kick before
		for r: Dictionary in _logs[n]:
			if str(r["clip"]) != "":
				turned = maxf(turned, r["eyes"])
			most = maxf(most, absf(float(r["eyes"]) - was))
			was = r["eyes"]
		_check(turned == 0.0, "%s: his head is the film's through the kick (turned %.2f to the ball)" % [n, turned])
		_check(was == 1.0 and most < 0.1, "%s: then it turns to the ball bit by bit (at most %.2f in a frame)" % [n, most])


## The clip as it sits on a man, played by hand: nothing in a match starts it yet.
func _test_jogging_handball_clip() -> void:
	var clip := "handball_jog_01"
	var anim = _oval.anim
	var p: Dictionary = _oval.players[WHO]
	var ap: AnimationPlayer = p["anim"]
	var m: Dictionary = anim._moments.get(clip, {})
	var there := ap.has_animation(clip) and m.has("ball")
	_check(there, "the jogging handball is on every man, with its contact time and its filmed ball")
	if not there:
		return
	var a := ap.get_animation(clip)
	_check(absf(a.length - 2.4) < 0.01, "it is the whole clip (%.2f s of 2.40)" % a.length)
	# Godot's import thins an animation out unless its .import says not to: that put his boots up to 36 mm off the clip.
	var fewest := 1000
	for t in a.get_track_count():
		fewest = mini(fewest, a.track_get_key_count(t))
	_check(fewest >= 73, "the import kept every picture of it (%d of 73 on the barest bone)" % fewest)
	var fps := float(m["ball"]["fps"])
	var hit := roundi(float(m["contact"]) * fps)
	var xf: Transform3D = (p["node"] as Node3D).transform
	var fist: Array[Vector3] = []
	var ball: Array[Vector3] = []
	var far := 0.0
	ap.play(clip)
	for f in range(hit + 2):
		ap.seek(f / fps, true)
		var palms: Array = anim._palms(p)
		fist.append(xf * (palms[0] as Vector3))
		if f <= hit:
			ball.append(anim._film_ball(WHO, {"t": f / fps}, p, m)[0])
			far = maxf(far, ball[f].distance_to(xf * (palms[1] as Vector3)))
	_check(far < 0.2, "the ball stays in his right hand until he hits it (%.2f m from his palm at most)" % far)
	var back := fist[hit - 5].distance_to(ball[hit - 5])
	var on := fist[hit].distance_to(ball[hit])
	_check(back > 0.4 and on < 0.25, "his left fist swings through to the ball as it goes (%.2f m off it, then %.2f m)" % [back, on])
	var way := (fist[hit + 1] - fist[hit - 1]) * Vector3(1, 0, 1)
	var goes := (p["node"] as Node3D).transform.basis * Vector3(sin(float(m["ball"]["yaw"])), 0, cos(float(m["ball"]["yaw"])))
	_check(rad_to_deg(way.angle_to(goes)) < 20.0, "and the ball goes the way the fist does (%.0f degrees apart)" % rad_to_deg(way.angle_to(goes)))


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
