# Real AFL, beat by beat: the 2026 Grand Final last quarter

**What this is.** A reference for Claude sessions working on this game's match engine, the 3D match view, the
broadcast camera and replays, and commentary text. It records what one real quarter of AFL looked like moment to
moment: how the ball is won and lost, how crowded it is, how long things take, what stops the clock, and how TV
frames it. The director asked for it because sessions keep getting real footy wrong; it is written for Claude, not
for him.

**Source.** The TV broadcast of the last quarter of the 2026 AFL Grand Final, Fremantle v Brisbane at the MCG
(26 Sept 2026): 31:27 of video, studied from frames every 0.5 s plus a machine transcript of the commentary. Eight
helpers logged consecutive four-minute slices; this file merges them. Studied 4 Dec 2026. Fremantle wore purple,
Brisbane maroon/red with gold. Fremantle led 10.12 (72) to 9.8 (62) at three-quarter time, led by 17 points with
4:18 left, and lost 12.17 (89) to 14.12 (96). Brisbane kicked the last four goals.

**Confidence rules.**
- Video times are mm:ss into the video. "Clock" is the scorebug game clock, counting down from 20:00.
- "(per commentary)" means a name or fact came only from the machine transcript, not from the picture. A guernsey
  number is linked to a name only where a slice saw both together or the commentary made it clear; otherwise
  it says "probably".
- Obvious transcript misspellings of real players' names were corrected (Loman/Lowman to Lohmann, Tracy to Treacy,
  Sorong to Serong, Ray Shaw to Brayshaw, Ascroft/Assets to Ashcroft, Neal to Neale, McVie/McVee to McVeigh, Gallup
  to Gallop, Frederik to Frederick, Reiner to Rayner, Gardner to Gardiner). Nothing else was changed.
- Distances are estimates from the picture. "Not visible" means the helpers could not see it.
- Commentary is paraphrased. Exact words appear only as rare short fragments.
- Stat graphics are recorded as their numbers.
- Where slices disagreed, the text says so, or says which frame settled it.

---

## 1. Score flow

