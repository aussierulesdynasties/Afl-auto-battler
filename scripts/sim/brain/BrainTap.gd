class_name BrainTap
extends RefCounted
## The winning ruck's tap at a centre ball-up (footballing-brain N3 step C2,
## TODO row 232). One per ball-up, no statics. Nothing here moves the ball:
## BrainWorld launches it with what tap() gives back.
##
## The hit (body.json palm_rebound, palm_friction; DIR-2026-12-12-PALM): his
## palm, its face out along n, moving at palm velocity (his arm's push along n
## plus his body's own velocity), meets the ball moving at v_in.
## - along n the ball springs off: it leaves palm_rebound times as fast as palm
##   and ball were closing (nothing when they are not closing);
## - across the palm it rolls off: the palm's slide across the ball changes the
##   ball's speed until it rolls off the palm (the ball's mass and turning
##   weight, ball_mass_kg and ball_inertia_kgm2, about a lever of its
##   half-width ball_short_semi_m), but by no more than palm_friction times the
##   change along n; that roll sets it turning.
##
## The aim (jobs.json ruck tap_aim; DIR-2026-12-12-AIM, DIR-2026-12-13-ONTHERUN): he aims at the
## place BrainWorld gives him, where the mid he taps it to will be as it comes down, allowing for all of
## his own leap and run-in. He hits it no harder than the hardest handball (handball_most_mps, PARR09): his
## man takes it out of the air as he takes a handball, and nobody is known to take one that comes harder. Of
## the taps that are not, he picks the one with the least arm speed that lands the ball there by the time he
## is given (`by`, reaction_s: before anybody can answer the hit), or, when none does, the one that has it
## there soonest:
## 1. in the upright plane through the ball and the aim, his palm tilted th from
##    flat, down or up (PLAN_TOP_DEG either way, every PLAN_STEP_DEG), the least push (up to
##    tap_arm_max_mps, PARR09) that lands it at least as far as the aim; when no
##    tilt gets there, his fastest push at the tilt that lands it furthest;
## 2. then PASSES times in the whole ground: he turns his palm by the angle the
##    ball would land off the line to the aim and scales his push by the square
##    root of how far short or long it would land (never past his fastest).
## Then the hit itself goes a little wrong, by three draws from the world's dice. His arm swings where he means it to,
## but his palm meets the ball off its middle, across it and up or down it, each by a normal draw whose spread is less
## for a better ruck (strays(): tap_off_cm for the average No. 1 ruck, tap_off_per_rating_cm less for each Ruck point
## above him, his rating as it counts at the hitout; DIR-2026-12-24-TAPSKILL). Off the middle by d, the push goes
## through the ball the way its side faces there: turned from his line by the angle whose sine is d over the ball's
## half-width (the ball read as round where he touches it, as in the hit), so the ball goes off to that side and
## softer. At the half-width or past it he only brushes the ball. And his arm speed varies from hit to hit (tap_arm_cv,
## PARR09): his push times (1 + a normal draw with that spread), never below nothing nor past his fastest.
##
## Any man's hand on a loose ball he knocks on (knock, knocks; body.json knock_on, DIR-2026-12-25-KNOCKON) is the same hit:
## BrainWorld says how the ball should leave it, and this works back to the push that sends it so.
##
## Left out, each a gap with no line yet: air drag (the tap lands as if in
## still air); the ball's turning as it meets the palm (the umpire's throw does
## not turn, DIR-2026-12-12-HOLD); his palm's give; the ball's shape at the palm
## (every touch is on its side, a half-width ball_short_semi_m from its middle,
## though a palm tilted well up meets the upright ball nearer its end).
##
## Settings of the arithmetic, not football: PLAN_TOP_DEG, PLAN_STEP_DEG,
## HALVINGS, PASSES, NEAR_M.

const PLAN_TOP_DEG := 85.0
const PLAN_STEP_DEG := 0.5
const HALVINGS := 30
const PASSES := 12
## A planned landing closer than this to the ball counts as this far when he
## scales his push (no dividing by nothing).
const NEAR_M := 0.1
## How many times he works back from where a knock on goes to the push it takes.
const KNOCK_PASSES := 4
const UP := Vector3(0.0, 0.0, 1.0)

## Why no tap can be made (missing sourced numbers), [] when it can.
var problems: Array = []

var _g := NAN
var _rebound := NAN
var _friction := NAN
var _arm_max := NAN
var _arm_cv := NAN
var _off := NAN
var _off_per := NAN
var _ruck_mean := NAN
var _firmest := NAN
var _m := NAN
var _r := NAN
var _i := NAN


