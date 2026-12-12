class_name BrainBall
extends RefCounted
## The one ball of a brain match (footballing-brain N3, TODO row 232). One per
## world, no statics. "the ball should be where the ball is": it moves only by
## flight under gravity, by bouncing off the grass, by rolling, or with the man
## who holds it. Nothing else moves it, and in DEAD mode nothing moves it at all.
##
## Position x, y on the ground (BrainGround's frame), z height above the grass,
## in metres; velocity in m/s. The ball's long axis is `axis` (a unit vector,
## either end) and its turning `spin` (rad/s, about the line through its middle
## that spin points along); in flight it turns at that rate and nothing slows it.
##
## Sourced: gravity (body.json gravity_mps2, NIST-GN); the roll slowing by 6.3
## m/s each second (phases.json P8 roll_decel_mps2, BALL2010,
## DIR-2026-12-09-ROLL); the clean pick-up limits (body.json gather_reach,
## gather_speed_limit; TOPEND10, DIR-2026-12-09-PICKUP); the ball itself and its
## bounce (P8, CROSS, AFLCA18, DIR-2026-12-09-BOUNCE).
##
## The bounce, each time the ball meets the grass, from its tilt as it lands,
## its turning and the turf (the P8 bounce-model line). No dice: the same ball
## landing the same way bounces the same way.
## - tilt: how far its long axis stands off flat, 0 lying flat to 90 point down;
## - up: it leaves the grass at the share of its speed down that Cross's ball
##   kept at that tilt (bounce_up_ratio_tNN, read on the straight line between
##   the two nearest tilts), set inside the turf test: Cross's lowest share
##   becomes the share that brings a ball dropped from turf_test_drop_m back
##   up the low end of turf_test_back_m, his highest the high end, and those
##   between on the straight line;
## - sideways: toward the way its upper end leans, at Cross's kick for that
##   tilt (bounce_kick_ratio_tNN) times its speed down, set the same way (times
##   the turf's up share over Cross's);
## - along: the turf grips the ball where it touches, the height of its middle
##   above the grass below it (h, from its half-length and half-width at that
##   tilt), until it rolls off the grass: its speed there and its turning
##   (ball_mass_kg, ball_inertia_kgm2) share the grip, so a ball landing with
##   no turning keeps m h^2 / (I + m h^2) of its speed along the ground; then it
##   turns as it rolls.
## A bounce that would rise less than ROLL_BELOW_M rolls along the grass
## instead (its turning is kept, its tilt no longer followed).
## Left out, each a gap with no line yet: air drag; turning about the long axis;
## the ball's turning changing how high it bounces; a ball on real grass (Cross
## dropped onto carpet); a held ball fumbled.
##
## Who can take it (can_take): an umpire's throw nobody may touch but the two
## rucks (BrainRuckContest), a dead or held ball nobody. A ball in the air that
## has not bounced is taken by any man whose hands reach it, at any speed (as a
## handball is taken; a kick's mark is a later step). A bouncing or rolling
## ball only as a ground ball is (can_gather): within arm's reach and meeting
## his hands at no more than gather_speed_limit.
## Nothing moves it from a data copy the validator refused (BrainData.ok()).
##
## Settings of the arithmetic, not football: ROLL_BELOW_M.

enum Mode { DEAD, UP, FLIGHT, LOOSE, HELD }

## A bounce that would rise less than this rolls instead (1 cm).
const ROLL_BELOW_M := 0.01
## Times the search for a handball's flight halves what is left to search: a setting of
## the arithmetic, not football (forty take it far below a millimetre).
const HALVINGS := 40
## The line ids of Cross's table, each followed by its tilt in whole degrees.
const UP_PREFIX := "bounce_up_ratio_t"
const KICK_PREFIX := "bounce_kick_ratio_t"
## Straight up in this frame (z is height; Godot's Vector3.UP is y, along the
## ground here).
const STRAIGHT_UP := Vector3(0.0, 0.0, 1.0)

var mode: int = Mode.DEAD
var pos := Vector3.ZERO
var vel := Vector3.ZERO
## Its long axis, a unit vector.
var axis := STRAIGHT_UP
## Its turning, rad/s.
var spin := Vector3.ZERO
## The id of the man holding it in HELD mode, else -1.
var holder := -1
## True once the ball in the air has bounced off the grass since it was last
## launched, rolled, held or made dead.
var has_bounced := false
## How many times it has met the grass, ever.
var landings := 0
## Why the ball cannot move (missing sourced numbers), [] when it can.
var problems: Array = []

