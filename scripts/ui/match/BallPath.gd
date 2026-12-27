class_name BallPath
extends RefCounted
## The way one kicked or loose ball goes in the match view: through the air, off the grass and along it until it
## stops. The match view has no ball physics of its own: every metre of it is the brain's ball (BrainBall) set going
## and followed, so the two balls fly, bounce and roll the same way (docs/research/BALL_FLIGHT.md).
## Followed only as far as it is asked about: a kick that is marked never works out its bounces.
## On the ground x, y as MatchDirector has it, heights of the ball's middle in m, director seconds from when it set off.
## Its long axis and turning have z up.

## How finely the way is kept (s): settings of the arithmetic, not football.
const STEP := 1.0 / 60.0
## Steps in working out how hard to kick it, the most passes over them, how near (m) is near enough, and how far above
## the grass that is worked out (so the grass is never in the way).
const AIM_STEPS := 16
const AIM_PASSES := 10
const AIM_NEAR := 0.005
const CLEAR_UP := 1000.0
## Halvings in working out how hard a ball was knocked to stop a given way off, and passes at how short a kick that
## nobody takes lands to stop where the play has it.
const ROLL_HALVINGS := 9
const SHORT_PASSES := 5
## A short one may bounce on or hold up with the least change in how far it is kicked, so those passes can step over it for
## good: then this many are tried, from the shortest to the longest.
const SHORT_CUTS := 12
## How fast a knocked ball may leave going up (m/s), tried in turn for the one that is loose as long as the match says.
const UPS := [0.0, 1.0, 2.0, 3.0, 4.0, 5.0]
## A ball still going after this long is stopped where it is (none has been: a real one stops in 5 s or so).
const LONGEST := 20.0
## Half as wide as it is round the middle: its middle is this high when it lies on the grass (Oval3D.BALL_R).
const BALL_R := 0.09
## Its lowest point no higher off the grass than this (m), a ball pushed along rolls from the push.
const ON_GRASS := 0.1
## Below this (m) its middle rides as high as its tilt sets it, for its point never to dig in.
const NEAR_GRASS := 0.5
## A drop punt goes end over end 26.0 rad/s, 6.7 either side of it (114 kicks at a man 30 m off: Peacock, PhD thesis,
## Victoria University, table 8.1).
const TURNS := 26.0
## ...and leaves the boot neither quite upright nor turning dead straight. How far those 114 were spread, one standard
## deviation: leaning on or back and to a side (degrees), and turning end over end, to a side and about the upright (rad/s).
const LEANS_ON := 11.7
const LEANS_ASIDE := 8.5
const TURNS_WITHIN := 6.7
const TURNS_ASIDE := 5.0
const TURNS_ABOUT := 8.5
## None further out than this many of those: the furthest of 114 kicks spread that way would be about there (the study does
## not give its own furthest).
const SPREAD_MOST := 2.5
## A set shot snap spins on a tilt, 5.75 turns a second in the film of one off a right foot: this much of it across the
## way it goes (end over end, its top going back), up, and along the way it goes. A left foot's is its mirror.
const SNAP_SPIN := Vector3(0.60, -0.10, 0.79)
const SNAP_TURNS := 5.75 * TAU
## m/s a low, fast kick leaves the boot, from a dab off it to a kick of BOOT_SPEED_LEN m and past: the range a
## high-speed video study measured for drop punts (director 2026-12-04, "Measured boot speed"; the study via
## scitepress.org/PublishedPapers/2019/80663). With the air on it, its fastest carries 50 m. A 30 m pass takes 1.5 s,
## as Jeff Farmer's do on film (27 m in 1.5 s, 30 m in 1.6 s).
const BOOT_SPEED_MIN := 13.0
const BOOT_SPEED_MAX := 29.7
const BOOT_SPEED_LEN := 50.0
## A shot that bounces through goes at least this far past the line (m), and crosses it within this of where it was
## aimed (m): the posts are 6.4 apart.
const WELL_THROUGH := 2.0
const THROUGH_WIDE := 0.8
## The signs along a match ground's fence, as they are drawn (m): their top, how far it leans back from the foot, and how
## thick they are (Oval3DScreens.SIGN_H, SIGN_LEAN, _make_signs).
const FENCE_TOP := 0.9
const FENCE_LEAN := 0.12
const FENCE_THICK := 0.04
## The most a ball turning over against them is moved clear of them in a step when it is already on its way off (m).
const NUDGE := 0.05
## The front row's floor, over the fence behind them (m, off the SCG's model): a ball higher than this there is theirs.
const FRONT_ROW := 1.4
## One sitting there, over his floor (m): his lap where nobody's own is known, as high as he can reach it on his chest, how
## near his hips a ball on his chest is, how far in front of him his hands get to one coming down in front, and his lap in
## front of his hips. It drops from his chest into his lap, in no less than TAKES (s).
const LAP := 0.5
const CHEST := 1.15
const ON_HIM := 0.4
const ARMS := 0.9
const LAP_OUT := 0.42
const TAKES := 0.12
## The rows are this far apart at the most: nobody nearer than this, it has come down on the steps between the seats.
const NOBODY := 2.0
## A shot comes down this far past the goal line (m): 6 to 8 m up as it crosses it from 25 to 50 m out. Where the fence is
## no further back than FENCE_NEAR it carries on over that, to come down OVER_FENCE past it, as real ones do (four of four
## on film; docs/research/BALL_FLIGHT.md).
const SHOT_PAST := 7.5
const FENCE_NEAR := 8.0
const OVER_FENCE := 2.0

