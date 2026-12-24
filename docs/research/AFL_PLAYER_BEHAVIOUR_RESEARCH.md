# How real AFL players think: a behaviour spec for 36 simulated footballers

Research only, 5 Dec 2026. Men's AFL, 2024-2026 rules. The one goal: players behave like real AFL footballers.
Animation is out of scope.

## How to use this

- Every number carries a source code like [WOODS19]. The register at the end gives each code's URL and year.
  **UNSOURCED** means no published source was found. Never fill those gaps with a guess dressed up as fact.
- A line marked "(built from X, Y)" joins several sources into one if-then. It is a reading of the sources, not a
  quote from them.
- This file does not repeat the in-repo studies. Read them alongside it:
  - **[GF26]** docs/research/REAL_AFL_GF2026_Q4_STUDY.md: one uncut quarter, the house view. It covers clock
    share, stoppage scrambles, chaser distances and its section 3 list of 18 things sessions get wrong.
  - **[GF21]** docs/research/REAL_AFL_GF2021_HIGHLIGHTS_STUDY.md: how goals are kicked. Never take pace from it.
  - **[VIS]** docs/research/AFL_MATCH_VISUALISATION_AND_TACTICS_RESEARCH.md: phases, man/zone/press/flood, the
    14-play library and defender handover.
  - **[RULES]** docs/research/RULES_2026.md, and tools/balance/afl_*_rates.json, the current engine targets.
- **Conflict to flag.** The 2026 rules replaced the centre bounce with a **centre ball-up**
  ([RULES]; [AFL7, 2025]). The text of GF26 still says "bounce". Read "centre bounce" in older sources below as
  "centre ball-up".

## 2026 rules that change behaviour (summary of [RULES], [AFL7], [ESPN-R1], [ESPN-R2]; all 2025-26)

- 18 on the ground a side, plus 5 on the bench. The substitute is gone.
- Centre ball-up: 6-6-6 still applies, but nobody has to start in the goal square.
- Each side may nominate one ruck. With no nomination play restarts at once, and third man up is still out: the
  ball must hit the ground first [AFL7, 2025]. (Corrected 2026-12-05: nominations are not required.)
- About 8 s to restart after a mark, free kick or behind ([RULES], 2026).
  - Opening Round 2026: kick-ins were 1.5 s quicker, matches ran 2:04 longer than in 2025, and there were about
    4 more goals a match [OR26, 2026].
- Protected area: a player within 5 m when a mark or free is paid must stand ([RULES], 2026).
- Last disposal out of bounds between the arcs is a free kick against ([RULES], 2026).
  - Champion Data also logs last-touch kicks that are not paid [CD-ESPN26, 2026].
- A shrug in a tackle counts as prior opportunity ([RULES], 2026).
- Holding-the-ball frees rose 41% after the 2024 mid-season tweak, from 8.2 to 11.6 a game in round 12
  [HTB24, 2024].
- Set shot: 30 s to **start** the run-up, on a shot clock [SETSHOT, wiki, read 2026]. The full Laws wording was
  not checked.

---

# A. Behaviour by role

Each card gives: the job, what he watches, his if-thens, and what makes him change his mind. Teams set roles
differently; this is the common pattern.

### A1. Key forward (full-forward and centre half-forward, the tall target)
- **Job.** Be the main inside-50 target, and bring the ball to ground when he can't mark it.
  - Main targets get 70-96 inside-50 targets a season, e.g. Ben King 96 and Curnow 95 [TGT24, 2024].
  - Wheelo key forwards: 1.38 marks on the lead and 3.17 shots a game ([SHAPE], Wheelo 2026).
- **Watches.** The ball carrier's head and body angle, his own defender's position, and the space in front of
  him.
- **If-then.**
  - If a teammate looks up with time, lead into the space in front, then turn and fight back for the ball.
    Defenders are taught to defend this lead [YC24, 2024].
  - If he is beaten to the lead, double back towards goal for the kick over the top (built from [YC24], [SEN25F]).
  - If the ball is going to a pack, he contests to bring it down at least.
    - Only about 1 in 4 aerial contests in a real quarter is held [GF26]; about 1 in 6 in the highlights [GF21].
- **Decoy.** He drags his defender away to open space for smalls; [VIS] S24/S25 cover Fevola and Petrie.
- **Trend.** Talls are often sent up the ground, with smalls left deep and isolated and the ball kicked over the
  top. 12 of the Coleman top 30 were small or medium forwards [SEN25F, 2025].
- **Changes his mind when** the ball comes at the wrong height or angle (he goes to ground-ball crumb mode), or
  his lead is cut off.
- **Running.** 5.8% less distance and 15.6% less high-speed running than nomadic players [ESM20, 2020].

### A2. Small forward (crumber, pressure forward)
- **Job.** Crumb off packs, apply pressure, kick snap goals.
  - Wheelo general forwards: 0.94 tackles inside 50 a game ([SHAPE], 2026).
  - FWD averages: 11.7 disposals, 1.3 goals, 2.15 tackles a game ([ROLE], AFL Tables 2026).
- **Watches.** Where the contest will land, the drop of the ball off hands, and the defender who wins it.
- **If-then.**
  - If a tall contest is coming in, stand at the front and side of the pack, at the spot the ball will spill to.
    UNSOURCED distance. Most goals come from spills and ground balls: at least 10 of 14 general-play goals
    [GF21].
  - If a defender wins the ball, chase or close him at once, and try to tackle before he disposes (built from
    [PRESS16], [TW-KI]).
  - At a kick-in, look uninterested, then close the gap the kicker picks [TW-KI, 2024].
  - If he gets the ball in the pocket under pressure, snap around the body (built from [GF21] goal list).
- **Changes his mind when** the ball goes over his head into the back half. He then pushes up to the arc or wing
  to defend (built from [TW-HF]).

### A3. High half-forward (the link)
- **Who.** The two half-forward flanks. The centre half-forward is generally another key forward or an aerially
  capable forward, so he reads A1 (the director, 11 Dec 2026).
- **Job.** Lead up the ground to give a kick target in transition, then work back towards goal.
  - In the modern role, he also defends the opposition's ball movement [TW-HF, 2024].
- **Watches.** The opposition half-back who wants to rebound, and the space in the middle of the ground.
- **If-then.**
  - If his team has the ball in its back half, push up to the wing or centre, and be a kick target or a marking
    contest at the hit-up point (built from [TW-HF], [ALX19]).
  - If the opposition wins the ball, he becomes a defender: he guards space and closes the outlets
    [TW-HF, 2024].
  - If his team wins it back, sprint back towards goal so he isn't left as a high spare [TW-HF, 2024].
- **Note.** It is a low-possession role, and the article calls his goals "expensive" [TW-HF, 2024]. The last 8
  premiers ranked in the top 6 for defending ball movement [TW-HF, 2024].

### A4. Half-forward flanker
- As A3, played from the flank (the flanks are the high half-forwards). He keeps width so the switch has somewhere to go, and pushes up to the wing defensively.
- At forward-50 ball-ups, he holds a "release" spot at the back of the stoppage [GF21].
- Built from [TW-HF], [VIS] S12.

### A5. Key back (full-back, the stopper)
- **Job.** Beat the opposition key forward one on one, and kill the contest when he can't mark it.
  - Wheelo key defenders: 5.41 intercepts and 4.85 spoils a game ([SHAPE], 2026).
- **Watches.** His man and the ball carrier at the same time. He knows his man's leading patterns and stronger
  foot [WAFB14, 2014].
- **If-then.**
  - If his man leads, stay goal side and run with him. Spoil from behind with a fist when he can't mark it cleanly
    [WAFB14, 2014]; [YC24, 2024].
  - In a one on one, choose early: mark it or spoil it [WAFB14, 2014].
  - If a third man is coming, read it. 2v1 and third-man reading are drilled [WAFB14, 2014].
  - He may leave his man only when cover is left behind [WAFB14, 2014].
- **Off the ball.** Defend the "line to goal": stand between the ball and the goal, not just near the man
  [AFLV26, 2026].
- **Running.** 9.1% less distance and 20.1% less high-speed running than nomadic players [ESM20, 2020].

### A6. Interceptor / third-tall / loose man (plus-one)
- **Job.** Play off his man, or have no man at all, and sit in the hole where kicks land.
  - Teams intercept about 63-66 times a game ([FW], 2024-26).
  - Backlines split into shutdown, interceptor and rebounder types [AFLW-DEF, 2024]. That is an AFLW piece, but
    the role names match.
- **Watches.** The kicker's eyes and kicking leg, and the drop zone. Which opponent is spare? [YC24, 2024] teaches
  spotting the loose player.
- **If-then.**
  - If the opposition goes long down the line, drift across to the drop zone and take the intercept mark or
    third-man spoil (built from [ABC15], [SPEN19]).
  - If his team wins it, he is often the first kick target out of the back half (built from [AFLV26]).
  - If the opposition plays short and wide, he holds the hole and doesn't chase. Let the zone force the long kick
    [ABC15, 2015].
- **At ball-ups, a ruck can play this role.** [GF21] shows Gawn sitting behind the ball as the spare defender.
- **Counter.** Opposing forwards try to drag the loose man away, or use pressure to force a short kick. UNSOURCED
  detail.

### A7. Small / rebounding back (half-back flanker, pocket)
- **Job.**
  - Lock down a small forward at ground level.
  - Once his team has the ball, run and carry it out.
  - Rebound 50s: about 39 a team a game ([FW], 2024-26).
  - DEF averages: 16.6 disposals, 10.6 kicks, 3.2 rebound 50s a game ([ROLE], 2026).
- **Watches.** The spill zone at the front of the pack, and his small forward.
- **If-then.**
  - If the ball hits the ground in the back 50, attack it hard, and handball or kick out to space on the "fat"
    (open) side. [YC24, 2024] teaches switching to the fat side.
  - At a kick-in, he is often the short-option receiver in the pocket. Short left and short right are 42% of
    kick-ins [TW-KI, 2024].
  - In transition, move first [AFLV26, 2026], and bounce down the wing if there is space.
    - Teams make 6-8 bounces a game ([FW], 2024-26).
- **Changes his mind when** the opposition presses high. He then holds his spot rather than run off.

### A8. Half-back (general)
- **Job.** Hold the defensive shape, intercept, and kick long down the line or switch.
  - Defenders run most in the defensive phase [WING22, 2022].
- The backs together are always 1-2 players up in their own 50 [ALX21, 2021].

### A9. Inside midfielder (on-baller, clearance player)
- **Job.**
  - Win the hard ball at stoppages, and get it out by hand or a quick kick.
  - MID averages: 20.5 disposals, 3.2 clearances, 3.6 tackles, 3.4 inside 50s a game ([ROLE], 2026).
  - Teams average 36-38 clearances, 12-13 of them centre clearances ([FW], 2024-26).
- **Watches.** The ruck's cues, the ball, his opponent and the ruck's hand. Mids focus on keeping their feet and
  separating from their man [TW-CB, 2024].
- **If-then at a ball-up.** Clubs run 4-5 main centre setups.
  - "Fast-feeders" fake one way and go the other. "Push-and-shovers" block for them [TW-CB, 2024].
  - If his ruck gets a clean tap to the planned spot, he gathers it at speed and handballs a few metres back to a
    runner. 75-80% of taps go to the planned spot [TW-CB, 2024]. The first handball usually goes slightly
    backwards [ABC24, 2024].
  - If the tap is lost or messy, he pushes wide for a "dirty exit" [TW-CB, 2024].
  - The real pattern is the GF26 scramble: tap to the ground, 1-4 s of scrapping, a handball, then a hurried kick
    [GF26].
- **If-then once he has the ball.** If he is tackled or 2+ opponents are within 3 m, he handballs or kicks off one
  step within 1 s. 36.6% of disposals come within 1 s [WOODS19, 2019].
