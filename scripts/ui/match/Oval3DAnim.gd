class_name Oval3DAnim
extends RefCounted
## The 3D oval's animation controller (row 198, owned by the animation session; Oval3D.gd only
## calls frame(), step() and event()). Picks each player's clip, facing and rate from his token
## and the ball, and advances his AnimationPlayer by dt: jog / idle / carry, and the two-man
## tackle clips (row 197).

## The run loop's own pace (m/s at rate 1) is measured off the loop itself, from how fast its
## planted foot travels back under the hips (loop_speed): each body's loop has its own stride
## (the MetaHuman's covers 5.40 m/s, the old body's 5.73), and a guessed constant skated them.
const JOG_SPEED := Oval3D.LOOP_SPEED   # used only when a loop has no foot on the ground to read
## Everything below is in drawn metres a second: how fast his node really moves across the
## turf this frame (the director's tokens run on their own clock, MatchDirector.TEMPO times
## slower than the picture, so a token's vel is not the pace the legs must match).
const RUN_FROM := 2.0          # m/s drawn: slower than this he stands (and shuffles his feet)
## The slowest the run loop plays.
const RATE_MIN := 0.38         # the slowest the run loop plays, a jog a little under RUN_FROM
## The fastest. The picture runs MatchDirector.TEMPO times the movement clock (rule 2.49), so a
## man at a real 9 m/s is drawn at about 15: the loop plays fast enough to keep its feet under
## him, as footage played fast does, up to this; past it the planted feet hold the difference.
const RATE_MAX := 3.4
## Seconds the drawn pace is smoothed over.
const PACE_FOLLOW := 0.08      # s: the drawn pace is smoothed over about this long
## A drawn move faster than this (m/s) is a re-placement, not running.
const JUMP := 20.0             # m/s: a drawn move faster than this is a re-placement, not running
const PUT := 30.0              # m/s: nobody is drawn this fast (a sprint out of a kick reaches 22): he was put there, and his feet with him
## Seconds he must stay slow before he stands; a shorter check is part of the run.
const STOP_HOLD := 0.2         # s: he must be that slow this long to stand; a shorter check is part of the run
## A man closing on the ball carrier who slows as he gets there is setting himself for the
## tackle, not stopping: he keeps running this much longer (the take starts well inside it).
## Director 2026-11-22: "the tackler is standing by idly waiting for the tackle".
const CLOSE_IN := 6.0          # m from the carrier
## Seconds a tackler closing within CLOSE_IN keeps running as he slows.
const CLOSE_HOLD := 0.6        # s
## The fastest he turns (rad/s), a footballer's pivot.
const TURN := 9.0              # rad/s (about 520 degrees): the fastest he turns, a footballer's pivot
## Running, he changes direction off a planted foot: the body swings round quickly while a foot
## is held on the turf (_plant keeps that foot where and how it landed) and hardly at all in the
## air between strides, so a cut reads as plant-and-go, not a spin on the spot.
const TURN_PLANTED := 24.0     # rad/s with a foot held down
## How fast he turns (rad/s) with both feet off the turf.
const TURN_AIR := 12.0          # rad/s with both feet off the turf
## The slow gaits (Oval3D.MOBILITY_GLB, motion capture). Below the run a man off the ball walks,
## not a slow-motion jog (the run loop played at a third of its pace, about a quarter of every
## match measured 2026-11-27, tools/visual/measure_oval3d_gaits.gd). Moving away from the ball or
## across it at a walking or jogging pace, he keeps facing it: a backpedal or a side-step, the
## body turned so the clip's own direction of travel is exactly his, the head on the ball.
## Faster than a gait's top he turns and runs. Paces are drawn m/s (the picture's), as RUN_FROM.
const GAITS := ClipLimits.GAITS
## Slower than this (drawn m/s) he stands.
const WALK_FROM := 0.6         # m/s drawn: slower than this he stands (and shuffles his feet)
## The walk's top pace.
const WALK_TO := 2.0           # the walk's top (RUN_FROM: the run takes over)
## The sprint (Oval3D.SPRINT_GLB, the bought pack's). A man running hard runs a
## blend of it and the run loop, in step (the same point of the stride), the sprint's share 0 up to
## FAST_FROM and all of it from FAST_FULL: he leans in and drives his arms as he speeds up, instead
## of the run loop played two or three times over (about half of every match is run at over half a
## man's top speed, the loop at rate 2 to 3.3, measured 2026-11-27). A blend, not a change of clip:
## changing clips at a pace men pass through slides the planted feet (measured 2026-11-27).
const FAST := "sprint"
## The same with the ball in his hands (Oval3D.CARRY_GLB): the carrier runs on the legs everyone runs on.
const CARRY_FAST := "carry_fast"
const FAST_FROM := 8.0         # m/s drawn
const FAST_FULL := 12.0
const FAST_STEPS := 4          # the blend's stride is measured at shares 0, 1/4 ... 1
## Walking backwards up to this pace, then the backpedal.
const BACKSTEP_TO := 1.4       # walking backwards up to this, then the backpedal
## The backpedal's top pace; faster, he turns and runs.
const BACK_TO := 2.6           # the backpedal's top; faster, he turns and runs
## Side-stepping up to this pace, then the side-run. At their own rate the step covers 1.0 m/s to his left and 1.2 to his
## right, the side-run 3.2 and 3.4: changed over here, neither plays more than about twice or half as fast as it was moved.
const SHUFFLE_TO := 1.8        # side-stepping up to this, then the side-run
## The side-run's top pace.
const SIDE_TO := 3.2           # the side-run's top
## Moving this far off the ball's way, he goes backwards.
const BACK_FROM := deg_to_rad(125.0)   # moving this far off the ball's way: backwards
## Moving this far off the ball's way, he goes side-on.
const SIDE_FROM := deg_to_rad(60.0)    # this far: side-on
## A gait is kept until its pace edge is passed by this share, so it never flickers.
const GAIT_STAY := 0.1         # a gait is kept until its edge is passed by this share (no flicker)
## The same for an angle edge.
const GAIT_TURN := deg_to_rad(20.0)    # and an angle edge by this
## The least time (s) he keeps going one way (forward, back or to a side) before changing to another.
const GAIT_HOLD := 0.6         # s: the least he keeps going one way (GAIT_WAY) before changing to another
## The way each gait carries him, against the way he faces, as a turn of his yaw (+ to his left).
const GAIT_WAY := {"walk": 0.0, "backstep": PI, "backpedal": PI, "shuffle_l": PI / 2.0,
		"shuffle_r": -PI / 2.0, "side_run_l": PI / 2.0, "side_run_r": -PI / 2.0}
## Eyes on the ball (plan §2.6): the neck takes part of the turn and the head the rest, inside a
## real person's range (about 80 degrees each way, 35 up or down), so nobody turns like an owl.
## The carrier looks where he runs, not at the ball in his hands.
const LOOK := [["neck_01", 35.0, 20.0, 0.5], ["head", 45.0, 25.0, 1.0]]  # bone, yaw, pitch, influence
## How fast (1/s) the eyes catch a moving ball.
const LOOK_FOLLOW := 8.0       # 1/s: how fast the eyes catch a moving ball
## s: how long his head takes to turn to the ball, or back to where his clip has it. Switched on and off in
## one frame, it jerked round as every kick began.
const LOOK_EASE := 0.25
## A man lying in a take is all of him on the turf, not only his hips: these bones, where
## they are near the ground, are handed to the director so runners keep off him
## (MatchDirector.lying_spots, MatchMotion.keep_off).
const BODY_BONES := ["pelvis", "head", "hand_l", "hand_r", "calf_l", "calf_r", "foot_l", "foot_r"]
## The fastest (m/s) he is drawn stepping round a man lying down.
const SIDESTEP := 6.0           # m/s: the fastest he is drawn stepping round a man lying down
## A body bone lower than this (m) is lying on the turf.
const LIE_HIGH := 0.7          # m: a bone lower than this is lying on the turf
## The ball's radius (m): the lowest the eyes look.
const BALL_R := 0.09          # m: the ball on the turf (Oval3D.BALL_R)

## Tackles (row 197). Each pair is one motion-capture take of two men, tackler and tacklee,
## sharing an origin, a clock and a length (tackle_pairs.json: contact_s is where the arms
## meet). Both men join the take at the point of its run-in where its tackler is as far from
## its tacklee as ours is (at least LEAD before the contact), the tacklee anchored where he
## stands, the take turned about him so its tackler comes from where ours is.
const PAIRS := "res://assets/oval3d/tackle_pairs.json"
## The run-in starts at least this long (clip s) before the contact.
const LEAD := 0.3              # clip s: the run-in starts at least this long before the contact
## m: how much further out than a take's own run-in its clip may start.
const RUN_IN_SLACK := 3.0
## The most of a take (s) a chase-down plays before its contact.
const CHASE_LEAD := 0.12       # s: the most of a take a chase-down plays before its contact
## The takes were captured standing: their tacklee waits for the hit and their tackler walks in.
## Joined by a man running flat out, the take stopped him dead (a 15 m/s carrier stood still for
## the 0.4 s before the arms met). A chase-down joins the take at the hit instead, and both men
## carry the carrier's run into the fall: the whole take slides along his line, its speed dying
## away over SLIDE_T (bodies driven to the turf, as a run-down tackle looks on the broadcast).
const SLIDE_T := 0.8           # s: the run-down's momentum spent
## The most of the carrier's drawn pace (m/s) carried into a run-down.
const SLIDE_MAX := 16.0        # m/s: the most of the carrier's drawn pace carried into it
## The least run-in, when the tackle comes without warning.
const LEAD_MIN := 0.12         # the least run-in, when the tackle comes without warning
## The fastest the run-in plays to fit a short warning.
const LEAD_RATE := 1.5         # fastest the run-in plays to fit a short warning
## The slowest the run-in plays while the contact is still to come.
const SLOW := 0.6              # slowest it plays while the contact is still to come
## The fastest the run-in plays when the contact has come first.
const CATCH_UP := 2.0          # fastest it plays when the contact has come first
## How fast the get-up plays once the play has moved on.
const HURRY := 2.0             # how fast the get-up plays once the play has moved on
## Clip s from the arms meeting to the take's up_s: a tackled man is back on his feet 1.5 s
## after the tackle (director, 2026-11-17: "1.5 would probably be the sweet spot"), so the
## clip's own 2.7-3.1 s from contact to standing plays faster to fit (MatchDirector.TAKE_UP
## lets him move from then). A take may have a time of its own, its "up_in" in tackle_pairs.json: the filmed
## chase-down has 2.0 s, the pace the match plays everything at (director, 2026-12-23: "2.0 s").
const UP_IN := 1.5
## The least time (s) the get-up is ever squeezed into.
const UP_LATE := 0.25           # s: the get-up never squeezed into less than this
## The pair is slid, as one, toward where the director has the two men: the clip's own
## travel (a fall carried on, a get-up stepping off) left the picture metres off the play
## (3D bug bash, 2026-11-23: 5-10 m). It follows over about FOLLOW_S, never faster than SLIDE.
## It turns, too, about the middle of the two, so the line from tackler to tackled runs the
## way the director has it (TURN_S, never faster than SWING).
const FOLLOW_S := 0.05
## The fastest (m/s) the pair slides toward the director's spot while on their feet.
const SLIDE := 12.0            # m/s, on their feet (the run-in, the standing tail)
## Seconds over which the pair turns to the director's line.
const TURN_S := 0.12
## The fastest (rad/s) the pair turns while on their feet.
const SWING := 2.0             # rad/s, on their feet
## Down on the turf, between the contact and up_s, a slide reads as skating: it creeps.
const SLIDE_DOWN := 3.0        # m/s
## The fastest (rad/s) the pair turns while down on the turf.
const SWING_DOWN := 1.2        # rad/s
## A take read off footage (tools/oval3d/film_tackle.py) is a real tackle at a run: both men's run-in, the fall and
## the slide are the film's own, so nothing is laid over them. One marked "when" in PAIRS plays for that tackle and
## no other: "run_down_spill" is a chase-down that knocks the ball loose (director 23 Dec 2026: "Approved for the
## game"). It starts where the carrier has as far to go as he runs in it, with the tackler no more than FILM_GAP
## off his back, and it leads the two of them from there (MatchDirector.lead_run_down): the ball comes out as his
## hands are knocked off it. It starts at the pace they run at and eases to the pace the rest plays at.
const FILM_GAP := 2.7          # m
## The slowest (m/s, drawn) the carrier runs into one: from a jog or a stand he is tackled by the older takes.
const FILM_PACE := 6.0
## The latest (clip s before the ball comes out) it is joined: the reach for him is always seen.
const FILM_LATEST := 0.6
## Clip s it waits past its start for the men to have the same foot down as in it.
const FILM_STEP := 0.3
## The fastest its run-in plays.
const FILM_RATE := 2.4
## Joining it, a man keeps the speed and the way he was going, and comes onto the film's over this long (s). Without it
## the tackler's run across stopped dead in one picture, and the carrier went from 11 to 8 m/s (measured 23 Dec 2026).
const FILM_EASE := 0.4
## The filmed ball of those takes: against the hand that holds it, key by key, until it is knocked out ("out_s"), and
## where, how fast and turning how it comes out (film_tackle.py: BALL).
const TACKLE_BALL := "res://assets/oval3d/tackle_ball.json"
## This much clip time short of up_s he is standing enough to go.
const UP_EARLY := 0.6           # clip s: this short of up_s he is standing enough to go
## Seconds in which a man the director has running again is up and away.
const GO_IN := 0.3             # s
## His token this far (m) from where he is drawn means the play has moved on.
const FAR := 5.0               # m: his token this far from him = the play has moved on
## How much earlier (s) than its usual lead a slowing tackler's take may start.
const CLOSE_EARLY := 0.8       # s: a slowing tackler's take may start this much before its usual lead
## His token moving this fast (m/s) means the play wants him.
const MOVE_OFF := 0.3          # m/s: his token moving this fast = the play wants him (a take ends at up_s)
## Seconds of a scoop's clip past the touch before a ball off his hands ends it.
const KNOCK_UP := 0.2           # s of a scoop's clip past the touch before a ball off his hands ends it
## How far off him (m) that ball has to be by then.
const KNOCK_OFF := 1.0          # m: how far off him that ball has to be by then
## Seconds the pose he was in eases into a clip, and a clip out.
const BLEND := 0.2             # s: the pose he was in eases into the clip (and the clip out)
## s into the run with the ball where it is square in front of him: how a man who gathers it in a turn
## holds it until he runs (_arms_on_ball).
const CARRY_SET := 0.03
## The slowest (m/s) he runs back to his spot after a tackle.
const GAP_CLOSE := 4.0         # m/s: after a tackle he runs back to his spot, at least this fast
## The fastest (m/s) he runs back.
const GAP_MAX := 9.0           # m/s: and at most this fast
## How hard (1/s) he is drawn back to his spot out of the turn take (TURN_CLIP): from the pace the take has him
## at, with no kick, most of the way in a third of a second. At GAP_CLOSE it pulled him back at 4 m/s in one frame.
const DRIFT := 9.0
## Seconds he takes to make up the ground his clip left him off his spot, out of a kick, handball, mark or
## scoop. At GAP_CLOSE a few centimetres of it threw him forward 4 m/s faster for two frames.
const GAP_EASE := 0.4
## m: up out of a tackle he sets off with his start while still this near his spot. Held back for the last few
## centimetres he shuffled for one picture first, and his hips hopped 23 degrees round.
const START_GAP := 0.25
## The furthest his hips may be turned from the pose he eases out of. Past half a turn the short way round is the other
## way, and they flicked 122 degrees and back in two pictures: nearer than that, the held pose is taken round with him.
const EASE_TURN := deg_to_rad(160.0)
## On that run, how far (m) his hips stay from the other man of the tackle.
const APART := 0.8             # m: on that run his hips stay this far from the man he tackled (or who tackled him)
## How close (m) the director's chase ends.
const REACH := 1.6             # m: MatchDirector's chase ends this close (its "chase" phase)
## The takes' frame (s).
const STEP := 1.0 / 30.0       # s: the takes' frame
## A foot this close (m) to its lowest in a loop is on the ground.
const FOOT_DOWN := 0.03        # m: a foot this close to its lowest in a loop is on the ground
## Planted feet (real footage never skates): a foot that comes down on the turf stays where it
## came down until the clip lifts it, the leg bending to keep it there (a two-bone reach of the
## thigh and calf, the sole kept as it landed). It lets go if the body has gone too far from it.
## A man standing or shuffling keeps both feet down and steps one across when his body has
## drifted off it, so a stand that turns to the ball or creeps a metre does it in steps.
const LET_GO := 0.06           # s: a lifted foot hands back to the clip over this long
## Running, a planted foot further than this (m) from where the clip has it is dragged, not held.
const PULL_RUN := 0.45         # m: running, a planted foot is dragged rather than held further than this from where the clip has it
## Standing, a foot this far (m) off its place steps across.
const PULL_STAND := 0.2        # m: standing, a foot this far off its place steps across
## Seconds one shuffle step takes.
const STEP_TIME := 0.22        # s: one shuffle step
## How high (m) the foot comes off the turf in that step.
const STEP_LIFT := 0.06        # m: how high the foot comes off the turf in that step
## Walking, backing off or side-stepping, the swinging foot skims 0 to 5 cm over the turf, so its height does
## not tell it from the planted one: held, it was dragged along up to 38 cm off the clip's. How it moves does.
## A planted foot all but stands still on the turf, mostly within 0.4 of his pace; a swinging one passes
## over it at his pace and more (every such clip, measured 2026-12-22). Up to this share of it is planted. One going
## back faster than the turf is planted too: a man slowing from a sprint has a stride too quick for him for a moment, and
## let go for it his boot slid 19 cm in a picture (2026-12-23).
const SWUNG := 0.5
## A held foot leaves the knee at least this share of the clip's own bend, on the side the clip has it.
## Walking or running forwards it comes to that only in setting off (measured 2026-12-22).
const KNEE_KEEP := 0.25
## A straight leg has no bend to tell the side by: it counts as bent this much (m) over his toes.
const KNEE_FRONT := 0.01
## Easing from one gait to another a boot may sit this far (m) in the grass. The walk's own sits 0.7 cm lower than the
## jog's (measured 2026-12-23): lifted that last bit in one picture, his knee kicked out 4 degrees.
const SOLE_IN := 0.01
## Each leg's bones, thigh, calf, foot and ball: left, then right.
const LEGS := [["thigh_l", "calf_l", "foot_l", "ball_l"], ["thigh_r", "calf_r", "foot_r", "ball_r"]]

## Kicks, handballs and marks (row 198): the motion-capture clips of each, played so that the
## frame where boot or fist meets the ball, or the ball meets his hands, lands on the director's
## touch (clip_moments.json, read off each clip by tools/oval3d/clip_markers.py). The clip starts
## that long ahead of the touch, while he still holds the ball (MatchDirector.dispose_due) or
## while it is still in the air to him (catch_due), and its rate steers the contact frame onto
## the touch as the director's estimate firms up.
const MOMENTS := "res://assets/oval3d/clip_moments.json"
## The filmed ball of a clip read off footage (tools/oval3d/add_film_clip.py): where it is in his hand and on
## its way to the boot, frame by frame.
const BALLS := "res://assets/oval3d/clip_balls.json"
## The snap for a set shot (MatchDirector._snaps says when).
const SNAP := "set_shot_snap_01"
## The left-footer's: the same clip in a mirror (tools/oval3d/add_film_clip.py --mirror).
const SNAP_LEFT := "set_shot_snap_left_01"
## Clip s over which that ball goes from between his palms to where the film has it.
const BALL_EASE := 0.2
## rad/s: how fast he turns side-on to line up his snap, and the man on the mark round to him, shuffling his feet round (_plant).
const SNAP_TURN := 3.5
## m/s: how fast he comes back to his spot from where his snap left him, under a walk: he stands and shuffles.
const SNAP_SETTLE := 0.5
## The most a stop's clip may turn him as it takes him (radians): see _pulls_up_askew.
const ASKEW := PI / 3.0
## The slowest a kick, handball or mark plays while its touch is coming.
const MOVE_RATE_MIN := 0.6     # slowest a kick, handball or mark plays while its touch is coming
## The fastest it plays.
const MOVE_RATE_MAX := 1.6     # fastest
## A kick, handball or mark plays this many times its filmed speed, as the runs round it do
## (the picture runs MatchDirector.TEMPO times the movement clock, rule 2.49; director
## 2026-12-04: "Yes, 1.65x like runs"). The rates above are taken at this speed.
const MOVE_SPEED: float = MatchDirector.TEMPO
## m: a standing kick shorter than this plays the softer drop punt (director 21 Dec 2026: "Short
## kicks only", the option's "under 25 m").
const SHORT_KICK := 25.0
## An uncontested mark, the turn to a teammate behind and the handball to him, one take (director
## 22 Dec 2026: "uncontested mark, 180, handball"; Harry Perryman's, read off the broadcast by
## tools outside the game, every frame checked against it). MatchDirector._turns says when. Its
## clip_moments contact is the mark.
const TURN_CLIP := "mark_turn_handball_01"
## Its ball: where it sits in his right hand, "hz" a second "from" the mark to the "release" (s: off his
## fist), in the hand bone's own space ("at", and "axis" its long way), since he carries it round
## one-handed and not between his palms; and the yaw it came from ("back") and goes off his fist ("out").
const TURN_BALL := "res://assets/oval3d/clip_ball.json"
## How long after the clip's own touch (clip s) the turn take runs on for the director's: it has a ground
## speed on through both, so it is never held short of one (HOLD_SHORT), and is jumped to a mark that
## came sooner than this only.
const TURN_LATE := 0.05
## The kicks a man plays on the run, by his kicking foot. He takes them in turn, a new one each kick
## (director 22 Dec 2026: "just add it to the mix we can decide later once we have a full library of
## anims to use"). To add a kick, name it here. A clip the figures lack is passed over.
const RUN_KICKS := {
	"R": ["kick_on_run_03", "drop_punt_run_01"],
	"L": ["kick_on_run_02_run", "drop_punt_run_01_left"],
}
## The film's own ball through a kick solved off film (RUN_KICKS' drop punts), by clip name: "hz" a second
## "from" that clip second, "off" its place from the guiding palm ("hand") until he lets it go at
## "release", "path" its place from his hips on the ground from there to the contact, "axis" the way its
## long axis points and "boot" its place from the toe bone at the contact, all in the figure's space.
const KICK_BALL := "res://assets/oval3d/kick_ball.json"
## How far back (picture s) his legs are read, with where they are now, to run on in step (_in_step).
const STEP_BACK := 0.06
## How many places round a loop are tried for that.
const STEP_TRIES := 32
## The share of a stride his run may hold back to fall in with a move (_fit_stride); further out, it hurries.
const STRIDE_BACK := 0.25
## The pull (m/s^2) on the ball dropped to the boot.
const GRAVITY := 9.8           # m/s^2: the dropped ball falls to the boot
## The ball's centre above the toe bone (m) at contact.
const ON_BOOT := 0.09          # m: the ball's centre above the toe bone at contact
## How far (m) a handball sits above the palm that holds it.
const ON_PALM := 0.08          # m: a handball sits this far above the palm that holds it
## A kicker lets the ball go from one hand, the kick side's, not from between both: in the run-in
## his other arm swings up and away (palm gap ~1 m in every kick clip, measured 2026-11-22) while
## the kick-side hand guides the ball down to about hip height (0.87-0.92 m) and drops it. As the
## palms part from HELD_GAP to FREE_GAP the ball goes over to the kick-side palm.
const HELD_GAP := 0.32         # m: palms closer than this hold it between them
## Palms this far apart (m): the ball is on the kick-side palm alone.
const FREE_GAP := 0.55         # m: palms this far apart: it is on the kick-side palm alone
## Its long axis, measured off the broadcast footage 2026-11-22: in the guiding hand in the run-in
## it leans ~42 deg off the flat, pointing the way he runs (kick_on_run_03); as it drops it is
## near upright, 0-10 deg off the vertical (drop_punt_02 side-on), point down to the boot.
const GUIDE_TILT := deg_to_rad(42.0)
## The ball's tilt off the flat as it drops to the boot.
const DROP_TILT := deg_to_rad(82.0)
## Seconds of clip before a mark's contact in which the ball runs into his hands.
const CATCH_EASE := 0.12       # s of clip before a mark's contact that the ball runs into his hands
## Nobody has been captured taking a handball yet. The man the turn take's is for takes it with that take's own
## filmed hands (out for the ball, both on it, in to the chest), laid over his own run (_take_hands): over these
## clip s they come up, and from here on he runs with it in both hands as they had it there.
const TAKE_UP := Vector2(0.05, 0.35)
const TAKE_HELD := 0.68
## Clip s before that over which they slow to it; s he keeps it so; s the carry's own arms then take to have it.
const TAKE_SLOWS := 0.12
const TAKE_KEPT := 1.0
const TAKE_EASE := 0.25
## He turns his shoulders to the way it comes at him, this far (deg) at most: it went through the fingers of the hand
## on its side. Once he has it they come back over this long (s).
const TAKE_TURN := 40.0
const TAKE_SQUARE := 0.4
## Clip s before it is in his hands from which its way in goes over to where they will be then.
const TAKE_IN := 0.24
## The director's touch can come before the clip's contact (its estimate of the hold was long, or
## it gave no warning at all). The ball then stays on his palm or falls to his boot a moment
## longer while the clip hurries to the contact (launch_pending), never leaving from his hands:
## at most this much clip time is left to play (any more is cut, eased from the pose he was in).
const CATCH_UP_MAX := 0.3
## How far short of the contact (clip s) a move waits for a late touch.
const HOLD_SHORT := 0.02      # clip s short of the contact a move waits at for a late touch
## The longest (s) a mark taken ahead of the director's possession is kept.
const CAUGHT_MAX := 2.0       # s a mark taken ahead of the director's possession is kept, at most

