# Piece 3 numbers sheet: the centre ball-up

Every number the brain uses from the umpire's throw to the first clearance kick, with its source. Each one sits in
`data/brain/` beside its source code (codes: `data/brain/sources.json`). A number with no source stays empty there and
names what is missing. In each table the rows run in build order: the ball, then the contest, then the shape.
"P1" is the centre ball-up's facts in `phases.json`; "P8" is the ground ball's.

## 1. Published

| # | Number | Value | Source | In data/brain |
|---|---|---|---|---|
| 0 | Throw-up height | about 4 m ("twice the height of your rucks and straight") | AFLQ-UMP26 | body `throw_up_height_m`; P1 |
| 13 | When a ball is gathered | he holds it or otherwise has control of it | LAWS26 | body `gathered_when` |
| 2 | Ruck's reach at full jump | 3.37-3.62 m, a check: each ruck reaches 1.333 times his height standing, each Ruck point above the No. 1 rucks' average (74.72) as if 0.115 cm taller (each point below, shorter), plus his jump | TOPEND15, DIR-2026-12-11-HIT, RUCK-RATES | body `ruck_reach_m`, `ruck_standing_reach_ratio`, `ruck_reach_per_rating_cm`, `ruck_rating_mean` |
| 3 | Ruck's jump | standing 0.70-0.78 m, running 0.85-0.91 m; the game uses the middle of each, 0.74 m and 0.88 m | AFL-RUCK13 | body `ruck_jump_standing_m`, `ruck_jump_running_m` |
| 24 | Tackle reach | about 1 m | GF26, GF21 | body `tackle_start` |
| 25 | Tackle timing | 0.5-1 s after a gather in a pack | GF26, GF21 | body `tackle_arrives_s` |
| 26 | Reaction | 0.7 s, counted from something new that changes his run (a tap, kick, handball, touch, landing, gather, his job changing); re-reckoning never restarts it | M-PC, DIR-2026-12-11-REACT | body `reaction_s` |
| 20, 45 | Shepherd | only within 5 m of the ball | LAWS26 | body `shepherd_ball_within_m` |
| 15 | First clearance kick | the first kick after the throw, as the grand final study times it (Champion Data's clearance can be a handball) | GF26, CD-GLOSS | P1 |
| - | Mids a side | 3, with the ruck the four the square allows | LAWS26, GF26 | P1 |
| 28 | Mids' nearest start | 5 m from the middle of the centre circle | LAWS26 | P1 |
| 29 | Mids' furthest start | 25 m (inside the centre square) | LAWS26 | P1 |
| 31, 32, 38 | Mids' layout, ruck's start, six a side in each 50 | as the laws and ABC say | ABC24, LAWS26 | P1 |
| 39 | Highest forward | 40-50 m from goal | SEAK23 | P1 |
| 40, 41 | Other forwards | 30-50 m from goal (2019 club examples, each with a man in the goal square), five repeat places; nobody has to start in the goal square now | AFL-WASH19, SEAK23; AFL7, LAWS26 | P1 |
| 42 | Backs | one arm's reach (0.835 m) goal side of their man, on the line from him to the middle of the goal they defend ("close", "slightly goalside"; the distance is the director's answer) | AFL-WASH19, WAFB14, DIR-2026-12-11-BACKS | P1; body `gather_reach` |
| 44 | Sweeper | about 15 m behind (clubs used to; wings now come up) | WINGART | P1 |

## 2. The spec, rulings and the game's own systems

| # | Number | Value | Source | In data/brain |
|---|---|---|---|---|
| 17 | How often bodies and the ball move | every 1/40 s (0.025 s): a setting of the game, not football; a logged frame, a think and the reaction are 4, 10 and 28 whole steps | DIR-2026-12-11-STEP | body `move_step_s` |
| 18 | Ruck's top speed | his own Speed rating: 32.5 + (Speed - 70) / 8 km/h | REPO-SPEED-SCALE, REPO-FR9 | body `ruck_top_speed` |
| 22 | Kick, handball or run under pressure | no odds: the man with it weighs each thing he can do by what it is worth in points of the next score, and does the best; the totals are checked against real ones | OSH06, DIR-2026-12-22-THINK; requirements FR-10 | `field_equity.csv`; `on_ball.json` `odds` stay empty (F8) |
| 36 | Which wing joins | before the tap both hold; after it the wing on the tap's side joins, the other holds | WINGART, REPO-FR12 | P1; WL, WR |
| 43, 50 | Each position's jobs after the throw | piece 1's job list | (per job) | `jobs.json` |

## 3. Measured from the 2026 grand final, last quarter

All 8 centre ball-ups, each number re-measured by a second reader. Method and frame times:
`docs/research/REAL_AFL_GF2026_Q4_STUDY.md` section 2.2. All cite GF26. Distances are from the ruck contest; the
middle value is in the text, the range in the data.

