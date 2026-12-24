extends RefCounted
## The chase-down tackle read off footage (director 23 Dec 2026: "Approved for the game"; Oval3DAnim._film_tackle):
## it plays when a man run down from behind has the ball knocked out of his hands and for no other tackle, both men are
## where the film has them, the ball is in his hands until the knock and ends where the match says.
## Run through tests/run_run_down_tests.gd.
## Seeded by design: one tackle is staged from hand-written events on a fixed seed (7);
## no match, season or draft is played.

const Ran := preload("res://tests/functions_ran.gd")
const STAGE := "res://tools/visual/run_down_stage.gd"
const TAKE := "tackle_rundown_01"
## The second chase-down: in the files, and nothing plays it yet.
const SECOND := "tackle_rundown_02"
## The other tackles read off footage: whole, on the players, and nothing plays them yet.
const WAITING := ["tackle_sling_01", "tackle_swing_01", "tackle_drag_01"]

var failures: Array[String] = []
var checks := 0


func run() -> void:
	_t("_test_numbers")
	_t("_test_every_key")
	for side in [0, 1]:
		await _t("_test_drawn", [side])
		await _t("_test_in_step", [side])
	for side in [0, 1]:
		await _t("_test_off_he_goes", [side])
	await _t("_test_no_other_tackle", ["held"])
	await _t("_test_no_other_tackle", ["a spill with no chase"])
	for which in ["spill", "held", "a spill with no chase"]:
		await _t("_test_half_way_through_a_move", [which])
	await _t("_test_without_the_clip")
	_t("_test_the_second")
	_t("_test_the_waiting")
	print(Ran.line("Run-down", self))


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		push_error("FAIL: " + what)
		print("FAIL: " + what)


## The filmed ball is followed to the knock, against his hand, comes out where and how fast the film has it and bounces as
## it does there; only this take waits for its own tackle.
func _test_numbers() -> void:
	var pairs: Dictionary = (load("res://assets/oval3d/tackle_pairs.json") as JSON).data
	var held: Dictionary = (load(Oval3DAnim.TACKLE_BALL) as JSON).data[TAKE]
	var e: Dictionary = pairs[TAKE]
	_check((held["off"] as Array).size() == int(roundf(float(held["out_s"]) * float(held["hz"]))) + 1
			and (held["axis"] as Array).size() == (held["off"] as Array).size(), "the filmed ball goes to the knock and no further")
	_check(float(held["out_s"]) >= float(e["contact_s"]) and ["out_at", "out_vel"].all(func(key): return (held[key] as Array).size() == 3),
			"it is knocked out once their bodies have met, with its place and speed")
	_check((held["out_h"] as Array).size() == (held["out_axis"] as Array).size() and absf(float(held["out_h"][0]) - float(held["out_at"][1])) < 0.01
			and is_equal_approx(float((held["out_h"] as Array).back()), Oval3D.BALL_R), "it falls from there and bounces until it rolls")
	_check(pairs.keys().filter(func(n): return pairs[n].get("when", "") == "run_down_spill") == [TAKE], "one take waits for its own tackle")
	_check(e.has("up_s"), "both men get up in it")
	_check(float(e["down_s"]) > float(e["contact_s"]) and float(e.get("up_s", INF)) > float(e["down_s"])
			and float(e["length_s"]) >= float(e.get("up_s", 0.0)), "contact, down, up, end, in that order")


