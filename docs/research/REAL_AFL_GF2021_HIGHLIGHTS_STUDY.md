# Real AFL, beat by beat: the 2021 Grand Final highlights package

**What this is.** A reference for Claude sessions working on this game's match engine, the 3D match view, the
broadcast camera and replays, and commentary text. It is the companion to
[REAL_AFL_GF2026_Q4_STUDY.md](REAL_AFL_GF2026_Q4_STUDY.md), which studies one uncut quarter. This one studies a
17:08 TV highlights package of a whole game. The director asked for it so that sessions understand real footy; it
is written for Claude, not for him.

**Source.** The official TV highlights of the 2021 AFL Grand Final, Melbourne v Western Bulldogs at Optus Stadium,
Perth (25 Sept 2021, a twilight game: the stadium clock read 7:07 PM in the third quarter, the lights were on).
Broadcaster logo: FOX. Studied from frames every 0.5 s plus a machine transcript of the commentary. Eight helpers
logged consecutive 129 s slices; this file merges them. Studied 5 Dec 2026.

**Guernseys.** Melbourne: navy with a red V, navy shorts. Western Bulldogs: their home guernsey, royal blue with red
and white hoops, white shorts (frame f01067; also seen in f00266, f00522, f01838). The helpers' brief wrongly said
the Bulldogs wore a mostly white clash guernsey. Every helper line that named a team by "white" was rechecked: the
one at 04:20 (f00522) is a Bulldog in the blue hooped guernsey, so the team was right and only the colour word was
wrong. Field umpires wear yellow/lime with a number; goal umpires wear white coats and hats.

**Result.** Melbourne 21.14 (140) d Western Bulldogs 10.6 (66). The Bulldogs led by 19 points in the third quarter.
From there Melbourne kicked 16 of the last 17 goals.

