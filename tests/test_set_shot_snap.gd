extends RefCounted
## The snap for a set shot (director 22 Dec 2026: "set shot snap from boundary, limited runup", "Put it in";
## MatchDirector._snaps, Oval3DAnim.SNAP): who plays it and from where, that the director's numbers are the
## clip's own, and that the drawn man lines up, runs in and kicks without a jump, a slide or a spin.
## Run through tests/run_set_shot_snap_tests.gd.
## Seeded by design: one set shot is staged from hand-written events on a fixed seed (7);
## no match, season or draft is played.

const Ran := preload("res://tests/functions_ran.gd")
const STAGE := "res://tools/visual/set_shot_stage.gd"

var failures: Array[String] = []
var checks := 0


func run() -> void:
	_t("_test_numbers")
	_t("_test_who_snaps")
	_t("_test_line_up")
	_t("_test_clear")
	for foot in ["R", "L"]:
		await _t("_test_drawn", [foot])
	# The kick falls between two pictures, sooner or later after the one before it from mark to mark.
	for spot in [Vector2.INF, Vector2(5.0, 25.0)]:
		for foot in ["R", "L"]:
			await _t("_test_replay", [foot, spot])
	await _t("_test_other_kick")
	print(Ran.line("Set shot snap", self))


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		push_error("FAIL: " + what)
		print("FAIL: " + what)


func _stage(side := 0, right := false, band := "pocket", marked := true, foot := "", spot := Vector2.INF) -> Variant:
	var s = load(STAGE).new()
	s.foot = foot
	s.stage(side, right, band, marked, spot)
	return s


## The run-up, the way the ball goes and the lead are read off the clip, never typed apart from it; the
## left-footer's clip is the same one in a mirror.
func _test_numbers() -> void:
	var m: Dictionary = (load(Oval3DAnim.MOMENTS) as JSON).data[Oval3DAnim.SNAP]
	var b: Dictionary = (load(Oval3DAnim.BALLS) as JSON).data[Oval3DAnim.SNAP]
	var hips: Array = m["hips"]
	_check(MatchDirector.SNAP_RUN.distance_to(Vector2(hips[0], hips[1])) < 0.002, "SNAP_RUN is where the clip's hips are at the contact")
	_check(absf(MatchDirector.SNAP_YAW - float(b["yaw"])) < 0.0002, "SNAP_YAW is the filmed ball's way off the boot")
	_check(MatchDirector.SNAP_LEAD >= float(m["contact"]) - float(m["start"]), "SNAP_LEAD leaves time for the whole run-up")
	var at: Array = m["at"]
	_check(MatchDirector.SNAP_BOOT.distance_to(Vector2(at[0] - hips[0], at[2] - hips[1])) < 0.002
			and absf(MatchDirector.SNAP_BOOT_H - float(at[1])) < 0.002, "SNAP_BOOT is where the ball meets the clip's boot")
	_check(absf((b["held"] as Array).size() + (b["drop"] as Array).size() - 1 - float(m["contact"]) * float(b["fps"])) <= 1.0,
			"the filmed ball is followed from the clip's start to the boot")
	var ml: Dictionary = (load(Oval3DAnim.MOMENTS) as JSON).data[Oval3DAnim.SNAP_LEFT]
	var bl: Dictionary = (load(Oval3DAnim.BALLS) as JSON).data[Oval3DAnim.SNAP_LEFT]
	_check(str(m["limb"]) == "ball_r" and str(ml["limb"]) == "ball_l", "one off the right boot, one off the left")
	_check(is_equal_approx(float(bl["yaw"]), -float(b["yaw"])) and is_equal_approx(float(ml["contact"]), float(m["contact"])),
			"the left-footer's ball goes the other way at the same moment")
	_check(Vector2(ml["hips"][0], ml["hips"][1]).distance_to(Vector2(-hips[0], hips[1])) < 0.003
			and Vector3(ml["at"][0], ml["at"][1], ml["at"][2]).distance_to(Vector3(-at[0], at[1], at[2])) < 0.003,
			"his run-up and his boot are the right-footer's in a mirror")


