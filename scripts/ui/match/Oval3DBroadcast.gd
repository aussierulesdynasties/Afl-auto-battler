class_name Oval3DBroadcast
extends RefCounted
## The match's TV coverage on the 3D oval (row 202, 2e): which camera the picture comes from, and
## where it points. Each camera works as a real broadcast camera does: it stands still on its
## mount and only pans, tilts and zooms to follow the play.
##
## The main camera (rule 2.93) is the real AFL main camera (Free TV Australia OP-33): on the
## centre line, 15 m up and 25 m back from the near boundary. It aims at the ball, its aim
## smoothed over the last half second of play as an operator's hand smooths it, and zooms so 57 m
## of ground are across the picture where it aims (about a third of the ground). On a phone the
## picture is taller than a TV picture (rule 2.105) at the same zoom: the width sets the lens.
## Nobody within 20 m of the lens is drawn (rule 2.101), so no supporter blocks the picture.
## Rule 2.111: the phone's picture is taller than TV's, so the main camera normally zooms in until
## its top and bottom are a TV picture's (about 26 m across), a strip of crowd and no sky. It
## zooms out to the wide shot (57 m across, the ball in the middle, sky over the stand) while a
## kick of 40 m or more is in the air, and while the players walk back for a centre bounce (after
## a goal, once its replay is over, and at the start of each quarter), then back in for the
## bounce. Each zoom is quick but eased, half a second of real time at any match speed.
## Within the TV picture the operator works the zoom as real TV does (Seven and Fox, 2025, measured
## in rule 2.111: 19-42 m across a 16:9 picture at a contest, up to about 60 m in open play; the
## MCG's stand cameras "closely follow or anticipate the play", MKTG 2021): tight, 34 m across the
## TV picture, while bodies crowd the ball (7 or more men within 9 m of it, a ball-up's pack, a
## centre bounce), out to 50 m as play spreads, and wide enough for a short kick's flight to its
## target. The zoom moves like an operator's hand: eased in and out, about 0.6 s of real time.
## The aim leads the ball, as an operator gives play room to run into: it looks where the ball is
## going (its speed over the last fifth of a second, 0.6 s ahead, at most 30% of the TV picture's
## width). Over a match at 4x the ball then sits a little behind the picture's middle on its way
## (13% of the half-width), where the half-second smoothing alone left it 27% ahead, trailing the
## play, and nearer the edge (in the picture 99.8% of frames, was 98.3%).
##
## A set shot (rule 2.102, "do what happens IRL") cuts live to the camera behind the goals at the
## far end, behind the kicker's back (15 m up, 25 m back from that goal line), from when the man who
## marked lines up until a third of a second after the ball reaches the goals, then back to the
## main camera. Real TV frames that shot on the posts he kicks at, not on him (Seven, Adelaide v
## Geelong and Fox, Fremantle v St Kilda, 2025, measured on the 6.4 m gaps between the posts):
## 42 m across at the goal line, aimed 3.3 m up it, so the goal line sits two thirds down a
## 16:9 picture with the crowd behind the posts above. It holds still while he kicks.
##
## A ball-up around the ground (rule 2.103) cuts to about a second close on each ruckman while
## the pack settles, then back to the main camera just before the umpire throws it up. Real TV
## shoots those close-ups from its wing cameras (the centre one and one at each 50 m line, Free
## TV OP-33): the shot comes from the first of them with a clear line to the ruckman, so no other
## man stands in front of him.
##
## After a goal (rule 2.96) one replay: the last moments of the kick, from the camera behind the
## goals he kicked at, looking back at him with the posts in front (_replay_shot), at half real speed (a 1.7 s kick and flight shows over 3.4 s), while play goes on
## underneath and the players walk back; the centre bounce waits for the replay to end. A skip
## (skip_replay) brings the picture back live at once. A behind gets none, except the deciding
## one (it is the last score and wins or levels the game), replayed after the siren.
##
## As real TV does (Seven's and Fox Footy's replay stings), the picture goes into the replay and
## back out of it behind a sting: a band sweeps across the picture in the scoring club's colours,
## and the cut happens while the band covers it, so live and replay never meet in a bare cut.
## The sting is WIPE_S of real time, at any match speed; PitchView draws it (sting()). A tap
## skips at once, with no sting (rule 2.110).
##
## Times are match seconds as the view plays them (the speed the coach picked applied), so at 4x
## the picture is the 1x picture played four times as fast.

## How high every camera's mount stands (m).
const EYE_UP := 15.0          # m above the ground
## How far back from the boundary or the goal line a camera stands (m).
const EYE_BACK := 25.0        # m back from the boundary
## The main camera's wide shot: metres across the picture where it aims.
const MAIN_WIDTH := 57.0      # m of ground across the picture where the main camera aims
## Seconds of play the main camera's aim is averaged over.
const MAIN_SMOOTH := 0.5      # s of play the main camera's aim is averaged over
## How high over the ball's spot (m) the main camera aims.
const AIM_Y := 1.0            # m: the camera aims this high over the ball's spot
## The lens's near plane (m): nobody nearer is drawn.
const NEAR := 20.0            # m: nobody nearer the lens is drawn (rule 2.101)
## The near plane at the grounds whose stand hangs a roof or an upper deck across the play from the match camera (the director,
## 27 Dec 2026: "Only those eight"). A man on the near boundary line is still drawn whole.
const NEAR_CLEAR := 27.0
## The model folders of those eight grounds.
const NEAR_CLEAR_AT := ["traeger", "blacktown", "cazalys", "norwood", "riverway", "mars", "gmhba", "summit"]
## The goals camera: metres across the picture at the goal line.
const GOALS_WIDTH := 42.0     # m across the picture at the goal line it is kicked at
## How high up the goal line (m) the goals camera aims.
const GOALS_AIM_Y := 3.3      # m up the goal line the goals camera aims
## Seconds the goals camera holds after the ball has come down past the goals.
const SHOT_TAIL := 0.33       # s on the goals camera after the ball comes down past the goals
## A ruckman's close-up: metres across the picture at him.
const CLOSE_WIDTH := 3.2      # m across the picture at a ruckman, close
## Seconds a close-up's aim is averaged over.
const CLOSE_SMOOTH := 0.3     # s
## How high (m) the close-up aims: his chest.
const CLOSE_AIM_Y := 1.2      # m: his chest
## Director seconds into the pack when the close-ups change: to the first ruckman, the second, then back wide.
const CLOSE_FROM := [2.15, 3.63, 4.95]  # director s into the pack: ruck one, ruck two, back wide
## m along the wing to the 50 m line cameras.
static func wing_50() -> float:
	return MatchMotion.HALF_LEN - 50.0

