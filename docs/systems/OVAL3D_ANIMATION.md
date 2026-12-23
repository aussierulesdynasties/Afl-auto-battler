# 3D match animation and ceremonies

## What it is for the player

When you watch a match in 3D, every footballer moves with motion-capture clips: he walks, backpedals, runs, carries the ball, kicks, handballs, marks, scoops up a loose ball and tackles, with the ball in his hands at the right moment. A hurt player falls, lies there, gets up and walks or is helped off with his trainers. Trainers run drinks out, runners come on after a goal, and goal umpires wave their flags. After the siren, the full-time sheet lands with motion. A Grand Final first opens the premiership ceremony in the premiers' colours. All of it is presentation: none of it changes a result.

## Files

- `scripts/ui/match/Oval3DAnim.gd`: the players' animation controller. Picks each man's clip, facing and rate, plays tackles, kicks, handballs, marks and scoops, and plants feet.
- `scripts/ui/match/Oval3DInjury.gd`: an in-match injury on the 3D oval: fall, lie, get up, walk or be helped off.
- `scripts/ui/match/Oval3DCrewMotion.gd`: the clubs' trainers and runners (drinks, runner after a goal, trainers out to a hurt man).
- `scripts/ui/match/Oval3DGrip.gd`: a skeleton modifier that closes a hand round a held bottle.
- `scripts/ui/match/Oval3DGoalUmpire.gd`: the goal umpire's flag routine after a score.
- `scripts/ui/match/ClipLimits.gd`: holds the broadcast-made clips inside real joint limits.
- `scripts/ui/match/FullTimeMotion.gd`: the full-time sheet's motion (2D UI).
- `scripts/ui/match/PremiershipCeremony.gd`: the Grand Final premiership ceremony (2D UI overlay).

## How it works

**Controller contract (Oval3D).** `Oval3D::build` makes `Oval3DAnim.new(director, players)`, sets `director.want_contacts = true`, then makes `Oval3DCrewMotion` (`build`) and `Oval3DInjury` (`load_clips` on the first figure). `PitchView::_sync_3d` calls `Oval3D::sync(dt)` each frame, which runs in this order:

1. `Oval3DAnim::frame(dt)`: advances the animation clock, clears `MatchDirector.lying_spots`, and starts a tackle's two-man clip when `MatchDirector.tackle_ahead()` says one is close enough (using `chasing_down()` / `run_down_due()` for run-down tackles). A run-down that knocks the ball loose (`run_down_spills()`) starts its own take, `tackle_rundown_01`, in `_film_tackle`: from where the carrier has as far to run as he runs in it, and the take then leads the chase (`lead_run_down`), so the tackle lands as his hands lose the ball. Both men are up 2.0 s after it (`up_in` in `tackle_pairs.json`; director 23 Dec 2026: "2.0 s"); every other take has them up in 1.5 s (`UP_IN`, his 17 Nov rule). Then every running pair is advanced (`_advance`, `_follow`).
2. Each entry of `MatchDirector.contacts` (filled by `MatchDirector::_contact`) goes through `Oval3D::anim_event` to `Oval3DAnim::event(i, kind, at, other)`, then the list is cleared.
3. `Oval3DInjury::step`, then `Oval3D::_move_umpires` (which drives `Oval3DGoalUmpire`), then `Oval3DCrewMotion::step`.
4. Per player: on an interchange, `Oval3DInjury::hand_off` (hurt man) or `Oval3D::_send_off`, then `Oval3DAnim::run_on`. A slot that `Oval3DInjury::owns` is skipped. Otherwise the node is placed at its token's spot and `Oval3DAnim::step(i, p, holder, pos, vel, dt)` poses him.
5. The ball: `Oval3DAnim::launch_pending` / `launching`, `caught`, `ball_at`, `ball_axis` and `catch_at` tell `Oval3D` where to draw the ball while a kick, handball or mark clip owns it. Off a boot (`off_boot`) it leaves at the flight's own speed and goes end over end (`Oval3D.TUMBLE`, the rate in the film of the run-in drop punt); a snapped ball spins on the tilt and at the rate of its own film (`Oval3D._snap_spin`, mirrored off a left boot).

The picture runs `MatchDirector.TEMPO` times the director's movement clock; `Oval3DAnim::step` measures each man's drawn pace from how his node moved (`_pace`).