- **Off the ball.** He becomes the defensive midfielder or follows his man. A tagger usually controls his man at
  stoppages only [TAG26, 2026].
- **After a goal,** the mids huddle and pick the next centre setup [TW-CB, 2024].

### A10. Outside midfielder / wing
- **Job.** Carry width, and be the link and outlet. Up to 17 km a game with 2-4 rotations, against 4-6 for mids
  [WINGART, 2024].
- **Near-side ("skinny") wing at a stoppage.**
  - He is an extra midfielder.
  - If the ball goes past him the wrong way, he sprints back.
  - If his team wins it, he holds and gives numbers going forward [WINGART, 2024].
- **Far-side ("fat") wing.**
  - Holds width and discipline, gets back on turnover, is the switch outlet, and closes the opposition's exits
    [WINGART, 2024].
- **Watches the whole stoppage.** Wings direct teammates because they see it all [WINGART, 2024].

### A11. Ruck
- **Job.**
  - Win the tap to the planned spot.
  - Act as an extra player around the ground.
  - Sit behind the ball as a spare when needed [GF21].
- **Numbers.**
  - RUCK averages: 21.1 hitouts, 12.5 disposals, 3.6 clearances a game ([ROLE], 2026).
  - The No. 1 ruck took 81% of team hitouts and played 83% of game time in 2017 [RUCK17, 2017].
  - Darcy Cameron's centre hitout win rate was 58%, and Reilly O'Brien led hitouts to advantage at 23%
    (2024 R6) [TW-CB, 2024].
- **If-then.**
  - If his team has no clean tap target, tap to space on the hitting side, or block and let his mids feed (built
    from [TW-CB], [RUCKS16]).
  - Around the ground, he follows the ball to stoppages and is a marking target behind the play (built from
    [RUCK17], [GF21]).
- **Running.** 4.6% less distance and 47.9% less high-speed running than nomadic players [ESM20, 2020].

### A12. Tagger (a job, not a fixed role)
- Follows one star. Taggers mostly control their man at stoppages; some follow him everywhere [TAG26, 2026].
- A team well behind releases the tag.
- A tagged player escapes by:
  - winning it inside and outrunning the tagger;
  - setting up 2v1s;
  - running the tagger aerobically.
- Example: Bailey Smith had 8 disposals in the first half, then 18 in the third quarter once the tag came off
  [TAG26, 2026].

---

# A (cont.). Behaviour by phase

### P1. Centre ball-up (2026)
- **Setup.**
  - One nominated ruck a side; with none, play restarts at once and the ball must hit the ground first [AFL7]
    (see G1).
  - 4 mids a side around the circle [GF26].
  - A common setup: one mid ahead of the circle, one behind, one level with the ruck on his hitting side
    [ABC24, 2024].
  - Wings hold the wing lines; forwards and backs hold 6-6-6 ([RULES]).
- **Outcome.**
  - From the throw to the first clearance kick takes 2.5-3.5 s [GF26].
  - Back-right gets about 10% more first handballs than back-left, and about 12% more scoring chains
    [ABC24, 2024].
  - Chains that start ahead of the circle do best [ABC24, 2024].
  - Centre ball-ups make about 10% of scores [ABC24, 2024].
  - An aggressive setup, as West Coast tried, can give away more than it scores [ABC24, 2024].
- **After the tap,** forwards lead to space and backs hold their men goal side [WAFB14, 2014].
- **Club words.** Back shoulder, cover, sweepers, releases, hit side, cut throughs, wedges [TW-CB, 2024].

### P2. Around-the-ground stoppage (ball-up, throw-in)
- **Crowding.**
  - 16-20 players are within 20-25 m [GF26].
  - Medians: 23 players at stoppages in either 50, and 17 at midfield stoppages [ALX21, 2021].
  - At contested ball, the team is only 36-43 m wide [ALX19, 2019].
- **Each team keeps one player back as a release** [GF21].
- **Inside the forward 50,** attackers try to win it with an outnumber. [YC24, 2024] teaches securing a forward-50
  stoppage with an extra player.
- **Defending a stoppage.** Defenders guard the goal side and the "exit" lanes. [YC24, 2024] covers defending
  stoppages. The detail is UNSOURCED.
- **Throw-ins** happen less often under the 2026 out-of-bounds rule. Last disposal between the arcs is a free
  ([RULES]).

### P3. Kick-in
- **Numbers.**
  - 11.4 kick-ins per team per game, 91.7% of them played on. Clubs range from Geelong 76% to GWS 97%
    ([SHAPE], DFS 2026).
- **Direction** [TW-KI, 2024]:
  - short left plus short right 42%;
  - short corridor 10%;
  - long right 24%;
  - long left 18%;
  - long corridor 6%, the riskiest.
- **Results** [TW-KI, 2024]:
  - Fast kick-ins: about 60% kept in the midfield and 12% scored from.
  - Slow kick-ins: 56.8% and 9%.
  - Coaches put "kick-in leads to a score" at about 10%.
- **Behaviours.**
  - Long kicks aim at the corner of the centre square.
  - The opposition leaves a bait gap.
  - Kick-ins are used to slow the game late [TW-KI, 2024].
  - GF26 had Fremantle going long to a centre pack, and Brisbane going short to a pocket then chipping out.
- **2026:** kick-ins came 1.5 s quicker [OR26, 2026].

### P4. Controlled / switch possession
- **Definition.** A switch is a disposal outside the corridor under pressure on one side, followed by a disposal
  on the other side of the corridor [CD-API, 2023]. Champion Data publishes it as a rate of chances.
  - Per-game switch counts are UNSOURCED.
- **Shape.** With the ball in its back half, the team stretches out:
  - 82 x 70 m with the ball in D50;
  - 86 x 71 m with the ball in the defensive midfield [ALX19, 2019].
- **Near the ball.** During a switch, only 3-4 players are within 20 m of it [GF26].
- **45-degree kicks.** GWS made 18.9 a game, going inboard 38% of the time; Sydney 17.8, inboard 49%
  [CD-ESPN26, 2026].
- **If-then (built from [YC24], [ABC15], [ALX19]).**
  - If the near side is jammed, chip or handball to the open side.
  - Once he has the open side, look long down the line or inboard to the corridor.

### P5. Corridor / fast possession (transition)
- **Numbers** [CD-ESPN26, 2026]:
  - A "transition game" goes from D50 to F50 at least 22.5% of the time (110 of 216 games in 2025).
  - A "central game" uses the corridor at least 50% of the time coming out of the back half (107 v 109).
  - Ball speed is indexed at 100 = league average; about 80 is slow and about 120 rapid.
- **Chains are short.** 3-4 disposals and 15-20 s from end to end [GF26].
- **Turnovers drive scoring.** Adelaide kicked 75.2% of its scores from turnovers through round 5, 2025
  [SEN25T, 2025].
- **Move first in transition** [AFLV26, 2026]. Use the loose player [YC24, 2024].

### P6. Defence: zone, press, man, flood
- **The rolling zone.**
  - West Coast 2015 ran a zone about 60 m around the ball carrier.
  - One man pressures the carrier; the rest cover space and the short kick, which forces a long high kick to an
    interceptor.
  - Hawthorn were held to 64 marks [ABC15, 2015].
- **Choice.** A team either wins the ball back in its front half or retreats. Hawthorn's zone used boxes of three
  per line [ESPN20, 2020].
- **The press** leaves the deepest opponent free [AFLV26, 2026].
- **Shape on their ball.** The team stays compact, e.g. 76 x 54 m when they have the ball in our D50
  [ALX19, 2019].
- **Numbers back.** The defending side has 1-2 more in its own 50 in every phase [ALX21, 2021].
- Exact numbers behind the ball by tactic are UNSOURCED.
- **Pressure weights** [PRESS16, c.2016]:
  - corralling 1.2;
  - chasing 1.5;
  - closing 2.75;
  - physical 3.75.
  - A game's pressure factor: league average about 163, "high pressure" 180 or more.
- **Pressure acts.** 265.6 a game, 47.7% of them in the defensive half ([PRESS], Wheelo 2025-26).

### P7. Contested mark
- **Results.**
  - About 1 in 4 aerial contests is held [GF26].
  - 9-9.6 contested marks a team a game ([FW], 2024-26).
- **Technique** (Flanigan, [AFLV26, 2026]):
  - unbalance the opponent with a shove;
  - step across in front;
  - use the near elbow.
- **Commitment.** A player counts as in the contest if he is within 2 m at the moment it happens
  [SPEN19, 2019].
- **Spoil or mark.** A defender decides early; the spoil is the default when the forward has the front position
  [WAFB14, 2014].
- **Many players lose interest early.** Faster players commit less to balls they have to turn for
  [SPEN19, 2019].

### P8. Ground ball
- **Hard and loose ball gets** are Champion Data stats; see [GF26], LOOSE_BALL_TRAVEL.md.
- **Contested possessions** run 129-131 a team a game, out of about 355-367 disposals ([FW], 2024-26).
- **What wins it.** The first player there with his feet under him wins it. Dives often miss [GF21].
- **If-then.**
  - If an opponent is within about 1 m, he soccers it or knocks it on rather than picking it up cleanly.
    That threshold is UNSOURCED.
  - Otherwise, how fast he gathers and disposes when no one is near him is UNSOURCED. [WOODS19]'s 0-1 s disposals
    are quick kicks out of congestion and handballs to beat a tackle, not lone pick-ups.

### P9. Set shot
- **Clock.** 30 s to start the run-up [SETSHOT]. A set shot burns 23-43 s of clock [GF26].
- **Angles** ([SHAPE], 2024):
  - in front 10.0%;
  - off-centre 53.7%;
  - 45 degrees 29.6%;
  - pocket 6.7%.
- **The man on the mark** stands. Everyone within 5 m must stand ([RULES]).
- Play-on comes within 1-2 s of the mark; taking the kick takes 6-10 s [GF26].
- See SET_SHOT_EVIDENCE.md.

### P10. Forward-50 entry
- **Numbers** ([FW], 2024-26):
  - 51.6-53.0 inside 50s a team a game;
  - 11.7-12.4 marks inside 50;
  - 10.8-10.9 tackles inside 50.
- **Score from an entry.** Clubs sit at about 40-48%, e.g. Adelaide 47.5% (2024-25 search snippets). The league
  average is UNSOURCED.
- **The long drop zone** draws 12-15 players within 15 m [GF26].
- **Shape on our ball in F50:** 71 x 61 m [ALX19, 2019].
- **If-then (built from [SEN25F], [TGT24], [YC24]).**
  - If the key forward has the front position, kick to his advantage side.
  - If not, kick deep to the pocket for a small to run onto, or wait and go back.
  - Defenders aim to stop the lead and spoil [YC24, 2024].

### P11. Transition after a turnover
- **Defenders.** Defend the line to goal [AFLV26, 2026].
- **Mids.** The near midfielders turn straight to the man or the space [AFLV26, 2026].
- **The new attacking team.** Move first, and look for the spare [AFLV26, 2026]; [YC24, 2024].
- **Turnovers.** 63-66 a team a game, with a similar number of intercepts ([FW], 2024-26).
- **Intercept marks.** About 15 a team a game (DIRECTOR_BIBLE line 1916, Champion Data 2025).

### P12. Late game / game state
- **When leading:**
  - slow play;
  - hold the ball 7-10 s after marks [GF26];
  - use slow kick-ins [TW-KI, 2024].
- **When well behind:** release the tag [TAG26, 2026].
- **Running drops off:** distance falls 8% and high-speed running 22.8% from Q1 to Q4 [ESM20, 2020].
- Game AI usually misses all of this; see E.

---

# B. On-ball decisions