func _init(data: BrainData) -> void:
	if not data.ok():
		problems.append("tap: the brain's data did not read clean: %s" % str(data.errors))
		return
	_g = data.need("gravity_mps2")
	_rebound = data.need("palm_rebound")
	_friction = data.need("palm_friction")
	_arm_max = data.need("tap_arm_max_mps")
	_arm_cv = data.need("tap_arm_cv")
	_off = data.need("tap_off_cm")
	_off_per = data.need("tap_off_per_rating_cm")
	_ruck_mean = data.need("ruck_rating_mean")
	_firmest = data.need("handball_most_mps")
	_m = data.need("ball_mass_kg")
	_r = data.need("ball_short_semi_m")
	_i = data.need("ball_inertia_kgm2")
	for id in ["gravity_mps2", "palm_rebound", "palm_friction", "tap_arm_max_mps", "tap_arm_cv", "tap_off_cm",
			"tap_off_per_rating_cm", "ruck_rating_mean", "handball_most_mps", "ball_mass_kg", "ball_short_semi_m",
			"ball_inertia_kgm2"]:
		if data.missing.has(id):
			problems.append("tap: no sourced %s" % id)


## True when a tap can be made.
func ok() -> bool:
	return problems.is_empty()


## The ball after his palm, face out along unit `n` and moving at `palm`, meets
## it moving at `v_in` (see the class notes): {vel, spin}.
func hit(v_in: Vector3, n: Vector3, palm: Vector3) -> Dictionary:
	var close := (palm - v_in).dot(n)
	var dvn := _rebound * maxf(close, 0.0)
	var vel := v_in + n * dvn
	var rel := (palm - v_in) - n * close
	var spin := Vector3.ZERO
	var rl := rel.length()
	if rl > 0.0:
		var dvt := minf(rl / (1.0 + _m * _r * _r / _i), _friction * dvn)
		vel += rel / rl * dvt
		spin = rel.cross(n) / rl * (dvt * _m * _r / _i)
	return {"vel": vel, "spin": spin}


## Where a ball leaving `from` at `vel` first meets the grass, under gravity
## alone; `from` itself when it never rises off it.
func lands(from: Vector3, vel: Vector3) -> Vector2:
	var t := lands_in(from, vel)
	return Vector2(from.x + vel.x * t, from.y + vel.y * t)


## How long until it does, in s.
func lands_in(from: Vector3, vel: Vector3) -> float:
	return maxf((vel.z + sqrt(vel.z * vel.z + 2.0 * _g * maxf(from.z, 0.0))) / _g, 0.0)


## His aim for a ball at `from` moving at `v_in`, his body moving at `body`, to
## come down at `aim`, no harder than a handball and in no more than `by` s if he can (see the class notes,
## 1 and 2): {n, arm}, the
## palm's face and his push; {} when the aim is where the ball already is.
func plan(from: Vector3, v_in: Vector3, body: Vector3, aim: Vector2, by := INF) -> Dictionary:
	var flat := Vector2(from.x, from.y)
	var to := aim - flat
	var far := to.length()
	if not ok() or far <= 0.0:
		return {}
	var e1 := Vector3(to.x / far, to.y / far, 0.0)
	var e2 := Vector3(-e1.y, e1.x, 0.0)
	# 1: in the upright plane through the ball and the aim.
	var v2 := e1 * v_in.dot(e1) + Vector3(0.0, 0.0, v_in.z)
	var b2 := e1 * body.dot(e1) + Vector3(0.0, 0.0, body.z)
	var best_th := NAN
	var best_s := INF
	var best_hard := INF
	var best_late := INF
	var reach_th := 0.0
	var reach_d := -INF
	var steps := int(round(PLAN_TOP_DEG / PLAN_STEP_DEG))
	for k in range(-steps, steps + 1):
		var th := deg_to_rad(float(k) * PLAN_STEP_DEG)
		var n := e1 * cos(th) + Vector3(0.0, 0.0, sin(th))
		var top := _along(from, v2, n, _arm_max, b2, flat, e1)
		if top > reach_d:
			reach_d = top
			reach_th = th
		if top < far:
			continue
		var lo := 0.0
		var hi := _arm_max
		for h in HALVINGS:
			var mid := 0.5 * (lo + hi)
			if _along(from, v2, n, mid, b2, flat, e1) < far:
				lo = mid
			else:
				hi = mid
		var off: Vector3 = hit(v2, n, n * hi + b2)["vel"]
		var hard := maxf(off.length() - _firmest, 0.0)
		var late := maxf(lands_in(from, off) - by, 0.0)
		if hard < best_hard or (hard == best_hard and (late < best_late or (late == best_late and hi < best_s))):
			best_hard = hard
			best_late = late
			best_s = hi
			best_th = th
	if is_nan(best_th):
		best_th = reach_th
		best_s = _arm_max
	# 2: in the whole ground, turning his palm and scaling his push.
	var ph := 0.0
	var s := best_s
	var n3 := Vector3.ZERO
	for p in PASSES:
		n3 = (e1 * cos(ph) + e2 * sin(ph)) * cos(best_th) + Vector3(0.0, 0.0, sin(best_th))
		var off: Vector2 = lands(from, hit(v_in, n3, n3 * s + body)["vel"]) - flat
		ph -= atan2(off.dot(Vector2(e2.x, e2.y)), off.dot(Vector2(e1.x, e1.y)))
		s = clampf(s * sqrt(far / maxf(NEAR_M, off.length())), 0.0, _arm_max)
	n3 = (e1 * cos(ph) + e2 * sin(ph)) * cos(best_th) + Vector3(0.0, 0.0, sin(best_th))
	return {"n": n3, "arm": s}


