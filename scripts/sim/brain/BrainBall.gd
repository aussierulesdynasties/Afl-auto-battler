class_name BrainBall
extends RefCounted
## The one ball of a brain match (footballing-brain N3, TODO row 232). One per
## world, no statics. "the ball should be where the ball is": it moves only by
## flight under gravity, by bouncing off the grass, by rolling, or with the man
## who holds it. Nothing else moves it, and in DEAD mode nothing moves it at all.
##
## A running bounce (let_go; body.json run_bounce, BOUNCEWIKI): a man on the run pushes it down
## in front of him, its far end first, and it comes back up to his hands. The Laws count it as in
## his possession the whole time (Part B, "in the act of bouncing the football"), so its mode stays
## HELD and he is still its holder, but it is out of his hands (`bouncing`): it falls, bounces and
## rises by the same physics as any ball. He pushes it just hard enough to come back up as high as it
## left him, and just far enough to be there as he is. Back up (is_back), the world gives it back to
## him (hold) or takes it that he has lost it (lost).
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
##   turns as it rolls;
## - on along the grass: off its first bounce it is running along the ground, and
##   hopping along it slows as it does rolling, 6.3 m/s each second (BALL2010's
##   figure is a whole grubber kick's, from the boot to where it stops; the director
##   was shown a tap landing at 6 m/s going on 2.8 m, DIR-2026-12-09-ROLL). Nothing
##   holds it in the air, so it loses it as it touches down: what it would have
##   lost rolling for as long as that hop took (_hop_takes).
## A bounce that would rise less than ROLL_BELOW_M rolls along the grass
## instead (its turning is kept, its tilt no longer followed).
## The air slows a kicked ball and nothing else (body.json kick_flies, kick_drag): it pulls
## back along its line, harder with the square of its pace. Taken in small steps of the
## Runge-Kutta sum, so there too the step size does not change where it ends up.
## Left out, each a gap with no line yet: the air on a handball, a tap or a throw; turning about the long axis;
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
## How a man reads where it will run (runs_on): he sees where it is and how it is going, not which way
## it will sit up, so he expects each bounce to be a middling one: straight on, what its own bounces come
## to over every way it can lie as it lands.
##
## Settings of the arithmetic, not football: ROLL_BELOW_M, LIES.

enum Mode { DEAD, UP, FLIGHT, LOOSE, HELD }

## A bounce that would rise less than this rolls instead (1 cm).
const ROLL_BELOW_M := 0.01
## The ways it can lie as it lands that a middling bounce is taken over, every way it can point as likely
## as any other (ninety gives the share of its speed it keeps to a thousandth).
const LIES := 90
## Times the search for a handball's flight halves what is left to search: a setting of
## the arithmetic, not football (forty take it far below a millimetre).
const HALVINGS := 40
## The line ids of Cross's table, each followed by its tilt in whole degrees.
const UP_PREFIX := "bounce_up_ratio_t"
const KICK_PREFIX := "bounce_kick_ratio_t"
## The longest step, in seconds, for adding up a kick's flight when working out how to kick
## it or where it comes down: a setting of the arithmetic, not football (four times finer
## moves where a 50 m kick lands by under a millimetre).
const FLIGHT_STEP := 0.1
## How finely a kick is worked out, settings of the arithmetic too: halvings for its angle
## (to about a millimetre at 50 m), cuts for the angle that goes furthest (to about a degree,
## where how far it goes hardly moves), and passes for a pace harder than the usual and for
## when it comes down.
const KICK_HALVINGS := 16
const FURTHEST_CUTS := 8
const HARDER_PASSES := 4
const DOWN_PASSES := 5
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
## True while the man holding it has it out of his hands in a running bounce (see the class notes).
var bouncing := false
## How many times it has met the grass, ever.
var landings := 0
## Why the ball cannot move (missing sourced numbers), [] when it can.
var problems: Array = []

## How hard the air holds this ball back: what it slows by for each m/s of its pace squared,
## a metre (0 for anything but a kick).
var air := 0.0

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
## A middling bounce: the share of its speed down it comes back up at, and the share of its speed along
## the ground it keeps when it lands with no turning (see the class notes, runs_on).
var _mid_up := 0.0
var _mid_keep := 0.0


