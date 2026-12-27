class_name BrainRuckContest
extends RefCounted
## The two rucks at a centre ball-up, from the moment the umpire goes to throw
## to the hit (footballing-brain N3 step C1, TODO row 232). One per ball-up, no
## statics. BrainWorld runs it (make(..., ball_up = true)); tests can run it on
## its own.
##
## The throw: straight up from the umpire's raised hand (body.json
## throw_release_m, where a tennis ball toss starts, MENDES13), held point up
## and not turning (throw_hold, DIR-2026-12-12-HOLD), aimed at a top
## throw_top_ratio times the two rucks' mean height ("twice the height of your
## rucks", AFLQ-UMP26); the top it reaches is drawn about that aim with spread
## throw_top_sd_m (tennis tosses across 12 players, MENDES13,
## DIR-2026-12-12-SPREAD). It comes down within throw_drift_m of the middle
## (DIR-2026-12-09-THROW), anywhere inside that circle alike.
##
## The run: each ruck stands where the setup put him until he starts, then
## runs straight in on the line through the goals, on his own sprint curve (his
## BrainMovement's top and tau). His hitting shoulder is on that line and his
## middle half a shoulder's width (ruck_half_width_m, GRYKO18) to the other
## side. He times the start himself (ruck_run_in, DIR-2026-12-12-RUNOWN): for
## the throw the umpire aims (its top the aim, straight up and down; nobody
## knows yet how this one will come out of the hand), the top of his leap meets
## the falling ball, over the middle shoulder to shoulder, half a body short of
## it chest to chest, where the other man will stop him (_start_run). From the
## back of the circle that is before the ball leaves the hand, as the umpire
## goes to throw (DIR-2026-12-11-RUNIN); no line says how long before.
## Once it is thrown he can see the ball's own flight and times his run to
## that: for a ball going higher than the aim he stops building speed and holds
## the pace he has, so the top of his leap meets this ball (_hold_pace); for a
## lower one he runs flat out. He never slows before he leaves the ground: no
## line gives a man's braking (gap G7-accel-braking). Should even the pace he
## had at the throw bring him in too soon (a ball more than three spreads over
## the aim), he stops dead under it, the same stand-in as BrainMovement's.
##
## The jump: once it is thrown he picks his take-off, from the release to the
## landing: the one that gets a hand to the ball soonest, knowing the ball's
## whole flight (the planner, below). How far out he leaves the ground is where
## his run has brought him by then. In the air he keeps moving in at
## ruck_air_carry of his run-in speed (TAI20). His hand reaches arm's length
## (gather_reach, TOPEND10) from his shoulder, which stands an arm below his
## reach:
## reach = ruck_standing_reach_ratio x (height + ruck_reach_per_rating_cm x
## (Ruck - ruck_rating_mean)) + his own arms (TOPEND15, DIR-2026-12-11-HIT,
## DIR-2026-12-12-LEAP).
##
## How high he gets (DIR-2026-12-12-LEAP, DIR-2026-12-12-CRAFT): each ruck has
## his own best running leap. His usual jump in a match is a share of it, set
## by his craft: ruck_leap_share between the two ratings of
## ruck_leap_share_ratings. He plans his run and his take-off on that. What he
## gets this time is off it by a spread of ruck_leap_sd of his best, and he
## finds out in the air. From a stand every jump is the difference between
## ruck_jump_running_m and ruck_jump_standing_m less (AFL-RUCK13).
##
## His hand (DIR-2026-12-12-CLOSER): it is out in time by a spread of
## ruck_hand_sd_s. Early, it waits for the ball; late, it gets there that much
## after the ball came within his reach, and the ball has dropped by then.
##
## Who wins (DIR-2026-12-11-HIT): the first hand to the ball wins the hit; two
## hands within ruck_clash_s of each other send it loose, however the rucks
## meet (DIR-2026-12-12-CLOSER), and so does a throw no hand gets to before it
## lands. How they meet:
## - the same hitting hand (both right, say): they go up shoulder to shoulder and
##   nothing stops either until the ball is settled. From then on they are body on body
##   (DIR-2026-12-13-RUCKLAND): they go no further past each other than level, or than
##   they already are, move on together in the air with momentum kept, and come down
##   together. It starts once the result is known, so it has no say in who wins;
## - opposite hands: they meet chest to chest, their middles never closer than
##   two half-widths. A man who would come closer stops there; if both are in
##   the air they move on together, momentum kept (each man's own weight_kg).
##
## Time runs in the world's steps; the moment the ball comes within a hand's
## reach inside a step is put on the straight line between the step's two ends.
##
## It ends at the hit; where the tap sends the ball is BrainTap's (step C2),
## from the ball at the touch and the winner's body then (body_at_touch: his
## speed over the ground and, in the air, up or down).
## The rucks stay the contest's until both have landed.
##
## Settings of the arithmetic, not football: the planner tries take-offs every
## PLAN_STEP s from the release to the landing, then every FINE_STEP s within
## FINE_HALF s of the best; a touch after he lands is looked for every
## LAND_SCAN s and then halved down.

