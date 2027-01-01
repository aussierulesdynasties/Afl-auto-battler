class_name Oval3D
extends Node3D
## PROTOTYPE (director, 2026-11-14: "True 3D oval"): the live oval as a real 3D scene, the
## players running where MatchDirector puts them. Looks only: it reads the director's tokens
## and ball every frame and never writes to them, so the match is the same match.
##
## Ground metres map straight to world metres: director (x, y) -> world (x, 0, y), +x towards
## the goal side 0 attacks. The players are the MetaHuman footballer (row 202 2d, director
## 2026-11-21 "Yes, refit hair, then switch"), assets/oval3d/player_mh.glb, at each man's build
## (Oval3DBuild), in his club's guernsey (club_body), the Club Forge styles refitted to his head.

## The MetaHuman footballer's file, the body every player is built from by default.
const PLAYER_GLB := "res://assets/oval3d/player_mh.glb"
## The run, the stand and the run with the ball: the MetaHuman file carries its own loops on the
## same rig (motion capture: a neutral run loop, a stand-idle loop, and the run with a ball
## carrier's two-handed hold), as the old body's player_loops.glb did.
const LOOPS_GLB := PLAYER_GLB
## The player and loop files in use (PLAYER_GLB, LOOPS_GLB); a capture may point them at a
## candidate body (the old MPFB footballer, player_average.glb, with player_loops.glb).
static var player_glb := PLAYER_GLB
static var loops_glb := LOOPS_GLB
## The run loop, the stand and the slow gaits (Oval3DAnim.GAITS: walk, back off and side-step, each way)
## from MoCap Online's Mobility 27B Pro (director 2026-12-03: Jog_F, Stand_Relaxed_Idle, Walk_F, Walk_B,
## Jog_B; the side-steps 2026-12-23: Walk_L, Walk_R, Jog_L, Jog_R), retargeted onto the same rig by
## tools/oval3d/gaits/retarget_bvh.py (director 2026-12-04); the jog and the side-runs are foot-locked by
## footlock.py, the stand and the walking gaits are as the pack has them. Oval3DAnim picks a gait by pace
## and by which way he moves against the ball. Read after LOOPS_GLB, so the run and the stand take the
## place of its own; its carry stays. The licence lets the motion ship inside the game but not as raw
## files, so the file is private (docs/EPIC_ASSETS.md); without it nobody walks.
const MOBILITY_GLB := "res://assets/oval3d/mobility_clips.glb"
const MOBILITY := ["jog", "idle"] + Oval3DAnim.GAITS
## The sprint on the same rig: MoCap Online Mobility 27B Pro's Run_F_Loop (director 2026-12-03), retargeted
## by retarget_bvh.py and foot-locked by footlock.py. The licence allows it in a game but not shared as
## raw files, so it is private (tools/epic_assets.sh); without
## it a man at speed runs the run loop alone (Oval3DAnim.FAST).
const SPRINT_GLB := "res://assets/oval3d/sprint_clips.glb"
## A flat out sprint without the ball, read off footage (director 27 Dec 2026: "the sprint is also good"; tools/oval3d/film_run.py):
## the run as filmed, played once, its hips carrying the travel, and its one-stride loop on the spot. Their metres and speed are
## in film_runs.json. Beside the pack's sprint, not in its place; nothing in a match plays them yet. Private as the others.
const FILM_RUN_GLB := "res://assets/oval3d/sprint_flat_out_clips.glb"
const FILM_RUN := "sprint_flat_out"
const FILM_RUN_STRIDE := "sprint_flat_out_stride"
## The starts, stops and 90 and 180 degree turns from the same pack (director 2026-12-04), played once
## each while the man's token runs the clip's own ground path (MatchMotion.MOVES_JSON, beside it).
## Private like the rest of the pack; without it nobody plays a move.
const MOVES_GLB := "res://assets/oval3d/moves_clips.glb"
## A short drop punt and a handball, both from a stand: Rokoko video mocap retargeted onto the same
## rig (director 21 Dec 2026: the punt for his short kicks, the handball for his standing ones;
## Oval3DAnim._move_clip). With them a drop punt on the run, copied from film of a real kick, and the
## same kick mirrored for left-footers (director 22 Dec 2026: "Add it to the game", "Mirror the new
## one"; Oval3DAnim.RUN_KICKS), and the set shot snap, Bobby Hill's, read off footage and put in by
## tools/oval3d/add_film_clip.py (director 22 Dec 2026). On the MetaHuman skeleton, so private like the
## rest; without it the older kicks and handball play.
const BALL_GLB := "res://assets/oval3d/ball_clips.glb"
const BALL_CLIPS := ["drop_punt_short_01", "handball_stand_01", "drop_punt_run_01", "drop_punt_run_01_left",
		"set_shot_snap_01", "set_shot_snap_left_01"]
## An uncontested mark, the turn to a teammate behind and the handball to him, in one take, read off the
## broadcast of Harry Perryman doing it (director 22 Dec 2026: "uncontested mark, 180, handball";
## Oval3DAnim.TURN_CLIP). On the MetaHuman skeleton, so private like the rest; without it he marks it
## and handballs it as two moves.
const TURN_GLB := "res://assets/oval3d/mark_turn_clips.glb"
## A key forward's uncontested mark on the lead, taken overhead on the run (Josh Treacy's, solved off film; director
## 23 Dec 2026: "Approve it"). Loaded only: nothing in play chooses it yet. Its ball, in his left hand from the catch on, is
## lead_mark_ball.json, and its ground path from the catch on lead_mark_clips.moves.json. Private like the rest.
const LEAD_GLB := "res://assets/oval3d/lead_mark_clips.glb"
const LEAD_CLIP := "lead_mark_01"
## Don't argues (fend-offs) read off footage, both men of each in a file of its own (tools/oval3d/film_fend_off.py; their
## timing, places, contacts and filmed ball are in fend_off_pairs.json, apart from the tackles' so no tackle plays one):
## palm to chest on the run (director 23 Dec 2026: "Looks right"). On the players and ready; nothing in a match plays them
## yet, and the film ends with the defender in the air. On the MetaHuman skeleton, so private like the rest.
const FEND_OFF_GLB := {"res://assets/oval3d/fend_off_01.glb": ["fend_off_01_carrier", "fend_off_01_defender"]}
## Speccies read off footage, both men of each in a file of its own (tools/oval3d/film_speccy.py; their timing, places,
## contacts and filmed ball are in speccy_pairs.json, apart from the tackles' so no tackle plays one): Kysaiah Pickett's
## off a man's back (director 23 Dec 2026: "i want this speccy by kozzy", "Looks right"), Isaac Heeney's over a man's
## shoulder (director 24 Dec 2026: "Yes, put it in"), which ends with him on the ground, and Jeremy Howe's knee on a man's
## shoulder, the ball spilling as he lands, until he is up with it again (director 25 Dec 2026: "All anims look good btw").
## On the players and ready; nothing in a match plays them yet. On the MetaHuman skeleton, so private like the rest;
## without a file its two clips are missing.
const SPECCY_GLB := {"res://assets/oval3d/speccy_back.glb": ["speccy_back_leaper", "speccy_back_under"],
		"res://assets/oval3d/speccy_over.glb": ["speccy_over_leaper", "speccy_over_under"],
		"res://assets/oval3d/speccy_shoulder.glb": ["speccy_shoulder_leaper", "speccy_shoulder_under"]}
## Loose-ball moments read off footage, a file each with the one to four men in it (tools/oval3d/film_loose_ball.py; their
## moments, places and the ball's whole path are in loose_ball_clips.json): a man lets a tapped ball bounce at his boots,
## takes it low in two hands as it kicks up, turns and runs on; a man in the air over another taps a high ball on with his
## right hand and lands (director 24 Dec 2026: "Approve both"); a one-hand scoop on the run, a ball taken over the shoulder
## in stride, one fumbled, chased and taken again, a jumping tap-on over his own head, a kick smothered by a diving man, and
## a loose ball picked up, turned with and snapped off the left boot, and two men with no ball, one waiting at a contest and
## one watching a high ball in (director 25 Dec 2026: "All anims look good btw"), a ruck contest at a ball-up, won off the
## fingertips so that the ball drops at their feet (director 26 Dec 2026: "Bulldogs ruck looks good"; the centre-bounce
## contest is RUCK_CONTEST_RES), Jeff Farmer's mark over a pack, four men (director 26 Dec 2026: "Pack mark amazing"),
## a second ruck contest, tapped away in front (director 26 Dec 2026: "Bulldogs ruck 2 looking siick"), and a third, arms
## locked from the start, tapped away to his left (director 27 Dec 2026: "beautiful this is game ready"), a boundary
## throw-in, two rucks running to it (director 27 Dec 2026: "good. game ready"), a man breaking out of a hold low, picking the
## ball up in traffic and handballing (director 27 Dec 2026: "yep good"), a ruck who
## wrestles his man, grabs the ball out of the ruck, turns and snaps (director 28 Dec 2026: "Yes, put it in"), a hold and a push
## off (director 27 Dec 2026: "Yes, once the hands grip"), a knock-on and a block that lets a teammate take the ball, three men
## (director 27 Dec 2026: "Yes, once his head is fixed"), and a tackle from behind that spills the ball, a ruck tap a midfielder
## takes on the run and handballs, a spin out of traffic, and a ruck
## who takes the ball himself and kicks it (all four director 28 Dec 2026: "Yes, put it in").
## On the players and ready; nothing in a match plays them yet. On the MetaHuman skeleton, so private like the rest.
const LOOSE_BALL_GLB := {"res://assets/oval3d/loose_ball_swoop_01.glb": ["loose_ball_swoop_01"],
		"res://assets/oval3d/loose_ball_leap_tap_01.glb": ["loose_ball_leap_tap_01_tapper", "loose_ball_leap_tap_01_other"],
		"res://assets/oval3d/loose_ball_scoop_01.glb": ["loose_ball_scoop_01"],
		"res://assets/oval3d/loose_ball_run_on_01.glb": ["loose_ball_run_on_01"],
		"res://assets/oval3d/loose_ball_fumble_01.glb": ["loose_ball_fumble_01"],
		"res://assets/oval3d/loose_ball_tap_on_01.glb": ["loose_ball_tap_on_01"],
		"res://assets/oval3d/loose_ball_smother_01.glb": ["loose_ball_smother_01_diver", "loose_ball_smother_01_kicker"],
		"res://assets/oval3d/loose_ball_snap_01.glb": ["loose_ball_snap_01"],
		"res://assets/oval3d/loose_ball_wait_01.glb": ["loose_ball_wait_01"],
		"res://assets/oval3d/loose_ball_watch_01.glb": ["loose_ball_watch_01"],
		"res://assets/oval3d/loose_ball_ruck_fingertips_01.glb": ["loose_ball_ruck_fingertips_01_tapper", "loose_ball_ruck_fingertips_01_other"],
		"res://assets/oval3d/loose_ball_pack_mark_01.glb": ["loose_ball_pack_mark_01_marker", "loose_ball_pack_mark_01_teammate",
				"loose_ball_pack_mark_01_holder", "loose_ball_pack_mark_01_late"],
		"res://assets/oval3d/loose_ball_ruck_front_01.glb": ["loose_ball_ruck_front_01_tapper", "loose_ball_ruck_front_01_other"],
		"res://assets/oval3d/loose_ball_ruck_left_01.glb": ["loose_ball_ruck_left_01_tapper", "loose_ball_ruck_left_01_other"],
		"res://assets/oval3d/loose_ball_ruck_throw_in_01.glb": ["loose_ball_ruck_throw_in_01_tapper", "loose_ball_ruck_throw_in_01_other"],
		"res://assets/oval3d/loose_ball_break_out_01.glb": ["loose_ball_break_out_01_breaker", "loose_ball_break_out_01_holder",
				"loose_ball_break_out_01_third"],
		"res://assets/oval3d/loose_ball_ruck_grab_snap_01.glb": ["loose_ball_ruck_grab_snap_01_taker", "loose_ball_ruck_grab_snap_01_other",
				"loose_ball_ruck_grab_snap_01_chaser"],
		"res://assets/oval3d/loose_ball_ruck_grab_kick_01.glb": ["loose_ball_ruck_grab_kick_01_taker", "loose_ball_ruck_grab_kick_01_other"],
		"res://assets/oval3d/loose_ball_push_off_01.glb": ["loose_ball_push_off_01_pusher", "loose_ball_push_off_01_held"],
		"res://assets/oval3d/loose_ball_block_01.glb": ["loose_ball_block_01_taker", "loose_ball_block_01_blocker", "loose_ball_block_01_rival"],
		"res://assets/oval3d/loose_ball_tackle_spill_01.glb": ["loose_ball_tackle_spill_01_carrier", "loose_ball_tackle_spill_01_tackler"],
		"res://assets/oval3d/loose_ball_ruck_tap_run_01.glb": ["loose_ball_ruck_tap_run_01_tapper", "loose_ball_ruck_tap_run_01_other", "loose_ball_ruck_tap_run_01_taker"],
		"res://assets/oval3d/loose_ball_spin_out_01.glb": ["loose_ball_spin_out_01_spinner", "loose_ball_spin_out_01_other"],
		"res://assets/oval3d/loose_ball_hold_kick_01.glb": ["loose_ball_hold_kick_01_kicker", "loose_ball_hold_kick_01_holder"]}
## The jogging handball, solved off footage (director 2026-12-23), put in by tools/oval3d/add_film_clip.py. Private as
## the others. Every man has it, but nothing plays it yet: a handball on the run is still handball_on_run_01.
const HANDBALL_GLB := "res://assets/oval3d/handball_clips.glb"
const HANDBALL_CLIPS := ["handball_jog_01"]
## Tackles read off footage, both men of each (tools/oval3d/film_tackle.py; their timing and places are in
## tackle_pairs.json with the older takes'): the chase-down that knocks the ball loose (director 23 Dec 2026:
## "Approved for the game"; Oval3DAnim._film_tackle). A second chase-down, the sling (Jeremy Cameron slings a man
## round by the jumper), the swing (Alex Neal-Bullen has a man by the jumper, nearly loses him, wraps him up and swings
## him down) and the drag (Angus Sheldrick gets both arms round a man from behind and pulls him down on top of himself;
## all three director 24 Dec 2026) are on the players and ready, and nothing plays them yet: their "when" is no
## tackle's. On the MetaHuman skeleton, so private like the rest; without it that tackle plays an older take.
const TACKLE_GLB := "res://assets/oval3d/tackle_clips.glb"
const TACKLE_CLIPS := ["tackle_rundown_01_tackler", "tackle_rundown_01_tacklee",
		"tackle_rundown_02_tackler", "tackle_rundown_02_tacklee", "tackle_sling_01_tackler", "tackle_sling_01_tacklee",
		"tackle_swing_01_tackler", "tackle_swing_01_tacklee", "tackle_drag_01_tackler", "tackle_drag_01_tacklee"]
## An uncontested mark and a drop punt on the spot, in one take off film of Logan Morris, and its mirror for
## left-footers (director 22 Dec 2026: "uncontested mark, drop punt on the spot"). On every figure, but nothing
## in play chooses it yet. Private like the rest.
const PUNT_GLB := "res://assets/oval3d/mark_punt_clips.glb"
const PUNT_CLIPS := ["mark_drop_punt_01", "mark_drop_punt_01_left"]
## The run with the ball in his hands (director 22 and 23 Dec 2026, of the older one: "its still not
## great", "Rebuild it"): MOBILITY_GLB's jog and SPRINT_GLB's sprint, legs and body, under a real
## ball carrier's head, arms and fingers, solved from footage (tools/oval3d/gaits/carry_hold.py). Read last, so it
## takes the older carry's place. On the MetaHuman skeleton, so private like the rest; without it the
## older carry plays.
const CARRY_GLB := "res://assets/oval3d/carry_clips.glb"
## The one in use ("" for the older carry: a film's before).
static var carry_glb := CARRY_GLB
## Where the ball sits in his hands: "l" and "r" hold its middle and its long axis (x, y, z, x, y, z) in
## the left and right hand bone's own space. His hands never move on it, so one place does for every run.
const CARRY_BALL := "res://assets/oval3d/carry_ball.json"
## The centre-bounce ruck contest's two moves, in place (MatchMotion.RUCK_JSON has their ground paths):
## an AnimationLibrary baked by tools/oval3d/gaits/bake_ruck_moves.gd. Private as the clips.
const RUCK_RES := "res://assets/oval3d/ruck_clips.res"
## The same contest read off footage, both men (tools/oval3d/gaits/bake_ruck_pair.py): loaded, not played yet. Their
## ground paths and the tap are in ruck_contest_clips.moves.json, both men's measured from the ball.
const RUCK_CONTEST_RES := "res://assets/oval3d/ruck_contest_clips.res"
const RUCK_CONTEST := ["ruck_contest_win_01", "ruck_contest_loss_01"]
## m/s the old body's jog loop was taken to cover at rate 1; the rate now scales from the pace
## measured off each body's own loop (Oval3DAnim.loop_speed), this only when it cannot be read.
const LOOP_SPEED := 5.83
## Club Forge's hair styles on the same rig, one mesh per style on the head bone
## (tools/oval3d/export_hair_glb.py: the pipeline's own procedural shells, hair_lib.py).
const HAIR_GLB := "res://assets/oval3d/hair_styles.glb"
## The folds of a loose guernsey draped on the body (tools/kits/guernsey3d/folds_*.py), and how deep they are
## drawn: 1.6 looks like the soft, shallow folds in the clubs' own photos.
const KIT_FOLDS := "res://assets/oval3d/kits_folds.png"
const KIT_FOLD_DEPTH := 1.6
## The hair file in use (HAIR_GLB; a capture may point it at a candidate set). A style drawn
## from a downloaded asset (tools/oval3d/export_mh_hair_glb.py) has its strand texture, greyed
## to be tinted (grey_hair_tex.py), at hair_tex/<style>.png beside it.
static var hair_glb := HAIR_GLB
## The scalp under each style (oval3d_player.gdshader, scalp): 0 the body's own painted crop
## (no look), 1 bare skin (bald, and under every style's shell, which has its own hairline),
## 2 clippered (buzz, and under the cuts with clippered sides). Under the dreadlocks it is his
## hair colour (0): skin showed down the back between the locks.
const SCALP := {"bald": 1, "buzz": 2, "dreadlocks": 0, "undercut": 2, "curly_short": 2, "faux_hawk": 2,
		"tied_back": 2}
## The scalp under a style with its own shell on the old body: bare skin (1).
const SCALP_UNDER_SHELL := 1
## On the MetaHuman the scalp under a style is bare skin at his forehead's hairline and his hair
## colour behind it (3, _mark_behind_hairline): the refitted shells leave it showing in places
## (over the ear, between locks), where bare skin read as bald patches.
const SCALP_UNDER_SHELL_MH := 3
## A clippered scalp (2) on the MetaHuman: bare at his forehead's hairline, clippered behind it.
## Clippered right down to the brows read as a dark band across the forehead.
const SCALP_CLIPPERED_MH := 4
## The boots' own material in the GLB (export_player_glb.py, the Tripo boot): drawn as modelled.
const BOOT_MATERIAL := "ARD_boot_real"
## The eyes' material name in the GLB (a MetaHuman body's eyeballs, coloured by their vertex
## colour): drawn as modelled, never in the kit.
const EYE_MATERIAL := "ARD_eye"
## Metres between neighbouring posts at each end (goal to goal, goal to behind).
const GOAL_GAP := 6.4
## A goal post's height (m).
const GOAL_H := 12.0
## A behind post's height (m).
const BEHIND_H := 6.5
## Metres from the boundary line out to the fence: the turf, the plain stands and the crowd are set from it.
const FENCE := 6.0
## How deep the plain stands run back from the fence (m), for a ground without a model.
const STAND_DEPTH := 34.0
## How high the plain stands rise at the back (m), for a ground without a model.
const STAND_RISE := 24.0
## The camera follows the ball to 7 m short of each goal line, and to 12.4 m inside each
## wing's boundary (the man on the ball stays in view): 78 m and 55 m on the standard oval.
static func look_x() -> float:
	return MatchMotion.GOAL_X - 7.0


## The camera's limit across the ground (m), 12.4 m inside each wing's boundary (see look_x).
static func look_z() -> float:
	return MatchMotion.HALF_WID - 12.4


## The closest two players' centres are drawn (m); closer pairs are eased apart (_spaced).
const BODY_GAP := 0.6         # m between two players' centres, drawn
## The digits the vignettes print numbers with (R fill, G outline), shared so both read alike.
const DIGITS := preload("res://assets/vignette/figures_digits.png")
## A Sherrin is about 0.29 m end to end and 0.18 m across.
const BALL_R := 0.09
## The ball's long axis as a multiple of its round width (the sphere's scale along z).
const BALL_LONG := 1.6
## A dead ball higher than this (m) is at the top of a bounce or throw-up, drawn where it is.
const DEAD_HANDS := 2.0       # m: a dead ball higher than this is at the top of a bounce or throw-up
## How high (m) a ball tossed back to a ball-up's spot rises over its line.
const TOSS_APEX := 0.6        # m a ball tossed back to a ball-up's spot rises over its line
## Seconds a ball out of a man's hands takes to reach where it lies.
const DROP_T := 0.35          # s: a ball out of a man's hands takes this to reach where it lies
## A gap smaller than this (m) between his hands and where the ball lies is drawn at once, with no fall.
const DROP_SNAP := 0.25       # m: a smaller gap than this is drawn straight away
## The fastest (rad/s) a rolling ball's long axis turns across its way.
const ROLL_TURN := 8.0         # rad/s: a rolling ball's long axis turns across its way at most this fast
## Seconds a ball out of his hands or a landing takes to ease into its roll.
const ROLL_SETTLE := 0.2       # s: from his hands or a landing it eases into its roll over this
## A bigger move in one frame (m) is the ball put somewhere, not rolled.
const ROLL_JUMP := 3.0         # m: a bigger move in one frame is the ball put somewhere, not rolled

## The match being drawn; read every frame, never written to (except its want_contacts and gate).
var director: MatchDirector
## The player figures in director.tokens order: each {node, anim, ring, ...}.
var players: Array = []        # [{node, anim, ring}] in director.tokens order
## An interchange (a rotation, or the man hurt going off): the man coming off jogs to the
## interchange gate on the far wing (GATE) and is gone; the man coming on runs to his spot from
## there (Oval3DAnim.run_on). Before, the slot's figure turned into the other man where he stood.
const GATE_SPEED := 5.0       # m/s of match time the man coming off jogs at
## The interchange gate: this many metres past the far boundary, on the centre line.
const GATE_OUT := 3.0         # m past the far boundary line on the centre line: the gate
## Per side, built figures not in use, ready for a man coming off.
var _spares: Array = [[], []] # per side: figures for a man coming off, not in use
## The men jogging off to the gate now: each {p, side, to, slot}.
var _leavers: Array = []      # [{p, side, to}] men jogging off now
## What a spare figure is built from: the player scene, the two sides' kits and the two clubs.
var _fig := {}                # what a spare figure is built from: scene, kits, clubs
## The ball's mesh, a stretched sphere.
var ball: MeshInstance3D
## The broadcast camera, placed in world space so a change of ends leaves it where it is.
var camera: Camera3D
## The broadcast film look's quad, glued to the camera (_film).
var film: MeshInstance3D  # the broadcast film look (_film)
## The players' animation controller (Oval3DAnim).
var anim: Oval3DAnim          # the animation session's controller (row 198)
var bodies: Oval3DBodies      # the men's physical bodies where they meet (director 2026-12-05)
## The umpire figures: each {node, anim, ring, role, k, ...}.
var umpires: Array = []        # [{node, anim, ring, role, k}]: the vignettes' umpire set
## The clubs' trainers and runners (Oval3DCrewMotion).
var crew: Oval3DCrewMotion     # the clubs' trainers and runners
## A hurt man going down and off (Oval3DInjury).
var injury: Oval3DInjury       # a hurt man going down and off (row 202 2e)
## The crowd in the stands (Oval3DCrowd).
var crowd: Oval3DCrowd
## The ground's big screens and fence signs (Oval3DScreens): live score, GOAL card, replay.
var screens: Oval3DScreens
## The ground's light towers at night (Oval3DTowers; null at the game's own oval).
var towers: Oval3DTowers
## The ground the match is at (VignetteGround.ground_of), set before build(): its model when it
## has one (GroundModels), else the stand and crowd.
var ground := ""
## The match's crowd (MatchAttendance.crowd), set before build(): the stands fill to its share of
## the ground's capacity. 0: the old fixed fill (every match the same). Looks only.
var attendance := 0
## Graphics quality (Oval3DQuality: low, medium or high), set before build(). Looks only.
var quality := Oval3DQuality.HIGH
## The turf's paint (oval3d_ground.gdshader), set in _ground.
var _turf_mat: ShaderMaterial  # the turf's paint (oval3d_ground.gdshader)
## Seconds of match the crowd has run: its idle and cheer clock.
var _crowd_t := 0.0           # s of match the crowd has run (its idle and cheer clock)
## How many of the director's events the crowd has reacted to.
var _crowd_seen := 0          # the director's events the crowd has reacted to
## The tackling side of a chase-down being run now; -1 when none.
var _run_down_side := -1       # the tackling side of a chase-down being run now, -1 when none
## Where the camera looks on the ground: the ball's spot, held inside look_x and look_z, eased toward it each frame.
var _look := Vector3.ZERO
## How far off the director's line the ball was as it left a boot or fist.
var _let_go_off := Vector3.ZERO   # how far off the director's line the ball was as it left a boot or fist
## Where the director had the ball last frame.
var _line_at := Vector3.ZERO     # where the director had the ball last frame
## The fastest (m/s) the director's line moves as a flight: a bigger step is the line being put
## somewhere else (the ball coming out of an umpire's hands), and the ball starts from where it is.
const LAUNCH_FASTEST := 60.0
## Seconds since it left; -1 once it has joined the flight's line.
var _launch_t := -1.0             # s since it did, -1 once it has joined the flight's line
## Seconds the ball takes from boot or fist onto the director's flight.
const LAUNCH_EASE := 0.12         # s: from boot or fist onto the director's flight
## Off a handball (Oval3DAnim.handballing), how far his fist is from the director's
## line, whose start is his token: made up evenly over the whole flight, so the ball leaves straight and at
## one pace (eased on over LAUNCH_EASE it hung at his fist, then ran to catch the line up). INF when not.
var _launch_off := Vector3.INF
## The share of that flight already gone when it left.
var _launch_u := 0.0
## Where the flight's line had the ball while it was still drawn in his hands, and the share gone then: his
## fist let it go on that frame, so it is on its way on the next.
var _line_was := Vector3.INF
var _line_u := 0.0
## The man the ball was last drawn on.
var _carrier := -1
## The ball was drawn in a man's hands last frame.
var _in_hands := false         # the ball was drawn in a man's hands last frame
## Whose hands the ball last went to (-1 when nobody's), how far off them it was when they did, and the
## seconds since: it travels into a new holder's hands over GATHER_TIME instead of appearing there
## (director 2026-12-04: "Yes, 6-frame gather"; it jumped 1.6 m from the man he pressured to his
## hands in one frame).
var _gather_who := -1
var _gather_from := Vector3.ZERO
var _gather_turn := Quaternion.IDENTITY
var _gather_t := -1.0
## Whose hands have the ball (-1 nobody's), where his clip had it in the last picture (on the ground), whether it is falling
## to his boot, and how far off his clip a touch had moved it when it left his hands.
var _his := -1
var _his_ball := Transform3D.IDENTITY
var _falls := false
var _strayed := Transform3D.IDENTITY
## Seconds the ball takes into a new holder's hands: 6 frames at the game's 1x.
const GATHER_TIME := 0.2
## The man a handball is going to, or has just reached (-1 when nobody): until his hands are out for it the ball
## stays at his front. It flies to the middle of him, and between two hanging hands is inside him too.
var _meeting := -1
## How far (m) the ball's middle keeps from his spine then: the front of him, and half the ball.
const MEET_CLEAR := 0.27
## His hands are on it once his wrists are this near each other (m), a ball between them: from then it eases, over
## MEET_LET s, to where they carry it, close in to him.
const MEET_HANDS := 0.3
const MEET_LET := 0.25
var _meet_clear := MEET_CLEAR
## How fast (per second) it comes round to his front from where it met him.
const MEET_ROUND := 8.0
## Where the ball left his hands on its fall to the turf.
var _drop_from := Vector3.ZERO # where it left his hands
var _drop_off := Vector3.INF     # ...and how far off its line it was then (a film's: its place there; INF: it only falls)
var _drop_join := 0.0            # ...and how long it takes to come onto that line (s; a film's, clip s)
## How a film's ball goes over the ground until then (_knocked_out): m a clip second as it leaves his hands, and what
## that changes by over the join, evenly and more and more.
var _drop_go := Vector3.ZERO
var _drop_bend := Vector3.ZERO
var _drop_ends := Vector3.ZERO
## The longest it may take, clip s: the take has them up not long after.
const LONGEST_JOIN := 2.0
## A film had it bounce and come to roll: it rolls from there, whatever its line is still doing.
var _filmed := false
## Seconds into its fall to the turf; -1 when not falling.
var _drop_t := -1.0            # s into its fall to the turf; -1 when not falling
## The rolling ball's long axis, as a turn about UP.
var _roll_yaw := 0.0           # the rolling ball's long axis, as a turn about UP
## How far the rolling ball has turned over about its long axis.
var _roll := 0.0               # how far it has turned over about that axis
## The ball was rolling or lying on the turf last frame.
var _on_turf := false          # it was rolling (or lying) last frame
## Where a carried ball (_carried) set off; INF when none.
var _carry_from := Vector3.INF # where a carried ball (_carried) set off; INF none
## Where a carried ball is going (the director's ball "to").
var _carry_to := Vector2.ZERO
## Seconds since the ball came out of his hands or the air.
var _settle_t := 0.0           # s since it came out of his hands or the air


