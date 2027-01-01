class_name BrainView
extends RefCounted
## What one man's mind sees when he thinks (footballing-brain N3 step B, TODO
## row 232): the world as it stood at the start of the step, and nothing that
## leads back into it. One per thinking man per step, so what one mind does to
## its own view never reaches the next man's or the world.
##
## Holds no object: the men's places and speeds are this view's own copies, the
## ball is its numbers, the roster is 36 read-only entries {id, side, slot,
## number, name, club, hand, speed, strength, pressure, vision, handballing, kicking,
## contested_marking, one_on_one, reading_play, contested_ball} (the ratings: every man knows who is
## quick, strong, hard on the man with it, good by hand and foot, good in the air, hard to beat there
## and good at reading the play), and the news is read-only. Man i is the world's man i: home 0-17,
## away 18-35, each side in the team screen's slot order.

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
## In the air off a bounce: like one on the grass, he has to meet it no harder than he can take
## clean (BrainBall.can_take).
var ball_bounced := false
## A ball just out of a man's hands (BrainWorld._take), as every man sees it go: when it left
## them (-1 for none since the last gather), the man a handball or a knock on is meant for (-1 for a spill),
## whether it has gone astray to the man on him, and the tackler whose man got it away.
var ball_out_t := -1.0
var ball_meant_for := -1
var ball_astray := false
var ball_let_go_by := -1
## The man who knocked it on and has it still within his reach, -1 for none: he cannot take it until it is out of it.
var ball_off_hand := -1
## A kick in the air that has met neither a hand nor the grass, in a world that plays on past one (BrainWorld.past_kick): who
## kicked it (-1 for no such kick), the man it is for (-1 for nobody), and how hard the air holds it back.
var kick_by := -1
var kick_to := -1
var kick_air := 0.0
## How far the man with the ball has run since he got it or it last touched the grass, in m, and,
## while he has it out of his hands in a running bounce, when it will be back in them (-1 while
## it is in them): everybody sees both.
var ball_ran := 0.0
var ball_back_t := -1.0
## What has happened since this man last thought (all of it at his first
## think), oldest first: read-only {t, kind, i}, i the man who did it or -1. A
## mind whose new target answers one of these gives its t back as react_at.
var news: Array = []

var _pos := PackedVector2Array()
var _vel := PackedVector2Array()


func _init(at_t: float, at_steps: int, men: Array, places: PackedVector2Array, speeds: PackedVector2Array,
		at_ball: Vector3, ball_speed: Vector3, mode: int, holder: int, new_to_him: Array) -> void:
	t = at_t
	steps = at_steps
	roster = men
	_pos = places
	_vel = speeds
	ball_pos = at_ball
	ball_vel = ball_speed
	ball_mode = mode
	ball_holder = holder
	news = new_to_him


## Where man `i` stands, in metres.
func pos_of(i: int) -> Vector2:
	return _pos[i]


## Man `i`'s velocity, in m/s.
func vel_of(i: int) -> Vector2:
	return _vel[i]
