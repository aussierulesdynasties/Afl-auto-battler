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
##   man whose run it changes: a man chasing a ball that bounces on ahead of him
##   runs on, _keeps_run). Something newer before he has answered it does
##   not start his 0.7 s again: he answers the first 0.7 s after it happened,
##   and the newer one 0.7 s after that did (_due), running on with his answer
##   to the first in between, whether he saw the newer one before he gave it or
##   only at his next look (_answered). Re-reckoning where he is going
##   (set_target) never starts, restarts or stretches it;
## - a place that moves (a back's, an arm's length goal side of the man he minds) can be given
##   its own velocity, and how that is changing: he goes with it. He runs as it runs first, its
##   way at its pace, turning and slowing as it does, and closes the gap with what push he has
##   left over ("run with him"; YAMA26: a defender keeps down his speed relative to his man;
##   _with_place). At a man on the run whom he means to tackle (pace INF) he need not pull up:
##   he goes flat out, across with him so that man stays on the same bearing, and at him with all
##   the pace that leaves (FAJW07: people meet a moving target by keeping it on the same bearing;
##   _at_place);
## - never faster than his own rated top speed: the curve never reaches it,
##   and a speed handed in above it is cut to it. With the ball out of his hands in a running
##   bounce he has only a share of it (of_top, body.json bounce_top_share, STAM23): his sprint
##   curve then runs to that share, up to it or, going faster, down to it as gradually;
## - his turn (DIR-2026-12-22-TURN): his path bends no tighter than a sideways push of
##   bend_push_mps2 allows (a circle of speed x speed / push from its middle to its edge), and he
##   holds his speed while he bends at that; to turn sharper he brakes first, in his line, at up
##   to braking_limit, and from a stop sets off any way. He takes whichever way gets him there
##   soonest (turn_plan), worked out afresh every step, and once he faces where he is going runs
##   on along his curve. Turning, speeding up and braking all come out of the one push (_push);
## - his stop (the same ruling: "every turn and stop in the game is as quick as real players
##   manage, and no quicker"): he starts to brake where braking_limit has him pull up on the
##   place, and a man going for a ball on the grass where it has him down to the pace he picks
##   it up clean at (near, pace; _may_go). Two men in a tackle pull up together as quickly, from
##   the pace they share (tied, pull_up).
## Two men in the same place are parted after they have moved (BrainBodies).
## Steering clear of other men is each man's own doing, where he heads for (BrainPlayer._go_round).
## A man with no Speed rating is not moved (speed_of gives NAN; no line gives
## a default rating). Nothing moves from a data copy the validator refused.

## Time left over after a carry smaller than this is rounding, not time: 0.7 s
## less 27 steps of 0.025 s leaves 3.8e-16 s short of the 28th, which would
## turn him a step early. A setting of the arithmetic, not football.
const TIME_EPS := 1e-9
## The speeds he may brake to before he bends, as shares of his own (turn_plan): bending at
## once, three quarters, a half, a quarter, a stop. A way of working it out, not a setting:
## more shares change the times by under 0.2 s in 99 in 100 turns (scratchpad turn study).
const BRAKE_TO := [1.0, 0.75, 0.5, 0.25, 0.0]


## Something new he has yet to answer: how long until he does, in s, and where it has him going
## (as target, going, changing, near and pace below).
class Answer:
	var left := 0.0
	var target := Vector2.ZERO
	var going := Vector2.ZERO
	var changing := Vector2.ZERO
	var near := 0.0
	var pace := 0.0

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var target := Vector2.ZERO
## The velocity his target itself moves at, ZERO for a place that stands still, and how that is
## changing as he saw it last (m/s2), ZERO for steady or not known.
var going := Vector2.ZERO
var changing := Vector2.ZERO
## How near a place that stands still he has to get (0: onto it; an arm's reach: a hand to a ball
## there), and the most he may be going when he is that near (0: he pulls up on it; INF: flat out).
var near := 0.0
var pace := 0.0
## His own top speed in m/s and his sprint curve's tau in s.
var top := NAN
var tau := NAN
## The share of his top speed he has now: 1, or less while he bounces the ball (see the class notes).
var of_top := 1.0
var reaction_s := NAN
## How long between one look round and the next: he means to be going as he wants to by then.
var look_s := NAN
## The most sideways push he puts into a bend and the hardest he brakes, in m/s2.
var bend := NAN
var brake := NAN
## Steps he turned with all the push he had to spare, and steps he braked.
var bends := 0
var brakes := 0
## Why he cannot move (missing sourced numbers), [] when he can.
var problems: Array = []

