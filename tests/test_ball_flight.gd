extends RefCounted
## The ball in the 3D match flies, bounces and rolls as a real one does (scripts/ui/match/BallPath.gd, the brain's ball):
## kicks take as long as real ones timed off film (docs/research/BALL_FLIGHT.md), one nobody takes bounces and runs on
## until it stops, a ball knocked loose stops where the match has it, and none goes through the fence. Then the director's
## words of 24 Dec 2026 on when a kick goes high or low, each kick staged (tools/visual/ball_flight_stage.gd) and
## watched, and what is drawn: it never jumps, never stops dead and goes end over end.
## Run through tests/run_ball_flight_tests.gd. No match is played. Seeded by design: nothing random runs.

const Ran := preload("res://tests/functions_ran.gd")
const STAGE := "res://tools/visual/ball_flight_stage.gd"
const DT := 1.0 / 60.0

var failures: Array[String] = []
var checks := 0
var _seen := {}


func run() -> void:
	_t("_test_kicks_take_as_long_as_real_ones")
	_t("_test_it_gets_there_then")
	_t("_test_it_bounces_and_rolls")
	_t("_test_it_skids_then_kicks_up")
	_t("_test_its_bounces_can_be_read_ahead")
	_t("_test_a_kick_nobody_takes_stops_where_the_play_has_it")
	_t("_test_a_loose_ball_stops_where_the_play_has_it")
	_t("_test_it_comes_back_off_the_fence")
	for which in ["lead", "over", "pack", "drive", "scrub", "missed", "goal", "behind"]:
		_seen[which] = _watch(which)
	_t("_test_low_to_a_lead")
	_t("_test_over_the_man_in_front")
	_t("_test_to_a_pack_by_his_leg_and_who_is_under_it")
	_t("_test_under_pressure")
	_t("_test_shots_at_goal")
	_t("_test_never_a_dead_stop")
	for which in ["pack", "missed"]:
		await _t("_test_drawn", [which])
	print(Ran.line("Ball flight", self))


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: ", what)


# ---------------------------------------------------------------------------
# The ball's way on its own
# ---------------------------------------------------------------------------
func _test_kicks_take_as_long_as_real_ones() -> void:
	# Low and fast: Jeff Farmer's passes of 27 and 30 m took 1.5 and 1.6 s.
	for row in [[27.0, 1.5], [30.0, 1.6]]:
		var secs := BallPath.low_secs(row[0])
		_check(absf(secs - row[1]) < 0.25, "a low %d m kick is %.2f s in the air (%.1f on film)" % [row[0], secs, row[1]])
	# High: long kicks to a contest of about 45 m took 2.8 to 3.6 s, the highest leaving at about 50 degrees.
	var high := BallPath.up_secs(45.0, MatchDirector.FLOAT_UP)
	var most := BallPath.up_secs(45.0, MatchDirector.FLOAT_MOST)
	_check(high > 2.8 and high < 3.6 and most > high and most < 3.8, "a floated 45 m kick is %.2f s in the air, %.2f at most" % [high, most])
	var low := _top(BallPath.flown(Vector2.ZERO, 1.0, Vector2(30, 0), 1.0, BallPath.low_secs(30.0)))
	var up := _top(BallPath.flown(Vector2.ZERO, 1.0, Vector2(45, 0), 1.0, high))
	_check(low < 5.0 and up > 12.0, "a bullet gets %.1f m up, a floater %.1f" % [low, up])
	# Set shots of 45 to 50 m take about 3 s.
	var shot := BallPath.up_secs(47.0, MatchDirector.SET_SHOT_UP)
	_check(shot > 2.8 and shot < 3.2, "a 47 m set shot is %.2f s in the air" % shot)
	# A man who can only just kick it that far can only float it; one with a bigger leg can drive it.
	var weak := BallPath.drive_secs(43.0, BallPath.leg(43.0))
	var strong := BallPath.drive_secs(43.0, BallPath.leg(57.0))
	_check(weak > strong + 0.6, "43 m: the short kick takes %.2f s at his lowest, the long one %.2f" % [weak, strong])


