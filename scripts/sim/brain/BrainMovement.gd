class_name BrainMovement
extends RefCounted
## How one man's body moves on the ground (footballing-brain N3, TODO row 232).
## One per man per world, no statics.
##
## Sourced:
## - his top speed from his own Speed rating, 32.5 + (Speed - 70) / 8 km/h
##   (body.json top_speed_*, REPO-SPEED-SCALE; rucks the same, ruck_top_speed);
## - the sprint curve speed(t) = top x (1 - e^(-t/tau)), tau fitted to his
##   rating's 20 m time plus the timing-gate fix (body.json sprint_*,
##   VESC21, DIR-2026-12-05-SPRINT): from any speed he carries on along the
##   same curve, from the moment on it that speed belongs to;
## - when something new happens that changes where he is going while he is
##   moving (react), he keeps his speed and direction until the reaction time,
##   0.7 s, after it happened, then runs straight at the new target (body.json
##   reaction_s, M-PC: "Keep current velocity for a reaction time, then run at
##   top speed"; DIR-2026-12-11-REACT: counted from the happening, only for a
##   man whose run it changes). Re-reckoning where he is going (set_target)
##   never starts, restarts or stretches it;
## - a place that moves (a back's, an arm's length goal side of the man he
##   minds) can be given its own velocity: he runs at it as it goes, and once
##   in it he goes with it, at the place's pace and never above his own top
##   speed or the speed his sprint curve has him at ("run with him");
## - never faster than his own rated top speed: the curve never reaches it,
##   and a speed handed in above it is cut to it.
## Two men in the same place are parted after they have moved (BrainBodies).
## Left out (no line yet, gap G7-accel-braking, S-avoidance): braking, slowing to
## a jog, turning time and steering clear of other men.
## Two made-up shortcuts stand in for them, each counted so a report shows how
## often it mattered:
## - a man who reaches a target that stands still stops dead on it this step,
##   and one who reaches a moving place drops to its pace at once
##   (arrivals_unbraked: no braking line);
## - a man whose line differs from the way to his target turns at once and
##   keeps his speed, after the reaction carry or at any step (instant_turns:
##   no turning line).
## A man with no Speed rating is not moved (speed_of gives NAN; no line gives
## a default rating). Nothing moves from a data copy the validator refused.

## Time left over after a carry smaller than this is rounding, not time: 0.7 s
## less 27 steps of 0.025 s leaves 3.8e-16 s short of the 28th, which would
## turn him a step early. A setting of the arithmetic, not football.
const TIME_EPS := 1e-9

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var target := Vector2.ZERO
## The velocity his target itself moves at, ZERO for a place that stands still.
var going := Vector2.ZERO
## His own top speed in m/s and his sprint curve's tau in s.
var top := NAN
var tau := NAN
var reaction_s := NAN
## Steps that ended on the target with speed still on (no braking line).
var arrivals_unbraked := 0
## Steps where he turned onto a new line at once, speed kept (no turning line).
var instant_turns := 0
## Why he cannot move (missing sourced numbers), [] when he can.
var problems: Array = []

var _carry_left := 0.0
## How fast his sprint curve has him going one step after a standstill, in m/s.
var _first_step := 0.0


## A man with Speed rating `speed_rating` standing at `at`.
func _init(speed_rating: float, data: BrainData, at: Vector2) -> void:
	if not data.ok():
		problems.append("movement: the brain's data did not read clean: %s" % str(data.errors))
	var body_lines := data.body_lines()
	top = BrainRules.top_speed_in(body_lines, speed_rating)
	tau = BrainRules.sprint_tau_in(body_lines, speed_rating)
	reaction_s = data.need("reaction_s")
	if is_nan(top) or top <= 0.0 or is_nan(tau) or tau <= 0.0:
		problems.append("movement: no sourced top speed or sprint curve for Speed %s" % str(speed_rating))
	if is_nan(reaction_s):
		problems.append("movement: no sourced reaction_s")
	_first_step = top * (1.0 - exp(-data.need("move_step_s") / tau))
	pos = at
	target = at