## The match's director: the tokens and ball this follows.
var director: MatchDirector
## The men's bodies (Oval3D.bodies): how far a shove moved a man this frame.
var bodies: Oval3DBodies
## The figures, one record each (node, skeleton, animation player and the rest).
var players: Array
## One record per tackle drawn: who, victim, pair, start_t, event_t, hit_t (the clock when the
## clip's arms meet), lead (clip s of run-in), turn_deg (the tacklee's turn to face it),
## warp_m / warp_deg (the tackler's correction over the run-in), at (the director's tackle
## spot), contact (where the clip's arms meet), root (the tacklee's hips then). For the
## capture tool and the tests.
var tackles: Array = []
## Per player: the node his look-at modifiers aim at.
var _targets: Array = []       # per player: the Node3D his look-at modifiers aim at
## Per player: his look-at modifiers.
var _looks: Array = []         # per player: his LookAtModifier3D nodes
## Per player: how far his head is turned to the ball, 0 as his clip has it to 1 all of LOOK.
var _eyes: Array = []
## Take name to its tackle_pairs.json entry.
var _pairs := {}               # take name -> its tackle_pairs.json entry
## Take name to its TACKLE_BALL entry.
var _tackle_ball := {}
## Seconds of animation time.
var _clock := 0.0              # s of animation time
## A figure's node to its skeleton.
var _rig := Transform3D()      # a figure's node -> its skeleton
## The pelvis bone's index, or -1.
var _pelvis := -1
## BODY_BONES' indices.
var _body := PackedInt32Array()  # BODY_BONES' indices
## Per player: how much of his arms is the ball carrier's hold laid over a start, stop or turn (0 to 1),
## and the point of the run with the ball it is taken from, in seconds (_arms_on_ball).
var _holding: Array = []
var _holding_at: Array = []
## Animation name to its pelvis position and rotation tracks.
var _hips := {}                # animation name -> [pelvis position track, rotation track]
## Per player: the pair he is in, {} for none.
var _in: Array = []            # per player: the pair he is in, {} for none
## Per player: the pose he is easing out of, {} for none.
var _blend: Array = []         # per player: the pose he is easing out of, {} for none
## Per player: where a finished pair left him (INF: nowhere).
var _back: Array = []          # per player: where a finished pair left him (INF: nowhere)
## Per player: how his gap is changing (m/s) out of the turn take (DRIFT); INF: he runs it back at GAP_CLOSE.
var _drift: Array = []
## Per player: the slowest he runs that ground back (m/s): GAP_CLOSE off a tackle, slower off a clip (GAP_EASE).
var _close: Array = []
## Per player: the way his hips faced when that pair finished.
var _face: Array = []          # per player: the way his hips faced when that pair finished
## Per player: his drawn spot minus his token's, closing.
var _gap: Array = []           # per player: his drawn spot minus his token's, closing
## Per player: he has just played his snap, until he runs again (his gap closes at SNAP_SETTLE, he turns at
## SNAP_TURN).
var _settling: Array = []
## Per player: the other man of the take he is running back from, -1 for none.
var _mate: Array = []          # per player: the other man of the take he is running back from, -1 for none
## Per player: the rate his running clip played at last.
var _rate: Array = []          # per player: the rate his running clip played at last
## Per player: seconds he has been slower than RUN_FROM.
var _still: Array = []         # per player: s he has been slower than RUN_FROM
## Take name to its run-in per STEP: the hips apart and the planted foot.
var _takes := {}               # take name -> {dist: hips apart, foot: planted foot} per STEP
## Animation name to its bone rotation tracks, and "hips" its position track.
var _tracks := {}              # animation name -> {bone: rotation track}, "hips": position track
## Per player: the scoop or move he is in, {} for none.
var _moving: Array = []        # per player: the token's move (MatchMotion) he is playing, {} for none
var _once: Array = []          # per player: the scoop he is in, {anim, t, t0, touch, end, yaw, at, off}, {} for none
## Per player: where his node stood last frame (INF: nowhere yet).
var _was: Array = []           # per player: where his node stood last frame (INF: nowhere yet)
## Per player: his drawn velocity on the turf, smoothed (m/s).
var _pace: Array = []          # per player: his drawn velocity on the turf, smoothed (m/s)
## Loop name to the m/s its planted foot covers at rate 1.
var _loop_speed := {}          # loop name -> m/s its planted foot covers at rate 1
## Loop name to the share of its cycle at which the left foot lifts.
var _lift := {}                # loop name -> the share of its cycle at which the left foot lifts
## Per player: seconds in his current clip.
var _gait_t: Array = []        # per player: s in his current clip, or in another that goes the same way
var _fast: Array = []          # per player: the sprint's share of his run this frame (0 none)
var _fast_stride: Array = []   # m the run loop with the sprint laid over covers, average build, at share k / FAST_STEPS
var _cycles := {}              # loop name -> strides (left-foot lifts) in one play of it
var _fast_floor: Array = []    # [l, r] each ball bone's lowest in the run loop at sprint share k / FAST_STEPS
## Each ball bone's lowest in the run loop, in the figure's space.
var _floor := [INF, INF]       # each ball bone's lowest in the run loop, in the figure's space
## Bone indices per leg, [thigh, calf, foot, ball]; [] when the rig has none.
var _legs: Array = []          # bone indices [thigh, calf, foot, ball] per leg, [] if the rig has none
## per player, per foot: {at: world point the ball bone is held at, yaw: node yaw when it came
## down, w: 1 held .. 0 the clip's, step: s into a shuffle step (-1 none), from: where it began}
var _feet: Array = []
## A snap's boot met the ball since the last picture: {who, ago: director seconds since, pose: how he was then}.
var strike := {}
var _struck := false           # a filmed ball has just been kicked (struck)
## The man whose clip still owes the ball its contact, or -1.
var _launching := -1           # the man whose clip still owes the ball its contact (launch_pending)
## KICK_BALL's entries.
var _kick_ball := {}
## Clip to its clip_moments.json entry, plus what _read_moments measures.
var _moments := {}             # clip -> clip_moments.json entry, plus what _read_moments measures
var _turn_ball := {}           # the TURN_BALL entry: his ball in his hand through that take
## The man taking its handball: {who, t: clip s, w: how much of his arms, kept: s held, turn: how far his shoulders go}
var _take := {}
var _arms: Array = []          # his collarbones and every bone out from them
var _spine: Array = []         # from the waist up
## Per player: the kicks he has played, so his next one on the run is the next in RUN_KICKS.
var _kicks: Array = []


## Sets up every player's look-at and per-player state, reads the takes and the moments, measures each loop's pace and finds the leg bones, all off the first figure.
func _init(p_director: MatchDirector, p_players: Array) -> void:
	director = p_director
	players = p_players
	for p in players:
		_add_look(p)
		_in.append({})
		_blend.append({})
		_holding.append(0.0)
		_holding_at.append(CARRY_SET)
		_back.append(Vector2.INF)
		_drift.append(Vector2.INF)
		_close.append(GAP_CLOSE)
		_face.append(0.0)
		_still.append(0.0)
		_gap.append(Vector2.ZERO)
		_settling.append(false)
		_mate.append(-1)
		_rate.append(1.0)
		_once.append({})
		_kicks.append(0)
		_moving.append({})
		_was.append(Vector2.INF)
		_pace.append(Vector2.ZERO)
		_gait_t.append(0.0)
		_fast.append(0.0)
		_feet.append([{}, {}])
	var res = load(PAIRS)
	if res is JSON:
		_pairs = ((res as JSON).data as Dictionary).duplicate()
		var held = load(TACKLE_BALL) if ResourceLoader.exists(TACKLE_BALL) else null
		_tackle_ball = (held as JSON).data if held is JSON else {}
		for name in _pairs.keys():
			# A take whose private clips are not here plays an older one.
			if players.size() > 0 and not (players[0]["anim"] as AnimationPlayer).has_animation(name + "_tackler"):
				_pairs.erase(name)
	if players.size() > 0:
		var p: Dictionary = players[0]
		var skel: Skeleton3D = p["skel"]
		_pelvis = skel.find_bone("pelvis")
		for b in BODY_BONES:
			var bi := skel.find_bone(b)
			if bi >= 0:
				_body.append(bi)
		var n: Node = skel
		while n != null and n != p["node"]:
			_rig = (n as Node3D).transform * _rig
			n = n.get_parent()
		_read_takes(p)
		_read_moments(p)
		for name in ["jog", "carry", FAST] + GAITS:
			_loop_speed[name] = _measure_loop(p, name)
		# The run loop with the sprint laid over it: metres a stride at each share (FAST_STEPS).
		if _lift.has("jog") and _lift.has(FAST):
			var len_run := (p["anim"] as AnimationPlayer).get_animation("jog").length
			_fast_floor = [_floor.duplicate()]
			for k in range(FAST_STEPS + 1):
				_fast_stride.append(_measure_loop(p, "jog", float(k) / FAST_STEPS) * len_run)
		var skel0: Skeleton3D = p["skel"]
		for leg in LEGS:
			var ids := []
			for b in leg:
				ids.append(skel0.find_bone(b))
			if ids.has(-1):
				_legs = []
				break
			_legs.append(ids)
		for b in range(skel0.get_bone_count()):
			if skel0.get_bone_name(b).begins_with("clavicle") or skel0.get_bone_parent(b) in _arms:
				_arms.append(b)
			elif skel0.get_bone_name(b).begins_with("spine_"):
				_spine.append(b)


## Each take's run-in, frame by frame: how far apart the two men's hips are and which of the
## tackler's feet is on the ground (read once, on the first figure, before the match draws).
func _read_takes(p: Dictionary) -> void:
	var ap: AnimationPlayer = p["anim"]
	for name in _pairs:
		var cs := float(_pairs[name]["contact_s"])
		var dist := []
		var foot := []
		var k := 0
		while k * STEP <= cs + 0.001:
			var hk := _clip_hips(ap, name + "_tackler", k * STEP).origin
			var he := _clip_hips(ap, name + "_tacklee", k * STEP).origin
			dist.append(Vector2(hk.x - he.x, hk.z - he.z).length())
			ap.play(name + "_tackler")
			ap.seek(k * STEP, true)
			foot.append(_planted(p))
			k += 1
		_takes[name] = {"dist": dist, "foot": foot}
		if _pairs[name].has("when"):
			_takes[name].merge(_read_run(p, name, cs))
	ap.play("idle")


## A film take's run-in, frame by frame: how far the carrier has still to run (m) and which of his feet is on the
## ground, and the way he runs in it (radians).
func _read_run(p: Dictionary, name: String, cs: float) -> Dictionary:
	var ap: AnimationPlayer = p["anim"]
	var there := _clip_hips(ap, name + "_tacklee", cs).origin
	var left := []
	var foot := []
	var way := 0.0
	for k in range(int(cs / STEP) + 1):
		var h := _clip_hips(ap, name + "_tacklee", k * STEP).origin
		var to := Vector2(there.x - h.x, there.z - h.z)
		if k == 0:
			way = _yaw_vec(to)
		left.append(to.length())
		ap.play(name + "_tacklee")
		ap.seek(k * STEP, true)
		foot.append(_planted(p))
	return {"left": left, "foot_v": foot, "way": way}


## Whether take `name` may play for any tackle: one marked "when" waits for its own (_film_tackle).
func _any_tackle(name: String) -> bool:
	return not (_pairs[name] as Dictionary).has("when")


## m/s the run loop covers at rate 1 on a man of the average build: how fast its planted foot
## travels back under the hips (the loops have their travel taken out). JOG_SPEED when the clip
## cannot be read. A man's own stride is this times his legs (p["leg"], Oval3DBuild): a tall
## man covers more ground a stride, a short one less.
func loop_speed(name: String, p := {}) -> float:
	return float(_loop_speed.get(name, JOG_SPEED)) * float(p.get("leg", 1.0))


## Measures loop `name` on figure `p`: the average pace of its planted feet, brought back to the average build; JOG_SPEED when it can't be read. Also notes where the left foot lifts and, for the jog, each foot's lowest point.
func _measure_loop(p: Dictionary, name: String, fast := 0.0) -> float:
	var ap: AnimationPlayer = p["anim"]
	if not ap.has_animation(name):
		return JOG_SPEED
	var skel: Skeleton3D = p["skel"]
	var feet := [skel.find_bone("ball_l"), skel.find_bone("ball_r")]
	if feet.has(-1):
		return JOG_SPEED
	ap.play(name)
	var length := ap.current_animation_length
	var n := 150
	var at := []
	var lo := [INF, INF]
	for k in range(n + 1):
		ap.seek(length * k / n, true)
		if fast > 0.0:
			_blend_fast(p, fast)
		var row := []
		for f in range(2):
			var q := _rig * skel.get_bone_global_pose(feet[f]).origin
			row.append(q)
			lo[f] = minf(lo[f], q.y)
		at.append(row)
	var sum := 0.0
	var count := 0
	var lifts := 0
	for k in range(n):
		var a0: Vector3 = at[k][0]
		var b0: Vector3 = at[k + 1][0]
		if a0.y < lo[0] + FOOT_DOWN and b0.y >= lo[0] + FOOT_DOWN:
			lifts += 1
			if not _lift.has(name) and fast == 0.0:
				_lift[name] = float(k + 1) / n
		for f in range(2):
			var a: Vector3 = at[k][f]
			var b: Vector3 = at[k + 1][f]
			if a.y < lo[f] + FOOT_DOWN and b.y < lo[f] + FOOT_DOWN:
				sum += Vector2(b.x - a.x, b.z - a.z).length() / (length / n)
				count += 1
	ap.play("idle")
	if fast == 0.0:
		_cycles[name] = maxi(lifts, 1)
	# Read off this man's build: brought back to the average one (loop_speed, _plant).
	var leg := float(p.get("leg", 1.0))
	if name == "jog" and fast == 0.0:
		_floor = [lo[0] / leg, lo[1] / leg]
	if name == "jog" and fast > 0.0:
		_fast_floor.append([lo[0] / leg, lo[1] / leg])
	return sum / count / leg if count > 0 else JOG_SPEED


## A moving loop: the run, the run with the ball, or a slow gait.
static func is_loop(name: String) -> bool:
	return name in ["jog", "carry"] or name in GAITS


## The slow gait for a man off the ball moving at `speed` (drawn m/s) along `vel`, or "" to run
## facing his way (too fast for any gait, or the ball right on him). Moving roughly towards the
## ball, or at a walk with the ball near the way he goes, he walks; well off it, he backpedals or
## side-steps, facing so the gait's way is his (GAIT_WAY). `cur`, the gait he is in, is kept
## until an edge is passed by GAIT_STAY or GAIT_TURN.
func _gait(cur: String, pos: Vector2, vel: Vector2, speed: float) -> String:
	var keep := func(name: String, edge: float) -> float:
		return edge * (1.0 + GAIT_STAY if cur == name else 1.0 - GAIT_STAY)
	var to: Vector2 = (director.ball["pos"] as Vector2) - pos
	var off := 0.0
	if to.length() > 2.0:
		off = absf(angle_difference(atan2(to.x, to.y), atan2(vel.x, vel.y)))
	var backing := cur in ["backstep", "backpedal"]
	var siding := cur.begins_with("shuffle") or cur.begins_with("side_run")
	if off > BACK_FROM - (GAIT_TURN if backing else 0.0) and speed < keep.call("backpedal", BACK_TO):
		return _at_pace("backstep", cur, speed)
	if off > SIDE_FROM - (GAIT_TURN if siding or backing else 0.0) and speed < SIDE_TO * (1.0 + GAIT_STAY if siding else 1.0 - GAIT_STAY):
		# Side-on to the ball's way: face whichever side keeps the ball the more in front, and
		# step the way he goes. His right, facing yaw y, is (-cos y, sin y).
		var y1 := atan2(vel.x, vel.y) + PI / 2.0
		var y2 := atan2(vel.x, vel.y) - PI / 2.0
		var ball_y := atan2(to.x, to.y)
		var y := y1 if absf(angle_difference(y1, ball_y)) < absf(angle_difference(y2, ball_y)) else y2
		var right := Vector2(-cos(y), sin(y)).dot(vel) > 0.0
		return _at_pace("shuffle_r" if right else "shuffle_l", cur, speed)
	if speed < keep.call("walk", WALK_TO):
		return "walk"
	return ""


## Of the gaits that go the way `name` does, the one for his pace: the step or the backpedal, the side-step or the
## side-run. `cur` is kept until the edge is passed by GAIT_STAY.
func _at_pace(name: String, cur: String, speed: float) -> String:
	if name.begins_with("back"):
		return "backstep" if speed < BACKSTEP_TO * (1.0 + GAIT_STAY if cur == "backstep" else 1.0 - GAIT_STAY) else "backpedal"
	if name == "walk":
		return name
	var quick := speed >= SHUFFLE_TO * (1.0 - GAIT_STAY if cur.begins_with("side_run") else 1.0 + GAIT_STAY)
	return ("side_run_" if quick else "shuffle_") + name.right(1)


## The sprint that goes over run loop `run`: FAST, or CARRY_FAST for the man with the ball; "" for the rest.
static func _sprint_of(run: String) -> String:
	return FAST if run == "jog" else (CARRY_FAST if run == "carry" else "")


## The sprint's share of a man's run (FAST), with the ball or without: only in a run loop, and only when
## its sprint is loaded and the blend's strides measured.
func _fast_share(want: String, speed: float, ap: AnimationPlayer) -> float:
	var sprint := _sprint_of(want)
	if sprint == "" or not ap.has_animation(sprint) or _fast_stride.size() <= FAST_STEPS:
		return 0.0
	return smoothstep(FAST_FROM, FAST_FULL, speed)


## Lay the sprint over the run loop just played, at the same point of the stride (each loop's left
## foot as far from lifting), by share w.
func _blend_fast(p: Dictionary, w: float) -> void:
	var ap: AnimationPlayer = p["anim"]
	var skel: Skeleton3D = p["skel"]
	var run := str(ap.current_animation)
	var a := ap.get_animation(_sprint_of(run))
	var t := _fast_time(ap, run, ap.current_animation_position)
	var tr := _bone_tracks(_sprint_of(run), a, skel)
	for bone in tr:
		if bone is int:
			var q := a.rotation_track_interpolate(int(tr[bone]), t)
			skel.set_bone_pose_rotation(bone, skel.get_bone_pose_rotation(bone).slerp(q, w))
	if int(tr["hips"]) >= 0:
		# The player applies the clip's hips scaled to his legs (Skeleton3D.motion_scale): so here.
		var h := a.position_track_interpolate(int(tr["hips"]), t) * skel.motion_scale
		skel.set_bone_pose_position(_pelvis, skel.get_bone_pose_position(_pelvis).lerp(h, w))


## The sprint's time at the point of the stride run loop `run` is at, `pos` seconds in: each loop's
## left foot as far from lifting. The run loop holds several strides; so may the sprint.
func _fast_time(ap: AnimationPlayer, run: String, pos: float) -> float:
	var a := ap.get_animation(_sprint_of(run))
	var u := (pos / maxf(ap.get_animation(run).length, 0.001) - float(_lift[run])) * float(_cycles.get(run, 1))
	return fposmod(u / float(_cycles.get(FAST, 1)) + float(_lift[FAST]), 1.0) * a.length


## 0 when his left foot is the lower, 1 when his right is.
func _planted(p: Dictionary) -> int:
	var skel: Skeleton3D = p["skel"]
	var l := (_rig * skel.get_bone_global_pose(skel.find_bone("ball_l"))).origin.y
	var r := (_rig * skel.get_bone_global_pose(skel.find_bone("ball_r"))).origin.y
	return 0 if l < r else 1


## Clip seconds of a take's run-in from where its tackler is `d` metres from its tacklee to the
## contact (the whole run-in when ours is farther out than the take starts).
func _lead(name: String, d: float) -> float:
	var cs := float(_pairs[name]["contact_s"])
	var dist: Array = _takes[name]["dist"]
	for k in range(dist.size()):
		if float(dist[k]) <= d:
			return clampf(cs - k * STEP, LEAD_MIN, cs)
	return LEAD_MIN


## Where his hips are drawn, on the ground.
func _drawn(i: int) -> Vector2:
	var h := _hips_world(players[i])
	return Vector2(h.origin.x, h.origin.z)


## True while a clip holds man `i` to its own ground (a pair's take, a scoop, a mark), whatever his token does
## (Oval3DBodies). A kick or a handball goes where his token goes (_track_move): a push on that moves it too.
func on_take(i: int) -> bool:
	var o: Dictionary = _once[i]
	return (not o.is_empty() and not o.has("face")) or not (_in[i] as Dictionary).is_empty()


## The two-man takes being played by both their men whose entry says something of how the two touch: {"contacts": its rows,
## "at": the clip second, "men": each part in it ("tackler", "tacklee") to the man who has it} (Oval3DBodies).
func takes() -> Array:
	var out := []
	for i in range(_in.size()):
		var pr: Dictionary = _in[i]
		if pr.is_empty() or int(pr["who"]) != i:
			continue
		var v := int(pr["victim"])
		if not is_same(_in[v], pr) or _mid_move(i) or _mid_move(v):
			continue
		var rows: Array = (_pairs[pr["name"]] as Dictionary).get("contacts", [])
		if rows.is_empty():
			continue
		var men := {}
		for k: int in pr["roles"]:
			men[str(pr["roles"][k]["anim"]).trim_prefix(str(pr["name"]) + "_")] = k
		out.append({"contacts": rows, "at": float(pr["c"]), "men": men})
	return out