## How near the sight line (m) another man may stand before he blocks a wing camera.
const CLEAR := 0.5            # m: a man nearer the sight line than this blocks the close-up
## The replay's speed against real time.
const REPLAY_RATE := 0.5      # the replay plays at half real speed
## Director seconds the replay starts before the kick.
const REPLAY_BEFORE := 1.2    # director s of the replay before the kick: him gathering and kicking
## Director seconds the replay runs on after the ball reaches the goals.
const REPLAY_AFTER := 0.23    # ...and after the ball reaches the goals
## Metres across the replay's picture at the kicker as he kicks.
const REPLAY_TIGHT := 9.0     # m across the replay's picture at the kicker as he kicks
## How much wider (m) the replay's picture gets per metre the ball has gone.
const REPLAY_OPEN := 0.55     # ...and wider by this per metre the ball has gone
## The lowest (m) the replay aims over the ball.
const REPLAY_AIM_Y := 1.3     # m: the replay aims no lower than this over the ball
## The replay stops widening once the ball has gone this far (m).
const REPLAY_WIDE := 16.0     # m: it widens no further than after the ball has gone this far
## How far out from the goal line (m) the replay stops following the ball.
const REPLAY_HOLD := 12.0     # m out from the goal line the replay stops following the ball...
## The lowest (m) the replay aims once it holds there, so both posts are in the picture.
const REPLAY_HOLD_Y := 5.0    # ...and aims at least this high there, both posts in the picture
## A kick from nearer the goal line than this (m) is a close one: every set shot snap (MatchDirector.SNAP_FAR), and any
## other kick from there. The replay keeps the kicker and the ball both in the picture (_replay_shot).
const REPLAY_NEAR := 18.0
## Where (m to either side of the middle) the replay's camera may stand for a kick from inside REPLAY_NEAR: the
## first place with the clearest view of him and the ball, past the posts and the men between.
const REPLAY_EYES: Array[float] = [0.0, 4.0, -4.0, 8.0, -8.0, 12.0, -12.0, 16.0, -16.0, 20.0, -20.0]
## How near the sight line (m) a post may stand before it hides a ball: its own half width and the ball's.
const POST_CLEAR := 0.3
## How near the kicker (m) another man must be to hide him: the camera looks down over anyone further off.
const REPLAY_MEN := 6.0
## How tall (m) a man in the way counts.
const MAN_H := 1.9
## Director seconds before and after the kick that the view must be clear for.
const REPLAY_SEEN := Vector2(0.9, 0.5)
## Within this many director seconds of the kick a hidden picture counts REPLAY_STRIKE_X times: the strike itself.
const REPLAY_STRIKE := 0.15
const REPLAY_STRIKE_X := 4
## How quickly (per real second) the replay's aim follows the ball.
const REPLAY_FOLLOW := 6.0    # 1/s: how quickly the replay's operator follows the ball (real time)
## Real seconds a sting takes; the band covers the picture at its middle.
const WIPE_S := 0.5           # real s of a sting: the band covers the picture at its middle
## A kick at least this long (m) is watched on the wide shot.
const LONG_KICK := 40.0       # m: a kick at least this long is watched on the wide shot
## Real seconds a zoom to or from the wide shot takes.
const ZOOM_S := 0.5           # real s a zoom takes, in or out
## Metres across a TV picture at a contest.
const TV_TIGHT := 34.0        # m across a 16:9 TV picture at a contest (real: 19-42)
## Metres across a TV picture in open play.
const TV_OPEN := 50.0         # ...in open play (real: up to about 60)
## Men this near the ball (m) crowd it.
const CROWD_R := 9.0          # m: men this near the ball crowd it
## At this many crowding men or fewer, the open width.
const CROWD_LO := 3           # this many crowding men or fewer: the open width
## At this many crowding men or more, the tight width.
const CROWD_HI := 7           # ...this many or more: the tight width
## Seconds of play the crowd count is averaged over.
const CROWD_SMOOTH := 1.0     # s of play the crowd count is averaged over
## A short kick in the air keeps this much more than its length in the picture (m).
const FLIGHT_EDGE := 14.0     # m: a short kick in the air keeps this much more than its length in shot
## How quick the operator's zoom hand is (rad/s, critically damped).
const ZOOM_W := 7.0           # rad/s: the operator's zoom hand (critically damped; ~0.6 s to settle)
## Seconds ahead the aim leads the ball.
const LEAD_S := 0.6           # s ahead the aim leads the ball
## The most the aim leads, as a share of the TV picture's width.
const LEAD_MAX := 0.3         # ...at most this share of the TV picture's width
## Seconds the ball's speed is measured over.
const VEL_S := 0.2            # s the ball's speed is measured over
## Metres across the picture at a tackle that stops play.
const INCIDENT_WIDTH := 8.0  # m across the picture at a tackle that stops play (incident_cuts)
## The furthest (m) a tackle clip may carry its tackler for a close cut.
const INCIDENT_WARP := 3.0   # m: the most a tackle clip may carry its tackler for a close cut
## A ball moved further than this (m) in one frame was put back; the camera goes straight there.
const CUT := 8.0              # m: a ball moved further than this in one frame was put back (a
                              # bounce after a goal, the change of ends); the camera goes straight there