## What he has yet to answer, soonest first; and whether he is holding his line meanwhile, as he
## does until he answers the first thing that came while he had nothing else to answer.
var _due: Array[Answer] = []
## How long ago he last answered something, in s.
var _answered := INF
var _holds := false
## How fast his sprint curve has him going one step after a standstill, in m/s.
var _first_step := 0.0
## One step of his body, in s, and an arm's reach, in m (_keeps_run).
var _step_s := NAN
var _reach := NAN


## A man with Speed rating `speed_rating` standing at `at`.
func _init(speed_rating: float, data: BrainData, at: Vector2) -> void:
	if not data.ok():
		problems.append("movement: the brain's data did not read clean: %s" % str(data.errors))
	var body_lines := data.body_lines()
	top = BrainRules.top_speed_in(body_lines, speed_rating)
	tau = BrainRules.sprint_tau_in(body_lines, speed_rating)
	reaction_s = data.need("reaction_s")
	look_s = data.need("think_s")
	bend = data.need("bend_push_mps2")
	brake = data.need("braking_limit")
	if is_nan(top) or top <= 0.0 or is_nan(tau) or tau <= 0.0:
		problems.append("movement: no sourced top speed or sprint curve for Speed %s" % str(speed_rating))
	if is_nan(reaction_s) or is_nan(look_s) or look_s <= 0.0:
		problems.append("movement: no sourced reaction_s or think_s")
	if is_nan(bend) or bend <= 0.0 or is_nan(brake) or brake <= 0.0:
		problems.append("movement: no sourced bend_push_mps2 or braking_limit")
	_step_s = data.need("move_step_s")
	_reach = data.need("gather_reach")
	if is_nan(_step_s) or _step_s <= 0.0 or is_nan(_reach):
		problems.append("movement: no sourced move_step_s or gather_reach")
	_first_step = top * (1.0 - exp(-_step_s / tau))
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


## Head for `t`, which itself moves at `with`, changing by `change` m/s2, or stands still and is
## near enough within `within` m, going no more than `at_pace` there (see the class notes),
## re-reckoned with nothing new happening: no reaction (DIR-2026-12-11-REACT). With something he
## has yet to answer it is where that will have him going, when he does.
func set_target(t: Vector2, with := Vector2.ZERO, change := Vector2.ZERO, within := 0.0, at_pace := 0.0) -> void:
	if not _due.is_empty():
		_fill(_due[-1], t, with, change, within, at_pace)
		return
	target = t
	going = with
	changing = change
	near = within
	pace = at_pace


## Head for `t` because something new happened `since_s` seconds ago (a tap,
## kick, handball, touch, landing, gather, his job changing) and it changed
## where he is going: he answers it reaction_s after it happened. Until then he
## carries his line, or, when it happened before he had answered something
## older, runs on with his answer to that once its own time is up. What he would answer no sooner than
## this he never does. A target that does not change is no reaction, nor is one
## that leaves his run as it was (_keeps_run); a man
## standing still has no line to carry, nor has one only being jostled where he
## stands: going no faster than a man is after his first step from a
## standstill. Nothing reacts before it happens: a negative `since_s` counts as
## now. The rest is set_target's.
func react(t: Vector2, since_s: float, with := Vector2.ZERO, change := Vector2.ZERO, within := 0.0,
		at_pace := 0.0) -> void:
	var last: Answer = _due[-1] if not _due.is_empty() else null
	var same := t == (last.target if last != null else target) and with == (last.going if last != null else going)
	var left := reaction_s - maxf(since_s, 0.0)
	if same or vel.length() <= _first_step or left <= TIME_EPS:
		if not same:
			_due.clear()
			_holds = false
			_answered = 0.0
		set_target(t, with, change, within, at_pace)
		return
	if _keeps_run(t, with, change, within, at_pace):
		return
	if _due.is_empty():
		_holds = since_s <= _answered + TIME_EPS
	while not _due.is_empty() and _due[-1].left >= left:
		_due.pop_back()
	var a := Answer.new()
	a.left = left
	_fill(a, t, with, change, within, at_pace)
	_due.append(a)