## The clip that held man `i` is over and other men's bodies had moved him `by` off it (Oval3DBodies):
## he goes on from where he was put.
func put(i: int, by: Vector2) -> void:
	if _back[i] != Vector2.INF:
		_back[i] = (_back[i] as Vector2) + by
	else:
		_gap[i] = (_gap[i] as Vector2) + by
		_close[i] = maxf(float(_close[i]), (_gap[i] as Vector2).length() / GAP_EASE)


## Gives figure `p` a look-at target and the LOOK modifiers on his neck and head.
func _add_look(p: Dictionary) -> void:
	var skel: Skeleton3D = p["skel"]
	var target := Node3D.new()
	(p["node"] as Node3D).add_child(target)
	target.top_level = true
	var mods := []
	for l in LOOK:
		var m := LookAtModifier3D.new()
		m.bone_name = l[0]
		m.forward_axis = SkeletonModifier3D.BONE_AXIS_PLUS_Z
		m.primary_rotation_axis = Vector3.AXIS_Y
		m.use_angle_limitation = true
		m.symmetry_limitation = true
		# With symmetry the limit is each way (Godot), so the angles go in as they are: twice them
		# craned a ruckman's head 70 degrees back at the bounce.
		m.primary_limit_angle = deg_to_rad(l[1])
		m.secondary_limit_angle = deg_to_rad(l[2])
		m.influence = l[3]
		skel.add_child(m)
		m.target_node = m.get_path_to(target)
		mods.append(m)
	_targets.append(target)
	_looks.append(mods)
	_eyes.append(0.0)


## Once a frame, before the contacts and the players: the clock, a tackle about to land (its
## clip starts now), and every running pair's clip time.
func frame(dt: float) -> void:
	_clock += dt
	strike = {}
	var with := int(_take.get("who", -1))
	if with >= 0 and not _on_legs(with):
		_take = {}   # into a kick, a handball, a tackle
	director.lying_spots.clear()
	var ahead := director.tackle_ahead()
	if not ahead.is_empty() and not _pairs.is_empty():
		var who := int(ahead["who"])
		var v := int(ahead["victim"])
		var pr: Dictionary = _in[who]
		if (pr.is_empty() or int(pr["who"]) != who or int(pr["victim"]) != v) and not _film_tackle(who, v, dt):
			var due := _due(who, v, float(ahead["left"]))
			# Start as soon as the run-in of some take, from the distance he is out, fits.
			var need := LEAD
			var d := _drawn(who).distance_to(_drawn(v))
			var run_in := 0.0
			for name in _pairs:
				if not _any_tackle(name):
					continue
				need = maxf(need, _lead(name, d))
				run_in = maxf(run_in, float((_takes[name]["dist"] as Array)[0]))
			var run_down: bool = director.chasing_down()
			if run_down:
				# The takes' carriers stand or walk into them: in a run-down the carrier runs on in
				# his own stride until the last CHASE_LEAD before the director's take
				# (run_down_due: he is at the tackle's spot with the tackler at his back).
				need = CHASE_LEAD
				due = director.run_down_due()
			# A tackler the director has slowed as he arrives would stand (under RUN_FROM) and
			# wait for the take: the take starts then instead, its run-in carrying him in
			# (director 2026-11-22: "the tackler is standing by idly waiting for the tackle").
			var slowing := (_pace[who] as Vector2).length() < RUN_FROM and due <= need + CLOSE_EARLY \
					and not run_down
			# ...and no further out than a take's own run-in (and a stride or two): from a long
			# way off he runs in on his legs first, not on the clip (seed 31: a 30 m run-in on a
			# take a few metres long, the clip dragging him). A run-down joins at the hit.
			if (due <= need or slowing) and (run_down or d <= run_in + RUN_IN_SLACK):
				_start(who, v, false)
	var seen := {}
	for pr in _in:
		if pr.is_empty() or seen.has(pr["id"]):
			continue
		seen[pr["id"]] = true
		_advance(pr, dt)


## An interchange (Oval3D._send_off): the man coming on is drawn at `from` (the gate) and
## runs to his slot's spot, as a man back from a tackle does (GAP_CLOSE to GAP_MAX).
func run_on(i: int, from: Vector2) -> void:
	if i < 0 or i >= _gap.size():
		return
	if not (_in[i] as Dictionary).is_empty():
		_leave(i)
	_back[i] = Vector2.INF
	_drift[i] = Vector2.INF
	_close[i] = GAP_CLOSE
	_gap[i] = from - (director.tokens[i]["pos"] as Vector2)


## Animation seconds until the chase from `who` to `v` reaches MatchDirector's REACH.
func _due(who: int, v: int, left: float) -> float:
	var a: Dictionary = director.tokens[who]
	var b: Dictionary = director.tokens[v]
	var gap: Vector2 = (b["pos"] as Vector2) - (a["pos"] as Vector2)
	var d := gap.length()
	if d < 0.001:
		return 0.0
	var closing := ((a["vel"] as Vector2) - (b["vel"] as Vector2)).dot(gap / d) * MatchDirector.TEMPO
	return minf(maxf(0.0, d - REACH) / maxf(closing, 1.0), left / MatchDirector.TEMPO)


## Moves pair `pr`'s clip on by `dt` at a rate that fits it to the director: the run-in timed to the contact, then down and up in UP_IN, hurried when the play has gone on. Marks the hit as the clip passes the contact.
func _advance(pr: Dictionary, dt: float) -> void:
	if pr["fresh"]:
		pr["fresh"] = false
		return
	_follow(pr, dt)
	var cs := float(pr["cs"])
	var c := float(pr["c"])
	var rate := 1.0
	if c < cs:
		if pr.has("film") and director.chasing_down():
			rate = lerpf(float(pr["film"]), _fall_rate(pr), smoothstep(float(pr["c0"]), cs, c))
			director.lead_run_down((cs - c) / rate - dt, _up_in(pr) * MatchDirector.TEMPO)
		elif pr["arrived"]:
			rate = CATCH_UP
		else:
			var ahead := director.tackle_ahead()
			var due := 0.05
			if not ahead.is_empty() and int(ahead["who"]) == int(pr["who"]):
				due = _due(int(pr["who"]), int(pr["victim"]), float(ahead["left"]))
				if director.chasing_down():
					due = minf(due, director.run_down_due())
			rate = clampf((cs - c) / maxf(due, 0.05), SLOW, LEAD_RATE)
	else:
		# Down and back up in UP_IN; then the take's standing tail at its own pace.
		if c < float(pr["up"]):
			rate = _fall_rate(pr)
			# ...and up by the time the director lets him go (MatchDirector.TAKE_UP after its
			# tackle): a contact landing late left him on the deck while his man ran on, 10-17 m
			# behind him (3D bug bash, 2026-11-23).
			var tk: Dictionary = director.tokens[int(pr["who"])]
			if tk.has("tackle_t"):
				var left := director.up_left(int(pr["who"])) / MatchDirector.TEMPO
				rate = maxf(rate, (float(pr["up"]) - c) / maxf(left, UP_LATE))
		# The get-up hurries when the play has gone on without them.
		for i in [int(pr["who"]), int(pr["victim"])]:
			if _in[i] != pr:
				continue
			if _drawn(i).distance_to(director.tokens[i]["pos"]) > FAR:
				rate = maxf(rate, HURRY)
			# The director has him running again while the clip still has him getting up: he
			# is up and away within GO_IN.
			if c >= cs and c < float(pr["up"]) \
					and (director.tokens[i]["vel"] as Vector2).length() * MatchDirector.TEMPO > RUN_FROM:
				rate = maxf(rate, (float(pr["up"]) - c) / GO_IN)
	var nc := c + dt * rate
	if c < cs and nc >= cs:
		_hit(pr)
	pr["c"] = nc


## How fast a take plays from its contact until both men are up, to have them up in UP_IN.
func _fall_rate(pr: Dictionary) -> float:
	return maxf(1.0, (float(pr["up"]) - float(pr["cs"])) / _up_in(pr))


## Seconds of the picture from pair `pr`'s contact until both men are up.
func _up_in(pr: Dictionary) -> float:
	return float((_pairs[pr["name"]] as Dictionary).get("up_in", UP_IN))


## Keep the pair and the director together. A man the director has down in this take (from
## the contact until MatchDirector.TAKE_UP after it) lies where the take puts him: his token is
## moved there, as the director's "his body is where the take put him" means. The fall carries
## the two of them 2-4 m, which the director does not know (3D bug bash, 2026-11-23: the picture
## 5-10 m off the play, or, when the picture chased the tokens, the pile skating at 3-7 m/s).
## While both are on their feet (the run-in, the standing tail) the pair is turned and slid,
## as one, toward the director's places: the line between them to the director's, then the
## mean of how far each is drawn from his token (each is then off by half the difference
## between the clip's spacing and the director's). The run masks that slide.
func _follow(pr: Dictionary, dt: float) -> void:
	if dt <= 0.0:
		return
	var who := int(pr["who"])
	var v := int(pr["victim"])
	if pr.has("film") and director.chasing_down():
		# The film's own run-in: the director has the two of them where it draws them.
		for i in [who, v]:
			var now := _drawn(i)
			if (pr["at"] as Dictionary).has(i):
				director.tokens[i]["vel"] = (now - (pr["at"][i] as Vector2)) / (dt * MatchDirector.TEMPO)
			director.tokens[i]["pos"] = now
			pr["at"][i] = now
		return
	var adj: Transform3D = pr["adj"]
	var down := float(pr["c"]) >= float(pr["cs"]) and float(pr["c"]) < float(pr["up"])
	var swing := SWING_DOWN if down else SWING
	var slide := SLIDE_DOWN if down else SLIDE
	var free: Array = []
	for i in [who, v]:
		if _in[i] != pr:
			continue
		if float(pr["c"]) >= float(pr["cs"]) and not director._on_feet(i):
			director.tokens[i]["pos"] = _drawn(i)
			_lying(i)
		else:
			free.append(i)
	if free.size() == 2:
		var dk := _drawn(who)
		var dv := _drawn(v)
		var drawn := dv - dk
		var want: Vector2 = (director.tokens[v]["pos"] as Vector2) - (director.tokens[who]["pos"] as Vector2)
		if drawn.length() > 0.4 and want.length() > 0.4:
			# A turn about UP by phi takes a line at angle a on the turf to a - phi.
			var phi := wrapf(drawn.angle() - want.angle(), -PI, PI)
			phi = clampf(phi * (1.0 - exp(-dt / TURN_S)), -swing * dt, swing * dt)
			var mid := (dk + dv) * 0.5
			var m3 := Vector3(mid.x, 0.0, mid.y)
			adj = Transform3D(Basis(Vector3.UP, phi), m3 - Basis(Vector3.UP, phi) * m3) * adj
	# Only when neither is down: one lying where the take put him holds the pair still.
	if free.size() == _count_in(pr) and not free.is_empty():
		var err := Vector2.ZERO
		for i in free:
			err += (director.tokens[i]["pos"] as Vector2) - _drawn(i)
		var mv := (err / free.size() * (1.0 - exp(-dt / FOLLOW_S))).limit_length(slide * dt)
		adj.origin += Vector3(mv.x, 0.0, mv.y)
	pr["adj"] = adj


## He is drawn round a man lying in a take, never through him: his token keeps off the body
## (MatchMotion.keep_off), but where he is drawn off his token (back from a tackle, the
## draw-apart) he could still run over it. He sidesteps at SIDESTEP at most.
func _step_round(i: int, pos: Vector2, dt: float) -> void:
	if director.lying_spots.is_empty():
		return
	var here: Vector2 = pos + (_gap[i] as Vector2)
	var want := here
	for sp in director.lying_spots:
		var d := want - sp
		if d.length() < MatchMotion.LIE_CLEAR:
			var out := d.normalized() if d.length() > 0.001 else Vector2.RIGHT.rotated(float(i))
			want = sp + out * MatchMotion.LIE_CLEAR
	if want != here:
		_gap[i] = (_gap[i] as Vector2) + (want - here).limit_length(SIDESTEP * maxf(dt, 1.0 / 60.0))


## Hand the director the parts of man i that lie on the turf.
func _lying(i: int) -> void:
	var p: Dictionary = players[i]
	var skel: Skeleton3D = p["skel"]
	var to := (p["node"] as Node3D).transform * _rig
	for bi in _body:
		var at := to * skel.get_bone_global_pose(bi).origin
		if at.y < LIE_HIGH:
			director.lying_spots.append(Vector2(at.x, at.z))


## How many of the pair's two men are still in it.
func _count_in(pr: Dictionary) -> int:
	return int(_in[int(pr["who"])] == pr) + int(_in[int(pr["victim"])] == pr)


## The arms meet in the clip: where, and when, against the director's tackle.
func _hit(pr: Dictionary) -> void:
	var rec: Dictionary = pr["rec"]
	rec["hit_t"] = _clock
	var e: Dictionary = _pairs[pr["name"]]
	var cp: Transform3D = (pr["adj"] as Transform3D) * (pr["P"] as Transform3D)
	var at := cp * Vector3(float(e["contact"]["x"]), 0.0, float(e["contact"]["z"]))
	rec["contact"] = Vector2(at.x, at.z)
	var v := int(pr["victim"])
	var hips := _hips_world(players[v])
	rec["root"] = Vector2(hips.origin.x, hips.origin.z)


## True while his kick or handball clip is still short of its contact (the ball not yet gone).
func _mid_move(i: int) -> bool:
	var o: Dictionary = _once[i]
	return not o.is_empty() and str(o.get("how", "")) in ["kick", "handball"] and float(o["t"]) < float(o["touch"])


## Start a pair: the take whose tackler comes from nearest where ours is, turned about the
## tacklee. `arrived` when the director's contact has already come (the run-in's pace is set
## each frame in _advance from the time left).
func _start(who: int, v: int, arrived: bool, at := Vector2.INF) -> void:
	for i in [who, v]:
		if not (_in[i] as Dictionary).is_empty():
			_leave(i)
		if not _mid_move(i):
			_once[i] = {}
	var pk: Dictionary = players[who]
	var pv: Dictionary = players[v]
	var far := false
	for i in [who, v]:
		var tok: Vector2 = director.tokens[i]["pos"]
		if _drawn(i).distance_to(tok) > FAR:
			# Still on his way back from an earlier tackle, long after the play moved on: he
			# joins this one from where the director has him.
			(players[i]["node"] as Node3D).position = Vector3(tok.x, 0.0, tok.y)
			_gap[i] = Vector2.ZERO
			_back[i] = Vector2.INF
			far = true
	var hk := _hips_world(pk)
	var hv := _hips_world(pv)
	var K := Vector2(hk.origin.x, hk.origin.z)
	var V := Vector2(hv.origin.x, hv.origin.z)
	var yk := _yaw_of(hk.basis)
	var yv := _yaw_of(hv.basis)
	var ap: AnimationPlayer = pk["anim"]
	var running := is_loop(ap.current_animation)
	var foot := _planted(pk)
	var best := {}
	for name in _pairs:
		if not _any_tackle(name):
			continue
		var e: Dictionary = _pairs[name]
		var cs := float(e["contact_s"])
		# Join the take where its tackler is as far out as ours.
		var lead := _lead(name, (K - V).length())
		if arrived:
			lead = minf(lead, LEAD_MIN)
		elif director.chasing_down():
			lead = minf(lead, CHASE_LEAD)
		var c0 := cs - lead
		var ce := _clip_hips(ap, name + "_tacklee", c0)
		var ck := _clip_hips(ap, name + "_tackler", c0)
		var e2 := Vector2(ce.origin.x, ce.origin.z)
		var k2 := Vector2(ck.origin.x, ck.origin.z)
		var theta := yv - _yaw_of(ce.basis)
		if (K - V).length() > 0.3:
			theta = _yaw_vec(K - V) - _yaw_vec(k2 - e2)
		var turn := wrapf(yv - (theta + _yaw_of(ce.basis)), -PI, PI)
		var score := absf(turn) + 0.1 * absf((K - V).length() - (k2 - e2).length())
		# The take whose tackler has the same foot down as ours runs on in step.
		var feet: Array = _takes[name]["foot"]
		if running and int(feet[clampi(roundi(c0 / STEP), 0, feet.size() - 1)]) != foot:
			score += 0.35
		if best.is_empty() or score < float(best["score"]):
			best = {"name": name, "theta": theta, "turn": turn, "ce": ce, "ck": ck, "c0": c0,
					"cs": cs, "score": score}
	if best.is_empty():
		return
	var name: String = best["name"]
	var P := Transform3D(Basis(Vector3.UP, float(best["theta"])), Vector3.ZERO)
	var ce: Transform3D = best["ce"]
	var ck: Transform3D = best["ck"]
	P.origin = Vector3(V.x, 0.0, V.y) - P.basis * Vector3(ce.origin.x, 0.0, ce.origin.z)
	var pk3 := P * Vector3(ck.origin.x, 0.0, ck.origin.z)
	var wk := Vector3(K.x, 0.0, K.y) - pk3
	var dyk := wrapf(yk - (float(best["theta"]) + _yaw_of(ck.basis)), -PI, PI)
	var rec := {"who": who, "victim": v, "pair": name, "start_t": _clock, "event_t": -1.0,
			"hit_t": -1.0, "lead": float(best["cs"]) - float(best["c0"]),
			"turn_deg": rad_to_deg(float(best["turn"])), "warp_m": wk.length(),
			"warp_deg": rad_to_deg(dyk), "at": at, "contact": Vector2.INF, "root": Vector2.INF,
			"from": K, "stand": V, "far": far}
	if arrived:
		rec["event_t"] = _clock
	tackles.append(rec)
	var pr := {"id": tackles.size(), "name": name, "who": who, "victim": v, "P": P,
			"adj": Transform3D.IDENTITY,
			"c0": float(best["c0"]), "c": float(best["c0"]), "cs": float(best["cs"]),
			"len": float(_pairs[name]["length_s"]), "arrived": arrived, "rec": rec,
			"up": float(_pairs[name].get("up_s", _pairs[name]["length_s"])),
			# A chase-down's momentum (SLIDE_T): the carrier's drawn velocity as the take starts.
			"slide": (_pace[v] as Vector2).limit_length(SLIDE_MAX) if director.chasing_down() else Vector2.ZERO,
			"t0": _clock,
			# Started by frame() this frame: its clock has already been stepped past.
			"fresh": not arrived,
			"roles": {
				who: {"anim": name + "_tackler", "pivot": pk3, "w": wk, "dy": dyk},
				v: {"anim": name + "_tacklee", "pivot": Vector3(V.x, 0.0, V.y), "w": Vector3.ZERO,
						"dy": float(best["turn"])}}}
	for i in [who, v]:
		_in[i] = pr
		if _mid_move(i):
			# Tackled as he kicks or handballs: the tackler comes on at once (never standing
			# waiting), and this man's swing plays on until boot or fist meets the ball, then he
			# joins the take where it has got to (step()).
			continue
		_once[i] = {}
		_snap(i, players[i])
		_back[i] = Vector2.INF
		_gap[i] = Vector2.ZERO
		for m in _looks[i]:
			(m as LookAtModifier3D).active = false
		_eyes[i] = 0.0


## A chase-down that knocks the ball loose starts its own take (see FILM_GAP). True once it has; until then, or when
## the two of them are not where it can take them up, the older takes have the tackle.
func _film_tackle(who: int, v: int, dt: float) -> bool:
	if not director.run_down_spills():
		return false
	var name := ""
	for n in _pairs:
		if str((_pairs[n] as Dictionary).get("when", "")) == "run_down_spill":
			name = n
	if name == "" or _mid_move(who) or _mid_move(v) or not (_in[who] as Dictionary).is_empty() \
			or not (_in[v] as Dictionary).is_empty():
		return false
	var t: Dictionary = _takes[name]
	var run: Array = t["left"]
	var left := director.run_down_left()
	var k := 0
	while k < run.size() and float(run[k]) > left:
		k += 1
	var cs := float(_pairs[name]["contact_s"])
	var c0 := k * STEP
	var hk := _hips_world(players[who])
	var hv := _hips_world(players[v])
	var K := Vector2(hk.origin.x, hk.origin.z)
	var V := Vector2(hv.origin.x, hv.origin.z)
	var pace: Vector2 = _pace[v]
	if left > float(run[0]) or cs - c0 < FILM_LATEST or pace.length() < FILM_PACE \
			or K.distance_to(V) > FILM_GAP or (V - K).dot(pace.normalized()) < 0.8 * K.distance_to(V):
		return false
	var feet := int(int((t["foot"] as Array)[k]) == _planted(players[who])) \
			+ int(int((t["foot_v"] as Array)[k]) == _planted(players[v]))
	if feet < 2 and c0 < FILM_STEP * (0.5 if feet == 1 else 1.0):
		return false   # a step more and he has the same foot down
	# Where this frame's stride brings them: joined where they were last drawn they stood still for a frame.
	K += (director.tokens[who]["vel"] as Vector2) * MatchDirector.TEMPO * dt
	V += (director.tokens[v]["vel"] as Vector2) * MatchDirector.TEMPO * dt
	var ap: AnimationPlayer = players[who]["anim"]
	var ce := _clip_hips(ap, name + "_tacklee", c0)
	var ck := _clip_hips(ap, name + "_tackler", c0)
	var theta := _yaw_vec(pace) - float(t["way"])
	var P := Transform3D(Basis(Vector3.UP, theta), Vector3.ZERO)
	P.origin = Vector3(V.x, 0.0, V.y) - P.basis * Vector3(ce.origin.x, 0.0, ce.origin.z)
	var at_k := P * Vector3(ck.origin.x, 0.0, ck.origin.z)
	var warp := Vector3(K.x, 0.0, K.y) - at_k
	var turn := wrapf(_yaw_of(hv.basis) - (theta + _yaw_of(ce.basis)), -PI, PI)
	var turn_k := wrapf(_yaw_of(hk.basis) - (theta + _yaw_of(ck.basis)), -PI, PI)
	var rec := {"who": who, "victim": v, "pair": name, "start_t": _clock, "event_t": -1.0, "hit_t": -1.0,
			"lead": cs - c0, "turn_deg": rad_to_deg(turn), "warp_m": warp.length(), "warp_deg": rad_to_deg(turn_k),
			"at": Vector2.INF, "contact": Vector2.INF, "root": Vector2.INF, "from": K, "stand": V, "far": false}
	tackles.append(rec)
	# The clip's own pace there, over the next few keys.
	var n := mini(k + 6, run.size() - 1)
	var own := (float(run[k]) - float(run[n])) / maxf((n - k) * STEP, STEP)
	var pr := {"id": tackles.size(), "name": name, "who": who, "victim": v, "P": P, "adj": Transform3D.IDENTITY,
			"c0": c0, "c": c0, "cs": cs, "len": float(_pairs[name]["length_s"]), "arrived": false, "rec": rec,
			"up": float(_pairs[name].get("up_s", _pairs[name]["length_s"])), "slide": Vector2.ZERO, "t0": _clock, "fresh": true, "at": {},
			"film": clampf(pace.length() / maxf(own, 1.0), 1.0, FILM_RATE),
			"roles": {who: {"anim": name + "_tackler", "pivot": at_k, "w": warp, "dy": turn_k},
				v: {"anim": name + "_tacklee", "pivot": Vector3(V.x, 0.0, V.y), "w": Vector3.ZERO, "dy": turn}}}
	for i in [who, v]:
		var role: Dictionary = pr["roles"][i]
		var on := Basis(Vector3.UP, float(role["dy"])) * P.basis \
				* (_clip_hips(ap, role["anim"], c0 + 3.0 * STEP).origin - _clip_hips(ap, role["anim"], c0).origin) \
				* float(pr["film"]) / (3.0 * STEP)
		var going: Vector2 = (director.tokens[i]["vel"] as Vector2) * MatchDirector.TEMPO
		role["go"] = Vector3(going.x - on.x, 0.0, going.y - on.z)
		_once[i] = {}
		_snap(i, players[i], false, true)
		_fit_stride(i, players[i], role["anim"], c0, float(pr["film"]))
		_in[i] = pr
		_back[i] = Vector2.INF
		_gap[i] = Vector2.ZERO
		for m in _looks[i]:
			(m as LookAtModifier3D).active = false
		_eyes[i] = 0.0
	return true