## The 3D match this films.
var oval: Oval3D
## The oval's camera, which this moves.
var camera: Camera3D
## The main camera's aims over the last MAIN_SMOOTH s: [t, world aim].
var _trail: Array = []        # [[t, world aim]] over the last MAIN_SMOOTH s
## Match seconds this broadcast has run.
var _t := 0.0                 # match seconds this broadcast has run
## Where the ball was last frame.
var _last_ball := Vector3.INF # where the ball was last frame
## The camera the picture comes from: "main" or "goals".
var shot := "main"            # the camera the picture comes from: "main" or "goals"
## The goals camera's end: the goal line's x on the ground.
var _end_x := 0.0             # the goals camera's end: the goal line's x on the ground (+ or -)
## Seconds left on the goals camera after the ball got there; -1 not yet.
var _tail := -1.0             # s left on the goals camera after the ball got there; -1 not yet
## The event of the shot the goals camera is on.
var _shot_k := -1            # the shot the goals camera is on (its event)
## The wing camera a close-up is shot from.
var _close_eye := Vector3.ZERO  # the wing camera the close-up is shot from
## The ruckman the close-up is on; -1 none.
var _close_who := -1          # the ruckman the close-up is on; -1 none
## The close-up's aims, for smoothing.
var _close_trail: Array = []
## The recording for a replay, one record a frame: {t, men, ball, x}, director time.
var _rec: Array = []          # [{t, men: [[xform, rots, hip]], ball, x}] for a replay; director time
## The event of the shot being recorded; -1 none.
var _rec_k := -1              # the shot being recorded (its event); -1 none
## The goal line the recorded shot is kicked at.
var _rec_x := 0.0             # ...and the goal line it is kicked at
## Director time the ball left his boot; -1 not yet.
var _kick_t := -1.0           # director time the ball left his boot; -1 not yet
## Director time the ball reached the goals; -1 not yet.
var _score_t := -1.0          # ...and reached the goals
## The clip being replayed (a slice of _rec); empty when live.
var _replay: Array = []       # the clip being replayed (a slice of _rec); empty when live
## The clip's last record's time (director time).
var _replay_end := 0.0        # its last record's time (director time)
## The goal line the replayed kick went at.
var _replay_x := 0.0          # the goal line it was kicked at
## Where the replay is (director time).
var _replay_t := 0.0          # where the replay is (director time)
## The deciding behind's clip, kept for after the siren.
var _after_siren: Array = []  # the deciding behind's clip, for after the siren
## The side that kicked the deciding behind.
var _after_side := 0          # ...and the side that kicked it
## True while the picture shows a replay.
var replaying := false        # the picture shows a replay
## Where the replay's camera aims, followed in real time.
var _r_aim := Vector3.INF     # where the replay's camera aims (followed in real time)
## Metres from the middle the replay's camera stands (REPLAY_EYES).
var _r_side := 0.0
## Metres across the replay's picture at its aim.
var _r_width := 0.0           # ...and m across the picture there
## Real seconds into a sting; -1 none.
var _wipe := -1.0             # real s into a sting; -1 none
## True while the sting takes the picture out of the replay.
var _out := false             # the sting is taking the picture out of the replay
## The replay the sting covers the cut to; empty for a sting back to live.
var _wipe_clip: Array = []    # the replay the sting is covering the cut to; [] a sting back to live
## The side whose score is replayed: the sting's colours.
var replay_side := 0          # the side that scored the goal being replayed (the sting's colours)
## True while a long kick's zoom out still runs.
var _kick_wide := false       # a long kick's zoom out still running (rule 2.111)
## The main camera's zoom: 0 the TV-height shot, 1 the wide shot.
var _zoom := 1.0              # 0 the normal TV-height shot, 1 the wide shot (rule 2.111)
## Metres across the TV picture the main camera is zoomed to now.
var tv_width := TV_OPEN       # m across the 16:9 TV picture the main camera is zoomed to now
## How fast (m/s) that zoom is moving.
var _tv_vel := 0.0            # m/s the zoom is moving (the operator's hand)
## The crowd counts over the last CROWD_SMOOTH s: [t, men crowding the ball].
var _crowd: Array = []        # [[t, men crowding the ball]] over the last CROWD_SMOOTH s
## The ball's places over the last VEL_S s: [t, world ball].
var _ball_trail: Array = []   # [[t, world ball]] over the last VEL_S s
## Seconds ahead the aim leads the ball (LEAD_S; a tool may try others).
var lead_s := LEAD_S          # s ahead the aim leads the ball (a tool may try others)
## Chosen 2026-11-21 ("B: close cut", row 202, 2e): a tackle that stops play (held to a
## ball-up, or a holding-the-ball or dropped-ball free) cuts to the nearest clear wing camera,
## INCIDENT_WIDTH across on the two men, from the moment it lands until they are back on their
## feet (MatchDirector.TAKE_UP), then back to the main camera. A tackle that spills the ball
## free stays on the main camera: real TV does not cut away from live play.
var incident_cuts := true
## A man down hurt (Oval3DInjury): at the first dead ball after he goes down (a stoppage, a free
## or mark being taken), and again at the first after he starts walking off, the picture cuts to
## the nearest clear wing camera, INJURY_WIDTH across on him and his trainers, for INJURY_HOLD
## director seconds, as AFL TV shows the hurt man while play waits. Live play is never cut away
## from for him.
const INJURY_WIDTH := 9.0
## Director seconds the picture stays on a hurt man.
const INJURY_HOLD := 4.0
## The hurt man the picture is on, {pid, t0}; {} none.
var _hurt := {}               # {pid, t0}: the hurt man the picture is on; {} none
## The hurt men's moments already shown, keyed "pid|down" or "pid|walk".
var _hurt_seen := {}          # "pid|down" / "pid|walk" shown already
## The wing camera the hurt man is shot from.
var _hurt_eye := Vector3.ZERO
## The hurt man's aims, for smoothing.
var _hurt_trail: Array = []
## The tackle the picture is on, {who, victim, t0}; {} none.
var _inc := {}                # {who, victim, t0}: the tackle the picture is on; {} none
## The wing camera the tackle is shot from.
var _inc_eye := Vector3.ZERO
## The tackle's aims, for smoothing.
var _inc_trail: Array = []


## Takes over the oval's camera: width fixed, near plane at NEAR.
func _init(p_oval: Oval3D) -> void:
	oval = p_oval
	camera = oval.camera
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.near = near_at(GroundModels.slug_for(oval.ground) if oval.ground != "" else "")


## How near the lens anything is drawn at the ground of model folder `slug` (m).
static func near_at(slug: String) -> float:
	return NEAR_CLEAR if slug in NEAR_CLEAR_AT else NEAR


## The main camera's mount, in the world (the ground turns under it at a change of ends; the
## camera stays on the near wing).
static func main_eye() -> Vector3:
	return Vector3(0.0, EYE_UP, MatchMotion.HALF_WID + EYE_BACK)