## Builds the scene for a match between home and away: the light, the turf, the posts, the
## ground's model (or the plain stands when this build has none), the screens, every player in
## his club's guernsey, a spare a side, the umpires, the crew, the ball and the camera, then
## draws the first frame. Set ground, attendance and quality before calling it.
## The men's bodies where they meet (Oval3DBodies): driven and parted in the physics tick.
func _physics_process(delta: float) -> void:
	if bodies != null:
		bodies.tick(delta)


func build(p_director: MatchDirector, home: String, away: String) -> void:
	director = p_director
	# The ground at its own size, on its traced boundary where it has one (MatchDirector.setup sets the
	# same for a match's own ground).
	if ground != "":
		GroundModels.play_at(ground)
	_environment()
	_ground()
	_posts()
	var slug := GroundModels.slug_for(ground) if ground != "" else ""
	# A build that leaves the ground's model out (the Web build: docs/ITCH_BUILDS.md, "What each
	# build carries") plays in the stands every ground without a model has, never in a ring of
	# seats with no stadium under them.
	if slug != "" and GroundModels.files(slug).is_empty():
		push_warning("Oval3D: %s has no ground model in this build; playing in the plain stands" % slug)
		slug = ""
	if slug != "":
		_ground_model(slug, "", home, away)
	else:
		_stands(home, away)
	screens = Oval3DScreens.new()
	add_child(screens)
	screens.build(self, get_node_or_null("Ground"), GroundModels.match_fence(), home, away,
			GroundModels.match_fence_shape(slug))
	var scene: PackedScene = load(player_glb)
	# Each club in its home guernsey, as the vignettes dress them (StoppageVignette._dress).
	var kits := [_kit(GameDB.club_guernsey(home)), _kit(away_guernsey(home, away))]
	_fig = {"scene": scene, "kits": kits, "clubs": [home, away]}
	for t in director.tokens:
		var side := int(t.get("side", 0))
		var p := _player(scene, kits[side], GameDB.club_colours(home if side == 0 else away), home if side == 0 else away)
		_dress(p, t)
		players.append(p)
	for side in range(2):
		# One spare a side ready, so the first interchange builds nothing mid-match.
		(_spares[side] as Array).append(_spare(side))
	anim = Oval3DAnim.new(director, players)
	director.can_snap = anim.has_snaps()
	bodies = Oval3DBodies.new(self, director)
	anim.bodies = bodies
	director.want_contacts = true
	_crew_seed = hash(home + "|" + away)
	_add_umpires(scene)
	crew = Oval3DCrewMotion.new(self)
	crew.build(scene, kits, [home, away])
	injury = Oval3DInjury.new(self)
	if not players.is_empty():
		injury.load_clips(players[0])
	director.gate = _gate()
	ball = MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = BALL_R
	bm.height = BALL_R * 2.0
	ball.mesh = bm
	ball.scale = Vector3(1.0, 1.0, BALL_LONG)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.12, 0.1)
	mat.roughness = 0.6
	ball.material_override = mat
	add_child(ball)
	# The men, the umpires and the ball throw the night lights' shadows, the towers' and a roofed ground's rim lamps'
	# (Oval3DTurf._night); the stadium does not.
	for p in players + umpires:
		Oval3DTowers.throws_shadow(p["node"])
	Oval3DTowers.throws_shadow(ball)
	camera = Camera3D.new()
	camera.fov = 30.0
	camera.far = maxf(_far_m if _far_view else 0.0, GroundModels.view_far(GroundModels.slug_for(ground) if ground != "" else ""))
	# Placed in world space, so turning the ground for a change of ends (set_ends) leaves
	# the camera where the broadcast puts it.
	camera.top_level = true
	add_child(camera)
	_film()
	sync(0.0)


## The broadcast film look over the whole picture (director's pick, rule 2.112): a quad
## glued to the camera that redraws what the camera drew (oval3d_film.gdshader).
func _film() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/ui/match/oval3d_film.gdshader")
	# Drawn last but the club rings (RENDER_PRIORITY_MAX), which keep their exact colour (rule 2.81).
	mat.render_priority = Material.RENDER_PRIORITY_MAX - 1
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	film = MeshInstance3D.new()
	film.mesh = qm
	film.material_override = mat
	# The shader places it over the whole screen, wherever the camera looks.
	film.extra_cull_margin = 16384.0
	film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	film.position = Vector3(0, 0, -1)
	film.layers = Oval3DMirror.FILM_LAYER   # a layer of its own: the wet square's mirror leaves the film out
	camera.add_child(film)
	turf.film = mat


## A player touches the ball (or the man) this frame: kick, handball, ruck_tap, mark,
## gather, handball_receive, tackle, smother, spoil, bounce (i -1: the field umpire),
## goal_celebrate. `at` is where the ball goes, metres on the ground; `other` the man
## tackled or smothered. Called at the moment of contact (3d view 2, 2026-11-15).
func anim_event(i: int, kind: StringName, at: Vector2, other := -1) -> void:
	anim.event(i, kind, at, other)


## Draws one frame: the crowd, the contacts, the men coming off, the umpires, the crew and every
## player at the director's spot, then the ball (in an umpire's or a player's hands, in flight,
## falling, carried or rolling) and the camera's aim. Copy the director's state onto the scene.
## The animations advance here, by dt, so the carrier's hands are where this frame puts them when
## the ball goes between them.
func sync(dt: float) -> void:
	# The animation clock first: a tackle about to land starts its two-man clip here.
	anim.frame(dt)
	if bodies != null:
		bodies.synced()
	_sync_crowd(dt)
	for c in director.contacts:
		anim_event(int(c["who"]), c["kind"], c["at"], int(c["other"]))
	director.contacts.clear()
	var mode := str(director.ball.get("mode", ""))
	var holder := int(director.ball.get("holder", -1)) if mode == "held" else -1
	var resting := false
	if mode == "dead":
		# A dead ball (a free kick or mark being set up) has no holder in the director but
		# keeps its hand height; drawn as it is, it would hang in the air. Within a metre of
		# a player it is in his hands; otherwise it lies on the turf.
		# Above any man's hands it is the top of a bounce or a throw-up, held there for the
		# ruckmen's tap: drawn where it is, not dropped to the turf (or into a man's hands) for
		# that frame and thrown back up by the tap (bug bash 2026-11-23).
		var up := float(director.ball.get("h", 0.0)) > DEAD_HANDS
		# Put down by the man who had it (a rushed behind): it lies on the turf.
		var down := bool(director.ball.get("down", false))
		holder = -1 if up or down else _nearest(director.ball["pos"], 1.0)
		resting = holder < 0 and not up
	_move_leavers(dt)
	if injury != null:
		injury.step(dt)
	# The umpires first: the players are drawn clear of where they are this frame (_spaced).
	_move_umpires(dt)
	if crew != null:
		crew.step(dt)
	var at := _spaced()
	for i in range(players.size()):
		var t: Dictionary = director.tokens[i]
		var p: Dictionary = players[i]
		# An interchange puts another man in the slot: his own look and number. The man coming
		# off jogs to the gate, and the man coming on runs to the slot's spot from it.
		if str(t.get("pid", "")) != str(p.get("pid", "")):
			if str(p.get("pid", "")) != "":
				# A hurt man walks off on his own (Oval3DInjury); a rotation jogs to the gate.
				if injury == null or not injury.hand_off(i, p):
					_send_off(i, p)
				anim.run_on(i, _gate())
			_dress(p, t)
		if injury != null and injury.owns(i):
			continue
		var pos: Vector2 = at[i]
		var vel: Vector2 = t["vel"]
		var node: Node3D = p["node"]
		node.position = Vector3(pos.x, 0.0, pos.y)
		anim.step(i, p, holder, pos, vel, dt)
	var bp: Vector2 = director.ball["pos"]
	var h := float(director.ball.get("h", 0.0))
	if _ump_ball:
		# An umpire has it: never a player standing within a metre of it.
		holder = -1
	var pending := anim.launch_pending()
	if _umpire_ball(dt):
		_in_hands = true
		_on_turf = false
		_drop_t = -1.0
	elif pending != Vector3.INF:
		# Let go by the director a moment before his boot or fist gets there: still his.
		_untouched(anim.launching())
		_line_was = Vector3(bp.x, maxf(BALL_R, h), bp.y)
		_line_u = _flight_share()
		ball.position = pending
		_point_ball(anim.ball_axis(anim.launching()))
		_in_his_hands(anim.launching(), ball.global_position, dt)
		_in_hands = true
		_on_turf = false
		_drop_t = -1.0
	elif holder < 0 and anim.caught() >= 0:
		# Marked: in his hands while the director still has him running onto it.
		_untouched(anim.caught())
		_carry_ball(anim.caught())
		_in_his_hands(anim.caught(), ball.global_position, dt)
		_in_hands = true
		_on_turf = false
		_drop_t = -1.0
	elif holder >= 0 and holder < players.size():
		var was := ball.global_position
		var turn := ball.quaternion
		_untouched(holder)
		_carry_ball(holder)
		var held := ball.global_position
		_gather(holder, was, turn, dt)
		if holder == _meeting:
			var at_him := ball.global_position
			if _gather_t < 0.0 and _hands_apart(players[holder]) < MEET_HANDS or _meet_clear < MEET_CLEAR:
				_meet_clear = maxf(0.0, _meet_clear - MEET_CLEAR * dt / MEET_LET)
			ball.global_position = _clear_of(players[holder], at_him, was, dt)
			if _gather_t < 0.0 and ball.global_position == at_him:
				_meeting = -1   # his hands have it, out in front of him
		_in_his_hands(holder, held, dt)
		_in_hands = true
		_on_turf = false
		_drop_t = -1.0
	elif not anim.film_ball().is_empty():
		# The tackle has landed and the film knocks it out of his hands a moment later.
		var held := anim.film_ball()
		ball.position = held[0]
		_point_ball(held[1])
		_in_hands = true
		_on_turf = false
		_drop_t = -1.0
	else:
		_gather_who = -1
		# The way it goes on its own, in the air, off the grass and along it (BallPath).
		var path: BallPath = director.ball.get("path") if mode == "flight" or mode == "loose" else null
		if mode != "loose":
			_filmed = false
		var spill := anim.film_spill()
		var to := Vector3(bp.x, BALL_R if resting else maxf(BALL_R, h), bp.y)
		var catch := {}
		if mode == "carry":
			to = _carried(bp)
		else:
			_carry_from = Vector3.INF
		if mode != "flight":
			_launch_off = Vector3.INF
		if mode == "flight":
			_drop_t = -1.0
			if _in_hands:
				# Off his boot or fist: the flight starts where the ball met it, at the flight's own
				# speed, and joins the director's line over LAUNCH_EASE (the line starts at his token,
				# hand height). Eased from a standing start, the boot swung on past the ball and the ball
				# came out through his shin (measured 2026-12-22).
				var gone := to - _line_at
				_let_go_off = ball.position - to
				if dt > 0.0 and gone.length() <= LAUNCH_FASTEST * dt:
					_let_go_off += gone
				_launch_off = Vector3.INF
				_launch_u = _line_u if _line_was != Vector3.INF else _flight_share()
				if anim.handballing(_carrier) and _launch_u < 1.0:
					_launch_off = ball.position - (_line_was if _line_was != Vector3.INF else to)
				_line_was = Vector3.INF
				# (A snap: his boot met it on the director's line, so there is nothing to join.)
				_launch_t = -1.0 if anim.struck() else 0.0
			if _launch_off != Vector3.INF:
				to += _launch_off * (1.0 - _flight_share()) / (1.0 - _launch_u)
				_launch_t = -1.0
			elif _launch_t >= 0.0 and dt > 0.0:
				_launch_t += dt
				var w := smoothstep(0.0, LAUNCH_EASE, _launch_t)
				to += _let_go_off * (1.0 - w)
				if w >= 1.0:
					_launch_t = -1.0
			catch = anim.catch_at()
			if not catch.is_empty():
				# The last of its flight into the marking hands.
				to += ((catch["to"] as Vector3) - (catch["end"] as Vector3)) * float(catch["w"])
		elif _in_hands and dt > 0.0 and mode != "carry" and (ball.position.distance_to(to) > DROP_SNAP or path != null or float(spill.get("t", INF)) < DROP_T):
			# Out of his hands (a spill from a tackle, a fumble, a man walking off a dead ball): it falls from
			# where his hands had it, never jumps there in one frame.
			_drop_from = ball.position
			_drop_t = 0.0
			_drop_off = Vector3.INF
			_filmed = false
			if path != null:
				# The match has it falling, bouncing and rolling away: it joins that as it falls.
				_drop_off = ball.position - to
				_drop_join = DROP_T
			if float(spill.get("t", INF)) < DROP_T:
				_knocked_out(spill, dt)
				_filmed = true
		_in_hands = false
		_meeting = int(director.ball.get("hand_to", -1)) if mode == "flight" else -1
		if _meeting >= 0 and _meeting < players.size():
			_meet_clear = MEET_CLEAR
			to = to_local(_clear_of(players[_meeting], to_global(to), ball.global_position, dt))
		var turned := false
		if _filmed and mode == "loose":
			to.y = BALL_R
		if _drop_t >= 0.0 and dt > 0.0 and _drop_off != Vector3.INF:
			# Knocked out at a run in a film it goes on: down, off the turf and turning as the film has it, at the take's own
			# pace, leaving as fast and the way it does there and coming onto the match's line by the time it rolls (put on
			# that line by the time it had fallen it sped up from 8 to 15 m/s on its own). Any other joins it as it falls.
			_drop_t = float(spill.get("t", INF)) if _filmed else _drop_t + dt
			var u := minf(_drop_t / _drop_join, 1.0)
			if not _filmed:
				to += _drop_off * (1.0 - smoothstep(0.0, 1.0, u))
			elif u < 1.0:
				to = _drop_off + _drop_join * (_drop_go * u + _drop_bend * (u * u / 2.0) + _drop_ends * (u * u * u / 3.0))
			to.y = maxf(BALL_R, to.y)
			if spill.has("h"):
				# (A man of another size had it a little higher or lower than the film's.)
				to.y = maxf(BALL_R, float(spill["h"]) + (_drop_from.y - float(spill["h0"])) * (1.0 - smoothstep(0.0, DROP_T, _drop_t)))
				turned = _point_ball(spill["axis"])
			if u >= 1.0 and not spill.has("h"):
				_drop_t = -1.0
		elif _drop_t >= 0.0 and dt > 0.0:
			_drop_t += dt
			var u := clampf(_drop_t / DROP_T, 0.0, 1.0)
			to = Vector3(lerpf(_drop_from.x, to.x, u), lerpf(_drop_from.y, to.y, u * u), lerpf(_drop_from.z, to.z, u))
			if u >= 1.0:
				_drop_t = -1.0
		var moved := Vector2(to.x - ball.position.x, to.z - ball.position.z)
		ball.position = to
		if mode == "flight" or (path != null and not turned and not _filmed and not path.rolling(float(director.ball["t"]))):
			_turn_ball(path, dt)
			if catch.has("axis"):
				var flown := ball.quaternion
				_point_ball(catch["axis"])   # and round to how his hands will hold it
				ball.quaternion = flown.slerp(ball.quaternion, float(catch["w"]))
			turned = true
		if turned:
			var long := ball.quaternion * Vector3.BACK
			_roll_yaw = atan2(long.x, long.z)
			_roll = 0.0
			_on_turf = false
		else:
			_roll_ball(moved, dt)
	if not _in_hands or _ump_ball:
		_his = -1
		if bodies != null:
			bodies.holds(-1, Vector2.ZERO, ball.global_transform, ball.global_position, 0.0, dt)
	_line_at = Vector3(bp.x, maxf(BALL_R, h), bp.y)
	_umpire_let_go(dt)
	# Followed to within a few metres of each goal line: a kick-in or a shot at the camera's own
	# end stays in view (aim_end stops looking ahead there).
	var target := Vector3(clampf(bp.x, -look_x(), look_x()), 0.0, clampf(bp.y, -look_z(), look_z()))
	_look = target if dt <= 0.0 else _look.lerp(target, clampf(dt * 1.5, 0.0, 1.0))


## Where each body is drawn: the director's spot, except that two bodies closer than BODY_GAP
## are eased apart along the line between them (drawn only; the tokens are not touched).
## A disc can sit on a disc; a body can't stand inside a body. About 2% of frames have such a
## pair (seed 31, 10 minutes: under 0.6 m in 0.7% same side, 1.2% opponents), most under 0.3 m apart.
func _spaced() -> Array:
	var at := []
	for t in director.tokens:
		at.append(t["pos"])
	for i in range(at.size()):
		for j in range(i + 1, at.size()):
			var gap: Vector2 = at[j] - at[i]
			var dist := gap.length()
			if dist < BODY_GAP and not (director.bodied.has(i) and director.bodied.has(j)):
				var dir := gap / dist if dist > 0.001 else Vector2.RIGHT.rotated(float(i))
				var push := dir * (BODY_GAP - dist) * 0.5
				at[i] -= push
				at[j] += push
	return at


## His pelvis bone (cached on the umpire's entry).
func _pelvis(u: Dictionary) -> int:
	if not u.has("pelvis"):
		u["pelvis"] = maxi((u["skel"] as Skeleton3D).find_bone("pelvis"), 0)
	return int(u["pelvis"])


## The player whose token is nearest `at` and closer than `within` metres; -1 when none.
func _nearest(at: Vector2, within: float) -> int:
	var best := -1
	var best_d := within
	for i in range(director.tokens.size()):
		var d := (director.tokens[i]["pos"] as Vector2).distance_to(at)
		if d < best_d:
			best_d = d
			best = i
	return best


## The ball sits between the carrier's palms, its long axis across his body as the carry pose
## holds it. A palm is 60% along the hand bone, the point the sprite pipeline uses
## (build_sprites.hands_px), so the 3D ball and the sprite ball sit in the same place.
## A ball off the hands and out of the air rolls: its long axis turns across the way it goes and
## it turns over on its round side, distance / BALL_R, so it never slides along the turf (and its
## point never digs in). From his hands or a landing it eases into that roll over ROLL_SETTLE.
func _roll_ball(moved: Vector2, dt: float) -> void:
	var settle := 1.0
	if not _on_turf:
		_on_turf = true
		_settle_t = 0.0
	if _settle_t < ROLL_SETTLE and dt > 0.0:
		_settle_t += dt
		settle = clampf(_settle_t / ROLL_SETTLE, 0.0, 1.0)
	var d := moved.length()
	if d > 0.002 and d < ROLL_JUMP:
		var want := atan2(moved.x, moved.y) + PI * 0.5
		# The ball is the same both ways along its axis: turn the shorter way.
		var dy := wrapf(want - _roll_yaw, -PI * 0.5, PI * 0.5)
		_roll_yaw += clampf(dy, -ROLL_TURN * dt, ROLL_TURN * dt)
		var axis := Vector3(sin(_roll_yaw), 0.0, cos(_roll_yaw))
		var spin := Vector3.UP.cross(Vector3(moved.x, 0.0, moved.y) / d)
		_roll = fmod(_roll + signf(spin.dot(axis)) * absf(spin.dot(axis)) * d / BALL_R, TAU)
	var target := Quaternion(Basis(Vector3.UP, _roll_yaw) * Basis(Vector3.BACK, _roll))
	ball.quaternion = target if settle >= 1.0 else ball.quaternion.slerp(target, settle)


## The director sends a dead ball somewhere on its own ("carry", at chest height): a ball-up's
## ball given back to the umpire's spot, or after a goal the ball back to the centre. Drawn as
## it really goes (bug bash 2026-11-23: it slid there at 1.2 m with nobody holding it): a ball-up's
## is tossed, out of his hands in a low arc to the turf at the umpire's spot; after a goal it lies
## where it was until the play has cut to the replay (Oval3DBroadcast.stinging_in holds the play
## while the sting runs), and is in the centre when the picture comes back.
func _carried(bp: Vector2) -> Vector3:
	if _carry_from == Vector3.INF:
		_carry_from = ball.position
		_carry_to = director.ball.get("to", bp)
	if director.mode == "centre":
		return Vector3(_carry_from.x, BALL_R, _carry_from.z)
	var whole := Vector2(_carry_from.x, _carry_from.z).distance_to(_carry_to)
	var u := 1.0 - clampf(bp.distance_to(_carry_to) / maxf(whole, 0.01), 0.0, 1.0)
	return Vector3(bp.x, lerpf(maxf(_carry_from.y, BALL_R), BALL_R, u) + 4.0 * TOSS_APEX * u * (1.0 - u), bp.y)


## The ball turns in the air and off the grass as `path` has it turn. It leaves a boot, a fist or a man's hands lying
## another way than the path had it: that much is made up evenly over the time to where it lands or is taken.
func _turn_ball(path: BallPath, dt: float) -> void:
	if path == null:
		ball.rotation = Vector3.ZERO
		return
	var t := float(director.ball["t"])
	var gone := dt * MatchDirector.TEMPO
	# (The path has its third way up; here that is the second, so a turn goes the other way about.)
	var now := path.axis(t)
	var axis := Vector3(now.x, now.z, now.y)
	var by := path.turning(maxf(t - gone, 0.0))
	if by.length() > 0.01:
		ball.quaternion = (Quaternion(-Vector3(by.x, by.z, by.y).normalized(), by.length() * gone) * ball.quaternion).normalized()
	var mine := ball.quaternion
	_point_ball(axis)
	var left := (float(director.ball["dur"]) if str(director.ball["mode"]) == "flight" else path.lands()) - t
	ball.quaternion = mine.slerp(ball.quaternion, clampf(gone / maxf(left, 0.001), 0.0, 1.0))


## Turn the ball's long axis along `axis` (ground space, as ball.position), the shorter way round: it is the
## same at both ends. False when `axis` is ZERO (no say).
func _point_ball(axis: Vector3) -> bool:
	if axis.length() < 0.01:
		return false
	# In ground space: look_at takes the world's, half a turn round from it once the sides change ends.
	var now := (ball.quaternion * Vector3.BACK).normalized()
	var want := axis.normalized()
	if now.dot(want) < 0.0:
		want = -want
	ball.quaternion = (Quaternion(now, want) * ball.quaternion).normalized()
	return true


## A film take has knocked the ball out (Oval3DAnim.film_spill): from last picture's place, as fast and the way it went in
## the film, until it is on the match's line. That line may leave faster than the film's ball did: it is on it as soon as
## that takes no speeding up on the way.
func _knocked_out(spill: Dictionary, dt: float) -> void:
	var rate: float = spill["rate"]
	var since: float = spill["t"]
	var quick := MatchDirector.TEMPO / rate   # the match's seconds in one of the take's
	var path: BallPath = director.ball["path"]
	_drop_go = spill["vel"]
	_drop_off = ball.position + _drop_go * (dt * rate - since)
	_drop_off.y = 0.0
	_drop_join = float(spill["for"])
	while true:
		var then: float = float(director.ball["t"]) + (_drop_join - since) * quick
		var at := path.spot(then)
		var pace := path.pace(then) * quick
		var mean := (Vector3(at.x, 0.0, at.y) - _drop_off) / _drop_join - _drop_go
		var end := Vector3(pace.x, 0.0, pace.y) - _drop_go
		_drop_bend = mean * 6.0 - end * 2.0
		_drop_ends = end - _drop_bend
		var fastest := 0.0
		for i in range(1, 11):
			fastest = maxf(fastest, (_drop_go + _drop_bend * (i * 0.1) + _drop_ends * (i * i * 0.01)).length())
		if fastest <= _drop_go.length() * 1.02 or _drop_join > LONGEST_JOIN:
			return
		_drop_join += 0.05


## How much of the director's flight has gone, 0 to 1.
func _flight_share() -> float:
	return clampf(float(director.ball.get("t", 0.0)) / maxf(float(director.ball.get("dur", 1.0)), 0.01), 0.0, 1.0)


## The ball on man `i`, who has it: where his kick or handball has it (on the holding palm, or dropped to
## his boot), else in his hands (_hold_ball).
func _carry_ball(i: int) -> void:
	_carrier = i
	var on_him := anim.ball_at(i)
	if on_him == Vector3.INF:
		_hold_ball(players[i])
		return
	ball.position = on_him
	_hold_ball(players[i], false, anim.ball_axis(i))


## The ball in his hands: between his palms, its long axis across them, or running with it as a
## carrier really holds it (CARRY_BALL). `place` false leaves it where a kick or handball has put it, its
## long axis along `along` (ground space) where they have a say in that, but for his arms still easing out
## of the run: a kick that took it over at once turned it 81 degrees in one picture (23 Dec 2026).
func _hold_ball(p: Dictionary, place := true, along := Vector3.ZERO) -> void:
	var skel: Skeleton3D = p["skel"]
	var hands: Array = p["hands"]
	var gt := skel.global_transform
	var palms := []
	for k in range(2):
		var pose := skel.get_bone_global_pose(hands[k])
		palms.append(gt * (pose.origin + pose.basis.y.normalized() * float(p["hand_len"][k]) * 0.6))
	var l: Vector3 = palms[0]
	var r: Vector3 = palms[1]
	# The palms are in the world: the ground turns half a turn when the sides change ends
	# (set_ends), so in the second and fourth quarters the ball's own (ground) position is not
	# the world's. Set in ground terms it was drawn mirrored, at the far end of the ground.
	if place:
		ball.global_position = (l + r) * 0.5
	var across := r - l
	if not _point_ball(along) and across.length() > 0.01:
		ball.look_at(ball.global_position + across, Vector3.UP)
	# Eased in and out with his arms, so it neither hops nor flips as he starts to run or to dispose.
	var run := anim.carry_hold(p)
	if run.x <= 0.0 or carry_ball().is_empty():
		return
	var at := Vector3.ZERO
	var axis := Vector3.ZERO
	for k in range(2):
		var hand := gt * skel.get_bone_global_pose(hands[k])
		var seat := _carry_seat("lr"[k])
		at += hand * (seat[0] as Vector3) * 0.5
		axis += (hand.basis.orthonormalized() * (seat[1] as Vector3)).normalized()
	ball.global_position = ball.global_position.lerp(at, run.x)
	if axis.length() < 0.01 or across.cross(axis).length() < 0.001:
		return
	var from := ball.quaternion
	ball.look_at(ball.global_position + axis, across)
	ball.quaternion = from.slerp(ball.quaternion, run.x)


static var _carry_seats := {}


## CARRY_BALL's numbers, {} when the run they belong to is not there (CARRY_GLB, a private file).
static func carry_ball() -> Dictionary:
	if _carry_seats.is_empty() and ResourceLoader.exists(carry_glb):
		_carry_seats = (load(CARRY_BALL) as JSON).data
	return _carry_seats


## The ball's middle and long axis against one hand ("l" or "r").
static func _carry_seat(hand: String) -> Array:
	var a: Array = carry_ball()[hand]
	return [Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5])]


## The ball in man `i`'s hands is where his clip has it, and someone touching him moves it with them after this
## (Oval3DBodies.holds). Before it is set for this picture it goes back to where his clip had it in the last one.
func _untouched(i: int) -> void:
	if i != _his:
		_strayed = Transform3D.IDENTITY
		return
	if not _falls:
		_strayed = Transform3D(ball.basis * _his_ball.basis.inverse(), ball.position - _his_ball.origin)
	ball.transform = _his_ball


## The ball is where man `i`'s clip has it, on its way to where his hands hold it (`held`, in the world), or falling from
## them to his boot: out of a hand a touch had moved, it sets out from there and is on its way by the time his boot is.
func _in_his_hands(i: int, held: Vector3, dt: float) -> void:
	var grip := anim.grip(i)
	_his = i
	_his_ball = ball.transform
	_falls = grip.x + grip.y <= 0.0
	if _falls:
		var u := 1.0 - smoothstep(0.0, 1.0, grip.z)
		ball.position += _strayed.origin * u
		ball.basis = Basis(Quaternion.IDENTITY.slerp(_strayed.basis.get_rotation_quaternion(), u)) * ball.basis
	if bodies == null:
		return
	bodies.holds(i, Vector2(grip.x, grip.y), ball.global_transform, held,
			1.0 if _gather_t < 0.0 else smoothstep(0.0, GATHER_TIME, _gather_t), dt)