**Confidence rules.**
- Video times are mm:ss into the video. "Clock" is the scorebug game clock, counting down from 20:00.
- **Every player name is "(per commentary)" unless the text says otherwise.** Names come from the machine transcript,
  matched to guernsey numbers by timing. The only names confirmed on screen are the three set-shot name straps
  (Bontempelli #4, Fritsch #31, Langdon #15). Where a number-to-name link is weak, the text says "probably". Where
  the frames contradict the commentary, section 7 says so.
- Obvious transcript misspellings were corrected (Gorn to Gawn, Harms to Harmes, Petrarca to Petracca, Norton to
  Naughton, Bonampalli to Bontempelli, Fritch to Fritsch, Neil Bullen to Neal-Bullen, Macdonald to McDonald, Lockie to
  Lachie, Hannah to Hannan). Nothing else was changed.
- Commentary is paraphrased. It is copyrighted and this repo is public: no transcript lines, and only rare fragments
  of two to four words. The Melbourne club song plays over the end of the video; it is mentioned, never quoted.
- TV stat panels and name straps are facts and are recorded as their numbers.
- Distances are estimates from the picture. "Not visible" means the helpers could not see it.

---

## 1. What this video is, and what it is not

**It is a highlights package, not a match.** About 14 minutes of the game's 80 minutes of running clock are on
screen (estimate: the sum of the clock spans the helpers logged). The editor kept goals and cut almost everything
else. So:

| | Real game | This package |
|---|---|---|
| Goals | 31 | 23 shown (74%) |
| Behinds | 20 | 0 shown. Every behind was cut; they appear only as scorebug changes between clips |
| Goals per minute of game clock | about 0.4 | about 1.7 per minute of clock shown (about four times real) |
| Centre bounces | 31 goals + 4 quarters = 35 | 7 shown, most of them only because a goal followed within 15 s |
| Ball-ups and throw-ins | many | 2 ball-ups shown, plus one throw-in wait |
| Dead time after a goal | 50-58 s every time (2026 study) | 5-15 s, then a hard cut |
| Failed attacks | most attacks fail | almost none shown: nearly every live clip ends in a goal |

**Never read pace, goal rate, scoring shot ratio or possession counts from this video.** A session that copied its
tempo would make a game where the ball goes end to end and scores every 45 seconds.

**What it is good for:**
- How goals are actually kicked: set shots against general-play goals, crumbs, snaps, soccer goals, goal-line
  scrambles, a goal after the siren. Twenty-three examples, more than any single quarter gives.
- Set-shot routines, the man on the mark, and how long the clock runs during them.
- Celebrations, and how the beaten side stands.
- The shape of a goal's lead-up: what happened in the 3-15 s before each goal.
- Broadcast grammar: the scorebug, goal-umpire insets, replays with live insets, stat panels, name straps, the
  full-time bar.
- The score flow of a comeback that became a blowout.

**What the 2026 uncut quarter shows better:** stoppage counts, how long the ball stays locked in, possession chains
that go nowhere, behinds, kick-ins, the 50-58 s goal-to-bounce wait, the share of contested marks held, tempo, and
how a close game slows at the end.

---

## 2. Score flow

### 2.1 By quarter (as the scorebug shows it)

| Break | Melbourne | Bulldogs | How sure |
|---|---|---|---|
| Quarter time | 4.5 (29) | 1.2 (8) | The last Q1 clip ends at 4.3 (27) with 5:30 left; the first Q2 clip, 9 s into Q2, shows 4.5. The two behinds almost certainly came in Q1 |
| Half time | 5.9 (39) or 5.10 (40) | 7.4 (46) or 7.5 (47) | The last Q2 clip ends at 5.9 v 7.4 with 0:31 left; the first Q3 clip (18:40) shows 5.10 v 7.5. One behind each came in that gap; which quarter is not shown |
| Three-quarter time | 12.11 (83) | 9.5 (59) | Firm: the score at 0:15 of Q3 and at 19:48 of Q4 is the same |
| Full time | 21.14 (140) | 10.6 (66) | The full-time bar, 16:50 |

Quarter by quarter from those: Q4 was Melbourne 9.3 to the Bulldogs 1.1. Melbourne's third quarter: 7.1 or 7.2
to the Bulldogs' 2.1 or 2.0, with the Bulldogs' two goals coming in the first nine minutes.

### 2.2 Every goal

S = shown in the video. C = cut (inferred from the scorebug). Clock is the clock at the kick where it was seen.

| # | Video | Q, clock | Team | Kicker | How it came | Score after |
|---|---|---|---|---|---|---|
| 1 | 01:44 | Q1 ~15:00 | MEL S | Petracca (#5) | Turnover at the arc after a spilled pack mark; two quick handballs; drop punt on the run, 40-45 m | 1.2 (8) v 0.0 |
| 2 | - | Q1 15:00-09:05 | MEL C | not shown | | 2.3 (15) v 0.1 (1) |
| 3 | 02:14 | Q1 ~08:50 | WB S | Smith (per commentary; number ends in 7, the name on his back partly reads SMITH, f00276) | Aerial contest inside 50 spilled; he gathered 1 s later past a diving defender and kicked on the run from close range | 2.3 v 1.1 (7) |
| 4 | 02:48 | Q1 ~07:08 | MEL S | Spargo | Ground ball at the boundary in the forward pocket; soccered off the ground as a Bulldog dived; it bounced through the goal square | 3.3 (21) v 1.1 |
| 5 | 03:18 | Q1 ~05:32 | MEL S | Fritsch (#31) | A Bulldog's mark came free (why: not visible); Fritsch gathered, stepped one man and kicked on the run from about 40 m | 4.3 (27) v 1.2 (8) |
| 6 | 03:55 | Q2 ~19:21 | WB S | Treloar (#1) | Long kick inside 50, pack spilled about 30 m out, 4 s loose ball among 14 players, snap out of the pack | 4.5 v 2.2 (14) |
| 7 | 04:32 | Q2 ~17:20 | WB S | Treloar (#1) | Long kick inside 50, pack of 7 spilled, 3 s of knock-ons, snap on the turn from 15-20 m while wrapped in a tackle | 4.6 (30) v 3.2 (20) |
| 8 | 04:56 | Q2 ~17:01 | WB S | #33 (no name in commentary) | 13 s from the centre bounce: tap, ground ball, two handballs, long kick, spilled contest, crumb, kick on the run | 4.6 v 4.2 (26) |
| 9 | 05:40 | Q2 ~15:12 | MEL S | Ben Brown (#50) | Set shot after a contested overhead pack mark of 6, about 45 m | 5.6 (36) v 4.3 (27) |
| 10 | - | Q2 15:06-09:34 | WB C | not shown | | 5.7 (37) v 5.3 (33) |
| 11 | 06:22 | Q2 ~08:51 | WB S | Lachie Hunter (#7) | Set shot from a free kick for a high tackle (Spargo, per commentary), 40-45 m, straight. Bulldogs take the lead | 5.7 v 6.3 (39) |
| 12 | 07:23 | Q2 ~00:40 | WB S | Bontempelli (#4, name strap) | Set shot after a contested pack mark of 9 near the boundary, 45-50 m, slight angle | 5.9 (39) v 7.4 (46) |
| 13 | 08:03 | Q3 ~18:12 | WB S | Johannisen (#39) | Free kick at the base of the post after a goal-square contest (reason not shown; replays fit in-the-back), 10-15 m, tight angle | 5.10 (40) v 8.5 (53) |
| 14 | 09:06 | Q3 ~11:16 | WB S | Bontempelli (#4) | Forward-50 ball-up kept in for 18 s: hit-out to Melbourne, knocked down, handball chain through tackles, run-on kick 35-40 m. Lead 19 | 5.10 v 9.5 (59) |
| 15 | 09:56 | Q3 ~08:48 | MEL S | Fritsch (#31) | Leading mark toward the boundary pocket, about 45 m set shot. First of Melbourne's run | 6.10 (46) v 9.5 |
| 16 | 10:26 | Q3 ~08:30 | MEL S | Fritsch (#31, by number; commentary names no kicker) | 12 s from the centre bounce: Oliver handball, Petracca long kick, pack at the top of the square spilled, snap first touch from 15 m | 7.10 (52) v 9.5 |
| 17-18 | - | Q3 08:25-00:59 | MEL C | not shown | Two goals and a behind | 9.11 (65) v 9.5 |
| 19 | 10:47 | Q3 ~00:52 | MEL S | Petracca (#5) | Ground ball 30-40 m out after a 4 v 4 contest spilled; stepped one man and soccered it along the ground; it rolled through | 10.11 (71) v 9.5 |
| 20 | 11:43 | Q3 ~00:33 | MEL S | Sparrow (#32) | Centre clearance (Petracca to Oliver, long kick), then a goal-line wrestle; how it crossed the line: not visible | 11.11 (77) v 9.5 |
| 21 | 12:10 | Q3 ~00:20 | MEL S | #13, Oliver by number (f01456, f01464); commentary names no kicker | Centre bounce, knock-on, two handballs, run to the arc and a long kick on the run from about 50 m | 12.11 (83) v 9.5 |
| 22 | 12:56 | Q4 ~19:08 | MEL S | Ben Brown (#50) | Set shot from a free kick in the pocket after a two-on-one contest (reason not visible), 25-40 m | 13.11 (89) v 9.5 |
| 23 | 13:51 | Q4 ~18:09 | MEL S | Fritsch (#31, name strap) | Set shot after a one-on-one contested mark, near the arc | 14.11 (95) v 9.5 |
| 24 | - | Q4 18:02-13:24 | MEL C | not shown | Plus a behind each | 15.12 (102) v 9.6 (60) |
| 25 | 14:52 | Q4 ~12:23 | MEL S | Langdon (#15, name strap) | Set shot from a tight angle after a low sliding mark just inside the boundary. Commentary: Melbourne's 11th straight goal | 16.12 (108) v 9.6 |
| 26 | - | Q4 12:19-06:49 | MEL C | not shown | Plus a behind | 17.13 (115) v 9.6 |
| 27 | ~15:13 | Q4 ~06:33 | WB S | Treloar (per commentary only; see section 7) | Weightman broke a tackle on the boundary; the ball went to a lone runner about 35 m out, who goaled | 17.13 v 10.6 (66) |
| 28 | 15:37 | Q4 ~06:03 | MEL S | Salem (#3), probably | Loose ball 30-40 m out, two tackles broken, a snap that bounced through | 18.13 (121) v 10.6 |
| 29-30 | - | Q4 05:55-00:41 | MEL C | not shown | Two goals and a behind | 20.14 (134) v 10.6 |
| 31 | 16:36 | Q4 after the siren | MEL S | Tom McDonald (#25) | Set shot about 30-40 m; mark or free not clear. The siren went while he held the ball | 21.14 (140) v 10.6 |

**Count.** Melbourne 21 goals: 14 shown, 7 cut. Bulldogs 10 goals: 9 shown, 1 cut. Behinds: Melbourne 14, Bulldogs
6, none shown. All agree with the final score.

### 2.3 What each cut skipped

Only scorebug and clock jumps reveal these.

| Video | Clock jump | Score jump | Skipped |
|---|---|---|---|
| 01:20 | Q1 18:54 to 15:24 | 0.0 to 0.2 v 0.0 | MEL 0.2 |
| 01:58 | Q1 14:55 to 09:05 | 1.2 v 0.0 to 2.3 v 0.1 | MEL 1.1, WB 0.1 |
| 02:27 | Q1 08:46 to 07:32 | none | about 1:14 of play |
| 03:01 | Q1 07:05 to 05:53 | WB 1.1 to 1.2 | WB 0.1 |
| 03:28 | Q1 05:30 to Q2 19:51 | MEL 4.3 to 4.5 | MEL 0.2, the quarter-time break, the Q2 opening bounce |
| 04:02 | Q2 19:21 to 17:50 | MEL 4.5 to 4.6 | MEL 0.1 |
| 05:07 | Q2 16:56 to 16:05 | WB 4.2 to 4.3 | WB 0.1 |
| 05:49 | Q2 15:06 to 09:34 | 5.6 v 4.3 to 5.7 v 5.3 | WB 1.0, MEL 0.1 |
| 06:32 | Q2 08:47 to 05:30, then 01:37 | 5.7 v 6.3 to 5.9 v 6.4 | MEL 0.2, WB 0.1 |
| 07:17 | Q2 01:02 to 00:44 | none | most of Bontempelli's set-shot routine |
| 07:32 | Q2 00:31 to Q3 18:40 | 5.9 v 7.4 to 5.10 v 7.5 | MEL 0.1, WB 0.1, half time |
| 08:27 | Q3 18:06 to 11:44 | none | 6:22 with no score |
| 09:15 | Q3 11:10 to 09:31 | none | 1:39 |
| 10:39 | Q3 08:25 to 00:59 | 7.10 to 9.11 | MEL 2.1 |
| 12:19 | Q3 00:15 to Q4 19:48 | none | three-quarter time and the Q4 opening bounce |
| 13:38 | Q4 18:37 to 18:21 | none | 16 s of Fritsch's set-shot routine |
| 14:01 | Q4 18:02 to 13:24 | 14.11 v 9.5 to 15.12 v 9.6 | MEL 1.1, WB 0.1 |
| 14:34 | Q4 12:51 to 12:40 | none | 11 s of Langdon's routine |
| 14:56 | Q4 12:19 to 06:49 | 16.12 to 17.13 | MEL 1.1 |
| 15:22 | Q4 06:28 to 06:16 | none | the centre bounce after the Bulldogs' goal |
| 15:45 | Q4 05:55 to 00:41 | 18.13 to 20.14 | MEL 2.1 |

Shorter walk-back cuts inside set shots (about 15 s for Brown in Q2, about 8 s for Hunter) are not listed.

---

## 3. The scorebug and the clock

**Layout.** Bottom left. A gold box with the quarter ("1ST" to "4TH") above the clock. Then two rows: Melbourne
(top) and the Bulldogs (bottom), each with club logo, goals, behinds, total. At the start of the game the clock slot
shows "1ST QTR" and an AFL logo before the clock appears.

**The clock counts down from 20:00** and shows time left in the quarter. It is the running clock, so real quarters
last longer than 20 minutes of video.

**What stops it** (as far as this package shows):
- A goal. The clock runs on 4-5 s after the ball crosses the line (Q2 17:20 to 17:15; Q4 19:07 to 19:03), stops at
  the goal umpire's signal, and holds until the next centre bounce.
- The ball going out of bounds (Q1 18:54, held through a 9 s wait for the throw-in).
- A ball-up called on a pinned ball (Q3 11:34: held about 10 s of video, restarted 11:33 as the ball went up).

**What does not stop it:**
- Set-shot routines. Brown Q2 about 35 s of clock from mark to kick; Hunter about 25 s from free to kick;
  Bontempelli about 22 s; Fritsch Q3 about 33 s (9:21 to 8:48); Brown Q4 about 16 s from the free; Fritsch Q4
  about 35 s (18:44 to 18:09, 16 s of it cut); Langdon about 39 s (13:02 to about 12:23, 11 s of it cut);
  McDonald at least 23 s, and the siren went before he kicked.
- Replays shown during play. In Q4 the replay of Brown's free ran with the live clock (19:24 to 19:17).
- Free kicks. The free kick's set-up runs into the set-shot routine with the clock going.

**The score updates late.** The scorebug changes 3-5 s after the ball goes through, after the goal umpire's
signal, usually during the crowd shot. Example: Treloar's late goal crossed at about 15:13.5; the bug read
10.6 at 15:18-15:19 (f01838 shows the change in progress).

**At the siren** the clock is replaced by an AFL/Toyota logo (16:23.5). A full-time bar runs across the bottom of
the screen: MELBOURNE 21 14 140 | FULL TIME | WESTERN BULLDOGS 10 6 66.

---

## 4. Beat log

Format: video time (Q, clock). MEL = Melbourne, WB = Western Bulldogs. REPLAY marks replays. Names per commentary
unless noted (see the confidence rules).

### First quarter (video 00:00-03:28)

- 00:00-00:03 (20:00): Opening centre bounce by umpire #9, who steps back as he releases. Four midfielders a side at
  the square. Gawn (#11) in the ruck; the hit-out result is not visible.
- 00:03-00:12 (19:58-19:50): The ball goes to ground in the circle. 4-6 players on the ground or tackling within
  5 m. Gawn picks it up, a MEL player is tackled as he gets it, Oliver (#13) handballs out and is caught in a good
  tackle. Every gather is met by a tackle within about 1 s.
- 00:12-00:17 (19:50-19:45): A scuffle over a player holding the ball on the ground; Liberatore (WB #21) pushes MEL
  players off. Umpire #9 arrives within 3 m and holds one arm out (f00033): a free kick. Direction and reason not
  settled (section 7).
- 00:17-00:48 (19:45-19:14): WB attack. The whole 36 players sit inside about half the ground. A contested mark in
  the WB forward pocket spills (Petracca beside it); a ground scramble of 8-10 within 10 m. A WB player takes an
  uncontested chest mark with nobody within 5 m; a MEL defender arrives 1-2 s later to stand the mark. WB chip
  along the boundary.
- 00:48-01:03 (19:13-18:59): Oliver takes an intercept mark in a 3-player contest at the boundary. MEL switch
  wide. Commentary notes Gawn sitting behind the ball as the deepest MEL defender between stoppages.
- 01:03-01:20 (18:59-18:54 held): McDonald (MEL #25) gathers near the boundary; Cordy (WB #12) wraps him within
  about 1 s and drives him along the line; the ball rolls out. No free. The clock stops. A COMMENTATORS graphic
  fills the wait. 80 s of unbroken play from the bounce, the longest uncut stretch in the package.
- **Cut** (MEL 0.2 skipped).
- 01:20-01:44 (15:24-15:00): MEL long kick forward. Pack of 6-7 at the arc spills (Brown could not hold it);
  scramble with about 12 players within 10 m; a WB player appeals with both arms up, nothing paid. Treloar (WB #1)
  gathers and handballs to Dunkley (WB #5), who is pressured at once and spills it. Rivers (MEL #24) picks up,
  handball to Salem, short handball to Petracca, who runs on and kicks a drop punt from 40-45 m: **GOAL MEL**, 1.2.
  Turnover to goal in under 3 s.
- 01:44-01:58 (15:00 then held 14:55): Goal-umpire inset (picture in picture). MEL hugs, Gawn joins. Crowd shots.
  The bug updates at 01:49.
- **Cut** (MEL 1.1, WB 0.1 skipped).
- 01:58-02:14 (09:05-08:50): A wing kick toward the WB 50. About 30 players within 60 m of the drop. A 3-4 player
  contest at the arc spills; Liberatore comes out of the scramble with three team-mates spare on the outside. A
  second aerial contest inside 50 spills; a MEL player (probably Lever) is hurt. A blond WB player gathers 1 s
  after the spill as MEL #15 dives and misses by about a metre, and kicks on the run from close range: **GOAL WB**
  (Smith), 1.1.
- 02:15-02:27 (08:46 held): Fist-clenched roar, hugs, a trainer with water, the goal-umpire inset, WB fans. The hurt
  MEL player stays on hands and knees for over 10 s. About 11 s of aftermath for about 6 s of play.
- **Cut** (1:14 of play, no score).
- 02:27-02:43 (07:32-07:16): FREE KICKS graphic MEL 5, WB 3. A wing contest on the boundary spills; Gawn gathers
  and kicks long at once under chase. WB #34 and MEL #36 run side by side for 3 s to the pocket; WB #34 gathers on
  the line next to the seated boundary umpire, handball, handball.
- 02:43-03:01 (07:15-07:05): A 4 s contest along the boundary in WB's defensive 50. Spargo (MEL, blond mullet)
  soccers it off the ground as a WB player dives; it bounces through the goal square past a defender: **GOAL MEL**,
  3.3. WB players stand hands on hips.
- **Cut** (WB 0.1 skipped).
- 03:01-03:15 (05:53-05:40): A 13 s unbroken wide shot of a scrappy chain from one 50 to the other, mostly on the
  ground: 8-10 within 15 m, soccers and knock-ons more than possessions, players diving.
- 03:15-03:28 (05:40-05:30 held): A WB player's overhead mark comes free as Fritsch (MEL #31) arrives from behind
  (why: not visible). Fritsch gathers, steps around WB #34 and kicks on the run from about 40 m: **GOAL MEL**, 4.3.
  He points to the crowd.

### Second quarter (video 03:28-07:32)

- **Cut** (MEL 0.2, quarter time, the Q2 opening bounce).
- 03:28-03:48 (19:51-19:33): Jostling before a centre bounce. Umpire #32 bounces very high (two to three times
  player height). 12-14 players at the circle. Clearance kicked long; a one-on-one at the arc spills; a WB handball
  chain; WB #7 kicks long inside 50.
- 03:48-04:02 (19:33-19:21 held): A pack about 30 m out is punched to ground. About 14 players within 15 m, bodies
  down, the ball loose for 4 s. Treloar snaps out of the pack: **GOAL WB**, 2.2. Mobbed.
- **Cut** (MEL 0.1).
- 04:02-04:20 (17:50-17:32): WB out of defence. A one-on-one at the boundary (WB #5 v MEL #24) spills; WB #5
  gathers while a MEL player dives at his legs and misses; a chaser 3 m behind never closes. A blond WB runner gets
  away from a chaser who lays a hand on him as he disposes. A WB player picks up a loose ball near the arc with
  nobody within 5 m (f00522) and kicks long inside 50.
- 04:20-04:40 (17:26-17:15): Behind-the-goals shot as 8-10 players drift to the drop over 4 s. A pack of 7 does
  not mark; off-ball grappling; the ball knocked along the ground for 3 s; a WB player goes down in a tackle and
  it squirts out. Treloar gathers in traffic, MEL #3 within a metre, and snaps on the turn from 15-20 m while
  wrapped: **GOAL WB**, 3.2. A MEL player appeals for holding the ball; nothing paid.
- 04:40-04:57 (17:14-17:01): Centre bounce, four a side, wingers in pairs. Martin (WB) v Gawn. Tap to ground among
  6 players; ground ball, handball to Treloar, who runs out of the square with chasers 2-3 m behind and not
  closing; handball to a runner; an unpressured long kick inside 50. A contest spills; WB #33 crumbs it 2 m from a
  defender, steps to his left side and kicks on the run: **GOAL WB**, 4.2. 13 s of clock from bounce to goal; no
  mark in the chain.
- 04:57-05:07 (17:00-16:56): #33 roars; GOAL ribbon around the stadium fascia; WB fans in costume.
- **Cut** (WB 0.1).
- 05:07-05:20 (16:05-15:53): A boundary contest spills into a 7-player scramble; MEL #6 gathers and kicks down the
  line. CONTESTED MARKS graphic MEL 2, WB 1.
- 05:20-05:42 (15:52-15:10): MEL kick inside 50. Brown (#50) takes a contested overhead mark in a pack of 6, Gawn
  in it. The umpire signals the mark with one arm out. REPLAY with a live inset of Brown holding the ball. MARKS
  INSIDE 50 graphic MEL 4, WB 0. About 15 s of the walk-back cut. Set shot from about 45 m, one WB player on the
  mark, about 22 players inside 50, a 4-6 step run-up: **GOAL MEL**, 5.6. About 35 s of clock from mark to kick.
- **Cut** (WB 1.0, MEL 0.1).
- 05:49-06:06 (09:34-09:22): TIME IN FRONT graphic: MEL 43:31, WB 0:00. Close-ups at a ball-up 60 m out. Throw-up
  by umpire #9; WB #44 v Gawn; 16-18 players within 15 m; 6 s of scrambling, handballs and dives. Hunter (WB #7)
  gathers and is tackled from behind by Spargo (MEL #9); both go to ground. Free kick for a high tackle (the
  reason comes from the commentary; the signal is not visible). Spargo sits holding his head.
- 06:06-06:20 (09:22-09:05): REPLAY from two ground-level angles: Hunter drops low as the tackle comes in, which
  fits the commentary's point that the tackler did not expect him to go low. A graphic wipe out of the replay.
- 06:20-06:32 (08:56-08:47): About 8 s of walk-back cut. Set shot 40-45 m, close to straight, one MEL player on the
  mark with both arms up: **GOAL WB**, 6.3. The Bulldogs lead for the first time, 39 to 37. Fans in mullet wigs.
- **Cut** (MEL 0.2, WB 0.1). A shot of a WB player on the bench with a physio, doctor and trainer.
- 06:38-06:48 (01:37-01:27): A wing contest, nobody marks; Brown fumbles and dives on it; a 6 s scramble of 8-12
  players inside a 15 m circle; WB #37 handballs as he is tackled.
- 06:48-07:08 (01:27-01:11): One-on-one at the boundary: Gawn v English (WB), no mark. Free kick to English for a
  push in the back (per commentary; the arm signal is not in frame). Gawn spreads both arms in protest. FREE KICKS
  graphic MEL 10, WB 7. WB then chip and switch for about 10 s, players 10-30 m apart, nobody tackled.
- 07:08-07:32 (01:11-00:31): Bontempelli (WB #4) takes a contested overhead pack mark among about 9 near the
  boundary, umpire about 15 m off; MEL players crowd him. Name strap: 4. MARCUS BONTEMPELLI, DISPOSALS 12,
  CONTESTED POSSESSIONS 8, TACKLES 1, CLEARANCES 3, GOALS 1. 18 s of clock cut. Set shot 45-50 m, slight angle, the
  ball in the air about 3 s: **GOAL WB**, 7.4. He roars and claps; a trainer with water.

### Third quarter (video 07:32-12:19)

- **Cut** (MEL 0.1, WB 0.1, half time).
- 07:32-08:01 (18:40-18:12): WB end to end. A runner kicks down the wing with a chaser 1 m behind; Hunter to
  Naughton; Smith and Treloar on the boundary; a long ball to the goal square. At the post Bontempelli and another
  WB player leap over Brown; a pile at the base of the post; Bontempelli on the ground, palms up. Umpire #8 runs in
  and pays a free kick to Johannisen (WB #39). The reason is not stated on screen. MEL players protest with arms out.
- 08:01-08:27 (18:12-18:06 held): Kick from 10-15 m on a tight angle: **GOAL WB**, 8.5. LED boards switch to GOAL
  with the Bulldogs logo. REPLAY twice: ground level behind the goals, then a camera on top of the goalpost. Both
  show #39's chest on MEL #17's back as they ran to the post, which fits a free for in-the-back (inferred, not
  confirmed).
- **Cut** (6:22, no score).
- 08:27-08:47 (11:44-11:34 held): Salem (MEL #3) drops a mark he should have taken (per commentary), a WB player
  dives at his legs, Liberatore tackles him to ground, and the ball is pinned under about 6 bodies within 3 m.
  Umpire #9 arrives about 4 s later. No free; a ball-up 25-30 m from the Bulldogs' goal. The package spends 8 s on
  the set-up: about 30 of 36 players within 25 m, a one-on-one pair standing hands on hips at the top of the goal
  square, MEL #4 held 15 m back. INSIDE 50s LAST 10 panel: 8 of the last 10 to the Bulldogs. Commentary stat: the
  Bulldogs' last 21 inside 50s produced 7.3, Melbourne's one goal and seven behinds.
- 08:47-09:15 (11:34-11:10): Throw-up. Gawn wins the tap; Harmes (MEL #4, the player held back) gathers and tries
  to clear, but a WB player knocks it down one-handed. Then 12 s of WB handballs and ground balls along the arc with
  4-6 of each team within 10 m and 2-3 players down at any moment. Gawn's arm-up appeal for holding the ball is not
  paid. Tackled WB #34 handballs to Bontempelli, who runs onto it and kicks from 35-40 m with two defenders 2-4 m
  away: **GOAL WB**, 9.5. Lead 19. About 18 s of clock from ball-up to goal, the ball never leaving the 50, no mark.
- **Cut** (1:39). The MEL coach on the bench in a headset; a WB player face down being treated behind him; the WB
  coach writing in the box.
- 09:24-09:41 (09:30-09:14): A wing contest spoiled to ground; MEL win it back. Harmes runs and kicks long into
  space toward the pocket. Fritsch leads to the boundary and marks; nearest defender about 3 m behind.
- 09:41-10:07 (09:01-08:42 held): REPLAY of the mark with a live inset of Fritsch bent over the ball. MARKS INSIDE
  50 graphic MEL 6, WB 3. Set shot about 45 m, slight angle, WB #6 on the mark: **GOAL MEL**, 6.10. Commentary
  calls it perhaps the most important goal of his career.
- 10:07-10:31 (08:42-08:25): GOALS LAST 10 panel: 8 of the last 10 to the Bulldogs. Centre bounce (clock restarts
  8:41). Ball to ground; Oliver (MEL #13) gathers while tackled and handballs out; Petracca runs and kicks long. A
  pack at the top of the goal square spills; Fritsch crumbs and snaps first touch from about 15 m, two defenders
  within 2 m; it bounces through: **GOAL MEL**, 7.10. 11-12 s from bounce to goal, five disposals or fewer.
- 10:36-10:39 (08:25): MEL fans; a banner with FRITSCH on it.
- **Cut** (MEL 2.1; Melbourne now lead).
- 10:39-11:23 (00:59-00:47 held): A long kick to a 4 v 4 contest 35-40 m out near the boundary spills; two WB
  players go to ground. Petracca gathers with WB #5 within a metre, steps him and soccers it along the ground with
  his left foot from 30-40 m. WB #37 chases it back but cannot reach it: **GOAL MEL**, 10.11. A 15 s close-up of
  Petracca, then a 6 s REPLAY from three angles (ground level, wide, behind the posts).
- 11:23-11:52 (00:47-00:30): Centre bounce shot from high overhead, 5.5 s of set-up shown. Petracca and Bontempelli
  head to head. About 4 s of dispute among 9-10 players; Petracca handballs to Oliver, who runs 1.5 s with chasers
  3-5 m behind and kicks long. A pack at the arc, then a one-on-one wrestle on the goal line (WB #12 v MEL #32):
  the ball spills over the line, **GOAL MEL** (Sparrow), 11.11. The three-goal lead at three-quarter time is
  already in sight.
- 11:56-12:19 (00:30-00:15): GOALS LAST 10 panel: six Melbourne goals in a row at the top. Bounce; the ball stays on
  the ground; MEL #6 knocks it forward; two handballs in about a second (#6 to Viney #7 to Oliver #13); Oliver runs
  to the arc and kicks long on the run under a 2 m chase (f01456, clock 00:22): **GOAL MEL**, 12.11. He points to
  the sky (f01464). Three goals in about 39 s of clock, two straight from centre bounces.

### Fourth quarter (video 12:19-17:08)

- **Cut** (three-quarter time and the Q4 opening bounce; the clip joins 12 s in).
- 12:19-12:47 (19:48-19:17): Neal-Bullen (#30) runs and kicks along the ground into the path of Sparrow, who
  gathers at speed with chasers within 2 m and kicks inside 50. In the pocket Brown is contested by two WB
  defenders; the ball spills and he ends up on the ground. A REPLAY with a live inset of Brown holding the ball:
  a free kick to him. The reason and the signal are not visible. The clock keeps running through the replay.
- 12:48-13:08 (19:17-19:03 held): Brown rubs his head, then a set shot from 25-40 m (estimates differ), slight angle,
  a 4-6 step run-up: **GOAL MEL**, 13.11, his third. Commentary: 30 points, a long way back. A 1.5 s shot of the WB
  coach looking down.
- 13:08-13:38 (19:03-18:37): Centre bounce from a high end-on camera. GOALS LAST 10 panel: 8 of the last 10 to
  Melbourne. Petracca gathers among 6 players within 5 m, Bontempelli dives and misses, Petracca breaks clear. About
  30 s of unbroken wing play: quick kicks and handballs (Langdon, Salem, Petracca, Spargo), Petracca handballs with
  WB #34 a metre away, a blond MEL player kicks inside 50. Fritsch takes a one-on-one contested mark in front of
  WB #10.
- 13:38-14:00 (18:37 cut to 18:21, then 18:02): Name strap: 31. BAYLEY FRITSCH, DISPOSALS 9, TACKLES 0, MARKS
  INSIDE 50 2, SCORE 4.1, SCORE INVOLVEMENTS 5. He bends over breathing. About 7 WB and 5 MEL players stand loosely
  inside 50. Set shot near the arc, slightly off centre: **GOAL MEL**, 14.11, his fifth (per commentary). He tugs his
  jumper and points to the crowd.
- **Cut** (MEL 1.1, WB 0.1).
- 14:01-14:33 (13:24-12:51): A ball nearly goes over the line on the wing; Pickett (MEL #36) regains it, a WB
  player dives and misses, Pickett runs, bounces and kicks. Fritsch gathers in the pocket, steps one man and kicks
  short to Langdon (MEL #15), who takes a low sliding mark right on the boundary line. WB #42 appeals with arms out;
  the mark is paid.
- 14:34-14:56 (12:51 cut to 12:40, then 12:19): Name strap: 15. ED LANGDON, DISPOSALS 12, DISPOSAL EFFICIENCY 83%,
  CONTESTED POSSESSIONS 6, UNCONTESTED POSSESSIONS 7, METRES GAINED 302. Set shot from a tight angle in the pocket:
  **GOAL MEL**, 16.12. Commentary: 11 goals in a row, a 48-point lead. About 43 s of clock from mark to score with two
  hidden cuts.
- **Cut** (MEL 1.1).
- 14:56-15:21 (06:49-06:28): WB come out of defence; WB #31 picks up one-handed on the wing as a MEL player dives
  and misses. Hannan (WB) kicks along the boundary as MEL #1 closes to a metre, arms out; the kick still gets away.
  Weightman (WB #19) gathers through a tackle that slides off (f01823), with Treloar (WB #1) running beside him; MEL
  #14 closes face on (f01825). Then a lone Bulldog about 35 m out, nobody within 10 m (f01827), and the ball goes
  through: **GOAL WB**, 10.6. Commentary has Weightman giving it to Treloar. Muted celebration; MEL players with
  hands on heads (f01833, f01838). The Bulldogs' only shown chain of the quarter: about 16 s of clock, defence to
  goal, no cuts.
- **Cut** (the centre bounce after the goal; clock 06:28 to 06:16).
- 15:22-15:44 (06:16-05:55): A long kick ahead of Jackson; Cordy (WB) spoils from the side. A MEL player gathers and
  is dived on; 3-4 players in a pile; the umpire 10 m away lets it go. A one-handed MEL gather, handball as tackled,
  both down. Salem (MEL #3, bleached hair) gathers, is grabbed from behind and breaks the tackle (f01869), and snaps
  with a WB player a metre away, arms out. It bounces in the square and goes through with a defender chasing it to
  the line: **GOAL MEL**, 18.13. Four seconds from first gather to shot, through two tackles.
- **Cut** (MEL 2.1).
- 15:45-16:24 (00:41-siren): A decided game: 20-25 players spread and jogging. Oliver is tackled front-on, stays up
  and spins with three WB players within 3 m; the umpire raises both arms (meaning not visible); Oliver handballs.
  A kick inside 50. McDonald (MEL #25) ends up with the ball 30-40 m out (mark or free not clear, f01927 shows a WB
  player grabbing him) and walks back. A dissolve. He stands still with the ball while the clock runs 00:12 to
  00:03. WB #13 stands the mark with both arms straight up. The siren goes (16:23.5) with the ball still in his
  hands. Commentary says Melbourne's long premiership drought is over.
- 16:25-16:42: MEL players celebrate before the kick; one jumps on Gawn's back; the coaches' box fist-pumps. The edit
  then shows the kick itself, out of order: routine, crouch, walk in, kick (16:36). **GOAL MEL** after the siren,
  21.14 (140). Bench and staff sprint on.
- 16:42-17:08: Bug updates 16:42.5. A pile with Salem underneath; the whole squad runs on; full-time bar at 16:50.
  Piles and players on each other's backs. Bulldogs sit or crouch alone on the turf, some walking through the
  Melbourne group. The Melbourne club song plays under the pictures from about 16:18. The video ends on close-ups of
  beaten Bulldogs.

---

## 5. Patterns

### 5.1 Goals

**Set shot or general play** (23 goals shown):

| How | MEL | WB | Total |
|---|---|---|---|
| Set shot after a mark | 4 (Brown Q2, Fritsch Q3, Fritsch Q4, Langdon) | 1 (Bontempelli Q2) | 5 |
| Set shot after a free kick | 1 (Brown Q4) | 2 (Hunter, Johannisen) | 3 |
| Set shot, mark or free unclear | 1 (McDonald) | 0 | 1 |
| Kick on the run in open play | 3 (Petracca Q1, Fritsch Q1, Oliver Q3) | 3 (Smith Q1, Bontempelli Q3, Treloar Q4) | 6 |
| Crumb or snap out of a pack or tackle | 2 (Fritsch Q3, Salem Q4) | 3 (Treloar x2, #33) | 5 |
| Soccer off the ground | 2 (Spargo, Petracca) | 0 | 2 |
| Goal-line scramble | 1 (Sparrow) | 0 | 1 |

- Nine of 23 were set shots; 14 came from general play. Of the 14, at least 10 started from a spilled marking
  contest or a ground ball.
- **The run-up to a goal is short.** Typical lead-ups: long kick inside 50, contest spills, 1-4 s of ground ball,
  snap or run-on kick. Three goals came 11-13 s after a centre bounce (#8, #16, #21), and Sparrow's about 15 s.
- **Goals under contact.** Treloar kicked one while wrapped in a tackle; Salem broke two tackles first; Smith
  gathered past a dive that missed by a metre. A tackle at the moment of the kick does not stop the kick.
- **Soccer goals are real scoring kicks.** Both were from 30-40 m with the ball rolling or bouncing through and
  no defender able to get back.
- **A goal after the siren is normal footy.** The siren sounded while the kicker held the ball; he took his kick and
  it counted.
- **The ball does not always carry.** Fritsch's crumb, Salem's snap and Spargo's soccer bounced before the line.

**Set-shot routine** (nine examples):
- A mark or a free, then the player walks back. Opponents crowd the marker briefly, then one stands the mark.
- The kicker stands or crouches over the ball, breathes, sometimes holds the ball upright, looks at the goal.
- The man on the mark stands still, usually with both arms straight up (Hunter's, McDonald's).
- A slow walk in, 4-6 run-up steps, a drop punt. A 45-50 m kick is in the air about 3 s.
- Around the goal square both teams hold their ground, loosely scattered rather than in lines (about 22 players
  inside 50 for Brown's Q2 shot; about 7 WB and 5 MEL for Fritsch's in Q4).
- 16-39 s of running clock from mark or free to kick (section 3).
- Every set shot shown went through. That is the edit choosing goals, not real accuracy: Melbourne kicked 14 behinds.

### 5.2 Marks

- **Marking contests mostly spill.** Helpers logged roughly 30 aerial contests of two or more in the live play
  shown; about 5 were held, even though the edit favours contests that led to goals. The rest went to ground into scrambles of 5-12 players within 10 m.
- **Contested marks that stuck:** Brown in a pack of 6 (Q2), Bontempelli in a pack of 9 (Q2), Fritsch one-on-one
  (Q4), Oliver's intercept (Q1). Three of the four led straight to goals, which is why the edit kept them.
- **Uncontested marks come from leads and kicks into space:** a WB chest mark with nobody within 5 m (Q1),
  Fritsch's lead to the boundary pocket with the nearest defender 3 m behind (Q3).
- **Marks on the line.** Langdon's low sliding mark was right on the boundary; the opponent appealed that it was out.
- Stat panels: CONTESTED MARKS 2-1 early in Q2; MARKS INSIDE 50 MEL 4 WB 0 (Q2), MEL 6 WB 3 (Q3).

### 5.3 Free kicks and umpires

| Video | Free | What the screen shows |
|---|---|---|
| 00:16 | Unknown, after a scuffle over a player on the ground | Umpire #9 within 3 m, one arm out. Direction not settled |
| 06:01 | High tackle, to Hunter (WB) against Spargo | Signal not visible; reason from commentary; replay shows Hunter dropping low into the tackle |
| 06:50 | Push in the back, to English (WB) against Gawn | Signal not visible; reason from commentary; Gawn protests |
| 07:54 | To Johannisen (WB) in the goal square | Umpire raises an arm and points; reason not stated; replays fit in-the-back |
| 12:45 | To Brown (MEL) in the pocket after a two-on-one | Seen only via the live inset; reason and signal not visible |

- Three of the five became goals. The package shows frees mainly when they lead to a score.
- **Unpaid appeals are constant:** both arms up after a scramble (Q1), holding-the-ball appeals by Melbourne at
  Treloar's Q2 goal and by Gawn in Q3, an out-of-bounds appeal on Langdon's mark. A pinned ball got a ball-up, not
  a free.
- After a free: the penalised side protests with arms spread, the winner holds the ball, the umpire points.
- Panels: FREE KICKS MEL 5 WB 3 (Q1, 07:32), MEL 10 WB 7 (Q2, 01:21).
- Umpires: 3 m from a scuffle, about 10 m from a pile, 15 m from a pack mark, behind the mark at set shots. The
  boundary umpire sits on a chair at the fence, and play runs past within 1-2 m of him.

### 5.4 Pressure

- **Pressure is instant around the ball.** A player who gathers in congestion is touched within about 1 s.
- **Most pressure misses or only hurries.** Diving lunges missed by about a metre at least six times (MEL #15 at
  Smith's goal, MEL #15 at WB #5's run in Q2, WB #35 at Pickett, MEL #8 at WB #31, Bontempelli at Petracca, the
  tackler at Weightman). Chasers 2-5 m behind did not close. A tackler
  slid off Weightman. Kicks were taken with an opponent a metre away, arms out, and still got away.
- **Getting the kick away is not the same as kicking well.** Director, 5 Dec 2026: pressure "might not often
  'stop' a kick, but it does greatly impact the kicks efficacy". A pressured kick goes away hurried: shorter,
  higher, off line, to a contest instead of a target. This package hides most of that, because the editor kept
  the pressured kicks that became goals and cut the ones that went astray (all 20 behinds and nearly every failed
  attack). The uncut 2026 quarter shows the cost: hurried kicks went long and to no-one, and all four snaps missed.
- **Tackles that land usually make a pile:** both players down within 0.5 s, team-mates diving on, about 6 bodies
  within 3 m, a ball-up.
- **Bodies on the ground:** in nearly every close shot 1-4 players were down; they got up within 1-2 s. A hurt player
  stayed down for 10 s while play went on.
- **Off-ball:** grappling in the pack before the drop; one-on-one pairs standing hands on hips at the goal square
  before a ball-up.

### 5.5 Ruck and stoppages

- **Centre bounce:** four midfielders a side on the square's edge, wingers paired, forward pairs at the arcs. The
  umpire bounces very high, both arms over his head as he releases, the ball in the air 1.5-2 s. The rucks meet it
  about 1.5 s after the bounce.
- **The tap usually goes to ground:** 4-10 players within 5-10 m, 3-4 s in dispute, then a handball out to a runner,
  then one long kick. A clean tap to a runner was not seen.
- **Bounce to forward-50 entry:** 6-7 s when won cleanly (Treloar's run in Q2; Oliver's in Q3).
- **Ball-ups around the ground:** thrown up, not bounced. About 30 of 36 players within 25 m at a forward-50 ball-up;
  16-18 within 15 m at a midfield one. Teams keep one player back as a release, and he got the ball at the Q3
  ball-up.
- **Ruck between stoppages:** Gawn sat behind the ball as the spare defender (Q1 commentary).

### 5.6 Celebrations

- The kicker roars with fists clenched, claps, points to the crowd or the sky, or runs to the fence.
- 3-7 team-mates arrive within 2-3 s and hug, slap heads, jump on backs. A trainer runs in with water.
- The beaten side: hands on hips, hands on knees, hands on the head, walking away.
- Scale with the moment: Treloar's goal at 55 points down was low-key; Petracca's go-ahead soccer was huge.
- After the final siren: the whole bench and staff sprint on, players pile on the ground, the beaten players sit
  alone on the turf.

### 5.7 Broadcast and editing

**Camera grammar:**
- Wide, high, side-on: the default while the ball travels. It pans with the ball.
- Tight ground-level shot: cut to for every contest, gather and tackle, about every 2-5 s.
- High wide behind the goals or from the pocket: for every shot at goal and most long entries.
- Ground level behind the set-shot kicker: for set shots.
- High end-on or overhead: for some centre bounces.

**Every goal, the same order:** the kick wide, the ball through from behind the goals, close-ups of the kicker,
a goal-umpire inset (picture in picture, bottom right, two fingers pointed forward), a crowd shot of the scoring
team's fans, the scorebug update 3-5 s after the goal. Sometimes a REPLAY. Stadium LED ribbons flash GOAL.

**Replays:** run with a live inset of the player holding the ball (set shots), or at the next stoppage with the clock
held (Petracca's soccer, three angles in 6 s). Angles: ground level side-on, behind the goals, the top of a goalpost.
Entered by a hard cut or a graphic wipe.

**Stat panels** (sit beside or over the scorebug during dead time): FREE KICKS, CONTESTED MARKS, MARKS INSIDE 50, TIME
IN FRONT, INSIDE 50s LAST 10 and GOALS LAST 10 (a column of club logos, newest on top, with quarter dividers). A
COMMENTATORS card filled an early wait.

**Name straps** during set-shot routines: number, name and four or five game stats (see the beat log).

**Filler:** coaches in their boxes behind glass, the bench (a physio, doctor and trainer in labelled bibs), fans in
costume (mullet wigs, pom-poms), banners.

**Editing:** almost every transition is a hard cut; a few dissolves and one graphic wipe. Clips start mid-chain, rarely at a
stoppage. Set shots lose 8-18 s of their routine to hidden cuts. The last set shot was shown out of order: the siren,
the celebration, then the kick.

**Commentary:** a name per possession in play; an expert's short point after each goal; stats in dead time (the
inside-50 conversion numbers, clearances, a player's goal count). It went quiet through the after-siren kick and
let the club song carry the pictures.

---

## 6. Things a Claude session would likely get wrong

1. **Treating highlights as a match.** This package shows a goal about every 45 s of video. The real game had 31 goals in
   80 minutes of clock. Take pace, scoring rate and tempo from the uncut 2026 study, never from here.
2. **Every attack ending in a score.** The edit hides failure. Melbourne kicked 14 behinds and none appear. A real
   match is mostly attacks that fail.
3. **Goals only from marks.** 14 of 23 goals shown came from general play: crumbs, snaps, running kicks, two
   soccers, a goal-line scramble.
4. **Marks being easy to take.** About one in six aerial contests shown here was held (one in four in the uncut
   2026 quarter). Most spill into a scramble of 5-12 players.
5. **Pressure either stopping the kick or doing nothing.** Pressure rarely stops a kick but greatly hurts how good
   it is (director, 5 Dec 2026): a pressured kick is hurried, off line, to a contest. The goals here that came
   under pressure are the survivors the editor kept. Dives miss, chasers don't close, tacklers slide off. Kicks get away with an
   opponent a metre away. Only a tackle that lands before the disposal makes a ball-up.
6. **The clock stopping for set shots or frees.** It runs. A set shot costs 16-39 s of clock, and the siren can go
   while the kicker holds the ball.
7. **The goal being scored the instant the ball crosses.** The clock runs on 4-5 s to the goal umpire's signal, and
   the scoreboard changes 3-5 s after the goal.
8. **A kick after the siren not counting.** It counts. Players may celebrate before it is kicked.
9. **Ball-ups bounced.** Around the ground the umpire throws the ball up; only centre bounces are bounced.
10. **Clean ruck taps.** The tap goes to ground; the clearance comes by hand out of a 3-4 s scramble.
11. **Even spacing.** At a forward-50 ball-up 30 of 36 players were within 25 m. In open play 30 players fit inside
    60 m of the ball.
12. **Momentum being smooth.** The Bulldogs kicked 8 of 10 goals and led by 19; then Melbourne kicked 16 of the last
    17. Runs come in bursts: three goals in 39 s of clock to end Q3, two of them straight from centre bounces.
13. **Free kicks being explained on screen.** In this package the reason was never visible from the picture. It
    came from commentary or not at all. A replay with a view of the contact is how TV explains a free.
14. **Wrong colours.** Melbourne: navy with a red V. Western Bulldogs (home): royal blue with red and white hoops,
    white shorts. A helper brief got this wrong once; check frames.
15. **Commentary on every moment.** It goes quiet for the biggest kicks and lets the crowd and the song carry them.

---

## 7. Where the helpers disagreed, and what was settled

**Settled with frames:**
- **Bulldogs colours.** The brief said a white clash guernsey. f01067, f00266, f00522 and f01838 show the royal-blue
  hooped home guernsey with white shorts. The one helper line calling a Bulldog "white guernsey" (04:20) was checked
  at f00522: it is a Bulldog, so only the colour word was wrong.
- **Treloar's late goal (15:13).** One helper saw the scorebug still at 9.6 at 15:17.5 and so had only the commentary.
  f01838 (15:18.5) shows the bug changing to 10 goals 6 behinds. The goal is confirmed. Who kicked it is not
  (next point).
- **Q1 Bulldogs goal kicker (02:14).** The helper read #37. f00266 shows the blond kicker; f00276 shows his back with
  a number ending in 7 (the first digit hidden by his arm) and a name partly reading SMITH. Smith (per commentary)
  stands; the number is left as "ends in 7".
- **Oliver's goal at the end of Q3.** Commentary does not name the kicker. f01456 shows a red-haired MEL player
  kicking at the arc at 00:22; f01464 shows him pointing skyward. He is Oliver (#13) by number and look only.
- **Salem's Q4 snap.** The commentary drifts 20-30 s here. f01869 shows a bleached-haired MEL player breaking a
  tackle at 06:04, matching #3, whom another slice tied to Salem. "Probably Salem."
- **INSIDE 50s LAST 10 count.** One helper wrote 7 of 10 to the Bulldogs, another 8. Both listed the same logos
  (five WB, MEL, WB, MEL, divider, two WB), which is 8. 8 is used.

**Not settled:**
- **Who kicked the Bulldogs' goal at about 15:13.** Commentary says Weightman gave it to Treloar, who goaled. One
  helper read #19 (Weightman) as kicking at 15:11.5 under face-on pressure (f01823, f01825 show #19 with the ball and
  #1 running beside him). f01827 shows a lone Bulldog about 35 m out with nobody within 10 m, whose number cannot be
  read. f01838 shows #1 and #19 walking back together. So the ball probably went from #19 to the lone runner, who
  fits Treloar, but no frame shows the kicker's number. Logged as Treloar (per commentary).
- **The free kick at 00:16.** f00033 shows umpire #9 with one arm out, Liberatore (WB #21) standing to one side and
  a Bulldog on the ground with the ball under MEL players. Whether the arm points to the Bulldogs or to the spot is
  not clear. The type of free is not visible.
- **Free-kick reasons.** Hunter's (high tackle) and English's (push) come only from commentary. Johannisen's has no
  stated reason; the replays fit in-the-back. Brown's in Q4 has no visible reason; the commentary's word "high" may
  describe the kick, not the contact.
- **McDonald's last set shot:** from a mark or a free is not clear (f01927 shows a WB player grabbing him at 00:23).
- **Fritsch's Q3 mark:** a chest mark live, overhead in the replay. Both readings recorded.
- **Distances.** Brown's Q4 set shot: 25-35 m (one helper) or about 40 m (another). Petracca's soccer: about 30 m or
  30-40 m, rolling about 40 m in the replay.
- **Sparrow's goal:** kicked, knocked or carried over the line is not visible. #32 by commentary.
- **Clock after a goal in Q4.** One helper said it ran through the celebration; another said it froze. Both fit: it
  ran 19:07 to 19:03 (to the signal) and then held.
- **Half-time score:** 5.9 v 7.4 or 5.10 v 7.5 (section 2.1).
- **Names never tied to a number:** the Q2 goal kicker #33 (WB), Lever as the hurt player in Q1 (probable),
  Martin as the WB ruck (#8 in one slice, #44 in others).

**Dropped:** helper notes that quoted long commentary lines (replaced with paraphrase); a commentator's quip about a
fan; the commentary's comparison of Petracca with past Grand Final heroes; stadium sign wording beyond what places
a shot.

---

## 8. Compared with the 2026 Grand Final last quarter

| | 2026 Q4 (uncut) | 2021 highlights |
|---|---|---|
| Video | 31:27 for 20:00 of clock | 17:08 for about 14 min of clock across four quarters |
| Scores seen | 16 (7 goals, 9 behinds) | 23 (23 goals, 0 behinds) |
| Goals per minute of clock | 0.35 | about 1.7 shown (0.39 in the real game) |
| Set shots that scored a goal | 3 of 6 set kicks | 9 of 9 shown |
| General-play goals | 4 of 7 | 14 of 23 |
| Snaps | 0 from 4 | 5 crumb goals shown; misses all cut |
| Goal to next bounce | 50-58 s, every time | 5-15 s on screen, then a cut |
| Centre bounces | 8, all seen | 7 seen of 35 |
| Ball-ups | 10+ | 2 (plus one throw-in wait) |
| Contested marks held | about 1 in 4 | about 1 in 6 of those shown |
| Free kicks seen | 5 | 5 |
| Set-shot clock | 23-43 s | 16-39 s |
| Score update lag | clock ran 4-7 s after the goal | clock ran 4-5 s; bug 3-5 s |
| Game state | close, decided in the last 15 s | a comeback turned blowout |

**Where they agree** (so these are safe to build on):
- Marking contests spill about three times in four, into crowds of 6-12.
- Pressure rarely stops a kick but greatly hurts its quality (director, 5 Dec 2026); tackles that land make piles
  and ball-ups.
- Ball-ups are thrown, centre bounces are bounced high, ruck taps go to ground.
- The clock runs through set shots, frees and replays, and stops at the goal umpire's signal.
- A set shot costs 16-43 s of clock; the man on the mark stands still, often with both arms up.
- Goals come from chaos as often as from marks.
- Every goal gets the same TV order: kick, through, kicker, goal-umpire inset, crowd, score update.
- Commentary goes quiet for the biggest moments.

**What only the 2026 study shows:** the dead time (a third of the broadcast with the clock stopped), how long the
ball stays locked in a stoppage cluster, the long scoreless passages, behinds and kick-ins, clearance and
territory dominance not converting, the leading team slowing the game late.

**What only this study shows:** a whole game's score flow and momentum swings; two soccer goals; a goal-line
scramble goal; a goal after the siren; centre-bounce-to-goal chains of 11-13 s; set-shot name straps; the GOALS LAST
10 and INSIDE 50s LAST 10 panels; a full-time bar and the after-siren scene.

**Use them together.** Take rates, tempo and time from 2026. Take the variety of ways a goal is kicked, set-shot
routines, celebrations and broadcast graphics from 2021, but weight the goal types by real rates, not by what the
editor kept.