const PLAN_STEP := 0.02
const FINE_HALF := 0.02
const FINE_STEP := 0.002
const LAND_SCAN := 0.002
const HALVINGS := 40
## Two touch times this close are the same moment (rounding, not time).
const TIE_EPS := 1e-9
## The least a jump can be, m: a guard of the arithmetic, over four spreads
## under any ruck's usual jump.
const LEAST_JUMP := 0.1
## Stand-in for zero when sharing a contact push between two men who did not
## move: a guard of the arithmetic.
const STILL_EPS := 1e-12

const HOME := 0
const AWAY := 1


## One ruck's run and jump. sgn is -1 for the home ruck (he comes from -x), +1
## for the away ruck; r is his distance from the middle along x, out the
## distance he stands at before his run, lead how long before the release he
## starts it (negative: after it), hold how long into his run he stops building
## speed and holds his pace (INF: he never does).
class Ruck:
	extends RefCounted
	## time_to(), run_for() and hold_for(): halve the time this many times, the
	## first two inside WHEN_MAX_S (settings of the arithmetic).
	const WHEN_HALVINGS := 50
	const WHEN_MAX_S := 5.0
	var v := NAN
	var ta := NAN
	var lead := NAN
	var hold := INF
	var reach := NAN
	## His best running leap and his usual jump in a match, m, and how fast he
	## leaves the ground for that jump, running and from a stand.
	var best := NAN
	var usual := NAN
	var vzr := NAN
	var vzs := NAN
	var kg := NAN
	var out := NAN
	var sgn := 0.0
	var y := 0.0
	var floor_t := NAN
	var take_off := NAN
	var r0 := NAN
	var vh := NAN
	var vz := NAN
	var air_s := NAN
	var h := 0.0
	var r := NAN
	var z := 0.0
	var speed := 0.0
	var f0 := NAN
	## How late his hand is, s (negative: early, and it waits); when the ball
	## came within his reach; when his hand touched it.
	var late := 0.0
	var there := INF
	var touch := INF
	## His body's velocity at his first touch (x in, y 0, z up).
	var body_touch := Vector3.ZERO
	var in_air := false
	var landed := false

	## Distance covered t seconds after he starts from a stand.
	func d(t: float) -> float:
		return v * (t - ta * (1.0 - exp(-t / ta)))

	## His running speed t seconds after he starts from a stand.
	func v_after(t: float) -> float:
		return v * (1.0 - exp(-t / ta))

	## Distance he has run by t seconds after the release (none until he
	## starts).
	func dist(t: float) -> float:
		return d_held(maxf(t + lead, 0.0), hold)

	## Distance covered t seconds after he starts when he builds speed for `h`
	## of them and then holds his pace.
	func d_held(t: float, h: float) -> float:
		var b := minf(t, h)
		return d(b) + v_after(b) * (t - b)

	## How far `run` seconds of running and then `air` seconds in the air, at
	## `carry` of his running speed, bring him when he holds his pace after `h`.
	func brings(run: float, h: float, carry: float, air: float) -> float:
		return d_held(run, h) + carry * v_after(minf(run, h)) * air

	## How long he must run, from a stand, for his run and then `air` seconds
	## in the air at `carry` of his running speed to bring him `need` metres.
	func run_for(need: float, carry: float, air: float) -> float:
		var lo := 0.0
		var hi := WHEN_MAX_S
		for i in WHEN_HALVINGS:
			var m := (lo + hi) / 2.0
			if brings(m, INF, carry, air) < need:
				lo = m
			else:
				hi = m
		return hi

	## How long into a run of `run` seconds he stops building speed and holds
	## his pace, no sooner than `from`, so that it and then `air` seconds in the
	## air bring him `need` metres and no further; INF when building speed all
	## the way brings him no further than that.
	func hold_for(need: float, run: float, from: float, carry: float, air: float) -> float:
		if run <= from or brings(run, INF, carry, air) <= need:
			return INF
		var lo := from
		var hi := run
		for i in WHEN_HALVINGS:
			var m := (lo + hi) / 2.0
			if brings(run, m, carry, air) < need:
				lo = m
			else:
				hi = m
		return hi

	## Seconds after the release at which he has run `run` metres.
	func time_to(run: float) -> float:
		var lo := -lead
		var hi := -lead + WHEN_MAX_S
		for i in WHEN_HALVINGS:
			var m := (lo + hi) / 2.0
			if dist(m) < run:
				lo = m
			else:
				hi = m
		return hi

	## His distance from the middle at t if he stays on the ground.
	func ground_r(t: float) -> float:
		return out - dist(minf(t, floor_t))

	## His running speed at t if he stays on the ground (none before he starts,
	## nor once he has reached the floor).
	func ground_v(t: float) -> float:
		return v_after(minf(t + lead, hold)) if t < floor_t and t + lead > 0.0 else 0.0