static var _data: BrainData
static var _air := 0.0
static var _g := 0.0
static var _low := {}
static var _legs := {}

var _ball: BrainBall
var _at := PackedVector3Array()
var _axes := PackedVector3Array()
var _spins := PackedVector3Array()
## When it stops (s), when it only rolls from, and when it first meets the grass: INF until it has been followed that far.
var _stops := INF
var _rolls := INF
var _lands := INF
## Every time it has met the grass (in STEPs), as far as it has been followed.
var _hits := PackedInt32Array()
## Turned and stretched about where it set off, so that it stops just where it was sent.
var _from := Vector2.ZERO
var _fit := Vector2.RIGHT
## True when it comes back off the ground's fence.
var _fenced := false
## True while it is over the signs, between them and the fence behind; and once it is over that, among the crowd.
var _over := false
var _in_crowd := false
## What it comes down on (m up): the grass, or among the crowd a lap or a step.
var _floor := 0.0


## The brain's numbers, read once.
static func _load() -> void:
	if _data != null:
		return
	_data = BrainData.load_shipped()
	_air = BrainBall.kick_air(_data)
	_g = _data.need("gravity_mps2")


# ---------------------------------------------------------------------------
# How long a kick takes
# ---------------------------------------------------------------------------
## Seconds a low, fast kick of `d` m takes: as flat as the measured boot speeds get it there.
static func low_secs(d: float) -> float:
	_load()
	var m := int(d)
	return lerpf(_low_at(m), _low_at(m + 1), d - float(m))


static func _low_at(m: int) -> float:
	if not _low.has(m):
		var far := maxf(float(m), 1.0)
		_low[m] = drive_secs(far, lerpf(BOOT_SPEED_MIN, BOOT_SPEED_MAX, minf(far / BOOT_SPEED_LEN, 1.0)))
	return _low[m]


## Seconds a handball of `d` m takes: "Harder the further" (director, 13 Dec 2026; data/brain/body.json handball_*).
static func hand_secs(d: float) -> float:
	_load()
	var aimed: Array = _data.need_range("handball_aimed_mps")
	var soft := 0.5 * (float(aimed[0]) + float(aimed[1]))
	var firm := _data.need("handball_firm_mps")
	var near := _data.need("handball_aimed_to_m")
	var mid := _data.need("handball_firm_at_m")
	var pace := soft
	if d > mid:
		pace = lerpf(firm, _data.need("handball_most_mps"), clampf((d - mid) / (_data.need("handball_most_at_m") - mid), 0.0, 1.0))
	elif d > near:
		pace = lerpf(soft, firm, (d - near) / (mid - near))
	return d / pace


## The hardest a man kicks it (m/s): what it takes to carry `reach` m, the furthest he can kick.
static func leg(reach: float) -> float:
	if reach == INF:
		return INF
	_load()
	var m := roundi(reach)
	if not _legs.has(m):
		_legs[m] = BrainBall.kick_velocity(Vector3.ZERO, Vector2(float(m), 0.0), Vector2.ZERO, 1.0, _air, _g).length()
	return _legs[m]


