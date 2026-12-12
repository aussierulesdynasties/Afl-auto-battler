# footybrain: the director's rulings

Every answer and ruling the director has given about the players' brain, newest first, in his exact words (spelling,
slashes for his line breaks, and swearing kept; "..." marks a cut). Times are Melbourne (AEDT, UTC+11). Each entry gives
the time and topic, his words, what they mean in one line, and where they live. JSON files are in `data/brain/`;
`overview.md`, `requirements.md`, `implementation-plan.md`, `numbers-sheet.md` and `goal-prompt.md` are in
`docs/specs/todo/footballing-brain/`. A `DIR-` code is the ruling's entry in `data/brain/sources.json`. A "Source:" is
the transcript id and UTC time of his message. Nothing here is an agent's idea. Questions an agent drafted that he never
answered are at the end under "Open questions for him": they are not rulings. Search this file before asking him
anything.

## 12 December 2026

- **01:59 · the ball after the hit (step C2): not a pick.** "IS THIS MATCH LOG SCRIPT OR FOOTBALL?", the same words
  in all three boxes (asked, board `.claude/review/n3_c2_board.png`: 1, does the tap push the ball sideways while it
  keeps falling, A, or stop it dead and push it out flat, B; 2, is a tapped ball in the air taken as a handball is,
  every time for now, A, or only at 18 km/h or less, B; 3, does a bounce lean by chance, 0-37 degrees, A, or go
  straight up every time, B). He chose none of the options. The agent's reading, not his words: this is the game's
  football, not the match log (9 Dec: "im fucking sick of match log"), so each is built as real football does it ("do
  what happens IRL"), which is A in all three; no `DIR-` code is cited for it. Where: `BrainBall.gd`, `BrainWorld.gd`,
  phases.json `tap_lands_m`, `bounce_drop_m`, `bounce_along_keep`, `bounce_side_deg` (C2). Source: transcript
  c4467b24, 2026-12-11T14:59:54Z.

## 11 December 2026

- **22:57 · who wins the tap when both hands get there (DIR-2026-12-11-HIT).** "A+. Ruck adds reach" (asked: when
  both rucks get a hand to the ball at nearly the same moment, who wins the hit; board
  `.claude/review/n3_qc1_short_board.png`; the others were A, first hand wins; B, each jump a little early or late by
  chance; D, clearly first wins and a close tap is a draw weighted to height and Ruck rating). Meaning: the hand that
  reaches the ball first wins the tap, and two hands there within a split second send it loose; no chance in it; each
  Ruck point above the No. 1 rucks' average adds a sliver of reach (below it takes some away), sized so the 18 real
  No. 1 rucks come out near their 2026 records (fitted on the Ruck ratings that read each ruck's own hit-outs: Gawn's
  Ruck 83, his overall 93; the board's note that A+ still needed re-sizing was wrong). Where: `jobs.json` ruck `who_wins_hit`, `body.json` (C1). Source: transcript c4467b24,
  2026-12-11T11:57:31Z.
- **16:20 · when the rucks start their run at a centre ball-up (DIR-2026-12-11-RUNIN).** "then have them start to run
  in right as the umpire goes to bounce it. you dont need clips, you know the timing goal, just measure it and move on"
  (asked: the game's rucks start from a standstill as the ball leaves the hand and need 1.10 s from 4.1 m out to 0.7 m
  out; the Grand Final rucks took 0.80 s; re-cut clips to time the real run start, work it out, or leave it).
  Meaning: each ruck starts his run as the umpire goes to throw, a set time before the ball leaves the hand, sized so a
  ruck 4.1 m out at the release reaches 0.7 m out 0.80 s after it (GF26). Measured in the prototype: 0.40 s before the
  release for a Speed 34 ruck (most rucks); he is then running 2.6 m/s at the release, 0.55 m on from where he
  started. No new clips. Where: `body.json` (C1), `.claude/review/n3c_proto/q5_game.py`. Source: transcript c4467b24,
  2026-12-11T05:20:16Z.
- **03:37 · step B and the 1/40 s step (DIR-2026-12-11-STEP).** "1/40 s step (Recommended)" (asked: build step B, the
  match world, its position log and the picture from above, with bodies moving every 1/40 s, or keep 1/25 s).
  Meaning: step B is approved as the revised plan (`.claude/review/n3_step_b_proposal.md` revision 2, after AGY), and
  `move_step_s` is 0.025 s, so a logged frame, a think and the reaction are 4, 10 and 28 whole steps. Where: `body.json`
  `move_step_s`. Source: transcript c4467b24, 2026-12-10T16:37:42Z.
- **03:37 · when the 0.7 s reaction applies (DIR-2026-12-11-REACT).** "When something new happens (Recommended)"
  (board: Max Holmes chasing Lloyd Meek's tap; the other answer was "only when his job changes"). Meaning: the carry
  starts at a tap, kick, handball, touch, landing, gather or his job changing, only for a man whose run it changes,
  counted from that moment; re-reckoning never restarts it. Holmes keeps his line 0.7 s after the tap and reaches the
  ball at 3.2 s. Where: `body.json` `reaction_s`; `BrainMovement.react`; `BrainWorld` happenings (step B, to come). Source: transcript
  c4467b24, 2026-12-10T16:37:42Z.
- **03:37 · how far a back stands from his man (DIR-2026-12-11-BACKS).** "Arm's reach, goal side (Recommended)"
  (board: Jack Henry on Mitch Lewis; the other answer was two metres goal side). Meaning: at a centre ball-up each
  back stands one arm's reach (0.835 m, `gather_reach`) nearer the goal he defends, on the line from his man to its
  middle. Where: `phases.json` P1; `BrainCentreSetup.gd`. Source: transcript c4467b24, 2026-12-10T16:37:42Z.
  Why the back is placed from his man, 11 Dec 13:55: "the simple fix is to have the defender just stand with his
  opponent, the forward standing zone at centre bounce is more likely to change than the defenders". Meaning: the
  forward picks his spot and the back goes with him; never give a back a spot of his own at the throw. Already so:
  `BrainCentreSetup.place()` stands both sides' forwards first, then each back off his man. Source: transcript
  c4467b24, 2026-12-11T02:55Z.
- **13:56 · man first, zone on top.** "'fixed zones' doesnt really mesh with football / yes, players play in
  defensive zones and guard grass, but their first priority is still to mind their opponent" (said of my own working
  note "follow his forward rather than hold a fixed zone"). Meaning: no player is given a fixed zone; guarding grass
  sits on top of minding his man, as FR-5a already says. After the throw a back stays with his man first; how far he
  leaves him to guard grass is still open. Source: transcript c4467b24, 2026-12-11T02:56Z.
- **01:25 · the MCG plays on its published size.** "omg why is this even a roadblock for us, the dimensions of the
  ground are easily googlable, its not hidden information" (no aerial showed the AFL line all round: Victoria's is
  from the cricket season, the footy-season satellite shots leave half the line in shadow). Meaning: no trace; the MCG
  plays on its published 160 x 141 m as an ellipse, the way Marvel does. Supersedes the 01:14 and 00:33 "trace the
  MCG". Where: `tools/grounds/boundary/fit_boundary.py` PUBLISHED; `data/ground_boundaries.json` mcg;
  `tests/test_brain_centre.gd`. Source: transcript c4467b24, 2026-12-10T14:25:00Z.
- **01:14 · tracing the MCG.** "you can trace the mcg if its brain work, i got confused and thought you were 3d
  modelling" (after "excuse me, why are you doing mcg work." at 01:09). Meaning: the MCG boundary work for test (b)
  is brain work, not ground modelling. The trace itself was dropped at 01:25. Source: transcript c4467b24,
  2026-12-10T14:14:37Z.
- **01:11 · who the high half-forwards are (DIR-2026-12-11-HHF).** "btw the high half forwards are only the two
  positions on the forward half flanks, the centre half forward is generally another key forward or aerially capable
  forward". Meaning: HFFL and HFFR are the high half-forwards; HFF (centre half-forward) reads the key forward's card
  A1 and does the key forward's jobs, not the link man's. The 9 Dec CONTEST answer named one high half-forward, so
  which of the two runs in is now open (below). Where: `slots.json` HFF, HFFL, HFFR; `adjust.json` contest
  `centre_ballup`; `sources.json` DIR-2026-12-11-HHF and gap S-hhf-extra-man; `implementation-plan.md` N1 card list;
  research cards A1 and A3. Source: transcript c4467b24, 2026-12-10T14:11:08Z.
- **00:33 · test grounds.** "trace just the mcg and marvel" (asked: the legal-setup test named the MCG, Norwood and
  Bellerive, only Norwood was traced; A was Norwood, Marvel and Kardinia Park now, B was trace the MCG and Bellerive
  first). Meaning: test (b) runs on the MCG and Marvel (the MCG on its published size since 01:25, not traced).
  The question wrongly called Marvel traced: its shut roof hides the painted line from above, so it plays on its
  real size by his 29 Nov pick (`data/ground_boundaries.json`). Where:
  `implementation-plan.md` test (b); `tests/test_brain_centre.gd` GROUNDS; TODO row 232. Source: transcript c4467b24,
  2026-12-10T13:33:19Z.
- **00:33 · the N3 build order.** "Yes, build it (Recommended)" to the critic-reviewed plan: fix the built pieces
  first, then a whole ball-up shown from above (numbered dots in club colours, speeds, the ball's height, the clock,
  real pace, no animation), then the contest, tap, gather and first kick, then the team shape, then 200 ball-ups and
  the film; "Until there is a real figure, every player reads exactly where the ball will come down" (the read error
  stays off until a source gives one); each new rule still comes to him with pictures first. Where:
  `.claude/review/n3_build_proposal.md` (gitignored, not committed). Source: transcript c4467b24,
  2026-12-10T13:33:19Z.

## 9 December 2026

- **23:02 · the ball deep in our back 50 (DIR-2026-12-09-DEEP).** "1. Hold up the ground". The option: "our forwards
  stay up around the centre square, ready for the rebound" (the other: "they keep coming back with the ball, 8.9 m
  closer to the goal we're defending"; the question said "Our forwards have no one to mind down there"). Meaning:
  once the ball is past the middle of our back 50, our forwards stop coming back and wait up around the centre
  square. Where: `sources.json`; the team shape (N3 step D). Source: transcript
  13a6b2b8, 2026-12-09T12:02:00Z.
- **22:56 · football first (DIR-2026-12-09-FOOTYFIRST).** "A. Yes, football first". The question: a player minds his
  man, leads, contests the ball or chases; only with none of those to do does he drift to his place in the team's
  shape (requirements.md FR-4). Meaning: jobs first, the shape only for a man with no job. Where: `sources.json`;
  the team shape (N3 step D). Source: transcript 13a6b2b8, 2026-12-09T11:56:02Z.
- **22:18 · leaning toward the ball's side (DIR-2026-12-09-LEAN).** "3. Half". The option: the team leans half the
  ball's sideways move (worked: the ball goes 20 m across, the team leans 10 m, the near half-back flanker ends 38 m
  out and the far one 18 m). No study measured this (ALX19 pooled left and right). Where: `sources.json`; the team
  shape (N3 step D). Source: transcript 13a6b2b8, 2026-12-09T11:18:13Z.
