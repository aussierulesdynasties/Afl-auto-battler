# Footballing brain: requirements and acceptance tests

Written with the feature-forge skill from the director's answers of 2026-12-05 (overview.md, "Answers"). Every number
names its source: behaviour research = `docs/research/AFL_PLAYER_BEHAVIOUR_RESEARCH.md`, methods research =
`docs/research/FOOTBALL_AI_METHODS_RESEARCH.md`. A requirement with no source number says what checks it instead.

## 1. Who it is for

The coach watching his side: what he sees on the 3D ground is the football that decided the result, and it looks
like AFL. The coach who skips the match: his result comes from the same football.

## 2. Functional requirements (EARS)

### N1: the brain

- **FR-1 Knowing only the present.** The brain shall decide from the ground as it is now (players, ball, score,
  clock, game plan); no input shall come from the match log or any future event.
- **FR-2 One ball.** The ball shall move only by flight, bounce and roll, or in a player's hands; the match log shall
  record where it is and never set it.
- **FR-3 The real ground.** When a match starts, the brain shall play it on that ground's real length and width
  (`data/grounds.json`), with the boundary's shape from its 3D model where one exists, scaled to that size; where
  no size is known, on the fallback oval. Where a 3D model's field differs from the real size (Marvel's model is
  169 x 140 m against the real 160 x 129 m), that is a fault in the model, reported apart from this spec (director,
  2026-12-05: "Real size").
- **FR-4 Shape from the game plan.** While a player has no live job, he shall move toward his place in the team
  shape, recalculated at every think from the ball's position now, the game plan and the position he is picked in
  (fix 3).
- **FR-5 Tendencies.** A player's tendencies (which jobs he takes, how far he goes for them, what he does on the
  ball) shall come from at least: the game plan; his identity (ratings, rated position in `Rating.POSITIONS`,
  traits); and the position he is picked in on the day (the 18 in `FormationView.SLOTS`: full forward, forward
  pocket, wing, centre...) (director, 2026-12-05). When the play offers a job (contest, lead, press, support,
  chase), the brain shall choose who takes it from these and from where each player is, within the scope the game
  plan sets.
- **FR-5a Every man has a man.** Every one of the 18 on the ground shall have a direct opponent: the player picked in
  the directly opposite position (full back on full forward, back pocket on forward pocket, half-back flank on
  half-forward flank, centre half-back on centre half-forward, wing on wing, centre on centre, ruck on ruck, the
  on-ballers on each other), unless the coach gives him another job (a tag, a loose man, a set match-up). Team
  defence and zones sit on top of this; they never take away his accountability for his man. Who a player minds and
  who wins a given contest are kept apart: his man contests most balls, a helper (the zone, the loose man) sometimes
  wins one and is credited with it (director, 2026-12-10: "Man first, help sometimes"; Director Bible 2.118, which also
  holds the tag, loose man and interchange hand-offs). Midfielders mind
  their opponent midfielders and rucks defend the opposing ruck. Director, 2026-12-10: "every player needs a man,
  the player in their direct opposite position unless tasked otherwise. sure, teams play team defence, they play to
  the zone, but they should still have a man who they track on defence and are accountable for / every player,
  even midfielders, and rucks have to defend their opponent rucks."
- **FR-6 Commitment.** While a player holds a job, he shall keep it until something happens that bears on that
  job; no one changes course over play that has nothing to do with him. Director, 2026-12-05: "context and nuance
  matters ... that doesnt mean a player should suddenly do a 180 and act strangely because someone executed a
  short, lateral handball 80 metres away". So there is no one list of events that resets every player. Each job
  carries its own reasons to end, written in N1 with a source, for example: the ruck's job at a ball-up ends once
  the ball has gone past his reach; a back minding his man keeps that job through a handball at the other end.
- **FR-7 Thinking rate.** Each player shall make a decision about 4 times a second (methods research: Football
  Manager, every 0.25 s); movement shall step finer than that.