## Seconds the flattest kick of `d` m takes off the boot at `speed` m/s (or as hard as it takes to get there).
static func drive_secs(d: float, speed: float) -> float:
	_load()
	return BrainBall.kick_secs(d, 0.0, speed, _air, _g)


## Seconds a kick of `d` m takes that leaves the boot `up` degrees off the ground, but never harder than `speed` m/s:
## where that needs more of a leg than he has, as flat as he can get it there.
static func up_secs(d: float, up: float, speed := INF) -> float:
	_load()
	var b := BrainBall.new(_data)
	var a := deg_to_rad(up)
	var v := sqrt(_g * d / maxf(sin(2.0 * a), 0.05))
	var secs := 0.0
	for n in AIM_PASSES:
		var down := b.landing(Vector3.ZERO, Vector3(cos(a) * v, 0.0, sin(a) * v), _air)
		secs = float(down["t"])
		var got := (down["at"] as Vector3).x
		if absf(got - d) < 0.05:
			break
		v *= sqrt(d / maxf(got, 0.1))
	return secs if v <= speed else drive_secs(d, speed)


# ---------------------------------------------------------------------------
# Setting one going
# ---------------------------------------------------------------------------
## End over end along `way` at `turns` rad/s, its top going back.
static func backspin(way: Vector2, turns := TURNS) -> Vector3:
	return Vector3(way.y, -way.x, 0.0).normalized() * turns


## How drop punt `kick` (any number: the same one always leaves the same) goes off the boot along `way`: how its long axis
## lies, and its spin. A straight one can only bounce on or back; a real one leans, so it comes down leaning and kicks off
## to a side.
static func drop_punt(way: Vector2, kick: int) -> Array[Vector3]:
	_load()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(kick)
	var out := func(spread: float) -> float: return clampf(dice.randfn(), -SPREAD_MOST, SPREAD_MOST) * spread
	var on := Vector3(way.x, way.y, 0.0).normalized()
	var axis := BrainBall.STRAIGHT_UP.rotated(on, deg_to_rad(out.call(LEANS_ASIDE))) \
			.rotated(backspin(way, 1.0), deg_to_rad(out.call(LEANS_ON)))
	var spin: Vector3 = backspin(way, TURNS + out.call(TURNS_WITHIN)) + on * out.call(TURNS_ASIDE) \
			+ BrainBall.STRAIGHT_UP * out.call(TURNS_ABOUT)
	# BrainBall is as hard to turn every way; a real one turns about its own length more easily, so that part of its turning
	# has less behind it. It is cut by as much (0.57 for this shape): worked out from the shape, not measured.
	var a := _data.need("ball_long_semi_m")
	var b := _data.need("ball_short_semi_m")
	return [axis, spin - axis * spin.dot(axis) * (1.0 - 2.0 * b * b / (a * a + b * b))]


## A ball snapped along `way` off a right foot, or a left.
static func snapped_spin(way: Vector2, left: bool) -> Vector3:
	var on := way.normalized()
	var hand := -1.0 if left else 1.0
	return (backspin(on, SNAP_SPIN.x) - Vector3(on.x, on.y, 0.0) * SNAP_SPIN.z * hand
			- Vector3(0.0, 0.0, SNAP_SPIN.y * hand)).normalized() * SNAP_TURNS


## A ball in the air from `from` (h0 m up) that is at `to` (h1 up) `secs` later, and goes on from there as it would if
## nobody touched it. `turning` is its spin (rad/s), `axis` the way it is held, `kicked` whether the air holds it back
## (the brain has no figure for that on a handball or a throw).
static func flown(from: Vector2, h0: float, to: Vector2, h1: float, secs: float, turning := Vector3.ZERO,
		axis := Vector3(0.0, 0.0, 1.0), kicked := true) -> BallPath:
	_load()
	var b := BrainBall.new(_data)
	var air := _air if kicked else 0.0
	var start := Vector3(from.x, from.y, maxf(h0 - BALL_R, 0.0))
	var v := _aim(b, start, Vector3(to.x, to.y, maxf(h1 - BALL_R, 0.0)), maxf(secs, STEP), air)
	return _going(b, start, v, turning, axis, air, true)