## A new holder's ball travels from where it was into his hands over GATHER_TIME (eased in and
## out), turning into them on the way, and goes with his hands all that time: left where it met them, it hung in the air
## over a marker's hands as he drew them down to his belt (24 Dec 2026). A holder it is already with keeps it where his
## hands are. `was` and `turn`: where it was and how it lay the frame before.
func _gather(holder: int, was: Vector3, turn: Quaternion, dt: float) -> void:
	if holder != _gather_who:
		_gather_who = holder
		_gather_from = was - ball.global_position
		_gather_turn = turn
		# (The turn take's hands meet the ball where it comes down: nothing to make up.)
		_gather_t = 0.0 if was.distance_to(ball.global_position) > 0.05 and not anim.turning(holder) and not anim.taking(holder) else -1.0
		if _gather_t == 0.0 and _meeting != holder:
			# Taken off the grass: it comes round him to his hands, as one flown to him does, never through him.
			_meeting = holder
			_meet_clear = MEET_CLEAR
	if _gather_t < 0.0:
		return
	_gather_t += dt
	var w := smoothstep(0.0, GATHER_TIME, _gather_t)
	ball.global_position += _gather_from * (1.0 - w)
	ball.global_position.y = maxf(ball.global_position.y, minf(BALL_R, was.y))
	ball.quaternion = _gather_turn.slerp(ball.quaternion, w)
	if w >= 1.0:
		_gather_t = -1.0


## How far apart (m) his wrists are.
func _hands_apart(p: Dictionary) -> float:
	var skel: Skeleton3D = p["skel"]
	return skel.get_bone_global_pose(skel.find_bone("hand_l")).origin.distance_to(skel.get_bone_global_pose(skel.find_bone("hand_r")).origin)


## `at`, moved off his spine to _meet_clear when it is nearer than that: along the way the ball was from him
## (`was`), coming round to his front. Nothing at _meet_clear itself, so it neither jumps in nor out.
func _clear_of(p: Dictionary, at: Vector3, was: Vector3, dt: float) -> Vector3:
	var skel: Skeleton3D = p["skel"]
	var gt := skel.global_transform
	var low := gt * skel.get_bone_global_pose(skel.find_bone("pelvis")).origin
	var high := gt * skel.get_bone_global_pose(skel.find_bone("neck_01")).origin
	var spine := low.lerp(high, clampf((at.y - low.y) / maxf(high.y - low.y, 0.1), 0.0, 1.0))
	var off := Vector2(at.x - spine.x, at.z - spine.z)
	if off.length() >= _meet_clear:
		return at
	var yaw := global_rotation.y + anim.hips_yaw(p)
	var way := Vector2(was.x - spine.x, was.z - spine.z).normalized()
	way = Vector2.from_angle(lerp_angle(way.angle(), Vector2(sin(yaw), cos(yaw)).angle(), 1.0 - exp(-MEET_ROUND * dt)))
	var on := off.dot(way)
	off += way * (sqrt(on * on + _meet_clear * _meet_clear - off.length_squared()) - on)
	return Vector3(spine.x + off.x, at.y, spine.z + off.y)


## The crowd's clock, and each moment the director shows, as he shows it: the crowd reacts to
## goals, near misses, big marks and tackles and the final siren (Oval3DCrowd.on_event). A jump of
## many events at once (a skip ahead) is let pass, all but the last. A chase-down tackle from
## behind gets the tackling side's supporters up, the moment he gets his man.
func _sync_crowd(dt: float) -> void:
	_crowd_t += dt
	if crowd == null:
		return
	crowd.set_now(_crowd_t)
	if director.emitted < _crowd_seen:
		_crowd_seen = director.emitted
	if director.emitted - _crowd_seen > 4:
		_crowd_seen = director.emitted - 1
	while _crowd_seen < director.emitted:
		crowd.on_event(director.events[_crowd_seen], _crowd_t)
		_crowd_seen += 1
	if director.chasing_down():
		var ahead := director.tackle_ahead()
		if not ahead.is_empty():
			_run_down_side = int(director.tokens[int(ahead["who"])]["side"])
	elif _run_down_side >= 0:
		crowd.cheer(_run_down_side, _crowd_t)
		_run_down_side = -1


## The sides change ends: +1 when the home side kicks to the far end of the camera's ground
## (periods 1 and 3), -1 the other way. The ground and everyone on it turn half a turn; the
## camera stays put, so the home side then attacks the other way up the screen.
func set_ends(sign: float) -> void:
	rotation.y = 0.0 if sign > 0.0 else PI
	if director != null:
		director.gate = _gate()
	umpires_after_cut()


## The picture has cut away from the live play (a goal's replay, the ends changing at a
## break): on the next live frame the umpires are on their spots, the field umpire on his mark
## for the coming stoppage, instead of a run the picture never showed.
func umpires_after_cut() -> void:
	_ump_cut = true
	# The interchange made while the picture was away is over: the men coming off are gone and
	# the men coming on are on their spots (the gate turns with the ground as the ends change).
	for l in _leavers:
		var q: Dictionary = l["p"]
		(q["node"] as Node3D).visible = false
		(_spares[int(l["side"])] as Array).append(q)
		var i := int(l["slot"])
		if anim != null and (anim._in[i] as Dictionary).is_empty():
			anim._gap[i] = Vector2.ZERO
	_leavers.clear()
	if injury != null:
		injury.after_cut()


## A point in the ground's frame turned into world space (the ground turns at a change of ends).
func _world(v: Vector3) -> Vector3:
	return global_transform * v


## The broadcast camera: up in the stand on the wing, following the ball along the ground.
func aim_wing(height: float, back: float) -> void:
	var at := _world(_look)
	camera.global_position = Vector3(at.x * 0.9, height, at.z * 0.4 + back)
	camera.look_at(at, Vector3.UP)


## Behind the play, high: the length of the ground runs up a portrait screen.
func aim_end(height: float, back: float) -> void:
	var at := _world(_look)
	# In the last 20 m before the camera's own goal the camera climbs to the high
	# behind-the-goals angle: from the usual height the goal posts stand in front of the play;
	# from above they are short uprights at its edge. (A wing camera loses the ball off a
	# portrait screen's narrow width.)
	var near := clampf((-at.x - (look_x() - 20.0)) / 20.0, 0.0, 1.0)
	camera.global_position = Vector3(at.x - back * lerpf(1.0, 0.55, near),
			height * lerpf(1.0, 2.4, near), at.z * 0.6)
	# 12 m ahead of the ball up the ground; none from the high angle.
	camera.look_at(at + Vector3(12.0 * (1.0 - near), 0.0, 0.0), Vector3.UP)


## Close on the ball, from the wing side and a little behind: the body check.
func aim_close() -> void:
	var bp: Vector2 = director.ball["pos"]
	var at := _world(Vector3(bp.x, 0.0, bp.y))
	camera.global_position = at + Vector3(-9.0, 4.5, 11.0)
	camera.look_at(at + Vector3(0.0, 1.0, 0.0), Vector3.UP)


# ---------------------------------------------------------------------------
## The turf and light for the day's weather and time of day: turf.apply(weather, slot).
var turf: Oval3DTurf
## The scene's environment (sky colour, ambient light, tone mapping, fog).
var _env: Environment
## The sun's light.
var _sun: DirectionalLight3D


## Adds the environment and the sun, with shadows set for the broadcast camera and the quality.
func _environment() -> void:
	var env := Environment.new()
	_env = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.7, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.72)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	# Shadows only as far as the broadcast camera needs them, softened and lifted off the body
	# so the shorts and arms don't speckle the thighs and ribs with shadow-map steps.
	# The default soft-shadow filter draws the shade under the shorts as a dotted pattern; more
	# filter samples and a finer map make it a smooth band (a phone cost to measure).
	sun.directional_shadow_max_distance = 160.0
	sun.shadow_normal_bias = 2.0
	# High: a 4096 map, the soft filter at its best; Medium and Low draw less (Oval3DQuality).
	Oval3DQuality.apply_shadows(quality)
	add_child(sun)
	_sun = sun


## Adds the turf: a plane out past the fence painted by oval3d_ground.gdshader along the ground's
## boundary, and the turf controller (Oval3DTurf) set to a dry day.
func _ground() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = 2.0 * _turf_half()
	mi.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/ui/match/oval3d_ground.gdshader")
	sm.set_shader_parameter("half_size", Vector2(MatchMotion.HALF_LEN, MatchMotion.HALF_WID))
	sm.set_shader_parameter("goal_x", MatchMotion.GOAL_X)
	# A traced ground's own boundary line (MatchMotion.SHAPE), the paint and the run-off following it.
	sm.set_shader_parameter("bnd", _coefs(MatchMotion.SHAPE))
	sm.set_shader_parameter("bnd_n", MatchMotion.SHAPE.size())
	mi.material_override = sm
	add_child(mi)
	_turf_mat = sm
	turf = Oval3DTurf.new(self, sm, _env, _sun, pm.size * 0.5)
	add_child(turf)
	turf.apply("", VignetteKickoff.DAY)


## Half the turf plane's size: the field and its run-off (FENCE) and a metre, or on a traced ground the
## furthest its fence reaches (GroundModels.match_fence_shape), so the turf meets the fence all round.
func _turf_half() -> Vector2:
	var half := Vector2(MatchMotion.HALF_LEN + FENCE + 1.0, MatchMotion.HALF_WID + FENCE + 1.0)
	var f := GroundModels.match_fence_shape(GroundModels.slug_for(ground) if ground != "" else "")
	for i in 720:
		var t := TAU * i / 720.0
		var r := MatchMotion.series_r(f, t) + 1.0 if not f.is_empty() else 0.0
		half = half.max(Vector2(absf(cos(t)), absf(sin(t))) * r)
	return half


## A Fourier radius as the turf shader takes it: 33 floats, unused ones 0.
static func _coefs(c: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(33)
	for i in mini(c.size(), 33):
		out[i] = c[i]
	return out


## Adds the four posts at each end, the goal posts taller, each with a red pad at its foot.
func _posts() -> void:
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.96, 0.96, 0.94)
	var pad := StandardMaterial3D.new()
	pad.albedo_color = Color(0.85, 0.15, 0.12)
	for end in [-1.0, 1.0]:
		for k in [-1.5, -0.5, 0.5, 1.5]:
			var goal: bool = absf(k) < 1.0
			var post := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.17
			cm.bottom_radius = 0.17
			cm.height = GOAL_H if goal else BEHIND_H
			post.mesh = cm
			post.material_override = white
			post.position = Vector3(end * MatchMotion.GOAL_X, cm.height * 0.5, k * GOAL_GAP)
			add_child(post)
			var p := MeshInstance3D.new()
			var pc := CylinderMesh.new()
			pc.top_radius = 0.36
			pc.bottom_radius = 0.36
			pc.height = 2.8
			p.mesh = pc
			p.material_override = pad
			p.position = Vector3(end * MatchMotion.GOAL_X, 1.4, k * GOAL_GAP)
			add_child(p)


## The stand all the way round and its crowd (Oval3DCrowd: 3D people near the camera, cards
## beyond, each in his club's colours), then the fence at its foot.
func _stands(home: String, away: String) -> void:
	crowd = Oval3DCrowd.new()
	crowd.name = "Crowd"
	var share := MatchAttendance.fill(ground, attendance)
	if share >= 0.0:
		crowd.fill = share
	crowd.mix_d = float(Oval3DQuality.preset(quality)["people_d"])
	add_child(crowd)
	crowd.build(MatchMotion.HALF_LEN + FENCE, MatchMotion.HALF_WID + FENCE, STAND_DEPTH, STAND_RISE,
			GameDB.club_colours(home), GameDB.club_colours(away),
			GameDB.club_guernsey(home), GameDB.club_guernsey(away))
	# The fence: a low white wall at the foot of the stand.
	var fence := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 1.0
	fm.bottom_radius = 1.0
	fm.height = 1.2
	fm.radial_segments = 128
	fm.cap_top = false
	fm.cap_bottom = false
	fence.mesh = fm
	fence.scale = Vector3(MatchMotion.HALF_LEN + FENCE, 1.0, MatchMotion.HALF_WID + FENCE)
	fence.position.y = 0.6
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.92, 0.92, 0.9)
	fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fence.material_override = fmat
	add_child(fence)


## A real ground's model in place of the stand, its crowd and the fence (GroundModels: the
## model and its seats, laid so its fence meets the match's). With home and away given, the
## crowd sits on the model's seats (Oval3DCrowd.build_on_seats; the director chose "Seat the
## crowd in the MCG", 2026-11-20); without them, or at a ground with no seat files, the seats
## stay empty. base is the folder holding the model and its seat files; "" is the game's own
## copy. The ground inspector (tools/inspect) passes a folder on disk to show a copy that is
## not in the game yet.
func _ground_model(slug: String, base := "", home := "", away := "") -> void:
	var root := GroundModels.instantiate(slug, base)
	add_child(root)
	Oval3DQuality.apply_model(quality, root)
	if GroundModels.has_backdrop(slug, base):
		_far_m = GroundModels.backdrop_far(slug, base)
		_haze_to = GroundModels.backdrop_haze(slug, HAZE_TO, base)
		_haze_curve = GroundModels.backdrop_haze_curve(slug, base)
		_backdrop_view()
	towers = Oval3DTowers.new()
	add_child(towers)
	towers.build(slug, root, self)
	towers.set_shadows(int(Oval3DQuality.preset(quality)["tower_shadows"]))
	if turf == null:   # a bare view (the ground inspector's test): the model alone
		return
	turf.set_ground(slug)
	turf.light_stands(root)
	_turf_mat.set_shader_parameter("fence_clip", GroundModels.match_fence())
	var fs := GroundModels.match_fence_shape(slug)
	_turf_mat.set_shader_parameter("fen", _coefs(fs))
	_turf_mat.set_shader_parameter("fen_n", fs.size())
	turf.fence_shape(fs)
	_apron_skirt(fs, slug)
	if home == "":
		return
	var seats := GroundModels.seat_transforms(slug, base)
	if seats.is_empty():
		return
	crowd = Oval3DCrowd.new()
	crowd.name = "Crowd"
	var share := MatchAttendance.fill(ground, attendance)
	if share >= 0.0:
		crowd.fill = share
	crowd.mix_d = float(Oval3DQuality.preset(quality)["people_d"])
	root.add_child(crowd)
	crowd.build_on_seats(seats, GroundModels.seat_points(slug, base),
			GameDB.club_colours(home), GameDB.club_colours(away),
			GameDB.club_guernsey(home), GameDB.club_guernsey(away), root.transform, slug)
	turf.bake_light()   # the sky-light bake's light on the crowd too (Oval3DTurf.SKY_BAKE)


## A ground with its surroundings (GroundModels.backdrop): the cameras see out to the skyline and
## the hills, and the air thickens with distance into the horizon's own colour (Oval3DTurf sets it
## with the sky, so it follows the day, the dusk and the night). Nothing nearer than HAZE_FROM is
## hazed, so the stadium, the men and the ball are untouched.
const HAZE_FROM := 600.0
## How far (m) the haze thickens to by default; a ground's backdrop may set its own.
const HAZE_TO := 9000.0


## The camera sees out to the backdrop (_backdrop_view).
var _far_view := false
## The camera's far distance when it sees the backdrop.
var _far_m := GroundModels.BACKDROP_FAR
## Where the haze is thickest for this ground (m).
var _haze_to := HAZE_TO
## How the haze thickens with distance for this ground.
var _haze_curve := GroundModels.BACKDROP_HAZE_CURVE


## Lets the camera see out to the ground's backdrop: its far distance, the depth haze and the sky.
func _backdrop_view() -> void:
	_far_view = true
	if camera != null:
		camera.far = _far_m
	_backdrop_haze()
	if turf != null:
		turf._sky_view()


## The depth haze over the surroundings. The day's weather resets the fog (Oval3DRain.haze), so a
## dry day lays this one again.
func _backdrop_haze() -> void:
	if _env == null:   # a bare view (the ground inspector's test) has no sky to haze into
		return
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_depth_begin = HAZE_FROM
	_env.fog_depth_end = _haze_to
	_env.fog_depth_curve = _haze_curve
	_env.fog_density = 1.0
	_env.fog_aerial_perspective = 0.0
	_env.fog_sky_affect = 0.0
	_env.fog_light_color = Color(0.68, 0.78, 0.88)


## How far past the match's fence the apron skirt runs, and how far under the turf it lies (under
## the model's own ground, GroundModels.UNDER_TURF, so wherever the model has ground, that shows).
const SKIRT_OUT := 8.0
## How far under the turf the apron skirt lies (m).
const SKIRT_DROP := 0.3
## A ground whose stands stand over the skirt: past this many metres beyond the fence the skirt is the
## floor under the stand (SKIRT_UNDER), not grass, so the broadcast camera's near cut (Oval3DBroadcast.NEAR,
## rule 2.101) opens onto the stand's floor, not a lawn under the seats (fec7e660 15 Dec, 43fdc94f 23:22:
## "grass under a grandstand reads as a hole"). The MCG's model meets its fence within 2 m (its turf's
## apron ends 1.9 m past it, measured from the match camera); the cut showed the skirt 4.5 to 6.6 m out.
const SKIRT_GRASS := {"mcg": 3.0}
## Where the skirt ends at a ground whose yard lies lower than the field right behind the fence: at North Hobart the
## asphalt is 1.6 to 3 m down, and the skirt lay over it as dark green patches (1992 aerial, 26 Dec 2026).
## The Gabba's ways out through its lower deck go down under the stand right behind its fence (26 Dec 2026).
const SKIRT_END := {"north_hobart": 0.6, "gabba": 1.6}
## The floor under a stand: the MCG's dark blue-grey treads beside it, as the match camera sees them (fitted once in the
## day frame: the band read (25, 48, 38) at (0.13, 0.14, 0.15), the treads beside it (22, 33, 45)).
const SKIRT_UNDER := Color(0.098, 0.062, 0.218)


## Where a model's own fence runs outside the match's (a metre or a few on part of the lap) it has
## no ground drawn between the turf's edge and its wall, and the sky under the world showed through
## as a white strip at the foot of the fence. A ring of the turf's apron, from just inside the
## match's fence to SKIRT_OUT past it, lies under the model's ground and fills that gap with grass
## (at a ground in SKIRT_GRASS, grass to there and the stand's floor beyond; in SKIRT_END, only that far).
func _apron_skirt(shape := PackedFloat32Array(), slug := "") -> void:
	var f := GroundModels.match_fence()
	var n := 180 if shape.is_empty() else 720
	# The fence's half-axes toward angle a (an ellipse's), or its traced radius there, as a scale on the
	# unit direction, o metres past it (o < 0: the skirt's inside edge, just inside the fence).
	var edge := func(a: float, o: float) -> Vector3:
		var u := Vector3(cos(a), 0.0, sin(a))
		if shape.is_empty():
			return Vector3(u.x * f.x * 0.97, 0.0, u.z * f.y * 0.97) if o < 0.0 else Vector3(u.x * (f.x + o), 0.0, u.z * (f.y + o))
		return u * (MatchMotion.series_r(shape, a) + (-2.0 if o < 0.0 else o))
	# up: wound to face the sky. The grass faced the ground, so the renderer turned its normal down and it drew near black,
	# worst under lights (GMHBA at night, 26 Dec 2026). The MCG's look is approved as it stands, and the floor under a
	# stand keeps the winding its colour was fitted with.
	var band := func(o0: float, o1: float, up: bool) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var p := [edge.call(a0, o0), edge.call(a1, o0), edge.call(a1, o1), edge.call(a0, o1)]
			for k in ([0, 2, 1, 0, 3, 2] if up else [0, 1, 2, 0, 2, 3]):
				st.add_vertex(p[k])
		return st.commit()
	var out := float(SKIRT_END.get(slug, SKIRT_OUT))
	var grass := minf(float(SKIRT_GRASS.get(slug, out)), out)
	var mi := MeshInstance3D.new()
	mi.name = "ApronSkirt"
	mi.mesh = band.call(-1.0, grass, slug != "mcg")
	mi.position.y = -SKIRT_DROP
	var sm := _turf_mat.duplicate() as ShaderMaterial
	sm.set_shader_parameter("fence_clip", Vector2.ZERO)
	sm.set_shader_parameter("fen_n", 0)
	mi.material_override = sm
	add_child(mi)
	turf.follow(sm)
	if grass < out:
		var under := MeshInstance3D.new()
		under.name = "ApronSkirtUnder"
		under.mesh = band.call(grass, out, false)
		under.position.y = -SKIRT_DROP
		var um := StandardMaterial3D.new()
		um.albedo_color = SKIRT_UNDER
		um.roughness = 0.9
		um.cull_mode = BaseMaterial3D.CULL_DISABLED   # the band's triangles wind downward (the turf's shader draws both sides)
		under.material_override = um
		add_child(under)


## A .glb as a node (GroundModels.load_glb): the imported copy for a file in the game, read
## straight off disk otherwise. null if it cannot be read.
static func load_glb(path: String) -> Node3D:
	return GroundModels.load_glb(path)


## The away side's guernsey: its real clash guernsey when the two sides' kits are too alike on the
## turf (the same call the 2D oval makes, PitchView.kits_for), else its home one. Only a club wearing
## its current guernsey (not a Legacy season's) and with a clash guernsey on file changes.
static func away_guernsey(home: String, away: String) -> Dictionary:
	var g: Dictionary = GameDB.club_guernsey(away)
	var clash := GameDB.club_clash_kit(away)
	if g.has("today") and not clash.is_empty() and bool(PitchView.kits_for(home, away)[1].get("clash", false)):
		g = g.duplicate()
		g["today"] = clash
	return g


## One kit material per club: the region fields in the mesh pick skin, hair, guernsey,
## shorts, socks and boots per pixel, and the guernsey wears the club's design
## (oval3d_player.gdshader). kit is GameDB.club_guernsey's {design, base, pattern, pattern2,
## shorts, pattern3, kit_cell}, set as StoppageVignette.figure_material sets it.
func _kit(kit: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/ui/match/oval3d_player.gdshader")
	m.set_shader_parameter("kit_base", [kit["base"]])
	m.set_shader_parameter("kit_pattern", [kit.get("pattern", kit["base"])])
	m.set_shader_parameter("kit_pattern2", [kit.get("pattern2", kit["base"])])
	m.set_shader_parameter("kit_pattern3", [kit.get("pattern3", kit.get("pattern2", kit["base"]))])
	var cell := int(kit.get("kit_cell", -1))
	m.set_shader_parameter("kit_design", [float(100 + cell) if cell >= 0
			else float(maxi(0, GameDB.GUERNSEY_DESIGNS.find(str(kit.get("design", "plain")))))])
	m.set_shader_parameter("shorts", kit.get("shorts", Color(0.94, 0.94, 0.92)))
	m.set_shader_parameter("digits_arr", digits_3d())
	for part in ["body", "head"]:
		for map in [["col", "Basecolor"], ["nrm", "Normal"], ["srmf", "SRMF"]]:
			m.set_shader_parameter("skin_%s_%s" % [part, map[0]],
					load("res://assets/oval3d/skin/%s_%s.png" % [part.capitalize(), map[1]]))
	m.set_shader_parameter("kit_atlas", GameDB.kit_atlas())
	m.set_shader_parameter("kit_grid", GameDB.kit_grid())
	# The club's current home guernsey, drawn from its photo (data/kits_today.csv), with its
	# collar and armhole bindings on the guernsey's own edges.
	var today: Dictionary = kit.get("today", {})
	var picture := GameDB.kit_picture(today)
	if picture != null:
		m.set_shader_parameter("kit_design", [100.0])
		m.set_shader_parameter("kit_edges", picture)
		m.set_shader_parameter("kit_colours", today["colours"])
		m.set_shader_parameter("kit_grid", Vector2i(1, 1))
		m.set_shader_parameter("kit_folds", load(KIT_FOLDS))
		m.set_shader_parameter("kit_fold_depth", KIT_FOLD_DEPTH)
		m.set_shader_parameter("kit_collar", today["collar"])
		m.set_shader_parameter("kit_arms", today["armholes"])
		m.set_shader_parameter("kit_trim", Vector2(float(today["collar_cm"]), float(today["armholes_cm"])) / 100.0)
		m.set_shader_parameter("kit_collar_end", today["collar_end"])
		m.set_shader_parameter("kit_lip", today["collar_lip"])
		m.set_shader_parameter("kit_lip_m", float(today["collar_lip_cm"]) / 100.0)
		# The number in the club's own colour (and edge, Richmond's black), from match photos.
		m.set_shader_parameter("kit_number", today.get("number", Color(0, 0, 0, 0)))
		m.set_shader_parameter("kit_number_edge", today.get("number_edge", Color(0, 0, 0, 0)))
		# The club's own shorts with it (the guernsey's colour where they match).
		if (today.get("shorts", Color(0, 0, 0, 0)) as Color).a > 0.0:
			m.set_shader_parameter("shorts", today["shorts"])
	return m


## The vignettes' digits for the 3D guernsey: one layer per digit, its 64 x 96 glyph in a 96 x 128
## layer with a clear margin, and mipmaps, so a number a dozen pixels tall on the main camera is
## read from a sheet its own size (oval3d_player.gdshader, DIGIT_CELL). Built once.
static var _digits_3d: Texture2DArray
## The digits as a texture array, built on first use from digit_layers().
static func digits_3d() -> Texture2DArray:
	if _digits_3d == null:
		_digits_3d = Texture2DArray.new()
		_digits_3d.create_from_images(digit_layers())
	return _digits_3d


## The ten layers digits_3d is made of.
static func digit_layers() -> Array[Image]:
	var sheet: Image = DIGITS.get_image()
	if sheet.is_compressed():
		sheet.decompress()
	sheet.convert(Image.FORMAT_RGBA8)
	var w := sheet.get_width() / 10
	var layers: Array[Image] = []
	for k in range(10):
		var cell := Image.create_empty(96, 128, false, Image.FORMAT_RGBA8)
		cell.blit_rect(sheet, Rect2i(k * w, 0, w, sheet.get_height()), Vector2i(16, 16))
		cell.generate_mipmaps()
		layers.append(cell)
	return layers


## His number on the back of his guernsey (0-99; -1 for none), per figure.
func _number(p: Dictionary, n: int) -> void:
	for mi in (p["node"] as Node3D).find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).has_meta("kit"):
			(mi as GeometryInstance3D).set_instance_shader_parameter("number", clampi(n, -1, 99))


## The man in token t's slot as he looks: his number, skin, hair colour and hair style
## (GameDB.figure_look: what he chose in Club Forge, a generated player's own variety, a real
## player's curated look). Looks only, as the vignettes draw him.
func _dress(p: Dictionary, t: Dictionary) -> void:
	var pid := str(t.get("pid", ""))
	p["pid"] = pid
	p["num"] = int(t.get("num", -1))
	_number(p, int(t.get("num", -1)))
	var who = GameDB.player_by_id(pid) if pid != "" else null
	p["foot"] = str((who as Dictionary).get("foot", "R")) if who is Dictionary else "R"
	look(p, GameDB.figure_look(who) if who != null else StoppageVignette.UMPIRE_LOOK)
	# His real height and weight, and a face of his own (Oval3DBuild; row 202, 2d).
	Oval3DBuild.apply(p, player_glb, who if who is Dictionary else {}, pid)


## A figure for a man of `side` coming off, hidden until used.
func _spare(side: int) -> Dictionary:
	var club: String = (_fig["clubs"] as Array)[side]
	var p := _player(_fig["scene"], (_fig["kits"] as Array)[side], GameDB.club_colours(club), club)
	(p["node"] as Node3D).visible = false
	return p


## The interchange gate in the director's ground (the oval turns at a change of ends; the gate
## stays on the wing across from the main camera, where the benches face it).
func _gate() -> Vector2:
	var l := to_local(Vector3(0.0, 0.0, -(MatchMotion.HALF_WID + GATE_OUT)))
	return Vector2(l.x, l.z)


## Slot i's man (as drawn now) leaves: a spare figure dressed as him takes his place and pose,
## and jogs off to the gate (_move_leavers).
func _send_off(i: int, p: Dictionary) -> void:
	var side := int(director.tokens[i].get("side", 0))
	var pool: Array = _spares[side]
	var q: Dictionary = pool.pop_back() if not pool.is_empty() else _spare(side)
	_dress(q, {"pid": str(p.get("pid", "")), "num": int(p.get("num", -1))})
	var node: Node3D = q["node"]
	node.transform = (p["node"] as Node3D).transform
	node.visible = true
	(q["anim"] as AnimationPlayer).play("jog")
	_leavers.append({"p": q, "side": side, "to": _gate(), "slot": i})


## A spare figure of `side` dressed as the man figure p is now, in his place and pose
## (Oval3DInjury.hand_off: a hurt man going on off the ground after his replacement has the slot).
func take_spare(side: int, p: Dictionary) -> Dictionary:
	var pool: Array = _spares[side]
	var q: Dictionary = pool.pop_back() if not pool.is_empty() else _spare(side)
	_dress(q, {"pid": str(p.get("pid", "")), "num": int(p.get("num", -1))})
	var node: Node3D = q["node"]
	node.transform = (p["node"] as Node3D).transform
	node.visible = true
	return q


## Hides spare figure q and puts it back in side's pool.
func return_spare(side: int, q: Dictionary) -> void:
	(q["node"] as Node3D).visible = false
	(_spares[side] as Array).append(q)


## The men coming off jog to the gate, and are gone once there.
func _move_leavers(dt: float) -> void:
	for l in _leavers.duplicate():
		var q: Dictionary = l["p"]
		var node: Node3D = q["node"]
		var at := Vector2(node.position.x, node.position.z)
		var way: Vector2 = (l["to"] as Vector2) - at
		if way.length() <= GATE_SPEED * dt or dt <= 0.0 and way.length() < 0.1:
			node.visible = false
			(_spares[int(l["side"])] as Array).append(q)
			_leavers.erase(l)
			continue
		if dt <= 0.0:
			continue
		var step := way.normalized() * GATE_SPEED * dt
		node.position += Vector3(step.x, 0.0, step.y)
		node.rotation = Vector3(0.0, rotate_toward(node.rotation.y, atan2(way.x, way.y), 6.0 * dt), 0.0)
		var ap: AnimationPlayer = q["anim"]
		if ap.current_animation != "jog":
			ap.play("jog")
		ap.advance(dt * GATE_SPEED / LOOP_SPEED)


