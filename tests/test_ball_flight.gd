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
## m/s a rolling ball loses each second (director 9 Dec 2026), and the pace the one landing measured on film went on at
## (Akermanis 2005, docs/research/BALL_FLIGHT.md): nothing faster is held to more than that one showed.
const ROLL_SLOWS := 6.3
const EASES := 0.25
const FILMED_ON := 6.6
const LIES := 1.5

var failures: Array[String] = []
var checks := 0
var _seen := {}


func run() -> void:
	_t("_test_kicks_take_as_long_as_real_ones")
	_t("_test_it_gets_there_then")
	_t("_test_it_bounces_and_rolls")
	_t("_test_it_skids_then_kicks_up")
	_t("_test_the_grass_turns_it_over")
	_t("_test_a_high_kick_hops_as_high_as_a_real_one")
	_t("_test_a_hard_landing_goes_on_as_real_ones_do")
	_t("_test_a_ball_kicked_along_the_ground_stops_where_a_real_one_does")
	_t("_test_its_bounces_can_be_read_ahead")
	_t("_test_a_drop_punt_leaves_as_real_ones_do")
	_t("_test_a_drop_punt_kicks_off_to_a_side")
	_t("_test_every_drop_punt_leaves_that_way")
	_t("_test_how_near_goes_with_where_he_is_going")
	_t("_test_a_kick_nobody_takes_stops_where_the_play_has_it")
	_t("_test_a_loose_ball_stops_where_the_play_has_it")
	_t("_test_it_comes_back_off_the_fence")
	_t("_test_it_lies_on_their_laps")
	for which in ["lead", "over", "pack", "drive", "scrub", "missed", "rolls", "goal", "behind"]:
		_seen[which] = _watch(which)
	_t("_test_low_to_a_lead")
	_t("_test_over_the_man_in_front")
	_t("_test_to_a_pack_by_his_leg_and_who_is_under_it")
	_t("_test_under_pressure")
	_t("_test_shots_at_goal")
	for shot in [["behind", false], ["goal", false], ["goal", true]]:
		_t("_test_a_shot_is_seen_to_come_down", shot)
	_t("_test_never_a_dead_stop")
	_t("_test_he_gets_to_a_loose_ball")
	for which in ["pack", "missed", "bullet", "lead"]:
		await _t("_test_drawn", [which])
	for turn in [0.0, 172.0, -172.0]:
		_t("_test_a_handball_on_the_run_goes_straight", [turn, 0.0])
	for side in [100.0, -100.0]:
		_t("_test_a_handball_on_the_run_goes_straight", [0.0, side])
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
	var shot := BallPath.up_secs(47.0, MatchDirector.SHOT_UP)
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
		_check(_eases_to_a_stop(p), "%s: it rolls to a stop (at %.2f m/s a quarter of a second before)" % [up, _before_it_stops(p)])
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


## The grass that slows it turns it over: it never slides on along the grass like a puck, nor hops on without turning
## (critic of the films, 24 Dec 2026). On film one going on at 6.6 m/s tumbled at 32 rad/s.
func _test_the_grass_turns_it_over() -> void:
	# Pushed flat along the grass, not turning.
	var pushed := BallPath.rolled(Vector2.ZERO, BallPath.BALL_R, Vector2(8, 0), 1.6)
	var began := INF
	for i in int(pushed.stops() / DT):
		if pushed.at(i * DT).z > BallPath.BALL_R + 0.03:
			began = i * DT
			break
	_check(began < 0.3, "pushed along the grass it is up on its end after %.2f s" % began)
	# Let go as the ball on film was, it comes off the grass tumbling as that one did.
	for tilt in [-40, -30, 20, 30, 40]:
		var a := deg_to_rad(tilt)
		var p := BallPath.let_go(Vector2.ZERO, 0.85, Vector3(8.1, 0.0, 0.0), Vector3(cos(a), 0.0, sin(a)), BallPath.backspin(Vector2.RIGHT, 13.0))
		var turns := p.turning(p.lands() + DT).length()
		_check(turns > 18.0 and turns < 40.0, "let go at %d degrees it comes off the grass at %.0f rad/s (32 on film)" % [tilt, turns])
	for high in [false, true]:
		var longest: Array[float] = []
		var dead := 0
		var fastest := 0.0
		for n in 41:
			var d := 30.0 + 0.5 * n
			var p := BallPath.flown(Vector2.ZERO, 1.0, Vector2(d, 0), BallPath.BALL_R, BallPath.up_secs(d, 48.0) if high else BallPath.low_secs(d),
					BallPath.backspin(Vector2.RIGHT))
			var held := 0.0
			var worst := 0.0
			for i in range(ceili(p.lands() / DT), int(p.stops() / DT)):
				var turns := _turning(p, i * DT)
				held = held + DT if turns < 5.0 and p.pace(i * DT).length() > 1.5 else 0.0
				worst = maxf(worst, held)
			longest.append(worst)
			dead += 0 if _eases_to_a_stop(p) else 1
			fastest = maxf(fastest, _before_it_stops(p))
		longest.sort()
		_check(dead == 0, "%s kicks: %d of 41 land moving and are still at once (%.1f m/s a quarter of a second before, at most)"
				% ["high" if high else "low", dead, fastest])
		# (One in ten or so comes off its first bounce standing up and hardly turning, as real ones do.)
		_check(longest[34] < 0.3, "%s kicks: five in six are never longer than %.2f s going on without turning over" % ["high" if high else "low", longest[34]])


## How fast its long axis turns at `t`, rad/s.
func _turning(p: BallPath, t: float) -> float:
	return acos(clampf(absf(p.axis(t).dot(p.axis(t + DT))), 0.0, 1.0)) / DT