## One frame of the picture: `dt` match seconds since the last (0 places it at once), `wall`
## real seconds (0 while the match is paused).
func frame(dt: float, wall := 0.0) -> void:
	_t += dt
	_record()
	_step_wipe(wall)
	if replaying:
		_play_replay(wall)
		return
	var bp := oval.ball.global_position
	var aim := Vector3(bp.x, AIM_Y, bp.z)
	if dt <= 0.0 or bp.distance_to(_last_ball) > CUT:
		_trail.clear()
		_ball_trail.clear()
		_crowd.clear()
	_last_ball = bp
	var want_tv := _tv_want()
	var main_aim := _smooth(_trail, aim + _lead(bp, want_tv), MAIN_SMOOTH)
	_set_shot(dt)
	if replaying:
		_play_replay(0.0)
		return
	_set_close()
	_set_incident()
	_set_hurt()
	var hurt_shot := not _hurt.is_empty() and shot == "main" and _inc.is_empty()
	if _close_who >= 0 or shot == "goals" or not _inc.is_empty() or hurt_shot:
		# Off the main camera, its operator sets his zoom for when the picture comes back.
		tv_width = want_tv
		_tv_vel = 0.0
	if hurt_shot:
		var h := oval.injury.hips(oval.injury._scene_of_pid(str(_hurt["pid"])))
		_shoot(_hurt_eye, _smooth(_hurt_trail, Vector3(h.x, 0.5, h.z), CLOSE_SMOOTH), INJURY_WIDTH)
	elif _close_who >= 0:
		var gp := ((oval.players[_close_who] as Dictionary)["node"] as Node3D).global_position
		_shoot(_close_eye, _smooth(_close_trail, Vector3(gp.x, CLOSE_AIM_Y, gp.z), CLOSE_SMOOTH), CLOSE_WIDTH)
	elif not _inc.is_empty() and shot == "main":
		# The hips as drawn: a tackle clip carries the bodies off their nodes (root motion).
		var a := oval.global_transform * oval.anim._hips_world(oval.players[int(_inc["who"])]).origin
		var b := oval.global_transform * oval.anim._hips_world(oval.players[int(_inc["victim"])]).origin
		var mid := (a + b) * 0.5
		_shoot(_inc_eye, _smooth(_inc_trail, Vector3(mid.x, 0.6, mid.z), CLOSE_SMOOTH), INCIDENT_WIDTH)
	elif shot == "goals":
		_goals_shot(signf((oval.global_transform * Vector3(_end_x, 0.0, 0.0)).x))
	else:
		_shoot(main_eye(), main_aim, MAIN_WIDTH)
		var b: Dictionary = oval.director.ball
		if str(b.get("mode", "")) == "flight" and (b["from"] as Vector2).distance_to(b["to"]) >= LONG_KICK:
			_kick_wide = true
		elif _zoom >= 1.0:
			_kick_wide = false
		# A long kick's zoom always runs its whole half second ("B: steady half second"), so at
		# speed the picture is fully wide just after the ball lands, then eases back in.
		var want := 1.0 if _kick_wide or _wide() else 0.0
		if dt > 0.0:  # paused or placed at once: the zoom holds
			var real := wall if wall > 0.0 else dt
			_zoom = move_toward(_zoom, want, real / ZOOM_S)
			# The operator's hand on the zoom: a critically damped spring, eased at both ends.
			var acc := ZOOM_W * ZOOM_W * (want_tv - tv_width) - 2.0 * ZOOM_W * _tv_vel
			_tv_vel += acc * real
			tv_width += _tv_vel * real
		elif _trail.size() <= 1:
			tv_width = want_tv
			_tv_vel = 0.0
		_tv_height(smoothstep(0.0, 1.0, _zoom))


## Rule 2.111: besides a long kick, the main camera is wide for the opening picture of each
## quarter and while the players set up for a centre bounce, until the umpire is about to
## bounce it. (A centre bounce's beat is named for what follows the bounce; its first phase is the
## centre set-up.)
func _wide() -> bool:
	var d = oval.director
	if d._beat.is_empty():
		return true
	if d.bounce_next() or d._pi >= d._phases.size() or d._phases.is_empty():
		return false
	var first: Dictionary = d._phases[0]
	if str(first.get("t", "")) != "setup" or str(first.get("mode", "")) != "centre":
		return false
	return str((d._phases[d._pi] as Dictionary).get("t", "")) == "setup"


## How wide the operator wants the TV picture now (metres across a 16:9 picture where it aims):
## tight while men crowd the ball, open as play spreads, and a short kick's whole flight in shot.
func _tv_want() -> float:
	var d = oval.director
	var b: Dictionary = d.ball
	var bp: Vector2 = b["pos"]
	var n := 0
	for t in d.tokens:
		if (t["pos"] as Vector2).distance_to(bp) < CROWD_R:
			n += 1
	var stop: Dictionary = d.stoppage_now()
	if not d.ballup_now().is_empty() or float(stop.get("in", INF)) < 1.5:
		_crowd.clear()  # the pack at a ball-up, the centre square at the bounce: tight at once
		n = CROWD_HI
	_crowd.append([_t, float(n)])
	while _crowd.size() > 1 and _t - float(_crowd[0][0]) > CROWD_SMOOTH:
		_crowd.pop_front()
	var mean := 0.0
	for c in _crowd:
		mean += float(c[1])
	mean /= float(_crowd.size())
	var f := clampf((mean - CROWD_LO) / float(CROWD_HI - CROWD_LO), 0.0, 1.0)
	var w := lerpf(TV_OPEN, TV_TIGHT, smoothstep(0.0, 1.0, f))
	if str(b.get("mode", "")) == "flight":
		w = maxf(w, minf((b["from"] as Vector2).distance_to(b["to"]) + FLIGHT_EDGE, MAIN_WIDTH))
	return w


## Where the aim leads the ball (world metres): its speed over the last VEL_S s, LEAD_S ahead,
## at most LEAD_MAX of a TV picture `tv_w` wide; nothing up or down.
func _lead(bp: Vector3, tv_w: float) -> Vector3:
	_ball_trail.append([_t, bp])
	while _ball_trail.size() > 2 and _t - float(_ball_trail[1][0]) >= VEL_S:
		_ball_trail.pop_front()
	var span := _t - float(_ball_trail[0][0])
	if span <= 0.0:
		return Vector3.ZERO
	var v: Vector3 = (bp - (_ball_trail[0][1] as Vector3)) / span
	v.y = 0.0
	return (v * lead_s).limit_length(LEAD_MAX * tv_w)


