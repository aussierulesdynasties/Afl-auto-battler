class_name MatchMotion
extends RefCounted
## Player and ball movement for the live match view. Presentation only: nothing
## here reads or writes MatchSim state.
##
## Units are metres and presentation seconds. Presentation time runs a little
## faster than real time (see MatchDirector.TEMPO), so speeds are a real
## player's scaled by that: a 30 km/h sprint (~8.5 m/s) is about 13 m/s here.
##
## Players are steered, not lerped: velocity changes are capped by acceleration
## and braking limits, so starts, stops and turns take time and paths curve.
## A token only reads a new goal after its own reaction delay, which keeps a
## team from moving as one rigid block.

## The standard oval's half-axes: MatchSim's own ground, whose goal line is at +-85 m
## (Ratings "goal_line"), a little inside the boundary.
const STD_HALF_LEN := 86.3
## The standard oval's half width (m).
const STD_HALF_WID := 67.4
## The standard oval's goal line, m from the middle.
const STD_GOAL_X := 85.0
## How far the goal line sits inside the boundary at the middle of the goals.
const GOAL_IN := STD_HALF_LEN - STD_GOAL_X
## The ground this match is played on: its half-axes and goal line (use_field). Every
## ground plays at its own size (row 202 2b): the MCG long and wide, North Hobart small.
## The defaults are written out, not taken from the constants above: a static var set
## from an expression stays 0 when a tool runs with --script (VignetteGround.GOAL_Y).
static var HALF_LEN := 86.3
static var HALF_WID := 67.4
static var GOAL_X := 85.0


## Play on a ground whose boundary has these half-axes (metres); Vector2.ZERO is the
## standard oval. The boundary is the ellipse with those half-axes (any traced shape is dropped:
## use_shape after this to play on one).
static func use_field(half: Vector2) -> void:
	# A Vector2 holds 32-bit floats: the standard oval's 86.3 came back 86.3000031 and missed
	# the exact standard values, so gx was no longer the identity there. The standard oval
	# (no size, or its own size) takes the constants themselves.
	if half.x <= 0.0 or half.y <= 0.0 or half.is_equal_approx(Vector2(STD_HALF_LEN, STD_HALF_WID)):
		HALF_LEN = STD_HALF_LEN
		HALF_WID = STD_HALF_WID
		GOAL_X = STD_GOAL_X
		SHAPE = PackedFloat32Array()
		return
	HALF_LEN = half.x
	HALF_WID = half.y
	GOAL_X = half.x - GOAL_IN
	SHAPE = PackedFloat32Array()


## The boundary line's real shape, where the ground's has been traced (use_shape; data/ground_boundaries.json):
## r(t) = a0 + sum over k of (a_k cos kt + b_k sin kt), about the midpoint of the goals, t from the +x goal
## towards +y. Empty: the boundary is the ellipse HALF_LEN x HALF_WID. A real boundary is no ellipse (Norwood
## is squarer, its pockets 5 to 12 m outside the best one) and need not be the same both ends or both sides.
static var SHAPE := PackedFloat32Array()
## The shape sampled round the ground (_shape_tables): radius, the outward normal, and how much further than
## a margin measured square to the line the same margin reaches along the ray from the middle (1 / cos).
const SHAPE_N := 1440
static var _r := PackedFloat32Array()
static var _nrm := PackedVector2Array()
static var _sec := PackedFloat32Array()
## The boundary's y at x (every WID_STEP m from -_wid_x0), on the +y side (_wid_pos) and the -y side (_wid_neg,
## kept positive); and each end's x on the line through the goals (_end_pos, _end_neg).
const WID_STEP := 0.25
static var _wid_pos := PackedFloat32Array()
static var _wid_neg := PackedFloat32Array()
static var _wid_x0 := 0.0
static var _end_pos := 0.0
static var _end_neg := 0.0


## Play on a traced boundary: `coef` its Fourier radius (SHAPE), `goal_x` half the distance between the middles
## of the goal lines (the goals stand at +-goal_x on the x axis). HALF_LEN and HALF_WID become the shape's
## half-extents, so whatever sizes a picture by them still takes in the whole ground.
static func use_shape(coef: PackedFloat32Array, goal_x: float) -> void:
	if coef.size() < 3 or coef.size() % 2 == 0 or goal_x <= 0.0:
		return
	SHAPE = coef
	GOAL_X = goal_x
	_shape_tables()


## True when a traced ground shape is set (SHAPE), else the oval is an ellipse.
static func shaped() -> bool:
	return not SHAPE.is_empty()


## The Fourier radius and its rate of change with t, at t.
static func _series(coef: PackedFloat32Array, t: float) -> Vector2:
	var r := coef[0]
	var dr := 0.0
	var k := 1
	while 2 * k < coef.size():
		var c := cos(k * t)
		var s := sin(k * t)
		r += coef[2 * k - 1] * c + coef[2 * k] * s
		dr += k * (coef[2 * k] * c - coef[2 * k - 1] * s)
		k += 1
	return Vector2(r, dr)


## A traced radius `coef` (as SHAPE) at angle t: the shape's own evaluation, for any other curve (a fence).
static func series_r(coef: PackedFloat32Array, t: float) -> float:
	return _series(coef, t).x


## Samples SHAPE round SHAPE_N angles into the radius, outward normal and secant tables, sets HALF_LEN and
## HALF_WID to the shape's reach, the ends' radii, and the tables of the widest y each side over x.
static func _shape_tables() -> void:
	_r.resize(SHAPE_N)
	_nrm.resize(SHAPE_N)
	_sec.resize(SHAPE_N)
	var max_x := 0.0
	var max_y := 0.0
	for i in SHAPE_N:
		var t := TAU * i / SHAPE_N
		var v := _series(SHAPE, t)
		var u := Vector2(cos(t), sin(t))
		# The tangent is dr u + r u_perp; the outward normal is square to it, away from the middle.
		var tg := u * v.y + u.orthogonal() * -v.x
		var n := Vector2(tg.y, -tg.x).normalized()
		if n.dot(u) < 0.0:
			n = -n
		_r[i] = v.x
		_nrm[i] = n
		_sec[i] = 1.0 / maxf(n.dot(u), 0.3)
		max_x = maxf(max_x, absf(v.x * u.x))
		max_y = maxf(max_y, absf(v.x * u.y))
	HALF_LEN = max_x
	HALF_WID = max_y
	_end_pos = _r[0]
	_end_neg = _r[SHAPE_N / 2]
	# The width tables: every segment of the sampled line lays its y on the x bins it spans.
	_wid_x0 = ceilf(max_x) + 1.0
	var bins := int(2.0 * _wid_x0 / WID_STEP) + 1
	_wid_pos.resize(bins)
	_wid_neg.resize(bins)
	_wid_pos.fill(0.0)
	_wid_neg.fill(0.0)
	for i in SHAPE_N:
		var a := edge_point(TAU * i / SHAPE_N)
		var b := edge_point(TAU * (i + 1) / SHAPE_N)
		var lo := int(ceilf((minf(a.x, b.x) + _wid_x0) / WID_STEP))
		var hi := int(floorf((maxf(a.x, b.x) + _wid_x0) / WID_STEP))
		for j in range(maxi(lo, 0), mini(hi, bins - 1) + 1):
			var x := j * WID_STEP - _wid_x0
			var f := 0.0 if is_equal_approx(a.x, b.x) else (x - a.x) / (b.x - a.x)
			var y := lerpf(a.y, b.y, f)
			if y >= 0.0:
				_wid_pos[j] = maxf(_wid_pos[j], y)
			else:
				_wid_neg[j] = maxf(_wid_neg[j], -y)


