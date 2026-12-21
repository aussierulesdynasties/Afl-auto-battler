extends RefCounted
## The players' brain at a centre ball-up (footballing-brain N3, TODO row 232),
## build steps 2-5: the ground at its real size, the one ball, a man's body
## moving at no more than his own rated top speed, and the legal setup before
## the throw; and step B: the world that runs them together over time (the 36
## men, the ball, the clock, each man thinking every quarter second), the view
## each man thinks from, the reaction counted from the happening his mind
## answers, and the position log piece 2 reads and measures (tests (a), (f) and
## (i) in the world); and step C1: the centre ball-up's throw and the two rucks'
## hit (BrainRuckContest), checked against the reference port it was written
## from and in the world, with test (h); and step C2: the ball's bounce from its
## tilt, turning and the turf, and the winner's tap from his palm, push and
## body (BrainTap), in the world. Tests (c)-(e) and (g) wait for the
## steps that build them. Where a line is missing (the shape of a ground with no
## line, a ruck with no known weight) the classes refuse by name, and these
## tests check the refusal.
## Run through tests/run_brain_centre_tests.gd.
## Seeded by design: every setup draws from a RandomNumberGenerator seeded per
## test (40000-40199; the world's passages 40000, 7, 21 and 3003; the rucks'
## ball-ups 41000-41199); no match, season or draft is played.

var failures: Array[String] = []
var checks := 0

const DIR := "res://scripts/sim/brain/"
const CLASSES := ["BrainData", "BrainGround", "BrainBall", "BrainMovement", "BrainCentreSetup", "BrainWorld",
		"BrainView", "BrainLog", "BrainRuckContest", "BrainTap", "BrainPlayer", "BrainBodies", "BrainDNA"]
## The position-log checker piece 2 reads with (tools only; tests may load it,
## the brain never does).
const POSLOG := "res://tools/balance/poslog.gd"
## The behaviour probe piece 2 measures a position log with (tools only, as
## POSLOG).
const PROBE := "res://tools/balance/behaviour_probe.gd"
## Test (b)'s grounds (implementation-plan.md, N3; director 11 Dec: "trace just
## the mcg and marvel"). Both lines are their published sizes, read like a
## traced line (data/ground_boundaries.json): Marvel by the director's pick of
## 29 Nov (the shut roof hides the painted line), the MCG by his words of 11 Dec
## ("the dimensions of the ground are easily googlable").
const GROUNDS := ["MCG", "Marvel Stadium"]
## The traced ground the other tests place on.
const TRACED := "Norwood Oval"
## A ground with a published size and no line yet: refused by name.
const NO_LINE := "SCG"
## Test (b)'s seeds (implementation-plan.md, N3).
const SEED_FROM := 40000
const SEEDS := 200
## Float slack for comparing a computed metre or m/s with its expected value.
## Test-only numerical setting, not football.
const EPS := 1e-6
## Slack for a ball position summed over many float32 steps. Test-only
## numerical setting, not football.
const STEP_EPS := 1e-4
## Slack for a distance between two placed positions (single-precision
## Vector2) anywhere on a ground up to 80 m from the centre. Test-only
## numerical setting, not football.
const PLACE_EPS := 1e-4
## Angles sampled round a boundary to measure it here: twice BrainGround's
## SAMPLES, so every point it measured is measured again. Test-only numerical
## setting, not football.
const MEASURE_SAMPLES := 7200
## The movement run: 12 s, with a new target at 4 s. Test settings (long
## enough to reach full stride and to turn), not football.
const RUN_S := 12.0
const TURN_AT_S := 4.0
## The generated draft classes the hand test counts (about 500 new players),
## and the career they come from. Test settings, not football.
const HAND_YEARS := [2027, 2036]
const HAND_SEED := 40000
## About 1 in 10 over about 500 men: the band the count must land in. A
## test-only band (three binomial spreads each way), not football.
const HAND_SHARE_BAND := [0.06, 0.14]
## The same check over many made-up ids, which catches a lean the draft
## classes are too small to see: 5,000 ids, three and a half binomial spreads
## each way. Test settings, not football.
const HAND_IDS := 5000
const HAND_IDS_BAND := [0.085, 0.115]
## One id's share worked out outside the engine (Python's hashlib SHA-256 of
## "hand|D2027_01", first four bytes little-endian over 2^32): an engine update
## that moved any man's hand would move this.
const HAND_PIN_ID := "D2027_01"
const HAND_PIN := 0.934880891116336
## Step B's passage: 10 s of 1/40 s steps on the MCG, Geelong v Hawthorn, seed
## 40000; test (f)'s seeds, each run twice. Test settings, not football.
const PASSAGE_STEPS := 400
const WORLD_GROUND := "MCG"
const WORLD_SEED := 40000
const SAME_SEEDS := [7, 21, 3003]
## The position log's own resolution: positions to the millimetre (poslog
## version 1 frames come every 0.1 s). A setting of the log, not football.
const LOG_MM := 0.001
## The held-ball test: the height the test hands him the ball at, and where it
## sends him. Test settings, not football.
const HELD_Z := 1.0
const HOLD_RUN := Vector2(0.0, 30.0)
## How far the reaction test sends each man. A test setting, not football.
const RUN_M := 30.0
## Step C1, the rucks' hit (BrainRuckContest). Nine ball-ups worked out by the
## reference port it is checked against (Python: port4.py, the version the
## director picked on 12 Dec), every result in each way the rucks meet: the
## throw's top and where it comes down (x, y); each man's [distance out before
## his run, top speed, sprint tau, height, Ruck rating, weight, hitting hand,
## best leap, arms], home then away; how far off his usual jump each gets and
## how late his hand is; how long before the release each starts his run in the
## port, s; the port's [take-offs home and away, first touches home and away
## (-1: none), met in the air, result]; a label (how they meet first).
const RUCK_GOLDEN := [
		[3.9108807133378245, 0.051240623536576296, 0.01244856078544109,
			[2.6873922578622627, 7.469076175277772, 0.9286078587253825, 199.20270428527786, 88.93593653990176, 106.18747024798562, "L", 0.878879444143827, 0.0],
			[4.543803855917232, 8.050275187563976, 1.0095960440169414, 207.0258005483837, 72.74773478994047, 101.41903594964566, "L", 0.7149217255364065, 0.04],
			[-0.029052598173058494, -0.013124614717253477], [-0.015084428146046436, 0.019256417015058667],
			[0.06794668826908334, 0.35260320027994485], [0.662, 0.736, 0.9971793274966192, 1.0341920256044437, false, "home"], "shoulder home LL"],
		[3.744290320600602, 0.25206487152456214, -0.15205607323295064,
			[3.527352894888792, 8.871735035478064, 1.0812845041852097, 198.30557776500567, 72.74301877212997, 88.67540046760209, "R", 0.7708063874789618, 0.0],
			[2.8892317960783305, 7.396994320655167, 0.9165741023246297, 209.62903398093567, 81.14164897327595, 87.91590240939085, "R", 0.9357661261020911, 0.04],
			[-0.07335939149849889, -0.0488001681176074], [-0.011595598236046056, 0.06834524554163372],
			[0.11336349170773341, 0.1640873322768972], [0.796, 0.56, 1.0199986668173167, 0.9372147103138264, false, "away"], "shoulder away RR, his hand late"],
		[4.187076279827141, 0.11406728227732475, 0.25418960578431693,
			[1.3258144618185783, 7.443488843806987, 0.9243895212870066, 196.1328171637323, 80.83809437145865, 87.93925892775594, "R", 0.7637081128083055, 0.0],
			[1.1209059472171612, 7.507876490636749, 0.9348937483256692, 207.34351490020455, 85.2691737600367, 106.84370522540297, "R", 0.8229643080323403, 0.04],
			[0.018800373979083095, -0.12794106170403072], [0.06400111610944602, 0.008558903554575153],
			[-0.28104877432939235, -0.25224416910217506], [0.798, 0.7020000000000001, 1.2039760189700461, 1.1328656287591308, false, "away"], "shoulder away RR, both start after the throw"],
		[4.378716512642526, -0.09624402173466708, 0.028862035003040798,
			[4.339857951406039, 7.924646588842693, 0.9943884873120166, 209.7256116924122, 57.59145915561193, 92.19456153100592, "R", 0.8804758166656056, 0.0],
			[3.885115714601632, 8.641986357588104, 1.0658161458563966, 204.23608383341355, 78.15380107697362, 103.23035959767527, "R", 0.7208766127334753, 0.0],
			[-0.038470094799829664, -0.05781016132892923], [-0.05108821182686174, -0.02245558308693449],
			[0.29162595946497694, 0.1816141234153842], [0.848, 0.868, 1.2018224923726843, 1.2102421339616471, false, "loose"], "shoulder loose RR, both hands early"],
		[4.191814694340977, 0.03570491587995739, -0.09242553142989669,
			[3.435618307055883, 9.010769388165407, 1.089037141678722, 204.98152173889213, 64.72680944846242, 107.43930943978904, "R", 0.8242116514211691, 0.0],
			[2.3968486595869214, 9.076697170965321, 1.0923024365002907, 209.04490398204544, 64.69453148818805, 101.25048333434042, "R", 0.9159875577706451, 0.0],
			[0.04550324806806889, 0.03724946578350423], [-0.04429082373510715, 0.04712260984832964],
			[0.07979754102167003, -0.07698249647235211], [0.802, 0.75, 1.1239788889060645, 1.1439782168949566, false, "home"], "shoulder home RR, the away hand there first but late"],
		[4.096642344254764, 0.05222309997749311, 0.258181585722309,
			[2.2347453005510722, 9.465100136527157, 1.1063895673455617, 211.44548569404682, 58.24049702829781, 86.2800866227056, "R", 0.754351059902067, 0.04],
			[2.346220939121633, 8.844331196337526, 1.0796154694690023, 196.35942253350595, 65.02944303280438, 101.86074371589956, "L", 0.8956562015993709, 0.0],
			[0.22436083126023915, -0.0544163564273744], [0.05354772868290747, 0.04582555704814821],
			[-0.1844772834966566, -0.14530700988173018], [0.794, 0.772, 1.1166781551444176, 1.1827553192372884, true, "home"], "chest home RL"],
		[3.9622987260660993, -0.04244857365352306, -0.014661188621236143,
			[2.972103042071936, 9.068936503542876, 1.091931600340264, 204.35552955957078, 69.97054118149386, 108.51235890811859, "L", 0.8196033041056575, 0.04],
			[4.147468354070464, 9.150394431566776, 1.0956457085822717, 205.79408476716773, 69.90872255383063, 92.82160057158083, "R", 0.9340629252476196, 0.0],
			[0.02784551673249953, -0.028120743055684915], [-0.04532926417406929, -0.04318637088860123],
			[-0.008038913225061006, 0.22070190481260288], [0.766, 0.742, 1.034695443173323, 1.030076335756141, true, "loose"], "chest loose LR"],
		[4.255450203531902, 0.1698409652770977, -0.02619324968516545,
			[2.701172768753457, 8.062553700074238, 1.0110179527554202, 204.0847837904932, 52.41290881242752, 91.09274397398515, "R", 0.778757046007682, 0.04],
			[1.601471085606304, 7.431500439066803, 0.9223929782916451, 209.8727764327956, 74.98001579558453, 101.28031069533091, "L", 0.6871719705190226, 0.04],
			[0.04658962862719111, -0.08484421728490689], [-0.07008113343704798, -0.017513698329811693],
			[-0.09241833090352469, -0.2941984799110853], [0.872, 0.8140000000000001, 1.1790294531658967, 1.1599541776258584, true, "away"], "chest away RL"],
		[3.951355020857269, 0.10315859661509068, 0.1730338186829193,
			[1.838490213636887, 9.721602130193988, 1.1110933268859937, 205.3511833318507, 50.52768694760035, 93.5801822311187, "L", 0.8946984379126528, 0.04],
			[1.2325138627832264, 8.350607035838918, 1.0411995363834676, 200.9783541692826, 76.84284518792427, 92.35231251476135, "R", 0.8732764190413427, 0.04],
			[0.05854542069733023, 0.0038120832159571883], [-0.16114259731057196, 0.9],
			[-0.25810383884641785, -0.3277443209153079], [0.766, 0.6920000000000001, 1.0409986829321785, -1, true, "home"], "chest home LR, the away hand too late: the ball is down"],
]
## Slack for a take-off or touch time against the port's: both are worked in
## doubles from the same formulas. A test-only numerical setting, not football.
const RUCK_EPS := 1e-8
## A contest is over long before 10 s of 1/40 s steps. A test setting.
const RUCK_MAX_STEPS := 400
## Ball-ups per share, throws per paired test, and the first seed. Test
## settings, not football.
const RUCK_N := 2000
const RUCK_PAIRS := 200
const RUCK_SEED := 41000
## The rucks the port's figures use, changed one thing at a time: 205 cm, Ruck
## 78, Speed 34, 100 kg, right-handed. Test settings.
const RUCK_STD := [205.0, 78.0, 34.0, 100.0]
## The best leap those figures give every ruck, m: the stand-in for a man with
## no line of his own.
const RUCK_LEAP := 0.88
## The 18 clubs' No. 1 rucks and their best leaps, cm, as the director was shown
## them (board ruck_leap_sort, 12 Dec): club, name, leap.
const RUCK_LEAPS := [["MEL", "Max Gawn", 70], ["HAW", "Lloyd Meek", 70], ["COL", "Darcy Cameron", 70],
		["RIC", "Toby Nankervis", 70], ["CAR", "Marc Pittonet", 70], ["GWS", "Kieren Briggs", 78],
		["PAD", "Jordon Sweet", 78], ["ADE", "Lachlan McAndrew", 78], ["FRE", "Luke Jackson", 90],
		["STK", "Tom De Koning", 90], ["BRL", "Sam Draper", 90], ["GCS", "Ned Moyle", 90],
		["NTH", "Tristan Xerri", 90], ["WBD", "Tim English", 90], ["WCE", "Bailey Williams", 94],
		["GEE", "Mitchell Edwards", 94], ["SYD", "Brodie Grundy", 85], ["ESS", "Nick Bryan", 85]]
## Throws the jump and the hand are measured over. A test setting.
const RUCK_DRAWS := 4000
## Test (h)'s lower Ruck rating; the higher is 30 more.
const RUCK_LOW := 60.0
## The nearest the paired tests stand a ruck, to try the contest from all over
## his half of the circle (the setup stands him at its back). A test setting.
const RUCK_NEAR_M := 1.5
## The port's figures over 40,000 ball-ups each (port4.py and regen4.py: each
## ruck from the back of the circle on his own timing, the handbook throw, his
## jump and his hand varying):
## [home wins less away wins, its standard error, the loose share, its standard
## error], as shares of all ball-ups.
const RUCK_REF := {
	"equal_shoulder": [0.0024, 0.00429154471024129, 0.2633, 0.0022021189227650717],
	"equal_chest": [0.0023, 0.004297949249351369, 0.2611, 0.0021961716121469193],
	"height_211_199": [0.55345, 0.0036713182152327793, 0.15455, 0.0018073758429004191],
	"speed_60_34": [0.003, 0.004314774038116017, 0.2553, 0.002180148561451719],
	"weight_111_84": [-0.000625, 0.004288428061000324, 0.264375, 0.002204999202805978],
	"craft_83_59": [0.67275, 0.003277031574077369, 0.11785, 0.0016121521136356828],
	"leap_94_70": [0.617375, 0.003478768134609578, 0.134775, 0.0017074154398900698],
	"arms_4cm": [0.1635, 0.004255342965026439, 0.24895, 0.002162023921583663],
	"gawn_edwards_shoulder": [0.41345, 0.0039352861951197395, 0.2096, 0.002035115721525437],
	"gawn_edwards_chest": [0.43655, 0.0038846624612056064, 0.2058, 0.0020214249924248983],
}
## How far (in standard errors, the port's and this run's together) a share may
## sit off the port's. A test-only band, not football.
const RUCK_SES := 3.0
## The port's middle throw-to-hit time over the same 40,000 ball-ups of two
## standard rucks, shoulder to shoulder and chest to chest (RUCK_STD), and the
## slack on this run's middle one (2,000 ball-ups). The slack is a test setting.
const RUCK_HIT_REF := {"shoulder": 1.063127257230057, "chest": 1.0703540803472502}
const HIT_SLACK_S := 0.01
## The frame-rate check: 40 ball-ups (seeds 41000-41039), 3 s each. Test
## settings, not football.
const FRAME_SEEDS := 40
const FRAME_STEPS := 120
## Step C2: the ball-ups the tap is checked on; the ball-ups the first holder
## is timed on, and how long after the hit to wait for him. Test settings.
const TAP_SEEDS := 60
const HOLD_SEEDS := 200
const HOLD_WAIT_S := 6.0
## Solid bodies (DIR-2026-12-13-SOLID): how far inside 0.44 m two men may still
## read, the millimetre BrainBodies stops at and rounding. Test-only numerical
## setting, not football.
const SOLID_EPS := 0.0012
const SOLID_SEEDS := 60
const SOLID_SETUPS := 2000
const PACK_TRIES := 300
## Step C3: the ball-ups the jobs are read over, and the dead heats with the
## band the home side's wins must land in (four binomial spreads each way).
## Test settings, not football.
const JOB_SEEDS := 30
const BACK_SLOTS := ["FB", "BPL", "BPR", "HBFL", "HBFR", "CB"]
const FORWARD_SLOTS := ["FF", "FPL", "FPR", "HFF", "HFFL", "HFFR"]
const WING_SLOTS := ["WL", "WR"]
const DEAD_HEATS := 200
const DEAD_HEAT_BAND := [72, 128]
## Who wins a ball two or three reach together (DIR-2026-12-13-PACK): how often
## each is played, and how many binomial spreads a share may be out by. Test
## settings, not football.
const PACK_BALLS := 3000
const PACK_SPREADS := 3.0
## The tackle (DIR-2026-12-13-TACKLE): how often each is played, and a rating so
## small that the other man always wins. Test settings, not football.
const TACKLES := 2000
## Times a man is asked, in a world, whether he sees the open man: each answer is checked
## against his own draw (his one look) as well as counted, so a few hundred prove the rule
## (each is a whole think: 4000 took the suite past its time).
const LOOKS := 400
## Handballs given to see how many go straight to the tackler.
const STRAYS := 1000
const NEXT_TO_NOTHING := 1.0e-9
const TACKLE_SEEDS := 100
## Ball-ups played to their end, and how long each may take, in steps (30 s).
const HOLDER_SEEDS := 60
const HOLDER_STEPS := 1200
## How close the push he planned must land the ball to his aim: what the
## planner's passes leave over. A test-only slack, not football.
const TAP_AIM_M := 0.05
## When the step-size check looks at a turning ball: just after its first
## bounce (at 1.1 s). Later bounces read a tilt turned in single precision
## hundreds of times at up to 50 turns a second, so rounding grows from bounce
## to bounce; the end is printed. A test setting, not football.
const BOUNCE_LOOK_S := 1.2

var _s := {}
var _data = null


func run() -> void:
	failures.clear()
	checks = 0
	_t("_test_classes_load")
	_t("_test_sourced_lines_read_by_id")
	_t("_test_ground_real_size")
	_t("_test_ground_arc_square_and_circle")
	_t("_test_ball_flies_where_gravity_says")
	_t("_test_ball_moves_only_by_flight_roll_or_holder")
	_t("_test_ball_roll_and_pick_up")
	_t("_test_ball_bounces_as_the_turf_test")
	_t("_test_ball_taken_from_the_air_and_off_the_ground")
	_t("_test_no_one_faster_than_his_rated_top_speed")
	_t("_test_reaction_from_the_happening")
	_t("_test_static_assign_matches_the_screen")
	_t("_test_each_man_his_own_hand")
	_t("_test_level_mid_on_his_rucks_hand")
	_t("_test_legal_setup_200_seeds")
	_t("_test_centre_men_where_the_board_puts_them")
	_t("_test_setup_check_refuses_illegal")
	_t("_test_world_refuses_by_name")
	_t("_test_world_men_in_slot_order")
	_t("_test_world_thinks_on_time")
	_t("_test_view_reaches_nothing")
	_t("_test_log_is_a_position_log")
	_t("_test_same_seed_same_passage")
	_t("_test_no_reading_ahead")
	_t("_test_world_no_one_faster_than_top")
	_t("_test_world_held_ball_goes_with_holder")
	_t("_test_world_reaction_from_a_happening")
	_t("_test_world_stops_on_a_bad_intent")
	_t("_test_world_ball_in_play_logged")
	_t("_test_world_events_reach_the_probe")
	_t("_test_ruck_contest_matches_the_reference")
	_t("_test_ruck_times_his_own_run")
	_t("_test_ruck_holds_his_pace_for_a_high_ball")
	_t("_test_ruck_hands_set_the_layout")
	_t("_test_each_ruck_his_own_leap")
	_t("_test_ruck_craft_sets_his_usual_jump")
	_t("_test_ruck_jump_and_hand_vary")
	_t("_test_ruck_hand_after_the_ball_is_down")
	_t("_test_ruck_jump_from_a_stand")
	_t("_test_ruck_craft_leap_and_arms_win_hits")
	_t("_test_ruck_equal_rucks_even")
	_t("_test_ruck_hit_time")
	_t("_test_ruck_mirror")
	_t("_test_ruck_height")
	_t("_test_ruck_speed_and_weight")
	_t("_test_world_ball_up")
	_t("_test_the_rucks_come_down_together")
	_t("_test_a_ruck_is_off_as_soon_as_he_lands")
	_t("_test_world_ball_up_refuses_by_name")
	_t("_test_no_grand_final_number_in_play")
	_t("_test_world_ball_up_frame_rate")
	_t("_test_tap_palm_law")
	_t("_test_world_tap_toward_the_level_mid")
	_t("_test_world_hit_to_first_holder")
	_t("_test_body_runs_with_a_moving_place")
	_t("_test_dead_heat_favours_nobody")
	_t("_test_a_shared_ball_goes_by_contested_ball")
	_t("_test_only_men_who_reach_it_share_it")
	_t("_test_a_tackle_goes_by_pressure_against_strength")
	_t("_test_a_tackler_reacts_then_has_one_go")
	_t("_test_who_gets_there_first")
	_t("_test_a_caught_man_stays_put")
	_t("_test_a_caught_man_handballs_hangs_on_or_spills")
	_t("_test_a_handball_meets_a_running_man")
	_t("_test_a_handball_is_hit_harder_the_further")
	_t("_test_where_he_kicks_it")
	_t("_test_vision_decides_whether_he_sees_where_to_kick_it")
	_t("_test_a_kick_strays_by_his_kicking_and_who_is_on_him")
	_t("_test_a_shot_at_goal_is_worth_what_it_scores")
	_t("_test_a_kick_flies_through_the_air")
	_t("_test_the_ball_he_kicks_comes_down_where_it_goes")
	_t("_test_his_handball_goes_to_his_nearest_team_mate")
	_t("_test_one_of_theirs_may_get_a_hand_in_on_a_handball")
	_t("_test_a_spill_runs_on_and_nobody_grabs_it_at_once")
	_t("_test_the_ball_out_of_a_tackle_changes_their_jobs")
	_t("_test_the_nearest_man_goes_at_the_holder")
	_t("_test_every_man_his_job_at_the_ball_up")
	_t("_test_every_man_has_the_right_man")
	_t("_test_a_new_throw_hands_the_jobs_out_again")
	_t("_test_what_he_does_goes_by_who_is_near_him")
	_t("_test_he_can_miss_the_open_man")
	_t("_test_a_handball_can_go_straight_to_the_tackler")
	_t("_test_he_runs_while_it_is_worth_most")
	_t("_test_a_handball_is_the_mans_it_is_meant_for")
	_t("_test_the_world_does_what_he_decides")
	_t("_test_every_ball_up_comes_to_an_end")
	_t("_test_own_job_changing_is_new_to_him")
	_t("_test_mid_goes_where_the_ball_will_be")
	_t("_test_he_keeps_running_for_a_ball_he_will_still_meet")
	_t("_test_he_and_the_ball_get_there_together")
	_t("_test_every_job_end_is_known")
	_t("_test_far_off_handball_changes_nothing")
	_t("_test_back_runs_with_his_man")
	_t("_test_jobs_play_the_same_twice")
	_t("_test_ball_won_by_the_men_at_it")
	_t("_test_two_men_meet_shoulder_to_shoulder")
	_t("_test_a_man_running_past_slides_round")
	_t("_test_a_pack_parts_the_same_in_any_order")
	_t("_test_nobody_inside_anybody_at_the_ball_up")
	_t("_test_nobody_starts_inside_anybody")
	print(Ran.line("Brain centre", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## Each class through the exists/compile guard, so a missing class fails as a
## check, not a script error.
func _cls(name: String):
	if _s.has(name):
		return _s[name]
	var path: String = DIR + name + ".gd"
	if not ResourceLoader.exists(path):
		_check(false, "N3 class missing: %s does not exist yet" % path)
		return null
	var s = load(path)
	if s == null or not s.can_instantiate():
		_check(false, "N3 class %s failed to compile" % path)
		return null
	_s[name] = s
	return s


func _d():
	if _data != null:
		return _data
	var bd = _cls("BrainData")
	if bd == null:
		return null
	_data = bd.load_shipped()
	_check(_data.ok(), "data/brain and the ground files read clean: %s" % str(_data.errors))
	return _data


func _test_classes_load() -> void:
	for name in CLASSES:
		_check(_cls(name) != null, "%s loads" % name)


func _test_sourced_lines_read_by_id() -> void:
	var d = _d()
	if d == null:
		return
	var want := {"gravity_mps2": 9.80665, "fifty_arc_m": 50.0, "goal_post_gap_m": 6.4, "centre_square_m": 50.0,
			"ten_metre_circle_m": 10.0, "centre_circle_m": 3.0, "mid_nearest_m": 5.0, "mid_furthest_m": 25.0,
			"roll_decel_mps2": 6.3, "reaction_s": 0.7, "gather_reach": 0.835, "gather_speed_limit": 5.0, "radius_m": 0.22,
			"left_handed_share": 0.1, "turf_test_drop_m": 2.0, "throw_release_m": 1.8, "throw_top_ratio": 2.0,
			"throw_top_sd_m": 0.281, "palm_rebound": 1.5, "palm_friction": 0.39, "tap_arm_max_mps": 10.4,
			"tap_arm_cv": 0.06, "ball_mass_kg": 0.433, "ball_long_semi_m": 0.143, "ball_short_semi_m": 0.09,
			"ball_inertia_kgm2": 0.00385, "bounce_up_ratio_t00": 0.815, "bounce_kick_ratio_t50": 0.46}
	for id in want:
		var v = d.number(id)
		_check(v != null and absf(float(v) - float(want[id])) < EPS, "line %s reads %s (got %s)" % [id, want[id], str(v)])
		var src: Array = (d.line(id) as Dictionary).get("src", [])
		_check(not src.is_empty(), "line %s carries its source" % id)
	var ranges := {"ruck_at_throw_m": [3.0, 4.5], "mid_at_throw_m": [4.8, 8.6], "wing_at_throw_m": [24.0, 28.2],
			"fwd_from_goal_m": [30.0, 50.0], "fwd_highest_from_goal_m": [40.0, 50.0], "turf_test_back_m": [0.6, 1.0],
			"turf_test_along_keep": [0.45, 0.7],
			# The grand final's centre ball-up timings (GF26), the checks the passage is measured against.
			"throw_to_first_kick_s": [2.5, 3.5], "throw_to_hit_s": [1.12, 1.45], "tap_lands_m": [0.75, 5.03],
			"hit_to_holder_s": [0.04, 3.24], "hit_to_disposal_s": [1.0, 4.4]}
	for id in ranges:
		_check(d.range_of(id) == ranges[id], "range %s reads %s (got %s)" % [id, str(ranges[id]), str(d.range_of(id))])
	# A gap never reads as a number, and a range-only line has no value.
	_check(d.number("avoidance_m") == null, "avoidance_m stays a gap")
	_check(d.number("braking_limit") == null, "braking_limit stays a gap")
	_check(d.number("turf_test_back_m") == null and d.number("turf_test_along_keep") == null
			and d.number("tap_lands_m") == null, "the turf test and the grand final's taps are ranges only, no single value")
	_check(d.number("throw_hold") == null and not (d.line("throw_hold") as Dictionary).is_empty(),
			"how the umpire holds the ball is words, no number")
	var tilts: Array = d.ids_starting("bounce_up_ratio_t")
	_check(tilts.size() == 11 and tilts[0] == "bounce_up_ratio_t00" and tilts[-1] == "bounce_up_ratio_t90",
			"Cross's table is found by its ids, sorted, 0 to 90 degrees: %s" % str(tilts))
	_check(d.number("no_such_line") == null and d.range_of("no_such_line").is_empty(), "an unknown id reads nothing")


func _ground(name: String):
	var bg = _cls("BrainGround")
	var d = _d()
	if bg == null or d == null:
		return null
	return bg.named(name, d)


func _test_ground_real_size() -> void:
	var has_line := {"MCG": true, "Marvel Stadium": true, "Norwood Oval": true, "SCG": false}
	var size := {"MCG": Vector2(160, 141), "Marvel Stadium": Vector2(160, 129), "Norwood Oval": Vector2(164, 109),
			"SCG": Vector2(155, 136)}
	_check(GROUNDS.size() == 2, "two test grounds")
	for name in GROUNDS + [TRACED, NO_LINE]:
		var g = _ground(name)
		if g == null:
			return
		_check(g.has_known_size() and absf(float(g.length) - size[name].x) < EPS and absf(float(g.width) - size[name].y) < EPS,
				"%s has its published size %s" % [name, str(size[name])])
		_check(g.has_shape() == has_line[name], "%s has a line: %s" % [name, has_line[name]])
		if not has_line[name]:
			# A ground with no line is not played on a guess.
			_check(not g.ok() and str(g.problems).contains("no boundary line"),
					"%s, with no line, is refused by name: %s" % [name, str(g.problems)])
			_check(not g.on_ground(Vector2.ZERO), "%s: nothing is on a ground with no shape" % name)
			continue
		_check(g.ok(), "%s can be played: %s" % [name, str(g.problems)])
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		var r_max := 0.0
		for i in MEASURE_SAMPLES:
			var t := TAU * float(i) / float(MEASURE_SAMPLES)
			var r := float(g.boundary_at(t))
			r_max = maxf(r_max, r)
			var p := Vector2(cos(t), sin(t)) * r
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
			hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
		var got := hi - lo
		var want: Vector2 = size[name]
		# Numerical slack, not football: BrainGround measured the curve at
		# SAMPLES angles, so each end of each extent may sit up to the chord
		# error at that spacing, r_max x (1 - cos(TAU / SAMPLES)), short.
		var slack: float = 2.0 * r_max * (1.0 - cos(TAU / float(_cls("BrainGround").SAMPLES)))
		_check(absf(got.x - want.x) <= slack and absf(got.y - want.y) <= slack,
				"%s plays at its published %s x %s m (measured %.5f x %.5f, slack %.5f)" % [name, want.x, want.y,
				got.x, got.y, slack])
		_check(float(g.goal_x) > 0.0 and float(g.goal_x) < want.x * 0.5,
				"%s goal lines inside the ground (goal_x %.2f)" % [name, g.goal_x])
		_check(g.on_ground(Vector2.ZERO) and not g.on_ground(Vector2(float(g.goal_x) + 0.01, 0.0)),
				"%s: the middle is on the ground, past the goal line is not" % name)
	# A copy the validator refused is not played.
	var d = _d()
	var bd = _cls("BrainData")
	var bg = _cls("BrainGround")
	if d != null and bd != null and bg != null:
		var bad_rules: Dictionary = (d.rules as Dictionary).duplicate(true)
		(bad_rules["body"] as Dictionary)["test_unregistered"] = {"value": 1, "unit": "m", "text": "A test line.",
				"src": ["NO-SUCH-CODE"]}
		var bad = bd.from_parts(bad_rules, d.grounds, d.boundaries)
		_check(not bad.ok(), "a line with an unregistered source makes the copy refused")
		var g2 = bg.named(TRACED, bad)
		_check(not g2.ok(), "a ground is not played from a refused copy: %s" % str(g2.problems))
		_check(not (_cls("BrainBall").new(bad).problems as Array).is_empty(), "the ball does not move from a refused copy")
		_check(not (_cls("BrainMovement").new(70.0, bad, Vector2.ZERO).problems as Array).is_empty(),
				"no man moves from a refused copy")
	var unknown = _ground("Riverway Stadium")
	if unknown != null:
		_check(not unknown.has_known_size() and not unknown.ok(), "a ground with no published size is not played")


func _test_ground_arc_square_and_circle() -> void:
	var g = _ground(TRACED)
	if g == null:
		return
	var goal: Vector2 = g.goal_centre(1)
	_check(g.in_fifty(goal + Vector2(-49.99, 0.0), 1), "49.99 m out from the goal is inside the 50")
	_check(not g.in_fifty(goal + Vector2(-50.01, 0.0), 1), "50.01 m out is outside the 50")
	var slant := goal + Vector2(-cos(0.6), sin(0.6)) * 49.99
	_check(g.in_fifty(slant, 1), "a point 49.99 m from the goal's centre at an angle is inside the 50")
	# 40 m up the ground and 35 m across: inside a straight line drawn 50 m out,
	# but 53.2 m from the goal's centre, so outside the arc.
	var corner := goal + Vector2(-40.0, 35.0)
	_check(g.on_ground(corner) and corner.x >= goal.x - 50.0 and not g.in_fifty(corner, 1),
			"the arc is a circle about the goal's centre, not a straight line (%.1f m out)" % corner.distance_to(goal))
	_check(not g.in_fifty(goal + Vector2(-10.0, 0.0), -1), "the +x 50 is not the -x 50")
	_check(g.in_centre_square(Vector2(24.99, -24.99)) and not g.in_centre_square(Vector2(25.0, 0.0)),
			"the centre square is 50 x 50 m, a man on its line is not inside")
	_check(g.in_ten_metre_circle(Vector2(0.0, 4.99)) and not g.in_ten_metre_circle(Vector2(5.01, 0.0)),
			"the ten metre circle is 10 m across")
	_check(not g.in_ten_metre_circle(Vector2(5.0, 0.0)), "a man on the circle's line is not inside (mid_nearest_m: 5 m)")


func _test_ball_flies_where_gravity_says() -> void:
	var b_s = _cls("BrainBall")
	var d = _d()
	if b_s == null or d == null:
		return
	var g := float(d.number("gravity_mps2"))
	var step := float(d.number("move_step_s"))
	var ball = b_s.new(d)
	_check((ball.problems as Array).is_empty(), "ball has its sourced numbers: %s" % str(ball.problems))
	var from := Vector3(1.0, -2.0, 1.5)
	var v := Vector3(12.0, 3.0, 9.0)
	ball.launch(from, v)
	_check(int(ball.mode) == b_s.Mode.FLIGHT, "a launched ball is in flight")
	var t_land := (v.z + sqrt(v.z * v.z + 2.0 * g * from.z)) / g
	var apex_t := v.z / g
	var steps := 0
	var apex := 0.0
	while float(steps + 1) * step < t_land and steps < 1000:
		ball.step(step)
		steps += 1
		apex = maxf(apex, float(ball.pos.z))
		var t := steps * step
		var want := from + v * t + Vector3(0.0, 0.0, -0.5 * g * t * t)
		_check(ball.pos.distance_to(want) < STEP_EPS, "step %d: the ball is where gravity puts it" % steps)
	_check(int(ball.landings) == 0 and int(ball.mode) == b_s.Mode.FLIGHT and not ball.has_bounced,
			"it has not met the grass before %.3f s" % t_land)
	# A float32 position is a micron or two off the sum: 2 µs past is past it.
	ball.step(t_land - float(steps) * step + 2e-6)
	var land := from + Vector3(v.x, v.y, 0.0) * t_land
	land.z = 0.0
	_check(int(ball.landings) == 1 and ball.pos.distance_to(land) < STEP_EPS,
			"it meets the grass where gravity says, %s (got %s)" % [str(land), str(ball.pos)])
	_check(int(ball.mode) == b_s.Mode.FLIGHT and ball.has_bounced and float(ball.vel.z) > 0.0,
			"and bounces off it, in the air again (%s)" % str(ball.vel))
	var top_z := from.z + v.z * apex_t - 0.5 * g * apex_t * apex_t
	_check(apex <= top_z + EPS, "it never rises above the gravity apex %.3f m" % top_z)
	var up = b_s.new(d)
	up.launch(Vector3(0, 0, 2), Vector3(0, 0, 5), true)
	_check(int(up.mode) == b_s.Mode.UP, "an umpire's throw is mode UP")
	up.step(step)
	_check(absf(up.pos.x) < EPS and absf(up.pos.y) < EPS, "a straight-up throw has nothing pushing it sideways")


func _test_ball_moves_only_by_flight_roll_or_holder() -> void:
	var b_s = _cls("BrainBall")
	var d = _d()
	if b_s == null or d == null:
		return
	var step := float(d.number("move_step_s"))
	var ball = b_s.new(d)
	var at := Vector3(3.0, 4.0, 0.0)
	ball.set_dead(at)
	for i in int(ceil(10.0 / step)):
		ball.step(step)
	_check(ball.pos == at and ball.vel == Vector3.ZERO, "a dead ball does not move in 10 s")
	ball.hold(7, Vector3(1, 1, 1))
	for i in int(ceil(1.0 / step)):
		ball.step(step)
	_check(ball.pos == Vector3(1, 1, 1) and ball.holder == 7, "a held ball moves only when its holder carries it")
	ball.carry(Vector3(2, 1, 1))
	_check(ball.pos == Vector3(2, 1, 1), "the holder carries it")
	ball.set_dead(at)
	ball.carry(Vector3(9, 9, 9))
	_check(ball.pos == at, "nobody carries a dead ball")


func _test_ball_roll_and_pick_up() -> void:
	var b_s = _cls("BrainBall")
	var d = _d()
	if b_s == null or d == null:
		return
	var decel := float(d.number("roll_decel_mps2"))
	var step := float(d.number("move_step_s"))
	var ball = b_s.new(d)
	ball.roll(Vector2.ZERO, Vector2(decel, 0.0))
	for i in int(ceil(2.0 / step)):
		ball.step(step)
	# From 6.3 m/s it stops after 1 s, 6.3 / 2 = 3.15 m on.
	_check(absf(float(ball.pos.x) - decel * 0.5) < STEP_EPS and ball.vel == Vector3.ZERO,
			"a roll at %.1f m/s stops after 1 s, %.2f m on (got %.4f)" % [decel, decel * 0.5, ball.pos.x])
	ball.roll(Vector2.ZERO, Vector2.ZERO)
	var reach := float(d.number("gather_reach"))
	var limit := float(d.number("gather_speed_limit"))
	_check(ball.can_gather(Vector3(reach - 0.01, 0, 0), Vector3.ZERO), "inside arm's reach, still: clean")
	_check(not ball.can_gather(Vector3(reach + 0.01, 0, 0), Vector3.ZERO), "past arm's reach: stays loose")
	_check(ball.can_gather(Vector3(0.1, 0, 0), Vector3(limit - 0.01, 0, 0)), "meeting it at just under the limit: clean")
	_check(not ball.can_gather(Vector3(0.1, 0, 0), Vector3(limit + 0.01, 0, 0)), "meeting it faster than the limit: loose")
	ball.set_dead(Vector3.ZERO)
	_check(not ball.can_gather(Vector3.ZERO, Vector3.ZERO), "a dead ball is never gathered")


## Every bounce is the P8 bounce model (BrainBall's notes), with no dice:
## Cross's table is read by tilt, on the straight line between his tilts; a
## ball dropped still from turf_test_drop_m at each of his tilts comes back up
## inside turf_test_back_m (his lowest share at its low end, his highest at its
## high end) and kicks toward the way its upper end leans at his kick share; a
## ball landing with no turning keeps m h^2 / (I + m h^2) of its speed along the
## ground, inside turf_test_along_keep (a check), and leaves turning as it
## rolls; one already rolling as it lands keeps all of it; the same landing
## bounces the same; in flight it turns at its turning; the step size never
## changes where it ends up; a bouncing ball settles into a roll and stops. A
## ball whose data lacks a line of Cross's table says which.
func _test_ball_bounces_as_the_turf_test() -> void:
	var b_s = _cls("BrainBall")
	var bd = _cls("BrainData")
	var d = _d()
	if b_s == null or bd == null or d == null:
		return
	var g := float(d.number("gravity_mps2"))
	var step := float(d.number("move_step_s"))
	var drop := float(d.number("turf_test_drop_m"))
	var back: Array = d.range_of("turf_test_back_m")
	var keep: Array = d.range_of("turf_test_along_keep")
	var m := float(d.number("ball_mass_kg"))
	var inertia := float(d.number("ball_inertia_kgm2"))
	var a := float(d.number("ball_long_semi_m"))
	var b := float(d.number("ball_short_semi_m"))
	var table := {}
	for id in d.ids_starting("bounce_up_ratio_t"):
		var tilt := str(id).substr("bounce_up_ratio_t".length())
		table[int(tilt)] = [float(d.number(id)), float(d.number("bounce_kick_ratio_t" + tilt))]
	var probe = b_s.new(d)
	_check((probe.problems as Array).is_empty() and table.size() == 11,
			"the ball has its bounce lines and Cross's 11 tilts: %s %s" % [str(probe.problems), str(table.keys())])
	if not (probe.problems as Array).is_empty() or table.size() != 11:
		return
	var bad := ""
	var lo_c := INF
	var hi_c := -INF
	for t in table:
		lo_c = minf(lo_c, float(table[t][0]))
		hi_c = maxf(hi_c, float(table[t][0]))
		var got: Array = probe.cross_at(float(t))
		if absf(float(got[0]) - float(table[t][0])) > EPS or absf(float(got[1]) - float(table[t][1])) > EPS:
			bad = "at %d degrees %s, Cross %s" % [t, str(got), str(table[t])]
	var mid: Array = probe.cross_at(26.0)
	_check(bad == "" and absf(float(mid[0]) - lerpf(table[20][0], table[32][0], 0.5)) < EPS
			and absf(float(mid[1]) - lerpf(table[20][1], table[32][1], 0.5)) < EPS,
			"Cross's shares are read at his tilts, and halfway between 20 and 32 degrees halfway between: %s %s" % [bad,
			str(mid)])
	_check(absf(probe.turf_up(lo_c) - sqrt(float(back[0]) / drop)) < EPS
			and absf(probe.turf_up(hi_c) - sqrt(float(back[1]) / drop)) < EPS,
			"Cross's lowest up share (%.3f) is the turf test's low end, his highest (%.3f) its high end" % [lo_c, hi_c])
	# Dropped still at each of his tilts, leaning toward +x.
	var t_drop := sqrt(2.0 * drop / g)
	var down := g * t_drop
	var highs := {}
	bad = ""
	for t in table:
		var r := deg_to_rad(float(t))
		var ball = b_s.new(d)
		ball.point(Vector3(cos(r), 0.0, sin(r)))
		ball.launch(Vector3(0.0, 0.0, drop), Vector3.ZERO)
		ball.step(t_drop + 1e-9)
		var up_t: float = probe.turf_up(float(table[t][0]))
		var want := Vector3(float(table[t][1]) * up_t / float(table[t][0]) * down, 0.0, up_t * down)
		var high := float(ball.vel.z) * float(ball.vel.z) / (2.0 * g)
		highs[t] = snappedf(high, 0.001)
		if bad == "" and (int(ball.landings) != 1 or not ball.has_bounced or ball.vel.distance_to(want) > STEP_EPS
				or high < float(back[0]) - STEP_EPS or high > float(back[1]) + STEP_EPS):
			bad = "%d degrees: %s, want %s (back up %.4f m)" % [t, str(ball.vel), str(want), high]
	_check(bad == "" and absf(float(highs[50]) - float(back[0])) < 0.002 and absf(float(highs[0]) - float(back[1])) < 0.002,
			"dropped still from %.1f m at each of Cross's tilts it comes back %s m up and kicks toward its upper end: %s %s" % [
			drop, str(back), bad, str(highs)])
	# Landing along the ground with no turning: the turf's grip.
	var keeps: Array = []
	bad = ""
	for t in [0, 40, 90]:
		var r := deg_to_rad(float(t))
		var h := sqrt(a * a * sin(r) * sin(r) + b * b * cos(r) * cos(r))
		var k := m * h * h / (inertia + m * h * h)
		keeps.append(snappedf(k, 0.001))
		var ball = b_s.new(d)
		ball.point(Vector3(cos(r), 0.0, sin(r)))
		ball.launch(Vector3(0.0, 0.0, 0.5), Vector3(0.0, 5.0, -3.0))
		ball.step(0.5)
		var fall := sqrt(9.0 + 2.0 * g * 0.5)
		var up_t: float = probe.turf_up(float(probe.cross_at(float(t))[0]))
		var kick := float(probe.cross_at(float(t))[1]) * up_t / float(probe.cross_at(float(t))[0]) * fall
		var b2 = b_s.new(d)
		b2.point(Vector3(cos(r), 0.0, sin(r)))
		b2.launch(Vector3(0.0, 0.0, 0.5), Vector3(0.0, 5.0, -3.0))
		b2.step(0.5)
		var flat := Vector2(ball.vel.x, ball.vel.y)
		var slip := flat + Vector2(-h * float(ball.spin.y), h * float(ball.spin.x))
		if bad == "" and (int(ball.landings) != 1 or flat.distance_to(Vector2(kick, 5.0 * k)) > STEP_EPS
				or slip.length() > STEP_EPS or ball.vel != b2.vel or ball.spin != b2.spin):
			bad = "%d degrees: along %s (want %s), slip %s; twin %s %s" % [t, str(flat), str(Vector2(kick, 5.0 * k)),
					str(slip), str(b2.vel), str(b2.spin)]
	print("  the turf's grip on a ball landing with no turning: keeps %s of its speed along the ground at 0, 40 and 90 degrees (turf test %s)" % [
			str(keeps), str(keep)])
	_check(bad == "" and keeps.all(func(k): return float(k) >= float(keep[0]) and float(k) <= float(keep[1])),
			"landing with no turning, the turf grips it until it rolls: it keeps %s, inside the turf test's %s, plus its kick, and the same landing bounces the same: %s" % [
			str(keeps), str(keep), bad])
	# Already rolling as it lands (lying flat, so no kick): the turf has nothing to grip.
	var rolling = b_s.new(d)
	rolling.point(Vector3(0.0, 1.0, 0.0))
	rolling.launch(Vector3(0.0, 0.0, 0.5), Vector3(5.0, 0.0, -3.0), false, Vector3(0.0, 5.0 / b, 0.0))
	rolling.step(0.5)
	_check(int(rolling.landings) == 1 and absf(float(rolling.vel.x) - 5.0) < STEP_EPS and absf(float(rolling.vel.y)) < STEP_EPS,
			"a flat ball already rolling as it lands keeps all its speed along the ground: %s" % str(rolling.vel))
	# Turning in flight: a quarter of a turn a second about y, for half a second.
	var turning = b_s.new(d)
	turning.point(Vector3(1.0, 0.0, 0.0))
	turning.launch(Vector3(0.0, 0.0, 5.0), Vector3.ZERO, false, Vector3(0.0, PI / 2.0, 0.0))
	turning.step(0.25)
	turning.step(0.25)
	_check(turning.axis.distance_to(Vector3(cos(PI / 4.0), 0.0, -sin(PI / 4.0))) < STEP_EPS,
			"in flight it turns at its turning: lying along x, a quarter turn a second about y for 0.5 s stands it 45 degrees: %s" % str(
			turning.axis))
	var low = b_s.new(d)
	low.launch(Vector3(0.0, 0.0, -1e-6), Vector3(3.0, 0.0, -2.0))
	low.step(step)
	_check(int(low.landings) == 1 and float(low.pos.z) >= 0.0 and low.has_bounced,
			"a step that ends a micron under the grass, still falling, bounces at once: %s, %d landings" % [
			str(low.pos), int(low.landings)])
	# Stepped at 1/40 s, 1/120 s and 0.4 s (several bounces in one step), looked
	# at 1.2 s, just after its first bounce, and at 8 s.
	var ends: Array = []
	var firsts: Array = []
	for n_steps in [320, 960, 20]:
		var dt := 8.0 / float(n_steps)
		var ball = b_s.new(d)
		ball.point(Vector3(1.0, 0.5, 1.0))
		ball.launch(Vector3(0.0, 0.0, 1.5), Vector3(6.0, 2.0, 4.0), false, Vector3(3.0, -8.0, 0.0))
		for n in n_steps:
			ball.step(dt)
			if n + 1 == roundi(BOUNCE_LOOK_S / dt):
				firsts.append([ball.pos, ball.vel, ball.axis, ball.spin, int(ball.landings)])
		ends.append(ball)
	var same := true
	for f in firsts:
		same = same and int(f[4]) == 1 and (f[0] as Vector3).distance_to(firsts[0][0]) < STEP_EPS
		same = same and (f[1] as Vector3).distance_to(firsts[0][1]) < STEP_EPS and (f[2] as Vector3).distance_to(
				firsts[0][2]) < STEP_EPS and (f[3] as Vector3).distance_to(firsts[0][3]) < STEP_EPS
	_check(same, "stepped at 1/40 s, 1/120 s or 0.4 s it meets the grass and bounces the same: at %.1f s %s" % [
			BOUNCE_LOOK_S, str(firsts)])
	var widest := 0.0
	for e in ends:
		widest = maxf(widest, e.pos.distance_to(ends[0].pos))
	print("  a turning ball after 8 s stepped three ways: %d bounces each, ends %.3f m apart (single-precision rounding, magnified by its turning at each bounce)" % [
			int(ends[0].landings), widest])
	var all_stop := true
	var stops: Array = []
	for e in ends:
		all_stop = all_stop and int(e.landings) == int(ends[0].landings) and int(e.mode) == b_s.Mode.LOOSE \
				and e.vel.length() < EPS
		stops.append("%s after %d" % [str(e.pos), int(e.landings)])
	_check(all_stop, "stepped three ways it bounces as often and stops: %s" % str(stops))
	_check(int(ends[0].mode) == b_s.Mode.LOOSE and ends[0].vel.length() < EPS and int(ends[0].landings) >= 3,
			"after %d bounces it rolls, and after 8 s it has stopped: mode %d, %s m/s" % [int(ends[0].landings),
			int(ends[0].mode), str(ends[0].vel)])
	var short_rules: Dictionary = (d.rules as Dictionary).duplicate(true)
	var p8: Array = (short_rules["phases"]["P8"] as Dictionary)["facts"]
	for f in p8.duplicate():
		if str((f as Dictionary).get("id", "")) == "bounce_up_ratio_t50":
			p8.erase(f)
	var short_ball = b_s.new(bd.from_parts(short_rules, d.grounds, d.boundaries))
	_check(str(short_ball.problems).contains("bounce_kick_ratio_t50 has no bounce_up_ratio_t50"),
			"a ball whose data lacks a line of Cross's table says which: %s" % str(short_ball.problems))


## Who can take the ball (BrainBall.can_take), for a man of 185 cm whose hands
## reach ruck_standing_reach_ratio times his height: a ball in the air that has
## not bounced he takes as a handball is, at any speed, when it is within an arm
## of his shoulder line (the grass up to his reach less an arm); once it has
## bounced, or along the grass, only within the clean pick-up limit; an umpire's
## throw never, until the rucks have missed it.
func _test_ball_taken_from_the_air_and_off_the_ground() -> void:
	var b_s = _cls("BrainBall")
	var d = _d()
	if b_s == null or d == null:
		return
	var g := float(d.number("gravity_mps2"))
	var reach := float(d.number("gather_reach"))
	var limit := float(d.number("gather_speed_limit"))
	var top := float(d.number("ruck_standing_reach_ratio")) * 1.85
	var ball = b_s.new(d)
	ball.launch(Vector3(0.0, 0.0, 1.2), Vector3(20.0, 0.0, -2.0))
	_check(ball.can_take(Vector2(0.3, 0.0), Vector2.ZERO, top),
			"a ball in the air at 20 m/s, 0.3 m from a still man, is his, as a handball is")
	_check(not ball.can_take(Vector2(0.0, reach + 0.01), Vector2.ZERO, top),
			"but not by a man an arm and a centimetre to the side")
	ball.launch(Vector3(0.0, 0.0, top - 0.01), Vector3.ZERO)
	_check(ball.can_take(Vector2.ZERO, Vector2.ZERO, top), "a ball just under his reach, straight above him, is his")
	ball.launch(Vector3(0.0, 0.0, top + 0.01), Vector3.ZERO)
	_check(not ball.can_take(Vector2.ZERO, Vector2.ZERO, top), "a ball just over his reach is not")
	ball.launch(Vector3(0.0, 0.0, 2.0), Vector3(0.0, 0.0, 5.0), true)
	_check(not ball.can_take(Vector2.ZERO, Vector2.ZERO, top), "the umpire's throw is nobody's but the rucks'")
	ball.open_to_all()
	_check(int(ball.mode) == b_s.Mode.FLIGHT and ball.can_take(Vector2.ZERO, Vector2.ZERO, top),
			"a throw the rucks did not hit is anyone's within reach")
	# Skimming in at 20 m/s from 0.3 m, point down (a ball points straight up
	# until something turns it), it meets the grass after 0.25 s and leaves it at
	# about 14 m/s along the grass: looked at 0.01 s after the bounce.
	ball.launch(Vector3(0.0, 0.0, 0.3), Vector3(20.0, 0.0, 0.0))
	ball.step(sqrt(0.6 / g) + 0.01)
	var on := Vector2(ball.pos.x, ball.pos.y)
	var with := Vector2(ball.vel.x, ball.vel.y)
	_check(ball.has_bounced and int(ball.mode) == b_s.Mode.FLIGHT, "it bounced")
	_check(not ball.can_take(on, Vector2.ZERO, top),
			"a still man cannot take a bouncing ball going past at %.1f m/s" % ball.vel.length())
	# Running with it, only its 1.6 m/s back up meets his hands.
	_check(absf(float(ball.vel.z)) < limit - 1.0 and ball.can_take(on, with, top),
			"a man running with it takes it (it meets his hands at %.2f m/s)" % absf(float(ball.vel.z)))
	ball.roll(Vector2.ZERO, Vector2(limit - 0.1, 0.0))
	_check(ball.can_take(Vector2(0.2, 0.0), Vector2.ZERO, top), "a ball rolling at just under the limit: his")
	ball.roll(Vector2.ZERO, Vector2(limit + 0.1, 0.0))
	_check(not ball.can_take(Vector2(0.2, 0.0), Vector2.ZERO, top), "rolling faster than the limit: loose")
	ball.hold(3, Vector3.ZERO)
	_check(not ball.can_take(Vector2.ZERO, Vector2.ZERO, top), "a held ball is not taken")
	ball.set_dead(Vector3.ZERO)
	_check(not ball.can_take(Vector2.ZERO, Vector2.ZERO, top), "nor a dead one")


## Test (i): no one runs faster than his own rated top speed.
func _test_no_one_faster_than_his_rated_top_speed() -> void:
	var m_s = _cls("BrainMovement")
	var d = _d()
	if m_s == null or d == null:
		return
	var step := float(d.number("move_step_s"))
	_check(step > 0.0, "the movement step is sourced (%s)" % str(step))
	# Every Speed rating in the two real squads test (b) fields.
	var ratings: Array = []
	for club in ["GEE", "HAW"]:
		for pl in GameDB.club_list(club):
			var sp: float = m_s.speed_of(pl)
			if not is_nan(sp) and not ratings.has(sp):
				ratings.append(sp)
	ratings.sort()
	_check(ratings.size() >= 2, "the GEE and HAW lists give Speed ratings (%d distinct, %s to %s)" % [ratings.size(),
			str(ratings.front()), str(ratings.back())])
	var bl: Dictionary = d.body_lines()
	for r in ratings:
		var man = m_s.new(r, d, Vector2.ZERO)
		var top := BrainRules.top_speed_in(bl, r)
		var tau := BrainRules.sprint_tau_in(bl, r)
		_check(absf(float(man.top) - top) < EPS, "Speed %d: top %.3f m/s from his rating" % [r, top])
		man.set_target(Vector2(200.0, 0.0))
		var fastest := 0.0
		var over := 0
		for i in int(RUN_S / step):
			if i == int(TURN_AT_S / step):
				man.react(Vector2(-50.0, 80.0), 0.0)
			var before: Vector2 = man.pos
			man.step(step)
			var mps: float = (man.pos - before).length() / step
			fastest = maxf(fastest, mps)
			if mps > top + EPS:
				over += 1
		_check(over == 0, "Speed %d: no step above his top %.3f m/s (%d steps over)" % [r, top, over])
		# From rest the sourced curve covers top x (dt - tau (e^-(t-dt)/tau - e^-t/tau))
		# in the step ending at the turn; he must reach that step's mean speed.
		var t1 := TURN_AT_S
		var t0 := t1 - step
		var curve_mps := top * (step - tau * (exp(-t0 / tau) - exp(-t1 / tau))) / step
		_check(fastest >= curve_mps - EPS, "Speed %d: he reaches the sprint curve's %.3f m/s at %.0f s (fastest %.3f, top %.3f)" % [
				r, curve_mps, TURN_AT_S, fastest, top])
		_check(int(man.instant_turns) > 0, "Speed %d: his instant turn after the carry is counted (%d)" % [r, man.instant_turns])
	var nobody = m_s.new(m_s.speed_of({"attr": {}}), d, Vector2.ZERO)
	_check(is_nan(m_s.speed_of({"attr": {}})) and not (nobody.problems as Array).is_empty(),
			"a man with no Speed rating gets no made-up one and is not moved")
	var straight = m_s.new(70.0, d, Vector2.ZERO)
	straight.set_target(Vector2(100.0, 0.0))
	for i in 25:
		straight.step(step)
	_check(int(straight.instant_turns) == 0, "running straight at his target is no turn")
	var quick = m_s.new(70.0, d, Vector2.ZERO)
	quick.set_velocity(Vector2(50.0, 0.0))
	_check(absf(quick.vel.length() - float(quick.top)) < EPS, "a speed handed in above his top is cut to it")


## The director's 11 Dec ruling (DIR-2026-12-11-REACT): the 0.7 s starts only
## when something new happens that changes his run, counted from the moment it
## happened; re-reckoning where he is going never restarts or stretches it.
func _test_reaction_from_the_happening() -> void:
	var m_s = _cls("BrainMovement")
	var d = _d()
	if m_s == null or d == null:
		return
	var step := float(d.number("move_step_s"))
	var reaction := float(d.number("reaction_s"))
	# The step is 1/40 s (DIR-2026-12-11-STEP): the reaction is 28 whole steps.
	_check(is_equal_approx(step, 0.025) and roundi(reaction / step) == 28,
			"the step is 1/40 s and the 0.7 s reaction is 28 whole steps (step %s)" % str(step))
	var whole := roundi(reaction / step)
	var running := func():
		var m = m_s.new(70.0, d, Vector2.ZERO)
		m.set_target(Vector2(100.0, 0.0))
		for i in 50:
			m.step(step)
		return m
	# Something new, just now: he carries his line for 0.7 s, then turns.
	var turn = running.call()
	var v0: Vector2 = turn.vel
	var y0: float = turn.pos.y
	turn.react(Vector2(0.0, 100.0), 0.0)
	for i in whole:
		turn.step(step)
	_check(absf(float(turn.pos.y) - y0) < EPS and turn.vel == v0 and int(turn.instant_turns) == 0,
			"for all 28 steps (0.7 s) after a tap he carries his line")
	turn.step(step)
	_check(float(turn.pos.y) > y0 and int(turn.instant_turns) == 1, "and on the 29th he heads for the new target")
	# He sees it at his next think, 0.16 s after the tap: 0.54 s more, not 0.7 s.
	var late = running.call()
	var lv: Vector2 = late.vel
	var ly: float = late.pos.y
	late.react(Vector2(0.0, 100.0), 0.16)
	var late_steps := int(floor((reaction - 0.16) / step))
	for i in late_steps:
		late.step(step)
	_check(absf(float(late.pos.y) - ly) < EPS and late.vel == lv, "a man who thinks 0.16 s after the tap carries until 0.7 s after it")
	late.step(step)
	_check(float(late.pos.y) > ly, "and turns in the step where 0.7 s after the tap falls, not 0.86 s (step %d)" % (late_steps + 1))
	# Something new 0.7 s or more ago, or happening before it happened.
	for since in [reaction, 1.0]:
		var old = running.call()
		var oy: float = old.pos.y
		old.react(Vector2(0.0, 100.0), since)
		_check(float(old.carry_left()) == 0.0, "something new %.2f s ago leaves no carry" % since)
		old.step(step)
		_check(float(old.pos.y) > oy, "so he turns at once (%.2f s ago)" % since)
	var ahead = running.call()
	ahead.react(Vector2(0.0, 100.0), -0.5)
	_check(absf(float(ahead.carry_left()) - reaction) < EPS, "nothing carries longer than 0.7 s, even from a time not yet come")
	# A man standing still has no line to carry.
	var still = m_s.new(70.0, d, Vector2.ZERO)
	still.react(Vector2(0.0, 100.0), 0.0)
	_check(float(still.carry_left()) == 0.0, "a man standing still starts no carry")
	still.step(step)
	_check(float(still.pos.y) > 0.0, "and sets off for the new target at once")
	# Nor has one only being jostled where he stands; one who has got going does.
	var first = m_s.new(70.0, d, Vector2.ZERO)
	first.set_target(Vector2(100.0, 0.0))
	first.step(step)
	var pace: float = first.vel.length()
	for jostled in [true, false]:
		var m = m_s.new(70.0, d, Vector2.ZERO)
		m.set_velocity(Vector2(pace * (0.9 if jostled else 1.5), 0.0))
		m.react(Vector2(0.0, 100.0), 0.0)
		_check((float(m.carry_left()) == 0.0) == jostled, "at %.2f m/s, his first step being %.2f, he %s" % [
				m.vel.length(), pace, "carries nothing" if jostled else "carries his line"])
	# Nor has one who has come to a stop part-way through a reaction (a ruck down from his jump).
	var down = m_s.new(70.0, d, Vector2.ZERO)
	down.set_velocity(Vector2(4.0, 0.0))
	down.react(Vector2(0.0, 100.0), 0.0)
	down.set_velocity(Vector2.ZERO)
	down.step(step)
	_check(float(down.carry_left()) == 0.0 and float(down.pos.y) > 0.0, "a man brought to a stop has no line left: he is off at once")
	# Re-reckoning with nothing new: no reaction, he turns at once.
	var recount = running.call()
	var ry: float = recount.pos.y
	recount.set_target(Vector2(0.0, 100.0))
	recount.step(step)
	_check(float(recount.pos.y) > ry, "re-reckoning where he is going is no reaction: he turns at once")
	# Re-reckoning during a reaction neither restarts nor stretches it.
	var mid = running.call()
	var mv: Vector2 = mid.vel
	mid.react(Vector2(0.0, 100.0), 0.0)
	for i in 10:
		mid.step(step)
	mid.set_target(Vector2(0.0, -100.0))
	for i in whole - 10:
		mid.step(step)
	_check(mid.vel == mv, "re-reckoning 0.25 s into a reaction lets it run on")
	mid.step(step)
	_check(float(mid.vel.y) < 0.0, "and it ends 0.7 s after the tap, toward the re-reckoned target")
	# A second happening that changes his run again: the later of the two ends.
	var twice = running.call()
	var tv: Vector2 = twice.vel
	twice.react(Vector2(0.0, 100.0), 0.0)
	for i in 10:
		twice.step(step)
	twice.react(Vector2(0.0, -100.0), 0.0)
	for i in whole:
		twice.step(step)
	_check(twice.vel == tv, "a second happening 0.25 s later carries him until 0.7 s after it")
	twice.step(step)
	_check(float(twice.vel.y) < 0.0, "then he heads for the second target")
	# A second happening whose 0.7 s ends sooner does not cut the first short.
	var sooner = running.call()
	sooner.react(Vector2(0.0, 100.0), 0.0)
	for i in 10:
		sooner.step(step)
	var left: float = sooner.carry_left()
	sooner.react(Vector2(0.0, -100.0), 0.5)
	_check(float(sooner.carry_left()) == left, "a second happening seen 0.5 s late keeps the first one's longer carry")
	# A happening that leaves his run as it is: no reaction.
	var same = running.call()
	var target: Vector2 = same.target
	same.react(target, 0.0)
	_check(float(same.carry_left()) == 0.0, "a happening that does not change where he is going starts no reaction")


func _test_static_assign_matches_the_screen() -> void:
	var list: Array = GameDB.club_list("GEE")
	var sq := Squad.new("Geelong", list, true, "GEE")
	_check(sq.ground.size() == 18, "Geelong fields 18")
	var placed: Array = FormationView.assign(sq.ground, sq.bench)
	var fv := FormationView.new()
	var screen: Array = fv._assign(sq.ground, sq.bench)
	fv.free()
	_check(placed.size() == screen.size() and placed.size() == 18 + sq.bench.size(), "same count as the screen")
	var same := true
	for i in placed.size():
		if str(placed[i]["slot"]["key"]) != str(screen[i]["slot"]["key"]) or placed[i]["player"] != screen[i]["player"]:
			same = false
	_check(same, "the static assign places every man where the screen does")


func _sides() -> Array:
	var h := Squad.new("Geelong", GameDB.club_list("GEE"), true, "GEE")
	var a := Squad.new("Hawthorn", GameDB.club_list("HAW"), false, "HAW")
	return [_no_roles(FormationView.assign(h.ground, h.bench)), _no_roles(FormationView.assign(a.ground, a.bench))]


## `assigned` with no man's retired 13 Dec roles and no DNA (copies): these tests check the
## physics and the play of a man with none; what the DNA changes is tests/test_brain_dna.gd.
func _no_roles(assigned: Array) -> Array:
	return assigned.map(func(e):
		var c: Dictionary = (e as Dictionary).duplicate()
		c["player"] = (c["player"] as Dictionary).duplicate()
		(c["player"] as Dictionary).erase("roles")
		(c["player"] as Dictionary).erase("dna")
		return c)


## His 9 Dec ruling (DIR-2026-12-09-HAND): a real player is right-handed
## unless a source says otherwise; a new player is left-handed about 1 time in
## 10, always the same hand, from nothing but his id. Without the
## left_handed_share line nobody's hand is guessed and no ball-up is set up.
func _test_each_man_his_own_hand() -> void:
	var d = _d()
	var bd = _cls("BrainData")
	var bg = _cls("BrainGround")
	var cs = _cls("BrainCentreSetup")
	if d == null or bd == null or bg == null or cs == null:
		return
	var real := 0
	var real_left := 0
	for code in ["GEE", "HAW"]:
		for p in GameDB.club_list(code):
			if bool((p as Dictionary).get("generated", false)):
				continue
			real += 1
			if d.hand_of(p) != "R":
				real_left += 1
	_check(real > 0 and real_left == 0, "every real Geelong and Hawthorn player is right-handed (%d of %d not)" % [
			real_left, real])
	var sourced: Dictionary = (GameDB.club_list("GEE")[0] as Dictionary).duplicate(true)
	sourced["hand"] = "L"
	_check(d.hand_of(sourced) == "L", "a real player a source makes left-handed is left-handed")
	var made := 0
	var left := 0
	var steady := true
	var a_left: Dictionary = {}
	var a_right: Dictionary = {}
	for year in range(int(HAND_YEARS[0]), int(HAND_YEARS[1]) + 1):
		for p in Prospects.generate_class(year, HAND_SEED):
			made += 1
			var h: String = d.hand_of(p)
			if h != d.hand_of((p as Dictionary).duplicate(true)) or (h != "L" and h != "R"):
				steady = false
			if h == "L":
				left += 1
				if a_left.is_empty():
					a_left = p
			elif a_right.is_empty():
				a_right = p
	var share := float(left) / float(maxi(made, 1))
	print("Hands: %d of %d new players in the %d-%d draft classes are left-handed (%.1f in 100)." % [left, made,
			HAND_YEARS[0], HAND_YEARS[1], share * 100.0])
	_check(made > 0 and steady, "each new player has one hand, the same every time he is asked (%d men)" % made)
	_check(share >= float(HAND_SHARE_BAND[0]) and share <= float(HAND_SHARE_BAND[1]),
			"about 1 new player in 10 is left-handed: %d of %d" % [left, made])
	var many_left := 0
	for i in HAND_IDS:
		if d.hand_of({"id": "T_%d" % i, "generated": true}) == "L":
			many_left += 1
	var many_share := float(many_left) / float(HAND_IDS)
	_check(many_share >= float(HAND_IDS_BAND[0]) and many_share <= float(HAND_IDS_BAND[1]),
			"about 1 in 10 over %d made-up ids: %d" % [HAND_IDS, many_left])
	_check(absf(bd.id_share("hand", HAND_PIN_ID) - HAND_PIN) < 1e-9,
			"%s's share is %.12f, as worked out outside the engine (%.12f)" % [HAND_PIN_ID,
			bd.id_share("hand", HAND_PIN_ID), HAND_PIN])
	if a_left.is_empty() or a_right.is_empty():
		_check(false, "the classes hold both a left- and a right-handed new player")
		return
	# His hand is his own: a new name (a father-son draftee's family name) or a
	# kicking foot (Club Forge's choice) leaves it.
	for p in [a_left, a_right]:
		var other := (p as Dictionary).duplicate(true)
		var was: String = d.hand_of(p)
		other["name"] = "Someone Else"
		other["generic_name"] = "Someone Else"
		other["foot"] = "R" if was == "L" else "L"
		_check(d.hand_of(other) == was, "a new %s-handed player keeps his hand with a new name and the other foot" % was)
	# Nothing to read it from, no guess: a sourced hand that is not R or L, or a
	# new player with no id.
	var odd: Dictionary = sourced.duplicate(true)
	odd["hand"] = "left"
	_check(d.hand_of(odd) == "" and d.hand_unknown_why(odd).contains("not R or L"),
			"a sourced hand that is not R or L is not guessed: %s" % d.hand_unknown_why(odd))
	var no_id: Dictionary = a_left.duplicate(true)
	no_id.erase("id")
	_check(d.hand_of(no_id) == "" and d.hand_unknown_why(no_id).contains("no id"),
			"a new player with no id has no hand guessed: %s" % d.hand_unknown_why(no_id))
	# A refused side places nobody, the home side's men included: the away ruck
	# with no id, then an away side a man short.
	var full = _ground(TRACED)
	if full != null:
		for case in ["no id", "not 18"]:
			var two := _sides()
			var away: Array = _with_ruck(two[1], no_id) if case == "no id" else _less_one(two[1])
			var rng_r := RandomNumberGenerator.new()
			rng_r.seed = SEED_FROM
			var refused: Dictionary = cs.place(full, d, two[0], away, rng_r)
			_check((refused["men"] as Array).is_empty() and (refused["left_out"] as Array).is_empty()
					and str(refused["problems"]).contains(case),
					"a refused away side (%s) leaves no men placed: %d men, %s" % [case,
					(refused["men"] as Array).size(), str(refused["problems"])])
	# No line, no guess.
	var rules: Dictionary = (d.rules as Dictionary).duplicate(true)
	(rules["body"] as Dictionary).erase("left_handed_share")
	var gapped = bd.from_parts(rules, d.grounds, d.boundaries)
	_check(gapped.hand_of(a_left) == "" and gapped.missing.has("left_handed_share"),
			"with no left_handed_share line a new player's hand is not guessed")
	_check(gapped.hand_of(sourced) == "L", "a sourced hand still reads with no left_handed_share line")
	var g = bg.named(TRACED, gapped)
	var sides := _sides()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED_FROM
	var r: Dictionary = cs.place(g, gapped, sides[0], sides[1], rng)
	_check((r["men"] as Array).is_empty() and str(r["problems"]).contains("left_handed_share"),
			"no centre ball-up is set up without the left_handed_share line: %s" % str(r["problems"]))


## `assigned` (a FormationView.assign() list) with `ruck` in the ruck slot, on
## a copy: the club's own list is not touched.
func _with_ruck(assigned: Array, ruck: Dictionary) -> Array:
	var out: Array = []
	for e in assigned:
		var c: Dictionary = (e as Dictionary).duplicate()
		if not bool(c.get("bench", false)) and str((c["slot"] as Dictionary)["key"]) == "RUCK":
			c["player"] = ruck.duplicate(true)
		out.append(c)
	return out


## A copy of the ruck of `assigned` with `hand` as a sourced fact.
func _ruck_with_hand(assigned: Array, hand: String) -> Dictionary:
	for e in assigned:
		if not bool(e.get("bench", false)) and str((e["slot"] as Dictionary)["key"]) == "RUCK":
			var p: Dictionary = (e["player"] as Dictionary).duplicate(true)
			p["hand"] = hand
			return p
	return {}


## `assigned` without its first man on the ground (a copy).
func _less_one(assigned: Array) -> Array:
	var out: Array = []
	var dropped := false
	for e in assigned:
		if not dropped and not bool(e.get("bench", false)):
			dropped = true
			continue
		out.append(e)
	return out


## The first left- and right-handed new players of the hand test's draft
## classes, by hand ({"L": player, "R": player}), with no "hand" on them.
func _new_men_by_hand(d) -> Dictionary:
	var out := {}
	for year in range(int(HAND_YEARS[0]), int(HAND_YEARS[1]) + 1):
		for p in Prospects.generate_class(year, HAND_SEED):
			var h: String = d.hand_of(p)
			if not out.has(h):
				out[h] = p
			if out.has("L") and out.has("R"):
				return out
	return out


## The level mid stands on the side of his ruck's own hand, on either side of
## the ground and for either hand, whether a source names the ruck's hand or he
## is a new player whose hand comes from his id: back over that shoulder, as far
## behind the ball as out to the side. The other inside mid stands straight
## behind the ruck, at least an arm's length behind the circle's edge, and the
## mid ahead beside the other ruck, an arm's length to the side that ruck taps
## to.
func _test_level_mid_on_his_rucks_hand() -> void:
	var cs = _cls("BrainCentreSetup")
	var d = _d()
	var g = _ground(TRACED)
	if cs == null or d == null or g == null:
		return
	var arm := float(d.need("gather_reach"))
	var new_men := _new_men_by_hand(d)
	if not (new_men.has("L") and new_men.has("R")):
		_check(false, "the draft classes hold a left- and a right-handed new player")
		return
	for case in [["sourced", "L", "R"], ["sourced", "R", "L"], ["new", "L", "R"], ["new", "R", "L"]]:
		var hands := [str(case[1]), str(case[2])]
		var sides := _sides()
		var rucks: Array = []
		for k in 2:
			var ruck: Dictionary = _ruck_with_hand(sides[k], hands[k]) if case[0] == "sourced" \
					else (new_men[hands[k]] as Dictionary)
			if case[0] == "new":
				_check(not ruck.has("hand") and d.hand_of(ruck) == hands[k],
						"the new ruck has no hand written on him and reads %s-handed" % hands[k])
			rucks.append(ruck)
		var home := _with_ruck(sides[0], rucks[0])
		var away := _with_ruck(sides[1], rucks[1])
		var rng := RandomNumberGenerator.new()
		rng.seed = SEED_FROM
		var r: Dictionary = cs.place(g, d, home, away, rng)
		var men: Array = r["men"]
		_check(men.size() == 36 and cs.problems_of(g, d, men, r["left_out"]).is_empty(),
				"%s rucks, home %s-handed, away %s-handed: a legal setup: %s" % [case[0], hands[0], hands[1],
				str(r["problems"])])
		for k in 2:
			var side := 1 if k == 0 else -1
			var at := {}
			for m in men:
				if int(m["side"]) == side:
					at[str(m["slot"])] = m["at"]
			if not (at.has("RUCK") and at.has("IL") and at.has("IR")):
				_check(false, "side %d has its ruck and both inside mids placed" % side)
				continue
			var hand: String = hands[k]
			var level := "IL" if hand == "L" else "IR"
			var behind := "IR" if level == "IL" else "IL"
			# His own left (-1) or right (1) as he faces the goal he attacks, on
			# the ground's y: the team sheet's own sides (_slot_side).
			var own := -1.0 if hand == "L" else 1.0
			var rk: Vector2 = at["RUCK"]
			var lv: Vector2 = at[level]
			var bh: Vector2 = at[behind]
			_check(absf(lv.x + float(side) * absf(lv.y)) < PLACE_EPS and signf(lv.y) == own * float(side),
					"side %d, %s %s-handed ruck: %s where he taps it, back over his %s shoulder (%s)" % [side, case[0],
					hand, level, "left" if hand == "L" else "right", str(lv)])
			_check(absf(bh.y) < EPS and bh.x * float(side) < rk.x * float(side),
					"side %d, %s %s-handed ruck: %s behind him" % [side, case[0], hand, behind])
			var other_own := -1.0 if hands[1 - k] == "L" else 1.0
			var c: Vector2 = at["C"]
			_check(c.x * float(side) > 0.0 and absf(c.y - other_own * float(-side) * arm) < PLACE_EPS,
					"side %d: C beside the other ruck, an arm's length to the side that %s-hander taps to (%s)" % [side,
					hands[1 - k], str(c)])


## Nobody is left out since the director placed the full forward in the
## goal square (DIR-2026-12-09-SIXTH).
func _expected_left_out(left_out: Array) -> bool:
	return left_out.is_empty()


## The director's 11 Dec ruling (DIR-2026-12-11-BACKS): each back stands one
## arm's reach nearer the goal he defends than his man, on the line from his man
## to that goal's middle. "" when all twelve stand so, else the first that
## does not.
func _backs_goal_side(cs, g, d, men: Array) -> String:
	var reach := float(d.need("gather_reach"))
	var at := {}
	for m in men:
		at["%d:%s" % [int(m["side"]), str(m["slot"])]] = m["at"]
	var mirror: Dictionary = cs._mirror_pairs()
	var n := 0
	for m in men:
		var slot := str(m["slot"])
		if not mirror.has(slot):
			continue
		var side := int(m["side"])
		var key := "%d:%s" % [-side, str(mirror[slot])]
		if not at.has(key):
			return "side %d %s: his man %s is not on the ground" % [side, slot, key]
		var his: Vector2 = at[key]
		var goal: Vector2 = g.goal_centre(-side)
		var back: Vector2 = m["at"]
		var on_line := absf((goal - his).normalized().cross(back - his)) < PLACE_EPS
		if not on_line or absf(back.distance_to(his) - reach) > PLACE_EPS \
				or back.distance_to(goal) >= his.distance_to(goal):
			return "side %d %s at %s, not %.3f m goal side of his man at %s" % [side, slot, str(back), reach, str(his)]
		n += 1
	return "" if n == 12 else "%d of 12 backs checked" % n


## Test (b): a legal setup on 200 seeds at each test ground, checked strictly,
## and a ground with no line refused by name.
func _test_legal_setup_200_seeds() -> void:
	var cs = _cls("BrainCentreSetup")
	var d = _d()
	if cs == null or d == null:
		return
	var sides := _sides()
	var total := 0
	var shown := 0
	for name in GROUNDS:
		var g = _ground(name)
		if g == null:
			return
		var legal := 0
		for i in SEEDS:
			var rng := RandomNumberGenerator.new()
			rng.seed = SEED_FROM + i
			var r: Dictionary = cs.place(g, d, sides[0], sides[1], rng)
			var bad: Array = (r["problems"] as Array) + cs.problems_of(g, d, r["men"], r["left_out"])
			if not _expected_left_out(r["left_out"]):
				bad.append("left out %s, not nobody" % str(r["left_out"]))
			var ff_ok := 0
			for m in r["men"]:
				if str(m["slot"]) == "FF":
					var at: Vector2 = m["at"]
					var goal: Vector2 = g.goal_centre(int(m["side"]))
					if absf(at.distance_to(goal) - float(d.need("fwd_goal_square_m"))) < EPS and absf(at.y - goal.y) < EPS:
						ff_ok += 1
			if ff_ok != 2:
				bad.append("%d of 2 full forwards in the middle of the goal square" % ff_ok)
			var backs := _backs_goal_side(cs, g, d, r["men"])
			if backs != "":
				bad.append(backs)
			if bad.is_empty():
				legal += 1
			elif shown < 5:
				shown += 1
				_check(false, "%s seed %d: %s" % [name, SEED_FROM + i, str(bad)])
		_check(legal == SEEDS, "%d of %d %s setups legal, all 36 men placed (seeds %d-%d)" % [legal, SEEDS, name,
				SEED_FROM, SEED_FROM + SEEDS - 1])
		total += legal
	var none = _ground(NO_LINE)
	if none != null:
		var rng := RandomNumberGenerator.new()
		rng.seed = SEED_FROM
		var r: Dictionary = cs.place(none, d, sides[0], sides[1], rng)
		_check(str(r["problems"]).contains("no boundary line") and (r["men"] as Array).is_empty(),
				"%s, with no line, is refused by name and places nobody: %s" % [NO_LINE, str(r["problems"])])
	print("Test (b) as the plan writes it (400 full 6-6-6 setups on the MCG and Marvel): %s. %d of 400 placed." % [
			"MET" if total == SEEDS * GROUNDS.size() else "NOT MET", total])


## Where the men in the middle and on the wings stand at the throw, over SEEDS
## setups (the director's picks off c1_places_board, 12 Dec): each ruck with his
## heels on the back of the circle every time; each mid from toes on its edge to
## mid_back_m further back, the one behind his ruck never nearer than an arm's
## length behind the edge, and across the seeds they use that whole stretch
## rather than one place; each wing on the square's line level with the ball, an
## arm's length on his own defensive side, his opponent beside him.
func _test_centre_men_where_the_board_puts_them() -> void:
	var cs = _cls("BrainCentreSetup")
	var d = _d()
	var g = _ground(WORLD_GROUND)
	if cs == null or d == null or g == null:
		return
	var sides := _sides()
	var arm := float(d.need("gather_reach"))
	var body := float(d.need("ruck_half_width_m"))
	var back: Array = d.need_range("mid_back_m")
	var edge := float(d.need("mid_nearest_m")) + body
	var half_sq := float(d.need("centre_square_m")) * 0.5
	var lo := {}
	var hi := {}
	var bad: Array = []
	for i in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = SEED_FROM + i
		for m in cs.place(g, d, sides[0], sides[1], rng)["men"]:
			var slot := str(m["slot"])
			var at: Vector2 = m["at"]
			var s := float(m["side"])
			if slot == "RUCK" and at.distance_to(Vector2(-s * _circle_back(d), 0.0)) > PLACE_EPS:
				bad.append("seed %d side %d ruck at %s" % [SEED_FROM + i, int(s), str(at)])
			elif slot in ["WL", "WR"] and (absf(at.x + s * arm) > PLACE_EPS or absf(absf(at.y) - half_sq) > PLACE_EPS):
				bad.append("seed %d side %d %s at %s" % [SEED_FROM + i, int(s), slot, str(at)])
			elif slot in ["C", "IL", "IR"]:
				var key := "behind" if absf(at.y) < EPS else ("ahead" if at.x * s > 0.0 else "level")
				var r := at.length()
				lo[key] = minf(float(lo.get(key, INF)), r)
				hi[key] = maxf(float(hi.get(key, 0.0)), r)
	_check(bad.is_empty(), "every ruck on the back of the circle and every wing level with the ball: %s" % str(bad.slice(0, 4)))
	for key in ["ahead", "level", "behind"]:
		var from: float = edge + float(back[0]) + (arm if key == "behind" else 0.0)
		var to: float = edge + float(back[1])
		var near := float(lo.get(key, INF))
		var far := float(hi.get(key, 0.0))
		_check(near >= from - PLACE_EPS and far <= to + PLACE_EPS and far - near > 0.9 * (to - from),
				"the mid %s stands %.2f-%.2f m from the middle over %d setups, all over his %.2f-%.2f m" % [key, near, far,
				SEEDS, from, to])


func _test_setup_check_refuses_illegal() -> void:
	var cs = _cls("BrainCentreSetup")
	var d = _d()
	var g = _ground(TRACED)
	if cs == null or d == null or g == null:
		return
	var sides := _sides()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED_FROM
	var r: Dictionary = cs.place(g, d, sides[0], sides[1], rng)
	var men: Array = r["men"]
	var lo: Array = r["left_out"]
	_check(men.size() == 36 and _expected_left_out(lo) and cs.problems_of(g, d, men, lo).is_empty(),
			"the seeded setup starts legal, all 36 men placed")
	var home_goal: Vector2 = g.goal_centre(1)
	# [who, where he is moved, the words the refusal must hold]
	var cases := [
		["a mid inside the ten metre circle", "1:C", Vector2(2.0, 0.0), "inside the ten metre circle"],
		["a ruck in his attacking half", "-1:RUCK", Vector2(-2.0, 0.0), "defensive half"],
		["a ruck outside the circle in his own half", "1:RUCK", Vector2(-6.0, 0.0), "ruck: not in the ten metre circle"],
		["a forward pulled out of the 50", "1:HFFL", Vector2(0.0, 40.0), "forward 50"],
		["a fifth man in the centre square", "1:WR", Vector2(0.0, 15.0), "centre square"],
		["a seventh man in a 50", "1:WL", home_goal + Vector2(-10.0, 0.0), "in the forward 50"],
		["both wings on one side", "1:WR", Vector2(0.0, -40.0), "wing areas"],
		["a mid standing inside a ruck", "1:C", Vector2(5.01, 0.0), "in the same place"],
	]
	for c in cases:
		var copy: Array = men.duplicate(true)
		for m in copy:
			if "%d:%s" % [int(m["side"]), str(m["slot"])] == str(c[1]):
				m["at"] = c[2]
		var why: Array = cs.problems_of(g, d, copy, lo)
		_check(not why.is_empty() and str(why).contains(str(c[3])), "the check refuses %s, saying so: %s" % [c[0], str(why)])
	var edge: Array = men.duplicate(true)
	for m in edge:
		if int(m["side"]) == 1 and str(m["slot"]) == "C":
			m["at"] = Vector2(3.0, 4.0)
	_check(cs.problems_of(g, d, edge, lo).is_empty(), "a mid on the circle's line, 5 m out, is allowed (mid_nearest_m)")
	var no_ruck: Array = men.filter(func(m): return not (m["slot"] == "RUCK" and m["side"] == 1))
	_check(str(cs.problems_of(g, d, no_ruck, lo)).contains("0 rucks, not 1"), "the check refuses a side with no ruck")
	var no_wing: Array = men.filter(func(m): return not (m["slot"] == "WL" and m["side"] == 1))
	var lo_wing: Array = lo.duplicate(true)
	lo_wing.append({"side": 1, "slot": "WL", "why": "test"})
	_check(not cs.problems_of(g, d, no_wing, lo_wing).is_empty(), "only a forward or back may be left out by a gap")


# Step B: the world, the view, the log (n3_step_b_proposal.md rev 2, approved
# by the director 11 Dec: "1/40 s step (Recommended)").

## Step B's world on `ground_name`, from the two team sheets the game's own team
## screen deals (Geelong v Hawthorn unless `sides` is given), its dice seeded
## with `seed`, every man decided by `mind`, handing its frames to `log` (or to
## nobody), starting with a centre ball-up when `ball_up`. Null when a class is
## missing.
func _world(mind, dice_seed := WORLD_SEED, log = null, sides := [], ground_name := WORLD_GROUND, ball_up := false):
	var bw = _cls("BrainWorld")
	var d = _d()
	var g = _ground(ground_name)
	if bw == null or d == null or g == null:
		return null
	var two: Array = sides if not sides.is_empty() else _sides()
	return bw.make(d, g, two[0], two[1], dice_seed, mind if mind is Array else _minds(mind), log, ball_up)


## The 36 men's own minds (BrainPlayer) for `sides` (Geelong v Hawthorn when
## none are given), [] with a failed check when they cannot be made.
func _players(sides := []) -> Array:
	var bp = _cls("BrainPlayer")
	var d = _d()
	if bp == null or d == null:
		return []
	var two: Array = sides if not sides.is_empty() else _sides()
	var made: Array = bp.both_sides(d, two[0], two[1])
	var bad := ""
	for m in made:
		if not (m.problems as Array).is_empty():
			bad = str(m.problems)
	_check(made.size() == 36 and bad == "", "all 36 men have a mind of their own: %d, %s" % [made.size(), bad])
	if made.size() == 36 and bad == "":
		_no_tilt(made)
	return made if made.size() == 36 and bad == "" else []


## Every man in `minds` weighs his options as they are, holder or not (the match's table
## says a holder tries his DNA's thing as often as anyone), so these tests see the play his
## DNA aside: what the DNA tilts is tests/test_brain_dna.gd.
func _no_tilt(minds: Array) -> void:
	var t = minds[0].dna_table()
	t.holder_share = t.other_share


## The same mind for all 36 men.
func _minds(mind) -> Array:
	var out: Array = []
	for i in 36:
		out.append(mind)
	return out


func _log():
	var bl = _cls("BrainLog")
	return bl.new() if bl != null else null


## A world that built whole, else a failed check naming why (and null).
func _whole(w, what: String):
	if w == null:
		return null
	if not w.ok():
		_check(false, "%s: the world was not built: %s" % [what, str(w.problems)])
		return null
	return w


## A world's problems as they were written, one a line (str() of the list
## escapes each apostrophe, so "man 0's mind" would never match).
func _said(w) -> String:
	return "\n".join(PackedStringArray(w.problems))


## Where `key` stands in the team screen's slot order (FormationView.SLOTS).
func _slot_index(key: String) -> int:
	for i in FormationView.SLOTS.size():
		if str(FormationView.SLOTS[i]["key"]) == key:
			return i
	return -1


## `assigned` with the man in `slot` changed by `change` (on a copy of him; the
## club's own list is not touched).
func _with_change(assigned: Array, slot: String, change: Callable) -> Array:
	var out: Array = []
	for e in assigned:
		var c: Dictionary = (e as Dictionary).duplicate()
		if not bool(c.get("bench", false)) and str((c["slot"] as Dictionary)["key"]) == slot:
			var p: Dictionary = (c["player"] as Dictionary).duplicate(true)
			change.call(p)
			c["player"] = p
		out.append(c)
	return out


## Every man's position and speed, and the ball's, exactly.
func _state(w) -> Array:
	var pos := PackedVector2Array()
	var vel := PackedVector2Array()
	for m in w.men:
		pos.append(m["move"].pos)
		vel.append(m["move"].vel)
	return [pos, vel, w.ball.pos, w.ball.vel, int(w.ball.mode), int(w.ball.holder), int(w.steps)]


## True when `v` is, or holds, an object.
func _reaches_object(v) -> bool:
	match typeof(v):
		TYPE_OBJECT:
			return v != null
		TYPE_ARRAY:
			for x in v:
				if _reaches_object(x):
					return true
		TYPE_DICTIONARY:
			for k in v:
				if _reaches_object(k) or _reaches_object(v[k]):
					return true
	return false


## A world that cannot be played whole is not built: no men, and it says why.
## The setup's own check (problems_of) is run on the placing too, so a placing
## that breaks the centre-bounce rules is refused even where place() let it by.
func _test_world_refuses_by_name() -> void:
	var bw = _cls("BrainWorld")
	var bd = _cls("BrainData")
	var cs = _cls("BrainCentreSetup")
	var d = _d()
	var g = _ground(WORLD_GROUND)
	if bw == null or bd == null or cs == null or d == null or g == null:
		return
	var sides := _sides()
	var minds := _minds(PlanMind.new())
	var cases := []   # [what, the world, words its refusal must hold]
	var bad_rules: Dictionary = (d.rules as Dictionary).duplicate(true)
	(bad_rules["body"] as Dictionary)["test_unregistered"] = {"value": 1, "unit": "m", "text": "A test line.",
			"src": ["NO-SUCH-CODE"]}
	var bad = bd.from_parts(bad_rules, d.grounds, d.boundaries)
	cases.append(["data that did not read clean", bw.make(bad, _cls("BrainGround").named(WORLD_GROUND, bad),
			sides[0], sides[1], WORLD_SEED, minds, null), "did not read clean"])
	# A step of 0.04 s: a quarter second is 6.25 of them, a logged frame 2.5.
	var odd_rules: Dictionary = (d.rules as Dictionary).duplicate(true)
	((odd_rules["body"] as Dictionary)["move_step_s"] as Dictionary)["value"] = 0.04
	var odd = bd.from_parts(odd_rules, d.grounds, d.boundaries)
	cases.append(["a step that does not divide a think", bw.make(odd, _cls("BrainGround").named(WORLD_GROUND, odd),
			sides[0], sides[1], WORLD_SEED, minds, null), "not a whole number of 0.04 s steps"])
	cases.append(["a ground with no line", bw.make(d, _ground(NO_LINE), sides[0], sides[1], WORLD_SEED, minds, null),
			"no boundary line"])
	cases.append(["a side a man short", bw.make(d, g, sides[0], _less_one(sides[1]), WORLD_SEED, minds, null),
			"not 18"])
	var no_speed := _with_change(sides[0], "C", func(p): (p["attr"] as Dictionary).erase("speed"))
	cases.append(["a man with no Speed rating", bw.make(d, g, no_speed, sides[1], WORLD_SEED, minds, null),
			"no Speed rating"])
	for rating in [["contested_ball", "Contested ball"], ["pressure", "Pressure"], ["strength", "Strength"],
			["handballing", "Handballing"], ["vision", "Vision"], ["kicking", "Kicking"],
			["contested_marking", "Contested marking"], ["one_on_one", "One-on-one"]]:
		for wrong in [null, "eighty", 0, -5, NAN, INF]:
			var no_rating := _with_change(sides[1], "IL", func(p):
				(p["attr"] as Dictionary).erase(rating[0])
				if wrong != null:
					(p["attr"] as Dictionary)[rating[0]] = wrong)
			cases.append(["a man whose %s is %s" % [rating[1], str(wrong)],
					bw.make(d, g, sides[0], no_rating, WORLD_SEED, minds, null), "no %s rating" % rating[1]])
	for gone in ["tackle_reach", "tackle_next_man_share", "handball_aimed_mps", "handball_most_mps",
			"handball_aimed_to_m", "handball_firm_mps", "handball_firm_at_m", "handball_most_at_m",
			"handball_reach_in_share", "spill_pace_mps", "handball_good_share", "handball_good_rating",
			"handball_good_per_point", "handball_own_fault_share", "usual_pressure",
			"kick_stray_deg", "kick_stray_rating", "kick_stray_per_point", "kick_stray_pressed",
			"kick_adds_short_mps", "kick_adds_short_m", "kick_adds_long_mps", "kick_adds_long_m", "kick_drag", "air_density_kgm3"]:
		var no_line: Dictionary = (d.rules as Dictionary).duplicate(true)
		(no_line["body"] as Dictionary).erase(gone)
		var less = bd.from_parts(no_line, d.grounds, d.boundaries)
		cases.append(["data with no %s" % gone, bw.make(less, _cls("BrainGround").named(WORLD_GROUND, less),
				sides[0], sides[1], WORLD_SEED, minds, null), gone])
	var no_hand := _with_change(sides[1], "WL", func(p): p["hand"] = "X")
	cases.append(["a man with no hand", bw.make(d, g, sides[0], no_hand, WORLD_SEED, minds, null), "hand"])
	var no_height := _with_change(sides[0], "C", func(p): p.erase("height_cm"))
	cases.append(["a man with no height (his reach)", bw.make(d, g, no_height, sides[1], WORLD_SEED, minds, null),
			"has no known height_cm"])
	var tiny := _with_change(sides[0], "C", func(p): p["height_cm"] = 50)
	cases.append(["a man who reaches no higher than two arms", bw.make(d, g, tiny, sides[1], WORLD_SEED, minds, null),
			"reaches no higher than two arms"])
	cases.append(["35 minds", bw.make(d, g, sides[0], sides[1], WORLD_SEED, minds.slice(1), null), "36 minds"])
	var dumb := minds.duplicate()
	dumb[5] = RefCounted.new()
	cases.append(["a mind that cannot think", bw.make(d, g, sides[0], sides[1], WORLD_SEED, dumb, null), "think"])
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var placed: Dictionary = cs.place(g, d, sides[0], sides[1], rng)
	var inside: Dictionary = placed.duplicate(true)
	for m in inside["men"]:
		if int(m["side"]) == 1 and str(m["slot"]) == "C":
			m["at"] = Vector2(2.0, 0.0)
	cases.append(["a mid inside the ten metre circle", bw.new(d, g, inside, rng, minds, null),
			"inside the ten metre circle"])
	var short: Dictionary = placed.duplicate(true)
	short["men"] = (short["men"] as Array).filter(func(m): return not (int(m["side"]) == 1 and str(m["slot"]) == "FF"))
	(short["left_out"] as Array).append({"side": 1, "slot": "FF", "why": "a test gap"})
	cases.append(["a man left out by a gap", bw.new(d, g, short, rng, minds, null), "left out"])
	for c in cases:
		var w = c[1]
		_check(w != null and not w.ok() and (w.men as Array).is_empty() and str(w.problems).contains(str(c[2])),
				"no world is built from %s, and it says why: %s" % [c[0], str(w.problems) if w != null else "null"])
	var good = bw.make(d, g, sides[0], sides[1], WORLD_SEED, minds, null)
	_check(good.ok() and (good.men as Array).size() == 36, "the same sheets whole build a world of 36: %s" % str(
			good.problems))


## The 36 men are numbered home 0-17 then away 18-35, each side in the team
## screen's slot order (FormationView.SLOTS) whichever hand each ruck has (the
## setup lists the inside mids in an order that depends on it), each standing
## where the setup placed him, with his player record, name, number, club and
## hand.
func _test_world_men_in_slot_order() -> void:
	var cs = _cls("BrainCentreSetup")
	var d = _d()
	var g = _ground(WORLD_GROUND)
	if cs == null or d == null or g == null:
		return
	var sides := _sides()
	for hands in [["R", "R"], ["L", "R"], ["R", "L"]]:
		var home := _with_ruck(sides[0], _ruck_with_hand(sides[0], hands[0]))
		var away := _with_ruck(sides[1], _ruck_with_hand(sides[1], hands[1]))
		var w = _whole(_world(PlanMind.new(), WORLD_SEED, null, [home, away]), "rucks %s" % str(hands))
		if w == null:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = WORLD_SEED
		var placed: Dictionary = cs.place(g, d, home, away, rng)
		var at := {}
		for m in placed["men"]:
			at["%d:%s" % [int(m["side"]), str(m["slot"])]] = m["at"]
		var bad: Array = []
		for i in 36:
			var m: Dictionary = w.men[i]
			var side := 1 if i < 18 else -1
			var slot := str(FormationView.SLOTS[i % 18]["key"])
			var p: Dictionary = m.get("player", {})
			if int(m.get("side", 0)) != side or str(m.get("slot", "")) != slot:
				bad.append("man %d is %s:%s, not %d:%s" % [i, str(m.get("side")), str(m.get("slot")), side, slot])
			elif m["move"].pos != at.get("%d:%s" % [side, slot], Vector2.INF):
				bad.append("man %d (%d:%s) is not where the setup placed him" % [i, side, slot])
			elif p.is_empty() or str(m.get("name")) != str(p.get("name")) or int(m.get("number", -1)) != int(p.get("num")) \
					or str(m.get("club")) != str(p.get("club")) or str(m.get("hand")) != d.hand_of(p):
				bad.append("man %d's name, number, club or hand is not his player's" % i)
		_check(bad.is_empty(), "rucks %s and %s: men 0-35 in slot order, each where the setup placed him: %s" % [
				hands[0], hands[1], str(bad.slice(0, 4))])


## Each man thinks every quarter second, exactly 10 steps apart, and always at
## the same moment as the man in his position on the other side (with the home
## men a fixed moment earlier, identical teams were 1,066 to 934 at 2,000
## ball-ups: the home side heard the tap first); slot k first at the first step
## at or after k x 0.25 / 18 s; in man order, each from a view of the world as it stands
## at the start of the step, the ball in the air and on the ground included. A
## view a mind keeps is never changed by the world running on (checked at the
## end against what the world was at each step).
func _test_world_thinks_on_time() -> void:
	var d = _d()
	var mind := LogMind.new()
	var w = _whole(_world(mind), "thinks")
	if d == null or w == null:
		return
	# A kick from the centre, so every view has a moving ball to get right: in
	# the air for about two seconds, then on the grass.
	w.ball.launch(Vector3(0.0, 0.0, 1.8), Vector3(3.0, 1.0, 9.0))
	var step_s := float(d.need("move_step_s"))
	var every := roundi(float(d.need("think_s")) / step_s)
	_check(every == 10 and absf(every * step_s - float(d.need("think_s"))) < EPS,
			"a think is 10 whole steps of %s s" % str(step_s))
	var truth: Array = []   # each step's [positions, speeds] before it ran
	var by_step: Array = []   # each step's thinkers, in the order they thought
	var thinks := {}   # man -> the steps he thought at
	var order_ok := true
	var view_ok := true
	for n in every * 41:
		var st := _state(w)
		truth.append(st)
		var before: int = mind.seen.size()
		w.step()
		var here: Array = []
		for k in range(before, mind.seen.size()):
			var i: int = mind.seen[k][0]
			var v = mind.seen[k][1]
			if not here.is_empty() and i <= int(here.back()):
				order_ok = false
			here.append(i)
			if not thinks.has(i):
				thinks[i] = []
			thinks[i].append(n)
			if int(v.steps) != n or float(v.t) != float(n) * step_s:
				view_ok = false
		by_step.append(here)
	var bad: Array = []
	for k in 36:
		var at: Array = thinks.get(k, [])
		# The same moment as the man in his position on the other side.
		var first := ceili(float((k % 18) * every) / 18.0)
		var counted := at.filter(func(n): return n >= every and n < every * 41).size()
		if at.is_empty() or int(at[0]) != first:
			bad.append("man %d first thinks at step %s, not %d" % [k, str(at.slice(0, 1)), first])
		elif counted != 40:
			bad.append("man %d thinks %d times in 400 steps, not 40" % [k, counted])
		else:
			for j in range(1, at.size()):
				if int(at[j]) - int(at[j - 1]) != every:
					bad.append("man %d thinks %d steps after his last" % [k, int(at[j]) - int(at[j - 1])])
					break
	_check(bad.is_empty(), "every man thinks every 10 steps from k x 0.25 / 18 s (k his slot), 40 times in 400: %s" % str(
			bad.slice(0, 4)))
	_check(by_step[0] == [0, 18], "the two full backs think first, together: %s" % str(by_step[0]))
	var apart := ""
	for n in by_step.size():
		var both: Array = by_step[n]
		var home := both.filter(func(i): return i < 18)
		if home.map(func(i): return i + 18) != both.filter(func(i): return i >= 18) or both.size() < 2 or both.size() > 4:
			apart = "step %d: %s" % [n, str(both)]
	_check(apart == "", "each man thinks with his opposite number, two or four men a step: %s" % apart)
	_check(order_ok, "the men think in man order within a step")
	_check(view_ok, "each mind is handed the view of the step it thinks at")
	var kept := true
	var modes := {}
	for e in mind.seen:
		var v = e[1]
		var st: Array = truth[int(v.steps)]
		for i in 36:
			if v.pos_of(i) != (st[0] as PackedVector2Array)[i] or v.vel_of(i) != (st[1] as PackedVector2Array)[i]:
				kept = false
		if v.ball_pos != st[2] or v.ball_vel != st[3] or int(v.ball_mode) != int(st[4]) or int(v.ball_holder) != int(st[5]):
			kept = false
		modes[int(v.ball_mode)] = true
	var bb = _cls("BrainBall")
	_check(kept, "every view kept by a mind still shows the world, the ball too, as it stood at the start of its step")
	_check(bb != null and modes.has(bb.Mode.FLIGHT) and modes.has(bb.Mode.LOOSE),
			"the views saw the ball in the air and on the grass: %s" % str(modes.keys()))


## Test (a), part 1: the view holds no way into the world. No field of it is, or
## holds, an object (the world, its log, the ball, a man's movement); its
## roster cannot be written; and what one man's mind does to its view never
## reaches the next man's view or the world.
func _test_view_reaches_nothing() -> void:
	var vandal := VandalMind.new()
	var w = _whole(_world(vandal), "the view")
	if w == null:
		return
	var v = w.view()
	_check(v != null and v.has_method("pos_of") and v.has_method("vel_of"), "the view gives each man's place and speed")
	if v == null:
		return
	var named: Array = []
	var reaching: Array = []
	for p in v.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			named.append(str(p["name"]))
			if _reaches_object(v.get(str(p["name"]))):
				reaching.append(str(p["name"]))
	for need in ["t", "steps", "roster", "ball_pos", "ball_vel", "ball_mode", "ball_holder", "news"]:
		_check(named.has(need), "the view has %s" % need)
	_check((v.news as Array).is_empty() and (v.news as Array).is_read_only(),
			"a view for no man has no news, and no mind can write it")
	_check(reaching.is_empty(), "no field of the view reaches an object (the world, log, ball or a movement): %s" % str(
			reaching))
	var roster: Array = v.roster
	var locked := roster.is_read_only() and roster.size() == 36
	for r in roster:
		locked = locked and (r as Dictionary).is_read_only()
		for key in ["side", "slot", "number", "hand", "club"]:
			locked = locked and (r as Dictionary).has(key)
	_check(locked, "the roster is 36 men (side, slot, number, hand, club) that no mind can write")
	for n in 20:
		w.step()
	var far := 0
	for m in w.men:
		if (m["move"].pos as Vector2).length() > 1000.0:
			far += 1
	_check(vandal.thinks > 0 and vandal.spoilt > 0 and vandal.spoilt_seen == 0 and far == 0,
			"a mind that spoils its view (%d times) never reaches another man's view (%d spoilt numbers seen) or the world" % [
			vandal.spoilt, vandal.spoilt_seen])


## The log is a position log piece 2 reads (poslog version 1). Its header names
## the ground at its real size, the clubs and the seed, and home as side 0
## kicking to +x; a frame every 0.1 s from 0.0 s, each the world as it stands
## after that step, positions to the millimetre; it writes a file the
## position-log reader opens, and job changes go to a file of their own.
func _test_log_is_a_position_log() -> void:
	var poslog = load(POSLOG)
	var d = _d()
	var bb = _cls("BrainBall")
	if poslog == null or d == null or bb == null:
		return
	var step_s := float(d.need("move_step_s"))
	var every := roundi(0.1 / step_s)
	_check(every == 4 and absf(every * step_s - 0.1) < EPS, "a logged frame is 4 whole steps")
	for name in GROUNDS:
		var log = _log()
		var w = _whole(_world(DiceMind.new(), WORLD_SEED, log, [], name), "the %s log" % name)
		if w == null or log == null:
			continue
		var g = w.ground
		var frames := 1
		var bad := _frame_is_world(log.rows().back(), w, bb)
		for n in PASSAGE_STEPS:
			w.step()
			if w.steps % every == 0:
				frames += 1
				var why := _frame_is_world(log.rows().back(), w, bb)
				if bad == "":
					bad = why
		_check(bad == "", "%s: each logged frame is the world after its step: %s" % [name, bad])
		var whole := {"header": log.header(), "rows": log.rows()}
		var fault: String = poslog.check(whole)
		_check(fault == "", "the %s log passes the position-log check: %s" % [name, fault])
		var back: Dictionary = poslog.parse(log.text())
		_check(str(back["error"]) == "" and (back["rows"] as Array).size() == frames and frames == 101,
				"%s: the log's text reads back, %d frames from 0.0 to 10.0 s: %s" % [name, frames, str(back["error"])])
		var head: Dictionary = log.header()
		_check(str(head.get("kind")) == "brain" and str(head.get("source")) == "brain" and str(head.get("ground")) == name
				and head.get("field") == [g.length, g.width] and float(head.get("goal_x", 0.0)) == float(g.goal_x)
				and head.get("attack") == [1, -1] and int(head.get("seed", -1)) == WORLD_SEED,
				"%s: the header names the brain, the ground at its real size, the attack and the seed: %s" % [name,
				str(head).left(300)])
		var label := str(head.get("label", ""))
		_check(label.contains("GEE v HAW") and label.contains(name) and label.contains(str(WORLD_SEED)),
				"%s: the label names the clubs, the ground and the seed: %s" % [name, label])
		var players: Array = head.get("players", [])
		var who_ok := players.size() == 36
		for i in players.size():
			var p: Dictionary = players[i]
			var m: Dictionary = w.men[i]
			who_ok = who_ok and int(p.get("side", -1)) == (0 if i < 18 else 1) \
					and str(p.get("id")) == str(m["player"]["id"]) and str(p.get("name")) == str(m["name"]) \
					and int(p.get("num", -1)) == int(m["number"]) and str(p.get("slot")) == str(m["slot"]) \
					and str(p.get("club")) == str(m["club"]) and str(p.get("hand")) == str(m["hand"])
		_check(who_ok, "%s: the header lists the 36 men in the world's order, home side 0, with id, name, number, "
				% name + "slot, club and hand")
	var log = _log()
	var w = _whole(_world(DiceMind.new(), WORLD_SEED, log), "the written log")
	if w == null:
		return
	for n in 40:
		w.step()
	log.job(w.now(), 6, "test job", "a test reason")
	var path := "user://brain_world_test.poslog.jsonl"
	var jobs_path := "user://brain_world_test.jobs.jsonl"
	var wrote: String = log.write(path)
	var read: Dictionary = poslog.read(path)
	_check(wrote == "" and str(read["error"]) == "" and (read["rows"] as Array).size() == 11,
			"the log writes a file the position-log reader opens (11 frames to 1.0 s): %s %s" % [wrote,
			str(read["error"])])
	var jf := FileAccess.open(jobs_path, FileAccess.READ)
	var jobs: Array = []
	if jf != null:
		for line in jf.get_as_text().split("\n", false):
			jobs.append(JSON.parse_string(line))
		jf.close()
	_check(jobs.size() == 1 and jobs[0] is Dictionary and int(jobs[0].get("i", -1)) == 6
			and str(jobs[0].get("job")) == "test job" and str(jobs[0].get("why")) == "a test reason"
			and absf(float(jobs[0].get("t", -1.0)) - 1.0) < EPS,
			"a job change goes to its own file {t, i, job, why}: %s" % str(jobs))
	for p in [path, jobs_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


## "" when frame `row` is the world `w` as it stands now, to the millimetre,
## else what differs.
func _frame_is_world(row, w, bb) -> String:
	var t: float = float(w.steps) * float(w.step_s)
	if not (row is Dictionary) or (row as Dictionary).has("e"):
		return "the last row at step %d is not a frame" % int(w.steps)
	if absf(float(row["t"]) - t) > LOG_MM / 2.0:
		return "the frame at step %d says t=%s, not %s" % [int(w.steps), str(row["t"]), str(t)]
	var p: Array = row["p"]
	for i in 36:
		var at: Vector2 = w.men[i]["move"].pos
		if absf(float(p[2 * i]) - at.x) > LOG_MM / 2.0 + EPS or absf(float(p[2 * i + 1]) - at.y) > LOG_MM / 2.0 + EPS:
			return "t=%s man %d logged (%s, %s), world %s" % [str(t), i, str(p[2 * i]), str(p[2 * i + 1]), str(at)]
	var b: Array = row["b"]
	var ball: Vector3 = w.ball.pos
	for k in 3:
		if absf(float(b[k]) - ball[k]) > LOG_MM / 2.0 + EPS:
			return "t=%s ball logged %s, world %s" % [str(t), str(b), str(ball)]
	var words := {bb.Mode.DEAD: "dead", bb.Mode.UP: "flight", bb.Mode.FLIGHT: "flight", bb.Mode.LOOSE: "loose",
			bb.Mode.HELD: "held"}
	var holder := int(w.ball.holder) if int(w.ball.mode) == bb.Mode.HELD else -1
	var poss := -1 if holder < 0 else (0 if int(w.men[holder]["side"]) == 1 else 1)
	if str(row["bs"]) != str(words[int(w.ball.mode)]) or int(row["h"]) != holder or int(row["poss"]) != poss:
		return "t=%s ball state %s/%s/%s, world %s/%d/%d" % [str(t), str(row["bs"]), str(row["h"]), str(row["poss"]),
				str(words[int(w.ball.mode)]), holder, poss]
	return ""


## Test (f): the same seed gives the same passage. Each of three seeds is run
## twice, the engine's own dice stirred between, and the two logs are equal
## byte for byte; different seeds give different passages.
func _test_same_seed_same_passage() -> void:
	var texts := {}
	for s in SAME_SEEDS:
		var runs: Array = []
		for k in 2:
			randomize()
			var log = _log()
			var w = _whole(_world(DiceMind.new(), s, log), "seed %d" % s)
			if w == null or log == null:
				return
			for n in PASSAGE_STEPS:
				w.step()
			runs.append(log.text())
		_check(str(runs[0]) != "" and runs[0] == runs[1], "seed %d: two runs give the same log, byte for byte" % s)
		texts[s] = runs[0]
	_check(texts[SAME_SEEDS[0]] != texts[SAME_SEEDS[1]] and texts[SAME_SEEDS[1]] != texts[SAME_SEEDS[2]],
			"different seeds give different passages")


## Test (a), part 2: the world never reads its log. The same passage with the
## real log, with no log, and with a log that keeps nothing and has nothing to
## read ends with every man and the ball in the same place at the same speed,
## to the last bit.
func _test_no_reading_ahead() -> void:
	var sink := SinkLog.new()
	var ends: Array = []
	for log in [_log(), null, sink]:
		var w = _whole(_world(DiceMind.new(), WORLD_SEED, log), "no reading ahead")
		if w == null:
			return
		for n in PASSAGE_STEPS:
			w.step()
		ends.append(_state(w))
	_check(ends[0] == ends[1] and ends[1] == ends[2],
			"the passage ends the same to the last bit with the log, with none, and with one that keeps nothing")
	_check(int(sink.calls["begin"]) == 1 and int(sink.calls["frame"]) == 101,
			"the world hands its log the header once and a frame every 0.1 s: %s" % str(sink.calls))


## Test (i) in the world: over the 10 s passage, read from the logged frames, no
## man covers more ground in 0.1 s than his own rated top speed allows (each end
## of a step logged to the millimetre: each up to half a millimetre out along
## and across, so the distance between them up to root 2 millimetres out).
func _test_world_no_one_faster_than_top() -> void:
	var log = _log()
	var w = _whole(_world(DiceMind.new(), WORLD_SEED, log), "top speeds")
	if w == null or log == null:
		return
	for n in PASSAGE_STEPS:
		w.step()
	var frames: Array = (log.rows() as Array).filter(func(r): return not (r as Dictionary).has("e"))
	var gap := 4.0 * float(w.step_s)
	var bad: Array = []
	var fastest := 0.0
	for f in range(1, frames.size()):
		var p0: Array = frames[f - 1]["p"]
		var p1: Array = frames[f]["p"]
		for i in 36:
			var gone := Vector2(float(p1[2 * i]) - float(p0[2 * i]), float(p1[2 * i + 1]) - float(p0[2 * i + 1])).length()
			var top: float = w.men[i]["move"].top
			fastest = maxf(fastest, gone / gap / top)
			if gone > top * gap + sqrt(2.0) * LOG_MM + EPS:
				bad.append("man %d %.3f m in 0.1 s at t=%s (top %.2f m/s)" % [i, gone, str(frames[f]["t"]), top])
	_check(bad.is_empty() and fastest > 0.5,
			"no man above his own top speed over the 10 s, from the logged frames (fastest %.0f%% of his own): %s" % [
			fastest * 100.0, str(bad.slice(0, 4))])


## A held ball goes with the man who holds it, step by step, brought steadily from
## the height he took it to his hip (two arms below his standing reach) by the time
## anybody can tackle him, and the log says who has it.
func _test_world_held_ball_goes_with_holder() -> void:
	var bb = _cls("BrainBall")
	var mind := PlanMind.new()
	var log = _log()
	var w = _whole(_world(mind, WORLD_SEED, log), "the held ball")
	if bb == null or w == null or log == null:
		return
	var c := _slot_index("C")
	var start: Vector2 = w.men[c]["move"].pos
	w.ball.hold(c, Vector3(start.x, start.y, HELD_Z))
	mind.targets[c] = start + HOLD_RUN
	var d = _d()
	var hip := float(d.number("ruck_standing_reach_ratio")) * float(w.men[c]["player"]["height_cm"]) / 100.0 \
			- 2.0 * float(d.number("gather_reach"))
	var last_z := HELD_Z
	var bad := ""
	for n in 80:
		w.step()
		var at: Vector2 = w.men[c]["move"].pos
		if bad == "" and (int(w.ball.mode) != bb.Mode.HELD or int(w.ball.holder) != c
				or Vector2(w.ball.pos.x, w.ball.pos.y) != at or absf(w.ball.pos.z - last_z) > absf(HELD_Z - hip) / 28.0 + EPS
				or (n > w.react_steps and absf(w.ball.pos.z - hip) > EPS)):
			bad = "step %d: ball %s %s, holder %s at %s" % [n, str(w.ball.mode), str(w.ball.pos), str(w.ball.holder),
					str(at)]
		last_z = w.ball.pos.z
	var ran: float = (w.men[c]["move"].pos as Vector2).distance_to(start)
	_check(bad == "" and ran > 5.0 and hip > 0.7 and hip < 1.0, "the ball stays in the centre's hands as he runs %.1f m, and comes to his hip, %.2f m: %s" % [
			ran, hip, bad])
	var last: Dictionary = log.rows().back()
	_check(str(last.get("bs")) == "held" and int(last.get("h", -1)) == c and int(last.get("poss", -1)) == 0,
			"the log says the home centre holds it: %s" % str(last).left(120))


## The reaction in the world (DIR-2026-12-11-REACT, "When something new happens
## (Recommended)"): each man's view hands him what has happened since his last
## think, read-only. A man whose mind answers a happening (react_at, its time)
## with a new target carries his line until 0.7 s after that happening,
## wherever his think falls; one whose answer leaves his target as it was does
## not carry; a target changed with no answer turns him at once, even while
## another man is still carrying from the same happening; and a mind that
## answers something its man has already heard stops the world. Two happenings
## before one think: each man carries from the one his mind answers. A word only
## the minds hear never reaches the position log.
func _test_world_reaction_from_a_happening() -> void:
	var d = _d()
	var mind := PlanMind.new()
	var w = _whole(_world(mind), "the reaction")
	if d == null or w == null:
		return
	var step_s := float(d.need("move_step_s"))
	var whole := roundi(float(d.need("reaction_s")) / step_s)
	var a := _slot_index("HFFL")
	var b := 18 + _slot_index("HFFR")
	var c := _slot_index("WR")
	for i in [a, b, c]:
		mind.targets[i] = (w.men[i]["move"].pos as Vector2) + Vector2(RUN_M if i != b else -RUN_M, 0.0)
	for n in 40:
		w.step()
	var running := true
	for i in [a, b, c]:
		running = running and (w.men[i]["move"].vel as Vector2).length() > 0.0
	_check(running, "the three men are running before the happening")
	var at_h: int = w.steps
	var t_h: float = w.now()
	w.happen("test")
	mind.targets[a] = (w.men[a]["move"].pos as Vector2) + Vector2(0.0, RUN_M)
	mind.answers[a] = t_h
	mind.answers[b] = t_h
	var thought_a := -1
	var carry_a := -1.0
	var news_a: Array = []
	var thought_b := -1
	var carry_b := -1.0
	var before := Vector2.ZERO
	var after := Vector2.ZERO
	# c's target changes, with no answer, 10 steps in: inside a's 0.7 s.
	var c_at := at_h + 10
	var turns_c := -1
	var thought_c := -1
	var carry_c := -1.0
	var turned_c := false
	for n in whole + 2:
		w.step()
		if thought_a < 0 and int(mind.thought.get(a, -1)) >= at_h:
			thought_a = int(mind.thought[a])
			carry_a = w.men[a]["move"].carry_left()
			news_a = mind.heard[a]
		if thought_b < 0 and int(mind.thought.get(b, -1)) >= at_h:
			thought_b = int(mind.thought[b])
			carry_b = w.men[b]["move"].carry_left()
		if w.steps == c_at:
			turns_c = int(w.men[c]["move"].instant_turns)
			mind.targets[c] = (w.men[c]["move"].pos as Vector2) + Vector2(0.0, -RUN_M)
		if thought_c < 0 and turns_c >= 0 and int(mind.thought.get(c, -1)) >= c_at:
			thought_c = int(mind.thought[c])
			carry_c = w.men[c]["move"].carry_left()
			turned_c = int(w.men[c]["move"].instant_turns) > turns_c and (w.men[c]["move"].vel as Vector2).y < 0.0
		if w.steps == at_h + whole:
			before = (w.men[a]["move"].vel as Vector2).normalized()
		if w.steps == at_h + whole + 1:
			after = (w.men[a]["move"].vel as Vector2).normalized()
	var heard_ok := news_a.size() == 1 and news_a.is_read_only() and (news_a[0] as Dictionary).is_read_only() \
			and str(news_a[0]["kind"]) == "test" and float(news_a[0]["t"]) == t_h and int(news_a[0]["i"]) == -1
	_check(heard_ok, "his view hands him the happening, read-only, at his next think: %s" % str(news_a))
	var want := float(whole - (thought_a - at_h) - 1) * step_s
	_check(thought_a >= at_h and absf(carry_a - want) < EPS,
			"he answers it %d steps after and carries to 0.7 s after it (%.3f s left after his step, want %.3f)" % [
			thought_a - at_h, carry_a, want])
	_check(before.x > 0.999 and after.y > 0.95,
			"he holds his old line to 0.7 s after the happening, then turns (%s, then %s)" % [str(before), str(after)])
	_check(thought_b >= at_h and carry_b == 0.0,
			"a man whose answer leaves his target as it was does not carry: %.3f s" % carry_b)
	_check(thought_c > c_at - 1 and thought_c < at_h + whole and carry_c == 0.0 and turned_c,
			"a target changed with no answer, at step %d inside the 0.7 s, turns him at once with no carry" % thought_c)
	# c answers the happening again at a later think: he heard it at his first.
	mind.answers[c] = t_h
	var every := roundi(float(d.need("think_s")) / step_s)
	for n in every:
		w.step()
	_check(not w.ok() and _said(w).contains("man %d's mind answers a happening" % c)
			and _said(w).contains("not new to him"),
			"answering what he has already heard stops the world, naming him: %s" % str(w.problems))
	# Two happenings before one think, 3 steps apart: men e and f first think at
	# step 4, so both next think at step 44, after one at step 40 and one at 43.
	var log = _log()
	var mind2 := PlanMind.new()
	var w2 = _whole(_world(mind2, WORLD_SEED, log), "two happenings")
	if w2 == null or log == null:
		return
	var pair: Array = []
	for k in 36:
		if ceili(float((k % 18) * every) / 18.0) == 4 and pair.size() < 2:
			pair.append(k)
	if pair.size() < 2:
		_check(false, "two men first think at step 4")
		return
	# Out of their opponents' way: a man held up by a body has no line to carry.
	_stand(w2, [[pair[0], Vector2(-15.0, 12.0)], [pair[1], Vector2(-15.0, -12.0)]])
	for i in pair:
		mind2.targets[i] = (w2.men[i]["move"].pos as Vector2) + Vector2(RUN_M, 0.0)
	for n in 40:
		w2.step()
	var first_at: int = w2.steps
	var t1: float = w2.now()
	w2.happen("first")
	for n in 3:
		w2.step()
	var second_at: int = w2.steps
	var t2: float = w2.now()
	w2.happen("second")
	for i in pair:
		mind2.targets[i] = (w2.men[i]["move"].pos as Vector2) + Vector2(0.0, RUN_M)
	mind2.answers[pair[0]] = t1
	mind2.answers[pair[1]] = t2
	var got := {}   # man -> [the step he thought at, carry left after it, his news]
	for n in every:
		w2.step()
		for i in pair:
			if not got.has(i) and int(mind2.thought.get(i, -1)) >= second_at:
				got[i] = [int(mind2.thought[i]), w2.men[i]["move"].carry_left(), mind2.heard[i]]
	if got.size() < 2:
		_check(false, "both men think after the second happening: %s" % str(got.keys()))
		return
	var e: Array = got[pair[0]]
	var f: Array = got[pair[1]]
	var want_e := float(whole - (int(e[0]) - first_at) - 1) * step_s
	var want_f := float(whole - (int(f[0]) - second_at) - 1) * step_s
	_check((e[2] as Array).size() == 2 and str(e[2][0]["kind"]) == "first" and str(e[2][1]["kind"]) == "second",
			"his view hands him both happenings since his last think, oldest first: %s" % str(e[2]))
	_check(absf(float(e[1]) - want_e) < EPS and absf(float(f[1]) - want_f) < EPS and w2.ok(),
			"two happenings before one think: the man answering the first carries to 0.7 s after it (%.3f s, want %.3f), "
			% [float(e[1]), want_e] + "the man answering the second to 0.7 s after that (%.3f s, want %.3f)" % [
			float(f[1]), want_f])
	var rows: Array = log.rows()
	var fault: String = load(POSLOG).check({"header": log.header(), "rows": rows})
	_check(fault == "" and rows.all(func(r): return not (r as Dictionary).has("e")),
			"words only the minds hear never reach the position log, which stays one: %s" % fault)


## A mind that gives back no finite target, or answers what is not new to its
## man, stops the world at once, before the step runs, naming the man; so does
## a happening by a man who is not in the match, or a gather, kick, handball,
## mark or free that names no man. The same answer to a happening that is new
## to him runs on.
func _test_world_stops_on_a_bad_intent() -> void:
	var cases := [
		["no intent at all", 5, false],
		["an intent with no target", {}, false],
		["a target that is not a number", {"target": Vector2(NAN, 0.0)}, false],
		["a target at infinity", {"target": Vector2(INF, 0.0)}, false],
		["an answer to nothing that happened", {"target": Vector2.ZERO, "react_at": 0.0}, false],
		["an answer that is not a time", {"target": Vector2.ZERO, "react_at": "0"}, true],
	]
	for c in cases:
		var w = _whole(_world(SameMind.new(c[1])), str(c[0]))
		if w == null:
			return
		if bool(c[2]):
			w.happen("test")
		w.step()
		_check(not w.ok() and int(w.steps) == 0 and _said(w).contains("man 0's mind"),
				"%s stops the world at man 0's first think, before the step runs: %s" % [c[0], str(w.problems)])
	var fine = _whole(_world(SameMind.new({"target": Vector2.ZERO, "react_at": 0.0})), "a real answer")
	if fine == null:
		return
	fine.happen("test")
	fine.step()
	_check(fine.ok() and int(fine.steps) == 1, "the same answer to a happening new to him runs on: %s" % str(
			fine.problems))
	for c in [["a kick by no man", "kick", -1, "names no man"], ["a kick by man 40", "kick", 40, "not in the match"],
			["a landing by man -2", "landing", -2, "not in the match"]]:
		var w = _whole(_world(PlanMind.new()), str(c[0]))
		if w == null:
			return
		w.happen(str(c[1]), int(c[2]))
		w.step()
		_check(not w.ok() and (w.happenings as Array).is_empty() and int(w.steps) == 0
				and _said(w).contains(str(c[3])),
				"%s stops the world, naming it: %s" % [c[0], str(w.problems)])


## A ball in play is the world's own ball, stepped as a ball alone would be,
## and the log says what it is doing, with no man and no side: thrown up or
## kicked, "flight"; landed or rolling, "loose". In an away man's hands it is
## "held", by him, with the away side (poss 1).
func _test_world_ball_in_play_logged() -> void:
	var bb = _cls("BrainBall")
	var d = _d()
	var log = _log()
	var w = _whole(_world(PlanMind.new(), WORLD_SEED, log), "the ball in play")
	if bb == null or d == null or w == null or log == null:
		return
	var alone = bb.new(d)
	var step_s := float(w.step_s)
	var bad := ""
	var logged := {}   # "mode:word" for each ball mode and the word the log gave it
	# The two balls bounce alike: the same physics, no dice.
	# A second each: the umpire's throw (in the air all of it), a kick that
	# bounces after 0.75 s, a roll that stops after 0.8 s; the kick and the roll
	# out wide near the boundary, where no man stands.
	var moves := [
		func(ball): ball.launch(Vector3(0.0, 0.0, 1.8), Vector3(0.0, 0.0, 6.0), true),
		func(ball): ball.launch(Vector3(0.0, 55.0, 0.5), Vector3(10.0, 2.0, 3.0)),
		func(ball): ball.roll(Vector2(7.5, 56.5), Vector2(5.0, 0.0)),
	]
	for move in moves:
		move.call(w.ball)
		move.call(alone)
		for n in 40:
			w.step()
			alone.step(step_s)
			if bad == "" and (w.ball.pos != alone.pos or w.ball.vel != alone.vel or int(w.ball.mode) != int(alone.mode)
					or int(w.ball.landings) != int(alone.landings)):
				bad = "step %d: the world's ball %s %s mode %d, a ball alone %s %s mode %d" % [int(w.steps),
						str(w.ball.pos), str(w.ball.vel), int(w.ball.mode), str(alone.pos), str(alone.vel), int(alone.mode)]
			if w.steps % 4 == 0:
				var row: Dictionary = log.rows().back()
				var why := _frame_is_world(row, w, bb)
				if bad == "" and why != "":
					bad = why
				if bad == "" and (int(row["h"]) != -1 or int(row["poss"]) != -1):
					bad = "t=%s: a free ball logged with holder %s, side %s" % [str(row["t"]), str(row["h"]), str(row["poss"])]
				logged["%d:%s" % [int(w.ball.mode), str(row["bs"])]] = true
	_check(bad == "", "the ball in play is stepped as a ball alone would be, and each frame logs it: %s" % bad)
	var taken: Array = (w.happenings as Array).filter(func(h): return str(h["kind"]) == "gather")
	var landed: Array = (w.happenings as Array).filter(func(h): return str(h["kind"]) == "landing")
	_check(taken.is_empty() and landed.size() == int(w.ball.landings) and not landed.is_empty(),
			"nobody stood near it, so nobody took it; each time it met the grass was a landing: %s" % str(
			w.happenings).left(200))
	var want := ["%d:flight" % bb.Mode.UP, "%d:flight" % bb.Mode.FLIGHT, "%d:loose" % bb.Mode.LOOSE]
	_check(logged.keys().size() == 3 and want.all(func(k): return logged.has(k)),
			"thrown up, kicked and bouncing are logged as flight, rolling as loose: %s" % str(logged.keys()))
	var away := 18 + _slot_index("C")
	var at: Vector2 = w.men[away]["move"].pos
	w.ball.hold(away, Vector3(at.x, at.y, HELD_Z))
	for n in 4:
		w.step()
	var last: Dictionary = log.rows().back()
	_check(str(last.get("bs")) == "held" and int(last.get("h", -1)) == away and int(last.get("poss", -1)) == 1,
			"the log says the away centre holds it, for the away side: %s" % str(last).left(120))


## The world's happenings reach the position log as its events, and the log is
## one the behaviour probe reads (piece 2): the bounce at 0.0 s, a "centre"
## set-up for both sides; an away man's gather and handball, his side's events
## and its one disposal; a word only the minds hear never reaches it. The
## world's event words are the position log's own, and the probe's top speeds
## read from the log are each man's own, to the millimetre the log keeps.
func _test_world_events_reach_the_probe() -> void:
	var poslog = load(POSLOG)
	var probe = load(PROBE)
	var bl = _cls("BrainLog")
	if poslog == null or probe == null or bl == null:
		return
	_check(bl.EVENTS == poslog.EVENTS and bl.NAMED == poslog.NAMED,
			"the brain's event words, and those that name their man, are the position log's")
	var log = _log()
	var w = _whole(_world(DiceMind.new(), WORLD_SEED, log), "events")
	if w == null or log == null:
		return
	var away := 18 + _slot_index("C")
	w.happen("bounce")
	w.happen("test")
	for n in PASSAGE_STEPS:
		if n == 40:
			w.happen("gather", away)
		elif n == 50:
			w.happen("handball", away)
		w.step()
	var rows: Array = log.rows()
	var events: Array = rows.filter(func(r): return (r as Dictionary).has("e"))
	var whole := {"header": log.header(), "rows": rows}
	var fault: String = poslog.check(whole)
	_check(fault == "" and w.ok(), "the log with its events passes the position-log check: %s" % fault)
	var said: Array = events.map(func(r): return "%s@%.3f:%s" % [str(r["e"]), float(r["t"]), str(int(r["i"])) if (r as Dictionary).has("i") else "-"])
	_check(said == ["bounce@0.000:-", "gather@1.000:%d" % away, "handball@1.250:%d" % away],
			"the bounce, the gather and the handball are logged at their times, by their men: %s" % str(said))
	var m: Dictionary = probe.measure(whole)
	var frames := rows.size() - events.size()
	var home: Dictionary = m["teams"][0]
	var them: Dictionary = m["teams"][1]
	var centre: Array = (m["buckets"] as Dictionary).get("centre", [])
	_check(int(m["frames"]) == frames and frames == 101 and int(them["events"].get("gather", 0)) == 1
			and int(them["events"].get("handball", 0)) == 1 and int(them["disposals"]) == 1
			and int(home["disposals"]) == 0 and (home["events"] as Dictionary).is_empty()
			and centre.size() == 2 and int(centre[0]["n"]) == 1 and int(centre[1]["n"]) == 1,
			"the probe reads the frames, one centre set-up for each side, the away gather and handball: %s %s" % [
			str(them["events"]), str(m["buckets"].keys())])
	var slack := sqrt(2.0) * LOG_MM / 0.1 + EPS
	var over: Array = []
	var quickest := 0.0
	for i in 36:
		var top: float = w.men[i]["move"].top
		quickest = maxf(quickest, float(m["top_speed"][i]) / top)
		if float(m["top_speed"][i]) > top + slack:
			over.append("man %d %.3f m/s (top %.3f)" % [i, float(m["top_speed"][i]), top])
	_check(over.is_empty() and quickest > 0.5,
			"the probe's top speeds are each man's own, never above it (fastest %.0f%% of his own): %s" % [
			quickest * 100.0, str(over.slice(0, 4))])


# Step B's test minds (tests only, never shipped). The world hands each the
# man's number, the view of now, the ground and the world's own dice, and takes
# back an intent {target}, with react_at when the target answers a happening.

# Step C1: the two rucks' hit at the centre ball-up (BrainRuckContest), on its
# own and in the world.

## A ruck for the contest: his height, Ruck rating, Speed, weight, hitting
## hand, best leap and arms, his sprint curve his own BrainMovement's. Empty
## when a class is missing.
func _ruck(height: float, rating: float, speed: float, kg: float, hand := "R", leap := RUCK_LEAP,
		arms := 0.0) -> Dictionary:
	var bm = _cls("BrainMovement")
	var d = _d()
	if bm == null or d == null:
		return {}
	var mv = bm.new(speed, d, Vector2.ZERO)
	return {"top": mv.top, "tau": mv.tau, "height_cm": height, "ruck": rating, "weight_kg": kg, "hand": hand,
			"leap_m": leap, "arm_m": arms}


## The contest of `home` (from -x) v `away` (from +x), standing `out_home` and
## `out_away` m from the middle before their runs, at the world's step or
## `step_s`; built, not yet thrown. Null when the class is missing.
func _contest(home: Dictionary, away: Dictionary, out_home: float, out_away: float, step_s := 0.0):
	var rc = _cls("BrainRuckContest")
	var d = _d()
	if rc == null or d == null:
		return null
	var h := home.duplicate()
	h["out_m"] = out_home
	h["side"] = 1
	var a := away.duplicate()
	a["out_m"] = out_away
	a["side"] = -1
	return rc.new(d, step_s if step_s > 0.0 else float(d.need("move_step_s")), h, a)


## How far from the middle a ruck stands with his heels on the back of the ten
## metre circle (DIR-2026-12-12-RUCKPLACE): half a body inside its line.
func _circle_back(d) -> float:
	return float(d.need("ten_metre_circle_m")) / 2.0 - float(d.need("ruck_half_width_m"))


## Step `rc` until the result is known and both men are down; false if that
## never comes.
func _play_out(rc) -> bool:
	for n in RUCK_MAX_STEPS:
		if rc.done():
			return true
		rc.step()
	return rc.done()


## `n` ball-ups of `home` v `away` from seed `from_seed`: each ruck where the
## setup stands him, heels on the back of the circle, the throw as the contest
## draws it. {home, away, loose: counts; hits: the first touches; bad: why it
## stopped, or ""}.
func _ball_ups(home: Dictionary, away: Dictionary, n: int, from_seed: int) -> Dictionary:
	var out := {"home": 0, "away": 0, "loose": 0, "hits": [], "bad": ""}
	var d = _d()
	if d == null:
		out["bad"] = "no data"
		return out
	var back := _circle_back(d)
	var dice := RandomNumberGenerator.new()
	dice.seed = from_seed
	for i in n:
		var rc = _contest(home, away, back, back)
		if rc == null or not rc.ok():
			out["bad"] = "the contest was not built: %s" % (str(rc.problems) if rc != null else "no class")
			return out
		rc.throw_up(dice)
		if not _play_out(rc):
			out["bad"] = "ball-up %d never ended" % i
			return out
		out[rc.result] += 1
		var first := minf(rc.touch(0), rc.touch(1))
		if first < INF:
			(out["hits"] as Array).append(first)
	return out


## "" when `r` (from _ball_ups over `n`) is the reference port's `ref`
## (RUCK_REF) within RUCK_SES standard errors, the two errors combined, on both
## the home wins less the away wins and the loose share; else the numbers.
func _off_ref(r: Dictionary, n: int, ref: Array) -> String:
	var ph := float(r["home"]) / n
	var pa := float(r["away"]) / n
	var loose := float(r["loose"]) / n
	var gap := ph - pa
	# Each ball-up scores +1, -1 or 0, so its spread is ph + pa - gap^2.
	var se_gap := sqrt((ph + pa - gap * gap) / n + float(ref[1]) * float(ref[1]))
	var se_loose := sqrt(loose * (1.0 - loose) / n + float(ref[3]) * float(ref[3]))
	var said := "home %.1f, away %.1f, loose %.1f in 100 (port: home less away %.1f, loose %.1f)" % [ph * 100.0,
			pa * 100.0, loose * 100.0, float(ref[0]) * 100.0, float(ref[2]) * 100.0]
	if absf(gap - float(ref[0])) > RUCK_SES * se_gap or absf(loose - float(ref[2])) > RUCK_SES * se_loose:
		return "OUT: " + said
	return ""


## The middle value of `values`.
func _median(values: Array) -> float:
	var v := values.duplicate()
	v.sort()
	return float(v[v.size() / 2]) if v.size() % 2 == 1 else (float(v[v.size() / 2 - 1]) + float(v[v.size() / 2])) / 2.0


## The contest is the reference port's, line for line: nine ball-ups worked out
## in Python (every outcome, both ways of meeting, two men who start after the
## throw, hands early and late, one late enough to lose a ball he had reached
## first and one so late the ball is down) give the same run starts, take-offs
## and touches, to rounding, the same meeting and the same result.
func _test_ruck_contest_matches_the_reference() -> void:
	var rc_cls = _cls("BrainRuckContest")
	if rc_cls == null or _d() == null:
		return
	var bad: Array = []
	for c in RUCK_GOLDEN:
		var men: Array = []
		for k in 2:
			var m: Array = c[3 + k]
			men.append({"top": m[1], "tau": m[2], "height_cm": m[3], "ruck": m[4], "weight_kg": m[5], "hand": m[6],
					"leap_m": m[7], "arm_m": m[8]})
		var rc = _contest(men[0], men[1], float(c[3][0]), float(c[4][0]))
		if rc == null or not rc.ok():
			bad.append("not built: %s" % (str(rc.problems) if rc != null else "null"))
			continue
		rc.throw_up_to(float(c[0]), Vector2(float(c[1]), float(c[2])), c[5], c[6])
		if not _play_out(rc):
			bad.append("%s never ended" % str(c[9]))
			continue
		if absf(rc.run_lead(0) - float(c[7][0])) > RUCK_EPS or absf(rc.run_lead(1) - float(c[7][1])) > RUCK_EPS:
			bad.append("%s: they start %.9f and %.9f s before the release, port %s" % [str(c[9]), rc.run_lead(0),
					rc.run_lead(1), str(c[7])])
		var want: Array = c[8]
		var got := [rc.take_off(0), rc.take_off(1), rc.touch(0), rc.touch(1)]
		for j in 4:
			var w := float(want[j])
			var off: bool = (absf(float(got[j]) - w) > RUCK_EPS) if w >= 0.0 else (float(got[j]) != INF)
			if off:
				bad.append("%s: %s, port %s" % [str(c[9]), str(got), str(want.slice(0, 4))])
				break
		if rc.layout != str(c[9]).get_slice(" ", 0) or bool(rc.met) != bool(want[4]) or rc.result != str(want[5]):
			bad.append("%s: %s, met %s, %s; port met %s, %s" % [str(c[9]), rc.layout, str(rc.met), rc.result,
					str(want[4]), str(want[5])])
	_check(bad.is_empty(), "the ruck contest gives the reference port's take-offs, touches and results: %s" % str(bad))


## Each ruck times his own run (ruck_run_in, DIR-2026-12-12-RUNOWN). When the
## umpire throws it exactly as he aims, the ruck's hand meets the falling ball
## at the very top of his usual leap, over the middle, from
## anywhere in his half of the circle: no line says when he starts or where he
## leaves the ground. Shoulder to shoulder that is over the middle; chest to
## chest half a body short of it, against the other man. The ball is never met
## on its way up. From further out, or slower, he starts earlier.
func _test_ruck_times_his_own_run() -> void:
	var d = _d()
	if d == null or _cls("BrainRuckContest") == null:
		return
	var g := float(d.need("gravity_mps2"))
	var bad: Array = []
	for out in [RUCK_NEAR_M, 3.0, _circle_back(d)]:
		for speed in [20.0, 34.0, 60.0]:
			for height in [199.0, 211.0]:
				for other in ["R", "L"]:
					var man := _ruck(height, RUCK_STD[1], speed, RUCK_STD[3])
					var rc = _contest(man, _ruck(height, RUCK_STD[1], speed, RUCK_STD[3], other), out, out)
					rc.throw_up_to(rc.top_aim(), Vector2.ZERO)
					var who := "%.2f m, Speed %d, %d cm, %s" % [out, int(speed), int(height), rc.layout]
					while not rc.done() and rc.now_s() < rc.touch(0) and rc.now_s() < rc.lands_s:
						rc.step()
					var t: float = rc.touch(0)
					if t == INF:
						bad.append("%s: never gets a hand to it" % who)
						continue
					var up: float = float(rc.ball_vel_at(t).z)
					var jump: float = rc.usual_jump(0)
					var most: float = rc.reach(0) + jump
					var want: float = 0.0 if other == "R" else float(d.need("ruck_half_width_m"))
					# Where he is then, to a hand's width. Reaching across half a body
					# his hand is a few centimetres under his highest.
					var at: float = absf(rc.place(0).x)
					if up >= 0.0 or absf(rc.ball_at(t).z - most) > 0.04 or absf(at - want) > 0.1 \
							or absf(t - rc.take_off(0) - sqrt(2.0 * jump / g)) > 0.05:
						bad.append("%s: hit at %.3f s, ball %.3f m up (his highest %.3f) and %s, %.2f m off the middle, %.3f s into his leap" % [
								who, t, rc.ball_at(t).z, most, "rising" if up >= 0.0 else "falling", at, t - rc.take_off(0)])
	_check(bad.is_empty(), "thrown as aimed, each ruck meets the falling ball at the top of his leap over the middle, or half a body short of it chest to chest: %s" % str(
			bad.slice(0, 4)))
	var lead := func(height: float, speed: float, out: float) -> float:
		var man := _ruck(height, RUCK_STD[1], speed, RUCK_STD[3])
		# Against the same standard man each time, so the umpire's aim moves only
		# with this man's height.
		return _contest(man, man, out, out).run_lead(0)
	var std: float = lead.call(205.0, 34.0, _circle_back(d))
	_check(std > 0.0 and lead.call(205.0, 34.0, 3.0) < std and lead.call(205.0, 60.0, _circle_back(d)) < std,
			"he starts %.2f s before the throw from the back of the circle (as the umpire goes to throw, DIR-2026-12-11-RUNIN), later from nearer in (%.2f s), later when he is quicker (%.2f s)" % [
			std, lead.call(205.0, 34.0, 3.0), lead.call(205.0, 60.0, _circle_back(d))])


## Once it is thrown each ruck runs to the ball's own flight
## (DIR-2026-12-12-RUNOWN): for one going up to three spreads higher than the
## aim he holds his pace instead of getting there early, so he is never stopped
## dead by the middle: he leaves the ground running, and his speed never drops
## while his feet are on it. A higher ball is met later, at the same height.
func _test_ruck_holds_his_pace_for_a_high_ball() -> void:
	var d = _d()
	if d == null or _cls("BrainRuckContest") == null:
		return
	var sd := float(d.need("throw_top_sd_m"))
	var bad: Array = []
	for other in ["R", "L"]:
		for speed in [20.0, 34.0, 60.0]:
			var last := 0.0
			for k in 7:
				var man := _ruck(RUCK_STD[0], RUCK_STD[1], speed, RUCK_STD[3])
				var rc = _contest(man, _ruck(RUCK_STD[0], RUCK_STD[1], speed, RUCK_STD[3], other), _circle_back(d),
						_circle_back(d))
				var high := float(k) * 0.5
				rc.throw_up_to(rc.top_aim() + high * sd, Vector2.ZERO)
				var who := "%s, Speed %d, %.1f spreads high" % [rc.layout, int(speed), high]
				var was := 0.0
				for n in RUCK_MAX_STEPS:
					rc.step()
					if rc.done() or rc.now_s() > rc.take_off(0) - 1e-9:
						break
					var now: float = rc.velocity(0).length()
					if now < was - 1e-9:
						bad.append("%s: slows from %.2f to %.2f m/s at %.3f s" % [who, was, now, rc.now_s()])
						break
					was = now
				if not rc.jumped_running(0):
					bad.append("%s: jumps from a stand" % who)
				if not _play_out(rc) or rc.touch(0) <= last or absf(rc.ball_at(rc.touch(0)).z - rc.reach(0) - rc.usual_jump(0)) > 0.04:
					bad.append("%s: hit at %.3f s (the throw before %.3f), ball %.3f m up" % [who, rc.touch(0), last,
							rc.ball_at(rc.touch(0)).z])
				last = rc.touch(0)
	_check(bad.is_empty(), "a ball up to three spreads (%.2f m) over the aim: each ruck holds his pace, never stops, and meets it at the top of his leap: %s" % [
			3.0 * sd, str(bad.slice(0, 4))])


## Test (h): two identical rucks, each seed's throw played both ways round
## (the two men's places swapped): each side wins 40-60% of at least 150 taps.
## A ruck rated 30 higher in Ruck wins more on the same seeds (McNemar, on the
## seeds where the two runs differ). The share that goes to neither is printed
## for AC-5 (real: about 21 in 100), not checked here: that is the director's
## call on the numbers; the contest's own share is checked against the port.
func _test_ruck_equal_rucks_even() -> void:
	var d = _d()
	if d == null or _cls("BrainRuckContest") == null:
		return
	var at := [RUCK_NEAR_M, _circle_back(d)]
	var low := _ruck(205.0, RUCK_LOW, 34.0, 100.0)
	var high := _ruck(205.0, RUCK_LOW + 30.0, 34.0, 100.0)
	var won := {"home": 0, "away": 0, "loose": 0}
	var bad := ""
	var gained := 0   # seeds the higher-rated man wins and his equal did not
	var lost := 0     # seeds his equal wins and he does not
	for s in RUCK_PAIRS:
		var outs := []
		var ends := []
		for run in 3:
			var dice := RandomNumberGenerator.new()
			dice.seed = RUCK_SEED + s
			var o1 := dice.randf_range(at[0], at[1])
			var o2 := dice.randf_range(at[0], at[1])
			var rc = _contest(high if run == 2 else low, low, o2 if run == 1 else o1, o1 if run == 1 else o2)
			rc.throw_up(dice)
			if not _play_out(rc):
				bad = "seed %d run %d never ended" % [s, run]
				break
			ends.append(rc.result)
		if bad != "":
			break
		won[ends[0]] += 1
		won[ends[1]] += 1
		if ends[2] == "home" and ends[0] != "home":
			gained += 1
		elif ends[0] == "home" and ends[2] != "home":
			lost += 1
	var n := 2 * RUCK_PAIRS
	var loose := 100.0 * float(won["loose"]) / n
	var hit := float(won["home"] + won["away"])
	var home_share := 100.0 * float(won["home"]) / maxf(hit, 1.0)
	_check(bad == "", "identical rucks: every ball-up ended %s" % bad)
	print("Test (h): identical rucks (205 cm, Ruck %d, Speed 34, 100 kg, right v right), %d ball-ups: home %d, away %d, neither %.1f in 100 (AC-5: about 21)." % [
			int(RUCK_LOW), n, int(won["home"]), int(won["away"]), loose])
	_check(bad == "" and hit >= 150.0 and home_share >= 40.0 and home_share <= 60.0,
			"identical rucks: the home ruck wins %.1f%% of the %d hits someone wins, inside 40-60 of at least 150" % [
			home_share, int(hit)])
	# McNemar: (b - c)^2 / (b + c) over 3.84 is one-sided past 1 in 40.
	var chi := float((gained - lost) * (gained - lost)) / maxf(float(gained + lost), 1.0)
	_check(bad == "" and gained > lost and chi > 3.84,
			"a ruck rated 30 higher in Ruck wins more on the same throws: %d seeds gained, %d lost (McNemar %.1f)" % [
			gained, lost, chi])


## From the throw to the hit, the middle ball-up of 2,000 comes within
## HIT_SLACK_S of the port's middle (RUCK_HIT_REF), shoulder to shoulder and
## chest to chest. The share inside the grand final's throw_to_hit_s is printed
## (a check across many ball-ups, DIR-2026-12-12-GF), not tested.
func _test_ruck_hit_time() -> void:
	var std := _ruck(RUCK_STD[0], RUCK_STD[1], RUCK_STD[2], RUCK_STD[3])
	var lefty := _ruck(RUCK_STD[0], RUCK_STD[1], RUCK_STD[2], RUCK_STD[3], "L")
	var d = _d()
	if std.is_empty() or d == null:
		return
	var gf: Array = d.range_of("throw_to_hit_s")
	for pair in [[std, std, "shoulder"], [lefty, std, "chest"]]:
		var r := _ball_ups(pair[0], pair[1], RUCK_N, RUCK_SEED + 1)
		var hits: Array = r["hits"]
		var mid := _median(hits) if not hits.is_empty() else NAN
		var inside := hits.filter(func(h): return float(h) >= float(gf[0]) and float(h) <= float(gf[1])).size()
		print("  throw to hit, %s to %s: %.3f s in the middle of %d (port %.3f s); %.1f in 100 inside the grand final's %s s" % [
				pair[2], pair[2], mid, hits.size(), float(RUCK_HIT_REF[pair[2]]),
				100.0 * float(inside) / maxf(float(hits.size()), 1.0), str(gf)])
		_check(r["bad"] == "" and absf(mid - float(RUCK_HIT_REF[pair[2]])) <= HIT_SLACK_S,
				"%s to %s, the middle hit comes %.3f s after the throw, within %.2f s of the port's %.3f s %s" % [
				pair[2], pair[2], mid, HIT_SLACK_S, float(RUCK_HIT_REF[pair[2]]), str(r["bad"])])


## The same ball-up turned half round (the two men's places swapped,
## the throw coming down on the other side of the middle, the same jumps and
## hands) gives the swapped
## result, with each man's take-off and touch the same, every time.
func _test_ruck_mirror() -> void:
	var d = _d()
	if d == null or _cls("BrainRuckContest") == null:
		return
	var at := [RUCK_NEAR_M, _circle_back(d)]
	var pairs := [[_ruck(208.0, 70.0, 45.0, 104.0), _ruck(201.0, 88.0, 30.0, 94.0)],
			[_ruck(208.0, 70.0, 45.0, 104.0, "L"), _ruck(201.0, 88.0, 30.0, 94.0)]]
	var swap := {"home": "away", "away": "home", "loose": "loose"}
	var bad: Array = []
	var dice := RandomNumberGenerator.new()
	dice.seed = RUCK_SEED + 2
	for pair in pairs:
		for s in RUCK_PAIRS:
			var o1 := dice.randf_range(at[0], at[1])
			var o2 := dice.randf_range(at[0], at[1])
			var a = _contest(pair[0], pair[1], o1, o2)
			a.throw_up(dice)
			var b = _contest(pair[1], pair[0], o2, o1)
			if not a.jumped_running(0) or not a.jumped_running(1):
				bad.append("a man jumped from a stand")
				break
			b.throw_up_to(a.top_m, -a.drift, [a.jump_now(1) - a.usual_jump(1), a.jump_now(0) - a.usual_jump(0)],
					[a.hand_late(1), a.hand_late(0)])
			if not _play_out(a) or not _play_out(b):
				bad.append("a ball-up never ended")
				break
			if b.result != swap[a.result] or b.layout != a.layout or absf(b.take_off(0) - a.take_off(1)) > RUCK_EPS \
					or absf(b.take_off(1) - a.take_off(0)) > RUCK_EPS or not _same_time(b.touch(0), a.touch(1)) \
					or not _same_time(b.touch(1), a.touch(0)):
				bad.append("%s %s: %s, turned round %s" % [str(a.layout), str(s), a.result, b.result])
	_check(bad.is_empty(), "the ball-up turned half round gives the swapped result every time: %s" % str(bad.slice(0, 4)))


## Two touch times the same to rounding (INF, no touch, only equals INF).
func _same_time(a: float, b: float) -> bool:
	return a == b if (a == INF or b == INF) else absf(a - b) <= RUCK_EPS


## 211 cm v 199 cm, the same Ruck rating, 2,000 ball-ups: the
## reference port's shares within three standard errors. What a centimetre is
## worth is in the message: half the gap between the two men's shares, per cm,
## is how far each cm moves a man off an even split (records: 0.8-1.0).
func _test_ruck_height() -> void:
	var tall := _ruck(211.0, RUCK_STD[1], RUCK_STD[2], RUCK_STD[3])
	var short := _ruck(199.0, RUCK_STD[1], RUCK_STD[2], RUCK_STD[3])
	if tall.is_empty():
		return
	var r := _ball_ups(tall, short, RUCK_N, RUCK_SEED + 3)
	var off := _off_ref(r, RUCK_N, RUCK_REF["height_211_199"])
	var gap := 100.0 * float(r["home"] - r["away"]) / RUCK_N
	_check(r["bad"] == "" and off == "", "211 v 199 cm: the reference's shares (each cm moves a man %.2f in 100 off an even split): %s %s" % [
			gap / 12.0 / 2.0, off, str(r["bad"])])


## Speed 60 v 34 (shoulder to shoulder) and 111 v 84 kg (chest to
## chest), the same height, 2,000 ball-ups each: the reference port's shares
## within three standard errors.
func _test_ruck_speed_and_weight() -> void:
	var quick := _ruck(RUCK_STD[0], RUCK_STD[1], 60.0, RUCK_STD[3])
	var slow := _ruck(RUCK_STD[0], RUCK_STD[1], 34.0, RUCK_STD[3])
	var heavy := _ruck(RUCK_STD[0], RUCK_STD[1], RUCK_STD[2], 111.0)
	var light := _ruck(RUCK_STD[0], RUCK_STD[1], RUCK_STD[2], 84.0, "L")
	if quick.is_empty():
		return
	var r := _ball_ups(quick, slow, RUCK_N, RUCK_SEED + 4)
	var off := _off_ref(r, RUCK_N, RUCK_REF["speed_60_34"])
	_check(r["bad"] == "" and off == "", "Speed 60 v 34: the reference's shares %s %s" % [off, str(r["bad"])])
	r = _ball_ups(heavy, light, RUCK_N, RUCK_SEED + 5)
	off = _off_ref(r, RUCK_N, RUCK_REF["weight_111_84"])
	_check(r["bad"] == "" and off == "", "111 v 84 kg chest to chest: the reference's shares %s %s" % [off,
			str(r["bad"])])


## The hands set how the rucks meet. The same hitting hand (right and right, or
## left and left) passes shoulder to shoulder, opposite hands meet chest to
## chest, and the ball spills on the same split second either way
## (ruck_clash_s, DIR-2026-12-12-CLOSER: "any contest can spill"): two identical
## rucks send the reference port's share loose, within three standard errors,
## whichever way they meet.
func _test_ruck_hands_set_the_layout() -> void:
	var d = _d()
	var r_hand := _ruck(RUCK_STD[0], RUCK_STD[1], RUCK_STD[2], RUCK_STD[3])
	var l_hand := _ruck(RUCK_STD[0], RUCK_STD[1], RUCK_STD[2], RUCK_STD[3], "L")
	if d == null or r_hand.is_empty():
		return
	var split := float(d.need("ruck_clash_s"))
	for w in [[r_hand, r_hand, "shoulder"], [l_hand, l_hand, "shoulder"], [l_hand, r_hand, "chest"],
			[r_hand, l_hand, "chest"]]:
		var rc = _contest(w[0], w[1], 3.5, 3.5)
		_check(rc != null and rc.ok() and rc.layout == w[2] and rc.window_s == split,
				"%s v %s hands meet %s, and spill inside %.4f s" % [str(w[0]["hand"]), str(w[1]["hand"]), str(w[2]), split])
	var r := _ball_ups(l_hand, r_hand, RUCK_N, RUCK_SEED + 6)
	var off := _off_ref(r, RUCK_N, RUCK_REF["equal_chest"])
	_check(r["bad"] == "" and off == "", "identical rucks chest to chest: the reference's shares %s %s" % [off,
			str(r["bad"])])
	r = _ball_ups(r_hand, r_hand, RUCK_N, RUCK_SEED + 7)
	off = _off_ref(r, RUCK_N, RUCK_REF["equal_shoulder"])
	_check(r["bad"] == "" and off == "", "identical rucks shoulder to shoulder: the reference's shares %s %s" % [off,
			str(r["bad"])])


## Each ruck has his own best leap and arms (DIR-2026-12-12-LEAP): the 18 clubs'
## No. 1 rucks carry the leaps the director was shown, found by name and birth
## date, so the other Bailey Williams does not get West Coast's; Max Gawn's hand
## gets 4 cm higher than his height says and nobody else's does. A man with no
## line of his own has the middle of what is published for a ruck. Nothing is
## written on the player. The ball-up in the world is played with them.
func _test_each_ruck_his_own_leap() -> void:
	var d = _d()
	if d == null or not d.has_method("leap_of"):
		_check(false, "the brain's data gives each man his leap")
		return
	var bad: Array = []
	for row in RUCK_LEAPS:
		var found := GameDB.club_list(row[0]).filter(func(p): return str(p["real_name"]) == row[1])
		if found.size() != 1:
			bad.append("%s: %d on the list" % [row[1], found.size()])
			continue
		var was := str(found[0])
		if absf(d.leap_of(found[0]) - float(row[2]) / 100.0) > EPS:
			bad.append("%s leaps %.3f m, shown as %d cm" % [row[1], d.leap_of(found[0]), row[2]])
		if absf(d.arms_of(found[0]) - (0.04 if row[1] == "Max Gawn" else 0.0)) > EPS:
			bad.append("%s's arms: %.3f m" % [row[1], d.arms_of(found[0])])
		if str(found[0]) != was:
			bad.append("%s: something was written on him" % row[1])
	_check(bad.is_empty(), "the 18 No. 1 rucks have the leaps and arms the director was shown: %s" % str(bad))
	var usual := float(d.need("ruck_jump_running_m"))
	var own := 0
	var others := 0
	for code in ["WBD", "WCE", "GEE", "HAW"]:
		for p in GameDB.club_list(code):
			if RUCK_LEAPS.any(func(r): return r[0] == code and r[1] == str(p["real_name"])):
				own += 1
			elif d.leap_of(p) != usual or d.arms_of(p) != 0.0:
				bad.append("%s %s" % [code, str(p["real_name"])])
			else:
				others += 1
	var born := {"real_name": "Bailey Williams", "dob": "1997-10-10"}
	_check(bad.is_empty() and own == 4 and others > 100 and d.leap_of(born) == usual and d.leap_of({}) == usual,
			"everyone else (%d men, a namesake with another birth date, a man with no name) has the middle, %.2f m: %s" % [
			others, usual, str(bad)])
	var w = _whole(_world(PlanMind.new(), WORLD_SEED, null, [], WORLD_GROUND, true), "each ruck's leap")
	if w == null:
		return
	_check(str(w.men[w.AWAY_RUCK]["player"]["real_name"]) == "Lloyd Meek", "Hawthorn's ruck is Lloyd Meek, who has his own leap")
	for k in 2:
		var p: Dictionary = w.men[[w.HOME_RUCK, w.AWAY_RUCK][k]]["player"]
		var want: float = d.leap_of(p) * _craft(d, float(p["attr"]["ruck"]))
		_check(absf(w.ruck_contest.usual_jump(k) - want) < EPS,
				"in the world %s (best leap %.2f m, Ruck %d) usually gets %.3f m" % [str(p["real_name"]), d.leap_of(p),
				int(p["attr"]["ruck"]), w.ruck_contest.usual_jump(k)])


## The share of his best leap a ruck of `rating` usually gets, read off the
## lines here (DIR-2026-12-12-CRAFT).
func _craft(d, rating: float) -> float:
	var share: Array = d.need_range("ruck_leap_share")
	var at: Array = d.need_range("ruck_leap_share_ratings")
	return lerpf(float(share[0]), float(share[1]), clampf(inverse_lerp(float(at[0]), float(at[1]), rating), 0.0, 1.0))


## Craft sets how much of his best leap a ruck usually gets
## (DIR-2026-12-12-CRAFT, "the top-rated ruck gets 82% of his best leap, the
## lowest 62%"): straight in between, and never outside. A standing jump is the
## two published men's 14 cm less than a running one.
func _test_ruck_craft_sets_his_usual_jump() -> void:
	var d = _d()
	if d == null or _cls("BrainRuckContest") == null:
		return
	var bad: Array = []
	for c in [[59.0, 0.94, 0.618], [83.0, 0.70, 0.818], [71.0, 0.88, 0.718], [30.0, 0.88, 0.618], [99.0, 0.88, 0.818]]:
		var man := _ruck(205.0, c[0], 34.0, 100.0, "R", c[1])
		var rc = _contest(man, man, 3.5, 3.5)
		if absf(rc.usual_jump(0) - float(c[1]) * float(c[2])) > EPS or absf(_craft(d, c[0]) - float(c[2])) > EPS:
			bad.append("Ruck %d, best %.2f m: usually %.4f m" % [int(c[0]), c[1], rc.usual_jump(0)])
	_check(bad.is_empty(), "the lowest-rated ruck usually gets 61.8% of his best leap, the highest 81.8%: " + str(bad))
	var arms = _contest(_ruck(209.0, 83.0, 34.0, 109.0, "R", 0.70, 0.04), _ruck(209.0, 83.0, 34.0, 109.0, "R", 0.70),
			3.5, 3.5)
	_check(absf(arms.reach(0) - arms.reach(1) - 0.04) < EPS, "arms 4 cm longer put his hand 4 cm higher (%.3f v %.3f m)" % [
			arms.reach(0), arms.reach(1)])
	for key in ["leap_m", "arm_m"]:
		var bare := _ruck(205.0, 78.0, 34.0, 100.0)
		bare.erase(key)
		var none = _contest(bare, _ruck(205.0, 78.0, 34.0, 100.0), 3.5, 3.5)
		_check(not none.ok() and str(none.problems).contains(key), "a ruck with no %s is refused by name: %s" % [key,
				str(none.problems)])


## No two jumps and no two hands are the same (DIR-2026-12-12-CRAFT,
## DIR-2026-12-12-CLOSER). Over RUCK_DRAWS throws each man's jump is about his
## usual, with ruck_leap_sd of his best leap as its spread; his hand is as often
## early as late, with ruck_hand_sd_s as its spread; and neither man's has
## anything to do with the other's. He rises as high as that jump says. An
## early hand waits: it touches the ball the moment it comes within his reach. A
## late one touches it exactly that much later, lower down, the ball still
## inside his arm's length; and nobody knows of it before it happens.
func _test_ruck_jump_and_hand_vary() -> void:
	var d = _d()
	if d == null or _cls("BrainRuckContest") == null:
		return
	var men := [_ruck(209.0, 83.0, 34.0, 109.0, "R", 0.70), _ruck(206.0, 59.0, 34.0, 89.0, "R", 0.94)]
	var back := _circle_back(d)
	var arm := float(d.need("gather_reach"))
	var dice := RandomNumberGenerator.new()
	dice.seed = RUCK_SEED + 20
	var jumps := [[], []]
	var hands := [[], []]
	var bad: Array = []
	var waited := 0
	var lated := 0
	for n in RUCK_DRAWS:
		var rc = _contest(men[0], men[1], back, back)
		rc.throw_up(dice)
		for k in 2:
			jumps[k].append((rc.jump_now(k) - rc.usual_jump(k)) / float(men[k]["leap_m"]))
			hands[k].append(rc.hand_late(k))
		if n >= RUCK_PAIRS:
			continue
		var most := [0.0, 0.0]
		var early_word := false
		while not rc.done():
			rc.step()
			for k in 2:
				most[k] = maxf(most[k], rc.lift(k))
				if rc.touch(k) < INF and rc.touch(k) > rc.now_s() + RUCK_EPS:
					early_word = true
				var here: bool = rc.touch(k) < INF and rc.touch(k) > rc.now_s() - 0.025 - RUCK_EPS
				if here:
					var ball: Vector3 = rc.ball_at(rc.touch(k))
					var shoulder := Vector3(rc.place(k).x, 0.0, rc.reach(k) - arm + rc.lift(k))
					# The man is where the step ended, the ball where he touched it:
					# a step of his own movement is the slack.
					if ball.distance_to(shoulder) > arm + 0.12:
						bad.append("throw %d: the ball is %.2f m from his shoulder at his touch" % [n, ball.distance_to(shoulder)])
		if early_word:
			bad.append("throw %d: a touch was told before it happened" % n)
		for k in 2:
			# Sampled once a step, so up to half a step off the very top.
			if absf(most[k] - rc.jump_now(k)) > 0.01:
				bad.append("throw %d: he rose %.3f m, his jump %.3f" % [n, most[k], rc.jump_now(k)])
			if rc.touch(k) == INF:
				continue
			if rc.hand_late(k) <= 0.0:
				waited += 1
				if rc.touch(k) != rc.in_reach(k):
					bad.append("throw %d: an early hand touched it %.4f s after it came" % [n, rc.touch(k) - rc.in_reach(k)])
			else:
				lated += 1
				if absf(rc.touch(k) - rc.in_reach(k) - rc.hand_late(k)) > RUCK_EPS \
						or rc.ball_at(rc.touch(k)).z >= rc.ball_at(rc.in_reach(k)).z:
					bad.append("throw %d: a hand %.4f s late touched it %.4f s late" % [n, rc.hand_late(k),
							rc.touch(k) - rc.in_reach(k)])
	_check(bad.is_empty() and waited > 100 and lated > 100,
			"he rises as high as his jump; an early hand waits (%d), a late one gets there that much later (%d): %s" % [waited,
			lated, str(bad.slice(0, 4))])
	var off: Array = []
	for row in [["home jump", jumps[0], "ruck_leap_sd"], ["away jump", jumps[1], "ruck_leap_sd"],
			["home hand", hands[0], "ruck_hand_sd_s"], ["away hand", hands[1], "ruck_hand_sd_s"]]:
		var m := _mean(row[1])
		var sd := sqrt(_mean((row[1] as Array).map(func(v): return (float(v) - m) * (float(v) - m))))
		var want := float(d.need(row[2]))
		# Four standard errors of a mean, and of a spread, over RUCK_DRAWS.
		if absf(m) > 4.0 * want / sqrt(RUCK_DRAWS) or absf(sd - want) > 4.0 * want / sqrt(2.0 * RUCK_DRAWS):
			off.append("%s: middle %.4f, spread %.4f (line %.4f)" % [row[0], m, sd, want])
	for pair in [["jumps", jumps[0], jumps[1]], ["hands", hands[0], hands[1]], ["home jump and hand", jumps[0], hands[0]]]:
		var both: Array = []
		for n in RUCK_DRAWS:
			both.append(float(pair[1][n]) * float(pair[2][n]))
		var link := _mean(both) / sqrt(_mean((pair[1] as Array).map(func(v): return float(v) * float(v))) * _mean(
				(pair[2] as Array).map(func(v): return float(v) * float(v))))
		if absf(link) > 4.0 / sqrt(RUCK_DRAWS):
			off.append("%s go together: %.3f" % [pair[0], link])
	_check(off.is_empty(), "over %d throws each jump and each hand varies by its line, on its own: %s" % [RUCK_DRAWS,
			str(off)])


## A hand that would get there once the ball is down never touches it: 2
## thousandths of a second before the ball lands he still wins the hit, 2
## after it nobody has. The landing is inside one of the world's steps each
## time, so the step that sees it ends later than that hand would come.
func _test_ruck_hand_after_the_ball_is_down() -> void:
	var d = _d()
	if d == null or _cls("BrainRuckContest") == null:
		return
	var step := float(d.need("move_step_s"))
	var back := _circle_back(d)
	var man := _ruck(205.0, 78.0, 34.0, 100.0)
	var close := 0.002
	var tried := 0
	var bad: Array = []
	for i in 40:
		var top := 3.9 + 0.01 * i
		var rc = _contest(man, man, back, back)
		rc.throw_up_to(top, Vector2.ZERO)
		while not rc.done():
			rc.step()
		var past := fposmod(rc.lands_s, step)
		if past < 2.0 * close or past > step - 2.0 * close:
			continue
		tried += 1
		for side in [-1.0, 1.0]:
			var late = _contest(man, man, back, back)
			# The other man's hand is a second late: no part of it.
			late.throw_up_to(top, Vector2.ZERO, [0.0, 0.0], [rc.lands_s + side * close - rc.in_reach(0), 1.0])
			while not late.done():
				late.step()
			if (late.touch(0) < INF) != (side < 0.0) or late.result != ("home" if side < 0.0 else "loose"):
				bad.append("top %.2f m, hand %+.3f s from the landing: touch %.4f, %s" % [top, side * close, late.touch(0),
						late.result])
	_check(bad.is_empty() and tried >= 20, "a hand there before the ball is down hits it, one after does not (%d throws): %s" % [
			tried, str(bad.slice(0, 4))])


## From a stand every jump is the difference between the two published jumps
## less (ruck_jump_running_m, ruck_jump_standing_m): a ruck already under the
## ball, with no run, against one running in.
func _test_ruck_jump_from_a_stand() -> void:
	var d = _d()
	if d == null or _cls("BrainRuckContest") == null:
		return
	var man := _ruck(205.0, 78.0, 34.0, 100.0)
	var less := float(d.need("ruck_jump_running_m")) - float(d.need("ruck_jump_standing_m"))
	for off in [0.0, 0.06, -0.06]:
		var rc = _contest(man, man, 0.0, _circle_back(d))
		rc.throw_up_to(rc.top_aim(), Vector2.ZERO, [off, off])
		_check(less > 0.0 and not rc.jumped_running(0) and rc.jumped_running(1)
				and absf(rc.jump_now(0) - (rc.usual_jump(0) + off - less)) < EPS
				and absf(rc.jump_now(1) - (rc.usual_jump(1) + off)) < EPS,
				"%+.2f m on his usual %.3f m: from a stand he gets %.3f m, running %.3f m" % [off, rc.usual_jump(0),
				rc.jump_now(0), rc.jump_now(1)])


func _mean(values: Array) -> float:
	var sum := 0.0
	for v in values:
		sum += float(v)
	return sum / maxf(float(values.size()), 1.0)


## What each thing is worth, 2,000 ball-ups each, the reference port's shares
## within three standard errors: the top Ruck rating against the lowest, a big
## leap against a small one, arms 4 cm longer, and Max Gawn against Mitchell
## Edwards, the pair the director was shown (both ways of meeting).
func _test_ruck_craft_leap_and_arms_win_hits() -> void:
	if _cls("BrainRuckContest") == null or _d() == null:
		return
	var std := _ruck(205.0, 78.0, 34.0, 100.0)
	var gawn := _ruck(209.0, 83.0, 34.0, 109.0, "R", 0.70, 0.04)
	var rows := [["craft_83_59", _ruck(205.0, 83.0, 34.0, 100.0), _ruck(205.0, 59.0, 34.0, 100.0)],
			["leap_94_70", _ruck(205.0, 78.0, 34.0, 100.0, "R", 0.94), _ruck(205.0, 78.0, 34.0, 100.0, "R", 0.70)],
			["arms_4cm", _ruck(205.0, 78.0, 34.0, 100.0, "R", RUCK_LEAP, 0.04), std],
			["gawn_edwards_shoulder", gawn, _ruck(206.0, 59.0, 34.0, 89.0, "R", 0.94)],
			["gawn_edwards_chest", gawn, _ruck(206.0, 59.0, 34.0, 89.0, "L", 0.94)]]
	for i in rows.size():
		var r := _ball_ups(rows[i][1], rows[i][2], RUCK_N, RUCK_SEED + 30 + i)
		var off := _off_ref(r, RUCK_N, RUCK_REF[rows[i][0]])
		_check(r["bad"] == "" and off == "", "%s: the reference's shares (%d, %d and %d of %d) %s %s" % [rows[i][0],
				int(r["home"]), int(r["away"]), int(r["loose"]), RUCK_N, off, str(r["bad"])])


## The ball-up in the world (Geelong v Hawthorn on the MCG): before any step
## the rucks stand as far out as the setup put them, half a shoulder off the
## line through the goals, and the ball is in the umpire's hand; nobody else
## moves until the throw, which comes as soon as the ruck who starts first has
## had the lead he gave himself, logged as the throw-up, each ruck by then as
## far in as his own sprint curve takes him in his own lead; the hit is
## told once, as a hit-out by the ruck who won it or no hit-out, at the step the
## contest knows it, and logged; once both rucks are down they are their own men
## again, no faster than their top speed.
func _test_world_ball_up() -> void:
	var bb = _cls("BrainBall")
	var cs = _cls("BrainCentreSetup")
	var d = _d()
	var g = _ground(WORLD_GROUND)
	var log = _log()
	var mind := PlanMind.new()
	var w = _whole(_world(mind, WORLD_SEED, log, [], WORLD_GROUND, true), "the ball-up")
	if bb == null or cs == null or d == null or g == null or log == null or w == null:
		return
	var rc = w.ruck_contest
	var rucks := [_slot_index("RUCK"), 18 + _slot_index("RUCK")]
	_check(rc != null and w.HOME_RUCK == rucks[0] and w.AWAY_RUCK == rucks[1],
			"the world runs a ruck contest between its two rucks (men %d and %d)" % rucks)
	if rc == null:
		return
	# Where the setup put each ruck: the world's own dice, drawn the same way.
	var dice := RandomNumberGenerator.new()
	dice.seed = WORLD_SEED
	var sides := _sides()
	var placed: Dictionary = cs.place(g, d, sides[0], sides[1], dice)
	var set_at := [Vector2.INF, Vector2.INF]
	for m in placed["men"]:
		if str(m["slot"]) == "RUCK":
			set_at[0 if int(m["side"]) == 1 else 1] = m["at"]
	var lead := float(int(w.throw_step)) * float(w.step_s)
	var first := maxf(rc.run_lead(0), rc.run_lead(1))
	_check(first > 0.0 and lead >= first and lead < first + float(w.step_s),
			"the throw comes %.3f s in, the step after the first ruck's own lead of %.3f s" % [lead, first])
	var start: Array = []
	for i in 36:
		start.append(w.men[i]["move"].pos)
		if not i in rucks:
			mind.targets[i] = (w.men[i]["move"].pos as Vector2) + Vector2(0.0, 20.0)
	var half := float(d.need("ruck_half_width_m"))
	var back := true
	for k in 2:
		var at: Vector2 = start[rucks[k]]
		back = back and absf(absf(at.y) - half) < EPS and absf(at.x - set_at[k].x) < EPS
	_check(_frame_is_world(log.rows()[0], w, bb) == "" and back and start[rucks[0]].x < 0.0
			and int(w.ball.mode) == bb.Mode.DEAD and w.ball.pos == rc.release_at and w.ball.axis == bb.STRAIGHT_UP
			and w.ball.spin == Vector3.ZERO,
			"the first frame shows the rucks where the setup stood them (%s, %s; set at %s, %s), the ball in the umpire's hand, point up" % [
			str(start[rucks[0]]), str(start[rucks[1]]), str(set_at[0]), str(set_at[1])])
	var still := true
	var closing := true
	var early := false
	var last := [absf(start[rucks[0]].x), absf(start[rucks[1]].x)]
	while int(w.steps) < int(w.throw_step):
		if not (w.happenings as Array).is_empty():
			early = true
		w.step()
		for i in 36:
			if not i in rucks and w.men[i]["move"].pos != start[i]:
				still = false
		for k in 2:
			var x := absf(w.men[rucks[k]]["move"].pos.x)
			var off: bool = float(int(w.steps) - int(w.throw_step)) * float(w.step_s) + rc.run_lead(k) > EPS
			closing = closing and (x < float(last[k]) if off else x == float(last[k]))
			last[k] = x
	_check(still and closing and not early,
			"before the throw nobody but the rucks moves, each standing until his own start and then running in")
	var said: Array = (w.happenings as Array).map(func(h): return "%s@%.3f" % [str(h["kind"]), float(h["t"])])
	_check(said == ["throwup@%.3f" % lead] and int(w.ball.mode) == bb.Mode.UP and w.ball.pos == rc.release_at
			and w.ball.vel == rc.release_vel, "the umpire throws it up at %.2f s: %s" % [lead, str(said)])
	var on_mark := true
	for k in 2:
		var at: Vector2 = w.men[rucks[k]]["move"].pos
		var mv = w.men[rucks[k]]["move"]
		var ran: float = float(mv.top) * (rc.run_lead(k) - float(mv.tau) * (1.0 - exp(-rc.run_lead(k) / float(mv.tau))))
		on_mark = on_mark and absf(absf(at.x) - (absf(set_at[k].x) - ran)) < PLACE_EPS and absf(absf(at.y) - half) < EPS
	_check(on_mark, "at the throw each ruck is as far in as his own start takes him: %s, %s (set at %s, %s)" % [
			str(w.men[rucks[0]]["move"].pos), str(w.men[rucks[1]]["move"].pos), str(set_at[0]), str(set_at[1])])
	var known_at := -1
	w.step()
	if rc.result != "":
		known_at = int(w.steps)
	var moved := false
	for i in 36:
		if not i in rucks and w.men[i]["move"].pos != start[i]:
			moved = true
	_check(moved, "after the throw the others are off")
	var n := 0
	while w.ruck_contest != null and n < RUCK_MAX_STEPS:
		w.step()
		n += 1
		if known_at < 0 and rc.result != "":
			known_at = int(w.steps)
	var hits: Array = (w.happenings as Array).filter(func(h): return str(h["kind"]) in ["hitout", "no_hitout"])
	var who := {"home": rucks[0], "away": rucks[1], "loose": -1}
	var want_kind := "no_hitout" if rc.result == "loose" else "hitout"
	var told_at := roundi(float(hits[0]["t"]) / float(w.step_s)) if hits.size() == 1 else -1
	_check(rc.done() and w.ruck_contest == null and hits.size() == 1 and str(hits[0]["kind"]) == want_kind
			and int(hits[0]["i"]) == int(who.get(rc.result, -2)) and told_at == known_at,
			"the hit (%s) is told once, at the step it is known (%d, told %d): %s" % [rc.result, known_at, told_at,
			str(hits)])
	var logged: Array = log.rows().filter(func(r): return str((r as Dictionary).get("e", "")) in ["throwup", "hitout"]).map(
			func(r): return "%s@%.3f:%s" % [str(r["e"]), float(r["t"]), str(int(r["i"])) if (r as Dictionary).has("i") else "-"])
	var want_log := ["throwup@%.3f:-" % lead]
	if want_kind == "hitout":
		want_log.append("hitout@%.3f:%d" % [float(told_at) * float(w.step_s), int(who[rc.result])])
	_check(logged == want_log, "the log has the throw-up and the hit-out (no word for no hit-out): %s" % str(logged))
	var before: Vector2 = w.men[rucks[0]]["move"].pos
	mind.targets[rucks[0]] = before + Vector2(0.0, 30.0)
	var top: float = w.men[rucks[0]]["move"].top
	var free := true
	for k in 40:
		w.step()
		var now: Vector2 = w.men[rucks[0]]["move"].pos
		free = free and (now - before).length() <= top * float(w.step_s) + EPS
		before = now
	_check(w.ok() and free and before.y > start[rucks[0]].y,
			"after the contest the home ruck is his own man again, no faster than his top speed: %s" % str(before))


## "Come down together" (DIR-2026-12-13-RUCKLAND): two right-handers (or two left-handers) go up
## shoulder to shoulder, and from the moment the ball is settled neither goes further past the
## other than level, or than he already was. Until then nothing stops either. Who meets first
## moves on with both men's momentum, so the heavier one carries the lighter back.
func _test_the_rucks_come_down_together() -> void:
	var d = _d()
	if d == null or _cls("BrainRuckContest") == null:
		return
	var wide := 2.0 * float(d.need("ruck_half_width_m"))
	var bad: Array = []
	var apart: Array = []
	var met_level := 0
	var carried := {}
	var dice := RandomNumberGenerator.new()
	dice.seed = RUCK_SEED + 7
	for hand in ["R", "L"]:
		for kilos in [[104.0, 104.0], [125.0, 85.0], [85.0, 125.0]]:
			for s in RUCK_PAIRS:
				var rc = _contest(_ruck(205.0, 75.0, 40.0, kilos[0], hand), _ruck(205.0, 75.0, 40.0, kilos[1], hand),
						dice.randf_range(RUCK_NEAR_M, _circle_back(d)), dice.randf_range(RUCK_NEAR_M, _circle_back(d)))
				rc.throw_up(dice)
				var most := INF
				var was := INF
				var n := 0
				while not rc.done() and n < RUCK_MAX_STEPS:
					var known: bool = rc.result != ""
					rc.step()
					n += 1
					var between: float = rc.place(1).x - rc.place(0).x
					if not known:
						most = minf(0.0, between)
					elif between < most - PLACE_EPS:
						bad.append("%s %d: %.3f m past each other, %.3f at the hit" % [hand, s, -between, -most])
					elif between > was + PLACE_EPS and rc.lift(0) > 0.0 and rc.lift(1) > 0.0:
						bad.append("%s %d: jerked back %.3f m in a step" % [hand, s, between - was])
					if known and rc.lift(0) > 0.0 and rc.lift(1) > 0.0 and absf(between - most) < PLACE_EPS \
							and absf(was - most) < PLACE_EPS:
						met_level += 1
						var way: float = rc.velocity(0).x
						if absf(way - float(rc.velocity(1).x)) > PLACE_EPS:
							bad.append("%s %d: body on body they go %.2f and %.2f m/s" % [hand, s, way, rc.velocity(1).x])
						carried[kilos[0] - kilos[1]] = carried.get(kilos[0] - kilos[1], []) + [way]
					was = between
				apart.append(rc.place(0).distance_to(rc.place(1)))
				if rc.met:
					bad.append("%s %d: shoulder to shoulder is told as chest to chest" % [hand, s])
	apart.sort()
	_check(bad.is_empty() and met_level > 0, "from the hit on they go no further past each other (%d steps body on body): %s" % [
			met_level, str(bad.slice(0, 4))])
	_check(float(apart[0]) >= wide - PLACE_EPS and _median(apart) < wide + 0.1 and float(apart[-1]) < 1.5,
			"they come down together: %.2f m apart in the middle, %.2f to %.2f" % [_median(apart), float(apart[0]), float(apart[-1])])
	var pushed := carried.keys().map(func(k): return [k, _median(carried[k])])
	pushed.sort()
	_check(pushed.size() == 3 and float(pushed[0][1]) < -0.3 and float(pushed[2][1]) > 0.3,
			"the heavier man carries the lighter back ([kilos more, m/s his way]): %s" % str(pushed))


## Neither ruck stands flat-footed where he came down: whatever was thought while he was in the
## air, once the contest lets him go he moves on the first step he has somewhere to go.
func _test_a_ruck_is_off_as_soon_as_he_lands() -> void:
	var d = _d()
	if d == null or _cls("BrainPlayer") == null:
		return
	var seen := 0
	var stood := []
	for s in 12:
		var w = _whole(_world(_players(), RUCK_SEED + s, null, [], WORLD_GROUND, true), "landed rucks")
		if w == null:
			return
		while w.ok() and w.ruck_contest != null and w.steps < RUCK_MAX_STEPS + 240:
			w.step()
		for i in [11, 29]:
			seen += 1
			if float(w.men[i]["move"].carry_left()) != 0.0:
				stood.append("%s, seed %d, %.2f s to wait" % [w.men[i]["slot"], RUCK_SEED + s, w.men[i]["move"].carry_left()])
		for k in 4:
			w.step()
		for i in [11, 29]:
			var mv = w.men[i]["move"]
			# A ruck who has gathered it has his 0.7 s to react with it in his hands.
			if int(w.ball.holder) == i:
				continue
			if (mv.vel as Vector2).length() < 0.2 and (mv.target as Vector2).distance_to(mv.pos) > 1.0:
				stood.append("%s, seed %d, standing %.1f m from where he is going" % [w.men[i]["slot"], RUCK_SEED + s,
						(mv.target as Vector2).distance_to(mv.pos)])
	_check(seen == 24 and stood.is_empty(), "a ruck down from his jump is off at once (%d looked at): %s" % [seen, str(stood)])


## A ball-up needs each ruck's height, weight and Ruck rating (no line gives a
## default): a world whose ruck has none is not built, and says which. (Every
## man's height is his reach, step C2: a ruck with none is refused by name
## before the contest is built.)
func _test_world_ball_up_refuses_by_name() -> void:
	var bw = _cls("BrainWorld")
	var bd = _cls("BrainData")
	var d = _d()
	var g = _ground(WORLD_GROUND)
	if bw == null or d == null or g == null:
		return
	var sides := _sides()
	var minds := _minds(PlanMind.new())
	var cases := [
		["the home ruck with no weight", _with_change(sides[0], "RUCK", func(p): p["weight_kg"] = 0), sides[1],
				"the home ruck has no known weight_kg"],
		["the away ruck with no height", sides[0], _with_change(sides[1], "RUCK", func(p): p.erase("height_cm")),
				"(side -1 RUCK) has no known height_cm"],
		["the home ruck with no Ruck rating", _with_change(sides[0], "RUCK", func(p): (p["attr"] as Dictionary).erase(
				"ruck")), sides[1], "the home ruck has no ruck"],
	]
	var no_tap_rules: Dictionary = (d.rules as Dictionary).duplicate(true)
	(no_tap_rules["body"] as Dictionary).erase("palm_rebound")
	var no_tap = bd.from_parts(no_tap_rules, d.grounds, d.boundaries)
	var no_tap_w = bw.make(no_tap, _cls("BrainGround").named(WORLD_GROUND, no_tap), sides[0], sides[1], WORLD_SEED,
			minds, null, true)
	_check(no_tap_w != null and not no_tap_w.ok() and _said(no_tap_w).contains("tap: no sourced palm_rebound"),
			"no ball-up is played with no sourced palm, and it says why: %s" % (_said(no_tap_w) if no_tap_w != null else "null"))
	for c in cases:
		var w = bw.make(d, g, c[1], c[2], WORLD_SEED, minds, null, true)
		_check(w != null and not w.ok() and (w.men as Array).is_empty() and _said(w).contains(str(c[3])),
				"no ball-up is played with %s, and it says why: %s" % [c[0], _said(w) if w != null else "null"])
	var good = bw.make(d, g, sides[0], sides[1], WORLD_SEED, minds, null, true)
	_check(good.ok() and good.ruck_contest != null, "the same sheets whole play a ball-up: %s" % _said(good))


## Grand final figures are checks, never settings (DIR-2026-12-12-GF, "never as
## a value written into the code"): with every number that cites a grand final
## taken out of the rules, the setup, the run-ins, the hit, the tap and the
## bounce are the same to the last digit, ball-up after ball-up. It sees only
## numbers whose line names the grand final as a source: one written into the
## code, or into a line that does not say so, it cannot see.
func _test_no_grand_final_number_in_play() -> void:
	var bd = _cls("BrainData")
	var bw = _cls("BrainWorld")
	var bg = _cls("BrainGround")
	var d = _d()
	if bd == null or bw == null or bg == null or d == null:
		return
	var rules: Dictionary = (d.rules as Dictionary).duplicate(true)
	var gone: Array = []
	_drop_grand_final_numbers(rules, gone)
	var bare = bd.from_parts(rules, d.grounds, d.boundaries)
	_check(bare.ok() and gone.size() > 20 and gone.has("throw_to_hit_s") and gone.has("ruck_at_throw_m")
			and bare.range_of("ruck_at_throw_m").is_empty(),
			"%d numbers that cite a grand final are taken out: %s" % [gone.size(), str(bare.errors)])
	var sides := _sides()
	var bad: Array = []
	for i in FRAME_SEEDS:
		var ends: Array = []
		for data in [d, bare]:
			var w = bw.make(data, bg.named(WORLD_GROUND, data), sides[0], sides[1], RUCK_SEED + i, _minds(PlanMind.new()),
					null, true)
			if w == null or not w.ok():
				bad.append("seed %d not built: %s" % [RUCK_SEED + i, _said(w) if w != null else "null"])
				break
			for n in FRAME_STEPS:
				w.step()
			ends.append([str((w.happenings as Array).map(func(h): return [h["kind"], h["t"], h["i"]])), _state(w),
					str(w.last_tap)])
		if ends.size() == 2 and ends[0] != ends[1]:
			bad.append("seed %d plays differently" % (RUCK_SEED + i))
	_check(bad.is_empty(), "with no grand final number in the rules, %d ball-ups play out exactly the same: %s" % [
			FRAME_SEEDS, str(bad.slice(0, 4))])


## Take the number (value or range) out of every line in `o` whose sources name
## a grand final (GF21, GF26), leaving its words; their ids (or words) go into
## `gone`.
func _drop_grand_final_numbers(o, gone: Array) -> void:
	if o is Dictionary:
		var src = (o as Dictionary).get("src")
		if src is Array and ((src as Array).has("GF26") or (src as Array).has("GF21")) and (o.has("value") or o.has("range")):
			gone.append(str(o.get("id", o.get("text", ""))))
			o.erase("value")
			o.erase("range")
		for k in o:
			_drop_grand_final_numbers(o[k], gone)
	elif o is Array:
		for v in o:
			_drop_grand_final_numbers(v, gone)


## The world stepped from a frame clock (each frame's time banked,
## a step for each whole step banked) at 60 and at 120 frames a second plays
## every ball-up as stepping it straight does: the same happenings and every
## man and the ball in the same place after 3 s.
func _test_world_ball_up_frame_rate() -> void:
	var bad: Array = []
	for s in FRAME_SEEDS:
		var ends: Array = []
		for fps in [0, 60, 120]:
			var w = _whole(_world(DiceMind.new(), RUCK_SEED + s, null, [], WORLD_GROUND, true), "frame rate")
			if w == null:
				return
			if fps == 0:
				for n in FRAME_STEPS:
					w.step()
			else:
				# The clock in 1/120 s ticks: a 60 fps frame is 2, a 120 fps frame
				# is 1, a 1/40 s step is 3 (whole numbers, so nothing drifts).
				var bank := 0
				var frame: int = 120 / int(fps)
				var tick := roundi(float(w.step_s) * 120.0)
				while int(w.steps) < FRAME_STEPS and w.over == "":
					bank += frame
					while bank >= tick and int(w.steps) < FRAME_STEPS and w.over == "":
						bank -= tick
						w.step()
			ends.append([str((w.happenings as Array).map(func(h): return [h["kind"], h["t"], h["i"]])), _state(w)])
		if ends[1] != ends[0] or ends[2] != ends[0]:
			bad.append(RUCK_SEED + s)
	_check(bad.is_empty(), "at 60 and 120 frames a second every ball-up plays as stepped straight: %s" % str(bad))


## The palm law (BrainTap.hit) against what any hit must obey, not its own
## formula again: along the palm the ball separates (palm_rebound - 1) times as
## fast as they closed; about the point where they touch (on its side, a
## half-width from its middle) the ball's turning is what the push across the
## palm gave it (that push and the push along the palm both act through that
## point, so they turn nothing about it); seen from the palm, the ball leaves
## with no more energy than it came in with. A push across the palm that the
## grip can afford ends with the ball rolling off the palm (where they touch,
## it moves across with the palm); one it cannot afford is palm_friction times
## the push along it. A palm moving away does nothing. A tap aimed where the
## ball already is is refused, with no draw from the dice; a tap or a throw
## with any of its lines missing is refused by name.
func _test_tap_palm_law() -> void:
	var bt = _cls("BrainTap")
	var bd = _cls("BrainData")
	var rc_s = _cls("BrainRuckContest")
	var d = _d()
	if bt == null or bd == null or rc_s == null or d == null:
		return
	var tapper = bt.new(d)
	_check(tapper.ok(), "a tap can be made from the shipped lines: %s" % str(tapper.problems))
	var k_up := float(d.number("palm_rebound"))
	var mu := float(d.number("palm_friction"))
	var m := float(d.number("ball_mass_kg"))
	var r := float(d.number("ball_short_semi_m"))
	var inertia := float(d.number("ball_inertia_kgm2"))
	var tilt := deg_to_rad(40.0)
	var up_n := Vector3(cos(tilt), 0.0, sin(tilt))
	# [what, face, palm velocity, ball velocity, the grip can afford the roll-off]
	var cases := [
		["straight into the palm", up_n, up_n * 2.0, up_n * -1.5, true],
		["falling past a palm pushing flat", Vector3(1.0, 0.0, 0.0), Vector3(3.0, 0.0, 0.0), Vector3(0.0, 0.0, -2.0),
				true],
		["falling fast past a palm barely pushing", Vector3(1.0, 0.0, 0.0), Vector3(0.2, 0.0, 0.0),
				Vector3(0.0, 0.0, -5.0), false],
		["across a tilted palm with his body moving", up_n, up_n * 3.0 + Vector3(-1.2, 0.4, 0.0),
				Vector3(0.3, -0.5, -2.5), true],
	]
	for c in cases:
		var n: Vector3 = c[1]
		var palm: Vector3 = c[2]
		var v_in: Vector3 = c[3]
		var out: Dictionary = tapper.hit(v_in, n, palm)
		var v_out: Vector3 = out["vel"]
		var w: Vector3 = out["spin"]
		var close := (palm - v_in).dot(n)
		var apart := (v_out - palm).dot(n)
		_check(close > 0.0 and absf(apart - (k_up - 1.0) * close) < EPS,
				"%s: they close at %.3f m/s and separate at %.3f, palm_rebound %.2f less one times it" % [c[0], close,
				apart, k_up])
		var c_pt := -n * r
		var turn_left := inertia * w - m * c_pt.cross(v_out - v_in)
		_check(turn_left.length() < EPS, "%s: about where they touch, its turning is the push across's own (%s left over)" % [
				c[0], str(turn_left)])
		var e_in := 0.5 * m * (v_in - palm).length_squared()
		var e_out := 0.5 * m * (v_out - palm).length_squared() + 0.5 * inertia * w.length_squared()
		_check(e_out <= e_in + EPS, "%s: seen from the palm it leaves with %.4f J, came in with %.4f J" % [c[0], e_out,
				e_in])
		var dv := v_out - v_in
		var dv_n := dv.dot(n)
		var dv_t := (dv - n * dv_n).length()
		var slip := (v_out + w.cross(c_pt)) - palm
		slip -= n * slip.dot(n)
		if c[4]:
			_check(dv_t < mu * dv_n and slip.length() < EPS,
					"%s: the grip affords it (%.3f of %.3f m/s), and it rolls off the palm (still slipping %.6f m/s)" % [
					c[0], dv_t, mu * dv_n, slip.length()])
		else:
			_check(absf(dv_t - mu * dv_n) < EPS and slip.length() > 0.1,
					"%s: the grip gives out at palm_friction times the push along (%.3f, %.3f m/s), and it slips off (%.3f m/s)" % [
					c[0], dv_t, mu * dv_n, slip.length()])
	var away: Dictionary = tapper.hit(Vector3(0.0, 0.0, -2.0), Vector3(1.0, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0))
	_check((away["vel"] as Vector3).is_equal_approx(Vector3(0.0, 0.0, -2.0)) and (away["spin"] as Vector3) == Vector3.ZERO,
			"a palm moving away from the ball does nothing to it: %s" % str(away))
	var dice := RandomNumberGenerator.new()
	dice.seed = RUCK_SEED
	var before := dice.state
	var under: Dictionary = tapper.tap(Vector3(1.0, 2.0, 3.5), Vector3(0.0, 0.0, -2.0), Vector3.ZERO, Vector2(1.0, 2.0),
			dice)
	_check(under.is_empty() and dice.state == before,
			"a tap aimed where the ball already is is refused, and draws nothing: %s" % str(under))
	for id in ["gravity_mps2", "palm_rebound", "palm_friction", "tap_arm_max_mps", "tap_arm_cv", "ball_mass_kg",
			"ball_short_semi_m", "ball_inertia_kgm2", "throw_top_ratio", "ruck_jump_running_m", "ruck_jump_standing_m",
			"ruck_leap_share", "ruck_leap_share_ratings", "ruck_leap_sd", "ruck_hand_sd_s", "ruck_clash_s"]:
		var rules: Dictionary = (d.rules as Dictionary).duplicate(true)
		(rules["body"] as Dictionary).erase(id)
		var p8: Array = (rules["phases"]["P8"] as Dictionary)["facts"]
		for f in p8.duplicate():
			if str((f as Dictionary).get("id", "")) == id:
				p8.erase(f)
		var short = bd.from_parts(rules, d.grounds, d.boundaries)
		var said := ""
		if id == "throw_top_ratio" or id.begins_with("ruck_"):
			var rc = rc_s.new(short, float(d.number("move_step_s")), _ruck(205.0, 78.0, 34.0, 100.0),
					_ruck(205.0, 78.0, 34.0, 100.0))
			said = str(rc.problems)
		else:
			said = str(bt.new(short).problems)
		_check(said.contains(id), "with no %s line it is refused by name: %s" % [id, said])


## The tap (step C2; Geelong v Hawthorn on the MCG, TAP_SEEDS ball-ups, nobody
## but the rucks moving): at the step the hit is known the winner's tap has left
## from where the ball was at his touch (its velocity then, his body's then),
## aimed at his level mid (on his own hand's side) where the mid stands, at the
## velocity and turning the palm law gives (BrainTap's notes, worked again here
## from palm_rebound, palm_friction and the ball's lines); the ball is where
## that flight puts it now; his push is never past tap_arm_max_mps; the push he
## planned lands the ball within TAP_AIM_M of his aim, so only his arm's
## variation misses. With no winner the throw flies on as thrown, now anyone's.
## Where the taps come down from the hit is printed beside the grand final's
## tap_lands_m (a check across many ball-ups, DIR-2026-12-12-GF), not tested.
func _test_world_tap_toward_the_level_mid() -> void:
	var bb = _cls("BrainBall")
	var bt = _cls("BrainTap")
	var d = _d()
	if bb == null or bt == null or d == null:
		return
	var tapper = bt.new(d)
	var k_up := float(d.number("palm_rebound"))
	var mu := float(d.number("palm_friction"))
	var arm_max := float(d.number("tap_arm_max_mps"))
	var m := float(d.number("ball_mass_kg"))
	var r := float(d.number("ball_short_semi_m"))
	var inertia := float(d.number("ball_inertia_kgm2"))
	var gf: Array = d.range_of("tap_lands_m")
	var bad := ""
	var won := 0
	var loose := 0
	var out_of_reach := 0
	var worst_aim := 0.0
	var dists: Array = []
	var misses: Array = []
	for s in TAP_SEEDS:
		var w = _whole(_world(PlanMind.new(), RUCK_SEED + s, null, [], WORLD_GROUND, true), "the tap")
		if w == null:
			return
		var rc = w.ruck_contest
		var n := 0
		while rc.result == "" and n < RUCK_MAX_STEPS and w.ok():
			w.step()
			n += 1
		var now := float(rc.now_s())
		if rc.result == "loose":
			loose += 1
			if bad == "" and (int(w.ball.mode) != bb.Mode.FLIGHT or w.ball.pos.distance_to(rc.ball_at(now)) > STEP_EPS
					or not (w.last_tap as Dictionary).is_empty()):
				bad = "seed %d: loose, the ball %s mode %d, as thrown %s" % [RUCK_SEED + s, str(w.ball.pos),
						int(w.ball.mode), str(rc.ball_at(now))]
			continue
		if rc.result == "":
			bad = "seed %d: no hit in %d steps: %s" % [RUCK_SEED + s, n, _said(w)] if bad == "" else bad
			continue
		won += 1
		var k := 0 if rc.result == "home" else 1
		var ruck: int = w.HOME_RUCK if k == 0 else w.AWAY_RUCK
		var mid: int = k * 18 + _slot_index("IL" if str(w.men[ruck]["hand"]) == "L" else "IR")
		var lt: Dictionary = w.last_tap
		if lt.is_empty():
			bad = "seed %d: %s won the hit and no tap was made" % [RUCK_SEED + s, rc.result] if bad == "" else bad
			continue
		var t: float = rc.touch(k)
		var from: Vector3 = rc.ball_at(t)
		var v_in: Vector3 = rc.ball_vel_at(t)
		var body: Vector3 = rc.body_at_touch(k)
		var aim: Vector2 = w.men[mid]["move"].pos
		# The palm law, worked again.
		var nrm: Vector3 = lt["n"]
		var palm: Vector3 = nrm * float(lt["arm"]) + body
		var close := (palm - v_in).dot(nrm)
		var dvn := k_up * maxf(close, 0.0)
		var want_v := v_in + nrm * dvn
		var rel := (palm - v_in) - nrm * close
		var want_spin := Vector3.ZERO
		if rel.length() > 0.0:
			var dvt := minf(rel.length() / (1.0 + m * r * r / inertia), mu * dvn)
			want_v += rel.normalized() * dvt
			want_spin = rel.normalized().cross(nrm) * (dvt * m * r / inertia)
		# The same flight from the touch, in a ball of its own.
		var alone = bb.new(d)
		alone.point(bb.STRAIGHT_UP)
		alone.launch(from, want_v, false, want_spin)
		alone.step(now - t)
		var planned: Vector2 = tapper.lands(from, tapper.hit(v_in, nrm, nrm * float(lt["planned"]) + body)["vel"])
		var aim_off := planned.distance_to(aim)
		if float(lt["planned"]) >= arm_max - EPS:
			out_of_reach += 1
		else:
			worst_aim = maxf(worst_aim, aim_off)
		var lands: Vector2 = tapper.lands(from, want_v)
		dists.append(lands.distance_to(Vector2(from.x, from.y)))
		misses.append(lands.distance_to(aim))
		if bad == "" and (float(lt["t"]) != t or (lt["from"] as Vector3).distance_to(from) > STEP_EPS
				or (lt["in"] as Vector3).distance_to(v_in) > STEP_EPS or (lt["body"] as Vector3).distance_to(body) > STEP_EPS
				or (lt["aim"] as Vector2).distance_to(aim) > PLACE_EPS or absf(nrm.length() - 1.0) > STEP_EPS
				or (lt["vel"] as Vector3).distance_to(want_v) > STEP_EPS or (lt["spin"] as Vector3).distance_to(want_spin) > STEP_EPS
				or float(lt["arm"]) > arm_max + EPS or float(lt["arm"]) < 0.0 or float(lt["planned"]) > arm_max + EPS
				or int(w.ball.mode) != bb.Mode.FLIGHT or w.ball.pos.distance_to(alone.pos) > STEP_EPS
				or w.ball.vel.distance_to(alone.vel) > STEP_EPS or w.ball.axis.distance_to(alone.axis) > STEP_EPS
				or (float(lt["planned"]) < arm_max - EPS and aim_off > TAP_AIM_M)):
			bad = "seed %d: %s's tap %s; touch %.4f s at %s, in %s, body %s, aim %s; palm law %s spin %s; planned lands %s (%.3f m off); ball %s, alone %s" % [
					RUCK_SEED + s, rc.result, str(lt), t, str(from), str(v_in), str(body), str(aim), str(want_v),
					str(want_spin), str(planned), aim_off, str(w.ball.pos), str(alone.pos)]
	dists.sort()
	misses.sort()
	var inside := dists.filter(func(x): return float(x) >= float(gf[0]) and float(x) <= float(gf[1])).size()
	print("  taps (%d ball-ups): %d hit, %d loose, %d past his fastest push; planned landings within %.3f m of the aim" % [
			TAP_SEEDS, won, loose, out_of_reach, worst_aim])
	if not dists.is_empty():
		print("  where they come down from the hit: %.2f m in the middle, %.2f-%.2f m; %d of %d inside the grand final's %s m; off the aim %.2f m in the middle, %.2f m at most" % [
				_median(dists), float(dists[0]), float(dists.back()), inside, dists.size(), str(gf), _median(misses),
				float(misses.back())])
	_check(bad == "" and won > 0, "%d taps each leave as the palm law says, aimed at the winner's level mid with his planned push landing within %.2f m of it, his push never past %.1f m/s; %d loose fly on as thrown: %s" % [
			won, TAP_AIM_M, arm_max, loose, bad])


## Hit to the first man holding the ball, over HOLD_SEEDS ball-ups, with the hitting side's level mid
## sent from the hit to where the ball comes down and every other man holding
## his place (ReadMind: a stand-in for the mids' jobs, step C3). Every tap is
## held within HOLD_WAIT_S; the times are printed beside the grand final's
## hit_to_holder_s (a check across many ball-ups, DIR-2026-12-12-GF), not
## tested.
func _test_world_hit_to_first_holder() -> void:
	var bb = _cls("BrainBall")
	var d = _d()
	if bb == null or d == null:
		return
	var times: Array = []
	var by := {"level mid": 0, "ruck": 0, "other": 0}
	var unheld: Array = []
	var packs := 0
	var bad := ""
	for s in HOLD_SEEDS:
		var mind := ReadMind.new(float(d.number("gravity_mps2")), float(d.number("roll_decel_mps2")),
				[bb.Mode.UP, bb.Mode.FLIGHT, bb.Mode.LOOSE])
		var w = _whole(_world(mind, RUCK_SEED + s, null, [], WORLD_GROUND, true), "the first holder")
		if w == null:
			return
		for k in 2:
			var ruck: int = w.HOME_RUCK if k == 0 else w.AWAY_RUCK
			mind.level[k * 18 + _slot_index("IL" if str(w.men[ruck]["hand"]) == "L" else "IR")] = ruck
		var hit := -1.0
		var limit := RUCK_MAX_STEPS + roundi(HOLD_WAIT_S / float(w.step_s))
		var n := 0
		while int(w.ball.mode) != bb.Mode.HELD and n < limit and w.ok():
			w.step()
			n += 1
			if hit < 0.0:
				for h in w.happenings:
					if str(h["kind"]) == "hitout":
						hit = float(h["t"])
			if hit >= 0.0 and w.now() - hit > HOLD_WAIT_S:
				break
		if not w.ok():
			bad = "seed %d: %s" % [RUCK_SEED + s, _said(w)] if bad == "" else bad
			continue
		if hit < 0.0:
			continue
		if int(w.ball.mode) != bb.Mode.HELD:
			unheld.append(RUCK_SEED + s)
			continue
		packs += int(w.pack_gathers)
		var g: Dictionary = (w.happenings as Array).filter(func(h): return str(h["kind"]) == "gather")[0]
		times.append(float(g["t"]) - hit)
		var who := int(g["i"])
		if mind.level.has(who):
			by["level mid"] += 1
		elif who == w.HOME_RUCK or who == w.AWAY_RUCK:
			by["ruck"] += 1
		else:
			by["other"] += 1
	times.sort()
	var mid_s: float = times[times.size() / 2] if not times.is_empty() else NAN
	var gf: Array = d.range_of("hit_to_holder_s")
	var inside := times.filter(func(x): return float(x) >= float(gf[0]) and float(x) <= float(gf[1])).size()
	print("  hit to first holder (%d taps): %.2f s in the middle, %.2f-%.2f s; %d inside the grand final's %s s; by %s; %d in a pack; not held %s" % [
			times.size(), mid_s, times[0] if not times.is_empty() else NAN, times.back() if not times.is_empty() else NAN,
			inside, str(gf), str(by), packs, str(unheld)])
	_check(bad == "" and unheld.is_empty() and not times.is_empty(),
			"every tap is held within %.0f s of the hit (%d taps): %s %s" % [HOLD_WAIT_S, times.size(), bad, str(unheld)])


## A place that moves (step C3): a man running at it catches it and then goes
## with it at its pace, never stopping dead and never above his own top speed;
## one slower than the place drops behind it; a place that stands still is
## reached as before.
func _test_body_runs_with_a_moving_place() -> void:
	var bm = _cls("BrainMovement")
	var d = _d()
	if bm == null or d == null:
		return
	var dt := 1.0 / 40.0
	var pace := Vector2(5.0, 0.0)
	var mv = bm.new(70.0, d, Vector2.ZERO)
	var place := Vector2(2.0, 1.0)
	mv.set_target(place, pace)
	var slowest := INF
	var fastest := 0.0
	var caught := -1.0
	for n in 400:
		# Re-reckoned every quarter second, as the world's minds do.
		if n % 10 == 0:
			mv.set_target(place, pace)
		mv.step(dt)
		place += pace * dt
		fastest = maxf(fastest, mv.vel.length())
		if caught < 0.0 and mv.pos.distance_to(place) < 0.01:
			caught = float(n) * dt
		elif caught >= 0.0:
			slowest = minf(slowest, mv.vel.length())
	_check(caught >= 0.0 and mv.pos.distance_to(place) < 0.01 and absf(slowest - 5.0) < 0.01 and fastest <= mv.top + EPS,
			"he catches a place moving at 5 m/s (%.2f s) and stays in it without stopping: slowest after %.3f m/s, off it %.3f m, fastest %.2f of %.2f m/s" % [
			caught, slowest, mv.pos.distance_to(place), fastest, mv.top])
	var slow = bm.new(40.0, d, Vector2.ZERO)
	var away := Vector2(1.0, 0.0)
	var quick := Vector2(slow.top + 1.0, 0.0)
	for n in 400:
		slow.set_target(away, quick)
		slow.step(dt)
		away += quick * dt
	_check(slow.pos.distance_to(away) > 5.0 and slow.vel.length() <= slow.top + EPS,
			"a man slower than the place drops behind it: %.1f m after 10 s at %.2f of %.2f m/s" % [
			slow.pos.distance_to(away), slow.vel.length(), slow.top])
	# A place coming at him faster than he can run: he turns with it at no more
	# than his own top speed.
	var met = bm.new(70.0, d, Vector2.ZERO)
	var at_him := Vector2(6.0, 0.0)
	var rush := Vector2(-met.top - 3.0, 0.0)
	var over := 0.0
	var turned := false
	for n in 40:
		met.set_target(at_him, rush)
		met.step(dt)
		at_him += rush * dt
		over = maxf(over, met.vel.length() - met.top)
		turned = turned or met.vel.x < 0.0
	_check(turned and over <= EPS, "a place that runs at him faster than he can go never takes him over his top speed: %.2f m/s over, turned %s" % [
			over, str(turned)])
	var still = bm.new(70.0, d, Vector2.ZERO)
	still.set_target(Vector2(3.0, 0.0))
	for n in 200:
		still.step(dt)
	_check(still.pos == Vector2(3.0, 0.0) and still.vel == Vector2.ZERO, "a place that stands still is reached and stood in: %s at %s" % [
			str(still.pos), str(still.vel)])


## Two men of the same rating the same distance from the same ball in the same
## step: neither side may gain by being listed first (the lower number used to
## take every one).
func _test_dead_heat_favours_nobody() -> void:
	var even := func(p): (p["attr"] as Dictionary)["contested_ball"] = 70
	var two := _sides()
	two = [_with_change(two[0], "C", even), _with_change(two[1], "C", even)]
	var home := 0
	var away := 0
	for s in DEAD_HEATS:
		var w = _whole(_world(PlanMind.new(), WORLD_SEED + s, null, two), "the dead heat")
		if w == null:
			return
		var at := Vector2(0.0, 0.0)
		(w.men[6]["move"]).pos = at + Vector2(-0.5, 0.0)
		(w.men[18 + 6]["move"]).pos = at + Vector2(0.5, 0.0)
		for k in [6, 24]:
			(w.men[k]["move"]).set_target((w.men[k]["move"]).pos)
		w.ball.roll(at, Vector2.ZERO)
		w.step()
		if int(w.ball.holder) == 6:
			home += 1
		elif int(w.ball.holder) == 24:
			away += 1
	_check(home + away == DEAD_HEATS and home >= DEAD_HEAT_BAND[0] and home <= DEAD_HEAT_BAND[1],
			"a dead heat is a coin toss: home took %d and away %d of %d" % [home, away, DEAD_HEATS])


## The same ball at the middle (`up` m off the grass) PACK_BALLS times over, with
## only the men of `there` ([man, place, Contested ball, height in cm or 0 for
## his own]) near it: {won: {man: times}, packs, rolled (balls that used the
## world's dice)}, {} when no world was built.
func _shared(there: Array, up := 0.0) -> Dictionary:
	var rules = _cls("BrainRules")
	var two := _sides()
	var mind := PlanMind.new()
	for t in there:
		var side := 0 if int(t[0]) < 18 else 1
		two[side] = _with_change(two[side], str(rules.SLOT_KEYS[int(t[0]) % 18]), func(p):
			(p["attr"] as Dictionary)["contested_ball"] = t[2]
			if int(t[3]) > 0:
				p["height_cm"] = int(t[3]))
		mind.targets[int(t[0])] = t[1]
	var w = _whole(_world(mind, WORLD_SEED, null, two), "a shared ball")
	if w == null:
		return {}
	var won := {}
	var rolled := 0
	for n in PACK_BALLS:
		for t in there:
			var mv = w.men[int(t[0])]["move"]
			mv.pos = t[1]
			mv.set_velocity(Vector2.ZERO)
			mv.set_target(t[1])
		if up > 0.0:
			w.ball.launch(Vector3(0.0, 0.0, up), Vector3.ZERO, false, Vector3.ZERO)
		else:
			w.ball.roll(Vector2.ZERO, Vector2.ZERO)
		var dice: int = w._dice.state
		w.step()
		if not w.ok():
			_check(false, "a shared ball: %s" % _said(w))
			return {}
		rolled += 1 if int(w._dice.state) != dice else 0
		var who := int(w.ball.holder)
		won[who] = int(won.get(who, 0)) + 1
	return {"won": won, "packs": int(w.pack_gathers), "rolled": rolled}


## Two or three men at the ball in the same step: each man's chance is his
## Contested ball rating's share of theirs, wherever each stands round it,
## whichever side he is on and whoever is listed first (DIR-2026-12-13-PACK,
## "A. Contested ball (Recommended)"; the example he was shown, 72, 69 and 90, is
## here). Four share it the same way as a stand-in (body.json shared_ball).
func _test_a_shared_ball_goes_by_contested_ball() -> void:
	var left := Vector2(-0.5, 0.0)
	var right := Vector2(0.5, 0.0)
	var cases := [
		["the better man at home", [[6, left, 90, 0], [24, right, 60, 0]]],
		["the better man away", [[6, left, 50, 0], [24, right, 75, 0]]],
		["the better man much further off", [[6, Vector2(-0.8, 0.0), 90, 0], [24, Vector2(0.02, 0.0), 60, 0]]],
		["the better man much nearer", [[6, Vector2(-0.02, 0.0), 90, 0], [24, Vector2(0.8, 0.0), 60, 0]]],
		["two of the same side", [[7, left, 40, 0], [8, right, 80, 0]]],
		["the example he was shown: McCluggage, Ashcroft and Serong",
				[[7, left, 72, 0], [8, Vector2(0.0, 0.7), 69, 0], [24, right, 90, 0]]],
		["two away men on one at home",
				[[6, left, 60, 0], [25, Vector2(0.0, 0.7), 90, 0], [26, right, 45, 0]]],
		["the lowest rating in the league on the highest", [[6, left, 13, 0], [24, right, 93, 0]]],
		["four men, the stand-in",
				[[6, left, 40, 0], [8, Vector2(0.0, 0.7), 60, 0], [24, right, 80, 0], [26, Vector2(0.0, -0.7), 20, 0]]],
		["a ball in the air all three can reach",
				[[6, left, 30, 185], [8, Vector2(0.0, 0.7), 60, 185], [24, right, 90, 185]], 1.75],
	]
	for c in cases:
		var got := _shared(c[1], c[2] if (c as Array).size() > 2 else 0.0)
		if got.is_empty():
			return
		var all := 0.0
		for t in c[1]:
			all += float(t[2])
		var bad := ""
		var says: Array = []
		var counted := 0
		for t in c[1]:
			var share := float(t[2]) / all
			var took := int((got["won"] as Dictionary).get(int(t[0]), 0))
			counted += took
			says.append("%d of %d, his share %.0f" % [took, PACK_BALLS, share * PACK_BALLS])
			if absf(took - share * PACK_BALLS) > PACK_SPREADS * sqrt(PACK_BALLS * share * (1.0 - share)):
				bad = "man %d" % int(t[0])
		_check(bad == "" and counted == PACK_BALLS and int(got["packs"]) == PACK_BALLS,
				"%s: %s; %d counted as shared %s" % [c[0], ", ".join(says), int(got["packs"]), bad])


## Only men whose hands can reach it have a share: a better man a few cm short
## of it, or too short for a high ball, gets nothing, and a man there by himself
## takes it however low his rating, with no roll of the dice.
func _test_only_men_who_reach_it_share_it() -> void:
	var d = _d()
	if d == null:
		return
	var arm := float(d.number("gather_reach"))
	var ratio := float(d.number("ruck_standing_reach_ratio"))
	var cases := [
		["a better man 2 cm short of it", [[6, Vector2(-0.5, 0.0), 1, 0], [24, Vector2(arm + 0.02, 0.0), 99, 0]], 0.0],
		["a better man too short for a high ball",
				[[6, Vector2(-0.5, 0.0), 1, 200], [24, Vector2(0.5, 0.0), 99, 170]], ratio * 1.85],
	]
	for c in cases:
		var got := _shared(c[1], c[2])
		if got.is_empty():
			return
		_check(int((got["won"] as Dictionary).get(6, 0)) == PACK_BALLS and int(got["packs"]) == 0 and int(got["rolled"]) == 0,
				"%s gets none of %d: %s, %d shared, %d used the dice" % [c[0], PACK_BALLS, str(got["won"]), int(got["packs"]),
				int(got["rolled"])])


## The men of `there` ([man, place, Pressure, Strength], and for the man with the ball his
## Handballing and Contested ball if they matter) with the ball in
## `holder`'s hands, everyone else where the setup put him and each man heading
## for `to` (man -> place) or standing still. Null when no world was built.
func _tackle_world(holder: int, there: Array, to := {}, log = null):
	var rules = _cls("BrainRules")
	var two := _sides()
	var mind := PlanMind.new()
	for t in there:
		var side := 0 if int(t[0]) < 18 else 1
		two[side] = _with_change(two[side], str(rules.SLOT_KEYS[int(t[0]) % 18]), func(p):
			(p["attr"] as Dictionary)["pressure"] = t[2]
			(p["attr"] as Dictionary)["strength"] = t[3]
			(p["attr"] as Dictionary)["speed"] = 70
			if (t as Array).size() > 4:
				(p["attr"] as Dictionary)["handballing"] = t[4]
				(p["attr"] as Dictionary)["contested_ball"] = t[5])
		mind.targets[int(t[0])] = to.get(int(t[0]), t[1])
	var w = _whole(_world(mind, WORLD_SEED, log, two), "a tackle")
	if w == null:
		return null
	_stand(w, there, to)
	_hand_ball(w, holder)
	return w


func _stand(w, there: Array, to := {}) -> void:
	for t in there:
		var mv = w.men[int(t[0])]["move"]
		mv.pos = t[1]
		mv.set_velocity(Vector2.ZERO)
		mv.set_target(to.get(int(t[0]), t[1]))


func _hand_ball(w, holder: int) -> void:
	var at: Vector2 = w.men[holder]["move"].pos
	w.ball.hold(holder, Vector3(at.x, at.y, HELD_Z))


## Each opponent within a metre of the man with the ball has a go: his Pressure's
## share of his Pressure and the man's Strength, the nearest first, and each
## further man counting half as much as the one before him (DIR-2026-12-13-TACKLE,
## "A: but tune it so its not a constant stoppage fest ... give diminishing
## returns to the second tackler's tackle contribution"; the half is the builder's
## starting figure, not his). The board's example,
## Sparrow 94 and Viney 95 on Daicos 50, is here. The man's own side and anyone
## over a metre off have none.
func _test_a_tackle_goes_by_pressure_against_strength() -> void:
	var d = _d()
	if d == null:
		return
	var next := float(d.number("tackle_next_man_share"))
	var mid := Vector2(3.0, 2.0)
	var up := mid + Vector2(0.0, 0.5)
	var down := mid + Vector2(0.0, -0.67)
	var cases := [   # [what, the holder, [man, place, Pressure, Strength] for him and each other man there]
		["the board's: Sparrow and Viney on Daicos", 24, [[24, mid, 66, 50], [6, up, 94, 63], [7, down, 95, 79]]],
		["Viney by himself on Daicos", 24, [[24, mid, 66, 50], [7, down, 95, 79]]],
		["Daicos by himself on Viney", 7, [[7, mid, 95, 79], [24, down, 66, 50]]],
		["the better tackler second", 6, [[6, mid, 50, 80], [24, up, 20, 50], [25, down, 90, 50]]],
		["the better tackler first, though listed last", 6, [[6, mid, 50, 80], [24, down, 20, 50], [25, up, 90, 50]]],
		["three on him", 24, [[24, mid, 50, 90], [6, up, 60, 50], [7, down, 70, 50], [8, mid + Vector2(0.9, 0.0), 80, 50]]],
		["a team-mate beside him and a man just over a metre off", 24,
				[[24, mid, 50, 60], [25, up, 99, 99], [6, down, 60, 50], [7, mid + Vector2(1.02, 0.0), 99, 50]]],
	]
	for c in cases:
		var holder := int(c[1])
		var there: Array = c[2]
		var w = _tackle_world(holder, there)
		if w == null:
			return
		var strength := float(there[0][3])
		var goes: Array = there.slice(1).filter(func(t): return (int(t[0]) < 18) != (holder < 18) \
				and (t[1] as Vector2).distance_to(mid) <= 1.0)
		goes.sort_custom(func(a, b): return (a[1] as Vector2).distance_to(mid) < (b[1] as Vector2).distance_to(mid))
		var by := {}
		var rolls := 0
		for n in TACKLES:
			_stand(w, there)
			w.ball.roll(Vector2(0.0, 45.0), Vector2.ZERO)
			w.step()
			_stand(w, there)
			_hand_ball(w, holder)
			w.step()
			w._held_from -= w.react_steps   # his 0.7 s is up (its own test is the next one)
			_stand(w, there)
			w.step()
			if not w.ok():
				_check(false, "%s: %s" % [c[0], _said(w)])
				return
			by[int(w.caught_by)] = int(by.get(int(w.caught_by), 0)) + 1
			rolls += (w.gone_at as Array).size()
		var free := 1.0
		var count := 1.0
		var bad := ""
		var says: Array = []
		var most_rolls := 0.0
		for t in goes:
			var share := free * count * float(t[2]) / (float(t[2]) + strength)
			most_rolls += free
			free -= share
			count *= next
			var took := int(by.get(int(t[0]), 0))
			says.append("man %d caught him %d, %.0f expected" % [int(t[0]), took, share * TACKLES])
			if absf(took - share * TACKLES) > PACK_SPREADS * sqrt(TACKLES * share * (1.0 - share)):
				bad += " man %d" % int(t[0])
		for k in by:
			if int(k) >= 0 and not goes.any(func(t): return int(t[0]) == int(k)):
				bad += " man %d had no business there" % int(k)
		if absf(rolls - most_rolls * TACKLES) > PACK_SPREADS * sqrt(TACKLES * maxf(goes.size() - 1, 0) * 0.25) + 0.5:
			bad += " %d goes, %.0f expected" % [rolls, most_rolls * TACKLES]
		_check(bad == "" and not goes.is_empty(), "%s: %s; he got away %d of %d%s" % [c[0], ", ".join(says),
				int(by.get(-1, 0)), TACKLES, bad])


## Hands go on no sooner than 0.7 s after the gather (his reaction,
## DIR-2026-12-11-REACT) however near he stood, at the moment a man arrives when he
## is later, and once only for each man; a new holder is a new tackle.
func _test_a_tackler_reacts_then_has_one_go() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var mid := Vector2(3.0, 2.0)
	var beside := mid + Vector2(0.0, 0.5)
	var never := NEXT_TO_NOTHING
	# A man beside him from the start, and one running in from 6 m.
	var there := [[24, mid, 50, 80], [6, beside, never, 50], [7, mid + Vector2(6.0, 0.0), never, 50]]
	var w = _tackle_world(24, there, {7: mid})
	if w == null:
		return
	var went := {}   # man -> the time after the gather he had his go
	var gap_then := {}
	var start := -1.0
	for n in 160:
		var had: Array = (w.gone_at as Array).duplicate()
		w.step()
		if start < 0.0:
			start = w.now()
		for k in w.gone_at:
			if not had.has(k):
				went[int(k)] = w.now() - start
				gap_then[int(k)] = (w.men[int(k)]["move"]).pos.distance_to(w.men[24]["move"].pos)
	var react := float(d.number("reaction_s"))
	_check(w.ok() and went.size() == 2 and absf(float(went.get(6, 0.0)) - react) < STEP_EPS,
			"the man beside him has his go %.3f s after the gather, the reaction %.1f s: %s" % [float(went.get(6, -1.0)), react,
			_said(w)])
	_check(float(went.get(7, 0.0)) > react and float(gap_then.get(7, 9.0)) <= 1.0 and float(gap_then.get(7, 0.0)) > 0.7,
			"the man running in has his as he gets within a metre: %.3f s, %.2f m off" % [float(went.get(7, -1.0)),
			float(gap_then.get(7, -1.0))])
	var broken: Array = (w.happenings as Array).filter(func(h): return str(h["kind"]) == "broken_tackle")
	_check((w.gone_at as Array).size() == 2 and broken.size() == 2 and int(w.caught_by) == -1,
			"each has one go in 4 s and he breaks both: %s, %d broken" % [str(w.gone_at), broken.size()])
	# He lets it go and gathers it again: another 0.7 s, and another go each.
	w.ball.roll(Vector2(0.0, 45.0), Vector2.ZERO)
	w.step()
	_check((w.gone_at as Array).is_empty() and int(w.caught_by) == -1, "with the ball gone nobody is tackling him")
	_hand_ball(w, 24)
	var again := -1
	for n in 40:
		w.step()
		if again < 0 and not (w.gone_at as Array).is_empty():
			again = n
	_check(again == w.react_steps and (w.gone_at as Array).size() == 2,
			"a ball gathered again is a new tackle, %d steps on: %s" % [again, str(w.gone_at)])
	# It passes straight to another man's hands: the same.
	_hand_ball(w, 25)
	(w.men[25]["move"]).pos = mid + Vector2(0.0, -0.6)
	(w.men[25]["move"]).set_target((w.men[25]["move"]).pos)
	w.step()
	_check((w.gone_at as Array).is_empty(), "a new man with it has not been tackled yet: %s" % str(w.gone_at))


## Caught, he cannot run on: he stays where he was caught while the ball is in
## his hands, 0.7 s, whatever his mind wants, and the log has the tackle by the man who
## caught him; the ball gone, he runs again. A man who breaks it runs on as if nobody had touched him.
func _test_a_caught_man_stays_put() -> void:
	var d = _d()
	if d == null:
		return
	var from := Vector2(-20.0, 5.0)
	var way := Vector2(25.0, 0.0)
	var runs: Array = []
	for case in ["caught", "broken", "nobody near"]:
		var pressure := 50.0 if case == "caught" else NEXT_TO_NOTHING
		var strength := NEXT_TO_NOTHING if case == "caught" else 80.0
		var off := Vector2(0.0, 0.6) if case != "nobody near" else Vector2(0.0, 12.0)
		var log = _log()
		var w = _tackle_world(6, [[6, from, 50, strength, NEXT_TO_NOTHING, NEXT_TO_NOTHING], [24, from + off, pressure, 50]],
				{6: from + way, 24: from + off + way}, log)
		if w == null:
			return
		var at_catch = null
		var moved := 0.0
		var held_for := 0
		for n in 80:
			w.step()
			if w.is_caught(6):
				held_for += 1
				if at_catch == null:
					at_catch = w.men[6]["move"].pos
					_check(int(w.caught_by) == 24 and not w.is_caught(24), "it is the tackler who has him")
				moved = maxf(moved, (w.men[6]["move"]).pos.distance_to(at_catch))
				if held_for == 1 or held_for == w.react_steps:
					_check((w.men[6]["move"]).vel == Vector2.ZERO, "held, he has no pace")
		var tackles: Array = log.rows().filter(func(x): return str(x.get("e", "")) == "tackle")
		runs.append((w.men[6]["move"]).pos)
		if case == "caught":
			_check(w.ok() and at_catch != null and held_for == w.react_steps and not w.is_caught(6)
					and (at_catch as Vector2).x > from.x + 1.0 and moved < 0.05,
					"caught on the run he goes no further, %.3f m in %d steps: %s" % [moved, held_for, _said(w)])
			_check(tackles.size() == 1 and int(tackles[0]["i"]) == 24, "the log has the one tackle, by the man who made it: %s" % str(
					tackles))
			_check((w.men[6]["move"]).pos.x > (at_catch as Vector2).x + 0.5 and w.over == "",
					"the ball gone, he runs again: %s" % str((w.men[6]["move"]).pos))
		else:
			_check(w.ok() and int(w.caught_by) == -1 and at_catch == null and tackles.is_empty()
					and (w.gone_at as Array).size() == (1 if case == "broken" else 0),
					"%s: nobody catches him: %s" % [case, str(w.gone_at)])
	# Another man runs into him once he is caught: shoved, he picks up no pace of his own.
	var w = _tackle_world(6, [[6, from, 50, NEXT_TO_NOTHING], [24, from + Vector2(0.0, 0.6), 50, 50],
			[25, from + Vector2(5.0, 0.0), 50, 50]], {25: from + Vector2(-9.0, 0.0)})
	if w == null:
		return
	var quickest := 0.0
	var shoved := 0.0
	for n in 100:
		w.step()
		if w.is_caught(6):
			quickest = maxf(quickest, (w.men[6]["move"]).vel.length())
			shoved = maxf(shoved, (w.men[6]["move"]).pos.distance_to(from))
	_check(w.ok() and shoved > 0.01 and quickest == 0.0,
			"a caught man run into picks up no pace: %.2f m/s, shoved %.2f m" % [quickest, shoved])
	_check(runs.size() == 3 and (runs[1] as Vector2).distance_to(runs[2]) < 0.05,
			"a man who breaks a tackle runs on as if nobody had touched him: %s" % str(runs))


## Caught, he tries the handball first, his Handballing against the tackler's Pressure;
## if he cannot, his Contested ball against that Pressure hangs on to it (a ball-up) or
## it spills (DIR-2026-12-13-CAUGHT, "A. Handball first (Recommended)"). The board's
## examples are here: Viney 95 on Daicos 73 and 78 (43, 31, 26) and Neale 60 and 90
## (39, 31, 30). With no team-mate near enough for a handball it is hang on or spill.
func _test_a_caught_man_handballs_hangs_on_or_spills() -> void:
	var mid := Vector2(3.0, 2.0)
	var by := mid + Vector2(0.0, 0.6)
	var cases := [   # [what, holder, tackler, Handballing, Contested ball, Pressure, where the team-mate is, the board's words]
		["Viney has Daicos", 24, 7, 73, 78, 95, mid + Vector2(2.0, 0.0), [43, 31, 26]],
		["Viney has Neale", 24, 7, 60, 90, 95, mid + Vector2(2.0, 0.0), [39, 31, 30]],
		["a home man held by an away man", 6, 25, 90, 40, 45, mid + Vector2(-2.0, 0.0), []],
		["nobody to give it to", 24, 7, 73, 78, 95, Vector2.INF, []],
	]
	for c in cases:
		var h := int(c[1])
		var t := int(c[2])
		var there := [[h, mid, 50, 50, c[3], c[4]], [t, by, c[5], 50]]
		var w = _tackle_world(h, there)
		if w == null:
			return
		var mates: Array = range(0 if h < 18 else 18, 18 if h < 18 else 36).filter(func(k): return k != h)
		for k in mates:
			var far := Vector2(-40.0, 20.0) + Vector2(0.0, -2.5) * float(k % 18)
			there.append([k, far if k != mates[0] or c[6] == Vector2.INF else c[6]])
		var got := {}
		for n in TACKLES:
			_caught(w, h, t, there)
			w.over = ""
			w.step()
			var last: Dictionary = (w.happenings as Array).back()
			got[str(last["kind"])] = int(got.get(str(last["kind"]), 0)) + 1
			if not w.ok() or int(last["i"]) != h:
				_check(false, "%s: %s %s" % [c[0], str(last), _said(w)])
				return
			(w.happenings as Array).clear()
			w._heard.fill(0)
		var away: float = float(c[3]) / float(c[3] + c[5]) if c[6] != Vector2.INF else 0.0
		var held := (1.0 - away) * float(c[4]) / float(c[4] + c[5])
		var want := {"handball": away, "ball_up": held, "spill": 1.0 - away - held}
		var ok := got.size() == (3 if away > 0.0 else 2)
		for k in want:
			var p := float(want[k])
			ok = ok and absf(float(got.get(k, 0)) - p * TACKLES) <= PACK_SPREADS * sqrt(TACKLES * p * (1.0 - p)) + 0.5
		_check(ok, "%s, %d times: %s, %s expected" % [c[0], TACKLES, str(got), str(want)])
		if not (c[7] as Array).is_empty():
			var told: Array = c[7]   # whole numbers that add to 100, so one may be a whole one out
			_check(absf(away * 100.0 - told[0]) < 1.0 and absf(want["spill"] * 100.0 - told[1]) < 1.0 and absf(held * 100.0 - told[2]) < 1.0,
					"%s comes to what the director was shown: %s" % [c[0], str(want)])


## Man `h` has the ball and `t` has had him for his 0.7 s, everyone in `there` ([man,
## place, ...]) standing where it says: the next step settles it.
func _caught(w, h: int, t: int, there: Array) -> void:
	_stand(w, there)
	_hand_ball(w, h)
	w._holder = h
	w._held_from = w.steps - w.react_steps
	w._took_at = HELD_Z
	w.gone_at = [t]
	w.caught_by = t
	w._caught_from = w.steps + 1 - w.react_steps


## Wherever his team-mate is and whichever way he runs, a handball comes down to the height
## it left at just where that man is then, at the pace aimed unless only a harder one gets
## there; one that cannot be given is one no time in the air would have made.
func _test_a_handball_meets_a_running_man() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var g := float(d.number("gravity_mps2"))
	var most := float(d.number("handball_most_mps"))
	var from := Vector2(3.0, -2.0)
	var worst := 0.0
	var given := 0
	var bad: Array = []
	for far in [0.5, 2.0, 4.0, 6.0, 8.0, 11.0]:
		for fast in [0.0, 3.0, 6.0, 8.5]:
			for turn in 8:
				for aimed in [0.0, 7.1, 7.7]:
					var off := Vector2(far, 0.0).rotated(0.3)
					var run := Vector2(fast, 0.0).rotated(0.3 + float(turn) * PI / 4.0)
					var out: Vector3 = bb.handball_velocity(from, from + off, run, aimed, most, g)
					var least := INF   # the least pace that meets him, trying every time in the air
					for n in range(1, 2200):
						var t := float(n) * 0.001
						least = minf(least, Vector3(off.x / t + run.x, off.y / t + run.y, g * t * 0.5).length())
					if out == Vector3.ZERO:
						if least <= most:
							bad.append([far, fast, turn, aimed, "not given", least])
						continue
					given += 1
					var t := 2.0 * out.z / g
					worst = maxf(worst, (Vector2(out.x, out.y) * t).distance_to(off + run * t))
					var want := maxf(aimed, least)   # trying every millisecond can miss the very least by a hair
					if out.length() > want + 0.001 or out.length() < want - 0.01 or out.length() > most + 0.001:
						bad.append([far, fast, turn, aimed, out.length(), least])
	_check(bad.is_empty() and given > 300 and worst < 0.001, "%d handballs meet their man, %.5f m off at worst: %s" % [
			given, worst, str(bad.slice(0, 4))])
	var flat: Vector3 = bb.handball_velocity(from, from + Vector2(4.0, 0.0), Vector2.ZERO, 7.4, most, g)
	_check(2.0 * flat.z / g < 0.62, "of the two ways there he takes the quick flat one: %.2f s in the air" % (2.0 * flat.z / g))


## How hard he hits it (DIR-2026-12-13-PACE, "A. Harder the further (Recommended)"): 27 km/h
## to a man up to 5 m off, 35 at 6.5 m, 37 at 10 m, climbing steadily between; on both
## sides, caught or not, and straight to the tackler too, as they all leave his hand here.
func _test_a_handball_is_hit_harder_the_further() -> void:
	var bb = _cls("BrainBall")
	if bb == null:
		return
	# [how far off, the slowest and the quickest it may leave], by hand from the answer.
	var told := [[0.6, 7.1, 7.7], [2.0, 7.1, 7.7], [4.95, 7.1, 7.7], [5.75, 8.45, 8.75], [6.5, 9.8, 9.8],
			[8.25, 10.1, 10.1], [10.0, 10.4, 10.4], [10.9, 10.4, 10.4]]
	for h in [6, 24]:
		var o := 18 if h == 24 else 0
		var mid := Vector2(3.0, 2.0)
		var there := [[h, mid, 50, 50], [o + 7, mid + Vector2(1.0, 0.0), 50, 50]]
		for k in 36:
			if k != h and k != o + 7:
				there.append([k, Vector2(-40.0 if k < 18 else 40.0, 20.0 - 2.5 * (k % 18)), 50, 50])
		var w = _tackle_world(h, there)
		if w == null:
			return
		for c in told:
			var low := INF
			var high := 0.0
			var off := 0.0
			for n in 400:
				_stand(w, there)
				_hand_ball(w, h)
				var at := Vector2(w.ball.pos.x, w.ball.pos.y) + Vector2(float(c[0]), 0.0).rotated(0.1 * float(n))
				(w.men[o + 7]["move"]).pos = at
				if not w._handball_to(h, o + 7):
					off = INF
					break
				low = minf(low, w.ball.vel.length())
				high = maxf(high, w.ball.vel.length())
				off = maxf(off, (Vector2(w.ball.vel.x, w.ball.vel.y) * 2.0 * w.ball.vel.z / w._g).distance_to(at - Vector2(w.ball.pos.x, w.ball.pos.y)))
			var spread := float(c[2]) - float(c[1])
			_check(w.ok() and low >= float(c[1]) - 0.005 and high <= float(c[2]) + 0.005 and off < 0.01
					and high - low >= spread * 0.9 and high - low <= spread + 0.01,
					"%s, a man %.2f m off: it leaves at %.2f to %.2f m/s (%.2f to %.2f told), %.3f m off him" % [
					"home" if h < 18 else "away", c[0], low, high, c[1], c[2], off])


## The handball: 0.7 s after he is caught and no sooner, to the nearest of his own side
## who is not in the ruck contest, as hard as how far off he is asks (handball_pace) or
## as the distance needs, never over 10.4; it meets a man running across in
## stride, and is his even with one of theirs at his elbow who never wins a ball, unless
## it hangs in the air past that man's 0.7 s (8 m off). A man 13 m off is too far.
func _test_his_handball_goes_to_his_nearest_team_mate() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var mid := Vector2(3.0, 2.0)
	var aimed: Array = d.range_of("handball_aimed_mps")
	var most := float(d.number("handball_most_mps"))
	for c in [["beside him", Vector2(0.9, 0.0), Vector2.ZERO], ["4 m off", Vector2(0.0, -4.0), Vector2.ZERO],
			["running across 3 m off", Vector2(3.0, -2.0), Vector2(0.0, 6.0)],
			["running at him", Vector2(9.0, 0.0), Vector2(-6.0, 0.0)],
			["8 m off", Vector2(-8.0, 0.0), Vector2.ZERO], ["13 m off", Vector2(-13.0, 0.0), Vector2.ZERO]]:
		# One of theirs at his mate's elbow, and one in the way.
		var at: Vector2 = mid + c[1]
		var run: Vector2 = c[2]
		var there := [[24, mid, 50, NEXT_TO_NOTHING, 99, 99], [7, mid + Vector2(0.0, 0.6), 50, 50],
				[25, at, 50, 50], [6, at + Vector2(0.3, 0.6), NEXT_TO_NOTHING, 50, 50, NEXT_TO_NOTHING]]
		for k in 18:
			if k != 6 and k != 7:
				there.append([18 + k, Vector2(-40.0, 20.0 - 2.5 * k), 50, 50])
		var w = _tackle_world(24, there, {25: at + run * 10.0, 6: at + Vector2(0.3, 0.6) + run * 10.0})
		if w == null:
			return
		w._pressure[7] = NEXT_TO_NOTHING   # he always gets it away
		_caught(w, 24, 7, there)
		w._caught_from = w.steps
		for k in [25, 6]:
			(w.men[k]["move"]).set_velocity(run)
		var out := -1
		var pace := 0.0
		var flown := 0
		var far: Array = [0.0, 0.0]   # how far off his mate is before and after the step it leaves in
		for n in 120:
			if out < 0:
				far[0] = Vector2(w.ball.pos.x, w.ball.pos.y).distance_to((w.men[25]["move"]).pos)
			w.step()
			if out < 0 and int(w.ball.mode) != bb.Mode.HELD:
				out = n + 1
				pace = w.ball.vel.length()
				far[1] = mid.distance_to((w.men[25]["move"]).pos)
			elif out > 0 and int(w.ball.mode) == bb.Mode.HELD:
				flown = n + 1 - out
				break
		var said: Array = (w.happenings as Array).filter(func(h): return str(h["kind"]) in ["handball", "gather", "ball_up", "spill"]).map(
				func(h): return [h["kind"], h["i"]])
		if c[0] == "13 m off":
			_check(w.ok() and not said.any(func(x): return x[0] == "handball") and out == w.react_steps,
					"nobody within reach of a handball: he cannot give one: %s" % str(said))
			continue
		var slow: bool = flown > w.react_steps
		_check(w.ok() and out == w.react_steps and said.size() >= 2 and said[0] == ["handball", 24]
				and (said[1] == ["gather", 25] or (slow and said[1] == ["gather", 6])) and slow == (c[0] == "8 m off"),
				"%s: it goes 0.7 s after he is caught, and to him: step %d, %s %s" % [c[0], out, str(said), _said(w)])
		var needs := sqrt(float(d.number("gravity_mps2")) * (c[1] as Vector2).length()) if run == Vector2.ZERO else 0.0
		var least := minf(w.handball_pace(far[0], float(aimed[0])), w.handball_pace(far[1], float(aimed[0])))
		var hardest := maxf(w.handball_pace(far[0], float(aimed[1])), w.handball_pace(far[1], float(aimed[1])))
		_check(pace >= maxf(least, needs) - 0.05 and pace <= maxf(hardest, needs) + 0.05 and pace <= most + 0.001,
				"%s: it leaves at %.2f m/s, %.2f s in the air" % [c[0], pace, flown * float(w.step_s)])


## A handball on its way to him is the waiting man's, but one of theirs who can reach it
## too may get a hand in: his Contested ball counts handball_reach_in_share of the
## waiting man's (DIR-2026-12-13-LOOSE, "a: but tune to be closer to real"), each such man
## the same. The tackler, his arms full, and team-mates count for nothing, and nor does a
## man of theirs just out of reach. A spill gives nobody a hand on it for that 0.7 s.
func _test_one_of_theirs_may_get_a_hand_in_on_a_handball() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var share := float(d.number("handball_reach_in_share"))
	var mid := Vector2(3.0, 2.0)
	var mate := mid + Vector2(0.7, 0.0)
	for c in [["one at his elbow", [[6, mate + Vector2(0.0, 0.5), 80]]], ["two", [[6, mate + Vector2(0.0, 0.5), 80], [8, mate + Vector2(0.0, -0.5), 40]]],
			["one just out of reach", [[6, mate + Vector2(1.5, 0.0), 99]]]]:
		var there := [[24, mid, 50, 50, 99, 50], [7, mid + Vector2(-0.6, 0.0), 50, 50, 50, 99], [25, mate, 50, 50, 50, 60],
				[26, mid + Vector2(0.0, 0.75), 50, 50, 50, 99]]
		for o in c[1]:
			there.append([o[0], o[1], 50, 50, 50, o[2]])
		for k in 36:
			if not there.any(func(t): return int(t[0]) == k):
				there.append([k, Vector2(-40.0 if k < 18 else 40.0, 20.0 - 2.5 * (k % 18)), 50, 50])
		var w = _tackle_world(24, there)
		if w == null:
			return
		w._pressure[7] = NEXT_TO_NOTHING
		var won := {}
		for n in TACKLES:
			_caught(w, 24, 7, there)
			w.over = ""
			w.step()
			for q in 8:
				if int(w.ball.mode) != bb.Mode.HELD:
					w.step()
			won[int(w.ball.holder)] = int(won.get(int(w.ball.holder), 0)) + 1
			(w.happenings as Array).clear()
			w._heard.fill(0)
		var sum := 60.0
		var in_reach: Array = (c[1] as Array).filter(func(o): return (o[1] as Vector2).distance_to(mate) < 1.0)
		for o in in_reach:
			sum += share * float(o[2])
		var ok: bool = w.ok()
		var says: Array = []
		for m in [[25, 60.0]] + in_reach.map(func(o): return [o[0], share * float(o[2])]):
			var p := float(m[1]) / sum
			says.append("man %d %d, %.0f expected" % [int(m[0]), int(won.get(int(m[0]), 0)), p * TACKLES])
			ok = ok and absf(float(won.get(int(m[0]), 0)) - p * TACKLES) <= PACK_SPREADS * sqrt(TACKLES * p * (1.0 - p)) + 0.5
		_check(ok and won.size() == in_reach.size() + 1, "%s, %d handballs: %s; %s %s" % [c[0], TACKLES, ", ".join(says), str(won), _said(w)])


## A spill squirts out of his hands away from the tackler, any way but back through him,
## as fast as spill_pace_mps says on top of half the pace of each of them as the tackle landed,
## and nobody gets a hand on it for 0.7 s, however near; then whoever can reach it may.
## Held instead, play is over in that world and no step moves it on.
func _test_a_spill_runs_on_and_nobody_grabs_it_at_once() -> void:
	var bb = _cls("BrainBall")
	if bb == null:
		return
	var from := Vector2(-20.0, 5.0)
	var none := NEXT_TO_NOTHING
	var quick: Array = _d().range_of("spill_pace_mps")
	for ends in ["spill", "ball_up"]:
		# Both run up the ground, he at his own pace and the tackler across at him.
		var there := [[6, from, 50, none, none, none if ends == "spill" else 99], [24, from + Vector2(0.0, 0.9), 50, 50]]
		for k in 3:
			there.append([25 + k, from + Vector2(5.0 + k, -2.0), none, 50])
		var log = _log()
		var w = _tackle_world(6, there, {6: from + Vector2(25.0, 0.0), 24: from + Vector2(25.0, 0.0)}, log)
		if w == null:
			return
		var his := Vector2.ZERO
		var its := Vector2.ZERO
		var both := Vector2.ZERO
		var out := -1.0
		var taken := -1.0
		for n in 160:
			his = (w.men[6]["move"]).vel
			its = (w.men[24]["move"]).vel
			w.step()
			if both == Vector2.ZERO and w.is_caught(6):
				both = w._caught_pace
				_check(both.distance_to((his + its) * 0.5) < 0.5 and both.length() > 1.0,
						"half of each man's pace as it landed: %s, they ran at %s and %s" % [str(both), str(his), str(its)])
				if ends == "ball_up":
					w._pressure[24] = none
				w._handballing[6] = 1e-9
			var kind := str(((w.happenings as Array).back() as Dictionary).get("kind", "")) if not (w.happenings as Array).is_empty() else ""
			if out < 0.0 and kind == ends:
				out = w.now()
				if ends == "spill":
					var squirt := Vector2(w.ball.vel.x, w.ball.vel.y) - both
					var off: Vector2 = (w.men[6]["move"]).pos - (w.men[24]["move"]).pos
					_check(squirt.length() > float(quick[0]) - EPS and squirt.length() < float(quick[1]) + EPS and squirt.dot(off) >= -EPS
							and w.ball.vel.z == 0.0 and w.ball.pos.z > 0.7 and w.ball.pos.z < 1.0,
							"it squirts out from his hip, away from the tackler: %s beside their %s, he is %s off him" % [str(w.ball.vel), str(both), str(off)])
			if out >= 0.0 and kind == "gather" and taken < 0.0:
				taken = w.now()
		_check(w.ok() and out > 0.0, "it ends in a %s: %s" % [ends, _said(w)])
		if ends == "spill":
			_check(taken >= out + 0.7 - STEP_EPS, "nobody has a hand on it for 0.7 s: gathered %.3f s after" % (taken - out))
		else:
			var at: float = w.now()
			_check(str(w.over) == "ball-up" and int(w.ball.mode) == bb.Mode.DEAD and at < out + STEP_EPS and taken < 0.0,
					"held, play is over: %s, the clock stays at %.3f" % [str(w.over), at])
			w.step()
			_check(w.now() == at and w.ok(), "and no step moves it on")
			_check(log.rows().filter(func(x): return str(x.get("e", "")) in ["handball", "gather"]).is_empty(),
					"the log has no disposal in it")


## Once it leaves a tackled man's hands the man who was going at him has that job no
## more (jobs.json press, carrier_disposes): while it is loose he does what his position
## does at a loose ball, and once another of theirs has it the man nearest to that one
## goes. Over TACKLE_SEEDS ball-ups, no man is ever pressing one who does not have it
## for longer than a think.
func _test_the_ball_out_of_a_tackle_changes_their_jobs() -> void:
	var bb = _cls("BrainBall")
	if bb == null or _cls("BrainPlayer") == null:
		return
	var two := _sides()
	var bad: Array = []
	var outs := {}
	var next := 0
	for s in TACKLE_SEEDS:
		var w = _whole(_world(_players(two), RUCK_SEED + s, null, two, WORLD_GROUND, true), "the ball out of a tackle")
		if w == null:
			return
		var stale := 0
		var out := false
		for n in 320:
			w.step()
			if not w.ok() or w.over != "":
				break
			var side := (0 if int(w.ball.holder) < 18 else 1) if int(w.ball.mode) == bb.Mode.HELD else -1
			var late: Array = range(36).filter(func(k): return w.job_of(k) == "press" and (side < 0 or (0 if k < 18 else 1) == side))
			stale = stale + 1 if not late.is_empty() else 0
			if stale > w.think_every:
				bad.append("seed %d at %.2f s: %s still going at nobody" % [RUCK_SEED + s, w.now(), str(late)])
				break
			var last := str(((w.happenings as Array).back() as Dictionary)["kind"]) if not (w.happenings as Array).is_empty() else ""
			out = out or last in ["handball", "spill"]
			if out and side >= 0 and last in ["tackle", "broken_tackle"]:
				next += 1
				out = false
		if not w.ok():
			bad.append("seed %d: %s" % [RUCK_SEED + s, _said(w)])
		for h in w.happenings:
			if str(h["kind"]) in ["tackle", "handball", "spill", "ball_up"]:
				outs[str(h["kind"])] = int(outs.get(str(h["kind"]), 0)) + 1
	print("  out of the tackle (%d ball-ups, up to 8 s): %s; the next man with it gone at %d times" % [TACKLE_SEEDS, str(outs), next])
	_check(bad.is_empty() and outs.size() == 4 and next > 0,
			"nobody goes on chasing a man who has not got it, and the next man with it is gone at: %s" % str(bad.slice(0, 3)))


## Once somebody has the ball, the nearest man of the other side goes at him
## (jobs.json press, "one man pressures the carrier while the rest cover"); over
## TACKLE_SEEDS ball-ups somebody always gets a go at him within 3 s if he stands still
## with it, which the test makes him do. How often he is caught is printed, not tested.
func _test_the_nearest_man_goes_at_the_holder() -> void:
	var bb = _cls("BrainBall")
	if bb == null or _cls("BrainPlayer") == null:
		return
	var two := _sides()
	var bad: Array = []
	var caught := 0
	var goes := {}
	var when: Array = []
	var pressing := {}
	for s in TACKLE_SEEDS:
		var w = _whole(_world(_players(two), RUCK_SEED + s, null, two, WORLD_GROUND, true), "going at him")
		if w == null:
			return
		for n in RUCK_MAX_STEPS + roundi(HOLD_WAIT_S / float(w.step_s)):
			w.step()
			if not w.ok() or int(w.ball.mode) == bb.Mode.HELD:
				break
		var h := int(w.ball.holder)
		if h < 0:
			bad.append("seed %d: not held" % (RUCK_SEED + s))
			continue
		_he_stands(w)
		var t0: float = w.now()
		var first := -1.0
		var got := false
		var most := 0
		for n in 120:
			w.step()
			if int(w.ball.mode) != bb.Mode.HELD or int(w.ball.holder) != h:
				break   # out of his hands: the next holder is another story
			most = maxi(most, (w.gone_at as Array).size())
			got = got or int(w.caught_by) >= 0
			if first < 0.0 and not (w.gone_at as Array).is_empty():
				first = w.now() - t0
			if n == 14:
				var who := range(36).filter(func(k): return w.job_of(k) == "press")
				pressing[who.size()] = int(pressing.get(who.size(), 0)) + 1
				if who.any(func(k): return (int(k) < 18) == (h < 18)):
					bad.append("seed %d: a team-mate goes at him" % (RUCK_SEED + s))
		if not w.ok() or first < 0.0:
			bad.append("seed %d: nobody got to him in 3 s %s" % [RUCK_SEED + s, _said(w)])
			continue
		when.append(first)
		caught += 1 if got else 0
		var g := most
		goes[g] = int(goes.get(g, 0)) + 1
	when.sort()
	print("  the tackle (%d ball-ups, the man with it standing still): first hands on him %.2f s after the gather in the middle, %.2f-%.2f s; caught %d; goes at him %s; men pressing after 0.4 s %s" % [
			when.size(), _median(when), when[0] if not when.is_empty() else NAN, when.back() if not when.is_empty() else NAN,
			caught, str(goes), str(pressing)])
	_check(bad.is_empty() and when.size() == TACKLE_SEEDS and caught > 0 and caught < TACKLE_SEEDS,
			"somebody goes at every man who gathers it, and some break it (%d ball-ups): %s" % [when.size(), str(bad.slice(0, 4))])
	_check(int(pressing.get(1, 0)) > TACKLE_SEEDS / 2, "mostly one man goes at him: %s" % str(pressing))
	# He is suddenly beside another of theirs, who was minding his man, or holding
	# his wing: that one goes.
	var w = _whole(_world(_players(two), RUCK_SEED, null, two, WORLD_GROUND, true), "a new nearest man")
	if w == null:
		return
	for n in RUCK_MAX_STEPS + roundi(HOLD_WAIT_S / float(w.step_s)):
		w.step()
		if not w.ok() or int(w.ball.mode) == bb.Mode.HELD:
			break
	_he_stands(w)
	for n in 20:
		w.step()
	var h := int(w.ball.holder)
	var their := 18 if h < 18 else 0
	var wing := their + _slot_index("WL" if w.job_of(their + _slot_index("WL")) == "wing_hold" else "WR")
	for k in [[their + _slot_index("CB"), "man"], [wing, "wing_hold"]]:
		var before: String = w.job_of(k[0])
		var mv = w.men[h]["move"]
		mv.pos = (w.men[k[0]]["move"]).pos + Vector2(0.0, 2.0)
		mv.set_target(mv.pos)
		for n in 14:
			w.step()
		_check(w.ok() and before == k[1] and w.job_of(k[0]) == "press",
				"the man now nearest goes at him: he had \"%s\", now \"%s\" %s" % [before, w.job_of(k[0]), _said(w)])


## The man with the ball stands still with it from here on, whatever he would have done,
## so what the others do about him can be seen. Gives back his own mind.
func _he_stands(w) -> Variant:
	var h := int(w.ball.holder)
	if h < 0:
		return null
	var his = w._minds[h]
	w._minds[h] = PlanMind.new()
	return his


## A world of the men's own minds with man `h` holding the ball and everyone in `there`
## ([man, place, Speed, Strength], then Vision and Pressure if it matters) standing where it
## says, the rest far from all of them. Nobody presses, so nobody misses an open man,
## unless the test says he does.
func _choice_world(h: int, there: Array):
	var rules = _cls("BrainRules")
	var two := _sides()
	var all: Array = there.duplicate()
	for k in 36:
		if not there.any(func(t): return int(t[0]) == k):
			all.append([k, Vector2(-45.0 if k < 18 else 45.0, 24.0 - 2.5 * float(k % 18)), 70, 50])
	for t in there:
		var side := 0 if int(t[0]) < 18 else 1
		two[side] = _with_change(two[side], str(rules.SLOT_KEYS[int(t[0]) % 18]), func(p):
			(p["attr"] as Dictionary)["speed"] = t[2]
			(p["attr"] as Dictionary)["strength"] = t[3]
			(p["attr"] as Dictionary)["vision"] = t[4] if (t as Array).size() > 4 else 50
			(p["attr"] as Dictionary)["pressure"] = t[5] if (t as Array).size() > 5 else NEXT_TO_NOTHING
			if (t as Array).size() > 6:
				(p["attr"] as Dictionary).merge(t[6], true))
	var w = _whole(_world(_players(two), WORLD_SEED, null, two), "a choice")
	if w == null:
		return null
	_stand(w, all)
	_hand_ball(w, h)
	return w


## What he does with it goes by who is near him, as he weighs it (DIR-2026-12-13-HOLDER: "a fast
## player will use his legs, a powerful player might try to break the tackle or fend off the
## tackler / a player who is neither fast or strong relative to his direct opponent would
## probably try to quickly dispose of it / ... a player wont try to take on the tackler just
## because they can, they will do it if they dont have a better option at that moment"). In the
## same picture, with one usual presser (Pressure 67) on him: running on is worth more to a
## quicker man and to a stronger one; worth less with a second man on him; a team-mate in the
## clear is worth more to handball to ahead of him than behind, and more clear than with a man
## on him. Whatever he does is the option worth most (BrainPlayer.options).
func _test_what_he_does_goes_by_who_is_near_him() -> void:
	var off := Vector2(0.0, 2.0)
	var on := [off, 70, 50, 67]
	for side in [1, -1]:
		var at := Vector2(3.0, 2.0) * float(side)
		var h := 6 if side == 1 else 24
		var o := 24 if side == 1 else 6
		var scene := func(speed: int, strength: int, theirs: Array, mates: Array) -> Dictionary:
			var there := [[h, at, speed, strength]]
			for n in theirs.size():
				there.append([o + n, at + (theirs[n][0] as Vector2) * float(side), theirs[n][1], theirs[n][2], 50, theirs[n][3]])
			for n in mates.size():
				there.append([h + 1 + n, at + (mates[n] as Vector2) * float(side), 70, 50])
			var w = _choice_world(h, there)
			return _weighed(w, h) if w != null else {}
		var quick: Dictionary = scene.call(80, 50, [on], [])
		var slow: Dictionary = scene.call(60, 50, [on], [])
		var strong: Dictionary = scene.call(70, 80, [on], [])
		var weak: Dictionary = scene.call(70, 40, [on], [])
		var two: Dictionary = scene.call(70, 50, [on, [Vector2(-2.9, 0.0), 50, 50, 67]], [])
		var one: Dictionary = scene.call(70, 50, [on], [])
		var ahead: Dictionary = scene.call(70, 50, [on], [Vector2(6.0, -1.0)])
		var behind: Dictionary = scene.call(70, 50, [on], [Vector2(-6.0, -1.0)])
		var marked: Dictionary = scene.call(70, 50, [on, [Vector2(7.5, -1.0), 50, 50, 67]], [Vector2(6.0, -1.0)])
		var all := [quick, slow, strong, weak, two, one, ahead, behind, marked]
		if all.any(func(x): return (x as Dictionary).is_empty()):
			_check(false, "every scene was built")
			return
		var says := "home" if side == 1 else "away"
		_check(float(quick["run>-1"]) > float(slow["run>-1"]), "%s: running on is worth %.3f to the quicker, %.3f to the slower" % [says, quick["run>-1"], slow["run>-1"]])
		_check(float(strong["run>-1"]) > float(weak["run>-1"]), "%s: %.3f to the stronger, %.3f to the weaker" % [says, strong["run>-1"], weak["run>-1"]])
		_check(float(two["run>-1"]) < float(one["run>-1"]), "%s: %.3f with two on him, %.3f with one" % [says, two["run>-1"], one["run>-1"]])
		var mate := "handball>%d" % (h + 1)
		_check(float(ahead.get(mate, -INF)) > float(behind.get(mate, -INF)), "%s: a handball 6 m ahead is worth %.3f, behind %.3f" % [says, ahead.get(mate, -INF), behind.get(mate, -INF)])
		_check(float(ahead.get(mate, -INF)) > float(marked.get(mate, -INF)), "%s: to him clear %.3f, with a man on him %.3f" % [says, ahead.get(mate, -INF), marked.get(mate, -INF)])
		for x in all:
			_check(str((x as Dictionary)["chose"]) == str((x as Dictionary)["best"]), "%s: he does the option worth most: %s, not %s" % [says, x["chose"], x["best"]])


## What man `h` makes of each of his options in `w` as he thinks now, "ball>to" -> worth, with
## "best" the one worth most and "chose" what he did.
func _weighed(w, h: int) -> Dictionary:
	var mind = w._minds[h]
	var view = w.view(h)
	var dice := RandomNumberGenerator.new()
	dice.seed = WORLD_SEED
	var out: Dictionary = mind.think(h, view, w.ground, dice)
	var here: Vector2 = view.pos_of(h)
	var near: int = mind._nearest_of(view, here, mind._theirs_within(view, here, mind._crowd))
	var pressure: float = mind._pressure_of(view, near) if near >= 0 else 0.0
	var got := {}
	var most := -INF
	for o in mind.options(view, w.ground, pressure, mind._blind):
		var key := "%s>%d" % [str(o["ball"]), int(o.get("to", -1))]
		got[key] = maxf(float(got.get(key, -INF)), float(o["worth"]))
		if float(o["worth"]) > most:
			most = float(o["worth"])
			got["best"] = key
	got["chose"] = "%s>%d" % [str(out.get("ball", "")), int(out.get("to", -1))]
	return got


## With one man on him he can miss the open man: by his Vision and that man's Pressure
## (DIR-2026-12-13-MISSED, "B. Vision and who's on him"), as often as the box's table said.
## When he does he weighs only what he saw: never the man he missed. One look each time he
## wins the ball, by the Pressure of the nearest man within 3 m: it stands however often he
## thinks and whoever comes at him next, and the next gather is a new one. With nobody within
## 3 m he never misses.
func _test_he_can_miss_the_open_man() -> void:
	var d = _d()
	var pl = _cls("BrainPlayer")
	if d == null or pl == null:
		return
	var m = pl.new(d, 6, "C", _sides()[0][0]["player"], 24)
	for c in [[87, 5, 7], [82, 6, 9], [70, 9, 12], [61, 12, 17], [56, 14, 19], [44, 20, 28], [32, 29, 41]]:
		var usual: float = m.miss_chance(float(c[0]), 67.0) * 100.0
		var viney: float = m.miss_chance(float(c[0]), 95.0) * 100.0
		_check(absf(usual - float(c[1])) <= 0.5 and absf(viney - float(c[2])) <= 0.5,
				"Vision %d: told %d in 100 and %d with Viney on him, the game has %.1f and %.1f" % [c[0], c[1], c[2], usual, viney])
	_check(m.miss_chance(99.0, 67.0) > 0.0 and m.miss_chance(1.0, 99.0) <= 1.0, "nobody sees everything, and nobody misses more than always")
	var at := Vector2(3.0, 2.0)
	var dice := RandomNumberGenerator.new()
	dice.seed = WORLD_SEED
	for side in [1, -1]:
		var h := 6 if side == 1 else 24
		var o := 24 if side == 1 else 6
		var off := Vector2(0.0, 2.0)
		for c in [["quicker", 80, 40, Vector2(6.0, -1.0), "", 1], ["stronger", 60, 80, Vector2(6.0, -1.0), "", 1],
				["neither, a mate clear behind", 60, 40, Vector2(-6.0, -1.0), "", 1], ["two on him", 80, 80, Vector2(6.0, -1.0), "", 2],
				["nobody within 3 m", 80, 80, Vector2(6.0, -1.0), "", 0]]:
			var there := [[h, at * side, c[1], c[2], 44, 50], [o, (at + (off if int(c[5]) > 0 else off * 2.0)) * side, 70, 50, 50, 95],
					[h + 1, (at + (c[3] as Vector2)) * side, 70, 50]]
			if int(c[5]) == 2:
				there.append([o + 1, (at + Vector2(-2.9, 0.0)) * side, 50, 50, 50, 95])
			else:   # the man who comes next: as quick and as strong as the first
				there.append([o + 2, (at + off * 5.0) * side, 70, 50])
			var w = _choice_world(h, there)
			if w == null:
				return
			var mind = w._minds[h]
			var missed := 0
			var other := {}
			var moved := 0
			# Each look against his own draw: blind exactly when it falls under the chance.
			var wrong := 0
			for n in LOOKS:
				w.happen("gather", h)
				var out: Dictionary = mind.think(h, w.view(h), w.ground, dice)
				w._heard[h] = (w.happenings as Array).size()
				var should: bool = int(c[5]) > 0 and mind._look < mind.miss_chance(44.0, 95.0)
				if mind._blind != should or (int(c[5]) > 0 and not is_equal_approx(float(mind._look_pressure), 95.0)):
					wrong += 1
				if mind._blind:
					missed += 1
					other[str(out["ball"])] = int(other.get(str(out["ball"]), 0)) + 1
					if int(out.get("to", -1)) == h + 1:
						other["to the man he missed"] = int(other.get("to the man he missed", 0)) + 1
				for q in 2:
					# another man of theirs, who presses nobody, takes the first one's place
					if q == 1 and int(c[5]) == 1:
						w.men[o]["move"].pos = (at + off * 5.0) * side
						w.men[o + 2]["move"].pos = (at + off) * side
					var blind: bool = mind._blind
					mind.think(h, w.view(h), w.ground, dice)
					if mind._blind != blind:
						moved += 1
				w.men[o]["move"].pos = (at + (off if int(c[5]) > 0 else off * 2.0)) * side
				if int(c[5]) == 1:
					w.men[o + 2]["move"].pos = (at + off * 5.0) * side
			var p: float = mind.miss_chance(44.0, 95.0) if int(c[5]) > 0 else 0.0
			_check(w.ok() and wrong == 0 and absf(missed - p * LOOKS) <= PACK_SPREADS * sqrt(LOOKS * p * (1.0 - p)) and moved == 0
					and not other.has("to the man he missed"),
					"%s, %s: he misses the open man %d times in %d (%.0f expected), %d against his draw, and then does %s; he changes his mind %d times" % [
							"home" if side == 1 else "away", c[0], missed, LOOKS, p * LOOKS, wrong, str(other), moved])


## Where he kicks it when he sees it (body.json kick_goes, DIR-2026-12-13-KICK, "A. Vision
## picks the contest (Recommended)"): he weighs a kick to each team-mate between 15 m (Law 15.1)
## and as far as he can kick, where that man will be. Of forwards in like places, the one with
## the best edge on his man (Contested marking against One-on-one) is worth most to kick to; a
## man in the clear is worth more than the same man with one of theirs on him; nobody under
## 15 m off or out of his range is a kick he can make. Every case is asked of both sides, the
## away side's the same scene turned half round.
func _test_where_he_kicks_it() -> void:
	var off := Vector2(0.0, 2.0)
	var near := Vector2(0.5, 0.0)   # how far a forward's man stands from him
	var daicos := 52.4   # how far a Kicking of 64 goes
	# [what, his team-mates' [index, place from him, Contested marking, his man's One-on-one (0 for
	# nobody on him)], the kick worth most of those named, those he has no kick to]
	var cases := [
		["the board's: de Goey on Bowey, Elliott on McDonald, Anderson on Lever",
				[[14, Vector2(38.0, 12.0), 44, 40], [13, Vector2(36.0, -14.0), 24, 68], [12, Vector2(35.0, 0.0), 11, 78]], 14, []],
		["the better mark has the better man on him", [[12, Vector2(35.0, 0.0), 80, 90], [13, Vector2(35.0, 9.0), 30, 25]], 13, []],
		["every forward is beaten: the one beaten by least", [[12, Vector2(40.0, 0.0), 20, 60], [15, Vector2(40.0, 9.0), 40, 70]], 15, []],
		["the best edge is a metre out of his range", [[17, Vector2(daicos + 1.0, 0.0), 99, 10], [13, Vector2(30.0, 9.0), 20, 60]], 13, [17]],
		["the best edge is just inside it", [[17, Vector2(daicos - 0.5, 0.0), 99, 10], [13, Vector2(daicos - 0.5, 9.0), 20, 60]], 17, []],
		["the best edge is 14 m off, no mark there", [[12, Vector2(14.0, 0.0), 99, 10], [13, Vector2(30.0, 9.0), 20, 60]], 13, [12]],
		["an open man and the same place with a man on him", [[12, Vector2(35.0, 2.0), 50, 0], [13, Vector2(35.0, -2.0), 50, 50]], 12, []],
		["an open man 15.1 m off", [[7, Vector2(15.1, 0.0), 10, 0]], 7, []],
	]
	for side in [1, -1]:
		var h := 6 if side == 1 else 24
		var ours := 0 if side == 1 else 18
		var theirs := 18 if side == 1 else 0
		var at := Vector2(1.0, 2.0)
		for c in cases:
			var there := [[h, at * side, 50, 50, 82, 50, {"kicking": 64}], [theirs + 6, (at + off) * side, 50, 50], [theirs + 7, (at - off) * side, 50, 50]]
			for n in (c[1] as Array).size():
				var m: Array = c[1][n]
				there.append([ours + int(m[0]), (at + (m[1] as Vector2)) * side, 50, 50, 50, 50, {"contested_marking": m[2]}])
				if int(m[3]) > 0:
					there.append([theirs + 12 + n, (at + (m[1] as Vector2) + near) * side, 50, 50, 50, 50, {"one_on_one": m[3], "contested_marking": 50}])
			# The rest of both sides, far behind him and each with a man beside him.
			for k in 18:
				for t in [ours, theirs]:
					if not there.any(func(e): return int(e[0]) == t + k):
						there.append([t + k, Vector2(-60.0, 20.0 - 2.5 * k + (0.6 if t == ours else 0.0)) * side, 50, 50])
			var w = _choice_world(h, there)
			if w == null:
				return
			var got := _weighed(w, h)
			var best := ""
			for m in c[1]:
				var key := "kick>%d" % (ours + int(m[0]))
				if got.has(key) and (best == "" or float(got[key]) > float(got[best])):
					best = key
			var none: Array = (c[3] as Array).filter(func(k): return got.has("kick>%d" % (ours + int(k))))
			_check(best == "kick>%d" % (ours + int(c[2])) and none.is_empty(),
					"%s, %s: the kick worth most is to %d (%s); no kick to %s: %s" % ["home" if side == 1 else "away", c[0],
							ours + int(c[2]), best, str(none), str(got)])


## Whether he sees it goes by his Vision and the Pressure of the nearest man within 3 m, as
## missing the open man does and on the same one look (DIR-2026-12-13-KICK: Daicos misses it 6
## times in 100 and Crisp 20 with a usual presser on him, 9 and 28 with Viney). If he misses it
## he can only blaze away, straight at goal: a kick to the open man is not among his options.
## With nobody within 3 m he sees it. Seen, he weighs the kick to him with the rest.
func _test_vision_decides_whether_he_sees_where_to_kick_it() -> void:
	var d = _d()
	if d == null:
		return
	var at := Vector2(1.0, 2.0)
	# [what, his Vision, [place from him, Pressure] of each of theirs near him, misses in 100]
	for c in [["Daicos, a usual presser and another", 82, [[Vector2(0.0, 2.0), 67], [Vector2(0.0, -2.8), 95]], 6],
			["Daicos, Viney the nearer, second on the list", 82, [[Vector2(0.0, 2.8), 20], [Vector2(0.0, -2.0), 95]], 9],
			["Crisp, a usual presser", 44, [[Vector2(0.0, 2.0), 67]], 20], ["Crisp, Viney", 44, [[Vector2(0.0, 2.0), 95]], 28],
			["Crisp, nobody within 3 m", 44, [[Vector2(0.0, 3.1), 95]], 0]]:
		for side in [1, -1]:
			var h := 6 if side == 1 else 24
			var ours := 0 if side == 1 else 18
			var theirs := 18 if side == 1 else 0
			var there := [[h, at * side, 50, 50, c[1], 50, {"kicking": 64}], [ours + 10, (at + Vector2(0.0, 26.0)) * side, 50, 50]]
			for n in (c[2] as Array).size():
				there.append([theirs + 6 + n, (at + (c[2][n][0] as Vector2)) * side, 50, 50, 50, c[2][n][1]])
			for k in 18:
				for t in [ours, theirs]:
					if not there.any(func(e): return int(e[0]) == t + k):
						there.append([t + k, Vector2(-60.0, 20.0 - 2.5 * k + (0.6 if t == ours else 0.0)) * side, 50, 50])
			var w = _choice_world(h, there)
			if w == null:
				return
			var mind = w._minds[h]
			var dice := RandomNumberGenerator.new()
			dice.seed = WORLD_SEED
			var straight: Vector2 = at * side + (w.ground.goal_centre(side) - at * side).normalized() * 52.4
			# The Pressure his look goes by: the nearest of theirs within 3 m, none past it.
			var near := -1.0
			var nearest := INF
			for e in c[2]:
				var far: float = (e[0] as Vector2).length()
				if far <= 3.0 and far < nearest:
					nearest = far
					near = float(e[1])
			var told := absf(mind.miss_chance(float(c[1]), near) * 100.0 - float(c[3])) <= 0.5 if near >= 0.0 else int(c[3]) == 0
			var missed := 0
			var odd := 0
			var looks := LOOKS / 2
			for n in looks:
				w.happen("gather", h)
				var out: Dictionary = mind.think(h, w.view(h), w.ground, dice)
				w._heard[h] = (w.happenings as Array).size()
				var blind: bool = mind._blind
				missed += 1 if blind else 0
				if blind != (near >= 0.0 and mind._look < mind.miss_chance(float(c[1]), near)):
					odd += 1   # blind exactly when his own draw falls under the chance
				if blind and str(out["ball"]) == "kick" and (int(out["to"]) != -1 or (out["at"] as Vector2).distance_to(straight) > 1.0e-3):
					odd += 1   # missed, the only kick he sees is the blaze straight at goal
				var again: Dictionary = mind.think(h, w.view(h), w.ground, dice)
				if mind._blind != blind or str(again["ball"]) != str(out["ball"]) or int(again.get("to", -1)) != int(out.get("to", -1)):
					odd += 1   # his one look stands
			var p := float(c[3]) / 100.0
			_check(w.ok() and told and odd == 0 and absf(missed - p * looks) <= PACK_SPREADS * sqrt(looks * p * (1.0 - p)) + 0.005 * looks * signf(p),
					"%s, %s: told %d in 100 (the game's chance %s), he blazes away %d times in %d, %d odd" % ["home" if side == 1 else "away", c[0], c[3],
							"right" if told else "wrong", missed, looks, odd])
	# The same look: a man who missed the open man to handball to does not see where to kick it.
	var w = _choice_world(6, [[6, at, 50, 50, 44, 50], [24, at + Vector2(0.0, 2.0), 60, 60, 50, 95], [10, at + Vector2(0.0, 26.0), 50, 50]])
	if w == null:
		return
	var dice := RandomNumberGenerator.new()
	for look in [0, 1]:
		w._minds[6].think(6, w.view(6), w.ground, dice)
		w._minds[6]._look = 1.0 if look == 0 else 0.0
		var out: Dictionary = w._minds[6].think(6, w.view(6), w.ground, dice)
		_check(w._minds[6]._blind == (look == 1) and not (look == 1 and out["ball"] == "kick" and int(out["to"]) == 10),
				"his look went %d: he does not kick it to the man he missed: %s" % [look, str(out)])


## A kick goes off line by his Kicking and the Pressure of the nearest opponent within 3 m
## (body.json kick_strays, DIR-2026-12-13-STRAY, "A. Yes, Viney makes it worse
## (Recommended)"), as far as the boxes said: how far either side half of a man's 45 m kicks
## land. It is as likely to go to one side as the other, and goes as far as he meant it to.
func _test_a_kick_strays_by_his_kicking_and_who_is_on_him() -> void:
	var d = _d()
	if d == null:
		return
	var mid := Vector2(3.0, 2.0)
	var two := Vector2(0.0, 2.0)
	# [what, his Kicking, [place from him, Pressure] of each of theirs, half within in m]
	for c in [["Daicos, nobody on him", 64, [[Vector2(0.0, 3.1), 95]], 2.4], ["Daicos, a usual presser", 64, [[two, 67]], 4.9],
			["Daicos, Viney", 64, [[two, 95]], 5.9], ["Crisp, nobody on him", 50, [], 2.9], ["Crisp, a usual presser", 50, [[-two, 67]], 5.8],
			["Crisp, Viney, the second on the list nearer", 50, [[two * 1.4, 20], [-two, 95]], 7.0]]:
		for side in [1, -1]:
			var h := 6 if side == 1 else 24
			var o := 24 if side == 1 else 6
			var there := [[h, mid, 50, 50]]
			for n in (c[2] as Array).size():
				there.append([o + n, mid + (c[2][n][0] as Vector2), c[2][n][1], 50])
			for k in 36:
				if not there.any(func(t): return int(t[0]) == k):
					there.append([k, Vector2(-40.0 if k < 18 else 40.0, 20.0 - 2.5 * (k % 18)), 50, 50])
			var w = _tackle_world(h, there)
			if w == null:
				return
			w._kicking[h] = float(c[1])
			w._kicking[o] = 99.0   # another man's Kicking counts for nothing
			w._boot = [30.0, 0.0, 30.0, 1.0]   # a boot that always gets there: quicker to work out, same line
			var at := mid + Vector2(27.0, -36.0) * float(side)   # 45 m off
			w._minds[0].plays[h] = {"ball": "kick", "to": -1, "at": at}
			var lefts := 0
			var inside := 0
			var far := 0
			var odd := 0
			var looks := 1000
			for n in looks:
				_stand(w, there)
				_hand_ball(w, h)
				w._holder = h
				w._held_from = w.steps + 1 - w.react_steps
				w.gone_at = []
				w.caught_by = -1
				w._plan = "kick"
				w._plan_by = h
				w._plan_to = -1
				w._plan_at = at
				w.step()
				var goes: Vector2 = w.kicked.get("goes", Vector2.INF)
				var from: Vector2 = w.kicked.get("from", Vector2.INF)
				var side_m: float = (at - from).normalized().cross(goes - from)   # to the left of the line
				odd += 0 if w.over == "kick" and absf(goes.distance_to(from) - at.distance_to(from)) < 1.0e-3 else 1
				lefts += 1 if side_m > 0.0 else 0
				inside += 1 if absf(side_m) <= float(c[3]) else 0
				far += 1 if absf(side_m) <= 2.0 * float(c[3]) else 0
				w.over = ""
				(w.happenings as Array).clear()
				w._heard.fill(0)
			var room := PACK_SPREADS * 0.5 * sqrt(float(looks))
			# Twice as far out holds 82 in 100 of a normal spread. The told figures are to 0.1 m.
			_check(w.ok() and odd == 0 and absf(lefts - 0.5 * looks) <= room and absf(inside - 0.5 * looks) <= room + 0.015 * looks
					and absf(far - 0.82 * looks) <= room + 0.01 * looks,
					"%s, %s: of %d kicks %d go left, %d land within %.1f m and %d within twice that, %d odd" % [
							"home" if side == 1 else "away", c[0], looks, lefts, inside, c[3], far, odd])


## A shot at goal is worth what it scores (BrainPlayer._shot_worth). He aims at the middle of
## the goal and it goes off line by the world's own spread (kick_strays): between the goal posts
## it is a goal, between a goal post and its behind post a behind, wide of both out on the full,
## their free kick (goal_points, behind_points, out_on_the_full: LAWS26). His spread is the
## world's for every Kicking and presser. Straight in front, a man of Kicking 53
## (kick_stray_rating) with nobody on him kicks from 25, 35 and 45 m about the goals in 100 the
## spread was worked out from (REPO-SET-SHOTS: 85, 71 and 54; one 5.2 degrees for all three, so
## within 3 of each). Nearer, straighter, a better kick and nobody on him are each worth more;
## on the goal line itself it is a goal. With nobody near him 2 m out straight in front, he
## kicks it through at once.
func _test_a_shot_at_goal_is_worth_what_it_scores() -> void:
	var w = _choice_world(6, [[6, Vector2(3.0, 2.0), 70, 50]])
	if w == null:
		return
	var mind = w._minds[6]
	mind._attack = w.ground.goal_centre(1)
	mind._defend = w.ground.goal_centre(-1)
	var goal: Vector2 = mind._attack
	var half := float(mind._post_gap) * 0.5
	var odd := []
	for k in [40.0, 53.0, 64.0, 80.0]:
		for p in [0.0, 67.0, 95.0]:
			var his: float = deg_to_rad(float(mind._stray)) * float(mind._wide(k, p))
			var world: float = deg_to_rad(float(w.kick_stray_deg(k, p)))
			if absf(his - world) > 1.0e-9:
				odd.append([k, p, his, world])
	_check(odd.is_empty(), "his spread is the world's for every Kicking and presser: %s" % str(odd))
	var sd := deg_to_rad(float(mind._stray))
	var shot := func(from: Vector2, kicking: float, pressure: float) -> float:
		return float(mind._shot_worth(from, kicking, pressure))
	var told := [[25.0, 85.0], [35.0, 71.0], [45.0, 54.0]]
	var worths := []
	for c in told:
		var from: Vector2 = goal - Vector2(float(c[0]), 0.0)
		var goals: float = 100.0 * float(mind._between(from, half, sd))
		# the same share summed here from the normal curve itself, a ten-thousandth of a spread at a time
		var edge := atan(half / float(c[0])) / sd
		var summed := 0.0
		var steps := int(ceil(edge * 10000.0))
		for n in steps:
			var z := -edge + (n + 0.5) * 2.0 * edge / steps
			summed += exp(-0.5 * z * z) / sqrt(TAU) * 2.0 * edge / steps
		worths.append(shot.call(from, 53.0, 0.0))
		_check(absf(goals - 100.0 * summed) < 1.0e-3 and absf(goals - float(c[1])) <= 3.0,
				"%d m straight in front, Kicking 53, nobody on him: %.1f goals in 100 (%.1f summed; set shots %d)" % [
						int(c[0]), goals, 100.0 * summed, int(c[1])])
	_check(worths[0] > worths[1] and worths[1] > worths[2],
			"nearer is worth more: %.3f, %.3f and %.3f points from 25, 35 and 45 m" % worths)
	var wide := []
	for deg in [0.0, 30.0, 60.0]:
		wide.append(shot.call(goal + 25.0 * Vector2(-cos(deg_to_rad(deg)), sin(deg_to_rad(deg))), 53.0, 0.0))
	_check(wide[0] > wide[1] and wide[1] > wide[2], "straighter is worth more: %.3f, %.3f and %.3f points 25 m out at 0, 30 and 60 degrees" % wide)
	var from25: Vector2 = goal - Vector2(25.0, 0.0)
	var good: float = shot.call(from25, 80.0, 0.0)
	var pressed: float = shot.call(from25, 53.0, 67.0)
	_check(good > worths[0] and pressed < worths[0],
			"25 m out: Kicking 80 %.3f, Kicking 53 %.3f, with a usual presser on him %.3f" % [good, worths[0], pressed])
	var on_line: float = mind._between(goal, half, sd)
	_check(on_line > 0.999, "on the goal line itself it goes through %.4f of the time" % on_line)
	var dice := RandomNumberGenerator.new()
	dice.seed = WORLD_SEED
	var v = _choice_world(6, [[6, goal - Vector2(2.0, 0.0), 70, 50]])
	if v == null:
		return
	var out: Dictionary = v._minds[6].think(6, v.view(6), v.ground, dice)
	_check(out.get("ball") == "kick" and int(out.get("to", 0)) == -1 and str(out.get("why", "")) == "a shot at goal is worth most",
			"2 m out straight in front, nobody near him: he kicks it through at once: %s" % str(out))


## A kicked ball followed here by its own sum, a millisecond at a time: what the air and
## gravity do to it until it is back down at `height`: [where, how long, how high].
func _kick_by_hand(d, from: Vector3, v: Vector3, height: float) -> Array:
	var g := float(d.number("gravity_mps2"))
	var across := PI * pow(float(d.number("ball_short_semi_m")), 2.0)
	var at := from
	var t := 0.0
	var top := from.z
	while t < 12.0:
		var pull := -0.5 * float(d.number("air_density_kgm3")) * across * float(d.number("kick_drag")) * v.length() / float(d.number("ball_mass_kg"))
		var next := v + (v * pull + Vector3(0.0, 0.0, -g)) * 0.001
		at += (v + next) * 0.0005
		v = next
		t += 0.001
		top = maxf(top, at.z)
		if v.z < 0.0 and at.z <= height:
			return [at, t, top]
	return [Vector3.INF, t, top]


## How a kick flies (body.json kick_flies): the boot's pace on top of his run, the air
## holding it back, as flat as gets there, as hard as it takes when that is not hard enough.
func _test_a_kick_flies_through_the_air() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var g := float(d.number("gravity_mps2"))
	var k: float = bb.kick_air(d)
	var from := Vector3(3.0, -2.0, 1.0)
	var worst := 0.0
	var bad: Array = []
	var flew := 0
	for far in [15.0, 30.0, 45.0, 58.0]:
		for run in [Vector2.ZERO, Vector2(6.0, 0.0), Vector2(0.0, 6.0), Vector2(0.0, -6.0), Vector2(-4.0, 0.0)]:
			for adds in [20.0, 25.0]:
				var off := Vector2(far, 0.0).rotated(2.1)
				var his := (run as Vector2).rotated(2.1)
				var to := Vector2(from.x, from.y) + off
				var out: Vector3 = bb.kick_velocity(from, to, his, adds, k, g)
				var there := _kick_by_hand(d, from, out, from.z)
				worst = maxf(worst, Vector2(there[0].x, there[0].y).distance_to(to))
				var boot := out - Vector3(his.x, his.y, 0.0)
				flew += 1
				var up := atan2(boot.z, Vector2(boot.x, boot.y).length())
				# Three degrees either way with the same boot along the same line: flatter always
				# falls short, and when he had to kick it harder than usual, higher does as well.
				var line := off.normalized()
				var his_along := his.dot(line)
				var boot_along := Vector2(out.x, out.y).dot(line) - his_along
				var gets := []
				for turn in [-0.05, 0.05]:
					var turned := Vector2(boot_along, boot.z).rotated(turn)
					var flat := line * (his_along + turned.x)
					var t := _kick_by_hand(d, from, Vector3(flat.x, flat.y, turned.y), from.z)
					gets.append((Vector2(t[0].x, t[0].y) - Vector2(from.x, from.y)).length())
				var harder := boot.length() > float(adds) + 0.001
				if boot.length() < float(adds) - 0.001 or gets[0] > far - 0.001 or (harder and gets[1] > far - 0.001) \
						or (not harder and gets[1] < far):
					bad.append([far, run, adds, boot.length(), rad_to_deg(up), gets])
	_check(bad.is_empty() and flew == 40 and worst < 0.05, "%d kicks come down where he meant, %.4f m off at worst, as flat and no harder than it takes: %s" % [
			flew, worst, str(bad.slice(0, 4))])
	for nowhere in [Vector2(from.x, from.y), Vector2.INF, Vector2(NAN, 0.0)]:
		_check(bb.kick_velocity(from, nowhere, Vector2.ZERO, 22.0, k, g) == Vector3.ZERO, "to %s is no kick" % str(nowhere))
	# The ball follows the same path whatever the step, meets the grass where landing() says,
	# and bounces; only a kick is held back.
	var out: Vector3 = bb.kick_velocity(from, Vector2(48.0, -2.0), Vector2.ZERO, 25.0, k, g)
	var grass := _kick_by_hand(d, from, out, 0.0)
	for step in [0.025, 0.1, 0.7]:
		var ball = bb.new(d)
		ball.launch_kick(from, out, k)
		var told: Dictionary = ball.landing(from, out, k)
		_check((told["at"] as Vector3).distance_to(Vector3(grass[0].x, grass[0].y, 0.0)) < 0.05 and absf(float(told["t"]) - float(grass[1])) < 0.005,
				"a kick is told down at %s after %.3f s, it is %s after %.3f" % [str(told["at"]), told["t"], str(grass[0]), grass[1]])
		var t := 0.0
		while t + float(step) < float(told["t"]):
			ball.step(step)
			t += float(step)
		_check(ball.landings == 0 and ball.mode == bb.Mode.FLIGHT, "still up after %.3f s in steps of %.3f" % [t, step])
		ball.step(float(told["t"]) - t + 1.0e-4)
		_check(ball.landings == 1 and ball.has_bounced and ball.pos.distance_to(told["at"]) < 0.02 and ball.vel.z > 0.0,
				"and bounces there in steps of %.3f: %s" % [step, str(ball.pos)])
	# What's left of a step once it's down goes into the bounce: one long step over the
	# landing ends where the same time in two does.
	var ends := []
	var falls := float((bb.new(d)).landing(from, out, k)["t"])
	for steps in [[falls + 0.3], [falls + 1.0e-4, 0.3 - 1.0e-4]]:
		var ball = bb.new(d)
		ball.launch_kick(from, out, k)
		for step in steps:
			ball.step(step)
		ends.append(ball.pos)
	_check((ends[0] as Vector3).distance_to(ends[1]) < 0.02 and ends[0].z > 0.5,
			"0.3 s after it lands: %s in one step, %s in two" % [str(ends[0]), str(ends[1])])
	var ball = bb.new(d)
	for what in ["launch", "hold", "roll", "set_dead"]:
		ball.launch_kick(from, out, k)
		match what:
			"launch": ball.launch(from, out)
			"hold": ball.hold(3, from)
			"roll": ball.roll(Vector2.ZERO, Vector2(3.0, 0.0))
			_: ball.set_dead(from)
		_check(ball.air == 0.0, "the air holds back nothing but a kick: %s" % what)
	# As real kicks look: 45 m from a standstill is up about 3 s (the 2021 grand final's
	# 45-50 m kicks; a check, not a setting), and a man on the run kicks it flatter and quicker.
	var still := _kick_by_hand(d, from, bb.kick_velocity(from, Vector2(48.0, -2.0), Vector2.ZERO, 24.3, k, g), from.z)
	var ran := _kick_by_hand(d, from, bb.kick_velocity(from, Vector2(48.0, -2.0), Vector2(6.0, 0.0), 24.3, k, g), from.z)
	_check(still[1] > 2.7 and still[1] < 3.4 and ran[1] < still[1] - 0.4 and ran[2] < still[2] - 3.0,
			"45 m takes %.2f s and gets %.1f m up from a standstill, %.2f and %.1f on the run" % [still[1], still[2], ran[1], ran[2]])


## In the world the ball leaves his boot for where the kick goes, stray and all, with his
## run in it, and comes down there.
func _test_the_ball_he_kicks_comes_down_where_it_goes() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	for side in [1, -1]:
		var h := 6 if side == 1 else 24
		var mid := Vector2(3.0, 2.0)
		var there := [[h, mid, 50, 50]]
		for k in 36:
			if k != h:
				there.append([k, Vector2(-40.0 if k < 18 else 40.0, 20.0 - 2.5 * (k % 18)), 50, 50])
		var w = _tackle_world(h, there)
		if w == null:
			return
		for far in [20.0, 30.0, 40.0, 50.0]:
			var run := Vector2(5.0, 2.0) * float(side)
			var at: Vector2 = mid + Vector2(far, 0.0) * float(side)
			_stand(w, there)
			_hand_ball(w, h)
			w.over = ""
			w._holder = h
			w._held_from = w.steps + 1 - w.react_steps
			w.gone_at = []
			w.caught_by = -1
			w._plan = "kick"
			w._plan_by = h
			w._plan_to = -1
			w._plan_at = at
			w._minds[0].plays[h] = {"ball": "kick", "to": -1, "at": at}
			w._first[h] = w.steps + 1   # he has made up his mind: no thinking on the way
			w.men[h]["move"].set_velocity(run)
			w.men[h]["move"].set_target(mid + run * 20.0)
			w.step()
			var kicked: Dictionary = w.kicked
			var his: Vector2 = w.men[h]["move"].vel
			_check(w.ok() and w.over == "kick" and w.ball.mode == bb.Mode.FLIGHT and w.ball.holder == -1 and w.ball.air > 0.0,
					"the ball is off his boot: %s" % str(w.problems))
			var adds := 22.1 + 2.9 * (at.distance_to(kicked["from"]) - 30.0) / 20.0
			var boot: float = (w.ball.vel - Vector3(his.x, his.y, 0.0)).length()
			_check(absf(boot - adds) < 0.01 or (far > 35.0 and boot > adds), "%.0f m off the boot adds %.2f m/s, %.2f here" % [far, boot, adds])
			var down := _kick_by_hand(d, w.ball.pos, w.ball.vel, w.ball.pos.z)
			_check(his.length() > 3.0 and Vector2(down[0].x, down[0].y).distance_to(kicked["goes"]) < 0.05,
					"running %s it comes down at %s, meant for %s" % [str(his), str(down[0]), str(kicked["goes"])])
		_stand(w, there)
		_hand_ball(w, h)
		w.over = ""
		w._holder = h
		w._held_from = w.steps + 1 - w.react_steps
		w._first[h] = w.steps + 1
		w._plan = "kick"
		w._plan_by = h
		w._plan_at = Vector2.INF
		w.step()
		_check(not w.ok() and w.over == "" and w.ball.mode == load(DIR + "BrainBall.gd").Mode.HELD and str(w.problems).contains("no real place"), "a kick to nowhere stops the world by name: %s" % str(w.problems))


## A man nobody has caught can handball it straight to the nearest of theirs within 3 m of
## him, by his Handballing and that man's Pressure (DIR-2026-12-13-ASTRAY, "A. Handballing +
## who's on him (Recommended)"), as often as the box said; that man has it, whoever else is
## there. With nobody that near, or the man he names out of reach, it never does.
func _test_a_handball_can_go_straight_to_the_tackler() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null:
		return
	var mid := Vector2(3.0, 2.0)
	for c in [["Daicos, Viney 2 m off", 73, 95, [Vector2(0.0, 2.0)], 0, 6], ["Dangerfield, Viney 2.9 m off", 26, 95, [Vector2(0.0, 2.9)], 0, 10],
			["Daicos, a usual presser", 73, 67, [Vector2(0.0, 2.0)], 0, 4], ["Dangerfield, a usual presser", 26, 67, [Vector2(0.0, 2.0)], 0, 7],
			["two of theirs, the second on the list nearer", 26, 95, [Vector2(0.0, 2.8), Vector2(-1.6, 0.0)], 1, 10],
			["nobody within 3 m", 26, 95, [Vector2(0.0, 3.1)], -1, 0]]:
		for side in [-1, 1]:
			var h := 24 if side == -1 else 6
			var o := 6 if side == -1 else 24
			var there := [[h, mid, 50, 99, c[1], 50], [h + 1, mid + Vector2(4.0, 0.0), 50, 50],
					[h + 2, mid + (c[3][maxi(c[4], 0)] as Vector2) * 1.2, 50, 50, 50, 99]]   # a mate at that man's elbow
			for n in (c[3] as Array).size():
				there.append([o + n, mid + (c[3][n] as Vector2), c[2], 50, 99, 50])   # a fine handballer himself
			for k in 36:
				if not there.any(func(t): return int(t[0]) == k):
					there.append([k, Vector2(-40.0 if k < 18 else 40.0, 20.0 - 2.5 * (k % 18)), 50, 50])
			var w = _tackle_world(h, there)
			if w == null:
				return
			w._minds[0].plays[h] = {"ball": "handball", "to": h + 1}
			var p: float = w.astray_chance(float(c[1]), float(c[2])) if int(c[4]) >= 0 else 0.0
			_check(absf(p * 100.0 - float(c[5])) <= 0.5, "%s: told %d in 100, the game has %.1f" % [c[0], c[5], p * 100.0])
			if c[0].ends_with("usual presser"):
				continue
			var won := {}
			var stale := 0
			for n in STRAYS:
				_stand(w, there)
				_hand_ball(w, h)
				w._holder = h
				w._held_from = w.steps + 1 - w.react_steps
				w._took_at = HELD_Z
				w.gone_at = range(36)   # every tackler has had his go
				w.caught_by = -1
				w._plan = "handball"
				w._plan_by = h
				w._plan_to = h + 1
				w.step()
				for q in 40:
					if int(w.ball.mode) == bb.Mode.HELD or not w.ok():
						break
					w.step()
				won[int(w.ball.holder)] = int(won.get(int(w.ball.holder), 0)) + 1
				stale += 1 if w._astray else 0   # the next man's own handball is open to a hand in again
				(w.happenings as Array).clear()
				w._heard.fill(0)
			var to := o + maxi(c[4], 0)
			var got := int(won.get(to, 0))
			_check(w.ok() and stale == 0 and got + int(won.get(h + 1, 0)) == STRAYS and absf(got - p * STRAYS) <= PACK_SPREADS * sqrt(STRAYS * p * (1.0 - p)),
					"%s, %s: %d of %d go straight to him, %.0f expected: %s %s" % ["home" if side == 1 else "away", c[0], got, STRAYS,
							p * STRAYS, str(won), _said(w)])


## When a tackler is due his go as the man is due to kick or handball it, the man gets it
## away first by his Contested ball's share of his Contested ball and the tackler's Pressure
## (DIR-2026-12-13-FIRST, "A. Contested ball v Pressure (Recommended)"), and so is caught as
## often as the box's table said. With two there the nearest counts. It is the same however
## long he has held it. A man who runs, or has nobody he can handball it to, always has
## to beat the tackle, and with nobody within a metre he always gets it away.
func _test_who_gets_there_first() -> void:
	var d = _d()
	if d == null:
		return
	var mid := Vector2(3.0, 2.0)
	var by := mid + Vector2(0.0, 0.7)
	var kick := {"ball": "kick", "at": Vector2(40.0, 0.0)}
	# [what, his Contested ball and Strength, [place, Pressure] of each of theirs, what he
	# means to do, steps he has held it past his 0.7 s, first in 100, caught in 100]
	for c in [["Daicos, Viney on him, kicks", 78, 50, [[by, 95]], kick, 0, 45, 36],
			["Daicos, Viney on him, handballs", 78, 50, [[by, 95]], {"ball": "handball", "to": 1}, 0, 45, 36],
			["Sidebottom, Viney on him", 39, 57, [[by, 95]], kick, 0, 29, 44], ["Neale, a usual presser", 90, 94, [[by, 67]], kick, 0, 57, 18],
			["Dangerfield, who has held it 1 s longer, Viney on him", 52, 69, [[by, 95]], kick, 40, 35, 37],
			["two there, the second on the list nearer", 78, 50, [[mid + Vector2(0.0, 0.9), 20], [mid - Vector2(0.0, 0.6), 95]], kick, 0, 45, -1],
			["he runs", 78, 50, [[by, 95]], {"ball": "run"}, 0, 0, 66],
			["nobody he can handball it to", 78, 50, [[by, 95]], {"ball": "handball", "to": 2}, 0, 0, 66],
			["Viney 1.1 m off", 78, 50, [[mid + Vector2(0.0, 1.1), 95]], kick, 0, 100, 0]]:
		for side in [1, -1]:
			var h := 6 if side == 1 else 24
			var o := 24 if side == 1 else 6
			var there := [[h, mid, 50, c[2], 50, c[1]], [h + 1, mid + Vector2(4.0, 0.0), 50, 50]]
			for n in (c[3] as Array).size():
				there.append([o + n, c[3][n][0], c[3][n][1], 50])
			for k in 36:
				if not there.any(func(t): return int(t[0]) == k):
					there.append([k, Vector2(-40.0 if k < 18 else 40.0, 20.0 - 2.5 * (k % 18)), 50, 50])
			var w = _tackle_world(h, there)
			if w == null:
				return
			w._minds[0].plays[h] = {"ball": c[4]["ball"], "to": h + int((c[4] as Dictionary).get("to", -1 - h)), "at": mid * 9.0}   # should he think again
			var first := 0
			var caught := 0
			var tangled := 0
			for n in TACKLES:
				_stand(w, there)
				_hand_ball(w, h)
				w._holder = h
				w._held_from = w.steps + 1 - w.react_steps - int(c[5])
				w._took_at = HELD_Z
				w.gone_at = []
				w.caught_by = -1
				w._plan = str((c[4] as Dictionary)["ball"])
				w._plan_by = h
				w._plan_to = h + int((c[4] as Dictionary).get("to", 0))
				w._plan_at = mid * 9.0
				var seen: int = (w.happenings as Array).size()
				w.step()
				var kinds: Array = (w.happenings as Array).slice(seen).map(func(e): return str(e["kind"]))
				var away: bool = kinds.has("kick") or kinds.has("handball")
				var gone: bool = kinds.has("tackle") or kinds.has("broken_tackle")
				first += 1 if away and not gone else 0
				caught += 1 if kinds.has("tackle") else 0
				tangled += 1 if (kinds.has("tackle") and away) or kinds.find("broken_tackle") > maxi(kinds.find("kick"), kinds.find("handball")) and away else 0
				w.over = ""
				w._meant_for = -1
				(w.happenings as Array).clear()
				w._heard.fill(0)
			var says := "%s, %s:" % ["home" if side == 1 else "away", c[0]]
			for q in [["gets it away first", first, c[6]], ["is caught", caught, c[7]]]:
				if int(q[2]) < 0:
					continue
				var p := float(q[2]) / 100.0
				# the box's figures are whole numbers: half of one either way, and the luck
				_check(absf(float(q[1]) - p * TACKLES) <= (0.005 * TACKLES if p > 0.0 and p < 1.0 else 0.0) + PACK_SPREADS * sqrt(TACKLES * p * (1.0 - p)),
						"%s he %s %d times in %d, told %d in 100" % [says, q[0], q[1], TACKLES, q[2]])
			_check(w.ok() and tangled == 0, "%s %d times he is tackled after it has gone, or gets it away caught %s" % [says, tangled, _said(w)])


## He runs with it while running on is worth more to his side than anything else he can do
## with it, and no longer (DIR-2026-12-13-HOLDER: "a player wont try to take on the tackler just
## because they can, they will do it if they dont have a better option at that moment"). What
## he does is always the option worth most, as he weighs them (BrainPlayer.options). With
## nobody near and open ground ahead he runs, and never stands still with it. A second man
## getting to him makes running on worth less; a team-mate in the clear 6 m ahead of him is
## worth more to handball to than the same man 6 m behind; and either way he gives it off.
func _test_he_runs_while_it_is_worth_most() -> void:
	var at := Vector2(3.0, 2.0)
	var dice := RandomNumberGenerator.new()
	dice.seed = WORLD_SEED
	var w = _choice_world(6, [[6, at, 90, 50]])
	if w == null:
		return
	var first: Dictionary = w._minds[6].think(6, w.view(6), w.ground, dice)
	_check(first["ball"] == "run" and (first["target"] as Vector2).distance_to(at) > 1.0,
			"nobody near: he runs on, away from where he is: %s" % str(first))
	# a usual presser on him (Pressure 67), and a second like him
	var him := [24, at + Vector2(0.0, 2.0), 70, 50, 50, 67]
	var behind := [7, at + Vector2(-6.0, -1.0), 70, 50]
	var ahead := [7, at + Vector2(6.0, -1.0), 70, 50]
	var second := [25, at + Vector2(0.0, -2.5), 70, 50, 50, 67]
	var far := [25, Vector2(30.0, 20.0), 70, 50]
	var worth := func(v, ball: String, to: int) -> float:
		var best := -INF
		for o in v._minds[6].options(v.view(6), v.ground, 67.0, false):
			if str(o["ball"]) == ball and int(o.get("to", -1)) == to:
				best = maxf(best, float(o["worth"]))
		return best
	var v1 = _choice_world(6, [[6, at, 90, 50], him, behind, far])
	var v2 = _choice_world(6, [[6, at, 90, 50], him, behind, second])
	var v3 = _choice_world(6, [[6, at, 90, 50], him, ahead, far])
	if v1 == null or v2 == null or v3 == null:
		return
	var run1: float = worth.call(v1, "run", -1)
	var run2: float = worth.call(v2, "run", -1)
	_check(run2 < run1, "a second man at him: running on is worth %.3f, %.3f with one" % [run2, run1])
	var back: float = worth.call(v1, "handball", 7)
	var fore: float = worth.call(v3, "handball", 7)
	_check(fore > back, "a handball 6 m ahead is worth %.3f, 6 m behind %.3f" % [fore, back])
	for c in [["a second man gets to him", v2], ["a team-mate gets clear ahead of him", v3]]:
		var v = c[1]
		var out: Dictionary = v._minds[6].think(6, v.view(6), v.ground, dice)
		var most := -INF
		var pick := {}
		for o in v._minds[6].options(v.view(6), v.ground, 67.0, false):
			if float(o["worth"]) > most:
				most = float(o["worth"])
				pick = o
		_check(out["ball"] == "handball" and int(out["to"]) == 7 and str(pick["ball"]) == "handball",
				"%s: he gives it off to him, the option worth most: %s" % [c[0], str(out)])


## A handball is the man's it is meant for. For a reaction after it leaves the hands the world
## lets nobody else of his side take it (BrainWorld._take), and every man sees whom it is for:
## the man who let it go and the rest of his side hold off, the man it is meant for is the first
## of his side to it and goes to meet it, and one of theirs may only take it with him there.
## Once that moment has passed whoever gets there first may. A spill is nobody's in that moment.
func _test_a_handball_is_the_mans_it_is_meant_for() -> void:
	var at := Vector2(3.0, 2.0)
	var w = _choice_world(6, [[6, at, 70, 50], [7, at + Vector2(6.0, 0.0), 70, 50], [8, at + Vector2(1.0, 1.0), 70, 50],
			[24, at + Vector2(0.0, 2.0), 70, 50, 50, 67]])
	if w == null:
		return
	_check(w._handball_to(6, 7), "the handball leaves his hands")
	var v = w.view(7)
	var mind = w._minds[7]
	var off: Array = [mind._held_off(v, 6), mind._held_off(v, 7), mind._held_off(v, 8), mind._held_off(v, 24)]
	var left: float = v.ball_out_t + float(mind._react) - v.t
	_check(v.ball_meant_for == 7 and left > 0.0 and off[0] == left and off[1] == 0.0 and off[2] == left
			and off[3] <= left and off[3] == minf(float(mind._gets_to(v, 7)["t"]), left),
			"just out of his hands: the man who let it go waits %.2f s, the man it is for 0, the man beside him %.2f s, theirs %.2f s (%.2f left)" % [
					off[0], off[2], off[3], left])
	_check(mind._gets_there_first(v, 1) == 7, "the man it is meant for is the first of his side to it: %d" % mind._gets_there_first(v, 1))
	var dice := RandomNumberGenerator.new()
	dice.seed = WORLD_SEED
	for k in [6, 7, 8]:   # as after the throw and the hit, with the man who let it go having had it
		w._minds[k]._thrown = true
		w._minds[k]._hit = true
		w._minds[k]._had = true
	var his: Dictionary = mind.think(7, w.view(7), w.ground, dice)
	var giver: Dictionary = w._minds[6].think(6, w.view(6), w.ground, dice)
	var mate: Dictionary = w._minds[8].think(8, w.view(8), w.ground, dice)
	_check(str(his.get("job", "")) == "contest" and str(giver.get("job", "")) != "contest" and str(mate.get("job", "")) != "contest",
			"he goes to meet it; the man who let it go and the man beside him do not: %s, %s, %s" % [
					str(his.get("job", "")), str(giver.get("job", "")), str(mate.get("job", ""))])
	var later = w.view(7)
	later.t = later.ball_out_t + float(mind._react) + 0.01
	_check(mind._held_off(later, 6) == 0.0 and mind._held_off(later, 8) == 0.0 and mind._held_off(later, 24) == 0.0,
			"once the moment has passed, any man may take it")
	w._meant_for = -1
	var spilt = w.view(7)
	_check(mind._held_off(spilt, 7) == left and mind._held_off(spilt, 24) == left, "a spill is nobody's in that moment")


## The world does what he has made up his mind to once he has had his 0.7 s, no sooner: a
## handball to the man he names, though another is nearer; a kick, with which play there is
## over; nothing at all once he is caught. What cannot be done stops the world by name.
func _test_the_world_does_what_he_decides() -> void:
	var bb = _cls("BrainBall")
	if bb == null:
		return
	var mid := Vector2(3.0, 2.0)
	var there := [[24, mid, 50, 50], [25, mid + Vector2(5.0, 0.0), 50, 50], [26, mid + Vector2(-3.0, 0.0), 50, 50]]
	for k in 36:
		if k < 24 or k > 26:
			there.append([k, Vector2(-45.0 if k < 18 else 45.0, 24.0 - 2.5 * float(k % 18)), 50, 50])
	for c in [["handball", 25], ["kick", -1], ["run", -1], ["", -1]]:
		var w = _tackle_world(24, there)
		if w == null:
			return
		w._minds[0].plays[24] = {"ball": c[0], "to": c[1], "at": Vector2(-40.0, 5.0)}
		w.step()
		var from: int = w._held_from
		var did := -1
		for n in 60:
			if int(w.ball.mode) != bb.Mode.HELD or w.over != "":
				break
			w.step()
			did = int(w.steps) - from
		var said: Array = (w.happenings as Array).map(func(h): return [h["kind"], h["i"]])
		if c[0] == "handball":
			for n in 60:
				if int(w.ball.mode) == bb.Mode.HELD:
					break
				w.step()
			_check(w.ok() and did == w.react_steps and said == [["handball", 24]] and int(w.ball.holder) == 25 and w.over == "",
					"he gives it to the man he named 0.7 s after he has it: step %d, %s, now with %d %s" % [did, str(said), int(w.ball.holder), _said(w)])
		elif c[0] == "kick":
			var stood: int = w.steps
			w.step()
			_check(w.ok() and did == w.react_steps and said == [["kick", 24]] and w.over == "kick" and int(w.steps) == stood,
					"he kicks it 0.7 s after he has it, and play there is over: step %d, %s %s" % [did, str(said), w.over])
			var k: Dictionary = w.kicked
			_check(k.get("by") == 24 and k.get("from") == mid and k.get("to") == -1 and k.get("at") == Vector2(-40.0, 5.0) and k.size() == 6
					and (k["goes"] as Vector2).distance_to(mid + (Vector2(-40.0, 5.0) - mid).rotated(k["off"])) < 1.0e-3, "the kick is kept: %s" % str(k))
		else:
			_check(w.ok() and said.is_empty() and int(w.ball.holder) == 24 and w.over == "", "\"%s\": he keeps it: %s" % [c[0], str(said)])
	# Caught as his 0.7 s is up: the kick he meant never goes.
	var tackled := there.duplicate()
	tackled.append([6, mid + Vector2(0.0, 0.6), 99, 50])
	var w = _tackle_world(24, tackled)
	if w == null:
		return
	w._strength[24] = NEXT_TO_NOTHING
	w._minds[0].plays[24] = {"ball": "kick", "at": Vector2.ZERO}
	for n in 60:
		w.step()
		if int(w.caught_by) >= 0:
			break
	var said: Array = (w.happenings as Array).map(func(h): return [h["kind"], h["i"]])
	_check(w.ok() and said == [["tackle", 6]] and w.over == "" and (w.kicked as Dictionary).is_empty(), "caught, he cannot kick it: %s" % str(said))
	for c in [["hug", -1], ["handball", 6], ["handball", 24], ["handball", -1], ["handball", 36], ["kick", 6, Vector2.ZERO],
			["kick", 24, Vector2.ZERO], ["kick", 36, Vector2.ZERO], ["kick", -2, Vector2.ZERO], ["kick", 25], ["kick", -1, Vector2(NAN, 0.0)],
			["kick", -1, Vector2.INF], ["kick", -1, 7]]:
		var v = _tackle_world(24, there)
		if v == null:
			return
		v._minds[0].plays[24] = {"ball": c[0], "to": c[1]}
		if (c as Array).size() > 2:
			v._minds[0].plays[24]["at"] = c[2]
		for n in 12:
			v.step()
		_check(not v.ok() and str(v.problems).contains("cannot be done"), "%s to %d stops the world: %s" % [c[0], c[1], str(v.problems)])


## Over HOLDER_SEEDS ball-ups of the game's own teams every one ends, in a kick or a ball-up,
## and along the way men run with it, handball it when nobody has them, and are caught;
## nobody gets rid of it sooner than 0.7 s after he has it. How often each comes is printed,
## not tested.
func _test_every_ball_up_comes_to_an_end() -> void:
	if _cls("BrainPlayer") == null:
		return
	var two := _sides()
	var ends := {}
	var did := {}
	var took: Array = []
	var bad: Array = []
	var fast := INF
	var longest := 0.0
	for s in HOLDER_SEEDS:
		var w = _whole(_world(_players(two), RUCK_SEED + s, null, two, WORLD_GROUND, true), "to its end")
		if w == null:
			return
		var ran := {}
		for n in HOLDER_STEPS:
			w.step()
			if not w.ok() or w.over != "":
				break
			if w._plan == "run" and int(w.ball.holder) == w._plan_by:
				ran[int(w.ball.holder)] = true
		if not w.ok() or w.over == "":
			bad.append("seed %d: %s" % [RUCK_SEED + s, _said(w)])
			continue
		ends[w.over] = int(ends.get(w.over, 0)) + 1
		took.append(w.now() - float(w.throw_step) * float(w.step_s))
		did["run"] = int(did.get("run", 0)) + ran.size()
		var got := -1.0
		var caught := false
		for h in w.happenings:
			match str(h["kind"]):
				"gather":
					got = float(h["t"])
					caught = false
				"tackle":
					caught = true
				"handball", "kick":
					var what: String = ("a caught man's " if caught else "") + str(h["kind"])
					did[what] = int(did.get(what, 0)) + 1
					fast = minf(fast, float(h["t"]) - got)
	took.sort()
	print("  to its end (%d ball-ups): %s; %.2f s from the throw in the middle, %.2f-%.2f; along the way %s" % [
			took.size(), str(ends), _median(took), took[0] if not took.is_empty() else NAN, took.back() if not took.is_empty() else NAN, str(did)])
	_check(bad.is_empty() and took.size() == HOLDER_SEEDS, "every ball-up comes to an end: %s" % str(bad.slice(0, 4)))
	_check(ends.size() == 2 and ends.has("kick") and ends.has("ball-up") and did.has("handball") and did.has("a caught man's handball")
			and int(did.get("run", 0)) > 0 and not did.has("a caught man's kick"), "they end both ways, and men do all they can: %s %s" % [str(ends), str(did)])
	_check(fast >= 0.7 - 1e-6, "nobody gets rid of it sooner than 0.7 s after he has it: %.3f s" % fast)


## Each man's job from his position's own duty (slots.json P1): a back minds
## his man and a ruck contests from the start, a mid goes in at the throw, the
## ruck and the mids after the hit going for it when first of their side and
## otherwise the option for the handball (BrainPlayer, his DNA chances left out here),
## any man first of his side to the loose ball going for it,
## the mid his ruck means to tap it to getting moving to take it on the run (one a side at most),
## the wing on the side the ball comes down joins and the other holds, both clubs
## alike, and nobody is given a job his position does not have before the ball
## is gathered. Every change is in the log once, by a job jobs.json has.
func _test_every_man_his_job_at_the_ball_up() -> void:
	var d = _d()
	var bb = _cls("BrainBall")
	if d == null or bb == null or _cls("BrainPlayer") == null:
		return
	var known: Dictionary = d.rules["jobs"]
	var bad: Array = []
	var joins := 0
	var furthest := 0.0
	for s in JOB_SEEDS:
		var log = _log()
		var w = _whole(_world(_players(), RUCK_SEED + s, log, [], WORLD_GROUND, true), "the jobs")
		if w == null:
			return
		var land = null
		var began: Array = w.men.map(func(m): return m["move"].pos)
		var at_hit: Array = []
		for n in RUCK_MAX_STEPS + 240:
			w.step()
			if land == null and (w.happenings as Array).any(func(h): return str(h["kind"]) in ["hitout", "no_hitout"]):
				land = w.ball.landing(w.ball.pos, w.ball.vel)["at"]
				at_hit = w.men.map(func(m): return m["move"].pos)
			if int(w.ball.mode) == bb.Mode.HELD:
				break
		if not w.ok() or land == null:
			bad.append("seed %d: %s" % [s, _said(w)])
			continue
		var gathered := _time_of(w, "gather")
		var hit := maxf(_time_of(w, "hitout"), _time_of(w, "no_hitout"))
		var thrown := _time_of(w, "throwup")
		var had := {}
		var tapped := {}
		for r in log.jobs():
			var name := str(r["job"])
			if name != "" and not known.has(name):
				bad.append("seed %d: no job called %s" % [s, name])
			if float(r["t"]) < gathered or gathered < 0.0:
				if not had.has(int(r["i"])):
					had[int(r["i"])] = []
				(had[int(r["i"])] as Array).append([name, float(r["t"])])
		for k in 36:
			var slot := str(w.men[k]["slot"])
			var mine: Array = had.get(k, [])
			var names := mine.map(func(x): return x[0])
			var want: Array = []
			match slot:
				"FB", "BPL", "BPR", "HBFL", "HBFR", "CB":
					want = ["man"]
				"RUCK":
					want = ["ruck", "contest"]
				"C", "IL", "IR":
					want = ["contest"]
					if not mine.is_empty() and float(mine[0][1]) < thrown - LOG_MM:
						bad.append("seed %d: %s went in before the throw" % [s, slot])
					# The one his ruck means to tap it to gets moving to take it on the run.
					if not names.is_empty() and names[0] == "support":
						want = ["support"]
						tapped[k < 18] = int(tapped.get(k < 18, 0)) + 1
						if int(tapped[k < 18]) > 1:
							bad.append("seed %d: two mids of a side go to take the tap" % s)
				"WL", "WR":
					var near: bool = float(land.y) * float((w.men[k]["move"]).pos.y) > 0.0
					want = ["wing_join"] if near else ["wing_hold"]
					joins += 1 if near else 0
					if not mine.is_empty() and float(mine[0][1]) < hit - LOG_MM:
						bad.append("seed %d: the wing moved before the tap" % s)
			# Where he is, not only what his job is called: a forward and the wing who
			# holds never leave their places, a wing not before the hit, and a mid has
			# run in to the circle's edge by the hit, or is most of the way there.
			var now_at: Vector2 = w.men[k]["move"].pos
			var first: Vector2 = began[k]
			var then: Vector2 = at_hit[k]
			if FORWARD_SLOTS.has(slot) and now_at.distance_to(first) > STEP_EPS:
				bad.append("seed %d: %s left his place" % [s, slot])
			if WING_SLOTS.has(slot):
				var other: Vector2 = began[_across(k)]
				var on := Vector2(land.x, land.y)
				if then.distance_to(first) > STEP_EPS:
					bad.append("seed %d: %s moved before the hit" % [s, slot])
				if names == ["wing_hold"] and now_at.distance_to(first) > STEP_EPS:
					bad.append("seed %d: %s holds but moved" % [s, slot])
				if names == ["wing_join"] and first.y * other.y < 0.0 and absf(first.y - on.y) > absf(other.y - on.y):
					bad.append("seed %d: %s joins from the far side" % [s, slot])
				if names == ["wing_join"] and gathered - hit > 0.75 and now_at.distance_to(on) >= first.distance_to(on):
					bad.append("seed %d: %s joins but came no closer" % [s, slot])
			if slot in ["C", "IL", "IR"] and want == ["contest"]:
				var edge := float(d.need("mid_nearest_m")) + float(d.need("ruck_half_width_m"))
				furthest = maxf(furthest, then.length() - edge)
				if then.length() - edge > 0.5 * (first.length() - edge) + STEP_EPS or then.length() < edge - STEP_EPS:
					bad.append("seed %d: %s is %.2f m from the middle at the hit" % [s, slot, then.length()])
			# After the hit the ruck and the mids go for it or support, as many times as who is
			# first of their side changes.
			var after: Array = names.slice(1)
			var square: bool = slot in ["RUCK", "C", "IL", "IR"] and not names.is_empty() and names[0] == want[0] \
					and after.all(func(x): return x in ["contest", "support"])
			# Any man first of his side to the loose ball goes for it (DIR-2026-12-21-GROUNDBALL).
			if not square and names.size() > want.size() and names.slice(0, want.size()) == want \
					and names.slice(want.size()).all(func(x): return x == "contest"):
				square = true
			# A man who had not thought again by the gather has not had his last job yet.
			if square and slot == "RUCK" and after.is_empty() and gathered - hit > 0.25 + 0.025:
				square = false
			if not square and (names != want.slice(0, names.size()) or (names.size() < want.size() and gathered - hit > 0.25 + 0.025)):
				bad.append("seed %d: man %d (%s) had %s, not %s" % [s, k, slot, str(names), str(want)])
	_check(bad.is_empty() and joins > 0, "every man does his own position's job at %d ball-ups (%d near wings joined, the last mid %.2f m short of the circle at the hit): %s" % [
			JOB_SEEDS, joins, furthest, str(bad.slice(0, 4))])


## The other wing of man `k`'s own side.
func _across(k: int) -> int:
	return k + _slot_index("WR") - _slot_index("WL") if str(BrainRules.SLOT_KEYS[k % 18]) == "WL" \
			else k + _slot_index("WL") - _slot_index("WR")


## Every man has a man (requirements FR-5a): each back the forward he lines up
## on, the rest the same position straight across the ground. Written out here
## from the rule's own words, both ways round.
func _test_every_man_has_the_right_man() -> void:
	var bp = _cls("BrainPlayer")
	if bp == null:
		return
	var want := {"FB": "FF", "BPL": "FPR", "BPR": "FPL", "HBFL": "HFFR", "HBFR": "HFFL", "CB": "HFF",
			"C": "C", "RUCK": "RUCK", "WL": "WR", "IL": "IR"}
	for a in want.keys():
		want[want[a]] = a
	var got: Dictionary = bp.opposites()
	var bad: Array = []
	for a in want:
		if str(got.get(a, "")) != str(want[a]):
			bad.append("%s minds %s, not %s" % [a, str(got.get(a, "")), want[a]])
	_check(got.size() == 18 and bad.is_empty(), "every man has the man opposite him (%d): %s" % [got.size(), str(bad)])


## A throw-up is a new ball-up: each man's job is his position's own again,
## whatever the last one left him with. Run to a gather, then throw it up
## again with everyone where he is.
func _test_a_new_throw_hands_the_jobs_out_again() -> void:
	var bb = _cls("BrainBall")
	if bb == null or _cls("BrainPlayer") == null:
		return
	var w = _whole(_world(_players(), RUCK_SEED, null, [], WORLD_GROUND, true), "two throws")
	if w == null:
		return
	for n in RUCK_MAX_STEPS + 240:
		w.step()
		if int(w.ball.mode) == bb.Mode.HELD:
			break
	var h := int(w.ball.holder)
	var his = _he_stands(w)
	for n in 40:
		w.step()
	w._minds[h] = his
	var side_without := 18 if int(w.ball.holder) < 18 else 0
	_check(int(w.ball.mode) == bb.Mode.HELD and w.job_of(side_without + _slot_index("C")) in ["man", "press"],
			"the first ball-up ends with the beaten side on their men or at the man with it: %s" % _said(w))
	w.ball.set_dead(Vector3(0.0, 0.0, 2.0))
	w.happen("throwup")
	for n in 12:
		w.step()
	var bad: Array = []
	for k in 36:
		var slot := str(w.men[k]["slot"])
		var want := "man" if BACK_SLOTS.has(slot) else ("ruck" if slot == "RUCK" else (
				"contest" if slot in ["C", "IL", "IR"] else ""))
		# the mid his ruck means to tap it to gets moving to take it on the run
		if want == "contest" and w.job_of(k) == "support" and int(w._minds[k]._tapped_to()) == k:
			want = "support"
		if w.job_of(k) != want:
			bad.append("man %d (%s) has \"%s\", not \"%s\"" % [k, slot, w.job_of(k), want])
		if WING_SLOTS.has(slot) and (w.men[k]["move"].target as Vector2).length() < 10.0:
			bad.append("man %d (%s) runs in before the hit" % [k, slot])
	_check(w.ok() and bad.is_empty(), "a second throw hands the jobs out afresh: %s %s" % [str(bad.slice(0, 5)), _said(w)])


## "His own job changing" is new to him too (DIR-2026-12-11-REACT): a wing
## going at the ball whose job ends because the man with it has run past him,
## with nothing else happening, keeps his line 0.7 s from then. The world takes
## that answer only from a man whose job has changed.
func _test_own_job_changing_is_new_to_him() -> void:
	var bb = _cls("BrainBall")
	if bb == null or _cls("BrainPlayer") == null:
		return
	var wing := _slot_index("WL")
	var minds := _players()
	var w = _whole(_world(minds, WORLD_SEED), "his own job")
	if w == null or minds.is_empty():
		return
	var side := signf(w.men[wing]["move"].pos.y)
	w.happen("throwup")
	w.happen("no_hitout")
	w.ball.launch(Vector3(5.0, 6.0 * side, 2.0), Vector3(0.0, 2.0 * side, 0.0))
	var out: Dictionary = minds[wing].think(wing, w.view(wing), w.ground, null)
	var first := str(out["job"])
	w.ball.hold(18 + _slot_index("C"), Vector3(20.0, 6.0 * side, 1.0))
	out = minds[wing].think(wing, w._view_of(w._places(), w._speeds(), []), w.ground, null)
	var still := str(out["job"])
	w.ball.hold(18 + _slot_index("C"), Vector3(-30.0, 6.0 * side, 1.0))
	out = minds[wing].think(wing, w._view_of(w._places(), w._speeds(), []), w.ground, null)
	_check([first, still, str(out["job"])] == ["wing_join", "wing_join", "man"] and float(out.get("react_at", -1.0)) == w.now(),
			"a run past him ends his job and he answers that: %s, %s, then %s" % [first, still, str(out)])
	for changes in [true, false]:
		var v = _whole(_world(JobMind.new(changes), WORLD_SEED), "a job of his own")
		if v == null:
			return
		for n in 60:
			v.step()
		_check(v.ok() == changes, "a man may answer his own job changing, and nothing else that did not happen (%s): %s" % [
				str(changes), _said(v)])


## The time `kind` first happened in `w`, -1 when it has not.
func _time_of(w, kind: String) -> float:
	for h in w.happenings:
		if str(h["kind"]) == kind:
			return float(h["t"])
	return -1.0


## Once it is hit a mid first of his side to it (his team-mates stood well away) goes to
## where the ball in the air will come down, worked
## out here from gravity alone, answering the hit; and at a rolling ball to the
## first place on its way he can be at as soon as it is (run here with his own
## BrainMovement: he is there in time, and one look earlier he would be late), or
## where it stops when he can catch it nowhere before that.
func _test_mid_goes_where_the_ball_will_be() -> void:
	var d = _d()
	var bm = _cls("BrainMovement")
	if d == null or bm == null or _cls("BrainPlayer") == null:
		return
	var mid := _slot_index("IL")
	var minds := _players()
	var w = _whole(_world(minds, WORLD_SEED), "where he goes")
	if w == null or minds.is_empty():
		return
	var away: Array = []
	for k in 18:
		if k != mid:
			away.append([k, Vector2(-45.0, 24.0 - 2.5 * float(k))])
	_stand(w, away)
	w.happen("throwup")
	w.happen("hitout", w.HOME_RUCK)
	var g := float(d.number("gravity_mps2"))
	var from := Vector3(0.4, -0.2, 3.1)
	var v := Vector3(3.0, 4.0, 1.5)
	w.ball.launch(from, v)
	var fall := (v.z + sqrt(v.z * v.z + 2.0 * g * from.z)) / g
	var want := Vector2(from.x + v.x * fall, from.y + v.y * fall)
	var out: Dictionary = minds[mid].think(mid, w.view(mid), w.ground, Always.new())
	# A mid in the square runs to meet it (BrainPlayer._meet): where his run takes him.
	var goes: Vector2 = minds[mid]._meets_at if out.has("going") else out["target"]
	_check(str(out["job"]) == "contest" and goes.distance_to(want) < STEP_EPS
			and float(out.get("react_at", -1.0)) == w.now(),
			"he goes to where it comes down, %s, answering the hit: %s" % [str(want), str(out)])
	var decel := float(d.number("roll_decel_mps2"))
	var bad := ""
	var meets := 0
	var stops_at := 0
	for c in [[Vector2(2.0, 1.2), 6.0], [Vector2(2.5, -1.0), 6.0], [Vector2(6.0, 2.0), 8.0], [Vector2(-9.0, 9.0), 4.0]]:
		var pace := float(c[1])
		w.men[mid]["move"].pos = c[0]
		w.men[mid]["move"].vel = Vector2.ZERO
		w.ball.roll(Vector2.ZERO, Vector2(pace, 0.0))
		var said: Dictionary = minds[mid].think(mid, w.view(mid), w.ground, Always.new())
		var to: Vector2 = minds[mid]._meets_at if said.has("going") else said["target"]
		var roll_s := pace / decel
		var end := pace * pace / (2.0 * decel)
		if absf(to.x - end) < STEP_EPS:
			stops_at += 1
			if _arrival(bm, d, w.men[mid]["player"], c[0], Vector2(end * 0.98, 0.0)) < roll_s * 0.8:
				bad = "%s: waits for it to stop when he can meet it" % str(c)
			continue
		meets += 1
		# When the ball is there: x = pace t - decel t^2 / 2, the earlier root.
		var t := (pace - sqrt(maxf(pace * pace - 2.0 * decel * to.x, 0.0))) / decel
		var sooner := t - 0.05
		var at := Vector2(pace * sooner - 0.5 * decel * sooner * sooner, 0.0)
		# Within his arm's reach of the ball is where his hand meets it.
		var reach := float(d.need("gather_reach"))
		var hand: Vector2 = to + (c[0] - to).normalized() * reach
		var early: Vector2 = at + (c[0] - at).normalized() * reach
		if absf(to.y) > STEP_EPS or _arrival(bm, d, w.men[mid]["player"], c[0], hand) > t + 0.051 \
				or _arrival(bm, d, w.men[mid]["player"], c[0], early) <= sooner:
			bad = "%s: goes to %s, where the ball is at %.2f s" % [str(c), str(to), t]
	_check(bad == "" and meets > 0 and stops_at > 0, "he meets a rolling ball at the first place he can (%d), or goes where it stops (%d): %s" % [
			meets, stops_at, bad])


## A world after the hit with the men in `there` ([man, place]) standing where it says and
## the rest far off, null with a failed check when it can't be built.
func _after_the_hit(there: Array):
	var w = _whole(_world(_players(), WORLD_SEED), "a scene")
	if w == null:
		return null
	var all: Array = there.duplicate()
	for i in 36:
		if not there.any(func(t): return int(t[0]) == i):
			all.append([i, Vector2(-45.0 if i < 18 else 45.0, 24.0 - 2.5 * float(i % 18))])
	_stand(w, all)
	w.happen("throwup")
	w.happen("hitout", w.HOME_RUCK)
	return w


## A bounce that leaves a mid still meeting the ball within an arm's reach of where he meant
## to is nothing new to him: he runs on. One that takes it somewhere else is. (From the held
## branch's roles suite, every mid now meeting it so.)
func _test_he_keeps_running_for_a_ball_he_will_still_meet() -> void:
	var mid := _slot_index("IL")
	for same in [true, false]:
		var w = _after_the_hit([[mid, Vector2(-6.0, 0.0)]])
		if w == null:
			return
		w.ball.roll(Vector2(0.0, 0.0), Vector2(0.01, 0.0))
		var mind = w._minds[mid]
		var dice := RandomNumberGenerator.new()
		dice.seed = WORLD_SEED
		mind.think(mid, w.view(mid), w.ground, dice)
		w._heard[mid] = w.happenings.size()
		w.happen("landing")
		w.ball.roll(Vector2(0.2, 0.0) if same else Vector2(0.0, 4.0), Vector2(0.01, 0.0))
		var out: Dictionary = mind.think(mid, w.view(mid), w.ground, dice)
		_check(str(out["job"]) == "contest" and out.has("react_at") != same, "the ball lands %s: %s" % [
				"where he was going" if same else "4 m away", str(out)])


## A mid runs onto the ball, not to a place where he stands and waits for it: coming 3 to 6
## m from anywhere round it for a ball in the air, he is moving when he gets it. Flat out
## for a ball he has to run for; easing up for one that hangs in the air.
func _test_he_and_the_ball_get_there_together() -> void:
	var c := _slot_index("C")
	var paces: Array = []
	for far in [3.0, 4.0, 5.0, 6.0]:
		for turn in 6:
			var w = _after_the_hit([[c, Vector2(2.0, 1.0) + Vector2(far, 0.0).rotated(turn * PI / 3.0)]])
			if w == null:
				return
			w.ball.launch(Vector3(-2.0, 1.0, 2.4), Vector3(2.0, 0.0, 8.5))
			for n in 160:
				w.step()
				if int(w.ball.holder) >= 0:
					break
			if int(w.ball.holder) == c:
				paces.append(w.men[c]["move"].vel.length())
	paces.sort()
	_check(paces.size() == 24 and float(paces[0]) > 0.5 and _median(paces) > 1.5,
			"%d of 24 he takes on the run, at %.1f m/s in the middle and %.1f at the slowest" % [
			paces.size(), _median(paces) if not paces.is_empty() else 0.0, float(paces[0]) if not paces.is_empty() else 0.0])
	for hangs in [false, true]:
		var w = _after_the_hit([[c, Vector2(-6.0, 0.0)]])
		if w == null:
			return
		if hangs:
			w.ball.launch(Vector3(0.0, 0.0, 2.4), Vector3(0.0, 0.0, 12.0))
		else:
			w.ball.roll(Vector2.ZERO, Vector2(0.01, 0.0))
		var dice := RandomNumberGenerator.new()
		dice.seed = WORLD_SEED
		var out: Dictionary = w._minds[c].think(c, w.view(c), w.ground, dice)
		var goes: float = (out.get("going", Vector2.ZERO) as Vector2).length()
		var top: float = w.men[c]["move"].top
		_check(absf(goes - top) < 1e-3 if not hangs else (goes > 0.0 and goes < 0.6 * top), "%s he goes at %.1f m/s, his best being %.1f: %s" % [
				"a ball hanging in the air" if hangs else "a ball on the ground 6 m off", goes, top, str(out)])


## Dice that always say yes: the man tries every chance he is given (a holder's 12 in 20
## and a man's without it 10 both come up), so a test sees where the chance takes him.
class Always extends RefCounted:
	func randf() -> float:
		return 0.0
	func randf_range(from: float, _to: float) -> float:
		return from


## How long `player` takes from a stand at `from` to `to`, run on his own
## BrainMovement in hundredths of a second.
func _arrival(bm, d, player: Dictionary, from: Vector2, to: Vector2) -> float:
	var mv = bm.new(bm.speed_of(player), d, from)
	mv.set_target(to)
	for n in 1000:
		if mv.pos.distance_to(to) < STEP_EPS:
			return float(n) * 0.01
		mv.step(0.01)
	return INF


## A job ends only on its own list in jobs.json: every end on it is either one
## a man can tell yet (BrainPlayer.SEEN) or named as waiting for a later step
## (BrainPlayer.LATER), never both, and a mind given a job with an end it does
## not know refuses by name.
func _test_every_job_end_is_known() -> void:
	var bp = _cls("BrainPlayer")
	var bd = _cls("BrainData")
	var d = _d()
	if bp == null or bd == null or d == null:
		return
	var bad: Array = []
	var ids := 0
	for name in d.rules["jobs"]:
		for e in (d.rules["jobs"][name] as Dictionary).get("ends", []):
			ids += 1
			var id := str(e["id"])
			if (bp.SEEN as Array).has(id) == (bp.LATER as Array).has(id):
				bad.append("%s: %s" % [name, id])
	_check(ids > 0 and bad.is_empty(), "each of the %d job ends is known, once: %s" % [ids, str(bad)])
	var odd = bd.load_shipped()
	((odd.rules["jobs"]["man"] as Dictionary)["ends"] as Array).append({"id": "made_up", "text": "x", "src": ["LAWS26"]})
	var two := _sides()
	var said := ""
	for m in bp.both_sides(odd, two[0], two[1]):
		said += str(m.problems)
	_check(said.contains("made_up"), "a job with an end nobody knows is refused by name: %s" % said.substr(0, 160))


## FR-6 and his 5 Dec ruling (a player does not "suddenly do a 180" for "a
## short, lateral handball 80 metres away"): the same ball-up with a handball
## by the far full back thrown in mid-play is the same to the bit, and no job
## changes for it.
func _test_far_off_handball_changes_nothing() -> void:
	if _cls("BrainPlayer") == null:
		return
	var ends: Array = []
	for with_handball in [false, true]:
		var log = _log()
		var w = _whole(_world(_players(), RUCK_SEED, log, [], WORLD_GROUND, true), "the far-off handball")
		if w == null:
			return
		# Before the hit, again when men are running at the ball, and once one has it.
		for n in 150:
			if with_handball and n in [45, 62, 75, 130]:
				w.happen("handball", 18)
			w.step()
		_check(w.ok(), "the passage runs on: %s" % _said(w))
		ends.append([_state(w), log.jobs_text()])
	_check(ends[0] == ends[1], "a far-off handball changes nobody's run and nobody's job")


## A back stays an arm's reach goal side of his man and runs with him
## (jobs.json `man`): his man leads up the ground, across it and back to goal;
## the back never stops dead while his man runs, stays goal side of him, and a
## back as quick as his man is never left more than a stride or two behind.
func _test_back_runs_with_his_man() -> void:
	var d = _d()
	if d == null or _cls("BrainPlayer") == null:
		return
	var quick := func(p): (p["attr"] as Dictionary)["speed"] = 75
	var two := _sides()
	two = [_with_change(two[0], "FF", quick), _with_change(two[1], "FB", quick)]
	var ff := _slot_index("FF")
	var fb := 18 + _slot_index("FB")
	var minds := _players(two)
	if minds.is_empty():
		return
	var lead := PlanMind.new()
	minds[ff] = lead
	var w = _whole(_world(minds, WORLD_SEED, null, two), "the back and his man")
	if w == null:
		return
	var reach := float(d.number("gather_reach"))
	var goal: Vector2 = w.ground.goal_centre(1)
	var start: Vector2 = (w.men[ff]["move"]).pos
	var furthest := 0.0
	var stops := 0
	# Steps on the wrong side of him while he leads up and across, and once he
	# has doubled back towards goal (where a forward can beat his man).
	var wrong := [0, 0]
	var ran := 0.0
	for n in 400:
		lead.targets[ff] = start + (Vector2(-25.0, 0.0) if n < 160 else (Vector2(-25.0, 20.0) if n < 280 else Vector2.ZERO))
		w.step()
		var his: Vector2 = (w.men[ff]["move"]).pos
		var mine: Vector2 = (w.men[fb]["move"]).pos
		ran += (w.men[ff]["move"]).vel.length() * float(w.step_s)
		furthest = maxf(furthest, his.distance_to(mine))
		if (w.men[ff]["move"]).vel.length() > 3.0 and (w.men[fb]["move"]).vel.length() < 0.5:
			stops += 1
		if mine.distance_to(goal) > his.distance_to(goal) + 0.5:
			wrong[0 if n < 280 else 1] += 1
	# He thinks a quarter second apart, so a turn costs him up to that at his
	# man's pace on top of the arm's reach he stands off.
	var most := reach + 0.25 * float((w.men[ff]["move"]).top) * 2.0
	_check(w.ok() and ran > 40.0 and stops == 0 and furthest <= most,
			"the back goes with his man over %.0f m: never more than %.2f m off him (%.2f allowed), stopped dead %d steps: %s" % [
			ran, furthest, most, stops, _said(w)])
	_check(wrong[0] == 0, "he stays goal side of him up the ground and across: %d of 280 steps more than half a metre wrong side (%d of 120 once he doubles back)" % [
			wrong[0], wrong[1]])


## The same teams, ground and seed give the same passage and the same jobs with
## the 36 men's own minds; another seed does not; and nobody passes his own top
## speed (FR-14, test (a) and (f) again with real minds).
func _test_jobs_play_the_same_twice() -> void:
	if _cls("BrainPlayer") == null:
		return
	var seen: Array = []
	var over := ""
	for s in [RUCK_SEED + 3, RUCK_SEED + 3, RUCK_SEED + 4]:
		var log = _log()
		var w = _whole(_world(_players(), s, log, [], WORLD_GROUND, true), "the same twice")
		if w == null:
			return
		for n in 160:
			w.step()
			for m in w.men:
				if (m["move"]).vel.length() > (m["move"]).top + EPS:
					over = "%s at %.2f m/s" % [str(m["name"]), (m["move"]).vel.length()]
		seen.append([_state(w), log.text(), log.jobs_text()])
	_check(seen[0] == seen[1], "the same seed gives the same passage and the same jobs")
	_check(seen[0] != seen[2], "another seed gives another passage")
	_check(over == "", "nobody runs faster than his own top speed: %s" % over)


## Hit to the first man holding the ball with every man's own mind, over
## HOLD_SEEDS ball-ups: every ball is gathered within HOLD_WAIT_S, only ever by
## a man whose job is at the ball (a ruck, a mid or the near wing). The times,
## who wins it and how many reach it together are printed beside the grand
## final's (a check across many ball-ups, DIR-2026-12-12-GF), not tested.
func _test_ball_won_by_the_men_at_it() -> void:
	var bb = _cls("BrainBall")
	var d = _d()
	if bb == null or d == null or _cls("BrainPlayer") == null:
		return
	var two := _sides()
	var times: Array = []
	var by := {}
	var sides := [0, 0]
	var tap_kept := 0
	var tapped := 0
	var packs := 0
	var near: Array = []
	var bad: Array = []
	for s in HOLD_SEEDS:
		var w = _whole(_world(_players(two), RUCK_SEED + s, null, two, WORLD_GROUND, true), "who wins it")
		if w == null:
			return
		for n in RUCK_MAX_STEPS + roundi(HOLD_WAIT_S / float(w.step_s)):
			w.step()
			if not w.ok() or int(w.ball.mode) == bb.Mode.HELD:
				break
		var who := int(w.ball.holder)
		if not w.ok() or who < 0:
			bad.append("seed %d: %s" % [RUCK_SEED + s, "not held" if w.ok() else _said(w)])
			continue
		var slot := str(w.men[who]["slot"])
		by[slot] = int(by.get(slot, 0)) + 1
		sides[0 if who < 18 else 1] += 1
		packs += int(w.pack_gathers)
		if not slot in ["RUCK", "C", "IL", "IR", "WL", "WR"]:
			bad.append("seed %d: gathered by %s" % [RUCK_SEED + s, slot])
		var hit := maxf(_time_of(w, "hitout"), _time_of(w, "no_hitout"))
		times.append(_time_of(w, "gather") - hit)
		for h in w.happenings:
			if str(h["kind"]) == "hitout":
				tapped += 1
				tap_kept += 1 if (int(h["i"]) < 18) == (who < 18) else 0
		var close := 0
		for m in w.men:
			close += 1 if (m["move"]).pos.distance_to(Vector2(w.ball.pos.x, w.ball.pos.y)) <= 10.0 else 0
		near.append(close)
	times.sort()
	near.sort()
	var gf: Array = d.range_of("hit_to_holder_s")
	print("  hit to first holder, every man his own job (%d ball-ups): %.2f s in the middle, %.2f-%.2f s (grand final %s); home %d away %d; the tapping side kept %d of %d; by %s; %d reached together; men within 10 m %d in the middle, %d-%d" % [
			times.size(), _median(times), times[0] if not times.is_empty() else NAN, times.back() if not times.is_empty() else NAN,
			str(gf), sides[0], sides[1], tap_kept, tapped, str(by), packs,
			near[near.size() / 2] if not near.is_empty() else 0, near[0] if not near.is_empty() else 0,
			near.back() if not near.is_empty() else 0])
	_check(bad.is_empty() and times.size() == HOLD_SEEDS, "every ball is won by a man whose job is at it, within %.0f s (%d ball-ups): %s" % [
			HOLD_WAIT_S, times.size(), str(bad.slice(0, 4))])


# Solid bodies (DIR-2026-12-13-SOLID, "A. Solid bodies (Recommended)"): two men
# stop at shoulder width, 44 cm, each gives way equally, and a man running past
# slides around.

## A world with nobody near the two men the test runs: man `a` at `at_a` and man
## `b` at `at_b`, each with his own target, everyone else standing where the
## setup put him. Null when it was not built.
func _two_men(a: int, at_a: Vector2, to_a: Vector2, b: int, at_b: Vector2, to_b: Vector2):
	var mind := PlanMind.new()
	mind.targets[a] = to_a
	mind.targets[b] = to_b
	var w = _whole(_world(mind), "two men meet")
	if w == null:
		return null
	for k in [[a, at_a, to_a], [b, at_b, to_b]]:
		var mv = w.men[k[0]]["move"]
		mv.pos = k[1]
		mv.set_target(k[2])
	return w


## Two men run straight at each other: they stop with their middles 0.44 m
## apart, halfway when they are as quick as each other, and never swap sides,
## even at a closing speed that would carry them through in one step. A man
## standing still gives as much as the man running into him.
func _test_two_men_meet_shoulder_to_shoulder() -> void:
	var d = _d()
	var bb = _cls("BrainBodies")
	var bm = _cls("BrainMovement")
	if d == null or bb == null or bm == null:
		return
	var wide := 2.0 * float(d.number("radius_m"))
	# On the wing, 60 m from any goal and clear of both teams.
	var w = _two_men(6, Vector2(-3.0, 45.0), Vector2(3.0, 45.0), 24, Vector2(3.0, 45.0), Vector2(-3.0, 45.0))
	if w == null:
		return
	for k in [6, 24]:
		var mv = w.men[k]["move"]
		mv.top = 8.0
		mv.tau = 1.0
	# As strong as each other too: the stronger gives less (tests/test_brain_dna.gd).
	w._strength[24] = w._strength[6]
	var least := INF
	var swapped := false
	for n in 120:
		w.step()
		var gap: float = (w.men[24]["move"]).pos.x - (w.men[6]["move"]).pos.x
		least = minf(least, gap)
		swapped = swapped or gap < 0.0
	var home: Vector2 = (w.men[6]["move"]).pos
	var away: Vector2 = (w.men[24]["move"]).pos
	_check(w.ok() and not swapped and least >= wide - SOLID_EPS and absf(home.distance_to(away) - wide) <= SOLID_EPS,
			"two men running at each other stop %.2f m apart: closest %.4f m, then %.4f m" % [wide, least, home.distance_to(away)])
	_check(absf(home.x + away.x) < 0.001, "as quick as each other, they stop halfway: %.4f and %.4f" % [home.x, away.x])
	# One step, by hand: he runs 0.15 m into a man standing still.
	var bodies = bb.new(d)
	var dt := float(d.number("move_step_s"))
	var runner = bm.new(80.0, d, Vector2(0.15, 0.0))
	var stander = bm.new(80.0, d, Vector2(wide + 0.05, 0.0))
	runner.set_velocity(Vector2(6.0, 0.0))
	bodies.part([runner, stander], PackedVector2Array([Vector2.ZERO, Vector2(wide + 0.05, 0.0)]), dt)
	_check(absf(runner.pos.x - 0.10) < 0.001 and absf(stander.pos.x - (wide + 0.10)) < 0.001,
			"each gives half of the 10 cm: the runner at %.4f, the man standing at %.4f" % [runner.pos.x, stander.pos.x])
	_check(absf(runner.vel.x - 3.0) < EPS and absf(stander.vel.x - 3.0) < EPS,
			"and half of the speed they met at: %.3f and %.3f m/s" % [runner.vel.x, stander.vel.x])
	# A man who runs into a ruck in the air gives it all: the contest has the ruck.
	var jumper = bm.new(60.0, d, Vector2(wide + 0.05, 0.0))
	var mid = bm.new(80.0, d, Vector2(0.15, 0.0))
	mid.set_velocity(Vector2(6.0, 0.0))
	bodies.part([mid, jumper], PackedVector2Array([Vector2.ZERO, Vector2(wide + 0.05, 0.0)]), dt, [1])
	_check(absf(mid.pos.x - 0.05) < 0.001 and absf(mid.vel.x) < EPS and jumper.pos == Vector2(wide + 0.05, 0.0)
			and jumper.vel == Vector2.ZERO, "a jumping ruck is not moved: the mid at %.4f, the ruck at %.4f" % [
			mid.pos.x, jumper.pos.x])
	var up = _whole(_world(PlanMind.new(), RUCK_SEED, null, [], WORLD_GROUND, true), "a man under a jumping ruck")
	if up == null:
		return
	while up.ok() and up.steps <= up.throw_step:
		up.step()
	var under = up.men[6]["move"]
	var rc = up.ruck_contest
	under.pos = (rc.place(0) as Vector2) + Vector2(-0.3, 0.0)
	under.set_target(under.pos)
	up.step()
	_check(up.ruck_contest == rc and (up.men[11]["move"]).pos.distance_to(rc.place(0)) < PLACE_EPS
			and under.pos.distance_to(rc.place(0)) >= wide - SOLID_EPS,
			"in a ball-up the ruck's jump goes on as it was and the man under him is moved: %.4f m off it, %.4f m apart" % [
			(up.men[11]["move"]).pos.distance_to(rc.place(0)), under.pos.distance_to(rc.place(0))])
	# The fastest two men there are, 0.44 m apart, flat out at each other: one
	# step would put each where the other was.
	var one = bm.new(99.0, d, Vector2(0.24, 0.001))
	var two = bm.new(99.0, d, Vector2(wide - 0.24, 0.0))
	one.set_velocity(Vector2(9.6, 0.0))
	two.set_velocity(Vector2(-9.6, 0.0))
	bodies.part([one, two], PackedVector2Array([Vector2.ZERO, Vector2(wide, 0.0)]), dt)
	_check(two.pos.x - one.pos.x >= wide - SOLID_EPS, "two men flat out at each other do not run through: %.4f and %.4f" % [
			one.pos.x, two.pos.x])
	# A man leaving the other behind is not held by him.
	var ahead = bm.new(80.0, d, Vector2(wide - 0.02, 0.0))
	var behind = bm.new(80.0, d, Vector2.ZERO)
	ahead.set_velocity(Vector2(7.0, 0.0))
	behind.set_velocity(Vector2(5.0, 0.0))
	bodies.part([behind, ahead], PackedVector2Array([Vector2(-0.12, 0.0), Vector2(wide - 0.19, 0.0)]), dt)
	_check(ahead.vel == Vector2(7.0, 0.0) and behind.vel == Vector2(5.0, 0.0), "two men drawing apart keep their speeds: %s and %s" % [
			str(behind.vel), str(ahead.vel)])
	# Nobody is pushed along faster than he can run: the quicker man behind is
	# held up instead.
	var from := PackedVector2Array([Vector2.ZERO, Vector2(wide, 0.0)])
	var quick = bm.new(99.0, d, from[0])
	var slow = bm.new(50.0, d, from[1])
	for mv in [quick, slow]:
		mv.set_velocity(Vector2(mv.top, 0.0))
		mv.pos += mv.vel * dt
	bodies.part([quick, slow], from, dt)
	_check(slow.pos.x - from[1].x <= slow.top * dt + EPS and slow.vel.length() <= slow.top + EPS
			and slow.pos.x - quick.pos.x >= wide - SOLID_EPS,
			"a slower man is not pushed past his top speed: he went %.4f m of %.4f, %.4f m clear" % [slow.pos.x - from[1].x,
			slow.top * dt, slow.pos.x - quick.pos.x])


## A man whose line runs past another's shoulder slides round him and gets where
## he was going, and the man who was only standing there goes back to his place.
## The straighter he runs at him the longer they lean on each other first: nobody
## steps round a man he can see coming yet (gap S-avoidance), so the near-straight
## lines are only held to getting past.
func _test_a_man_running_past_slides_round() -> void:
	var d = _d()
	if d == null or _cls("BrainBodies") == null:
		return
	var wide := 2.0 * float(d.number("radius_m"))
	var clear := -1.0
	var late: Array = []
	for off in [2.0, 0.3, 0.1, 0.02]:
		var from := Vector2(-6.0, 45.0)
		var to := Vector2(6.0, 45.0)
		var stands := Vector2(0.0, 45.0 + off)
		var w = _two_men(6, from, to, 24, stands, stands)
		if w == null:
			return
		var least := INF
		var there := -1.0
		for n in 400:
			w.step()
			least = minf(least, (w.men[6]["move"]).pos.distance_to((w.men[24]["move"]).pos))
			if there < 0.0 and (w.men[6]["move"]).pos == to:
				there = w.now()
		if off == 2.0:
			clear = there
			_check(there > 0.0, "with the way open he gets there, in %.3f s" % there)
			continue
		_check(there > 0.0 and least >= wide - SOLID_EPS and (w.men[24]["move"]).pos.distance_to(stands) < 0.001,
				"%.2f m off his line: past him in %.3f s (%.3f s with the way open), never nearer than %.4f m, and the other man back in his place" % [
				off, there, clear, least])
		late.append(there - clear)
	_check(late[0] < 0.5, "at the point of the shoulder he is hardly held up: %.3f s" % late[0])
	_check(late[0] < late[1] and late[1] < late[2], "the straighter he runs at a man the longer he is held: %s s" % str(late))


## Whoever is listed first gains nothing: the same pack in another order parts
## to the same places and speeds, and so does its mirror image.
func _test_a_pack_parts_the_same_in_any_order() -> void:
	var d = _d()
	var bb = _cls("BrainBodies")
	var bm = _cls("BrainMovement")
	if d == null or bb == null or bm == null:
		return
	var wide := 2.0 * float(d.number("radius_m"))
	var dt := float(d.number("move_step_s"))
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var worst := 0.0
	var mirror := 0.0
	var least := INF
	var met := 0
	var over := 0.0
	for k in PACK_TRIES:
		# Seven men round a ball, none inside another, all running in.
		var from := PackedVector2Array()
		while from.size() < 7:
			var at := Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9))
			var free := true
			for o in from:
				free = free and o.distance_to(at) >= wide
			if free:
				from.append(at)
		var speeds: Array = []
		for i in 7:
			speeds.append(Vector2.from_angle(rng.randf_range(-PI, PI)) * 1.5 - from[i].normalized() * rng.randf_range(0.0, 6.0))
		var runs: Array = []
		for how in 3:
			var order := range(7)
			if how == 1:
				order.reverse()
			var moves: Array = []
			var began := PackedVector2Array()
			for i in order:
				var flip := Vector2(-1.0, 1.0) if how == 2 else Vector2.ONE
				var mv = bm.new(80.0, d, from[i] * flip)
				mv.set_velocity((speeds[i] as Vector2) * flip)
				mv.pos += mv.vel * dt
				moves.append(mv)
				began.append(from[i] * flip)
			bb.new(d).part(moves, began, dt)
			if how == 1:
				moves.reverse()
			runs.append(moves)
		for i in 7:
			worst = maxf(worst, (runs[0][i].pos as Vector2).distance_to(runs[1][i].pos))
			worst = maxf(worst, (runs[0][i].vel as Vector2).distance_to(runs[1][i].vel))
			mirror = maxf(mirror, (runs[0][i].pos as Vector2).distance_to((runs[2][i].pos as Vector2) * Vector2(-1.0, 1.0)))
			over = maxf(over, (runs[0][i].pos as Vector2).distance_to(from[i]) - runs[0][i].top * dt)
			met += 1 if (runs[0][i].pos as Vector2) != from[i] + (speeds[i] as Vector2) * dt else 0
			for j in range(i + 1, 7):
				least = minf(least, (runs[0][i].pos as Vector2).distance_to(runs[0][j].pos))
	_check(met > PACK_TRIES, "the packs do meet: %d men moved by another" % met)
	_check(worst < 0.0001, "a pack parts the same listed backwards: %.6f at most" % worst)
	_check(mirror < 0.0001, "and the same in a mirror: %.6f at most" % mirror)
	_check(least >= wide - SOLID_EPS, "nobody in a pack of seven ends inside another: closest %.4f m" % least)
	_check(over <= EPS * 10.0, "nobody in it goes further in a step than he can run: %.6f m over" % over)


## In every ball-up, from the umpire's hand to 3 s after the ball is won, no man
## is inside another, none runs faster than he can, and the two rucks' own jump is
## untouched by anyone else.
func _test_nobody_inside_anybody_at_the_ball_up() -> void:
	var d = _d()
	if d == null or _cls("BrainBodies") == null or _cls("BrainPlayer") == null:
		return
	var wide := 2.0 * float(d.number("radius_m"))
	var least := INF
	var who := ""
	var fastest := -INF
	var left := 0
	var touched := 0
	var rucks_off := 0.0
	var ball_off := 0.0
	for s in SOLID_SEEDS:
		var w = _whole(_world(_players(), RUCK_SEED + s, null, [], WORLD_GROUND, true), "solid bodies")
		if w == null:
			return
		var after := 0
		while w.ok() and w.over == "" and w.steps < RUCK_MAX_STEPS + 240 and after < 120:
			var at: Array = w.men.map(func(m): return m["move"].pos)
			var rc = w.ruck_contest
			w.step()
			if w.ball.holder >= 0:
				after += 1
				ball_off = maxf(ball_off, Vector2(w.ball.pos.x, w.ball.pos.y).distance_to((w.men[w.ball.holder]["move"]).pos))
			for i in 36:
				var mv = w.men[i]["move"]
				var jumping: bool = rc != null and (i == 11 or i == 29)
				if jumping:
					rucks_off = maxf(rucks_off, (mv.pos as Vector2).distance_to(rc.place(0 if i == 11 else 1)))
				else:
					fastest = maxf(fastest, maxf(mv.vel.length() - mv.top, (mv.pos as Vector2).distance_to(at[i]) / w.step_s - mv.top))
				for j in range(i + 1, 36):
					if rc != null and i == 11 and j == 29:
						continue
					var gap: float = (mv.pos as Vector2).distance_to((w.men[j]["move"]).pos)
					if gap < least:
						least = gap
						who = "%s v %s, seed %d, %.3f s" % [w.men[i]["slot"], w.men[j]["slot"], RUCK_SEED + s, w.now()]
		left += int(w.bodies.left_inside)
		touched += int(w.bodies.meetings)
	print("  solid bodies (%d ball-ups): closest two men %.4f m (%s); two men touching in %d steps" % [SOLID_SEEDS, least, who, touched])
	_check(touched > SOLID_SEEDS, "men do meet at the ball-ups: %d steps of two men touching" % touched)
	_check(least >= wide - SOLID_EPS and left == 0, "nobody is inside anybody: closest %.4f m (%s), %d left so" % [least, who, left])
	_check(fastest <= 0.001, "nobody is pushed along faster than his own top speed: %.4f m/s over" % fastest)
	_check(ball_off < PLACE_EPS, "a man who is bumped keeps the ball with him: %.4f m off" % ball_off)
	_check(rucks_off < PLACE_EPS, "the rucks' own jump is the contest's alone: %.6f m off" % rucks_off)


## No setup stands a man inside another, on either ground.
func _test_nobody_starts_inside_anybody() -> void:
	var cs = _cls("BrainCentreSetup")
	var d = _d()
	if cs == null or d == null:
		return
	var wide := 2.0 * float(d.number("radius_m"))
	var two := _sides()
	var bad: Array = []
	for name in GROUNDS:
		var g = _ground(name)
		for s in SOLID_SETUPS / GROUNDS.size():
			var rng := RandomNumberGenerator.new()
			rng.seed = SEED_FROM + 20000 + s
			var r: Dictionary = cs.place(g, d, two[0], two[1], rng)
			var men: Array = r["men"]
			if men.size() != 36:
				bad.append("%s seed %d: %d men" % [name, rng.seed, men.size()])
			for i in men.size():
				for j in range(i + 1, men.size()):
					var gap: float = (men[i]["at"] as Vector2).distance_to(men[j]["at"])
					if gap < wide:
						bad.append("%s seed %d: %s and %s %.2f m apart" % [name, s, men[i]["slot"], men[j]["slot"], gap])
	_check(bad.is_empty(), "nobody starts inside anybody in %d setups: %d do, %s" % [SOLID_SETUPS, bad.size(), str(bad.slice(0, 3))])


class DiceMind extends RefCounted:
	const ALONG := 0.6
	const ACROSS := 0.3

	func think(_i: int, _view, ground, dice: RandomNumberGenerator) -> Dictionary:
		return {"target": Vector2(dice.randf_range(-ALONG, ALONG) * float(ground.goal_x),
				dice.randf_range(-ACROSS, ACROSS) * float(ground.width))}


## The dice mind, keeping every view it is handed with the man it was for.
class LogMind extends DiceMind:
	var seen: Array = []

	func think(i: int, view, ground, dice: RandomNumberGenerator) -> Dictionary:
		seen.append([i, view])
		return super.think(i, view, ground, dice)


## Each man to the target the test sets for him (where he stands when it sets
## none), answering the happening the test names for him at his next think
## only; noting the step he last thought at and the news he was handed.
class PlanMind extends RefCounted:
	var targets := {}
	var thought := {}
	## Man -> the time of the happening his next think answers (used once).
	var answers := {}
	## Man -> the news his last think was handed.
	var heard := {}
	## Man -> {ball, to}: what he means to do with the ball when he has it.
	var plays := {}

	func think(i: int, view, _ground, _dice) -> Dictionary:
		thought[i] = int(view.steps)
		heard[i] = view.news
		var out := {"target": targets.get(i, view.pos_of(i))}
		out.merge(plays.get(i, {}))
		if answers.has(i):
			out["react_at"] = answers[i]
			answers.erase(i)
		return out


## Man 0 says at his third think that he answers something new then, with
## nothing having happened; his job changes at that think only when `changes`.
class JobMind extends RefCounted:
	var _changes := false
	var _thinks := 0

	func _init(changes: bool) -> void:
		_changes = changes

	func think(i: int, view, _ground, _dice) -> Dictionary:
		var out := {"target": view.pos_of(i), "job": "man", "why": "a test"}
		if i != 0:
			return out
		_thinks += 1
		if _thinks == 3:
			out["react_at"] = view.t
			if _changes:
				out["job"] = "contest"
		elif _thinks > 3 and _changes:
			out["job"] = "contest"
		return out


## From the hit-out by his ruck, the level mid (level: man -> his ruck) runs to
## where the ball comes down, answering the hit-out: where a ball in the air
## first meets the grass, where a ball on the grass stops rolling; every other
## man, and he before the hit, holds where he stands. A test stand-in for the
## mids' jobs (step C3), on "every player reads exactly where the ball will
## come down".
class ReadMind extends RefCounted:
	var level := {}
	var going := {}
	var _g := 0.0
	var _decel := 0.0
	var _free: Array = []

	func _init(g: float, decel: float, free_modes: Array) -> void:
		_g = g
		_decel = decel
		_free = free_modes

	func think(i: int, view, _ground, _dice) -> Dictionary:
		var out := {"target": view.pos_of(i)}
		if not level.has(i):
			return out
		for h in view.news:
			if str(h["kind"]) == "hitout" and int(h["i"]) == int(level[i]):
				out["react_at"] = float(h["t"])
				going[i] = true
		if going.has(i) and int(view.ball_mode) in _free:
			out["target"] = _comes_down(view.ball_pos, view.ball_vel)
		return out

	func _comes_down(p: Vector3, v: Vector3) -> Vector2:
		var flat := Vector2(v.x, v.y)
		if p.z <= 0.0 and v.z == 0.0:
			return Vector2(p.x, p.y) + flat.normalized() * flat.length_squared() / (2.0 * _decel)
		var t := (v.z + sqrt(v.z * v.z + 2.0 * _g * p.z)) / _g
		return Vector2(p.x, p.y) + flat * t


## Gives back the same intent at every think, whatever it is.
class SameMind extends RefCounted:
	var intent

	func _init(given) -> void:
		intent = given

	func think(_i: int, _view, _ground, _dice):
		return intent


## Reads its view, then spoils every number in it: counts the spoilt numbers it
## ever reads (there must be none: one man's mind never changes what the next
## man reads).
class VandalMind extends RefCounted:
	const SPOILT := Vector2(1.0e6, 1.0e6)
	var thinks := 0
	var spoilt := 0
	var spoilt_seen := 0

	func think(i: int, view, _ground, _dice) -> Dictionary:
		thinks += 1
		var here: Vector2 = view.pos_of(i)
		for j in 36:
			if view.pos_of(j) == SPOILT or view.vel_of(j) == SPOILT:
				spoilt_seen += 1
		for p in view.get_property_list():
			var name := str(p["name"])
			if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and typeof(view.get(name)) == TYPE_PACKED_VECTOR2_ARRAY:
				var a: PackedVector2Array = view.get(name)
				a.fill(SPOILT)
				view.set(name, a)
				spoilt += 1
		return {"target": here}


## A log that keeps nothing and has nothing to read: only the four calls a world
## may make of its log, each counted.
class SinkLog extends RefCounted:
	var calls := {"begin": 0, "frame": 0, "event": 0, "job": 0}

	func begin(_ground, _label, _seed, _roster) -> void:
		calls["begin"] += 1

	func frame(_t, _pos, _ball_pos, _ball_mode, _holder) -> void:
		calls["frame"] += 1

	func event(_t, _kind, _who) -> void:
		calls["event"] += 1

	func job(_t, _who, _job, _why) -> void:
		calls["job"] += 1