## One stretch of the way the ball can be expected to run (runs_on), from `since` to `till` seconds from
## now: it starts at `at`, going `goes` along the ground, and either flies, from `high` going up at
## `up`, or rolls, slowing (`rolls`). `bounced` once it has been on the grass.
class Leg:
	extends RefCounted
	var since := 0.0
	var till := 0.0
	var at := Vector2.ZERO
	var goes := Vector2.ZERO
	var high := 0.0
	var up := 0.0
	var rolls := false
	var bounced := false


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
	for k in LIES:
		var tilt := rad_to_deg(asin((float(k) + 0.5) / float(LIES)))
		var h := middle_height(tilt)
		_mid_up += turf_up(float(cross_at(tilt)[0])) / float(LIES)
		_mid_keep += _m * h * h / (_i + _m * h * h) / float(LIES)


## Dead at `at`: play has stopped.
func set_dead(at: Vector3) -> void:
	mode = Mode.DEAD
	air = 0.0
	pos = at
	vel = Vector3.ZERO
	spin = Vector3.ZERO
	holder = -1
	has_bounced = false
	bouncing = false


## Its long axis along `long_axis` (an umpire holds it point up to throw it).
func point(long_axis: Vector3) -> void:
	if long_axis.length() > 0.0:
		axis = long_axis.normalized()


## In the air from `from` at `velocity`, turning at `turning`: UP for an
## umpire's throw, else FLIGHT. Not a bounce: a ball launched again has not
## bounced.
func launch(from: Vector3, velocity: Vector3, thrown_up := false, turning := Vector3.ZERO) -> void:
	mode = Mode.UP if thrown_up else Mode.FLIGHT
	air = 0.0
	pos = from
	vel = velocity
	spin = turning
	holder = -1
	has_bounced = false
	bouncing = false


## Kicked from `from` at `velocity`: as launch, with the air holding it back by `held_back`
## (kick_air).
func launch_kick(from: Vector3, velocity: Vector3, held_back: float) -> void:
	launch(from, velocity)
	air = held_back


## Rolling along the grass from `from` at `velocity` (x, y).
func roll(from: Vector2, velocity: Vector2) -> void:
	mode = Mode.LOOSE
	air = 0.0
	pos = Vector3(from.x, from.y, 0.0)
	vel = Vector3(velocity.x, velocity.y, 0.0)
	spin = Vector3.ZERO
	holder = -1
	has_bounced = false
	bouncing = false


## Held by man `id` at `at`.
func hold(id: int, at: Vector3) -> void:
	mode = Mode.HELD
	air = 0.0
	holder = id
	pos = at
	vel = Vector3.ZERO
	spin = Vector3.ZERO
	has_bounced = false
	bouncing = false


## The holder carries it to `at` (HELD mode only, and in his hands).
func carry(at: Vector3) -> void:
	if mode == Mode.HELD and not bouncing:
		pos = at


## How long a running bounce let go `high` m up and struck `tilt` degrees off flat falls, and how long it
## then rises until it is as high again and stops: (x, y) in s. No matter how fast he runs.
func bounce_secs(high: float, tilt: float) -> Vector2:
	var up := sqrt(2.0 * _g * high)
	var lands := up / turf_up(float(cross_at(tilt)[0]))
	return Vector2((lands - sqrt(lands * lands - up * up)) / _g, up / _g)


## The man holding it lets it go in a running bounce, struck `tilt` degrees off flat on the end furthest
## from him, to stop rising as high as it is now and `to` from here, where he will be then (bounce_secs):
## how fast it has to go out to be there is how far that is, with what the bounce takes off it worked back.
func let_go(to: Vector2, tilt: float) -> void:
	if mode != Mode.HELD or bouncing or to == Vector2.ZERO:
		return
	var cross := cross_at(tilt)
	var up_share := turf_up(float(cross[0]))
	var secs := bounce_secs(pos.z, tilt)
	var lands := _g * secs.y / up_share
	var back := float(cross[1]) * up_share / float(cross[0]) * lands
	var h := middle_height(tilt)
	var keeps := 1.0 - 1.0 / (1.0 + _m * h * h / _i)
	var way := to.normalized()
	var out := (to.length() + back * secs.y) / (secs.x + keeps * secs.y)
	vel = Vector3(way.x * out, way.y * out, _g * secs.x - lands)
	var a := deg_to_rad(tilt)
	axis = Vector3(-way.x * cos(a), -way.y * cos(a), sin(a))
	spin = Vector3.ZERO
	air = 0.0
	has_bounced = false
	bouncing = true