### B1. How long a player holds the ball [WOODS19, 2019]
22 AFL games, as a % of all disposals.

- **In general play:**
  - 0-1 s: 36.6%;
  - 1-2 s: 25.5%;
  - 2-3 s: 6.8%;
  - over 3 s: 4.3%.
- **After a mark or free kick:**
  - 0-1 s: 0.85%;
  - 1-2 s: 3.3%;
  - 2-3 s: 3.4%;
  - over 3 s: 19.2%.
- In short, about 2 of every 3 disposals in open play come within 2 s. Players who take their time are mostly
  doing so after a mark.
- **Disposals made while moving:** 89.4%.
- **Time rating.** Champion Data's 2025 "time rating" scores how long a player holds the ball against expected,
  with 100 as average. Jordan McKay rated 243 (search snippet, likely [CD-ESPN26]; not fetched in full).
- **Speed in a crowd** [GF26]:
  - in congestion, 1 s or less from gather to disposal;
  - in space, 2-4 s of running, then a kick.

### B2. Pressure on the ball carrier [WOODS19, 2019]
**Opponents within 3 m of the carrier:**
- none: 35.6%;
- 1: 29.0%;
- 2: 18.1%;
- 3: 9.6%;
- more than 3: 7.7%.

**Opponents within 3 m of the receiver:**
- uncontested: 23.2%;
- even: 47.1%;
- outnumbered: 23.7%;
- outnumbering: 6.0%.

**Congestion.** 3 or more other players within 7.5 m [ALX22, 2022].
- Players are in a cluster 23-26% of a match.
- Over 60% of disposals happen in high or nearby congestion, and this rises from D50 to F50.

### B3. Kick, handball, run or bomb
- **Share of disposals.**
  - Kicks: about 58% of disposals in 2026, 212.3 of 367.2 ([FW], 2026).
  - Handballs have risen: 142.6 in 2024, 146.7 in 2025, 154.9 in 2026 ([FW]).
  - Handballs are 40-50% of disposals [WALK24, 2024].
- **Handball success** depends on three things [WALK24, 2024]:
  - the handballer's posture;
  - the type of pressure on the handballer;
  - the type of pressure on the receiver.
- **The model** using those three predicted the outcome 87.7% of the time [WALK24, 2024].
- **Worst case** is physical pressure on the handballer. **Best case** is no one on him and him standing up.
- **What did not matter** [WALK24, 2024]: how long he held the ball, which hand he used, direction, field
  position, or outnumbering.
  - Handball length is UNSOURCED.
- **Choice rules (built from [WOODS19], [WALK24], [GF26], [ALX22]):**
  - If he is being tackled, or 2+ opponents are within 3 m, he handballs to the nearest teammate who is clear or
    running past, or kicks off one step.
  - If he is clear and in space, he runs 2-4 s, may bounce, then kicks.
  - If he has marked in space, he looks for a short kick he can keep. If it is covered, he kicks long down the
    line or switches.
  - If he is inside 50 with a shot, he takes it.
  - Choice probabilities under pressure are UNSOURCED. Do not invent them; measure against D's totals instead.
- **Pressure lowers kick quality more than it stops the kick.**
  - Kicks still get away with an opponent 1 m away [GF21].
  - Only contact within about 1 m stops the disposal [GF26].
  - Chasers 1-3 m behind rarely catch the carrier [GF26]; at 2-5 m they don't close [GF21].

### B4. Kick length and target choice
- **Marked kicks:**
  - 25.0 ± 11.8 m on average, most often 17.3 m [SPEN19, 2019];
  - 27.0 metres gained per kick league-wide, 25.0-30.1 by club ([SHAPE], Wheelo).
- **Players choose safe and short.**
  - The model's "best" options averaged 42.7 ± 17.8 m [SPEN19, 2019].
  - Actual choices carried a risk of 0.33, against 0.47 for the model's options.
- **Range.**
  - Elite maximum 55-63 m.
  - Model kicking radius 60 m [SPEN19, 2019].
- **Effective kick definition** (Champion Data): a long kick over 40 m to a 50/50 contest or better, or a short
  kick under 40 m that is kept.
  - Disposal efficiency 72.4-73.5% ([FW], 2024-26).
  - The share of kicks 40 m or longer is UNSOURCED.
- **Marks.** About 49 marked passes a match [SPEN19, 2019]; 88-92 marks a team a game ([FW], 2024-26).
- **Decision speed.**
  - On video, skilled players decided in 2.21 ± 0.76 s, against 3.71 ± 1.92 s for less skilled ones
    [KAS22, 2022].
  - Skilled players fixated fewer times (4.6 v 6.0) and spent longer looking at teammate options.
  - Woods 2016, cited there: 92% v 76% correct decisions.

### B5. Turnovers and errors
- Clangers: 55.6-57.2 a team a game.
- Turnovers: 63.2-65.7 a team a game ([FW], 2024-26).
- Frees for: 17.8-19.4 a team a game.

---

# C. Physical numbers

### C1. Distance
- **Per match.**
  - 12,897 ± 1,601 m, or 129 ± 13 m/min (Johnston 2018, in [WING21, 2021]).
  - 11-14 km, with 22-33% of it above 14.4 km/h [REN22, 2022].
- **Per minute.** 131 ± 17 m/min overall; high-speed running (over 18 km/h) 18.8 ± 9.1 m/min [ESM20, 2020].
- **Top runner.** Tom Phillips averaged 14.77 km a game [RUN19, 2019].
- **By role.**
  - Wingers run up to 17 km [WINGART, 2024].
  - Search snippet only, date unclear: defenders 13.5 km, forwards 12.89 km, nomadic players 13.46 km, and 5:25
    a match above 18 km/h [RUN19-snippet]. Treat as weak.
  - Distance-by-role tables for 2024-26 are UNSOURCED.
- **Role cuts against nomadic players** [ESM20, 2020]:

| Role | Distance | High-speed running |
|---|---|---|
| Key defender | -9.1% | -20.1% |
| Key forward | -5.8% | -15.6% |
| Ruck | -4.6% | -47.9% |

### C2. Speed and sprints
- **Peak speed:** 7.2 m/s (25.8 km/h) in lost quarters, against 7.0 m/s (25.3 km/h) in won quarters
  (Sullivan, in [WING21, 2021]).
- **Running above 4 m/s:** 37 v 33 m/min.
- **Sprints:** 0.18 v 0.16 a minute (same source).
  - One study: 74 ± 23 sprints at 20 km/h or more a match (in [JAN21, 2021]).
- **The game's 1x replay** runs at about 2.3x real speed; a real runner is 7-9 m/s (director rule 30, project
  memory).

### C3. When and where they run
- **Share of distance by phase** (nomadic players) [REN22, 2022]:
  - offence 25%;
  - defence 24%;
  - contested 26%;
  - umpire stoppage 11%;
  - goal reset 9%;
  - set shot 5%.
- **Intensity.** Highest in offence and defence, lower in contested play, lowest at stoppages.
  - It falls across quarters in open play, not at stoppages [REN22, 2022].
- **Output by group.** Nomadic players run most, then key position players, then rucks [REN22, 2022].
- **Time by phase** ([SHAPE], Sheehan 2021):
  - contested 35.2%;
  - offence 22.0%;
  - defence 21.6%;
  - umpire stoppage 13.5%;
  - set shot 4.1%;
  - goal reset 3.7%.
- **Running by area** [WING22, 2022, WAFL]:
  - Backs run most in defence; forwards and mids run most in offence.
  - Running is lowest in contested phases and inside the 50s.
- **Clock stopped:** about 36% of the time [GF26].
- **Stints and rotations.**
  - Stints average 14.0 ± 7.1 min, with 4.1 ± 2.0 min of rest [ESM20, 2020].
  - Mids rotate 4-6 times a match, wings 2-4 [WINGART, 2024].
  - The cap is 75 rotations [WING21, 2021].
- **Fatigue.** From Q1 to Q4, distance falls 8% and high-speed running 22.8% [ESM20, 2020].

### C4. Spacing and team shape
- **Team length x width by phase** [ALX19, 2019]:

| Phase | Our ball | Their ball |
|---|---|---|
| D50 | 82 x 70 m | 76 x 54 m |
| Defensive midfield | 86 x 71 m | 80 x 60 m |
| Attacking midfield | 80 x 63 m | 78 x 67 m |
| F50 | 71 x 61 m | 72 x 68 m |

- **At contested ball:** 36-43 m wide [ALX19, 2019].
- **Players in the ball's zone** (both teams, medians) [ALX21, 2021]:
  - 16-19 by phase;
  - 23 at stoppages in either 50;
  - 17 at midfield stoppages.
- **Distances from the ball.**
  - Most players are within about 40 m of the ball [GF26].
  - At a forward-50 ball-up, about 30 of 36 were within 25 m [GF21].
- **Crowding has grown.** At least 5 players within 5 m of the ball for 28.6% of in-play time in 2015, against
  11.2% in 2006 (in [ALX22, 2022]).
- **Repositioning.** A player can move about 30 m in the roughly 4 s a kick is in the air. Ball speed is about
  18.5 m/s (a rough estimate) [SPEN19, 2019].
- **How far a player commits to a ball** with 2 s to get there [SPEN19, 2019]:
  - 0.8 m at 2 m/s;
  - 1.6 m at 4 m/s;
  - 3.7 m at 6 m/s;
  - 5.3 m at 8 m/s.
- **UNSOURCED:**
  - distance to the nearest opponent under man-on-man against zone;
  - the gap from the team's centre to the ball;
  - men behind the ball as a count. The only proxy is the defending team having 1-2 more in its own 50
    [ALX21, 2021].

### C5. Reaction and decision
- **Video decision time:** about 2.2 s for skilled players [KAS22, 2022].
- **Reaction time in ms** for on-field AFL actions is UNSOURCED.
- **Stoppage timing.**
  - From the throw to the first kick: 2.5-3.5 s [GF26].
  - Play-on after a mark: 1-2 s [GF26].
  - 2026 restart target: about 8 s ([RULES]).

---

# D. Validation targets (per team per game)

Footywire figures are unweighted means of the 18 clubs [FW] for 2024, 2025 and 2026, the 2026 season as listed.
"AT26" is AFL Tables 2026, already in tools/balance/afl_team_rates.json (434 team-games).

| Stat | 2024 | 2025 | 2026 | AT26 |
|---|---|---|---|---|
| Disposals | 355.1 | 354.7 | 367.2 | 367.4 |
| Kicks | 212.4 | 207.9 | 212.3 | 212.3 |
| Handballs | 142.6 | 146.7 | 154.9 | 155.1 |
| Marks | 92.2 | 88.4 | 91.6 | 91.6 |
| Contested marks | 9.6 | 9.4 | 9.0 | 9.0 |
| Marks inside 50 | 11.7 | 11.7 | 12.4 | 12.4 |
| Contested possessions | 131.1 | 130.4 | 129.2 | - |
| Uncontested possessions | 215.8 | 216.1 | 226.6 | - |
| Disposal efficiency | 72.6% | 72.4% | 73.5% | - |
| Clearances | 37.0 | 37.5 | 36.1 | 36.1 |
| Centre clearances | 12.0 | 11.9 | 12.9 | - |
| Stoppage clearances | 25.1 | 25.7 | 23.2 | - |
| Hitouts | 37.7 | 39.2 | 35.7 | 35.7 |
| Inside 50s | 51.7 | 51.6 | 53.0 | 53.0 |
| Rebound 50s | 38.8 | 38.6 | 39.3 | 39.3 |
| Tackles | 59.9 | 60.2 | 57.4 | 57.3 |
| Tackles inside 50 | 10.8 | 10.9 | 10.8 | - |
| One percenters | 43.3 | 42.5 | 42.5 | - |
| Bounces | 6.2 | 7.0 | 8.1 | - |
| Clangers | 55.6 | 57.2 | 55.9 | - |
| Turnovers | 65.7 | 63.2 | 65.1 | - |
| Intercepts | 66.0 | 63.4 | 65.4 | - |
| Metres gained | ~5,857 | ~5,859 | ~6,020 | - |
| Frees for | 17.8 | 19.4 | 18.7 | 18.7 |
| Goals | 12.2 | 12.2 | 12.9 | 12.9 |
| Behinds | 10.7 | 10.8 | 11.6 | 9.5 + ~2.1 rushed |
| Goal assists | 8.7 | 8.9 | 9.5 | 9.5 |