- **22:05 · following the ball up and down the ground (DIR-2026-12-09-SLIDE).** "C. Slide and stretch". The option:
  the team's centre slides between ALX19's four measured centres (one for each quarter of the ground the ball is in)
  and the team shortens and narrows to the study's length and width for that quarter (worked: the ball goes 20 m back
  from the centre; a half-back flanker 45 m back and 30 m out goes 13.4 m back and 2 m in). How the team moves
  between the four is not measured. Where: `sources.json`; the team shape (N3 step D). Source: transcript 13a6b2b8,
  2026-12-09T11:05:53Z.
- **19:29 · the ruck's hitting side, reversed (DIR-2026-12-09-HAND).** "if this will create repetitive ruck
  contests, reverse my verdict". It would (the 02:59 option itself said "every centre ball-up leans the same way"), so
  his answer is now "A. Each his own hand": real players right-handed unless a source says otherwise, new players
  about 1 in 10 left-handed. Replaces the 02:59 entry below. Where: `jobs.json` ruck `hitting_side`, `sources.json`
  DIR-2026-12-09-HAND, `numbers-sheet.md` row 4, `phases.json` (the level mid on his ruck's hand side; all four
  changed); each new player's hand: `body.json` `left_handed_share`, `BrainData.hand_of` (N3 step A, 11 Dec).
  Source: transcript 13a6b2b8, 2026-12-09T08:29:05Z.
