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
## - the faster it lands the less of it comes back: above the speed a ball dropped from
##   turf_test_drop_m lands at, that share falls away, by the same share each time the
##   speed doubles, to turf_fast_up_ratio at turf_fast_down_mps (a high kick on film,
##   landing on its end; _keeps). Slower than the test, the test's share stands;
## - at one point: a stiff oval ball touches the grass under its low end, ahead of
##   its middle, behind it or to a side. The push up there and the grip along the
##   grass both turn it (ball_mass_kg, ball_inertia_kgm2), and its own turning
##   brings that end down harder or takes it away. So the end that comes down ahead
##   digs in and kicks it up, higher than it fell if it was turning fast enough, and
##   the one that comes down behind leaves it skidding low. Dropped straight down with
##   no turning it comes back up at the share above and off to the side its upper end
##   leans, as Cross's did (0.30-0.42 of its speed down from 20 to 45 degrees; his 0.33-0.44);
## - the grip holds that point still if it can, up to turf_grip of the push up;
##   past that the ball skids. The harder it lands the further it digs in and the more it
##   holds: from the turf test's speed on by the same share each time the speed doubles, to
##   turf_fast_grip at turf_fast_grip_down_mps (a shot at goal on film), and no more past it;
## - over onto its next end: one still turning end over end but not sent up goes
##   along the grass until its next end comes down hardest, and kicks up off that;
## - on along the grass: from where it lands it is running along the ground, and
##   hopping along it slows as it does rolling, 6.3 m/s each second (BALL2010's
##   figure is a whole grubber kick's, from the boot to where it stops; the director
##   was shown a tap landing at 6 m/s going on 2.8 m, DIR-2026-12-09-ROLL). Nothing
##   holds it back in the air, so each touch takes it, the grip counted in, by how hard the
##   grass pushes it up there: 6.3 m/s for every 9.8 of push, as when it rolls (_push_takes).
##   So a ball that nothing kicks is going as fast at the top of each hop as one rolling since
##   it landed. Its first touch takes it for sending it up only, not for stopping its fall;
## - but every touch still kicks it off as fast as one dropped straight down goes, so a
##   high hop never leaves it hopping on the spot;
## - the touch it does not come up off takes only what its grip can, and it runs out
##   along the grass from there: it never lands moving and is still at once;
## A bounce that would rise less than ROLL_BELOW_M goes along the grass instead.
## - the grass turns it over: the drag that slows it (6.3 m/s each second) pulls at the grass, the ball's round half-width
##   under its middle, so it turns it over its front as well, by that pull on ball_mass_kg and ball_inertia_kgm2: from not
##   turning at all, 0.17 s until it goes over its end and tumbles on (from there as above). Too slow for that, or lying
##   across the way it goes, it only rolls: rolls() (its tilt is no longer followed). What a hop costs it turns it over the
##   same way (_held_back). Either only up to turf_turns for each m/s it goes at, as the ball on film tumbled off the grass.
## The air slows a kicked ball and nothing else (body.json kick_flies, kick_drag): it pulls
## back along its line, harder with the square of its pace. Taken in small steps of the
## Runge-Kutta sum, so there too the step size does not change where it ends up.
## Left out, each a gap with no line yet: the air on a handball, a tap or a throw; turning about the long axis;
## a ball on real grass (Cross dropped onto carpet); a held ball fumbled. A running
## bounce comes back at Cross's own shares whatever its pace: he puts on it what brings
## it back to him.
##
## Who can take it (can_take): an umpire's throw nobody may touch but the two
## rucks (BrainRuckContest), a dead or held ball nobody. A ball in the air that
## has not bounced is taken by any man whose hands reach it, at any speed (as a
## handball is taken; a kick's mark is BrainWorld._mark's to say). A bouncing or rolling
## ball only as a ground ball is (can_gather): within arm's reach and meeting
## his hands at no more than gather_speed_limit. One too quick for that he can still get a hand to (can_touch), to knock it on
## (body.json knock_on).
## Nothing moves it from a data copy the validator refused (BrainData.ok()).
##
## Settings of the arithmetic, not football: ROLL_BELOW_M.