## Heads him for `t` (set_target's five) and says so when that leaves his run as it was: going there he is,
## reaction_s after he sets off for it, within an arm's reach of where he would have been then anyway. A man after
## a ball that bounces on ahead of him has the same run to make whichever bounce he is running to; one that kicks
## off to the side turns him, and that he answers. False, with nothing changed, when it does change his run.
func _keeps_run(t: Vector2, with: Vector2, change: Vector2, within: float, at_pace: float) -> bool:
	var n := ceili((carry_left() + reaction_s) / _step_s - TIME_EPS)
	var on := ahead(n, _step_s)
	var was := [target, going, changing, near, pace]
	if not _due.is_empty():
		was = [_due[-1].target, _due[-1].going, _due[-1].changing, _due[-1].near, _due[-1].pace]
	set_target(t, with, change, within, at_pace)
	if ahead(n, _step_s).distance_to(on) <= _reach:
		return true
	set_target(was[0], was[1], was[2], was[3], was[4])
	return false


## Where an answer has him going (set_target's own five).
func _fill(a: Answer, t: Vector2, with: Vector2, change: Vector2, within: float, at_pace: float) -> void:
	a.target = t
	a.going = with
	a.changing = change
	a.near = within
	a.pace = at_pace


## Seconds until he has answered everything new to him (0 when he is not reacting).
func carry_left() -> float:
	return _due[-1].left if not _due.is_empty() else 0.0


## The ball is in his hands: whatever he makes of that he answers reaction_s from now, as with anything
## new. A man on a run that goes on past where he can be by then (off up the ground, he takes a tap or a
## handball as he goes) runs on until he does. For anybody else going to get it is done with, and so is
## what he had yet to answer about that: he carries his line.
func got_it() -> void:
	var a := Answer.new()
	a.left = reaction_s
	if _due.is_empty() and pos.distance_to(target) > top * reaction_s:
		_holds = false
		_fill(a, target, going, changing, near, pace)
	elif vel.length() > _first_step:
		_holds = true
		_fill(a, pos + vel * reaction_s, vel, Vector2.ZERO, 0.0, 0.0)
	else:
		_holds = false
		a = null
	_due.clear()
	if a != null:
		_due.append(a)


## Held in a tackle, or holding a man in one, he goes at `with`, the pace the two of them have
## together, and heads for where that has him pulled up: whatever he was doing, and had yet to
## answer, is done with.
func tied(with: Vector2) -> void:
	_due.clear()
	_holds = false
	_answered = INF
	set_velocity(with)
	set_target(pos + vel * vel.length() / (2.0 * brake))


## He pulls up in his line as quickly as a man does, `dt` s of it, wherever he was heading.
func pull_up(dt: float) -> void:
	if dt > 0.0 and problems.is_empty() and vel != Vector2.ZERO:
		_braking(vel.normalized(), vel.length(), dt)


## Set his velocity (a hand-over from elsewhere), cut to his own top speed. Stood
## still he has no line left to carry: a ruck who has come down is off at once,
## having seen the tap from the air.
func set_velocity(v: Vector2) -> void:
	vel = v.limit_length(top)
	if vel == Vector2.ZERO and not _due.is_empty():
		_answers(_due[-1])
		_due.clear()
		_holds = false
		_answered = 0.0


## How far from here he will be in `n` steps of `dt` s, going as he is with nothing new to him and
## nobody in his way.
func ahead(n: int, dt: float) -> Vector2:
	var was := [pos, vel, target, going, changing, near, pace, _holds, bends, brakes, _answered]
	var due := _due
	_due = []
	for a in due:
		var b := Answer.new()
		b.left = a.left
		_fill(b, a.target, a.going, a.changing, a.near, a.pace)
		_due.append(b)
	for k in n:
		step(dt)
	var off := pos - (was[0] as Vector2)
	pos = was[0]
	vel = was[1]
	target = was[2]
	going = was[3]
	changing = was[4]
	near = was[5]
	pace = was[6]
	_holds = was[7]
	bends = was[8]
	brakes = was[9]
	_answered = was[10]
	_due = due
	return off