func _test_it_gets_there_then() -> void:
	for row in [[30.0, 1.5], [30.0, 2.8], [45.0, 3.3], [50.0, 3.0]]:
		var to := Vector2(-20, 10) + Vector2(row[0], 0).rotated(0.7)
		var p := BallPath.flown(Vector2(-20, 10), 1.0, to, 2.4, row[1])
		var at := p.at(row[1])
		_check(at.distance_to(Vector3(to.x, to.y, 2.4)) < 0.1, "%d m in %.1f s: %.2f m off where it was sent"
				% [row[0], row[1], at.distance_to(Vector3(to.x, to.y, 2.4))])
		_check(p.lands() > row[1], "...and it is still in the air there")


func _test_it_bounces_and_rolls() -> void:
	for up in [0.0, 45.0]:
		var secs := BallPath.up_secs(35.0, up) if up > 0.0 else BallPath.low_secs(35.0)
		var p := BallPath.flown(Vector2.ZERO, 1.0, Vector2(35, 0), BallPath.BALL_R, secs, BallPath.backspin(Vector2.RIGHT))
		var rows := _along(p, p.stops())
		var hops := 0
		for i in range(1, rows.size() - 1):
			hops += int(rows[i].z > rows[i - 1].z and rows[i].z >= rows[i + 1].z and rows[i].z > 0.2 and i * DT > p.lands())
		_check(hops >= 2, "%s: it bounces again and again (%d times over 0.2 m)" % [up, hops])
		_check(p.stops() - p.lands() > 1.5, "%s: it is %.1f s stopping after it lands" % [up, p.stops() - p.lands()])
		_check(_slowest_stop(p) < 0.5, "%s: it rolls to a stop (its last step but one at %.2f m/s)" % [up, _slowest_stop(p)])
		_check(_lowest(p) > 0.05, "%s: it never goes into the grass (its middle %.2f m up at its lowest)" % [up, _lowest(p)])


## As Akermanis bounced it in 2005 (docs/research/BALL_FLIGHT.md): out of his hands 0.85 m up at 8.1 m/s, turning back at
## 13 rad/s, it goes on at 6.6 m/s off the grass, skids, then an end digs in and kicks it up to 0.6 m.
func _test_it_skids_then_kicks_up() -> void:
	var kicked := 0
	var skids := 0
	var most := 0.0
	for tilt in range(0, 180, 10):
		var axis := Vector3(cos(deg_to_rad(tilt)), 0.0, sin(deg_to_rad(tilt)))
		var p := BallPath.let_go(Vector2.ZERO, 0.85, Vector3(8.1, 0.0, 0.0), axis, BallPath.backspin(Vector2.RIGHT, 13.0))
		var on := p.pace(p.lands() + 0.05).length()
		_check(on > 5.0 and on < 7.4, "%d degrees: it goes on at %.1f m/s off the grass (6.6 on film)" % [tilt, on])
		var hops := p.bounces(0.0)
		skids += int(hops[0]["h"] < 0.3)
		for i in range(1, hops.size()):
			if hops[i]["h"] > hops[i - 1]["h"] + 0.1:
				kicked += 1
				break
		for b in hops.slice(1):
			most = maxf(most, b["h"])
		var spot := 0.0
		for i in int((p.stops() - p.lands()) / DT):
			spot += DT * float(p.pace(p.lands() + i * DT).length() < 0.2 and p.at(p.lands() + i * DT).z > 0.25)
		_check(spot < 1.2, "...and hardly hops on the spot (%.2f s)" % spot)
	_check(skids >= 6 and kicked >= 4, "of 18 ways it lies, %d skid low and %d then kick up higher" % [skids, kicked])
	_check(most > 0.45, "...up to a man's knee or hands (%.2f m; 0.6 on film)" % most)