## A long ball on film landed on its end at 13.4 m/s and hopped about 1.5 m (docs/research/BALL_FLIGHT.md); the turf
## test's 2 m drop still comes back 0.6 to 1.0 m (director 9 Dec 2026).
func _test_a_high_kick_hops_as_high_as_a_real_one() -> void:
	var on_end := BallPath.let_go(Vector2.ZERO, 13.4 * 13.4 / 19.6, Vector3.ZERO, Vector3(0.0, 0.0, 1.0))
	var up: float = on_end.bounces(0.0)[0]["h"]
	_check(up > 1.2 and up < 1.8, "landing on its end at 13.4 m/s it hops %.2f m (about 1.5 on film)" % up)
	# It came down going on at about 9 m/s and left the grass turning 90 degrees in each picture of 25 a second: 39 rad/s.
	var along := BallPath.let_go(Vector2.ZERO, 13.4 * 13.4 / 19.6, Vector3(9.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0))
	var turns := along.turning(float(along.bounces(0.0)[0]["t"]) + 0.02).length()
	_check(turns > 30.0 and turns < 50.0, "...and comes off it turning at %.0f rad/s (39 on film)" % turns)
	for tilt in [0, 40, 90]:
		var a := deg_to_rad(tilt)
		var dropped := BallPath.let_go(Vector2.ZERO, 2.0, Vector3.ZERO, Vector3(cos(a), 0.0, sin(a)))
		var back: float = dropped.bounces(0.0)[0]["h"]
		_check(back > 0.5 and back < 1.1, "dropped from 2 m, %d degrees off flat, it comes back %.2f m" % [tilt, back])
	var hops: Array[float] = []
	for d in range(30, 51):
		var p := BallPath.flown(Vector2.ZERO, 1.0, Vector2(d, 0), BallPath.BALL_R, BallPath.up_secs(d, 48.0), BallPath.backspin(Vector2.RIGHT))
		hops.append(p.bounces(0.0)[0]["h"])
	hops.sort()
	_check(hops[0] > 0.2 and hops[-1] < 2.9, "high kicks hop %.1f to %.1f m first" % [hops[0], hops[-1]])
	_check(hops[10] > 1.2 and hops[10] < 2.6, "...the middle one %.1f m (1.5 and 2.6 on film)" % hops[10])


## Director 24 Dec 2026: "players will time their grab when the ball has kicked up into an easier grabbing position".
## Two real balls measured off the posts, the lines and the men (docs/research/BALL_FLIGHT.md).
func _test_a_hard_landing_goes_on_as_real_ones_do() -> void:
	# Naitanui's goal of 2012 met the line at 17.8 m/s along and 11.9 down, its front end down, turning backward at 26 rad/s:
	# it went on at 9.8, up at 7.1, tumbling forward at 33.
	var b := _landing(Vector3(17.8, 0.0, -11.9), 66.0, -26.0)
	_check(absf(b.vel.x - 9.8) < 1.0 and absf(b.vel.z - 7.1) < 1.0 and absf(b.spin.y - 33.0) < 12.0,
			"landing as Naitanui's did it goes on at %.1f m/s (9.8), up at %.1f (7.1), turning at %.0f (33)" % [b.vel.x, b.vel.z, b.spin.y])
	# A long kick comes up off the grass and goes on: over every way it can land, half go on at 3 m/s or better.
	var on := []
	for tilt in range(0, 180, 3):
		on.append(_landing(Vector3(11.0, 0.0, -13.4), tilt, -26.0).vel.x)
	on.sort()
	_check(on[30] > 3.0 and on[12] > 0.0, "a long high kick goes on at %.1f m/s off the grass, four in five over %.1f" % [on[30], on[12]])


func _test_a_ball_kicked_along_the_ground_stops_where_a_real_one_does() -> void:
	# The rugby league grubber the director's 6.3 m/s a second comes from: 13.7 m/s off the boot, stopped within about 15 m.
	var on := []
	for tilt in range(0, 180, 5):
		var b := BrainBall.new(BrainData.load_shipped())
		b.launch(Vector3(0.0, 0.0, 0.3), Vector3(13.5, 0.0, 2.0), false, Vector3(0.0, 20.0, 0.0))
		b.point(_leaning(tilt))
		var landed := INF
		for f in 900:
			b.step(DT)
			if b.has_bounced and landed == INF:
				landed = b.pos.x
			if landed < INF and b.vel.length() < 0.02:
				break
		on.append(b.pos.x - landed)
	on.sort()
	_check(on[18] > 13.0 and on[18] < 18.0, "it goes on %.1f m along the grass (13.7 m/s, stopped within 15 m)" % on[18])


## How a ball leaves the grass that meets it at `v`, its front end down and its long axis `tilt` degrees off flat, turning
## over its front at `turning` rad/s.
func _landing(v: Vector3, tilt: float, turning: float) -> BrainBall:
	var b := BrainBall.new(BrainData.load_shipped())
	b.launch(Vector3(0.0, 0.0, 0.0005), v, false, Vector3(0.0, turning, 0.0))
	b.point(_leaning(tilt))
	b.step(1.0 / 2400.0)
	return b


func _leaning(tilt: float) -> Vector3:
	return Vector3(-cos(deg_to_rad(tilt)), 0.0, sin(deg_to_rad(tilt)))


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


## The soonest a ball that lands going on at `pace` m/s can be still, and the shortest way it can run on. The director has
## a rolling ball lose 6.3 m/s each second (9 Dec 2026); the one ball measured on film lost 3.4, so a real one goes on
## longer, never shorter (docs/research/BALL_FLIGHT.md, "What the tests hold it to"). One number for every kick was wrong
## both ways: half a second is more than an 8 m dab has in it (2.8 m/s, still after 0.45 s), and far less than a scrub has.
func _soonest_still(pace: float) -> float:
	return minf(pace, FILMED_ON) / ROLL_SLOWS


func _shortest_on(pace: float) -> float:
	return minf(pace, FILMED_ON) * minf(pace, FILMED_ON) / (2.0 * ROLL_SLOWS)