## A set shot from a mark in the pocket on the side away from his kicking foot, at either end, and nothing else.
func _test_who_snaps() -> void:
	for side in [0, 1]:
		var out := 1.0 if side == 0 else -1.0
		var s = _stage(side)
		var at: Vector2 = s.director._set_spot(side, "pocket", 1.0)
		s.director._locs[s.MARK] = Vector2(at.x, -absf(at.y) * out)
		_check(s.director._snaps(s.SHOT), "side %d snaps from his left pocket" % side)
		s.director._locs[s.MARK] = Vector2(at.x, absf(at.y) * out)
		_check(not s.director._snaps(s.SHOT), "side %d doesn't snap from his right pocket" % side)
		_check(not s.director._snaps(s.MARK), "a mark is not a snap")
		_check(not s.director._snaps(-1), "nothing next is not a snap")
		# By where he marked it, whatever the log calls the spot: metres out from the goals, metres to his left.
		(s.director.events[s.MARK] as Dictionary).erase("band")
		for spot in [[7.0, 14.0, true], [3.0, 25.0, true], [15.0, 15.0, false], [30.0, 0.0, false], [17.0, 32.0, false],
				[7.0, -14.0, false]]:
			s.director._locs[s.MARK] = Vector2((MatchMotion.GOAL_X - float(spot[0])) * out, -float(spot[1]) * out)
			_check(s.director._snaps(s.SHOT) == bool(spot[2]),
					"side %d %s from %.0f m out, %.0f m left" % [side, "snaps" if spot[2] else "doesn't snap", spot[0], spot[1]])
		# Tight enough: 60 degrees round from straight in front, 15 m from the goals.
		for round in [[59.0, false], [61.0, true]]:
			var off := Vector2.from_angle(deg_to_rad(float(round[0]))) * 15.0
			s.director._locs[s.MARK] = Vector2((MatchMotion.GOAL_X - off.x) * out, -off.y * out)
			_check(s.director._snaps(s.SHOT) == bool(round[1]), "side %d %s from %.0f degrees round" % [side,
					"snaps" if round[1] else "doesn't snap", round[0]])
		var shot: Dictionary = s.director.events[s.SHOT]
		shot["kind"] = "behind"
		_check(s.director._snaps(s.SHOT), "side %d snaps for a behind too" % side)
		shot["set_shot"] = false
		_check(not s.director._snaps(s.SHOT), "side %d doesn't snap when he plays on" % side)
	var free = _stage(0, false, "pocket", false)
	_check(not free.director._snaps(free.SHOT), "no snap from a free kick")
	var plain = _stage(0, false)
	plain.director.can_snap = false
	_check(not plain.director._snaps(plain.SHOT), "no snap with figures that don't have it")
	for side in [0, 1]:
		for foot in ["R", "L"]:
			var s = _stage(side, false, "pocket", true, foot)
			for right in [false, true]:
				# His right as he faces the goal he kicks to.
				var way := 1.0 if side == 0 else -1.0
				s.director._locs[s.MARK] = Vector2((MatchMotion.GOAL_X - 7.0) * way, (14.0 if right else -14.0) * way)
				_check(s.director._snaps(s.SHOT) == (right == (foot == "L")), "side %d foot %s, %s pocket: %s" % [side, foot,
						"right" if right else "left", "snaps" if right == (foot == "L") else "doesn't"])
			s.give_back()


## He waits a run-up back from his mark, side-on, and the kick is from the mark or a step behind it (the
## filmed stop carries a man who took it at full pace a little past his spot), never over it, at both ends,
## off either foot.
func _test_line_up() -> void:
	for side in [0, 1]:
		for foot in ["R", "L"]:
			var s = _stage(side, foot == "L", "pocket", true, foot)
			_lines_up(s, side, "side %d %s" % [side, foot])
			s.give_back()