enum Mode { DEAD, UP, FLIGHT, LOOSE, HELD }

## A bounce that would rise less than this rolls instead (1 cm).
const ROLL_BELOW_M := 0.01
## Times the search for a handball's flight halves what is left to search: a setting of
## the arithmetic, not football (forty take it far below a millimetre).
const HALVINGS := 40
## How finely the half turn onto its next end is looked over: a setting of the arithmetic too.
const TURN_CUTS := 24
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
## The time left until its next end comes down as it goes over along the grass (s), 0 when it is not (see the class notes).
var _over := 0.0
## How fast it was going along the grass when it began to (m/s).
var _over_pace := 0.0
## The time left until the grass has it turning fast enough to go over its end (s), INF when it only rolls or is off the
## grass (see the class notes).
var _tips := INF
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
var _grip := NAN
## The most the turf can hold back, and the power of the speed down it grows by (class notes).
var _fast_grip := NAN
var _holds_more := NAN
var _turns := NAN
## The turf's up share, and how fast it kicks off along the grass as a share of its speed down, over every way up it
## can land (usual_hop).
var _usual_up := NAN
var _usual_kick := NAN
## The turf test's landing speed (m/s), and how fast the share falls away above it (see the class notes).
var _test_down := NAN
var _falls_off := NAN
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
			"turf_test_back_m", "ball_mass_kg", "ball_inertia_kgm2", "ball_long_semi_m", "ball_short_semi_m", "turf_grip",
			"turf_fast_down_mps", "turf_fast_up_ratio", "turf_fast_grip_down_mps", "turf_fast_grip", "turf_turns"]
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
	_grip = data.need("turf_grip")
	_fast_grip = data.need("turf_fast_grip")
	_turns = data.need("turf_turns")
	var fast := data.need("turf_fast_down_mps")
	var fast_up := data.need("turf_fast_up_ratio")
	var fast_held := data.need("turf_fast_grip_down_mps")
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
	_usual_up = 0.0
	_usual_kick = 0.0
	for k in range(1, _tilts.size()):
		# Any way up is as likely as any other: a ball lies nearer flat than on its end more often than not.
		var often := sin(deg_to_rad(float(_tilts[k]))) - sin(deg_to_rad(float(_tilts[k - 1])))
		for n in [k - 1, k]:
			var share := turf_up(float(_ups[n]))
			_usual_up += 0.5 * often * share
			_usual_kick += 0.5 * often * float(_kicks[n]) * share / float(_ups[n])
	_test_down = sqrt(2.0 * _g * drop)
	var on_end := turf_up(float(_ups[-1]))
	if not (fast > _test_down and fast_up > 0.0 and fast_up < on_end):
		problems.append("ball: the fast landing on film gives no way for the turf's share to fall away above the test's")
		return
	_falls_off = log(on_end / fast_up) / log(fast / _test_down)
	if not (fast_held > _test_down and _fast_grip >= _grip and _grip > 0.0):
		problems.append("ball: the fast landing on film gives no way for the turf's grip to grow above the test's")
		return
	_holds_more = log(_fast_grip / _grip) / log(fast_held / _test_down)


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
	_over = 0.0
	_tips = INF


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
	_over = 0.0
	_tips = INF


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
	_over = 0.0
	_tips = INF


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
	_over = 0.0
	_tips = INF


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
	while left > 0.0 and (mode == Mode.UP or mode == Mode.FLIGHT or bouncing or _tips < INF) and problems.is_empty():
		left = _fly(left) if _tips == INF else _tip(left)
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
	var hand := _shoulder(body, reach_top)
	if mode == Mode.FLIGHT and not has_bounced:
		return pos.distance_to(hand) <= _reach
	return can_gather(hand, Vector3(body_vel.x, body_vel.y, 0.0))


## Where his shoulder is when he goes for the ball: an arm below his reach, or as low as the ball.
func _shoulder(body: Vector2, reach_top: float) -> Vector3:
	return Vector3(body.x, body.y, clampf(pos.z, 0.0, reach_top - _reach))