## The main camera, aimed and zoomed for the wide shot, narrowed to the TV picture's height:
## `wide` 0 is a 16:9 picture `tv_width` across, its top and bottom on the phone's taller
## picture; 1 the wide shot.
func _tv_height(wide: float) -> void:
	var vs := camera.get_viewport().get_visible_rect().size
	var tw := tan(deg_to_rad(camera.fov) * 0.5)
	var tv := tw * tv_width / MAIN_WIDTH * 9.0 / 16.0 * vs.x / vs.y  # the TV picture's half-height, as a half-width here
	camera.fov = rad_to_deg(2.0 * atan(lerpf(tv, tw, wide)))


## The kick the goals camera waits for is through. The kicker's pause on his mark (before the
## kick) reads as no shot at all, so the camera holds until play is past the kick's own event.
func _past_shot() -> bool:
	var d = oval.director
	if d._beat.is_empty():
		return d.cursor > _shot_k
	var bk := int(d._beat["k"])
	return bk > _shot_k or (bk == _shot_k and d._pi >= d._phases.size())


## Rule 2.102: on the goals camera from the line-up to SHOT_TAIL after the ball comes down. A shot carries on past the line
## (24 Dec 2026): counted from the line, the picture cut away as the ball came down in the crowd, and a miss then sat
## between the big posts (25 Dec 2026).
func _set_shot(dt: float) -> void:
	var s := oval.director.shot_now()
	if shot == "main":
		if not s.is_empty() and not bool(s["set"]) and str(s["phase"]) == "celebrate" 				and _score_t >= 0.0 and oval.director.time > _score_t + REPLAY_AFTER \
				and not oval.director.coming_down():
			# A shot from general play, watched on the main camera: its replay once it is through and down.
			_after_score()
			return
		if not s.is_empty() and bool(s["set"]) and str(s["phase"]) != "celebrate":
			shot = "goals"
			_end_x = (s["to"] as Vector2).x
			_shot_k = int(s["k"])
			_tail = -1.0
		return
	if _tail < 0.0 and ((s.is_empty() and _past_shot()) or (not s.is_empty() and str(s["phase"]) == "celebrate")):
		_tail = SHOT_TAIL
	elif _tail >= 0.0 and not oval.director.coming_down():
		_tail -= dt
		if _tail <= 0.0:
			shot = "main"
			_tail = -1.0
			_after_score()


## Rule 2.103: the close-up on each ruckman in a ball-up's wait, by how long the pack has stood.
func _set_close() -> void:
	var b := oval.director.ballup_now()
	var who := -1
	if not b.is_empty():
		var t := float(b["t"])
		for i in range(2):
			if t >= float(CLOSE_FROM[i]) and t < float(CLOSE_FROM[i + 1]):
				who = int((b["rucks"] as Array)[i])
	if who != _close_who and who >= 0:
		_close_eye = _clear_eye(who)
		_close_trail.clear()
	_close_who = who


## The tackle the picture cuts to (incident_cuts): it lands (the director's "down") on a free
## paid off it, or a tackle held to a ball-up; it holds until both men are up.
func _set_incident() -> void:
	var d = oval.director
	if not incident_cuts:
		_inc = {}
		return
	if not _inc.is_empty() and (d.time - float(_inc["t0"]) >= d.TAKE_UP
			or not _paired(int(_inc["who"]), int(_inc["victim"]))):
		_inc = {}
	if d._beat.is_empty() or d._pi >= d._phases.size():
		return
	var p: Dictionary = d._phases[d._pi]
	if str(p.get("t", "")) != "down" or not p.get("_entered", false):
		return
	var k := int(d._beat["k"])
	if not _inc.is_empty() and int(_inc["k"]) == k:
		return
	var kind := str(d._beat.get("kind", ""))
	var stops := kind == "free"
	if kind == "tackle":
		var nk: int = d._next_real(k)
		stops = nk >= 0 and str((d.events[nk] as Dictionary).get("kind", "")) == "ballup"
	if not stops or not _paired(int(p["who"]), int(p["victim"])):
		return
	_inc = {"k": k, "who": int(p["who"]), "victim": int(p["victim"]), "t0": d.time}
	_inc_eye = _clear_eye(int(p["victim"]))
	_inc_trail.clear()


## The hurt man the picture cuts to (INJURY_HOLD), at a dead ball only.
func _set_hurt() -> void:
	var d = oval.director
	if oval.injury == null:
		return
	if not _hurt.is_empty():
		if d.time - float(_hurt["t0"]) < INJURY_HOLD and not oval.injury._scene_of_pid(str(_hurt["pid"])).is_empty():
			return
		_hurt = {}
	var dead: bool = not d.stoppage_now().is_empty() or not d.free_now().is_empty() \
			or str(d.ball.get("mode", "")) == "dead"
	if not dead or shot != "main" or _close_who >= 0:
		return
	for sc in oval.injury.scenes:
		var key := "%s|%s" % [sc["pid"], "walk" if str(sc["stage"]) == "walk" else "down"]
		if _hurt_seen.has(key):
			continue
		_hurt_seen[key] = true
		_hurt = {"pid": str(sc["pid"]), "t0": d.time}
		_hurt_eye = _clear_eye_at(oval.injury.hips(sc), -1)
		_hurt_trail.clear()
		return


## Both men are in the same tackle clip, drawn where the director has them (a tackle the
## clip had to carry its tackler far to reach is not one to look at close).
func _paired(who: int, victim: int) -> bool:
	var a: Array = oval.anim._in
	var pr: Dictionary = a[who]
	if pr.is_empty() or a[victim] != pr:
		return false
	return float((pr["rec"] as Dictionary).get("warp_m", 0.0)) <= INCIDENT_WARP


## The first wing camera (the centre one, then the nearer 50 m one, then the other) with a clear
## line to `who`: nobody else nearer that line than CLEAR between the lens and him.
func _clear_eye(who: int) -> Vector3:
	return _clear_eye_at(((oval.players[who] as Dictionary)["node"] as Node3D).global_position, who)


## _clear_eye for the spot `at`, leaving man `who` out of the check (-1: nobody); the centre camera when none is clear.
func _clear_eye_at(at: Vector3, who: int) -> Vector3:
	var a2 := Vector2(at.x, at.z)
	var side := signf(at.x) if at.x != 0.0 else 1.0
	var eyes := [main_eye(), main_eye() + Vector3(side * wing_50(), 0.0, 0.0),
			main_eye() - Vector3(side * wing_50(), 0.0, 0.0)]
	for eye in eyes:
		var e2 := Vector2((eye as Vector3).x, (eye as Vector3).z)
		var clear := true
		for i in range(oval.players.size()):
			if i == who:
				continue
			var gp: Vector3 = ((oval.players[i] as Dictionary)["node"] as Node3D).global_position
			var g2 := Vector2(gp.x, gp.z)
			var q := Geometry2D.get_closest_point_to_segment(g2, e2, a2)
			if q.distance_to(g2) < CLEAR and q.distance_to(a2) > 0.3:
				clear = false
				break
		if clear:
			return eye
	return eyes[0]