func _lines_up(s, side: int, name: String) -> void:
	var spot := Vector2.INF
	var waited := Vector2.INF
	var kicked := Vector2.INF
	var yaw := INF
	for i in range(1500):
		s.step()
		var p: Dictionary = s.phase()
		if s.beat() == "mark" and str(p.get("snap", "")) == "line_up" and p.get("_entered", false):
			spot = s.director._loc(s.MARK)
			waited = s.director.tokens[s.who]["pos"]
			yaw = s.director.snap_yaw(s.who)
		if s.beat() == "goal" and p.has("snap_at"):
			kicked = p["snap_at"]
		if s.beat() == "goal" and str(p.get("t", "")) == "flight":
			var off_boot: Vector2 = s.director.ball["from"]
			_check(absf(off_boot.distance_to(kicked) - MatchDirector.SNAP_BOOT.length()) < 0.01
					and float(s.director.ball["h0"]) < 0.5, "%s: the ball flies from his boot" % name)
			break
	_check(spot != Vector2.INF and kicked != Vector2.INF, "%s: lines up and runs in" % name)
	if spot == Vector2.INF or kicked == Vector2.INF:
		return
	var goal := Vector2(MatchMotion.GOAL_X * (1.0 if side == 0 else -1.0), 0.0)
	_check(waited.distance_to(spot) > MatchDirector.SNAP_RUN.length() - 0.4 and waited.distance_to(spot) < 3.0,
			"%s: waits a run-up back from his mark (%.2f m)" % [name, waited.distance_to(spot)])
	_check(kicked.distance_to(spot) < 1.5, "%s: kicks from his mark (%.2f m off it)" % [name, kicked.distance_to(spot)])
	_check(spot.distance_to(goal) - kicked.distance_to(goal) < 0.4,
			"%s: never kicks from over his mark (%.2f m)" % [name, spot.distance_to(goal) - kicked.distance_to(goal)])
	var off := absf(angle_difference(yaw, atan2((goal - spot).x, (goal - spot).y)))
	_check(off > deg_to_rad(55.0) and off < deg_to_rad(80.0), "%s: stands side-on to the goal (%.0f degrees)" % [name, rad_to_deg(off)])


