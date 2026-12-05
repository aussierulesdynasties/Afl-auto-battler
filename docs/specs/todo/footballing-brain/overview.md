# A footballing brain for every player

**Spec:** footballing-brain
**Discovery:** none
**After:** none
**Feature areas:** match engine, 3D match view, balance harness
**Status:** Approved 2026-12-05
**Branch:** claude/football-player-ai-spec-f2dd02, base main at 27433dddc
**Created:** 2026-12-05
**Requirements and acceptance tests:** requirements.md (this folder)

---

## Readiness

The tracker is `docs/TODO.md`. Three rows touch this spec; none owns it, so the spec adds rows 230 (N1), 231 (N2), 232 (N3) and 233 (N4).

| Ticket | Readiness | Evidence or question |
|--------|-----------|----------------------|
| Row 198 (animation driven by the players' own decisions) | Blocked: needs-spec | It needs players that decide for themselves, which is this spec. Animation stays out (director, 2026-12-05). Row 198 resumes after N3 passes. |
| Row 201 (the 3D oval plays real football and answers the coach) | Ready, as reuse | Its team-shape numbers (`tools/balance/afl_shape_rates.json`) and harness (`tools/balance.sh shape`) are reused by N2, with the ground-size question below settled first. Its fixes live in `MatchDirector`, which the brain replaces, so the row's finish line moves to the brain. |
| Row 197 (proof passage on a phone) | Out of scope | Frame rate, bodies and clips. It waits on row 198. |
| N1 (new): the brain's rules, written down | Ready | Q1 answered: the brain plays every match. |
| N2 (new): measure behaviour, not just stats | Ready | Ground sizes answered (below). Every target is sourced (section 3). |
| N3 (new): the centre ball-up, played by the brain, shown to the director | Ready | Q2 answered. Real numbers for it: behaviour research P1, A9-A11. |
| N4 (new): the full match, every match | Blocked: waits on N3 | His order: prove one small case and show him, then build. |

**Answers (director, 2026-12-05):**
- Q1, which matches: "Every match". Off-screen matches may be run cheaper: "as long as the off screen games use the
  same logic and dont create results irregular with the watched games, we can use smoke and mirrors".
- Cost: "i dont care. build it, optimise later". Cost is measured and reported; it gates nothing.
- Q2, first proof: "Centre ball-up to clearance".

**Ground sizes (answered).** Every ground is a different size (data/grounds.json: Norwood 164 x 109 m, MCG 160 x 141 m,
Bellerive 175 x 122 m). The team-shape numbers come from one study at Marvel Stadium (159.5 x 128.8 m), and the
reference file stretches them onto the game's fallback oval (172.6 x 134.8 m, no real ground) by x1.066 in length
and x1.047 in width. Director, 2026-12-05: "Stretch to each ground": the Marvel numbers are scaled to each ground's own length and width
(MCG 160 x 141 m: a back-50 attack about 82 m long and 77 m wide), replacing the fixed stretch to the fallback oval.
"Real size" (director, 2026-12-05): the brain plays, and the yardstick stretches, on each ground's real size from
`data/grounds.json`, not the 3D model's field (`GroundModels.field_for`), which is 9 m too long and 11 m too wide at
Marvel.

## 1. Purpose

Today the match is decided first, as a list of events, and the 3D view then places the players to fit it, reading up
to 10 events ahead (`MatchDirector.gd:2975`). The match engine has no players on the ground at all: it treats the ground
as one line and each line of players as one fixed number (`MatchSim.gd`, `LINE_HOME`). The director's rulings reverse
this: "the game is not beholden to a script / the match log doesnt feed the game / the game feeds the match log"
(TODO row 198) and "i want a spatial sim" (2026-12-05). This spec gives each of the 36 players a brain that reads the
play, chooses and moves on a real ground with a real ball. The football, its events and its statistics come out of
what they do, and must look like real AFL first.

## 2. Scope

**In:**
- N1: what each role does in each phase, what he watches, when he commits and when he changes his mind, written as
  rules a test can check, each traced to a source in the research.
- N2: the balance harness measures how players behave (time on the ball, pressure on the carrier, men near the
  ball, kick lengths, team shape) against real AFL, IN/NEAR/OUT within 10% (rule 2.86).
- N3: the centre ball-up to the first clearance kick, played by the brain, measured by N2, filmed at real pace from
  the whole-ground camera, shown to the director.
- N4: the full match for every match in the league, giving today's results and stats so nothing else breaks.

**Out:**
- Animation, clips, bodies, look-at and IK (director, 2026-12-05). Players are drawn as today's placeholders.
- Phone frame rate (row 197). Speed-ups before N4 works ("build it, optimise later").
- Retuning the coach's plans: the game-plan overhaul spec owns them; the brain acts on them.

## 3. Success criteria

- Every behaviour target in the research's validation tables is IN or NEAR over many matches, from N2's report.
  Targets include 62% of all disposals within 2 s of getting the ball and 89% on the move [WOODS19]; opponents within 3 m of the
  carrier (none 35.6%, one 29.0%, two 18.1%); marked kicks 25 +- 11.8 m [SPEN19]; 1 in 4-6 aerial contests held
  [GF26, GF21]; 16-19 players in the ball's zone, 23 at a stoppage in a 50 [ALX21]; the per-team stats in section
  D of the behaviour research (disposals 367, marks 92, tackles 57, contested possessions 129, intercepts 65,
  centre clearances 12.9, hitouts 35.7).
- Today's sim falls short on three stats: spoils (57% of real 30.8), intercept marks (76% of 14.4) and ground-ball
  gets (71% of 86.5) (`docs/research/MATCH_FLOW_AUDIT_2026-11-04.md`, lines 25-27). The brain must reach them through players who really contest the
  ball, with no bonus added to lift them (director: "yep. note it").
- The same seed plays the same match.
- A match nobody watches plays with the same rules as a watched one, and its stats sit in the same range.
- The director watches N3's film at real pace (every runner's speed measured from logged positions, 7-9 m/s at full
  tilt, rule 30) and says it reads as footy.