## True once a running bounce is as high as it comes back up.
func is_back() -> bool:
	return bouncing and has_bounced and vel.z <= 0.0


## The man bouncing it has lost it: it is anybody's, off a bounce, going as it is.
func lost() -> void:
	mode = Mode.FLIGHT
	holder = -1
	bouncing = false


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
	while left > 0.0 and (mode == Mode.UP or mode == Mode.FLIGHT or bouncing) and problems.is_empty():
		left = _fly(left)
	if left > 0.0 and mode == Mode.LOOSE:
		_roll(left)


## Where a ball launched from `from` at `velocity` first meets the grass, and when:
## {at: Vector3, t: float}; {} if it never does. Under gravity alone, or with the air
## holding it back by `held_back` too (a kick).
func landing(from: Vector3, velocity: Vector3, held_back := 0.0) -> Dictionary:
	if is_nan(_g) or _g <= 0.0:
		return {}
	# On or a hair under the grass (a single-precision step can end a micron
	# low) and not rising: it meets the grass now, never later.
	if from.z <= 0.0 and velocity.z <= 0.0:
		return {"at": Vector3(from.x, from.y, 0.0), "t": 0.0}
	if held_back > 0.0:
		var down := _down_to(from, velocity, held_back, _g, 0.0)
		return {"at": Vector3(down[0].x, down[0].y, 0.0), "t": down[2]}
	# z(t) = z0 + vz t - g t^2 / 2 = 0, the later root.
	var disc := velocity.z * velocity.z + 2.0 * _g * from.z
	if disc < 0.0:
		return {}
	var t := (velocity.z + sqrt(disc)) / _g
	if t < 0.0:
		return {}
	return {"at": Vector3(from.x + velocity.x * t, from.y + velocity.y * t, 0.0), "t": t}


## How the ball can be expected to run on from `from` at `velocity` if nobody touches it, off a bounce
## already or not (`bounced`), or rolling (`rolling`): [Leg], one for each stretch. Straight on, a middling
## bounce each time it meets the grass (see the class notes): the first takes what the turf takes of it,
## the rest what the hop takes. Then along the grass until it stops.
func runs_on(from: Vector3, velocity: Vector3, bounced: bool, rolling: bool) -> Array:
	var legs: Array = []
	var leg := Leg.new()
	leg.at = Vector2(from.x, from.y)
	leg.goes = Vector2(velocity.x, velocity.y)
	leg.high = from.z
	leg.up = velocity.z
	leg.bounced = bounced or rolling
	leg.rolls = rolling
	while not leg.rolls:
		var falls := float(landing(Vector3(0.0, 0.0, leg.high), Vector3(0.0, 0.0, leg.up)).get("t", 0.0))
		leg.till = leg.since + falls
		legs.append(leg)
		var next := Leg.new()
		next.since = leg.till
		next.at = leg.at + leg.goes * falls
		var down := maxf(_g * falls - leg.up, 0.0)
		next.goes = leg.goes.move_toward(Vector2.ZERO, _hop_takes(down)) if leg.bounced else leg.goes * _mid_keep
		next.up = _mid_up * down
		next.bounced = true
		next.rolls = next.up * next.up / (2.0 * _g) < ROLL_BELOW_M
		leg = next
	leg.till = leg.since + leg.goes.length() / _roll_decel
	legs.append(leg)
	return legs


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
## at no more than the limit (his run plus the ball's own speed toward him). A running
## bounce coming back up is taken the same way.
func can_gather(hand: Vector3, hand_vel: Vector3) -> bool:
	if not problems.is_empty():
		return false
	if mode != Mode.LOOSE and not ((mode == Mode.FLIGHT or bouncing) and has_bounced):
		return false
	return pos.distance_to(hand) <= _reach and (vel - hand_vel).length() <= _gather_limit