## The goal's replay shows the kick as it was: his hips come back to where he kicked it, with the ball at his boot.
func _test_replay(foot: String, spot: Vector2) -> void:
	var s = _stage(0, foot == "L", "pocket", true, foot, spot)
	var clip := Oval3DAnim.SNAP_LEFT if foot == "L" else Oval3DAnim.SNAP
	var boot_bone := "ball_l" if foot == "L" else "ball_r"
	var name := "%s foot%s" % [foot, "" if spot == Vector2.INF else " from %d m out, %d across" % [spot.x, spot.y]]
	var world := SubViewport.new()
	world.own_world_3d = true
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	s.build(world)
	if not s.oval.anim._moments.has(clip):
		print("SKIP: the private snap clip is not on this machine (docs/EPIC_ASSETS.md)")
		_check(true, "skipped")
		s.give_back()
		world.queue_free()
		return
	world.size = Vector2i(960, 540)
	var tv := Oval3DBroadcast.new(s.oval)
	var shown := true
	var ball := true
	var clear := 0
	var struck := 0
	var open := 0
	var ran := 0
	var under := 0.0
	var back := INF
	var hips := Vector3.INF
	var near := INF
	var boot := INF
	var seen := false
	var foot_was := Vector3.INF
	var steps: Array[float] = []   # how far his boot goes a picture as it swings through the ball
	for i in range(600):
		s.step()
		tv.frame(s.DT, s.DT)
		if s.clip() == clip and s.clip_t() <= 1.0:
			hips = s.bone("pelvis")
		if tv.replaying:
			seen = true
			near = minf(near, s.bone("pelvis").distance_to(hips))
			ball = ball and tv.camera.is_position_in_frustum(s.oval.ball.global_position)
			var men: Array[Vector3] = []
			for i2 in range(s.oval.players.size()):
				if i2 != s.who:
					men.append((s.oval.players[i2]["ring"] as Node3D).global_position)
			var eye: Vector3 = tv.camera.global_position
			if tv._replay_t < tv._kick_at() - 0.12:
				ran += 1
				if not tv._covered(eye, s.oval.ball.global_position, men) \
						and not tv._covered(eye, s.bone("pelvis") - Vector3.UP * 0.3, men):
					open += 1
			elif tv._replay_t < tv._kick_at() + 0.12:
				struck += 1
				if not tv._covered(eye, s.oval.ball.global_position, men) \
						and not tv._covered(eye, s.bone("pelvis"), men):
					clear += 1
			if tv._replay_t < tv._kick_at() + 0.5:
				for b in ["head", "ball_l", "ball_r"]:
					shown = shown and tv.camera.is_position_in_frustum(s.bone(b))
				var ring: Vector3 = s.oval.players[s.who]["ring"].global_position
				under = maxf(under, Vector2(ring.x, ring.z).distance_to(Vector2(s.bone("pelvis").x, s.bone("pelvis").z)))
			var since: float = tv._replay_t - tv._kick_at()
			if since > -0.12 and since < 0.08 and foot_was != Vector3.INF:
				steps.append(s.bone(boot_bone).distance_to(foot_was))
			foot_was = s.bone(boot_bone)
			if since >= 0.0 and boot == INF:
				# The very moment of the kick, which falls between two of the replay's pictures.
				var held := [tv._replay_t, tv._r_aim, tv._r_width]
				tv._replay_t = tv._kick_at()
				tv._play_replay(0.0)
				boot = s.bone(boot_bone).distance_to(s.oval.ball.global_position)
				tv._replay_t = held[0]
				tv._r_aim = held[1]
				tv._r_width = held[2]
		elif seen:
			s.step()
			tv.frame(s.DT, s.DT)
			var after: Vector3 = s.oval.players[s.who]["ring"].global_position
			back = Vector2(after.x, after.z).distance_to(Vector2(s.bone("pelvis").x, s.bone("pelvis").z))
			break
	_check(back < 0.25, "%s: his ring is under him again after the replay (%.2f m off)" % [name, back])
	_check(seen and near < 0.05, "%s: the replay has him where he kicked it (%.2f m off)" % [name, near])
	_check(shown, "%s: the replay has all of him in the picture as he kicks and follows through" % name)
	_check(ball, "%s: the replay has the ball in the picture all the way" % name)
	_check(struck > 0 and clear * 3 >= struck * 2,
			"%s: the replay sees him strike it, past the posts and the men (%d of %d pictures)" % [name, clear, struck])
	_check(ran > 20 and open * 10 >= ran * 9,
			"%s: the replay sees his run-up, the man on the mark not in front of him (%d of %d pictures)" % [name, open, ran])
	_check(under < 0.1, "%s: the replay has his ring under him (%.2f m off)" % [name, under])
	_check(boot < 0.15, "%s: the replay has the ball on his boot as he kicks it (%.2f m off)" % [name, boot])
	var even := steps.size() > 3
	for j in range(1, steps.size()):
		even = even and minf(steps[j - 1], steps[j]) > 0.4 * maxf(steps[j - 1], steps[j])
	_check(even, "%s: the replay has his boot swing through the ball, never stopped nor jumping (%s m a picture)" % [name, _list(steps)])
	s.give_back()
	world.queue_free()