## Move him `dt` seconds.
func step(dt: float) -> void:
	if dt <= 0.0 or not problems.is_empty():
		return
	vel = vel.limit_length(top)
	_answered += dt
	while not _due.is_empty():
		var used := minf(dt, _due[0].left)
		if _holds:
			pos += vel * used
			_place_on(used)
		elif used > 0.0:
			_run(used)
		for a in _due:
			a.left -= used
			var on := _gone_on(a.target, a.going, a.changing, used)
			a.target = on[0]
			a.going = on[1]
			a.changing = on[2]
		dt -= used
		if _due[0].left <= TIME_EPS:
			_answers(_due.pop_front())
			_holds = false
			_answered = dt
		if dt <= TIME_EPS:
			return
	_run(dt)


## He goes where that has him going.
func _answers(a: Answer) -> void:
	target = a.target
	going = a.going
	changing = a.changing
	near = a.near
	pace = a.pace


## On toward the place he heads for, `dt` s.
func _run(dt: float) -> void:
	if going != Vector2.ZERO:
		if is_inf(pace):
			_at_place(dt)
		else:
			_with_place(dt)
		_place_on(dt)
	else:
		_to_place(dt)


## On to a place that stands still, by the soonest way (turn_plan), pulling up in time for it.
func _to_place(dt: float) -> void:
	var to := target - pos
	var d := to.length()
	var s := vel.length()
	var run := _curve(s, dt)
	if s <= brake * dt and d <= run.x:
		pos = target
		vel = Vector2.ZERO
		return
	var most := _may_go(d, s, dt)
	var dir := to / d if d > 0.0 else vel / s
	if s > 0.0:
		var head := vel / s
		var turn := head.angle_to(dir)
		var limit := bend * dt / s
		if absf(turn) > limit:
			var way := turn_plan(s, head, to, near if d > near else 0.0, top, tau, bend, brake)[1]
			if most < s or (way >= 0.0 and way < 1.0):
				_braking(head, s, dt)
				return
			if way == 1.0:
				_bending(head, minf(s, run.y) if of_top < 1.0 else s, signf(turn) * limit, dt)
				return
			# Straight on: his line already takes him near enough.
			dir = head
	if most < run.y:
		run.y = maxf(most, s - brake * dt)
		run.x = (s + run.y) * 0.5 * dt
	if s > 0.0 and dir != vel / s:
		_push((dir * run.y - vel) / dt, s, dt)
		return
	if run.y < s:
		brakes += 1
	pos += dir * run.x
	vel = dir * run.y


## The fastest he may be going as this step ends, `d` m from the place now and going `s`: such
## that braking at the most he can has him down to `pace` when he is `near` it, and stood on it
## once he is. (s2 with s2 x s2 = pace x pace + 2 x brake x what is left after (s + s2) / 2 x dt.)
func _may_go(d: float, s: float, dt: float) -> float:
	var short := d > near
	if short and is_inf(pace):
		return INF
	var then := pace if short else 0.0
	var half := brake * dt * 0.5
	var left := (d - near if short else d) - s * dt * 0.5
	var most := maxf(sqrt(maxf(half * half + then * then + 2.0 * brake * left, 0.0)) - half, then)
	return most if short else minf(most, pace)


## How far he runs this step from `s` along his sprint curve, and his speed at its end:
## (metres, m/s).
func _curve(s: float, dt: float) -> Vector2:
	if of_top < 1.0:
		var most := top * of_top
		var left := exp(-dt / tau)
		return Vector2(most * dt + (s - most) * tau * (1.0 - left), most + (s - most) * left)
	if s >= top:
		return Vector2(top * dt, top)
	# The moment on his curve that speed belongs to, then dt further along it.
	var t0 := -tau * log(1.0 - s / top)
	var e0 := exp(-t0 / tau)
	var e1 := exp(-(t0 + dt) / tau)
	return Vector2(top * dt - top * tau * (e0 - e1), top * (1.0 - e1))


## The place he heads for goes on `dt` s.
func _place_on(dt: float) -> void:
	var on := _gone_on(target, going, changing, dt)
	target = on[0]
	going = on[1]
	changing = on[2]


## A place at `at`, moving at `with`, that changing by `change` as he saw it, `dt` s on: where it
## is, how it moves and how that changes then. One that is slowing comes to a stop; it does not
## turn round on the spot.
static func _gone_on(at: Vector2, with: Vector2, change: Vector2, dt: float) -> PackedVector2Array:
	var next := with + change * dt
	if change != Vector2.ZERO and next.dot(with) <= 0.0:
		next = Vector2.ZERO
		change = Vector2.ZERO
	return PackedVector2Array([at + (with + next) * 0.5 * dt, next, change])