## The film take the loose ball comes out of: still to (`out` false) or already (true). {} when there is none.
func _spilling(out: bool) -> Dictionary:
	for pr in _in:
		if pr.has("film") and _tackle_ball.has(pr["name"]) and str(director.ball["mode"]) == "loose" \
				and (float(pr["c"]) >= float(_tackle_ball[pr["name"]]["out_s"])) == out and float(pr["c"]) < float(pr["up"]):
			return pr
	return {}


## The ball still in his hands though the tackle has landed: the film knocks it out a moment later. As _film_held.
func film_ball() -> Array:
	var pr := _spilling(false)
	return [] if pr.is_empty() else _film_held(int(pr["victim"]))


## A film take has knocked the ball out: "t" clip s ago, going over the ground at "vel" and rising at "up" m/s; until it
## has bounced and rolls ("for" s), its middle is "h" m up ("h0" as it left his hands) and its long axis points along "axis"; the take plays "rate" times as
## fast. {} when none has (Oval3D.sync).
func film_spill() -> Dictionary:
	var pr := _spilling(true)
	if pr.is_empty():
		return {}
	var b: Dictionary = _tackle_ball[pr["name"]]
	var g: Array = b["out_vel"]
	var turn := (pr["adj"] as Transform3D).basis * (pr["P"] as Transform3D).basis
	var t := float(pr["c"]) - float(b["out_s"])
	var out := {"t": t, "vel": turn * Vector3(g[0], 0.0, g[2]), "up": float(g[1]), "rate": _fall_rate(pr)}
	var high: Array = b["out_h"]
	var u := t * float(b["hz"])
	var k := int(u)
	if k < high.size() - 1:
		var a0: Array = b["out_axis"][k]
		var a1: Array = b["out_axis"][k + 1]
		out["h"] = lerpf(high[k], high[k + 1], u - k)
		out["h0"] = float(high[0])
		out["for"] = float(high.size() - 1) / float(b["hz"])
		out["axis"] = turn * Vector3(a0[0], a0[1], a0[2]).normalized().slerp(Vector3(a1[0], a1[1], a1[2]).normalized(), u - k)
	return out


## The ball in the hands of a man in a film take, where the film has it, until it is knocked out: [its place, the way
## its long axis points], in the world; [] when he is in none. From between his palms, where he carried it, over BLEND.
func _film_held(i: int) -> Array:
	if i < 0 or i >= _in.size():
		return []
	var pr: Dictionary = _in[i]
	if pr.is_empty() or int(pr["victim"]) != i or not pr.has("film") or not _tackle_ball.has(pr["name"]):
		return []
	var b: Dictionary = _tackle_ball[pr["name"]]
	var rows: Array = b["off"]
	var u := clampf(float(pr["c"]) * float(b["hz"]), 0.0, rows.size() - 1.0)
	var k := mini(int(u), rows.size() - 2)
	var row := func(key: String) -> Vector3:
		var p0: Array = b[key][k]
		var p1: Array = b[key][k + 1]
		return Vector3(p0[0], p0[1], p0[2]).lerp(Vector3(p1[0], p1[1], p1[2]), u - k)
	var p: Dictionary = players[i]
	var skel: Skeleton3D = p["skel"]
	var hand := (p["node"] as Node3D).transform * _rig * skel.get_bone_global_pose(skel.find_bone(str(b["hand"])))
	var turn := hand.basis.orthonormalized()
	var at: Vector3 = hand.origin + turn * (row.call("off") as Vector3)
	var axis: Vector3 = (turn * (row.call("axis") as Vector3)).normalized()
	var w := smoothstep(0.0, BLEND, _clock - float(pr["t0"]))
	if w < 1.0:
		var palms := _palms(p)
		var xf := (p["node"] as Node3D).transform
		at = (xf * (((palms[0] as Vector3) + (palms[1] as Vector3)) * 0.5)).lerp(at, w)
		var across: Vector3 = (xf.basis * ((palms[1] as Vector3) - (palms[0] as Vector3))).normalized()
		axis = (across if across.dot(axis) >= 0.0 else -across).slerp(axis, w).normalized()
	return [at, axis]


## Pose player i for this frame. holder = the index with the ball in his hands, or -1.
func step(i: int, p: Dictionary, holder: int, pos: Vector2, vel: Vector2, dt: float) -> void:
	if not (_in[i] as Dictionary).is_empty() and not _mid_move(i):
		if not (_once[i] as Dictionary).is_empty():
			# His kick has met the ball: into the take that started round him.
			_once[i] = {}
			_snap(i, p)
		_was[i] = Vector2.INF
		_moving[i] = {}    # a stop, start or turn the take broke into is done with: ended after it, it spun him round
		_free_feet(i)
		_step_pair(i, p, dt, vel)
		return
	var node: Node3D = p["node"]
	var o: Dictionary = _once[i]
	if not o.is_empty():
		o["keep"] = o.has("caught") and holder != i and _clock - float(o["caught"]) < CAUGHT_MAX
	var last := float(o.get("t", 0.0))
	if turning(i):
		last += dt * float(o["rate"])    # no half step at its end: he runs on from its last whole one
	if not o.is_empty() and not o.get("keep", false) \
			and (last >= float(o["end"]) or _off_hands(i, o, holder, pos)):
		# The clip's end (MatchDirector.SCOOPS): the jog eases in over BLEND.
		_end_once(i, dt)
		o = {}
	if o.is_empty() and (_in[i] as Dictionary).is_empty() and _back[i] == Vector2.INF \
			and (_gap[i] == Vector2.ZERO or float(_close[i]) < GAP_CLOSE):
		# Out of one clip and into the next: the last of the ground his mark left him off his spot never
		# holds his kick up. Waiting for it, his kick began six frames late and he whipped round into it.
		node.position = Vector3(pos.x + (_gap[i] as Vector2).x, 0.0, pos.y + (_gap[i] as Vector2).y)
		o = _move_due(i, holder)
		if not o.is_empty():
			# This frame draws the clip's first pose: he has already moved on a frame with his token,
			# and the clip's own step on top was two in one (11 m/s for a frame, 2026-12-22).
			o["t"] = float(o["t"]) - dt * float(o["rate"])
			if turning(i) and _was[i] != Vector2.INF:
				# His token is on the take's own line from this frame: he is drawn on from where he was, at his
				# own pace, and comes round to that line (_run_in).
				o["off"] = (o["off"] as Vector2) + (_was[i] as Vector2) + (_pace[i] as Vector2) * dt \
						- Vector2(node.position.x, node.position.z)
	elif not o.is_empty() and str(o.get("how", "")) != "" and not o.get("arrived", false):
		_steer(i, o, dt)
	var up_now := int(_mate[i]) >= 0      # up out of a tackle a moment ago (_round lets go of his mate once he is clear)
	if _back[i] != Vector2.INF:
		# Off the take's ground (the frame after it ends): he stands where his hips were.
		node.transform = Transform3D(Basis(Vector3.UP, float(_face[i])), node.position)
		(p["ring"] as Node3D).position = Vector3(0.0, 0.03, 0.0)
		_gap[i] = (_back[i] as Vector2) - pos
		_back[i] = Vector2.INF
		if _drift[i] != Vector2.INF:
			_drift[i] -= vel * MatchDirector.TEMPO
		elif float(_close[i]) <= 0.0:
			_close[i] = (_gap[i] as Vector2).length() / GAP_EASE
	elif _drift[i] != Vector2.INF:
		_ease_gap(i, pos, dt)
	var gap: Vector2 = _gap[i]
	if gap != Vector2.ZERO and _drift[i] == Vector2.INF:
		# Back from a tackle, or out of a clip: he runs to his spot.
		var back := SNAP_SETTLE if _settling[i] else clampf(2.0 * gap.length(), minf(float(_close[i]), GAP_CLOSE), GAP_MAX)
		_gap[i] = gap - gap.limit_length(back * dt)
		_round(i, pos, gap, back * dt)
		if _gap[i] == Vector2.ZERO:
			_close[i] = GAP_CLOSE
	_step_round(i, pos, dt)
	if gap != Vector2.ZERO or _gap[i] != Vector2.ZERO:
		node.position = Vector3(pos.x + (_gap[i] as Vector2).x, 0.0, pos.y + (_gap[i] as Vector2).y)
	if not o.is_empty():
		# The clip carries him from where the scoop began (its own run): his token runs the
		# same line at the same pace, and any gap left closes as from a take once it ends.
		var t0 := float(o["t0"])
		var span := float(o["touch"]) - t0
		var k := 1.0 if span <= 0.001 else clampf((float(o["t"]) - t0) / span, 0.0, 1.0)
		if str(o["anim"]) == TURN_CLIP:
			_track_turn(i, p, o, dt)
			if holder == i:
				o.erase("caught")
		elif o.has("face"):
			_track_move(i, o, pos, vel, dt)
		var left: Vector2 = (o["off"] as Vector2) * (1.0 - k)
		if o.has("run"):
			left = _run_in(o, dt)
		var spot: Vector2 = (o["at"] as Vector2) + left
		_gap[i] = spot - pos
		node.position = Vector3(spot.x, 0.0, spot.y)
		_was[i] = Vector2.INF
		_free_feet(i)
		# The clip has him now, not the start, stop or turn he was in: left standing, that move held his pose a
		# second time as the clip ended, at his new facing (42 degrees round in one
		# frame, 2026-12-22; 159 out of the turn take).
		_moving[i] = {}
		_step_once(i, p, o, dt)
		return
	var mv: Dictionary = (director.tokens[i] as Dictionary).get("move", MatchMotion.NO_MOVE)
	if not mv.is_empty() and (gap == Vector2.ZERO or (gap.length() < START_GAP and (up_now or is_same(_moving[i], mv)))) and (p["anim"] as AnimationPlayer).has_animation(str(mv["name"])) \
			and not _pulls_up_askew(i, p, mv):
		_step_move(i, p, mv, dt)
		_arms_on_ball(i, p, i == holder, dt)
		return
	if not (_moving[i] as Dictionary).is_empty():
		# The move is over: the run or the stand eases in from its last pose (BLEND).
		_moving[i] = {}
		_snap(i, p)
		if i == holder:
			_keep_arms(i)
		_keep_boots(i, p, dt)
	# How fast he is drawn moving: his node's move this frame, smoothed (the run must match
	# the turf going under him, whatever moved him: his token, the spacing, a run back).
	# A shove from a man's body (Oval3DBodies) moves him but is not his step: it is left out, so he
	# neither turns to face it nor walks to it.
	var here := Vector2(node.position.x, node.position.z)
	if dt > 0.0 and _was[i] != Vector2.INF:
		var dv: Vector2 = (here - (_was[i] as Vector2) - (bodies.shoved(i) if bodies != null else Vector2.ZERO)) / dt
		if dv.length() < JUMP:
			_pace[i] = (_pace[i] as Vector2).lerp(dv, 1.0 - exp(-dt / PACE_FOLLOW))
	elif dt > 0.0:
		_pace[i] = vel * MatchDirector.TEMPO
	_was[i] = here
	vel = _pace[i]
	var speed := vel.length()
	var ap: AnimationPlayer = p["anim"]
	# He stands with the ball in the same stand as everyone, his arms holding it (_arms_on_ball); without
	# the ball carrier's arms on file, the carry's first frame does.
	var frozen: bool = i == holder and not p.get("holds", false)
	var want := "carry" if frozen else "idle"
	var rate := 0.0 if frozen else 1.0
	# The carrier only runs (carry); a man off the ball walks from WALK_FROM when the gaits loaded.
	var go := RUN_FROM if i == holder or not ap.has_animation("walk") else WALK_FROM
	_still[i] = 0.0 if speed > go else float(_still[i]) + dt
	# A check in his stride (slow for under STOP_HOLD) is still running: he doesn't stand up
	# for three frames and set off again.
	var hold := STOP_HOLD
	if holder >= 0 and holder != i and holder < players.size() and here.distance_to(Vector2((players[holder]["node"] as Node3D).position.x, (players[holder]["node"] as Node3D).position.z)) < CLOSE_IN:
		hold = CLOSE_HOLD
	elif holder == i and is_finite(director.snap_yaw(i)):
		hold = 0.0   # he has pulled up to line up his snap: no foot left hanging in mid-stride
		if (director.tokens[i]["vel"] as Vector2).length() <= MatchDirector.SNAP_WALK + 0.01:
			speed = minf(speed, go)   # and walks to his spot, side-on: a hair over a walk as he caught up, he spun to run at it
	if is_finite(director.mark_yaw(i)) and (director.tokens[i]["vel"] as Vector2).length() < 0.05:
		# On his spot, a step from where he was, he shuffles round to face the kicker: still drawn running, he spun on it.
		speed = 0.0
		hold = 0.0
	var fast := 0.0
	var running: bool = speed > go or (float(_still[i]) < hold
			and is_loop(ap.current_animation) and dt > 0.0)
	# He turns at a footballer's pivot, never through half a turn in one frame. dt 0 (the
	# first draw) sets him facing.
	var turn := TURN * dt if dt > 0.0 else PI
	if running:
		# Off his snap until he runs of his own accord: closing on his spot, he is drawn at a jog for a few steps.
		if (director.tokens[i]["vel"] as Vector2).length() > RUN_FROM:
			_settling[i] = false
		want = "carry" if i == holder else "jog"
		var face := atan2(vel.x, vel.y)
		if i != holder and go < RUN_FROM:
			var g := _gait(ap.current_animation, pos, vel, maxf(speed, go))
			var cur := str(ap.current_animation)
			if g != "" and cur in GAITS and GAIT_WAY[g] != GAIT_WAY[cur] and float(_gait_t[i]) < GAIT_HOLD:
				# Settled into a way of going a moment before changing to another, but at his pace: held to the
				# side-run itself as he pulled up, he hung on one leg for a third of a second (2026-12-23).
				g = _at_pace(cur, cur, speed)
			if g != "":
				want = g
				face = wrapf(face - float(GAIT_WAY[g]), -PI, PI)
		if speed > go:
			var swing := turn
			if dt > 0.0 and not _legs.is_empty():
				swing = (TURN_PLANTED if _held(i) else TURN_AIR) * dt
			if _settling[i] and dt > 0.0:
				swing = minf(swing, SNAP_TURN * dt)   # a few steps off his snap: round a step at a time, till he runs
			node.rotation.y = rotate_toward(node.rotation.y, face, swing)
		var least := RUN_FROM if want in ["jog", "carry"] else go
		rate = clampf(maxf(speed, least) / loop_speed(want, p), RATE_MIN, RATE_MAX)
		fast = _fast_share(want, speed, ap)
		if fast > 0.0:
			# In step: one stride of the blend covers the blend of the two strides, so the loop
			# plays as many strides a second as his pace needs.
			var x := fast * FAST_STEPS
			var k := mini(int(x), FAST_STEPS - 1)
			var stride := lerpf(float(_fast_stride[k]), float(_fast_stride[k + 1]), x - k) * float(p.get("leg", 1.0))
			rate = clampf(speed / stride * ap.get_animation(want).length, RATE_MIN, RATE_MAX)
	elif is_finite(director.mark_yaw(i)):
		# Standing the mark for a snap: he shuffles round to face it, then is still and only his head goes with the kicker.
		node.rotation.y = rotate_toward(node.rotation.y, director.mark_yaw(i), SNAP_TURN * dt if dt > 0.0 else PI)
	elif i != holder:
		# Standing: face the ball (the carrier keeps his heading).
		var to: Vector2 = (director.ball["pos"] as Vector2) - pos
		if to.length() > 0.5:
			# Just off his snap he turns after the ball as he turned to line it up, a step at a time.
			node.rotation.y = rotate_toward(node.rotation.y, atan2(to.x, to.y),
					minf(turn, SNAP_TURN * dt) if _settling[i] and dt > 0.0 else turn)
	elif is_finite(director.snap_yaw(i)):
		# Lining up a snap: side-on to the goal, the way its run-up goes, waiting as its clip starts.
		node.rotation.y = rotate_toward(node.rotation.y, director.snap_yaw(i), SNAP_TURN * dt if dt > 0.0 else PI)
		if _moments.has(_snap_clip(i)):
			want = _snap_clip(i)
			rate = 0.0   # on its first picture until he goes
	var same: bool = ap.current_animation == want or GAIT_WAY.get(str(ap.current_animation), -1.0) == GAIT_WAY.get(want, -2.0)
	_gait_t[i] = float(_gait_t[i]) + dt if same else 0.0
	if ap.current_animation != want:
		# Spread over the loop (the stand most of all) so a standing line doesn't sway in step.
		var at := fmod(float(i) * 1.37, maxf(ap.get_animation(want).length, 0.001)) if ap.has_animation(want) else 0.0
		var was := str(ap.current_animation)
		if is_loop(was) and is_loop(want) and _lift.has(was) and _lift.has(want):
			# From one gait to another in step: the new loop joins at the same point of the
			# stride (the left foot as far from lifting), so no foot jumps. One play of a loop
			# holds several strides (the run with the ball), so it is counted in strides.
			var u := (ap.current_animation_position / maxf(ap.current_animation_length, 0.001) - float(_lift[was])) \
					* float(_cycles.get(was, 1)) / float(_cycles.get(want, 1))
			at = fposmod(u + float(_lift[want]), 1.0) * ap.get_animation(want).length
		elif running and was != "" and was != "idle" and ap.has_animation(was) and ap.has_animation(want):
			at = _in_step(p, was, ap.current_animation_position, want, rate)
		elif want == "carry" and _hold_now(i, p).x > 0.0:
			# Out of a stand with the ball in his hands: his arms carry on from there.
			at = _hold_now(i, p).y
		if was in ["idle", SNAP, SNAP_LEFT] or is_loop(was):
			# Running to standing and back eases over BLEND: the capture's stride is too real to
			# cut from mid-air to a stand in one frame.
			_snap(i, p)
			if i == holder:
				_keep_arms(i)
		ap.play(want)
		ap.seek(fmod(at, ap.current_animation_length), false)
	if want in ["carry", SNAP, SNAP_LEFT] and rate == 0.0:
		# Standing with the ball and no ball carrier's arms on file: the carry's first frame. Lining up a snap: its
		# clip's first.
		ap.seek(0.0, false)
	# A zero step leaves a freshly played pose unapplied (a standing holder kept the idle
	# arms), so a still pose still advances by a sliver.
	ap.advance(maxf(dt * rate, 1e-4))
	_rate[i] = rate
	_fast[i] = fast if _sprint_of(ap.current_animation) != "" else 0.0
	if float(_fast[i]) > 0.0:
		_blend_fast(p, float(_fast[i]))
	_ease(i, p, dt)
	if (_blend[i] as Dictionary).has("hips_at"):
		# Out of the turn take: his hips are where it was taking them, wherever the stride he goes on in has them.
		var hips := _hips_world(p).origin
		var miss := (_blend[i]["hips_at"] as Vector2) - Vector2(hips.x, hips.z)
		(_blend[i] as Dictionary).erase("hips_at")
		_gap[i] += miss
		node.position += Vector3(miss.x, 0.0, miss.y)
		_was[i] = here + miss
	_off_turf(i, p, SOLE_IN)
	if ap.current_animation in ["carry", SNAP, SNAP_LEFT]:
		_holding[i] = 0.0   # the clip's own arms hold it
	else:
		_arms_on_ball(i, p, i == holder, dt)
	_plant(i, p, dt, not running)
	_take_hands(i, p, holder, dt)
	_look_at_ball(i, i == holder, dt)
	_tell_token(i, p, running and is_loop(ap.current_animation))


## Out of a move's clip and into a run: the place in the run's loop where his legs are nearest to where the
## clip has them at `at`, and to how they were moving. Joined at any place, as it was, his legs crossed
## from one stride to the opposite one and all but stood still for the length of BLEND.
func _in_step(p: Dictionary, was: String, at: float, want: String, rate: float) -> float:
	var ap: AnimationPlayer = p["anim"]
	var skel: Skeleton3D = p["skel"]
	var a := ap.get_animation(was)
	var b := ap.get_animation(want)
	var ta := _bone_tracks(was, a, skel)
	var tb := _bone_tracks(want, b, skel)
	var legs := []
	for name in ["thigh_l", "thigh_r", "calf_l", "calf_r"]:
		var bone := skel.find_bone(name)
		if ta.has(bone) and tb.has(bone):
			legs.append([int(tb[bone]), a.rotation_track_interpolate(int(ta[bone]), at),
					a.rotation_track_interpolate(int(ta[bone]), maxf(at - STEP_BACK * MOVE_SPEED, 0.0))])
	var best := 0.0
	var least := INF
	for k in range(STEP_TRIES):
		var s := b.length * float(k) / STEP_TRIES
		var miss := 0.0
		for leg in legs:
			miss += (leg[1] as Quaternion).angle_to(b.rotation_track_interpolate(leg[0], s))
			miss += (leg[2] as Quaternion).angle_to(b.rotation_track_interpolate(leg[0], fposmod(s - STEP_BACK * rate, b.length)))
		if miss < least:
			least = miss
			best = s
	return best


## Out of his run and into a move: the run under the ease (_snap) keeps its own pace, and hurries (or holds back
## up to STRIDE_BACK of a stride) onto the stride the move is in by the end of BLEND. It comes on whatever
## foot he is: joined on the wrong one, his feet bunched up under him for a tenth of a second. Into the turn take
## he goes the shorter way round: hurried through three quarters of a stride, his boot went 40 cm in a picture. A filmed tackle
## waits for one of the two men's strides, not for both. `speed`: clip s to a picture s.
func _fit_stride(i: int, p: Dictionary, clip: String, t0: float, speed := MOVE_SPEED) -> void:
	var b: Dictionary = _blend[i]
	var run := str(b["src"])
	if run == "" or not is_loop(run) or run == "idle" or (_pace[i] as Vector2).length() <= RUN_FROM:
		return
	var rate := float(_rate[i])
	var length := (p["anim"] as AnimationPlayer).get_animation(run).length
	var stride := length / float(_cycles.get(run, 1))
	var there := _in_step(p, clip, t0 + BLEND * speed, run, rate)
	b["rate"] = rate
	var back := 0.5 if clip == TURN_CLIP else STRIDE_BACK
	b["fit"] = wrapf(there - float(b["st"]) - BLEND * rate, -back * stride, (1.0 - back) * stride)


## What the token's next move reads off the body (MatchMotion._pick_move): the way he faces (a start's
## angle is measured from it) and, running, the foot on the turf (a stop's LU or RU version).
func _tell_token(i: int, p: Dictionary, running: bool) -> void:
	var tok: Dictionary = director.tokens[i]
	tok["face"] = (p["node"] as Node3D).rotation.y
	tok["foot"] = _planted(p) if running and not _legs.is_empty() else -1


## Just off his snap he drifts to a stop facing another way than he goes: put in a stop's clip there, which goes the way it
## faces, he spun 103 degrees in one picture. Past ASKEW he pulls up as he is.
func _pulls_up_askew(i: int, p: Dictionary, mv: Dictionary) -> bool:
	if not _settling[i] or is_same(_moving[i], mv) or not str(mv["name"]).begins_with("stop_"):
		return false
	var h: Vector2 = mv["h"]
	return absf(angle_difference((p["node"] as Node3D).rotation.y, atan2(h.x, h.y) + MatchMotion.move_at(str(mv["name"]), float(mv["c"])).z)) > ASKEW