## Why the contest cannot be played, [] when it can.
var problems: Array = []
## "shoulder" (same hitting hand) or "chest" (opposite hands).
var layout := ""
var window_s := NAN
## World steps from the start of the contest (the first ruck's run, or a step
## before the release if both start later) to the release.
var release_step := 0
var release_at := Vector3.ZERO
var release_vel := Vector3.ZERO
## The throw: its top (m), when it would land (s after the release), where.
var top_m := NAN
var lands_s := NAN
var drift := Vector2.ZERO
## "" until settled, then "home", "away" or "loose".
var result := ""
## Seconds after the release at which the result was known (the end of that
## step), NAN until then.
var settled_s := NAN
## True once the two have met in the air chest to chest.
var met := false
## World steps run since the start of the run.
var steps := 0

var _g := NAN
var _arm := NAN
var _z0 := NAN
var _top_ratio := NAN
var _top_mean := NAN
var _top_sd := NAN
var _drift_max := NAN
var _stand := NAN
var _leap_sd := NAN
var _hand_sd := NAN
var _carry := NAN
var _dt := NAN
var _gap := -INF
var _floor := 0.0
## Where his plan holds him in the air: at the floor when the other man's
## chest will stop him there; -INF shoulder to shoulder, where nothing stops
## him and he times his jump for his own carry past the middle.
var _air_floor := -INF
var _v0 := NAN
var _men: Array = []
var _thrown := false


