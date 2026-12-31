# AFL Auto-Battler — Design

An auto-battler where the "battles" are simulated AFL matches. The current
opening League Draft builds **44-player lists** (`Ratings.LIST_SIZE`) from
669 appearance-based 2026 players plus 77 researched 2026 prospects. The
first playable season is **2027**: a 24-round home-and-away season and
wildcard finals on an animated oval. Inheriting the real 2026 lists has
shipped too, as the Real lists start (#569, #1172).

Built for **Godot 4.7** (GDScript), targeting **PC and mobile**.

---

## Career direction and research — 2026-10-05

The [design bible](DESIGN_BIBLE.md) is the ultimate truth for what this game is and outranks this document (director, 2026-10-09). [docs/TODO.md](TODO.md) owns execution and status. The [genre enjoyment research](GENRE_ENJOYMENT_RESEARCH.md) connects observed mechanics, developer interpretations and player/director accounts to testable ARD hypotheses.

The director's priorities are a legible visual simulation, creative team construction, consistent decades-long saves, evolving individual roles and meaningful coaching during matches and seasons. A match-triggered decision must connect actual evidence to a feasible choice, applied state and observable consequences; success can be positive, negative or inconclusive. Presentation, events, statistics and histories must agree. Preserve uncertainty, transparent rules, AI parity, natural football language and Android-first layouts; no best-move recommendations or psychic opponents.

**Zero microtransactions; commercialisation is outside the objective.** Football contracts/caps are simulated resources. Director-selected RC-003–007 now extend existing owners; RC-001/002 are excluded. See Director Bible rule 7.104 for scope.

**Visual direction:** extremely clean, readable and bespoke; preserve the established flat editorial identity, typography, alignment and restrained club colours. AFCM is a list-management/friction reference, expressly not a visual aspiration. Beauty must support actual football and decisions without hiding necessary comparisons. The [visual research](research/AFL_VISUAL_DESIGN_RESEARCH.md), [agency research](research/AFL_AGENCY_AND_TEAM_BUILDING_RESEARCH.md) and [career research](research/AFL_LONG_CAREER_STORY_RESEARCH.md) refine existing owners; the [evidence ledger](research/AFL_RESEARCH_EVIDENCE_LEDGER.md) records 129 new sources and their limits. No new visual framework or gameplay/save change is implied.

Crusader Kings informs persistent identities and inspectable historical context across generations, with restrained complexity. Esoteric Ebb informs simple, characterful questions with logical answer feedback. Refine existing match gates, media and history first; these references do not introduce a new relationship or dialogue framework.

### Real lists start (shipped)

The inherited-list start shipped as the Real lists start (#569, #1172): every
club's registered 2026 list and the 2026 National Draft, then 2027. What is
left of it (the real 2026 draft picks) closed as TODO row 113 (#1979, #2308;
docs/TODO_MERGED.md).

---


## 1. Data

`data/players_2026.csv` — real 2026 AFL season totals per player, harvested from
[AFL Tables](https://afltables.com/afl/stats/2026.html). The current file covers
669 players with 2026 appearances across all 18 clubs; it is not a complete
registered-list manifest. GameDB loads the enriched player dataset at runtime;
this totals file also supports the calibration harness.

Columns (all season totals unless noted):

| Col | Meaning | Col | Meaning |
|-----|---------|-----|---------|
| `club` | Club code (see `data/clubs.csv`) | `br` | **Brownlow votes** |
| `num` | Jumper number | `cp` | Contested possessions |
| `last`/`first` | Name parts | `up` | Uncontested possessions |
| `gm` | Games played | `cm` | Contested marks |
| `ki`/`hb`/`di` | Kicks / handballs / disposals | `mi` | Marks inside 50 |
| `mk` | Marks | `onepct` | One percenters |
| `gl`/`bh` | Goals / behinds | `bo` | Bounces |
| `ho` | Hit-outs | `ga` | Goal assists |
| `tk` | Tackles | `pctp` | % of game played |
| `rb`/`if50` | Rebound 50s / inside 50s | `cl` | Clearances |
| `cg` | Clangers | `ff`/`fa` | Free kicks for / against |

`data/clubs.csv` holds club names, guernsey colours (for the pitch renderer) and
home grounds.

`data/player_history_2026.csv` - each 2026 player's AFL Tables slug, draft
pedigree, rated recent seasons (`seasons`, POT's input) and `career`: every
AFL season from 2004 to 2025 as club stints, `CLUB:first:last:games:goals`
separated by `;` (finals included; a season split by a mid-season move counts
at each club). `""` means no senior game before 2026; `"?"` would mean an
unmatched player whose past is unknown (none today). Built by
`tools/build_history.py` from one AFL Tables page per season, not one per
player.

`data/draftees_2026.csv` - the 2026 national-draft class (77 prospects: 56 ranked before the draft, 21 more taken at the real draft). `data/national_draft_2026.csv` - the real 2026 National Draft, all 65 picks.
Columns: `rank,first,last,pos,pos2,pos_detail,height_cm,dob,state,team,league,`
`tied_club,tied_type,u18_gm,u18_di,u18_gl,u18_mk,u18_tk,u18_if50,u18_ho,note,`
`data_src`. `rank` is the consensus board (Rookie Me Central's August-2026 top
50, plus six notable names it missed); `pos`/`pos2` are the engine's four
roles; `u18_*` are per-game averages at the level quoted in the scouting
notes (Talent League / SANFL / WAFL); `tied_club` + `tied_type` mark
father-son/NGA prospects. These players have no AFL season to rate, so
`Prospects.project` builds their attributes instead: his type's rookie
baseline moved to his rank's pick level (`Prospects.pick_level`,
`PICK_LEVEL`), then each attribute varied on its own (`Prospects.attrs_for`;
RATING_REBUILD.md §4).

### Attribution
Player statistics are factual season data compiled from AFL Tables, a long-running
volunteer-maintained archive. The AFL, its clubs and Champion Data do not endorse
this project, and no player imagery or club badges are reproduced.

### Player names
Every real player is shown under his AFL name on its own, such as `Jordan Dawson`
(director, 2026-11-12: "remove 'generated names' from the game, Real Names
only"). There is no names option in New career or Settings, and an old settings
file that chose generated names loads and shows real names. Numbered placeholders
such as `Squadmate 001` are never shown, and a real name is never prefixed with
an alias or a "plays like" comparison. The loader still draws one label per
player from the shared generated-name pool so that generated prospects' names
stay where saves expect them; a real player's label is never shown.
Players with no real-world counterpart (generated future draft classes) keep
the name they were given. Draft history resolves labels by player ID. This is a
product presentation choice, not legal advice or a licensing determination.

---

### Chronology
* **Source data: the completed 2026 AFL season.** Ratings come from real
  2026 statistics; every real player's career record runs through 2026
  (`player_history_2026.csv` to 2025, plus his real 2026 games and goals at
  the club he played them for, added when a career starts); the 2026 draft
  class is part of that world.
* **Career start: 2027** (`GameDB.START_YEAR`). Ages are as of 1 March 2027
  from date of birth (`GameDB.age_at_start`). The 2027 League Draft pool is
  the 2026 league plus the 2026 class (drafted before the season, on the same
  terms as everyone; its real father-son/NGA ties do not apply to a full
  redraft). The first in-career national draft, after 2027, drafts the
  generated 2027 class, made at career start the way every rollover makes
  next year's. No 2026 development or retirements are simulated: 2027 starts
  from the 2026 ratings, one year older.
* **Coaching source: Round 1 2026**, carried by continuity into 2027 (see
  Coaching staff).
* **Old saves** keep their own timeline: a career begun in 2026 by an older
  build still plays and drafts its 2026 class; only new careers start in 2027.

## 2. Ratings — turning season stats into game attributes

The stats-to-ratings model that stood here (shrinkage, 98th-percentile
normalisation, 13 attributes, role cores, `overall` and `value`, the position
stretch, rank-taper prospects) was torn down by the rating rebuild (Director
Bible rule 4.2.30a, 2026-11-25): 18 attributes on one league-wide 1-99 scale,
positional OVR derived from them, and draftees at their pick's level. The
model, its teardown list and its phases are in
[RATING_REBUILD.md](RATING_REBUILD.md); git history keeps the old text.

### Match-day roles (`scripts/sim/Roles.gd`)
Only jobs the engine rewards:

* **Wing** (MID). Two of the five midfield spots are the wings. The centre
  square (three) alone counts for the side's contested ball
  (`Squad.mid_contest`); on the wing a player gets 1.6x the transition ball
  (`MatchSim.pick_carrier`) and 0.4x the stoppage ball. A natural wing -
  running game (carry, disposal) well ahead of ball-winning against 2026
  midfielders - suits it; a ball-winner is wasted there. Auto-pick puts the
  two midfielders the stoppage misses least on the wings.
  On the oval the named wings take the wing slots (the match roster carries
  each player's `line`), holding width (about 30 m off centre against 7 m
  for the centre square), following the ball up and down the ground, and
  setting up on the wings at centre ball-ups. The wing marking travels with
  the player, not the position: when a wing rotates off, his replacement
  plays in the engine as a centre-square midfielder until the wing returns
  (a rule to revisit with rotations, not a presentation issue).
* **Tagger** (MID). Pressure in the top 30% of midfielders and well ahead of
  both his ball-winning and running. A Tagger holds the man he tags to 42% of
  his ball; any other midfielder does a lesser job from his own Pressure, 66%
  for the lowest to 50% for the highest (58% at the median). Tired legs give
  back up to 13 points of that, whoever he is.
* Everyone else reads as Inside midfielder, Key/Rebounding defender or Ruck
  (the Training vocabulary; a defender with fewer than six games of record
  is just a Defender - a few games cannot tell the two apart), or - for forwards - Key forward, Small forward or
  Forward (`PlayerProfile.forward_type`, a label only: ratings are untouched).
  Goals never make a key forward: it takes height (evidence, not a cut-off:
  184 cm counts nothing, 196 cm in full, ~192 cm the rule of thumb) weighed
  60/40 with his marking against other forwards. A small forward is short and
  plays below the pack. The rest, or anyone without a height, is a Forward -
  broad rather than wrong (Toby Greene).

Deferred until the engine can tell them apart: tap vs mobile ruck (only the
ruck attribute and contested ball reach a ruck's game), swingman (any player
already plays anywhere; `role2` covers genuine dual-position players), tall vs
small defenders, unicorns.

### Prospect projections (no AFL stats)

Draftees and generated classes: [RATING_REBUILD.md](RATING_REBUILD.md) §4
(`Prospects.PICK_LEVEL`). Generated classes still roll a quality tier per
career and year (`Prospects.class_tier`).

---

## 3. Match engine

A match is a sequence of **possession chains**, not a tick-based clock.

```
4 quarters x N chains
  each chain:
    starts at a stoppage (centre ball-up / ball-up)  -> ruck contest, hit-outs, clearance
      or continues from where the last chain died   -> turnover / defensive exit
    loop touches (max 10):
      pick carrier  (weighted by zone: intercept deep, carry mid, goalkicking inside 50)
      kick or handball, mark chance
      defensive pressure -> tackle: attacker retains (contest) or ball up
      clanger chance -> free kick against
      effective disposal -> metres gained -> advance field position
      crossing the forward-50 arc -> resolve_forward50()
    resolve_forward50: shooter + defender picked by rating
      mark / spoil contest -> goal | behind | rebound 50
```

Field position is metres from the centre square (`-85 .. +85`), forward-50 arc at
`±35`. Each side fields **18** in a 6-6-6 shape (6 DEF, 6 MID — the ruck counted
with midfield — and 6 FWD) plus 5 interchanges (23 in all, no substitute).

Restarts: a goal or a quarter break -> centre ball-up. A behind -> the other
side kicks in from its goal square (fp 4.5 m inside its goal line, first
disposal a kick), uncontested: no ruck contest, hit-out or clearance. Any
other stoppage is balled up where play stopped, and MatchSim logs a `ballup`
event there. A chain that starts inside its forward 50 goes through the
normal inside-50 entry on its first disposal. Today's values: `stoppage_share`
0.42 (`Ratings.T`), and `metres_gain_mean` 11.3 and `max_touches_per_chain` 10
from `Ratings.FLOW`, which replaces those keys of `T` (9.7 and 14) in every
match.

Stoppage win probability is a strength differential divided by `contest_swing`
(360) and clamped to `[0.40, 0.60]`, plus a small home-ground bonus and a
territory nudge. Clamping matters: an unclamped stoppage contest compounds over
165 chains and produces absurd 70-point average margins.

### Determinism
The sim takes a seed and generates the **entire event log up front**. The pitch
view then replays it. That decouples simulation from presentation, so speed
controls, pause and "skip to result" are free, and any match can be re-watched.
The view only interprets the log (how an event looks, never whether it
happens) with its own random stream: see `docs/MATCH_VIEW.md`.

### Calibration
Carrier picks fade a player out of the next possession once they have already
had a realistic game (`usage_multiplier`: unfocused fade from 18 disposals,
focused from 21). Playing through a star (the Through stars plan) is a 1.14x early weight on him (`FOCUS_CARRY`),
not a 1.55x magnet, so a focused game stays in the low 30s (hard ceiling mid-30s
in the probe) instead of 50–80. Team disposal volume is unchanged — the fade
only changes who is chosen. The same curve is in `tools/sim_harness.py`.

`tests/run_calibration_tests.gd` (the `calibration` suite) plays seeded games of
the shipped engine and compares per-team-per-game totals with the real 2026
averages. The figures below are from the original Python harness run.
With all 18 clubs loaded and the usage fade on, disposals, kicks, handballs,
marks and inside 50s stay within a few percent of the 2026 totals. Behinds and
rebound 50s sit lower (about 0.86–0.87) because a different carrier changes
later rolls; they were already the soft stats before the fade.

A 200-match check against the full 18-club file (seed 1234): disposals 1.01,
kicks 1.00, handballs 1.01, marks 1.02, inside 50s 1.00, score 0.94. Behinds
0.86 and rebound 50s 0.87 are the outliers. Average margin about 29 points.

> `tools/sim_harness.py` is **not shipped game code**. Its match half (a Python
> mirror of `scripts/sim/MatchSim.gd`) is stale since 2026-10-08 and is not
> maintained; `Ratings.T` is the source of truth. Its ratings half
> (`derive_ratings`, `rate_overall`) is the old stats-to-ratings model the
> rating rebuild tore down, no longer a mirror of the game (RATING_REBUILD.md
> §1 lists it for deletion); `build_history.py` and `render_preview.py` still
> import it.

### Matchday screen
The live match answers five questions at a glance: the score, the clock, who
leads ("Demons by 7"), what just happened, and what your calls are ("Your
plan: Defensive press · tagging Walsh"). It is presentation only
(`scripts/ui/match/MatchNotes.gd`): every line is read from MatchSim's event
log or its quarter snapshots, never decided by the screen.

- **Feed.** Goals (their own row), behinds, the breaks ("Quarter time:
  Melbourne by 7"), your coach's calls, and runs of three or more goals in a
  row. A first AFL goal for one of yours gets a line of its own, once a player
  ("First AFL goal for Calder."). Routine play (marks, kicks, tackles, entries,
  rebounds, clangers) stays on the oval. A result word ("defeated") only ever
  describes a final result. The clock is the minute of the quarter, like a
  ground's.
- **Quarter breaks.** What happened, then your calls. Up to three facts
  about the quarter (their midfield on top at the stoppages, most of the ball
  going forward, a player hurting you, wayward kicking), what they played,
  how your tag and your calls came off - then the gameplan, tag, pep talk
  and defensive set-up, each described in football words
  (the exact percentages stay in the assistant's report). Legs read in words:
  fresh, tiring, running on empty. The break surfaces the problem; it never
  names the answer. The calls are taps, not dropdowns: gameplan and pep talk
  are short lists shown in full; Tag shows
  "none" and the four players most in the game so far (before the bounce,
  the best rated), plus "Other player..." for the whole side on the ground.
  The order is a convenience - nobody is filtered out. Play through is part
  of the Through stars plan and rotations are automatic for both sides
  (`MatchSim.auto_rotation`); the separate calls were cut 2026-11-03.
- **Your people on the oval.** The players of yours you have a say about wear
  a thin ring: a run you promised, the stars a Through stars plan plays through, your tagger,
  the spare, and the defender on each forward you matched up (six at most; the
  match-ups the engine sets up itself and the man you tag are not ringed). A
  surname goes up for a moment over a goal-scorer, and over a ringed player
  when he gets the ball. Presentation only (`MatchRings`, `PitchView`): see
  `docs/MATCH_VIEW.md`.
- **Full time.** The conclusion, easy to scan: the result first and big
  (won or lost by how much, both scores), then what it means (finals, the
  ladder, who is next), what the match settled for your people when it did
  (a debut, a first goal, a promised run done: "Calder kicked two on debut.",
  "Calder's three-game run is done."; three lines at most, and nothing when
  nothing was settled), "How it went" (up to three reasons from the result: a
  run of unanswered goals, a quarter that swung it, the stoppages, territory
  read against the result, kicking, pressure), the best players - three of
  yours and their best - with their game in a few words and their rating,
  three key team numbers and your week (injuries, and how many players
  improved - who and how is in Training, the one place the weekly training
  result is spelled out). Full time is one review with three tabs and one
  way out (Continue): Summary is home; Stats has the quarter table, every
  team stat, every player of both clubs (a tab per club, sorted by rating or
  any column, a tap for the rest of his line) and what your calls were
  worth; Report has the assistant's half-time report at a glance, with the
  full report opening in place. Back on Stats or Report returns to Summary.
- **Player rating** (`MatchNotes.rating`). One whole number for one match on
  a fantasy-style scale - an ordinary game 50-80, a strong one 80-105, best on
  ground 110 and up, a freak game 150+ - built only from that match's box
  score (never OVR, value or potential). Points: kick 2, handball 1, mark 3,
  tackle 3, goal 14, behind 1, hit-out 3, inside 50 1, forward-50 delivery
  (the engine's `goal_assists`, credited on every entry) 3, rebound 50 3, one
  percenter 1, clanger -2, free against -1 more (a free against is always
  also a clanger, so -3 in all); floored at 0. Not AFL Fantasy's weights on
  purpose: the engine gives forwards about 9 touches a game and rucks about a
  third of real hit-outs, so with fantasy weights forwards were a side's best
  player 1 time in 200. Tuned over 400 simulated matches (17,600 player
  games): median 70, 90th percentile 111, 99th 143; each position's 90th
  percentile sits at 101-118, and a side's best player is a midfielder about
  half the time, a defender 30%, a forward 14%, a ruck 6%. A clearance earns
  nothing extra (it is always followed by the disposal it produces).
- **Sim round.** Simming skips watching, not the aftermath. The round popup
  leads with your match (won or lost by how much, both scores, your best
  player and rating, a new injury, the ladder move and next opponent) and a
  "Review match" button; the rest of the round sits underneath. Review opens
  the same full-time review (Summary, Stats, Report) as a watched match, from the
  result already played (`GameState.last_match`): nothing is simulated,
  applied or paid again. The hub keeps "Last match: ..." under your season
  line to reopen it, and the save keeps enough of that match (result, box
  scores, rosters, team stats, quarter snapshots, scoring events;
  `CareerSave.review_result`) to review it after a reload.

### Half-time assistant coach report
The assistant's report is one tap away at half time and at full time
(`scripts/sim/CoachReport.gd`, pure analysis, no RNG draws). It
names your three best and three quietest players, the same two groups for the
opposition, and the opposition's actual Q1/Q2 gameplans with their engine
effects — read from `MatchSim.tactics_history`, not inferred. `MatchSim`
also snapshots team and player totals after each quarter (`quarter_teams`), so
the report can show per-quarter opposition output (points, inside 50s, tackles,
clearances) and flag what a Q1→Q2 plan change produced. Best/worst uses the
same influence weighting as the full-time best-on-ground list; "quiet" is
ranked by actual-vs-expected influence for the player's rating, so a down star
surfaces ahead of a depth player having a par game. Team edges (clearances,
territory, pressure, ruck, errors, conversion) feed "What stands out": the
problems and strengths in the assistant's words, never the call to make. At
full time the report is rebuilt from the Q2 snapshot, including after Skip to
full time.

It opens at a glance (`CoachReport.glance`): the half-time score; "Match
read", the two clearest edges ("Fremantle lead the hit-outs, 31 to 9") and
their gameplan only if it changed or was not Balanced; your best two and up
to two who need a lift (only a genuinely quiet half, 4+ below expectation),
each with his game in words; their two most dangerous; and up to three
second-half notes in plain words (no numbers, nothing Match read or the
player sections already say). Everything above - plans by quarter, the team
table, shot conversion, every best and quiet player with his numbers and
"vs par" - is behind "Full report"; Back steps out one level at a time.

---

## 4. Game structure

* **Draft** — all 18 clubs start empty and share a random snake order, one
  player pool and one salary cap. Every list has the same target size:
  `min(44, floor(pool_size / club_count))`, currently **37**. The human selects
  on their turns; rivals select between turns. Coverage needs and cap pressure
  make the draft a decision rather than a queue. Only one ruck is mandatory
  (director, 2026-11-26; it was two).
  `Draft.pick_history` records successful selections in sequence (overall pick,
  round, destination club, player ID/name, original club, role, rating, cost).
  Failed selections never create a record. Player ownership comes from this
  log, **not** the player's original `club` field. History lives in GameState's
  draft instance, independent of UI rebuilds.
* **Season** — 24-round home-and-away fixture (each club meets every other at
  least once, plus return rounds balancing home games; an odd club count
  rotates a virtual BYE in the circle method), then the **wildcard finals**:
  top 10 advance; week 1 is WC1 7v10 and WC2 8v9; the winners reseed by
  original ladder position into the 7th and 8th seeds and meet 5th and 6th in
  the elimination finals while 1-4 play the qualifying finals; then SF → PF → GF.
* **Career records** — every player carries `p["career"]` (`Career.gd`),
  kept apart from `p["history"]` so potential never moves: `games` and `goals`
  (finals included), `stints` (`[club, first, last, games, goals]`, an
  unbroken run at one club: a season lost to injury does not split it, a
  spell elsewhere does), `through` (the last season counted) and `unknown`
  (`[from, to]` spans that could not be counted). Real players start with
  their AFL careers to 2025; draftees, generated and expansion players start
  at nothing. `GameState._close_season_awards` adds the season from the awards
  tally for every listed player, before free agency releases anyone, and
  `_start_next_season` repeats the call as a safety net; `through` makes a
  second call a no-op, so a reload around the close or the rollover never
  counts a season twice. A season is credited to the club he played his last
  game of it for (trades happen between seasons, so this is exact in
  practice). Career draftees get the same draft keys real players carry
  (`drafted_year`, `drafted_type`, and `drafted_pick` for a national pick;
  `draft_pick` / `draft_round` are kept), set after POT is fixed so POT is
  unchanged. Saves from before this record (`career_version` missing) load
  with each player's dataset career, and the seasons the save had already
  played are marked unknown rather than guessed; their totals show "—".
* **Coaching staff** (`Coaches.gd`, `data/coaches_2026.csv`) — six jobs at
  every club: senior coach, senior assistant, midfield & ruck, forwards,
  defence, development. At your club the senior coach is you; the other
  five are NPCs. Each coach is one record in `GameState.coaches[cid]` (cid,
  real/generic name, former_player_id, skills {teach, tactics, manage} 55-92,
  spec MID/RUCK/FWD/DEF/DEV or "" for the whole game, status club / free /
  away / out, club, job, free_from, stints, former_sc, note, origin, played).
  A club's staff is read from the records (club + job), never stored beside
  them, and records never carry the id + attr + role that CareerSave takes
  for a player. Skills show only as grades (Elite 86+, Strong 78+, Good 68+,
  Fair) and role fit (senior coach 45% tactics / 35% man-management / 20%
  teaching; senior assistant 35/35/30; line coaches 60% teaching / 25 / 15
  and -8 outside their line; development 70% teaching / 30%
  man-management, -3 for a line specialist, -6 for a whole-game coach).
  What they do on the field is in *Coaching effects* below.
  The seed is the Round 1 2026 world, built by `tools/build_coaches.py` from
  the research in `data/research/coaches_round1_2026.csv` (research only):
  103 real coaches in jobs, 5 generated where no real person defensibly
  fills the job (senior assistant at Brisbane, Gold Coast, Melbourne and
  West Coast; defence at Geelong), 35 outside a job (former senior coaches,
  the clubs' state-league senior coaches, one ruck coach per club), and 47
  researched people left out. Assignments follow each club's 2026
  announcements: a director of coaching takes the senior assistant job when
  the titled senior assistant also runs a line (Adelaide, Port Adelaide,
  Sydney); where two coaches share a line, the one whose brief covers
  structure, transition or ball movement is the senior assistant (Carlton,
  GWS, Richmond). Your club's real senior coach becomes free when your
  career starts. Coach aliases use their own first names (never a player's)
  with the shared surnames, in a fixed order, so a seeded coach has the same
  alias in every career; a real coach is always shown under his real name
  (director, 2026-11-12: "Real Names only"), and a generated coach keeps his
  alias. The seed is the researched Round 1 2026
  world, kept as the historical source; a career (from 2027) carries it
  forward by continuity - everyone stays where the research put them, a
  stint's first year is that 2026, your club's senior coach coached 2026 and
  makes way for you in 2027 - and claims no real 2027 appointment. The
  profile claims nothing before Round 1 2026. Staff screen: hub > Staff (your six jobs,
  then any club's).
* **The coaching market** (`CoachMarket.gd`, Coaching Phase 3) — the world
  moves once a season, at its close (`GameState._coaching_offseason`), in
  this order: coaches develop (the job's main skill +0-2, another +0-1,
  slower above 80, a mild decline from 60) and the population is shifted
  back to a 70 average; reputation moves (senior coaches with results,
  assistants with service); coaches retire (from 64, certainly by 70); AI
  senior coaches are judged against the same goal the board sets you, from
  where their list ranked preseason - two failed seasons (not counting a
  first season, not within three seasons of a flag) is the sack, at most
  five a year, and an expiring 2-4 season contract is renewed after a good
  year; then every vacancy is filled, senior jobs first, so a promotion's
  vacancy is filled after it. Employed coaches move only for a promotion
  (dev < line < senior assistant < senior coach), after two seasons in a
  role, and about half take a step up when offered below senior coach; a
  former senior coach out of work can take any job. Senior coach needs a
  former senior coach, a senior assistant of two seasons, a big-name
  outsider, or an exceptional line coach (never a development coach).
  Clubs rank candidates 45% role fit, 25% reputation, 10% experience at the
  level, 10% a natural next step (more for the club's own senior
  assistant), 5% a club link and 10% seeded chance, less a penalty for a
  senior coach sacked in the last three years; a coach is not rehired by a
  club that sacked or released him within five years. An outside senior
  coach replaces the senior assistant half the time. Out-of-work coaches
  leave after four seasons (the notable - ever a senior coach, a seeded
  coach, ever at your club, or eight seasons coaching - go to
  `coach_archive`), and generated state-league coaches (32-48, new to AFL
  coaching with the same starting skills as a former player) top the market
  up - fewer as former players come through the pathways, never below 20. Expansion clubs hire all six jobs the
  offseason before their first season. Your club: at most two assistants
  poached a year (promotions only); open jobs wait in `staff_vacancies`
  with a shortlist of four on the Staff screen (Appoint, or Auto-fill with
  the AI's own pick), you can release assistants in the offseason, and
  anything still open is auto-filled when the next season starts. 50-season
  probe (synthetic results, before Phase 4): 3.3 senior coach changes a
  season, 33% of them internal, 1.4 sackings, Elite 3.9% of skills, no job
  ever unfilled, nobody moving more than twice in three years.
* **Coaching effects** (`CoachEffects.gd`, Coaching Phase 5) - three small,
  capped modifiers read straight from the coach records (nothing saved). A
  skill counts from a Good coach (70): level = (skill - 70) / 20, -0.75..1.
  **Teaching** scales a player's match XP (the one place it is paid,
  `_grant_xp`, your club and the rivals alike): 6% x his line coach's fit
  for the job (midfield & ruck for mids and rucks), 5% x the development
  coach's fit for a player 22 or under or not on the ground (2% otherwise),
  2% x the senior assistant's teaching; the total is capped at -5%..+10%, and
  the reserves keep their half rate. **Tactics** is the club's tactical brain
  (senior coach 60% / senior assistant 40%; your assistant at your club, as
  the calls are yours): a game plan's effects, costs included, are executed
  at 1 +/- 15% x level, and an AI club reading the match reacts to a margin
  of 18 - 8 x level points, counters your plan after one quarter (level 0.4+)
  or two, never if poor, and tags from half time if sharp. AI clubs now pick
  their plan each quarter in every match (they did only in the one you
  watch); with no plan in play tactics change nothing. **Man-management**
  spares part of the morale a fit player loses when left out (and a promised
  game not given): up to 40% at elite (senior assistant 60%, his line coach
  40%), nothing from a poor man-manager - it never makes anyone unhappier.
* **Former players become coaches** (`CoachPathway.gd`, Coaching Phase 4) -
  when a playing career ends (retired at the rollover, or delisted and not
  picked up in free agency) the player is captured before he leaves the
  lists: a compact `played` snapshot (games, goals, club stints, draft, listed
  position, retirement year, in-save Brownlows and Colemans) and nothing
  else - no ratings, contract, training, injuries or stat tables. One roll,
  seeded by the career and his id, decides once whether he coaches: 12%, 15%
  from 150 games, 18% from 250, a point per major award (two at most), capped
  at 30% (this game's endings are mostly long-serving veterans). If he
  does he becomes `C_P_<player id>` with his real name and exactly his
  fictional alias, spends one to three seasons in the pathways (out of sight,
  a season longer when the market is flooded) and then joins the ordinary
  market. Fame is not coaching ability: his skills come from his coach id
  (52-72, most near 62), independent of his playing career; his playing name
  lifts his starting reputation and washes out over his first nine seasons
  coaching; clubs he played for rate him a little higher (half of the 5% club
  link). Specialty is his playing line, a development specialist about one in
  five, now and then a whole-game coach from a 200-game career. Former-player
  coaches are archived with their playing career after three seasons
  coaching, a 200-game career, or 100 games for your club. The coach profile
  shows the playing career, then the coaching career. News: a notable former
  player (150+ games, or one of yours) joining the coaching ranks, and his
  first appointment ("who played 241 games for Adelaide"). 50-season probe
  at the measured career-end volume: 23% of endings go into coaching, a third
  of those are hired (almost all first as development coaches), 91% of them
  reach a line job, 44% senior assistant, 25% senior coach; former players
  hold 38% of jobs and a third of new appointments after twenty seasons;
  games played and starting skill correlate at 0.03. A real 32-season
  career (actual results, retirements and clubs) goes further: 615 careers
  ended, 23% went into coaching, and by 2058 former players held 102 of the
  119 jobs (86%), with several reaching senior coach by the usual path
  (development, line, senior assistant). Row 71 (director, T5.Q15) lowered the
  base chance from 19% to 12%: six seeded 32-season autopilot careers
  (`coach_rate_impl`, a proxy for that career that ends about twice as many
  careers) went from 86.8% of jobs in 2058 (SE 0.8) to 71.1% (SE 1.6), every
  seed 65-75%, every job still filled. That is the 2058 level, still rising
  (seed 301: 45.4% in 2050, 68.9% in 2056, 74.8% in 2058), so longer careers
  will read higher. Former players still reach senior coach (21 of 114
  senior jobs in 2058, from 33). About 16% of career endings now go into
  coaching, below the Phase 4 test band of 20-30%
  (`docs/COACH_RATE_EVIDENCE_2026-11-06.md`).
* **Team form** — each club's form (-1..1) is derived from its results this
  season (`Season.club_results`, so it is never saved separately and resets
  at every rollover): the last five, weighted 0.30 / 0.25 / 0.20 / 0.15 / 0.10
  from the most recent (`ClubLife.FORM_WEIGHTS`), win +1, loss -1, draw 0.
  Five straight wins is the cap; one loss after it is +0.40, two -0.10.
  `Season.simulate` and the interactive match set `Squad.form`, and MatchSim
  uses it in exactly two places: the clanger rate (x `1 - 0.05 f`,
  `FORM_COMPOSURE`) and the stoppage-win chance (`+0.010 (f0 - f1)`,
  `FORM_CONTEST`; the home-ground edge is 0.030). Neither draws from the RNG,
  and form 0 leaves the engine exactly as it was, so calibration (which never
  sets form) and the Python harness (which has no form) are unchanged. The
  coach report credits it as "team form". Mirror matches (2,000 each): Hot v
  Steady wins 52.5% (neutral 49.4%), Cold v Steady 46.6%, Hot v Cold 57.4%;
  the home ground alone is 60.5%. Over 32 paired seasons (16 real-list, 16
  drafted) it widened the season-wins SD by 0.19 (3.52 to 3.71) with no rise
  in premiership concentration or long streaks.
* **Backing a young player** (`Backing.gd`) — a promise of a run: the next three
  senior games (`RUN_GAMES`). It is made from the young-gun weekly card ("Back him
  for three games") or from a player's profile on Selection, offered to a player
  with fewer than ten senior games (`FEW_GAMES`) on a career on record in full, who
  is available, with a match to play and no run on already. The player is thrilled
  (+5 mood). What you promised is kept as a ledger on the player (`p["backed"]`,
  one entry for each time: year, round, games, played, state, whether it was his
  debut, and the match that ended it), which outlives the run. While a run is on,
  auto-pick names him ahead
  of better players (`Ratings.select_22`, ruck included: the same rule as the
  one-week promise a talk makes) and Selection says so in a line ("You promised
  Calder a run: game two of three."). Every game he plays counts. Left out while
  fit, the promise breaks, it costs mood once (`STING`, softened by your
  man-managers like any player left out) and the run is over. An injury or
  suspension makes it wait, judged as the week was played: it is noted at the start
  of `_after_round`, before the week's injuries and suspensions tick down, so a
  player healed by that very round is not "left out while fit". A run lapses at the
  end of the season, for every list and for free agents, so it never carries to
  another club. It touches no match rule: MatchSim never reads it, and AI clubs
  never have one.
* **What a player did first for you** (`Firsts.gd`) — the payoff of a debut and a
  first goal, kept on the player (`p["firsts"]`: the debut and the first goal,
  each with its year and the match's label, written once after your match). Only
  for a career on record in full, so "first" is a fact; only your own players in
  your own matches. The first goal is the league news' rule
  (`GameState.career_goals_before`: no goals before the match), so the feed, the
  record and the news cannot disagree. Three places say it, each only when the
  facts do: the live feed ("First AFL goal for Calder.", from
  `GameState.first_goal_candidates` through `MatchNotes.story_feed_line`), full
  time (`Firsts.match_lines`, in the order a debut on your promise, a finished run,
  any debut, a first goal; three at most) and the player sheet's "With us" line
  ("Debuted in Round 7, 2028, on your say-so. First goal in Round 9, 2028."). "On
  your say-so" is a debut that came on a run you promised (`Backing.debuted_on_run`).
  It touches no match rule: MatchSim never reads it.
* **Expansion** — clubs carry an `enter` year in `data/clubs.csv`; every
  fixture, ladder, draft, selection and finals path iterates
  `GameDB.active_clubs(year)` rather than the all-time club list, so a new club
  (Tasmania 2028, Canberra 2030) is inactive before its year and fully active
  from it. Its debut list is generated at the rollover into its first season
  (`Prospects.generate_expansion_list`, a list aged across the full range,
  not just a rookie class), and from then on it ages, drafts and trains like
  any other.
* **List management** — the Best 23 screen draws the selected 18 on an oval in
  match-day shape (full back through full forward) with the five interchange
  players in a bay underneath. Tap a guernsey for the rating.
* **Training** — every week, every player on every list earns XP and his
  plan spends it straight away on attribute points (`GameState._grant_xp`,
  `GameState.apply_train_plans`; rival clubs through
  `GameState._train_rivals`, by the same rules). Difficulty never changes how
  players develop.
  - *How much.* A week is two-thirds match XP and one-third training XP
    (`Growth.MATCH_SHARE`, `Growth.TRAIN_SHARE`). It is sized so a player who
    plays every ordinary senior game climbs from a draft rating of 71 to his
    potential on a set pace: POT 74 in 65 games, 78 in 100, 82 in 125, 85 in
    140, 89 and up in 150 (`Growth.PACE`, `Growth.points_per_game`); XP is
    priced in OVR points (`Growth.xp_per_point`), so the pace holds for every
    position. How good his game was scales the match share: squad 4 +
    selected 6 + on the ground 3 + performance up to 24 (`GameState._xp_amount`),
    against an ordinary game of 37 (`Growth.ORDINARY_GAME_XP`, which 81% of
    games reach in a seeded season audit).
  - *Who.* A fit player left out of the 22 plays in the reserves in the
    background: half a senior game's match XP (`Growth.VFL_SHARE`, 0.5) plus
    his training. There is no reserves fixture or selection; Training shows
    a reserves game line and rating for display only (`ReservesForm`), and
    nothing else moves. An injured or rested player earns nothing; a
    suspended one still trains.
  - *His club.* The XP is multiplied by his coaches (`CoachEffects.xp_mult`),
    the fitness plan (`Conditioning.xp_mult`), a Father Figure for the
    young, the club's culture, and, for your young players only, your
    development department (`GameState._club_mult`).
  - *Spending.* Match XP always goes into what his position's OVR is read
    with (`Rating.shares`); training XP goes into his plan, or all of it into
    his stat focus if he has one (`GameState.apply_plan_to`,
    `GameState._spend_banks`). Each point goes to the best weight per XP, so
    spending spreads as the cheap attributes climb. A point costs more the
    higher the attribute: (8 + 0.40 × the attribute) × his experience (0.70 +
    games ÷ 40, within 0.70-1.20) × `TRAIN_COST_SCALE` (1.25), at least 10
    (`Growth.cost`); the scale only sets the size of an XP point, the pace
    sets how fast he grows. Gains stop once his OVR reaches his POT
    (`GameState._buy`); the rest stays banked.
  - *Age.* Apart from XP, every attribute but Discipline and Work Rate moves
    a little each round along his age curve (`Growth.age_round`, from
    `data/age_curves.csv`; Speed and Strength on `Growth.SPEED_CURVE` and
    `STRENGTH_CURVE`); a rise waits while his OVR is at his POT.
  **Plans** (`GameState.TRAIN_PLANS`) are kinds of footballer, not stat
  recipes:
  - *By position* (default; rival clubs use it too) trains what his OVR is
    read with at his AFL position (`Rating.WEIGHTS`).
  - Archetypes, offered only to players of that role (or second role), with
    the weights each spends on: Inside midfielder (contested ball 3,
    handballing 1), Wing (work rate 3, kicking 2, vision 1), Key defender
    (reading the play 3, pressure 2), Small defender (work rate 3, reading the
    play 2), Key forward (contested marking 3, forward craft 3, goalkicking 1),
    Small forward (forward craft 3, goalkicking 2, work rate 1, vision 1 -
    never contested marking, so he stays small enough to crumb), Ruck (ruck 3,
    contested ball 1). A dual-role player gets both roles' archetypes; his By
    position plan trains his first role and the picker says which ("By
    position (ruck)", `TrainingScene._plan_picker`).
  - *Learn to play* a position: `PROJECT_WEEKS` (8) weeks in which both his
    XP banks split a quarter each to the top two attributes of his own job
    and the new one (`GameState._learn_split`); he can be picked there if his
    rating there ends within `PROJECT_PASS` (1) of his own. A second position
    takes POT 78, a third POT 91 (`PROJECT_POT`).
  - *Manual* (hand-spending XP) was cut 2026-11-03: old saves on Manual load
    on the plan closest to how the player is built (`GameState._closest_plan`;
    an archetype must beat By position by 3 points).
  **Stat focus** (row 97, director 2026-11-06: "one stat focus per player
  per season, drills do the rest"): one attribute his role uses
  (`GameState.focus_options`), locked for the season, takes all his training
  XP; his match XP still goes into his position. An old save's single-stat
  plan becomes his stat focus (`GameState._migrate_focus`).
  Every plan and focus attribute must do something for the role: a weight
  at a position of his line (`Rating.line_weighs`), a trait the role can
  earn, Durability or Work Rate (`GameState.stat_useful_for_role`; checked
  in `tests/test_training.gd`). The old Star power plan is gone (saves fall
  back to By position), as is the club-wide plan picker (a club plan could
  train forwards' skills into defenders; `set_default_plan` is always By
  position).
  The Training list's cards show each player's OVR (marked when it rose
  last game) and a status line: an injury, else where he was last week
  (Bench, Reserves, Omitted) with his development state or his plan
  (`TrainingScene._card_status`). The development state is "Developing" (3
  or more under his POT), "Near his potential", "At his potential", "Beyond
  his potential" or "Rehab year" (`GameState.development_state`). The player
  view leads with his OVR and development state, then his development focus
  and what it means on the field, then his stat focus; the potential and
  every attribute sit behind one Stats button
  (`TrainingScene` player detail). After a game the results say what training changed
  (OVR rises, traits gained or pushed out by the five-trait cap, potential
  reached), not how many points were bought.
* **National draft (end of season)** — `GameState.begin_intake_draft()`.
  Father-son/NGA prospects (`tied_club` in the CSV) land at their clubs first;
  the open pool is then drafted over `ceil(pool/18)` snake rounds (max 4) in
  **reversed-ladder order**, worst club first, and the draft simply ends when
  the pool runs dry — the last clubs' spare turns never happen, mirroring the
  real draft's final partial rounds. It is the same `Draft` object in
  `intake_mode`: the salary cap is a formality (rookie contracts), the ruck
  rule counts the whole kept list (a club with no ruck uses its last open place
  on one), and a club at the 44-man cap has its
  turn skipped rather than stalling the board. Rival AI picks between your
  turns exactly like the career draft, and the shared DraftScene shows
  projected OVR tooltips and scouting notes (the pool filters were cut
  2026-11-03: position, sort and search remain).
* **Inspecting a player before a pick** — on both draft boards, tapping a
  player (or a pick in the history) opens his details; only the Draft / Sign
  button at the foot of them, or the row's own draft button, picks him.
  The details are read-only (`DraftScene._open_player`, words from
  `scripts/sim/PlayerProfile.gd`): OVR (projected for prospects) and POT,
  exact for your own picks and otherwise your scouts' range
  (`Draft.user_view`), with his development state; his type (`Roles.label`:
  Tagger, Wing or Inside midfielder for a midfielder, otherwise the Training
  archetype his attributes fit best, `PlayerProfile.player_type`); his top
  three attributes, whatever their level, with their ratings (a draft
  prospect's graded Elite / Strong / Good against players of his role in
  the loaded league instead, `PlayerSheet.top_attributes_block`); a "Needs
  work" line when he is in the bottom quarter of his role at an
  attribute carrying a fifth or more of his OVR (`PlayerProfile.weakness`);
  his traits explained; and a few per-game numbers from his real season (or
  his U18 / state-league season, ranking, pathway and scouting note for a
  prospect, `PlayerProfile.production`). Everything below the OVR read is as
  your scouts see him (`Draft.scouted_copy`). His price rides on the Draft
  button. The full ratings sit behind a button, except for a National Draft
  prospect. `Draft.pick_block_reason` says why a player
  cannot be picked (taken, not your turn, cap, ruck rule, list full).
  Back closes the details before leaving the draft.
* **Rollover** — `finish_intake_draft()` merges each club's intakes into its
  list (rookie jumper numbers assigned from 41 up; a club great's old number goes to a kid, `GreatNumbers.gd`), ages every player by a
  year, runs the summer (`Growth.summer`: a rehab year's bounce, and once
  his rolled career length is up he loses the season's gains and falls 1.44, 2.16,
  1.44, 2.16 a season) and the breakouts (`Growth.breakouts`: about half a player a
  club, rated 71-82, OVR +5 to +8 kept even past his potential, the points on his three
  most weighted attributes), retires
  players (`Prospects.should_retire`, at most `MAX_RETIRE_PER_CLUB` (8) a
  club; never one under 22 for his rating), adds the next year's generated
  intake class (`Prospects.generate_class`), and builds a fresh 24-round
  season. `GameDB.reload()` on career reset restores the pristine starting data
  because mid-career mutations are in place. Undrafted prospects carry into
  next year's pool and age out at 22.

---

## 5. Platform

Godot 4.7, `mobile` renderer, `canvas_items` stretch with `expand` aspect and
portrait orientation (`window/handheld/orientation=1`; `ScreenLayout` sets
`DisplayServer.SCREEN_PORTRAIT`; no landscape on phones, director 2026-11-05).
`ScreenLayout` updates the logical viewport from the actual window size and
pixel density on resize; it never scales a desktop-width canvas down to a
portrait phone. The hub is one scrolling page led by this week - the
opponent, at most three facts about them (Matchup: their lines ranked against
the league, their danger man, a key player missing, a run of results), your
own injured stars, any week event, then Pick the side / Play match - with your
season, the news and the full ladder below at natural height. After a round
the results say where you now sit and who is next.
The draft, hub, ladder, list, match and season review apply OS
safe-area insets. Touch/mouse emulation works both ways. Phone layouts stack
cards and drop ladder columns rather than forcing a desktop min-width. Scores
and club names use non-wrapping labels, so a tight row cannot collapse into a
column of single letters. Match overlays are added to the tree before their
anchors are set, and the dialog is capped to the viewport and scrolled, so the
full-time card covers the speed controls. Skip to full time rolls any quarters
that have not been simulated, using the last coach-box plan, then drains the
event log. Rotating the match reflows the oval and the feed without rebuilding
the pitch.

The draft workspace uses portrait tabs or side-by-side panels at ≥760 UI units
when wider than tall. Below 680 UI units high, it compacts its header and scrolls
filters inside the panels, so expanded controls cannot push the footer off
screen. A breakpoint rebuild only replaces view nodes: picks, history, filters,
search text/caret, active tabs and scroll offsets are retained. Player/log rows
are paginated in batches of 60, with access to the entire pool and history.
The pool's position row does two jobs: a compact All, then one card per
position with your count and what you still need; tapping a card filters the
pool (again, or All, shows everyone). There is no second position row above it.
The main actions, tabs and position counters have ≥44 UI-unit touch targets.

The shared kit's colours, type and sizes are the tokens in
[VISUAL_STYLE_GUIDE.md](VISUAL_STYLE_GUIDE.md) §2 (UiKit.gd owns them; dark is
the only appearance since 2026-11-26). Keyboard focus remains
visible and labels distinguish needs from covered positions without relying
on colour alone.

UI is built **programmatically in GDScript** rather than in `.tscn` files. It
keeps the checked-in scene count tiny, avoids fragile hand-edited scene text,
and makes responsive layout straightforward.

---

## 6. Repository layout

The main files only; the full map of the tree is
[docs/architecture/file-tree.md](architecture/file-tree.md).

```
project.godot          Godot 4.7 project (PC + mobile), seven autoloads (WebPacks, ScreenLayout, GameDB, GameState, MusicManager, ScreenTransition, Router)
data/
  players_2026.csv     real 2026 player season stats - 669 players, 18 clubs
  draftees_2026.csv    the 2026 national-draft class - 77 projected prospects
  clubs.csv            clubs, guernsey colours, home grounds
  *.csv.import         pins Godot's csv importer to "Keep File"
scripts/
  core/
    GameDB.gd          autoload; loads both CSVs and the attributes (attributes_2026.csv), indexes by club
    Router.gd          autoload; scene stack with go / back / replace
    ScreenLayout.gd    autoload; logical viewport density and safe-area insets
  sim/
    Rating.gd          positional OVR read from the 18 attributes (docs/RATING_REBUILD.md)
    Ratings.gd         match tunables (T), squad selection, salary curve
    Squad.gd           44-player list -> best 18 + bench -> team strengths
    MatchSim.gd        the match engine, plus the event log the oval replays
    CoachReport.gd     half-time assistant report (form + opposition gameplans)
    Matchup.gd         this week's opponent in 2-3 football facts, from the engine's sides
    Season.gd          24-round fixture, ladder, finals bracket
    Draft.gd           salary cap, board filters, the 17 AI lists, intake mode
    Prospects.gd       rank projections, season ageing, generated intake classes
  state/
    GameState.gd       autoload; the season you are playing
  ui/
    UiKit.gd           shared widgets and layout helpers
    PitchView.gd       the animated oval (pure _draw(), no textures) + camera
    match/MatchDirector.gd  reads the event log into visual beats (docs/MATCH_VIEW.md)
    match/MatchMotion.gd    player steering: acceleration, braking, reaction delay
    Main.gd            menu
    DraftScene.gd      club selection + draft board
    HubScene.gd        the week: opponent + facts, your side's news, the match; then ladder
    MatchScene.gd      scoreboard, oval, match feed, quarter breaks, full time, Match stats (PlayerStatsTable)
    FinalsBracket.gd   the finals series, shown in the hub
    ListScene.gd       your list, best 23, attributes, real season numbers
    SeasonReviewScene.gd  the flag, your record, final ladder, awards, club achievements
scenes/                thin .tscn wrappers - a root Control + its script
tools/
  sim_harness.py       the older ratings model (tools/build_history.py); match half stale (run the calibration suite instead)
  intake_harness.py    draft-class CSV checks (data/draftees_2026.csv)
  scrape_afltables.py  re-harvests the dataset, with the <6-game 2025 fallback
  validate_data.py     checks 220 club x column aggregates vs published totals
  visual/capture_match.gd  renders match-view frames and movement trails (review)
```

## 7. Status

| Area | State |
|---|---|
| Real 2026 dataset | Done — 669 players, all 18 clubs, 220/220 aggregate checks pass |
| Ratings model | Rebuilt 2026-11 (docs/RATING_REBUILD.md; calibration and balance left, TODO row 200) |
| Match engine | Done — disposals on the 2026 total; behinds and rebound 50s a little low |
| Godot port of engine | Done — `scripts/sim/` is the engine; the Python harness's match half is stale since 2026-10-08 |
| Draft / season / ladder / finals | Done — `Draft.gd`, `Season.gd`, `GameState.gd` |
| 2026 draft class + end-of-season intake | Done — `data/draftees_2026.csv`, `Prospects.gd`, `Draft` intake mode, career rollover |
| Animated oval + UI | Done — every screen builds its tree in code (20 thin `.tscn` wrappers in `scenes/`) |

### Note on testing

The draft UI and model were exercised in Godot 4.7.2's actual web renderer, not
an HTML recreation. Regression scripts under `tests/` check every logged
selection, snake order, ownership, cap/list invariants, position needs, all four
draft tabs and rotation across ten viewports. Browser touch tests additionally
cover signing, filters, resume and the season handoff. Native mobile software
keyboards and notches still require device checks; see
`tests/README.md`.