Footywire's behinds appear to include rushed behinds.

**Other targets:**
- **Pressure** ([PRESS], Wheelo/Champion Data 2025-26):
  - pressure acts 265.6;
  - 47.7% of them in the defensive half;
  - tackles per pressure act 0.221.
- **Pressure factor:** about 163 on average [PRESS16].
- **Game types in 2025** [CD-ESPN26, 2026]:
  - contested, 38% or more of possessions from a contest: 100 games contested v 116 not;
  - high-scoring, 169 or more combined points: 106 games v 110.
- **Clubs vary widely.** Contested possessions run 118.6-139.1 and turnovers 59.1-68.7 by club ([FW], 2026).
  - An engine where every team plays the same is wrong; see E.
- **Opening Round 2026:** about 4 more goals a match than 2025 [OR26, 2026].

---

# E. How game AI gets AFL wrong

### E1. Faults reviewers named in real AFL games
- **AFL 26 (2025)** [DDL25, 2025]:
  - The AI has little sense of the match. It plays the same in Q1 and Q4, and the same winning or losing.
  - Every match has the same tempo and structure, with no team identity.
  - Stars play like everyone else, and team ratings sit too close together.
- **AFL 23:**
  - Teammates run around aimlessly instead of streaming forward in support [BA23, 2023].
  - The AI gets out of the ball carrier's way instead of tackling [STV23, 2023].
  - Marking is too easy [WP23, 2023].
- **AFL Evolution 1 and 2:**
  - Marking contests are luck [PS-EVO, 2017]; [STV-EVO2, 2019].
  - The AI takes hangers too easily and wins contests from bad positions [WP-EVO, 2017].

### E2. Real facts game AI often misses (cross-check against [GF26] section 3's 18 items)
1. **Most marks are short and uncontested.** The marked kick is 25 m on average [SPEN19]. Contested marks are only
   about 9 a team [FW], and only 1 in 4-6 aerial contests is held [GF26]; [GF21].
2. **Most disposals are rushed.** 62% are gone within 2 s, and 89% are made on the move [WOODS19]. A player who
   stops and looks around in open play is wrong.
3. **Pressure makes the kick worse; it rarely stops it.** Chasers behind seldom catch the carrier [GF26]; [GF21].
4. **Clearances are scrappy,** not clean taps to a runner [GF26]. The planned tap works 75-80% of the time
   [TW-CB].
5. **Everyone goes near the ball,** but a release player and a loose defender stay back [GF21]; [ALX21].
6. **Width changes with possession.** Compact without the ball, wide with it [ALX19].
7. **Forwards defend.** Half-forwards push up and close exits [TW-HF]. Small forwards press kick-ins [TW-KI].
8. **Kick-ins are mostly short and played on.** 91.7% are played on and 52% go short ([SHAPE]; [TW-KI]).
9. **Game state matters.** The leading team holds the ball longer [GF26]. Running falls by Q4 [ESM20]. A tag comes
   off when a team is well behind [TAG26].
10. **Rucks run far less at high speed** than mids (-48% [ESM20]) and often sit behind the ball [GF21].
11. **About 1 goal in 10 comes straight from a centre ball-up** [ABC24]. Most come from turnovers and spills
    ([SEN25T]; [GF21]).
12. **Players choose the safe short option,** not the best long one [SPEN19].
13. **Fast players commit less to balls they must turn for** [SPEN19].
14. **Wings and rotations differ.** Wings rotate least and run most [WINGART].
15. **2026 rules:** centre ball-up, standing within 5 m, about 8 s restarts, last-touch frees ([RULES]).
16. **Clubs differ widely in style** ([FW] ranges; [CD-ESPN26] game types). An engine where every team plays the
    same fails that test.

---

# F. Gaps (UNSOURCED)

No published source was found for any of these. Do not invent them; measure the engine against section D
instead.

- Distance to the nearest opponent under man-on-man against zone, and how far zone gaps open.
- Men behind the ball as a count, by tactic. The only proxy is 1-2 extra in the defending 50 [ALX21].
- Switch counts per game (only the definition is published [CD-API]).
- Handball lengths.
- League-wide time-after-mark figures. The proxies are 19.2% of disposals coming more than 3 s after a mark or
  free [WOODS19] and the GF studies.
- Distance-by-role tables for 2024-26.
- Reaction times in milliseconds (only video decision times exist [KAS22]).
- Probabilities of kick against handball against run under each pressure level.
- League average score per inside 50 (only club figures of about 40-48%).
- The share of kicks 40 m or longer.
- Exact lead distances, spill-zone distances and the gathering threshold.

# G. Centre ball-up and contest facts (added 2026-12-05, footballing-brain spec)

### G1. The 2026 Laws at a centre ball-up [LAWS26]
- The umpire throws the ball up; there is no bounce (Law 12.2.2).
- Height: the Laws give none. An umpiring handbook says throw it "twice the height of your rucks and straight"
  [AFLQ-UMP26]. No height in metres was found.
- Markings (Law 3.5): centre square 50 x 50 m; centre circle 3 m across; outer circle 10 m across, both split by
  a line parallel to the goal lines.
- Rucks (Laws 13.1(c), 13.2): one a side inside the 10 m circle, in his defensive half. He may enter his attacking
  half or leave the 10 m circle only once the ball is thrown up. Nobody else enters the 10 m circle before then.
  Breach: free kick to the other ruck. Law 18.4.3(e) says "Centre Circle" (the 3 m one) instead: the Laws
  contradict each other here.
- 6-6-6 (Law 13.1): 6 a side in each 50; 4 a side in the centre square, the ruck one of them; one a side in each
  shaded wing area (Diagram 2). Breach: free kick at the centre; deliberate breach, free kick and 50 m (18.2.2).
- Holding the ball (Law 18.6): a man legally tackled gets a chance to dispose of it. If he had already had one
  ("Prior Opportunity": balanced and steady, trying to evade or fend an opponent, after a mark or a free kick, or
  driving his head into a man) he must kick or handball it "immediately", or it is a free kick to the tackler
  (18.1.1(d)), taken where he or the ball is, whichever is worse for his side (18.1.2). No time is given.
- Running with it (Law 18.13(c)): a free kick against a man who "does not bounce or touch the football on the
  ground at least once every 15 metres", straight or not. Bouncing it he is still in possession (Part B).
- No nominated ruck: play restarts at once; third man up still banned; the ball must hit the ground first [AFL7].

### G2. Setup and roles
- Mids: most often one ahead of the centre circle, one behind, one beside the ruck on his preferred hand; some
  clubs put two behind or two ahead [ABC24]. No distances published.
- An older AFL guide names a sweeper (usually the centreman), a receiver (rover) and a protector (ruck-rover); a
  receiver under pressure handballs to the wing coming into the square [AFL-RUCKG]. Its "don't tap backwards"
  conflicts with the 2024 coaches who hit backwards [ABC24].
- 2019 examples: Adelaide started its wings on the defensive side of centre while most clubs stood them
  traditionally; its backs stood close to their men and its key forward started in the goal square [AFL-WASH19].
- Not found: how far mids stand from the ruck; which wing goes in after the tap.

### G3. Hitouts and clearances (Champion Data definitions)
- Hitout: knocking the ball out of a ruck contest at a stoppage with clear control. Hitout to advantage: one that
  reaches an intended teammate [CD-GLOSS].
- Win %: hitouts over all ruck contests, so a contest nobody wins counts against both rucks [WHEELO-DEF].
- The 58% (Darcy Cameron, [TW-CB]) is centre ball-ups only, early 2024. The 42.47% in
  `tools/balance/afl_ruck_rates.json` is the 2026 average of each club's No. 1 ruck over every stoppage. The best
  regular ruck in 2026 won 51.8% (Ned Moyle; repo Champion Data stats, `docs/research/wheelo/`).
- Won by neither ruck: about 21% of ruck contests in 2026 (19.7% in 2025), worked out from the repo's Champion
  Data player stats (`docs/research/wheelo/afl_player_stats_2026.json`: total hitouts over half the ruck
  contests = 78.6%). Derived here, not published; it assumes each contest is logged once per side.
- Clearance: the first effective disposal in a chain that clears the stoppage area, or an ineffective or clanger
  kick that clears it; a handball counts only if effective [CD-GLOSS]. Centre clearance: a clearance from a centre
  ball-up [AFLW-GPD]. A soccer off the ground is a kick under the Laws; whether it can earn a clearance is not
  stated. The size of the "stoppage area" is not published.
- Throw-up to clearance or first kick: only [GF26] has it (2.5-3.5 s).

### G4. Pressure and tackles
- Physical pressure goes with low kick effectiveness (an association rule at 37%, 29,153 kicks from junior, state
  and AFL games; not an efficiency rate) [BROWNE19].
- Pressure-act weights: corralling 1.2, chasing 1.5, closing 2.75, physical 3.75; no distances [AFL-PRESS16].
- Effective tackle rate (effective tackles over attempts): clubs 65.8-74.3% after round 9, season not stated
  [MFC-TKL]; best player in 2025, 83% [ESPN-SK25].
- Not found: kick, handball or run split under pressure; league disposal efficiency with and without pressure;
  distances for each pressure type; how far from the carrier a tackle starts.

### G5. Judging a high ball
- Not found: any AFL measure of how far off a player's first guess of a dropping ball's landing spot is, or how it
  depends on reading the play. A baseball study was dropped (director, 2026-12-09: "why are you talking about
  baseball"). The grand final counts are in data/brain/sources.json, gap N3-READ.

### G6. Game styles
- A "contested game": 38% or more of possessions won from a contest [CD-ESPN26].
- The side winning contested possession won 75% of games in 2021 and a record-low 60% in 2025; clubs are moving to
  turnover-based play [AFL-CP25].
- Club stoppage shapes (a blog compiling analysts, weak): Carlton gave up a player at stoppages for an extra
  defender in 2024; Brisbane's medium forwards come up to the contest, then spread once the ball is won;
  Collingwood hunts stoppages when protecting a lead [ART-BLOG25].

### G7. Body and ball numbers
- **The game's Speed rating** (`tools/wheelo/attributes.py:155-161, 577-584`): with GPS, rating = 70 + 8 x (top
  km/h - 32.5), 1-98 (32.5 km/h = 70, 35 = 90, 36+ = 98, 30 = 50); with no GPS, from the combine 20 m time,
  rating = 90 - 133.3 x (s - 2.80) (2.80 s = 90, 2.95 = 70, 3.10 = 50); with neither, a position base capped at
  68 (ruck base 32). Read backwards, every rating gives both a top speed and a 20 m time.
- **20 m sprint:** elite AFL means 2.94-3.13 s; draft camp 3.04-3.05 s [HAY17]; combine record 2.75 s; the
  combine times 5, 10 and 20 m splits, best of three [AFL-COMB]. Ruck prospects 2.98-3.01 s [AFL-RUCK19].
- **Sprint model:** speed at time t = top speed x (1 - e^(-t/tau)); the greatest acceleration is top speed / tau;
  timing-gate starts get a fixed +0.3 s correction [VESC21, after Furusawa 1927 and Samozino 2016]. Women's soccer
  players reach 6.6-7.2 m/s² at most [VESC21].