## The clips the game loads are the file's own, picture for picture: Godot's import drops keys it thinks it can do without
## unless tackle_clips.glb.import turns that off ("optimizer/enabled"), and a boot or a hand is then centimetres out.
func _test_every_key() -> void:
	if not ResourceLoader.exists(Oval3D.TACKLE_GLB) or not FileAccess.file_exists(Oval3D.TACKLE_GLB):
		print("SKIP: the private tackle clips are not on this machine (docs/EPIC_ASSETS.md)")
		return
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	_check(doc.append_from_file(ProjectSettings.globalize_path(Oval3D.TACKLE_GLB), state) == OK, "the clip file opens")
	var both: Array[Node] = [doc.generate_scene(state, 30.0), (load(Oval3D.TACKLE_GLB) as PackedScene).instantiate()]
	var ap: Array[AnimationPlayer] = []
	var sk: Array[Skeleton3D] = []
	for n in both:
		(Engine.get_main_loop() as SceneTree).root.add_child(n)
		ap.append(n.find_children("*", "AnimationPlayer", true, false)[0])
		sk.append(n.find_children("*", "Skeleton3D", true, false)[0])
	for clip in Oval3D.TACKLE_CLIPS:
		var worst := 0.0
		var where := ""
		var pictures := roundi(ap[0].get_animation(clip).length * 30.0) + 1
		for k in pictures:
			for i in 2:
				ap[i].play(clip)
				ap[i].seek(k / 30.0, true)
			for b in sk[0].get_bone_count():
				var name := sk[0].get_bone_name(b)
				var off := sk[0].get_bone_global_pose(b).origin.distance_to(
						sk[1].get_bone_global_pose(sk[1].find_bone(name)).origin)
				if off > worst:
					worst = off
					where = "%s at %.2f s" % [name, k / 30.0]
		print("%s: imported within %.2f mm of the file over %d pictures (%s)" % [clip, worst * 1000.0, pictures, where])
		_check(pictures > 100 and worst < 0.001, "%s loses no key in the import (%.1f mm, %s)" % [clip, worst * 1000.0, where])
	for n in both:
		n.queue_free()


## Plays the staged tackle: `each` is called with every picture's step number until `after` steps from the contact.
func _play(s, after: int, each: Callable) -> void:
	var world := SubViewport.new()
	world.own_world_3d = true
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	s.build(world)
	var hit := -1
	for f in range(1500):
		s.step()
		if hit < 0 and s.beat() == s.TACKLE and s.phase() != "chase":
			hit = f
		if s.beat() >= s.TACKLE:
			each.call(f - hit if hit >= 0 else -1)
		if hit >= 0 and f - hit >= after:
			break
	_check(hit > 0, "the staged tackle lands")
	world.queue_free()


## Whether the take has knocked the ball out, a picture ago or longer.
func _out(s) -> bool:
	return s.take(s.victim) == TAKE and s.take_t(s.victim) > float(s.oval.anim._tackle_ball[TAKE]["out_s"]) + 0.05


func _have_it(s) -> bool:
	return s.oval.anim._pairs.has(TAKE)