## True when he can get a hand to a free ball, however fast it goes by him: enough to knock it on
## (body.json knock_on), not to hold it.
func can_touch(body: Vector2, reach_top: float) -> bool:
	return problems.is_empty() and reach_top > _reach and (mode == Mode.FLIGHT or mode == Mode.LOOSE) \
			and pos.distance_to(_shoulder(body, reach_top)) <= _reach


## How long a ball knocked on from `from` to `to` is on its way, in s: one off the grass goes up and over with the
## least push that gets it there (sqrt(2R/g), R the straight line between the two); one rolling along it is pushed on
## just hard enough to die there (its roll slows it, roll_decel_mps2).
func knock_secs(from: Vector3, to: Vector2, rolling: bool) -> float:
	var far := Vector2(from.x, from.y).distance_to(to)
	return sqrt(2.0 * far / _roll_decel) if rolling else sqrt(2.0 * Vector2(far, from.z).length() / _g)


## How it leaves his hand for that.
func knock_vel(from: Vector3, to: Vector2, rolling: bool) -> Vector3:
	var t := knock_secs(from, to, rolling)
	if t <= 0.0:
		return Vector3.ZERO
	var on := (to - Vector2(from.x, from.y)) / t
	return Vector3(2.0 * on.x, 2.0 * on.y, 0.0) if rolling else Vector3(on.x, on.y, 0.5 * _g * t - from.z / t)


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
	if _over > 0.0:
		return _go_over(dt)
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


## Off the grass (see the class notes): up again, over onto its next end, or rolling when it would rise
## less than ROLL_BELOW_M.
func _bounce() -> void:
	var down := absf(vel.z)
	var pace := Vector2(vel.x, vel.y).length()
	var hopped := has_bounced
	var his := bouncing and not hopped
	if his:
		_comes_back(down)
	else:
		_meets_grass()
	pos.z = 0.0
	if _is_up():
		if not his:
			# Its first touch is charged for the push up alone: it had not run along the grass before it.
			_slows_to(maxf(pace - _push_takes(vel.z + (down if hopped else 0.0)), _kicks_off(down)))
		return
	_over = _next_end()
	_over_pace = Vector2(vel.x, vel.y).length()
	if _over == 0.0:
		_lies()
		return
	vel.z = 0.0
	if not bouncing:
		mode = Mode.FLIGHT
	has_bounced = true


## The part of the turf test's share a ball landing at `down` still comes back at: all of it up to the test's own
## landing speed (see the class notes).
func _keeps(down: float) -> float:
	return 1.0 if down <= _test_down else pow(_test_down / down, _falls_off)


## Off the grass as a man running at it expects, coming down at `into`, `hopped` when it has bounced already. Nobody
## can tell which end of an oval ball comes down or how it is turning, so he looks for what it does over every way up
## it can land (the turf's share there, less the faster it lands), going on the way it was and slowed as every hop
## slows it. How it really comes up is its own (_bounce): he sees that once it has. No lift when it would rise
## less than ROLL_BELOW_M: it runs along the grass.
func usual_hop(into: Vector3, hopped: bool) -> Vector3:
	var down := maxf(-into.z, 0.0)
	var up := _usual_up * _keeps(down) * down
	if up * up / (2.0 * _g) < ROLL_BELOW_M:
		up = 0.0
	var on := Vector2(into.x, into.y)
	var pace := on.length()
	if pace > 0.0:
		on *= minf(maxf(pace - _push_takes(up + (down if hopped else 0.0)), _usual_kick * _keeps(down) * down) / pace, 1.0)
	return Vector3(on.x, on.y, up)


## How fast one coming straight down at `down` kicks off to the side, as Cross's did at this tilt.
func _kicks_off(down: float) -> float:
	var cross := cross_at(_tilt())
	return float(cross[1]) * turf_up(float(cross[0])) / float(cross[0]) * _keeps(down) * down


## No faster along the grass than `most`: the turf's grip counts toward what it loses each second.
func _slows_to(most: float) -> void:
	var pace := Vector2(vel.x, vel.y).length()
	if pace <= most or pace <= 0.0:
		return
	var left := maxf(most, 0.0) / pace
	vel = Vector3(vel.x * left, vel.y * left, vel.z)
	_held_back(pace)