- **Braking:** match decelerations reach -5.7 to -6.3 m/s² against accelerations of 4.4-4.7 m/s² (soccer)
  [HARP22]; tested maxima -8.6 to -9.0 m/s² (American football) [PHIL24]. No AFL figure found.
- **Turning:** 28 male under-20 soccer players ran a 17 m arc of 9.15 m radius at 6.45 m/s (strong side) and
  6.27 m/s (weak side), against 6.70 m/s over a straight 17 m [LOTU20]. Those are averages from a standing start
  0.5 m behind the line, so each man was going faster than that round most of the bend. With the start taken out by
  the sprint curve above he settles at 7.4 m/s (strong side) and 7.0 (weak): 6.0 and 5.4 m/s² of sideways push
  (speed² / radius). 18 youth players round bends of 7.15 and 9.15 m, worked the same way, come to 4.9-6.9 m/s²
  [SOLL26]. The ten figures average 5.8. No AFL turning figure found.
- **Bouncing it on the run:** 14 male professional handball players ran 10, 20 and 30 m in 2.01, 3.33 and 4.60 s
  without the ball and 2.09, 3.49 and 4.83 s bouncing it [STAM23]: on the sprint curve above, the same start and
  0.94 of the top speed. The bounces were not counted. 18 Australian footballers were timed over 20 m with and
  without bounces in 1996 (Young, Hawken and McDonald), but only the abstract is open to read.
- **How a running bounce is done:** held "around 30° upwards from the horizontal", pushed to the ground "around
  1.5–2 metres" in front, further out the faster he runs, landing on the end furthest from him, so that it bounces
  "directly back into their waiting hands". "Even top level players will occasionally lose the ball when it bounces
  on its point"; how often is not given [BOUNCEWIKI].
- **Running with a man:** over 18,088 one-on-ones in 306 professional Japanese soccer games "the defender seeks to
  minimize their future relative speed to the attacker" [YAMA26]: he matches his man's run. No reaction time,
  look-ahead or closing speed given; no AFL study found.
- **Running at a man on the move:** people walking to meet a moving target keep it on the same bearing: "human
  interception behavior is best accounted for by the constant bearing model" [FAJW07, abstract only read; walkers,
  not footballers].
- **Ruck reach:** running vertical jump reach (absolute) up to 362 cm; 2015 rucks 337-362 cm at 200-203 cm tall
  [TOPEND15]. Ruck standing/running jumps 70-78 / 85-91 cm (2013, 198-207 cm tall) [AFL-RUCK13]. Throw-up height
  "twice the height of your rucks" [AFLQ-UMP26], so about 4 m.
- **The ball:** 720-730 mm long circumference, 545-555 mm across, 69 kPa (Law 4.1) [LAWS26]; 450 g [BALL07];
  up to 8% (about 40 g) mass spread between balls [VU-BALL]; about 276 x 172 mm; drag coefficient 0.10 point-first,
  about 0.55 side-on [ALAM12].
- **Kicks:** foot speed 22.1 m/s for a distance kick, 17.7 m/s for a 20 m kick [PEAC17]; ball speed gained in foot
  contact 25.0 m/s (50 m kick), 22.1 m/s (30 m kick) [BALL07]; elite longest kicks 55.5-63.4 m [BALL07].
- **Handballs:** hand speed 10.4 m/s (to a man 10 m away, as fast as he could), 9.8 m/s (a target 6.5 m away), one
  player; game handballs run from under 2 m to over 10 m [PARR09]. At a target 5 m away, four elite players: 7.1 m/s
  on their hits and 7.7 on their misses [PARR12].
- Not found: 5 and 10 m combine norms; AFL acceleration or braking in m/s²; ruck top speed against other
  positions; standing reach by position; how the ball bounces and rolls on turf; handball and hit-out ball
  speeds; how close and how slow a ground ball must be to gather; spacing in packs. `LOOSE_BALL_TRAVEL.md` gives
  real loose-ball times as checks only.

---

### G8. Second pass

Codes refer to the source register at the end. "Derived" means my own arithmetic from a sourced number. Everything else is the source's own claim.

**1. Ball bounce and roll on turf**
- COR of an oval ball landing on its side (long axis horizontal), dropped from 1.0 m (4.43 m/s at impact): 0.82 ± 0.01. Landing on its end (long axis vertical): 0.75 ± 0.01. Ball: 286 × 180 mm, 433 g, close to an NCAA ball. Surface: carpet over concrete. [CROSS] Other code / general, not a Sherrin on grass.
- The paper says: "The COR of a football is typically about 0.8." [CROSS] Other code / general.
- At oblique landings the vertical rebound ratio vy2/vy1 is typically 0.6-0.8, with a minimum of about 0.6 at 50° inclination. [CROSS] Other code / general.
- The horizontal bounce ratio vx2/vy1 peaks at 0.46 when the ball leans 50°, which gives a maximum bounce angle of about 37° from vertical. [CROSS] Other code / general.
- Spin after the bounce is 10-20 rad/s. Effective friction is at most about 0.27-0.30, near 45°. [CROSS] Other code / general.
- The forward bounce is fastest when the ball leans forward about 45°. A kicked ball that would normally bounce to about 0.5 m can instead rise to 2 m or more, or skid below 0.1 m, depending on its orientation at impact. [CROSS] Qualitative only, not a measured distribution. Other code / general.
- The introduction notes a ball can bounce "as if its coefficient of restitution (COR) suddenly increased well above unity". [CROSS]
- The AFL / Cricket Australia standard is for synthetic turf. It tests with a calibrated ROUND ball (about 430 g), not a Sherrin. [AFLCA18] AFL (official), synthetic turf, round ball.
  - Vertical rebound from 2.00 m must be 0.6-1.0 m. Derived: COR = √(h/2) ≈ 0.55-0.71.
  - Ball roll after release from 1.00 m on a 45° ramp must be 4.0-12.0 m. Derived: with a ramp exit speed of about 3.2 m/s [ISSS], v²/(2d) gives an average deceleration of about 0.43-1.28 m/s².
  - Angled rebound at 50 km/h and 15° must keep 45-70% of horizontal speed.
- A ball released from 1 m on the standard ramp meets the surface at about 3.2 m/s, and the slowing gets smaller as the ball slows. [ISSS] General, round ball.
- Natural grass, third pass (9 Dec 2026). No AFL ball has been measured rolling on grass; these are soccer-ball tests:
  - Test plots: roll 7.18 m at a 12 mm cut, 6.99 m at 22 mm, 6.51 m at 32 mm (single cells 5.62-8.06 m; ramp height not stated). [SALMAN19] Other code, natural grass.
  - Professional pitches: 160 mm less roll for each 1 mm of grass height (18-38 mm), and 6-36% more in worn goal areas (abstract only). [REYN04] Other code, natural grass.
  - FIFA's top band for a natural pitch is 4.0-10.0 m of roll, with grass cut 22-28 mm (cool season). [FIFA-NPR22] Other code, natural grass.
  - Players accepted any roll from 5 to 10 m on 49 UK natural-turf soccer fields. [CANAWAY90] Other code, natural grass.
  - On synthetic turf the slowing is about 0.8-1.0 m/s² at about 2.5 m/s, and falls as the ball slows. [KOLITZUS] Other code, synthetic.
- Not found: COR of an AFL ball on natural grass; rolling or sliding deceleration of an oval ball on grass; a measured distribution of bounce-direction scatter.

**2. Handball and hit-out ball speed**
- Hand speed at ball contact in a maximal handball: 9.9 ± 0.83 m/s with the preferred hand and 9.45 m/s with the non-preferred hand. [PAR] AFL.
- The same thesis cites Parrington, Ball, MacMahon & Taylor (2009, ISBS) for maximal handballs: 10.4 m/s preferred hand, 10.1 m/s non-preferred. [PAR] AFL.
- Hand speed in an accuracy handball task: 7.1-7.7 m/s (Parrington et al. 2012, cited in PAR). [PAR] AFL.
- The thesis notes it had no direct ball-speed measurements and uses hand speed as a stand-in. Derived: treat ball speed as at least hand speed, so roughly 7-10.5 m/s, unverified. [PAR]
- Not found: a measured handball ball speed; any hit-out (ruck tap) ball speed.

**3. Ground-ball gather**
- Handball efficiency by how the ball was taken: caught in the air 89% (60% of handballs), picked up below the knee 76% (25%), above the knee 77% (15%); 1,140 handballs from 14 AFL games (thesis Table 2.3; Parrington, Ball & MacMahon 2013, IJPAS 13(3):759-772). The 21% drop in the thesis is for handballs made by a player on the ground. [PAR] AFL.
- Not found (third pass, 9 Dec 2026): a published rate of fumbles by a player with no one near him.
- Pick-ups above and below the knee differed by only about 1% in efficiency. [PAR] AFL.
- Overall handball efficiency in the thesis sample was 84%. The thesis cites Champion Data 2012 at 80%. [PAR] AFL.
- 65-85% of sprints in AFL games start from a moving start. [PRY25] AFL. This is about running acceleration, not gathering the ball.
- Arm length averaged 83.5 cm (74.7-92.1 cm, 99 players) at the 2010 AFL draft camp. [TOPEND10] AFL, secondary source.
  The director set the pick-up limit on 9 Dec 2026: within arm's reach, and the ball meeting the hands at 5 m/s or less.
- Not found: a measured reach while bending at speed; a measured ball-speed limit for a clean gather; gather success rates.

**4. Spacing at stoppages, centre ball-ups and packs**
- Centre square 50 × 50 m; Centre Circle 3 m in diameter; outer Ten Metre Circle 10 m in diameter. [LAWS26] AFL (official). Law 3.5.
- At a centre throw-up each team has four players in the centre square, one being the ruck inside the Ten Metre Circle in their defensive half. Each team has one player in each wing area and six in each 50 m arc. [LAWS26] AFL (official). Law 13.1.
- Law 13.2(b): "No other Player may enter the Ten Metre Circle until the football is thrown up..." [LAWS26] Derived: centre midfielders start at least 5 m from the centre.
- From 2026 the centre bounce is a throw-up, and rucks may not cross the centre circle line to engage before the contest. At least one ruck jumped in only 21% of 2025 centre bounces. [AFLRC26] AFL (official media).
- Law 18.3.4: shepherding contact is allowed only when the ball is within 5 m. [LAWS26] AFL (official).
- Earlier congestion coding counted players within 5 m of the ball. [ALE22] AFL, peer reviewed.
  - 28.6% of time in play had at least five players within 5 m of the ball (data to 2015, nearly double 2006).
  - Players sat in a congestion cluster for 23-26% of a game.
  - More than 60% of disposals happened in high congestion or near it.
  - Data: 56 matches at Marvel Stadium (159.5 × 128.8 m), 10 Hz tracking.
- The usual centre setup puts one midfielder forward of the circle, one behind, and one on the ruck's preferred-hand side. No distances given. [ABC24] AFL (media, ABC's own data).
- Around-the-ground stoppages: players start about 5 m from the ruck contest. This comes from an unofficial AFL Academy slide deck, search snippet only; low confidence.
- Not found: distance of midfielders from the ruck at around-the-ground ball-ups (official or measured); spacing within marking packs.

**5. Which wingman goes in after the tap**
- Wingers start on the wing, then run in behind the contest. This is club coaching material, a search snippet only. [GJ22] AFL (community club).
- An AFL coaching snippet mentions "the wingman coming into the square" as a handball receiver; the source document was not identified.
- Some teams start their wingers on the defensive side: Brisbane pushed one winger to the defensive end, and the Crows started both on the defensive side. [AFLPS] AFL (official media).
- AFL coaching guide "The Coach": centre-bounce setups ("best players in", "man up", "set up" with a hit zone). Nothing on wingmen. [AFLC13] AFL (official coaching).
- Not found: any coaching or analytic source saying whether the ball-side or far-side wingman goes in.