## Skin, hair colour and hair style on one figure. l: {"skin", "hair"} palette indices
## (Appearance.SKIN, HAIR) and "hair_style" (Appearance.HAIR_STYLES; none: the base crop).
## any_shell: also a shell id of a candidate set (hair_glb) that is no Club Forge style yet (captures).
func look(p: Dictionary, l: Dictionary, any_shell := false) -> void:
	var skin: Color = Appearance.SKIN[clampi(int(l.get("skin", 1)), 0, Appearance.SKIN.size() - 1)]
	var hair_i := clampi(int(l.get("hair", 1)), 0, Appearance.HAIR.size() - 1)
	var style := str(l.get("hair_style", VignetteFigures.HAIR_BASE))
	style = str(Appearance.HAIR_RETIRED.get(style, style))
	if not Appearance.HAIR_STYLES.has(style) and not (any_shell and hair_shells().has(style)):
		style = VignetteFigures.HAIR_BASE
	for mi in (p["node"] as Node3D).find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).has_meta("kit"):
			var g := mi as GeometryInstance3D
			g.set_instance_shader_parameter("skin", skin)
			g.set_instance_shader_parameter("hair", Appearance.HAIR[hair_i])
			g.set_instance_shader_parameter("scalp", scalp_for(style))
	p["hair_style"] = style
	if p.get("hair_node") is Node:
		(p["hair_node"] as Node).free()
	p.erase("hair_node")
	var shell: Dictionary = hair_shells().get(style, {})
	if shell.is_empty():
		return
	var skel: Skeleton3D = p["skel"]
	var on := BoneAttachment3D.new()
	on.name = "Hair"
	on.bone_name = str(shell["bone"])
	skel.add_child(on)
	var mi := MeshInstance3D.new()
	mi.name = "hair_" + style
	mi.mesh = shell["mesh"]
	mi.transform = shell["at"]
	mi.material_override = _hair_material(hair_i, shell.get("tex"))
	on.add_child(mi)
	p["hair_node"] = on


static var _shells := {}
static var _hair_mats := {}


## Each style's shell from HAIR_GLB, read once: {style: {"mesh", "bone", "at"}}, "at" being
## the mesh's place relative to its bone, so it sits the same on every player's head.
static func hair_shells() -> Dictionary:
	if not _shells.is_empty() or not ResourceLoader.exists(hair_glb):
		return _shells
	var root: Node = (load(hair_glb) as PackedScene).instantiate()
	var found := []
	for n in root.find_children("hair_*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var parent := mi.get_parent()
		if not parent is BoneAttachment3D:
			push_error("Oval3D: %s is not on a bone in %s" % [mi.name, hair_glb])
			continue
		found.append([mi.mesh, mi.transform, str((parent as BoneAttachment3D).bone_name), mi])
	var refit := _refit_styles(found)
	for f in range(found.size()):
		var mi: MeshInstance3D = found[f][3]
		var style := str(mi.name).trim_prefix("hair_")
		var bone := (mi.get_parent() as BoneAttachment3D).bone_name
		_shells[style] = {"mesh": _lodded(refit[f]), "bone": bone, "at": mi.transform}
		var tex := hair_glb.get_base_dir().path_join("hair_tex/%s.png" % style)
		if ResourceLoader.exists(tex):
			_shells[style]["tex"] = load(tex)
	root.free()
	return _shells


## The body the styles were fitted to (hair_lib, export_*_hair_glb.py): the MPFB average head.
const HAIR_FIT_GLB := "res://assets/oval3d/player_average.glb"
## Where each head's skull is measured from, in the head bone's space (m): about the middle of
## the skull, the same point for both heads.
const SKULL_MID := Vector3(0.0, 0.065, 0.01)
## The skull's outline as radii from SKULL_MID: SKULL_AZ steps round the head, SKULL_POLAR steps
## from the crown down to SKULL_LOW_DEG (below it every direction takes the lowest ring's radius).
const SKULL_AZ := 48
## Steps from the crown down to SKULL_LOW_DEG in the skull's outline.
const SKULL_POLAR := 24
## The lowest angle from the crown (degrees) the skull's outline is measured to.
const SKULL_LOW_DEG := 120.0
static var _skull_radii := {}


## A style fitted to the MPFB head, refitted to the head of the body in use (row 202 2d: the
## MetaHuman footballer, director 2026-11-21 "Yes, refit hair, then switch"). Both skulls are
## measured as radii from SKULL_MID in every direction; each point of the hair moves out (or in)
## along its own direction by how far the new skull lies outside the old one there, so it keeps
## its height above the scalp, its hairline and its fall. On the body it was made for, unchanged.
static func _refit_hair(m: Mesh, at: Transform3D, bone: String) -> Mesh:
	return _refit_styles([[m, at, bone]])[0]


## _refit_hair for each [mesh, at, bone] in styles, in order. The heads are measured and each
## surface's arrays read here first; then every surface's points are refit side by side on the
## worker threads (each reads only the heads' measurements and writes only its own arrays); then
## the meshes are built here. The rendering server is asked only from this thread.
static func _refit_styles(styles: Array) -> Array:
	var out := []
	var jobs := []
	var built := {}
	for st: Array in styles:
		var m: Mesh = st[0]
		var bone: String = st[2]
		out.append(m)
		if player_glb == HAIR_FIT_GLB or not (m is ArrayMesh):
			continue
		if _skull_outline(HAIR_FIT_GLB, bone).is_empty() or _skull_outline(player_glb, bone).is_empty():
			continue
		_face_shift(bone)
		_nose_tip(player_glb, bone)
		_face_front(player_glb, bone)
		_neck_outline(player_glb, bone)
		var am := m as ArrayMesh
		built[out.size() - 1] = ArrayMesh.new()
		for s in range(am.get_surface_count()):
			jobs.append([out.size() - 1, s, am.surface_get_arrays(s), st[1], bone])
	_each_set(jobs, func(j: int) -> void:
		var job: Array = jobs[j]
		_refit_points(job[2], job[3], job[4]))
	for job: Array in jobs:
		var k: int = job[0]
		var am := styles[k][0] as ArrayMesh
		var mesh: ArrayMesh = built[k]
		var s: int = job[1]
		mesh.add_surface_from_arrays(am.surface_get_primitive_type(s), job[2])
		mesh.surface_set_material(s, am.surface_get_material(s))
	for k: int in built:
		out[k] = built[k]
	return out


## One surface's arrays (a) of a style on the bone's head, refit in place (see _refit_hair).
static func _refit_points(a: Array, at: Transform3D, bone: String) -> void:
	var old_r := _skull_outline(HAIR_FIT_GLB, bone)
	var new_r := _skull_outline(player_glb, bone)
	var shift := _face_shift(bone)
	var nose := _nose_tip(player_glb, bone)
	var face := _face_front(player_glb, bone)
	var neck := _neck_outline(player_glb, bone)
	var back := at.affine_inverse()
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var on_face := PackedByteArray()
	on_face.resize(vs.size())
	for i in range(vs.size()):
		var q := at * vs[i] - SKULL_MID
		var d := q.normalized()
		var lift := _skull_at(new_r, d) - _skull_at(old_r, d)
		var p := SKULL_MID + shift + q + d * lift
		on_face[i] = 1 if _on_face(p, nose, face) or _on_cheek(p, nose, neck) else 0
		vs[i] = back * _clear_neck(_clear_eyes(p, nose), nose, neck)
	a[Mesh.ARRAY_VERTEX] = vs
	# A lock that would lie on or through his face below his nose goes (see _on_face).
	var idx = a[Mesh.ARRAY_INDEX]
	if idx is PackedInt32Array:
		var kept := PackedInt32Array()
		for f in range(0, idx.size(), 3):
			if on_face[idx[f]] + on_face[idx[f + 1]] + on_face[idx[f + 2]] == 0:
				kept.append_array([idx[f], idx[f + 1], idx[f + 2]])
		if kept.size() > 0:
			a[Mesh.ARRAY_INDEX] = kept


## How much higher (and further forward) the face of the body in use sits on its head bone than
## the face the styles were fitted to, measured at the tip of the nose: the MetaHuman's sits about
## 2 cm higher, so a style moved only outwards hung its fringe over his eyes. The skulls are
## measured from SKULL_MID moved by it.
static func _face_shift(bone: String) -> Vector3:
	var key := "shift:" + player_glb + ":" + bone
	if not _skull_radii.has(key):
		var a := _nose_tip(HAIR_FIT_GLB, bone)
		var b := _nose_tip(player_glb, bone)
		_skull_radii[key] = Vector3(0.0, b.y - a.y, 0.0) if a != Vector3.INF and b != Vector3.INF else Vector3.ZERO
	return _skull_radii[key]


## The tip of the nose of glb's body at rest, in bone's space: the skin's foremost point on the
## middle line of the face. Vector3.INF when the body has none. Measured once per body and bone
## (every hair style asks for it; measuring means loading the whole body).
static func _nose_tip(glb: String, bone: String) -> Vector3:
	var key := "nose:" + glb + ":" + bone
	if not _skull_radii.has(key):
		_skull_radii[key] = _measure_nose_tip(glb, bone)
	return _skull_radii[key]


## Loads glb's body and finds the foremost point of its skin on the face's middle line, in bone's
## space; Vector3.INF when the file, the bone or the skin is missing.
static func _measure_nose_tip(glb: String, bone: String) -> Vector3:
	var best := Vector3.INF
	if not ResourceLoader.exists(glb):
		return best
	var root: Node = (load(glb) as PackedScene).instantiate()
	var sks := root.find_children("*", "Skeleton3D", true, false)
	var sk: Skeleton3D = sks[0] if not sks.is_empty() else null
	var bi := sk.find_bone(bone) if sk != null else -1
	if bi >= 0:
		var to_bone := sk.get_bone_global_rest(bi).affine_inverse()
		for n in root.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			var am := mi.mesh as ArrayMesh
			if mi.skin == null or am == null:
				continue
			for s in range(am.get_surface_count()):
				var mat := am.surface_get_material(s)
				if mat == null or mat.resource_name != SKIN_SURFACE:
					continue
				for v in am.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					var q: Vector3 = to_bone * (mi.transform * v)
					if absf(q.x) < 0.006 and absf(q.y) < 0.06 and (best == Vector3.INF or q.z > best.z):
						best = q
	root.free()
	return best


## Hair in front of his face is kept off his eyes: below BROW_OVER_NOSE above the tip of his nose
## (the brows), a fringe or a lock hanging over the face is drawn up towards the brows, the lower
## the more, so it ends just above the eyes instead of across them (the passed side part, long
## and curly styles hung over an eye). Lower down, from his nose to his chin, a lock that would
## lie on or through his face goes (_on_face). Behind the face (the sides, the back) nothing moves.
const BROW_OVER_NOSE := 0.085
## How much of a lock's drop below the brows is kept as it is drawn up.
const FRINGE_KEEP := 0.25
## Below this height over the tip of his nose (m) a lock on his face goes; above it, it goes up.
const UNDER_EYES := 0.0
## Beside his eyes, how high over the tip of his nose (m) a lock on his cheek goes.
const CHEEK_TOP := 0.06
## Half his face's width (m).
const FACE_HALF := 0.09
## The face's front, in cells this wide (m) across and up.
const FACE_CELL := 0.005


## Point p of a style drawn up toward the brows when it hangs in front of his eyes; p unchanged
## anywhere else or when the nose is unknown.
static func _clear_eyes(p: Vector3, nose: Vector3) -> Vector3:
	if nose == Vector3.INF:
		return p
	var brow := nose.y + BROW_OVER_NOSE
	if p.y >= brow:
		return p
	if p.y < nose.y + UNDER_EYES:
		return p
	# In front of his eyes only (they sit about 3 cm behind the tip of his nose): a lock down the
	# side of his face, over the cheek, stays where it hangs.
	var front := smoothstep(nose.z - 0.04, nose.z - 0.028, p.z) * (1.0 - smoothstep(0.045, 0.06, absf(p.x)))
	var lifted := brow - (brow - p.y) * FRINGE_KEEP
	return Vector3(p.x, lerpf(p.y, lifted, front), p.z)


## A point of a style that lies on or through his face below his nose (the shoulder-length
## style's front locks, refitted to the MetaHuman's fuller face, streaked his cheeks and jaw):
## within his face's width, less than 3.5 cm behind its front there.
static func _on_face(p: Vector3, nose: Vector3, face: Dictionary) -> bool:
	if nose == Vector3.INF:
		return false
	if absf(p.x) >= FACE_HALF:
		# Beside his eyes, a side lock reaching forward past his temple: from the side it hung in
		# front of his eye (long).
		if absf(p.x) > FACE_HALF + 0.04 or p.y < nose.y or p.y >= nose.y + BROW_OVER_NOSE:
			return false
		var row: float = face.get(Vector2i(FACE_ROW, int(floor(p.y / FACE_CELL))), -INF)
		return row != -INF and p.z > row - TEMPLE_BACK
	# Below his nose across his face; up to his cheekbones beside his eyes (a lock lying on his
	# cheek in front of the ear).
	var top := nose.y + (CHEEK_TOP if absf(p.x) > 0.055 else UNDER_EYES)
	if p.y >= top:
		return false
	var zf: float = face.get(Vector2i(int(floor(p.x / FACE_CELL)), int(floor(p.y / FACE_CELL))), -INF)
	return zf != -INF and p.z > zf - 0.035


## The face's rows (_face_front): the key column holding each row's foremost point.
const FACE_ROW := 99999
## How far behind the face's foremost point a side lock beside his eyes may reach.
const TEMPLE_BACK := 0.035


## A point of a style lying on his cheek or jaw in front of his ear (the same locks, from the
## side): below his cheekbones, on the front half of his head, within 1 cm of his skin.
## True when point p lies there.
static func _on_cheek(p: Vector3, nose: Vector3, neck: Dictionary) -> bool:
	if nose == Vector3.INF or p.y >= nose.y + CHEEK_TOP or p.y < nose.y - 0.12:
		return false
	var bearing := atan2(p.x, p.z)
	if absf(bearing) > deg_to_rad(100.0):
		return false
	var k := Vector2i(int(floor(p.y / NECK_ROW)), int(fposmod(bearing, TAU) / TAU * NECK_AZ) % NECK_AZ)
	var out: float = neck.get(k, -1.0)
	return out > 0.0 and Vector2(p.x, p.z).length() < out + 0.01


## The front of the face of glb's body at rest, in bone's space: the skin's foremost z in each
## FACE_CELL square across and up (Vector2i -> float). Once per body.
static func _face_front(glb: String, bone: String) -> Dictionary:
	var key := "face:" + glb + ":" + bone
	if _skull_radii.has(key):
		return _skull_radii[key]
	var out := {}
	_skull_radii[key] = out
	if not ResourceLoader.exists(glb):
		return out
	var root: Node = (load(glb) as PackedScene).instantiate()
	var sks := root.find_children("*", "Skeleton3D", true, false)
	var sk: Skeleton3D = sks[0] if not sks.is_empty() else null
	var bi := sk.find_bone(bone) if sk != null else -1
	if bi >= 0:
		var to_bone := sk.get_bone_global_rest(bi).affine_inverse()
		for n in root.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			var am := mi.mesh as ArrayMesh
			if mi.skin == null or am == null:
				continue
			for s in range(am.get_surface_count()):
				var mat := am.surface_get_material(s)
				if mat == null or mat.resource_name != SKIN_SURFACE:
					continue
				for v in am.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					var q: Vector3 = to_bone * (mi.transform * v)
					if absf(q.x) > FACE_HALF + 0.01 or q.y < -0.16 or q.y > 0.2 or q.z < 0.0:
						continue
					var c := Vector2i(int(floor(q.x / FACE_CELL)), int(floor(q.y / FACE_CELL)))
					out[c] = maxf(out.get(c, -INF), q.z)
					# The row's foremost point (_on_face, beside his eyes).
					var r := Vector2i(FACE_ROW, c.y)
					out[r] = maxf(out.get(r, -INF), q.z)
	root.free()
	return out


## Below his nose, hair stays outside his jaw, neck and collar (the longer styles, fitted to the
## old body's slimmer neck, ran their locks through the MetaHuman's): each point inside the body's
## outline round the neck, at its height and bearing, moves out to NECK_CLEAR past it.
const NECK_CLEAR := 0.006
## The neck outline's row height (m).
const NECK_ROW := 0.01
## The neck outline's steps round the neck.
const NECK_AZ := 24


## Point p of a style moved out to NECK_CLEAR past the body's outline round the neck when it lies
## inside it below his nose; p unchanged otherwise.
static func _clear_neck(p: Vector3, nose: Vector3, neck: Dictionary) -> Vector3:
	if nose == Vector3.INF or p.y >= nose.y or neck.is_empty():
		return p
	var h := Vector2(p.x, p.z)
	var r := h.length()
	if r < 1e-4:
		return p
	var k := Vector2i(int(floor(p.y / NECK_ROW)), int(fposmod(atan2(p.x, p.z), TAU) / TAU * NECK_AZ) % NECK_AZ)
	var out: float = neck.get(k, -1.0)
	if out < 0.0 or r >= out + NECK_CLEAR:
		return p
	var to := h / r * (out + NECK_CLEAR)
	return Vector3(to.x, p.y, to.y)


## The outline of glb's body round the head bone's vertical axis, from his cheekbones down to his
## shoulders: the outermost skin or kit in each NECK_ROW band and NECK_AZ bearing
## (Vector2i(row, bearing) -> radius, m). Once per body.
static func _neck_outline(glb: String, bone: String) -> Dictionary:
	var key := "neck:" + glb + ":" + bone
	if _skull_radii.has(key):
		return _skull_radii[key]
	var out := {}
	_skull_radii[key] = out
	if not ResourceLoader.exists(glb):
		return out
	var root: Node = (load(glb) as PackedScene).instantiate()
	var sks := root.find_children("*", "Skeleton3D", true, false)
	var sk: Skeleton3D = sks[0] if not sks.is_empty() else null
	var bi := sk.find_bone(bone) if sk != null else -1
	if bi >= 0:
		var to_bone := sk.get_bone_global_rest(bi).affine_inverse()
		for n in root.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			var am := mi.mesh as ArrayMesh
			if mi.skin == null or am == null:
				continue
			for s in range(am.get_surface_count()):
				var mat := am.surface_get_material(s)
				if mat == null or mat.resource_name in [HAIR_SURFACE, EYE_MATERIAL]:
					continue
				for v in am.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					var q: Vector3 = to_bone * (mi.transform * v)
					if q.y > 0.12 or q.y < -0.3:
						continue
					var r := Vector2(q.x, q.z).length()
					if r > 0.25:
						continue
					var k := Vector2i(int(floor(q.y / NECK_ROW)), int(fposmod(atan2(q.x, q.z), TAU) / TAU * NECK_AZ) % NECK_AZ)
					out[k] = maxf(out.get(k, -1.0), r)
	root.free()
	return out


## The skull of glb's body at rest, as radii from SKULL_MID (SKULL_POLAR rows of SKULL_AZ),
## measured on its scalp (the hair region's points its bone carries alone); empty when it has
## none. Cells the scalp does not reach take their neighbours' radius. Once per body.
static func _skull_outline(glb: String, bone: String) -> PackedFloat32Array:
	var key := glb + ":" + bone
	if _skull_radii.has(key):
		return _skull_radii[key]
	var r := PackedFloat32Array()
	_skull_radii[key] = r
	if not ResourceLoader.exists(glb):
		return r
	var root: Node = (load(glb) as PackedScene).instantiate()
	var sks := root.find_children("*", "Skeleton3D", true, false)
	var sk: Skeleton3D = sks[0] if not sks.is_empty() else null
	var bi := sk.find_bone(bone) if sk != null else -1
	if bi < 0:
		root.free()
		return r
	var to_bone := sk.get_bone_global_rest(bi).affine_inverse()
	var mid := SKULL_MID + (Vector3.ZERO if glb == HAIR_FIT_GLB else _face_shift(bone))
	r.resize(SKULL_AZ * SKULL_POLAR)
	r.fill(-1.0)
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var am := mi.mesh as ArrayMesh
		if mi.skin == null or am == null:
			continue
		for s in range(am.get_surface_count()):
			# The scalp only: the hair region (the body's painted crop) is where a style sits, and the
			# ears and face would read as skull. The MPFB scalp is drawn in by SCALP_LIFT (_skull).
			var mat := am.surface_get_material(s)
			if mat == null or mat.resource_name != HAIR_SURFACE:
				continue
			var lifted := _scalp_lift(glb)
			var a := am.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bones = a[Mesh.ARRAY_BONES]
			var ws = a[Mesh.ARRAY_WEIGHTS]
			if bones == null or ws == null or vs.is_empty():
				continue
			var per: int = (bones as PackedInt32Array).size() / vs.size()
			for i in range(vs.size()):
				var w := 0.0
				for j in range(per):
					if bones[i * per + j] == bi:
						w += ws[i * per + j]
				if w < 0.95:
					continue
				var q: Vector3 = to_bone * (mi.transform * vs[i]) - mid
				var k := _skull_cell(q.normalized())
				if k >= 0:
					r[k] = maxf(r[k], q.length() - lifted)
	root.free()
	# Cells no point fell in take their neighbours' radius; then one pass of smoothing.
	for _pass in range(SKULL_AZ):
		var empty := 0
		var fill := r.duplicate()
		for k in range(r.size()):
			if r[k] >= 0.0:
				continue
			var sum := 0.0
			var cnt := 0
			for nk in _skull_round(k):
				if r[nk] >= 0.0:
					sum += r[nk]
					cnt += 1
			if cnt > 0:
				fill[k] = sum / cnt
			else:
				empty += 1
		r = fill
		if empty == 0:
			break
	var smooth := r.duplicate()
	for k in range(r.size()):
		var sum := r[k] * 2.0
		var nb := _skull_round(k)
		for nk in nb:
			sum += r[nk]
		smooth[k] = sum / (nb.size() + 2.0)
	_skull_radii[key] = smooth
	return smooth


## The cell of direction d (from SKULL_MID, in the head bone's space; +y up, +z forward).
static func _skull_cell(d: Vector3) -> int:
	var polar := rad_to_deg(acos(clampf(d.y, -1.0, 1.0)))
	var row := mini(int(polar / SKULL_LOW_DEG * SKULL_POLAR), SKULL_POLAR - 1)
	var az := fposmod(atan2(d.x, d.z), TAU) / TAU
	return row * SKULL_AZ + mini(int(az * SKULL_AZ), SKULL_AZ - 1)


## The cells round cell k: the same row either side (wrapping) and the rows above and below.
static func _skull_round(k: int) -> Array:
	var row := k / SKULL_AZ
	var col := k % SKULL_AZ
	var out := [row * SKULL_AZ + (col + 1) % SKULL_AZ, row * SKULL_AZ + (col + SKULL_AZ - 1) % SKULL_AZ]
	if row > 0:
		out.append((row - 1) * SKULL_AZ + col)
	if row < SKULL_POLAR - 1:
		out.append((row + 1) * SKULL_AZ + col)
	return out


## The skull's radius in direction d, read bilinearly between cells.
static func _skull_at(r: PackedFloat32Array, d: Vector3) -> float:
	var polar := rad_to_deg(acos(clampf(d.y, -1.0, 1.0)))
	var y := clampf(polar / SKULL_LOW_DEG * SKULL_POLAR - 0.5, 0.0, SKULL_POLAR - 1.0)
	var x := fposmod(atan2(d.x, d.z), TAU) / TAU * SKULL_AZ - 0.5
	var r0 := int(floor(y))
	var r1 := mini(r0 + 1, SKULL_POLAR - 1)
	var c0 := posmod(int(floor(x)), SKULL_AZ)
	var c1 := (c0 + 1) % SKULL_AZ
	var fy: float = y - floor(y)
	var fx: float = x - floor(x)
	var top := lerpf(r[r0 * SKULL_AZ + c0], r[r0 * SKULL_AZ + c1], fx)
	var low := lerpf(r[r1 * SKULL_AZ + c0], r[r1 * SKULL_AZ + c1], fx)
	return lerpf(top, low, fy)


## How far the pipeline pushed the scalp out for the old painted crop (ard_body.OFFSET["hair"],
## metres). Every style now sits on his skull as hair_lib fitted it, so the lift comes off.
const SCALP_LIFT := 0.010
## The MetaHuman footballer's hair region stands off his skull the same way, by a little less
## (8.5 mm at the front of the hairline, measured on player_mh.glb's middle line).
const SCALP_LIFT_MH := 0.0085


## How far glb's body has its hair region lifted off the skull.
static func _scalp_lift(glb: String) -> float:
	return SCALP_LIFT if glb == HAIR_FIT_GLB else SCALP_LIFT_MH
## The body's hair region, a surface of its own in the GLB (ard_body.REGIONS).
const HAIR_SURFACE := "ARD_hair"
static var _skulls := {}


## On the MetaHuman, how far forward each point of his scalp faces, into the hair region's spare
## UV2.y (oval3d_player.gdshader, scalp 3 and 4): the forward part of its direction from the
## skull's middle, 1 straight out of his forehead, 0 over his crown and ears, -1 at the back. The
## shader puts each mode's hairline on it: under a style (3) his skin shows up to where the
## style's own hairline sits, a clippered cut (4) starts where hair grows.
## every_vertex false: only the corners that carry some of the hair region (UV2.x), as the face's
## along the scalp's edge do; the rest keep the kit's own UV2.y.
static func _mark_behind_hairline(a: Array, every_vertex := true) -> void:
	var rest := _head_rest(player_glb)
	if rest == Transform3D():
		return
	var to_head := rest.affine_inverse()
	var mid := SKULL_MID + _face_shift("head")
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	if u2.size() != vs.size():
		return
	for i in range(vs.size()):
		if every_vertex or u2[i].x > 0.0:
			u2[i].y = (to_head * vs[i] - mid).normalized().z
	a[Mesh.ARRAY_TEX_UV2] = u2


## The head bone's rest in glb's body (its skeleton's space); identity when it has none.
static func _head_rest(glb: String) -> Transform3D:
	var key := "rest:" + glb
	if not _skull_radii.has(key):
		var t := Transform3D()
		if ResourceLoader.exists(glb):
			var root: Node = (load(glb) as PackedScene).instantiate()
			var sks := root.find_children("*", "Skeleton3D", true, false)
			if not sks.is_empty() and (sks[0] as Skeleton3D).find_bone("head") >= 0:
				var sk := sks[0] as Skeleton3D
				t = sk.get_bone_global_rest(sk.find_bone("head"))
			root.free()
		_skull_radii[key] = t
	return _skull_radii[key]


## The body mesh with the scalp back on his skull: every vertex at a hair-region corner (the
## pipeline lifted exactly those, in every surface they share) drawn in by SCALP_LIFT, and the
## normals round it recomputed, welded across surfaces, so the old ledge's light goes with it.
## Once per mesh; every player shares the copy.
static func _skull(m: Mesh) -> Mesh:
	if _skulls.has(m):
		return _skulls[m]
	var lifted := _scalp_lift(player_glb)
	var am := m as ArrayMesh
	var hair := -1
	if am != null:
		for s in range(am.get_surface_count()):
			var mat := am.surface_get_material(s)
			if mat != null and mat.resource_name == HAIR_SURFACE:
				hair = s
	if hair < 0:
		_skulls[m] = m
		return m
	var surfs := []
	for s in range(am.get_surface_count()):
		surfs.append(am.surface_get_arrays(s))
	if player_glb != HAIR_FIT_GLB:
		# The face's corners along the scalp's edge too: left with the kit's UV2.y, they drew a
		# dotted line of clippered hair round a buzz cut's hairline.
		for s in range(surfs.size()):
			_mark_behind_hairline(surfs[s], s == hair)
	var key := func(v: Vector3) -> Vector3i:
		return Vector3i((v * 1e5).round())
	# The lift's direction per corner: the normal of the hair region's own faces round it. They
	# all moved out together, so they lie parallel to the skull; the stored normals were baked
	# after the lift and tip up along the old ledge.
	var lift := {}
	var hv: PackedVector3Array = surfs[hair][Mesh.ARRAY_VERTEX]
	var hi: PackedInt32Array = surfs[hair][Mesh.ARRAY_INDEX]
	for f in range(0, hi.size(), 3):
		var fn := _face_normal(hv[hi[f]], hv[hi[f + 1]], hv[hi[f + 2]])
		for c in range(3):
			var k: Vector3i = key.call(hv[hi[f + c]])
			lift[k] = lift.get(k, Vector3.ZERO) + fn
	for k in lift:
		lift[k] = (lift[k] as Vector3).normalized()
	# Draw them in, and note every corner of a face that touches one: its normal changes.
	var keys := []
	var near := {}
	for a in surfs:
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var k := []
		k.resize(vs.size())
		for i in range(vs.size()):
			k[i] = key.call(vs[i])
			if lift.has(k[i]):
				vs[i] -= lift[k[i]] * lifted
		a[Mesh.ARRAY_VERTEX] = vs
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for f in range(0, idx.size(), 3):
			if lift.has(k[idx[f]]) or lift.has(k[idx[f + 1]]) or lift.has(k[idx[f + 2]]):
				for c in range(3):
					near[k[idx[f + c]]] = Vector3.ZERO
		keys.append(k)
	# Area-weighted face normals, summed per corner across all surfaces.
	for s in range(surfs.size()):
		var vs: PackedVector3Array = surfs[s][Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = surfs[s][Mesh.ARRAY_INDEX]
		var k: Array = keys[s]
		for f in range(0, idx.size(), 3):
			var c0: Vector3i = k[idx[f]]
			var c1: Vector3i = k[idx[f + 1]]
			var c2: Vector3i = k[idx[f + 2]]
			if not (near.has(c0) or near.has(c1) or near.has(c2)):
				continue
			var fn := _face_normal(vs[idx[f]], vs[idx[f + 1]], vs[idx[f + 2]])
			for c in [c0, c1, c2]:
				if near.has(c):
					near[c] += fn
	var out := ArrayMesh.new()
	# The builds' and faces' morph targets come across, their scalp drawn in by the same lift.
	out.blend_shape_mode = am.blend_shape_mode
	for b in range(am.get_blend_shape_count()):
		out.add_blend_shape(am.get_blend_shape_name(b))
	for s in range(surfs.size()):
		var a: Array = surfs[s]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var k: Array = keys[s]
		for i in range(ns.size()):
			var n: Vector3 = near.get(k[i], Vector3.ZERO)
			if n.length_squared() > 0.0:
				ns[i] = n.normalized()
		a[Mesh.ARRAY_NORMAL] = ns
		var shapes := am.surface_get_blend_shape_arrays(s)
		_each_set(shapes, func(set_i: int) -> void:
			var sh: Array = shapes[set_i]
			var bv: PackedVector3Array = (sh as Array)[Mesh.ARRAY_VERTEX]
			for i in range(bv.size()):
				if lift.has(k[i]):
					bv[i] -= lift[k[i]] * lifted
			(sh as Array)[Mesh.ARRAY_VERTEX] = bv
		)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, shapes, {}, _custom_format(am, s))
		out.surface_set_material(s, am.surface_get_material(s))
		out.surface_set_name(s, am.surface_get_name(s))
	_skulls[m] = out
	return out


## The guernsey's and shorts' surfaces in the GLB (ard_body.REGIONS).
const GUERNSEY_SURFACE := "ARD_guernsey"
## The shorts' surface name in the GLB.
const SHORTS_SURFACE := "ARD_shorts"
## The skin's surface name in the GLB.
const SKIN_SURFACE := "ARD_skin"
## How far onto the skin, round the neck and armholes, the guernsey may be painted (metres).
const SKIN_REACH := 0.03
## How near the guernsey's nearest corner that skin must be (metres).
const SKIN_GAP := 0.02
## And how far off the guernsey's surface, along its normal (metres).
const SKIN_OFF := 0.004
## CUSTOM1 and CUSTOM2 as four floats each (oval3d_player.gdshader: kit_edge, kit_fore, kit_g).
## CUSTOM0 stays the mesh's own: the MetaHuman skin coordinates.
const EDGE_FORMAT := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) 		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
## The CUSTOM1 and CUSTOM2 format bits, cleared before EDGE_FORMAT is set.
const EDGE_MASK := (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) 		| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
## The distance written for "far from any edge" (m).
const FAR := 1.0
## CUSTOM1.w on the skin round the neck and armholes (1 the guernsey, 0.5 the shorts).
const SKIN := 0.3
## Skin round the armholes is drawn as if a little further from the camera (oval3d_player.gdshader, TUCK_M), so a
## moving shoulder never shows through the guernsey lying on it: added to SKIN, TUCK all under the cloth, nothing from
## TUCK_REACH metres out along the arm.
const TUCK := 0.09
const TUCK_REACH := 0.035
## A skin point's UV.x below this: under the cloth (tools/kits/guernsey3d/armhole.py).
const TUCKED := -3.0
static var _edged := {}