func _test_drawn(side: int) -> void:
	var s = load(STAGE).new()
	s.stage(side)
	var m := {"join": 0.0, "apart": 0.0, "held": 0.0, "leap": 0.0, "n": 0, "late": 0, "rest": INF, "back": INF, "low": INF,
			"got": false, "was": [], "ball": Vector3.INF, "out": 0.0, "fast": 0.0, "down": false, "hop": 0.0}
	await _play(s, 200, func(k: int) -> void:
		var hips := [s.bone(s.who, "pelvis"), s.bone(s.victim, "pelvis")]
		var ball: Vector3 = s.oval.ball.global_position
		var was: Array = m["was"]
		if s.take(s.victim) == TAKE:
			m["n"] += 1
			var c: float = s.take_t(s.victim)
			if m["n"] <= 6 and was.size() == 2:
				for i in 2:
					m["join"] = maxf(m["join"], ((hips[i] - was[1][i]) - (was[1][i] - was[0][i])).length())
			if c >= float(s.oval.anim._pairs[TAKE]["touch_s"]) and s.take(s.who) == TAKE:
				var ap: AnimationPlayer = s.oval.players[0]["anim"]
				var a: Vector3 = s.oval.anim._clip_hips(ap, TAKE + "_tackler", c).origin
				var b: Vector3 = s.oval.anim._clip_hips(ap, TAKE + "_tacklee", c).origin
				var off: Vector3 = (hips[0] - hips[1]) - (s.oval.anim._in[s.who]["P"] as Transform3D).basis * (a - b)
				m["apart"] = maxf(m["apart"], Vector2(off.x, off.z).length())
			if m["n"] > 12 and c < float(s.oval.anim._tackle_ball[TAKE]["out_s"]):
				m["held"] = maxf(m["held"], minf(ball.distance_to(s.bone(s.victim, "hand_l")), ball.distance_to(s.bone(s.victim, "hand_r"))))
			if k < 0 and c > float(s.oval.anim._pairs[TAKE]["contact_s"]) + 0.1:
				m["late"] += 1
			if m["n"] > 1 and k < 40:
				m["leap"] = maxf(m["leap"], ball.distance_to(m["ball"]))
			m["low"] = minf(m["low"], ball.y)
		elif m["n"] > 0 and m["back"] == INF:
			m["back"] = (s.at(s.victim) as Vector2).distance_to(Vector2(hips[1].x, hips[1].z))
		# Up to the pick-up: the kick after it comes loose too.
		m["got"] = m["got"] or (k > 0 and str(s.director.ball["mode"]) != "loose")
		if k > 0 and not m["got"]:
			# A man already there takes it on the run, before it has stopped (MatchDirector "fumble"):
			# so where it is headed, and that it is drawn where the match has it.
			m["rest"] = maxf((s.director._ball_rest() as Vector2).distance_to(s.director._rest_spot(s.TACKLE)),
					Vector2(ball.x, ball.z).distance_to(s.director.ball["pos"]))
			if _out(s):
				# Metres it went over the grass this picture: the first few are its speed as it is knocked out.
				var on: float = Vector2(ball.x - m["ball"].x, ball.z - m["ball"].z).length()
				if m["out"] == 0.0:
					m["out"] = on
				m["fast"] = maxf(m["fast"], on)
				m["down"] = m["down"] or ball.y < 0.2
				if m["down"]:
					m["hop"] = maxf(m["hop"], ball.y)
		m["was"] = [was[-1] if not was.is_empty() else hips, hips]
		m["ball"] = ball)
	var name := "side %d" % side
	if not _have_it(s):
		print("SKIP: the private tackle clips are not on this machine (docs/EPIC_ASSETS.md)")
		_check(true, "skipped")
		return
	_check(m["n"] > 60, "%s: the filmed tackle plays (%d pictures)" % [name, m["n"]])
	_check(m["join"] < 0.05, "%s: both men run into it with no jolt (%.3f m)" % [name, m["join"]])
	_check(m["apart"] < 0.02, "%s: from the first hand on him they are placed as in the film (%.3f m off)" % [name, m["apart"]])
	_check(m["held"] < 0.3, "%s: the ball is in his hands until it is knocked out (%.2f m off)" % [name, m["held"]])
	_check(m["late"] == 0, "%s: the match has the ball out as his hands lose it (%d pictures late)" % [name, m["late"]])
	_check(m["leap"] < 0.5, "%s: the ball never jumps (%.2f m in a picture)" % [name, m["leap"]])
	_check(m["out"] > 0.0 and m["fast"] < 1.15 * m["out"], "%s: knocked out, the ball never speeds up on its own (%.1f m/s, then %.1f)"
			% [name, m["out"] * 60.0, m["fast"] * 60.0])
	_check(m["hop"] > 0.28 and m["hop"] < 0.36, "%s: it bounces off the turf as in the film (%.2f m up)" % [name, m["hop"]])
	_check(m["low"] > 0.05, "%s: the ball stays out of the turf (%.2f m)" % [name, m["low"]])
	_check(m["rest"] < 0.3, "%s: the ball runs to where the match says (%.2f m off)" % [name, m["rest"]])
	_check(m["back"] < 0.3, "%s: he is drawn on his marker when it is over (%.2f m off)" % [name, m["back"]])