Start: Fremantle 10.12 (72), Brisbane 9.8 (62). Clock = the clock when the score was kicked (the clock stops
a few seconds later, at the umpire's signal).

| # | Video | Clock | Team | Scorer (per commentary) | How it came | Score after |
|---|---|---|---|---|---|---|
| 1 | 02:11 | ~18:20 | FRE behind | Voss (#20) kicked it | Free kick for a tackle in the centre, long kick from about 60 m. It landed at the goal square, with a wrestle at the post. Who touched it last: not visible | FRE 10.13 (73) |
| 2 | 04:51.5 | 16:10 | BRI behind | McCluggage (#6) | Set shot after a contested overhead mark about 45 m out, close to straight in front. Missed left | BRI 9.9 (63) |
| 3 | 06:57 | ~14:24 | BRI behind | McKenna (#26) | Ball-up in the forward 50. He picked it out of the pile and snapped around the corner from 30-35 m. It dropped at the post in a contest | BRI 9.10 (64) |
| 4 | 07:37 | 13:54 | BRI GOAL | Logan Morris (#13) | A long scramble at the arc, with a free kick to Brisbane and advantage paid. He gathered on the run and kicked within 0.5 s, from 35-40 m, unpressured | BRI 10.10 (70) |
| 5 | ~09:00 | ~13:22 | FRE behind | Shai Bolton | Forward-50 entry. The shot itself was not visible; commentary says he lined it up and missed | FRE 10.14 (74) |
| 6 | 10:33 | 12:07 | BRI behind | not clear (#26 kicked) | Gathered in the forward pocket and kicked from near the boundary while a defender dived at his feet | BRI 10.11 (71) |
| 7 | 11:33.5 | 11:27 | BRI behind | Cam Rayner (#16) | A pack at the arc spilled. He gathered and snapped left foot 0.5 s later | BRI 10.12 (72) |
| 8 | 14:28 | 09:27 | FRE behind | Hayden Young (probably #26) | Ball-up near the forward 50. Hit-out, gather, broken tackle, snap: about 4 s from the throw-up. Went right | FRE 10.15 (75) |
| 9 | 16:29.5 | 07:45 | FRE GOAL | Michael Frederick | Set shot from a mark near the 50, on a tight angle, about 35-45 m out. Drop punt, short run-up | FRE 11.15 (81) |
| 10 | 18:55.5 | 06:41 | FRE behind | Josh Treacy (#35) | Crumb at the goal square. He kicked it off the ground while falling, under a full-length smother dive. Score review: behind | FRE 11.16 (82) |
| 11 | 20:49.5 | 05:20 | FRE behind | Matthew Johnson (#44, name strap) | Set shot after an uncontested mark on the 50 m arc, about 50 m out. Had the height but not the accuracy | FRE 11.17 (83) |
| 12 | 21:53 | 04:22 | FRE GOAL | Luke Voss (#20) | Chest mark at the top of the goal square. He walked well back and kicked a drop punt (estimate 30-35 m; see conflicts) | FRE 12.17 (89) |
| 13 | 23:14.5 | ~03:58 | BRI GOAL | Charlie Cameron (#23) | Ball-up. Clearance by Ashcroft, a long kick, a Fremantle fumble, then a one-handed pick-up and a kick on the run. About 9 s from the throw-up | BRI 11.12 (78) |
| 14 | ~24:31 | ~03:36 | BRI GOAL | Zach Bailey (#33) | A pack inside 50 spilled and the ball was kicked out of it. Bailey stood alone in the goal square, 15-20 m clear. Mark or gather: not visible | BRI 12.12 (84) |
| 15 | 28:03.5 | 01:10 | BRI GOAL | Logan Morris (#13) | Set shot after a one-on-one contested overhead mark, from just outside the arc, about 50 m. Drop punt. Put Brisbane in front | BRI 13.12 (90) |
| 16 | 30:05.5 | 00:15 | BRI GOAL | Logan Morris (#13) | Ashcroft won a ground ball, ran 25-30 m with bounces and handballed about 10 m over a defender to Morris inside 50. Morris kicked a drop punt at once, with a defender lunging at his feet | BRI 14.12 (96) |

Final: FRE 12.17 (89), BRI 14.12 (96). The quarter: Fremantle 2.5, Brisbane 5.4.

**How the scores came (16 scores):**
- 6 set kicks: 5 after a mark (3 goals: Frederick, Voss, Morris; 2 behinds: McCluggage, Johnson) and 1 after a
  free (Voss's long behind).
- 2 snaps straight out of a ball-up (McKenna, Young): both behinds.
- 6 from ground balls, crumbs or pack spills: 3 goals (Morris, Cameron, Bailey) and 3 behinds (#26 at 10:33,
  Rayner, Treacy).
- 1 off a handball received inside 50 (Morris's winner).
- 1 where the shot itself was not visible (Bolton's behind).
- No score came from a clean chain of marks ending in a shot from close range.

---

## 2. What real footy looks like

### 2.1 The clock and dead time

**Live play is the minority of the broadcast.**
- The clock ran 20:00 of game time over about 31:00 of video (first bounce 00:10.5, last bounce 31:05).
- So it was stopped about 36% of the time.
- Even with the clock running, much of the time is not live ball movement. Set-shot routines, walking back after
  marks and free-kick set-ups all run the clock.
- Estimate: the ball was actually moving in contested or open play for roughly half the video.

**What stops the clock:**
- A score. The clock stops at the goal umpire's signal, not when the ball crosses the line. It ran on for 4 s
  after Voss's kick (04:22 to 04:18). After Morris's winner it ran about 7 s: kicked at 0:15, still running at
  0:09 six seconds later (frames 30:05.5-30:11.5, checked), with the scorebug still showing the old score.
- Out of bounds (00:32, 12:35, 11:18).
- A ball-up called by the field umpire (at least 10 times).
- A score review.
- Not a free kick, as a rule. The 01:45 free ran 18:37 to 18:27 through the replay, and another free's set-up
  ran 17:45 to 17:34. The clock read 2:04 around the 27:08 free, but what stopped it there was not visible.

**What restarts it:**
- A centre bounce, as the ball leaves the umpire's hand.
- A ball-up or throw-in, as the ball goes up.
- A kick-in, when the kicker plays on or kicks. Not at the umpire's signal.

**What does not stop it:**
- Marks, set-shot routines, free-kick set-ups, replays shown during play, melees, and injured players down behind
  play (Brisbane #9 down at 10:05 while the clock ran 12:28 to 12:24).

**Typical stopped-clock costs:**

| Event | Video time with the clock stopped | Examples |
|---|---|---|
| Goal to next centre bounce | 50-58 s, every time | 07:42 to 08:34; 16:37 to 17:29; 21:58 to 22:51; 23:16 to 24:14; 24:33 to 25:30; 28:06 to 29:02; 30:15 to 31:05 |
| Behind to kick-in | 7-15 s | 02:21 to 02:29; 04:56 to 05:08; 07:02 to 07:16; 10:41 to 10:53; 11:38 to 11:58; 14:34 to 14:46 |
| Score review | about 29-35 s | 19:00 to 19:33 |
| Out of bounds to throw-in | 13-17 s | 12:38 to 12:55 |
| Ball-up reset | 4-10 s | 17:42 to 17:51.5; 12:09 to 12:13.5 |

- The seven goal breaks alone took about 6.5 minutes of the 31:27.

**Set shots burn running clock** (mark to kick):
- Lohmann 23 s
- Frederick 28 s
- Johnson about 33 s (5:52 to 5:20)
- Morris about 34 s (1:44 to 1:10)
- Voss about 43 s (5:05 to 4:22)
- McCluggage was the exception: about 3 s.
- Free-kick takers: Voss about 25 s in the 2nd minute. Brayshaw's free ran 11 s on the clock (17:45 to 17:34).

**Holding the ball after a mark in general play:**
- Usually 1-2 s if playing on.
- 6-10 s if taking the kick, with the clock running (09:24-09:32, 10:59-11:03, 15:41-15:49, 25:55-26:06,
  26:25-26:32).

### 2.2 Stoppages

**Centre bounces (8 in the quarter):**
- Set-up: four a side in the centre square (the ruck and three midfielders, as Law 13.1 allows; recounted 9 Dec
  2026), and wingers in matched pairs out wide on the square's line (00:04, 17:24, 22:51, 28:42).
- Players stand still, facing the centre, often bent with hands on knees. Opposing midfielders stand shoulder to
  shoulder.
- The umpire throws the ball up high (a throw-up, not a bounce, under the 2026 laws).
- Throw-up to first clearance kick: 2.5-3.5 s when it is won cleanly (08:34 to 08:37.5; 24:14 to 24:16.5; 29:01 to
  29:04).
- The ruck tap often goes straight to ground, into a knot of 6-10 players within 10 m (17:29, 25:28, 31:05).

Who won each bounce:

| Bounce | Result |
|---|---|
| Start of the quarter | Fremantle |
| 08:34 | Brisbane, long kick |
| 17:29 | Brisbane tap, then a hurried kick under a tackle |
| 22:51 | Ball-up from a pile |
| 24:14 | Brisbane: Ashcroft, a long kick, a goal 17 s later |
| 25:28 | To ground, then a scrum |
| 29:01 | Fremantle: Bolton, a 50-55 m kick inside 50 |
| 31:05 | Fremantle, after which time expired |

**Measured at the centre ball-ups** (added 9 Dec 2026 for the brain's numbers sheet):
- Method: all 8 last-quarter centre ball-ups (00:09.6, 08:34.2, 17:29.0, 22:51, 24:14.4, 25:29.5, 29:00.9,
  31:05.2), fitted frame by frame. In each frame the 10 m circle and the centre square's painted lines fix the
  ground's scale. Only feet on the grass are measured: a man in the air reads several metres too far away from this
  low camera. A second reader re-measured every number: 200 checked, 178 confirmed, 5 changed (all at 08:34.2, where
  the Brisbane ruck held the ball from the hit, so he is the first holder), 17 out of frame or in a cutaway.
- Each line gives the middle value, then the range and how many were measured. Distances are from the ruck contest.
- Throw to the ruck's hit: 1.24 s (1.12-1.45 s, 6; two throws were inside TV cutaways).
- Rucks at the throw: 4.1 m (3.0-4.5, 8); they run in 3.4 m by the take-off.
- Mids at the throw: 6.7 m (4.8-8.6, 34), all on or just outside the 10 m circle. Three mids and the ruck a side in
  the square. By the hit: 4.4 m (2.8-7.5, 48); they move in 3.0 m (0.5-4.7) before the hit.
- Where the hit comes down: 1.3 m (0.75-5.03, 7); at 08:34.2 the ball was held, not tapped.
- Hit to the first man holding the ball: 0.52 s (0.04-3.24, 8). He disposes of it 1.06 s later (0.85-2.46, 6); hit
  to that disposal 2.2 s (1.0-4.4, 6): 5 kicks, 1 handball.
- Wings at the throw: 26.2 m (24.0-28.2, 15), on the square's lines in pairs. By the hit: 24.5 m (21.6-28.7, 16);
  they creep in 1.1 m (0.5-2.7, 9), then hold 23-27 m off the ball.
- At the gather: 8 players within 10 m of the ball (7-8, 7), the eight square players and nobody else. At the throw
  no square player holds off on his defensive side (0 of 8); after the gather a release man sits goal-side 4-6 m off
  the ball in 3 of 8.
- Forwards and backs: the TV picture stays on the square. One wide frame (29:00.9, 3.5 s after the throw) shows
  three forward-back pairs still 28-44 m out, the nearest at the top of the 50 m arc; another (25:29.5, 4.1 s after)
  has pairs 12-20 m from the contest, where they started unknown.

**Ball-ups around the ground (at least 10):**
- Always a throw-up, never a bounce: the umpire throws the ball straight up, one-handed or arm raised (04:11.5,
  17:51.5, 18:02.5, 18:18.5, 18:30.5, 15:19.5, 26:56, 23:07).
- About 16-20 players within 20-25 m. The two teams are interleaved in a loose ring 5-15 m from the umpire.
- Midfielders crouch. Players point team-mates to spots.
- The umpire waves players back and resets in 4-10 s.

**Throw-ins:**
- Two boundary throw-ins (00:41, 12:55). Ruck v ruck at the line.
- The ball drops among about 8 players and is scrambled.
- Before the throw, two midfielders stand shoulder to shoulder waiting.

**Clearances come scrappy:**
- Most stoppage wins were a tap to ground, a scramble of 1-4 s, then a handball out or a soccer, then a hurried
  long kick.
- A clean tap to a running midfielder happened about four times in the quarter.

**The stoppage cluster (17:41-18:34):**
- The ball stayed in roughly a 15 m circle near one 50 arc for 53 s.
- There were 4 ball-ups, each after a tackle and a pile, with 10-14 players within 15 m and only 3-4 s of live play
  between them.
- It ended when a Brisbane player kicked it off the pack 50-60 m into the centre.
- The expert's point: the leaders (Fremantle) had the numbers around the ball and were happy to keep it locked in
  stoppage to run the clock down (18:08-18:12).

**Stat graphics on clearances** (Fremantle first):

| Video time | Clearances | Commentary |
|---|---|---|
| 00:32 | 36-22 | plus 14 |
| 04:05 | 37-22 | |
| 13:36 | 40-25 | plus 15 |
| 18:29 | 42-26 total | |

The 18:29 graphic broke the totals down by quarter:

| Team | Q1 | Q2 | Q3 | Q4 | Total |
|---|---|---|---|---|---|
| Fremantle | 10 | 11 | 14 | 7 | 42 |
| Brisbane | 10 | 5 | 7 | 4 | 26 |

- Fremantle dominated clearances and still lost.
- The expert's framing (13:12-13:36): Fremantle wanted stoppages, Brisbane wanted open play.

### 2.3 How possession is won

**Possession is rarely clean.** Of the possession changes logged, most came from:
- a ground ball after a spilled marking contest;
- a tackle that jarred the ball loose;
- a ruck tap to ground.

**The loose ball:**
- The first player to a loose ball often dives or fumbles (06:36, 23:12, 07:31).
- The player running onto it at speed usually gets the clean possession: #13's goal at 07:36.5, Cameron at 23:13,
  Bolton's one-handed gather at full speed at 21:06.5.
- A ball scrubbed or soccered along the ground for 3 s with nobody taking possession is normal (25:48-25:51, 29:22-29:32).

**Intercepts:**
- Commentary at 00:54: Brisbane's seventh intercept mark of the game against Fremantle's 17.
- Intercepts seen: Brisbane one-on-one overhead at 13:06; Fremantle uncontested at the arc at 09:56; Brisbane
  overhead on the wing at 06:20.

**Ball kept in a pile:**
- Players lie on the ball deliberately. Commentary at 15:04 says a player held it in on purpose to force a
  stoppage rather than give it up.
- Brisbane #6 kept the ball clamped to his chest face-down under two tacklers (03:57) and got a ball-up.

**Bodies on the ground are normal.** In almost every scramble 1-4 players were on the turf at once (29:11: four on
the ground, about 10 within 10 m). They get up within 1-2 s.

### 2.4 Disposals

**Kick or handball:**
- Kicks carry the ball between areas; handballs get it out of congestion.
- A typical escape: a handball over the top of a pack to a runner who has 10-30 m of open grass (02:48 Brisbane
  #1 ran 25-30 m; 12:14 Bolton ran 20-25 m; 29:57 Ashcroft ran 25-30 m).
- Running bounces: Neale took one at 09:46 (per commentary). Ashcroft took three on the last run (per commentary).
- A ground-stadium ribbon at 08:58 read Disposals 259/305 and Kicks 169/205. Which column was which team was not
  readable.

**Kick types seen:**
- **Long drop punts and bombs (40-60 m).** Most common: inside-50 entries, clearances, kick-ins.
- **Short chips (about 20 m):** used to keep possession out of defence (13:12, 26:14).
- **Wide switch kicks** across the ground (06:06, 13:24).
- **Banana/checkside:** one, on a curling kick to a mark (04:24, per commentary).
- **Snaps:** off one step or around the corner (06:56, 11:33.5, 14:28).
- **Soccer kicks off the ground** (04:16, 12:35, 25:53, and Treacy's toe-poke at the goal square).
- **Torpedo:** one is claimed by the expert, for Treacy's miss (19:30). It was not confirmed in the frames.

**Time with the ball:**
- In congestion: 0.5-1 s from gather to disposal (snap at 11:33.5, running goal at 07:37, 06:39.5 wrapped up
  after 0.5 s).
- In space after a pick-up: 2-4 s of running, then a kick.

**Pressure on the kick:**
- Usually the kick still goes away, but hurried, long and to no-one. Director, 5 Dec 2026: pressure "might not
  often 'stop' a kick, but it does greatly impact the kicks efficacy". Pressure is measured by what it does to
  the kick, not only by whether the kick happened.
- Chasers were 1-3 m behind runners and rarely caught them (02:51, 12:21 at 5-8 m, 21:06, 23:09, 30:02).
- Kicks were taken while tackled (05:19, 09:52, 26:38).
- The pressure that actually turned the ball over came from within a metre:
  - two smothers off the boot (05:46.5, 14:03.5);
  - a hip-and-shoulder bump plus a soccer out of bounds (12:35).

**Shanks and misses:**
- Fremantle's kick at 03:46 missed its man.
- Several long kicks into the forward line found "no one home" (per commentary; 15:49).

### 2.5 Marks

**Marking contests mostly spill.** Across the eight slices, roughly 35-40 aerial contests of two or more players
were logged. About 8-10 were held, about one in four. Spills were the rule at:
- the 50 arc (00:51, 01:30, 13:42, 24:26, 31:13);
- the boundary (05:58 aside, 15:54, 19:58, 26:07);
- the centre (12:00, 25:44).

**Contested marks that stuck:**

| Video | Who | What happened |
|---|---|---|
| 04:48 | McCluggage | Overhead, about 45 m out |
| 06:20 | Brisbane | Intercept among 4 |
| 09:21 / 10:16 | Fremantle #9 | Arms outstretched over two Brisbane players |
| 13:06 | Brisbane | One-on-one intercept; the defender grabbed him too late |
| 16:01 | Frederick | Brisbane #7 wrapped round him; Andrews protested the kick hadn't gone 15 m |
| 26:13 | Treacy (per commentary) | Contested |
| 27:29 | Morris | One-on-one: the opponent's arm around him from behind the whole way, both fell after the mark |

**Uncontested marks come from kicks into space:**
- Switches and wing leads (00:54, 05:58 Treacy on the lead, 08:39, 15:41 Johnson).
- The arc: Johnson at 20:16, nearest defender 5 m and late.
- Top of the goal square: Voss at 21:10.5. A Brisbane defender was close but did not spoil.

**After the mark:**
- An opponent stands the mark, arms spread, about 2 m away. Team-mates point and lead.
- A marker who plays on does so within about 1 s (09:56).
- Otherwise he walks back, looks upfield for 4-10 s, and sometimes hands the ball to a team-mate who runs past
  (06:24-06:31).
- A marker was sometimes driven into the ground after the mark (20:09), with no free paid.

**Pack marking near goal:**
- At 06:34 Brisbane #16 flew high over a pack while a Fremantle defender punched.
- At 03:15 a 4-player pack inside the arc spilled "out the back" (per commentary). Several players went to ground.

**Stat graphic** (Fremantle first): CONTESTED MARKS 15-4 at 09:29.

### 2.6 Pressure

**Tackles:**
- Mostly from behind or side-on, by one or two players. Sometimes a gang tackle of three, piling on (06:39.5).
- They arrive 0.5-1 s after a ground gather in congestion.
- Results:
  - Most tackles led to a pile and a ball-up.
  - Some jarred the ball loose.
  - A few were "kick away as tackled" (05:19).
  - Some were broken: Fremantle #26 shrugged one at 14:26.5; Amos broke Brisbane #27's at 18:37.
- Big tackles drive the player into the turf. Voss on Gallop at 01:40 was paid. Ryan's on McCluggage at 03:57
  ended in a ball-up.
- Tackles inside 50 at 26:47: Fremantle 11, Brisbane 17.
- An MCG screen board around 22:50 read TACKLES 66 66 (column order unknown).

**Smothers:**
- Two decisive ones, both off a set or near-set kick:
  - McVeigh's dive on Lohmann's 50 m set shot (05:46.5);
  - Gardiner coming off his man to block Amos's kick with both arms (14:03.5).
- Both were celebrated like goals and replayed from two angles.
- Many smother dives missed by centimetres (03:46, 10:33, 18:55, 29:17, 30:03, 30:51). They hurried the kick, and
  so hurt it, but did not stop it.
- Stat graphic: SMOTHERS 9-8, shown at both 06:46 and 14:15 (see conflicts).

**Spoils:**
- Fist punches in marking contests, especially by defenders at the arc and the goal square (09:35, 13:42, 29:07,
  31:13).
- Commentary at 29:20 noted a defender chose to punch when he could have marked.

**Bumps:** a hip and shoulder on the boundary (12:33), and a front-on collision that knocked Brisbane #33 into the fence (29:45).

**Wrestles and off-ball work:**
- Long arm-over-shoulder wrestles along the boundary line (13:53-14:01: 6 s side by side).
- Blocking and holding off the ball at marking contests (06:20, 26:25).
- Melees after hard tackles (01:45, 18:24): pushing and an arm swung, broken up by an umpire stepping between.

**Numbers near the ball:**
- At a fall of the ball or a scramble: 6-10 players within 10 m, about 15 within 30 m.
- At a stoppage: 16-20 within 20-25 m.
- During a switch out of defence: only 3-4 within 20 m (13:28).
- A ball carrier in space typically has 1-2 chasers and 1-2 team-mates running alongside.

**Field position:**
- Brisbane owned territory: TIME IN FORWARD HALF this quarter 32% Fremantle, 68% Brisbane (11:46); INSIDE 50s
  4-8 (11:51), after 2-4 at 06:53.
- Fremantle's exits were long kick-ins that came straight back within 10-20 s.
- Late, the leaders slowed everything after each mark: 7-10 s holds, players static across the ground.
  The expert called it control, resetting the forwards and resting the backs (25:55-26:35).
- The trailing team pushed numbers back (29:45, per commentary).
- TIME IN FRONT at 27:50: Fremantle 78:13, Brisbane 24:21. Brisbane won anyway.

### 2.7 Free kicks and umpires

**Frees are rare; appeals are constant.** Frees seen or called in the quarter:

| Video | Free | Notes |
|---|---|---|
| 01:45 | Holding the ball to Fremantle (Voss) | Fremantle players appealed; the commentary only praised the tackle |
| 02:53 | A throw against Ashcroft's handball | Fremantle chaser appealed with arms spread. The commentators disputed it on replay: they thought it was a handball |
| 07:32 | A free to Brisbane in a scramble, advantage paid | Morris goaled from the advantage. The reason was not stated (see conflicts) |
| 11:21 | Brisbane #7 kicks from against the fence | Likely a free, perhaps out on the full; unconfirmed |
| 27:08 | Free to Brisbane at a scramble in its defensive 50 | Umpire pointed one arm straight out; reason not visible |

- At 05:23 Lohmann's set shot could have come from a mark or a free (not visible).
- At least 8 holding-the-ball appeals were not paid. The appeal is arms out wide or one arm straight up. Every
  unpaid one ended in a ball-up because the ball was pinned (17:41, 18:07, 18:22, 15:04, 12:00, 29:12).
- Graphic at 02:03: FREE KICKS Fremantle 11, Brisbane 5.

**Signals:**
- Free kick: one arm pointing straight out to the team receiving it, then pointing the direction.
- Ball-up: the umpire takes the ball and waves players back.
- Advantage: not seen.
- At a set shot, the umpire behind the mark holds both arms out sideways, then raises both arms vertically
  (replay at 06:44-06:47).
- Both arms raised wide was seen several times (02:39, 10:20, 15:23, 25:33, 31:08). Its meaning was not clear on screen.

**Where umpires stand:**
- About 5-8 m from a tackle or pile, watching.
- About 10 m behind play after a bounce.
- About 5 m behind a runner along the boundary.
- Behind the mark at set shots.
- Goal umpires stand on the goal line between the posts.
- Boundary umpires collect the ball for throw-ins.

**Reactions and resets after a free:**
- The penalised player jogs or lobs the ball back to the taker or the umpire.
- One opponent stands the mark. The taker gestures to team-mates and goes back 5-10 m.
- Team-mates hold arms out for space or lead.
- The penalised side shows mild frustration (hands on head, arms out). After the throw call, the Brisbane player
  kissed his fingers and jogged the ball back past jeering Fremantle fans.

### 2.8 Scoring

**Set-shot routine:**
- Mark, then walk back (Voss went well back from the top of the square), then crouch over the ball or stand with
  hands on knees.
- Team-mates organise. The man on the mark stands 1-2 m in front, hands on hips or arms up.
- A slow walk in, then 4-6 steps of run-up, then a drop punt with a high follow-through.
- 25-45 s of running clock (see 2.1).
- Players near goal mostly stand still during the routine. 4-5 players sit near the goal square, others bent over.
- Of the set shots: 3 goals were kicked (Frederick, Voss, Morris). Johnson and McCluggage missed, and Lohmann was
  smothered.

**Snaps and crumbs:**
- Kicked 0.5-1 s after a gather, off one step, often around the corner.
- All four of the snaps and toe-pokes in the quarter missed: McKenna, Rayner, Young, Treacy.
- The two running goals (Morris at 07:37, Cameron at 23:14.5) came from players who gathered in 3-5 m of space and
  kicked within a second.

**Goal-square scrambles:**
- Treacy kicked off the ground at the post under a dive (18:55). The goal umpire did not signal and a review was
  called.

**Behinds:**
- The goal umpire signals with one arm (one flag) out.
- He touches the post or turns, then waves both flags overhead to record it with the scoreboard.
- The scorebug flashes "+1".

**Goals:**
- The goal umpire signals two fingers pointed forward (shown as an inset), then waves the flags.
- The scorebug runs a club animation, then "GOAL", then "+6".

**Score review (19:00-19:33):**
1. The field umpire walks to the goal umpire and they confer.
2. The goal umpire signals for a review (hands to eyes and raised).
3. TV loops a behind-the-goals replay under a sponsor-branded SCORE REVIEW graphic, then a BEHIND card, then "+1".
4. About 29 s from the clock stopping to the decision.
5. Play restarted while TV was still on a replay, so the kick-in was not seen live.

**Celebrations:**
- The scorer roars, fists clenched, and runs toward the boundary or the fans (Morris at 07:38 ran to the fence in
  front of the Brisbane fans).
- 3-6 team-mates converge from 10-30 m within 2-3 s and hug or high-five.
- Opponents walk away, heads down or hands on hips.
- After the winning goal about 6 Brisbane players leapt on Morris while a Fremantle player stood still.

**Kick-ins:**
- The kicker waits in the goal square for about 10 s, then plays on and runs out (sometimes 15-20 m alone)
  or kicks from the square.
- Fremantle (Ryan) kicked long, about 50 m, to a pack near the centre, and lost most of those contests (07:16,
  11:58).
- Brisbane kicked short, 20-25 m, to a pocket, and chained out with short kicks (02:29, 14:46).
- Before Fremantle kick-ins, players set up 40-60 m upfield, with nobody within 30 m of the kicker.

### 2.9 Team shape

**At centre bounces:** see 2.2. Forwards and backs line up at their ends. Near the end, players drifted back to the
centre in 10-20 s.

**General play is lopsided, not even:**
- A knot of 6-10 players within 20 m of the ball.
- The rest spread over 40-60 m, many jogging or standing, not chasing (06:06-06:18, 13:28).
- In wide shots of open play, most players were within about 40 m of the ball.

**At the drop zone of a long kick inside 50:**
- 6-8 players near the goal square (15:49).
- 12-15 players within 15 m (11:08: 12-14 players within 15 m).

**Outlets:** at a scramble, one or two players from each side stand off about 10 m, waiting for the ball to come out
(15:04).

**Leading:** forwards raise an arm and lead up at the arc before a kick from the wing (10:59). A defender holds an
arm out, feeling for his forward (01:28).

**Late game:**
- The leading team holds the ball and resets after marks (control, not attack).
- The expert pointed out that six minutes is still too long to run down the clock.
- The trailing team throws numbers forward at stoppages and pushes players back to cover defence.
- On the last centre bounce Brisbane outnumbered Fremantle about 8 v 5 around one contest (29:52).

**The interchange** is visible:
- runners with boards ("39", "1", "30");
- trainers with water bottles running through play;
- a runner in a purple shirt passing a message to a Fremantle huddle after a goal (28:33).

### 2.10 The broadcast

**Camera grammar:**
- **Wide high side-on:** the default for live play. It pans with the ball.
- **Behind-the-goals** (high and low): for kick-ins, long kicks into the forward line, and goals going through.
- **High behind the kicker:** for set shots. Labelled "Footy Cam" twice (05:35, 21:45).
- **Ground-level boundary camera:** for contests at the boundary and for replays.
- **Tight ground-level close-ups:** cut to within about 1 s of a tackle, pile, appeal or set-shot routine.
- **Overhead or very high wide:** used once to show a stoppage at the arc (18:12).

**Dead-ball filler** (every stopped moment is filled):
- player close-ups (sweat, mouthguard, hands on knees);
- coaches' boxes through glass, often on the phone;
- the benches;
- crowd close-ups and fan banners;
- live sites, one indoor and one on a street;
- the stadium big screen.
- After a goal: about 50-58 s of celebration, dejection, crowd, coach, banners, a replay, then a slow wide shot of
  players walking to the centre.

**Replays:**
- Entered by a network logo wipe or a sponsored "REPLAY" wipe.
- Live play runs as a picture-in-picture inset, or the scorer's face is inset.
- Usually 5-15 s after the incident, at the next stoppage. The smother at 05:46 was replayed at 06:44, a minute
  later.
- Usually two angles: wide or behind-the-goals first, then a ground-level side angle.
- During replays the game clock may keep running underneath.
- Every goal was replayed. Big pressure acts (smothers, a crunching tackle, a disputed throw call) were too.

**Stat graphics:**
- They appear during stoppages as a bar over the scorebug.
- Seen: CLEARANCES, FREE KICKS, CONTESTED POSSESSIONS (110-97 at 04:05), SMOTHERS, 4TH QTR INSIDE 50s,
  TIME IN FORWARD HALF, CONTESTED MARKS, TACKLES INSIDE 50, TIME IN FRONT, the clearances-by-quarter table, and
  OFFICIAL ATTENDANCE 100,023 (14:20).
- The stadium ribbon boards also showed totals, plus "GOAL" / "OH WHAT A GOAL" after scores.

**Name strap:** one seen, during a set-shot wait: number, name, age, games and goals (20:33, Johnson: AGE 23,
GAMES 81, GOALS 15).

**Scorebug:**
- Fremantle goals, behinds, total | quarter and clock | Brisbane goals, behinds, total.
- It flashes "+1" or "+6" with a club animation.
- At the siren the clock is replaced by a logo, then FULL TIME.

**Commentary:**
- In play: a name per disposal along the chain.
- In dead time: analysis and stats.
- At set shots and the biggest moments it goes nearly silent: about 19 s after the go-ahead goal and about 22 s
  after the sealing goal, crowd noise only. The goal calls themselves are short.
- It frames the stakes (minutes left, the margin, what it will take: "two goals" at 7:24).
- It sets up the next stoppage's matchups (the ruck at 28:50) and quotes player stats (Ashcroft: 4 clearances and
  12 disposals in the last quarter).
- It sometimes disputes the umpire (the throw call).

---

## 3. Things a Claude session would likely get wrong

1. **Marking contests usually end on the ground.** About one in four contested aerial balls was held in this
   quarter; the rest spilled into a 6-10 player scramble.
2. **The ball is crowded, not spread.** 6-10 players within 10 m of nearly every fall of the ball, 16-20 within
   25 m at stoppages. Only switch kicks out of defence find open grass (3-4 players within 20 m).
3. **Most tackles end in a ball-up, not a free.** At least 8 holding-the-ball appeals went unpaid. In 53 s at
   17:41-18:34 there were four ball-ups in a 15 m circle.
4. **Ball-ups around the ground are thrown up, not bounced.** Only centre bounces were bounced.
5. **The clock keeps running through set shots, frees and replays.** A set shot costs 25-45 s of game clock. It
   stops for scores (at the goal umpire's signal), out of bounds, ball-ups and reviews.
6. **A goal is followed by about 55 s of nothing.** Seven goals took about 6.5 minutes of a 31-minute broadcast.
   A replay view that jumps straight from goal to bounce will feel wrong.
7. **Kicks under pressure still get away, but badly.** Chasers are usually 1-3 m behind and do not catch the
   runner. Pressure rarely stops the kick but greatly hurts it (director, 5 Dec 2026): hurried, long, to no-one,
   snaps missing (0 from 4 here). Only contact within a metre (smother, bump) stops it outright.
8. **Clearance dominance does not mean winning.** Fremantle won clearances 42-26 and spent 78 minutes in front,
   and still lost. Brisbane had 68% of the quarter's time in the forward half.
9. **Goals come from chaos as often as from marks.** In this quarter 4 of 7 goals came from ground balls, crumbs,
   a pack spill or a handball receive. Snaps are hurried and often miss (0 from 4 here).
10. **Players go to ground all the time.** 1-4 bodies on the turf in most scrambles, getting up 1-2 s later.
    Divers who miss end up sprawled.
11. **Smothers and spoils are real outcomes.** A 50 m set shot was smothered off the boot. Defenders punch rather
    than mark when unsure.
12. **A free kick does not always stop play.** Advantage was paid and the goal stood (07:37).
13. **Kick-in styles differ by team.** Fremantle went long to a centre pack (and lost it); Brisbane went short to
    a pocket and chipped out.
14. **The leading team slows the game late.** 7-10 s holds after marks, static players, stoppages welcomed to
    burn clock. The trailing team throws numbers forward.
15. **Play continues after the siren** until the ball is dead. Fremantle's last kick was spoiled at the arc after
    time expired.
16. **Running chains are short.** End-to-end in 15-20 s with 3-4 disposals (18:37-18:55; 27:08-27:29). The
    winning goal: one pick-up, one 25-30 m run, one handball, one kick, 8-10 s.
17. **Umpire calls are often unreadable from the wide shot.** The broadcast settles them by replay or commentary,
    and the commentators sometimes disagree with the call.
18. **Commentary is quiet at the biggest moments.** It goes silent for 19-22 s after decisive goals and saves
    analysis for stopped-clock gaps.

---

## 4. Beat log

Format: video time (clock). REPLAY marks replays. Fremantle = FRE, Brisbane = BRI.

**Minutes 0-4 (FRE 10.12 v BRI 9.8)**
- 00:00-00:11 (20:00): Player close-ups, then the centre set-up, 4 per side. Bounce at 00:10.5; the clock starts
  at the bounce.
- 00:12-00:21 (19:57-19:48): Ruck slapped forward. Spill with 6-8 within 10 m. Brayshaw to Serong (per
  commentary). A late tackle by a BRI player, no effect. A long kick down the near side. McCluggage gathers near
  the boundary and is tackled at once, 2 FRE within 3 m.
- 00:21-00:41 (19:48-19:43): FRE #23 bumps and the ball spills. BRI #5 dives on the carrier. A BRI arm-up appeal,
  not paid. A handball goes out of bounds; the clock stops. Coach cutaways. CLEARANCES 36-22 graphic.
- 00:41-00:54 (19:43-19:31): Throw-in, 10 players within 10 m. Serong gets it out (per commentary). A FRE player
  runs alone through the centre and kicks long inside 50. A pack of 4-5 at the arc spills (Treacy under it).
- 00:54-01:16 (19:31-19:09): BRI gathers and switches across half-back. An uncontested mark at the arc. A long
  kick down the far flank. BRI #7 runs it down on the line with FRE 5 m behind. The clock stops at 19:09.
- 01:16-01:40 (19:09-18:48): Crowd appeal; the call is not visible. Restart on the wing. Andrews v Voss matchup at
  the arc. A FRE kick to the arc, the contest spills, a BRI kick under pressure.
- 01:40-01:52 (18:48-18:37): Voss (FRE #20) tackles Gallop (BRI #22) and drives him into the ground. Holding the
  ball paid to FRE. A melee: arm swung, umpire between them.
- 01:52-02:03 (18:37-18:27): REPLAY of the tackle with a live inset; the clock runs. FREE KICKS 11-5 graphic.
- 02:03-02:21 (18:27-18:12): Voss goes back and kicks long from about 60 m. A wrestle at the post. BEHIND, FRE
  10.13.
- 02:21-02:42 (18:12-17:59): Goal umpire waves the flags. BRI kick-in: plays on about 7 s after the score, short
  and wide. BRI chips around its defensive half, about 30 players in that half.
- 02:42-02:55 (17:58-17:46): One-on-one at the boundary spills. Scramble with about 10 within 10 m. Ashcroft
  handballs over the top to Lohmann (BRI #1), who runs 25-30 m with FRE #23 2-3 m behind. Throw called; free to
  FRE. Lohmann kisses his fingers and jogs the ball back.
- 03:00-03:07 (17:45-17:42): REPLAY of the handball chain. The expert thinks Ashcroft was unlucky.
- 03:07-03:21 (17:42-17:29): Brayshaw takes the free on the logo, BRI #23 on the mark, kick at 03:15. The clock
  ran 11 s during set-up. A deep kick to the arc pack; Draper bundled out, the ball spills out the back.
- 03:21-03:39 (17:28-17:11): Berry gathers (per commentary) and shovels to BRI #9, who goes very wide under
  pressure. High contest, spoil, ground ball. BRI runs it up the wing. Rayner's long handball to Lohmann, tackled
  as he releases.
- 03:39-03:57 (17:11-16:53): Lohmann's short kick inside 50. FRE #21 tackles BRI #13 to the ground; Morris
  juggles. FRE #6 gathers and handballs; FRE #23 marks overhead and kicks (Clark per commentary). A long kick
  misses Reid. BRI marks on the wing and kicks back inside 50. A pack of 6 spills.

**Minutes 4-8 (FRE 10.13 v BRI 9.8)**
- 03:57-04:12 (16:52-16:49): Ryan's tackle pins McCluggage (BRI #6) face down, two FRE on top. No free; the
  clock stops for a ball-up. CONTESTED POSSESSIONS 110-97 and CLEARANCES 37-22 graphics. Throw-up at 04:11.5 with
  20+ in a ring.
- 04:12-04:28 (16:49-16:34): Ruck, about 10 within 10 m. A FRE soccer under pressure. The loose ball rolls 25-30 m
  clear. A lone BRI player gathers near the arc. A curling kick finds a BRI mark among 3-4 players.
- 04:29-04:49 (16:33-16:12): Set-up and close-ups; McCluggage winded. A long BRI drop punt from the wing.
  McCluggage takes a contested overhead mark 45-50 m out.
- 04:49-05:08 (16:12-16:04): Set shot about 3 s after the mark, 4-5 steps: BEHIND (missed left), BRI 9.9.
  Crowd close-up. FRE kick-in: the kicker waits about 10 s, then plays on.
- 05:09-05:22 (16:03-15:50): Kick-in long to the wing. The contest spills and BRI crumbs. A fast BRI handball
  chain under tackles (Dunkley, Zorko per commentary). FRE #16 tackles BRI #15, who gets the kick away. Boundary
  contest near the FRE 50: Lohmann v FRE #8.
- 05:23-05:48 (15:49-15:24): Lohmann has the ball about 50 m out on an angle (mark or free not visible). He goes
  back on the mark to get the distance (per commentary). Footy Cam. He kicks 23 s after taking the ball, and
  McVeigh (FRE #17) smothers it off the boot.
- 05:49-06:06 (15:23-15:06): Reid wins the loose ball and gets it to Frederick (per the re-transcribed
  commentary). The FRE rebound kick is made under a tackle and a dive. A long kick down the line. Treacy (FRE #35)
  marks on the lead at the wing boundary, holds about 7 s, and kicks.
- 06:06-06:23 (15:06-14:49): FRE switches along the arc, 6-10 within 20 m, no tackles. Ryan, deep in defence,
  passes up a short option and goes high and long (per commentary). BRI takes an intercept mark on the wing among 4.
- 06:24-06:41 (14:48-14:31): The marker holds 4 s, then a team-mate runs past and kicks long, unpressured. Pack
  at the BRI forward 50: #16 flies, the FRE defender punches, it spills. About 8 within 10 m. McCluggage gathers
  and is gang-tackled within 0.5 s. Ball-up.
- 06:42-06:53 (14:30-14:29): REPLAY of the McVeigh smother, two angles. SMOTHERS 9-8 graphic.
- 06:53-07:02 (14:28-14:19): 4TH QTR INSIDE 50s 2-4 graphic. Ball-up near the boundary in the BRI 50, about 10
  within 5 m. McKenna picks it out of the pile and snaps around the corner. It drops at the post in a contest:
  BEHIND, BRI 9.10.
- 07:02-07:22 (14:19-14:11): FRE kick-in after about 10 s in the square, long to the centre-square line, nobody
  within 30 m of the kicker. Draper and Andrews spoil; it spills to Ashcroft. Rayner shoves Chapman, gathers and
  kicks inside under a lunge.
- 07:22-07:38 (14:10-13:54): A ground ball at the BRI arc; a FRE dive misses. A 4-6 player contest inside 50 and a
  6 s scramble, 2-3 players down. The trapper is Clark (per commentary). A free is due to BRI (reason not stated);
  advantage paid. Morris gathers on the run and kicks within 0.5 s from 35-40 m: GOAL.
- 07:38-08:34 (13:54-13:49 stopped): Celebration at the fence, crowd shots, "GOAL", "+6", BRI 10.10. REPLAY
  (08:18): Dunkley's tackle on FRE #17 forced the spill; it was his 10th tackle of the day (per commentary).
  Centre bounce at 08:34.

**Minutes 8-12 (FRE 10.13 v BRI 10.10)**
- 08:34-08:46 (13:48-13:38): Neale wins the clearance and kicks long 3.5 s after the bounce. Young ends with it
  (per commentary). A FRE blond player takes an uncontested mark and switches after 2 s.
- 08:47-09:04 (13:37-13:20): Wing collision (FRE #26 v BRI #5), a tackle spills it. FRE #26 kicks inside 50.
  Bolton lines up and misses (per commentary): BEHIND, FRE 10.14. Stadium ribbon stats.
- 09:03-09:15: BRI #5's knee is bleeding; a trainer attends. REPLAY of the collision.
- 09:15-09:33 (13:17-13:00): BRI kick-in. Pack contest, FRE marks. A moustached FRE player kicks from the wing
  8-10 s later. CONTESTED MARKS 15-4 graphic.
- 09:33-09:52 (12:59-12:40): A BRI one-handed spoil at the goal square. A handball chain out (Berry, Fletcher per
  commentary). Neale runs through the middle with a bounce. BRI #9 is tackled as he kicks along the ground.
- 09:52-10:09 (12:40-12:24): Luke Ryan takes an intercept mark at the arc and plays on within 1 s. FRE runs up
  the boundary. FRE #34 marks and is tackled. BRI #9 down holding his face as play goes on.
- 10:10-10:17: REPLAY of the FRE #9 pack mark over two BRI players.
- 10:17-10:33 (12:23-12:07): Wrestle, 10 within 10 m. The umpire's arms go wide. BRI runs along the boundary, the
  umpire 5 m behind. A BRI forward-50 contest spills (McDonald's fist per commentary). BRI #26 kicks from the
  pocket under a dive.
- 10:33-10:53 (12:07-11:59): BEHIND, BRI 10.11. The expert says Brisbane keep peppering the same spot. FRE kick-in
  by #13 after about 10 s, a play-on run.
- 10:54-11:12 (11:58-11:40): BRI wins the pack on the wing. #22 holds 6 s and goes long. A contest inside the BRI
  50 spills; 12-14 within 15 m. BRI #26 kicks off the ground under pressure.
- 11:12-11:28 (11:39-11:33): The ball rolls over the boundary; the clock stops. BRI #7 kicks from against the
  fence (reason not visible). The expert warns against bombing to one spot.
- 11:28-11:39 (11:33-11:22): A pack at the arc; Treacy flies and misses. Rayner gathers and snaps left foot 0.5 s
  later: BEHIND, BRI 10.12.
- 11:39-11:53 (11:22 stopped): Hipwood down after a knee in the ribs (per commentary). TIME IN FORWARD HALF 32/68
  and INSIDE 50s 4-8 graphics.
- 11:53-12:09 (11:21-11:07): FRE #13 plays on, runs 15-20 m alone, kicks long about 50 m to a centre pack of about
  10. It spills; a BRI gatherer is gang-tackled and BRI appeals. Ball-up.

**Minutes 12-16 (FRE 10.14 v BRI 10.12)**
- 12:09-12:29 (11:07-10:51): Throw-up; FRE #35 wins the hit-out. FRE #5 handballs out. Bolton runs 20-25 m to the
  arc, undecided, and pulls the kick to the open square (per commentary). BRI #3 (Fletcher, probably) gathers on
  the line and clears 40 m.
- 12:33-12:55 (10:47-10:43): BRI #6 bumps a FRE player down and soccers it out of bounds. A FRE appeal is not
  paid. 17 s to the throw-in, with ruck close-ups.
- 12:55-13:11 (10:43-10:27): Throw-in to ground; a scramble drifts. A hurried FRE kick. A BRI one-on-one
  intercept mark (Andrews' side, per commentary). The marker goes back and kicks.
- 13:12-13:36 (10:26-10:03): BRI controls it with chips, a running bounce and a wide switch. 3-4 within 20 m.
  CLEARANCES 40-25. The expert: FRE want stoppage, BRI want open play.
- 13:42-13:53 (09:57-09:45): A BRI pack at its arc is spoiled. FRE rebounds. Ryan's long kick goes to Voss.
- 13:53-14:10 (09:45-09:32): Voss and Andrews wrestle along the boundary for 6 s. Voss keeps it in and handballs
  to Amos. Gardiner (BRI #27) leaves his man and smothers Amos's kick. BRI celebrate.
- 14:10-14:23 (09:32 stopped): REPLAY, two angles. SMOTHERS 9-8. Attendance 100,023.
- 14:23-14:36 (09:31-09:21): Ball-up near the FRE 50, about 16 within 20 m. The FRE ruck wins it. Young (FRE #26)
  breaks a tackle and snaps 2 s after the hit-out, wide right: BEHIND, FRE 10.15.
- 14:36-15:04 (09:21-09:03): BRI kick-in by Fletcher about 12 s later, short 20-25 m. A hold-and-switch chain. A
  long kick to the wing; a contest of 4-5 spills.
- 15:04-15:21 (09:03-08:53): Scramble of about 10, bodies down. FRE appeals; a player held it in on purpose (per
  commentary). Ball-up after 9 s, about 20 within 25 m.
- 15:21-15:39 (08:53-08:35): Scramble. FRE #39 gets it away under a tackle. Boundary contests, then a BRI kick
  long.
- 15:39-16:00 (08:35-08:13): Matty Johnson takes an uncontested mark on the wing, holds about 7 s, and kicks
  inside 50 with no one home. A pocket contest: no mark paid, it spills, a scramble of 8-10.

**Minutes 16-20 (FRE 10.15 v BRI 10.12)**
- 16:01-16:28 (08:13-07:45): Frederick marks near the 50 with BRI #7 wrapped round him. Andrews argues the kick
  wasn't 15 m. The set-shot wait runs the clock 28 s. REPLAY inset.
- 16:29-17:28 (07:45-07:37 stopped): Drop punt from a tight angle, 35-45 m: GOAL, FRE 11.15, lead 9. About 52 s
  of montage (banners, coach's box, a REPLAY, a street crowd).
- 17:29-17:41 (07:37-07:24): BRI ruck taps down; a hurried kick out of the knot. FRE #34 gathers at the wing/arc.
  Lohmann pins him; BRI appeals. Ball-up.
- 17:42-18:34 (07:24-07:03): Four throw-ups in 53 s in a 15 m circle. Tackles and piles each time (Jackson's
  tackle on Ashcroft). A melee after the third. Graphic: clearances by quarter, 42-26. A BRI kick off the pack
  goes 50-60 m to the centre.
- 18:37-18:56 (07:00-06:41): Amos breaks Gardiner's tackle. Serong takes the ball overhead at the centre circle
  and kicks long on the run. A spill at the arc, a tackle. Treacy kicks off the ground at the goal square under a
  full-length dive.
- 18:57-19:33 (06:41-06:36 stopped): No signal. Umpires confer. SCORE REVIEW REPLAY: past the post. BEHIND, FRE
  11.16. The expert says he used the wrong kick.
- 19:33-19:58 (06:36-06:12): The kick-in happens during a REPLAY. BRI chain up the wing, a runner with 2 chasers
  at 3-5 m. A ground-level tracking shot.
- 19:58-20:13 (06:12-05:57): Dunkley's contested mark on the boundary spills. Brayshaw tackles him. Erasmus runs
  and kicks. Treacy marks on the boundary and is driven into the ground (no free). Longmuir in the box.
- 20:14-20:57 (05:56-05:13): Johnson takes an uncontested mark on the arc. A 33 s wait, with a name strap. Set
  shot from about 50 m, 5-6 steps: BEHIND, FRE 11.17.

**Minutes 20-24 (FRE 11.17 v BRI 10.12)**
- 20:57-21:12 (05:13-05:05): BRI #15 kicks in. Bolton's one-handed gather at full speed, runs the arc, and kicks
  to Voss, who chest-marks at the top of the goal square.
- 21:12-22:50 (05:05-04:18 stopped): A 43 s routine: walks well back, crouches, Andrews steps closer, slow walk
  in. Drop punt: GOAL, FRE 12.17, lead 17. About 55 s of celebration, crowd signs, and stadium screen.
  Ribbon: marks, contested marks, tackles.
- 22:51-23:07 (04:17-04:07): Centre bounce. FRE #34 gathers at the square's line and is tackled within 0.5 s. A
  pile of 4-5. Ball-up called within about 4 s; jostling; the throw-up at about 23:07.
- 23:07-23:16 (04:07-03:58): BRI wins the ruck. Ashcroft gathers at speed and kicks on the run under a 1 m chase.
  A FRE fumble. Cameron picks it up on the run and kicks: GOAL, BRI 11.12. 9 s, 4 disposals.
- 23:16-24:14 (03:58-03:55 stopped): Celebration, the FRE coach on the phone, BRI banners. REPLAY (two angles) of
  the Cameron goal: a one-handed knee-height pick-up, a FRE diver, a sidestep, a kick off one step. Centre bounce.

**Minutes 24-28 (FRE 12.17 v BRI 11.12)**
- 24:14-24:26 (03:54-03:43): Ashcroft takes the clearance off the tap, kicks 2.5 s after the bounce. A contest
  spills at the square's corner; a scrum of 8-10. BRI #30 kicks forward.
- 24:26-25:30 (03:39-03:31 stopped): A pack inside 50 spills, and it's kicked out over a late smother attempt.
  Bailey, alone in the goal square: GOAL, BRI 12.12, margin 5. Crowd, a live site, REPLAY. Centre bounce about
  57 s later.
- 25:30-25:55 (03:30-03:06): The tap goes to ground. A scrum of 12 within 10 m. FRE handball under a tackle; a FRE
  kick from a tackle. The contest at the centre spills (Treacy couldn't hold it). Scrubbed along the boundary for
  3 s. Dunkley soccers it forward; Clark marks at half-back (per commentary).
- 25:55-26:35 (03:05-02:25): FRE slows it down: Clark holds 10 s, a contested mark to Treacy on the boundary, a
  short kick to Johnson, a 7 s hold on the wing, then long. The expert: control, resting the backs.
- 26:36-26:56 (02:25-02:14): A wing contest spills. A FRE kick under a tackle bounces inside 50. Voss and a BRI
  defender chase side by side. Voss tackles the BRI gatherer: held in, ball-up. TACKLES INSIDE 50 11-17.
- 26:56-27:10 (02:14-02:04): Throw-up near the boundary, 14 within 15 m. A scramble with bodies down. A free to
  BRI in its defensive 50, umpire's arm straight out (reason not visible).
- 27:10-27:38 (02:04-01:36): Berry, Neale, McCluggage inside 50. Morris takes a contested mark one-on-one over
  McDonald (FRE #21) near the arc. The clock keeps running.

**Minutes 28-31 (FRE 12.17 v BRI 12.12)**
- 27:39-27:57 (01:35-01:16): Set-up close-ups. REPLAY of the mark. TIME IN FRONT 78:13 v 24:21.
- 27:59-29:02 (01:14-01:04 stopped): Set shot from about 50 m, just outside the arc, short run-up: GOAL, BRI
  13.12, lead 1. About 19 s of commentary silence. Coach, bench, both sets of fans, a FRE runner in the huddle.
  Centre bounce about 56 s after the goal.
- 29:02-29:17 (01:03-00:47): The FRE ruck taps; Bolton kicks 50-55 m inside 50 under a smother attempt. Spoiled;
  a 10 s scramble 15-20 m from goal, up to 4 on the ground, a FRE appeal not paid. BRI gets it out past a diving
  smother.
- 29:18-29:33 (00:46-00:32): Rebound to the wing. FRE #23 is upended in a one-on-one. 14 s of knock-ons,
  handballs, a 2-on-1 tackle, along the boundary. Out of bounds (per commentary).
- 29:33-29:47 (00:32 stopped): Bailey (BRI #33) is hurt in a front-on collision into the fence. REPLAY.
- 29:47-29:57 (00:32-00:24): A contest spills; BRI outnumbers FRE about 8 v 5. Ashcroft gathers in the scramble
  and breaks a tackle.
- 29:57-30:15 (00:24-00:08 stopped): Ashcroft runs 25-30 m with bounces; FRE #6's diving tackle brushes his boot.
  A 10 m handball over FRE #5 to Morris inside 50. Morris kicks at once, FRE #17 lunging: GOAL, BRI 14.12, lead 7.
  The clock ran about 7 s more (0:15 to 0:08) until the signal.
- 30:15-31:05 (00:08 stopped): About 22 s of silence. The FRE coach with his head in his hands. Live sites in
  both cities. REPLAY at ground level. The BRI coach hugged on the bench.
- 31:05-31:16 (00:07-siren): Last centre bounce, a knot of 9. FRE #5 gathers. Time expires around 31:10. A FRE
  player kicks long after the siren; it is spoiled at the top of the arc and BRI gathers. FULL TIME: FRE 12.17
  (89), BRI 14.12 (96).

---

## 5. Where the slices disagreed, and what was settled

- **Who won the ball after the McVeigh smother (05:49).** The slice 2 transcript had "Reeve". The re-transcribed
  commentary for 345-385 s says Reid. Reid is used.
- **Who trapped the ball before Morris's first goal (07:32).** Slice 2 wrote Lachie Neale, but the transcript says
  Clark. "Clark (per commentary)" is used. The exact player is unsettled.
- **Why the advantage free before Morris's first goal was paid.** Slice 2 read it as a free for McVeigh's contact.
  Slice 3's replay shows FRE #17 gathering and being tackled (Dunkley's 10th tackle) before the spill. The reason
  is not stated in the commentary; unsettled.
- **Who dived at Cameron (23:13).** Slice 6 saw FRE #13 near him live. Slice 7's replay shows FRE #21 diving.
  Both may be true; unsettled.
- **Ball-up after the 22:51 centre bounce.** Slice 6 had the throw-up at 23:01.5 and the ruck contest at 23:07.5.
  Frames settle it: at 23:02 the ball was in the air near umpire #16 with the clock still stopped at 4:08, so that
  was not the ball-up. The throw-up was at about 23:07, when the clock restarted at 4:07.
- **Voss's mark and kick (21:10-21:53).** Slice 6 had a chest mark at the edge of the goal square but a kick from
  30-35 m. Frame f02543 settles the mark: it was just outside the top of the goal square. Commentary says he walked
  all the way back. The 30-35 m kick distance stays an estimate.
- **Morris's set shot (28:03).** Commentary says directly in front; slice 8's frames show him slightly off centre.
  Both are recorded.
- **SMOTHERS 9-8.** The graphic showed the same 9-8 at 06:46 (after McVeigh's smother) and at 14:15 (after
  Gardiner's). Frames confirm both readings, so the broadcast stat was not updated, or it lagged.
- **Stadium ribbons.** The ribbons do not label columns:
  - 08:58: disposals 259/305, contested possessions 116/107, kicks 169/205;
  - about 22:50: contested marks 16/6, marks 74/81, tackles 66/66, disposal efficiency 68%/68%;
  - 24:41: disposals 296/342, contested possessions 132/124.
  The TV graphics (contested possessions 110-97, contested marks 15-4, both Fremantle first) suggest Fremantle is
  the first column, but that is not confirmed.
- **Small number and name mismatches left as uncertain:**
  - slice 4's BRI #3 kick at 15:32, where the commentary names FRE players;
  - slice 5's "Serong played on" during a BRI kick-in at 19:30;
  - whether Treacy was #35 or #32 at 26:13 (#35 elsewhere);
  - Frederick's number (possibly 12).