## A start, stop or turn (MatchMotion's move): the clip at the token's clip time, his facing the run it
## began on turned by the clip's own, his node on the token (which runs the clip's ground path). The pose
## he was in eases into it over BLEND.
func _step_move(i: int, p: Dictionary, mv: Dictionary, dt: float) -> void:
	var ap: AnimationPlayer = p["anim"]
	var name := str(mv["name"])
	if not is_same(_moving[i], mv):
		# Let out of a take the frame before (_leave), the pose he is in is held already, as he stood in the take. Held
		# again now that his node has been put under him, his hips went round with it: up to 96 degrees in one picture.
		if (_blend[i] as Dictionary).is_empty() or float((_blend[i] as Dictionary)["t"]) > 0.0:
			# Setting off with a boot held on the turf, or hardly into the stand he was in: from the pose he is drawn
			# in. From the stand's own, that boot jumped 21 cm, or his head 15, in one frame (2026-12-22). Never into a
			# turn or a stop: a run frozen as drawn is dragged along the turf (2.15 m of slide against 1.42, 2026-12-23).
			_snap(i, p, name.begins_with("start_") and (_held(i) or not (_blend[i] as Dictionary).is_empty()))
		_moving[i] = mv
		_keep_arms(i)
		ap.play(name)
	elif ap.current_animation != name:
		# The same move carried on in another clip (the ruck who lost the tap: ruck_win into ruck_loss,
		# the two the same frames up to the switch).
		ap.play(name)
	var c := float(mv["c"])
	var h: Vector2 = mv["h"]
	var node: Node3D = p["node"]
	node.rotation.y = wrapf(atan2(h.x, h.y) + MatchMotion.move_at(name, c).z, -PI, PI)
	ap.seek(minf(c, ap.current_animation_length), true)
	_ease(i, p, dt)
	_off_turf(i, p)
	var here := Vector2(node.position.x, node.position.z)
	if dt > 0.0 and _was[i] != Vector2.INF:
		_pace[i] = (here - (_was[i] as Vector2)) / dt
	_was[i] = here
	# The move's clip carries his feet: no foot locks.
	_free_feet(i)
	_still[i] = 0.0
	_look_at_ball(i, false, dt)
	(director.tokens[i] as Dictionary)["face"] = node.rotation.y


## Just out of _snap: his arms stay on the ball as they were, if they were, for _arms_on_ball to go on from.
func _keep_arms(i: int) -> void:
	_holding[i] = float(_blend[i]["hold"])
	_holding_at[i] = float(_blend[i]["hold_at"])


## The pack's stand, starts, stops and turns are a man's with nothing in his hands: his arms hang or swing
## free of the ball. While the ball is his (`mine`) his arms are the ball carrier's instead
## (Oval3D.CARRY_GLB), held as they were in his stride, eased on as he gathers it and off as it goes.
func _arms_on_ball(i: int, p: Dictionary, mine: bool, dt: float) -> void:
	if not p.get("holds", false):
		return
	if float(_holding[i]) <= 0.0:
		_holding_at[i] = CARRY_SET
	_holding[i] = move_toward(float(_holding[i]), 1.0 if mine else 0.0, dt / BLEND)
	var w := smoothstep(0.0, 1.0, float(_holding[i]))
	if w <= 0.0:
		return
	var skel: Skeleton3D = p["skel"]
	var a := (p["anim"] as AnimationPlayer).get_animation("carry")
	var tr := _bone_tracks("carry", a, skel)
	for bone in tr:
		if bone is int and _is_arm(skel.get_bone_name(bone)):
			var q := a.rotation_track_interpolate(int(tr[bone]), float(_holding_at[i]))
			skel.set_bone_pose_rotation(bone, skel.get_bone_pose_rotation(bone).slerp(q, w))


## A bone of either arm, collarbone to fingertips.
static func _is_arm(bone: String) -> bool:
	for part in ["clavicle", "arm_", "hand_", "thumb_", "index_", "middle_", "ring_", "pinky_"]:
		if bone.contains(part):
			return true
	return false


## A scoop at the ball: the clip at its time, facing where the ball lay when it began.
func _step_once(i: int, p: Dictionary, o: Dictionary, dt: float) -> void:
	if str(o.get("how", "")) == "mark" and not o.get("arrived", false) and director.catch_due(i).is_empty():
		# The ball has come down (its flight is over) but the director still has him running the
		# last of the way onto it: the mark is his now, his hands at it this frame (eased, as a
		# late touch). He plays it out and keeps the ball until the director hands it to him,
		# never standing frozen with his hands up nor the ball waiting in the air for him.
		_arrive(i, o)
		o["rate"] = MOVE_SPEED
		o["caught"] = _clock
		o["keep"] = true
	var turning := str(o["anim"]) == TURN_CLIP
	if turning and str(o["how"]) == "handball" and float(o["t"]) >= float(o["touch"]):
		o["rate"] = MOVE_SPEED    # away: he runs on at his own pace
	var t := float(o["t"]) + dt * float(o.get("rate", 1.0))
	if o.has("caught") and o.get("keep", false):
		t = minf(t, float(o["end"]))
	if o.has("kick_at"):
		t = _snap_time(i, o, dt)
	elif str(o.get("how", "")) != "" and not o.get("arrived", false) \
			and t > float(o["touch"]) + (TURN_LATE if turning else -HOLD_SHORT):
		# The director's hold ran longer than its estimate: he waits a frame short of the contact
		# (boot or hands not through the ball before the ball leaves or arrives).
		o["held"] = float(o.get("held", 0.0)) + dt
		t = maxf(float(o["t"]), float(o["touch"]) - HOLD_SHORT)
	var met: bool = o.has("kick_at") and float(o["t"]) < float(o["touch"]) and t >= float(o["touch"]) and o["arrived"]
	if o.get("arrived", false) and not o.has("kick_at") and float(o["t"]) < float(o["touch"]) and t > float(o["touch"]) - 0.25 * (t - float(o["t"])):
		t = float(o["touch"])   # the contact itself is always drawn, once: never stepped over nor stopped just short of
	o["last"] = t - float(o["t"])
	o["t"] = t
	if o.get("arrived", false) and t >= float(o["touch"]):
		# The hurry was only to the contact (_arrive): the follow-through runs at the clip's own pace.
		# Left hurrying, every kick's was played 1.6 times too fast (measured 2026-12-22).
		o["rate"] = MOVE_SPEED
	if turning and str(o["how"]) == "mark" and t >= float(o["touch"]):
		_turn_on(o)
	var ap: AnimationPlayer = p["anim"]
	(p["node"] as Node3D).rotation.y = float(o.get("face", o["yaw"]))
	if ap.current_animation != str(o["anim"]):
		ap.play(str(o["anim"]))
	if met:
		# His boot met the ball between the last picture and this one: how he was then, for the slow replay.
		ap.seek(float(o["touch"]), true)
		_ring_under(p)
		strike = {"who": i, "ago": t - float(o["touch"]), "pose": pose(p)}
	ap.seek(minf(float(o["t"]), ap.current_animation_length), true)
	_rate[i] = 1.0
	_ease(i, p, dt)
	_off_turf(i, p)
	# The clip carries his hips off its origin (a kick's run-through, a scoop): his ring stays
	# under him, as in a take.
	_ring_under(p)
	# In the turn, and through a kick solved off film, his eyes go where the real man's went.
	_look_at_ball(i, turning or _kick_ball.has(str(o["anim"])), dt)


## His club ring under his hips.
func _ring_under(p: Dictionary) -> void:
	var hips := _rig * (p["skel"] as Skeleton3D).get_bone_global_pose(_pelvis)
	(p["ring"] as Node3D).position = Vector3(hips.origin.x, 0.03, hips.origin.z)


## Into a clip on whatever foot he is: part way from one pose to the other a leg hangs straighter than in either,
## and put his boot 10 cm through the turf (measured 2026-12-23). Its knee bends until the boot is on it.
## `slack`: how far under (m) it may stay.
func _off_turf(i: int, p: Dictionary, slack := 0.0) -> void:
	if (_blend[i] as Dictionary).is_empty() or _legs.is_empty() or _floor[0] == INF:
		return
	var skel: Skeleton3D = p["skel"]
	var g := skel.global_transform
	for f in range(2):
		var y := (g * skel.get_bone_global_pose(_legs[f][3]).origin).y - (p["node"] as Node3D).global_position.y
		var low := float(_floor[f]) * float(p.get("leg", 1.0)) - y - slack
		if low > 0.0:
			_reach(skel, g, _legs[f], Vector3.UP * low, 0.0)


## The clip second a snap is at. It runs on the director's own clock (MOVE_SPEED is his TEMPO), so the boot gets to
## the ball the moment he lets it go: no picture held short of the ball, and no jump to it.
func _snap_time(i: int, o: Dictionary, dt: float) -> float:
	var c := float(o["touch"])
	var on := float(o["t"]) + dt * MOVE_SPEED
	if o["arrived"]:
		return maxf(on, c)
	var due := director.dispose_due(i)
	return minf(on, c) if due.is_empty() else clampf(c - float(due["left"]) * MOVE_SPEED, float(o["t"]), c)


## Figure `f` as he is drawn now, for a replay: his node, his bones' turns, his hips' own place (a kick, a mark or a
## scoop runs them off his spot, the root never moves) and his ring's.
static func pose(f: Dictionary) -> Array:
	var skel: Skeleton3D = f["skel"]
	var rots := []
	for b in range(skel.get_bone_count()):
		rots.append(skel.get_bone_pose_rotation(b))
	return [(f["node"] as Node3D).transform, rots, skel.get_bone_pose_position(skel.find_bone("pelvis")),
			(f["ring"] as Node3D).position]


## Once his hands have been to it, a ball that has come off them and rolled on ends his scoop:
## he is not left reaching down to the turf for it (seed 31: 0.6 s after a knock, director
## 2026-11-16: "the ball never moves without a man's hands on it", nor do his hands without it).
func _off_hands(i: int, o: Dictionary, holder: int, pos: Vector2) -> bool:
	if holder == i or o.has("kick_at") or float(o["t"]) < float(o["touch"]) + KNOCK_UP or turning(i):
		return false    # (in the turn take he has handballed it: he plays the rest out)
	var b: Dictionary = director.ball
	return str(b["mode"]) in ["loose", "dead"] and (b["pos"] as Vector2).distance_to(pos) > KNOCK_OFF


## Out of the scoop: like the end of a take, he is where its hips left him and eases into
## running or standing, never a slide back.
func _end_once(i: int, dt := 0.0) -> void:
	var p: Dictionary = players[i]
	var spot: Vector2 = (_once[i] as Dictionary)["at"]
	(p["node"] as Node3D).position = Vector3(spot.x, 0.0, spot.y)  # where his last pose was drawn
	var hips := _hips_world(p)
	_snap(i, p)
	var clip := str((_once[i] as Dictionary)["anim"])
	if (p["anim"] as AnimationPlayer).current_animation == clip:
		# The clip runs on under the ease, so he runs out of it: a held last pose stopped his legs.
		_blend[i]["src"] = clip
		_blend[i]["st"] = float((_once[i] as Dictionary)["t"])
		_blend[i]["pace"] = MOVE_SPEED
	_face[i] = float((_once[i] as Dictionary).get("face", (_once[i] as Dictionary)["yaw"]))
	if turning(i):
		_face[i] = _yaw_of(hips.basis)    # he has turned round in it
	_back[i] = Vector2(hips.origin.x, hips.origin.z)
	_settling[i] = (_once[i] as Dictionary).has("kick_at")
	if turning(i):
		# This frame he goes on as he was going, not a frame on the spot, and his gap closes from that pace (step).
		_drift[i] = _turn_pace(p, float((_once[i] as Dictionary)["t"]), float((_once[i] as Dictionary)["face"]))
		_back[i] += _drift[i] * dt
		_blend[i]["hips_at"] = _back[i]
	else:
		_close[i] = 0.0   # worked out from how far that is (step)
	_once[i] = {}


## Out of the turn take: the ground between him and his spot closes from the pace the take left him at (a
## critically damped spring, DRIFT).
func _ease_gap(i: int, pos: Vector2, dt: float) -> void:
	var gap: Vector2 = _gap[i]
	var pull: Vector2 = (_drift[i] as Vector2) + gap * DRIFT
	var fade := exp(-DRIFT * dt)
	_gap[i] = (gap + pull * dt) * fade
	_drift[i] = ((_drift[i] as Vector2) - pull * DRIFT * dt) * fade
	_round(i, pos, gap, gap.distance_to(_gap[i]))
	if (_gap[i] as Vector2).length() < 0.01 and (_drift[i] as Vector2).length() < 0.2:
		_gap[i] = Vector2.ZERO
		_drift[i] = Vector2.INF


## How his hips travel over the ground (m/s of the picture) at clip second `t` of the turn take, turned by `face`.
func _turn_pace(p: Dictionary, t: float, face: float) -> Vector2:
	var run := _clip_hips(p["anim"], TURN_CLIP, t).origin - _clip_hips(p["anim"], TURN_CLIP, t - STEP).origin
	return Vector2(run.x, run.z).rotated(-face) * (p["skel"] as Skeleton3D).motion_scale / STEP * MOVE_SPEED


## A man in a pair: the take at the pair's clip time, placed by the pair (and, over the run-in,
## the correction from where he really was), his club ring under his hips.
func _step_pair(i: int, p: Dictionary, dt: float, vel := Vector2.ZERO) -> void:
	var pr: Dictionary = _in[i]
	var role: Dictionary = pr["roles"][i]
	var ap: AnimationPlayer = p["anim"]
	var c := minf(float(pr["c"]), float(pr["len"]))
	if ap.current_animation != role["anim"]:
		ap.play(role["anim"])
	ap.seek(c, true)
	var f := 0.0
	# In place by the first hand on him: a filmed take's comes before the bodies meet, and a man still short of his
	# place there had it 8 cm inside the other's back.
	var there := float((_pairs[pr["name"]] as Dictionary).get("touch_s", pr["cs"]))
	if there > float(pr["c0"]):
		f = 1.0 - smoothstep(float(pr["c0"]), there, c)
	var pivot: Vector3 = role["pivot"]
	var warp := Transform3D(Basis(Vector3.UP, float(role["dy"]) * f), pivot + (role["w"] as Vector3) * f) \
			* Transform3D(Basis.IDENTITY, -pivot)
	var node: Node3D = p["node"]
	node.transform = (pr["adj"] as Transform3D) * warp * (pr["P"] as Transform3D)
	var sv: Vector2 = pr.get("slide", Vector2.ZERO)
	if sv != Vector2.ZERO:
		var u := clampf((_clock - float(pr["t0"])) / SLIDE_T, 0.0, 1.0)
		var s := sv * (SLIDE_T / 3.0) * (1.0 - pow(1.0 - u, 3.0))
		node.transform.origin += Vector3(s.x, 0.0, s.y)
	if pr.has("film"):
		# The figure's hips go as far as his legs are long (Skeleton3D.motion_scale): over a run of 9 m two men of
		# different heights would come apart by a foot. Each goes over the ground as the film did.
		var own := _clip_hips(ap, role["anim"], c).origin * (1.0 - (p["skel"] as Skeleton3D).motion_scale)
		node.transform.origin += node.transform.basis * Vector3(own.x, 0.0, own.z)
		var e := clampf((_clock - float(pr["t0"])) / FILM_EASE, 0.0, 1.0)
		node.transform.origin += (role["go"] as Vector3) * FILM_EASE * e * (1.0 - e) * (1.0 - e)
	_ease(i, p, dt)
	var hips := _rig * (p["skel"] as Skeleton3D).get_bone_global_pose(_pelvis)
	(p["ring"] as Node3D).position = Vector3(hips.origin.x, 0.03, hips.origin.z)
	if pr.has("film"):
		# The way he faces as he gets up: his start out of it is picked by this. By the way he ran in, he was sent off
		# round the wrong way and swung back.
		(director.tokens[i] as Dictionary)["face"] = _yaw_of((p["node"] as Node3D).basis * hips.basis)
	# Up off the ground (the pair's up_s), he goes as soon as the play wants him: the rest of
	# the clip is the two of them standing (MatchDirector.TAKE_UP lets him move from then).
	# Nearly up, with the director already sending him (MatchDirector.TAKE_UP passed), he goes
	# now rather than finishing the clip while his man runs off (3D bug bash: 4 m behind in
	# ball-up packs).
	var up := float(pr["up"])
	if not director._on_feet(i):
		up = INF
	elif float(pr["c"]) >= float(pr["cs"]) and not pr.has("film"):      # that early in a filmed get-up he is still down
		up -= UP_EARLY
	if float(pr["c"]) >= float(pr["len"]) or (float(pr["c"]) >= minf(up, float(pr["up"])) and vel.length() > MOVE_OFF):
		_leave(i)


## Out of the pair: he stands where the take left him, facing as his hips do, and eases into
## running or standing from there. The node moves there on his next step, once the clip that
## follows has his hips back over his feet: moved now, this frame's pose (the take's hips,
## metres off the take's origin) was drawn that far off, beside the camera for one frame.
func _leave(i: int) -> void:
	var p: Dictionary = players[i]
	var hips := _hips_world(p)
	_snap(i, p)
	_face[i] = _yaw_of(hips.basis)
	_back[i] = Vector2(hips.origin.x, hips.origin.z)
	_drift[i] = Vector2.INF
	_close[i] = GAP_CLOSE
	var pr: Dictionary = _in[i]
	_mate[i] = -1
	if not pr.is_empty():
		_mate[i] = int(pr["victim"]) if int(pr["who"]) == i else int(pr["who"])
	_in[i] = {}


## On the run back from a take he goes round the other man of it, never through him: the
## straight line to his spot can cross the man still getting up beside him (3d view 2,
## 2026-11-15: their hips came 0.18 m apart). `step_len` is how far he runs this frame.
func _round(i: int, pos: Vector2, pull: Vector2, step_len: float) -> void:
	var m := int(_mate[i])
	if m < 0:
		return
	if (_gap[i] as Vector2) == Vector2.ZERO:
		_mate[i] = -1
		return
	var them: Vector2
	if _back[m] != Vector2.INF:
		them = _back[m]
	elif not (_in[m] as Dictionary).is_empty():
		_mate[i] = -1  # he is in a new take: that one keeps the two apart
		return
	else:
		them = (director.tokens[m]["pos"] as Vector2) + (_gap[m] as Vector2)
	if pos.distance_to(them) < APART:
		_mate[i] = -1  # his own spot is beside him: the director keeps those apart
		return
	var me: Vector2 = pos + (_gap[i] as Vector2)
	var off := me - them
	if off.length() >= APART:
		return
	var out := off.normalized() if off.length() > 0.01 else Vector2.RIGHT.rotated(float(i))
	# Round the side he is already heading, so a run straight at him still gets past.
	var side := Vector2(-out.y, out.x)
	if side.dot(-pull) < 0.0:
		side = -side
	_gap[i] = them + out * APART + side * step_len * 0.5 - pos


## Hold the pose he is in now, to ease out of over BLEND (_ease). `as_drawn` keeps it as it is even out of
## a stand or a run, whose clip otherwise plays on under the ease. `run_on`: a man still easing into his run keeps that
## run going under the ease too, the pose he is in laid over it, so that his strides can be fitted (_fit_stride).
func _snap(i: int, p: Dictionary, as_drawn := false, run_on := false) -> void:
	# Still easing out of a clip or a gait: he goes on from the pose he is drawn in, not from the one he had
	# hardly begun (out of a standing kick he stood bolt upright in one frame, his feet 1.3 m apart from
	# where they were, measured 2026-12-22; from the run to backing off to the run in a tenth of a second a
	# boot jumped 72 cm, 2026-12-23).
	var easing: bool = not (_blend[i] as Dictionary).is_empty()
	var skel: Skeleton3D = p["skel"]
	var hold := _hold_now(i, p)
	var rots := []
	for b in range(skel.get_bone_count()):
		rots.append(skel.get_bone_pose_rotation(b))
	_blend[i] = {"rots": rots, "hips": skel.get_bone_pose_position(_pelvis),
			"yaw": (p["node"] as Node3D).rotation.y, "t": 0.0, "src": "", "hold": hold.x, "hold_at": hold.y,
			"own_arms": float(_holding[i]) > 0.0}
	_holding[i] = 0.0
	if as_drawn or (easing and not run_on):
		return
	var ap: AnimationPlayer = p["anim"]
	if (_in[i] as Dictionary).is_empty() and (ap.current_animation == "idle" or is_loop(ap.current_animation)):
		# Out of running or standing: that clip keeps playing under the ease, so his legs keep
		# stepping as they were instead of a frozen stride dragging along the turf.
		_blend[i]["src"] = ap.current_animation
		_blend[i]["st"] = ap.current_animation_position
		# Sprinting out of the run: the sprint stays laid over it while he eases out.
		_blend[i]["fast"] = float(_fast[i]) if _sprint_of(ap.current_animation) != "" else 0.0
		if taking(i):
			_blend[i]["arms"] = rots
		if easing:
			var under := _under(p, _blend[i])
			var off := []
			for k in range(rots.size()):
				off.append((under[0][k] as Quaternion).inverse() * (rots[k] as Quaternion))
			_blend[i]["off"] = off
			_blend[i]["hips_off"] = skel.get_bone_pose_position(_pelvis) - (under[1] as Vector3)


## How much of the pose man p is in is the ball carrier's hold, 0 to 1 (Oval3D seats the ball in his hands
## by it), and how many seconds into the run with the ball his arms are.
func carry_hold(p: Dictionary) -> Vector2:
	for i in range(players.size()):
		if is_same(players[i], p):
			return _hold_now(i, p)
	return Vector2.ZERO


## carry_hold for player i: all of it while he runs with the ball, his arms' share of it in a stand, a
## start, stop or turn, and what is left of it while he eases into or out of either.
func _hold_now(i: int, p: Dictionary) -> Vector2:
	var ap: AnimationPlayer = p["anim"]
	var b: Dictionary = _blend[i]
	var w := 1.0 if b.is_empty() else smoothstep(0.0, BLEND, float(b["t"]))
	if ap.current_animation == "carry":
		return Vector2(lerpf(float(b.get("hold", 0.0)), 1.0, w), ap.current_animation_position)
	if float(_holding[i]) > 0.0:
		return Vector2(smoothstep(0.0, 1.0, float(_holding[i])), float(_holding_at[i]))
	if b.is_empty():
		return Vector2.ZERO
	return Vector2(float(b["hold"]) * (1.0 - w), float(b["st"] if str(b["src"]) == "carry" else b["hold_at"]))


## What he eases out of now: [each bone's turn, his hips]. The held pose, or the clip that plays on under it.
func _under(p: Dictionary, b: Dictionary) -> Array:
	var skel: Skeleton3D = p["skel"]
	var rots: Array = b["rots"]
	var hips_from: Vector3 = b["hips"]
	var src := str(b["src"])
	if src != "":
		var a := (p["anim"] as AnimationPlayer).get_animation(src)
		var tr := _bone_tracks(src, a, skel)
		rots = rots.duplicate()
		for bone in tr:
			# Arms laid on the ball over the clip (_arms_on_ball) ease from where they were, not the clip's.
			if bone is int and not (b["own_arms"] and _is_arm(skel.get_bone_name(bone))):
				rots[bone] = a.rotation_track_interpolate(int(tr[bone]), float(b["st"]))
		if int(tr["hips"]) >= 0:
			hips_from = a.position_track_interpolate(int(tr["hips"]), float(b["st"])) * skel.motion_scale
		var fast := float(b.get("fast", 0.0))
		if fast > 0.0:
			var sa := (p["anim"] as AnimationPlayer).get_animation(_sprint_of(src))
			var st := _fast_time(p["anim"], src, float(b["st"]))
			var sprint_tr := _bone_tracks(_sprint_of(src), sa, skel)
			for bone in sprint_tr:
				if bone is int:
					rots[bone] = (rots[bone] as Quaternion).slerp(sa.rotation_track_interpolate(int(sprint_tr[bone]), st), fast)
			if int(sprint_tr["hips"]) >= 0:
				hips_from = hips_from.lerp(sa.position_track_interpolate(int(sprint_tr["hips"]), st) * skel.motion_scale, fast)
		if b.has("off"):
			var on := 1.0 - smoothstep(0.0, BLEND, float(b["t"]))
			for k in range(rots.size()):
				rots[k] = (rots[k] as Quaternion) * Quaternion.IDENTITY.slerp(b["off"][k], on)
			hips_from += (b["hips_off"] as Vector3) * on
	return [rots, hips_from]