- **FR-8 Reaction.** When a player changes target, he shall carry his speed and direction for about 0.7 s before he
  turns (methods research, pitch-control models; no AFL figure, checked by N2).
- **FR-9 Body limits.** A player's top speed shall be the one his Speed rating already stands for, the game's
  real GPS scale read backwards (`tools/wheelo/attributes.py:155-161`): 32.5 + (rating - 70) / 8 km/h, so 9.0 m/s
  at 70, 8.3 m/s at 50, 10 m/s at 98. His acceleration shall follow the published sprint curve
  v(t) = top speed x (1 - e^(-t/tau)) [VESC21], with tau set so he runs 20 m in his rating's combine time
  (`attributes.py:577-584`: 2.80 + (90 - rating) / 133.3 s) plus the 0.3 s timing-gate correction: Speed 70 is at
  5.4 m/s after 1 s and 95% of top speed after 3.3 s (behaviour research G7; director, 2026-12-05: "Sprint curve,
  with fix"). Never from clip speeds or the 3D view's speed bands. The 7.0-7.2 m/s in
  behaviour research C2 is a quarter's peak averaged over a team, a check for N2, not a top speed.
- **FR-10 On the ball.** When a player has the ball, he shall choose kick, handball, run or bomb from pressure within
  3 m, space, marked or not, and field position (behaviour research B3), shaped by the game plan.
- **FR-11 Contests.** When two or more players reach a ball, the outcome shall follow from who is there, where, how
  fast and their ratings; any chance the outcome uses shall be checked against a real-AFL rate (section D) before it
  merges.
- **FR-12 Wings.** When the ball is at a stoppage, the near-side wing shall join it and the far-side wing shall hold
  width ([WINGART]; director, 2026-12-05).
- **FR-13 Output.** When a match ends, the brain shall give the same `result()` keys and event fields as `MatchSim`
  does today.
- **FR-14 Same seed, same match.** Given the same clubs, ground and seed, the brain shall play the same match.
- **FR-15 Matches nobody watches.** Where a match is not watched, it shall run the same rules; any cheaper stepping
  shall be used only while N4's watched-vs-unwatched test passes.

### N2: measuring behaviour

- **FR-20** The balance harness shall report, per team per match, against real AFL with IN/NEAR/OUT (10%): time on
  the ball (0-1 s 36.6%, 1-2 s 25.5% [WOODS19]); disposals on the move (89.4%); opponents within 3 m of the carrier
  (none 35.6%, one 29.0%, two 18.1%, three 9.6%, more 7.7%); marked-kick length (25 +- 11.8 m [SPEN19]); men in the
  ball's zone [ALX21]; team length and width by phase [ALX19]; and the section D stats.
- **FR-21** The harness shall report every player's top speed in m/s from logged positions.
- **FR-22** Team shape shall be scored mainly by men in the ball's zone [ALX21, 12 matches]; team length and width
  [ALX19, one match] are a rough check only (fix 5). Both are stretched to the match's own ground: length by its
  real length over Marvel's 159.5 m, width by its real width over 128.8 m (director, 2026-12-05: "Stretch to each
  ground", "Real size").

### N3: the centre ball-up

- **FR-30** When a quarter starts or a goal is scored, the brain shall set up the centre ball-up under the 2026 rules:
  nominated rucks, 6-6-6, four a side in the centre square ([RULES]; behaviour research P1).
- **FR-31** From the umpire's throw to the first clearance kick, every player shall act through FR-1 to FR-12 only:
  the same brain as open play, with no code that only runs at a ball-up beyond the legal setup in FR-30 (fix 1).
- **FR-32** The proof tool shall play many centre ball-ups from different seeds and film one at real pace from the
  whole-ground camera.

### N4: the full match

- **FR-40** The brain shall play every match in the league, watched or not.
- **FR-41** Coach calls during a match (`set_matchup`, `set_interceptor`, `set_tactics`, decision moments) shall
  change jobs and shape through FR-4 and FR-5.
- **FR-42** A ball bouncing along ahead of a man: when he grabs it is his own choice, made from the ball's real bounce.
  Built at the centre ball-up (row 232, 25 Dec 2026, DIR-2026-12-25-LOOSE, DIR-2026-12-25-KNOCKON); the rest of the ground
  comes with N4. The director, 24 Dec 2026 (passed on by the session running the animations):
  "players are tracking a ball bouncing along the ground just in front of them, it is difficult to pickup a moving
  football so players will time their grab when the ball has kicked up into an easier grabbing position"; "maybe multiple
  players are chasing it, fighting with body position to get to the ball first / the faster player might even slap the
  ball onward rather than taking posession, knowing that if they posess it then they're likely to be tackled immediately,
  if they slap the ball forward they give themselves a chance to either get some distance from their man and collect the
  ball safely, or tap it forward to a teammate who can take it and go"; "you see this sort of tap on especially in the
  forward fifty, a player might tap the ball to keep it from going out of bounds and keep the chance of a score alive".
  So he weighs three things: wait for it to kick up and grab it, tap it on into space for himself, or tap it on to a
  team-mate ("those slaps are called 'tap ons' or 'knock ons'"). His answers, 25 Dec 2026: he does whichever keeps the ball
  with his side more often; his Vision decides whether he spots the team-mate in time and his Handballing how straight it
  goes ("Yes, build that"). There is no number for how often a man drops one off the grass ("i feel like youre describing a
  scripted event where the ball has a 10% chance of elevating into his hands of its own volition"): the ball bounces by its
  own physics and he reads it. Left for N4: tapping it on to keep it in, near the line.
- **FR-43** A smart forward may hold his width off a contest instead of going in. Not built; after the centre ball-up.
  The director, 24 Dec 2026 (passed on the same way), on a film of a ball-up near the boundary about 50 m out: "alex
  neal bullen is using his smarts to keep his width on the side of the contest, trusting his teammates to win the ball
  and work it forward, so he deliberately stays in a dangerous scoring position and hopes for a loose ball, if the
  opposition were to win the contest there, he would also be positioned to protect the corridor, so it was smart
  positioning by neal bullen as well". Who does it more, how wide he stands, and how he judges his mates' chances are
  gaps to ask him about, with a worked example, before it is built.
- **FR-44** The team's game plan shall shape every man's choices beside his DNA and what he sees, on both sides of the
  ball, the habits of FR-42 and FR-43 included. Not built: nothing in the centre ball-up reads a plan (checked 24 Dec
  2026; `data/brain` holds only notes, such as the Win Contest side's extra man). The director, 24 Dec 2026 (passed on
  the same way): "please remind the brain session that team habits will also have to be subject to gameplan tendencies";
  and 5 Dec (DIR-2026-12-05-SHAPE): "gameplan and player identity should both drive their actions, but gameplan gives it
  shape and scope". How much each of the six plans moves each habit is not ruled (`data/brain/sources.json` lists it as
  a gap): ask him with a worked example when it is reached.

## 3. Non-functional requirements

- **Cost.** Measured and reported per match on desktop and phone from N3 on. Not a gate (director: "build it,
  optimise later").
- **Determinism.** Same result on PC and phone for the same seed (test in N3).
- **Thread safety.** Background matches run on threads today (`Season.start_all`); the brain keeps no shared state.
- **Data, not constants in code.** Body numbers, timings and targets live in data files with their sources.
- **No new knobs.** No bonus, fudge or hidden roll added to bring a stat into range.

## 4. Acceptance criteria

### AC-1 No reading ahead
Given a match in progress,
When the brain decides for any player,
Then it has no access to the event list or any future event (checked by a test that plays a match with the log
writer swapped for one that throws on read).

### AC-2 The ball is where it is
Given any match,
When `picture_truth.gd` checks every frame,
Then the ball never moves without flight, bounce, roll or a player holding it, and never jumps.

### AC-3 Centre ball-up setup
Given 200 centre ball-ups from different seeds,
When the umpire throws the ball up,
Then every one is legal: one nominated ruck a side, six of each side in each 50 and four in the centre square.

### AC-4 Centre ball-up timing
Given the same 200 ball-ups,
When the first clearance kick is made,
Then the median time from the umpire's throw is 2.5-3.5 s [GF26].

### AC-5 Centre ball-up outcomes
Given the same 200 ball-ups with two equal rucks,
When the tap is contested,
Then, counted the way Champion Data counts a hitout (clear control, over all ruck contests; behaviour research
G3): the two rucks win about the same share, and about 21% of contests are won by neither. With the 2026's best
regular ruck against an average No. 1 ruck, the shares sit near 51.8% against 42.47%
(`tools/balance/afl_ruck_rates.json`). Cameron's 58% [TW-CB] counts centre ball-ups only, one part-season, and is
reported, not targeted. Hitouts to advantage are reported against 28.72% (`afl_ruck_rates.json`). Who wins the
tap, the exit direction and who gets first hands vary across the 200, and shift when the ratings change (fix 1).

### AC-6 Real pace
Given the N3 film,
When every player's speed is measured from logged positions,
Then runners at full tilt do 7-9 m/s, no one beats his own rated top speed (FR-9), every player's measured
speed is printed on the film, and the film's clock
shows 2.5-3.5 s from throw to first kick (rule 30; fix 4).

### AC-7 Commitment
Given any player with a job,
When nothing on the ground has ended it,
Then he keeps the same job (a test counts job changes with no reason from that job's own list: zero; and a
handball or kick far from a player whose job it does not touch changes nothing for him).

### AC-7b Shape follows the ball
Given a frozen moment of open play,
When the ball is moved 20 m and the players think once,
Then every player without a job has a new target, and none is read from a stored table of marks (fix 3).

### AC-8 Same seed
Given the same clubs, ground and seed,
When the match is played twice, on PC and on phone,
Then the results and event logs match.

### AC-9 The three short stats (N4)
Given 1,000 matches,
When N2's report runs,
Then spoils (30.8), intercept marks (14.4) and ground-ball gets (86.5) a team a game are IN or NEAR.

### AC-10 Watched and unwatched (N4)
Given 1,000 matches played watched and the same seeds unwatched,
When their stats are compared,
Then the harness's paired difference (B-A with its standard error, as `tools/balance.sh match` reports it) shows no
stat apart.

### AC-11 Nothing else breaks (N4)
Given a season played by the brain,
When StatBook, Awards, Injuries, Workload and the save are read,
Then they all read it without error, and the determinism suite passes. The golden-season digest is re-recorded,
since every match changes.

### AC-12 He says it is footy
Given the N3 film at real pace,
When the director watches it,
Then he says it reads as a centre ball-up. Nothing goes past N3 without that.

## 5. Error handling

| Case | What the brain does |
|------|---------------------|
| Ground with no known size | Plays the fallback oval and names the ground in the match report |
| A player injured or off mid-play | His job is freed at once and re-offered by FR-5 |
| Ball over the boundary | Throw-in or free under the 2026 rules, from where it crossed |
| A rating missing on an old save | The save's own defaults (`Attributes.KEYS`), never a crash |
| A stat OUT in N2 | Reported to the director with the table; no chance formula or bonus added (fix 2) |

## 6. Checklist

- [ ] N1: rules written as data by picked position and phase, adjusted by game plan and identity, each line
  sourced (behaviour research A, P, B)
- [ ] N2: behaviour section in `tools/balance.sh`, speeds in m/s
- [ ] N3: centre ball-up, 200-seed report, one real-pace film, shown to the director
- [ ] N4: every match, the watched-vs-unwatched test, the full section D table