## Both men run on into the take: whatever foot they are on, their feet never bunch up under them (23 Dec 2026: the
## carrier glided a step with both feet behind him).
func _test_in_step(side: int) -> void:
	var s = load(STAGE).new()
	# On side 0 he runs into it out of the first strides of his run, still easing into it.
	if side == 0:
		s.stage(0, true, 16.0, 11.0, Vector2.ZERO, -3.0)
	else:
		s.stage(1)
	var gaps := {s.who: [], s.victim: []}
	var was := {}
	await _play(s, 1, func(_k: int) -> void:
		for i in gaps:
			var hip: Vector3 = s.bone(i, "pelvis")
			if was.has(i) and s.take(i) == TAKE and (gaps[i] as Array).size() < 18:
				var way := Vector3(hip.x - was[i].x, 0.0, hip.z - was[i].z).normalized()
				(gaps[i] as Array).append(absf((s.bone(i, "foot_l") - s.bone(i, "foot_r")).dot(way)))
			was[i] = hip)
	if not _have_it(s):
		_check(true, "skipped")
		return
	for i in gaps:
		var g: Array = gaps[i]
		var least := INF
		for k in range(g.size() - 5):
			least = minf(least, g.slice(k, k + 6).max())
		_check(g.size() == 18 and least > 0.3, "side %d: the %s strides on into it (his feet %.2f m apart at most for a tenth of a second)"
				% [side, "tackler" if i == s.who else "carrier", least])


## A chase-down that sticks, and a tackle that spills it with no chase, keep the takes they had.
func _test_no_other_tackle(which: String) -> void:
	var s = load(STAGE).new()
	s.stage(0, which != "held")
	if which != "held":
		(s.director.events[s.TACKLE] as Dictionary).erase("run_down")
	await _play(s, 20, func(_k: int) -> void: pass)
	_check(is_equal_approx(float(s.director.tokens[s.victim]["tackle_up"]), 1.5 * MatchDirector.TEMPO), "%s: he is up in 1.5 s" % which)
	var names: Array = s.oval.anim.tackles.map(func(t): return t["pair"])
	_check(names.size() == 1 and names[0] != TAKE, "%s: an older take plays (%s)" % [which, names])


## A man half way through a start, a stop or a turn as a tackle takes him comes out of it as he went in: the move is done
## with. Still noted, it was finished after the take, and its last pose taken a second time with his new facing: 53 to
## 115 degrees in one picture, in every take (measured 23 Dec 2026; 0 to 3 without a move).
func _test_half_way_through_a_move(which: String) -> void:
	var s = load(STAGE).new()
	s.stage(0, which != "held")
	if which == "a spill with no chase":
		(s.director.events[s.TACKLE] as Dictionary).erase("run_down")
	s.drawn_move = "stop_run"
	var m := {"was": {}, "turn": 0.0, "in": {}, "out": {}, "let_go": INF}
	await _play(s, 400, func(_k: int) -> void:
		for i in [s.who, s.victim]:
			var skel: Skeleton3D = s.oval.players[i]["skel"]
			var q := (skel.global_transform * skel.get_bone_global_pose(skel.find_bone("pelvis"))).basis.get_rotation_quaternion()
			if s.take(i) != "":
				m["in"][i] = s.take_t(i)
			elif m["in"].has(i):
				m["out"][i] = int(m["out"].get(i, 0)) + 1
				m["let_go"] = minf(m["let_go"], m["in"][i])
				if m["out"][i] <= 2:
					m["turn"] = maxf(m["turn"], rad_to_deg((m["was"][i] as Quaternion).angle_to(q)))
			m["was"][i] = q)
	if not (s.oval.players[0]["anim"] as AnimationPlayer).has_animation(s.drawn_move):
		print("SKIP: the private move clips are not on this machine (docs/EPIC_ASSETS.md)")
		_check(true, "skipped")
		return
	_check(s.half_way.values() == [true, true] and m["out"].size() == 2, "%s: both men are drawn in the move, taken, and let go" % which)
	_check(m["turn"] < 10.0, "%s: nobody spins as it ends (%.0f degrees in a picture)" % [which, m["turn"]])
	if which == "spill" and _have_it(s):
		var up := float(s.oval.anim._pairs[TAKE].get("up_s", s.oval.anim._pairs[TAKE]["length_s"]))
		_check(m["let_go"] > up - 0.1, "%s: nobody is let go before he is up (%.2f s into it, up at %.2f)" % [which, m["let_go"], up])