## Rule 2.96: while a shot at goal is on, every man's place and pose, the umpires' and the
## ball's, each frame (director time), for its replay.
func _record() -> void:
	var d = oval.director
	var now: float = d.time
	if not _rec.is_empty() and now < float(_rec[-1]["t"]) - 0.5:
		_rec.clear()  # the clock went back: a new period
	if not _rec.is_empty() and now <= float(_rec[-1]["t"]):
		return  # paused
	var s: Dictionary = d.shot_now()
	if s.is_empty():
		if _score_t >= 0.0 and shot != "goals" and now > _score_t + REPLAY_AFTER + SHOT_TAIL + 0.5:
			_score_t = -1.0  # a score with no replay (a behind): done with
		if _score_t < 0.0:
			_rec_k = -1
			_kick_t = -1.0
	var met := {}
	if not s.is_empty():
		var k := int(s["k"])
		if k != _rec_k:
			_rec_k = k
			_kick_t = -1.0
			_score_t = -1.0
			_rec_x = (s["to"] as Vector2).x
		var phase := str(s["phase"])
		if phase == "flight" and _kick_t < 0.0:
			_kick_t = now
			if not _rec.is_empty():
				met = oval.anim.strike
			if not met.is_empty():
				_kick_t = maxf(now - float(met["ago"]), float(_rec[-1]["t"]) + 0.001)
		if (phase == "emit" or phase == "celebrate") and _score_t < 0.0:
			_score_t = now
	if _score_t >= 0.0 and now > _score_t + REPLAY_AFTER + 0.1:
		return
	# Outside a shot only the last moments are kept: a shot's replay starts before its kick.
	if _rec_k < 0:
		while not _rec.is_empty() and now - float(_rec[0]["t"]) > REPLAY_BEFORE + 0.2:
			_rec.pop_front()
	var men := []
	for f in _figs():
		men.append(Oval3DAnim.pose(f))
	if not met.is_empty():
		_rec.append(_met(met, men, now))
	_rec.append({"t": now, "men": men, "ball": oval.ball.transform})


## The moment a snap's boot met the ball (Oval3DAnim.strike), at _kick_t between the last picture kept and this one:
## him as he was, the ball where it left his boot and everyone else on his way. Without it the slow replay has
## the ball leave before his boot gets to it.
func _met(strike: Dictionary, men: Array, now: float) -> Dictionary:
	var last: Dictionary = _rec[-1]
	var u := inverse_lerp(float(last["t"]), now, _kick_t)
	var then := []
	for i in range(men.size()):
		var m0: Array = last["men"][i] if i < (last["men"] as Array).size() else men[i]
		var m1: Array = men[i]
		if i == int(strike["who"]):
			then.append(strike["pose"])
			continue
		var rots := []
		for b in range((m0[1] as Array).size()):
			rots.append((m0[1][b] as Quaternion).slerp(m1[1][b], u))
		then.append([(m0[0] as Transform3D).interpolate_with(m1[0], u), rots, (m0[2] as Vector3).lerp(m1[2], u),
				(m0[3] as Vector3).lerp(m1[3], u)])
	var b: Dictionary = oval.director.ball
	var from: Vector2 = b["from"]
	return {"t": _kick_t, "men": then, "met": true,
			"ball": Transform3D((last["ball"] as Transform3D).basis, Vector3(from.x, float(b["h0"]), from.y))}


## Every figure a replay redraws: the players, the umpires and the clubs' trainers and runners
## (a trainer walking a hurt man off is with him in the replay, not walking on live without him).
func _figs() -> Array:
	return oval.players + oval.umpires + (oval.crew.crew if oval.crew != null else [])


## The ball has reached the goals: a goal's replay now; the deciding behind's after the siren.
func _after_score() -> void:
	var k := _rec_k
	if k < 0 or _kick_t < 0.0 or _score_t < 0.0:
		return
	var clip := []
	var kick := Vector3.INF  # where the ball was as it left his boot (the record nearest the kick)
	for r in _rec:
		if float(r["t"]) >= _kick_t - REPLAY_BEFORE and float(r["t"]) <= _score_t + REPLAY_AFTER:
			clip.append(r)
		if kick == Vector3.INF or float(r["t"]) < _kick_t or r.has("met"):
			kick = (r["ball"] as Transform3D).origin
	_rec_k = -1
	_rec.clear()
	var kick_t := _kick_t
	_score_t = -1.0
	_kick_t = -1.0
	if clip.size() < 2:
		return
	clip[0]["kick_t"] = kick_t
	clip[0]["kick"] = kick
	clip[0]["x"] = _rec_x
	replay_side = int((oval.director.events[k] as Dictionary).get("side", 0))
	if str((oval.director.events[k] as Dictionary).get("kind", "")) == "goal":
		_sting_in(clip)
	elif oval.director.deciding_behind(k):
		_after_siren = clip
		_after_side = replay_side


## The deciding behind's replay, once the siren has gone (rule 2.96). False when there is none.
func replay_after_siren() -> bool:
	if _after_siren.is_empty():
		return false
	replay_side = _after_side
	_sting_in(_after_siren)
	_after_siren = []
	return true


## The replay is on the picture, or a sting is taking the picture into or out of it.
func on_replay() -> bool:
	return replaying or _wipe >= 0.0


## A score's replay is still to come or on the picture: from the ball reaching the goals until
## the picture is live again (a behind's wait ends when the recorder lets it go).
func replay_due() -> bool:
	return on_replay() or _score_t >= 0.0


## A sting is taking the picture into a replay and has not cut yet. The play under it waits
## (PitchView): after a goal the ball goes back to the centre on its own, which real TV never
## shows; held until the cut, it goes back under the replay (bug bash 2026-11-23: at 2x and over
## it slid there at chest height under the band).
func stinging_in() -> bool:
	return _wipe >= 0.0 and not _wipe_clip.is_empty()