## Off the boot they lean and turn as unevenly as the 114 measured (Peacock, PhD thesis, table 8.1): ours were all dead
## upright and turned dead straight, so none could bounce to a side.
func _test_a_drop_punt_leaves_as_real_ones_do() -> void:
	var seen := {"leaning on": [], "leaning aside": [], "end over end": [], "to a side": [], "about the upright": []}
	# Its turning about its own length counts for less (BallPath.drop_punt): put back, it is the spin that was measured.
	var a := BallPath._data.need("ball_long_semi_m")
	var b := BallPath._data.need("ball_short_semi_m")
	var less := 2.0 * b * b / (a * a + b * b)
	for n in 600:
		var way := Vector2.from_angle(n * 0.7)
		var on := Vector3(way.x, way.y, 0.0)
		var leaves := BallPath.drop_punt(way, n)
		var aside := BallPath.backspin(way, 1.0)
		seen["leaning on"].append(rad_to_deg(atan2(leaves[0].dot(on), leaves[0].z)))
		seen["leaning aside"].append(rad_to_deg(asin(leaves[0].dot(aside))))
		var spin := leaves[1] + leaves[0] * leaves[1].dot(leaves[0]) * (1.0 / less - 1.0)
		seen["end over end"].append(spin.dot(aside))
		seen["to a side"].append(spin.dot(on))
		seen["about the upright"].append(spin.z)
	for it in [["leaning on", 0.0, 11.7], ["leaning aside", 0.0, 8.5], ["end over end", 26.0, 6.7], ["to a side", 0.0, 5.0],
			["about the upright", 0.0, 8.5]]:
		var all: Array = seen[it[0]]
		var mean: float = all.reduce(func(a, b): return a + b) / all.size()
		var spread := sqrt(all.reduce(func(a, b): return a + (b - mean) * (b - mean), 0.0) / all.size())
		_check(absf(mean - it[1]) < 0.12 * it[2] and absf(spread / it[2] - 1.0) < 0.1,
				"drop punts, %s: %.1f, %.1f either side (%.1f and %.1f measured)" % [it[0], mean, spread, it[1], it[2]])
	_check(BallPath.drop_punt(Vector2.RIGHT, 5) == BallPath.drop_punt(Vector2.RIGHT, 5), "the same kick always leaves the same")


## In the match, one a man marks leaves the boot that way too, and so does a set shot; a snap does not. Kick for kick it is
## the same each time a match is watched, and not the same from one match to the next.
func _test_every_drop_punt_leaves_that_way() -> void:
	for which in ["lead", "pack", "goal"]:
		var s = load(STAGE).new()
		s.stage(which)
		var d: MatchDirector = s.director
		for f in 3000:
			s.step(DT)
			if s._put and d.ball["mode"] == "flight":
				break
		_check(s._put and d.ball["mode"] == "flight", "%s: he kicks it" % which)
		var path: BallPath = d.ball["path"]
		var leaves := BallPath.drop_punt((d.ball["to"] as Vector2) - (d.ball["from"] as Vector2), d._kick_no())
		var off := rad_to_deg(path.axis(0.0).angle_to(leaves[0]))
		_check(off < 1.0 and path.turning(0.0).distance_to(leaves[1]) < 0.5, "%s: it leaves the boot as that drop punt does (%.1f degrees off it)" % [which, off])
		var now := d._kick_no()
		_check(now == d._kick_no(), "%s: the same kick again is the same" % which)
		d._fixture = "another match"
		_check(now != d._kick_no(), "%s: in another match it is another" % which)
	GroundModels.play_at("")   # off that match's ground, for the tests after it


## How near the ball a man has to get goes with that errand: sent somewhere else, he is free of it.
func _test_how_near_goes_with_where_he_is_going() -> void:
	var s = load(STAGE).new()
	s.stage("lead")
	var t: Dictionary = s.director.tokens[0]
	t["reach"] = MatchDirector.TAKE_NEAR
	MatchMotion.set_goal(t, Vector2(10, 10), 1.0, true)
	_check(not t.has("reach"), "sent somewhere new, he no longer has to get near the ball")
	GroundModels.play_at("")


## Left as often as right, and one that leaves dead straight stays on its line.
func _test_a_drop_punt_kicks_off_to_a_side() -> void:
	var left := 0
	var asides := []
	for n in 60:
		var leaves := BallPath.drop_punt(Vector2.RIGHT, n)
		var p := BallPath.flown(Vector2(-60, 0), 1.0, Vector2(-25, 0), BallPath.BALL_R, BallPath.low_secs(35.0), leaves[1], leaves[0])
		var aside := p.stop().y
		left += int(aside < 0.0)
		asides.append(absf(aside))
		var on := p.pace(p.lands() + 0.02).length()
		_check(p.stops() - p.lands() >= _soonest_still(on), "drop punt %d: landing at %.1f m/s it goes on for %.2f s, %.2f at the least"
				% [n, on, p.stops() - p.lands(), _soonest_still(on)])
	asides.sort()
	_check(left > 18 and left < 42, "of 60 drop punts %d go off to the left" % left)
	_check(asides[30] > 0.25, "...the middle one %.1f m off its line" % asides[30])
	var straight := BallPath.flown(Vector2(-60, 0), 1.0, Vector2(-25, 0), BallPath.BALL_R, BallPath.low_secs(35.0), BallPath.backspin(Vector2.RIGHT))
	_check(absf(straight.stop().y) < 0.01, "a dead straight one stays on it (%.2f m)" % absf(straight.stop().y))


func _test_a_kick_nobody_takes_stops_where_the_play_has_it() -> void:
	for d in [8.0, 15.0, 25.0, 40.0, 55.0]:
		for up in [MatchDirector.SCRUB_UP, 45.0]:
			var rest := Vector2(-10, 0) + Vector2(d, 0).rotated(-0.4)
			var p := BallPath.short(Vector2(-10, 0), 1.0, rest, func(x: float) -> float: return BallPath.up_secs(x, up), int(d + up))
			var on := p.pace(p.lands() + 0.02).length()
			var least := _soonest_still(on)
			_check(p.stop().distance_to(rest) < 0.05, "%d m at %d degrees: it stops %.2f m off" % [d, up, p.stop().distance_to(rest)])
			_check(least > 0.0 and p.stops() - p.lands() >= least, "...landing at %.1f m/s it goes on for %.2f s, %.2f at the least"
					% [on, p.stops() - p.lands(), least])