## The contest for `home` and `away`, each {out_m, top, tau, height_cm, ruck,
## weight_kg, hand, side, leap_m, arm_m}: out_m his distance from the middle
## before his run (the setup's), top and tau his sprint curve (BrainMovement),
## side 1 or -1, leap_m his best running leap and arm_m how much higher his
## hand gets than his height says (BrainData.leap_of, arms_of).
## `step_s` is the world's step. Throw it with throw_up() or throw_up_to().
func _init(data: BrainData, step_s: float, home: Dictionary, away: Dictionary) -> void:
	if not data.ok():
		problems.append("ruck contest: the brain's data did not read clean: %s" % str(data.errors))
		return
	_dt = step_s
	_g = data.need("gravity_mps2")
	_arm = data.need("gather_reach")
	_z0 = data.need("throw_release_m")
	_top_ratio = data.need("throw_top_ratio")
	_top_sd = data.need("throw_top_sd_m")
	_drift_max = data.need("throw_drift_m")
	var jr := data.need("ruck_jump_running_m")
	var js := data.need("ruck_jump_standing_m")
	_carry = data.need("ruck_air_carry")
	var ratio := data.need("ruck_standing_reach_ratio")
	var per := data.need("ruck_reach_per_rating_cm")
	var mean := data.need("ruck_rating_mean")
	var half := data.need("ruck_half_width_m")
	var share := data.need_range("ruck_leap_share")
	var ratings := data.need_range("ruck_leap_share_ratings")
	_leap_sd = data.need("ruck_leap_sd")
	_hand_sd = data.need("ruck_hand_sd_s")
	window_s = data.need("ruck_clash_s")
	if not data.missing.is_empty():
		problems.append("ruck contest: no sourced %s" % str(data.missing))
		return
	if is_nan(step_s) or step_s <= 0.0:
		problems.append("ruck contest: no step")
		return
	_stand = jr - js
	for k in 2:
		var p: Dictionary = home if k == HOME else away
		var who := "the %s ruck" % ("home" if k == HOME else "away")
		var why := _unplayable(p)
		if why != "":
			problems.append("ruck contest: %s %s" % [who, why])
			continue
		var m := Ruck.new()
		m.v = float(p["top"])
		m.ta = float(p["tau"])
		m.kg = float(p["weight_kg"])
		m.out = float(p["out_m"])
		m.sgn = -1.0 if k == HOME else 1.0
		m.reach = ratio * (float(p["height_cm"]) + per * (float(p["ruck"]) - mean)) / 100.0 + float(p["arm_m"])
		m.best = float(p["leap_m"])
		var craft := clampf((float(p["ruck"]) - float(ratings[0])) / (float(ratings[1]) - float(ratings[0])), 0.0, 1.0)
		m.usual = m.best * (float(share[0]) + (float(share[1]) - float(share[0])) * craft)
		m.vzr = _up_speed(m.usual)
		m.vzs = _up_speed(m.usual - _stand)
		# Facing in, his right is +y for the home side (side 1); his body sits
		# half a shoulder off the line, away from his hitting hand.
		m.y = -half * (1.0 if str(p["hand"]) == "R" else -1.0) * float(p["side"])
		_men.append(m)
	if not problems.is_empty():
		_men.clear()
		return
	_top_mean = _top_ratio * (float(home["height_cm"]) + float(away["height_cm"])) / 200.0
	if str(home["hand"]) == str(away["hand"]):
		layout = "shoulder"
		_gap = -INF
		_floor = 0.0
		_air_floor = -INF
	else:
		layout = "chest"
		_gap = 2.0 * half
		_floor = half
		_air_floor = half
	var first := 0.0
	for m in _men:
		_start_run(m)
		m.r = m.out
		first = maxf(first, m.lead)
	release_step = maxi(1, ceili(first / step_s))


## How fast he leaves the ground to rise `rise` m.
func _up_speed(rise: float) -> float:
	return sqrt(2.0 * _g * maxf(rise, LEAST_JUMP))


## When he starts his run (sets lead), for the throw the umpire aims: up to
## throw_top_ratio times the rucks' mean height and straight down the middle.
## He leaves the ground so that the top of his usual leap comes as the falling
## ball gets down to the highest his hand can reach (the ball's own top, when
## that is lower), and starts as late as still carries him in by then.
func _start_run(m: Ruck) -> void:
	var rise := m.vzr / _g
	m.lead = m.run_for(maxf(m.out - _floor, 0.0), _carry, rise) - _leap_at(m, _top_mean)