**6. Pressure**
- Champion Data pressure points: corralling 1.2, chasing 1.5, closing 2.25, physical 3.75. [ESS] AFL (club media quoting Champion Data). AFL.com.au gives closing as 2.75 [AFLPP], so the closing value conflicts between sources.
- Champion Data definitions:
  - corralling: holding space in front of the carrier;
  - chasing: from behind, gaining ground;
  - closing: close to contact, from the front or side;
  - physical: a hand on the player as he disposes of the ball.
  [ESS] [AFLPP]
- Champion Data has five pressure classes at disposal: physical, closing, chasing, corralling and none. [CDG] AFL (official).
- A match pressure factor of 180 or more counts as high pressure; the factor is pressure points per 100 chances to apply pressure. [ESPN22] AFL (media quoting Champion Data).
- Kick effectiveness, 29,153 kicks coded with Champion Data pressure codes [BRO19] (AFL, State and U18, peer reviewed):
  - average: 54%;
  - to an open target: 70%;
  - under physical pressure: 37%, the lowest;
  - frontal pressure: 43-56%;
  - physical pressure: 37-71% depending on time in possession;
  - 0-2 s in possession: 50%; 4-6 s: 64%;
  - from a stoppage, under pressure, in under 2 s: 14.6%.
- AFL training data, 1,014 skill involvements [TEU21] (AFL training, peer reviewed):
  - 72% handballs, 28% kicks;
  - pressure mix: none 55%, frontal 25%, chase 12%, physical 8%;
  - 83.2% effective, against the 2019 AFL match rate of 71.5%;
  - pressure was coded only within 3 m of the carrier (it cites Woods et al. 2019 for the 3 m boundary);
  - only physical pressure clearly reduced effectiveness.
  - Derived: the closest published pressure radius is 3 m.
- Handball pressure classes [PAR] (AFL):
  - high: tackled during the handball;
  - moderate: opponent within 5 m, tackle imminent;
  - low: opponent within 5 m, decision not affected;
  - none: no opponent within 5 m.
- Handball pressure results [PAR] (AFL):
  - 46% of handballs were under moderate or high pressure; Dawson et al. 2004 is cited for 55-61% contested;
  - efficiency was about 30% lower under high pressure than under low;
  - share under high pressure by zone: 14% in defensive 50, 26% in midfield, 42% in forward 50;
  - of successful moderate/high-pressure handballs, 40% were released in under 1 s, 31% in 1-3 s, 19% after more than 3 s.
- In 2019, 82% of handballs reached a teammate against 64% of kicks, with no pressure split (AFL figures cited in a 2023 J Sports Sci paper). [JSS23] AFL.
- Single-player examples only, not league rates: one player's handball efficiency under physical pressure was 88.5% (minimum 20 such handballs), and one player's pressure-adjusted kick rating was +17.7%. [ESPN25] AFL (media).
- Not found: official Champion Data distances in metres for each pressure type (only an unreliable blog gives "3 m"); the kick / handball / run split under pressure versus none in matches; disposal efficiency under pressure versus none at league level in matches; the distance at which a tackle attempt starts (AFL or rugby).

**7. Acceleration, deceleration and sprint times**
- Definitions [HAR19] (multi-sport review, peer reviewed):
  - general thresholds: high intensity above 2.5 m/s², very high above 3.5 m/s²;
  - the AF studies used above 2.78 m/s² (Coutts et al. 2010; Johnston et al. 2015).
- Australian football counts [HAR19] (AF data inside the review):
  - 51-125 decelerations and 38-103 accelerations per match; AF had the second-largest excess of decelerations over accelerations (SMD −1.15);
  - per match by position (accelerations / decelerations): tall backs 94 / 109, mobile backs 103 / 120, midfielders 101 / 116 (Coutts);
  - distance in high-intensity acceleration: team 194 m, midfielders 202, fixed defenders 190, fixed forwards 176, rucks 133 (Johnston 2015);
  - high-intensity deceleration distance: 149 m;
  - time spent: 89 s accelerating and 64 s decelerating;
  - rucks made fewer accelerations and decelerations than nomadic players.
- 2008 AFL GPS study [WIS10] (AFL, peer reviewed, 1 Hz GPS):
  - maximum velocity about 30 km/h (derived: about 8.3 m/s);
  - an acceleration is counted as gaining more than 4 km/h in 1 s (derived: about 1.1 m/s²);
  - a rapid acceleration is more than 10 km/h in 1 s (derived: about 2.8 m/s²).
- 20 m sprint times [HAY17] (AFL pathway, peer reviewed). No 5 m or 10 m splits reported.

  | Level | 20 m sprint (s) |
  |---|---|
  | Elite AFL | 2.94-3.13 |
  | State U18 | 2.99-3.16 |
  | National Draft Camp | 3.04-3.05 |
  | National Championship | 3.09 |
  | Senior State | 3.11-3.22 |

- The AFL Draft Combine 20 m sprint records 5, 10 and 20 m splits from a crouch start. 20 m records: 2.75 s (2010), 2.78 s (2013), 2.79 s (2004). [AFLDC] AFL (official).
- One 10 m split: 1.720 s, third place at the 2026 combine. [NIT26] AFL (media). A single data point, not a norm.
- AF sprint speed thresholds in the literature are above 4.00 or 4.17 m/s. [HAR19]
- Not found: a peak acceleration or deceleration in m/s² for AFL players; published 5 m / 10 m norms (the combine records them but publishes no norms).

**8. Ruck top speed and standing reach**
- Ruckmen had the lowest running outputs of the three position groups; no peak speed reported. [REN22] AFL, peer reviewed.
- Rucks made fewer high-intensity accelerations and decelerations and covered less high-intensity acceleration distance (133 m against a team average of 194 m). [HAR19] AFL.
- A 2008 AFL GPS report says rucks had a lower top speed in play than all other positions. Search snippet only, unverified.
- A 2023 UOW study found position had no effect on near-maximal speed exposures. Search snippet only, unverified. This does not conflict with the line above, which is about absolute top speed.
- The combine measures standing reach; the vertical jump is reach height minus standing reach. [AFLDC] AFL (official).
- A 2013 ruck prospect's profile (search snippet) gives 207 cm, but checked on 9 Dec 2026 that is his height, not his standing reach; it gives no reach figure.
- Not found: ruck top speed in m/s or km/h compared with other positions; mean standing reach by position.

Notes on the evidence (second pass):
- Unverified, search snippet only: GJ22, the AFL Academy "5 m" figure, the 2008 ruck top-speed claim, and the 2023 UOW speed-exposure claim.
- Could not be read (paywall, firewall or login): the Edwards ECU force-velocity papers, the Jackson 2024 Swinburne thesis on spatial data, and Champion Data's API docs.
- The closing-pressure value conflicts: 2.25 [ESS] against 2.75 [AFLPP].
- No files were written.

# Source register