func _test_a_loose_ball_stops_where_the_play_has_it() -> void:
	for h in [0.09, 1.0, 2.4]:
		for d in [2.0, 6.0, 12.0]:
			for secs in [1.0, 3.0]:
				var to := Vector2(5, 5) + Vector2(d, 0).rotated(2.0)
				var p := BallPath.rolled(Vector2(5, 5), h, to, secs, MatchDirector._knock_axis(int(d), 1))
				_check(p.stop().distance_to(to) < 0.05, "%.1f m from %.1f up: it stops %.2f m off" % [d, h, p.stop().distance_to(to)])
				_check(_eases_to_a_stop(p) and _lowest(p) > 0.05, "...easing to it (%.2f m/s a quarter of a second before), out of the grass" % _before_it_stops(p))
	var still := BallPath.let_go(Vector2.ZERO, 1.0, Vector3.ZERO, MatchDirector._knock_axis(3))
	# Off the turf test (0.6 m back from 2 m at the least) one dropped from 1 m comes back 0.27 m, a hop of 0.47 s.
	_check(still.lands() > 0.35 and still.lands() < 0.5 and still.stops() > still.lands() + 0.47,
			"a dropped ball falls in %.2f s and bounces until %.2f" % [still.lands(), still.stops()])


## The furthest it goes in one step between `a` and `b` s.
## Each body in the crowd has the ball down in his lap and clear of his belly: it hung over them, by 7 cm and more (the
## critic, 25 Dec 2026).
func _test_it_lies_on_their_laps() -> void:
	var bodies: Array = Oval3DCrowd.crowd_set().bodies
	_check(bodies.size() == Oval3DCrowd.LAPS.size(), "every body has a lap (%d of %d)" % [Oval3DCrowd.LAPS.size(), bodies.size()])
	var long := BallPath.BALL_R * Oval3D.BALL_LONG
	for body: Dictionary in bodies:
		var lap: Vector2 = Oval3DCrowd.LAPS.get(str(body["name"]), Vector2.ZERO)
		var him := _sat(body)
		# How far down it goes there before any of him is in it, lying the way he looks or up to 25 degrees off it.
		var goes: Array[float] = []
		for yaw in [-0.4, -0.2, 0.0, 0.2, 0.4]:
			var down := 0.0
			for p in him:
				var at := Vector2(p.x, p.z - lap.x).rotated(yaw)
				var in_it := pow(at.x / BallPath.BALL_R, 2.0) + pow(at.y / long, 2.0)
				if in_it < 0.97:
					down = maxf(down, p.y + BallPath.BALL_R * (sqrt(1.0 - in_it) - 1.0))
			goes.append(down)
		goes.sort()
		_check(absf(goes[2] - lap.y) < 0.03, "%s has it down in his lap (%.2f m up, and it goes down to %.2f)" % [body["name"], lap.y, goes[2]])


## Points all over a body of the crowd as he sits: +Z the way he looks, over the floor his feet are on.
func _sat(body: Dictionary) -> PackedVector3Array:
	var im := (body["pos_tex"] as Texture2D).get_image()
	var arrays := (body["mesh"] as ArrayMesh).surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var row: int = (body["idle"] as Vector2i).x
	var at := PackedVector3Array()
	for v in uv:
		var c := im.get_pixel(int(v.x), row)
		at.append(Vector3(c.r, c.g, c.b))
	var out := PackedVector3Array()
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, idx.size(), 3):
		for a in 13:
			for b in 13 - a:
				out.append(at[idx[i]] + (at[idx[i + 1]] - at[idx[i]]) * a / 12.0 + (at[idx[i + 2]] - at[idx[i]]) * b / 12.0)
	return out


func _most_in_a_step(p: BallPath, a: float, b: float) -> float:
	var most := 0.0
	for i in range(int(a / DT), int(b / DT)):
		most = maxf(most, p.at(i * DT).distance_to(p.at((i + 1) * DT)))
	return most