- **17:41 · this skill.** "compile all learnings into /footybrain skill". Meaning: the brain's rulings, rules and
  pitfalls live in this skill. Where: `.claude/skills/footybrain/`.
- **17:39, 15:20 and 13:58 · keep building.** "keep going on the brain". Meaning: the brain stays the job. Where: not
  in the repo.
- **17:06 · Gemini review.** "make sure to bounce the ideas off of gemini for review". Meaning: brain proposals and
  builds go through the Gemini loop (SKILL.md section 5). Where: not in the repo.
- **16:21 · whose ground-ball figure (DIR-2026-12-09-GBSOURCE).** "B. Real figure first (Recommended)". Meaning: on
  the opening lists each player uses his real ground-ball gets a game for the season the lists are rated on; then the
  game's own record (this season's from his 5th game, last season's before that); a draftee counts as the 3.76
  average until his 5th game. Where: `body.json:277-285` (`lone_fumble_whose_figure`); `sources.json:802-808`;
  `numbers-sheet.md:67`.
- **16:11 · fumble formula (DIR-2026-12-09-FUMBLE).** "3. Wet-day formula (Recommended)". Meaning: his ground-ball
  gets scale the 6 in a straight line, as the game's wet-day fumble does: 1.20 times with none, 0.60 times at full
  marks (5.96 a game, the 2026 top tenth; anything above counts as 5.96). Fumbles in 100 = 6 x (1.20 - 0.60 x his
  ground-ball gets a game / 5.96). Where: `body.json:255-276` (`lone_fumble_scale`, `lone_fumble_full_marks`);
  `numbers-sheet.md:66`.
- **16:09 · fumble rate (DIR-2026-12-09-FUMBLE).** "6 in 100 (Recommended)". Meaning: the starting number is 6
  fumbles in 100 lone dry-day pick-ups he could take clean, the same 6 the game's wet-day fumble starts from. Where:
  `body.json:246-254` (`lone_fumble_rate`); `numbers-sheet.md:66`.
- **16:09 · roll on grass (DIR-2026-12-09-ROLL).** "A. 6.3 m/s a second (Recommended)". Meaning: a rolling ball loses
  6.3 m/s every second, as a rugby league grubber does (BALL2010); a tap landing at about 1.5 m/s rolls 0.2 m, one at
  about 6 m/s rolls 2.8 m. Where: `phases.json:784-792` (P8); `sources.json:795-801`; `numbers-sheet.md:68`.
- **16:09 · the fumble example.** "wait why is Lachie Neale bad at it?" Meaning: board 2 worked the average player at 9 in
  100 (Neale 5.4, Cameron 8.6; 3.6 was Neale under the 6-in-100 option) and never said fewer is better; every worked example says which way is better. Where: not in
  the repo (see learnings).
- **14:49 · bounce, asked again (DIR-2026-12-09-BOUNCE).** "A. Synthetic-turf height". Meaning: asked again with the
  source corrected (AFLCA18 is the AFL's synthetic-turf test, with a round ball; no ball has been measured bouncing
  on real grass), it replaces the 02:59 answer: a 2 m drop comes back 0.6-1.0 m, and now and then it kicks sideways,
  up to 37 degrees off straight up, from the ball's tilt. Where: `phases.json:763-783` (P8); `sources.json:767-773`;
  `numbers-sheet.md:65`.
- **14:49 · fumble, how (DIR-2026-12-09-FUMBLE).** "Find a calculation that works based on Ground Ball stats".
  Meaning: the lone fumble chance follows the player's ground-ball gets; the 16:09 and 16:11 answers chose the numbers.
  Where: `body.json:255-267` (`lone_fumble_scale`); `sources.json:788-794`.
- **14:49 · clean pick-up (DIR-2026-12-09-PICKUP).** "B. 5 m/s". Meaning: a pick-up is clean only within arm's reach
  (0.835 m, TOPEND10) and with the ball meeting his hands at 5 m/s or less (his run plus the ball's roll or drop toward
  him); faster, it stays loose. Where: `body.json:216-232` (`gather_reach`, `gather_speed_limit`);
  `phases.json:754-762`; `sources.json:809-815`; `numbers-sheet.md:69`.