| # | Number | Measured | In data/brain |
|---|---|---|---|
| 0 | Throw to the ruck's hit | 1.24 s (1.12-1.45 s, 6 throws) | P1; body `throw_top_m`, `throw_top_sd_m` (fitted to it with the 2.0 m release, `throw_release_m`, an estimate) |
| 8, 7 | Where the hit comes down (the crumbing place); its speed is set by that flight, the ball still falling as it was | 1.3 m (0.75-5.03 m, 7); a check: the ruck taps it onto the run of the mid he calls, wherever that is, no harder than the hardest handball (10.4 m/s, body `handball_most_mps`; the builder's reading), so no further than about 7 m | P1 `tap_lands_m` |
| 16 | Hit to the first man holding the ball | 0.52 s (0.04-3.24 s, 8) | P1 |
| 16 | Hit to his kick or handball | 2.2 s (1.0-4.4 s, 6; 5 kicks, 1 handball) | P1 |
| 30 | Mids at the throw | 6.7 m (4.8-8.6 m, 34), on or just outside the 10 m circle | P1; C, IL, IR |
| 37 | Wings at the throw | 26.2 m (24.0-28.2 m, 15), in pairs on the square's lines | P1 |
| 30 | Rucks at the throw, and their run-in | 4.1 m (3.0-4.5 m, 8); they run in 3.4 m to take off | P1 |
| 30 | Mids by the hit | 4.4 m (2.8-7.5 m, 48); they move in 3.0 m (0.5-4.7 m) | P1; C, IL, IR |
| 37 | Wings by the hit | 24.5 m (21.6-28.7 m, 16); they creep in 1.1 m (0.5-2.7 m), then hold 23-27 m off the ball | P1; WL, WR |
| - | At the gather | the eight square players within 10 m, nobody else; a release man goal-side 4-6 m off in 3 of 8 | P1; C, IL, IR |
| 43 | Forwards after the throw | one wide frame 3.5 s after: three forward-back pairs 28-44 m from the contest; another 4.1 s after: 12-20 m, start unknown | P1; HFF (other plans: his place in the shape) |

## 4. The director's answers (question box, 9 Dec 2026)

| # | Question | His words | What goes in | Source | In data/brain |
|---|---|---|---|---|---|
| 1 | Throw drift | "A. Straight every time" | comes down within 0.3 m of the middle | DIR-2026-12-09-THROW | body `throw_drift_m` |
| 6 | Bounce | "A. Grass height"; asked again with the source corrected: "A. Synthetic-turf height" | a 2 m drop comes back 0.6-1.0 m (the AFL's test for synthetic turf, with a round ball; no ball has been measured bouncing on real grass); now and then it kicks sideways, up to 37 degrees off straight up, from the ball's tilt as it lands (followed since 12 Dec, so nothing is drawn); it keeps 45-70% of its speed along the ground (from the turf's grip on it since 12 Dec: 54% for a ball that lands with no turning, in the middle of the ways it can lie) | AFLCA18, CROSS, DIR-2026-12-09-BOUNCE | P8 `turf_test_back_m`, `turf_test_drop_m`, `bounce_up_ratio_t00` to `t90`, `bounce_kick_ratio_t00` to `t90` |
| 6 | Lone dry-day fumble | "A. Yes, now and then"; then "Find a calculation that works based on Ground Ball stats", "6 in 100 (Recommended)", "3. Wet-day formula (Recommended)" | fumbles in 100 lone pick-ups he could take clean = 6 x (1.20 - 0.60 x his ground ball gets a game / 5.96), anything above 5.96 (the 2026 top tenth) counting as 5.96: average player 4.9, Charlie Cameron 5.7, Lachie Neale 3.6. A full sprint onto the ball or a bouncing ball is past the clean pick-up limit and stays loose | DIR-2026-12-09-FUMBLE, REPO-WET-FUMBLE, REPO-GBG26 | body `lone_fumble`, `lone_fumble_rate`, `lone_fumble_scale`, `lone_fumble_full_marks` |
| 6 | Whose ground ball gets | "B. Real figure first (Recommended)" | the opening lists carry each listed player's real figure; then the game's own record, this season's from his 5th game, last season's before that; a draftee counts as average (3.76) until his 5th game | DIR-2026-12-09-GBSOURCE, REPO-GBG26 | body `lone_fumble_whose_figure` |
| - | Roll on grass | "A. 6.3 m/s a second (Recommended)" | a rolling ball loses 6.3 m/s every second, as a rugby league grubber does (13.7 m/s, aimed to stop within 15 m). Worked: the middle measured tap lands at about 1.5 m/s and rolls 0.2 m; the longest at about 6 m/s rolls 2.8 m. Hopping on along the grass after its first bounce it slows the same, each time it touches down | BALL2010, DIR-2026-12-09-ROLL | P8 |
| 6 | Clean pick-up | "B. 5 m/s" | within arm's reach (83.5 cm, 2010 draft camp) and the ball meeting his hands at 5 m/s or less (his run plus the ball's roll or drop toward him); faster, it stays loose | TOPEND10, DIR-2026-12-09-PICKUP | body `gather_reach`, `gather_speed_limit`; P8 |
| 4 | Ruck's hitting side | "B. All right-handed", reversed at 19:29: "if this will create repetitive ruck contests, reverse my verdict" | A: each ruck his own hand (real players right-handed unless a source says otherwise, new players about 1 in 10 left-handed); his level mid stands on that side | DIR-2026-12-09-HAND | `jobs.json` ruck `hitting_side`; `body.json` `left_handed_share`; P1 |
| 5 | Untouched tap off the aim | "A. Yes, a little, by Ruck rating" | lands a short way off, less for a higher Ruck rating; spread sized so Gawn's reach his mid about 32 in 100, Cameron's about 25. Replaced on 12 Dec (DIR-2026-12-12-AIM), brought back on 24 Dec: "depends on their ruck skill", sized by each ruck's real hit-outs to advantage: his palm meets the ball off its middle by 3.2 cm (one spread) at the No. 1 rucks' average, 0.03 cm less for each Ruck point above it | DIR-2026-12-09-TAP, DIR-2026-12-24-TAPSKILL, RUCK-RATES | `jobs.json` ruck `tap_aim`; body `tap_off_cm`, `tap_off_per_rating_cm` |
| 22 | Where the sixth forward starts | "A. In the goal square" | the full forward starts in the middle of the goal square, about 4.5 m out (where the 2021 tracking study drew its goal-square man) | DIR-2026-12-09-SIXTH, SEAK23 | P1 `fwd_goal_square_m`; FF |
| 8 | Win Contest at the centre ball-up | "you know the 666 rule?", then "A. 1: the high half-forward" | 6-6-6 until the throw; then the tap-side wings join (5 v 5) and a Win Contest side adds one of its two high half-forwards, the flanks (6 v 5; which one is not ruled, DIR-2026-12-11-HHF); other plans add no one | DIR-2026-12-09-CONTEST, DIR-2026-12-11-HHF (the wings: WINGART, REPO-FR12) | `adjust.json` each plan `effects.centre_ballup`; `slots.json` HFFL and HFFR P1 |

**Who wins the hit, from real records (not a question).** Champion Data hit-out win % for every ruck with 25 or more
contests a game (22 rucks in 2025, 26 in 2026), against height and weight: each extra cm of height is worth 0.8-1.0
more wins in every 100 contests; weight for height 0.1-0.2 per kg, next to nothing. Height and weight together explain
18-33% of the spread. The rest is the man himself: his Ruck rating, sized so each real ruck's record comes out.
Worked example, 2026: Ned Reeves (208 cm) won 52.7%, Tristan Xerri (201 cm) 33.9%. Seven cm at 0.8-1.0 a cm is about
6 points of that 19-point gap; Reeves's Ruck rating carries the other 13. In `jobs.json` ruck: `height_worth`,
`weight_worth`, `who_wins_hit` [RUCK-RATES]. How much Ruck and Strength each count stays empty (`weights`).

**Added 22 and 23 Dec 2026, with the DNA.**

| Number | His words | What goes in | Source | In data/brain |
|---|---|---|---|---|
| Turning at a run | "Build it (Recommended)"; "6.0 (Recommended)" | turning, speeding up and braking share one push of 6.0 m/s every second | DIR-2026-12-22-TURN, LOTU20, SOLL26 | body `bend_push_mps2` |
| A second new thing inside his 0.7 s | "Build it (Recommended)" | no number: he answers each new thing 0.7 s after it happened, and a second one never starts his clock again | DIR-2026-12-22-REACT-SECOND | body `reaction_s` |
| How much more a man does his DNA's thing | "12 for 10, measured (Recommended)" | each thing's own pull, measured with it on and off in the same moments | DIR-2026-12-22-DNA-PULL | `dna.json` `pulls` |
| Bouncing it on the run | "people have to bounce every so often, check the rules, bouncing slows their run and invites pressure" | at least every 15 m; 0.94 of his top speed while it is out of his hands; tilted 30 degrees, down 1.5 to 2 m in front. When is the builder's reading: as late as his next look round lets him, or now when a man would otherwise get to him with it out of his hands and that is worth more | DIR-2026-12-22-REAL-RULES, LAWS26, STAM23, BOUNCEWIKI | body `bounce_every_m`, `bounce_top_share`, `bounce_tilt_deg`, `run_bounce` |
| Holding the ball | "the rules of the game should be as real" | the 2026 Laws; "had his chance" is the 0.7 s of the reaction, borrowed | DIR-2026-12-22-REAL-RULES, LAWS26 | body `holding_the_ball` |
| A good interceptor | "if Howes is a good interceptor he will attempt to read where Neale is intending to pass and try to intercept it" | his Interceptors, and a back who reads the play above 58, the league's middle back (the second half is the builder's reading of "good"); right 58 to 78 times in 100 by his rating | DIR-2026-12-22-INTERCEPT, DIR-2026-12-17-DNA-LOCKED, REPO-BACKS26, ROCA11 | body `good_interceptor_rating`, `read_pass_share`, `read_pass_rating` |
| Going at a runner out of kicking range | "he would only attack Neale if he could realistically stop him with a high likelihood" | 80 in 100 to have a hand on him before he can answer, and only while the runner means to be still running with it by then (the builder's reading of "stop him"; the 80 from an official scale of likelihood words) | DIR-2026-12-22-INTERCEPT, CCICADA17 | body `sure_to_stop` |
| Going at him once he can kick the goal | "Go at Daicos (Recommended)" | no number: the nearest back weighs it up in points | DIR-2026-12-23-IN-RANGE | `jobs.json` `press` |

**Added 25 Dec 2026: a loose ball bouncing or running along ahead of a man (FR-42).**

| Number | His words | What goes in | Source | In data/brain |
|---|---|---|---|---|
| When he takes it | "players will time their grab when the ball has kicked up into an easier grabbing position" | no number: the top of the hop, unless waiting could cost his side the ball (the builder's reading) | DIR-2026-12-25-LOOSE | body `knock_on` |
| How often he drops one | "i feel like youre describing a scripted event where the ball has a 10% chance of elevating into his hands of its own volition" | no number: the ball's own bounce and his run decide | DIR-2026-12-25-LOOSE | - |
| Tapping it on | "Yes, build that" | no number: weighed against being caught with it; his Vision decides whether he spots the team-mate | DIR-2026-12-25-KNOCKON | body `knock_on` |
| How straight a tap on goes | the same answer: his Handballing | his hand meets it off its middle by 3.2 cm (one spread) at the league's middle Handballing, 0.03 cm less for each point above it: both sizes are the ruck's tap's, borrowed by the builder | DIR-2026-12-25-KNOCKON, DIR-2026-12-24-TAPSKILL | body `knock_on_off_cm`, `knock_on_off_per_rating_cm` |

## 5. Checks (measured against; they never decide a single contest)

| # | Check | Value | Source | In data/brain |
|---|---|---|---|---|
| 5 | Centre contests where a ruck jumped | 21% (2025) | AFL7, AFLRC26 | P1 |
| 9 | Hit-outs to advantage | 28.72% (2026) | RUCK-RATES | P1 |
| 34 | Taps aimed at the agreed place | 75-80% (two assistant coaches) | TW-CB | P1; RUCK |
| 35 | First handball after the tap | mostly a few metres back; back-right about 10% more | ABC24 | P1 |
| 16 | Throw to first clearance kick | 2.5-3.5 s | GF26 | P1 |
| 23 | Tackles effective | 65.8-74.3% by club | MFC-TKL | body `tackle_effective_pct` |
| 47 | 'Contested game' | a match with at least 38% of possessions from a contest | CD-ESPN26 | P8 |
| 46, 47 | 'Central' and 'transition' game | corridor 50%; defensive 50 to forward 50 22.5% | CD-ESPN26 | P5 |
| 48 | Team length and width with the ball | 71-86 m by 61-71 m | ALX19 | P4, P10 |

## 6. Still being measured (empty until counted)

| Gap | What | In data/brain |
|---|---|---|
| N3-READ | How far off a player's first guess is of where a dropping ball lands, and how that follows his Reading the play rating. No source. In the footage 5 of 134 men started off line (about 4 in 100), but it cannot split them between poor and good readers | body `read_error` |

## Not placed

- Items 19 and 21, body size and steering (the 3D view's 0.75 m and 0.45 m): `radius_m` and `avoidance_m` stay
  empty because the rules test pins them empty, and the 3D view's code is not a registered source.
- Ruling 2.20 (no goal-square start) and the 27 Nov note that a fumble at full sprint stays loose: only the 9 Dec
  and 11 Dec answers are cited as rulings; the goal-square line cites the 2026 laws and AFL7 instead.
- Measured, with no line asking for it yet: the holder's own 1.06 s before he disposes.
- Gaps this sheet answers, taken out of the register: G1-throw-height (4 m), G2-wing-in (the tap-side rule),
  G4-tackle-start (about 1 m), G7-ruck-top-speed (his own Speed rating), P1-mids-count (three and the ruck),
  G7-ball-on-turf (the bounce and the 6.3 roll), G7-gather (the ground-ball fumble formula).
  G2-mid-distance stays open for ball-ups around the ground.