func _test_it_comes_back_off_the_fence() -> void:
	var line := Vector2(MatchMotion.GOAL_X, 3.0)
	# The fence is round the boundary, which bows out behind the goals.
	var fence := MatchMotion.HALF_LEN + GroundModels.FENCE - GroundModels.SIGNS_IN - line.x
	# One that clears it is not stopped in the air over it: the crowd has it where it comes down.
	var p := BallPath.flown(line - Vector2(40, 0), 1.0, line + Vector2(fence + 4.0, 0), BallPath.BALL_R, BallPath.up_secs(44.0 + fence, 38.0),
			BallPath.backspin(Vector2.RIGHT))
	_check(p.stop().x - line.x > fence + 1.0 and p.stop().x - line.x < fence + 4.0 and p.stops() - p.lands() < 0.1,
			"one well over the fence is the crowd's where it comes down, %.1f m past the line" % (p.stop().x - line.x))
	# Whoever it comes down to has it in his lap: it went through him and on down through the step (the critic, 24 Dec 2026).
	var lap := GroundModels.who_sits(p.stop(), 2.0).is_empty() and absf(p.at(p.stops()).z - BallPath.FRONT_ROW - BallPath.LAP - BallPath.BALL_R) < 0.08
	_check(lap, "...%.2f m up, in somebody's lap" % p.at(p.stops()).z)
	for him in [Vector3(1.0, 1.4, 0.2), Vector3(1.8, 1.7, -0.3), Vector3(2.6, 2.0, 0.0)]:
		GroundModels.empty_seats()
		# He faces the ground (+Z is the way he looks).
		var hips := Vector3(line.x + fence + him.x, him.y, line.y + him.z)
		var his := hips + Vector3(-BallPath.LAP_OUT, 0.67, 0.0)
		GroundModels.seat_him(Transform3D(Basis.looking_at(Vector3.RIGHT), hips), his)
		p = BallPath.flown(line - Vector2(40, 0), 1.0, line + Vector2(fence + him.x + him.y + 0.3, 0), BallPath.BALL_R,
				BallPath.up_secs(44.0 + fence, 38.0), BallPath.backspin(Vector2.RIGHT))
		var had := p.at(p.stops()) - Vector3(his.x, his.z, his.y + BallPath.BALL_R)
		_check(had.length() < 0.1, "a man on the step %.1f m up has it in his lap (%.2f m off it)" % [him.y, had.length()])
		_check(_most_in_a_step(p, p.lands() - BallPath.TAKES, p.stops()) < 0.3, "...and it is never moved there at once (%.2f m in a picture)"
				% _most_in_a_step(p, p.lands() - BallPath.TAKES, p.stops()))
	# Nobody near, it stays on the step.
	GroundModels.empty_seats()
	var aside := Vector3(line.x + fence + 1.0, 1.7, line.y + 1.5)
	GroundModels.seat_him(Transform3D(Basis.IDENTITY, aside), aside + Vector3(0.0, 0.6, 0.4))
	p = BallPath.flown(line - Vector2(40, 0), 1.0, line + Vector2(fence + 3.0, 0), BallPath.BALL_R, BallPath.up_secs(43.0 + fence, 38.0),
			BallPath.backspin(Vector2.RIGHT))
	_check(absf(p.at(p.stops()).z - 1.7) < 0.2, "...and between the seats it stays on the step (%.2f m up)" % p.at(p.stops()).z)
	GroundModels.empty_seats()
	# One just over the signs meets the fence behind them, and bounces about there, comes back over them or hops up over
	# the fence into the crowd: it stopped where it came down (24 Dec 2026).
	GroundModels.play_at("SCG")
	var back := 0
	for d in range(20, 52, 3):
		for wide in [-8.0, -5.0, 2.0]:
			var over := Vector2(MatchMotion.GOAL_X, wide)
			p = BallPath.shot(over - Vector2(d, 6.0), 1.0, over, Vector2(d, 6.0).length() + BallPath.SHOT_PAST, 62.0, MatchDirector.SHOT_UP,
					BallPath.backspin(Vector2(d, 6.0)))
			var furthest := 0.0
			var hop := 0.0
			for r in _along(p, p.stops()):
				furthest = maxf(furthest, Vector2(r.x, r.y).length() - GroundModels.signs_r(atan2(r.y, r.x)))
			for i in range(int(p.lands() / DT) + 2, int(p.stops() / DT)):
				hop = maxf(hop, p.at(i * DT).z)
			var name := "a shot from %d m, %d wide" % [d, wide]
			if p._in_crowd:
				_check(hop > BallPath.FRONT_ROW and furthest > GroundModels.SIGNS_IN - BallPath.BALL_R, "%s: it hops %.1f m up, over the fence" % [name, hop])
				continue
			_check(furthest > 0.2 and furthest < GroundModels.SIGNS_IN - BallPath.BALL_R + 0.02, "%s: it is over the signs and no further than the fence (%.2f m past them)" % [name, furthest])
			_check(p.stops() - p.lands() > 1.05 and _eases_to_a_stop(p), "%s: ...and still going %.1f s after it comes down, easing to a stop"
					% [name, p.stops() - p.lands()])
			back += int(p.stop().length() < GroundModels.signs_r(p.stop().angle()))
	_check(back > 0 and back < 33, "some come back over the signs (%d of 33)" % back)
	# So a shot is kicked over a fence that near, into the crowd, as the four on film are; one at a ground with more room
	# comes down on the grass and bounces on through.
	for row in [["SCG", true], ["The Gabba", true], ["Adelaide Oval", true], ["MCG", false], ["Marvel Stadium", false]]:
		GroundModels.play_at(row[0])
		for d in range(20, 52, 6):
			for wide in [-6.0, 0.0, 3.0]:
				var over := Vector2(MatchMotion.GOAL_X, wide)
				var from := over - Vector2(d, 6.0)
				var far := from.distance_to(over)
				p = BallPath.shot(from, 1.0, over, far + BallPath.shot_past(from, over), 62.0, MatchDirector.SHOT_UP, BallPath.backspin(over - from))
				var name := "%s, a shot from %d m, %d wide" % [row[0], d, wide]
				var stop := p.stop()
				var off := stop.length() - GroundModels.signs_r(stop.angle()) - GroundModels.SIGNS_IN
				if row[1]:
					var up := 0.0
					for r in _along(p, p.lands()):
						if Vector2(r.x, r.y).length() < GroundModels.signs_r(atan2(r.y, r.x)) + GroundModels.SIGNS_IN:
							up = r.z
					_check(up > BallPath.FRONT_ROW and off > 0.0 and p.at(p.stops()).z > BallPath.FRONT_ROW + BallPath.LAP,
							"%s: it is %.1f m up over the fence, and the crowd has it %.1f m past it" % [name, up, off])
				else:
					_check(off < 0.0 and p.stops() - p.lands() > 1.0, "%s: it bounces on for %.1f s and stops %.1f m inside the fence"
							% [name, p.stops() - p.lands(), -off])
				_check(p.at(p.when(far)).z > 4.0 and p.at(p.when(far)).z < 10.0, "%s: ...crossing the line %.1f m up" % [name, p.at(p.when(far)).z])
	GroundModels.play_at("")
	# One that runs into it along the grass comes back.
	p = BallPath.let_go(line, 0.2, Vector3(14.0, 0.0, 0.0))
	var out := 0.0
	for r in _along(p, p.stops()):
		out = maxf(out, r.x - line.x)
	_check(out > 1.0 and out < fence + 0.1, "a ball along the grass gets %.1f m past the line, the fence %.1f" % [out, fence])
	_check(p.stop().x - line.x < out - 0.3, "...and comes back off it (it stops %.1f m past)" % (p.stop().x - line.x))
	# At a real ground it meets the signs that are drawn there, all the way round (at the SCG it went 70 cm through them,
	# 24 Dec 2026).
	for ground in ["SCG", "MCG", "Norwood Oval"]:
		GroundModels.play_at(ground)
		var through := -INF
		var near := -INF
		for k in 24:
			var way := Vector2.from_angle(TAU * k / 24.0)
			p = BallPath.let_go(MatchMotion.edge_point(way.angle()) - way * 2.0, 0.2, Vector3(way.x, way.y, 0.0) * 14.0)
			for r in _along(p, p.stops()):
				var at := Vector2(r.x, r.y)
				near = maxf(near, at.length() - GroundModels.signs_r(at.angle()))
			through = maxf(through, p.stop().length() - GroundModels.signs_r(p.stop().angle()))
		_check(near < 0.05 and near > -BallPath.BALL_R - 0.3, "%s: it gets to the signs and no further (%.2f m past them)" % [ground, near])
		_check(through < 0.0, "%s: ...and stops on the grass this side (%.2f m past them)" % [ground, through])
	GroundModels.play_at("")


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
	_check(k["goes"] >= FILMED_ON and k["rest"] - k["lands_at"] > _shortest_on(k["goes"]) and k["top"] < 2.5,
			"with a tackler on him he scrubs it along the ground: %.1f m up, down after %.0f m of %.0f, going on at %.1f m/s"
			% [k["top"], k["lands_at"], k["rest"], k["goes"]])
	var free: Dictionary = _seen["missed"]
	_check(free["up"] > 40.0 and free["top"] > 8.0, "with room and nobody free it is high: %d degrees, %.1f m up" % [free["up"], free["top"]])