## Ease from the held pose into the one the clip just set. The hips keep the clip's place on
## the ground (the node carries that) and their facing in the world, so nobody spins or slides.
## From one loop to another they ease over the ground too: each has them a few centimetres before or behind the
## node (4 cm from the run to the run with the ball, a hitch in one picture).
func _ease(i: int, p: Dictionary, dt: float) -> void:
	var b: Dictionary = _blend[i]
	if b.is_empty():
		return
	b["t"] = float(b["t"]) + dt
	var w := smoothstep(0.0, BLEND, float(b["t"]))
	if w >= 1.0:
		_blend[i] = {}
		return
	var skel: Skeleton3D = p["skel"]
	var src := str(b["src"])
	if src != "":
		var length := (p["anim"] as AnimationPlayer).get_animation(src).length
		if b.has("pace"):
			b["st"] = minf(float(b["st"]) + dt * float(b["pace"]), length)
		else:
			var hurry := float(b.get("fit", 0.0)) * (w - smoothstep(0.0, BLEND, float(b["t"]) - dt))
			b["st"] = fposmod(float(b["st"]) + dt * float(b.get("rate", _rate[i])) + hurry, maxf(length, 0.001))
			b["hurried"] = float(b.get("hurried", 0.0)) + hurry
	var from := _under(p, b)
	var rots: Array = from[0]
	var hips_from: Vector3 = from[1]
	if (_in[i] as Dictionary).has("film") and src != "" and b.has("hurried"):
		# His legs hurry onto the take's stride; his hips go on up and down as they were (hurried too, they dropped 6 cm
		# in a picture).
		var own := b.duplicate()
		own["st"] = fposmod(float(b["st"]) - float(b["hurried"]), maxf((p["anim"] as AnimationPlayer).get_animation(src).length, 0.001))
		hips_from = _under(p, own)[1]
	for k in _arms + _spine if b.has("arms") and not (taking(i) and _on_legs(i)) else []:
		rots[k] = (b["arms"] as Array)[k]
	for k in range(rots.size()):
		if k != _pelvis:
			skel.set_bone_pose_rotation(k, (rots[k] as Quaternion).slerp(skel.get_bone_pose_rotation(k), w))
	var up := skel.get_bone_parent(_pelvis)
	var to_model := _rig.basis * (skel.get_bone_global_pose(up).basis if up >= 0 else Basis.IDENTITY)
	var turn := Basis(Vector3.UP, float(b["yaw"]) - (p["node"] as Node3D).rotation.y)
	var held := Quaternion((to_model.inverse() * turn * to_model).orthonormalized()) * (rots[_pelvis] as Quaternion)
	var apart := _yaw_of(to_model * Basis(skel.get_bone_pose_rotation(_pelvis))) - _yaw_of(to_model * Basis(held))
	var was := float(b.get("apart", 0.0))
	apart = was + wrapf(apart - was, -PI, PI)
	var on := clampf(apart, -EASE_TURN, EASE_TURN)
	if on != apart:
		b["yaw"] = float(b["yaw"]) + apart - on
		held = Quaternion((to_model.inverse() * Basis(Vector3.UP, apart - on) * to_model).orthonormalized()) * held
	b["apart"] = on
	skel.set_bone_pose_rotation(_pelvis, held.slerp(skel.get_bone_pose_rotation(_pelvis), w))
	var height := (to_model.inverse() * Vector3.UP).normalized()
	var cur := skel.get_bone_pose_position(_pelvis)
	var h := lerpf(hips_from.dot(height), cur.dot(height), w)
	var at := cur + height * (h - cur.dot(height))
	if is_loop(src) and is_loop((p["anim"] as AnimationPlayer).current_animation):
		at = hips_from.lerp(cur, w)
	skel.set_bone_pose_position(_pelvis, at)


## Keep his planted feet where they came down (see LET_GO). `standing`: he is in the stand
## loop, both feet down, stepping across when his body has drifted off one. dt 0 (a fresh draw)
## takes the clip's feet as they are.
func _plant(i: int, p: Dictionary, dt: float, standing: bool) -> void:
	if _legs.is_empty() or _floor[0] == INF:
		return
	var skel: Skeleton3D = p["skel"]
	var node: Node3D = p["node"]
	var g := skel.global_transform
	var feet: Array = _feet[i]
	if dt <= 0.0:
		_free_feet(i)
		return
	# Put somewhere else, not gone there: the ends change (the ground turns under him, so this is in the world), he comes
	# on at the gate. Held where he had been, a boot pulled his leg out flat after it, 97 cm up for 0.4 s (23 Dec 2026).
	var him := node.global_position
	for f in range(2):
		if not (feet[f] as Dictionary).is_empty() and him.distance_to(feet[f]["him"]) > PUT * dt:
			feet[f] = {}
	# The one foot allowed to step this frame, standing: the one furthest off its place.
	var stepper := -1
	if standing:
		var worst := PULL_STAND
		for f in range(2):
			var lk: Dictionary = feet[f]
			if lk.is_empty():
				continue
			if float(lk["step"]) >= 0.0:
				stepper = -2  # one is already stepping
				break
			var q := g * skel.get_bone_global_pose(_legs[f][3]).origin
			var off := Vector2(q.x - (lk["at"] as Vector3).x, q.z - (lk["at"] as Vector3).z).length()
			if off > worst:
				worst = off
				stepper = f
	# The way he goes (SWUNG); none standing.
	# Both this and the foot's own way below are on the ground, which itself turns round as the ends change.
	var way := Vector3.ZERO
	var pace := maxf((_pace[i] as Vector2).length(), WALK_FROM)
	if not standing:
		way = Vector3((_pace[i] as Vector2).x, 0.0, (_pace[i] as Vector2).y).normalized()
	var to_him := node.global_transform.affine_inverse()
	for f in range(2):
		var leg: Array = _legs[f]
		var q := g * skel.get_bone_global_pose(leg[3]).origin
		var turf := node.global_position.y + foot_floor(i, f) * float(p.get("leg", 1.0))
		var down := q.y < turf + FOOT_DOWN
		var lk: Dictionary = feet[f]
		# Where the clip has the foot off his own spot: how that moves tells a planted foot from a swinging one.
		var under := to_him * q
		if lk.is_empty():
			if down:
				feet[f] = {"at": q, "yaw": node.rotation.y, "w": 1.0, "step": -1.0, "from": q, "under": under, "him": him}
			continue
		# A boot kept as a start, stop or turn ended (_keep_boots): he eases out of a still pose, so how it moves under him says nothing.
		if (_blend[i] as Dictionary).is_empty():
			lk.erase("kept")
		if down and way != Vector3.ZERO and not lk.has("kept"):
			var back := (node.basis * (under - (lk["under"] as Vector3))).dot(way) / dt
			down = back + pace < SWUNG * pace
		lk["under"] = under
		lk["him"] = him
		var at: Vector3 = lk["at"]
		var pull := Vector2(q.x - at.x, q.z - at.z).length()
		if standing and down and float(lk["w"]) >= 1.0:
			if f == stepper:
				lk["step"] = 0.0
				lk["from"] = at
			if float(lk["step"]) >= 0.0:
				# A shuffle step: the foot lifts, crosses to where the stand has it, and goes down.
				lk["step"] = float(lk["step"]) + dt
				var k := smoothstep(0.0, STEP_TIME, float(lk["step"]))
				var from: Vector3 = lk["from"]
				at = from.lerp(q, k)
				at.y = q.y + STEP_LIFT * sin(PI * k)
				lk["yaw"] = lerp_angle(float(lk["yaw"]), node.rotation.y, k)
				if k >= 1.0:
					lk["step"] = -1.0
					at = q
					lk["yaw"] = node.rotation.y
				lk["at"] = at
			else:
				at.y = q.y
		elif down and float(lk["w"]) >= 1.0:
			# Held where it came down until the clip lifts it; the clip keeps the heel-toe roll.
			# A body that has run on past the leg's reach drags it, no further than PULL_RUN.
			if pull > PULL_RUN:
				var back := Vector2(at.x - q.x, at.z - q.z).normalized() * PULL_RUN
				at = Vector3(q.x + back.x, q.y, q.z + back.y)
				lk["at"] = at
			at.y = q.y
		elif down and float(lk["w"]) <= 0.0:
			# A fresh foot-strike: it holds from here.
			lk["at"] = q
			lk["yaw"] = node.rotation.y
			lk["w"] = 1.0
			lk["step"] = -1.0
			at = q
		else:
			# Lifted by the clip (or pulled too far): it hands back to the clip.
			lk["w"] = maxf(0.0, float(lk["w"]) - dt / LET_GO)
			lk["step"] = -1.0
			at.y = q.y
		var w := float(lk["w"])
		if w <= 0.0:
			continue
		var turned := wrapf(float(lk["yaw"]) - node.rotation.y, -PI, PI)
		if standing or w >= 1.0:
			_reach(skel, g, leg, q.lerp(at, w) - q, turned * w)
			continue
		# He lifts off a near straight leg, where the last 2 cm of the way back to the clip threw his knee 6: the
		# leg's joints are handed back, not the foot.
		var clip := range(3).map(func(k: int) -> Quaternion: return skel.get_bone_pose_rotation(leg[k]))
		_reach(skel, g, leg, at - q, turned)
		for k in range(3):
			skel.set_bone_pose_rotation(leg[k], (clip[k] as Quaternion).slerp(skel.get_bone_pose_rotation(leg[k]), w))
		# Part way between two legs his boot can hang lower than on either, up to 8 cm through the turf: it stays on it.
		var low := minf(q.y, turf) - (g * skel.get_bone_global_pose(leg[3]).origin).y
		if low > 0.0:
			_reach(skel, g, leg, Vector3.UP * low, 0.0)


## Foot f's lowest in his run loop (average build), with the sprint's share of it laid over.
func foot_floor(i: int, f: int) -> float:
	var w := float(_fast[i]) if i < _fast.size() else 0.0
	# Easing out of a sprint (_ease): the sprint's share of the pose fades with the ease.
	if i < _blend.size() and not (_blend[i] as Dictionary).is_empty():
		var b: Dictionary = _blend[i]
		w = maxf(w, float(b.get("fast", 0.0)) * (1.0 - smoothstep(0.0, BLEND, float(b["t"]))))
	if w <= 0.0 or _fast_floor.size() <= FAST_STEPS:
		return float(_floor[f])
	var x := w * FAST_STEPS
	var k := mini(int(x), FAST_STEPS - 1)
	return lerpf(float(_fast_floor[k][f]), float(_fast_floor[k + 1][f]), x - k)


## Lets go of both his foot locks. A new empty pair only when he still holds one: the callers run
## every frame, and an empty pair is left as it is (no new array and dictionaries each time).
func _free_feet(i: int) -> void:
	if not (_feet[i][0] as Dictionary).is_empty() or not (_feet[i][1] as Dictionary).is_empty():
		_feet[i] = [{}, {}]


## A start, stop or turn is over: a boot its clip had on the turf stays where it was last drawn. Held only from
## where it next came down, it went on a frame with his body first (34 cm, measured 2026-12-23).
func _keep_boots(i: int, p: Dictionary, dt: float) -> void:
	if dt <= 0.0 or _legs.is_empty() or _floor[0] == INF or _was[i] == Vector2.INF:
		return
	var node: Node3D = p["node"]
	var skel: Skeleton3D = p["skel"]
	var on := node.position - Vector3((_was[i] as Vector2).x, 0.0, (_was[i] as Vector2).y)
	for f in range(2):
		var q := skel.global_transform * skel.get_bone_global_pose(_legs[f][3]).origin
		if q.y - node.global_position.y < foot_floor(i, f) * float(p.get("leg", 1.0)) + FOOT_DOWN:
			var gone := (node.get_parent() as Node3D).global_transform.basis * on
			_feet[i][f] = {"at": q - gone, "yaw": node.rotation.y, "w": 1.0, "step": -1.0, "from": q - gone,
					"under": node.global_transform.affine_inverse() * q, "him": node.global_position - gone, "kept": true}


## Whether a foot of his is held on the turf now (last frame's plant).
func _held(i: int) -> bool:
	for lk in _feet[i]:
		if not (lk as Dictionary).is_empty() and float(lk["w"]) >= 1.0 and float(lk["step"]) < 0.0:
			return true
	return false