## How he runs on once it is thrown (sets hold): the same leap to the same
## place, for the ball's own top.
func _hold_pace(m: Ruck) -> void:
	m.hold = m.hold_for(maxf(m.out - _floor, 0.0), m.lead + _leap_at(m, top_m), maxf(m.lead, 0.0), _carry,
			m.vzr / _g)


## When he must leave the ground, s after the release, for the top of his usual
## running leap to come as a ball with its top at `top` falls to the highest
## his hand then reaches (its own top, when that is lower).
func _leap_at(m: Ruck, top: float) -> float:
	var up := sqrt(2.0 * _g * maxf(top - _z0, 0.0))
	var high := minf(m.reach + m.vzr * m.vzr / (2.0 * _g), top)
	return (up + sqrt(maxf(up * up - 2.0 * _g * (high - _z0), 0.0)) - m.vzr) / _g


## True when the contest can be played.
func ok() -> bool:
	return problems.is_empty() and _men.size() == 2


## Draw the throw from `dice`: where it comes down (uniform inside the drift
## circle: a radius and an angle), then its top; then how far off his usual
## jump each ruck gets this time, home then away; then how late each one's hand
## is, home then away. Seven draws, in that order.
func throw_up(dice: RandomNumberGenerator) -> void:
	if not ok():
		return
	var rr := _drift_max * sqrt(dice.randf())
	var ang := TAU * dice.randf()
	var top := dice.randfn(_top_mean, _top_sd)
	var off: Array = []
	for m in _men:
		off.append(dice.randfn(0.0, _leap_sd * (m as Ruck).best))
	var late := [dice.randfn(0.0, _hand_sd), dice.randfn(0.0, _hand_sd)]
	throw_up_to(top, Vector2(rr * cos(ang), rr * sin(ang)), off, late)


## The throw with its top at `top` m and coming down at `lands_at`; both men
## plan their jumps for it. `off` is how much higher than usual each gets this
## time, m, and `late` how late his hand is, s (negative: early), home then
## away: each gets his usual jump, on time, when they are not given.
func throw_up_to(top: float, lands_at: Vector2, off: Array = [0.0, 0.0], late: Array = [0.0, 0.0]) -> void:
	if not ok():
		return
	# A top drawn below the hand (more than six spreads down) goes no higher
	# than the hand: there is no throw downward.
	top_m = maxf(top, _z0)
	_v0 = sqrt(2.0 * _g * (top_m - _z0))
	lands_s = (_v0 + sqrt(_v0 * _v0 + 2.0 * _g * _z0)) / _g
	drift = lands_at
	release_at = Vector3(0.0, 0.0, _z0)
	release_vel = Vector3(drift.x / lands_s, drift.y / lands_s, _v0)
	for i in 2:
		var m: Ruck = _men[i]
		_hold_pace(m)
		m.take_off = _plan(m)
		m.r0 = m.ground_r(m.take_off)
		m.vh = m.ground_v(m.take_off)
		var up := maxf(m.usual + float(off[i]), LEAST_JUMP)
		m.vz = _up_speed(up if m.vh > 0.0 else up - _stand)
		m.late = float(late[i])
		m.air_s = 2.0 * m.vz / _g
		m.h = _carry * m.vh
	_thrown = true


## Where man `i` (HOME or AWAY) stands now: his middle on the ground.
func place(i: int) -> Vector2:
	var m: Ruck = _men[i]
	return Vector2(m.sgn * m.r, m.y)


## His speed over the ground now, as a velocity.
func velocity(i: int) -> Vector2:
	var m: Ruck = _men[i]
	return Vector2(-m.sgn * m.speed, 0.0)


## How high his feet are off the grass now.
func lift(i: int) -> float:
	return (_men[i] as Ruck).z