## He goes with a place that moves. Its run comes first: he means to be going its way at its pace,
## turning and slowing as it does, by half way to his next look round, and what push that leaves
## him he closes the gap with, no faster than he can still pull up from level with it (v x v /
## (2 x push) + v x `lag` = gap). So a place that turns as hard as a man can he stays with and
## does not gain on; he never runs wide of it trying to. `lag`, four times what he changes his
## run in, is the least that has him join it without running past it and coming back.
func _with_place(dt: float) -> void:
	var by := look_s * 0.5
	var off := target - pos
	var gap := off.length()
	var spare := minf(bend, brake) - changing.length()
	var want := going
	if gap > 0.0 and spare > 0.0:
		var lag := spare * 4.0 * by
		want += off / gap * (sqrt(lag * lag + 2.0 * spare * gap) - lag)
	_push(changing + (want.limit_length(top) - vel) / by, vel.length(), dt)


## He goes at a man on the run and need not pull up when he gets there: flat out, across with him so
## he stays on the same bearing, and at him with all the pace that leaves (DIR-2026-12-22-RUN-WITH). While
## the man is coming at him his push goes to getting across with him first, and what is left of it to closing in.
## After a man going away from him his push goes to both at once: getting across first he would run square off the
## line between them while the man got away, and behind one who has bent away from him he would slow down to match
## him; he turns the pace he has round after him.
func _at_place(dt: float) -> void:
	var by := look_s * 0.5
	var off := target - pos
	var gap := off.length()
	if gap <= 0.0:
		_push((going - vel) / by, vel.length(), dt)
		return
	var line := off / gap
	var across := (going - line * going.dot(line)).limit_length(top)
	var side := (across - (vel - line * vel.dot(line))) / by
	var closing := (sqrt(maxf(top * top - across.length_squared(), 0.0)) - vel.dot(line)) / by
	if going.dot(line) < 0.0:
		var left := sqrt(maxf(bend * bend - side.length_squared(), 0.0))
		closing = clampf(closing, -left, left)
	_push(side + line * closing, vel.length(), dt)


## He pushes `by` (m/s2) this step, going `s`, as far as his body lets him: on along his line up
## his sprint curve, back no harder than he brakes, across it no harder than he bends, and all out
## of the one push: what goes into turning cannot go into speeding up or braking as well.
func _push(by: Vector2, s: float, dt: float) -> void:
	var most := _curve(s, dt).y
	if s <= 0.0:
		vel = by.limit_length(most / dt) * dt
		pos += vel * 0.5 * dt
		return
	var head := vel / s
	var fwd := (most - s) / dt
	var along := minf(by.dot(head), fwd)
	var side := head.cross(by)
	var used := Vector2(along / (fwd if along > 0.0 else brake), side / bend).length()
	if used > 1.0:
		along /= used
		side /= used
	var s2 := maxf(s + along * dt, 0.0)
	var turn := atan2(side * dt, s2)
	pos += head.rotated(turn * 0.5) * (s + s2) * 0.5 * dt
	vel = head.rotated(turn) * s2
	if used >= 1.0 and side != 0.0:
		bends += 1
	if s2 < s:
		brakes += 1


## He bends `rot` radians this step at the limit, holding his speed `s`.
func _bending(head: Vector2, s: float, rot: float, dt: float) -> void:
	pos += head.rotated(rot * 0.5) * s * dt
	vel = head.rotated(rot) * s
	bends += 1


## He brakes in his line this step, from `s`, to a stop at the most.
func _braking(head: Vector2, s: float, dt: float) -> void:
	var s2 := s - brake * dt
	if s2 <= 0.0:
		pos += head * s * s / (2.0 * brake)
		vel = Vector2.ZERO
	else:
		pos += head * (s + s2) * 0.5 * dt
		vel = head * s2
	brakes += 1