## The guernsey's depth-middle (halfway between its front and back) every centimetre up the body,
## from its corners within 2 cm of that height: the line between the front and back pictures
## (the guernsey's build splits its picture coordinates on the same line). [0] is the lowest height.
static func _depth_middle(gv: PackedVector3Array) -> PackedFloat32Array:
	var lo := INF
	var hi := -INF
	for q in gv:
		lo = minf(lo, q.y)
		hi = maxf(hi, q.y)
	var n := int(ceil((hi - lo) / 0.01)) + 1
	var zmin := PackedFloat32Array()
	var zmax := PackedFloat32Array()
	zmin.resize(n)
	zmax.resize(n)
	zmin.fill(INF)
	zmax.fill(-INF)
	for q in gv:
		var r := int(round((q.y - lo) / 0.01))
		for k in range(maxi(0, r - 2), mini(n, r + 3)):
			zmin[k] = minf(zmin[k], q.z)
			zmax[k] = maxf(zmax[k], q.z)
	var out := PackedFloat32Array([lo])
	for k in range(n):
		out.append((zmin[k] + zmax[k]) * 0.5 if zmax[k] >= zmin[k] else 0.0)
	return out


## The guernsey's depth-middle at height y, eased between the centimetre rows of mid (_depth_middle).
static func _middle_at(mid: PackedFloat32Array, y: float) -> float:
	var f := clampf((y - mid[0]) / 0.01, 0.0, float(mid.size() - 2))
	var k := mini(int(f), mid.size() - 3)
	return lerpf(mid[k + 1], mid[k + 2], f - float(k))


## Where the guernsey is widest, metres of depth by centimetre rows (as _depth_middle), up to height top and level above it.
## Its pattern lies flat across him front and back, so that is the one line at the side where the two pictures meet:
## switched anywhere else, a strip of cloth wears the same part of a picture twice and a stripe crossing it kinks.
static func _widest(gv: PackedVector3Array, guv: PackedVector2Array, top: float) -> PackedFloat32Array:
	var lo := INF
	for q in gv:
		lo = minf(lo, q.y)
	var n := int(ceil((top - lo) / 0.01)) + 1
	var far := PackedFloat32Array()
	far.resize(n)
	for i in range(gv.size()):
		var r := int(round((gv[i].y - lo) / 0.01))
		for k in range(maxi(0, r - 2), mini(n, r + 3)):
			far[k] = maxf(far[k], absf(guv[i].x - 0.5))
	var sum := PackedFloat32Array()
	var count := PackedFloat32Array()
	sum.resize(n)
	count.resize(n)
	for i in range(gv.size()):
		var r := int(round((gv[i].y - lo) / 0.01))
		for k in range(maxi(0, r - 2), mini(n, r + 3)):
			if absf(guv[i].x - 0.5) > far[k] - 0.003:
				sum[k] += gv[i].z
				count[k] += 1.0
	var out := PackedFloat32Array([lo])
	for k in range(n):
		out.append(sum[k] / count[k] if count[k] > 0.0 else 0.0)
	out.append(out[n])
	return out


## Rows eased over a few centimetres of height.
static func _eased(rows: PackedFloat32Array) -> PackedFloat32Array:
	for _pass in range(6):
		var was := rows.duplicate()
		for k in range(2, rows.size() - 1):
			rows[k] = (was[k - 1] + 2.0 * was[k] + was[k + 1]) * 0.25
	return rows


## How far from an edge's own line a binding can reach (the widest is 3 cm, Canberra's collar).
const BIND_REACH := 0.045
## The distance from the seam below the armholes, shrunk so that oval3d_player.gdshader's SEAM_M (1.5 cm) spans 10 cm there.
const SEAM_WIDE := 0.15


## The mesh with distances in CUSTOM1 on the guernsey, the shorts and the skin round the neck
## and armholes, so the shader draws the guernsey's edges as clean curves and the bindings a true
## width inside them. The guernsey was cut from the body along whole triangles, so its open edges
## are staircases (notches up to 0.8 cm) and the skin fills the notches. The armholes are re-cut in
## the model itself along one smooth line each (tools/oval3d/recut_armholes.py), so the skin round
## them stays skin. The neck edge is drawn along its loop smoothed (Taubin, which keeps its size),
## set just outside the farthest notch, and the skin inside that line wears the guernsey. The hem is drawn as one level
## line round the body, as a guernsey's hem is. The lowest loop is the hem, the
## one nearest the middle the neck, the other two the armholes.
## x: metres inside the neck's drawn edge (negative outside it); y: the same for the nearer
## armhole; z: metres above the hem line, which runs level all round at the height of the mesh
## hem's highest point (the mesh's hem dips in a V in front and rises in an M behind); w: 1 on the
## guernsey, 0.5 on the shorts, SKIN on the skin (outside SKIN_REACH of the neck and armholes,
## x and y are -SKIN_REACH: a small number, so the edge's smoothing stays a pixel wide). CUSTOM2: x metres in front of the body's middle; z on the guernsey the same from the
## seam, so a triangle over it knows which side it is on; yzw on that skin, the nearest guernsey corner's pattern coordinates. Once
## per mesh; every player shares the copy.
static func _kit_edges(m: Mesh) -> Mesh:
	if _edged.has(m):
		return _edged[m]
	var am := m as ArrayMesh
	var gs := -1
	var ss := -1
	var ks := -1
	if am != null:
		for s in range(am.get_surface_count()):
			var mat := am.surface_get_material(s)
			var nm := mat.resource_name if mat != null else ""
			if nm == GUERNSEY_SURFACE:
				gs = s
			elif nm == SHORTS_SURFACE:
				ss = s
			elif nm == SKIN_SURFACE:
				ks = s
	if gs < 0:
		_edged[m] = m
		return m
	var ga := am.surface_get_arrays(gs)
	var gv: PackedVector3Array = ga[Mesh.ARRAY_VERTEX]
	var gi: PackedInt32Array = ga[Mesh.ARRAY_INDEX]
	# Weld the corners (the seams split them); an edge with one face is an open edge.
	var weld := {}
	var pts := PackedVector3Array()
	var wid := PackedInt32Array()
	wid.resize(gv.size())
	for i in range(gv.size()):
		var k := Vector3i((gv[i] * 1e5).round())
		if not weld.has(k):
			weld[k] = pts.size()
			pts.append(gv[i])
		wid[i] = weld[k]
	var faces := {}
	for f in range(0, gi.size(), 3):
		for c in range(3):
			var a := wid[gi[f + c]]
			var b := wid[gi[f + (c + 1) % 3]]
			var e := Vector2i(mini(a, b), maxi(a, b))
			faces[e] = int(faces.get(e, 0)) + 1
	var nbr := {}
	for e: Vector2i in faces:
		if faces[e] == 1:
			if not nbr.has(e.x):
				nbr[e.x] = []
			if not nbr.has(e.y):
				nbr[e.y] = []
			nbr[e.x].append(e.y)
			nbr[e.y].append(e.x)
	# Each open edge in order round its loop.
	var loops := []
	var seen := {}
	for v0 in nbr:
		if seen.has(v0):
			continue
		var ids := PackedInt32Array([v0])
		seen[v0] = true
		var cur: int = v0
		while true:
			var next := -1
			for u in nbr[cur]:
				if not seen.has(u):
					next = u
					break
			if next < 0:
				break
			seen[next] = true
			ids.append(next)
			cur = next
		if ids.size() >= 8:
			loops.append(_edge_loop(ids, pts))
	if loops.size() < 4:
		_edged[m] = m
		return m
	loops.sort_custom(func(a, b): return a["mid"].y < b["mid"].y)
	var hem: Dictionary = loops[0]
	var rest := loops.slice(1)
	rest.sort_custom(func(a, b): return absf(a["mid"].x) < absf(b["mid"].x))
	# The neck drawn again with its shoulder corners rounded (_edge_loop's round_sides).
	var neck: Dictionary = _edge_loop(rest[0]["ids"], pts, true)
	var arms := rest.slice(1)
	var level := -INF
	var hem_top := -INF
	for q in hem["raw"]:
		hem_top = maxf(hem_top, q.y)
		level = maxf(level, q.y)
	var low := INF
	for l in rest:
		for q in l["raw"]:
			low = minf(low, q.y)
	# The cloth under the drawn hem is worn as shorts: its moulded folds are smoothed away.
	var gbs := am.surface_get_blend_shape_arrays(gs)
	_smooth_hem(ga, gbs, gi, wid, pts.size(), faces, level)
	# The guernsey hangs as cloth: it spans the body's hollows instead of following every muscle.
	# The shorts as cloth too: the front spans the groin from thigh to thigh.
	var sa := am.surface_get_arrays(ss) if ss >= 0 else []
	var sbs := am.surface_get_blend_shape_arrays(ss) if ss >= 0 else []
	var shorts_sets := []
	if ss >= 0:
		_flat_front(sa, sbs)
		shorts_sets = [sa[Mesh.ARRAY_VERTEX]]
		for sb in sbs:
			shorts_sets.append(sb[Mesh.ARRAY_VERTEX])
	var flat := gv.duplicate()
	_drape(ga, gbs, gi, wid, pts.size(), faces, low - 0.03, shorts_sets)
	gv = ga[Mesh.ARRAY_VERTEX]
	# The guernsey's pattern coordinates (as the shader reads them) near its neck and armholes,
	# lent to the skin there so the skin can wear the guernsey up to the drawn edge.
	var guv: PackedVector2Array = ga[Mesh.ARRAY_TEX_UV]
	var guv2: PackedVector2Array = ga[Mesh.ARRAY_TEX_UV2]
	var gn: PackedVector3Array = ga[Mesh.ARRAY_NORMAL]
	var lend := []
	for i in range(gv.size()):
		if gv[i].y > low - 0.06 and _inside(gv[i], neck).y < SKIN_REACH + 0.02:
			lend.append(i)
	# The guernsey's own cut edge round the armholes (not the hem): the shader fades the cloth to the
	# skin over the last pixel before it, measured on the mesh itself (CUSTOM2.y: 0 on it, 1 off it).
	# Not round the neck: the skin in the neck's notches wears the guernsey up to the drawn line, so a
	# fade there drew pale triangles and a pale hairline inside the collar (2026-12-01).
	var cut := {}
	for v in nbr:
		if pts[v].y > low - 0.01 and _nearest_arm(pts[v], arms).y < _inside(pts[v], neck).y:
			cut[v] = true
	# Eased over a few centimetres of height, so the line between the front and back pictures runs clean over the shoulder.
	# Off the cloth as it was cut, before it hung: the cut's own corners say front or back by that line, and hanging
	# moves the cloth up to 2 cm, which drew a thin black line down the Giants' orange side.
	var mid := _eased(_depth_middle(flat))
	var wide := _eased(_widest(flat, guv, low))
	# The skin's own pattern coordinates mark the skin the club's cut carries on under the cloth (armhole.py).
	var tucked: PackedVector2Array = am.surface_get_arrays(ks)[Mesh.ARRAY_TEX_UV] if ks >= 0 else PackedVector2Array()
	var rimmed := false
	for t in tucked:
		rimmed = rimmed or t.x < TUCKED
	# Skin away from the neck's line. Its armhole distance stays FAR, as beside the line: a drop from FAR within one
	# triangle made the drawn edge metres wide there, and it drew as thin lines of the guernsey's colour on the neck.
	var off_skin := Vector4(-SKIN_REACH, FAR, FAR, SKIN)
	# The points from i0 to i1 (_in_blocks measures a surface in blocks side by side).
	var measure := func(vs: PackedVector3Array, kind: float, i0: int, i1: int) -> Array:
		var out := PackedFloat32Array()
		out.resize(vs.size() * 4)
		var more := PackedFloat32Array()
		more.resize(vs.size() * 4)
		for i in range(i0, i1):
			var p := vs[i]
			# The guernsey's distances stop at the bindings' reach: a jump to FAR made a band's edge metres wide
			# there, and it drew as a dotted line of the binding's colour over the shoulder or the chest.
			var e := Vector4(BIND_REACH, BIND_REACH, FAR, kind) if kind == 1.0 else Vector4(FAR, FAR, FAR, kind)
			more[i * 4] = flat[i].z - _middle_at(mid, flat[i].y) if kind == 1.0 else p.z - _middle_at(mid, p.y)
			if kind == 1.0:
				more[i * 4 + 1] = 0.0 if cut.has(wid[i]) else 1.0
				# Below the armholes the pictures meet where he is widest, for a hand's width either way (the shader's
				# SEAM_M, shrunk); over the shoulder at his depth's middle, right beside it.
				var up := smoothstep(low, low + 0.06, flat[i].y)
				more[i * 4 + 2] = lerpf((flat[i].z - _middle_at(wide, flat[i].y)) * SEAM_WIDE, more[i * 4], up)
			if kind != 0.5 and p.y > low - 0.06:
				var n := _inside(p, neck)
				var r := _nearest_arm(p, arms)
				if kind == 1.0:
					# The bindings are a few centimetres at most: only the top of the guernsey is measured.
					# Only near its own edge: a point 15 cm from the neck, down the back by the armhole,
					# has a neck point nearest whose way in runs away from it and read as outside the
					# neck, so the collar drew a patch over the shoulder blade (2026-11-22, the clash
					# collars); the same down the side seam below the armpit.
					if n.y < BIND_REACH:
						e.x = minf(_off_line(p, neck) + float(neck["out"]), BIND_REACH)
					if r.y < BIND_REACH:
						e.y = minf(minf(_off_line(p, arms[0]) + float(arms[0]["out"]), _off_line(p, arms[1]) + float(arms[1]["out"])), BIND_REACH)
				elif n.y < SKIN_REACH:
					# Round the armholes the model's own edge is the line (re-cut smooth in the
					# model): skin there stays skin, and only the neck's line counts.
					e.x = n.x + float(neck["out"])
					e.y = FAR
					var bi := -1
					var bd := INF
					for j in lend:
						var d := p.distance_squared_to(gv[j])
						if d < bd:
							bd = d
							bi = j
					if bi >= 0:
						more[i * 4 + 1] = guv[bi].x
						more[i * 4 + 2] = 1.0 - guv[bi].y
						more[i * 4 + 3] = 1.0 - guv2[bi].y
					# Skin in a notch lies on or just under the guernsey's surface; skin across a gap from
					# it, or standing out from it (the inner arm, which hangs beside the armpit), never
					# wears it. Outside the line it wears nothing anyway, and keeps its true distance.
					if e.x > 0.0 and (bd > SKIN_GAP * SKIN_GAP or (bi >= 0 and (p - gv[bi]).dot(gn[bi]) > SKIN_OFF)):
						e = off_skin
				else:
					e = off_skin
			elif kind == SKIN:
				e = off_skin
			var under := kind == SKIN and tucked.size() > i and tucked[i].x < TUCKED
			if kind == SKIN and p.y > low - 0.06:
				var t := _nearest_arm(p, arms)
				e.w += TUCK * (lerpf(0.5, 1.0, smoothstep(0.0, 0.02, t.y)) if under
						else 0.5 * (1.0 - smoothstep(0.0, TUCK_REACH, t.y)))
			elif under:
				# Down over the ribs too: far off, skin and cloth are simplified each on its own, and a patch of his
				# side came through the front of the Suns' guernsey (23 Dec 2026).
				e.w += TUCK
			if kind != SKIN and p.y < hem_top + 0.06:
				e.z = p.y - level
			out[i * 4] = e.x
			out[i * 4 + 1] = e.y
			out[i * 4 + 2] = e.z
			out[i * 4 + 3] = e.w
		return [out.slice(i0 * 4, i1 * 4), more.slice(i0 * 4, i1 * 4)]
	var out := ArrayMesh.new()
	out.blend_shape_mode = am.blend_shape_mode
	for b in range(am.get_blend_shape_count()):
		out.add_blend_shape(am.get_blend_shape_name(b))
	for s in range(am.get_surface_count()):
		var a := ga if s == gs else (sa if s == ss else am.surface_get_arrays(s))
		var bsa := gbs if s == gs else (sbs if s == ss else am.surface_get_blend_shape_arrays(s))
		var flags := _custom_format(am, s)
		if s == gs:
			a[Mesh.ARRAY_VERTEX] = gv
		if s == gs or s == ss or s == ks:
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var both: Array = _in_blocks(measure, vs, 1.0 if s == gs else (0.5 if s == ss else SKIN))
			a[Mesh.ARRAY_CUSTOM1] = both[0]
			a[Mesh.ARRAY_CUSTOM2] = both[1]
			flags = (flags & ~EDGE_MASK) | EDGE_FORMAT
			if s == gs:
				_line(a, bsa, arms, low, rimmed)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, bsa, {}, flags)
		out.surface_set_material(s, am.surface_get_material(s))
		out.surface_set_name(s, am.surface_get_name(s))
	_edged[m] = out
	return out


## How far in from the armholes the guernsey has an inside (m): seen through the back of the armhole, arms up for a mark.
const LINING := 0.24
## CUSTOM1.w on that inside: the shader draws it as if further from the camera than the skin round the armholes, which it
## moves back too (TUCK). Left where it was, it drew over the shoulder: a dark hole on top of it, arms up.
const LINED := 1.2
## The same on the cut's rim. Its own number: far off, the inside is simplified as a sheet of its own (_levels).
const RIMMED := 1.15

## The guernsey is one layer of cloth, drawn from outside only, so under a raised arm the far side of the armhole
## was missing. Near the armholes its faces are drawn again from inside (a: the guernsey's arrays, bsa: its morphs').
## rimmed: the cut has a rim (the faces along its edge, the cloth's thickness: armhole.py). It is moved back too (RIMMED), on
## corners of its own: left where it was, the far side's rim drew through a hanging arm, a dark tick in front of it.
static func _line(a: Array, bsa: Array, arms: Array, low: float, rimmed: bool) -> void:
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var count := vs.size()
	var near := PackedByteArray()
	near.resize(count)
	for i in range(count):
		near[i] = 1 if vs[i].y > low - LINING and _nearest_arm(vs[i], arms).y < LINING else 0
	# CUSTOM2.y is 0 on the cut edge's own corners.
	var edge: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM2]
	var copy := {}
	var rim := {}
	var from := PackedInt32Array()
	var mark := PackedFloat32Array()
	var more := PackedInt32Array()
	for f in range(0, idx.size(), 3):
		if near[idx[f]] + near[idx[f + 1]] + near[idx[f + 2]] < 3:
			continue
		for c: int in [0, 2, 1]:
			var i := idx[f + c]
			if not copy.has(i):
				copy[i] = count + from.size()
				from.append(i)
				mark.append(LINED)
			more.append(copy[i])
		if not rimmed or minf(edge[idx[f] * 4 + 1], minf(edge[idx[f + 1] * 4 + 1], edge[idx[f + 2] * 4 + 1])) > 0.0:
			continue
		for c in range(3):
			var i := idx[f + c]
			if not rim.has(i):
				rim[i] = count + from.size()
				from.append(i)
				mark.append(RIMMED)
			idx[f + c] = rim[i]
	idx.append_array(more)
	a[Mesh.ARRAY_INDEX] = idx
	var sets := [a]
	sets.append_array(bsa)
	for one: Array in sets:
		for ch in range(one.size()):
			if one[ch] == null or ch == Mesh.ARRAY_INDEX:
				continue
			var arr: Variant = one[ch]
			var n: int = arr.size() / count
			if n == 0:
				continue
			for k in range(from.size()):
				for q in range(n):
					arr.append(mark[k] if ch == Mesh.ARRAY_CUSTOM1 and q == 3 else arr[from[k] * n + q])
			one[ch] = arr


## Taubin passes that ease the knit's surface once it hangs.
const DRAPE_SMOOTH := 30
## The chest band the guernsey falls from: DRAPE_CHEST under the guernsey's top (the armpits) to
## DRAPE_ABOVE over it.
const DRAPE_CHEST := 0.12
## How far over the guernsey's top the chest band reaches (m).
const DRAPE_ABOVE := 0.10
## How far the hem stands outside the shorts it covers.
const DRAPE_OVER := 0.005
## Passes of easing over the strip that rests on the shorts, after it is pushed outside them.
const DRAPE_HEM_SMOOTH := 20
## How far in the cloth above the shorts may settle as it is smoothed (m).
const DRAPE_GIVE := 0.002
## The most passes that ease out faces the hang turned over (it stops at none).
const DRAPE_UNTURN := 24