var _g := NAN
var _roll_decel := NAN
var _reach := NAN
var _gather_limit := NAN
var _m := NAN
var _i := NAN
var _a := NAN
var _b := NAN
## Cross's table, by tilt: degrees, up share, kick share.
var _tilts: Array = []
var _ups: Array = []
var _kicks: Array = []
var _up_min := NAN
var _up_max := NAN
## The turf's up shares at Cross's lowest and highest.
var _turf_lo := NAN
var _turf_hi := NAN


func _init(data: BrainData) -> void:
	if not data.ok():
		problems.append("ball: the brain's data did not read clean: %s" % str(data.errors))
	var ids := ["gravity_mps2", "roll_decel_mps2", "gather_reach", "gather_speed_limit", "turf_test_drop_m",
			"turf_test_back_m", "ball_mass_kg", "ball_inertia_kgm2", "ball_long_semi_m", "ball_short_semi_m"]
	_g = data.need("gravity_mps2")
	_roll_decel = data.need("roll_decel_mps2")
	_reach = data.need("gather_reach")
	_gather_limit = data.need("gather_speed_limit")
	var drop := data.need("turf_test_drop_m")
	var back := data.need_range("turf_test_back_m")
	_m = data.need("ball_mass_kg")
	_i = data.need("ball_inertia_kgm2")
	_a = data.need("ball_long_semi_m")
	_b = data.need("ball_short_semi_m")
	for id in data.ids_starting(UP_PREFIX):
		var tilt := str(id).substr(UP_PREFIX.length())
		ids.append(id)
		ids.append(KICK_PREFIX + tilt)
		_tilts.append(float(tilt) if tilt.is_valid_int() else NAN)
		_ups.append(data.need(id))
		_kicks.append(data.need(KICK_PREFIX + tilt))
	for id in ids:
		if data.missing.has(id):
			problems.append("ball: no sourced %s" % id)
	for id in data.ids_starting(KICK_PREFIX):
		if not ids.has(id):
			problems.append("ball: %s has no %s line to go with it" % [id, UP_PREFIX + str(id).substr(KICK_PREFIX.length())])
	if not problems.is_empty():
		return
	if _tilts.size() < 2 or float(_tilts[0]) != 0.0 or float(_tilts[-1]) != 90.0:
		problems.append("ball: Cross's bounce table must run from 0 to 90 degrees of tilt, it has %s" % str(_tilts))
		return
	_up_min = INF
	_up_max = -INF
	for u in _ups:
		_up_min = minf(_up_min, float(u))
		_up_max = maxf(_up_max, float(u))
	if not (_up_min > 0.0 and _up_max > _up_min and drop > 0.0 and float(back[0]) > 0.0):
		problems.append("ball: the bounce lines give no way to set Cross's shares inside the turf test")
		return
	_turf_lo = sqrt(float(back[0]) / drop)
	_turf_hi = sqrt(float(back[1]) / drop)


## Dead at `at`: play has stopped.
func set_dead(at: Vector3) -> void:
	mode = Mode.DEAD
	pos = at
	vel = Vector3.ZERO
	spin = Vector3.ZERO
	holder = -1
	has_bounced = false


## Its long axis along `long_axis` (an umpire holds it point up to throw it).
func point(long_axis: Vector3) -> void:
	if long_axis.length() > 0.0:
		axis = long_axis.normalized()


## In the air from `from` at `velocity`, turning at `turning`: UP for an
## umpire's throw, else FLIGHT. Not a bounce: a ball launched again has not
## bounced.
func launch(from: Vector3, velocity: Vector3, thrown_up := false, turning := Vector3.ZERO) -> void:
	mode = Mode.UP if thrown_up else Mode.FLIGHT
	pos = from
	vel = velocity
	spin = turning
	holder = -1
	has_bounced = false


## Rolling along the grass from `from` at `velocity` (x, y).
func roll(from: Vector2, velocity: Vector2) -> void:
	mode = Mode.LOOSE
	pos = Vector3(from.x, from.y, 0.0)
	vel = Vector3(velocity.x, velocity.y, 0.0)
	spin = Vector3.ZERO
	holder = -1
	has_bounced = false