## Let go, each man sets off once, with a start, from the way he is facing as he gets up. He used to set off the way he
## last ran and for where he was wanted before he went down, dropped that a moment later and swung round on the spot, and
## his held pose went round with his node: 42 to 96 degrees in a picture, both men (measured 23 Dec 2026).
func _test_off_he_goes(side: int) -> void:
	var s = load(STAGE).new()
	s.stage(side)
	var men := {}
	for i in [s.who, s.victim]:
		men[i] = {"was": INF, "out": -1, "first": 0.0, "turn": 0.0, "anims": [], "up": -1.0}
	await _play(s, 300, func(_k: int) -> void:
		for i in men:
			var m: Dictionary = men[i]
			var skel: Skeleton3D = s.oval.players[i]["skel"]
			var hips := skel.global_transform.basis * skel.get_bone_global_pose(skel.find_bone("pelvis")).basis
			var way: float = s.oval.anim._yaw_of(hips)
			if s.take(i) != "":
				m["out"] = 0
			elif m["out"] >= 0 and m["out"] < 15:
				if m["up"] < 0.0:
					m["up"] = (s.director.time - float(s.director.tokens[i]["tackle_t"])) / MatchDirector.TEMPO
				m["out"] += 1
				var by := rad_to_deg(absf(wrapf(way - m["was"], -PI, PI)))
				m["turn"] = maxf(m["turn"], by)
				if m["out"] <= 3:
					m["first"] = maxf(m["first"], by)
				(m["anims"] as Array).append(str((s.oval.players[i]["anim"] as AnimationPlayer).current_animation))
			m["was"] = way)
	if not _have_it(s) or not (s.oval.players[0]["anim"] as AnimationPlayer).has_animation("start_run_r90"):
		_check(true, "skipped")
		return
	for i in men:
		var m: Dictionary = men[i]
		var he := "side %d: the %s" % [side, "tackler" if i == s.who else "carrier"]
		_check(absf(m["up"] - 2.0) < 0.1, "%s is on his feet 2.0 s after the tackle, the director's time for it (%.2f s)" % [he, m["up"]])
		# The first picture still plays the last of the take.
		_check(m["out"] == 15 and str(m["anims"][1]).begins_with("start_"), "%s sets off with a start (%s)" % [he, m["anims"].slice(0, 5)])
		_check(m["first"] < 12.0, "%s is let go as he stands (%.0f degrees in a picture)" % [he, m["first"]])
		_check(m["turn"] < 65.0, "%s never flicks round as he goes (%.0f degrees in a picture)" % [he, m["turn"]])


## Without the private clips the same tackle plays an older take and comes to the same.
func _test_without_the_clip() -> void:
	var rest := []
	for with in [true, false]:
		var s = load(STAGE).new()
		s.stage(0)
		var first := [true]
		await _play(s, 60, func(_k: int) -> void:
			if first[0] and not with:
				s.oval.anim._pairs.erase(TAKE)
			first[0] = false)
		var names: Array = s.oval.anim.tackles.map(func(t): return t["pair"])
		if with and not _have_it(s):
			_check(names.size() == 1, "the tackle plays without the clips")
			return
		_check(names.size() == 1 and (names[0] == TAKE) == with, "with the clips %s: %s" % [with, names])
		rest.append(s.director._rest_spot(s.TACKLE))
	_check((rest[0] as Vector2).distance_to(rest[1]) < 0.01, "the ball comes to rest in the same place either way")


## The second chase-down is whole (both men, the ball up to the knock, both up 2.0 s after the contact) and no tackle may
## pick it: not an ordinary one, nor the chase-down that plays the first.
func _test_the_second() -> void:
	var e: Dictionary = (load("res://assets/oval3d/tackle_pairs.json") as JSON).data[SECOND]
	var held: Dictionary = (load(Oval3DAnim.TACKLE_BALL) as JSON).data[SECOND]
	_check(float(e["contact_s"]) < float(e["down_s"]) and float(e["down_s"]) < float(e["up_s"])
			and float(e["up_s"]) <= float(e["length_s"]), "the second: contact, down, up, end, in that order")
	_check(is_equal_approx(float(e["up_in"]), 2.0), "the second has both men up 2.0 s after the contact")
	_check((held["off"] as Array).size() == int(roundf(float(held["out_s"]) * float(held["hz"]))) + 1
			and float(held["out_s"]) >= float(e["contact_s"]), "the second's ball goes to the knock, after the contact")
	_check(str(e.get("when", "")) not in ["", "run_down_spill"], "no tackle's name is on the second")
	var s = load(STAGE).new()
	s.stage(0)
	var world := SubViewport.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	s.build(world)
	var anim: Oval3DAnim = s.oval.anim
	if _have_it(s):
		_check(anim._pairs.has(SECOND), "both men of the second are loaded")
		for n in [TAKE, SECOND]:
			_check(not anim._any_tackle(n), "%s is not offered to an ordinary tackle" % n)
	world.queue_free()