| Code | Source | Year | URL |
|---|---|---|---|
| RULES | In-repo RULES_2026.md, from the 2026 Laws PDF | 2026 | https://resources.afl.com.au/afl/document/2026/02/13/8676d880-481a-4211-a479-305f138ce8b6/Laws-of-Australian-Football-Final-13-February-2026-.pdf |
| AFL7 | AFL.com.au, the seven 2026 rule changes explained | 2025 | https://www.afl.com.au/news/1464391/explainer-the-seven-afl-rule-changes-coming-in-for-2026 |
| ESPN-R1 | ESPN, centre bounce scrapped, sub removed | 2025 | https://www.espn.com/afl/story/_/id/46442874/afl-centre-bounce-scrapped-substitute-rule-removed-changes |
| ESPN-R2 | ESPN, last disposal, ruck nominations, protected area | 2025 | https://www.espn.com/afl/story/_/id/46763883/afl-rule-changes-2026-last-disposal-ruck-nominations-goal-square-protected-area |
| OR26 | AFL.com.au (Twomey), new rules cut dead time | 2026 | https://www.afl.com.au/news/1475448/new-afl-rules-cut-dead-time-despite-rise-in-match-length/amp |
| HTB24 | AFL.com.au, holding-the-ball free kicks rise | 2024 | https://www.afl.com.au/news/1144513/sharp-rise-in-holding-the-ball-free-kicks-after-afl-rule-tweak |
| OSH06 | O'Shaughnessy, Possession Versus Position: Strategic Evaluation in AFL (J Sports Sci Med), field equity by place and phase | 2006 | https://pmc.ncbi.nlm.nih.gov/articles/PMC3861752/ |
| SETSHOT | Wikipedia, Set shot (30 s to start the approach) | read 2026 | https://en.wikipedia.org/wiki/Set_shot |
| GF26 | In-repo REAL_AFL_GF2026_Q4_STUDY.md | 2026 | docs/research/ |
| GF21 | In-repo REAL_AFL_GF2021_HIGHLIGHTS_STUDY.md | 2026 | docs/research/ |
| VIS | In-repo AFL_MATCH_VISUALISATION_AND_TACTICS_RESEARCH.md | 2026 | docs/research/ |
| ROLE, SHAPE, PRESS | In-repo afl_role_rates / afl_shape_rates / afl_pressure_rates.json (AFL Tables, Wheelo, DFS, Sheehan 2021) | 2024-26 | tools/balance/ |
| FW | Footywire team averages (swap year; add &advv=Y for advanced stats) | 2024-26 | https://www.footywire.com/afl/footy/ft_team_rankings?year=2026&type=TA&sby=2 |
| CD-ESPN26 | ESPN (Walsh), Champion Data's new 2026 stats | 2026 | https://africa.espn.com/afl/story/_/id/47924207/afl-stats-champion-data-2026-new-statistics-speed-ball-movement-last-touch-rule |
| CD-API | Champion Data API v1.13 release notes (switch definition) | 2023 | https://docs.api.afl.championdata.com/release-notes/V1/v1.13 |
| PRESS16 | AFL.com.au, The pressure kings | c.2016 | https://www.afl.com.au/news/92481/the-pressure-kings-who-applies-the-heat-at-your-club |
| WOODS19 | Woods, Jarvis, McKeown, Sports 7:159 | 2019 | https://researchonline.jcu.edu.au/58920/ |
| SPEN19 | Spencer et al., Front Psychol 10:1777 | 2019 | https://doi.org/10.3389/fpsyg.2019.01777 |
| KAS22 | Kassem et al., Front Sports Act Living 4:899217 | 2022 | https://www.frontiersin.org/journals/sports-and-active-living/articles/10.3389/fspor.2022.899217/full |
| WALK24 | Walker et al., handball execution, J Sports Sci 42(1):3-8 | 2024 | https://www.pubmed.gov/38369857/ ; https://www.deakin.edu.au/about-deakin/news-and-media-releases/articles/deakin-research-reveals-how-to-perform-the-perfect-afl-handball |
| ALX19 | Alexander et al., team shape by phase, J Sports Sci | 2019 | https://vuir.vu.edu.au/38278/ |
| ALX21 | Alexander et al., PLOS ONE e0254591 | 2021 | https://doi.org/10.1371/journal.pone.0254591 |
| ALX22 | Alexander et al., congestion, PLOS ONE e0272657 | 2022 | https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0272657 |
| ESM20 | Esmaeili, Clifton, Aughey, Front Sports Act Living 2:579264 | 2020 | https://doi.org/10.3389/fspor.2020.579264 |
| WING21 | Wing et al., narrative review, BMC SSMR 13:136 | 2021 | https://pmc.ncbi.nlm.nih.gov/articles/PMC8549340 |
| WING22 | Wing et al., WAFL phases, BMC SSMR 14:33 | 2022 | https://pmc.ncbi.nlm.nih.gov/articles/PMC8889669 |
| REN22 | Rennie et al., Sensors 22:9887 | 2022 | https://pmc.ncbi.nlm.nih.gov/articles/PMC9785180/ |
| JAN21 | Janetzki et al., meta-regression 2005-2017 | 2021 | https://pmc.ncbi.nlm.nih.gov/articles/PMC8081813/ |
| RUN19 | AFL.com.au, Running amok | 2019 | https://www.afl.com.au/news/133451/running-amok-your-clubs-speed-machines-and-endurance-beasts |
| TW-CB | AFL.com.au (Twomey), The middle men | 2024 | https://www.afl.com.au/news/1110954/the-middle-men-inside-the-organised-chaos-of-a-centre-bounce-battle |
| ABC24 | ABC (Atkinson, Lawson), mysteries of centre bounces | 2024 | https://www.abc.net.au/news/2024-04-13/unpacking-the-mysteries-of-afl-centre-bounces/103700434 |
| TW-HF | AFL.com.au (Twomey), It's not glamourous | 2024 | https://www.afl.com.au/news/1100132/its-not-glamourous-footys-most-underappreciated-role |
| WINGART | AFL.com.au, How to judge a wing | 2024 | https://www.afl.com.au/news/1145478/how-to-judge-one-of-footys-most-unheralded-roles |
| TW-KI | AFL.com.au (Twomey), The art and science of kick-ins | 2024 | https://www.afl.com.au/news/1130107/mission-impossible-the-art-and-science-of-kick-ins |
| ABC15 | ABC (Coventry), West Coast web | 2015 | https://www.abc.net.au/news/2015-10-02/afl-grand-final-west-coast-eagles-hawthorn-tactics/6822532 |
| ESPN20 | ESPN (Seewang), From the coach's box: game plans | 2020 | https://www.espn.com/afl/story/_/id/29167675/from-afl-coach-box-part-1-game-plans |
| TAG26 | AFL.com.au (Schmook), Tag, you're it | 2026 | https://www.afl.com.au/news/1555931/tag-youre-it-inside-footys-ultimate-tactical-battle |
| WAFB14 | WA Football, Positional coaching: full back | 2014 | https://wafootball.com.au/?p=18483 |
| AFLV26 | AFL Victoria Coaching Forum notes (blog) | 2026 | https://aussierulestraining.blogspot.com/2026/03/afl-victoria-coaching-forum-2026-part-1.html |
| YC24 | AFL Youth Coaching Curriculum | 2024 | https://play.afl/sites/default/files/2024-03/Youth_Coaching_Curriculum_March24.pdf |
| SEN25F | SEN (Sciberras), the evolving forward role | 2025 | https://www.sen.com.au/news/2025/05/19/the-evolving-forward-role-that-clubs-must-adopt-in-2025 |
| SEN25T | SEN, bizarre statistical feats through five rounds | 2025 | https://www.sen.com.au/news/2025/04/15/the-afls-bizarre-statistical-feats-through-five-rounds |
| TGT24 | AFL.com.au (Black), Target acquired | 2024 | https://www.afl.com.au/news/1135156/target-acquired-who-your-club-aims-for-inside-50/amp |
| RUCK17 | AFL.com.au, Ruck and role | c.2017 | https://www.afl.com.au/news/42739/ruck-and-role-how-the-position-has-evolved |
| RUCKS16 | AFL.com.au, Ruck strategy: the centre bounce ([VIS] S16) | n.d. | https://www.afl.com.au/news/538341/ruck-strategy-the-centre-bounce |
| AFLW-DEF | AFL.com.au, AFLW revolution: defence | 2024 | https://www.afl.com.au/aflw/news/1325750/aflw-revolution-defence |
| LAWS26 | AFL, Laws of Australian Football 2026 (read directly, clause numbers) | 2026 | https://resources.afl.com.au/afl/document/2026/02/13/8676d880-481a-4211-a479-305f138ce8b6/Laws-of-Australian-Football-Final-13-February-2026-.pdf |
| AFLQ-UMP26 | AFL Queensland, Introduction to Umpiring Handbook | 2026 | https://play.afl/sites/default/files/2026-02/Introduction%20to%20Umpiring%20Handbook%202026.pdf |
| AFL-RUCKG | AFL.com.au, Ruck strategy: the centre bounce (undated) | ? | https://www.afl.com.au/news/538341 |
| AFL-WASH19 | AFL.com.au, pre-season rules wash-up | 2019 | https://www.afl.com.au/news/133102 |
| CD-GLOSS | AFL.com.au, Champion Data stats glossary | ? | https://www.afl.com.au/news/144837 |
| WHEELO-DEF | Wheelo Ratings, stats definitions | 2026 | https://www.wheeloratings.com/afl_stats.html |
| AFLW-GPD | AFL, AFLW game play definitions | ? | https://www.afl.com.au/aflw/about-aflw/definitions |
| BROWNE19 | Browne, Sweeting, Davids, Robertson, Human Movement Science 66 (abstract read via Europe PMC) | 2019 | https://europepmc.org/search?query=Browne%20Sweeting%20Davids%20Robertson%20kicking%20pressure |
| AFL-PRESS16 | AFL.com.au, The pressure kings | c.2016 | https://www.afl.com.au/news/92481 |
| MFC-TKL | Melbourne FC, Stats Incredible: tackling the tackle (season not stated) | ? | https://www.melbournefc.com.au/news/751670 |
| ESPN-SK25 | ESPN, Champion Data, 61 skills | 2025 | https://africa.espn.com/afl/story/_/id/45546603 |
| AFL-CP25 | AFL.com.au (Schmook), contested possession and winning | 2025 | https://www.afl.com.au/news/1366579 |
| ART-BLOG25 | Aussie Rules Training blog, playing styles of AFL teams in 2025 (weak: a blog) | 2025 | https://aussierulestraining.blogspot.com/2025/11/playing-styles-of-afl-teams-in-2025.html |
| HAY17 | Haycraft et al., Physical characteristics of players within the AFL participation pathways: a systematic review | 2017 | https://europepmc.org/article/PMC/PMC5736505 |
| AFL-COMB | AFL, Draft Combine (tests, records) | 2026 | https://www.afl.com.au/draft/combine |
| AFL-RUCK19 | AFL.com.au (Guthrie), Athletic ruckmen abound in 2019 draft crop | 2019 | https://www.afl.com.au/news/53919 |
| AFL-RUCK13 | AFL.com.au (Twomey), Big boys head to draft combine | 2013 | https://www.afl.com.au/news/43574 |
| VESC21 | Vescovi and Jovanovic, Sprint mechanical characteristics of female soccer players | 2021 | https://europepmc.org/article/PMC/PMC8192793 |
| HARP22 | Harper et al., Biomechanical and neuromuscular performance requirements of horizontal deceleration | 2022 | https://europepmc.org/article/PMC/PMC9474351 |
| PHIL24 | Philipp et al., Between-rater reliability for radar deceleration | 2024 | https://europepmc.org/article/PMC/PMC11246955 |
| LOTU20 | Loturco et al., Curve sprinting in soccer: relationship with linear sprints and vertical jump performance (Biol Sport 37(3):277-283) | 2020 | https://europepmc.org/article/PMC/PMC7433323 |
| SOLL26 | Solleiro-Duran et al., Does curvilinear sprint training with different radii improve multidirectional speed and sprint mechanics in youth soccer players? (Biol Sport) | 2026 | https://europepmc.org/article/PMC/PMC13217406 |
| STAM23 | Stamenkovic et al., Correlation between linear speed, change of direction speed and dribble deficit in male handball players (Journal of Men's Health) | 2023 | https://www.jomh.org/articles/10.22514/jomh.2023.063 |
| BOUNCEWIKI | Wikipedia, Running bounce (how it is held, struck and penalised) | read 2026 | https://en.wikipedia.org/wiki/Running_bounce |
| YAMA26 | Yamazaki et al., A behavioral principle underlying attacker-defender interactions in soccer (arXiv 2607.05845) | 2026 | https://arxiv.org/abs/2607.05845 |
| FAJW07 | Fajen and Warren, Behavioral dynamics of intercepting a moving target (Exp Brain Res 180(2):303-319; abstract read) | 2007 | https://pubmed.ncbi.nlm.nih.gov/17273872/ |
| TOPEND10 | Topend Sports, 2010 AFL draft camp results | 2010 | https://www.topendsports.com/sport/afl/combine/results-2010.htm |
| TOPEND15 | Topend Sports, 2015 AFL draft combine results | 2015 | https://www.topendsports.com/sport/afl/combine/results-2015.htm |
| BALL07 | Ball, weighted balls and foot-ball interaction (JSSM Suppl 10) | 2007 | https://www.jssm.org/suppls/10/Suppl.10.p44-46.pdf |
| VU-BALL | Farrow, Ball and Westerbeek, VU/AFL ball study, executive summary | ? | s.afl.com.au (AFL BALL Executive Summary; full URL not kept) |
| ALAM12 | Alam et al., Aerodynamics of oval shaped sports balls (AFMC 2012) | 2012 | University of Melbourne AFMC 2012 proceedings, paper 346 |
| NASA-AIR | NASA Glenn Research Center, Beginner's Guide to Aeronautics, Air properties definitions | ? | https://www.grc.nasa.gov/www/K-12/airplane/airprop.html |
| PEAC17 | Peacock, Ball and Taylor, The impact phase of drop punt kicking | 2017 | https://europepmc.org/article/MED/28112577 |
| PARR09 | Parrington et al., Biomechanical analysis of the handball in Australian football | 2009 | https://ojs.ub.uni-konstanz.de/cpa/article/view/3225 |
| PARR12 | Parrington, Ball and MacMahon, Square to the target? Coaching cues and technical analysis of the Australian football handball (ISBS 2012) | 2012 | https://ojs.ub.uni-konstanz.de/cpa/article/view/5255 |
| DDL25 | DigitallyDownloaded, AFL 26 review | 2025 | https://www.digitallydownloaded.net/2025/05/review-afl-26-sony-playstation-5.html |
| BA23 | BigAnt forum, AFL 23 megathread | 2023 | https://board.bigant.com/t/afl-23-megathread/22?page=58 |
| STV23 | Stevivor, AFL 23 launch issues | 2023 | https://stevivor.com/news/afl-23-launches-on-pc-ps5-with-a-series-of-issues |
| WP23 | WellPlayed, AFL 23 review | 2023 | https://www.well-played.com.au/afl-23-review/ |
| PS-EVO | Press Start, AFL Evolution review | 2017 | https://press-start.com.au/?p=108493 |
| WP-EVO | WellPlayed, AFL Evolution review | 2017 | https://www.well-played.com.au/afl-evolution-review/ |
| STV-EVO2 | Stevivor, AFL Evolution 2 review | 2019 | https://stevivor.com/reviews/afl-evolution-2-review-improving-but-doesnt-make-the-eight |
| MATT | AFL.com.au, Leigh Matthews' Coaching 101 ([VIS] S26) | n.d. | https://www.afl.com.au/news/92370/coaching-101 |
| CROSS | Cross R., "Bounce of an oval shaped football", Univ. of Sydney (likely Sports Technology) | ~2010 | https://www.physics.usyd.edu.au/~cross/FootballBounce.pdf |
| BALL2010 | Ball K., "Kick impact characteristics for different rugby league kicks", ISBS 2010 proceedings (grubber 13.7 ± 2.4 m/s, aimed to stop within 15 m) | 2010 | https://ojs.ub.uni-konstanz.de/cpa/article/view/4492/4180 |
| AFLCA18 | AFL & Cricket Australia, Handbook of Testing for Synthetic Turf (field standards) | 2018 | https://polytan.com.au/wp-content/uploads/2023/07/2B_AFL_CA_Testing_Manual_-_Mar_2018_f__AFL_CA_Synthetic_Field_Standards_-1.pdf |
| MENDES13 | Mendes et al., "The Variability of the Serve Toss in Tennis Under the Influence of Artificial Crosswind", J Sports Sci Med 12(2):309-315 (toss start 180.20 cm SD 8.12, peak 297.97 cm SD 28.13) | 2013 | https://www.jssm.org/jssm-12-309.xml-Fulltext |
| VINT04 | Vint & Hinrichs, front-row volleyball attack, ISBS 2004 Ottawa pp. 135-138 (hand 11.9 m/s, ball 19.4 m/s) | 2004 | https://ojs.ub.uni-konstanz.de/cpa/article/view/1257 |
| COLEMAN97 | Coleman, "A three-dimensional kinematic analysis of the volleyball jump serve", ISBS 1997 (hand 16.3 m/s, ball 23.7 m/s) | 1997 | https://ojs.ub.uni-konstanz.de/cpa/article/view/3718 |
| BUCHHOLZ88 | Buchholz, Frederick & Armstrong, "An investigation of human palmar skin friction and the effects of materials, pinch force and moisture", Ergonomics 31(3):317-325 (suede 0.39 dry) | 1988 | https://stacks.cdc.gov/view/cdc/185560/cdc_185560_DS1.pdf |
| ISSS | Gabrielsen (NBI), Ball Roll, Int. Soc. Sports Surface Science technical meeting | 2004 | https://www.isss-sportsurfacescience.org/downloads/documents/A7ZD60AH55_Gabrielsen_Ball_Roll.pdf.pdf |
| SALMAN19 | Salman, Kir, Avcioglu, Ozkan, Turkish J Field Crops 24(2):178-184, Table 2 | 2019 | https://dergipark.org.tr/en/download/article-file/849374 |
| REYN04 | Reyneri & Bruno, "Effects of Wear and Turf Properties on Playing Quality for Soccer", Acta Hort 661:295-299 | 2004 | https://ishs.org/ishs-article/661_37/ |
| FIFA-NPR22 | FIFA Natural Pitch Rating System v1.0 | 2022 | https://digitalhub.fifa.com/m/58aa765dd3e85f26/original/FIFA-natural-pitch-rating-system_EN.pdf |
| CANAWAY90 | Sports Turf Newsletter, "Evaluating Sports field Quality" (summary of Canaway et al. 1990, ASTM STP 1073) | 1995 | https://archive.lib.msu.edu/tic/stnew/article/1995sep4.pdf |
| KOLITZUS | Kolitzus, "Ball Roll Behavior", Int. Soc. Sports Surface Science | n.d. | https://www.isss-sportsurfacescience.org/downloads/documents/ZPKPAJJUWY_Ball_Roll_BehaviorKS.pdf |
| PAR | Parrington L., "A Multidisciplinary Analysis of Handballing in Australian Rules Football", PhD thesis, Victoria Univ. | ~2014 | https://vuir.vu.edu.au/25919/1/Lucy%20Jane%20Victoria%20Parrington.pdf |
| PRY25 | Pryer et al., "Kinematics and kinetics of pick-up acceleration", Int J Sports Sci Coach | 2025 | https://doi.org/10.1177/17479541251350474 |
| AFLRC26 | AFL.com.au, 2026 rule-changes article (centre throw-up) | 2026 | https://www.afl.com.au |
| ALE22 | Alexander JP, Jackson KB, Bedin T, Gloster MA, Robertson S, "Quantifying congestion with player tracking data in Australian football", PLoS ONE | 2022 | https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0272657 |
| GJ22 | Gungahlin Jets FC, "Developing a Pattern of Play" | 2022 | https://gungahlinjets.com.au/wp-content/uploads/2022/02/Developing-a-Pattern-of-Play.pdf |
| AFLPS | AFL.com.au, "Pre-season rules wash-up" | n.d. | https://www.afl.com.au/news/133102 |
| AFLC13 | AFL, "The Coach" coaching guide | 2013 | https://s.afl.com.au/staticfile/AFL%20Tenant/WesternBulldogs/Community/Schools%20resources/2013TheCoach.pdf |
| ESS | Essendon FC, pressure article quoting Champion Data points | n.d. | https://www.essendonfc.com.au/news/269252/pressure-smith |
| AFLPP | AFL.com.au, pressure points article | n.d. | https://www.afl.com.au/news/92481 |
| CDG | Champion Data, Official AFL Glossary | current | https://www.championdata.com/glossary/afl/ |
| ESPN22 | ESPN, Champion Data pressure factor article | 2022 | https://www.espn.com/afl/story/_/id/34373379 |
| ESPN25 | ESPN, "AFL best players: 61 different skills" | 2025 | https://africa.espn.com/afl/story/_/id/45546603/afl-best-players-61-different-skills-top-traits-stats-2025 |
| JSS23 | J Sports Sci paper citing 2019 AFL handball 82% / kick 64% | 2023 | https://informahealthcare.com/doi/full/10.1080/02640414.2023.2279814 |
| BRO19 | Browne PR, Sweeting AJ, Davids K, Robertson S, Human Movement Science 66:621-630 | 2019 | https://shura.shu.ac.uk/24859/ |
| TEU21 | Teune B, Spencer B, Sweeting A, Woods C, Inness M, Robertson S, "Application of a continuous pressure metric for Australian football", J Sports Sci | 2021 | https://vuir.vu.edu.au/41850/4/02640414.2021.pdf |
| HAR19 | Harper DJ, Carling C, Kiely J, acceleration/deceleration demands review, Sports Medicine | 2019 | https://clok.uclan.ac.uk/29510/ |
| WIS10 | Wisbey B, Montgomery PG, Pyne DB, Rattray B, "Quantifying movement demands of AFL football using GPS tracking", J Sci Med Sport 13:531-536 | 2010 | https://unleash.catapult.com/wp-content/uploads/research//AFL/Wisbey%20(2010)%20Quantifying%20movement%20demands%20of%20AFL%20football%20using%20GPS%20tracking.pdf |
| AFLDC | AFL Draft Combine page | current | https://www.afl.com.au/draft/combine |
| NIT26 | NIT news, 2026 combine results | 2026 | https://nit.com.au/22-10-2026/27118/ |
| RUN19-snippet | A search-result snippet beside RUN19 (the distance split by role); the article itself was not read. Weak | unknown | none |
| DB-1916 | docs/DIRECTOR_BIBLE.md, item "61. Intercept targets" (cited in P11 as "DIRECTOR_BIBLE line 1916"; the line number moves as the file grows), quoting Champion Data | 2025 | none |
| RUCK-RATES | In-repo afl_ruck_rates.json and the Wheelo player stats it is built from (Champion Data hit-outs, hit-outs to advantage, ruck contests), heights and weights from data/players_enriched_2026.csv | 2025-26 | tools/balance/ ; docs/research/wheelo/ |
| SEAK23 | Seakins et al., centre bounce set-ups from 2021 tracking data (9,721 bounces), Sensors 23(10):4891 | 2023 | https://www.mdpi.com/1424-8220/23/10/4891 |
| NIST-GN | NIST, CODATA 2022 value: standard acceleration of gravity g_n = 9.806 65 m s-2 (exact); plain physics for a ball in the air | 2022 | https://physics.nist.gov/cgi-bin/cuu/Value?gn |
| GRYKO18 | Gryko et al., Anthropometric Variables and Somatotype of Young and Professional Male Basketball Players, Sports 6(1):9 (professional centres: 199.8 cm tall, 44.09 cm across the shoulders) | 2018 | https://www.mdpi.com/2075-4663/6/1/9 |
| TAI20 | Tai et al., Biomechanical Characteristics of Single Leg Jump in Collegiate Basketball Players Based on Approach Technique, Applied Sciences 10(1):309 (run-in speed 3.96-4.31 m/s at touch-down; 1.47 m/s of it changes by take-off; run-in speed lost over upward speed gained 47.9-52.3%) | 2020 | https://www.mdpi.com/2076-3417/10/1/309 |
| TOPEND11 | Topend Sports, 2011 AFL draft combine results (running vertical jump: Brodie Grundy 85 cm, equal seventh) | 2011 | https://www.topendsports.com/sport/afl/combine/results-2011.htm |
| TOPEND18 | Topend Sports, 2018 AFL draft combine results (running vertical jump: Bailey Williams 94 cm, first) | 2018 | https://www.topendsports.com/sport/afl/combine/results-2018.htm |
| TOPEND19 | Topend Sports, 2019 AFL draft combine results (running vertical jump: Nick Bryan 85 cm, equal seventh) | 2019 | https://www.topendsports.com/sport/afl/combine/results-2019.htm |
| TOPEND23 | Topend Sports, 2023 AFL draft combine results (Mitchell Edwards: running vertical jump 94 cm, fifth; standing 78 cm) | 2023 | https://www.topendsports.com/sport/afl/combine/results-2023.htm |
| REBELO26 | Rebelo et al., jump intensity zones in professional volleyball matches, Biology of Sport 43:647-657 (13 men, 43 matches: a jump is 61.8 +- 17.3% of his best; the very high zone 81.8 +- 4.6%) | 2026 | https://doi.org/10.5114/biolsport.2026.156230 |
| KIM23 | Kim, Coincidence anticipation timing requirements across different stimulus speeds in various sports: a pilot study, The Sport Journal (seven university volleyballers pressing a button as a light arrives: 39.4, 49.3 and 53.8 ms out on average at 3, 6 and 9 mph) | 2023 | https://thesportjournal.org/article/coincidence-anticipation-timing-requirements-across-different-stimulus-speeds-in-various-sports-a-pilot-study/ |
| ROCA11 | Roca, Perceptual-cognitive expertise and its acquisition in soccer, PhD thesis, Liverpool John Moores University (20 life-size clips of 11 v 11 from a central defender's place, each stopped 120 ms before the man with the ball passed, shot or ran on: professionals and semi-professionals picked right what he did, and to whom, 65.5, 68.0, 68.3 and 69.3 in 100 over four groups, SD 7.2 to 8.3; weekend players 34.9 to 37.5) | 2011 | https://researchonline.ljmu.ac.uk/id/eprint/6109/1/555808.pdf |
| CCICADA17 | Kantor et al., Confidence Assertions in Cyber-Security for an Information-Sharing Environment, CCICADA-TR/2017-001, Rutgers (Exhibit 4-1, the FBI's likelihood scale: "Very likely / Highly probable" is 80-95%, "Likely / Probable" 55-80%) | 2017 | https://arxiv.org/pdf/2105.07937 |
| FILM-TAPON | AFL video of smart tap-ons, Port Adelaide v Adelaide 2020, 0:30 to 0:35 (long kick inside 50 that lands untouched), counted frame by frame at 25 a second | 2020 | https://www.youtube.com/watch?v=rwAmnH6BGn4 |
| FILM-AKERMANIS | AFL video of athletic moments, Jason Akermanis bouncing the ball to himself on the run, 2005, 50.40 to 51.64 s, measured frame by frame at 25 a second with the ball's own length as the ruler | 2005 | https://www.youtube.com/watch?v=HJGjahEYRuk |
| FILM-NAITANUI | AFL video of athletic moments, Nic Naitanui's goal for West Coast against Carlton that lands untouched on the goal line, 2012, 848.8 to 851.2 s, measured frame by frame at 25 a second with the goal posts and lines as the ruler | 2012 | https://www.youtube.com/watch?v=HJGjahEYRuk |

Notes on the register:
- Years for the game reviews and AFLW-DEF are the year of the game or article as best read. Check them before
  quoting them in public.
- RUN19-snippet (the role km split) came from a search result only, so its date is unknown.