## Its turning once the grass has slowed it from `pace` m/s: over its front by the same pull, up to turf_turns. One already
## turning faster than that is held back with it (or it would go on turning on the spot).
func _held_back(pace: float) -> void:
	var now := Vector2(vel.x, vel.y).length()
	if pace <= 0.0 or now >= pace:
		return
	if now <= 0.0:
		spin = Vector3.ZERO
		return
	var front := Vector3(-vel.y, vel.x, 0.0) / now
	var on := spin.dot(front)
	var aside := spin - front * on
	var most := _turns * now
	if on < most:
		on = minf(on + (pace - now) * middle_height(_tilt()) * _m / _i, most)
	else:
		on = maxf(on * now / pace, most)
	spin = aside * now / pace + front * on


## True when it leaves the grass; false when it would rise less than ROLL_BELOW_M.
func _is_up() -> bool:
	if vel.z <= 0.0 or vel.z * vel.z / (2.0 * _g) < ROLL_BELOW_M:
		return false
	if not bouncing:
		mode = Mode.FLIGHT
	has_bounced = true
	return true


## Along the grass from here.
func _lies() -> void:
	vel.z = 0.0
	mode = Mode.LOOSE
	has_bounced = false
	_over = 0.0
	turned_over()


## Going along the grass, it is turned over by it from here on (see the class notes).
func turned_over() -> void:
	_tips = INF
	var pace := Vector2(vel.x, vel.y).length()
	if pace <= 0.0 or bouncing:
		return
	var front := Vector3(-vel.y, vel.x, 0.0) / pace
	var on := spin.dot(front)
	spin = front * on
	var enough := _over_its_end()
	var wait := maxf(enough - on, 0.0) / _grass_turns()
	if _turns * (pace - _roll_decel * wait) > enough:
		_tips = wait


## How fast it has to turn (rad/s) to leave the grass going over its end.
func _over_its_end() -> float:
	return sqrt(_g * _a / (_a * _a - _b * _b))


## How much faster the grass has it turning over its front each second (rad/s each second).
func _grass_turns() -> float:
	return _roll_decel * _b * _m / _i


## True once it only rolls along the grass, or lies still.
func rolls() -> bool:
	return mode == Mode.LOOSE and _tips == INF


## Up to `dt` s along the grass as it turns the ball over its front; the time left over once that is fast enough to go over
## its end, else 0.
func _tip(dt: float) -> float:
	var t := minf(dt, _tips)
	var front := Vector3(-vel.y, vel.x, 0.0).normalized()
	var on := spin.dot(front)
	_roll(t)
	axis = axis.rotated(front, on * t + 0.5 * _grass_turns() * t * t).normalized()
	spin = front * (on + _grass_turns() * t)
	_tips -= t
	if _tips > 0.0:
		return 0.0
	_tips = INF
	_over = _next_end()
	if _over > 0.0:
		_over_pace = Vector2(vel.x, vel.y).length()
		mode = Mode.FLIGHT
		has_bounced = true
	return dt - t


## A running bounce off the grass: at Cross's own shares, back toward the man (see let_go).
func _comes_back(down: float) -> void:
	var tilt := _tilt()
	var cross := cross_at(tilt)
	var up_share := turf_up(float(cross[0]))
	var h := middle_height(tilt)
	var flat := Vector2(vel.x, vel.y)
	flat -= (flat + Vector2(-h * spin.y, h * spin.x)) / (1.0 + _m * h * h / _i)
	flat += _lean() * _kicks_off(down)
	spin = Vector3(-flat.y / h, flat.x / h, 0.0)
	vel = Vector3(flat.x, flat.y, up_share * down)


## How far its long axis stands off flat, degrees.
func _tilt() -> float:
	return rad_to_deg(asin(clampf(absf(axis.z), 0.0, 1.0)))