## How hard and which way a ball leaves `from` to be at `to` in `secs` with the air holding it back by `air`.
static func _aim(b: BrainBall, from: Vector3, to: Vector3, secs: float, air: float) -> Vector3:
	var v := (to - from) / secs + Vector3(0.0, 0.0, 0.5 * _g * secs)
	if air <= 0.0:
		return v
	for n in AIM_PASSES:
		b.launch_kick(from + Vector3(0.0, 0.0, CLEAR_UP), v, air)
		for s in AIM_STEPS:
			b.step(secs / float(AIM_STEPS))
		var off := b.pos - Vector3(0.0, 0.0, CLEAR_UP) - to
		v -= off / secs
		if off.length() < AIM_NEAR:
			break
	return v


## How far past the line at `over` a shot from `from` comes down (m).
static func shot_past(from: Vector2, over: Vector2) -> float:
	var way := from.direction_to(over)
	var back := 0.0
	while back < FENCE_NEAR:
		var p := over + way * back
		if p.length() > GroundModels.signs_r(p.angle()) + GroundModels.SIGNS_IN:
			return maxf(SHOT_PAST, back + OVER_FENCE)
		back += 0.1
	return SHOT_PAST


## A shot at goal from `from` (h0 up) that crosses the line at `over`, `up` degrees off the boot: it lands `carry` m away,
## or as far as he can kick it (`reach`) when that is less, and then bounces on through. One that would not get through off
## its bounce, or would come off it wide of `over`, is kicked further, for the match has scored it.
static func shot(from: Vector2, h0: float, over: Vector2, carry: float, reach: float, up: float, turning: Vector3,
		axis := BrainBall.STRAIGHT_UP) -> BallPath:
	var d := from.distance_to(over)
	var way := (over - from) / maxf(d, 0.01)
	var far := minf(carry, reach)
	while true:
		var p := flown(from, h0, from + way * far, BALL_R, up_secs(far, up, leg(reach)), turning, axis)
		if far >= carry or (p.when(d + WELL_THROUGH) < INF and p.spot(p.when(d)).distance_to(over) < THROUGH_WIDE):
			return p
		far = minf(far + 1.0, carry)
	return null


## A kick nobody is there to take, from `from` (h0 up): it lands short, bounces and rolls, and stops at `rest`.
## `secs_for` gives the seconds a kick of so many metres is in the air, `kick` which drop punt it is (drop_punt).
static func short(from: Vector2, h0: float, rest: Vector2, secs_for: Callable, kick: int) -> BallPath:
	_load()
	var far := from.distance_to(rest)
	var way := (rest - from) / maxf(far, 0.01)
	var carry := far * 0.8
	var leaves := drop_punt(way, kick)
	var best: BallPath = null
	var off := INF
	for n in SHORT_PASSES + SHORT_CUTS:
		if n >= SHORT_PASSES:
			if n == SHORT_PASSES and off < 0.1 * far:
				break
			carry = far * lerpf(0.1, 1.0, float(n - SHORT_PASSES) / float(SHORT_CUTS - 1))
		var p := flown(from, h0, from + way * carry, BALL_R, float(secs_for.call(carry)), leaves[1], leaves[0])
		p._fenced = false
		var went := (p.stop() - from).length()
		if absf(went - far) < off:
			off = absf(went - far)
			best = p
		if off < 0.03 * far:
			break
		carry = clampf(carry + far - went, far * 0.3, far)
	best._fit_to(from, rest)
	return best