## The guernsey hangs from the chest and the shoulder blades (2026-11-22: the white of Sydney's
## guernsey showed a lumpy pot belly). The club cuts (tools/kits/guernsey3d/recut5.py) smooth the
## cloth below the chest, but in doing so push its front up to 2 cm out past the body at the belly
## (measured at the centre line: the cut's chest 15.6 cm in front of the body's middle, its belly
## 17.3 cm, the body's own belly 15.5 cm), so a white guernsey showed a pot belly. A worn guernsey
## falls from the chest: below the chest band (DRAPE_CHEST under the armpits) no part of its front
## stands further forward than the chest in the same 2 cm column, and no part of its back further
## back than the shoulder blades; down through the hem strip, which the shader paints as shorts, it
## still stays DRAPE_OVER outside the shorts under it. Then the knit is eased (Taubin, which keeps its
## size; the hem's own edge keeps its line), so the lumps of muscle under it go. Nothing moves at the
## neck and armholes (above top, eased in over 7 cm, where the skin wears the guernsey up to its
## drawn edge). The rest pose and every build morph hang from their own shape (shorts_sets: the
## shorts' points in the rest pose, then in each morph).
static func _drape(ga: Array, bsa: Array, gi: PackedInt32Array, wid: PackedInt32Array,
		count: int, faces: Dictionary, top: float, shorts_sets: Array) -> void:
	var gv: PackedVector3Array = ga[Mesh.ARRAY_VERTEX]
	var nbr := []
	nbr.resize(count)
	for i in range(count):
		nbr[i] = PackedInt32Array()
	for e: Vector2i in faces:
		nbr[e.x].append(e.y)
		nbr[e.y].append(e.x)
	var edge := {}
	for e: Vector2i in faces:
		if faces[e] == 1:
			edge[e.x] = true
			edge[e.y] = true
	var one := PackedInt32Array()
	one.resize(count)
	for i in range(gv.size()):
		one[wid[i]] = i
	# How far the cloth faces front or back at each corner, in the rest pose and so in every build: at the hips it runs
	# side-on, and pulled in depth there it slid over itself (dark flecks on the Suns' hips).
	var facing := PackedFloat32Array()
	facing.resize(count)
	var rest_ns: PackedVector3Array = ga[Mesh.ARRAY_NORMAL]
	for w in range(count):
		facing[w] = smoothstep(0.2, 0.6, absf(rest_ns[one[w]].z))
	# The faces the hang can move.
	var low_faces := PackedInt32Array()
	for f in range(0, gi.size(), 3):
		if minf(gv[gi[f]].y, minf(gv[gi[f + 1]].y, gv[gi[f + 2]].y)) < top:
			low_faces.append(f)
	# Each corner's neighbours in one list (nb_at[w] to nb_at[w + 1]), in nbr's order.
	var nb_at := PackedInt32Array([0])
	var nb := PackedInt32Array()
	for w in range(count):
		nb.append_array(nbr[w])
		nb_at.append(nb.size())
	var sets := [ga]
	sets.append_array(bsa)
	_each_set(sets, func(set_i: int) -> void:
		var arrs: Array = sets[set_i]
		var vs: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var p := PackedVector3Array()
		p.resize(count)
		var wt := PackedFloat32Array()
		wt.resize(count)
		var lo := INF
		var hi := -INF
		var xlo := INF
		for w in range(count):
			p[w] = vs[one[w]]
			lo = minf(lo, p[w].y)
			hi = maxf(hi, p[w].y)
			xlo = minf(xlo, p[w].x)
			wt[w] = smoothstep(top, top - 0.07, p[w].y)
		# The cloth before it hung.
		var flat := p.duplicate()
		# One middle for the whole guernsey, the chest's (a belly that stands out would move a
		# level's own middle forward with it).
		var mid := _depth_middle(p)
		var m0 := 0.0
		for j in range(11):
			m0 += _middle_at(mid, top - 0.05 + 0.01 * j) / 11.0
		# Front and back, per 2 cm column: the furthest the chest (and shoulder blades) stand out,
		# from DRAPE_CHEST under the guernsey's top to DRAPE_ABOVE over it.
		var nx := int(ceil(-2.0 * xlo / 0.02)) + 2
		var capf := PackedFloat32Array()
		capf.resize(nx)
		capf.fill(-INF)
		var capb := capf.duplicate()
		for w in range(count):
			if p[w].y > top + DRAPE_ABOVE or p[w].y < top - DRAPE_CHEST:
				continue
			var x := clampi(int((p[w].x - xlo) / 0.02), 0, nx - 1)
			var d := p[w].z - m0
			if d > 0.0:
				capf[x] = maxf(capf[x], d)
			else:
				capb[x] = maxf(capb[x], -d)
		# The shorts under the hem, per column and 1 cm level: the cloth stays DRAPE_OVER outside them.
		var nl := int(ceil((hi - lo) / 0.01)) + 1
		var flf := PackedFloat32Array()
		flf.resize(nl * nx)
		flf.fill(-INF)
		var flb := flf.duplicate()
		var si := set_i
		if si >= 0 and si < shorts_sets.size():
			for q: Vector3 in shorts_sets[si]:
				if q.y < lo or q.y > hi:
					continue
				var k := clampi(int((q.y - lo) / 0.01), 0, nl - 1)
				var x := clampi(int((q.x - xlo) / 0.02), 0, nx - 1)
				var d := q.z - m0
				if d > 0.0:
					flf[k * nx + x] = maxf(flf[k * nx + x], d + DRAPE_OVER)
				else:
					flb[k * nx + x] = maxf(flb[k * nx + x], -d + DRAPE_OVER)
		flf = _ease_floor(flf, nx)
		flb = _ease_floor(flb, nx)
		var dz := PackedVector3Array()
		dz.resize(count)
		for w in range(count):
			if wt[w] <= 0.0 or p[w].y >= top - DRAPE_CHEST:
				continue
			var x := clampi(int((p[w].x - xlo) / 0.02), 0, nx - 1)
			var d := p[w].z - m0
			var out := absf(d)
			var cap: float = capf[x] if d > 0.0 else capb[x]
			var fl := _floor_at(flf if d > 0.0 else flb, nx, (p[w].x - xlo) / 0.02, (p[w].y - lo) / 0.01)
			var want := out
			if cap > 0.0:
				want = minf(want, cap)
			want = maxf(want, fl)
			if want != out:
				# Eased in over the 4 cm under the chest band, so the cloth leaves the chest smoothly.
				var e := smoothstep(top - DRAPE_CHEST, top - DRAPE_CHEST - 0.04, p[w].y)
				dz[w] = Vector3(0.0, 0.0, signf(d) * (want - out) * wt[w] * e * facing[w])
		# The pull eased across neighbours, so no crease shows where columns and levels meet.
		for it in range(8):
			var t := dz.duplicate()
			for w in range(count):
				if wt[w] <= 0.0 or nbr[w].is_empty():
					continue
				var avg := Vector3.ZERO
				for u in nbr[w]:
					avg += dz[u]
				t[w] = (dz[w] + avg / float(nbr[w].size())) * 0.5
			dz = t
		for w in range(count):
			p[w] += dz[w]
		# Then the knit's surface is eased: the lumps of muscle under it go (the hem's own edge
		# keeps its line).
		var eased := PackedInt32Array()
		for w in range(count):
			if not (wt[w] <= 0.0 or nbr[w].is_empty() or edge.has(w)):
				eased.append(w)
		for it in range(DRAPE_SMOOTH):
			for f in [0.5, -0.53]:
				var t := p.duplicate()
				for w in eased:
					var avg := Vector3.ZERO
					for j in range(nb_at[w], nb_at[w + 1]):
						avg += p[nb[j]]
					t[w] = p[w] + f * wt[w] * (avg / float(nb_at[w + 1] - nb_at[w]) - p[w])
				p = t
		# The easing pulls some hem points back inside the shorts (their waistband showed through the
		# hem in bumps): last of all, every point stays DRAPE_OVER outside the shorts anywhere within a
		# column and a level of it.
		var floor_at := {}
		for w in range(count):
			if wt[w] <= 0.0 or p[w].y >= top - DRAPE_CHEST:
				continue
			var d := p[w].z - m0
			var fl := _floor_at(flf if d > 0.0 else flb, nx, (p[w].x - xlo) / 0.02, (p[w].y - lo) / 0.01)
			if fl > absf(d):
				p[w].z = lerpf(p[w].z, m0 + signf(d) * fl, facing[w])
			# Above the shorts the cloth may only move out: it bridges the body's hollows (the groin's creases read as
			# two dark nicks low on the front).
			if facing[w] > 0.99:
				floor_at[w] = fl if fl > -INF else absf(p[w].z - m0) - DRAPE_GIVE
		# Pushed out point by point, the strip over the shorts crumpled (creases across the lower belly):
		# smoothed again, each pass held outside the shorts, it settles over them as one cloth.
		for it in range(DRAPE_HEM_SMOOTH):
			var t := p.duplicate()
			for w: int in floor_at:
				if edge.has(w) or nbr[w].is_empty():
					continue
				var avg := Vector3.ZERO
				for u in nbr[w]:
					avg += p[u]
				# depth only: sliding the points up or down would carry the pattern with them (wavy hoops)
				t[w].z = p[w].z + 0.5 * wt[w] * (avg.z / float(nbr[w].size()) - p[w].z)
				var d := t[w].z - m0
				if float(floor_at[w]) > absf(d):
					t[w].z = m0 + signf(d) * float(floor_at[w])
			p = t
		# A face the pull still turned over is eased flat: its corners move to the middle of their neighbours.
		for it in range(DRAPE_UNTURN):
			var turned := {}
			for f in low_faces:
				var a := wid[gi[f]]
				var b := wid[gi[f + 1]]
				var c := wid[gi[f + 2]]
				if (p[c] - p[a]).cross(p[b] - p[a]).dot((flat[c] - flat[a]).cross(flat[b] - flat[a])) < 0.0:
					turned[a] = true
					turned[b] = true
					turned[c] = true
			if turned.is_empty():
				break
			var t := p.duplicate()
			for w: int in turned:
				if edge.has(w) and it < DRAPE_UNTURN / 2:
					continue
				var avg := Vector3.ZERO
				for u in nbr[w]:
					avg += p[u]
				t[w] = p[w].lerp(avg / float(nbr[w].size()), 0.8)
			p = t
		for i in range(vs.size()):
			vs[i] = p[wid[i]]
		arrs[Mesh.ARRAY_VERTEX] = vs
		var ns: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL]
		if ns == null or ns.is_empty():
			return
		var acc := PackedVector3Array()
		acc.resize(count)
		for f in range(0, gi.size(), 3):
			var a := wid[gi[f]]
			var b := wid[gi[f + 1]]
			var c := wid[gi[f + 2]]
			var fn := (p[c] - p[a]).cross(p[b] - p[a])
			acc[a] += fn
			acc[b] += fn
			acc[c] += fn
		for i in range(vs.size()):
			if wt[wid[i]] > 0.0 and acc[wid[i]].length_squared() > 0.0:
				var n := acc[wid[i]].normalized()
				ns[i] = n if n.dot(ns[i]) >= 0.0 else -n
		arrs[Mesh.ARRAY_NORMAL] = ns
	)


## The depth the cloth must clear, per 2 cm column (nx of them) and 1 cm level, as one smooth surface: each cell takes the
## furthest of its neighbours, the cells past the shorts' edge run down at 4 mm a cell, then neighbours are averaged. Read
## square by square, the shorts' waistband stood up under the cloth as a step (two dark nicks low on the front).
static func _ease_floor(grid: PackedFloat32Array, nx: int) -> PackedFloat32Array:
	var nl := grid.size() / nx
	for step in range(5):
		var was := grid.duplicate()
		for k in range(nl):
			for x in range(nx):
				if step in [1, 2, 3] and was[k * nx + x] > -INF:
					continue
				var most := -INF
				var total := 0.0
				var n := 0
				for kk in range(maxi(k - 1, 0), mini(k + 2, nl)):
					for xx in range(maxi(x - 1, 0), mini(x + 2, nx)):
						var v := was[kk * nx + xx]
						if v > -INF:
							most = maxf(most, v)
							total += v
							n += 1
				if n > 0:
					grid[k * nx + x] = total / n if step == 4 else (most if step == 0 else most - 0.004)
	return grid


## The eased floor (_ease_floor) at x columns and y levels in, between its cells' middles; -INF where there is none.
static func _floor_at(grid: PackedFloat32Array, nx: int, x: float, y: float) -> float:
	var nl := grid.size() / nx
	var fx := clampf(x - 0.5, 0.0, nx - 1.0)
	var fy := clampf(y - 0.5, 0.0, nl - 1.0)
	var x0 := mini(int(fx), nx - 2)
	var y0 := mini(int(fy), nl - 2)
	var i := y0 * nx + x0
	if minf(minf(grid[i], grid[i + 1]), minf(grid[i + nx], grid[i + nx + 1])) == -INF:
		return -INF
	return lerpf(lerpf(grid[i], grid[i + 1], fx - x0), lerpf(grid[i + nx], grid[i + nx + 1], fx - x0), fy - y0)


## The shorts' front over the groin (2026-11-22: the shorts read as briefs). The body's shorts are
## its own skin, so at the groin they stood up to 1 cm proud of the thighs' fronts. Shorts are cloth
## stretched from one thigh to the other: within FLAT_REACH of the middle no point stands further
## forward than the thighs' fronts at its level (FLAT_REACH to 10 cm out), eased out to nothing at
## FLAT_REACH and above the groin (FLAT_UP); the pull is eased across neighbours so the cloth
## moves as one piece and never folds. Rest pose and every build alike.
const FLAT_REACH := 0.07
## How far above the fork of the legs the groin's front is flattened (eased out over 5 cm more).
const FLAT_UP := 0.17
## How much of the bulge past the thighs' line is kept (cloth over the groin is not quite flat).
const FLAT_KEEP := 0.25
## The most a point is pressed back (the bulge is about a centimetre).
const FLAT_MOST := 0.012
## The front of the shorts, height to depth (m, the 188 cm man's rest pose): the body's belly stands 1 cm further forward
## than its chest, so the shorts drawn on it pushed the guernsey out like a pot belly (director 2026-12-22, "why my
## players are all fat lol"). Nothing of the shorts stands further forward (y), nor further out to a side (z), than this;
## tools/kits/guernsey3d/smooth/fit.py hangs the guernsey half a centimetre outside it. Every build moves by the rest pose's amount.
const SHORTS_LINE: Array[Vector3] = [Vector3(0.86, 0.160, 0.205), Vector3(0.90, 0.147, 0.197), Vector3(0.94, 0.137, 0.188),
		Vector3(0.98, 0.128, 0.177), Vector3(1.02, 0.121, 0.166), Vector3(1.07, 0.114, 0.158), Vector3(1.15, 0.110, 0.156)]
## How far each point of the shorts goes back and in so they stay inside SHORTS_LINE (one point per welded corner, rest pose).
static func _tuck(rest: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(rest.size())
	for w in range(rest.size()):
		var y := rest[w].y
		var line := SHORTS_LINE[-1]
		for i in range(1, SHORTS_LINE.size()):
			if y < SHORTS_LINE[i].x:
				line = SHORTS_LINE[i - 1].lerp(SHORTS_LINE[i], clampf(inverse_lerp(SHORTS_LINE[i - 1].x, SHORTS_LINE[i].x, y), 0.0, 1.0))
				break
		var up := smoothstep(0.86, 0.92, y)
		out[w] = Vector3(-signf(rest[w].x) * _over(absf(rest[w].x) - line.z), 0.0, -_over(rest[w].z - line.y)) * up
	return out


## How far a point d outside a line comes in: eased from 6 mm inside it, so the cloth flattens without a fold.
static func _over(d: float) -> float:
	d += 0.006
	return maxf(d, 0.0) * 0.85 * smoothstep(0.0, 0.012, d)


## Flattens the shorts' front over the groin in sa and every shape in sbs, as the lines above say.
static func _flat_front(sa: Array, sbs: Array) -> void:
	var sv: PackedVector3Array = sa[Mesh.ARRAY_VERTEX]
	var si: PackedInt32Array = sa[Mesh.ARRAY_INDEX]
	var weld := {}
	var wid := PackedInt32Array()
	wid.resize(sv.size())
	var count := 0
	for i in range(sv.size()):
		var k := Vector3i((sv[i] * 1e5).round())
		if not weld.has(k):
			weld[k] = count
			count += 1
		wid[i] = weld[k]
	var one := PackedInt32Array()
	one.resize(count)
	for i in range(sv.size()):
		one[wid[i]] = i
	var nbr := []
	nbr.resize(count)
	for i in range(count):
		nbr[i] = {}
	for f in range(0, si.size(), 3):
		for c in range(3):
			var a := wid[si[f + c]]
			var b := wid[si[f + (c + 1) % 3]]
			nbr[a][b] = true
			nbr[b][a] = true
	var sets := [sa]
	sets.append_array(sbs)
	var rest := PackedVector3Array()
	for w in range(count):
		rest.append(sv[one[w]])
	var tuck := _tuck(rest)
	_each_set(sets, func(set_i: int) -> void:
		var arrs: Array = sets[set_i]
		var vs: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var p := PackedVector3Array()
		p.resize(count)
		var before := PackedVector3Array()
		before.resize(count)
		var lo := INF
		var hi := -INF
		for w in range(count):
			before[w] = vs[one[w]]
			p[w] = before[w] + tuck[w]
			lo = minf(lo, p[w].y)
			hi = maxf(hi, p[w].y)
		var nl := int(ceil((hi - lo) / 0.01)) + 1
		# The thighs' front faces only (facing forward), never the insides of the legs.
		var ns_in: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL] if arrs[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var thigh := PackedFloat32Array()
		thigh.resize(nl)
		thigh.fill(-INF)
		for w in range(count):
			var ax := absf(p[w].x)
			if ax >= FLAT_REACH and ax < 0.10 and (ns_in.is_empty() or ns_in[one[w]].z > 0.5):
				var k := clampi(int((p[w].y - lo) / 0.01), 0, nl - 1)
				thigh[k] = maxf(thigh[k], p[w].z)
		# The groin: from the fork of the legs (the lowest point on the middle line) up FLAT_UP.
		var fork := INF
		for w in range(count):
			if absf(p[w].x) < 0.01:
				fork = minf(fork, p[w].y)
		# The thighs' fronts eased over 5 cm of height, so no level shows as a step.
		var th := thigh.duplicate()
		for k in range(nl):
			var sum := 0.0
			var n := 0
			for j in range(maxi(0, k - 2), mini(nl, k + 3)):
				if thigh[j] > -INF:
					sum += thigh[j]
					n += 1
			th[k] = sum / n if n > 0 else -INF
		var wt := PackedFloat32Array()
		wt.resize(count)
		var dz := PackedFloat32Array()
		dz.resize(count)
		for w in range(count):
			var f := clampf((p[w].y - lo) / 0.01, 0.0, float(nl - 1))
			var k := mini(int(f), nl - 2)
			if th[k] == -INF or th[k + 1] == -INF:
				continue
			var plane := lerpf(th[k], th[k + 1], f - float(k))
			# Every point standing out of the thighs' line is pressed back towards it, in order (a point
			# in front stays in front), so the bulge flattens without folding.
			var d := p[w].z - plane
			if d <= 0.0:
				continue
			# Not the fork's own underside (its first 3 cm, eased over 4 cm more).
			wt[w] = smoothstep(FLAT_REACH, FLAT_REACH - 0.03, absf(p[w].x)) \
					* smoothstep(fork + FLAT_UP + 0.05, fork + FLAT_UP - 0.01, p[w].y) \
					* smoothstep(fork + 0.03, fork + 0.07, p[w].y)
			dz[w] = -minf(d * (1.0 - FLAT_KEEP), FLAT_MOST) * wt[w]
		var moved := {}
		for w in range(count):
			if absf(dz[w]) > 1e-5:
				p[w].z += dz[w]
		# The corners round a moved one turn with it too.
		for w in range(count):
			if absf(dz[w]) > 1e-5 or tuck[w].length_squared() > 1e-10:
				moved[w] = true
				for u in nbr[w]:
					moved[u] = true
		for i in range(vs.size()):
			vs[i] = p[wid[i]]
		arrs[Mesh.ARRAY_VERTEX] = vs
		var ns: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL]
		if ns == null or ns.is_empty():
			return
		# Each normal turned by as much as the faces round it turned (the faces' own normals before
		# and after), so the crowded faces of the fork, which never moved, cannot spoil it.
		var n0 := _face_normals(before, si, wid, count)
		var n1 := _face_normals(p, si, wid, count)
		for i in range(vs.size()):
			var w := wid[i]
			if moved.has(w) and n0[w].length_squared() > 0.0 and n1[w].length_squared() > 0.0:
				var a := n0[w].normalized()
				var b := n1[w].normalized()
				if a.dot(b) > 0.999999:
					continue
				var ax := a.cross(b)
				if ax.length_squared() < 1e-12:
					continue
				ns[i] = ns[i].rotated(ax.normalized(), a.angle_to(b)).normalized()
		arrs[Mesh.ARRAY_NORMAL] = ns
	)


## fn(j) for every shape set j (the rest pose, then each build morph), side by side on the worker
## threads. Each set reads only the shared welds and writes only its own arrays, so the result is
## the same as one after another; it takes a fraction of the time (2026-11-26: the guernsey's
## drape over 20 sets was 3.4 s of each club's first build).
static func _each_set(sets: Array, fn: Callable) -> void:
	var task := WorkerThreadPool.add_group_task(fn, sets.size())
	WorkerThreadPool.wait_for_group_task_completion(task)


## measure(vs, kind, i0, i1) over all of vs in blocks, side by side on the worker threads (each
## point is measured on its own), joined in order: the same two arrays as one pass.
static func _in_blocks(measure: Callable, vs: PackedVector3Array, kind: float) -> Array:
	var n := 16
	var parts := []
	for b in range(n):
		parts.append([])
	var task := WorkerThreadPool.add_group_task(func(b: int) -> void:
		parts[b].append_array(measure.call(vs, kind, vs.size() * b / n, vs.size() * (b + 1) / n)), n)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var out := PackedFloat32Array()
	var more := PackedFloat32Array()
	for part: Array in parts:
		out.append_array(part[0])
		more.append_array(part[1])
	return [out, more]


## Per welded corner, the sum of its faces' normals (area weighted).
static func _face_normals(p: PackedVector3Array, si: PackedInt32Array, wid: PackedInt32Array,
		count: int) -> PackedVector3Array:
	var acc := PackedVector3Array()
	acc.resize(count)
	for f in range(0, si.size(), 3):
		var a := wid[si[f]]
		var b := wid[si[f + 1]]
		var c := wid[si[f + 2]]
		var fn := (p[c] - p[a]).cross(p[b] - p[a])
		acc[a] += fn
		acc[b] += fn
		acc[c] += fn
	return acc


static var _lods := {}
## Off only for a capture that compares the players with and without their far detail levels.
static var player_lods := true


## `m` with its far detail levels made again. The import made them, but the body is rebuilt at
## load (club_body, _skull, _kit_edges) and a rebuilt mesh keeps only its full detail, so every
## player was drawn whole at any distance and in every shadow band. Same corners and attributes:
## each level is only a shorter list of the same triangles. Once per mesh; every player shares it.
static func _lodded(m: Mesh) -> Mesh:
	if not player_lods:
		return m
	if _lods.has(m):
		return _lods[m]
	var am := m as ArrayMesh
	var out: Mesh = m
	if am != null:
		out = _levels(am).get_mesh()
	_lods[m] = out
	return out


## `am` with its detail levels. The simplifier joins corners that share a place and a UV and never looks at CUSTOM3 or
## CUSTOM0, so far off the stripes of a guernsey on a flat pattern (North, St Kilda) broke up into rings (22 Dec 2026), and
## the skin drew pale and red lines along the joins of its pictures, at the neck and in the armpits (23 Dec 2026). There it
## is given those places as UVs, which it does look at; the corners keep all their own values. The guernsey's inside (_line)
## it is given a millimetre lower: lying on the outside's own places, it closed the neck and the armholes for it, so their
## edges drew back up to 6 cm and the grass showed through behind the neck (the Giants', 23 Dec 2026).
static func _levels(am: ArrayMesh) -> ImporterMesh:
	var im := ImporterMesh.from_mesh(am)
	var out := ImporterMesh.new()
	out.set_blend_shape_mode(im.get_blend_shape_mode())
	for b in range(im.get_blend_shape_count()):
		out.add_blend_shape(im.get_blend_shape_name(b))
	for s in range(im.get_surface_count()):
		var arrays := im.get_surface_arrays(s)
		var shapes: Array[Array] = []
		for b in range(im.get_blend_shape_count()):
			shapes.append(im.get_surface_blend_shape_arrays(s, b))
		var seen := arrays.duplicate()          # what the simplifier looks at
		var into := [Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_TEX_UV]
		for places: PackedFloat32Array in _picture_places(arrays, _surface_name(am, s)):
			var uv := PackedVector2Array()
			uv.resize(places.size() / 2)
			for i in range(uv.size()):
				uv[i] = Vector2(places[i * 2], places[i * 2 + 1])
			seen[into.pop_front()] = uv
		if _surface_name(am, s) == GUERNSEY_SURFACE and arrays[Mesh.ARRAY_CUSTOM1] != null:
			seen[Mesh.ARRAY_VERTEX] = _inside_apart(arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_CUSTOM1])
		var from := ImporterMesh.new()
		from.add_surface(im.get_surface_primitive_type(s), seen, [], {}, null, "", im.get_surface_format(s))
		from.generate_lods(60.0, 25.0, [])
		var lods := {}
		for l in range(from.get_surface_lod_count(0)):
			lods[from.get_surface_lod_size(0, l)] = from.get_surface_lod_indices(0, l)
		out.add_surface(im.get_surface_primitive_type(s), arrays, shapes, lods, im.get_surface_material(s),
				im.get_surface_name(s), im.get_surface_format(s))
	return out


## The guernsey's points with its inside (LINED in edge, its CUSTOM1.w) a millimetre lower than the outside it lies on.
static func _inside_apart(points: PackedVector3Array, edge: PackedFloat32Array) -> PackedVector3Array:
	var out := points.duplicate()
	for i in range(out.size()):
		if edge[i * 4 + 3] > (LINED + RIMMED) * 0.5:
			out[i].y -= 0.001
	return out


## Where each corner of `surface` sits on the pictures its UVs do not speak of: a flat guernsey pattern (CUSTOM3), and the
## skin's own (CUSTOM0) on the skin and the scalp; the kit has that too, from the body it was cut from, but never shows it.
## Two numbers a corner. The skin under a flat-pattern guernsey has both, most surfaces neither.
static func _picture_places(arrays: Array, surface: String) -> Array:
	var places := []
	if arrays[Mesh.ARRAY_CUSTOM3] != null:
		places.append(arrays[Mesh.ARRAY_CUSTOM3])
	if surface in [SKIN_SURFACE, HAIR_SURFACE] and arrays[Mesh.ARRAY_CUSTOM0] != null:
		places.append(arrays[Mesh.ARRAY_CUSTOM0])
	return places


## The guernsey's cloth below the drawn hem line (level), which the shader paints as shorts: the
## mesh's hem dips up to 6 cm under that line in front and 3.6 cm behind, and the folds moulded into
## that strip showed as lumps under the hem (director 2026-11-17, "lumpy seams between shorts and
## shirt"; he chose "Smooth the 6 cm strip"). Each corner of the strip is eased towards its
## neighbours (Taubin, which keeps the strip's size, so it does not sink into the body), in the rest
## pose and in every build morph alike; the cloth's open edge, where the shorts begin, stays put so
## no gap opens. The strip's normals are then taken from its new faces.
static func _smooth_hem(ga: Array, bsa: Array, gi: PackedInt32Array, wid: PackedInt32Array,
		count: int, faces: Dictionary, level: float) -> void:
	var gv: PackedVector3Array = ga[Mesh.ARRAY_VERTEX]
	var nbr := []
	nbr.resize(count)
	for i in range(count):
		nbr[i] = PackedInt32Array()
	for e: Vector2i in faces:
		nbr[e.x].append(e.y)
		nbr[e.y].append(e.x)
	var edge := {}
	for e: Vector2i in faces:
		if faces[e] == 1:
			edge[e.x] = true
			edge[e.y] = true
	var one := PackedInt32Array()  # one vertex index per welded corner
	one.resize(count)
	for i in range(gv.size()):
		one[wid[i]] = i
	var move := PackedInt32Array()
	for w in range(count):
		if gv[one[w]].y < level and not edge.has(w):
			move.append(w)
	if move.is_empty():
		return
	var sets := [ga]
	sets.append_array(bsa)
	_each_set(sets, func(set_i: int) -> void:
		var arrs: Array = sets[set_i]
		var vs: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var p := PackedVector3Array()
		p.resize(count)
		for w in range(count):
			p[w] = vs[one[w]]
		for it in range(20):
			for f in [0.5, -0.53]:
				var t := p.duplicate()
				for w in move:
					var avg := Vector3.ZERO
					for u in nbr[w]:
						avg += p[u]
					t[w] = p[w] + f * (avg / float(nbr[w].size()) - p[w])
				p = t
		for i in range(vs.size()):
			vs[i] = p[wid[i]]
		arrs[Mesh.ARRAY_VERTEX] = vs
		# Normals of the moved corners from the faces round them.
		var ns: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL]
		if ns == null or ns.is_empty():
			return
		var acc := PackedVector3Array()
		acc.resize(count)
		for f in range(0, gi.size(), 3):
			var a := wid[gi[f]]
			var b := wid[gi[f + 1]]
			var c := wid[gi[f + 2]]
			var fn := (p[c] - p[a]).cross(p[b] - p[a])
			acc[a] += fn
			acc[b] += fn
			acc[c] += fn
		var moved := {}
		for w in move:
			moved[w] = true
		for i in range(vs.size()):
			if moved.has(wid[i]) and acc[wid[i]].length_squared() > 0.0:
				var n := acc[wid[i]].normalized()
				ns[i] = n if n.dot(ns[i]) >= 0.0 else -n
		arrs[Mesh.ARRAY_NORMAL] = ns
	)


## One open edge of the guernsey (ids: welded corners in order round it): its raw points, the
## loop smoothed, each smoothed point's direction into the cloth, "deep", how far the deepest
## notch reaches inside the smoothed loop, and "out", how far the farthest one reaches outside.
## round_sides (the neck): the loop's two sides, where it turns over each shoulder, are rounded
## further, so the line bends there over about 4 cm instead of an elbow in 1 cm; its front and
## back are left as they are (director, 2026-12-01).
static func _edge_loop(ids: PackedInt32Array, pts: PackedVector3Array, round_sides := false) -> Dictionary:
	var n := ids.size()
	var raw := PackedVector3Array()
	var mid := Vector3.ZERO
	for v in ids:
		raw.append(pts[v])
		mid += pts[v]
	var sm := raw.duplicate()
	for it in range(10):
		for f in [0.5, -0.53]:
			var t := sm.duplicate()
			for i in range(n):
				t[i] = sm[i] + f * (0.5 * (sm[(i - 1 + n) % n] + sm[(i + 1) % n]) - sm[i])
			sm = t
	if round_sides:
		# Evenly spaced first (every 2.5 mm), so the rounding reaches as far wherever the cut's
		# corners bunch up; then 72 passes over the top of the loop only (where it crosses the
		# shoulders: within 3 cm of its highest point, faded out by 5 cm, so the front's dip is left
		# alone): each moves a point halfway to its neighbours' middle, which spreads a bend over
		# about 4 cm. A straight run stays where it is.
		sm = _even_loop(sm, 0.0025)
		n = sm.size()
		var top := -INF
		for q in sm:
			top = maxf(top, q.y)
		var wt := PackedFloat32Array()
		for q in sm:
			wt.append(0.5 * smoothstep(top - 0.05, top - 0.03, q.y))
		for it in range(72):
			var t := sm.duplicate()
			for i in range(n):
				t[i] = sm[i] + wt[i] * (0.5 * (sm[(i - 1 + n) % n] + sm[(i + 1) % n]) - sm[i])
			sm = t
	# Into the cloth: from the smoothed point towards the middle of the cloth within 4 cm, square
	# to the edge.
	var into := PackedVector3Array()
	into.resize(n)
	for i in range(n):
		var along := (sm[(i + 1) % n] - sm[(i - 1 + n) % n]).normalized()
		var sum := Vector3.ZERO
		var k := 0
		for q in pts:
			if q.distance_squared_to(sm[i]) < 0.0016:
				sum += q
				k += 1
		var v := sum / maxi(k, 1) - sm[i]
		into[i] = (v - along * v.dot(along)).normalized()
	var l := {"ids": ids, "raw": raw, "sm": sm, "bow": sm, "into": into, "mid": mid / n, "deep": 0.0, "out": 0.0}
	for q in raw:
		var d := _inside(q, l).x
		l["deep"] = maxf(float(l["deep"]), d)
		l["out"] = maxf(float(l["out"]), -d)
	return l


## A closed loop resampled at even steps of `step` metres along it.
static func _even_loop(l: PackedVector3Array, step: float) -> PackedVector3Array:
	var n := l.size()
	var total := 0.0
	for i in range(n):
		total += l[i].distance_to(l[(i + 1) % n])
	var k := maxi(8, int(round(total / step)))
	var gap := total / k
	var out := PackedVector3Array([l[0]])
	var i := 0
	var into := 0.0
	var want := gap
	while out.size() < k:
		var a := l[i % n]
		var b := l[(i + 1) % n]
		var s := a.distance_to(b)
		if into + s >= want:
			out.append(a.lerp(b, (want - into) / maxf(s, 1e-9)))
			want += gap
		else:
			into += s
			i += 1
	return out


## Point p against an edge loop (_edge_loop): x metres inside its drawn edge (negative outside),
## y the distance to its nearest smoothed point, z that point's height in front of the middle.
## x is measured from that point's place on the bow (the smoothed point itself).
static func _inside(p: Vector3, l: Dictionary) -> Vector3:
	var sm: PackedVector3Array = l["sm"]
	var bi := 0
	var bd := INF
	for i in range(sm.size()):
		var d := p.distance_squared_to(sm[i])
		if d < bd:
			bd = d
			bi = i
	var into: PackedVector3Array = l["into"]
	var bow: PackedVector3Array = l["bow"]
	return Vector3((p - bow[bi]).dot(into[bi]), sqrt(bd), sm[bi].z)