func _test_shots_at_goal() -> void:
	for which in ["goal", "behind"]:
		var k: Dictionary = _seen[which]
		_check(k["secs"] > 2.2 and k["secs"] < 3.2, "a set shot of %.0f m is %.1f s to the line" % [k["far"], k["secs"]])
		_check(k["line_h"] > 4.0 and k["line_h"] < 9.5, "...crossing it %.1f m up" % k["line_h"])
	# From anywhere, by a man with any leg: well over the line in the air if he has the leg, on through off its bounce if
	# not, and never stopped on it ("it would well clear the line, if it stopped like that it would have bounced through",
	# 24 Dec 2026).
	for reach in [44.0, 51.0, 58.0, 65.0]:
		for d in range(12, 62, 3):
			for leaves: Array in [[BrainBall.STRAIGHT_UP, BallPath.backspin(Vector2.RIGHT)], BallPath.drop_punt(Vector2.RIGHT, d + int(reach)),
					[BrainBall.STRAIGHT_UP, BallPath.snapped_spin(Vector2.RIGHT, d % 2 == 0)]]:
				var line := Vector2(MatchMotion.GOAL_X, 2.0)
				var p := BallPath.shot(line - Vector2(d, 0), 1.0, line, d + BallPath.shot_past(line - Vector2(d, 0), line), reach, MatchDirector.SHOT_UP, leaves[1], leaves[0])
				var over := p.when(d)
				var most := 0.0
				for r in _along(p, p.stops()):
					most = maxf(most, r.x - line.x)
				var name := "%d m by a man who kicks it %d" % [d, reach]
				_check(over < INF and most > 1.9, "%s: it gets %.1f m past the line" % [name, most])
				if over == INF:
					continue
				_check(p.spot(over).distance_to(line) < 1.0, "%s: ...%.1f m off where it was aimed" % [name, p.spot(over).distance_to(line)])
				if reach >= d + BallPath.shot_past(line - Vector2(d, 0), line):
					_check(p.at(over).z > 3.0 and p.at(over).z < 10.0 and over < p.lands(), "%s: ...crossing it %.1f m up" % [name, p.at(over).z])


## The play and the picture both stay on a shot until it has been seen to come down (counted from the line, the picture cut
## away as the ball came down in the crowd, and from there a miss sat between the big posts; film of a missed shot, 25 Dec
## 2026), and a goal still gets its replay, from a set shot or from play.
func _test_a_shot_is_seen_to_come_down(which: String, from_play: bool) -> void:
	var s = load(STAGE).new()
	s.stage(which)
	if from_play:
		(s.director.events[2] as Dictionary)["set_shot"] = false
	s.build((Engine.get_main_loop() as SceneTree).root)
	s.oval.set_process(false)
	var tv := Oval3DBroadcast.new(s.oval)
	var name := "a %s%s" % [which, " from play" if from_play else ""]
	var path: BallPath
	var gone := INF
	var play := INF
	var picture := INF
	var replay := false
	for f in 3000:
		s.step(DT)
		tv.frame(DT, DT)
		if s.phase() == "celebrate" and s.director.ball["mode"] == "loose":
			if path == null:
				path = s.director.ball["path"]
			gone = path.lands() - float(s.director.ball["t"])
		elif path != null:
			gone -= DT * MatchDirector.TEMPO
			if play == INF:
				play = -gone
		if path != null and picture == INF and (tv.on_replay() if from_play else tv.shot != "goals"):
			picture = -gone
		replay = replay or tv.on_replay()
		if play < INF and gone < -3.0:
			break
	_check(path != null and play > MatchDirector.SHOT_SEEN - 0.05 and play < 1.5, "%s: the play stays on it %.2f s after it comes down" % [name, play])
	_check(picture < 1.0 and picture > (0.0 if from_play else Oval3DBroadcast.SHOT_TAIL * MatchDirector.TEMPO - 0.06),
			"%s: ...and the picture %.2f s" % [name, picture])
	_check(replay == (which == "goal"), "%s: ...%s" % [name, "then its replay" if which == "goal" else "and no replay"])
	s.oval.queue_free()


func _test_never_a_dead_stop() -> void:
	var k: Dictionary = _seen["missed"]
	_check(k["hops"] >= 1 and k["goes"] > 0.0 and k["ran"] > _shortest_on(k["goes"]), "a ball nobody marks bounces (%d) and runs on %.1f m, %.1f at the least"
			% [k["hops"], k["ran"], _shortest_on(k["goes"])])
	for which in _seen:
		_check((_seen[which] as Dictionary)["stuck"] == 0.0, "%s: it never stops dead (%.2f s dead still off a flight)" % [which, _seen[which]["stuck"]])