## His take-off, s after the release; NAN before the throw.
func take_off(i: int) -> float:
	return (_men[i] as Ruck).take_off


## True when he left the ground running (else from a stand).
func jumped_running(i: int) -> bool:
	return (_men[i] as Ruck).vh > 0.0


## His first touch of the ball, s after the release; INF if none yet.
func touch(i: int) -> float:
	return (_men[i] as Ruck).touch


## When the ball came within his reach, s after the release; INF if it has not.
## His touch is then, or later by as much as his hand is late.
func in_reach(i: int) -> float:
	return (_men[i] as Ruck).there


## How late his hand is this time, s (negative: early, and it waits).
func hand_late(i: int) -> float:
	return (_men[i] as Ruck).late


## His usual jump in a match, running, and the one he gets this time (NAN
## before the throw), m.
func usual_jump(i: int) -> float:
	return (_men[i] as Ruck).usual


func jump_now(i: int) -> float:
	var m: Ruck = _men[i]
	return m.vz * m.vz / (2.0 * _g)


## His body's velocity at his first touch: in over the ground along x, and up
## (or down) while in the air; zero before he touches.
func body_at_touch(i: int) -> Vector3:
	return (_men[i] as Ruck).body_touch


## The aim of the throw's top, m: throw_top_ratio times the rucks' mean height.
func top_aim() -> float:
	return _top_mean


## His reach at full stretch, standing, in m.
func reach(i: int) -> float:
	return (_men[i] as Ruck).reach


## True once the result is known and both men are back on the ground.
func done() -> bool:
	return ok() and result != "" and (_men[0] as Ruck).landed and (_men[1] as Ruck).landed


## Where the thrown ball is `t` s after the release (straight from the hand,
## drifting at an even pace to where it comes down).
func ball_at(t: float) -> Vector3:
	return Vector3(drift.x * t / lands_s, drift.y * t / lands_s, _z0 + _v0 * t - 0.5 * _g * t * t)


## The thrown ball's velocity `t` s after the release.
func ball_vel_at(t: float) -> Vector3:
	return Vector3(drift.x / lands_s, drift.y / lands_s, _v0 - _g * t)


## How long before the release man `i` starts his run, s (negative: after it).
func run_lead(i: int) -> float:
	return (_men[i] as Ruck).lead


## How far from the middle man `i` left the ground, m; NAN before the throw.
func take_off_out(i: int) -> float:
	return (_men[i] as Ruck).r0


## Seconds after the release at the end of the last step (negative before it).
func now_s() -> float:
	return float(steps - release_step) * _dt