## Director 24 Dec 2026: "players will time their grab when the ball has kicked up into an easier grabbing position".
func _test_its_bounces_can_be_read_ahead() -> void:
	var p := BallPath.flown(Vector2.ZERO, 1.0, Vector2(35, 0), BallPath.BALL_R, BallPath.low_secs(35.0), BallPath.backspin(Vector2.RIGHT))
	var hops := p.bounces(0.0)
	_check(hops.size() >= 3, "%d bounces to choose from" % hops.size())
	var last := 0.0
	for b in hops:
		_check(b["t"] > last and b["top_t"] >= b["t"], "one at %.2f s, highest at %.2f, after the one before at %.2f" % [b["t"], b["top_t"], last])
		_check(p.at(b["t"]).z < 0.25, "...off the grass (its middle %.2f m up)" % p.at(b["t"]).z)
		_check(absf(p.at(b["top_t"]).z - b["h"]) < 0.02 and p.spot(b["top_t"]).distance_to(b["top_at"]) < 0.02,
				"...and it is where he was told, %.2f m up" % b["h"])
		last = b["t"]
	_check(p.bounces(hops[0]["t"]).size() == hops.size() - 1, "once it has bounced that one is gone")


func _test_a_kick_nobody_takes_stops_where_the_play_has_it() -> void:
	for d in [8.0, 15.0, 25.0, 40.0, 55.0]:
		for up in [MatchDirector.SCRUB_UP, 45.0]:
			var rest := Vector2(-10, 0) + Vector2(d, 0).rotated(-0.4)
			var p := BallPath.short(Vector2(-10, 0), 1.0, rest, func(x: float) -> float: return BallPath.up_secs(x, up))
			_check(p.stop().distance_to(rest) < 0.05 and p.stops() > p.lands() + 0.3,
					"%d m at %d degrees: lands at %.1f s, stops %.2f m off at %.1f s" % [d, up, p.lands(), p.stop().distance_to(rest), p.stops()])


func _test_a_loose_ball_stops_where_the_play_has_it() -> void:
	for h in [0.09, 1.0, 2.4]:
		for d in [2.0, 6.0, 12.0]:
			for secs in [1.0, 3.0]:
				var to := Vector2(5, 5) + Vector2(d, 0).rotated(2.0)
				var p := BallPath.rolled(Vector2(5, 5), h, to, secs, MatchDirector._knock_axis(int(d), 1))
				_check(p.stop().distance_to(to) < 0.05, "%.1f m from %.1f up: it stops %.2f m off" % [d, h, p.stop().distance_to(to)])
				_check(_slowest_stop(p) < 0.5 and _lowest(p) > 0.05, "...rolling to it, out of the grass")
	var still := BallPath.let_go(Vector2.ZERO, 1.0, Vector3.ZERO, MatchDirector._knock_axis(3))
	_check(still.lands() > 0.35 and still.lands() < 0.5 and still.stops() > still.lands() + 0.3,
			"a dropped ball falls in %.2f s and bounces until %.2f" % [still.lands(), still.stops()])


func _test_it_comes_back_off_the_fence() -> void:
	var line := Vector2(MatchMotion.GOAL_X, 3.0)
	var p := BallPath.flown(line - Vector2(40, 0), 1.0, line + Vector2(MatchDirector.SHOT_PAST, 0), BallPath.BALL_R, BallPath.low_secs(43.0),
			BallPath.backspin(Vector2.RIGHT))
	# The fence is round the boundary, which bows out behind the goals.
	var fence := MatchMotion.HALF_LEN + GroundModels.FENCE - line.x
	var out := 0.0
	for r in _along(p, p.stops()):
		out = maxf(out, r.x - line.x)
	_check(out < fence + BallPath.CROWD + 0.5, "a low shot gets %.1f m past the line, the fence %.1f: the front of the crowd at most"
			% [out, fence])
	# One that runs into it along the grass comes back.
	p = BallPath.let_go(line, 0.2, Vector3(14.0, 0.0, 0.0))
	out = 0.0
	for r in _along(p, p.stops()):
		out = maxf(out, r.x - line.x)
	_check(out > 1.0 and out < fence + 0.1, "a ball along the grass gets %.1f m past the line, the fence %.1f" % [out, fence])
	_check(p.stop().x - line.x < out - 0.3, "...and comes back off it (it stops %.1f m past)" % (p.stop().x - line.x))