## A loose ball is his when he gets to it (it was his from 2.6 m off, and flew to his hands; film of a low kick, 24 Dec 2026),
## however it bounces: there early and waiting on it, or pulled up wide of it, he had it from 1.1 to 2.4 m off, these
## kicks among them (25 Dec 2026).
func _test_he_gets_to_a_loose_ball() -> void:
	for which in ["scrub", "missed", "rolls"]:
		for kick in [-1, 3, 7, 10]:
			var reach: float = (_seen[which] if kick < 0 else _watch(which, kick))["reach"]
			_check(reach >= 0.0 and reach < 1.0, "%s, bouncing as kick %d does: it is %.2f m from his middle as he takes it" % [which, kick, reach])


# ---------------------------------------------------------------------------
# What is drawn
# ---------------------------------------------------------------------------
func _test_drawn(which: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var s = load(STAGE).new()
	s.stage(which)
	s.build(tree.root)
	s.oval.set_process(false)
	var m := {"was": Vector3.INF, "step": Vector3.INF, "leap": 0.0, "low": INF, "turn": 0.0, "own": 0.0, "n": 0, "axis": Vector3.ZERO, "off": 0.0, "rush": 0.0}
	var fly := false
	var taken := -1.0
	var off := 0.0
	for f in 3000:
		await tree.process_frame
		s.step(DT)
		var b: Dictionary = s.director.ball
		var at: Vector3 = s.oval.ball.position
		var axis: Vector3 = s.oval.ball.quaternion * Vector3.BACK
		if s._put and fly and int(b["holder"]) >= 0 and which in ["bullet", "lead"]:
			# Taken: it goes with his hands from there (it hung in the air as he drew them down, 24 Dec 2026).
			var skel: Skeleton3D = s.oval.players[int(b["holder"])]["skel"]
			var hands := skel.global_transform * ((skel.get_bone_global_pose(skel.find_bone("hand_l")).origin
					+ skel.get_bone_global_pose(skel.find_bone("hand_r")).origin) * 0.5)
			if taken < 0.0:
				taken = 0.0
			taken += DT
			off = maxf(off, s.oval.ball.global_position.distance_to(hands))
			if taken > 0.4:
				break
			continue
		if s._put and b["mode"] == "flight":
			fly = true
		elif fly and not b["mode"] in ["flight", "loose"]:
			break
		if fly and m["was"] != Vector3.INF:
			m["leap"] = maxf(m["leap"], at.distance_to(m["was"]))
			m["low"] = minf(m["low"], at.y)
			var left := float(b["dur"]) - float(b["t"])
			if b["mode"] == "flight" and left < 0.35 and left > 0.0:
				var on: Vector3 = b["path"].at(float(b["t"])) - b["path"].at(float(b["t"]) - DT * MatchDirector.TEMPO)
				m["rush"] = maxf(m["rush"], at.distance_to(m["was"]) / on.length())
			if b["mode"] == "flight" and float(b["t"]) > 0.4:
				m["n"] += 1
				m["turn"] += acos(clampf(absf(axis.dot(m["axis"])), 0.0, 1.0))
				var path: BallPath = b["path"]
				m["own"] += acos(clampf(absf(path.axis(float(b["t"])).dot(path.axis(float(b["t"]) - DT * MatchDirector.TEMPO))), 0.0, 1.0))
				m["off"] = maxf(m["off"], at.distance_to(Vector3(b["pos"].x, b["h"], b["pos"].y)) if float(b["t"]) < float(b["dur"]) - 0.6 else 0.0)
		m["was"] = at
		m["axis"] = axis
		if fly and b["mode"] == "loose" and not s.director._ball_going():
			break
	var pace: float = m["leap"] / DT / MatchDirector.TEMPO
	_check(pace < 40.0, "%s: drawn, it never jumps (%.1f m/s at its fastest)" % [which, pace])
	_check(m["low"] > 0.05, "%s: ...nor goes into the grass (%.2f m)" % [which, m["low"]])
	var turns: float = m["turn"] / maxf(m["n"], 1.0) / DT / MatchDirector.TEMPO
	var own: float = m["own"] / maxf(m["n"], 1.0) / DT / MatchDirector.TEMPO
	var most := BallPath.TURNS_WITHIN * BallPath.SPREAD_MOST
	_check(absf(turns - own) < 1.5 and absf(turns - BallPath.TURNS) < most, "%s: ...and goes end over end at %.0f rad/s, its own %.0f (%.0f measured, up to %.0f either side)"
			% [which, turns, own, BallPath.TURNS, most])
	_check(m["off"] < 0.05, "%s: ...on the match's own line (%.2f m off)" % [which, m["off"]])
	# (Aimed over his head and taken on his chest, it was pulled down to his hands at 2.3 times its pace, 24 Dec 2026.)
	_check(m["rush"] < 1.5, "%s: ...and into his hands at its own pace (%.2f times it at the most)" % [which, m["rush"]])
	if taken >= 0.0:
		_check(off < 0.25, "%s: ...and stays in them (%.2f m from the middle of his wrists at the most)" % [which, off])
	s.oval.queue_free()


## Off the fist of a man running flat out (out of a turn of `turn` degrees, given `side` degrees off his way), a handball
## goes the way it is hit at one pace, from the picture it leaves. His fist is 0.4 to 0.7 m off where the match starts it
## (0.6 m ahead of him): made up in its first eighth of a second, that had it leave up to 45% too fast, and one given to the
## side swing up to 31 degrees off its way (25 Dec 2026). Let go as MatchDirector does it (its "flight" phase).
func _test_a_handball_on_the_run_goes_straight(turn: float, side: float) -> void:
	var s = load(STAGE).new()
	s.stage("lead")
	s.build((Engine.get_main_loop() as SceneTree).root)
	s.oval.set_process(false)
	var d: MatchDirector = s.director
	var man: Dictionary = d.tokens[1]
	for t: Dictionary in d.tokens:
		t["pos"] = Vector2(-60.0 + 3.0 * int(t["id"]), -50.0)
	man.merge({"pos": Vector2(-15.0, 0.0), "vel": Vector2(8.0, 0.0)}, true)
	var hold := {"t": "hold", "who": 1, "dur": 999.0, "how": "", "aim": Vector2.INF}
	d._beat = {"k": 0, "kind": "kick"}
	d._phases = [hold]
	d._pi = 0
	d._pt = 0.0
	MatchMotion.set_goal(man, Vector2(60.0, 0.0), 1.0, true, true)
	var was := Vector3.INF
	var least := INF
	var most := 0.0
	var off := 0.0
	d.ball.merge({"mode": "held", "holder": 1}, true)
	for f in 170:
		if f == 45:
			var way := Vector2.from_angle(deg_to_rad(turn))
			var aim: Vector2 = man["pos"] + way * (12.0 if turn == 0.0 else 3.0) + way.rotated(deg_to_rad(side)) * 9.0
			if turn != 0.0:
				MatchMotion.set_goal(man, man["pos"] + Vector2.from_angle(deg_to_rad(turn)) * 40.0, 1.0, true, true)
			hold.merge({"dur": (0.8 if turn == 0.0 else 0.5) * MatchDirector.TEMPO, "how": "handball", "aim": aim}, true)
			d._pt = 0.0
		MatchMotion.step(man, DT * MatchDirector.TEMPO)
		d._pt += DT * MatchDirector.TEMPO
		if d._phases[0] == hold and d._pt >= float(hold["dur"]):
			d._phases = [{"t": "wait", "dur": 999.0}]
			d.contacts.append({"who": 1, "kind": &"handball", "at": hold["aim"], "other": -1})
			d._update_ball(0.0)
			var from: Vector2 = d.ball["pos"]
			d._ball_flight(from, hold["aim"], 1.0, 1.0, BallPath.hand_secs(from.distance_to(hold["aim"])))
		d._update_ball(DT * MatchDirector.TEMPO)
		if d.ball["mode"] == "flight" and float(d.ball["t"]) > float(d.ball["dur"]) - 0.1 or d.ball["mode"] == "loose":
			break
		s.oval.sync(DT)
		var now: Vector3 = s.oval.ball.position
		if d.ball["mode"] == "flight" and not s.oval._in_hands:
			var way := Vector2(now.x - was.x, now.z - was.z)
			least = minf(least, way.length())
			most = maxf(most, way.length())
			off = maxf(off, absf(way.angle_to((hold["aim"] as Vector2) - Vector2(was.x, was.z))))
		was = now
	_check(most > 0.0, "a handball after a turn of %.0f degrees, %.0f to the side, leaves his fist" % [turn, side])
	_check(least > most * 0.9, "...at one pace (%.1f to %.1f m/s)" % [least / DT / MatchDirector.TEMPO, most / DT / MatchDirector.TEMPO])
	_check(off < deg_to_rad(3.0), "...and straight for his man (%.1f degrees off at the most)" % rad_to_deg(off))
	s.oval.free()


# ---------------------------------------------------------------------------
## One staged kick watched from the boot until somebody has it or it has lain still for LIES s, with nothing drawn. With
## `kick`, one nobody marks leaves the boot as that drop punt does (BallPath.drop_punt).
func _watch(which: String, kick := -1) -> Dictionary:
	var s = load(STAGE).new()
	s.stage(which)
	var k := {"up": 0.0, "top": 0.0, "secs": 0.0, "far": 0.0, "taken": false, "over_him": 0.0, "lands_at": 0.0, "rest": 0.0,
			"line_h": 0.0, "hops": 0, "ran": 0.0, "stuck": 0.0, "goes": 0.0, "reach": -1.0}
	var from := Vector2.INF
	var path: BallPath
	var was := []
	var loose := Vector2.INF
	var still := 0.0
	for f in 3000:
		s.step(DT)
		var b: Dictionary = s.director.ball
		if path == null:
			if s._put and b["mode"] == "flight":
				if kick >= 0:
					var off := (b["path"] as BallPath).at(BallPath.STEP) - (b["path"] as BallPath).at(0.0)
					var up := maxf(rad_to_deg(atan2(off.z, Vector2(off.x, off.y).length())), MatchDirector.SCRUB_UP)
					s.director._kick_short(kick, b["from"], (b["path"] as BallPath).stop(), b["h0"], func(x: float) -> float: return BallPath.up_secs(x, up))
				path = b["path"]
				from = b["from"]
				var v := (path.at(BallPath.STEP) - path.at(0.0)) / BallPath.STEP
				k["up"] = rad_to_deg(atan2(v.z, Vector2(v.x, v.y).length()))
				k["secs"] = b["dur"]
				k["far"] = from.distance_to(b["to"])
				k["top"] = path.top(b["dur"])
				k["line_h"] = path.at(b["dur"]).z
				k["lands_at"] = path.spot(path.lands()).distance_to(from)
				k["goes"] = path.pace(path.lands() + 0.02).length()
				k["rest"] = path.stop().distance_to(from)
				if which == "over":
					k["over_him"] = path.at(path.when((s.at(s.men["F"]) as Vector2).distance_to(from))).z
			continue
		if not b["mode"] in ["flight", "loose"]:
			k["taken"] = b["mode"] == "held" and float(b["t"]) <= path.lands()
			if b["mode"] == "held" and loose != Vector2.INF:
				k["reach"] = (s.director.tokens[int(b["holder"])]["pos"] as Vector2).distance_to(loose)
			break
		if b["mode"] == "loose":
			loose = b["pos"]
		if b["mode"] == "loose":
			k["ran"] = maxf(k["ran"], (b["pos"] as Vector2).distance_to(path.spot(path.lands())))
			if was.size() == 2 and was[1] > was[0] and was[1] >= b["h"] and was[1] > 0.2:
				k["hops"] += 1
			if not s.director._ball_going():
				still += DT
				if still > LIES:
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


## Whether nothing stops it but the grass it runs out along: 6.3 m/s each second (director 9 Dec 2026), so it is no faster
## than that takes off it in the quarter of a second before it is still. (A quarter of a second of the match, 9 pictures.)
func _eases_to_a_stop(p: BallPath) -> bool:
	return _before_it_stops(p) <= ROLL_SLOWS * EASES + 0.05


## How fast it is going a quarter of a second before it is still, m/s.
func _before_it_stops(p: BallPath) -> float:
	return p.pace(p.stops() - EASES).length() if p.stops() > EASES else 0.0