**Oval3DAnim::step.** In order: a man in a tackle pair is posed by `_step_pair`. A scoop or move clip in progress is played by `_step_once`. A man back from a tackle runs his gap closed (`GAP_CLOSE` to `GAP_MAX`, round the other man via `_round`), and anyone is stepped round a man lying down (`_step_round`). Otherwise he stands (`idle`, facing the ball), runs (`jog`, or `carry` with the ball), or, off the ball and slower than `RUN_FROM`, takes a slow gait from `_gait` (walk, backstep, backpedal, shuffle, side-run, facing set by `GAIT_WAY`). The run rate is pace over `loop_speed` (measured off each loop's planted foot by `_measure_loop`), clamped to `RATE_MIN`..`RATE_MAX`. Turns are capped (`TURN`, `TURN_PLANTED`, `TURN_AIR`). Clip changes ease over `BLEND` (`_snap`, `_ease`). `_plant` holds planted feet with a two-bone leg reach (`_reach`), and `_look_at_ball` turns neck and head (`LOOK`), easing on and off over `LOOK_EASE`; a carrier, and a kick solved off film, keep their clip's own head.

**Oval3DAnim::event.** `ground_ball` starts a scoop using `MatchDirector.SCOOPS` (`scoop_from`, `scoop_yaw`, `scoop_lead`). `kick`, `handball` and `mark` either arrive on a clip already steering to the touch (`_arrive`) or, with no warning, start one `CATCH_UP_MAX` before contact. `tackle` starts or marks the pair (`_start`). Other touches take a man out of a pair (`_leave`). Before a touch, `_move_due` starts a move clip from `MatchDirector.dispose_due` / `catch_due`, and `_steer` sets its rate (`MOVE_RATE_MIN`..`MOVE_RATE_MAX`) so the contact frame lands on the director's touch. The steering counts the frame still to be stepped, the run a kick starts out of keeps its own pace under the ease and falls in with the kick's stride (`_fit_stride`), a move's first pose and its contact pose are each drawn once (`step`, `_step_once`), and the ball leaves on the contact pose. After the contact the clip plays at `MOVE_SPEED` again, and at its end it runs on under the ease into the run, which joins at the place in its loop where his legs match (`_in_step`). The ground the clip left between him and his token is made up over `GAP_EASE` (`_close`), and a new clip may start before it is made up (never on a run back from a tackle or the bench), from the pose and the place on screen (`_snap`, `_start_move`). Tackle get-ups are timed by `UP_IN`, and lying bones are handed to the director (`_lying`).

**Oval3DInjury.** It reads `MatchDirector.hurt` and never writes to the director. After `MatchDirector.PULL_UP`, `_begin` starts a scene and asks `Oval3DCrewMotion::take_trainers` for `TRAINERS` trainers, or 1 when `MatchDirector.waits_for_trainers` is false. `_step_scene` runs the stages `fall`, `up`, `walk` against the director's `down` time. Clips come from `PLAN` and `WALK` by injury kind. Clip changes start from the best-matching pose (`_entry_t`, `_switch`). `_trainers` kneels them beside him, then walks them off with him, and `_help_off` poses two trainers with him through `Oval3DCrewMotion::carry`. `hand_off` moves the hurt man into a spare figure once his replacement has the slot, and `after_cut` clears one already replaced.

**Oval3DCrewMotion.** Trainers wait at `arc_spot`, `FENCE` m outside the boundary. During a set shot the nearest trainer runs a drink to a man `CLEAR` of the kicker; after a goal, trainers within `REACH` run drinks out, and each runner runs from `bench` to the man nearest the centre. `move_to` and `_move` play `jog` (rate from `Oval3DAnim.loop_speed`), `crew_walk` (`WALK_CLIP`) or a kneel pose. `_bottle` hangs a bottle in the right hand and adds an `Oval3DGrip`.

**Oval3DGoalUmpire.** `setup` / `set_end` stow the flags in a post's padding. `Oval3D::_goal_signals` calls `stop`/`holding`, and `Oval3D::_umpire_clip` calls `start` once his signal ends. `start` builds a step list (walk, turn, clip, stand) from `Oval3DCrew` clip names (`FLAGS_DRAW`, `GOAL_WAVE`, `FLAGS_FURL`, `BEHIND_FLAG`, `WALK_FLAGS`, `WALK`). `step` and `cloth` run each frame, and `in_replay` is called by `Oval3DBroadcast`.

**ClipLimits.** `Oval3D::_player` calls `ClipLimits::apply` once per clip. It clamps the elbows, knees, hands, feet, neck and head on every clip except those `kept` (jog, carry, idle, sprint, the gaits, `tackle_*`, the starts, stops and turns, `lead_mark_01`, `handball_jog_01`, `fend_off_*` and `speccy_*`), per `LIMITS` and `HINGE`.

**Clip sources, as the code names them.**
- `Oval3D.LOOPS_GLB` (= `PLAYER_GLB`, `res://assets/oval3d/player_mh.glb`): `jog`, `carry`, `idle`.
- `Oval3D.GAITS_GLB` (`res://assets/oval3d/gait_clips.glb`): the `ClipLimits.GAITS` loops.
- `Oval3DAnim.PAIRS` (`res://assets/oval3d/tackle_pairs.json`): the tackle takes. One marked `when` plays for that tackle only.
- `Oval3D.TACKLE_GLB` (`res://assets/oval3d/tackle_clips.glb`, private): `tackle_rundown_01_tackler` and `_tacklee`, a chase-down solved off film of a real tackle (director 23 Dec 2026: "Approved for the game"), with the filmed ball in `Oval3DAnim.TACKLE_BALL` (`tackle_ball.json`): in his hands up to the knock (`_film_held`), then its height, fall and spin as it comes out (`film_spill`), onto the line the match rolls it along. Both made by `tools/oval3d/film_tackle.py`; staged and filmed by `tools/visual/run_down_stage.gd` and `film_run_down.gd`. The match log has no run-downs until the players' brain writes them (`run_down` and `loose_to` on the tackle event).
- `Oval3D.BALL_GLB` (`res://assets/oval3d/ball_clips.glb`, private): `drop_punt_short_01` and `handball_stand_01`, Rokoko video mocap on the same rig (director 21 Dec 2026); `drop_punt_run_01`, a drop punt on the run solved off film of a real kick, and `drop_punt_run_01_left`, its mirror (director 22 Dec 2026); `set_shot_snap_01`, a set shot snap off a short run-up read off footage (director 22 Dec 2026), with `set_shot_snap_left_01`, the same clip in a mirror for left-footers (`add_film_clip.py --mirror`).
- `Oval3D.FEND_OFF_GLB` (`res://assets/oval3d/fend_off_01.glb`, private): the don't argues read off footage, a file each, both men in it as `<name>_carrier` and `<name>_defender`. `fend_off_01` is palm to chest on the run, ball in his right arm (director 23 Dec 2026: "Looks right"). The clips are on every player; **nothing in a match plays them yet**, and the film ends with the defender in the air (`"lands": false`), so whoever plays it has to land him. What else that needs is in `res://assets/oval3d/fend_off_pairs.json`, never in `tackle_pairs.json` (every entry there is offered to every tackle): where each man starts and ends, the seconds of the first touch, the palm on the chest and off it and the defender's last boot off the turf, the contacts, and the filmed ball against the hand that holds it. Written with the clip by `tools/oval3d/film_fend_off.py`; test: `fend_off_clips`.
- `Oval3D.SPECCY_GLB` (`res://assets/oval3d/speccy_back.glb`, private): the speccies read off footage, a file each, both men in it as `<name>_leaper` and `<name>_under`. `speccy_back` is Kysaiah Pickett's (director 23 Dec 2026: "i want this speccy by kozzy", "Looks right"). The clips are on every player; **nothing in a match plays them yet**. What whoever plays one needs is in `res://assets/oval3d/speccy_pairs.json`, never in `tackle_pairs.json` (every entry there is offered to every tackle): where each man starts and ends, the seconds of the take-off, the touch on the back, the mark, the landing and both up, the way the ball comes, the contacts (where the leaper rides on the other man, for whoever plays it on men of other heights; nothing in the game reads them yet), and the filmed ball against each hand from the mark to the end. Written with the clip by `tools/oval3d/film_speccy.py`; checked by `tests/run_speccy_clips_tests.gd`.
- `Oval3D.HANDBALL_GLB` (`res://assets/oval3d/handball_clips.glb`, private): `handball_jog_01`, a jogging handball under no pressure, left fist, the ball going about 29 degrees to the right of his run, solved off footage of a real one (director 23 Dec 2026). It is loaded on every man with its contact time and its filmed ball, but nothing plays it yet: `_move_clip` still picks `handball_on_run_01`. Its `.import` turns Godot's animation optimizer off (`_subresources`, `optimizer/enabled`): with it on, a quarter of the keys went and his boots sat up to 36 mm off the clip.
- `Oval3DAnim.MOMENTS` (`res://assets/oval3d/clip_moments.json`): contact times for `kick_on_run_02_run`, `kick_on_run_03`, `drop_punt_02`, `drop_punt_short_01`, `drop_punt_run_01`, `drop_punt_run_01_left`, `handball_on_run_01`, `handball_stand_01`, `overhead_mark_01` and `chest_mark_02`, chosen by `_move_clip`: a kick on the run plays the next of `RUN_KICKS` for his foot (each man takes them in turn; "decide later" which one plays when, director 22 Dec 2026), a standing right-foot kick under `SHORT_KICK` (25 m) plays `drop_punt_short_01`, a handball slower than `RUN_FROM` plays `handball_stand_01`. The two set shot snaps are there too, played when `MatchDirector._snaps` says so, each man's by his kicking foot (`_snap_clip`).
- `Oval3DAnim.KICK_BALL` (`res://assets/oval3d/kick_ball.json`): the film's own ball through `drop_punt_run_01` and its mirror (on the guiding palm, falling, on the boot), drawn by `_film_kick` in place of the worked-out drop the older kicks use.
- `Oval3DAnim.BALLS` (`res://assets/oval3d/clip_balls.json`): the filmed ball of a clip read off footage, frame by frame: in his hand, then on its way to the boot (`_film_ball`). Written with the clip by `tools/oval3d/add_film_clip.py`.

**The set shot snap.** A set shot from a mark in a forward pocket, the left one for a right-footer and the right one for a left-footer (a player with no `foot` on record is right-footed; free kicks stay drop punts): `SNAP_ANGLE` (60 degrees) or more round from straight in front and within `SNAP_FAR` (30 m) of the goals (`MatchDirector._snaps`, by where he marked it). In the wait after the mark (`snap: line_up`) he walks back (`SNAP_WALK`) to where the run-up starts (`SNAP_RUN` from the mark) and turns side-on (`snap_yaw`), standing in the clip's first pose; in the shot's hold (`snap: run_up`, `SNAP_LEAD`) the whole clip plays, follow-through included, and the kick is from his mark, the ball flying from his boot (`SNAP_BOOT`). The clip runs on the director's clock (`Oval3DAnim._snap_time`), so the boot gets to the ball the moment he lets it go, as a rule between two pictures; how he was at that moment is kept (`strike`) and the goal replay shows it (`Oval3DBroadcast._met`). `SNAP_*` are the right-footer's, read off his clip (`_snap_foot` mirrors them for a left-footer) and held to it by `tests/test_set_shot_snap.gd`. The nearest of the other side stands the mark (`on_mark`, `SNAP_MARK`: about 4 m from the boot, beside the ball's line), there before the run-up starts, facing the mark (`mark_yaw`) and still until the ball has gone. From the line-up until it is through, everyone else keeps `SNAP_CLEAR` (2 m) off the ball's line (`_clear_of_snap`): it leaves low and flew through the man in front of him. Figures without the private clips take an ordinary set shot (`can_snap`). `tools/visual/film_set_shot_snap.gd` stages and films one with no match played.
- `MatchDirector.SCOOPS`: `ground_ball_run_01`, `ground_ball_run_grimes_01`.
- `Oval3DInjury.CLIPS_GLB` (`res://assets/oval3d/injury_clips.glb`; its header says the motion is Mixamo's, retargeted): `collapse_forward`, `falling_down`, `writhing`, `getup_front`, `getting_up`, `injured_arm_walk`, `injured_walk`, `helped_off`, `helped_off_l`, `helped_off_r`, `kneel_down` and the other `LOOPS`.
- `Oval3DCrewMotion.WALK_CLIP`: `crew_walk`.

The move, take and scoop clips are looked up on the figure's own AnimationPlayer (`has_animation`).

**FullTimeMotion.** `MatchScene::_show_fulltime` calls `prepare`, then `play` (or, while a farewell is up, `play` later via `_ft_play_pending`), using `MatchScene::_ft_motion_facts`. Depending on the result it slams the verdict (`SLAM`), slams heavier (`SLAM_HEAVY` with `_shake`, for a win under `CLOSE_WIN` or a finals win), or sinks it (`_sink`, for a loss of `BIG_LOSS` or more). The ladder line counts once in view (`_when_seen`, `LADDER_AT`). A tap calls `jump_to_rest`. With `still` (after the ceremony) it runs `_still`. With motion off (`UiKit.motion_on`) nothing moves, and a loss gets no sting.

**PremiershipCeremony.** `facts(res)` returns `{}` unless the result is a decided Grand Final. A level Grand Final goes to `_on_ladder` after extra time or when decided on the ladder. `open(host, f, opts)` builds the overlay, and `_start` runs `_beats` (or `_rest` at once with motion off). A tap calls `jump_to_rest`. Continue or Back calls `finish_now`, which emits `done`. `MatchScene::_on_finished` opens it through `_open_ceremony` with full time built still underneath, and `_after_ceremony` follows. `HubScene::_after_sim` opens it for a simmed Grand Final with `{"siren": true}` before the week's results.

**Save fields:** none. `PremiershipCeremony::facts` reads `GameState` (season year, Norm Smith, honour roll, captaincy), and `FullTimeMotion` and `PremiershipCeremony` read `GameState.screen_shake_on`. Nothing here writes game state.

## What other systems it touches

- `MatchDirector` (read): tokens, ball, `contacts`, `hurt`, `tackle_ahead`, `dispose_due`, `catch_due`, `SCOOPS`, `TEMPO`, `TAKE_UP`, `up_left`, `PULL_UP`, `TRAINER_REACT`. Two writes from `Oval3DAnim`: it fills `lying_spots` (`_lying`), and `_follow` sets a downed man's token `pos` to where the take put him.
- `Oval3D` (scene owner), `PitchView` (frame driver), `Oval3DBroadcast` (reads `injury.scenes` / `hips` for its camera, and calls `Oval3DGoalUmpire.in_replay`), `Oval3DCrew` (crew figures and clip names), `MatchMotion.keep_off` (via `lying_spots`).
- `MatchScene`, `HubScene`, `UiKit`, `Feel`, `PremiershipStreamers` (ceremony).

## Tests that cover it

- `tests/run_match_visual_tests.gd` runs `tests/test_match_visual.gd`. Its `_test_feet_planted`, `_test_slow_gaits`, `_test_held_ball_after_ends_change` and `_test_frees_and_subs` read `oval.anim` / `Oval3DAnim`. `_test_match_crew` covers `Oval3DCrewMotion.arc_spot` and `Oval3DGoalUmpire.holding`. `_test_tackle_cuts` and `_test_no_wrong_way_kicks` run the 3D `PitchView`.
- `tests/run_premiership_tests.gd`: the ceremony (`_test_facts`, `_test_beats`, `_test_tap_elsewhere`, `_test_continue_taps`, `_test_back`, `_test_reduced`, `_test_shake_off`, `_test_cup_before_farewell`, `_test_other_club_flag`, `_test_hub_sim_path`, `_test_gf_draw_none` and more).
- `tests/run_ui_motion_tests.gd`: full-time motion (`_test_fulltime_win`, `_loss_silent`, `_close_win`, `_big_loss`, `_reduced`, `_continue_frame1`, `_tap_rest`, `_tap_after_sting`, `_drag_not_tap`), plus a PremiershipCeremony allow-list entry.
- `tests/run_matchup_tests.gd`: checks that only HubScene, PremiershipStreamers and PremiershipCeremony name `PremiershipStreamers`.
- No test references `Oval3DInjury`, `Oval3DGrip` or `ClipLimits` directly. `_test_injury_staging` checks `MatchDirector` injury staging, not the 3D drawing.

## Director rulings

From `docs/DIRECTOR_BIBLE.md`:

- Rule 2.15: MatchSim as the football authority.
- Rule 2.29: match-rule items, including in-match injuries.
- Rule 2.39: the MATCH_VIEW rule.
- Rule 2.41: ball motion follows the event.
- Rule 2.44: movement based on real footage.
- Rule 2.48: judging motion from clips.
- Rule 2.49: presentation pace (TEMPO).
- Rule 2.74: the match view goes 3D.
- Rule 2.78: 3D view plan order.
- Chapter 3, item 20: ceremony as atmosphere.
- Chapter 5, item 161: Grand Final and premiership climax.
- Chapter 6.A, items 3a, 4, 6, 7 and 8: animation assessment, art QA faults, copy-don't-invent, frame checks, judging motion in motion.
- Chapter 7, item 137: art and animation, copy, don't invent.

See also `docs/MATCH_VIEW.md` and `docs/3D_VIEW_PLAN.md`.
