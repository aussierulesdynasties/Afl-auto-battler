# How proven systems make team-sport players behave believably

Research for the match engine's player decision-making (36 players, headless for many matches a week, watchable on an
Android phone). Read 2026-12-05. Every claim carries a source link; anything without one is marked UNSOURCED. Where
a page could not be read in full, the claim says it rests on a summary or a secondary source.

Goal number one is behaviour that looks like real football, with every player acting for a football reason. The
earlier attempt recomputed each player's target from scratch every 0.1 s with no commitment and produced jitter.
Section 3 covers that failure mode directly.

## 0. Bottom line (what the sources agree on)

1. **Nobody positions 22+ players from a blank sheet each tick.** The proven systems use two layers: a team shape
   that slides with the ball (formation or "strategic position"), and a small number of players who leave the shape
   for an active job (contest, lead, press, support). RoboCup's FC Portugal calls these strategic and active
   situations ([FCP TDP 2010](https://wrighteagle2d.github.io/robocup/2010/2D_TDP_FCPortugal2D.pdf)). Football Manager
   and EA FC both use roles on top of a formation ([FM26](https://www.footballmanager.com/node/976),
   [FC 25 FC IQ](https://www.ea.com/en/games/ea-sports-fc/fc-25/news/pitch-notes-fc-25-fc-iq-deep-dive)).
2. **Decisions run at a few per second, not every frame.** Football Manager: one decision per player every quarter
   second, a "slice" ([SI, FM21](https://www.footballmanager.com:443/news/match-engine-ai-fm21)). RoboCup 2D: one
   action per 100 ms cycle ([rcsoccersim](https://rcsoccersim.readthedocs.io/en/latest/soccerserver.html)).
3. **Re-scoring with no memory makes agents flip-flop.** A commitment bonus helps but only moves where the flip-flop
   happens ([Lewis, Game AI Pro 3 ch.13](http://www.gameaipro.com/GameAIPro3/GameAIPro3_Chapter13_Choosing_Effective_Utility-Based_Considerations.pdf)).
   The stronger fix is a committed intent that ends on events (section 3.2).
4. **Space and arrival time are what real analytics use to judge where a player should be.** Pitch control models
   compare who gets to a spot first, after a reaction delay
   ([Shaw's public implementation of Spearman](https://raw.githubusercontent.com/Friends-of-Tracking-Data-FoTD/LaurieOnTracking/master/Metrica_PitchControl.py)).
   An AFL group built the same idea from real AFL tracking data, fitted to when players actually commit to contests
   ([Spencer, Jackson, Robertson 2019](https://arxiv.org/abs/1907.10762)).
5. **Variety comes from attributes, roles and weighted randomness, not noise on positions.** Sources: FM
   ([SI](https://www.footballmanager.com:443/news/match-engine-ai-fm21)), FC IQ role familiarity
   ([EA](https://www.ea.com/en/games/ea-sports-fc/fc-25/news/pitch-notes-fc-25-fc-iq-deep-dive)), dual-utility
   weighted random ([Dill, Game AI Pro 2 ch.3](https://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter03_Dual-Utility_Reasoning.pdf)).
6. **No sports studio publishes per-agent CPU budgets.** None found. The only published rates are FM's 4 Hz and
   RoboCup's 10 Hz. Cost advice below comes from general game-AI sources.

---

## 1. Commercial games

### 1.1 Football Manager (Sports Interactive)
- **What it is.** A match engine that simulates every player, viewed in 2D or 3D. Each player and official makes a
  decision every quarter second (a "slice") and can revise it mid-slice if things change
  ([SI, FM21](https://www.footballmanager.com:443/news/match-engine-ai-fm21)).
- **How decisions are driven.** Players weigh their options each slice using their attributes. SI says players
  "will make better, more intelligent runs" with higher Anticipation and Off The Ball
  ([FM27 page](https://www.footballmanager.com/node/1108), via search summary). Their official manual says Anticipation,
  Decisions and Positioning are among the most heavily weighted attributes for every position
  ([SI manual via search summary](https://community.sports-interactive.com/manual/football-manager-2019-touch/players-r377)).
  FM26 splits each tactic into an in-possession shape and an out-of-possession shape with separate roles. It shows
  how the shape shifts across a nine-zone grid as the ball moves ([FM26](https://www.footballmanager.com/node/976)).
  Pass risk is judged from the passer's attributes (same source).
- **Believability strengths.** Defenders hand over marking, block passing lanes and jockey. SI says lane-blocking
  brought interceptions closer to real match numbers ([FM21](https://www.footballmanager.com:443/news/match-engine-ai-fm21)).
  FM27 says movements were "re-evaluated against real-world match data" ([FM27](https://www.footballmanager.com/node/1108), via search summary).
- **How it fails.** No official failure analysis found. Fan research claims attributes become hidden match values
  that feed random rolls, with Vision, Anticipation and Decisions read most often. This is unofficial
  ([ingenuityfantasy summary of FM-Arena](https://ingenuityfantasy.com/?p=9287), via search summary).
- **Cost.** Matches nobody watches can run on a "quick match engine" instead of the full engine. The player picks
  which competitions get full detail
  ([FM2019 manual](https://community.sports-interactive.com/manual/football-manager-2019/enhancing-your-experience-further);
  [FM21 forum](https://www.fmscout.com/q-23790-FM21Best-settings-to-only-watch-leagues-as-unemployed.html)).
- **Carries to AFL.** The 4 Hz decision tick. Shapes with and without the ball, each with roles. Attributes that
  decide how well a player reads play, not just how well he kicks. A cheaper path for unwatched matches.

### 1.2 EA FIFA / EA SPORTS FC
- **FIFA 14 "Teammate Intelligence".** Attackers make checked runs to unsettle defenders and watch the back line to
  stay onside. Defenders track runs "without over-committing" and look across several frames to find the most
  dangerous attacker ([fifplay summary of EA](https://www.fifplay.com/fifa-14-teammate-intelligence/)).
- **FC 25 "FC IQ".** Roles govern how players think and move off the ball: 31 roles, each with 1-3 focus options.
  The formation sets where players stand without the ball, and roles drive movement with it, which can make
  lopsided attacking shapes. Role familiarity comes from an AI model trained on real data. It is used in every
  positioning formula and accounts for 10% to 40% of the result
  ([EA FC IQ deep dive](https://www.ea.com/en/games/ea-sports-fc/fc-25/news/pitch-notes-fc-25-fc-iq-deep-dive)).
  Familiarity also speeds up switching between attack and defence (same source).
- **HyperMotion / machine learning.** EA's published uses are for motion: transitions between dribble touches and
  animation built from 11v11 match capture. Not for decisions
  ([FC 24 deep dive](https://www.ea.com/games/ea-sports-fc/pitch-notes/news/fc-24-gameplay-deepdive), via search summary).
  A GDC session describes reinforcement-learned goalkeepers in FC 26, said to save 10% more than the old CPU keeper
  ([GDC listing](https://schedule.gdconf.com/session/reinforcement-learning-in-fc26-shipping-human-like-goalkeepers-with-a-designer-first-approach/914241),
  via search summary; the page refused a direct read).
- **How it fails.** No EA failure write-up found. Decision frequency is not published.
- **Carries to AFL.** Checked runs fit AFL leads: a forward fakes, then leads into space. Picking the most dangerous
  opponent over several frames, rather than one, keeps defenders from flicking between targets. The split where
  formation rules without the ball and roles rule with it. The offside logic does not carry, because AFL has no
  offside.

### 1.3 Konami PES / eFootball
- Published detail is thin: PES 2012 added zonal marking for teammates
  ([GameSpot E3 2011](https://www.gamespot.com/articles/e3-2011-pro-evolution-soccer-2012-first-look-preview/1100-6319193/), via search summary).
  Nothing carries beyond zonal versus player marking as a team setting.

### 1.4 Madden NFL (EA)
- **What it is.** Set plays with AI defenders driven by named, readable rules. In Madden 27, "Smart Zones" have zone
  defenders weigh route depth, spacing and whether their area still holds a threat. "Look For Work" sends a defender
  whose zone has emptied to find the next threat. "Plaster" makes defenders attach to nearby receivers once a play
  breaks down, with triggers and timing set by presets. AI coaches track the opponent's habits and adjust. Coach
  profiles come from real-world data ([Madden 27 Gridiron Notes](https://www.ea.com/games/madden-nfl/madden-nfl-27/news/madden-27-gameplay)).
- **Believability strength.** Every behaviour has a football name and an on/off condition, so players can predict it.
- **How it fails.** Not stated. Madden 23 needed "drift" logic so deep zones saw crossing receivers sooner, which
  implies late reactions before then
  ([Madden 23 notes](https://www.ea.com/inside-ea/news/gridiron-notes-madden-nfl-23-gameplay-foundational-football), via search summary).
- **Carries to AFL.** "Look For Work" maps onto a defender whose man has left: pick up the next loose forward or
  zone off. "Plaster" maps onto a broken-play scramble, where everyone goes man-on-man near the ball. Behaviours
  with football names and explicit triggers are a pattern worth copying.

### 1.5 NBA 2K
- 2K says it redesigned help-defence logic for better pursuit angles and rotations, and cut "untimely cuts" by AI
  teammates ([NBA 2K25 courtside report](https://nba.2k.com/2k25/courtside-report/gameplay/), via search summary).
- **How it fails.** Community reports describe rigid help rules and slow off-ball rotations
  ([Operation Sports](https://www.operationsports.com/the-ongoing-help-defense-saga-in-nba-2k22-part-1)).
- **Carries to AFL.** Badly timed cuts are the basketball version of a mistimed lead. Leads should start when the
  kicker can actually use them.

### 1.6 Big Ant: Rugby 25, AFL 23 / AFL 26
- **No developer write-up found** on how either game's AI works (several searches).
- **Rugby 25 reviews.** One reviewer says AI ball carriers run straight into tackles until the game decides to kick.
  The same review says the AI plays the same way on its own try line as near the opponent's
  ([Digitally Downloaded](https://www.digitallydownloaded.net/2024/07/rugby-25-is-the-best-hope-the-sport-has-had-for-a-decade-if-not-longer.html), via search summary).
  Forum users report the defensive line drifting off and opening gaps
  ([Big Ant forum](https://board.bigant.com/t/rugby-25-megathread/3234?page=34)).
- **AFL 23 reviews.** Press Start praised AI teammates for leading into space
  ([Press Start](https://press-start.com.au/reviews/ps5-reviews/2023/05/10/afl-23-review/)). WellPlayed found marking
  too easy, with few genuine contests ([WellPlayed](https://www.well-played.com.au/afl-23-review/)). Forum users
  describe teammates running around aimlessly, and say Big Ant had input from AFL assistant coaches
  ([Big Ant forum](https://board.bigant.com/t/afl-23-megathread/22?page=59), via search summary). The AFL 26 review
  says teammates beside you can drag you into a contest
  ([Press Start AFL 26](https://press-start.com.au/reviews/ps5-reviews/2025/05/11/afl-26-review-a-solid-iteration/)).
- **AFL Evolution.** Nothing usable found.
- **Lessons for this project.** The failures reviewers name are the ones to avoid: no sense of field position, too
  few genuine marking contests, aimless off-ball running, and teammates crowding the ball.

### 1.7 Sensible Soccer and other 2D classics
- A SWOS forum says its tactics are built from stored position templates
  ([sensiblesoccer.de](https://www.sensiblesoccer.de/forum/editing-programming/24820-much-quicker-way-of-creating-and-editing-tactics)).
  That each player has one target per ball zone is **UNSOURCED**; RoboCup documents the same idea with smooth
  blending (2.6).

### 1.8 Textbook: Buckland's "Simple Soccer"
- **What it is.** A team-level state machine (attacking or defending) over per-player state machines. A "support spot
  calculator" scores spots on the pitch, and the supporting attacker runs to the best one to receive a pass
  ([Buckland, O'Reilly excerpt](https://www.oreilly.com/library/view/programming-game-ai/9781556220784/chapter-77.html);
  [community port of the code](https://github.com/luiskarlos/soccer)). Buckland says the methods extend to rugby
  and similar codes (same book, via search summary).
- **Strength.** Simple, cheap and readable: one player is the designated supporter. **Weakness.** It covers 4-a-side
  only, so the other players get little behaviour. UNSOURCED as a general verdict.
- **Carries to AFL.** Scoring a short list of candidate spots works well for "where should the next receiver lead to".

### 1.9 Book chapters on sports AI (titles only, not read)
"Game AI Uncovered: Focus Sports" (ed. Paul Roberts) has chapters on team-sport decision structure, tactical
positioning in football, influence maps to find space, and awareness in sports games
([Routledge TOC](https://www.routledge.com/Game-AI-Uncovered-Focus-Sports/Roberts/p/book/9781041307198)).
Not read; the most targeted practitioner source if bought.

---

## 2. Academic and analytics work

### 2.1 Pitch control (Spearman 2017/2018)
- **What it is.** For any spot, the chance each team controls a ball sent there. It is built from each player's
  arrival time: keep current velocity for a reaction time, then run at top speed. Arrival uncertainty is a sigmoid
  ([Shaw's implementation](https://raw.githubusercontent.com/Friends-of-Tracking-Data-FoTD/LaurieOnTracking/master/Metrica_PitchControl.py)).
  Origin: William Spearman, presented as "Beyond Expected Goals" at Sloan 2018 on 58 matches of Hudl tracking data
  ([course slides](https://saberpowers.github.io/teaching/smgt432/lecture/tracking/slides.pdf), via search summary).
  The original PDF was not found.
- **Published parameters (Shaw's code).** Reaction 0.7 s, top speed 5 m/s, arrival sigma 0.45 s (from Spearman),
  control rate lambda 4.3/s, goalkeepers 3x faster, ball 15 m/s, integration step 0.04 s. The paper's defender
  advantage of 1.72 is set to 1 in that code (same source).
- **Believability.** It scores space as football people mean it: where we would win the ball.
- **How it fails.** A straight-line run model ignores turning and body orientation. Fernandez and Bornn changed this
  so influence stretches with velocity ([Wide Open Spaces summary](https://github.com/anenglishgoat/Metrica-pitch-control)).
  The 0.04 s integration loop is costly when run for every grid cell.
- **Cost (estimate, UNSOURCED).** Arrival time alone is 36 players x N candidate spots of simple maths. At 20 spots
  per decider that is about 720 evaluations, which is cheap. A full pitch grid at 4 Hz with time integration is not
  cheap on a phone.
- **Carries to AFL.** Very well. With no offside and 360-degree play, "who gets there first" is the core question
  for leads, spoils and loose balls. The reaction-then-run model is a ready, sourced way to add reaction time.

### 2.2 Wide Open Spaces (Fernandez & Bornn 2018)
- A Gaussian influence per player, stretched by velocity and by distance to the ball. Space is also given a value,
  and one match showed top players occupying higher-value space
  ([summary + code](https://github.com/anenglishgoat/Metrica-pitch-control);
  [soccermatics notes](https://soccermatics.readthedocs.io/en/latest/_sources/lesson6/PassProbability.md.txt)).
- **Carries to AFL.** A cheaper, smooth alternative to arrival-time control for a coarse "who owns this area" map.

### 2.3 Off-ball scoring opportunity (OBSO)
- Spearman's measure of how likely an off-ball attacker is to score from the next event. It combines pitch control,
  the chance of a pass reaching the spot, and the chance of scoring from there
  ([Wu & Swartz](https://www.sfu.ca/~tswartz/papers/off-the-ball.pdf), via search summary;
  [Lund thesis](https://lup.lub.lu.se/student-papers/search/publication/9231638)).
- **Carries to AFL.** It gives a football reason for a forward's lead: control the spot x reachable by the kick x
  chance of a goal from there. AFL needs its own goal-chance-by-position curve, not soccer xG.

### 2.4 Expected possession value (EPV)
- **Basketball.** Cervone, D'Amour, Bornn and Goldsberry estimate the expected points of a possession in real time,
  with coarse and fine levels ([JASA 2016 / arXiv 1408.0777](https://ar5iv.arxiv.org/html/1408.0777)).
- **Soccer.** Fernández, Bornn and Cervone break EPV into separate models for passes, carries and shots, using deep
  networks ([arXiv 2011.09426](https://arxiv.org/abs/2011.09426)).
- **How it fails for a game engine.** It needs large tracking datasets and neural networks: too heavy and too opaque
  for per-tick use on a phone. UNSOURCED as a judgment.
- **Carries to AFL.** The idea, not the model: score each option by "how much more likely are we to score next".
  A hand-built table of value by field position, from real AFL scoring rates, would give the same reasoning cheaply.

### 2.5 Ghosting
- **Raptors (basketball).** SportVU tracking drove "ghost" defenders showing where coaches thought each player should
  be. The ghosts helped earlier and more aggressively than real players and never tire or slip
  ([Grantland](https://grantland.com/features/the-toronto-raptors-sportvu-cameras-nba-analytical-revolution/?print=1), via search summary).
- **Data-driven ghosting (Le, Carr, Yue, Lucey 2017).** Deep imitation learning on a season of soccer tracking data
  gives league-average "ghost" defenders, tunable to one team
  ([Caltech record](https://authors.library.caltech.edu/records/74xh3-ysx85)). Plain deep-learning predictions
  drifted from real play over time; imitation learning fixed that
  ([EurekAlert](https://www.eurekalert.org/news-releases/671145), via search summary).
- **Lessons.** Idealised agents look wrong: too perfect and too early. Believable play needs delay and mistakes.
  Learned ghosts need data we do not have (AFL tracking is not public; see
  FOOTY_DATA_SOURCES_2026-11-16.md (removed 31 Dec 2026; in git history) if it covers this).

### 2.6 RoboCup simulation league
- **SBSP (Reis, Lau, Oliveira 2001).** Each player either has an active job or goes to a strategic position. That
  position comes from the formation for the current situation (attack, defence and so on), adjusted for ball
  position and velocity and the player's type. It was widely copied, including by 2008 mid-size champions CAMBADA
  ([FCP TDP 2010](https://wrighteagle2d.github.io/robocup/2010/2D_TDP_FCPortugal2D.pdf);
  [Springer](https://doi.org/10.1007/3-540-44568-4_11)).
- **DPRE.** Players can swap positions and roles at run time within a formation (same TDP). It builds on Stone and
  Veloso's formations, roles and pre-agreed "locker-room agreements", where teams change formation on run-time
  triggers ([Stone & Veloso 1999](https://www.cs.cmu.edu/~coral/old/publinks/mmv/AIJ99.pdf)).
- **Layers.** Roles, then sub-tactics, then formations, then tactics, then strategy, switched by events, situations
  and precedence ([FCP TDP 2010](https://wrighteagle2d.github.io/robocup/2010/2D_TDP_FCPortugal2D.pdf)).
- **HELIOS Delaunay formations.** A designer places example ball positions and each player's ideal spot for each.
  At run time, the player's target is blended from the triangle of examples around the ball. The method is fast
  enough for real time, and each example only affects its own area
  ([HELIOS 2007 TDP](https://wrighteagle2d.github.io/robocup/2007/helios_2d_TDP.pdf);
  [Akiyama & Noda](https://rd.springer.com/chapter/10.1007/978-3-540-68847-1_38), via search summary).
  Many later teams reused it ([HfutEngine 2014](https://wrighteagle2d.github.io/robocup/2014/TDP_HfutEngine2014_OK.pdf)).
- **Perception.** Players see only a view cone (45/90/180 degrees). Wider views arrive less often. Distances are
  rounded more coarsely the further away an object is ([rcsoccersim](https://rcsoccersim.readthedocs.io/en/latest/soccerserver.html)).
  The 100 ms cycle accepts one action per player (same).
- **How it fails.** These teams are built to win, not to look human. RoboCup play is not judged on looks. UNSOURCED.
- **Carries to AFL.** Most directly of anything here. "Active or strategic", the situation-based formation, and the
  Delaunay ball-to-position map are cheap and smooth. They change only as the ball moves, so they give jitter-free
  default positions. AFL needs situations soccer lacks: centre bounce, boundary throw-in, kick-in, set shot, and
  stoppage around the ball. These become situations with their own example tables.

### 2.7 AFL-specific spatiotemporal research (Victoria University, Spencer and Robertson)
- **Commitment models.** These are built from 46,220 samples of real AFL player behaviour around 2,934 passes. They
  give the chance a player would commit to a contest near him. They differ greatly from simple run-time models
  ([arXiv 1907.10762](https://arxiv.org/abs/1907.10762)).
- **Pass findings.** Most passes go to one-on-one contests or unmarked players, and passes are rarely longer than
  25 m (same). A companion paper models passing decisions by risk, reward and commitment
  ([Frontiers 2019, PMC6688584](https://pmc.ncbi.nlm.nih.gov/articles/PMC6688584); the page blocked a direct read,
  so this rests on the search summary). Spencer's thesis argues AFL space is shared, not owned by one player as in
  Voronoi cells ([VU thesis](https://vuir.vu.edu.au/39598/)).
- **Team behaviour.** A separate VU thesis measures tactical team behaviour from GPS data
  ([vuir 40991](https://vuir.vu.edu.au/40991/)).
- **Carries to AFL.** Directly. A player joins a contest because he is near enough to commit, not because a scorer
  ranked it highest. Those papers' numbers (short passes, contested targets) are checks the sim can be measured against.

### 2.8 How real players look around (scanning)
- Premier League players scanned more before passes than before dribbles or shots. They scanned less under tight
  pressure and in wide areas. Central midfielders and defenders scanned most, forwards least. More scanning went with
  slightly better passing ([Jordet et al. 2020](https://doi.org/10.3389/fpsyg.2020.553813), abstract only).
- **Carries to AFL.** A sourced basis for limited awareness. A player under tight pressure knows less of the field.
  A midfielder knows more than a forward. Awareness can be a rating, not a perfect world view.

### 2.9 Learned agents (Google Research Football, DeepMind)
- Google Research Football has a hand-built rule-based opponent and a deterministic mode beside its random default
  ([Google blog](https://research.google/blog/introducing-google-research-football-a-novel-reinforcement-learning-environment/)).
  RL agents there grew more human-like as they got stronger ([Scott et al.](https://arxiv.org/abs/2111.12340)).
- **Carries to AFL.** Not as the engine: training cost, no AFL data, hard to explain or tune (UNSOURCED judgment).
  The deterministic switch is a good pattern for tests.

---

## 3. Architecture patterns and how they fail

### 3.1 The candidates

| Pattern | What it is | Sports use found | Good for | Fails by | Cost |
|---|---|---|---|---|---|
| Finite state machine (team + player) | Fixed states, coded switches | Buckland Simple Soccer ([O'Reilly](https://www.oreilly.com/library/view/programming-game-ai/9781556220784/chapter-77.html)) | Readable phases: attacking, defending | States multiply; rigid | Tiny |
| Behaviour tree | Priority tree of behaviours | Halo 2, about 50 behaviours as a graph ([Isla, GDC 2005](https://gamedeveloper.com/programming/gdc-2005-proceeding-handling-complexity-in-the-i-halo-2-i-ai)) | Clear priorities, designer control | Re-checking from the root can drop a running action; needs explicit "finish what you started" (UNSOURCED) | Small |
| Utility scoring | Score every option, pick best or weighted random | Guild Wars 2 ([Lewis](http://www.gameaipro.com/GameAIPro3/GameAIPro3_Chapter13_Choosing_Effective_Utility-Based_Considerations.pdf)); FM-style option weighing ([SI](https://www.footballmanager.com:443/news/match-engine-ai-fm21)) | Nuance; always does something sensible | Flip-flops when scores are close; can do "something, anything" ([Lewis](http://www.gameaipro.com/GameAIPro3/GameAIPro3_Chapter13_Choosing_Effective_Utility-Based_Considerations.pdf)) | Grows with options x considerations |
| Dual utility (rank + weight) | Pick the best category, then weighted random inside it | Zoo Tycoon 2 and others ([Dill](https://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter03_Dual-Utility_Reasoning.pdf)) | Variety without silly picks | Tuning cut-offs is a balancing act (same) | Small |
| GOAP (planner) | Search for an action sequence to reach a goal | F.E.A.R.: 3 states plus a planner ([Orkin 2006](https://pages.cs.wisc.edu/~dyer/cs540/handouts/gdc2006_orkin_jeff_fear.pdf)) | Multi-step intent | Plans go stale fast in a fluid ball game (UNSOURCED) | Search per replan |
| Hierarchical (strategy, squad, individual; HTN) | Commander gives orders, squad turns them into orders for each player, each player plans | Killzone 2 bots, about 500 plans and 8,000 decompositions per second quoted ([Verweij slides](https://www.slideshare.net/guerrillagames/killzone-2-multiplayer-bots); [Verweij thesis](https://www.guerrilla-games.com/media/News/Files/VUA07_Verweij_Hierarchically-Layered-MP-Bot_System.pdf)) | Team-wide coherence | More layers to debug | Moderate |
| Formation and role layers | Situation, formation, roles, active or strategic | RoboCup SBSP, DPRE, HELIOS (2.6); FM and FC roles (1.1, 1.2) | Smooth default shape; every player has a job | Shape can look robotic if nobody breaks it | Cheap (lookup + blend) |
| Steering | Seek, arrive, pursue, separate as low-level motion | Reynolds ([GDC 1999](https://ics-websites.science.uu.nl/docs/vakken/mcrws/papers_new/Reynolds%20-%201999%20-%20Steering%20behaviors%20for%20autonomous%20characters.pdf)) | Natural slowing (arrive), spacing (separation) | No decisions on its own | Tiny |

The proven sports systems found here (RoboCup, FM, FC IQ, Killzone-style squads) are **hierarchical**. A team
situation and shape sits on top. Roles assign jobs. Individual choices are scored among a few options. Steering
does the moving. None of the sources describes a sports engine that runs one flat scorer over the whole pitch for
every player every tick.

### 3.2 Decision frequency, commitment and hysteresis (the 0.1 s jitter problem)
- **Rate.** FM decides every 0.25 s and allows a mid-slice revision when the situation changes
  ([SI](https://www.footballmanager.com:443/news/match-engine-ai-fm21)). RoboCup acts every 0.1 s, but its positioning
  target comes from a formation blend that only moves with the ball (2.6). Fast ticks alone are not the cause of
  jitter. A target with no memory is.
- **What a commitment bonus does.** Lewis (Guild Wars 2) lists three fixes for two options trading places: a
  "commitment bonus" for the last choice, extra weights, and runtime or cooldown checks. He warns they only shift
  where the oscillation lands. His simplest fix is another consideration that separates the options
  ([Game AI Pro 3 ch.13](http://www.gameaipro.com/GameAIPro3/GameAIPro3_Chapter13_Choosing_Effective_Utility-Based_Considerations.pdf)).
  The same chapter bans charges at targets behind the agent to avoid "directional flip-flopping" (same). That is the
  game-AI form of "no 180s".
- **Committed intents with exit events.** F.E.A.R. runs a plan until it is invalidated
  ([Orkin](https://pages.cs.wisc.edu/~dyer/cs540/handouts/gdc2006_orkin_jeff_fear.pdf)). RoboCup players hold an
  active job until the situation changes ([FCP TDP](https://wrighteagle2d.github.io/robocup/2010/2D_TDP_FCPortugal2D.pdf)).
  In football terms a lead, a chase, a shepherd or a contest runs until a named event ends it: ball kicked, ball
  marked, man lost, beaten to the spot, ball turned over. Inferred from these sources; no sports engine documents
  this exact form. UNSOURCED as a sports-engine fact.
- **Smoothing the target.** HELIOS's blend moves targets continuously as the ball moves (2.6). Reynolds' "arrive"
  slows the player into the spot rather than overshooting (3.1). Together they stop micro-corrections.
- **Choosing a target.** FIFA 14 defenders look across several frames before picking the most dangerous attacker
  ([fifplay](https://www.fifplay.com/fifa-14-teammate-intelligence/)). That is a hysteresis on marking choice.

### 3.3 Reaction time and perception
- **Reaction.** Pitch control's standard model keeps the current velocity for 0.7 s before redirecting
  ([Shaw's code](https://raw.githubusercontent.com/Friends-of-Tracking-Data-FoTD/LaurieOnTracking/master/Metrica_PitchControl.py)).
  That is a sourced default for "how late does a player react to a kick". The Raptors' ghosts looked unreal partly
  because they reacted early and never erred (2.5).
- **What a player knows.** RoboCup limits players to a view cone, with coarser information further away (2.6).
  Real players scan less under pressure and forwards scan least (2.8). FIFA tracks threats over several frames (1.2).
  NBA 2K's community complaints are the opposite failure: help defenders who react too slowly (1.5).
- **Carries to AFL.** Reaction delay and awareness range can come from ratings (anticipation, decision-making). That
  gives each player a football reason to be early or late, without random wobble.

### 3.4 Avoiding lockstep clones
- Sources of difference that proven systems use: attributes feeding decisions (FM), role and focus plus role
  familiarity of 10-40% in positioning (FC IQ), weighted random among good options (Dill's dual utility), and
  per-situation formations (RoboCup). Citations in sections 1-3.
- Dill warns that pure weighted random sometimes picks a silly option and makes the AI "look stupid". Hence rank
  first, then random only among plausible options
  ([Dill](https://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter03_Dual-Utility_Reasoning.pdf)).
- The AFL 26 review's "teammates drag you into a contest" (1.6) is a clone failure: several players choosing the
  same job. Fix by having the team layer assign jobs, so only one player is the contest player and one is the
  crumber (RoboCup role assignment, 2.6). Applying it to AFL jobs is UNSOURCED.

### 3.5 Determinism and seeding
- Deterministic simulation needs the same inputs, the same order and care with floating point. Floats are deterministic
  on one compiler and CPU, but not reliably across builds or architectures
  ([Fiedler, Floating Point Determinism](https://gafferongames.com/post/floating_point_determinism);
  [Deterministic Lockstep](https://gafferongames.com/post/deterministic_lockstep/)). Osmos found one line giving
  different results on 32-bit and 64-bit devices
  ([Hemisphere Games](https://www.hemispheregames.com/new_blog/2017/05/08/osmos-updates-and-floating-point-determinism/)).
- Google Research Football offers a deterministic switch for experiments (2.9).
- **Carries to AFL.** One seeded random stream per match. Agents updated in a fixed order. No hidden state from
  dictionary iteration order or frame timing. Desktop and Android may not produce identical matches from the same
  seed unless the sim avoids platform-dependent float paths (from Fiedler). Same-seed, same-result tests are
  reliable on one platform.

### 3.6 Validation against real football
- SI tunes against real match figures: interceptions in FM21, movement in FM27 (1.1). Madden's coach profiles come
  from real data (1.4). Ghosting compares real defenders with league-average ghosts (2.5). FC IQ's familiarity model
  is trained on real data (1.2).
- No studio publishes its validation method in detail. None found.
- **Carries to AFL.** This repo already measures team rates against real AFL with `tools/balance.sh` (CLAUDE.md,
  Verification). Behaviour metrics from the AFL papers could be added: pass length (mostly under 25 m), share of
  passes to contests or unmarked players ([Spencer 2019](https://arxiv.org/abs/1907.10762)). "Does it look like
  football" stays with the director's eye. The Q4 and GF2021 studies in this folder are the reference for that.

### 3.7 Body contact: who gives way
- Physics engines part two overlapping bodies by inverse mass: each moves by its inverse mass's share of the
  correction, so "small objects push away faster than heavier objects" (Randy Gaul, How to Create a Custom 2D
  Physics Engine: the basics and impulse resolution, Envato Tuts+,
  https://code.tutsplus.com/how-to-create-a-custom-2d-physics-engine-the-basics-and-impulse-resolution--gamedev-6331t).
  The input there is weight, not strength.
- Sports games settle body-on-body contests by Strength. EA SPORTS FC 26's gameplay deep dive (official,
  https://www.ea.com/games/ea-sports-fc/fc-26/news/pitch-notes-fc26-gameplay-deep-dive) says the Box Out works by
  the Strength difference between the two players; FC 27's closed beta update (3 Sep 2026,
  https://www.ea.com/games/ea-sports-fc/fc-27/news/fc-27-closed-beta-feedback-update) says shoulder challenges
  turn on Strength along with position, timing and momentum. Neither publishes a formula. Madden, NBA 2K and AFL 26
  publish nothing readable on how Strength decides contact (searched 21 Dec 2026).
- No source found uses a share of the two Strengths. Putting Strength where the physics puts weight is the brain's
  reading of the director's "whatever the standard is for contact sports game", which he answered "good." with the
  worked example (Walsh 71 against Neale 90: Walsh gives 56 in 100 of the parting, Neale 44;
  DIR-2026-12-21-STRENGTH).
- **Carries to AFL.** `BrainBodies.part` parts two men by each other's share of their two Strengths as they count
  at that moment (a Two Way Runner's higher on a block).

### 3.8 Choosing by worth (utility scoring)
- Football Manager has each player weigh his options every quarter second by his attributes (1.1). EPV scores each
  option by how much more likely the side is to score next (2.4), and says a hand-built table of value by field
  position, from real scoring rates, gives the same reasoning cheaply. For AFL that table exists: O'Shaughnessy's
  field equity, the expected points of the next score by place and by how the ball was won (OSH06, read into
  `data/brain/field_equity.csv`).
- Utility AI is the game-AI form: every option gets one score on one scale and the agent takes the best. Lewis warns
  that two options trading places is moved, not cured, by a commitment bonus; his simplest fix is a consideration
  that separates them (3.2).
- **Carries to AFL.** `BrainPlayer` scores each option in the points of the next score: the chance it comes off
  (the sourced chances the world plays by) times the ball got that way where it ends up, less the chance it goes wrong
  times what the other side gets. The same picture gives the same choice: no dice decide a choice, only how it comes
  off (DIR-2026-12-22-THINK). A DNA multiplies its own option by the holder's 12 / 10 (DIR-2026-12-21-DNA-TRIES).
  Who gets to a place first goes by the two men's times on a logistic spread, as pitch control does (2.1).

---

## 4. Cost: keeping 22-36 agents cheap

- **Published rates.** FM 4 Hz decisions ([SI](https://www.footballmanager.com:443/news/match-engine-ai-fm21)).
  RoboCup 10 Hz actions ([rcsoccersim](https://rcsoccersim.readthedocs.io/en/latest/soccerserver.html)). Killzone 2
  about 500 HTN plans per second for its bot population ([Verweij slides](https://www.slideshare.net/guerrillagames/killzone-2-multiplayer-bots), via search summary).
  No sports studio's per-agent CPU budget was found.
- **Coarse versus full simulation.** FM runs unwatched matches on a quick engine and lets the user choose which get
  full detail (1.1). That is the direct precedent for a headless path that is cheaper than the watched one.
- **AI level of detail and time slicing.** Expensive work can be spread across frames, run less often, swapped for
  cheap defaults or postponed. Off-screen actors can skip simulation where the outcome is known
  ([Game Developer, "Egocentric AI"](https://gamedeveloper.com/programming/more-ai-in-less-processor-time-egocentric-ai), via search summary;
  [TCD dissertation](https://publications.scss.tcd.ie/theses/diss/2016/TCD-SCSS-DISSERTATION-2016-055.pdf)).
  Staggered updates can act on stale information ([JVM-gaming thread](https://jvm-gaming.org/t/levelofdetail-ai/20436),
  via search summary), so a kick or turnover should wake everyone at once (football application UNSOURCED).
- **Shared, once-per-tick team work.** RoboCup's formation lookup is one interpolation per player (2.6). A threat or
  space map computed once per team tick and read by all players costs far less than each player scanning the pitch.
  This mirrors Guild Wars 2's shared influence map, "populated every few frames"
  ([Lewis](http://www.gameaipro.com/GameAIPro3/GameAIPro3_Chapter13_Choosing_Effective_Utility-Based_Considerations.pdf)).
- **Rough sizing (UNSOURCED estimate).** 36 players x 4 decisions/s x about 15 options x about 6 considerations comes
  to about 13,000 simple scorings per simulated second. An AFL match of 4 x 20 min plus time on (roughly 120 min,
  about 7,200 s; UNSOURCED round figure) makes about 94 million per match. That is fine for one watched match. For many headless matches a
  week it argues for the cheap path: deciding only the 4-8 players near the ball at full detail, and moving the rest
  by the formation blend. This needs measuring in Godot before anyone relies on it ([PERF_BASELINE.md](PERF_BASELINE.md)
  may hold the current numbers).

---

## 5. What carries to AFL (summary table)

| AFL need | Best-sourced method | Source | Note |
|---|---|---|---|
| Default position for 30+ off-ball players | Situation-based formation, blended by ball position | SBSP; HELIOS Delaunay (2.6) | Smooth by construction; no tick jitter |
| A few players leave shape for a job | Active versus strategic split; team assigns jobs | FCP SBSP/DPRE; Stone & Veloso (2.6) | Stops crowding (AFL 26 complaint, 1.6) |
| Leads by forwards | Checked run, then lead to the spot with the best control x reach x goal chance | FIFA 14 (1.2); OBSO (2.3); pitch control (2.1) | No offside: any direction is legal |
| Who contests a mark or loose ball | Arrival time with reaction delay; AFL commitment model | Spearman/Shaw (2.1); Spencer (2.7) | Genuine contests (AFL 23 complaint, 1.6) |
| Defender choosing an opponent | Track the most dangerous over several ticks; "look for work" when free | FIFA 14 (1.2); Madden 27 (1.4) | Hysteresis on marking choice |
| Ruck, centre bounce, throw-in, kick-in, set shot | Separate situations with their own shapes | FCP layered tactics (2.6) | Soccer sources lack these; AFL-specific tables needed |
| Kick or handball choice | Few options scored by risk and value, attribute-weighted | FM pass risk (1.1); EPV idea (2.4); Spencer risk/reward (2.7) | Handball = short, quick, low risk |
| Not milling about | Committed intent with exit events; arrive steering; no backward targets | Orkin; Lewis; Reynolds (3.2) | Commitment bonus alone is not enough (Lewis) |
| Variety between players | Attributes, roles, rank-then-weighted-random | FM; FC IQ; Dill (3.4) | Avoid random wobble on positions |
| Cheap headless weeks | Quick path for unwatched matches; LOD away from the ball | FM quick engine (1.1); AI LOD (4) | A kick or turnover wakes everyone at once |
| Same seed, same match | One seeded stream, fixed update order | Fiedler; GRF (3.5) | Cross-platform identity not guaranteed |

## 6. Gaps

- No primary source shows how FIFA/FC, PES, NBA 2K, Big Ant or Sensible Soccer structure decisions internally; only
  marketing notes, reviews and forums. The Spearman 2018 and Frontiers AFL papers were not read in full.
- The "Game AI Uncovered: Focus Sports" chapters were not available (buying needs the director's written yes).
- No per-agent CPU budget was found for any sports game; cost figures here are estimates to be measured.