## Bend one leg so its ball bone moves by `off` (world metres), the foot turned `yaw` about the
## up axis from where the clip has it: the thigh and calf of a two-bone reach, knee kept on the
## side the clip bent it.
func _reach(skel: Skeleton3D, g: Transform3D, leg: Array, off: Vector3, yaw: float) -> void:
	if off.length_squared() < 1e-8 and absf(yaw) < 1e-4:
		return
	var inv := g.affine_inverse()
	var o := inv.basis * off
	var up := (inv.basis * Vector3.UP).normalized()
	var th := skel.get_bone_global_pose(leg[0])
	var ca := skel.get_bone_global_pose(leg[1])
	var ft := skel.get_bone_global_pose(leg[2])
	var ball := skel.get_bone_global_pose(leg[3])
	var turn := Basis(up, yaw)
	# Where the ankle must go: the ball's move, plus the foot's turn about the ball.
	var target := ball.origin + o - turn * (ball.origin - ft.origin)
	var a := th.origin
	var b := ca.origin
	var c := ft.origin
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	var to := target - a
	var d := clampf(to.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	if to.length() < 0.001:
		return
	var dir := to.normalized()
	var bend := (b - a) - dir * (b - a).dot(dir)
	# A foot held far from the clip's puts the line to it past the knee, and the knee bent backwards. The
	# knee keeps to its own side: `own` is the clip's bend (KNEE_FRONT, KNEE_KEEP), turned with the leg.
	var was := (c - a).normalized()
	var toes := ball.origin - c
	toes = (toes - was * toes.dot(was)).normalized() * KNEE_FRONT
	var own := _arc(was, dir) * ((b - a) - was * (b - a).dot(was) + toes)
	var side := own.normalized()
	var keep := KNEE_KEEP * own.length()
	var short := keep - bend.dot(side)
	if short > 0.0:
		# The further it was put the wrong way, the more it follows the clip's side alone.
		bend = (bend + side * (short - keep)) * (keep / (keep + short)) + side * keep
	if bend.length() < 0.001:
		bend = (b - a).cross(c - b).cross(dir)
		if bend.length() < 0.001:
			return
	bend = bend.normalized()
	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var knee := a + dir * (l1 * cos_a) + bend * (l1 * sqrt(1.0 - cos_a * cos_a))
	var r1 := _arc(b - a, knee - a)
	var c1 := a + r1 * (c - a)
	var r2 := _arc(c1 - knee, (a + dir * d) - knee)
	var th_b := r1 * th.basis
	var ca_b := r2 * r1 * ca.basis
	var ft_b := turn * ft.basis
	var pelvis := skel.get_bone_global_pose(skel.get_bone_parent(leg[0])).basis
	skel.set_bone_pose_rotation(leg[0], Quaternion((pelvis.inverse() * th_b).orthonormalized()))
	skel.set_bone_pose_rotation(leg[1], Quaternion((th_b.inverse() * ca_b).orthonormalized()))
	skel.set_bone_pose_rotation(leg[2], Quaternion((ca_b.inverse() * ft_b).orthonormalized()))


## The shortest turn taking direction u onto v.
func _arc(u: Vector3, v: Vector3) -> Basis:
	var un := u.normalized()
	var vn := v.normalized()
	var ax := un.cross(vn)
	var s := ax.length()
	if s < 1e-6:
		return Basis.IDENTITY
	return Basis(ax / s, atan2(s, un.dot(vn)))


## An animation's rotation track per bone index, and its hips' position track ("hips").
func _bone_tracks(name: String, a: Animation, skel: Skeleton3D) -> Dictionary:
	if not _tracks.has(name):
		var tr := {"hips": -1}
		for k in range(a.get_track_count()):
			var bone := skel.find_bone(str(a.track_get_path(k)).get_slice(":", 1))
			if bone < 0:
				continue
			if a.track_get_type(k) == Animation.TYPE_ROTATION_3D:
				tr[bone] = k
			elif a.track_get_type(k) == Animation.TYPE_POSITION_3D and bone == _pelvis:
				tr["hips"] = k
		_tracks[name] = tr
	return _tracks[name]


## A player's hips in Oval3D's space, as drawn now.
func _hips_world(p: Dictionary) -> Transform3D:
	return (p["node"] as Node3D).transform * _rig * (p["skel"] as Skeleton3D).get_bone_global_pose(_pelvis)


## The way his hips face (yaw on the ground, 0 along +Z).
func hips_yaw(p: Dictionary) -> float:
	return _yaw_of(_hips_world(p).basis)


## A take's hips at clip time c, in the figure's own space (read off the clip, not played).
func _clip_hips(ap: AnimationPlayer, anim: String, c: float) -> Transform3D:
	if not _hips.has(anim):
		var a := ap.get_animation(anim)
		var tr := [-1, -1]
		for k in range(a.get_track_count()):
			if str(a.track_get_path(k)).ends_with(":pelvis"):
				if a.track_get_type(k) == Animation.TYPE_POSITION_3D:
					tr[0] = k
				elif a.track_get_type(k) == Animation.TYPE_ROTATION_3D:
					tr[1] = k
		_hips[anim] = [a, tr]
	var a: Animation = _hips[anim][0]
	var tr: Array = _hips[anim][1]
	var skel: Skeleton3D = players[0]["skel"]
	var rest := skel.get_bone_rest(_pelvis)
	var pos := a.position_track_interpolate(tr[0], c) if tr[0] >= 0 else rest.origin
	var rot := a.rotation_track_interpolate(tr[1], c) if tr[1] >= 0 else rest.basis.get_rotation_quaternion()
	var up := skel.get_bone_parent(_pelvis)
	var parent := skel.get_bone_global_rest(up) if up >= 0 else Transform3D()
	return _rig * parent * Transform3D(Basis(rot), pos)


## The way a pair of hips faces, as a node yaw (0 faces +Z): from the hip-to-hip axis, which
## stays level whether he runs, bends or lies on his front.
func _yaw_of(b: Basis) -> float:
	var x := b.x
	return atan2(-x.z, x.x)


## The node yaw facing along `v` (0 faces +Z).
func _yaw_vec(v: Vector2) -> float:
	return atan2(v.x, v.y)


## The hands of the man the turn take's handball is for (TAKE_UP). They meet the ball as it gets to him.
func _take_hands(i: int, p: Dictionary, holder: int, dt: float) -> void:
	var coming: bool = str(director.ball["mode"]) == "flight" and int(director.ball.get("hand_to", -1)) == i
	if coming and not taking(i) and range(_once.size()).any(turning):
		_take = {"who": i, "t": 0.0, "w": 0.0, "kept": 0.0, "turn": 0.0}
	if not taking(i):
		return
	var left := float(director.ball["dur"]) - float(director.ball["t"])
	if coming and left > 0.0:
		_take["t"] = float((_moments[TURN_CLIP] as Dictionary)["contact"]) - left
		var from: Vector2 = (director.tokens[i]["vel"] as Vector2) - ((director.ball["to"] as Vector2) - (director.ball["from"] as Vector2)) / float(director.ball["dur"])
		_take["turn"] = clampf(angle_difference((p["node"] as Node3D).rotation.y, atan2(from.x, from.y)), -deg_to_rad(TAKE_TURN), deg_to_rad(TAKE_TURN))
	else:
		_take["t"] = float(_take["t"]) + dt * MOVE_SPEED * clampf((TAKE_HELD - float(_take["t"])) / TAKE_SLOWS, 0.0, 1.0)
		_take["kept"] = float(_take["kept"]) + dt
		if holder != i and float(_take["kept"]) > TAKE_EASE:
			_take["kept"] = maxf(float(_take["kept"]), TAKE_KEPT)   # it never became his
	_take["w"] = smoothstep(TAKE_UP.x, TAKE_UP.y, float(_take["t"])) * (1.0 - smoothstep(TAKE_KEPT, TAKE_KEPT + TAKE_EASE, float(_take["kept"])))
	if float(_take["kept"]) >= TAKE_KEPT + TAKE_EASE:
		_take = {}
		return
	var skel: Skeleton3D = p["skel"]
	var a := (p["anim"] as AnimationPlayer).get_animation(TURN_CLIP)
	var tr := _bone_tracks(TURN_CLIP, a, skel)
	var up := (_rig.basis.inverse() * Vector3.UP).normalized()
	var turn := float(_take["turn"]) * float(_take["w"]) * (1.0 - smoothstep(0.0, TAKE_SQUARE, float(_take["kept"])))
	for b in _spine:
		var under := skel.get_bone_global_pose(skel.get_bone_parent(b)).basis.get_rotation_quaternion()
		skel.set_bone_pose_rotation(b, under.inverse() * Quaternion(up, turn / _spine.size()) * under * skel.get_bone_pose_rotation(b))
	for b in _arms:
		if tr.has(b):
			skel.set_bone_pose_rotation(b, skel.get_bone_pose_rotation(b).slerp(a.rotation_track_interpolate(int(tr[b]), maxf(float(_take["t"]), 0.0)), float(_take["w"])))


## Where the ball will be in his hands as it gets to them, in the figure's space, his body as it is now.
func _take_at(p: Dictionary) -> Vector3:
	var skel: Skeleton3D = p["skel"]
	var a := (p["anim"] as AnimationPlayer).get_animation(TURN_CLIP)
	var tr := _bone_tracks(TURN_CLIP, a, skel)
	var at := float((_moments[TURN_CLIP] as Dictionary)["contact"])
	var now := {}
	for b in _arms:
		if tr.has(b):
			now[b] = skel.get_bone_pose_rotation(b)
			skel.set_bone_pose_rotation(b, a.rotation_track_interpolate(int(tr[b]), at))
	var seat: Vector3 = _turn_seat(p, at)[0]
	for b in now:
		skel.set_bone_pose_rotation(b, now[b])
	return seat


## True while man `i` is in no clip of his own and no tackle: he stands, walks or runs.
func _on_legs(i: int) -> bool:
	return (_once[i] as Dictionary).is_empty() and (_in[i] as Dictionary).is_empty()


## True while man `i` is taking the turn take's handball, or runs with it as he took it.
func taking(i: int) -> bool:
	return i >= 0 and int(_take.get("who", -1)) == i


## Moves man `i`'s look-at target toward the ball (at once when `dt` is 0). `own`: his head is his clip's, not
## turned to the ball: a carrier's, and a kick's off film (his eyes go to the ball as the film's did).
func _look_at_ball(i: int, own: bool, dt: float) -> void:
	var bp: Vector2 = director.ball["pos"]
	var h := float(director.ball.get("h", 0.0))
	var want := Vector3(bp.x, maxf(h, BALL_R), bp.y)
	var target: Node3D = _targets[i]
	if dt <= 0.0 or target.global_position == Vector3.ZERO:
		target.global_position = want
	else:
		target.global_position = target.global_position.lerp(want, clampf(dt * LOOK_FOLLOW, 0.0, 1.0))
	var full := 0.0 if own else 1.0
	_eyes[i] = full if dt <= 0.0 else move_toward(float(_eyes[i]), full, dt / LOOK_EASE)
	for k in range((_looks[i] as Array).size()):
		var m: LookAtModifier3D = _looks[i][k]
		m.active = float(_eyes[i]) > 0.0
		m.influence = float(LOOK[k][3]) * smoothstep(0.0, 1.0, float(_eyes[i]))


## A touch of the ball (or the man) at its moment of contact (Oval3D.anim_event). A tackle
## starts its pair if the run-in has not (the contact came without warning) and marks the
## contact's time; any other touch by a man in a pair takes him out of it.
func event(i: int, kind: StringName, at: Vector2, other := -1) -> void:
	if i < 0 or i >= _in.size():
		return
	if kind == &"ground_ball" and (_in[i] as Dictionary).is_empty():
		# He goes down for the loose ball (MatchDirector "scoop"), with the clip the director
		# chose for him: on the run at pace, or nearer and slower, gathered from a stand.
		var node: Node3D = players[i]["node"]
		var clip := int(director.tokens[i].get("scoop_k", MatchDirector.SCOOP_AT_PACE))
		var sc: Dictionary = MatchDirector.SCOOPS[clip]
		if not (players[i]["anim"] as AnimationPlayer).has_animation(str(sc["clip"])):
			return
		var here := Vector2(node.position.x, node.position.z)
		var to := at - here
		_snap(i, players[i])
		# The clip starts where the director's touch lands (both from his token's distance).
		var t0 := MatchDirector.scoop_from((director.tokens[i]["pos"] as Vector2).distance_to(at), clip)
		var side := float(sc["side"])
		var yaw := MatchDirector.scoop_yaw(to, clip) if to.length() > 0.05 else node.rotation.y
		var fw := Vector2(sin(yaw), cos(yaw))
		var hand := Vector2(-cos(yaw), sin(yaw))   # his right, facing fw
		# Placed so that his hands meet the ball at the touch; his hips start where they are,
		# and the difference eases out by the touch.
		var spot := at - fw * MatchDirector.scoop_lead(clip) - hand * side
		var run := maxf(float(sc["travel"]) - (float(sc["touch"]) - t0) * float(sc["run"]), 0.0)
		_once[i] = {"anim": str(sc["clip"]), "t": t0, "t0": t0, "touch": float(sc["touch"]),
				"end": float(sc["end"]), "yaw": yaw, "at": spot, "off": here - fw * run - spot}
		return
	var o: Dictionary = _once[i]
	if kind in [&"kick", &"handball", &"mark"]:
		if kind == &"mark" and str(o.get("anim", "")) == TURN_CLIP and str(o["how"]) == "handball":
			return    # taken already, and turning with it
		if not o.is_empty() and str(o.get("how", "")) == str(kind):
			# The touch his clip was steering for: from here it plays at its own pace, and a
			# late clip jumps to its contact (eased from the pose he was in), never the ball
			# leaving or landing before boot, fist or hands are there.
			_arrive(i, o)
			return
		if (_in[i] as Dictionary).is_empty() and kind != &"mark":
			# No warning (the director gave no hold before it): the clip from CATCH_UP_MAX
			# before its contact, eased in from his stride, the ball held until boot or fist
			# meets it.
			if not o.is_empty():
				_end_once(i)
			var to: Vector2 = director.ball["to"] if kind == &"kick" and str(director.ball.get("mode", "")) == "flight" else Vector2.INF
			var clip := _move_clip(i, str(kind), true, to)
			if clip != "":
				_start_move(i, clip, CATCH_UP_MAX / MOVE_SPEED, at, false)
				_arrive(i, _once[i])
			return
	if kind == &"goal_celebrate" and o.has("kick_at"):
		return   # he watches his snap go through to the end of its clip
	if not o.is_empty():
		_end_once(i)
	if kind == &"tackle" and other >= 0 and other < _in.size() and not _pairs.is_empty():
		var pr: Dictionary = _in[i]
		if pr.is_empty() or int(pr["who"]) != i or int(pr["victim"]) != other:
			_start(i, other, true, at)
			return
		pr["arrived"] = true
		(pr["rec"] as Dictionary)["event_t"] = _clock
		(pr["rec"] as Dictionary)["at"] = at
		return
	var pr2: Dictionary = _in[i]
	if not pr2.is_empty() and int(pr2["victim"]) == i and kind in [&"mark", &"handball_receive", &"gather"] \
			and float(pr2["c"]) < float(pr2["cs"]):
		# He takes the ball as the tackle closes on him (caught holding it): the touch arrives
		# just after the clip started, and he stays in it to be tackled.
		return
	if not pr2.is_empty():
		_leave(i)


## The clip each move plays: a kick off his own foot (the player's "foot", right unless his
## record says left; a left-footer has left-foot takes), on the run the next of RUN_KICKS, or from
## a walk, a short one (under SHORT_KICK to `aim`) from a walk the softer punt; a handball on the
## run, or from a stand; a mark at the height the ball comes to him. A clip the figures lack falls
## back to the older one.
func _move_clip(i: int, how: String, high := true, aim := Vector2.INF) -> String:
	var pick := ""
	var running := (_pace[i] as Vector2).length() > RUN_FROM
	match how:
		"kick":
			var foot := "L" if str(players[i].get("foot", "R")) == "L" else "R"
			if running:
				pick = _run_kick(i, foot)
			elif foot == "L":
				pick = "kick_on_run_02_run"
			else:
				pick = "drop_punt_02"
				if aim.is_finite() and i < director.tokens.size() \
						and (director.tokens[i]["pos"] as Vector2).distance_to(aim) < SHORT_KICK \
						and _moments.has("drop_punt_short_01"):
					pick = "drop_punt_short_01"
		"handball":
			pick = "handball_on_run_01"
			if not running and _moments.has("handball_stand_01"):
				pick = "handball_stand_01"
		"mark":
			pick = "overhead_mark_01" if high else "chest_mark_02"
	return pick if _moments.has(pick) else ""


## The set shot snap off his own foot.
func _snap_clip(i: int) -> String:
	return SNAP_LEFT if str(players[i].get("foot", "R")) == "L" else SNAP


## Whether these figures have the snap, off either foot.
func has_snaps() -> bool:
	return _moments.has(SNAP) and _moments.has(SNAP_LEFT)


## The kick on the run that player i plays next with this foot: RUN_KICKS in turn, each man starting
## at his own place in the list so two men kicking for the first time differ. It stays the same
## until he has kicked (_start_move counts it), so asking every frame never swaps it. "" when the
## figures have none.
func _run_kick(i: int, foot: String) -> String:
	var have: Array = (RUN_KICKS[foot] as Array).filter(func(clip: String) -> bool: return _moments.has(clip))
	return "" if have.is_empty() else str(have[(i + int(_kicks[i])) % have.size()])


## Each move clip's contact, measured once on the first figure as the game draws him: where the
## boot (its top, where the ball meets it) or the palms are at the contact frame, the way the
## swing or reach goes then (the clip's own aim, turned onto the target when played), and how high
## his palms hold the ball when the clip starts (where a dropped ball falls from). The place is kept
## from his hips, which every man carries as far as his own legs take him (_contact).
func _read_moments(p: Dictionary) -> void:
	var res = load(MOMENTS)
	if not res is JSON:
		return
	var ap: AnimationPlayer = p["anim"]
	var data: Dictionary = (res as JSON).data
	var films = load(BALLS)
	var balls: Dictionary = (films as JSON).data if films is JSON else {}
	for name in data:
		if not ap.has_animation(name):
			continue
		var m: Dictionary = (data[name] as Dictionary).duplicate()
		var c := float(m["contact"])
		ap.play(name)
		ap.seek(c, true)
		var at := _limb(p, str(m["limb"]))
		var hips := _clip_hips(ap, name, c).origin
		var own := hips * (p["skel"] as Skeleton3D).motion_scale   # as this figure is drawn
		ap.seek(maxf(c - STEP, 0.0), true)
		var swing := at - _limb(p, str(m["limb"]))
		if str(m["kind"]) == "mark":
			swing = at - own     # he faces the ball he marks
		ap.seek(float(m["start"]), true)
		m["at"] = Vector3(at.x - own.x, at.y, at.z - own.z)
		m["hips_c"] = Vector2(hips.x, hips.z)
		m["aim"] = atan2(swing.x, swing.z)
		if name == TURN_CLIP:
			_read_turn(p, m)
		if balls.has(name):
			# The filmed ball leaves off the line of the swing (a snap: across his body).
			m["ball"] = balls[name]
			m["aim"] = float(balls[name]["yaw"])
		_moments[name] = m
	ap.play("idle")
	var film = load(KICK_BALL) if ResourceLoader.exists(KICK_BALL) else null
	if film is JSON:
		_kick_ball = (film as JSON).data


## A row of a KICK_BALL entry at clip second `t`.
func _kick_row(f: Dictionary, key: String, t: float) -> Vector3:
	var rows: Array = f[key]
	var k := clampf((t - float(f["from"])) * float(f["hz"]), 0.0, float(rows.size() - 1))
	var a: Array = rows[int(k)]
	var b: Array = rows[mini(int(k) + 1, rows.size() - 1)]
	return Vector3(a[0], a[1], a[2]).lerp(Vector3(b[0], b[1], b[2]), k - int(k))


## The ball through a kick solved off film, where the film has it (KICK_BALL): [its place, the way its
## long axis points], in the figure's space. It rides the guiding palm, falls to the boot and is on it at
## the contact, at the clip's own pace, so a clip held or hurried takes its ball along. Over the ease into
## the clip it comes from between his palms, where he carried it.
func _film_kick(p: Dictionary, o: Dictionary) -> Array:
	var clip := str(o["anim"])
	var f: Dictionary = _kick_ball[clip]
	var t := float(o["t"])
	var c := float(o["touch"])
	var axis := _kick_row(f, "axis", t).normalized()
	if t >= c:
		var skel: Skeleton3D = p["skel"]
		var toe := _rig * skel.get_bone_global_pose(skel.find_bone(str((_moments[clip] as Dictionary)["limb"]))).origin
		return [toe + Vector3(f["boot"][0], f["boot"][1], f["boot"][2]), axis]
	var palms := _palms(p)
	var big := (p["skel"] as Skeleton3D).motion_scale
	var hips := _clip_hips(p["anim"], clip, t).origin * big
	var fall := Vector3(hips.x, 0.0, hips.z) + _kick_row(f, "path", t) * big
	var at := fall
	var release := float(f["release"])
	if t < release:
		at = (palms[0 if str(f["hand"]) == "hand_l" else 1] as Vector3) + _kick_row(f, "off", t)
		o["ball_miss"] = at - fall
	else:
		# His hand let go of it a little off the film's line (his own arms): made up as it falls.
		at += (o.get("ball_miss", Vector3.ZERO) as Vector3) * (1.0 - (t - release) / maxf(c - release, 0.01))
	if not o.has("ball_in"):
		var left := (c - t) / maxf(float(o.get("rate", 1.0)), 0.05)
		var across: Vector3 = (palms[1] as Vector3) - (palms[0] as Vector3)
		o["ball_in"] = [_clock, clampf(left, 0.01, BLEND), ((palms[0] as Vector3) + (palms[1] as Vector3)) * 0.5 - at,
				across.normalized() if across.length() > 0.01 else axis]
	var into: Array = o["ball_in"]
	var w := smoothstep(0.0, float(into[1]), _clock - float(into[0]))
	if w < 1.0:
		at += (into[2] as Vector3) * (1.0 - w)
		var from: Vector3 = into[3]
		axis = (from if from.dot(axis) >= 0.0 else -from).slerp(axis, w).normalized()
	return [at, axis]


## Where player i's hips are at move `m`'s contact, in his own figure's space: the clip's travel
## times his legs (Skeleton3D.motion_scale), as the figure is drawn.
func _hips_c(i: int, m: Dictionary) -> Vector2:
	return (m["hips_c"] as Vector2) * (players[i]["skel"] as Skeleton3D).motion_scale


## Where player i meets the ball in move `m`, in his own figure's space. Read off the first figure as
## it stood, a tall man's longer travel put the ball half a metre past everyone else's boot on a
## kick that runs 4 m (measured 2026-12-22).
func _contact(i: int, m: Dictionary) -> Vector3:
	var h := _hips_c(i, m)
	return (m["at"] as Vector3) + Vector3(h.x, 0.0, h.y)


## The turn take's own ball (TURN_BALL): where it meets his hands and where it leaves his fist, both kept from
## his hips (_contact), and which way it comes and goes (its "back" and "out").
func _read_turn(p: Dictionary, m: Dictionary) -> void:
	var res = load(TURN_BALL)
	if not res is JSON:
		return
	_turn_ball = ((res as JSON).data as Dictionary).get(TURN_CLIP, {})
	if _turn_ball.is_empty():
		return
	var ap: AnimationPlayer = p["anim"]
	var big := (p["skel"] as Skeleton3D).motion_scale
	ap.seek(float(m["contact"]), true)
	var own := _clip_hips(ap, TURN_CLIP, float(m["contact"])).origin * big
	m["at"] = (_turn_seat(p, float(m["contact"]))[0] as Vector3) - Vector3(own.x, 0.0, own.z)
	m["aim"] = float(_turn_ball["back"])
	m["out"] = float(_turn_ball["out"])
	m["release"] = float(_turn_ball["release"])
	ap.seek(float(m["release"]), true)
	var fist: Vector3 = _turn_seat(p, float(m["release"]))[0]
	var gone := _clip_hips(ap, TURN_CLIP, float(m["release"])).origin
	m["hips_r"] = Vector2(gone.x, gone.z)
	m["out_at"] = Vector2(fist.x, fist.z) - (m["hips_r"] as Vector2) * big


## A ball-handling bone's point in the figure's space: a boot's top or a palm (60% along the
## hand bone, the point Oval3D._hold_ball uses).
func _limb(p: Dictionary, limb: String) -> Vector3:
	var skel: Skeleton3D = p["skel"]
	if limb.begins_with("hand"):
		var palms := _palms(p)
		return (palms[0] + palms[1]) * 0.5
	var pose := skel.get_bone_global_pose(skel.find_bone(limb))
	return _rig * pose.origin + Vector3.UP * ON_BOOT


## Both palms in the figure's space, [left, right].
func _palms(p: Dictionary) -> Array:
	var skel: Skeleton3D = p["skel"]
	var out := []
	for k in range(2):
		var b := int((p["hands"] as Array)[k])
		var pose := skel.get_bone_global_pose(b)
		out.append(_rig * (pose.origin + pose.basis.y.normalized() * float(p["hand_len"][k]) * 0.6))
	return out


## A kick or handball coming from his hands, or a mark coming to them, close enough that its
## clip's lead from start to contact covers it: the clip starts.
func _move_due(i: int, holder: int) -> Dictionary:
	if _moments.is_empty():
		return {}
	var due := director.dispose_due(i) if i == holder else director.catch_due(i)
	if due.is_empty():
		return {}
	var how := str(due["how"])
	var then: Vector2 = due.get("then", Vector2.INF)
	if then != Vector2.INF and (_turn_ball.is_empty() or not _moments.has(TURN_CLIP)):
		then = Vector2.INF
	var clip := TURN_CLIP if then != Vector2.INF \
			else _move_clip(i, how, float(due.get("h", 2.4)) > 1.8, due.get("aim", Vector2.INF))
	var snap_at: Vector2 = due.get("snap", Vector2.INF)
	if snap_at != Vector2.INF and _moments.has(_snap_clip(i)):
		clip = _snap_clip(i)
	if clip == "":
		return {}
	var m: Dictionary = _moments[clip]
	if float(due["left"]) * MOVE_SPEED > float(m["contact"]) - float(m["start"]):
		return {}
	_start_move(i, clip, float(due["left"]), due.get("aim", Vector2.INF), false, due.get("from", Vector2.INF),
			snap_at if clip == _snap_clip(i) else Vector2.INF, then)
	return _once[i]


## Start a move clip `left` seconds before its contact. A kick or handball keeps his hips on the
## line he is running (where he will be at the contact), turned so the swing goes at `aim`; a
## mark puts his hands where the ball comes down (`aim`), facing back up its flight (`from`).
## His hips start where they are and ease onto the clip's own line by the contact (as a scoop).
## `kick_at`: a set shot's own spot, where his hips are at the contact whatever his token does.
## `then` is where he handballs it on after a mark in one move (TURN_CLIP).
func _start_move(i: int, clip: String, left: float, aim: Vector2, late: bool, from := Vector2.INF,
		kick_at := Vector2.INF, then := Vector2.INF) -> void:
	var p: Dictionary = players[i]
	var m: Dictionary = _moments[clip]
	var node: Node3D = p["node"]
	var c := float(m["contact"])
	var t0 := c if late else clampf(c - left * MOVE_SPEED, float(m["start"]), c)
	var here := Vector2(node.position.x, node.position.z)
	var how := "mark" if str(m["kind"]) == "mark" else str(m["kind"])
	if how == "kick":
		_kicks[i] = int(_kicks[i]) + 1
	var yaw := node.rotation.y
	var face := yaw
	var spot := here
	if how == "mark":
		var land: Vector2 = aim if aim != Vector2.INF else here
		var back: Vector2 = (from - land) if from != Vector2.INF else Vector2.ZERO
		if back.length() > 0.5:
			yaw = atan2(back.x, back.y) - float(m["aim"])
		var at := _contact(i, m)
		if then != Vector2.INF:
			# He takes it a little off square, toward the way he will turn.
			yaw += clampf(_turn_miss(i, land - Vector2(at.x, at.z).rotated(-yaw), yaw, then), -MatchDirector.TURN_LEAN, MatchDirector.TURN_LEAN)
			face = yaw
		spot = land - Vector2(at.x, at.z).rotated(-yaw)
	else:
		# Where his token would be at the contact on the run it is making now, his hips turned the way he faces: a first
		# guess, for which way to turn (_track_move has him from here).
		var meet := here - (_gap[i] as Vector2) + (director.tokens[i]["vel"] as Vector2) * MatchDirector.TEMPO * left
		if kick_at != Vector2.INF:
			meet = kick_at
		var to: Vector2 = (aim - meet) if aim != Vector2.INF else Vector2.ZERO
		if to.length() > 1.0:
			yaw = atan2(to.x, to.y) - float(m["aim"])
		spot = meet - _hips_c(i, m).rotated(-face)
	var ap: AnimationPlayer = p["anim"]
	var h0 := _clip_hips(ap, clip, t0).origin * (p["skel"] as Skeleton3D).motion_scale
	var hips_now := _hips_world(p).origin
	var off := Vector2(hips_now.x, hips_now.z) - (spot + Vector2(h0.x, h0.z).rotated(-face))
	_snap(i, p)
	if (how == "kick" and kick_at == Vector2.INF) or clip == TURN_CLIP:
		_fit_stride(i, p, clip, t0)
	_once[i] = {"anim": clip, "t": t0, "t0": t0, "touch": c, "end": float(m["end"]), "yaw": yaw,
			"at": spot, "off": off if t0 < c else Vector2.ZERO, "how": how, "rate": MOVE_SPEED,
			"arrived": false, "kind": str(m["kind"])}
	if how != "mark":
		_once[i]["face"] = face
		_once[i]["aim"] = aim
		if kick_at != Vector2.INF:
			_once[i]["kick_at"] = kick_at
		else:
			_once[i]["off"] = Vector2.ZERO
			_go_with(i, _once[i], Vector2(hips_now.x, hips_now.z) - (here - (_gap[i] as Vector2)))
	elif then != Vector2.INF:
		_once[i]["face"] = face
		_once[i]["aim"] = then
		_once[i]["run"] = (_pace[i] as Vector2) - _turn_pace(p, t0 + STEP, face)


## How far off the turn take's own line he still is on the way to the mark: he comes onto it at the pace and on
## the line he was running, and is on it as he takes the ball. Closed evenly from the first frame, as the other
## clips' is, his hips went from 8 m/s to 4 in that frame.
func _run_in(o: Dictionary, dt: float) -> Vector2:
	var span := float(o["touch"]) - float(o["t0"])
	if str(o["how"]) != "mark" or span <= 0.001:
		return Vector2.ZERO
	var k := clampf((float(o["t"]) + dt * float(o["rate"]) - float(o["t0"])) / span, 0.0, 1.0)
	return (o["off"] as Vector2) * (k * k * (2.0 * k - 3.0) + 1.0) \
			+ (o["run"] as Vector2) * (span / MOVE_SPEED) * k * (1.0 - k) * (1.0 - k)


## How much further round (rad, to his left) the turn take has to go than its own turn for its handball
## to leave at `to`, player i's figure standing at `spot` and turned by `face`.
func _turn_miss(i: int, spot: Vector2, face: float, to: Vector2) -> float:
	var fist := spot + _fist(i).rotated(-face)
	return angle_difference(face, _yaw_vec(to - fist) - float((_moments[TURN_CLIP] as Dictionary)["out"]))


## Where the ball leaves player i's fist in the turn take, on the ground of his own figure's space (as _contact).
func _fist(i: int) -> Vector2:
	var m: Dictionary = _moments[TURN_CLIP]
	return (m["hips_r"] as Vector2) * (players[i]["skel"] as Skeleton3D).motion_scale + (m["out_at"] as Vector2)


## The turn take from the mark to its handball: the take's own turn does most of it, and what is left
## between it and his teammate is shared over the rest of the turn, about his own hips (his feet are
## stepping round then), done as the ball leaves his fist.
func _track_turn(i: int, p: Dictionary, o: Dictionary, dt: float) -> void:
	var left := (float(o["touch"]) - float(o["t"])) / maxf(float(o.get("rate", 1.0)), 0.05)
	if str(o["how"]) != "handball" or left <= 0.0 or dt <= 0.0:
		return
	var face := float(o["face"])
	var more := _turn_miss(i, o["at"], face, o["aim"]) * minf(dt / left, 1.0)
	var h := _clip_hips(p["anim"], TURN_CLIP, float(o["t"])).origin * (p["skel"] as Skeleton3D).motion_scale
	var hips := Vector2(h.x, h.z)
	o["at"] = (o["at"] as Vector2) + hips.rotated(-face) - hips.rotated(-(face + more))
	o["face"] = face + more


## Marked: the turn take goes on to its handball, the ball in his hands, steered to the director's
## touch as any handball is.
func _turn_on(o: Dictionary) -> void:
	o["how"] = "handball"
	o["kind"] = "handball"
	o["touch"] = float((_moments[TURN_CLIP] as Dictionary)["release"])
	o["arrived"] = false
	o["off"] = Vector2.ZERO
	o["rate"] = MOVE_SPEED
	o["caught"] = _clock
	o["keep"] = true


## True while man `i` is in the turn take.
func turning(i: int) -> bool:
	return i >= 0 and i < _once.size() and str((_once[i] as Dictionary).get("anim", "")) == TURN_CLIP


## True while man `i`'s clip is a handball, the turn take's among them.
func handballing(i: int) -> bool:
	return turning(i) or i >= 0 and i < _once.size() and str((_once[i] as Dictionary).get("how", "")) == "handball"


## Where the ball sits in his right hand in the turn take at clip second `t` (TURN_BALL), and the way its
## long axis points, in the figure's space: [at, axis].
func _turn_seat(p: Dictionary, t: float) -> Array:
	var at: Array = _turn_ball["at"]
	var axis: Array = _turn_ball["axis"]
	var k := clampf((t - float(_turn_ball["from"])) * float(_turn_ball["hz"]), 0.0, float(at.size() - 1))
	var a := int(k)
	var b := mini(a + 1, at.size() - 1)
	var vec := func(q: Array) -> Vector3: return Vector3(q[0], q[1], q[2])
	var skel: Skeleton3D = p["skel"]
	var hand := _rig * skel.get_bone_global_pose(int((p["hands"] as Array)[1]))
	var way: Vector3 = (vec.call(axis[a]) as Vector3).lerp(vec.call(axis[b]), k - a)
	return [hand * (vec.call(at[a]) as Vector3).lerp(vec.call(at[b]), k - a), (hand.basis * way).normalized()]


## A kick or handball goes where his token goes, frame by frame (_go_with), so his hips meet the ball where his token is
## at the contact: set once from his run as the clip began, a man turning to run in for his free kick ran the other way and
## was drawn 6 m from his token at the kick, the ball then flying sideways off his boot to the token's line (seed 20,
## Weddle). He turns to the kick through his run-up, never in one frame. After the contact his follow-through carries
## him on from where he met the ball, not his token's run; whatever else moves his token (a push, a restart) moves him.
func _track_move(i: int, o: Dictionary, pos: Vector2, vel: Vector2, dt: float) -> void:
	var m: Dictionary = _moments[str(o["anim"])]
	var rate := float(o.get("rate", 1.0))
	var left := (float(o["touch"]) - float(o["t"])) / maxf(rate, 0.05)
	if o.has("met"):
		o["met"] += pos - (o["token"] as Vector2) - vel * MatchDirector.TEMPO * dt
	elif o.has("ride") and o["arrived"] and left < 1.25 * dt:
		o["met"] = pos    # the contact, this frame (_step_once)
	o["token"] = pos
	# His token is already where this frame has it; the clip is stepped on to it next (_step_once).
	var meet: Vector2 = o.get("kick_at", o.get("met", pos))
	var aim: Vector2 = o.get("aim", Vector2.INF)
	if aim != Vector2.INF and left > 0.0 and (aim - meet).length() > 1.0:
		o["yaw"] = atan2((aim - meet).x, (aim - meet).y) - float(m["aim"])
	# He turns to the target through his run-up, reaching it at the contact (director 2026-12-04:
	# "show me your proposed fix" to "turns toward the teammate during his run-up"). A planted
	# pivot's 24 rad/s swung his body round the contact spot like a door, up to a metre a frame.
	var turn := PI
	if dt > 0.0:
		var miss := absf(angle_difference(float(o["face"]), float(o["yaw"])))
		turn = miss * dt / maxf(left, dt) if left > 0.0 else TURN_PLANTED * dt
	o["face"] = rotate_toward(float(o["face"]), float(o["yaw"]), turn)
	o["at"] = meet - _hips_c(i, m).rotated(-float(o["face"]))
	if o.has("ride") and not o.has("met"):
		var r: Dictionary = o["ride"]
		var u := clampf(inverse_lerp(float(r["t"]), float(o["touch"]), float(o["t"]) + dt * rate), 0.0, 1.0) \
				if float(o["touch"]) > float(r["t"]) else 1.0
		o["at"] = (o["at"] as Vector2) + ((r["lag"] as Vector2) - (r["run"] as Vector2).rotated(-float(o["face"]))) * (1.0 - u)


## From here to the contact his hips go where his token goes, on whatever run it is making: what they are off it by now
## (`lag`) is made up evenly on the way, and so is the ground the clip itself covers (`run`), the way he faces as he goes.
## Put where the token's pace this picture would have had it by the contact, he was thrown up to 71 cm in one picture as a
## turn swung that pace round (2026-12-25).
func _go_with(i: int, o: Dictionary, lag: Vector2) -> void:
	o["ride"] = {"t": float(o["t"]), "lag": lag,
			"run": _clip_ground(i, str(o["anim"]), float(o["t"])) - _hips_c(i, _moments[str(o["anim"])])}


## Where a clip has player i's hips over the ground at clip second `t`, in his own figure's space.
func _clip_ground(i: int, clip: String, t: float) -> Vector2:
	var h := _clip_hips(players[i]["anim"], clip, t).origin * (players[i]["skel"] as Skeleton3D).motion_scale
	return Vector2(h.x, h.z)


## Before the touch, the clip's rate steers its contact onto the director's latest estimate, which is
## from this frame on: the clip has still to be stepped to it. Steered without that step, every kick,
## handball and mark got there a frame early, hung there and then jumped (measured 2026-12-22).
func _steer(i: int, o: Dictionary, dt: float) -> void:
	var due := director.dispose_due(i) if str(o["how"]) != "mark" else director.catch_due(i)
	if due.is_empty():
		return
	if o.has("drop") or o.has("kick_at"):
		# The ball is falling to his boot: the clip keeps the pace the fall was timed at. A snap keeps the
		# director's (_snap_time).
		return
	var to_go := float(o["touch"]) - float(o["t"])
	o["rate"] = clampf(to_go / maxf(float(due["left"]) + dt, 0.02), MOVE_RATE_MIN * MOVE_SPEED, MOVE_RATE_MAX * MOVE_SPEED)


## Where the ball is drawn while his kick or handball has it (Oval3D draws it there), INF while
## it is simply between his palms. A handball sits on the palm that holds it until the fist goes
## through it. A kick's ball leaves both hands as late as it can still fall to the boot by the
## contact, and falls (gravity, from his palms to the top of his boot) to meet it.
func ball_at(i: int) -> Vector3:
	var held := _film_held(i)
	if not held.is_empty():
		return held[0]
	if i < 0 or i >= _once.size():
		return Vector3.INF
	var o: Dictionary = _once[i]
	if turning(i):
		return (players[i]["node"] as Node3D).transform * (_turn_seat(players[i], float(o["t"]))[0] as Vector3)
	if o.is_empty() and taking(i):
		var palms := _palms(players[i])
		var seat: Vector3 = _turn_seat(players[i], float(_take["t"]))[0]
		return (players[i]["node"] as Node3D).transform * (((palms[0] as Vector3) + (palms[1] as Vector3)) * 0.5).lerp(seat, float(_take["w"]))
	if o.is_empty() or not str(o.get("kind", "")) in ["kick", "handball"]:
		return Vector3.INF
	var p: Dictionary = players[i]
	var m: Dictionary = _moments[str(o["anim"])]
	var node: Node3D = p["node"]
	var t := float(o["t"])
	var c := float(o["touch"])
	var xf := node.transform
	if _kick_ball.has(str(o["anim"])):
		return xf * (_film_kick(p, o)[0] as Vector3)
	if t >= c:
		return xf * _limb(p, str(m["limb"]))
	if m.has("ball"):
		return (_film_ball(i, o, p, m)[0] as Vector3)
	if str(o["kind"]) == "handball":
		var palms := _palms(p)
		var hold: Vector3 = palms[1] if str(m["limb"]) == "hand_l" else palms[0]
		return xf * hold + Vector3.UP * ON_PALM
	var to := xf * _contact(i, m)
	if not o.has("drop"):
		# He lets go when the real seconds left to the contact are the time the ball takes to
		# fall from the hand that has it (where it is now) to the top of his boot: g, in real
		# time, whatever pace the clip is played at (measured 2026-11-22: a 0.5 s float, g 7.1,
		# when it was let go from between both palms).
		var hands := _guide(p, str(m["limb"]), xf)
		o["guide"] = float(hands["w"])
		var fall := sqrt(2.0 * maxf((hands["at"] as Vector3).y - to.y, 0.05) / GRAVITY)
		var left := (c - t) / maxf(float(o.get("rate", 1.0)), 0.05)
		if left > fall:
			return Vector3.INF if float(hands["w"]) <= 0.0 else hands["at"]
		o["drop"] = hands["at"]
		o["drop_base"] = xf.origin
		o["drop_clock"] = _clock
		o["drop_span"] = maxf(left, 0.01)
		o["drop_fall"] = o["drop_span"]   # the fall as first timed (measure_oval3d_moves)
		o["drop_g"] = GRAVITY
		o["drop_v0"] = ((to.y - (hands["at"] as Vector3).y) + 0.5 * GRAVITY * left * left) / maxf(left, 0.01)
	_carry_drop(o, xf)
	var from: Vector3 = o["drop"]
	var span := float(o["drop_span"])
	if _clock - float(o["drop_clock"]) >= span:
		# Fallen to the boot's contact point while the clip waits a frame or two short of its
		# contact for the director's touch (HOLD_SHORT): it stays there, in front of him, until the
		# boot arrives. Put on his foot, it was on the turf 0.6 m behind and leapt back up at the
		# kick (director 2026-12-04: "Yes, build it"; id32 f687).
		return to
	var tau := clampf(_clock - float(o["drop_clock"]), 0.0, span)
	var u := tau / span
	var g := float(o["drop_g"])
	o["drop_to"] = to
	return Vector3(lerpf(from.x, to.x, u), from.y + float(o["drop_v0"]) * tau - 0.5 * g * tau * tau, lerpf(from.z, to.z, u))


## A clip read off footage has the filmed ball: [where it is, the way its long axis points], in the world.
## In his hand it is where the film has it in that hand; let go, it takes the film's path from there to the
## top of his boot. It eases from between his palms, where he carried it, over BALL_EASE.
func _film_ball(i: int, o: Dictionary, p: Dictionary, m: Dictionary) -> Array:
	var b: Dictionary = m["ball"]
	var held: Array = b["held"]
	var drop: Array = b["drop"]
	var xf := (p["node"] as Node3D).transform
	var skel: Skeleton3D = p["skel"]
	var hand := _rig * skel.get_bone_global_pose(skel.find_bone(str(b["hand"])))
	var f := float(o["t"]) * float(b["fps"])
	var go := held.size() - 1
	if f < go:
		o["hand"] = [f, hand]
		var q := _film_row(held, f)
		var at := hand * (q[0] as Vector3)
		var axis := (hand.basis * (q[1] as Vector3)).normalized()
		var w := smoothstep(0.0, BALL_EASE, float(o["t"]))
		if w < 1.0:
			var palms := _palms(p)
			var across := ((palms[1] as Vector3) - (palms[0] as Vector3)).normalized()
			at = ((palms[0] + palms[1]) * 0.5).lerp(at, w)
			axis = (across if across.dot(axis) >= 0.0 else -across).slerp(axis, w)
		return [xf * at, xf.basis * axis]
	if not o.has("let_go"):
		# How far his own hand is from the film's as he lets go (his arms are his own length): where it was then,
		# between the last picture and this one. It moves 5 cm on in a picture, and the ball started its fall there.
		if o.has("hand"):
			hand = (o["hand"][1] as Transform3D).interpolate_with(hand, inverse_lerp(float(o["hand"][0]), f, go))
		o["let_go"] = hand * (_film_row(held, go)[0] as Vector3) - (_film_row(drop, 0.0)[0] as Vector3)
	var d := _film_row(drop, f - go)
	var u := clampf((f - go) / maxf(drop.size() - 1, 1.0), 0.0, 1.0)
	var miss := _contact(i, m) - (_film_row(drop, drop.size() - 1.0)[0] as Vector3)
	return [xf * ((d[0] as Vector3) + (o["let_go"] as Vector3).lerp(miss, u)), xf.basis * (d[1] as Vector3)]


## A clip_balls.json row at frame f, between two frames: [place, long axis].
static func _film_row(rows: Array, f: float) -> Array:
	var k := clampi(int(f), 0, rows.size() - 1)
	var n := mini(k + 1, rows.size() - 1)
	var u := clampf(f - k, 0.0, 1.0)
	var a: Array = rows[k]
	var b: Array = rows[n]
	return [Vector3(a[0], a[1], a[2]).lerp(Vector3(b[0], b[1], b[2]), u),
			Vector3(a[3], a[4], a[5]).slerp(Vector3(b[3], b[4], b[5]), u).normalized()]


## A dropped ball goes on with the man who let it go: its fall starts where his hand was on him,
## and his figure is carried on to the contact (his run's spot is re-aimed every frame,
## _track_move). Left where the hand was on the ground, it fell up to 1.5 m behind his hips as he
## ran on to it (seed 42, held ball after the ends change).
func _carry_drop(o: Dictionary, xf: Transform3D) -> void:
	var base: Vector3 = o.get("drop_base", xf.origin)
	var moved := Vector3(xf.origin.x - base.x, 0.0, xf.origin.z - base.z)
	o["drop"] = (o["drop"] as Vector3) + moved
	if o.has("drop_to"):
		o["drop_to"] = (o["drop_to"] as Vector3) + moved
	o["drop_base"] = xf.origin


## A falling kick's ball now: [where it is, how fast it is falling (m/s, up +)].
func _drop_now(o: Dictionary) -> Array:
	var from: Vector3 = o["drop"]
	var span := float(o["drop_span"])
	var tau := clampf(_clock - float(o["drop_clock"]), 0.0, span)
	var g := float(o["drop_g"])
	var v0 := float(o["drop_v0"])
	var to: Vector3 = o.get("drop_to", from)
	var u := tau / span
	var at := Vector3(lerpf(from.x, to.x, u), from.y + v0 * tau - 0.5 * g * tau * tau, lerpf(from.z, to.z, u))
	return [at, v0 - g * tau]


## Where a kicker's hands have the ball before he drops it: between his palms while they are
## together, on the kick-side palm once they part (HELD_GAP..FREE_GAP). {at: world point, w: 0..1
## of the way to that palm}.
func _guide(p: Dictionary, limb: String, xf: Transform3D) -> Dictionary:
	var palms := _palms(p)
	var l: Vector3 = palms[0]
	var r: Vector3 = palms[1]
	var w := smoothstep(HELD_GAP, FREE_GAP, l.distance_to(r))
	var kick_hand: Vector3 = r if limb == "ball_r" else l
	return {"at": xf * ((l + r) * 0.5).lerp(kick_hand, w), "w": w}


## The way the ball's long axis points while his kick has it (world), ZERO when it simply lies
## across his palms. Across the palms while they hold it together, leaning GUIDE_TILT off the
## flat along his run once the kick-side hand has it alone, near upright as it drops.
func ball_axis(i: int) -> Vector3:
	var held := _film_held(i)
	if not held.is_empty():
		return held[1]
	if i < 0 or i >= _once.size():
		return Vector3.ZERO
	var o: Dictionary = _once[i]
	if turning(i):
		return (players[i]["node"] as Node3D).transform.basis * (_turn_seat(players[i], float(o["t"]))[1] as Vector3)
	if o.is_empty() and taking(i):
		var hands := _palms(players[i])
		var seat: Vector3 = _turn_seat(players[i], float(_take["t"]))[1]
		var over := ((hands[1] as Vector3) - (hands[0] as Vector3)).normalized()
		return (players[i]["node"] as Node3D).transform.basis * (over if over.dot(seat) >= 0.0 else -over).slerp(seat, float(_take["w"]))
	if not o.is_empty() and _kick_ball.has(str(o["anim"])):
		return ((players[i]["node"] as Node3D).transform.basis * (_film_kick(players[i], o)[1] as Vector3)).normalized()
	if o.is_empty() or str(o.get("kind", "")) != "kick" or float(o["t"]) >= float(o["touch"]):
		return Vector3.ZERO
	var p: Dictionary = players[i]
	var m: Dictionary = _moments[str(o["anim"])]
	if m.has("ball"):
		return _film_ball(i, o, p, m)[1]
	var xf := (p["node"] as Node3D).transform
	var fwd := xf.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	if o.has("drop"):
		return fwd * cos(DROP_TILT) + Vector3.UP * sin(DROP_TILT)
	var w := float(o.get("guide", 0.0))
	if w <= 0.0:
		return Vector3.ZERO
	var palms := _palms(p)
	var across: Vector3 = xf.basis * ((palms[1] as Vector3) - (palms[0] as Vector3))
	var lean := fwd * cos(GUIDE_TILT) + Vector3.UP * sin(GUIDE_TILT)
	if across.length() < 0.01:
		return lean
	across = across.normalized()
	if across.dot(lean) < 0.0:
		across = -across
	return across.slerp(lean, w).normalized()


## How man `i`'s hands have the ball while it is his, for a touch to move them and it as one (Oval3DBodies.holds): how much
## each hand is on it, 0 to 1 (left, right), and how much of its fall to his boot is gone (z: 0 in his hands, 1 at his boot).
## Carried, both are. In a kick or a handball one hand has it to the end (the guiding hand, the holding palm); the other
## is on it while the palms are together (HELD_GAP..FREE_GAP), and a fist by the time it goes through it.
func grip(i: int) -> Vector3:
	var o: Dictionary = _once[i] if i >= 0 and i < _once.size() else {}
	var kind := str(o.get("kind", ""))
	if not kind in ["kick", "handball"]:
		return Vector3(1.0, 1.0, 0.0)
	var m: Dictionary = _moments[str(o["anim"])]
	var limb := str(m["limb"])
	var t := float(o["t"])
	var c := float(o["touch"])
	# (A handball's limb is the fist; a mark that runs on into one keeps the ball in the hand that met it.)
	var left := limb == "ball_l" if kind == "kick" else (limb == "hand_r") == (str(m["kind"]) == "handball")
	if kind == "kick":
		if t >= c:
			return Vector3(0.0, 0.0, 1.0)
		if _kick_ball.has(str(o["anim"])) or m.has("ball"):
			var f: Dictionary = _kick_ball.get(str(o["anim"]), m.get("ball", {}))
			var release := float(f["release"]) if f.has("release") else ((f["held"] as Array).size() - 1) / float(f["fps"])
			left = str(f["hand"]) == "hand_l"
			if t >= release:
				return Vector3(0.0, 0.0, (t - release) / maxf(c - release, 0.01))
		elif o.has("drop"):
			return Vector3(0.0, 0.0, clampf((_clock - float(o["drop_clock"])) / float(o["drop_span"]), 0.0, 1.0))
	var palms := _palms(players[i])
	var other := 1.0 - smoothstep(HELD_GAP, FREE_GAP, (palms[0] as Vector3).distance_to(palms[1]))
	if kind == "handball":
		other = maxf(other, clampf(1.0 - (c - t) / maxf(float(o.get("rate", 1.0)), 0.05) / BLEND, 0.0, 1.0))
	return Vector3(1.0, other, 0.0) if left else Vector3(other, 1.0, 0.0)


## The man who has marked the ball before the director gives it to him (see _step_once): the
## ball is drawn in his hands. -1 when there is none.
func caught() -> int:
	for i in range(_once.size()):
		var o: Dictionary = _once[i]
		if not o.is_empty() and o.has("caught") and o.get("keep", true):
			return i
	return -1


## A mark's last CATCH_EASE before its contact: the ball comes the rest of the way into his
## hands. {} when nobody's mark is that close. {to: between his palms, where he has run them to as it comes down, end:
## where the flight itself comes down, w: 0..1 of the way}: only what his hands are out by is made up (drawn all the way
## to hands still short of it, it darted the last 2 m).
func catch_at() -> Dictionary:
	var with := int(_take.get("who", -1))
	var left := float(director.ball.get("dur", 0.0)) - float(director.ball.get("t", 0.0))
	if with >= 0 and left <= TAKE_IN:
		var down: Vector2 = director.ball["to"]
		var run: Vector2 = director.tokens[with]["vel"]
		return {"to": (players[with]["node"] as Node3D).transform * _take_at(players[with]) + Vector3(run.x, 0.0, run.y) * maxf(left, 0.0),
				"w": 1.0 - clampf(left / TAKE_IN, 0.0, 1.0), "axis": ball_axis(with),
				"end": Vector3(down.x, float(director.ball["h1"]), down.y)}
	for i in range(_once.size()):
		var o: Dictionary = _once[i]
		if o.is_empty() or str(o.get("kind", "")) != "mark" or o.get("arrived", false):
			continue
		var to_go := float(o["touch"]) - float(o["t"])
		if to_go > CATCH_EASE:
			continue
		var p: Dictionary = players[i]
		var palms := _palms(p)
		var hold: Vector3 = _turn_seat(p, 0.0)[0] if str(o["anim"]) == TURN_CLIP else (palms[0] + palms[1]) * 0.5
		var land: Vector2 = director.ball["to"]
		var runs: Vector2 = Vector2.ZERO if turning(i) else director.tokens[i]["vel"] * maxf(left, 0.0)
		return {"to": (p["node"] as Node3D).transform * hold + Vector3(runs.x, 0.0, runs.y),
				"w": 1.0 - clampf(to_go / CATCH_EASE, 0.0, 1.0),
				"end": Vector3(land.x, float(director.ball["h1"]), land.y)}
	return {}


## The director's touch for his move: a clip still short of its contact plays out at its fastest
## (a mark's at once: the ball is in his hands), whatever is left past CATCH_UP_MAX is cut.
func _arrive(i: int, o: Dictionary) -> void:
	o["arrived"] = true
	if o.has("kick_at"):
		_struck = true   # his boot is there already (_snap_time)
		return
	var to_go := float(o["touch"]) - float(o["t"])
	if str(o["anim"]) == TURN_CLIP and str(o["how"]) == "mark":
		if to_go > TURN_LATE:
			_snap(i, players[i])
			o["t"] = float(o["touch"])
		_turn_on(o)
		return
	if o.has("drop") and to_go > maxf(1.25 * float(o.get("last", 0.0)), HOLD_SHORT + 0.001):
		# The ball is already falling to his boot: the clip hurries to the contact and the fall
		# is re-timed to meet it from where the ball is now, never slower than gravity.
		_carry_drop(o, (players[i]["node"] as Node3D).transform)
		var now := _drop_now(o)
		var span := to_go / (MOVE_RATE_MAX * MOVE_SPEED)
		var to := (players[i]["node"] as Node3D).transform * _contact(i, _moments[str(o["anim"])])
		var g := 2.0 * ((now[0] as Vector3).y + float(now[1]) * span - to.y) / (span * span)
		var v0 := float(now[1])
		if g < GRAVITY:
			g = GRAVITY
			v0 = (to.y - (now[0] as Vector3).y + 0.5 * g * span * span) / span
		o["drop"] = now[0]
		o["drop_clock"] = _clock
		o["drop_span"] = span
		o["drop_v0"] = v0
		o["drop_g"] = g
		o["rate"] = MOVE_RATE_MAX * MOVE_SPEED
		_launching = i
		return
	if to_go <= 0.0:
		o["rate"] = MOVE_SPEED
		return
	if to_go <= maxf(1.25 * float(o.get("last", 0.0)), HOLD_SHORT + 0.001):
		# On time: the contact is the next pose along, drawn this frame (_step_once).
		o["rate"] = maxf(float(o["rate"]), MOVE_SPEED)
		if str(o["how"]) != "mark":
			_launching = i
		return
	if str(o["how"]) == "mark" or to_go > CATCH_UP_MAX:
		_snap(i, players[i])
		o["t"] = float(o["touch"]) - (0.0 if str(o["how"]) == "mark" else CATCH_UP_MAX)
	o["rate"] = MOVE_SPEED if str(o["anim"]) == TURN_CLIP and to_go <= TURN_LATE else MOVE_RATE_MAX * MOVE_SPEED
	if str(o["how"]) != "mark":
		_launching = i


## Whether a filmed ball left his boot since this was last asked: it is on the flight's line already.
func struck() -> bool:
	var was := _struck
	_struck = false
	return was


## The man launch_pending draws the ball for, -1 when none.
func launching() -> int:
	return _launching


## The man whose kick or handball the director has already let go but whose clip has not reached
## its contact yet: where the ball is drawn until it does (on his palm, or falling to his boot).
## INF when there is none.
func launch_pending() -> Vector3:
	if _launching < 0:
		return Vector3.INF
	var o: Dictionary = _once[_launching]
	if o.is_empty() or not str(o.get("kind", "")) in ["kick", "handball"] or o.get("launched", false):
		_launching = -1
		return Vector3.INF
	if float(o["t"]) >= float(o["touch"]):
		# The contact frame itself: on the boot or fist, then the flight takes it.
		o["launched"] = true
	var at := ball_at(_launching)
	if at == Vector3.INF:
		# Still between his palms (a cut clip short of its drop).
		var palms := _palms(players[_launching])
		at = (players[_launching]["node"] as Node3D).transform * ((palms[0] + palms[1]) * 0.5)
	return at

