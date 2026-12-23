class_name BrainBodies
extends RefCounted
## Solid bodies (footballing-brain N3, TODO row 232): two men cannot stand in
## the same place. One per world, no statics, no dice.
##
## Ruled (DIR-2026-12-13-SOLID, "A. Solid bodies (Recommended)"): two men stop
## at shoulder width, their middles 0.44 m apart (body.json radius_m, GRYKO18,
## the width the rucks already use); a man running past slides around.
## Who gives way (DIR-2026-12-21-STRENGTH, "whatever the standard is for contact sports
## game", and "good." to the reading below): the stronger gives less, as a physics
## engine parts two bodies by their weights (M-PART-MASS), with each man's Strength,
## as it counts now, in place of his weight. Each gives the other man's share of the
## two Strengths: Tom Walsh (71) against Lachie Neale (90) gives 90/161, 56 in 100, of
## the way, and Neale 44. With no Strengths given, each gives half.
##
## How one step is settled, once every man has run it: the two men deepest inside
## one another are parted first, along the line between them, each his share, and so
## on until nobody is inside anybody. Nobody is listed first in this, so no side and
## no position gains. Two men who ran through each other inside one step are put
## back the way they came.
##
## Stand-ins, not his words:
## - what meeting does to their speed: each gives up the share of what they met at
##   that he gives of the parting, along the line between them, and keeps all of his
##   own across it, which is what takes a man running past round the other's shoulder;
## - two partings exactly as deep as each other: the pair nearer one end of the
##   ground goes first. Two men on the very same point part along the ground, the
##   lower number toward that end (no setup allows it, so it never arises);
## - no man is moved further in a step than his own top speed would carry him, so
##   a slow man shoved from behind holds the quicker one up;
## - a man `fixed` this step (a ruck the ruck contest is moving) gives nothing, and
##   whoever runs into him gives it all;
## - nobody steps round anybody here: that is the men's own doing (BrainPlayer._go_round,
##   gap S-avoidance). A man who does not, his eyes on a loose ball, is hardly held up
##   at the point of another's shoulder, but running almost dead straight at a man in
##   his way he leans on him first: up to half a second at a run, longer when he has
##   only just set off, and longer again when that man keeps getting in front of him.

## A millimetre, the closest two middles are settled to, and the partings tried
## in one step before the rest waits for the next. Settings of the arithmetic, not
## football.
const CLOSE_M := 0.001
const ROUNDS := 200

## How near two middles may come, in m; NAN when no line says.
var wide := NAN
## Why bodies cannot be solid (no sourced width), [] when they can.
var problems: Array = []
## Pairs of men found inside one another, over every step so far, and pairs
## still so when a step's partings ran out (0 when every step settled).
var meetings := 0
var left_inside := 0

## The men from one end of the ground to the other, as they last stood: kept
## from step to step because it hardly changes, so finding who is near whom is
## a glance along the line and not 630 pairs.
var _line := PackedInt32Array()


func _init(data: BrainData) -> void:
	var half := data.need("radius_m")
	if is_nan(half) or half <= 0.0:
		problems.append("bodies: no sourced radius_m")
		return
	wide = 2.0 * half


## Part `moves` (each man's BrainMovement, his step of `dt` seconds run from
## `from`) wherever two are inside one another. The men numbered in `fixed` are
## not moved. `strong` holds each man's Strength as it counts now ([] for half each).
func part(moves: Array, from: PackedVector2Array, dt: float, fixed: Array = [],
		strong := PackedFloat64Array()) -> void:
	if not problems.is_empty():
		return
	var at := PackedVector2Array()
	at.resize(moves.size())
	for i in moves.size():
		at[i] = (moves[i] as BrainMovement).pos
	var pairs := _near(at)
	if pairs.is_empty():
		return
	# A parting can push a man into a third, so every pair one step could bring
	# together is looked at each time, not only those already touching.
	var met := {}
	for n in ROUNDS:
		var worst := CLOSE_M
		var a := -1
		var b := -1
		var on := Vector2.ZERO
		for k in range(0, pairs.size(), 2):
			var i := pairs[k]
			var j := pairs[k + 1]
			if fixed.has(i) and fixed.has(j):
				continue
			var between := at[j] - at[i]
			var way := between.normalized()
			var began := from[j] - from[i]
			if between.dot(began) <= 0.0:
				way = began.normalized() if began != Vector2.ZERO else Vector2.RIGHT
			var inside := wide - between.dot(way)
			if inside > worst and between.length() < wide:
				worst = inside
				a = i
				b = j
				on = way
		if a < 0:
			break
		met[a * moves.size() + b] = true
		var ma: BrainMovement = moves[a]
		var mb: BrainMovement = moves[b]
		var give_a := 0.0 if fixed.has(a) else (1.0 if fixed.has(b) else _share(strong, a, b))
		var give_b := 1.0 - give_a
		if give_a > 0.0:
			at[a] = from[a] + (at[a] - on * worst * give_a - from[a]).limit_length(ma.top * dt)
		if give_b > 0.0:
			at[b] = from[b] + (at[b] + on * worst * give_b - from[b]).limit_length(mb.top * dt)
		var closing := (ma.vel - mb.vel).dot(on)
		if closing > 0.0:
			if give_a > 0.0:
				ma.set_velocity(ma.vel - on * closing * give_a)
			if give_b > 0.0:
				mb.set_velocity(mb.vel + on * closing * give_b)
		if n == ROUNDS - 1:
			left_inside += 1
	if met.is_empty():
		return
	meetings += met.size()
	for i in moves.size():
		if not fixed.has(i):
			(moves[i] as BrainMovement).pos = at[i]


## How much of a parting man `a` gives against man `b`: `b`'s share of their two
## Strengths in `strong`, a half each when either is not known.
static func _share(strong: PackedFloat64Array, a: int, b: int) -> float:
	if strong.size() <= maxi(a, b):
		return 0.5
	var sa := strong[a]
	var sb := strong[b]
	if not (sa > 0.0) or not (sb > 0.0) or not is_finite(sa + sb):
		return 0.5
	return sb / (sa + sb)


## The pairs near enough for this step's partings to bring them together, as
## i, j, i, j ..., the lower number first; [] when no two men are inside one
## another now.
func _near(at: PackedVector2Array) -> PackedInt32Array:
	if _line.size() != at.size():
		_line = PackedInt32Array(range(at.size()))
	for k in range(1, _line.size()):
		var who := _line[k]
		var x := at[who].x
		var m := k - 1
		while m >= 0 and at[_line[m]].x > x:
			_line[m + 1] = _line[m]
			m -= 1
		_line[m + 1] = who
	var out := PackedInt32Array()
	var touching := false
	var look := 2.0 * wide
	for k in _line.size():
		var i := _line[k]
		var p := at[i]
		for m in range(k + 1, _line.size()):
			var j := _line[m]
			var q := at[j]
			if q.x - p.x >= look:
				break
			if absf(q.y - p.y) >= look:
				continue
			out.append(mini(i, j))
			out.append(maxi(i, j))
			touching = touching or p.distance_squared_to(q) < wide * wide
	return out if touching else PackedInt32Array()
