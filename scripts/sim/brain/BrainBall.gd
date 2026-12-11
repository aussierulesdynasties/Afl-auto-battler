class_name BrainBall
extends RefCounted
## The one ball of a brain match (footballing-brain N3, TODO row 232). One per
## world, no statics. "the ball should be where the ball is": it moves only by
## flight under gravity, by bouncing off the grass, by rolling, or with the man
## who holds it. Nothing else moves it, and in DEAD mode nothing moves it at all.
##
## Position x, y on the ground (BrainGround's frame), z height above the grass,
## in metres; velocity in m/s.
##
## Sourced: gravity (body.json gravity_mps2, NIST-GN); the roll slowing by 6.3
## m/s each second (phases.json P8 roll_decel_mps2, BALL2010,
## DIR-2026-12-09-ROLL); the clean pick-up limits (body.json gather_reach,
## gather_speed_limit; TOPEND10, DIR-2026-12-09-PICKUP); the bounce (P8, the
## AFL's synthetic-turf test AFLCA18 with a round ball, DIR-2026-12-09-BOUNCE).
##
## The bounce, each time the ball meets the grass (step C2):
## - up: dropped from bounce_drop_m (2 m) the test ball comes back
##   bounce_back_m (0.6-1.0 m), so it leaves the grass at sqrt(back / drop) of
##   the speed it came down at;
## - along: it keeps bounce_along_keep (45-70%) of its speed along the ground;
## - sideways: it leaves up to bounce_side_deg (37 degrees) off straight up:
##   its speed up times tan(the angle), in some direction along the ground.
## The ball's tilt and spin are not followed, so each bounce draws them from
## the dice it was handed (use_dice), four draws in this order: how high
## within bounce_back_m, how much it keeps within bounce_along_keep, how far
## off straight up (0 to 37 degrees, each alike), which way (each alike). A
## ball that must bounce with no dice stops, with the problem named: there is
## no default bounce. A bounce that would rise less than ROLL_BELOW_M rolls
## along the grass instead.
## Left out, each a gap with no line yet: air drag; spin; a ball on real grass
## (no ball has been measured on it); a held ball fumbled.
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

var mode: int = Mode.DEAD
var pos := Vector3.ZERO
var vel := Vector3.ZERO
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
var _drop := NAN
var _back: Array = []
var _keep: Array = []
var _side_deg := NAN
var _dice: RandomNumberGenerator = null


func _init(data: BrainData) -> void:
	if not data.ok():
		problems.append("ball: the brain's data did not read clean: %s" % str(data.errors))
	_g = data.need("gravity_mps2")
	_roll_decel = data.need("roll_decel_mps2")
	_reach = data.need("gather_reach")
	_gather_limit = data.need("gather_speed_limit")
	_drop = data.need("bounce_drop_m")
	_back = data.need_range("bounce_back_m")
	_keep = data.need_range("bounce_along_keep")
	_side_deg = data.need("bounce_side_deg")
	for id in ["gravity_mps2", "roll_decel_mps2", "gather_reach", "gather_speed_limit", "bounce_drop_m",
			"bounce_back_m", "bounce_along_keep", "bounce_side_deg"]:
		if data.missing.has(id):
			problems.append("ball: no sourced %s" % id)


## The dice each bounce draws from (the world's own).
func use_dice(dice: RandomNumberGenerator) -> void:
	_dice = dice


## Dead at `at`: play has stopped.
func set_dead(at: Vector3) -> void:
	mode = Mode.DEAD
	pos = at
	vel = Vector3.ZERO
	holder = -1
	has_bounced = false


## In the air from `from` at `velocity`: UP for an umpire's throw, else FLIGHT.
## Not a bounce: a ball launched again has not bounced.
func launch(from: Vector3, velocity: Vector3, thrown_up := false) -> void:
	mode = Mode.UP if thrown_up else Mode.FLIGHT
	pos = from
	vel = velocity
	holder = -1
	has_bounced = false


## Rolling along the grass from `from` at `velocity` (x, y).
func roll(from: Vector2, velocity: Vector2) -> void:
	mode = Mode.LOOSE
	pos = Vector3(from.x, from.y, 0.0)
	vel = Vector3(velocity.x, velocity.y, 0.0)
	holder = -1
	has_bounced = false


## Held by man `id` at `at`.
func hold(id: int, at: Vector3) -> void:
	mode = Mode.HELD
	holder = id
	pos = at
	vel = Vector3.ZERO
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


## Move the ball `dt` seconds. Exact for constant gravity and a constant roll
## slowdown, so the step size never changes where it ends up (each bounce is
## taken at the moment it meets the grass, inside the step).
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
		return 0.0
	var t := float(to_ground["t"])
	pos = to_ground["at"]
	vel.z -= _g * t
	landings += 1
	_bounce()
	return dt - t


## Off the grass (see the class notes): the four draws, then up again, or
## rolling when it would rise less than ROLL_BELOW_M.
func _bounce() -> void:
	if _dice == null:
		problems.append("ball: it met the grass at %s with no dice to draw its bounce" % str(pos))
		vel = Vector3.ZERO
		mode = Mode.LOOSE
		return
	var back := _dice.randf_range(float(_back[0]), float(_back[1]))
	var keep := _dice.randf_range(float(_keep[0]), float(_keep[1]))
	var off := deg_to_rad(_dice.randf_range(0.0, _side_deg))
	var way := _dice.randf_range(0.0, TAU)
	var up := sqrt(back / _drop) * absf(vel.z)
	var flat := Vector2(vel.x, vel.y) * keep + Vector2(cos(way), sin(way)) * up * tan(off)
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