## The sampled table at angle t, interpolated.
static func _at(table, t: float):
	var f := fposmod(t, TAU) / TAU * SHAPE_N
	var i := int(f) % SHAPE_N
	return lerp(table[i], table[(i + 1) % SHAPE_N], f - floorf(f))


## The boundary's distance from the middle of the goals at angle t (from the +x goal towards +y).
static func edge_r(t: float) -> float:
	if SHAPE.is_empty():
		var c := cos(t)
		var s := sin(t)
		return 1.0 / sqrt(c * c / (HALF_LEN * HALF_LEN) + s * s / (HALF_WID * HALF_WID))
	return _at(_r, t)


## The point on the boundary line at angle t.
static func edge_point(t: float) -> Vector2:
	return Vector2(cos(t), sin(t)) * edge_r(t)


## How far across the ground the boundary is at `x` along it, on the `side` (+1 or -1) of the line through the
## goals, less `margin_y`; with `margin_x` the ground is taken as that much shorter at the end (as the old
## ellipse sums shrank its half-length). Always >= 0. On an untraced ground it is exactly the ellipse's
## (HALF_WID - margin_y) sqrt(1 - (x / (HALF_LEN - margin_x))^2), as every caller used to work it out.
static func edge_y(x: float, side := 1.0, margin_y := 0.0, margin_x := 0.0) -> float:
	if SHAPE.is_empty():
		return (HALF_WID - margin_y) * sqrt(maxf(0.0, 1.0 - pow(x / (HALF_LEN - margin_x), 2.0)))
	var end := _end_pos if x >= 0.0 else _end_neg
	var xx := x * end / maxf(end - margin_x, 1.0)
	var f := (xx + _wid_x0) / WID_STEP
	var table := _wid_pos if side >= 0.0 else _wid_neg
	var i := clampi(int(f), 0, table.size() - 2)
	var y := lerpf(table[i], table[i + 1], clampf(f - i, 0.0, 1.0))
	return maxf(0.0, y - margin_y)


## The y on the boundary at `x` toward `y` clamped to the ground less those margins: a spot kept across the
## ground (where the old sums clamped to -ymax..ymax of the ellipse).
static func clamp_across(x: float, y: float, margin_y := 0.0, margin_x := 0.0) -> float:
	if SHAPE.is_empty():
		var ymax := edge_y(x, 1.0, margin_y, margin_x)
		return clampf(y, -ymax, ymax)
	return clampf(y, -edge_y(x, -1.0, margin_y, margin_x), edge_y(x, 1.0, margin_y, margin_x))


## A point `out` metres beyond the boundary line toward angle t: on the ellipse, its half-axes each `out`
## longer (as the flat view's rings were always drawn); on a traced line, `out` square to the line.
static func ring_point(t: float, out := 0.0) -> Vector2:
	if SHAPE.is_empty():
		return Vector2(cos(t) * (HALF_LEN + out), sin(t) * (HALF_WID + out))
	return edge_point(t) + _at(_nrm, t).normalized() * out