## The tackles that wait to be chosen are whole: both men, touch, contact, down, up and end in that order, the ball in the
## tackled man's hand until it comes out and followed from there to the clip's end, on the turf when it stops. No tackle in a
## match may pick one.
func _test_the_waiting() -> void:
	var pairs: Dictionary = (load("res://assets/oval3d/tackle_pairs.json") as JSON).data
	var balls: Dictionary = (load(Oval3DAnim.TACKLE_BALL) as JSON).data
	for n: String in WAITING:
		var e: Dictionary = pairs[n]
		var at := 0.0
		for moment in ["touch_s", "contact_s", "down_s", "up_s", "length_s"]:
			_check(float(e[moment]) > at, "%s: %s comes after what is before it (%.3f s)" % [n, moment, float(e[moment])])
			at = float(e[moment])
		_check(str(e.get("when", "")) not in ["", "run_down_spill"], "%s: no tackle's name is on it" % n)
		var held: Dictionary = balls[n]
		var hz := float(held["hz"])
		_check((held["off"] as Array).size() == int(roundf(float(held["out_s"]) * hz)) + 1
				and float(held["out_s"]) >= float(e["contact_s"]), "%s: its ball goes to the knock, after the contact" % n)
		var after: Array = held["after"]
		_check(after.size() == int(roundf((float(e["length_s"]) - float(held["out_s"])) * hz)) + 1, "%s: the ball is followed to the end" % n)
		_check(range(3).all(func(i): return absf(float(after[0][i]) - float(held["out_at"][i])) < 0.002), "%s: from where it leaves his hands" % n)
		_check(after.all(func(p): return float(p[1]) > 0.05) and absf(float(after.back()[1]) - Oval3D.BALL_R) < 0.02, "%s: never under the grass, and on it at the end" % n)
		for role in ["tackler", "tacklee"]:
			_check(Oval3D.TACKLE_CLIPS.has("%s_%s" % [n, role]), "%s_%s is read from the file" % [n, role])
	var s = load(STAGE).new()
	s.stage(0)
	var world := SubViewport.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	s.build(world)
	if _have_it(s):
		var ap: AnimationPlayer = s.oval.players[0]["anim"]
		var body: Skeleton3D = s.oval.players[0]["skel"]
		for n: String in WAITING:
			_check(s.oval.anim._pairs.has(n) and not s.oval.anim._any_tackle(n), "%s: both men are loaded and no ordinary tackle is offered it" % n)
			_check(absf(ap.get_animation(n + "_tackler").length - float(pairs[n]["length_s"])) < 0.001
					and absf(ap.get_animation(n + "_tacklee").length - float(pairs[n]["length_s"])) < 0.001, "%s: both men's clips run as long as it says" % n)
			# His hand is on the ball from the contact until it goes (in the swing it is still coming in as the clip opens).
			var held: Dictionary = balls[n]
			var far := 0.0
			for off: Array in (held["off"] as Array).slice(int(roundf(float(pairs[n]["contact_s"]) * float(held["hz"])))):
				far = maxf(far, Vector3(off[0], off[1], off[2]).length())
			_check(far < 0.25 and body.find_bone(str(held["hand"])) >= 0, "%s: the ball stays in his hand till then (%.2f m at most)" % [n, far])
	else:
		print("SKIP: the private tackle clips are not on this machine (docs/EPIC_ASSETS.md)")
	world.queue_free()