## How far a point of the cloth is from an edge loop's line (m). Not _inside's x, which is measured along the nearest
## point's own way in: where the neck turns over the shoulder or runs to a V, a binding that wide ran in steps.
static func _off_line(p: Vector3, l: Dictionary) -> float:
	var sm: PackedVector3Array = l["sm"]
	var best := INF
	for k in range(sm.size()):
		best = minf(best, p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p, sm[k], sm[(k + 1) % sm.size()])))
	return sqrt(best)


## _inside against the nearer armhole, x measured from its drawn edge (see _edge_loop's "out").
static func _nearest_arm(p: Vector3, arms: Array) -> Vector3:
	var best := Vector3(FAR, INF, 0.0)
	for l in arms:
		var a := _inside(p, l)
		if a.y < best.y:
			best = a + Vector3(float(l["out"]), 0.0, 0.0)
	return best


## Nothing in the game puts a head on the socket now (director 2026-11-29: the Tripo heads are not
## used; the per-player head lookup is gone). These socket helpers stay for later face work.
## The socket: one of the body's own edge loops round the neck, just above the guernsey collar
## (tools/oval3d/heads/socket.py). The body keeps everything below it; each head's cut edge sits on it.
const SOCKET_JSON := "res://assets/oval3d/heads/socket.json"
## The shader a head on the socket is drawn with (oval3d_head.gdshader).
const HEAD_SHADER := preload("res://scripts/ui/match/oval3d_head.gdshader")
static var _headless := {}
static var _socket := {}
static var _skin_maps := {}


## The socket ring (socket.json): "ring" its points in order round the neck, "centre" the middle of
## the neck, "ang"/"y" each point's angle round the centre (0 his front, toward his left) and height.
static func socket() -> Dictionary:
	if not _socket.is_empty() or not FileAccess.file_exists(SOCKET_JSON):
		return _socket
	var d = JSON.parse_string(FileAccess.get_file_as_string(SOCKET_JSON))
	if not d is Dictionary:
		return _socket
	var c := Vector3(d["centre"][0], d["centre"][1], d["centre"][2])
	var pts := []
	for q in d["ring"]:
		var v := Vector3(q[0], q[1], q[2])
		pts.append([_socket_angle(v, c), v])
	pts.sort_custom(func(x, y): return x[0] < y[0])
	_socket = {"centre": c, "ang": pts.map(func(x): return x[0]), "y": pts.map(func(x): return x[1].y),
			"ring": pts.map(func(x): return x[1])}
	return _socket


## The angle of v round c, seen from above, from 0 to TAU (0 his front).
static func _socket_angle(v: Vector3, c: Vector3) -> float:
	return fposmod(atan2(v.x - c.x, v.z - c.z), TAU)


## Where angle t falls on the ring: [i, j, w], between its points i and j, w of the way to j.
static func _socket_at(t: float) -> Array:
	var ang: Array = _socket["ang"]
	var n := ang.size()
	for i in range(n):
		var a0: float = ang[i]
		var a1: float = ang[(i + 1) % n] + (TAU if i == n - 1 else 0.0)
		var tt := t + TAU if t < a0 else t
		if tt <= a1:
			return [i, (i + 1) % n, (tt - a0) / maxf(1e-6, a1 - a0)]
	return [0, 0, 0.0]


## The ring's height at v's angle round the neck.
static func _socket_y(v: Vector3) -> float:
	var at := _socket_at(_socket_angle(v, _socket["centre"]))
	return lerpf(_socket["y"][at[0]], _socket["y"][at[1]], at[2])


## The body's bare skin at each ring point, as oval3d_player.gdshader draws it: rgb the colour over his
## skin (the MetaHuman map over its mean, green and blue held to red), a the sheen (the SRMF map's
## roughness). Read from the maps at the ring's own skin coordinates (CUSTOM0: u 0..1 head, 1..2 body),
## averaged over a 3x3 patch of a 512 px copy so one pore doesn't set it. ba: the body skin's arrays.
static func _ring_skin(ba: Array, nverts: int, ring_i: Array) -> Array:
	var out := []
	var uv = ba[Mesh.ARRAY_CUSTOM0]
	var stride := (uv as PackedFloat32Array).size() / maxi(1, nverts) if uv is PackedFloat32Array else 0
	for j in ring_i:
		var c := Color(1, 1, 1, 0.73)
		if stride >= 2:
			var u: float = uv[int(j) * stride]
			var v: float = uv[int(j) * stride + 1]
			var part := "Body" if u >= 1.0 else "Head"
			var mean := Vector3(0.2715, 0.1044, 0.0605) if u >= 1.0 else Vector3(0.2555, 0.1074, 0.0594)
			var col := _skin_map(part, "Basecolor")
			var srmf := _skin_map(part, "SRMF")
			var sum := Vector3.ZERO
			var r := 0.0
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					var x := clampi(int(fposmod(u, 1.0) * 512.0) + dx, 0, 511)
					var y := clampi(int(v * 512.0) + dy, 0, 511)
					var p := col.get_pixel(x, y).srgb_to_linear()
					sum += Vector3(p.r, p.g, p.b)
					r += srmf.get_pixel(x, y).g
			var s := sum / 9.0 / mean
			s.y = minf(s.y, s.x)
			s.z = minf(s.z, s.x)
			c = Color(s.x, s.y, s.z, r / 9.0)
		out.append(c)
	return out


## A MetaHuman skin map (assets/oval3d/skin) as a 512 px image the CPU can read, once each.
static func _skin_map(part: String, map: String) -> Image:
	var key := part + map
	if not _skin_maps.has(key):
		var img := (load("res://assets/oval3d/skin/%s_%s.png" % [part, map]) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.resize(512, 512, Image.INTERPOLATE_BILINEAR)
		_skin_maps[key] = img
	return _skin_maps[key]


## The body with the MetaHuman head taken off at the socket: every triangle above the ring (its corners
## on or above it, one at least above), the eyes and the scalp. The vertices and morphs stay, so his
## build still applies.
static func _without_head(m: Mesh) -> Mesh:
	if _headless.has(m):
		return _headless[m]
	var am := m as ArrayMesh
	if am == null:
		return m
	var out := ArrayMesh.new()
	out.blend_shape_mode = am.blend_shape_mode
	for k in range(am.get_blend_shape_count()):
		out.add_blend_shape(am.get_blend_shape_name(k))
	for s in range(am.get_surface_count()):
		var a := am.surface_get_arrays(s)
		var mat := am.surface_get_material(s)
		var nm := mat.resource_name if mat != null else ""
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		if nm != HAIR_SURFACE and nm != EYE_MATERIAL and nm != "ARD_skin":
			keep = idx  # the kit stays whole: a ring under the collar (the collar join) must not cut the jumper
		elif nm != HAIR_SURFACE and nm != EYE_MATERIAL:
			# 1 above the ring, 0 on it (within 1 mm), -1 below.
			var side := PackedInt32Array()
			side.resize(vs.size())
			for i in range(vs.size()):
				var dy := vs[i].y - _socket_y(vs[i])
				side[i] = 1 if dy > 0.001 else (0 if dy >= -0.001 else -1)
			for f in range(0, idx.size(), 3):
				var s0 := side[idx[f]]
				var s1 := side[idx[f + 1]]
				var s2 := side[idx[f + 2]]
				if mini(s0, mini(s1, s2)) >= 0 and maxi(s0, maxi(s1, s2)) > 0:
					continue
				keep.append_array([idx[f], idx[f + 1], idx[f + 2]])
		if keep.is_empty():
			keep = PackedInt32Array([0, 0, 0])
		a[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, am.surface_get_blend_shape_arrays(s), {},
				_custom_format(am, s))
		out.surface_set_material(s, mat)
		out.surface_set_name(s, am.surface_get_name(s))
	_headless[m] = out
	return out


## The custom channels' types on surface s (the MetaHuman's own skin coordinates ride in
## CUSTOM0, oval3d_player.gdshader), which a rebuilt surface must be told again.
static func _custom_format(am: ArrayMesh, s: int) -> int:
	var f := am.surface_get_format(s)
	var out := 0
	for c in range(4):
		var shift: int = Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS
		out |= f & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << shift)
	return out


## A triangle's outward normal, scaled by its area (Godot winds front faces clockwise).
static func _face_normal(a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	return (c - a).cross(b - a)


## Hair colour i on a shell; tex: a downloaded style's greyed strands (alpha cut), tinted i.
static func _hair_material(i: int, tex: Texture2D = null) -> StandardMaterial3D:
	var key := [i, tex]
	if not _hair_mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Appearance.HAIR[i]
		# A soft sheen and a light rim, so dark hair shows its shape (a matte black shell read as a
		# flat cap in the sun).
		m.roughness = 0.85
		m.rim_enabled = true
		m.rim = 0.3
		m.rim_tint = 0.6
		# Strand cards are one face thick: draw both sides, or the long styles show slits.
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if tex != null:
			m.albedo_texture = tex
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.5
			m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		_hair_mats[key] = m
	return _hair_mats[key]


## The scalp under style (oval3d_player.gdshader, scalp): bald and buzz their own; under any
## style's hair bare skin, as the hair has its own hairline (the body's painted crop would show
## as a band under it); no hair, the painted crop.
static func scalp_for(style: String) -> int:
	var mh := player_glb != HAIR_FIT_GLB
	var s := int(SCALP.get(style, (SCALP_UNDER_SHELL_MH if mh else SCALP_UNDER_SHELL) if hair_shells().has(style) else 0))
	return SCALP_CLIPPERED_MH if mh and s == 2 else s


static var _loops := {}


## LOOPS_GLB's jog, carry and idle, MOBILITY_GLB's own and its slow gaits, looping, their tracks pointed at
## the skeleton at skel_path (from the AnimationPlayer's root) by bone name. Loaded once; every
## player shares them.
static func _loop_anims(skel_path: NodePath) -> Dictionary:
	var key := str(skel_path)
	if _loops.has(key):
		return _loops[key]
	var out := {}
	for file in [[loops_glb, ["jog", "carry", "idle"]], [MOBILITY_GLB, MOBILITY], [SPRINT_GLB, [Oval3DAnim.FAST]], [carry_glb, ["carry", Oval3DAnim.CARRY_FAST]]]:
		_read_loops(str(file[0]), file[1], key, out)
	_read_loops(FILM_RUN_GLB, [FILM_RUN_STRIDE], key, out)
	# The moves play once each, never looping.
	_read_loops(FILM_RUN_GLB, [FILM_RUN], key, out, false)
	_read_loops(MOVES_GLB, MatchMotion.moves().keys(), key, out, false)
	_read_loops(RUCK_RES, ["ruck_win", "ruck_loss"], key, out, false)
	_read_loops(RUCK_CONTEST_RES, RUCK_CONTEST, key, out, false)
	_read_loops(BALL_GLB, BALL_CLIPS, key, out, false)
	_read_loops(TURN_GLB, [Oval3DAnim.TURN_CLIP], key, out, false)
	_read_loops(LEAD_GLB, [LEAD_CLIP], key, out, false)
	for file in FEND_OFF_GLB:
		_read_loops(file, FEND_OFF_GLB[file], key, out, false)
	for file in SPECCY_GLB:
		_read_loops(file, SPECCY_GLB[file], key, out, false)
	for file in LOOSE_BALL_GLB:
		_read_loops(file, LOOSE_BALL_GLB[file], key, out, false)
	_read_loops(HANDBALL_GLB, HANDBALL_CLIPS, key, out, false)
	_read_loops(TACKLE_GLB, TACKLE_CLIPS, key, out, false)
	_read_loops(PUNT_GLB, PUNT_CLIPS, key, out, false)
	_loops[key] = out
	return out


## Copies each clip in names from file's animations (a scene's AnimationPlayer, or an AnimationLibrary)
## into out, looping (unless `loop` is false), its tracks pointed at the skeleton at key by bone name. A
## missing clip is skipped. A missing file is too, and says so (director 23 Dec 2026): a new copy of the game
## played the old walk with nothing to show for it, and he judged a film of that.
static func _read_loops(file: String, names: Array, key: String, out: Dictionary, loop := true) -> void:
	if not ResourceLoader.exists(file):
		push_error("Oval3D: %s is missing or not imported, so older clips play or none do. Run tools/epic_assets.sh fetch, then godot --headless --import" % file)
		return
	var res = load(file)
	var n: Node = (res as PackedScene).instantiate() if res is PackedScene else null
	var lib := res as AnimationLibrary
	if n != null or lib != null:
		var src: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0] if n != null else null
		for name in names:
			if not (src.has_animation(name) if src != null else lib.has_animation(name)):
				continue
			var a: Animation = (src.get_animation(name) if src != null else lib.get_animation(name)).duplicate(true)
			for t in range(a.get_track_count()):
				var path := a.track_get_path(t)
				var bone := path.get_concatenated_subnames()
				if bone == "":
					bone = str(path.get_name(path.get_name_count() - 1))
				a.track_set_path(t, NodePath(key + ":" + bone))
			a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
			out[name] = a
		if n != null:
			n.free()


## Each club's guernsey cut to its own photo's outline (tools/kits/guernsey3d: recut5.py, then
## cut_res.gd): the skin and guernsey surfaces of the body, rebuilt for that club's men. A cut file
## names the shared body's points by number and keeps only the points the cut added.
const CUTS_DIR := "res://assets/oval3d/cuts"
static var _club_bodies := {}


## Body mesh m with club's own guernsey cut, where one exists for this body (the same morph
## targets in the same order, the same point counts); otherwise m. Once per mesh and club; the
## club's men share it.
static func club_body(m: Mesh, club: String) -> Mesh:
	var path := "%s/%s.res" % [CUTS_DIR, club]
	var am := m as ArrayMesh
	if club == "" or am == null or not ResourceLoader.exists(path):
		return m
	var key := [m, club]
	if _club_bodies.has(key):
		return _club_bodies[key]
	_club_bodies[key] = m
	var cut := load(path) as ArrayMesh
	if cut == null or cut.get_blend_shape_count() != am.get_blend_shape_count():
		return m
	for b in range(am.get_blend_shape_count()):
		if cut.get_blend_shape_name(b) != am.get_blend_shape_name(b):
			return m
	var added := {}
	for c in range(cut.get_surface_count()):
		added[cut.surface_get_name(c)] = c
	var swaps := 0
	for s in range(am.get_surface_count()):
		var nm := _surface_name(am, s)
		if cut.has_meta(nm + "_index"):
			if int(cut.get_meta(nm + "_base")) != am.surface_get_array_len(s):
				return m
			swaps += 1
	if swaps == 0:
		return m
	var out := ArrayMesh.new()
	out.blend_shape_mode = am.blend_shape_mode
	for b in range(am.get_blend_shape_count()):
		out.add_blend_shape(am.get_blend_shape_name(b))
	for s in range(am.get_surface_count()):
		var nm := _surface_name(am, s)
		var a := am.surface_get_arrays(s)
		var shapes := am.surface_get_blend_shape_arrays(s)
		var flags := _custom_format(am, s)
		if cut.has_meta(nm + "_index"):
			var c: int = added.get(nm, -1)
			if c >= 0:
				_append_points(a, cut.surface_get_arrays(c))
				var more := cut.surface_get_blend_shape_arrays(c)
				for b in range(shapes.size()):
					_append_points(shapes[b], more[b])
			a[Mesh.ARRAY_INDEX] = cut.get_meta(nm + "_index")
			# The guernsey's flat pattern (unwrap.py, cut_res.gd): each point's place in the club's atlas cell.
			if cut.has_meta(nm + "_unwrap"):
				a[Mesh.ARRAY_CUSTOM3] = cut.get_meta(nm + "_unwrap")
				flags |= Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT
			_drop_unused(a, shapes)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, shapes, {}, flags)
		out.surface_set_material(s, am.surface_get_material(s))
		out.surface_set_name(s, am.surface_get_name(s))
	_club_bodies[key] = out
	return out


## The name of surface s's material; "" when it has none.
static func _surface_name(am: ArrayMesh, s: int) -> String:
	var mat := am.surface_get_material(s)
	return mat.resource_name if mat != null else ""


## Keeps only the points the triangles use (the cut leaves the shared body's points it cut away
## unused; the kit edges must not measure them), renumbering the index; shapes alike.
static func _drop_unused(a: Array, shapes: Array) -> void:
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var n := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var map := PackedInt32Array()
	map.resize(n)
	map.fill(-1)
	var keep := PackedInt32Array()
	for i in idx:
		if map[i] < 0:
			map[i] = 0
	for i in range(n):
		if map[i] == 0:
			map[i] = keep.size()
			keep.append(i)
	if keep.size() == n:
		return
	# The kept points in runs of neighbours (start, end), each run copied whole.
	var runs := PackedInt32Array()
	for i in keep:
		if runs.is_empty() or i != runs[runs.size() - 1]:
			runs.append(i)
			runs.append(i + 1)
		else:
			runs[runs.size() - 1] = i + 1
	for j in range(idx.size()):
		idx[j] = map[idx[j]]
	a[Mesh.ARRAY_INDEX] = idx
	var sets := [a] + shapes
	_each_set(sets, func(set_i: int) -> void:
		var arrs: Array = sets[set_i]
		for t in range(Mesh.ARRAY_MAX):
			if t == Mesh.ARRAY_INDEX or arrs[t] == null:
				continue
			var src = arrs[t]
			var per: int = src.size() / n
			var dst = src.slice(0, 0)
			for r in range(0, runs.size(), 2):
				dst.append_array(src.slice(runs[r] * per, runs[r + 1] * per))
			arrs[t] = dst
	)


## Adds the points in more (no index) to the end of a, channel by channel.
static func _append_points(a: Array, more: Array) -> void:
	for t in range(Mesh.ARRAY_MAX):
		if t != Mesh.ARRAY_INDEX and a[t] != null and more[t] != null:
			a[t].append_array(more[t])


## club: whose guernsey cut he wears (club_body); "" the body as it is.
func _player(scene: PackedScene, kit: ShaderMaterial, cols: Array, club := "") -> Dictionary:
	var node: Node3D = scene.instantiate()
	add_child(node)
	# Every surface wears the kit except the boots and the eyes, which keep their own material.
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.mesh = _lodded(_kit_edges(_skull(club_body(m.mesh, club))))
		for s in range(m.mesh.get_surface_count()):
			var own := m.mesh.surface_get_material(s)
			if own == null or not own.resource_name in [BOOT_MATERIAL, EYE_MATERIAL]:
				m.set_surface_override_material(s, kit)
		m.set_meta("kit", true)
	var skel: Skeleton3D = node.find_children("*", "Skeleton3D", true, false)[0]
	var hands := [skel.find_bone("hand_l"), skel.find_bone("hand_r")]
	# A hand bone's length: its head to its fingers' roots (the children's rest offsets).
	var hand_len := []
	for hb in hands:
		var sum := 0.0
		var kids := skel.get_bone_children(hb)
		for c in kids:
			sum += skel.get_bone_rest(c).origin.length()
		hand_len.append(sum / maxf(1.0, kids.size()) if kids.size() > 0 else 0.1)
	var ap: AnimationPlayer = node.find_children("*", "AnimationPlayer", true, false)[0]
	var lib := ap.get_animation_library("")
	var loops := _loop_anims(ap.get_node(ap.root_node).get_path_to(skel))
	for n in loops:
		if loops.has(n):
			if lib.has_animation(n):
				lib.remove_animation(n)
			lib.add_animation(n, loops[n])
	# The broadcast-made clips held inside a real body's joint limits (once per clip).
	ClipLimits.apply(ap, skel)
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ap.play("idle")
	# The club ring at his feet: allegiance and a thumb target from any angle.
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 0.72
	ring.mesh = tm
	ring.scale = Vector3(1.0, 0.05, 1.0)
	ring.position.y = 0.03
	var rm := StandardMaterial3D.new()
	rm.albedo_color = cols[0]
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# A marker, not lit: drawn after the film and its tone, in the exact club colour (rule 2.81).
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.render_priority = Material.RENDER_PRIORITY_MAX
	ring.material_override = rm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(ring)
	return {"node": node, "anim": ap, "ring": ring, "skel": skel, "hands": hands, "hand_len": hand_len,
			"holds": not carry_ball().is_empty()}


## The umpires of a 2026 AFL match (the round 1 appointments: four field, four boundary and two
## goal umpires), placed as the vignettes place theirs (VignetteExtras.umpires) plus the fourth
## field umpire and the boundary umpires of the other half (_umpire_spots). Each wears his own
## clothes over the body (Oval3DCrew): the field and boundary umpires the lime short-sleeved
## shirt over charcoal shorts and lime socks, a field umpire's number on his back; the goal
## umpires the lime shirt tucked into charcoal trousers, a black belt and a lime cap. No club
## ring: they belong to neither side.
func _add_umpires(scene: PackedScene) -> void:
	var kit := _kit(StoppageVignette.UMPIRE_GEAR)
	var spots := _umpire_spots()
	var fields := 0
	for k in range(spots.size()):
		var u := _player(scene, kit, [StoppageVignette.UMPIRE])
		var role := str(spots[k][0])
		Oval3DCrew.dress(u, role, player_glb, kit)
		look(u, _crew_look(k))
		(u["ring"] as Node3D).visible = false
		u["role"] = role
		u["k"] = k
		if role == "field":
			_number(u, Oval3DCrew.field_number(_crew_seed, fields))
			fields += 1
		if role == "goal" or role == "boundary":
			# The crew's own clips (Oval3DCrew.clips): a goal umpire's signals, a boundary
			# umpire's throw-in.
			var ap: AnimationPlayer = u["anim"]
			var lib := ap.get_animation_library("")
			var own := Oval3DCrew.clips(ap.get_node(ap.root_node).get_path_to(u["skel"]))
			for n in own:
				if not lib.has_animation(n):
					lib.add_animation(n, own[n])
		var at: Vector2 = spots[k][1]
		(u["node"] as Node3D).position = Vector3(at.x, 0.0, at.y)
		if role == "goal":
			# His flags, stowed in a post's padding at his end (Oval3DGoalUmpire).
			Oval3DGoalUmpire.setup(self, u, signf(at.x), _crew_seed + k)
		umpires.append(u)


## The match's seed for the umpires' numbers and the goal umpires' flags (hash of the two clubs).
var _crew_seed := 0