# ---------------------------------------------------------------------------
# When it goes high and when it goes low
# ---------------------------------------------------------------------------
func _test_low_to_a_lead() -> void:
	var k: Dictionary = _seen["lead"]
	_check(k["up"] < 28.0 and k["top"] < 7.0, "to a lead it is low and fast: %d degrees, %.1f m up, %.1f s for %.0f m"
			% [k["up"], k["top"], k["secs"], k["far"]])
	_check(k["taken"], "...and he takes it before it is on the grass")


func _test_over_the_man_in_front() -> void:
	var k: Dictionary = _seen["over"]
	_check(k["over_him"] > MatchDirector.HANDS_UP, "the ball is %.1f m up over the man in front of him" % k["over_him"])
	_check(k["top"] > (_seen["lead"] as Dictionary)["top"] or k["up"] > 20.0, "...looped over him (%d degrees)" % k["up"])


func _test_to_a_pack_by_his_leg_and_who_is_under_it() -> void:
	var ours: Dictionary = _seen["pack"]
	var theirs: Dictionary = _seen["drive"]
	_check(ours["up"] > 40.0 and ours["top"] > 10.0 and ours["secs"] > 2.7, "for his own tall in the pack he floats it: %d degrees, %.1f m up, %.1f s"
			% [ours["up"], ours["top"], ours["secs"]])
	_check(theirs["up"] < 28.0 and theirs["secs"] < 2.4, "with only theirs under it he drives it: %d degrees, %.1f s"
			% [theirs["up"], theirs["secs"]])


func _test_under_pressure() -> void:
	var k: Dictionary = _seen["scrub"]
	_check(k["rest"] - k["lands_at"] > 4.0 and k["top"] < 2.5, "with a tackler on him he scrubs it along the ground: %.1f m up, down after %.0f m of %.0f"
			% [k["top"], k["lands_at"], k["rest"]])
	var free: Dictionary = _seen["missed"]
	_check(free["up"] > 40.0 and free["top"] > 8.0, "with room and nobody free it is high: %d degrees, %.1f m up" % [free["up"], free["top"]])


func _test_shots_at_goal() -> void:
	for which in ["goal", "behind"]:
		var k: Dictionary = _seen[which]
		_check(k["secs"] > 2.6 and k["secs"] < 3.4, "a set shot of %.0f m is %.1f s to the line" % [k["far"], k["secs"]])
		_check(k["line_h"] > 0.1 and k["line_h"] < 6.0, "...crossing it %.1f m up" % k["line_h"])


func _test_never_a_dead_stop() -> void:
	var k: Dictionary = _seen["missed"]
	_check(k["hops"] >= 1 and k["ran"] > 3.0, "a ball nobody marks bounces (%d) and runs on %.1f m" % [k["hops"], k["ran"]])
	for which in _seen:
		_check((_seen[which] as Dictionary)["stuck"] == 0.0, "%s: it never stops dead (%.2f s dead still off a flight)" % [which, _seen[which]["stuck"]])