## A ball knocked loose at `from`, `h0` up, that stops at `to`, loose for as near as it can be to `secs` (0: as it
## falls): a ball knocked up as well as along is longer about it. `axis` is how it lay, `over` how fast it leaves going
## over its front, rad/s.
static func rolled(from: Vector2, h0: float, to: Vector2, secs := 0.0, axis := Vector3(1.0, 0.0, 0.0), over := 0.0) -> BallPath:
	_load()
	var far := from.distance_to(to)
	if far < 0.05:
		return let_go(from, h0, Vector3.ZERO, axis)
	var way := (to - from) / far
	var b := BrainBall.new(_data)
	var start := Vector3(from.x, from.y, maxf(h0 - BALL_R, 0.0))
	var spin := backspin(way, -over)
	var best := Vector3.ZERO
	var off := INF
	if start.z < ON_GRASS:
		# Pushed along the grass, it rolls from his hands.
		var pace := sqrt(2.0 * _data.need("roll_decel_mps2") * far)
		off = absf(pace / _data.need("roll_decel_mps2") - secs)
		best = Vector3(way.x * pace, way.y * pace, 0.0)
	for up in UPS:
		if off < INF and up == 0.0:
			continue
		var v := _knock(b, start, way, far, float(up), axis, spin)
		if v == Vector3.INF:
			continue
		var wide := absf(_took(b, start, v, axis, spin) - secs)
		if wide < off:
			off = wide
			best = v
		elif off < INF:
			break
		if secs <= 0.0:
			break
	var p := _going(b, start, best, spin, axis, 0.0, false)
	if start.z < ON_GRASS and best.z == 0.0:
		b.roll(from, Vector2(best.x, best.y))
		b.turned_over()
	p._fit_to(from, to)
	return p


## How hard along `way` a ball is knocked, going up at `up`, to stop `far` m off; INF when none does to within a tenth
## (a bounce off its point can throw it past or hold it up).
static func _knock(b: BrainBall, start: Vector3, way: Vector2, far: float, up: float, axis: Vector3, spin: Vector3) -> Vector3:
	var soft := 0.0
	var hard := 2.0
	while _runs(b, start, Vector3(way.x * hard, way.y * hard, up), axis, spin) < far and hard < 60.0:
		soft = hard
		hard *= 1.5
	var best := hard
	var off := INF
	for n in ROLL_HALVINGS:
		var pace := (soft + hard) * 0.5
		var went := _runs(b, start, Vector3(way.x * pace, way.y * pace, up), axis, spin)
		if absf(went - far) < off:
			off = absf(went - far)
			best = pace
		if went < far:
			soft = pace
		else:
			hard = pace
	return Vector3(way.x * best, way.y * best, up) if off < 0.1 * far else Vector3.INF


## How far off it stops. No air holds it back, so one step takes it all the way (BrainBall.step).
static func _runs(b: BrainBall, start: Vector3, v: Vector3, axis: Vector3, spin: Vector3) -> float:
	b.point(axis)
	b.launch(start, v, false, spin)
	b.step(LONGEST)
	return Vector2(b.pos.x - start.x, b.pos.y - start.y).length()


## How long until it stops, to a tenth of a second.
static func _took(b: BrainBall, start: Vector3, v: Vector3, axis: Vector3, spin: Vector3) -> float:
	b.point(axis)
	b.launch(start, v, false, spin)
	var t := 0.0
	while t < LONGEST and not (b.mode == BrainBall.Mode.LOOSE and b.vel == Vector3.ZERO):
		b.step(0.1)
		t += 0.1
	return t


## A ball let go at `from`, `h0` up, already moving at `vel`: it falls, bounces and rolls where that takes it.
static func let_go(from: Vector2, h0: float, vel: Vector3, axis := Vector3(1.0, 0.0, 0.0), turning := Vector3.ZERO) -> BallPath:
	_load()
	return _going(BrainBall.new(_data), Vector3(from.x, from.y, maxf(h0 - BALL_R, 0.0)), vel, turning, axis, 0.0, true)


static func _going(b: BrainBall, start: Vector3, v: Vector3, spin: Vector3, axis: Vector3, air: float, fenced: bool) -> BallPath:
	var p := BallPath.new()
	b.point(axis)
	b.launch(start, v, false, spin)
	b.air = air
	b.landings = 0
	p._ball = b
	p._from = Vector2(start.x, start.y)
	p._fenced = fenced
	p._keep()
	return p


## Turn and stretch it to stop at `to`.
func _fit_to(from: Vector2, to: Vector2) -> void:
	var went := stop() - from
	if went.length() < 0.01:
		return
	_fit = Vector2((to - from).dot(went), went.cross(to - from)) / went.length_squared()