## Crew member k's skin and hair: the league's officials are not one man.
func _crew_look(k: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = _crew_seed + k * 7919
	return {"skin": rng.randi_range(0, 3), "hair": rng.randi_range(0, Appearance.HAIR.size() - 1)}


## [role, director metres] for each umpire with the ball at its current spot. VignetteExtras
## works in the vignette ground (x across, y along, half-lengths A x L); the director's x runs
## along the ground and y across it, so the axes swap and scale to MatchMotion's half-lengths.
## The vignettes draw three field and two boundary umpires; a match has four of each: the fourth
## field umpire across the play from the nearest, and two boundary umpires a wing, each with his
## own half of it: the one in the ball's half runs with the play, the other waits halfway up his
## half, ready for the ball to come to him.
func _umpire_spots() -> Array:
	var bp: Vector2 = director.ball["pos"]
	var sx := MatchMotion.HALF_LEN / VignetteGround.L
	var sy := MatchMotion.HALF_WID / VignetteGround.A
	var focus := Vector2(bp.y / sy, bp.x / sx)
	var out := []
	var wings := []
	for u in VignetteExtras.umpires(focus):
		var v: Vector2 = u["oval"]
		if str(u["ump"]) == "boundary":
			wings.append(1.0 if v.x > 0.0 else -1.0)
		out.append([u["ump"], Vector2(v.y * sx, v.x * sy)])
	var f := VignetteExtras.keep_in(focus + Vector2(-18.0, -5.0))
	out.append(["field", Vector2(f.y * sx, f.x * sy)])
	for w in wings:
		out.append(["boundary", Vector2.ZERO])
	# The boundary umpires: the vignettes' two cover the far (+y) half of their wings, ours the near.
	var b := 0
	for i in range(out.size()):
		if str(out[i][0]) != "boundary":
			continue
		var wing: float = wings[b % wings.size()]
		var end := 1.0 if b < wings.size() else -1.0
		b += 1
		var y := VignetteGround.L * 0.4 * end
		if focus.y * end > 0.0:
			y = clampf(focus.y + 9.0 * wing, -VignetteGround.L * 0.8, VignetteGround.L * 0.8)
			y = maxf(y, 2.0) if end > 0.0 else minf(y, -2.0)
		var reach := (VignetteGround.A + 0.9) * sqrt(maxf(0.0, 1.0 - pow(y / VignetteGround.L, 2.0)))
		out[i][1] = Vector2(y * sx, reach * wing * sy)
	if MatchMotion.shaped():
		# On a traced boundary: a boundary umpire just over the real line at his spot along it (as the
		# vignette's stand 0.9 m outside its ellipse), a goal umpire just behind the real goal line, a field
		# umpire inside the real line.
		for i in range(out.size()):
			var at: Vector2 = out[i][1]
			match str(out[i][0]):
				"boundary":
					var side := signf(at.y) if at.y != 0.0 else 1.0
					at.y = side * (MatchMotion.edge_y(at.x, side) + 0.9)
				"goal":
					at.x = signf(at.x) * (MatchMotion.GOAL_X + 0.5)
				_:
					at = MatchMotion.clamp_to_oval(at, 3.0)
			out[i][1] = at
	return out


## Each umpire runs toward his spot for where the ball is now (at most UMP_SPEED), jogging
## while he moves and facing the ball when he stands. Goal umpires stay on their lines.
## At a stoppage one of them takes the ball (_stoppage_umpire): the field umpire nearest the
## centre for a centre bounce, the nearest field umpire for a ball-up, the boundary umpire on
## that wing for a throw-in. He goes to his mark (_stoppage_mark), has the ball in his hands
## (_umpire_ball) and puts it in play with the bounce clip the director passed (rule 2.75):
## the whole clip for a centre bounce, timed so the ball hits the turf on the bounce; only its
## lift of the ball, at speed, for a ball-up or a throw-in (no throw clip exists yet).
const UMP_SPEED := 7.0
## The umpire taking a stoppage runs to his mark at a sprint.
const UMP_SPRINT := 8.5
## Faster than this (m/s) an umpire jogs; slower, he stands and faces.
const UMP_RUN_FROM := 1.4
## The bounce clip an umpire taking a stoppage plays.
const UMP_CLIP := "umpire_bounce_01"
## umpire_bounce_01, measured (tools/oval3d/probe_umpire_clip.gd): the ball leaves his hands at
## T_REL and is on the turf at T_HIT, BOUNCE_REACH metres in front of where he started.
const UMP_T_REL := 1.87
## Seconds into the bounce clip the ball is on the turf.
const UMP_T_HIT := 1.96
## Metres in front of where he started the bounced ball lands.
const UMP_BOUNCE_REACH := 2.4
## Up to here (the ball lifted to his chest) he may stand and wait for a late set-up.
const UMP_T_HOLD := 0.4
## The latest a bounce clip starts: the ball overhead, about to come down (after a cut).
const UMP_T_LATEST := 1.6
## A set-up's estimated time left, as the bounce clip trusts it (_bounce_in).
const UMP_SETUP_TRUST := 0.7
## How much quicker than a turn in play he squares up within 3 m of his mark.
const UMP_SQUARE := 3.0
## A ball-up or throw-in: the lift of the ball from his chest, played at UMP_LIFT_RATE.
const UMP_T_LIFT := 0.45
## The boundary umpire's throw-in (Oval3DCrew.THROW_IN, keyed from 2025 broadcasts): from the
## ball at his chest he lets it go overhead at THROW_T_REL, timed to the director's throw-in (its
## `in`, right to a frame once `sure`): he starts as soon as it could go in (`soonest`) and waits
## at the bottom of his dip until it is going.
const THROW_T_REL := 1.45
## The bottom of the dip, held from THROW_T_BOTTOM to THROW_T_DRIVE in the clip.
const THROW_T_BOTTOM := 0.75
## Seconds into the throw-in clip the dip ends and the throw drives up.
const THROW_T_DRIVE := 1.0
## At most this much quicker than the broadcast's pace (a quicker throw's arms snap); a throw still
## short of letting go keeps the ball in his hands until he does (_umpire_clip).
const THROW_RATE_MAX := 1.6
## Director seconds per real second last frame (2 through the pauses).
var _ump_tempo := 1.0
## How fast the lift clip plays for a ball-up or a throw-in.
const UMP_LIFT_RATE := 2.0
## After a throw-up he backs off to clear room for the ruckmen (director 2026-12-04: "umpire shoot
## quickly jog backwards after he tosses it up, clearing room for the ruckmen to clash"; the 2026
## Grand Final at 04:11: he starts back about half a second after letting go, facing the ball, and is
## 3-4 m clear by the tap). Seconds after the ball leaves his hand that he starts back.
const UMP_BACK_WAIT := 0.5
## Metres behind his mark, straight away from the ball, that he backs off to.
const UMP_BACK_DIST := 3.5
## His pace backing off: the backpedal's top (Oval3DAnim.BACK_TO).
const UMP_BACK_SPEED := Oval3DAnim.BACK_TO
## Seconds ahead an umpire sees a player coming and starts to bend his line (director
## 2026-12-05, "3 s before": closing at 8 m/s he starts curving about 25 m out).
const UMP_AHEAD := 3.0
## On his mark within this many metres; the ball comes to his hands within UMP_TAKE of it.
const UMP_SET := 0.3
## The ball comes to his hands within this many metres of his mark.
const UMP_TAKE := 2.5
## The ball goes from where it was to his hands (picked up) over UMP_PICK seconds, and from his
## hands onto the director's flight (let go) over UMP_LET_GO. Picked up, it moves with his hands
## while the gap closes: blended from where it lay, a ball-up's ball lagged his hands as the lift
## clip started and jumped up to 0.66 m in a frame (test_match_visual, 2026-11-21).
const UMP_PICK := 0.3
## ...or longer for a ball further off: the gap closes at most this many metres a match second.
const UMP_PICK_RATE := 3.0
## Seconds the ball takes from his hands onto the director's flight.
const UMP_LET_GO := 0.2
## From the end of a clip to his stand.
const UMP_BLEND_OUT := 0.4

## The umpire taking the stoppage (index in umpires); -1 when none.
var _ump_job := -1            # the umpire taking the stoppage (index in umpires)
## The umpires have been put on their first spots.
var _ump_placed := false      # the umpires have been put on their first spots
## The picture has just cut away (umpires_after_cut).
var _ump_cut := false         # the picture has just cut away (umpires_after_cut)
## This frame the umpires were put straight on their spots.
var _ump_snapped := false     # ...and this frame the umpires were put on their spots
## The director's time last frame; -1 before the first.
var _ump_time := -1.0         # the director's time last frame
## The director seconds of the last frame that moved.
var _ump_step := 1.0 / 30.0   # the director seconds of the last frame that moved
## The ball is in the job umpire's hands this frame.
var _ump_ball := false        # the ball is in his hands this frame
## Seconds since he took the ball (the pick-up blend); -1 when not blending.
var _ump_pick := -1.0         # seconds since he took it (the pick-up blend)
## How long the pick-up blend takes.
var _ump_pick_len := UMP_PICK # ...and how long it takes
## The ball's gap from his hands when he took it.
var _ump_from := Vector3.ZERO # the ball's gap from his hands when he took it
## The ball's gap from his hands as he lets it go, easing out.
var _ump_off := Vector3.ZERO  # let go: his hands less the director's ball, easing out
## Seconds since he let the ball go; -1 when not easing.
var _ump_off_t := -1.0
## A bounce: where the ball left his hands.
var _ump_hit_from := Vector3.ZERO  # a bounce: where the ball left his hands
## The spot of the stoppage whose ball he has put in play; INF when none.
var _ump_gone := Vector2.INF  # the stoppage (its spot) whose ball he has put in play; INF none
## The umpire who paid the free being taken (index in umpires); -1 when none.
var _ump_free := -1           # the umpire who paid the free being taken (index in umpires): boundary for out of bounds
## The event of the free _ump_free paid; -1 when none.
var _ump_free_k := -1         # ...and that free's event


## The umpire who takes stoppage `st` (director.stoppage_now), -1 for none. Kept for the whole
## stoppage once chosen; a clip being played keeps its man until it ends.
func _stoppage_umpire(st: Dictionary) -> int:
	if st.is_empty():
		return -1
	if _ump_job >= 0:
		return _ump_job
	var at: Vector2 = st["at"]
	var want := "boundary" if str(st["kind"]) == "throwin" else "field"
	var best := -1
	var best_d := INF
	for u in umpires:
		if str(u["role"]) != want or (u as Dictionary).has("clip"):
			continue
		var n: Node3D = u["node"]
		var d := Vector2(n.position.x, n.position.z).distance_to(at)
		if d < best_d:
			best_d = d
			best = int(u["k"])
	return best


## At a free kick the field umpire nearest its mark (for a ball out of bounds, the boundary
## umpire, who is on that wing; never one taking a stoppage) runs in and
## stands FREE_SIDE metres off it, across the ground toward the middle, watching the mark until
## the ball is kicked or the taker plays on (director.free_now). The real umpire also signals
## the free; no clip exists for that yet (art freeze, 2026-11-21).
const FREE_SIDE := 2.5


## The umpire who stands at free fr (index in umpires); kept for the same free once chosen, -1 when none.
func _free_umpire(fr: Dictionary) -> int:
	if fr.is_empty():
		_ump_free = -1
		_ump_free_k = -1
		return -1
	if _ump_free >= 0 and _ump_free_k == int(fr["k"]):
		return _ump_free
	var at: Vector2 = fr["at"]
	var want := "boundary" if str(fr.get("kind", "")) in ["out_on_full", "last_disposal"] else "field"
	var best := -1
	var best_d := INF
	for u in umpires:
		if str(u["role"]) != want or (u as Dictionary).has("clip") or int(u["k"]) == _ump_job:
			continue
		var n: Node3D = u["node"]
		var d := Vector2(n.position.x, n.position.z).distance_to(at)
		if d < best_d:
			best_d = d
			best = int(u["k"])
	_ump_free = best
	_ump_free_k = int(fr["k"])
	return best


## Where the free's umpire stands: FREE_SIDE metres off the mark, toward the middle of the ground.
func _free_spot(at: Vector2) -> Vector2:
	return at + Vector2(0.0, -FREE_SIDE if at.y > 0.0 else FREE_SIDE)


## [mark, facing] for the umpire taking stoppage `st`: a centre bounce from BOUNCE_REACH back
## across the ground (the rucks come in from up and down the ground, never through his run); a
## ball-up just off the ball; a throw-in just over the line, his back to the play, as the boundary
## umpires throw it in.
func _stoppage_mark(st: Dictionary) -> Array:
	var at: Vector2 = st["at"]
	match str(st["kind"]):
		"bounce":
			return [at - Vector2(0.0, UMP_BOUNCE_REACH), Vector2(0.0, 1.0)]
		"throwup":
			return [at - Vector2(0.0, 0.6), Vector2(0.0, 1.0)]
		_:
			var out := MatchMotion.fence_normal(at) if at.length() > 0.0 else Vector2(0.0, 1.0)
			return [at + out * 0.6, out]


## Moves every umpire for this frame in the director's time, as the lines above UMP_SPEED say.
func _move_umpires(frame_dt: float) -> void:
	if umpires.is_empty():
		return
	# The umpires move in the director's time, as the players do: double speed through real
	# footy's pauses (rule 2.93), still while the play is held for a replay (rule 2.96).
	var dt := clampf(director.time - _ump_time, 0.0, 0.5) if _ump_time >= 0.0 else frame_dt
	_ump_time = director.time
	if dt > 0.0:
		_ump_step = dt
	# Director seconds to a real one (2 through the pauses, rule 2.93): a throw-in keeps real time.
	if dt > 0.0 and frame_dt > 0.0:
		_ump_tempo = dt / frame_dt
	var spots := _umpire_spots()
	var bp: Vector2 = director.ball["pos"]
	var st: Dictionary = director.stoppage_now()
	var flying := str(director.ball.get("mode", "")) == "flight"
	if st.is_empty() and (_ump_job < 0 or not (umpires[_ump_job] as Dictionary).has("clip")):
		_ump_job = -1
	if st.is_empty() or (st["at"] as Vector2) != _ump_gone:
		_ump_gone = Vector2.INF
	if not st.is_empty():
		_ump_job = _stoppage_umpire(st)
	var fr: Dictionary = director.free_now() if st.is_empty() else {}
	var paid := _free_umpire(fr)
	var held := false
	var first := (not _ump_placed or _ump_cut) and not st.is_empty()
	_ump_placed = _ump_placed or first
	_ump_cut = false
	_ump_snapped = first
	_goal_signals()
	# The play the umpires keep clear of: every man, and the ball while it is loose.
	var play := []
	for t in director.tokens:
		play.append([t["pos"], t["vel"]])
	if str(director.ball.get("mode", "")) == "loose":
		play.append([bp, Vector2.ZERO])
	for u in umpires:
		var node: Node3D = u["node"]
		var ap: AnimationPlayer = u["anim"]
		var k := int(u["k"])
		# Still in a clip or a routine (the players' steering reads his velocity).
		u["vel"] = Vector2.ZERO
		if u.has("routine"):
			# A goal umpire's flags after his signal: his own, in real time.
			Oval3DGoalUmpire.step(self, u, frame_dt)
			continue
		if u.has("clip"):
			# A score's signal and a throw-in keep real time: they are the umpire's own, not the
			# play's, and the pauses run at double speed (rule 2.93); the throw is timed to the
			# director's in real seconds (_ump_tempo).
			var own_dt := frame_dt if str((u["clip"] as Dictionary).get("kind", "")) in ["signal", "throw"] else dt
			held = _umpire_clip(u, st, own_dt) or held
			if u.has("flag"):
				# Flags still out from the last score as he signals this one.
				Oval3DGoalUmpire.cloth(u, frame_dt)
			continue
		if u.has("flag") and signf((spots[k][1] as Vector2).x) != float(u["flag"]["end"]):
			# The goal umpires have changed ends: his flags are kept at this end's post now.
			Oval3DGoalUmpire.set_end(self, u, signf((spots[k][1] as Vector2).x))
		if u.has("out") and _umpire_blend_out(u, dt):
			continue
		var at := Vector2(node.position.x, node.position.z)
		var want: Vector2 = spots[k][1]
		var face := Vector2.ZERO
		var job := k == _ump_job and not st.is_empty()
		# Backing off after his throw-up (UMP_BACK_WAIT): he stays back facing the ball until it
		# has left the contest, a player holding it (director 2026-12-05, "Hold, then go wide":
		# not jogging back in toward the rucks), then goes round the pack to his spot; a new
		# stoppage ends it.
		var backing := false
		if u.has("back"):
			var b: Dictionary = u["back"]
			var same := not st.is_empty() and (st["at"] as Vector2) == (b["at"] as Vector2)
			if at.distance_to(b["to"]) < UMP_SET:
				b["done"] = true
			if (not st.is_empty() and not same) or (st.is_empty() and b.has("done")
					and str(director.ball.get("mode", "")) == "held"):
				u.erase("back")
			else:
				backing = true
				job = false
				want = at if director.time - float(b["t0"]) < UMP_BACK_WAIT else b["to"]
				face = b["face"]
		if job:
			var m := _stoppage_mark(st)
			want = m[0]
			face = m[1]
		var paying := k == paid
		if paying:
			want = _free_spot(fr["at"])
		if first:
			# The first picture (the opening bounce), or the first after a cut: everyone already
			# on his spot.
			at = want
			if face != Vector2.ZERO:
				node.rotation.y = atan2(face.x, face.y)
		var step := want - at
		var vel := Vector2.ZERO
		# He runs wide of the play (director 2026-12-05): he sees the players and the loose ball
		# UMP_AHEAD out and bends his line just enough to pass MatchMotion.UMP_ROOM clear of each
		# (MatchMotion.clear_course), turning no harder than braking; with no line clear he slows,
		# then waits ("Keep slowing"). He sets off already on his clear line (director "Looks right"
		# to umpire_hold_then_wide_v4); clear, he comes back to his spot. Not on the way to his
		# stoppage mark or a free's spot, nor backing off: the ball is his there.
		var off: Vector2 = u.get("off", Vector2.ZERO)
		var free := false
		if dt > 0.0 and step.length() > 0.05:
			var go := step.limit_length((UMP_BACK_SPEED if backing else UMP_SPRINT if job or paying else UMP_SPEED) * dt) / dt
			var aim := go
			if not (job or paying or backing):
				free = true
				aim = MatchMotion.clear_course(at, go, play, MatchMotion.UMP_ROOM, UMP_AHEAD, signf(go.cross(go + off)))
			if free and not u.get("free", false):
				# Setting off (from his mark, his back-off or standing): already on his clear line.
				off = aim - go
			# Off his straight run no quicker than braking, as the players' steering (MatchMotion.AVOID_MAX).
			off = off.move_toward(aim - go, MatchMotion.AVOID_MAX * dt)
			vel = go + off
			at += vel * dt
		else:
			off = Vector2.ZERO
		u["free"] = free
		u["off"] = off
		u["vel"] = vel
		node.position = Vector3(at.x, 0.0, at.y)
		var speed := vel.length()
		var clip := "idle"
		var rate := 1.0
		# Turning at a pivot's pace, as the players do (Oval3DAnim.TURN).
		var turn := Oval3DAnim.TURN * dt if dt > 0.0 else PI
		var on_mark := job and at.distance_to(want) < UMP_SET
		if job and at.distance_to(want) < 3.0:
			# Squaring up on his mark: quicker than a turn in play, so he is set in time.
			turn *= UMP_SQUARE
		if backing and speed > 0.05:
			# Backing off facing the ball: the backpedal, or a walk backwards when slow.
			node.rotation.y = rotate_toward(node.rotation.y, atan2(face.x, face.y), turn)
			clip = "backstep" if speed < Oval3DAnim.BACKSTEP_TO else "backpedal"
			rate = clampf(speed / anim.loop_speed(clip, u), Oval3DAnim.RATE_MIN, Oval3DAnim.RATE_MAX)
		elif speed > UMP_RUN_FROM and not on_mark:
			node.rotation.y = rotate_toward(node.rotation.y, atan2(vel.x, vel.y), turn)
			clip = "jog"
			rate = clampf(speed / anim.loop_speed("jog", u), Oval3DAnim.RATE_MIN, Oval3DAnim.RATE_MAX)
		else:
			var to := face if face != Vector2.ZERO else bp - at
			if to.length() > 0.5 or face != Vector2.ZERO:
				node.rotation.y = rotate_toward(node.rotation.y, atan2(to.x, to.y), turn)
		var ball_near := bp.distance_to(st["at"]) < UMP_TAKE if job else false
		# Once he has put this stoppage's ball in play it is the ruckmen's: at the top of a bounce
		# or a throw-up the director holds it dead at their hands' height for the tap, right over
		# his mark, and he must not take it back (bug bash 2026-11-23: it was drawn back in his
		# hands, or on the turf mid-bounce, for a frame before the tap).
		if on_mark and ball_near and not flying and _ump_gone == Vector2.INF:
			# On his mark with the ball: it is in his hands, held at his chest (the clip's
			# first frame) until he puts it in play.
			held = true
			var throw := str(st["kind"]) == "throwin" and ap.has_animation(Oval3DCrew.THROW_IN)
			if ap.current_animation != UMP_CLIP:
				ap.play(UMP_CLIP, 0.25)
			ap.seek(0.0, false)
			ap.advance(maxf(dt, 1e-4))
			var going := _bounce_in(st)
			if throw and float(st.get("soonest", INF)) / _ump_tempo <= THROW_T_REL:
				# The ball may go in as soon as his throw could get it away: he starts, and waits
				# at the bottom of his dip until it is sure to (_umpire_clip keeps time with it).
				# From his hold (the ball at his chest, as the throw starts) into the throw; when
				# the ball goes in sooner than his whole throw takes even quickened (a quick
				# restart late in a match), into its dip part-way, never past the bottom.
				var real_in := float(st["in"]) / _ump_tempo if bool(st.get("sure", false)) else INF
				var t0 := clampf(THROW_T_REL - real_in * THROW_RATE_MAX, 0.0, THROW_T_BOTTOM)
				ap.play(Oval3DCrew.THROW_IN, 0.2 if t0 > 0.0 else 0.1)
				ap.seek(t0, true)
				u["clip"] = {"kind": "throw", "t": t0, "rate": 1.0, "end": ap.current_animation_length}
				continue
			var squared := face == Vector2.ZERO or absf(angle_difference(node.rotation.y, atan2(face.x, face.y))) < 0.3
			if str(st["kind"]) == "bounce" and is_finite(going) and squared:
				# The bounce is coming: the clip starts, and keeps time with it (_umpire_clip).
				# With less time than the whole wind-up (a set-up takes about a second once the
				# ball is back), he starts into it, the ball already lifted.
				var t0 := clampf(UMP_T_HIT - going, 0.0, UMP_T_LATEST)
				u["clip"] = {"kind": "bounce", "t": t0, "rate": 1.0,
						"end": ap.current_animation_length, "at": st["at"]}
				ap.seek(t0, true)
			continue
		if ap.current_animation != clip:
			ap.play(clip, 0.2)
			ap.seek(fmod(float(k) * 1.37, ap.current_animation_length), false)
		ap.advance(maxf(dt * rate, 1e-4))
	# Where the umpires are and how they move, for the players' steering (MatchMotion.avoid).
	var seen := []
	for u in umpires:
		var un: Node3D = u["node"]
		if un.visible:
			seen.append([Vector2(un.position.x, un.position.z), u.get("vel", Vector2.ZERO)])
	director.umpires = seen
	# The ball left the job umpire's hands this frame (a ball-up or throw-in going up): his
	# arms lift it, at speed.
	if not held and _ump_ball and _ump_job >= 0 and flying:
		var u: Dictionary = umpires[_ump_job]
		if not u.has("clip"):
			u["clip"] = {"kind": "lift", "t": 0.0, "rate": UMP_LIFT_RATE, "end": UMP_T_LIFT}
		if not st.is_empty() and str(st["kind"]) == "throwup" and not u.has("back"):
			# A throw-up away: he will back off from his mark (UMP_BACK_WAIT).
			var m := _stoppage_mark(st)
			u["back"] = {"t0": director.time, "at": st["at"], "face": m[1],
					"to": (m[0] as Vector2) - (m[1] as Vector2) * UMP_BACK_DIST}
	_umpire_ball_state(held)


## A score signalled: once the ball has crossed the line (the director's emit), the goal umpire
## at that end turns to the ground and signals it, a goal with both index fingers (the right arm
## straight out at the shoulder, the left hand at the waist) or a behind with one (2025 AFL
## broadcasts). Once per score.
func _goal_signals() -> void:
	var shot := director.shot_now()
	if shot.is_empty() or not str(shot.get("phase", "")) in ["emit", "celebrate"]:
		return
	var to: Vector2 = shot["to"]
	for u in umpires:
		if str(u.get("role", "")) != "goal" or u.has("clip") or int(u.get("signalled", -1)) == int(shot["k"]):
			continue
		var node: Node3D = u["node"]
		if signf(node.position.x) != signf(to.x):
			continue
		u["signalled"] = int(shot["k"])
		# Still at his flags from the last score: he leaves off and signals this one where he is.
		# With both flags still out a goal is waved with them (his hands are full for the
		# signal); a behind's one arm points with its flag.
		Oval3DGoalUmpire.stop(u)
		if not u.has("home"):
			u["home"] = Vector2(node.position.x, node.position.z)
		var ap: AnimationPlayer = u["anim"]
		var clip := Oval3DCrew.GOAL_SIGNAL if bool(shot["goal"]) else Oval3DCrew.BEHIND_SIGNAL
		if bool(shot["goal"]) and Oval3DGoalUmpire.holding(u) == 2:
			clip = Oval3DCrew.GOAL_WAVE
		if not ap.has_animation(clip):
			return
		u.erase("out")
		# Out of his stand; out of a wave with his flags (they come down at a hand's pace).
		ap.play(clip, 0.45 if Oval3DGoalUmpire.holding(u) > 0 else 0.15)
		ap.seek(0.0, false)
		# Facing up the ground, to the field umpires: turned to it as he signals (_umpire_clip).
		u["clip"] = {"kind": "signal", "t": 0.0, "rate": 1.0, "end": ap.current_animation_length,
				"goal": bool(shot["goal"]), "yaw": atan2(-node.position.x, -node.position.z)}


## One frame of an umpire's one-off clip (a bounce, or the lift of a ball-up or throw-in). True
## while the ball is still his (in his hands, or on its way from them to the turf at a bounce).
func _umpire_clip(u: Dictionary, st: Dictionary, dt: float) -> bool:
	var c: Dictionary = u["clip"]
	var ap: AnimationPlayer = u["anim"]
	var before := float(c["t"])
	var bouncing := str(c["kind"]) == "bounce"
	var rate := float(c["rate"])
	if bouncing and before < UMP_T_HIT:
		# Keeping time with the director's bounce (its set-up time is an estimate that firms as
		# the players reach their spots): the ball is on the turf when he bounces it. While it is
		# still far off he holds the ball at his chest, before the run in.
		var going := _bounce_in(st)
		var need := UMP_T_HIT - before
		rate = clampf(need / maxf(going, 0.02), 0.0 if before < UMP_T_HOLD else 0.3, 5.0)
	elif bouncing:
		# After the ball hits the turf, the follow-through runs at the take's own speed.
		rate = 1.0
	var throwing := str(c["kind"]) == "throw"
	if throwing and before < THROW_T_REL:
		# Keeping time with the director's throw-in: let go as the ball goes up. Once the pack
		# has gone (the ball already in flight) he gets it away at once.
		var going := float(st.get("in", 0.0)) if str(st.get("kind", "")) == "throwin" else 0.0
		going = maxf(going - _ump_step, 0.0) / _ump_tempo
		# Down into the dip at the take's pace or quicker; at the bottom (where the broadcasts'
		# umpires pause) he waits as long as the ball needs; the drive up never stalls.
		var lo := 1.0 if before < THROW_T_BOTTOM else (0.0 if before < THROW_T_DRIVE else 0.6)
		rate = clampf((THROW_T_REL - before) / maxf(going, 0.02), lo, THROW_RATE_MAX)
	elif throwing:
		rate = 1.0
	c["t"] = before + dt * rate
	if c.has("yaw"):
		var n: Node3D = u["node"]
		n.rotation.y = rotate_toward(n.rotation.y, float(c["yaw"]), Oval3DGoalUmpire.TURN_RATE * dt)
	if float(c["t"]) >= float(c["end"]):
		if str(c["kind"]) == "signal" and u.has("flag"):
			# Signalled: on to his flags (Oval3DGoalUmpire), from where the signal left him.
			u.erase("clip")
			Oval3DGoalUmpire.start(u, bool(c.get("goal", true)), u["home"])
			return false
		_end_umpire_clip(u)
		return false
	# Advanced, never sought: a seek would leave the blend in from his stand where it was.
	ap.advance(float(c["t"]) - before)
	if throwing:
		# His until the director throws it up: on time his hands are overhead letting it go; when
		# the throw came too soon for the whole of his (a quick restart late in a match) it leaves
		# his hands as they drive up (_umpire_let_go eases it onto its flight), never stuck in
		# them while it should be in the air.
		if str(director.ball.get("mode", "")) == "flight":
			c["flown"] = true
		return not c.get("flown", false)
	if not bouncing:
		return false
	if float(c["t"]) < UMP_T_REL:
		return true
	if before < UMP_T_REL:
		_ump_hit_from = _umpire_hands(u)
	# Out of his hands and onto the turf where the director bounces it, and there until the
	# director's bounce takes it up (a frame or two when his clip runs ahead of it). Once it has
	# gone up it is never his again in this clip: at the top of the bounce the director holds it
	# dead at the ruckmen's hands for the tap, and it was pulled back to the turf for a frame
	# (bug bash 2026-11-23).
	if str(director.ball.get("mode", "")) == "flight":
		c["up"] = true
	return not bool(c.get("up", false))


## Director seconds to the bounce of stoppage `st` for the umpire's clip to keep time with, less
## one frame: exact in the wait before it; while the players set, the estimate cut by
## UMP_SETUP_TRUST (a set-up mostly ends sooner than its estimate, and the clip slows more
## gracefully than it hurries).
func _bounce_in(st: Dictionary) -> float:
	if str(st.get("kind", "")) != "bounce":
		return 0.0
	var going := float(st["in"])
	going = going if bool(st.get("sure", false)) else going * UMP_SETUP_TRUST
	# Aimed a frame early: the last picture before the bounce has the ball on the turf.
	return maxf(going - _ump_step, 0.0)


## The clip is over: back to his stand, blended over UMP_BLEND_OUT, his body left where the clip
## took it (the bounce runs him in two metres): as the pose blends from the clip's to his stand,
## he is carried forward by as much, so his hips never slide back (_umpire_blend_out).
func _end_umpire_clip(u: Dictionary) -> void:
	var ap: AnimationPlayer = u["anim"]
	var skel: Skeleton3D = u["skel"]
	var node: Node3D = u["node"]
	var hips := to_local(skel.global_transform * skel.get_bone_global_pose(_pelvis(u)).origin)
	ap.play("idle", UMP_BLEND_OUT)
	ap.seek(fmod(float(u["k"]) * 1.37, ap.current_animation_length), false)
	u["out"] = {"base": node.position, "by": Vector3(hips.x - node.position.x, 0.0, hips.z - node.position.z), "t": 0.0}
	u.erase("clip")


## One frame of the blend out of a clip (_end_umpire_clip). False once it is over.
func _umpire_blend_out(u: Dictionary, dt: float) -> bool:
	var o: Dictionary = u["out"]
	o["t"] = float(o["t"]) + dt
	var w := clampf(float(o["t"]) / UMP_BLEND_OUT, 0.0, 1.0)
	(u["node"] as Node3D).position = (o["base"] as Vector3) + (o["by"] as Vector3) * w
	(u["anim"] as AnimationPlayer).advance(maxf(dt, 1e-4))
	if w >= 1.0:
		u.erase("out")
		return false
	return true


## Between an umpire's palms (as _hold_ball finds a player's), in the scene's frame.
func _umpire_hands(u: Dictionary) -> Vector3:
	var palms := _umpire_palms(u)
	return (palms[0] + palms[1]) * 0.5


## An umpire's two palms in the scene's frame, each 60% along his hand bone.
func _umpire_palms(u: Dictionary) -> Array:
	var skel: Skeleton3D = u["skel"]
	var gt := skel.global_transform
	var out := []
	for k in range(2):
		var pose := skel.get_bone_global_pose(u["hands"][k])
		out.append(gt * (pose.origin + pose.basis.y.normalized() * float(u["hand_len"][k]) * 0.6))
	return out


## Whether the job umpire has the ball this frame, and the blends in and out of his hands.
func _umpire_ball_state(held: bool) -> void:
	if held and not _ump_ball:
		# Just after a cut he has it already; in play he takes it over UMP_PICK.
		_ump_pick = -1.0 if _ump_snapped else 0.0
		_ump_from = Vector3.ZERO
		_ump_pick_len = UMP_PICK
		if _ump_job >= 0 and ball != null:
			var hands := _umpire_hands(umpires[_ump_job])
			_ump_from = ball.global_position - hands  # the gap from his hands
			_ump_pick_len = maxf(UMP_PICK, _ump_from.length() / UMP_PICK_RATE)
	if not held and _ump_ball and ball != null:
		_ump_off_t = 0.0
		_ump_off = ball.global_position
		var st: Dictionary = director.stoppage_now()
		if not st.is_empty():
			_ump_gone = st["at"]
	_ump_ball = held


## Just after an umpire lets the ball go, the gap between his hands and the director's ball
## (already placed this frame) eases out over UMP_LET_GO: it leaves his hands, never jumps.
func _umpire_let_go(dt: float) -> void:
	if _ump_off_t < 0.0 or dt <= 0.0 or _ump_ball:
		return
	if _ump_off_t == 0.0:
		_ump_off = _ump_off - ball.global_position
	_ump_off_t += dt
	var u := clampf(_ump_off_t / UMP_LET_GO, 0.0, 1.0)
	ball.global_position += _ump_off * (1.0 - u) * (1.0 - u)
	if u >= 1.0:
		_ump_off_t = -1.0


## Puts the ball where the umpire has it (his hands, or falling from them to the turf at a
## bounce) and returns true; false when no umpire has it.
func _umpire_ball(dt: float) -> bool:
	if not _ump_ball or _ump_job < 0:
		return false
	var u: Dictionary = umpires[_ump_job]
	var c: Dictionary = u.get("clip", {})
	var want := _umpire_hands(u)
	if str(c.get("kind", "")) == "bounce" and float(c["t"]) >= UMP_T_REL:
		var at: Vector2 = c["at"]
		var turf := global_transform * Vector3(at.x, BALL_R, at.y)
		var f := clampf((float(c["t"]) - UMP_T_REL) / (UMP_T_HIT - UMP_T_REL), 0.0, 1.0)
		var st: Dictionary = director.stoppage_now()
		if str(st.get("kind", "")) == "bounce" and float(st["in"]) <= _ump_step * 1.05:
			# The director bounces it next frame: it is on the turf now.
			f = 1.0
		want = _ump_hit_from.lerp(turf, f)
		_ump_pick = -1.0
	if _ump_pick >= 0.0:
		if dt > 0.0:
			_ump_pick += dt
		var f := clampf(_ump_pick / _ump_pick_len, 0.0, 1.0)
		# The gap it started at eases shut while it moves with his hands: a hand moving fast
		# as the clip starts never leaves the ball behind. Never through the turf: as he bends to
		# a ball lying on it his hands drop, and the gap carried it under (bug bash 2026-11-23).
		want += _ump_from * (1.0 - f * f * (3.0 - 2.0 * f))
		want.y = maxf(want.y, global_position.y + BALL_R)
		if f >= 1.0:
			_ump_pick = -1.0
	ball.global_position = want
	if str(c.get("kind", "")) != "bounce" or float(c["t"]) < UMP_T_REL:
		# Its long axis across his hands, as a player holds it.
		var palms := _umpire_palms(u)
		var across: Vector3 = palms[1] - palms[0]
		if across.length() > 0.01 and absf(across.normalized().dot(Vector3.UP)) < 0.99:
			ball.look_at(ball.global_position + across, Vector3.UP)
	return true


## A plain material of colour c.
func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m