# ---------------------------------------------------------------------------
# What is drawn
# ---------------------------------------------------------------------------
func _test_drawn(which: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var s = load(STAGE).new()
	s.stage(which)
	s.build(tree.root)
	s.oval.set_process(false)
	var m := {"was": Vector3.INF, "step": Vector3.INF, "leap": 0.0, "low": INF, "turn": 0.0, "n": 0, "axis": Vector3.ZERO, "off": 0.0}
	var fly := false
	for f in 3000:
		await tree.process_frame
		s.step(DT)
		var b: Dictionary = s.director.ball
		var at: Vector3 = s.oval.ball.position
		var axis: Vector3 = s.oval.ball.quaternion * Vector3.BACK
		if s._put and b["mode"] == "flight":
			fly = true
		elif fly and not b["mode"] in ["flight", "loose"]:
			break
		if fly and m["was"] != Vector3.INF:
			m["leap"] = maxf(m["leap"], at.distance_to(m["was"]))
			m["low"] = minf(m["low"], at.y)
			if b["mode"] == "flight" and float(b["t"]) > 0.4:
				m["n"] += 1
				m["turn"] += acos(clampf(absf(axis.dot(m["axis"])), 0.0, 1.0))
				m["off"] = maxf(m["off"], at.distance_to(Vector3(b["pos"].x, b["h"], b["pos"].y)) if float(b["t"]) < float(b["dur"]) - 0.6 else 0.0)
		m["was"] = at
		m["axis"] = axis
		if fly and b["mode"] == "loose" and not s.director._ball_going():
			break
	var pace: float = m["leap"] / DT / MatchDirector.TEMPO
	_check(pace < 40.0, "%s: drawn, it never jumps (%.1f m/s at its fastest)" % [which, pace])
	_check(m["low"] > 0.05, "%s: ...nor goes into the grass (%.2f m)" % [which, m["low"]])
	var turns: float = m["turn"] / maxf(m["n"], 1.0) / DT / MatchDirector.TEMPO
	_check(absf(turns - BallPath.TURNS) < 4.0, "%s: ...and goes end over end at %.0f rad/s (%.0f measured)" % [which, turns, BallPath.TURNS])
	_check(m["off"] < 0.05, "%s: ...on the match's own line (%.2f m off)" % [which, m["off"]])
	s.oval.queue_free()


# ---------------------------------------------------------------------------
## One staged kick watched from the boot until somebody has it or it lies still, with nothing drawn.
func _watch(which: String) -> Dictionary:
	var s = load(STAGE).new()
	s.stage(which)
	var k := {"up": 0.0, "top": 0.0, "secs": 0.0, "far": 0.0, "taken": false, "over_him": 0.0, "lands_at": 0.0, "rest": 0.0,
			"line_h": 0.0, "hops": 0, "ran": 0.0, "stuck": 0.0}
	var from := Vector2.INF
	var path: BallPath
	var was := []
	for f in 3000:
		s.step(DT)
		var b: Dictionary = s.director.ball
		if path == null:
			if s._put and b["mode"] == "flight":
				path = b["path"]
				from = b["from"]
				var v := (path.at(BallPath.STEP) - path.at(0.0)) / BallPath.STEP
				k["up"] = rad_to_deg(atan2(v.z, Vector2(v.x, v.y).length()))
				k["secs"] = b["dur"]
				k["far"] = from.distance_to(b["to"])
				k["top"] = path.top(b["dur"])
				k["line_h"] = path.at(b["dur"]).z
				k["lands_at"] = path.spot(path.lands()).distance_to(from)
				k["rest"] = path.stop().distance_to(from)
				if which == "over":
					k["over_him"] = path.at(path.when((s.at(s.men["F"]) as Vector2).distance_to(from))).z
			continue
		if not b["mode"] in ["flight", "loose"]:
			k["taken"] = b["mode"] == "held" and float(b["t"]) <= path.lands()
			break
		if b["mode"] == "loose":
			k["ran"] = maxf(k["ran"], (b["pos"] as Vector2).distance_to(path.spot(path.lands())))
			if was.size() == 2 and was[1] > was[0] and was[1] >= b["h"] and was[1] > 0.2:
				k["hops"] += 1
			if not s.director._ball_going():
				break
		if was.size() > 0 and b["mode"] == "loose" and (b["vel"] as Vector2).length() < 0.01 and absf(float(b["h"]) - float(was[-1])) < 0.001 \
				and float(b["t"]) < path.stops() - 0.1:
			k["stuck"] += DT
		was.append(b["h"])
		if was.size() > 2:
			was.pop_front()
	_check(path != null, "%s: he kicks it" % which)
	print("  %s: %s" % [which, k])
	return k


func _along(p: BallPath, secs: float) -> Array[Vector3]:
	var rows: Array[Vector3] = []
	for i in int(secs / DT) + 2:
		rows.append(p.at(i * DT))
	return rows


func _top(p: BallPath) -> float:
	return p.top(p.lands())


func _lowest(p: BallPath) -> float:
	var low := INF
	for r in _along(p, p.stops()):
		low = minf(low, r.z)
	return low


## How fast it is going just before it stops, m/s.
func _slowest_stop(p: BallPath) -> float:
	return p.pace(p.stops() - 2.0 * BallPath.STEP).length()