## 4. Design

Each line is a proposal with its source. None is built until the director approves this overview.

| Area | Decision |
|------|----------|
| Starting point | Behaviour first, from the research. The available clips play no part in any rule (director, 2026-12-05). |
| What drives a player | A player's tendencies come from at least three things (director, 2026-12-05): the game plan, his identity (ratings, rated position such as Key Forward or Midfielder in `Rating.POSITIONS`, traits) and the position he is picked in on the day (full forward, forward pocket, wing, centre and the rest of the 18 in `FormationView.SLOTS`). The game plan gives the team its shape and the scope of each job ("gameplan and player identity should both drive their actions, but gameplan gives it shape and scope"). |
| Two layers | Each player keeps a place in the team's shape, worked out afresh from where the ball is now, the game plan and the position he is picked in; it is never read from a list of future events. Only the few with a live job leave it (contest, lead, press, support, chase). Football Manager, EA FC and RoboCup work this way (FOOTBALL_AI_METHODS_RESEARCH.md section 0). |
| Wings | At a stoppage the near-side ("skinny") wing joins in; the far-side ("fat") wing holds width (director: "usually theres a wing holding shape on the 'fat side'"; [WINGART]). |
| Commitment | A player keeps his job until something happens that bears on it; play that has nothing to do with him changes nothing (director, 2026-12-05: "context and nuance matters"; no 180 over "a short, lateral handball 80 metres away"). Each job has its own sourced reasons to end, written in N1; there is no single list that resets everyone. The stopped attempt picked a new target for every player every 0.1 s (`Brains.gd:129`), so players flicked between targets. |
| How often players think | About 4 times a second (Football Manager decides every 0.25 s); movement steps finer. |
| Reaction | A player carries on at his speed and direction for about 0.7 s before he turns (pitch-control models, soccer). No AFL figure is published; N2 checks it. |
| What a player knows | Only what is on the ground now. Nobody reads ahead. His read of where a kick will land has an error that shrinks with his reading_play rating. |
| The ball | One ball, moved only by physics and by players' hands and boots. It is where it is; the match log records it, never places it (director: "the ball should be where the ball is"). |
| The ground | Each match is played on that ground's real length and width (`data/grounds.json`), not the fallback oval and not the 3D model's field where that differs (director, 2026-12-05: "Real size"). Marvel's model field is 169 x 140 m against the real 160 x 129 m: a model fault, reported separately. |
| Body numbers | Top speed is the one a player's Speed rating already stands for (real GPS: 9.0 m/s at 70, 10 m/s at 98, `docs/RATING_REBUILD.md`); acceleration follows the published sprint curve [VESC21], fitted to his rating's top speed and 20 m combine time plus the 0.3 s gate correction (Speed 70: 95% of top speed after 3.3 s; director, 2026-12-05: "Sprint curve, with fix"); reaction comes from published research. Never from clip speeds or the 3D view's speed bands: many clips play in slow motion or double time (director, 2026-12-05). The 7.0-7.2 m/s in [WING21] is a quarter's average peak, used as a check. |
| On the ball | Choices come from the situation: pressure within 3 m, space, marked or not, inside 50 (behaviour research B3). Kick length depends on context and the game plan (director: "context matters. so does game style"); 25 +- 11.8 m is the target for kicks that are marked [SPEN19]. |
| Contests and chances | Marks, spoils, spills and tackles are settled where they happen, by who is there, their positions and ratings. No chance formula goes in without a real-AFL rate it is checked against (the stopped attempt's mark chance, 0.72 + 0.25 x marking, never was). No hidden roll decides an outcome the players' positions should decide. |
| Variety | Ratings and roles make players differ; a choice among sensible options adds more. No random wobble on positions. |
| Matches nobody watches | Same rules. They may run cheaper (coarser steps, fewer frames) only if a test shows their stats match watched matches (director: "smoke and mirrors" allowed on that condition). |
| Output | The same event fields and `result()` keys as today, so stats, votes, injuries, saves and stories keep working (about 30 readers). |

## 5. Reuse

- `tools/balance.sh` and its real-AFL reference files (`tools/balance/afl_*_rates.json`): the yardstick.
- `scripts/ui/match/MatchMotion.gd`: steering, braking, keeping inside the boundary.
- `data/grounds.json`: each ground's real size; `GroundModels.shape_for`: the boundary's shape, scaled to that size
  (never `GroundModels.field_for`, which gives the 3D model's field; director, 2026-12-05: "Real size").
- `MatchSim.kick_range` and `Attributes.KEYS`: who a kicker can reach (rule 2.26), the 18 ratings.
- `tests/picture_truth.gd`: speed, ball and score faults.
- `docs/research/LOOSE_BALL_TRAVEL.md`: where real loose balls go and how long they take to be gathered, to test the ball.
- Code from the stopped attempt (`D:/afl-wt/brains`, branch `claude/player-brains`) that is worth keeping, each piece
  rechecked against the research before use: the ball's flight and bounce; the five tackle types measured from
  broadcast footage; judging a pass by how much space the receiver has.

## 6. Debt in scope

- `MatchDirector`'s read-ahead (`LEAD_EVENTS`, `LEAD_HORIZON`) and its invented sideways ball position (`_loc`) go when
  the brain drives the view (N4).
- MatchSim's one-line ground, its dice and its per-roll fudges go when the brain plays every match (N4).

## 7. Risks

| Risk | Likelihood | Impact | Covered by |
|------|-----------|--------|------------|
| 1. Balance: today's 15 calibrated stats come from tuned constants; a brain has no such knobs | High | Every match number moves | N2 measures them all; the director's playtest settles balance |
| 2. Repeating the last attempt: built from clips, no commitment, all at once, clones | Medium | Stopped again | Behaviour from research only; commitment rule; one small case first (N3) |
| 3. Cost: unmeasured | High | Slow seasons and balance checks | Optimise after it works (director); measured and reported from N3 on |
| 4. Same seed plays differently on phone and PC | Low-medium | Saves and replays disagree | A determinism test; checked on a phone in N3 |
| 5. Research gaps (section F of the behaviour research): nearest-opponent distance, men behind the ball, choice odds under pressure | Certain | Some rules have no number | Never filled by a guess; checked against the totals instead |
| 6. Team-shape numbers come from one match at one ground (Marvel) | Certain | False precision; shape scored wrongly on other grounds | Stretched to each ground (director); zone counts from 12 matches are the main shape check, length and width a rough one |

**Pre-mortem fixes adopted (director, 2026-12-05, the-fool challenge pass):**
1. The centre ball-up runs on the same brain as open play: no ball-up-only code. 200 seeds; who wins the tap, the
   exit direction and first hands vary with ratings.
2. Stats out of range go to the director with the table. No made-up chance formula or hidden bonus fixes them.
3. Each player's place in the shape is recalculated at every think from the ball now; a test moves the ball and
   checks every target moves with it.
4. Every player's measured speed is printed on the film, and the clock is checked against the real 2.5-3.5 s
   from tap to first kick.
5. Team shape is scored mainly by men in the ball's zone (Alexander 2021, 12 matches); team length and width
   (Alexander 2019, one match) are a rough check only.

## 8. Linked tickets

TODO rows 198, 201, 197; rows 230-233 (N1-N4). Research: AFL_PLAYER_BEHAVIOUR_RESEARCH, FOOTBALL_AI_METHODS_RESEARCH,
REAL_AFL_GF2026_Q4_STUDY, REAL_AFL_GF2021_HIGHLIGHTS_STUDY, MATCH_FLOW_AUDIT_2026-11-04, LOOSE_BALL_TRAVEL,
AFL_MATCH_VISUALISATION_AND_TACTICS_RESEARCH (its advice against a spatial sim is withdrawn, director 2026-12-05).