- **14:49 · ruck tap examples.** "your ruck tap examples make no sense, theres no way a ruck tap can cause an afl ball
  to roll that far unimpeded, it has not and simply will not ever happen in a real game of football". Meaning: check
  every worked example against real footy before it goes in a box; the roll answer above came from the re-ask.
  Where: not in the repo.
- **07:44 · read error (N3-READ), refused.** He rejected the box (asked 05:54) with no words, the second refusal.
  Meaning: not a ruling; the gap stays null. Where: `body.json:323-327` (`read_error`); `sources.json` N3-READ;
  `numbers-sheet.md:100`. Source: transcript 13a6b2b8, asked 2026-12-08T18:54:47Z, rejected 2026-12-08T20:44:06Z.
- **05:00 · keep building.** "keep going".
- **04:07 · Win Contest at the centre ball-up (DIR-2026-12-09-CONTEST).** "A. 1: the high half-forward". Meaning: a
  Win Contest side sends one extra man to the ball after the throw, its high half-forward (6 v 5 once the tap-side
  wings join; the wings come from WINGART and REPO-FR12, not his words). Since 11 Dec (DIR-2026-12-11-HHF) the high
  half-forwards are the two flanks, so which one runs in is open. Where: `adjust.json` contest `centre_ballup`;
  `slots.json` HFFL and HFFR P1; `sources.json` DIR-2026-12-09-CONTEST; `numbers-sheet.md:72`. Not asked: how this
  sits with his 3 Dec "hover nearby" answer (see Open questions).
- **03:51 · 6-6-6.** "you know the 666 rule?" Meaning: the first contest box miscounted the men; 6-6-6 holds until the
  throw, with the ruck and three mids a side in the square. Where: `numbers-sheet.md:72`.
- **03:51 · ruck tap aim (DIR-2026-12-09-TAP).** "A. Yes, a little, by Ruck rating". Meaning: an untouched tap lands a
  short way off its aim, less for a higher Ruck rating; sized, in the option he picked, so Gawn's taps reach his mid
  about 32 times in 100 and Darcy Cameron's about 25. The box's records count won hit-outs that reach a teammate
  (league about 29 in 100, Gawn 32, Cameron 25). Where: `jobs.json:123-129` (ruck `tap_aim`); `sources.json:781-787`;
  `numbers-sheet.md:71`. Source: transcript 13a6b2b8, 2026-12-08T16:51:28Z.
- **03:51 · lone fumble (DIR-2026-12-09-FUMBLE).** "A. Yes, now and then". Meaning: alone on a dry day a man still
  fumbles a pick-up he could take clean now and then. (The ground-ball link is his separate 14:49 answer: "Find a
  calculation that works based on Ground Ball stats".) Where:
  `body.json:239-245` (`lone_fumble`); `sources.json:788-794`; `numbers-sheet.md:66`.
- **03:51 · read error (N3-READ), refused.** "i dont understand, why are you talking about baseball". Meaning: his
  answer to the read-error (N3-READ) question, which cited the baseball experts' 1 in 180; the first N3-READ refusal.
  Where: not in the repo. Source: transcript 13a6b2b8, 2026-12-08T16:51:28Z.
- **02:59 · the throw (DIR-2026-12-09-THROW).** "A. Straight every time". Meaning: the umpire's throw comes down within
  0.3 m of the middle. Where: `body.json:181-188` (`throw_drift_m`); `sources.json:760-766`; `numbers-sheet.md:64`.
- **02:59 · bounce (DIR-2026-12-09-BOUNCE).** "A. Grass height". Replaced at 14:49: the box had described the source
  wrongly.
- **02:59 · the ruck's hitting side (DIR-2026-12-09-HAND), replaced at 19:29.** "B. All right-handed". Meaning: every ruck hits back over
  his right shoulder; his level mid stands on his right. Where: `jobs.json:117-122` (ruck `hitting_side`);
  `phases.json:163-168`; `sources.json:774-780`; `numbers-sheet.md:70`.
- **01:36 · the match log.** "im very annoyed i have to keep asking you to build this. im fucking sick of match log".
  Meaning: build the brain; stop working on the match log. Where: not in the repo.
- **01:35 · keep building.** "keep going".
- **01:17 · priority.** "well what the fuck are we doing / ive said many times this is priority number 1 and a
  disgusting oversight". Meaning: the brain is the number-one priority. Where: not in the repo.
- **01:00 · wrong-side possession, refused.** "the question makes no sense, it shouldnt happen at all". Meaning: the
  old game marked the side credited with a tackle, pressure act, smother or clanger as the side with the ball (wrong
  for 8 of 8 tackles in one quarter); asked how players should react to that, he said it is a fault to fix, not a
  design question. Where: no line cites it; an agent's fix (MatchDirector.gd OFF_BALL: wrong-side frames 152 of 1,232
  down to 0 of 1,221) is built, not committed; `implementation-plan.md:269` (the brain's ball moves only by flight,
  bounce, roll or a holder).
- **00:24 · possession speed, refused.** "i dont understand what you mean the ball trades hands once a second / ,
  thats impossbile". Meaning: a ball changing hands once a second is not footy; it is a fault, not the premise of a
  question. Where: not in the repo.
- **00:10 · the re-target rule.** "that was never my choice, in fact i specifically told the agent "i mean, i guess? as
  long as the players arent twitching around changing their mind crazily. low and behold, thats exactly what he
  built". Meaning: the 3D view's MOVE_QUIT comment credits him with "Yes, both"; he never chose it, and the twitching
  he warned against is what was built. Where: `scripts/ui/match/MatchMotion.gd:374` (still credits him).
