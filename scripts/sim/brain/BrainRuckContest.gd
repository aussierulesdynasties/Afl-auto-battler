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
## The run: each ruck starts ruck_runin_lead_s before the ball leaves the hand
## (DIR-2026-12-11-RUNIN) and runs straight in on the line through the goals,
## on his own sprint curve (his BrainMovement's top and tau). His hitting
## shoulder is on that line and his middle half a shoulder's width
## (ruck_half_width_m, GRYKO18) to the other side. The setup's place for him is
## where he is at the release (GF26 measured the rucks at the throw), so before
## the run he stands that much further out.
##
## The jump: he picks his take-off from the moment he is ruck_takeoff_out_m
## from the middle (GF26) onward: the take-off that gets a hand to the ball
## soonest, knowing the ball's whole flight (the planner, below). Running he
## jumps ruck_jump_running_m, from a stand ruck_jump_standing_m (AFL-RUCK13),
## and in the air he keeps moving in at ruck_air_carry of his run-in speed
## (TAI20). His hand reaches arm's length (gather_reach, TOPEND10) from his
## shoulder, which stands an arm below his reach:
## reach = ruck_standing_reach_ratio x (height + ruck_reach_per_rating_cm x
## (Ruck - ruck_rating_mean)) (TOPEND15, DIR-2026-12-11-HIT).
##
## Who wins (DIR-2026-12-11-HIT): the first hand to the ball wins the hit; two
## hands within the clash window of each other send it loose, and so does a
## throw no hand reaches before it lands. No dice. How they meet sets the
## window:
## - the same hitting hand (both right, say): they pass shoulder to shoulder
##   and never touch; window ruck_clash_same_hands_s, a dead heat;
## - opposite hands: they meet chest to chest, their middles never closer than
##   two half-widths; window ruck_clash_chest_s, sized to the 21% of contests
##   won by neither ruck (RUCK-RATES). A man who would come closer stops there;
##   if both are in the air they move on together, momentum kept (each man's
##   own weight_kg).
##
## Time runs in the world's steps; a first touch inside a step is put on the
## straight line between the step's two ends.
##
## It ends at the hit; where the tap sends the ball is BrainTap's (step C2),
## from the ball at the touch and the winner's body then (body_at_touch: his
## speed over the ground and, in the air, up or down).
## The rucks stay the contest's until both have landed.
##
## Settings of the arithmetic, not football: the planner tries take-offs every
## PLAN_STEP s over PLAN_SPAN s from his earliest, then every FINE_STEP s
## within FINE_HALF s of the best; a touch after he lands is looked for every
## LAND_SCAN s and then halved down.

const PLAN_SPAN := 1.30
const PLAN_STEP := 0.02
const FINE_HALF := 0.02
const FINE_STEP := 0.002
const LAND_SCAN := 0.002
const HALVINGS := 40
## Two touch times this close are the same moment (rounding, not time).
const TIE_EPS := 1e-9
## Stand-in for zero when sharing a contact push between two men who did not
## move: a guard of the arithmetic.
const STILL_EPS := 1e-12

const HOME := 0
const AWAY := 1


## One ruck's run and jump. sgn is -1 for the home ruck (he comes from -x), +1
## for the away ruck; r is his distance from the middle along x.
class Ruck:
	extends RefCounted
	## time_to(): halve the time to run a distance this many times inside
	## WHEN_MAX_S (settings of the arithmetic).
	const WHEN_HALVINGS := 50
	const WHEN_MAX_S := 5.0
	var v := NAN
	var ta := NAN
	var lead := NAN
	var reach := NAN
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
	var touch := INF
	## His body's velocity at his first touch (x in, y 0, z up).
	var body_touch := Vector3.ZERO
	var in_air := false
	var landed := false

	## Distance covered t seconds after he starts from a stand.
	func d(t: float) -> float:
		return v * (t - ta * (1.0 - exp(-t / ta)))

	## Distance covered by t seconds after the release (negative before it).
	func dist(t: float) -> float:
		return d(t + lead) - d(lead)

	## Seconds after the release at which he has run `run` metres past the
	## place he stood at the release.
	func time_to(run: float) -> float:
		var lo := 0.0
		var hi := WHEN_MAX_S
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

	## His running speed at t if he stays on the ground (none once he has
	## reached the floor).
	func ground_v(t: float) -> float:
		return v * (1.0 - exp(-(t + lead) / ta)) if t < floor_t else 0.0