## Run one world step.
func step() -> void:
	if not ok() or not _thrown or done():
		return
	steps += 1
	var k := steps - release_step
	var t := float(k) * _dt
	var a: Ruck = _men[HOME]
	var b: Ruck = _men[AWAY]
	if k <= 0:
		for m in _men:
			m.r = m.ground_r(t)
			m.speed = m.ground_v(t)
		return
	var n := [0.0, 0.0]
	for i in 2:
		var m: Ruck = _men[i]
		m.in_air = t >= m.take_off and t - m.take_off <= m.air_s
		var g_r := m.ground_r(minf(t, m.take_off))
		if t < m.take_off:
			n[i] = g_r
		elif m.in_air:
			n[i] = g_r - m.h * (t - m.take_off) if t - _dt < m.take_off else m.r - m.h * _dt
		else:
			n[i] = m.r
	var ov: float = _gap - (float(n[0]) + float(n[1]))
	if ov > 0.0:
		var ma := maxf(a.r - float(n[0]), 0.0)
		var mb := maxf(b.r - float(n[1]), 0.0)
		var mm := maxf(ma + mb, STILL_EPS)
		n[0] = float(n[0]) + ov * ma / mm
		n[1] = float(n[1]) + ov * mb / mm
		if a.in_air and b.in_air:
			var u := (a.kg * a.h - b.kg * b.h) / (a.kg + b.kg)
			a.h = u
			b.h = -u
		else:
			if a.in_air:
				a.h = 0.0
			if b.in_air:
				b.h = 0.0
		if layout == "chest" and (a.in_air or b.in_air):
			met = true
	# In full floats here: a Vector3 is single precision.
	var bx := drift.x * t / lands_s
	var by := drift.y * t / lands_s
	var bz := _z0 + _v0 * t - 0.5 * _g * t * t
	var live := t <= lands_s
	for i in 2:
		var m: Ruck = _men[i]
		m.r = n[i]
		if m.in_air:
			var up := t - m.take_off
			m.z = m.vz * up - 0.5 * _g * up * up
			m.speed = m.h
		else:
			m.z = 0.0
			m.landed = t >= m.take_off
			m.speed = 0.0 if m.landed else m.ground_v(t)
		var dx := bx - m.sgn * m.r
		var dz := bz - (m.reach - _arm + m.z)
		var f := dx * dx + by * by + dz * dz - _arm * _arm
		if live and m.there == INF and f <= 0.0:
			m.there = t - _dt + _dt * m.f0 / (m.f0 - f) if (not is_nan(m.f0) and m.f0 > 0.0) else t
		# His hand gets to it then, or as late as it is: not before the world's
		# clock does, and never once the ball is down.
		var hand := m.there + maxf(m.late, 0.0)
		if m.touch == INF and hand <= minf(t, lands_s):
			m.touch = hand
			var air := m.touch >= m.take_off and m.touch - m.take_off <= m.air_s
			# His speed in at the touch itself, not at the step's end: a touch
			# just before his take-off is still at his run-in speed.
			var run_in := m.h if air else (m.ground_v(m.touch) if m.touch < m.take_off else 0.0)
			m.body_touch = Vector3(-m.sgn * run_in, 0.0, m.vz - _g * (m.touch - m.take_off) if air else 0.0)
		m.f0 = f if live else NAN
	if result == "":
		result = _settle(t, live)
		if result != "":
			settled_s = t
			if layout == "shoulder":
				_gap = minf(0.0, a.r + b.r)


func _settle(t: float, live: bool) -> String:
	var ta := (_men[HOME] as Ruck).touch
	var tb := (_men[AWAY] as Ruck).touch
	if ta < INF and tb < INF:
		if tb - ta >= window_s - TIE_EPS:
			return "home"
		if ta - tb >= window_s - TIE_EPS:
			return "away"
		return "loose"
	if ta < INF and (t >= ta + window_s - TIE_EPS or not live):
		return "home"
	if tb < INF and (t >= tb + window_s - TIE_EPS or not live):
		return "away"
	if not live:
		return "loose"
	return ""


## "" when `p` can contest, else why not. No line gives a default height,
## weight or rating.
func _unplayable(p: Dictionary) -> String:
	for key in ["out_m", "top", "tau", "height_cm", "ruck", "weight_kg", "leap_m", "arm_m"]:
		var v = p.get(key, null)
		if not (v is float or v is int) or is_nan(float(v)):
			return "has no %s" % key
	for key in ["top", "tau", "height_cm", "weight_kg", "leap_m"]:
		if float(p[key]) <= 0.0:
			return "has no known %s" % key
	if str(p.get("hand", "")) != "R" and str(p.get("hand", "")) != "L":
		return "has no known hand"
	var side = p.get("side", 0)
	if not (side is int or side is float) or absf(float(side)) != 1.0:
		return "has no side"
	return ""


## The take-off (s after the release) that gets his hand to the ball soonest on
## his usual jump:
## every PLAN_STEP s from the release to the landing, then every FINE_STEP s
## around the best.
func _plan(m: Ruck) -> float:
	m.floor_t = m.time_to(m.out - _floor)
	var best := INF
	var c := 0.0
	for k in floori(lands_s / PLAN_STEP) + 1:
		var to := float(k) * PLAN_STEP
		var f := _soonest(m, to)
		if f < best:
			best = f
			c = to
	var best2 := INF
	var pick := NAN
	for k in roundi(2.0 * FINE_HALF / FINE_STEP) + 1:
		var to := maxf(c - FINE_HALF + float(k) * FINE_STEP, 0.0)
		var f := _soonest(m, to)
		if is_nan(pick) or f < best2:
			best2 = f
			pick = to
	return pick