## Nobody is in the way of the ball: it leaves his boot low, and flew through the man standing 2 m in front of him.
## The man on the mark is there, close to him, before the run-up starts and stands still until the ball has gone.
func _test_clear() -> void:
	for spot in [Vector2.INF, Vector2(5.0, 25.0), Vector2(8.0, 18.0), Vector2(12.0, 22.0)]:
		for foot in ["R", "L"]:
			for side in [0, 1]:
				var s = _stage(side, foot == "L", "pocket", true, foot, spot)
				var d: MatchDirector = s.director
				var name := "%s foot, side %d%s" % [foot, side, "" if spot == Vector2.INF else " from %d m out, %d across" % [spot.x, spot.y]]
				var least := INF
				var was := Vector2.INF
				var stander := -1
				var stood := Vector2.INF
				var shuffle := 0.0
				for i in range(900):
					s.step()
					if s.beat() == "goal" and was == Vector2.INF and str(s.phase().get("t", "")) in ["hold", "flight"]:
						stander = int(s.phase().get("on_mark", stander))
						if stander >= 0:
							stood = d.tokens[stander]["pos"] if stood == Vector2.INF else stood
							shuffle = maxf(shuffle, stood.distance_to(d.tokens[stander]["pos"]))
					if s.beat() != "goal" or str(d.ball["mode"]) != "flight":
						if was != Vector2.INF:
							break
						continue
					was = d.ball["from"] if was == Vector2.INF else was
					for t in d.tokens:
						# (Over 3.3 m up it is over any man's hands: a 188 cm man's reach and a 0.74 m jump.)
						if int(t["id"]) != s.who and float(d.ball["h"]) < 3.3:
							var on := Geometry2D.get_closest_point_to_segment(t["pos"], was, d.ball["pos"])
							least = minf(least, on.distance_to(t["pos"]))
					was = d.ball["pos"]
				_check(least > 1.4 and least < INF, "%s: the ball goes past everyone (%.2f m off the nearest man's middle)" % [name, least])
				_check(stander >= 0 and int(d.tokens[stander]["side"]) != side, "%s: one of the other side stands the mark" % name)
				var off := stood.distance_to(d._snap_man["mark"])
				_check(off > 3.5 and off < 5.6, "%s: he stands about 4 m off the boot (%.2f m from the kicker)" % [name, off])
				_check(shuffle < 0.02, "%s: he doesn't move from the start of the run-up until the ball has gone (%.3f m)" % [name, shuffle])
				s.give_back()


## A set shot that isn't a snap (a right-footer's drop punt from the right pocket) leaves no strike of its own, and
## its replay has the ball leave from where he was drawn kicking it.
func _test_other_kick() -> void:
	var s = _stage(0, true, "pocket", true, "R")
	var world := SubViewport.new()
	world.own_world_3d = true
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	s.build(world)
	var tv := Oval3DBroadcast.new(s.oval)
	var strikes := 0
	var kicked := -1.0
	var kept := INF
	for i in range(600):
		s.step()
		tv.frame(s.DT, s.DT)
		strikes += 0 if s.oval.anim.strike.is_empty() else 1
		if kicked < 0.0 and s.beat() == "goal" and str(s.phase().get("t", "")) == "flight":
			kicked = s.director.time
		if tv.replaying:
			kept = tv._kick_at()
			break
	_check(strikes == 0, "a drop punt is not taken for a snap")
	_check(kicked >= 0.0 and is_equal_approx(kept, kicked), "a drop punt's replay keeps the kick when the match had it (%.3f, %.3f)" % [kept, kicked])
	s.give_back()
	world.queue_free()


func _list(a: Array[float]) -> String:
	return ", ".join(a.map(func(x: float) -> String: return "%.2f" % x))