## Where the sting is: 0 starting, 0.5 covering the picture (the cut), 1 gone; -1 none.
func sting() -> float:
	return _wipe / WIPE_S if _wipe >= 0.0 else -1.0


## The sting into a replay: live play goes on under the band until it covers the picture.
func _sting_in(clip: Array) -> void:
	_wipe_clip = clip
	_wipe = 0.0


## The sting runs on `wall` real seconds: at its middle the picture cuts, into the replay or
## back to live.
func _step_wipe(wall: float) -> void:
	if _wipe < 0.0:
		return
	var was := _wipe
	_wipe += wall
	if was < WIPE_S * 0.5 and _wipe >= WIPE_S * 0.5:
		if not _wipe_clip.is_empty():
			_start_replay(_wipe_clip)
			_wipe_clip = []
		elif replaying:
			_cut_live()
	if _wipe >= WIPE_S:
		_wipe = -1.0
		_out = false


## Starts replaying `clip` on the goals camera.
func _start_replay(clip: Array) -> void:
	_replay = clip
	_replay_t = float(clip[0]["t"])
	_replay_end = float(clip[-1]["t"])
	_replay_x = float(clip[0]["x"])
	_r_aim = Vector3.INF
	_r_width = 0.0
	_r_side = _replay_side()
	replaying = true
	shot = "goals"


## The coach skipped the replay (rule 2.110): the picture is live again at once, no sting.
func skip_replay() -> void:
	_wipe_clip = []
	_wipe = -1.0
	_out = false
	if replaying:
		_cut_live()


## Back to the live picture.
func _cut_live() -> void:
	replaying = false
	_replay = []
	for f in _figs():
		# His ring back under where he stands (a man in a clip puts it under his hips as he plays on).
		(f["ring"] as Node3D).position = Vector3(0.0, 0.03, 0.0)
	for f in oval.umpires:
		Oval3DGoalUmpire.in_replay(oval, f, false)
	# Off the live picture for the replay: the umpires go to where the live play has them now
	# (the field umpire on his mark for the centre bounce the play held for).
	oval.umpires_after_cut()
	shot = "main"
	_trail.clear()
	_ball_trail.clear()
	_zoom = 1.0  # rule 2.111: back from the replay on the ground and crowd, then in for the bounce


## One frame of the replay, `wall` real seconds on: every recorded man, umpire and the ball put
## where they were (between the two nearest records), over the live picture's.
func _play_replay(wall: float) -> void:
	if not _out:
		_replay_t += wall * REPLAY_RATE
	if _replay_t > _replay_end:
		# Over: the last moment holds under the sting back to live.
		_replay_t = _replay_end
		if not _out:
			_out = true
			_wipe = 0.0
	var j := 0
	while j < _replay.size() - 2 and float(_replay[j + 1]["t"]) < _replay_t:
		j += 1
	var r0: Dictionary = _replay[j]
	var r1: Dictionary = _replay[j + 1]
	var span := float(r1["t"]) - float(r0["t"])
	var u := clampf((_replay_t - float(r0["t"])) / span, 0.0, 1.0) if span > 0.0 else 0.0
	var figs: Array = _figs()
	for i in range(mini(figs.size(), (r0["men"] as Array).size())):
		var f: Dictionary = figs[i]
		var m0: Array = r0["men"][i]
		var m1: Array = r1["men"][i]
		(f["node"] as Node3D).transform = (m0[0] as Transform3D).interpolate_with(m1[0], u)
		var skel: Skeleton3D = f["skel"]
		var q0: Array = m0[1]
		var q1: Array = m1[1]
		for b in range(q0.size()):
			skel.set_bone_pose_rotation(b, (q0[b] as Quaternion).slerp(q1[b], u))
		skel.set_bone_pose_position(skel.find_bone("pelvis"), (m0[2] as Vector3).lerp(m1[2], u))
		(f["ring"] as Node3D).position = (m0[3] as Vector3).lerp(m1[3], u)
	for f in oval.umpires:
		# A goal umpire's flags back where they were kept before the score (Oval3DGoalUmpire).
		Oval3DGoalUmpire.in_replay(oval, f, true)
	oval.ball.transform = (r0["ball"] as Transform3D).interpolate_with(r1["ball"], u)
	_replay_shot(wall)


## The director time the replayed kick left his boot.
func _kick_at() -> float:
	return float(_replay[0]["kick_t"])


## The replay's camera: the one behind the goals he kicked at (15 m up, 25 m back), looking back
## up the ground at him, as TV replays a goal (the director, 2026-11-22, of a replay shot from the
## far end: "idk what the replay was even of"). Its operator follows the ball: tight on the kicker
## (REPLAY_TIGHT across) as he kicks, widening as the ball comes in (REPLAY_OPEN per metre it has
## travelled), so it comes at the lens through the posts with both posts in the picture.
## `wall` real seconds since the last frame; 0 places the camera at once.
func _replay_shot(wall: float) -> void:
	var end := _replay_end_x()
	var eye := Vector3(end * (MatchMotion.HALF_LEN + EYE_BACK), EYE_UP, _r_side)
	var from := oval.global_transform * (_replay[0]["kick"] as Vector3)
	var bp := oval.ball.global_position
	var gone := 0.0
	if _replay_t > _kick_at():
		gone = Vector2(bp.x - from.x, bp.z - from.z).length()
	# The operator stops panning REPLAY_HOLD out from the goal line: the ball comes on at the lens
	# through the posts, and the picture never tips down into the stand he stands in.
	var line := end * MatchMotion.HALF_LEN
	var hold := line - end * REPLAY_HOLD
	var held := (bp.x - hold) * end > 0.0
	var want := Vector3(hold if held else bp.x, clampf(bp.y, REPLAY_AIM_Y, 8.0), bp.z)
	if held:
		want.y = maxf(want.y, REPLAY_HOLD_Y)
	var wide := REPLAY_TIGHT + minf(gone, REPLAY_WIDE) * REPLAY_OPEN
	if _close_kick():
		# From near the goals he keeps the kicker, his follow-through and the ball all in the picture:
		# aimed half way between them as he sees them, and as wide as they are apart.
		var him := from + Vector3.UP - eye
		var it := bp - eye
		var far := (him.length() + it.length()) * 0.5
		var mid := (him.normalized() + it.normalized()).normalized()
		want = eye + mid * far
		var right := mid.cross(Vector3.UP).normalized()
		var across := absf(him.dot(right) / him.dot(mid) - it.dot(right) / it.dot(mid))
		var up := right.cross(mid)
		var down := absf(him.dot(up) / him.dot(mid) - it.dot(up) / it.dot(mid))
		wide = REPLAY_TIGHT + far * maxf(across, down * 16.0 / 9.0)
	var k := 1.0 - exp(-wall * REPLAY_FOLLOW) if wall > 0.0 else 1.0
	_r_aim = want if _r_aim == Vector3.INF else _r_aim.lerp(want, k)
	_r_width = lerpf(_r_width if _r_width > 0.0 else REPLAY_TIGHT, wide, k)
	_shoot(eye, _r_aim, _r_width)