## His soonest touch if he leaves the ground at `to`, s after the release; INF
## if none before the ball lands. Three pieces: his carry still moving him in,
## held at the air floor still in the air (chest to chest), and landed where
## he came down.
func _soonest(m: Ruck, to: float) -> float:
	var r0 := m.ground_r(to)
	var vh := m.ground_v(to)
	var vz := m.vzr if vh > 0.0 else m.vzs
	var tair := 2.0 * vz / _g
	var end := minf(to + 2.0 * m.vzr / _g, lands_s)
	if end < to:
		return INF
	var c := _carry * vh
	var ux := drift.x / lands_s
	var uy := drift.y / lands_s
	var az := _v0 - vz - _g * to
	var bz := _z0 - (m.reach - _arm) + vz * to + 0.5 * _g * to * to
	var tf := to + (maxf(r0 - _air_floor, 0.0) / c if c > 0.0 else INF)
	var t1 := minf(tf, to + tair)
	var best := _first_root(ux + m.sgn * c, -m.sgn * (r0 + c * to), uy, az, bz, to, minf(t1, end))
	if best < INF:
		return best
	if tf < to + tair:
		best = _first_root(ux, -m.sgn * _air_floor, uy, az, bz, tf, minf(to + tair, end))
		if best < INF:
			return best
	if to + tair < end:
		var rl := maxf(r0 - c * tair, _air_floor)
		var sh := m.reach - _arm
		var a := to + tair
		if _gap2(a, m.sgn, rl, sh) <= 0.0:
			return a
		var n := maxi(1, ceili((end - a) / LAND_SCAN))
		for k in n:
			var b := minf(a + LAND_SCAN, end)
			if _gap2(b, m.sgn, rl, sh) <= 0.0:
				var lo := a
				var hi := b
				for i in HALVINGS:
					var mid := (lo + hi) / 2.0
					if _gap2(mid, m.sgn, rl, sh) <= 0.0:
						hi = mid
					else:
						lo = mid
				return hi
			a = b
	return INF


## Squared gap from a standing man's shoulder (`rl` out, `sh` up) to the ball
## at `t`, less an arm squared: <= 0 when his hand reaches it.
func _gap2(t: float, sgn: float, rl: float, sh: float) -> float:
	var ux := drift.x / lands_s
	var uy := drift.y / lands_s
	var dx := ux * t - sgn * rl
	var dy := uy * t
	var dz := _z0 + _v0 * t - 0.5 * _g * t * t - sh
	return dx * dx + dy * dy + dz * dz - _arm * _arm


## The earliest t in [lo, hi] with (ax t + bx)^2 + (ay t)^2 + (az t + bz)^2
## <= arm^2, or INF.
func _first_root(ax: float, bx: float, ay: float, az: float, bz: float, lo: float, hi: float) -> float:
	if hi < lo:
		return INF
	var qa := ax * ax + ay * ay + az * az
	var qb := 2.0 * (ax * bx + az * bz)
	var qc := bx * bx + bz * bz - _arm * _arm
	if qa * lo * lo + qb * lo + qc <= 0.0:
		return lo
	if qa <= 0.0:
		return INF
	var disc := qb * qb - 4.0 * qa * qc
	if disc < 0.0:
		return INF
	var sq := sqrt(disc)
	var q := -0.5 * (qb + (sq if qb >= 0.0 else -sq))
	var r1 := -qb / (2.0 * qa)
	var r2 := r1
	if q != 0.0:
		r1 = q / qa
		r2 = qc / q
	var t1 := minf(r1, r2)
	return t1 if lo < t1 and t1 <= hi else INF