## As drawn: the whole clip plays at its own pace; no spin, no jump, the planted boot stays put and the ball
## is in his hand or falling to his boot until he kicks it.
func _test_drawn(foot: String) -> void:
	var s = _stage(0, foot == "L", "pocket", true, foot)
	var clip := Oval3DAnim.SNAP_LEFT if foot == "L" else Oval3DAnim.SNAP
	var boot_bone := "ball_l" if foot == "L" else "ball_r"
	var plant_bone := "ball_r" if foot == "L" else "ball_l"
	var world := SubViewport.new()
	world.own_world_3d = true
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	s.build(world)
	if not s.oval.anim._moments.has(clip):
		print("SKIP: the private snap clip is not on this machine (docs/EPIC_ASSETS.md)")
		_check(true, "skipped")
		s.give_back()
		world.queue_free()
		return
	var first := -1.0
	var last := 0.0
	var spin := 0.0
	var jump := 0.0
	var fastest := 0.0
	var slowest := INF
	var plant: Array = []
	var hands := 0.0
	var contact := Vector3.INF
	var gone := -1.0
	var back := 0.0
	var stood := -1
	var slip := 0.0
	var turn := Vector3.ZERO    # how the ball turns in a picture of its flight, off his boot
	var ball_was := Quaternion()
	var flying := false
	var way := Vector3.ZERO     # the way it flies
	var leap := 0.0             # the furthest the ball goes in a picture, in his hands and down to where the boot meets it
	var hitch := 0.0            # the most that changes from one picture to the next, up to the boot
	var step_was := -1.0
	var ball_at := Vector3.INF
	var mark_was := {}          # the man on the mark as drawn when the run-up starts: his boots, and the way he faces
	var mark_moved := 0.0
	var mark_faces := 0.0       # degrees between the way he faces and the kicker
	var mark_yaw := INF
	var mark_spin := 0.0        # the most degrees he turns in a picture once he stands on his spot
	var was := {}
	for i in range(1500):
		s.step()
		var stander := int(s.phase().get("on_mark", -1))
		if stander >= 0:
			var faces: float = (s.oval.players[stander]["node"] as Node3D).rotation.y
			if mark_yaw != INF and (s.director.tokens[stander]["vel"] as Vector2).length() < 0.02:
				mark_spin = maxf(mark_spin, rad_to_deg(absf(angle_difference(mark_yaw, faces))))
			mark_yaw = faces
		if s.beat() == "goal" and stander >= 0:
			var fig: Dictionary = s.oval.players[stander]
			var skel: Skeleton3D = fig["skel"]
			var boots: Array = ["foot_l", "foot_r"].map(func(b: String) -> Vector3: return skel.global_transform * skel.get_bone_global_pose(skel.find_bone(b)).origin)
			if mark_was.is_empty():
				mark_was = {"boots": boots}
			for b in range(2):
				mark_moved = maxf(mark_moved, (boots[b] as Vector3).distance_to(mark_was["boots"][b]))
			var to: Vector3 = s.bone("pelvis") - (fig["node"] as Node3D).global_position
			mark_faces = maxf(mark_faces, rad_to_deg(absf(angle_difference((fig["node"] as Node3D).rotation.y, atan2(to.x, to.z)))))
		var lining: bool = s.beat() == "mark" and str(s.phase().get("snap", "")) == "line_up"
		var on: bool = s.clip() == clip
		if last > 0.0 and not s.beat() in ["mark", "goal"]:
			break
		if not (lining or on or last > 0.0):
			was = {}
			continue
		var now := {"yaw": s.yaw(), "hips": s.bone("pelvis"), "t": s.clip_t(), "on": on, "foot": s.bone(boot_bone)}
		if on and last <= 0.2 and not was.is_empty():
			slip = maxf(slip, (now["foot"] as Vector3).distance_to(was["foot"]))
		if not was.is_empty():
			spin = maxf(spin, absf(angle_difference(was["yaw"], now["yaw"])))
			var went := (now["hips"] as Vector3).distance_to(was["hips"])
			if lining:
				# Once he has pulled up from the mark, and is down out of its clip, how fast he goes back to his spot.
				stood = i if stood < 0 and went < 0.13 and s.clip() == "" else stood
				if stood >= 0:
					back = maxf(back, went)
			if on:
				jump = maxf(jump, (now["hips"] as Vector3).distance_to(was["hips"]))
			if on and was["on"]:
				fastest = maxf(fastest, float(now["t"]) - float(was["t"]))
				if float(now["t"]) < 1.5:
					slowest = minf(slowest, float(now["t"]) - float(was["t"]))
		was = now
		if not on:
			continue
		if first < 0.0:
			first = now["t"]
		last = now["t"]
		if last > 0.95 and last < 1.6:
			plant.append(s.bone(plant_bone))
		if last < 0.75:
			hands = maxf(hands, minf(s.oval.ball.global_position.distance_to(s.bone("hand_r")), s.oval.ball.global_position.distance_to(s.bone("hand_l"))))
		if last < 1.0:
			contact = now["hips"]
		elif gone < 0.0 and s.oval.ball.global_position.distance_to(s.bone(boot_bone)) > 0.8:
			gone = last
		if flying and str(s.director.ball["mode"]) == "flight" and turn == Vector3.ZERO:
			var q: Quaternion = s.oval.ball.quaternion * ball_was.inverse()
			q = -q if q.w < 0.0 else q
			turn = q.get_axis() * q.get_angle()
			var line: Vector2 = (s.director.ball["to"] as Vector2) - (s.director.ball["from"] as Vector2)
			way = Vector3(line.x, 0.0, line.y).normalized()
		if ball_at != Vector3.INF and not flying:
			var met: Vector3 = s.oval.ball.global_position
			if str(s.director.ball["mode"]) == "flight":
				# This picture has it off the boot already: to where they met.
				var off: Vector2 = s.director.ball["from"]
				met = s.oval.global_transform * Vector3(off.x, float(s.director.ball["h0"]), off.y)
			elif last < 1.0:
				hitch = maxf(hitch, absf(met.distance_to(ball_at) - step_was) if step_was >= 0.0 else 0.0)
				step_was = met.distance_to(ball_at)
			leap = maxf(leap, met.distance_to(ball_at))
		ball_at = s.oval.ball.global_position
		flying = last > 1.0 and str(s.director.ball["mode"]) == "flight"
		ball_was = s.oval.ball.quaternion
	_check(not mark_was.is_empty() and mark_moved < 0.05, "the man on the mark keeps his boots where they are through the run-up (%.3f m)" % mark_moved)
	_check(mark_spin > 0.0 and mark_spin < 16.0, "the man on the mark shuffles round to him, never spins (%.0f degrees in a picture at most)" % mark_spin)
	_check(mark_faces < 45.0, "the man on the mark faces the kicker (%.0f degrees off at most)" % mark_faces)
	_check(first >= 0.0 and first < 0.15, "the run-up plays from its start (from %.2f s)" % first)
	_check(slip < 0.06, "his feet stay put as it starts (%.2f m)" % slip)
	_check(last > 2.0, "the follow-through plays out (to %.2f s)" % last)
	_check(stood >= 0 and back < 0.16, "he walks back to his spot (%.2f m in a frame)" % back)
	_check(gone > 0.0 and gone < 1.0 + 3.0 * Oval3DAnim.MOVE_SPEED / s.FPS, "the ball is gone off his boot (by %.2f s)" % gone)
	_check(rad_to_deg(spin) < 25.0, "he never spins (%.0f degrees in a frame)" % rad_to_deg(spin))
	_check(jump < 0.25, "he never jumps (%.2f m in a frame)" % jump)
	var pace: float = Oval3DAnim.MOVE_SPEED / s.FPS
	_check(fastest < 1.2 * pace and slowest > 0.8 * pace,
			"the clip keeps its pace, no picture held or skipped (%.3f to %.3f s in a frame)" % [slowest, fastest])
	# As filmed: 5.75 turns a second, its top going back, tilted to the side of the boot that hit it.
	var hand := -1.0 if foot == "L" else 1.0
	_check(absf(rad_to_deg(turn.length()) - 5.75 * 360.0 * pace) < 6.0, "the ball spins as filmed (%.0f degrees in a frame)" % rad_to_deg(turn.length()))
	_check(turn.normalized().dot(way.cross(Vector3.UP)) > 0.5 and turn.normalized().dot(way) * hand > 0.7,
			"the ball turns over backwards and to his own side (%s)" % turn.normalized())
	# Aimed at the wrong spot it fell behind him and leapt 1.8 m to the boot.
	_check(leap < 0.4, "the ball falls on to his boot, no leap (%.2f m in a frame at most)" % leap)
	# Started from where his hand had moved on to, the fall began with a 0.16 m hitch.
	_check(hitch < 0.1, "the ball leaves his hand and falls evenly (%.2f m more or less from one picture to the next)" % hitch)
	_check(hands < 0.35, "the ball is in his hands until he lets it go (%.2f m)" % hands)
	var slid := 0.0
	for q in plant:
		slid = maxf(slid, Vector2(q.x, q.z).distance_to(Vector2(plant[0].x, plant[0].z)))
	_check(not plant.is_empty() and slid < 0.06, "his planted boot stays put through the kick (%.3f m)" % slid)
	var spot: Vector2 = s.director._loc(s.MARK)
	_check(contact != Vector3.INF and Vector2(contact.x, contact.z).distance_to(spot) < 0.5, "he kicks from his mark")
	s.give_back()
	world.queue_free()