## How a man going `s` m/s along `head` (a unit vector) gets within `within` m of the place `off`
## from him, counting his turn (DIR-2026-12-22-TURN): straight on when his line already takes
## him that near it; else braking first in his line, at `brake` m/s2, to each share of his speed
## in BRAKE_TO (1: not at all), then bending at once at the limit `bend` m/s2 holding that speed
## until he faces it (from a stop, any way at once), then running on along his sprint curve
## (`top`, `tau`). Whichever is soonest: [seconds, the share he brakes to (-1 straight on),
## seconds turning, where the turn ends from him (x, y), his speed then]. INF seconds when no way
## gets him there sooner than `before`.
static func turn_plan(s: float, head: Vector2, off: Vector2, within: float, top: float, tau: float,
		bend: float, brake: float, before := INF) -> PackedFloat64Array:
	var far := off.length()
	if far <= within:
		return PackedFloat64Array([0.0, -1.0, 0.0, 0.0, 0.0, s])
	if s <= 0.0:
		return PackedFloat64Array([secs_on(0.0, far - within, top, tau), 0.0, 0.0, 0.0, 0.0, 0.0])
	var x := head.dot(off)
	var side := head.cross(off)
	var y := absf(side)
	var left := Vector2(-head.y, head.x) * (-1.0 if side < 0.0 else 1.0)
	var found := false
	var best := before
	var to := 1.0
	var turning := 0.0
	var ends := Vector2.ZERO
	var then := s
	if y <= within and x > 0.0:
		var t := secs_on(s, maxf(x - sqrt(within * within - y * y), 0.0), top, tau)
		if t < best:
			found = true
			best = t
			to = -1.0
	for share in BRAKE_TO:
		var u: float = s * float(share)
		var slide := (s * s - u * u) / (2.0 * brake)
		var braking := (s - u) / brake
		# Later than the best so far even running straight at it once he has braked: no need to
		# work out his bend.
		if covers_on(u, best - braking, top, tau) + within <= Vector2(x - slide, y).length():
			continue
		var arc := _arc(u, x - slide, y, bend)
		if is_inf(arc.x):
			continue
		var turns := braking + arc.x
		var t := turns + secs_on(u, maxf(arc.y - within, 0.0), top, tau)
		if t < best:
			found = true
			best = t
			to = float(share)
			turning = turns
			ends = head * (slide + arc.z) + left * arc.w
			then = u
	return PackedFloat64Array([best if found else INF, to, turning, ends.x, ends.y, then])


## Where a man is from where he was, `t` s into the turn of `plan` (turn_plan's, which he began
## going `s` m/s along `head`): braking in his line, then round his bend.
static func turning_at(s: float, head: Vector2, plan: PackedFloat64Array, t: float, bend: float, brake: float) -> Vector2:
	var u := plan[5]
	var braking := (s - u) / brake
	if t <= braking:
		return head * (s * t - 0.5 * brake * t * t)
	var ends := Vector2(plan[3], plan[4])
	if u <= 0.0:
		return ends
	var r := u * u / bend
	var round := bend / u * (t - braking)
	var left := Vector2(-head.y, head.x) * (-1.0 if head.cross(ends) < 0.0 else 1.0)
	return head * ((s * s - u * u) / (2.0 * brake) + r * sin(round)) + left * (r * (1.0 - cos(round)))


## Whether a man going `s` along `head` can be within `within` m of `off` from him in `by` s, going
## no more than `at_pace` there, counting his turn (turn_plan's ways, the first that does).
static func can_reach(s: float, head: Vector2, off: Vector2, within: float, by: float, top: float,
		tau: float, bend: float, brake: float, at_pace := INF) -> bool:
	var far := off.length()
	# Going too quick to take it there, he has to be down to that first, and there as he is.
	if s > at_pace and (s - at_pace) / brake > by:
		return false
	if far <= within and (s <= at_pace or (head * _brakes_in(s, at_pace, brake)).distance_to(off) <= within):
		return true
	if s <= 0.0:
		return covers_on(0.0, by - slows(0.0, by, at_pace, top, tau, brake), top, tau) >= far - within
	var x := head.dot(off)
	var y := absf(head.cross(off))
	if y <= within and x > 0.0:
		var edge := sqrt(within * within - y * y)
		if _brakes_in(s, at_pace, brake) <= x + edge \
				and covers_on(s, by - slows(s, by, at_pace, top, tau, brake), top, tau) >= x - edge:
			return true
	for share in BRAKE_TO:
		var u: float = s * float(share)
		var turning := (s - u) / brake
		var ahead := x - (s * s - u * u) / (2.0 * brake)
		if turning > by or covers_on(u, by - turning, top, tau) + within < Vector2(ahead, y).length():
			continue
		var arc := _arc(u, ahead, y, bend)
		turning += arc.x
		if turning > by:
			continue
		var on := by - turning
		if (u > at_pace and (u - at_pace) / brake > on) or _brakes_in(u, at_pace, brake) > arc.y + within:
			continue
		if covers_on(u, on - slows(u, on, at_pace, top, tau, brake), top, tau) >= arc.y - within:
			return true
	return false


