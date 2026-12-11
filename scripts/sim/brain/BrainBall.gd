class_name BrainBall
extends RefCounted
## The one ball of a brain match (footballing-brain N3, TODO row 232). One per
## world, no statics. "the ball should be where the ball is": it moves only by
## flight under gravity, by rolling, or with the man who holds it. Nothing else
## moves it, and in DEAD mode nothing moves it at all.
##
## Position x, y on the ground (BrainGround's frame), z height above the grass,
## in metres; velocity in m/s.
##
## Sourced: gravity (body.json gravity_mps2, NIST-GN); the roll slowing by 6.3
## m/s each second (phases.json P8 roll_decel_mps2, BALL2010,
## DIR-2026-12-09-ROLL); the clean pick-up limits (body.json gather_reach,
## gather_speed_limit; TOPEND10, DIR-2026-12-09-PICKUP).
## Left out, each a gap with no line yet: air drag; the bounce (only a range,
## 0.6-1.0 m back from a 2 m drop, and the sideways kick's tilt has no model);
## what speed a landing ball keeps to roll on. (The throw-up's release, top and
## drift are BrainRuckContest's; this ball only flies it.) A ball that lands
## therefore stops where it lands and
## is marked landed_unresolved, so no report mistakes it for a modelled bounce,
## and nobody can gather it (can_gather refuses): the made-up stop never
## decides who gets the ball. Only a sourced move (a roll, a hold, a new
## flight, a dead ball) clears the mark.
## Nothing moves it from a data copy the validator refused (BrainData.ok()).

enum Mode { DEAD, UP, FLIGHT, LOOSE, HELD }

var mode: int = Mode.DEAD
var pos := Vector3.ZERO
var vel := Vector3.ZERO
## The id of the man holding it in HELD mode, else -1.
var holder := -1
## True once a flight has ended on the grass without a modelled bounce.
var landed_unresolved := false
## Why the ball cannot move (missing sourced numbers), [] when it can.
var problems: Array = []

var _g := NAN
var _roll_decel := NAN
var _reach := NAN
var _gather_limit := NAN


func _init(data: BrainData) -> void:
	if not data.ok():
		problems.append("ball: the brain's data did not read clean: %s" % str(data.errors))
	_g = data.need("gravity_mps2")
	_roll_decel = data.need("roll_decel_mps2")
	_reach = data.need("gather_reach")
	_gather_limit = data.need("gather_speed_limit")
	for id in ["gravity_mps2", "roll_decel_mps2", "gather_reach", "gather_speed_limit"]:
		if data.missing.has(id):
			problems.append("ball: no sourced %s" % id)


## Dead at `at`: play has stopped.
func set_dead(at: Vector3) -> void:
	mode = Mode.DEAD
	pos = at
	vel = Vector3.ZERO
	holder = -1
	landed_unresolved = false


## In the air from `from` at `velocity`: UP for an umpire's throw, else FLIGHT.
func launch(from: Vector3, velocity: Vector3, thrown_up := false) -> void:
	mode = Mode.UP if thrown_up else Mode.FLIGHT
	pos = from
	vel = velocity
	holder = -1
	landed_unresolved = false


## Rolling along the grass from `from` at `velocity` (x, y).
func roll(from: Vector2, velocity: Vector2) -> void:
	mode = Mode.LOOSE
	pos = Vector3(from.x, from.y, 0.0)
	vel = Vector3(velocity.x, velocity.y, 0.0)
	holder = -1
	landed_unresolved = false


## Held by man `id` at `at`.
func hold(id: int, at: Vector3) -> void:
	mode = Mode.HELD
	holder = id
	pos = at
	vel = Vector3.ZERO
	landed_unresolved = false


## The holder carries it to `at` (HELD mode only).
func carry(at: Vector3) -> void:
	if mode == Mode.HELD:
		pos = at


## Move the ball `dt` seconds. Exact for constant gravity and a constant roll
## slowdown, so the step size never changes where it ends up.
func step(dt: float) -> void:
	if dt <= 0.0 or not problems.is_empty():
		return
	match mode:
		Mode.UP, Mode.FLIGHT:
			_fly(dt)
		Mode.LOOSE:
			_roll(dt)


## Where a ball launched from `from` at `velocity` first meets the grass under
## gravity alone, and when: {at: Vector3, t: float}; {} if it never does.
func landing(from: Vector3, velocity: Vector3) -> Dictionary:
	if is_nan(_g) or _g <= 0.0:
		return {}
	# z(t) = z0 + vz t - g t^2 / 2 = 0, the later root.
	var disc := velocity.z * velocity.z + 2.0 * _g * from.z
	if disc < 0.0:
		return {}
	var t := (velocity.z + sqrt(disc)) / _g
	if t < 0.0:
		return {}
	return {"at": Vector3(from.x + velocity.x * t, from.y + velocity.y * t, 0.0), "t": t}


## True when a man whose hands are at `hand` moving at `hand_vel` can take the
## loose ball clean: within arm's reach and meeting his hands at no more than
## the limit (his run plus the ball's own speed toward him). Never a ball
## that landed with no modelled bounce (landed_unresolved).
func can_gather(hand: Vector3, hand_vel: Vector3) -> bool:
	if mode != Mode.LOOSE or landed_unresolved or not problems.is_empty():
		return false
	return pos.distance_to(hand) <= _reach and (vel - hand_vel).length() <= _gather_limit


func _fly(dt: float) -> void:
	var to_ground := landing(pos, vel)
	if not to_ground.is_empty() and float(to_ground["t"]) <= dt:
		pos = to_ground["at"]
		vel = Vector3.ZERO
		mode = Mode.LOOSE
		landed_unresolved = true
		return
	pos += vel * dt + Vector3(0.0, 0.0, -0.5 * _g * dt * dt)
	vel.z -= _g * dt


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