## The boundary `out` metres out (ring_point), `n` pieces round, closed (n + 1 points).
static func ring(n: int, out := 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		pts.append(ring_point(TAU * float(i) / float(n), out))
	return pts


## What sets the field's shape, for a cache that is built for one ground: its size, and its traced line.
static func field_key() -> String:
	return "%s|%s|%s" % [HALF_LEN, HALF_WID, hash(SHAPE)]


## The end of the ground at the `end` (+1 or -1) goal, on the line through the goals.
static func end_x(end: float) -> float:
	if SHAPE.is_empty():
		return HALF_LEN
	return _end_pos if end >= 0.0 else _end_neg


## The standard oval's x (MatchSim's field position, a set-up spot) on this ground.
## Inside each 50 m arc the distance from goal is kept, so a 40 m set shot is 40 m out
## on every ground; the centre square keeps its own 25 m either side where the ground
## has room; between the two the ground takes up the difference. Identity on the
## standard oval. Monotonic, odd, and +-STD_GOAL_X lands on +-GOAL_X.
static func gx(x: float) -> float:
	if GOAL_X == STD_GOAL_X:
		return x
	var a := absf(x)
	var arc := GOAL_X - 50.0                      # this ground's 50 m line, from the centre
	var sq := minf(25.0, arc * 25.0 / 35.0)       # the centre square's edge where it fits
	var out: float
	if a >= 35.0:
		out = GOAL_X - (STD_GOAL_X - a)
	elif a >= 25.0:
		out = sq + (a - 25.0) / 10.0 * (arc - sq)
	else:
		out = a / 25.0 * sq
	return out if x >= 0.0 else -out


## This ground's x back on the standard oval: the inverse of gx.
static func sx(x: float) -> float:
	if GOAL_X == STD_GOAL_X:
		return x
	var a := absf(x)
	var arc := GOAL_X - 50.0
	var sq := minf(25.0, arc * 25.0 / 35.0)
	var out: float
	if a >= arc:
		out = STD_GOAL_X - (GOAL_X - a)
	elif a >= sq:
		out = 25.0 + (a - sq) / maxf(arc - sq, 0.001) * 10.0
	else:
		out = a / maxf(sq, 0.001) * 25.0
	return out if x >= 0.0 else -out


## How much wider (or narrower) this ground is than the standard oval: a spot set by
## the width of the ground (a wing, a flank, a pocket) moves out or in by this.
static func wy() -> float:
	return HALF_WID / STD_HALF_WID


## A spot on the standard oval (a slot, a set-up) on this ground: x by gx, y by wy.
static func on_ground(v: Vector2) -> Vector2:
	return Vector2(gx(v.x), v.y * wy())

## How many times real time the picture runs (rule 2.49; MatchDirector.TEMPO reads it from here, so this
## file needs nothing that reaches the autoloads): drawn speeds are a token's times this.
const TEMPO := 1.65
## The share of top speed structural running is run at, when there is no urgency.
const JOG_SHARE := 0.52      # structural running is a jog, not a sprint
## The most a token speeds up, m/s^2.
const ACCEL := 14.0          # m/s^2 speeding up
## The most a token slows down or turns hard, m/s^2.
const BRAKE := 20.0          # m/s^2 slowing down or turning hard
## Within this distance (m) of its target a token settles.
const ARRIVE_STOP := 0.35    # inside this, a token settles
## The closest two bodies may come, m.
const MIN_SEP := 1.5         # bodies do not overlap more than this
## Motion limits that hold for every shape and every call (the motion critic,
## 2026-10-18: one-frame snaps of 4 to 10 m and a crash at twice a sprint).
## SPRINT caps how far any token moves in a step, whatever asks it to move: a
## new goal, a set-up's quicker reset, Throw numbers at it's legs, or bodies
## easing apart. It is the fastest carry rating's top speed (14.6) rounded up.
## WALK is the pace bodies in a pile ease apart at: never an instant push.
const SPRINT := 15.0
## The pace (m/s) bodies in a pile ease apart at.
const WALK := 2.5
## Bodies steer round each other instead of passing through (2026-11-16: a
## running man went straight through another, 1,361 times in three matches).
## Two proven crowd methods, as in Weiss et al. 2017 ("Position-Based
## Multi-Agent Dynamics for Real-Time Crowd Simulation"):
## - far off, anticipation: each body feels the time-to-collision force of
##   Karamouzas, Skinner and Guy 2014 ("Universal Power Law Governing
##   Pedestrian Interactions"), E = k / tau^2 * exp(-tau / tau0), so it turns
##   or checks before a collision rather than at it (avoid);
## - at contact, a limit: two bodies may not close inside BODY of each other
##   (hold_apart). It only takes back the part of a step that closed the gap,
##   so it never pushes anyone and never adds motion.
## Contact that is meant (a tackle, a smother, a pack, a ruck contest, a
## marking contest) is left to happen: the director names those bodies, which
## do not avoid each other and may close to TOUCH.
const LIE_CLEAR := 0.6        # m: a standing man's hips this far from any part of a man lying down
## Hips apart, m, that a player and an umpire pass at (director 2026-12-05, "2.5 m hips apart":
## about two metres of grass between them). Both keep it: the players in avoid, the umpire in
## clear_course.
const UMP_ROOM := 2.5
## The weight on a course that meets someone (RVO Library's default safety factor, 7.5): a run
## that meets a man in t seconds counts as bending it by UMP_SAFETY / t m/s.
const UMP_SAFETY := 7.5
## Hip to hip at contact, m: about one body wide.
const BODY := 0.75           # hip to hip at contact: about one body wide
## How close (m) two bodies the play means to touch may come.
const TOUCH := 0.45          # ...and when the play means them to touch: chest to chest, never one body inside another
## The avoidance power law's scale.
const AVOID_K := 1.5         # the power law's scale (Karamouzas et al.: 1.5)
## Seconds to a collision beyond which it hardly counts.
const AVOID_TAU0 := 1.0      # s: collisions further off than this hardly count
## Bodies further off than this (m) are not avoided.
const AVOID_SEE := 9.0       # m: bodies further off are not considered
## The most avoidance can push a token, m/s^2.
const AVOID_MAX := BRAKE     # m/s^2: avoiding turns no harder than braking


## Starts, stops and 90 and 180 degree turns from MoCap Online's Mobility 27B Pro (director 2026-12-04:
## "these are natural movements, the sim has to follow reality"; "Yes, match the pack"). While one
## plays, the token runs the clip's own ground path (the hips' travel, baked beside the clip by
## tools/oval3d/gaits/retarget_bvh.py) instead of steering, and the 3D view plays the clip on him, so
## the picture and the move are the same data. Each entry: {fps, path: [[ahead, right, yaw_left], ...]}
## from where the move begins, ahead along his run (a turn, a stop) or his facing (a start). The licence
## keeps the file private (docs/EPIC_ASSETS.md); without it nobody plays a move and steering is as before.
const MOVES_JSON := "res://assets/oval3d/moves_clips.moves.json"
## The centre-bounce ruck contest as two moves, ruck_win and ruck_loss (tools/oval3d/gaits/bake_ruck_moves.gd):
## both rucks run in on ruck_win, the loser carries on into ruck_loss after the tap (director 2026-12-05).
## Private as the clips.
const RUCK_JSON := "res://assets/oval3d/ruck_clips.moves.json"
## The mark, turn and handball in one take, from the ball in his hands to the clip's end (MatchDirector.TURN_MOVE).
const TURN_JSON := "res://assets/oval3d/mark_turn_clips.moves.json"
## Turns: a change of 70 to 110 degrees off his run plays the 90 clip, 135 and over the 180 clip; other
## angles keep the planted swing (director 2026-12-04).
const TURN_90 := [deg_to_rad(70.0), deg_to_rad(110.0)]
## The least change (rad) that plays a 180 clip.
const TURN_180 := deg_to_rad(135.0)
## Drawn m/s from which the run versions play, under it the jog ones (director: 18 km/h).
const MOVE_RUN_FROM := 5.0
## Drawn m/s: slower than this he stands (Oval3DAnim.WALK_FROM) and a start can play; faster than
## RUN_FROM he runs and a stop or a turn can.
const STAND_BELOW := 0.6
## Drawn m/s: faster than this he runs (Oval3DAnim.RUN_FROM); a start plays only for a man setting off
## faster, a turn only for one running and still to run.
const RUN_FROM := 2.0
## A stop plays only for a spot that has stayed put (within GOAL_STILL m) for a full redraw of the
## team's shape (MatchDirector.STRUCTURE_EVERY): a spot that follows a man moves at each redraw, so he
## never plays a full stop after a moving man (director 2026-12-04: "Unmoved for 0.45 s").
const GOAL_STILL := 0.05
## s the spot must have stayed put (MatchDirector.STRUCTURE_EVERY).
const GOAL_STILL_S := 0.45
## The clips' frames: name -> {fps, len (s), pts (PackedVector3Array: ahead, right, yaw), vin, vout (m/s
## over the first and last 0.1 s), end (Vector2 ahead, right at the last frame)}. Read once (moves()).
## s of the picture at 1x after a set-off or a stop ends before he can play another set-off or stop
## (director 2026-12-04: "yeah" to "wait 1 second"): his spot shifts a little at each redraw, and
## without it he set off, stopped and set off again inside 1.6 s. Turns are not held back.
const MOVE_REST := 1.0
## m: a start, stop or turn plays out unless the play moves his spot more than this from the one
## it began for; then he drops it and heads for the new one (director 2026-12-05: "Yes, both": a
## tiny change of spot, under 1 m, and he finishes the clip).
const MOVE_QUIT := 1.0
static var _moves := {}
static var _moves_read := false
## False keeps every move off (a capture or test of the steering alone).
static var moves_on := true


## The move clips' paths (MOVES_JSON), {} when the private file is not there.
static func moves() -> Dictionary:
	if not _moves_read:
		_moves_read = true
		for file in [MOVES_JSON, RUCK_JSON, TURN_JSON]:
			_read_moves(file)
	return _moves if moves_on else NO_MOVE


## Reads one file of move paths into _moves (none when the private file is not there).
static func _read_moves(file: String) -> void:
	var res = load(file) if ResourceLoader.exists(file) else null
	var data = (res as JSON).data if res is JSON else null
	if data is Dictionary:
		for name in data:
			var e: Dictionary = data[name]
			var fps := float(e.get("fps", 30.0))
			var pts := PackedVector3Array()
			for q in e.get("path", []):
				pts.append(Vector3(float(q[0]), float(q[1]), float(q[2])))
			if pts.size() < 4 or fps <= 0.0:
				continue
			var n := pts.size()
			var flat := func(v: Vector3) -> Vector2: return Vector2(v.x, v.y)
			_moves[name] = {"fps": fps, "len": (n - 1) / fps, "pts": pts,
					"vin": (flat.call(pts[3]) - flat.call(pts[0])).length() * fps / 3.0,
					"vout": (flat.call(pts[n - 1]) - flat.call(pts[n - 4])).length() * fps / 3.0,
					"end": flat.call(pts[n - 1]), "tap": float(e.get("tap", -1.0))}


## Move `name`'s ahead, right and yaw at clip second c (between frames, interpolated).
static func move_at(name: String, c: float) -> Vector3:
	var m: Dictionary = _moves[name]
	var pts: PackedVector3Array = m["pts"]
	var f := clampf(c, 0.0, float(m["len"])) * float(m["fps"])
	var k := mini(int(f), pts.size() - 2)
	return pts[k].lerp(pts[k + 1], f - k)


## Where move `name` has carried him by clip second c, on the ground, from where it began: `h` the way
## the clip's ahead points (a unit vector). His right, facing h, is (-h.y, h.x) (the 3D view draws a
## token's x, y at the node's x, z, a figure faces +z at yaw 0 and his right is -x).
static func move_off(name: String, h: Vector2, c: float) -> Vector2:
	var q := move_at(name, c)
	return h * q.x + Vector2(-h.y, h.x) * q.y


## True when the spot a token heads for has stayed put for GOAL_STILL_S.
static func goal_still(t: Dictionary) -> bool:
	return float(t.get("goal_still", 0.0)) >= GOAL_STILL_S


## How long the token's spot has stayed put (goal_still), counted on each step.
static func _note_goal(t: Dictionary, dt: float) -> void:
	var g: Vector2 = t["goal"]
	if not t.has("goal_at") or (t["goal_at"] as Vector2).distance_to(g) > GOAL_STILL:
		t["goal_at"] = g
		t["goal_still"] = 0.0
	else:
		t["goal_still"] = float(t.get("goal_still", 0.0)) + dt


## The turn clip for a man running at `drawn` m/s whose spot lies at `to` from him, his run along `v`,
## or "" when no turn plays (the change is under 70 degrees, between 110 and 135, or the spot is nearer
## than the clip's own end point: director 2026-12-04 "Skip the clip").
static func _turn_clip(v: Vector2, to: Vector2, drawn: float) -> String:
	var off := absf(v.angle_to(to))
	var deg := ""
	if off >= TURN_90[0] and off <= TURN_90[1]:
		deg = "90"
	elif off >= TURN_180:
		deg = "180"
	else:
		return ""
	var h := v.normalized()
	var right := to.dot(Vector2(-h.y, h.x)) > 0.0
	var name := "turn_%s_%s%s" % ["run" if drawn >= MOVE_RUN_FROM else "jog", "r" if right else "l", deg]
	if not _moves.has(name) or to.length() < ((_moves[name] as Dictionary)["end"] as Vector2).length():
		return ""
	return name


## The answer for "no move": one shared, read-only empty dictionary, so the many steps that begin
## none (every player, every frame) make no new one each time.
const NO_MOVE := {}


## The move a token should begin this step, or NO_MOVE for none: a start for a standing man setting off
## faster than RUN_FROM, a turn for a running man whose spot is 70-110 or 135+ degrees off his run, a
## stop for a running man whose spot is still and within the clip's stopping ground. `to` and `d` are
## his spot from him, `top` the pace he heads for (director seconds), `desired` this step's steering
## speed toward it.
static func _pick_move(t: Dictionary, to: Vector2, d: float, top: float, desired: float) -> Dictionary:
	if moves().is_empty() or t.has("cap") or float(t["air"]) > 0.0 or d < 0.001:
		return NO_MOVE
	var vel: Vector2 = t["vel"]
	var drawn := vel.length() * TEMPO
	var want := desired * TEMPO
	var run := "run" if top * TEMPO >= MOVE_RUN_FROM else "jog"
	var rest := t.has("move_rest")
	if drawn < STAND_BELOW:
		if want <= RUN_FROM or rest:
			return NO_MOVE
		# The angle off the way he faces (the 3D view's facing, Oval3DAnim: a standing man faces the
		# ball); without a view, the way he is going.
		var yaw := float(t.get("face", atan2(to.x, to.y)))
		var h := Vector2(sin(yaw), cos(yaw))
		var off := absf(h.angle_to(to))
		var k := clampi(roundi(off / deg_to_rad(45.0)), 0, 4)
		var right := to.dot(Vector2(-h.y, h.x)) > 0.0
		var name := "start_%s_%s" % [run, "f" if k == 0 else ("r" if right else "l") + str(k * 45)]
		if not _moves.has(name):
			return NO_MOVE
		var m: Dictionary = _moves[name]
		if d < (m["end"] as Vector2).length():
			return NO_MOVE
		# A start plays at its filmed pace; he leaves it at the clip's own end pace and speeds up to
		# his top from there (director 2026-12-04: "Filmed speed, then speed up").
		return {"name": name, "c": 0.0, "h": h, "rate": 1.0}
	if drawn <= RUN_FROM:
		return NO_MOVE
	var speed := vel.length()
	if absf(vel.angle_to(to)) < TURN_90[0]:
		if not goal_still(t) or rest:
			return NO_MOVE
		var name := "stop_jog"
		if drawn >= MOVE_RUN_FROM:
			# By the foot he has up (the 3D view's, Oval3DAnim): LU, the left up, the right planted.
			var foot := int(t.get("foot", -1))
			name = "stop_run_lu" if foot == 1 else ("stop_run_ru" if foot == 0 else "stop_run")
		if not _moves.has(name):
			return NO_MOVE
		var m: Dictionary = _moves[name]
		if d > (m["end"] as Vector2).x:
			return NO_MOVE
		# Going for a loose ball ("reach", how near it he has to get), not for a stop that ends wide of it: he pulled up
		# 1.1 to 1.9 m to the side of one lying still, 4 kicks in 39 (25 Dec 2026).
		if t.has("reach") and move_off(name, vel / speed, float(m["len"])).distance_to(to) > float(t["reach"]):
			return NO_MOVE
		return {"name": name, "c": 0.0, "h": vel / speed, "rate": speed / maxf(float(m["vin"]), 0.1)}
	if want <= RUN_FROM:
		return NO_MOVE
	var turn := _turn_clip(vel, to, drawn)
	if turn == "":
		return NO_MOVE
	return {"name": turn, "c": 0.0, "h": vel / speed,
			"rate": speed / maxf(float((_moves[turn] as Dictionary)["vin"]), 0.1)}


## One step of the move the token is in: he goes where the clip's path takes him from where he is
## (so whatever kept him apart from a man last step still holds) and his velocity is the path's. The
## move ends at the clip's end, and he steers again from there.
static func _move_step(t: Dictionary, dt: float) -> void:
	var m: Dictionary = t["move"]
	var name := str(m["name"])
	var c0 := float(m["c"])
	var c1 := minf(c0 + float(m["rate"]) * dt, float((_moves[name] as Dictionary)["len"]))
	var h: Vector2 = m["h"]
	var moved := move_off(name, h, c1) - move_off(name, h, c0)
	m["c"] = c1
	var pos: Vector2 = (t["pos"] as Vector2) + moved
	var vel := moved / dt if dt > 0.0 else Vector2.ZERO
	var length := float((_moves[name] as Dictionary)["len"])
	if c1 >= length:
		if name.begins_with("start_") or name.begins_with("stop_"):
			t["move_rest"] = MOVE_REST * TEMPO
		t.erase("move")
		if m.get("stay", false):
			# He stays where the move (and whatever held him apart from a man) left him.
			t["goal"] = pos
			t["pending"] = pos
			t["react_left"] = 0.0
		# He leaves it at the clip's own end speed (its last 0.1 s), not this step's sliver of a move.
		var tail := 3.0 / float((_moves[name] as Dictionary)["fps"])
		vel = (move_off(name, h, length) - move_off(name, h, length - tail)) / tail * float(m["rate"])
		if not m.get("stay", false):
			# He runs on out of it: the rest of this step at that speed, not half a step and a hitch.
			pos += vel * maxf(0.0, dt - (length - c0) / float(m["rate"]))
	if not bool(t.get("over_line", false)):
		var clamped := clamp_to_oval(pos, 1.0)
		if clamped != pos:
			var n := fence_normal(clamped)
			vel -= n * maxf(0.0, vel.dot(n))
			pos = clamped
	t["pos"] = pos
	t["vel"] = vel


## A new token at `pos`. `top` is its sprint speed; `reaction` its read delay.
static func make_token(pos: Vector2, top: float, reaction: float) -> Dictionary:
	return {
		"pos": pos, "vel": Vector2.ZERO, "goal": pos, "pending": pos,
		"react_left": 0.0, "reaction": reaction, "top": top,
		"urgency": 0.0, "pending_urgency": 0.0, "down": 0.0, "air": 0.0,
		# Dead-ball repositioning pace (set-ups only): scales speed and
		# acceleration so a reset that takes half a minute in a real game
		# fits a few seconds. 1.0 in play.
		"reset": 1.0,
	}


## Ask a token to head for `goal`. The token keeps its current goal until its
## reaction delay has passed; `immediate` skips the delay (a set play the
## player already knows, such as walking back for a centre bounce).
## `past_line` lets him leave the ground for it (a defender running the ball
## over his own goal line, a kick-in man fetching it from there): step() stops
## holding him inside until he is back on the ground with a goal on it.
static func set_goal(t: Dictionary, goal: Vector2, urgency: float, immediate := false, past_line := false) -> void:
	t.erase("reach")   # it went with where he was going: whoever sends him after the ball says so again
	if past_line:
		t["over_line"] = true
	else:
		goal = clamp_to_oval(goal, 2.0)
	if immediate:
		t["goal"] = goal
		t["pending"] = goal
		t["urgency"] = urgency
		t["pending_urgency"] = urgency
		t["react_left"] = 0.0
		return
	t["pending"] = goal
	t["pending_urgency"] = urgency
	if float(t["react_left"]) > 0.0:
		return  # still reading the play; the latest goal applies when it ends
	if (t["goal"] as Vector2).distance_to(goal) > 1.5:
		# A real change of plan waits for the read; small corrections (tracking
		# a moving player) apply at once.
		t["react_left"] = float(t["reaction"])
	else:
		t["goal"] = goal
		t["urgency"] = urgency


## What runs down on a man whether he is on his feet or on the turf, over `dt` seconds: his read of the play (once he
## has it, he heads for where it last sent him, set_goal) and the rest after his last start or stop.
static func count_down(t: Dictionary, dt: float) -> void:
	if t.has("move_rest"):
		t["move_rest"] = float(t["move_rest"]) - dt
		if float(t["move_rest"]) <= 0.0:
			t.erase("move_rest")
	if float(t["react_left"]) > 0.0:
		t["react_left"] = float(t["react_left"]) - dt
		if float(t["react_left"]) <= 0.0:
			t["goal"] = t["pending"]
			t["urgency"] = t["pending_urgency"]


## One integration step of `dt` seconds.
static func step(t: Dictionary, dt: float) -> void:
	count_down(t, dt)
	if float(t["air"]) > 0.0:
		t["air"] = maxf(0.0, float(t["air"]) - dt)
	_note_goal(t, dt)
	if t.has("move"):
		# A move he is in plays out (director 2026-12-04: "Finish the move"), unless he is knocked
		# down, leaves the turf or is held to a set pace.
		if float(t["down"]) > 0.0 or float(t["air"]) > 0.0 or t.has("cap") or moves().is_empty():
			t.erase("move")
		elif (t["goal"] as Vector2).distance_to((t["move"] as Dictionary).get("goal", t["goal"])) > MOVE_QUIT:
			# The play sends him somewhere new: he drops the move and heads there (Oval3DAnim
			# eases the run or stand in from the move's last pose).
			t.erase("move")
		else:
			_move_step(t, dt)
			return
	var pos: Vector2 = t["pos"]
	var vel: Vector2 = t["vel"]
	var desired := Vector2.ZERO
	if float(t["down"]) > 0.0:
		t["down"] = maxf(0.0, float(t["down"]) - dt)
	else:
		var to: Vector2 = (t["goal"] as Vector2) - pos
		var d := to.length()
		var top: float = float(t["top"]) * float(t.get("reset", 1.0)) \
				* lerpf(JOG_SHARE, 1.0, clampf(float(t["urgency"]), 0.0, 1.0))
		if t.has("cap"):
			top = minf(top, float(t["cap"]))   # held to a set pace (a scoop's own run)
		if d > ARRIVE_STOP:
			# Arrive: the fastest speed from which the token can still stop
			# at the goal, so it eases in instead of overshooting.
			var speed := minf(top, sqrt(2.0 * BRAKE * float(t.get("reset", 1.0)) * 0.55
					* maxf(0.0, d - ARRIVE_STOP * 0.5)))
			desired = to / d * speed
			var mv := _pick_move(t, to, d, top, speed)
			if not mv.is_empty():
				mv["goal"] = t["goal"]
				t["move"] = mv
				_move_step(t, dt)
				return
	var dv := desired - vel
	var limit := (ACCEL if desired.length_squared() > vel.length_squared()
			and dv.dot(vel) >= 0.0 else BRAKE) * float(t.get("reset", 1.0)) * dt
	vel += dv.limit_length(limit)
	# Steering round the bodies ahead (avoid), within the braking limit.
	vel += (t.get("avoid", Vector2.ZERO) as Vector2) * dt
	vel = vel.limit_length(SPRINT)
	var free := bool(t.get("over_line", false))
	if not free:
		vel = _fence_brake(pos, vel, float(t.get("reset", 1.0)))
	pos += vel * dt
	var clamped := clamp_to_oval(pos, 1.0)
	if free:
		# Off the ground on purpose (set_goal's past_line): held in again only once he
		# is back on it, heading somewhere on it (no jump back over the line).
		var g: Vector2 = t["goal"]
		if clamped == pos and clamp_to_oval(g, 1.0) == g:
			t.erase("over_line")
	elif clamped != pos:
		# On the fence he slides along it: only the speed into it goes
		# (row 201 gap 13: halving the whole speed each step was a dead stop).
		var n := fence_normal(clamped)
		vel -= n * maxf(0.0, vel.dot(n))
		pos = clamped
	t["pos"] = pos
	t["vel"] = vel


## Ease overlapping bodies apart over `dt` seconds (positions only, half each
## way): each body moves at most WALK * dt, so a pile parts at a walk and
## never jumps.
## Pairs both in `bodied` (ids: men whose bodies are physical on the 3D oval, Oval3DBodies) are left
## to their bodies' contact.
static func separate(tokens: Array, dt: float, bodied: Dictionary = {}) -> void:
	var n := tokens.size()
	var pos := PackedVector2Array()
	pos.resize(n)
	for i in range(n):
		pos[i] = tokens[i]["pos"]
	var push := PackedVector2Array()
	push.resize(n)
	var any := false
	for i in range(n):
		var pa := pos[i]
		for j in range(i + 1, n):
			var d := pos[j] - pa
			if absf(d.x) >= MIN_SEP or absf(d.y) >= MIN_SEP:
				continue
			if bodied.has(i) and bodied.has(j):
				continue
			var l := d.length()
			if l >= MIN_SEP:
				continue
			# Two on the very same spot part along a line of their own.
			var u := d / l if l > 0.001 else Vector2.RIGHT.rotated(float(i * 7 + j))
			var half := u * (MIN_SEP - l) * 0.5
			push[i] -= half
			push[j] += half
			any = true
	if not any:
		return
	var most := WALK * dt
	for i in range(n):
		if push[i] != Vector2.ZERO:
			tokens[i]["pos"] = pos[i] + push[i].limit_length(most)


## True when tokens `i` and `j` are meant to touch: both are in `meant` (ids).
static func _meant(meant: Dictionary, i: int, j: int) -> bool:
	return meant.has(i) and meant.has(j)


## How much a token gives way to another (Weiss et al. 2017 weight each body's
## share of a constraint by its inverse mass): 1 for a man free to check or turn,
## 0 for a man the play holds to a set pace ("cap", a scoop's run), who keeps
## his line while the man in his way gives way for both of them.
static func _give(t: Dictionary) -> float:
	return 0.0 if t.has("cap") else 1.0


## Whether a man who gives way may be bumped aside by one who keeps his line (hold_apart):
## on his feet and on the run (over WALK), not down, standing or in the air.
static func _bumped_aside(t: Dictionary, give: float) -> bool:
	return give > 0.0 and float(t.get("down", 0.0)) <= 0.0 and float(t.get("air", 0.0)) <= 0.0 \
			and (t["vel"] as Vector2).length() > WALK


## Set each token's "avoid" (an acceleration, read by step) from the
## time-to-collision power law (Karamouzas, Skinner and Guy 2014; their
## reference force, with m = 2): the sooner two bodies on their present
## courses would come within BODY, the harder each turns or checks, the
## force pointing along the miss that is quickest to widen. A body on the deck
## does not steer, but the others still go round it. Pairs in `meant` (ids)
## do not avoid each other. `others` ([pos, vel] each) are the umpires on the
## 3D oval: the players go round them as round each other, and they go round
## the players (clear_course) (director 2026-12-05, "Both steer").
static func avoid(tokens: Array, meant: Dictionary = {}, others: Array = []) -> void:
	var n := tokens.size()
	var pos := PackedVector2Array()
	var vel := PackedVector2Array()
	pos.resize(n)
	vel.resize(n)
	var force := PackedVector2Array()
	force.resize(n)
	var give := PackedFloat32Array()
	give.resize(n)
	for i in range(n):
		pos[i] = tokens[i]["pos"]
		vel[i] = tokens[i]["vel"]
		give[i] = _give(tokens[i])
	for i in range(n):
		var pa := pos[i]
		for j in range(i + 1, n):
			var w := pos[j] - pa
			if absf(w.x) >= AVOID_SEE or absf(w.y) >= AVOID_SEE:
				continue
			if _meant(meant, i, j) or give[i] + give[j] <= 0.0:
				continue
			var f := _ttc_force(w, vel[i] - vel[j])
			if f == Vector2.ZERO:
				continue
			# Shared as the reference code shares it (each gets f), unless one keeps his line.
			var share := 2.0 / (give[i] + give[j])
			force[i] += f * give[i] * share
			force[j] -= f * give[j] * share
		if give[i] > 0.0:
			for o in others:
				# An umpire always gives way (1): each gets f, as two players do; UMP_ROOM apart.
				var w: Vector2 = (o[0] as Vector2) - pa
				if absf(w.x) < AVOID_SEE and absf(w.y) < AVOID_SEE:
					force[i] += _ttc_force(w, vel[i] - (o[1] as Vector2), UMP_ROOM) * give[i] * 2.0 / (give[i] + 1.0)
	for i in range(n):
		var t: Dictionary = tokens[i]
		t["avoid"] = Vector2.ZERO if float(t["down"]) > 0.0 else force[i].limit_length(AVOID_MAX)


## An umpire's line round the players (director 2026-12-05: he notices them "3 s before", curves
## gently away and passes "2.5 m hips apart", and goes round a whole group rather than through it).
## From `pos`, meaning to move at `want`, against `others` ([pos, vel] each), the velocity to run
## at: the smallest turn of `want` (5 degree steps, up to 120) on which no one comes within `room`
## in the next `ahead` seconds (one already that close only must not get closer), looked for first
## on `side`, the side he is already bending to (0: none; either, nearer first), so he does not
## swap sides. No turn clear at full pace: the same at half pace, then standing still.
## None clear: the try with the least penalty, as in the RVO Library's sampling (van den Berg,
## Lin and Manocha 2008): how far it bends his run (m/s) plus UMP_SAFETY / the seconds to contact.
static func clear_course(pos: Vector2, want: Vector2, others: Array, room: float, ahead: float,
		side: float) -> Vector2:
	var turns := [0.0]
	if side != 0.0:
		for k in range(1, 25):
			turns.append(side * k)
		for k in range(1, 25):
			turns.append(-side * k)
	else:
		for k in range(1, 25):
			turns.append(float(k))
			turns.append(float(-k))
	var best := want
	var least := INF
	for pace in [1.0, 0.5, 0.0]:
		for k in turns:
			var cv: Vector2 = want.rotated(deg_to_rad(5.0 * k)) * pace
			var first := INF
			for o in others:
				first = minf(first, _meet((o[0] as Vector2) - pos, cv - (o[1] as Vector2), room))
			if first >= ahead:
				return cv
			var cost := (cv - want).length() + UMP_SAFETY / maxf(first, 0.01)
			if cost < least:
				least = cost
				best = cv
			if pace == 0.0:
				break
	return best


## Seconds until a body at `w` from him, closing at `v` (his velocity less its), comes within
## `room`: 0 if inside it already and closing, INF if inside and not closing, or never.
static func _meet(w: Vector2, v: Vector2, room: float) -> float:
	var b := w.dot(v)
	var c := w.dot(w) - room * room
	if c <= 0.0:
		return 0.0 if b > 0.0 else INF
	var a := v.dot(v)
	if a < 0.000001 or b <= 0.0:
		return INF
	var disc := b * b - a * c
	if disc <= 0.0:
		return INF
	return (b - sqrt(disc)) / a


## The power law's force on a body whose neighbour is at `w` from it, moving at `v` relative to
## it (his speed less the neighbour's), "contact" at `room` hips apart: zero when they are that
## close already (hold_apart's job), moving apart, missing on these courses, or further off than
## four times AVOID_TAU0.
static func _ttc_force(w: Vector2, v: Vector2, room: float = BODY) -> Vector2:
	var a := v.dot(v)
	if a < 0.0001:
		return Vector2.ZERO
	var b := w.dot(v)
	var c := w.dot(w) - room * room
	if c <= 0.0 or b <= 0.0:
		return Vector2.ZERO
	var disc := b * b - a * c
	if disc <= 0.0:
		return Vector2.ZERO
	disc = sqrt(disc)
	var tau := (b - disc) / a
	if tau <= 0.0 or tau > AVOID_TAU0 * 4.0:
		return Vector2.ZERO
	# -dE/dx for the body (and the opposite for its neighbour), as in the reference code.
	return -AVOID_K * exp(-tau / AVOID_TAU0) * (v - (v * b - w * a) / disc) 			/ (a * tau * tau) * (2.0 / tau + 1.0 / AVOID_TAU0)


## Keep standing men off the bodies lying on the turf (`spots`, the parts of men down in a
## tackle's take; `lying` their token indices, skipped). A move that closes on a spot inside
## LIE_CLEAR gives back its closing part (he goes round, as in hold_apart), and a man already
## inside is eased out at a walk (as in separate). Moves only shrink but for that walk.
static func keep_off(tokens: Array, from: Array, spots: PackedVector2Array, lying: Dictionary, dt: float) -> void:
	if spots.is_empty():
		return
	for i in range(tokens.size()):
		if lying.has(i):
			continue
		var p: Vector2 = tokens[i]["pos"]
		var f: Vector2 = from[i]
		var moved := false
		for s in spots:
			var d := p - s
			if absf(d.x) >= LIE_CLEAR + 1.0 or absf(d.y) >= LIE_CLEAR + 1.0:
				continue
			if d.length() >= LIE_CLEAR:
				continue
			var u := f - s
			if u.length() < 0.001:
				u = d if d.length() > 0.001 else Vector2.RIGHT.rotated(float(i))
			u = u.normalized()
			var m := p - f
			var inward := m.dot(u)
			if inward < 0.0:
				p = f + m - u * inward
				moved = true
		for s in spots:
			var d := p - s
			var l := d.length()
			if l < LIE_CLEAR:
				var out := d / l if l > 0.001 else Vector2.RIGHT.rotated(float(i))
				p += out * minf(LIE_CLEAR - l, WALK * dt)
				moved = true
		if moved:
			tokens[i]["pos"] = p


## The contact limit: after a step, two bodies that closed inside BODY of each
## other give back the part of their moves that closed it (each in proportion
## to how much of the closing was his), so neither passes through the other.
## Only the closing part goes: a runner slides round the man in his way. Moves
## only shrink, so the SPRINT and WALK limits still hold, except that a runner
## crossing a man who keeps his line is bumped aside (under BODY); limit_step
## still holds every move to a sprint step. Bodies already
## inside BODY that are not closing are left to separate. `from` holds each
## token's position before the step; pairs in `meant` (ids) may close to TOUCH.
## Pairs both in `bodied` are left to their bodies' contact (as separate).
static func hold_apart(tokens: Array, from: Array, meant: Dictionary = {}, bodied: Dictionary = {}) -> void:
	var n := tokens.size()
	var pos := PackedVector2Array()
	pos.resize(n)
	var give := PackedFloat32Array()
	give.resize(n)
	for i in range(n):
		pos[i] = tokens[i]["pos"]
		give[i] = _give(tokens[i])
	for pass_i in range(3):
		var any := false
		for i in range(n):
			var p1 := pos[i]
			for j in range(i + 1, n):
				var p2 := pos[j]
				var d := p2 - p1
				if absf(d.x) >= BODY or absf(d.y) >= BODY:
					continue
				if bodied.has(i) and bodied.has(j):
					continue
				var l := d.length()
				var lim := TOUCH if _meant(meant, i, j) else BODY
				if l >= lim:
					continue
				var was: Vector2 = (from[j] as Vector2) - (from[i] as Vector2)
				var lw := was.length()
				if l >= lw - 0.0001:
					continue   # not closing
				var u := d / l if l > 0.001 else (was / lw if lw > 0.001 else Vector2.RIGHT)
				var in_i := maxf(0.0, (p1 - (from[i] as Vector2)).dot(u))
				var in_j := maxf(0.0, -(p2 - (from[j] as Vector2)).dot(u))
				var tot := in_i + in_j
				if tot < 0.00001:
					continue
				var back := minf(minf(lim, lw) - l, tot)
				# Each gives back his own closing, weighted by how much he gives way; a man
				# who keeps his line gives back only what the other cannot.
				var gi := in_i * give[i]
				var gj := in_j * give[j]
				var take_j := minf(back * gj / maxf(gi + gj, 0.00001), in_j)
				var take_i := minf(back - take_j, in_i)
				take_j = minf(back - take_i, in_j)
				# A man who keeps his line (going down for the ball) is not checked by a man
				# running across him: the runner is bumped aside the rest (under BODY - l). Left to
				# the keeper, brushing a man running across him at the ball took his whole closing
				# speed in a frame and he went down for it from a stop (nightly 46196543763, seed
				# 42, 2609 s: 4.6 to 1.1 m/s). Never a man down or standing (a tackled man, the man
				# on the mark): he is not shoved along the turf.
				if give[i] == 0.0 and take_i > 0.0 and _bumped_aside(tokens[j], give[j]):
					take_j += take_i
					take_i = 0.0
				elif give[j] == 0.0 and take_j > 0.0 and _bumped_aside(tokens[i], give[i]):
					take_i += take_j
					take_j = 0.0
				in_i = take_i
				in_j = take_j
				p1 -= u * take_i
				pos[i] = p1
				pos[j] = p2 + u * take_j
				tokens[i]["pos"] = p1
				tokens[j]["pos"] = pos[j]
				# Their closing speed goes too (only the closing part).
				var vi: Vector2 = tokens[i]["vel"]
				var vj: Vector2 = tokens[j]["vel"]
				if in_i > 0.0:
					tokens[i]["vel"] = vi - u * maxf(0.0, vi.dot(u))
				if in_j > 0.0:
					tokens[j]["vel"] = vj - u * minf(0.0, vj.dot(u))
				any = true
		if not any:
			return


## Hold a token's move this step to SPRINT * dt from where it started (`from`),
## whatever moved it: steering, easing apart, the oval's edge.
static func limit_step(t: Dictionary, from: Vector2, dt: float) -> void:
	var moved: Vector2 = (t["pos"] as Vector2) - from
	var most := SPRINT * dt
	if moved.length_squared() > most * most:
		t["pos"] = from + moved.limit_length(most)


## Seconds a token needs to reach `p` from rest-ish, for flight timing.
static func eta(t: Dictionary, p: Vector2) -> float:
	var d := maxf(0.0, (t["pos"] as Vector2).distance_to(p) - 1.0)
	var top := float(t["top"])
	# Time lost getting up to speed from the current velocity.
	var ramp := maxf(0.0, top - (t["vel"] as Vector2).length()) / ACCEL * 0.5
	return float(t["react_left"]) + ramp + d / top + move_time(t, p)


## Director seconds a token's moves add on the way to `p` (director 2026-12-04: "Yes, count it"): what
## is left of the move he is in, or else the 90 or 180 degree turn reaching p needs, at the rate it would
## play (his pace over the clip's). 0 without the move clips.
static func move_time(t: Dictionary, p: Vector2) -> float:
	if moves().is_empty():
		return 0.0
	if t.has("move"):
		var m: Dictionary = t["move"]
		return maxf(0.0, float((_moves[str(m["name"])] as Dictionary)["len"]) - float(m["c"])) \
				/ maxf(float(m["rate"]), 0.01)
	var vel: Vector2 = t["vel"]
	var drawn := vel.length() * TEMPO
	if drawn <= RUN_FROM:
		return 0.0
	var turn := _turn_clip(vel, p - (t["pos"] as Vector2), drawn)
	if turn == "":
		return 0.0
	var m: Dictionary = _moves[turn]
	return float(m["len"]) / maxf(vel.length() / maxf(float(m["vin"]), 0.1), 0.01)


## True when p is inside the ground, margin m in from its line (the traced shape or the ellipse).
static func inside_oval(p: Vector2, margin := 0.0) -> bool:
	if not SHAPE.is_empty():
		var t := p.angle()
		return p.length() <= _at(_r, t) - margin * _at(_sec, t)
	var ax := HALF_LEN - margin
	var ay := HALF_WID - margin
	return (p.x * p.x) / (ax * ax) + (p.y * p.y) / (ay * ay) <= 1.0


## The outward normal of the boundary nearest `p`.
static func fence_normal(p: Vector2) -> Vector2:
	if not SHAPE.is_empty():
		var m: Vector2 = _at(_nrm, p.angle())
		return m.normalized() if m.length_squared() > 0.0 else Vector2.RIGHT
	var n := Vector2(p.x / (HALF_LEN * HALF_LEN), p.y / (HALF_WID * HALF_WID))
	return n.normalized() if n.length_squared() > 0.0 else Vector2.RIGHT


## How near (m) the fence must be before a man running at it is slowed.
const FENCE_LOOK := 12.0
## A man running at the fence slows within his braking limit so he pulls up
## at it (row 201 gap 13), keeping his speed along it. `vel` is limited to the
## speed from which he can still stop before the 1 m margin.
## vel with its part toward the fence cut to the speed he can still stop from before the 1 m margin, at
## BRAKE times reset; his speed along the fence is kept. Unchanged when he runs away from it or it is further
## than FENCE_LOOK.
static func _fence_brake(pos: Vector2, vel: Vector2, reset: float) -> Vector2:
	var n := fence_normal(pos)
	var out := vel.dot(n)
	if out <= 0.0:
		return vel
	# Distance to the fence (less the margin) along the normal, near enough for an ellipse this round.
	var gap: float
	if not SHAPE.is_empty():
		# A traced line: the gap along the ray from the middle, brought square to the line.
		var t := pos.angle()
		var sec: float = _at(_sec, t)
		gap = (_at(_r, t) - sec - pos.length()) / sec
	else:
		var k := sqrt((pos.x * pos.x) / ((HALF_LEN - 1.0) * (HALF_LEN - 1.0))
				+ (pos.y * pos.y) / ((HALF_WID - 1.0) * (HALF_WID - 1.0)))
		gap = (1.0 - k) * pos.length() / maxf(k, 0.001)
	if gap > FENCE_LOOK:
		return vel
	var top := sqrt(2.0 * BRAKE * reset * maxf(0.0, gap))
	return vel - n * maxf(0.0, out - top) if out > top else vel


## Pull `p` back inside the oval shrunk by `margin` metres.
static func clamp_to_oval(p: Vector2, margin := 0.0) -> Vector2:
	if not SHAPE.is_empty():
		var t := p.angle()
		var most: float = _at(_r, t) - margin * _at(_sec, t)
		return p if p.length() <= most else p * (most / p.length())
	var ax := HALF_LEN - margin
	var ay := HALF_WID - margin
	var k := (p.x * p.x) / (ax * ax) + (p.y * p.y) / (ay * ay)
	if k <= 1.0:
		return p
	return p / sqrt(k)
