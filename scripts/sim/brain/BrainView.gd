class_name BrainView
extends RefCounted
## What one man's mind sees when he thinks (footballing-brain N3 step B, TODO
## row 232): the world as it stood at the start of the step, and nothing that
## leads back into it. One per thinking man per step, so what one mind does to
## its own view never reaches the next man's or the world.
##
## Holds no object: the men's places and speeds are this view's own copies, the
## ball is its numbers, and the roster is 36 read-only entries {id, side, slot,
## number, name, club, hand}. Man i is the world's man i: home 0-17, away 18-35,
## each side in the team screen's slot order.

## The clock in seconds, and the step it is the start of.
var t := 0.0
var steps := 0
## The 36 men, read-only; side 1 is home, kicking to +x.
var roster: Array = []
var ball_pos := Vector3.ZERO
var ball_vel := Vector3.ZERO
## BrainBall.Mode, and the man holding it (HELD) or -1.
var ball_mode := 0
var ball_holder := -1

var _pos := PackedVector2Array()
var _vel := PackedVector2Array()


func _init(at_t: float, at_steps: int, men: Array, places: PackedVector2Array, speeds: PackedVector2Array,
		at_ball: Vector3, ball_speed: Vector3, mode: int, holder: int) -> void:
	t = at_t
	steps = at_steps
	roster = men
	_pos = places
	_vel = speeds
	ball_pos = at_ball
	ball_vel = ball_speed
	ball_mode = mode
	ball_holder = holder


## Where man `i` stands, in metres.
func pos_of(i: int) -> Vector2:
	return _pos[i]


## Man `i`'s velocity, in m/s.
func vel_of(i: int) -> Vector2:
	return _vel[i]