# ---------------------------------------------------------------------------
# Following it
# ---------------------------------------------------------------------------
func _keep() -> void:
	var z := _ball.pos.z
	var lift := BALL_R
	if z < NEAR_GRASS and not _ball.rolls():
		lift = lerpf(_ball.middle_height(rad_to_deg(asin(clampf(absf(_ball.axis.z), 0.0, 1.0)))), BALL_R, z / NEAR_GRASS)
	_at.append(Vector3(_ball.pos.x, _ball.pos.y, z + lift + _floor))
	_axes.append(_ball.axis)
	_spins.append(_ball.spin)


func _follow(t: float) -> void:
	while _stops == INF and float(_at.size() - 1) * STEP < t:
		var landings := _ball.landings
		_ball.step(STEP)
		if _fenced:
			_off_fence(_ball.landings > landings)
		_keep()
		var now := float(_at.size() - 1) * STEP
		if _ball.landings > landings:
			_hits.append(_at.size() - 1)
			_lands = minf(_lands, now)
		if _ball.rolls() and _rolls == INF:
			_rolls = now
		if (_ball.mode == BrainBall.Mode.LOOSE and _ball.vel == Vector3.ZERO) or now > LONGEST or not _ball.problems.is_empty():
			_stops = now


## Low enough to meet the signs, a ball comes back off them. One over the top of them meets the fence they stand in front
## of, and bounces about in the gap until it stops or is back over the signs. One over that too is among the crowd, who
## have it where it comes down.
func _off_fence(landed: bool) -> void:
	var r := Vector2(_ball.pos.x, _ball.pos.y).length()
	var foot := GroundModels.signs_r(atan2(_ball.pos.y, _ball.pos.x))
	if r < foot - 1.0:
		return
	var low := _ball.pos.z <= FENCE_TOP
	var signs := foot + FENCE_LEAN * minf(_ball.pos.z / FENCE_TOP, 1.0)
	# From its middle to its end nearest them, as it lies.
	var half := _ball.middle_height(rad_to_deg(asin(minf(absf(Vector2(_ball.axis.x, _ball.axis.y).dot(
			Vector2(_ball.pos.x, _ball.pos.y) / r)), 1.0))))
	if _in_crowd:
		_crowd_has_it(landed)
	elif not _over:
		_over = r + half > signs and not low
		if r + half > signs and low:
			_comes_off(signs - half - r, 1.0)
	elif r + half > foot + GroundModels.SIGNS_IN:
		_in_crowd = _ball.pos.z > FRONT_ROW
		if not _in_crowd:
			_comes_off(foot + GroundModels.SIGNS_IN - half - r, 1.0)
	elif r - half < signs + FENCE_THICK and low:
		_comes_off(signs + FENCE_THICK + half - r, -1.0)
	elif r + half < signs:
		_over = false


## Whoever it comes down to takes it, on his chest or in front of him, and has it in his lap. With nobody there it stays
## on the step it comes down on. At a ground whose people are not known (GroundModels.seat_him) somebody is always there.
func _crowd_has_it(landed: bool) -> void:
	var p := Vector2(_ball.pos.x, _ball.pos.y)
	if _floor > 0.0:
		if landed:
			_ball.roll(p, Vector2.ZERO)
		return
	var him := GroundModels.who_sits(p, NOBODY)
	var hips := p + p.normalized() * ON_HIM
	var step := FRONT_ROW
	var lap := Vector3(hips.x, step + LAP, hips.y) - Vector3(p.x, 0.0, p.y).normalized() * LAP_OUT
	if not him.is_empty():
		var at: Vector3 = (him[0] as Transform3D).origin
		hips = Vector2(at.x, at.z)
		step = at.y
		lap = him[1]
	var off := p.distance_to(hips)
	var up := _ball.pos.z - step
	if (off < ON_HIM and up < CHEST) or (off < ARMS and _ball.pos.z < lap.y + BALL_R):
		_floor = lap.y
		_ball.pos.z = maxf(_ball.pos.z - lap.y, 0.0)
		var secs := maxf(sqrt(2.0 * _ball.pos.z / _g), TAKES)
		_ball.vel = Vector3((lap.x - p.x) / secs, (lap.z - p.y) / secs, 0.5 * _g * secs - _ball.pos.z / secs)
		_ball.spin = Vector3.ZERO
	elif up <= 0.0:
		_floor = step
		_ball.roll(p, Vector2.ZERO)