## Fly up to `dt` s; the time left over when it meets the grass (and bounces
## or starts to roll), else 0.
func _fly(dt: float) -> float:
	if air > 0.0:
		return _fly_kick(dt)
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


## _fly with the air holding it back.
func _fly_kick(dt: float) -> float:
	var next := _moved(pos, vel, air, _g, dt)
	var t := dt
	if next[0].z <= 0.0 and next[1].z < 0.0:
		t = _when_at(pos, vel, air, _g, dt, 0.0)
		next = _moved(pos, vel, air, _g, t)
	pos = next[0]
	vel = next[1]
	_turn(t)
	if t == dt and pos.z > 0.0:
		return 0.0
	pos.z = 0.0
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
	if has_bounced:
		flat = flat.move_toward(Vector2.ZERO, _hop_takes(down))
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
	if not bouncing:
		mode = Mode.FLIGHT
	has_bounced = true


## What a hop that ends going down at `down` takes off its speed along the ground (see the class notes): it left
## the grass going up as fast.
func _hop_takes(down: float) -> float:
	return _roll_decel * 2.0 * down / _g


func _roll(dt: float) -> void:
	var flat := Vector2(vel.x, vel.y)
	var s := flat.length()
	if s <= 0.0:
		vel = Vector3.ZERO
		return
	var used := minf(dt, s / _roll_decel)
	var d := flat / s
	var gone := s * used - 0.5 * _roll_decel * used * used
	# With time to spare it has stopped dead, not to within a rounding of it.
	var s2 := maxf(s - _roll_decel * used, 0.0) if used == dt else 0.0
	pos += Vector3(d.x, d.y, 0.0) * gone
	vel = Vector3(d.x, d.y, 0.0) * s2


## How a handball from `from` leaves the hand to meet a man at `at` who keeps running at
## `run`: at `aimed` m/s, or harder when he is too far for that, never over `most`; ZERO
## when even that does not get there. `g` is gravity.
static func handball_velocity(from: Vector2, at: Vector2, run: Vector2, aimed: float, most: float, g: float) -> Vector3:
	var off := at - from
	if off == Vector2.ZERO or off.length() > most * most / g:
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


## How hard the air holds a kicked ball back, for `air`: half the air's weight times the
## ball's size across its middle times kick_drag, over what the ball weighs. NAN with a line
## missing.
static func kick_air(data: BrainData) -> float:
	var half_width := data.need("ball_short_semi_m")
	return 0.5 * data.need("air_density_kgm3") * PI * half_width * half_width * data.need("kick_drag") / data.need("ball_mass_kg")


## How a kick leaves `from` to come down to that height at `at`, from a man running at `run`
## whose boot adds `adds` m/s: as flat as gets there, or as hard as it takes when that does
## not get there at all; ZERO when `at` is where he stands or no real place. `held_back` is kick_air, `g`
## gravity.
static func kick_velocity(from: Vector3, at: Vector2, run: Vector2, adds: float, held_back: float, g: float) -> Vector3:
	var off := at - Vector2(from.x, from.y)
	var far := off.length()
	if far == 0.0 or not is_finite(far):
		return Vector3.ZERO
	var line := off / far
	# The ball has his run as he drops it. What of it goes along the line carries on; what
	# goes across he takes out with the boot.
	var along := run.dot(line)
	var across := line.cross(run)
	var boot := sqrt(maxf(adds * adds - across * across, 1.0))
	var best := _longest(boot, along, held_back, g)
	if best[1] < far:
		var short := best
		var hard := boot
		while best[1] < far:
			boot = hard
			short = best
			hard *= 1.5
			best = _longest(hard, along, held_back, g)
		# How far it goes climbs almost evenly with the pace, so the straight line between a
		# pace too soft and one hard enough all but finds it.
		for n in HARDER_PASSES:
			var mid := lerpf(boot, hard, (far - short[1]) / (best[1] - short[1]))
			var got := _longest(mid, along, held_back, g)
			if got[1] < far:
				boot = mid
				short = got
			else:
				hard = mid
				best = got
		boot = hard
	var low := 0.0
	var high: float = best[0]
	for n in KICK_HALVINGS:
		var mid := (low + high) * 0.5
		if _reach_of(boot, mid, along, held_back, g) < far:
			low = mid
		else:
			high = mid
	var out := line * (along + boot * cos(high))
	return Vector3(out.x, out.y, boot * sin(high))