## The way its upper end leans along the ground; ZERO flat on or straight up.
func _lean() -> Vector2:
	var upper := axis if axis.z >= 0.0 else -axis
	return Vector2(upper.x, upper.y).normalized()


## From its middle to where it touches the grass.
func _touches() -> Vector3:
	var h := middle_height(_tilt())
	var side := _lean() * (_a * _a - _b * _b) * absf(axis.z) * Vector2(axis.x, axis.y).length() / h
	return Vector3(-side.x, -side.y, -h)


## How hard the turf can hold back a ball that meets it going down at `down` m/s, as a share of its push up.
func _holds(down: float) -> float:
	return clampf(_grip * pow(down / _test_down, _holds_more), _grip, _fast_grip)


## The push of the grass on a stiff oval ball where it touches (see the class notes): `vel` and `spin` after it.
func _meets_grass() -> void:
	var r := _touches()
	var k := _i / _m
	var there := vel + spin.cross(r)
	if there.z >= 0.0:
		return
	# Straight down with no turning it has to come back at the share for its tilt.
	var side := r.x * r.x + r.y * r.y
	var back := (1.0 + turf_up(float(cross_at(_tilt())[0])) * _keeps(-there.z)) * (1.0 + (side + r.z * r.z) / k) / (1.0 + r.z * r.z / k)
	var up := -back * there.z
	# The push that stops it slipping there and sends it up.
	var want := Vector3(-there.x, -there.y, up)
	var push := (want + r * (r.dot(want) / k)) / (1.0 + r.length_squared() / k)
	var along := Vector2(push.x, push.y)
	var grip := _holds(-there.z)
	if along.length() > grip * push.z:
		# More than the turf can hold: it skids, held back as hard as the turf can.
		var slip := Vector2(there.x, there.y)
		var way := -slip.normalized() if slip.length_squared() > 0.0 else along.normalized()
		push.z = up / (1.0 + side / k - grip * r.z * (r.x * way.x + r.y * way.y) / k)
		push = Vector3(way.x * grip * push.z, way.y * grip * push.z, push.z)
	vel += push
	spin += r.cross(push) / k


## How long until its next end comes down hardest as it turns along the grass, within half a turn; 0 when it turns too
## slowly to leave the grass going over its end, or lies across the way it turns.
func _next_end() -> float:
	var w := spin.length()
	if w < _over_its_end() * 0.999:
		return 0.0
	var lies := axis
	var hardest := sqrt(2.0 * _g * ROLL_BELOW_M)
	var best := 0
	for n in range(1, TURN_CUTS + 1):
		axis = lies.rotated(spin / w, PI * float(n) / float(TURN_CUTS)).normalized()
		var down := -spin.cross(_touches()).z
		if down > hardest:
			hardest = down
			best = n
	axis = lies
	return PI * float(best) / float(TURN_CUTS) / w


## Up to `dt` s along the grass over onto its next end, slowing as it does rolling; the time left over once that end is
## down, else 0.
func _go_over(dt: float) -> float:
	var t := minf(dt, _over)
	_roll(t)
	_turn(t)
	_over -= t
	if _over > 0.0:
		return 0.0
	landings += 1
	_held_back(_over_pace)
	var pace := Vector2(vel.x, vel.y).length()
	_meets_grass()
	if _is_up():
		_slows_to(pace - _push_takes(vel.z))
	else:
		_lies()
	return dt - t


## What the grass takes off its speed along the ground as it pushes it up by `push` m/s (see the class notes).
func _push_takes(push: float) -> float:
	return _roll_decel * push / _g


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


## A kick at `at` going `v`, `dt` s on in the air, or to where it meets the grass when that is sooner: [where, how fast,
## how long that took].
static func kick_on(at: Vector3, v: Vector3, held_back: float, g: float, dt: float) -> Array:
	var next := _moved(at, v, held_back, g, dt)
	if next[0].z > 0.0 or next[1].z >= 0.0:
		return [next[0], next[1], dt]
	var t := _when_at(at, v, held_back, g, dt, 0.0)
	next = _moved(at, v, held_back, g, t)
	return [Vector3(next[0].x, next[0].y, 0.0), next[1], t]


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