## How far off the ball's middle a ruck rated `ruck` at the hitout meets it, as one spread in m; never below nothing.
func strays(ruck: float) -> float:
	if OS.get_environment("TAPOFF") != "":   # TRIAL
		return float(OS.get_environment("TAPOFF")) / 100.0
	return maxf(_off - _off_per * (ruck - _ruck_mean), 0.0) / 100.0


## The tap (see the class notes) of a ruck who meets the ball off its middle by `wild` (strays()): his plan, then the draws
## from `dice`, then the hit. {aimed, n, planned, arm, palm, vel, spin}: the way he meant to push the ball and the way it was
## pushed, the arm speed he meant and the one he got; {} when the aim is where the ball already is (no draw is made).
func tap(from: Vector3, v_in: Vector3, body: Vector3, aim: Vector2, wild: float, dice: RandomNumberGenerator, by := INF) -> Dictionary:
	var p := plan(from, v_in, body, aim, by)
	if p.is_empty():
		return {}
	var aimed: Vector3 = p["n"]
	var across := aimed.cross(UP if absf(aimed.z) < 0.9 else Vector3.RIGHT).normalized()
	var off := (across * dice.randfn(0.0, wild) + across.cross(aimed) * dice.randfn(0.0, wild)) / _r
	off = off.limit_length(1.0)
	var n := (aimed * sqrt(maxf(1.0 - off.length_squared(), 0.0)) + off).normalized()
	var planned := float(p["arm"])
	var arm := clampf(planned * (1.0 + dice.randfn(0.0, _arm_cv)), 0.0, _arm_max)
	var palm := aimed * arm + body
	var out := hit(v_in, n, palm)
	return {"aimed": aimed, "n": n, "planned": planned, "arm": arm, "palm": palm, "vel": out["vel"], "spin": out["spin"]}


## How a man knocks on a free ball moving at `v_in` so that it leaves his hand at `want` (body.json knock_on): the way his
## palm faces, `n`, and how fast it moves that way, `palm`, the same hit as a tap's (hit()) worked back to the push that
## makes it. {} when he cannot: his hand is behind the ball, `reaching` (level, from him to it), so he can push it on, up,
## down or across him but not pull it back; it meets the ball and does not draw away from it; and it moves no faster than
## an arm does (tap_arm_max_mps).
func knock(v_in: Vector3, want: Vector3, reaching: Vector2) -> Dictionary:
	var aim := want
	var n := Vector3.ZERO
	var palm := 0.0
	for p in KNOCK_PASSES:
		var push := aim - v_in
		if push.is_zero_approx():
			return {}
		n = push.normalized()
		palm = push.length() / _rebound + v_in.dot(n)
		# The ball rolls off his palm a little as well: he allows for it.
		aim += want - (hit(v_in, n, n * palm)["vel"] as Vector3)
	if palm < 0.0 or palm > _arm_max or n.x * reaching.x + n.y * reaching.y < 0.0:
		return {}
	return {"n": n, "palm": palm}


## The way his palm faces the ball when he meets it `off` its middle (across the ball and up or down it, as a share of its
## half-width) instead of square along `n`.
func off_middle(n: Vector3, off: Vector2) -> Vector3:
	var across := n.cross(UP if absf(n.z) < 0.9 else Vector3.RIGHT).normalized()
	var by := (across * off.x + across.cross(n) * off.y).limit_length(1.0)
	return (n * sqrt(maxf(1.0 - by.length_squared(), 0.0)) + by).normalized()


## The knock on he planned (knock()), as it comes off: his hand meets the ball off its middle, and his arm's speed varies, as
## at a tap (tap()). {vel, spin}.
func knocks(v_in: Vector3, how: Dictionary, wild: float, dice: RandomNumberGenerator) -> Dictionary:
	var n: Vector3 = how["n"]
	var off := Vector2(dice.randfn(0.0, wild), dice.randfn(0.0, wild)) / _r
	var palm := clampf(float(how["palm"]) * (1.0 + dice.randfn(0.0, _arm_cv)), 0.0, _arm_max)
	return hit(v_in, off_middle(n, off), n * palm)


## How far along the line to the aim (unit `e1`, from `flat`) the ball lands
## when his palm, face `n`, pushes at `s` on top of `body`.
func _along(from: Vector3, v_in: Vector3, n: Vector3, s: float, body: Vector3, flat: Vector2, e1: Vector3) -> float:
	var at := lands(from, hit(v_in, n, n * s + body)["vel"])
	return (at - flat).dot(Vector2(e1.x, e1.y))