## Held by man `id` at `at`.
func hold(id: int, at: Vector3) -> void:
	mode = Mode.HELD
	holder = id
	pos = at
	vel = Vector3.ZERO
	spin = Vector3.ZERO
	has_bounced = false


## The holder carries it to `at` (HELD mode only).
func carry(at: Vector3) -> void:
	if mode == Mode.HELD:
		pos = at


## An umpire's throw the rucks did not hit: it flies on as thrown, and now
## anyone whose hands reach it may take it.
func open_to_all() -> void:
	if mode == Mode.UP:
		mode = Mode.FLIGHT


## Move the ball `dt` seconds. Exact for constant gravity, constant turning and
## a constant roll slowdown, so the step size never changes where it ends up
## (each bounce is taken at the moment it meets the grass, inside the step).
func step(dt: float) -> void:
	if dt <= 0.0 or not problems.is_empty():
		return
	var left := dt
	while left > 0.0 and (mode == Mode.UP or mode == Mode.FLIGHT) and problems.is_empty():
		left = _fly(left)
	if left > 0.0 and mode == Mode.LOOSE:
		_roll(left)


## Where a ball launched from `from` at `velocity` first meets the grass under
## gravity alone, and when: {at: Vector3, t: float}; {} if it never does.
func landing(from: Vector3, velocity: Vector3) -> Dictionary:
	if is_nan(_g) or _g <= 0.0:
		return {}
	# On or a hair under the grass (a single-precision step can end a micron
	# low) and not rising: it meets the grass now, never later.
	if from.z <= 0.0 and velocity.z <= 0.0:
		return {"at": Vector3(from.x, from.y, 0.0), "t": 0.0}
	# z(t) = z0 + vz t - g t^2 / 2 = 0, the later root.
	var disc := velocity.z * velocity.z + 2.0 * _g * from.z
	if disc < 0.0:
		return {}
	var t := (velocity.z + sqrt(disc)) / _g
	if t < 0.0:
		return {}
	return {"at": Vector3(from.x + velocity.x * t, from.y + velocity.y * t, 0.0), "t": t}


## Cross's [up share, kick share] at `tilt` degrees, on the straight line
## between the two nearest tilts of his table.
func cross_at(tilt: float) -> Array:
	var t := clampf(tilt, 0.0, 90.0)
	for k in range(1, _tilts.size()):
		if t <= float(_tilts[k]):
			var lo := float(_tilts[k - 1])
			var u := (t - lo) / (float(_tilts[k]) - lo)
			return [lerpf(float(_ups[k - 1]), float(_ups[k]), u), lerpf(float(_kicks[k - 1]), float(_kicks[k]), u)]
	return [float(_ups[-1]), float(_kicks[-1])]


## The turf's up share for Cross's up share `cross_up` (see the class notes).
func turf_up(cross_up: float) -> float:
	return _turf_lo + (cross_up - _up_min) / (_up_max - _up_min) * (_turf_hi - _turf_lo)


## The height of its middle above the grass when it rests on it at `tilt`
## degrees.
func middle_height(tilt: float) -> float:
	var s := sin(deg_to_rad(tilt))
	var c := cos(deg_to_rad(tilt))
	return sqrt(_a * _a * s * s + _b * _b * c * c)


## True when a man standing at `body`, running at `body_vel`, whose hands reach
## from the grass up to `reach_top` m, can take the ball now (see the class
## notes). His shoulder stands an arm (gather_reach) below his reach and can
## come down to the grass, so he reaches the ball when it is within an arm of
## the nearest point on that line.
func can_take(body: Vector2, body_vel: Vector2, reach_top: float) -> bool:
	if not problems.is_empty() or not (reach_top > _reach):
		return false
	var hand := Vector3(body.x, body.y, clampf(pos.z, 0.0, reach_top - _reach))
	if mode == Mode.FLIGHT and not has_bounced:
		return pos.distance_to(hand) <= _reach
	return can_gather(hand, Vector3(body_vel.x, body_vel.y, 0.0))


## True when a man whose shoulder is at `hand` moving at `hand_vel` can take
## the bouncing or rolling ball clean: within arm's reach and meeting his hands
## at no more than the limit (his run plus the ball's own speed toward him).
func can_gather(hand: Vector3, hand_vel: Vector3) -> bool:
	if not problems.is_empty():
		return false
	if mode != Mode.LOOSE and not (mode == Mode.FLIGHT and has_bounced):
		return false
	return pos.distance_to(hand) <= _reach and (vel - hand_vel).length() <= _gather_limit