## How far he runs on while he brakes from `s` m/s down to `at_pace`.
static func _brakes_in(s: float, at_pace: float, brake: float) -> float:
	return (s * s - at_pace * at_pace) / (2.0 * brake) if s > at_pace else 0.0


## The time it costs a man who sets off at `s` m/s and runs for `t` s to be down to `at_pace` by
## the end of it, braking at the most he can: what he covers slowing from v he would have covered
## (v - pace) x (v - pace) / (2 x brake x v) sooner at v.
static func slows(s: float, t: float, at_pace: float, top: float, tau: float, brake: float) -> float:
	if is_inf(at_pace):
		return 0.0
	var v := top - (top - minf(s, top)) * exp(-maxf(t, 0.0) / tau)
	return (v - at_pace) * (v - at_pace) / (2.0 * brake * v) if v > at_pace else 0.0


## How far a man going `s` along `head` would still be from getting within `within` m of `off`
## after `by` s, counting his turn: the least over turn_plan's ways, one still turning by then
## with the rest of his turn to run as well.
static func short_of(s: float, head: Vector2, off: Vector2, within: float, by: float, top: float,
		tau: float, bend: float, brake: float) -> float:
	var far := off.length()
	if s <= 0.0:
		return far - within - covers_on(0.0, by, top, tau)
	var x := head.dot(off)
	var y := absf(head.cross(off))
	var least := INF
	if y <= within and x > 0.0:
		least = x - sqrt(within * within - y * y) - covers_on(s, by, top, tau)
	for share in BRAKE_TO:
		var u: float = s * float(share)
		var arc := _arc(u, x - (s * s - u * u) / (2.0 * brake), y, bend)
		if is_inf(arc.x):
			continue
		var on := by - (s - u) / brake - arc.x
		least = minf(least, arc.y - within - (covers_on(u, on, top, tau) if on > 0.0 else u * on))
	return least


## The bend at speed `u` to a place `x` ahead and `y` (0 or more) to the side of him: (seconds
## bending, metres on from where it ends, how far ahead and to the side the bend ends). INF
## seconds when it is inside his tightest bend, so he cannot bend to it at that speed. From a
## stop he turns at once.
static func _arc(u: float, x: float, y: float, bend: float) -> Vector4:
	if u <= 0.0:
		return Vector4(0.0, Vector2(x, y).length(), 0.0, 0.0)
	var r := u * u / bend
	if x * x + y * y < 2.0 * y * r:
		return Vector4(INF, INF, 0.0, 0.0)
	var wy := y - r
	var l := sqrt(maxf(x * x + wy * wy - r * r, 0.0))
	var psi := atan2(wy, x) - atan2(l, r)
	var phi := fposmod(psi + PI * 0.5, TAU)
	if phi > TAU - 1e-9:
		phi = 0.0
	return Vector4(phi * r / u, l, r * cos(psi), r + r * sin(psi))


## How far a man runs in `t` s from `s` m/s on the sprint curve (`top`, `tau`).
static func covers_on(s: float, t: float, top: float, tau: float) -> float:
	if t <= 0.0:
		return 0.0
	var left := 1.0 - minf(s / top, 1.0)
	return top * t - top * tau * left * (1.0 - exp(-t / tau))


## How long a man takes to run `far` m from `s` m/s on the sprint curve (`top`, `tau`): Newton's
## method from the far side, where the curve's bend has it close in a few steps.
static func secs_on(s: float, far: float, top: float, tau: float) -> float:
	if far <= 0.0:
		return 0.0
	var left := 1.0 - minf(s / top, 1.0)
	var t := far / top + tau * left
	for n in 8:
		var e := exp(-t / tau)
		var off := (top * t - top * tau * left * (1.0 - e) - far) / (top * (1.0 - left * e))
		t -= off
		if absf(off) < 1e-7:
			break
	return t