## Back off what it has run into going `way` (1 outward, -1 inward), with the share of its speed the brain's ball keeps
## landing flat; and back to the face of it, `by` m, for in one step a fast ball is a hand's width into it.
func _comes_off(by: float, way: float) -> void:
	var p := Vector2(_ball.pos.x, _ball.pos.y)
	var out := MatchMotion.fence_normal(p) * way
	var into := Vector2(_ball.vel.x, _ball.vel.y).dot(out)
	_ball.pos += Vector3(p.x, p.y, 0.0).normalized() * (by if into > 0.0 else clampf(by, -NUDGE, NUDGE))
	if into <= 0.0:
		return
	_ball.vel -= Vector3(out.x, out.y, 0.0) * into * (1.0 + _ball.turf_up(float(_ball.cross_at(0.0)[0])))


## Where it is at `t`, and how high its middle is.
func at(t: float) -> Vector3:
	_follow(t)
	var i := clampf(t / STEP, 0.0, float(_at.size() - 1))
	var a := _at[int(i)]
	var p := a.lerp(_at[mini(int(i) + 1, _at.size() - 1)], i - floorf(i))
	var off := Vector2(p.x, p.y) - _from
	return Vector3(_from.x + off.x * _fit.x - off.y * _fit.y, _from.y + off.x * _fit.y + off.y * _fit.x, p.z)


## Where it is over the ground at `t`.
func spot(t: float) -> Vector2:
	var p := at(t)
	return Vector2(p.x, p.y)


## Its long axis at `t`.
func axis(t: float) -> Vector3:
	_follow(t)
	var i := clampf(t / STEP, 0.0, float(_axes.size() - 1))
	var a := _axes[int(i)]
	var b := _axes[mini(int(i) + 1, _axes.size() - 1)]
	var v := a.slerp(b, i - floorf(i)) if a.dot(b) > -0.99 else a
	return Vector3(v.x * _fit.x - v.y * _fit.y, v.x * _fit.y + v.y * _fit.x, v.z).normalized()


## How it turns at `t`, rad/s about each way.
func turning(t: float) -> Vector3:
	_follow(t)
	var v := _spins[int(clampf(t / STEP, 0.0, float(_spins.size() - 1)))]
	return Vector3(v.x * _fit.x - v.y * _fit.y, v.x * _fit.y + v.y * _fit.x, v.z) / _fit.length() \
			if _fit != Vector2.RIGHT else v


## How fast it goes over the ground at `t`, m/s.
func pace(t: float) -> Vector2:
	return (spot(t + STEP) - spot(t)) / STEP


## When it first meets the grass.
func lands() -> float:
	while _lands == INF and _stops == INF:
		_follow(float(_at.size()) * STEP)
	return minf(_lands, _stops)


## When it stops, and where.
func stops() -> float:
	_follow(LONGEST + 1.0)
	return _stops


func stop() -> Vector2:
	return spot(stops())


## True once it only rolls, or lies still.
func rolling(t: float) -> bool:
	_follow(t)
	return t >= _rolls


## The bounces still to come after `t`, for a man to pick the one he takes it on: for each, when and where it leaves the
## grass ("t", "at"), and when, where and how high it is at the top of that hop ("top_t", "top_at", "h", its middle).
func bounces(t: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var end := stops()
	for i in _hits.size():
		var off := _hits[i] * STEP
		if off <= t:
			continue
		var next := _hits[i + 1] if i + 1 < _hits.size() else roundi(minf(_rolls, end) / STEP)
		var best := _hits[i]
		for k in range(best, mini(next + 1, _at.size())):
			if _at[k].z > _at[best].z:
				best = k
		var top := best * STEP
		out.append({"t": off, "at": spot(off), "top_t": top, "top_at": spot(top), "h": _at[best].z})
	return out


## The highest it gets before `t`.
func top(t: float) -> float:
	_follow(t)
	var h := 0.0
	for i in mini(_at.size(), int(t / STEP) + 2):
		h = maxf(h, _at[i].z)
	return h


## When it has gone `d` m over the ground from where it set off (INF if it stops first).
func when(d: float) -> float:
	var t := 0.0
	while t < _stops:
		if spot(t).distance_to(_from) >= d:
			return t
		t += STEP
	return INF