## Fly up to `dt` s; the time left over when it meets the grass (and bounces
## or starts to roll), else 0.
func _fly(dt: float) -> float:
	var to_ground := landing(pos, vel)
	if to_ground.is_empty() or float(to_ground["t"]) > dt:
		pos += vel * dt + Vector3(0.0, 0.0, -0.5 * _g * dt * dt)
		vel.z -= _g * dt
		_turn(dt)
		return 0.0
	var t := float(to_ground["t"])
	pos = to_ground["at"]
	vel.z -= _g * t
	_turn(t)
	landings += 1
	_bounce()
	return dt - t


## Its long axis turned by `dt` s of its turning.
func _turn(dt: float) -> void:
	var w := spin.length()
	if w > 0.0 and dt > 0.0:
		axis = axis.rotated(spin / w, w * dt).normalized()


## Off the grass (see the class notes): up again, or rolling when it would rise
## less than ROLL_BELOW_M.
func _bounce() -> void:
	var down := absf(vel.z)
	var tilt := rad_to_deg(asin(clampf(absf(axis.z), 0.0, 1.0)))
	var cross := cross_at(tilt)
	var up_share := turf_up(float(cross[0]))
	var kick := float(cross[1]) * up_share / float(cross[0])
	var up := up_share * down
	var h := middle_height(tilt)
	var flat := Vector2(vel.x, vel.y)
	var slip := flat + Vector2(-h * spin.y, h * spin.x)
	flat -= slip / (1.0 + _m * h * h / _i)
	var upper := axis if axis.z >= 0.0 else -axis
	var lean := Vector2(upper.x, upper.y)
	if lean.length_squared() > 0.0:
		flat += lean.normalized() * kick * down
	spin = Vector3(-flat.y / h, flat.x / h, 0.0)
	pos.z = 0.0
	if up * up / (2.0 * _g) < ROLL_BELOW_M:
		vel = Vector3(flat.x, flat.y, 0.0)
		mode = Mode.LOOSE
		has_bounced = false
		return
	vel = Vector3(flat.x, flat.y, up)
	mode = Mode.FLIGHT
	has_bounced = true


func _roll(dt: float) -> void:
	var flat := Vector2(vel.x, vel.y)
	var s := flat.length()
	if s <= 0.0:
		vel = Vector3.ZERO
		return
	var used := minf(dt, s / _roll_decel)
	var d := flat / s
	var gone := s * used - 0.5 * _roll_decel * used * used
	var s2 := maxf(s - _roll_decel * used, 0.0)
	pos += Vector3(d.x, d.y, 0.0) * gone
	vel = Vector3(d.x, d.y, 0.0) * s2


## How a handball from `from` leaves the hand to meet a man at `at` who keeps running at
## `run`: at `aimed` m/s, or harder when he is too far for that, never over `most`; ZERO
## when even that does not get there. `g` is gravity.
static func handball_velocity(from: Vector2, at: Vector2, run: Vector2, aimed: float, most: float, g: float) -> Vector3:
	var off := at - from
	if off == Vector2.ZERO:
		return Vector3.ZERO
	# In the air for t seconds and taken as high as it left, the ball goes off + run * t
	# along the ground and leaves going up at g * t / 2. By s = 1 / t, the pace that takes
	# has one least; past it, the greater s is, the flatter, the sooner and the harder.
	var pace := func(s: float) -> float:
		return Vector3(off.x * s + run.x, off.y * s + run.y, g / (2.0 * s)).length()
	var low := g / (2.0 * most)   # any longer in the air and going up alone takes the most he has
	var high := (most + run.length()) / off.length()   # any sooner and the ground it covers does
	for n in HALVINGS:
		var s := (low + high) * 0.5
		if off.length_squared() * s + off.dot(run) < g * g / (4.0 * s * s * s):
			low = s
		else:
			high = s
	if pace.call(high) > most:
		return Vector3.ZERO
	low = high
	if pace.call(low) < aimed:
		high = (aimed + run.length()) / off.length()
		for n in HALVINGS:
			var s := (low + high) * 0.5
			if pace.call(s) < aimed:
				low = s
			else:
				high = s
	return Vector3(off.x * low + run.x, off.y * low + run.y, g / (2.0 * low))