## Why the contest cannot be played, [] when it can.
var problems: Array = []
## "shoulder" (same hitting hand) or "chest" (opposite hands).
var layout := ""
var window_s := NAN
## World steps from the start of the run to the release.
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
## True once the two have met in the air (chest to chest only).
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
var _off := NAN
var _vzr := NAN
var _vzs := NAN
var _tmax := NAN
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
## weight_kg, hand, side}: out_m his distance from the middle at the release
## (the setup's), top and tau his sprint curve (BrainMovement), side 1 or -1.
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
	_off = data.need("ruck_takeoff_out_m")
	var jr := data.need("ruck_jump_running_m")
	var js := data.need("ruck_jump_standing_m")
	_carry = data.need("ruck_air_carry")
	var ratio := data.need("ruck_standing_reach_ratio")
	var per := data.need("ruck_reach_per_rating_cm")
	var mean := data.need("ruck_rating_mean")
	var lead := data.need("ruck_runin_lead_s")
	var half := data.need("ruck_half_width_m")
	var chest := data.need("ruck_clash_chest_s")
	var same := data.need("ruck_clash_same_hands_s")
	if not data.missing.is_empty():
		problems.append("ruck contest: no sourced %s" % str(data.missing))
		return
	if is_nan(step_s) or step_s <= 0.0:
		problems.append("ruck contest: no step")
		return
	release_step = roundi(lead / step_s)
	if release_step < 1 or not is_equal_approx(float(release_step) * step_s, lead):
		problems.append("ruck contest: the run-in lead %s s is not a whole number of %s s steps" % [str(lead),
				str(step_s)])
		return
	_vzr = sqrt(2.0 * _g * jr)
	_vzs = sqrt(2.0 * _g * js)
	_tmax = 2.0 * _vzr / _g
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
		m.lead = lead
		m.kg = float(p["weight_kg"])
		m.out = float(p["out_m"])
		m.sgn = -1.0 if k == HOME else 1.0
		m.reach = ratio * (float(p["height_cm"]) + per * (float(p["ruck"]) - mean)) / 100.0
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
		window_s = same
		_gap = -INF
		_floor = 0.0
		_air_floor = -INF
	else:
		layout = "chest"
		window_s = chest
		_gap = 2.0 * half
		_floor = half
		_air_floor = half
	for m in _men:
		m.r = m.out + m.d(m.lead)


## True when the contest can be played.
func ok() -> bool:
	return problems.is_empty() and _men.size() == 2


## Draw the throw from `dice`: where it comes down (uniform inside the drift
## circle: a radius and an angle), then its top. Three draws, in that order.
func throw_up(dice: RandomNumberGenerator) -> void:
	if not ok():
		return
	var rr := _drift_max * sqrt(dice.randf())
	var ang := TAU * dice.randf()
	var top := dice.randfn(_top_mean, _top_sd)
	throw_up_to(top, Vector2(rr * cos(ang), rr * sin(ang)))


## The throw with its top at `top` m and coming down at `lands_at`; both men
## plan their jumps for it.
func throw_up_to(top: float, lands_at: Vector2) -> void:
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
	for m in _men:
		m.take_off = maxf(_plan(m), 0.0)
		m.r0 = m.ground_r(m.take_off)
		m.vh = m.ground_v(m.take_off)
		m.vz = _vzr if m.vh > 0.0 else _vzs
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
		if a.in_air or b.in_air:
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
		if live and m.touch == INF and f <= 0.0:
			m.touch = t - _dt + _dt * m.f0 / (m.f0 - f) if (not is_nan(m.f0) and m.f0 > 0.0) else t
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
	for key in ["out_m", "top", "tau", "height_cm", "ruck", "weight_kg"]:
		var v = p.get(key, null)
		if not (v is float or v is int) or is_nan(float(v)):
			return "has no %s" % key
	for key in ["top", "tau", "height_cm", "weight_kg"]:
		if float(p[key]) <= 0.0:
			return "has no known %s" % key
	if str(p.get("hand", "")) != "R" and str(p.get("hand", "")) != "L":
		return "has no known hand"
	var side = p.get("side", 0)
	if not (side is int or side is float) or absf(float(side)) != 1.0:
		return "has no side"
	return ""


## The take-off (s after the release) that gets his hand to the ball soonest:
## every PLAN_STEP s from his earliest, then every FINE_STEP s around the best.
func _plan(m: Ruck) -> float:
	m.floor_t = m.time_to(m.out - _floor)
	var earliest := m.time_to(maxf(m.out - _off, 0.0))
	var best := INF
	var c := earliest
	for k in roundi(PLAN_SPAN / PLAN_STEP):
		var to := earliest + float(k) * PLAN_STEP
		var f := _soonest(m, to)
		if f < best:
			best = f
			c = to
	var best2 := INF
	var pick := NAN
	for k in roundi(2.0 * FINE_HALF / FINE_STEP) + 1:
		var to := maxf(c - FINE_HALF + float(k) * FINE_STEP, earliest)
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
	var vz := _vzr if vh > 0.0 else _vzs
	var tair := 2.0 * vz / _g
	var end := minf(to + _tmax, lands_s)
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