## His Speed rating from a player dictionary (attr.speed), or NAN when he has
## none: no data/brain line gives a default rating, so a man without one is
## not moved (his BrainMovement records the problem).
static func speed_of(player: Dictionary) -> float:
	var attr = player.get("attr", null)
	if not (attr is Dictionary) or not (attr as Dictionary).has("speed"):
		return NAN
	return float(attr["speed"])


## Head for `t`, which itself moves at `with` (see the class notes),
## re-reckoned with nothing new happening: no reaction (DIR-2026-12-11-REACT). A
## reaction already under way runs on to its end.
func set_target(t: Vector2, with := Vector2.ZERO) -> void:
	target = t
	going = with


## Head for `t` because something new happened `since_s` seconds ago (a tap,
## kick, handball, touch, landing, gather, his job changing) and it changed
## where he is going: he carries his line until reaction_s after it happened,
## or to the end of a reaction already under way if that is later. A target
## that does not change is no reaction; a man standing still has no line to
## carry, nor has one only being jostled where he stands: going no faster than a
## man is after his first step from a standstill. Nothing reacts before it
## happens: a negative `since_s` counts as now.
## `with` is the velocity `t` itself moves at.
func react(t: Vector2, since_s: float, with := Vector2.ZERO) -> void:
	if t == target and with == going:
		return
	target = t
	going = with
	if vel.length() > _first_step:
		_carry_left = maxf(_carry_left, reaction_s - maxf(since_s, 0.0))


## Seconds of reaction carry still to run (0 when he is not reacting).
func carry_left() -> float:
	return _carry_left


## Stopped dead where he is, whatever he was doing (he is caught in a tackle):
## how fast a tackled man slows is not sourced (gap G7-accel-braking).
func stop() -> void:
	vel = Vector2.ZERO
	target = pos
	going = Vector2.ZERO
	_carry_left = 0.0


## Set his velocity (a hand-over from elsewhere), cut to his own top speed. Stood
## still he has no line left to carry: a ruck who has come down is off at once,
## having seen the tap from the air.
func set_velocity(v: Vector2) -> void:
	vel = v.limit_length(top)
	if vel == Vector2.ZERO:
		_carry_left = 0.0


## Move him `dt` seconds.
func step(dt: float) -> void:
	if dt <= 0.0 or not problems.is_empty():
		return
	vel = vel.limit_length(top)
	if _carry_left > 0.0:
		var used := minf(dt, _carry_left)
		pos += vel * used
		target += going * used
		_carry_left -= used
		dt -= used
		if _carry_left <= TIME_EPS:
			_carry_left = 0.0
		if dt <= TIME_EPS:
			return
	# Where the place will be as this step ends (a place standing still is where
	# it was).
	target += going * dt
	var to := target - pos
	var d := to.length()
	if d <= 0.0 and going == Vector2.ZERO:
		vel = Vector2.ZERO
		return
	var dir := to / d if d > 0.0 else Vector2.ZERO
	var s := vel.length()
	if s > 0.0 and d > 0.0 and not (vel / s).is_equal_approx(dir):
		instant_turns += 1
	# The moment on his curve that speed belongs to, then dt further along it.
	var t0 := -tau * log(1.0 - s / top) if s < top else INF
	var gone := 0.0
	var s2 := top
	if is_inf(t0):
		gone = top * dt
	else:
		var e0 := exp(-t0 / tau)
		var e1 := exp(-(t0 + dt) / tau)
		gone = top * dt - top * tau * (e0 - e1)
		s2 = top * (1.0 - e1)
	if gone >= d:
		pos = target
		vel = going.limit_length(minf(s2, top))
		if s > vel.length():
			arrivals_unbraked += 1
		return
	pos += dir * gone
	vel = dir * minf(s2, top)