## How long a kick of `far` m is in the air, from a man running at `along` m/s down its line.
static func kick_secs(far: float, along: float, adds: float, held_back: float, g: float) -> float:
	var out := kick_velocity(Vector3.ZERO, Vector2(far, 0.0), Vector2(along, 0.0), adds, held_back, g)
	return 0.0 if out == Vector3.ZERO else float(_down_to(Vector3.ZERO, out, held_back, g, 0.0)[2])


## What the boot adds to a kick (body.json kick_flies): the pace at the short distance, that
## distance, and the same for the long one. NAN where a line is missing.
static func kick_boot(data: BrainData) -> Array:
	return [data.need("kick_adds_short_mps"), data.need("kick_adds_short_m"),
			data.need("kick_adds_long_mps"), data.need("kick_adds_long_m")]


## How much pace the boot adds in a kick of `far` m, by `boot` (kick_boot).
static func kick_adds(far: float, boot: Array) -> float:
	return float(boot[0]) + (float(boot[2]) - float(boot[0])) * (far - float(boot[1])) / (float(boot[3]) - float(boot[1]))


## The angle up that carries a kick furthest, and how far that is.
static func _longest(boot: float, along: float, held_back: float, g: float) -> Array:
	var low := 0.0
	var high := 0.5 * PI
	for n in FURTHEST_CUTS:
		var a := lerpf(low, high, 0.45)
		var b := lerpf(low, high, 0.55)
		if _reach_of(boot, a, along, held_back, g) < _reach_of(boot, b, along, held_back, g):
			low = a
		else:
			high = b
	var up := (low + high) * 0.5
	return [up, _reach_of(boot, up, along, held_back, g)]


## How far off a ball kicked at `up` radians comes down to the height it left from.
static func _reach_of(boot: float, up: float, along: float, held_back: float, g: float) -> float:
	var out := Vector3(along + boot * cos(up), 0.0, boot * sin(up))
	if out.z <= 0.0:
		return 0.0
	return _down_to(Vector3.ZERO, out, held_back, g, 0.0)[0].x


## A kicked ball followed until it comes down to `height`: [where, how fast, how long].
static func _down_to(from: Vector3, velocity: Vector3, held_back: float, g: float, height: float) -> Array:
	var at := from
	var v := velocity
	var t := 0.0
	while true:
		var next := _moved(at, v, held_back, g, FLIGHT_STEP)
		if next[0].z <= height and next[1].z < 0.0:
			var left := _when_at(at, v, held_back, g, FLIGHT_STEP, height)
			next = _moved(at, v, held_back, g, left)
			return [next[0], next[1], t + left]
		at = next[0]
		v = next[1]
		t += FLIGHT_STEP
	return []


## When, inside the next `dt` s, a kicked ball comes down to `height`, when it is below it
## and falling by the end of them. Stepping back from there along its fall lands a little
## late each time and never early, as a ball in the air only ever falls away faster.
static func _when_at(at: Vector3, v: Vector3, held_back: float, g: float, dt: float, height: float) -> float:
	var t := dt
	for n in DOWN_PASSES:
		var there := _moved(at, v, held_back, g, t)
		t -= (there[0].z - height) / there[1].z
	return clampf(t, 0.0, dt)


## A ball at `at` going `v`, `dt` s on, under gravity with the air holding it back by
## `held_back`: [where, how fast] (one Runge-Kutta step).
static func _moved(at: Vector3, v: Vector3, held_back: float, g: float, dt: float) -> Array:
	var down := Vector3(0.0, 0.0, -g)
	var a1 := down - v * (held_back * v.length())
	var v2 := v + a1 * (0.5 * dt)
	var a2 := down - v2 * (held_back * v2.length())
	var v3 := v + a2 * (0.5 * dt)
	var a3 := down - v3 * (held_back * v3.length())
	var v4 := v + a3 * dt
	var a4 := down - v4 * (held_back * v4.length())
	return [at + (v + (v2 + v3) * 2.0 + v4) * (dt / 6.0), v + (a1 + (a2 + a3) * 2.0 + a4) * (dt / 6.0)]