- **00:09 · arms.** "fix it". Meaning: fix the arm flapping (8 Dec below). Where: the fix (move_rest, GAIT_HOLD,
  OFF_BALL) is built, not committed, and parked behind the brain.

## 8 December 2026

- **23:48 · arms.** "Find the cause first".
- **23:39 · arms.** "no for christs sake, you arent listening to me, something is broken, they are deforming and
  flapping about madly, it has nothing to do with 4x speed".
- **23:09 · arms.** "nah, you arent getting it / sometimes their arms are glitching the fuck out and they look like
  theyre flapping their arms like a bird". Meaning of all three: in the 3D view men's arms deform and flap; it is a
  fault, not the 4x replay speed; find the cause before fixing. Where: not in the repo.

## 5 December 2026: the spec session (transcript 7431eeff, 22:00-23:26)

- **23:26 · sprint (DIR-2026-12-05-SPRINT).** "Sprint curve, with fix". Meaning: acceleration follows the published
  sprint curve (VESC21), fitted to his rated top speed and 20 m combine time plus the 0.3 s gate correction (Speed 70:
  95% of top speed after 3.3 s). Where: `sources.json:736-741`; `body.json`; `requirements.md` FR-9;
  `overview.md:101`.
- **23:05 · commitment, box refused (DIR-2026-12-05-COMMIT).** "but you are asking me to make a huge design
  decision based on a question posed by someone who doesnt understand football and uses the english language very
  strangely / when you say "things that change the play", its an incredibly vague thing to say, everything changes the
  play, but that doesnt mean a player should suddenly do a 180 and act strangely because someone executed a short,
  lateral handball 80 metres away. context and nuance matters, and your question lacks both". At 23:02 he had said "we
  didnt resolve this" about the 22:58 commitment box. Meaning: not a ruling (an agent's reading of a refusal: a player keeps
  his job until something that bears on it happens; no shared list of events ends every job). Do not re-ask it in that form. Where: `sources.json:730-735` (an excerpt);
  `requirements.md` FR-6, AC-7; `overview.md:95`; misquoted at `goal-prompt.md:40` and
  `implementation-plan.md:90-92`. Source: transcript 7431eeff, 2026-12-05T12:05:27Z (and 12:02:24Z for "we didnt
  resolve this").
- **22:58 · ground size (DIR-2026-12-05-GROUND).** "Real size (Recommended)". Meaning: the brain plays, and the
  yardstick stretches, on each ground's real size from `data/grounds.json`, not the 3D model's field (9 m too long and
  11 m too wide at Marvel). Where: `sources.json:754-759`; `overview.md:39-41`.
- **22:58 · commitment, first refusal.** "i feel like this is a gotcha, youre not explaining it well, and your
  footballing language is autistic". Meaning: his answer, in the same box as the ground size above, to "When does a
  player drop the job he committed to? ..."; he picked neither option, and at 23:02 he said "we didnt resolve this".
  Where: not in the repo. Source: transcript 7431eeff, 2026-12-05T11:58:32Z.
- **22:40 · approved.** "Approve". Meaning: the spec was approved; N1-N4 became rows 230-233. Where: `overview.md:7`;
  `docs/TODO.md` rows 230-233.
- **22:40 · the pre-mortem.** "1 Same brain at ball-ups,2 No hidden bonuses,3 Shape follows the ball,4+5 Real pace,
  honest yardstick". Meaning: ball-ups run on the open-play brain; out-of-range stats go to him with the table, never
  a made-up formula or bonus; each place is worked out from the ball at every think; measured speeds print on the film
  and the clock is checked; shape is scored mainly by men in the ball's zone. Where: `overview.md:138-147`.
- **22:30 and 22:40 · grounds.** "every ground has different dimensions so check that assumption / Stretch to each
  ground". Meaning: the Marvel team-shape numbers scale to each ground's own length and width. Where:
  `overview.md:34-38`; `requirements.md` FR-22; `tools/balance/afl_shape_rates.json`.
- **spec session · shape (DIR-2026-12-05-SHAPE).** "tendencies should be derived from a few things including / game
  plan / player identity / position (fwd, fwd pocket, mid, wing etc)" and "yes, gameplan and player identity should
  both drive their actions, but gameplan gives it shape and scope". Meaning: the plan sets the shape and scope;
  identity and position drive each man inside it. Where: `sources.json:718-723`.
- **22:32-22:33 · skills.** "you know when i link skills in the chat its not a suggestion, its a demand" (after "are
  you using /fullstack-dev-skills:game-developer / are you using /fullstack-dev-skills:feature-forge"). Meaning: load
  every skill he links and follow it through. Where: the director's rules (use-loaded-skills-first).
- **22:30 · replies to the spec notes (one message; source: transcript 7431eeff, 2026-12-05T11:30:48Z):**
  - "as long as the off screen games use the same logic and dont create results irregular with the watched games, we
    can use smoke and mirrors". Meaning: unwatched matches may run cheaper only with the same logic and results.
    Where: `overview.md:29-30`.
  - "i dont care. build it, optimise later". Meaning: cost is measured and reported; it gates nothing. Where:
    `overview.md:31`.
  - "this sentence makes no sense", replying to the note "The stopped attempt's players never held to a choice. The
    agent read its code in the D:/afl-wt/brains worktree:". Where: not in the repo.
  - "disgusting" (the 0.72 + 0.25 x marking formula). Meaning: no invented formula or hidden bonus. Where:
    `overview.md:103`.
  - "sentence means nothing", replying to the note "What the agent says is worth keeping from it:". Where: not in the
    repo.
  - KICK (DIR-2026-12-05-KICK): "context matters. so does game style. but fair comment." Meaning: kick length depends
    on context and the plan; 25 +- 11.8 m for marked kicks (SPEN19) is the target. Where: `sources.json:742-747`;
    `overview.md:102`.
  - "an obscene and disgusting oversight". Meaning: MatchSim's one-line ground, with each line of players one fixed
    number. Where: `overview.md:45-47`.
  - "remove that ruling, its outdated, ive said like 1000000000000 times since that i want a spatial sim". Meaning:
    the October advice against a spatial sim is withdrawn. Where: `overview.md:49, 153`.
  - "worse, a lot of our animations are in slowmotion or double time, and you dont seem capable of noticing that".
    Meaning: body numbers never come from clips. Where: `overview.md:101`; `implementation-plan.md:290`.
  - BALL (DIR-2026-12-05-BALL): "yep. too much time was spent worrying about "where the match log says the ball is",
    the ball should be where the ball is, that simple". Meaning: one ball, moved only by physics and players; the log
    records it and never places it. Where: `sources.json:748-753`.
  - WINGS (DIR-2026-12-05-WINGS): "yes usually theres a wing holding shape on the 'fat side', yorue right". Meaning: at
    a stoppage a wing usually holds width on the fat side (the skinny-side wing joining comes from WINGART, not his
    words). Where: `sources.json:724-729`.
  - "yep. note it". Meaning: today's short stats (spoils 57% of the real 30.8, intercept marks 76% of 14.4,
    ground-ball gets 71% of 86.5) must be reached by players who really contest the ball, with no bonus. Where:
    `overview.md:77-79`; AC-9.
  - "i KNEW "spot" was codework for "im ignoring your explicit instructions and creating a predetermined script"".
    Meaning: said of the 3D view sending a future receiver to his spot before the kick; a place comes from the shape
    at every think. Where: `goal-prompt.md:45`.
  - "not something ive EVER said, thats you creating a handcuff no one asked for and locking yourself to a radiator in
    a hotel room no one asked for". Meaning: an agent claimed the game-plan spec barred touching MatchSim.gd and
    MatchDirector.gd; he never said so. Where: not in the repo.
  - "what does this mean? if it means a man has to actually bend down to pick up a ball on the ground, yeah, goes
    without saying, doesnt warrant a note". Meaning: no note or question for the obvious. Where: not in the repo.
- **22:30 · first proof.** "Centre ball-up to clearance". Meaning: N3. Where: `overview.md:32`; row 232.
- **22:30 · which matches.** "Every match". Meaning: the brain plays every match. Where: `overview.md:29`; row 233.
- **22:30 · challenge.** "Challenge it first". Meaning: run the challenge (pre-mortem) pass before approval. Where:
  `overview.md:138`.
- **22:10 · research.** "check our existing rrsch". Meaning: start from the repo's research. Where:
  `overview.md:151-153`.
- **22:00 · the brief.** "we need to /fullstack-dev-skills:spec:create a working footballing brain for our players /
  it needs to be fully scoped, researched and planned before a line of code is written"; "it is paramount first and
  foremost that the players behaviour resembles that of real football"; "what is not important right now: / *
  animations (previous sessions attempted to build player logic around what animations we had, rather than the other
  way around)". Meaning: behaviour first, fully planned before code; animation waits. Where: the spec folder; row 198.
- **5 Dec, 13:35 · the log (DIR-2026-12-05-LOG).** "the game is not beholden to a script / the match log
  doesnt feed the game / the game feeds the match log"; on row 198, "not 'how', 'why'". Meaning: the brain plays and
  the log records it; a clip plays for a football reason. Where: `sources.json:712-717`; `docs/TODO.md` row 198. Source: transcript 3d8d6967, 2026-12-05T02:35:56Z.

## 5 December 2026, early: ratings and the passage-one session

- **06:25 · the umpire throw-up clip.** "awful". Where: not in the repo.
- **03:07 · vision under pressure.** "the pressure will impact the vision but elite vision players still make better
  choices than poor vision players,". Where: not in the repo.
- **02:55 · reading the play.** "Where he goes and when". Meaning: Reading the play governs where a man goes and when.
  Where: `overview.md:98` (read error shrinks with reading_play); `numbers-sheet.md:100` (N3-READ).
- **02:51 · vision.** "yeah, youre basically correct, vision pretty much = decision making, do they see the best
  option? A player with bad vision might just blaze away and kick long to a contest, a player with elite vision will
  spot the open man on the wing". Where: not in the repo.
- **same session · work rate.** "yes, and, workrate describes how likely a player is to give second or third efforts,
  like if they get tackled, do they get up and chase? or do they get up and walk". Where: not in the repo.
- **same session · forward craft.** "where and when he leads, but also, its an measure of their intelligence, a
  forward with high forward craft who isnt in a position to mark will also lay body blocks on defenders and run decoy
  leads to open up space behind him". Where: not in the repo.
- **02:35 · scope.** "One passage first". Where: not in the repo.
- **01:28 · an aimless clip.** "impossible to answer this question when the video youve shown me is bizarre nonsense,
  why are they just arbitrarily tapping the ball around , no one is playing with any intention in this clip". Meaning:
  a clip where no one plays with intent cannot be judged. Where: not in the repo.
- **00:52 · pressure on kicks.** "pressure might not often "stop" a kick, but it does greatly impact the kicks
  efficacy". Where: `docs/research/REAL_AFL_GF2026_Q4_STUDY.md:268`;
  `docs/research/REAL_AFL_GF2021_HIGHLIGHTS_STUDY.md:480`.

## 4 December 2026

- **23:49 · a still for motion.** "how does the ball get from 2 to 3? / this illustration is pointless, show me a
  clip". Meaning: motion questions come with a clip. Where: not in the repo.
- **23:10 and 17:30 · no such free kick.** "what do you mean he drops the ball and gives away a free? this question
  makes no sense to footbal / because in afl theres no free kick 'dropping the ball'". Where: not in the repo.
- **18:41 · real footy.** "Claude (you), just dont really understand AFL or what it looks like from a moment to moment
  basis"; in the same message, "the way the team structure reacts to the free kick (a free kick is a turnover)".
  Meaning: study real footy first; a free kick is a turnover and the shape reacts to it. Where: CLAUDE.md "Know real
  footy first" (the GF26 study).
- **17:32 · a gotcha.** "and how can jackson tackle someone from 15 metres away? that was the hidden gotcha in your
  question". Meaning: check a box's premise (distances, who can reach whom) against real footy. Where: not in the
  repo.
- **4 Dec (row 201) · word salad.** "your questions dont make sense at all ... literally random collections of words".
  Meaning: name players and where they stand in metres. Where: the director's rules (questions-in-plain-english).

## 3 December 2026 (the old 3D view: Win Contest and play-on)

- **19:12 · hover distance.** "B: 15 m (Recommended)". Meaning: at a Win Contest ball-up the three half-forwards hover
  15 m off the ball on our forward side (the box said "the half-forwards stop running in, as you said"). The 9 Dec
  CONTEST answer sends the high half-forward to the ball after the throw at a centre ball-up; whether it overrides this
  hover answer there was never asked. Where: not in the repo. Source: transcript 48fd7a67, 2026-12-03T08:12 UTC.
- **19:12 · backs.** "B: half-backs only". Meaning: under Win Contest only the half-back line pushes up (defending
  grass 60-80 m from goal); the full-back line minds its men deep. Where: not in the repo (asked for the old view,
  row 201).
- **18:41 · Win Contest shape.** To the note "All three half-forwards run in to every ball-up. In open play, two of the
  six half-backs and half-forwards follow the ball": "this is ok, but they shouldnt run into the contest, they should
  hover nearby waiting to help move the ball or apply pressure". To the note "The three half-backs run all the way in
  to the pack. The full-backs don't move up at all": "they shouldnt, they should just defend grass/their man around
  60-80 from defensive goals". Meaning: under Win Contest the half-forwards hover near the contest instead of running
  in, and the backs defend grass or their man 60-80 m from our goal; the 19:12 answers sized both. Where: not in the
  repo. Source: transcript 48fd7a67, 2026-12-03T07:41:50Z.
- **18:31 · Win Contest and Turnover.** "if we are playing 'win contest', all it means is that is our preferred method
  of winning the ball, our shape around the contest will facilitate the expectation that we win contest > this means
  if we win contest we are setup well to move the ball, but if we lose the contest we can be exposed in defence /
  teams which prioiritise winning the ball on turnover run a similar risk, theyre lowering their chances of winning
  contest, so if they fail to win it on turnover they have opened themselves up to risk without reward ... both
  strategies are viable, depdning on the strengths of your roster". In the same message, on the Win Contest backline:
  "backline players defend slightly further up the ground for the same reason, to squash the ground > can be exposed
  badly on turnover (this is where defender leg speed pays dividends, as they have to sprint back HARD to make up the
  space they gave up in order to squash the ground)". And on the turnover style: "win ball off turnover: / teams who
  want to win off turnover will almost always have a spare man in defence who attempts to read the play and cut off
  opponent attacks / turnover teams are content to lose the initial contest/clearance from a ruck contest, hedging
  their bets that they can win the next contest after that/win an intercept / in a ruck contest, turnover team
  midfielders take defensive positions, their ball movement will often spread laterally from a contest before they go
  forward (they want to clear the pressure zone that the contest team has set up, before they move forward) / turnover
  teams defend space more than men, they are like a poised cobra, waiting to strike, the second the ball is in their
  hands they leap forward into attack, turning defence into offence". Meaning: each style shapes the team for its way
  of winning the ball, with a real risk if it fails; neither is better. Where: not in the repo. Source: transcript
  48fd7a67, 2026-12-03T07:31:58Z.
- **18:23 · jargon.** "what is a 'crasher', its not a football term". Where: not in the repo.
- **18:18 · men at the stoppage.** "i dont get it, why would win contest impact the amount of men at stoppage?" His
  question, not a ruling. Source: transcript 48fd7a67, 2026-12-03T07:18 UTC.
- **3 Dec · unanswered.** The "Backs up" and "Turnover" boxes got no answer. Do not re-ask.
- **03:50 · play-on distance.** "5 m (Recommended)". Meaning: after a mark a man plays on at once when his nearest
  opponent is 5 m or more away; closer, he goes back for his kick. Where: not in the repo (asked for the old view, row
  201). Source: transcript 48fd7a67, 2026-12-02T16:50:24Z.
- **03:38 · play on after a mark.** "well, the thing is he should play on IF safe to do so (there is no opponent nearby
  to stop him)". Meaning: a man who marks plays on when no opponent is near enough to stop him. Where: not in the repo.
  Source: transcript 48fd7a67, 2026-12-02T16:38:16Z.

