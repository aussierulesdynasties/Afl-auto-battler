class_name BrainsMoves
extends RefCounted
## The Mobility 27B Pro pack's starts and turns in the brains engine: a man's own decision (where he
## wants to be, how hard he goes for it) picks the clip, and the clip then carries him over its own
## time and ground (director 2026-12-04, "Yes, match the pack"; the engine's _clip_step runs it, as it
## runs the ruck contest's clips). Stops are the engine's own braking, over the real stop distance
## (director 2026-12-05, "Real distance": BrainsEngine.BRAKE).
##
## The rules, all his (2026-12-04 unless said):
##   - a turn of 70 to 110 degrees off his run plays the 90 clip, 135 and over the 180 clip; other
##     angles he steers round as before;
##   - the run versions play from 18 km/h (5.0 m/s), the jog ones under it;
##   - a clip faster or slower than him plays "Same steps, quicker": sped up or slowed to his pace;
##   - a start plays at its filmed pace and he speeds up from its end ("Filmed speed, then speed up");
##   - after a start he waits 1 s before another ("wait 1 second"); turns are not held back;
##   - a spot nearer than the clip's own end point plays no clip ("Skip the clip");
##   - he finishes a clip unless his spot moves more than 1 m from the one it began for, then he
##     drops it and heads for the new one (2026-12-05, "Yes, both").

## m/s: slower than this he is standing, and a start can play (MatchMotion.STAND_BELOW).
const STAND_BELOW := 0.6
## m/s: a start plays only for a man setting off faster than this, a turn only for one running faster
## and still going for it at more than this (MatchMotion.RUN_FROM).
const RUN_FROM := 2.0
## m/s from which the run versions play, under it the jog ones (director: 18 km/h).
const RUN_VERSION_FROM := 5.0
## Turns: the change off his run (rad) that plays the 90 clip, and the least that plays the 180.
const TURN_90 := [deg_to_rad(70.0), deg_to_rad(110.0)]
const TURN_180 := deg_to_rad(135.0)
## s after a start ends before he can play another (MatchMotion.MOVE_REST).
const REST := 1.0
## m his spot may move from the one a clip began for before he drops the clip (MatchMotion.MOVE_QUIT).
const QUIT := 1.0


## The pace (m/s) a man heads for his spot at this step, as BrainsEngine._move steers him: his top
## times his effort, no faster than he can still stop in (the engine's BRAKE).
static func want_speed(p: Dictionary, brake: float) -> float:
	var d := ((p["want"] as Vector2) - (p["pos"] as Vector2)).length()
	var top := float(p["top"]) * clampf(float(p["pace"]), 0.0, 1.0)
	return minf(top, sqrt(2.0 * brake * maxf(d - 0.2, 0.0)))


## The clip a man should begin now, as BrainsEngine._clip_step runs it ({name, t0, c, h, rate, goal}),
## or {} for none. `moves` the clips (name -> {fps, len, pts, vin, end}), `time` the engine's clock,
## `speed` his want_speed. A man on the ground, on a clip, or with the ball (the pack has no carry
## clips) plays none.
static func pick(moves: Dictionary, p: Dictionary, time: float, speed: float, has_ball: bool) -> Dictionary:
	if moves.is_empty() or p.has("clip") or p.has("carry") or has_ball or float(p.get("down", 0.0)) > 0.0:
		return {}
	var to: Vector2 = (p["want"] as Vector2) - (p["pos"] as Vector2)
	var d := to.length()
	if d < 0.001 or speed <= RUN_FROM:
		return {}
	var vel: Vector2 = p["vel"]
	var now := vel.length()
	var kind := "run" if float(p["top"]) * clampf(float(p["pace"]), 0.0, 1.0) >= RUN_VERSION_FROM else "jog"
	if now < STAND_BELOW:
		if time < float(p.get("move_rest", -INF)):
			return {}
		var face: Vector2 = p["face"]
		var off := absf(face.angle_to(to))
		var k := clampi(roundi(off / deg_to_rad(45.0)), 0, 4)
		var name := "start_%s_%s" % [kind, "f" if k == 0 else ("r" if _right(face, to) else "l") + str(k * 45)]
		if not _fits(moves, name, d):
			return {}
		return {"name": name, "t0": time, "c": 0.0, "h": face.normalized(), "rate": 1.0,
				"goal": p["want"]}
	if now <= RUN_FROM:
		return {}
	var turn := absf(vel.angle_to(to))
	var deg := ""
	if turn >= TURN_90[0] and turn <= TURN_90[1]:
		deg = "90"
	elif turn >= TURN_180:
		deg = "180"
	else:
		return {}
	var tkind := "run" if now >= RUN_VERSION_FROM else "jog"
	var tname := "turn_%s_%s%s" % [tkind, "r" if _right(vel, to) else "l", deg]
	if not _fits(moves, tname, d):
		return {}
	var vin := maxf(float((moves[tname] as Dictionary).get("vin", now)), 0.1)
	return {"name": tname, "t0": time, "c": 0.0, "h": vel / now, "rate": now / vin, "goal": p["want"]}


## One step for one man, before the engine moves him: a clip whose spot has moved over QUIT is
## dropped (his brain steers him again), then a start or turn begins if his decision calls for one.
## `eng` the BrainsEngine (its moves, time, BRAKE and holder()).
static func begin(eng, p: Dictionary) -> void:
	if quit(p):
		_end(p, float(eng.time))
	var c := pick(eng.moves, p, float(eng.time), want_speed(p, eng.BRAKE), eng.holder() == int(p["id"]))
	if not c.is_empty():
		p["clip"] = c
		if str(c["name"]).begins_with("start_"):
			# He waits REST after the start's planned end before another (dropped early: from then).
			var last := float((eng.moves[c["name"]] as Dictionary)["len"])
			p["move_rest"] = float(eng.time) + last / float(c["rate"]) + REST


## Drops a man's clip at `time`: a start dropped early holds his next start back REST from now.
static func _end(p: Dictionary, time: float) -> void:
	if str(p["clip"]["name"]).begins_with("start_"):
		p["move_rest"] = time + REST
	p.erase("clip")


## True when the man's spot has moved more than QUIT from the one his clip began for: he drops it.
## (A clip with no "goal", the ruck contest's, is never dropped.)
static func quit(p: Dictionary) -> bool:
	if not p.has("clip") or not (p["clip"] as Dictionary).has("goal"):
		return false
	return ((p["clip"]["goal"]) as Vector2).distance_to(p["want"]) > QUIT


## Is the spot `to` from a man facing (or running) along `h` on his right? His right, facing h, is
## (-h.y, h.x) (MatchMotion.move_off).
static func _right(h: Vector2, to: Vector2) -> bool:
	return to.dot(Vector2(-h.y, h.x)) > 0.0


## Clip `name` is in the pack and his spot is no nearer than the clip's own end point.
static func _fits(moves: Dictionary, name: String, d: float) -> bool:
	if not moves.has(name):
		return false
	var end = (moves[name] as Dictionary).get("end", Vector2.ZERO)
	return d >= (end as Vector2).length()