## The world end (+1 or -1) the replayed kick went at.
func _replay_end_x() -> float:
	return signf((oval.global_transform * Vector3(_replay_x, 0.0, 0.0)).x)


## Whether the replayed kick was from nearer the goal line than REPLAY_NEAR.
func _close_kick() -> bool:
	var end := _replay_end_x()
	return (oval.global_transform * (_replay[0]["kick"] as Vector3)).x * end > MatchMotion.HALF_LEN - REPLAY_NEAR


## Where the replay's camera stands, metres from the middle: behind the middle of the goals, but for a close
## kick the first of REPLAY_EYES from which the ball and the kicker are hidden least.
func _replay_side() -> float:
	if not _close_kick():
		return 0.0
	var wants: Array[Vector3] = []   # each picture's ball (twice, it counts double), thighs and head
	var men: Array = []              # ...the men near him in it
	var times: Array[int] = []       # ...and what it counts
	var kick: Vector3 = _replay[0]["kick"]
	for j in range(_replay.size()):
		var t := float(_replay[j]["t"]) - _kick_at()
		var strike := absf(t) <= REPLAY_STRIKE
		if t < -REPLAY_SEEN.x or t > REPLAY_SEEN.y or (j % 2 == 1 and not strike):
			continue   # every second picture will do, but for the strike
		var at: Array[Vector3] = []
		for m in _replay[j]["men"]:
			at.append((m[0] as Transform3D) * (m[3] as Vector3))   # his ring: under his hips
		if at.is_empty():
			continue
		# The kicker is the man nearest the spot the ball left his boot.
		at.sort_custom(func(a: Vector3, b: Vector3) -> bool:
			return a.distance_squared_to(kick) < b.distance_squared_to(kick))
		var hips: Vector3 = oval.global_transform * at[0]
		var ball := (oval.global_transform * (_replay[j]["ball"] as Transform3D)).origin
		var by: Array[Vector3] = []
		for g in at.slice(1):
			if g.distance_to(at[0]) < REPLAY_MEN:
				by.append(oval.global_transform * g)
		# His thighs, not his hips: seen only just over a man's head, he counts as hidden.
		for want in [ball, ball, hips + Vector3.UP * 0.6, hips + Vector3.UP * 1.7]:
			wants.append(want)
			men.append(by)
			times.append(REPLAY_STRIKE_X if strike else 1)
	var best := 0.0
	var least := INF
	for z in REPLAY_EYES:
		var eye := Vector3(_replay_end_x() * (MatchMotion.HALF_LEN + EYE_BACK), EYE_UP, z)
		var n := 0
		for i in range(wants.size()):
			n += times[i] if _covered(eye, wants[i], men[i]) else 0
		if n < least:
			least = n
			best = z
	return best


## Whether a post, or one of the men standing at `men`, is in the way from `eye` to `at` (all world places).
func _covered(eye: Vector3, at: Vector3, men: Array[Vector3]) -> bool:
	for g in men:
		if _in_way(eye, at, g, CLEAR, MAN_H):
			return true
	for k: float in [-1.5, -0.5, 0.5, 1.5]:
		var post := oval.global_transform * Vector3(_replay_x, 0.0, k * Oval3D.GOAL_GAP)
		if _in_way(eye, at, post, POST_CLEAR, Oval3D.GOAL_H if absf(k) < 1.0 else Oval3D.BEHIND_H):
			return true
	return false


## Whether the line from `eye` to `at` passes within `near` metres of something `high` metres tall standing at `foot`.
static func _in_way(eye: Vector3, at: Vector3, foot: Vector3, near: float, high: float) -> bool:
	var a := Vector2(eye.x, eye.z)
	var b := Vector2(at.x, at.z)
	var f := Vector2(foot.x, foot.z)
	var q := Geometry2D.get_closest_point_to_segment(f, a, b)
	if q.distance_to(f) >= near or q.distance_to(b) <= 0.3:
		return false
	return lerpf(eye.y, at.y, a.distance_to(q) / a.distance_to(b)) < high


## The goals camera for a kick at the goals at world end `end` (+1 or -1): it stands behind the
## other goals and holds on these posts.
func _goals_shot(end: float) -> void:
	# Each end of a traced ground is its own distance out (MatchMotion.end_x); the ground may be turned
	# half a turn (Oval3D.set_ends), so the world's end is the ground's other one then.
	var turned := (oval.global_transform.basis * Vector3.RIGHT).x < 0.0 if oval != null else false
	var here := end * (-1.0 if turned else 1.0)
	var eye := Vector3(-end * (MatchMotion.end_x(-here) + EYE_BACK), EYE_UP, 0.0)
	_shoot(eye, Vector3(end * MatchMotion.end_x(here), GOALS_AIM_Y, 0.0), GOALS_WIDTH)


## `aim` added to `trail` (now), and the mean of the trail's last `over` seconds.
func _smooth(trail: Array, aim: Vector3, over: float) -> Vector3:
	trail.append([_t, aim])
	while trail.size() > 1 and _t - float(trail[0][0]) > over:
		trail.pop_front()
	var sum := Vector3.ZERO
	for e in trail:
		sum += e[1] as Vector3
	return sum / float(trail.size())


## The camera at `eye`, aimed at `aim`, zoomed so `width` metres are across the picture there.
func _shoot(eye: Vector3, aim: Vector3, width: float) -> void:
	camera.global_position = eye
	camera.look_at(aim, Vector3.UP)
	camera.fov = rad_to_deg(2.0 * atan(width * 0.5 / eye.distance_to(aim)))
	# Where the picture looks, on the ground's own frame (the overlays size their names by it).
	var at := oval.global_transform.affine_inverse() * aim
	oval._look = Vector3(at.x, 0.0, at.z)