## 1 December 2026

- **Gemini.** "use Gemini as a sounding board for each build ... Repeat the cycle until the job is complete". Meaning:
  the Gemini loop (SKILL.md section 5). Where: the director's rules 7b.

## Older rulings that still bind

- **27 Nov · Bible 2.117.** "Stay loose": a ball fumbled at full sprint stays on the ground long enough to be
  contested. The 9 Dec PICKUP answer (5 m/s) now says when a pick-up is clean.
- **27 Nov · Bible 2.116.** "Every pick-up": a man goes down for every loose-ball pick-up. His 5 Dec reply says this
  needs no note.
- **27 Nov · pace.** "maybe if you showed it in real time not sped up i would be able to tell. fucking idiot".
  Meaning: motion goes to him at real pace, the m/s in the caption. Where: the director's rules 30.
- **25 Nov 22:35 · Speed from a 20 m time.** "Straight line (Recommended)". Meaning: a combine 20 m sprint with no GPS
  reads 2.80 s = 90 and 3.10 s = 50, whatever his position. Where: `docs/DIRECTOR_BIBLE.md:681`. Source: transcript
  123818ab, 2026-11-25T11:35:58Z.
- **25 Nov 21:37 · Strength.** "Weight + contested poss.". Meaning: Strength is half weight-for-height (his weight
  against the league's line for his height), half contested possessions a game. Where: `docs/DIRECTOR_BIBLE.md:676`.
  Source: transcript 123818ab, 2026-11-25T10:37:30Z.
- **25 Nov 19:52 · out of position.** "Only apply the OOP penalty to **Footy IQ and Technical attributes**—never
  reduce Physical attributes (`Speed`, `Strength`, `Endurance`) for playing out of position ...". Meaning: playing out
  of position never cuts Speed, Strength or Endurance. Where: `docs/DIRECTOR_BIBLE.md:671`. Source: transcript
  123818ab, 2026-11-25T08:52:02Z.
- **25 Nov 19:41 · attributes.** "Attributes Are the Sole Source of Truth (Bottom-Up Only)"; "If a key defender and a
  midfielder both have `80 Kicking`, they execute with the exact same kicking skill in the sim—modified only by live
  match state (fatigue, opponent pressure, wet weather, form, and playing out of position)." Meaning: the same rating
  is the same skill for every player; only live match state changes it. Where: `docs/DIRECTOR_BIBLE.md:667`. Source:
  transcript 123818ab, 2026-11-25T08:41:48Z.
- **17 Nov · Bible 2.86.** "stupid fkn questions when you already know i prefer things to be as real"; pass mark
  "Within 10%". Meaning: real footy is the target and is never asked again.
- **17 Nov · the visual sim.** "the visual sim needs to marry up to the match sim" / "if the match sim doesnt display
  as football, then the match sim is broken" / "dont over complicate it / dont ask me seperate questions / always
  refer back to my intent and pose your questions through that lense" / "i dont care how big it is / i dont want
  simpler (aka, lazy and useless) / i want it done right". Replaced in part: the 5 Dec LOG and spatial-sim rulings make
  the brain the one source of play.
- **17 Nov · Bible 2.45, struck.** "thats not my rule. idc about metrage, i just want the play to look like AFL
  footy".
- **November · drift (old view).** "Keep 3 m, hunt drifts". Meaning: the old view's ball-on-spot check stays at 3 m and
  any drift is a fault. Where: the director's rules 19.
- **16 Nov · Bible 2.78.** "We need to prove the concept that the visual sim can behave like real football and adjust
  naturally to the way we coach the team"; proof by "Numbers and your watch".
- **14 Oct and 3 Nov · Bible 2.57, the ruck.** "Assistant names one, you can change it"; "make the ruck selection
  compulsory pre bounce". Meaning: the ruck is picked before the bounce, and the selected ruck goes up. Where:
  `docs/DIRECTOR_BIBLE.md:279`.
- **6-7 Oct · Bible 2.48.** "virtually impossioble for me to tell from still iomages". Meaning: motion clips are the
  proof.
- **6 Oct · Bible 2.20.** "Yes, from 2026". Meaning: the centre ball-up replaces the centre bounce; 6-6-6 stays.

## Open questions for him (not rulings)

Drafted by agents (in the numbers sheet, the plans, and while writing this skill); none has been answered. Items marked refused
are not re-asked in the same form. Ask each with a worked example and pictures (SKILL.md section 4).

- Does a lone fumble book a clanger?
- Does the wet-day fumble stack on a lone pick-up fumble?
- How Strength weighs in the ruck contest (Ruck adds reach: DIR-2026-12-11-HIT; weight counts only when they meet in the air).
- Tap aim for rucks other than Gawn and Darcy Cameron.
- The bounce-height draw and the ball's tilt (C2 draws each alike within the turf test's ranges; the tilt is not followed).
- The umpire's release height (the game uses 2.0 m, an estimate fitted together with the throw's top to the grand final's 1.24 s from throw to hit: `throw_release_m`); handball speed.
- A tackle before the disposal; a fumble in a pack; F11 (how close before he soccers it).
- The holder's choice with one opponent within 3 m; what "in space" means.
- The first holder's 1.06 s (clashes with FR-31); which ball-ups count for AC-4.
- Who presses; the second forward pocket's place; how far a back leaves his man to guard grass after the throw (his man comes first, 11 Dec; at the throw: DIR-2026-12-11-BACKS).
- The shape's anchors, each position inside it, and how far the shape slides.
- Staggered thinks or a common beat.
- The fallback oval used when a ground has no real size.
- The tension between the plans' shapes and his SHAPE ruling (to show with N3's film).
- At a centre ball-up under Win Contest, one box with pictures when the tap and gather are built: which of the two
  high half-forwards (the flanks, DIR-2026-12-11-HHF) is the extra man after the throw (gap S-hhf-extra-man); how
  his run sits with the 3 Dec "hover nearby" answer; and who starts nearest the arc (today the setup picks the
  centre half-forward, `BrainCentreSetup.gd` PICKS).
- The seed-555 fold-in box (asked, unanswered).
- N3-READ (refused at 03:51, "i dont understand, why are you talking about baseball", and at 07:44 with no words).
