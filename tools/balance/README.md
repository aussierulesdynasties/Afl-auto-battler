# Local balance harness

Answers "is the match engine inside real AFL numbers, and did my change move it?"
in a minute or two on this PC, without CI.

```bash
GODOT=<godot console exe> tools/balance.sh match 1000                                    # one arm
GODOT=<godot console exe> tools/balance.sh match 1000 --a-root ../main-checkout --b ""   # main vs this branch
GODOT=<godot console exe> tools/balance.sh match 1000 --a "--weather perfect" --b "--weather wet"
```

- **Workers.** `balance_worker.gd` (+ `balance_body.gd`) plays a seed slice headless and writes one JSON
  line per match. The script splits N over `JOBS` parallel Godot processes (default cores - 2), each with
  its own `APPDATA`.
- **Pairing.** Seed i is always the same two real 2026 lists (every pairing of 18 clubs comes round, home
  side alternating) on match seed 500000 + i, so arm A and arm B play identical matches and the delta's
  standard error is small. A change is real when |B - A| > 2 se (the `sig` column).
- **Arm args.** `--weather perfect|wet|windy|hot`,
  `--tune KEY=V,...` (sets `MatchSim.tune`, read by `_tv`: size a constant before you fix it).
- **Team familiarity** (`--arrivals`, row 125): real lists carry nobody new, so a plain run never exercises
  `TeamFamiliarity`. `--arrivals N` has one side, in turn (`i % 2`), carry N new-club men, chosen by seed so both
  arms mark the same men, at each of Rounds 1-6 in turn (familiarity 70, 75 .. 95); `--arrivals N@R` holds it at
  round R; `--arrivals league` gives both sides the arrivals careers measure (`LEAGUE_NEW_CLUB`, `LEAGUE_DRAFTEES`,
  from `tools/audit/familiarity_impl.gd`). The isolated team cost is
  `--a "--arrivals 4 --tune fam_team=0" --b "--arrivals 4"`: same men, same own cuts, with and without the team-wide
  one; the report's Team familiarity section gives the carrying side's margin, B-A per round and overall
  (`fam_own=0` takes the men's own cuts off too). Use a multiple of 306; 3,672 matches gives a standard error near 0.75.
- **Plan fluency** (`--plan-know F`, row 126): both sides know every plan but Balanced at fluency F (0 low, 1 medium,
  2 high, 1.5 half way), as a career's record gives them; a plain run knows every plan fully, so it never moves with
  fluency. Plans only come into it with `--setup league|coached`: `--a "--setup league --plan-know 1" --b "--setup league --plan-know 1.5"`.
- **Generated lists** (`--lists generated`, row 104): every club's list is generated players instead of the
  real ones, to screen a change to generation in matches (`--a-root <main checkout> --a "--lists generated"
  --b "--lists generated"`). Classes 2027 on are generated on the game's data, grown five seasons, and each real
  player's place goes to the next generated player of his position, re-rated to his OVR (the in-career
  re-anchor). Every worker builds the same league; ~10 s more per worker.
- **Match setup** (`--setup league|coached`, fatigue parity, T3.F-defects): `league` plays both sides
  as a career's background match (rival coaches pick their plans, Steady-plan rotations each quarter);
  `coached` makes side `i % 2` your club in a coached match you skip through (assistant calls, every
  moment on its default answer, rotations set before each quarter as MatchScene sets them). Pair them
  (`--a "--setup league" --b "--setup coached"`) to see whether your side is treated as an AI club is.
  The report's Legs section gives each side's mean energy on the ground and how many are under 40 at
  each siren, interchanges and exertion: home against away, coached against rival, and for a paired run
  the coached side and its rival each against the same side on the same seed in A. Use a multiple of
  306 matches (`918`) so every club is home and away equally often.
- **A coach's tag** (`--tag none|first|median|last|tagger`, row 120): a match plays no tag unless an arm asks.
  Side `i % 2` tags the rival's biggest midfielder from the first bounce with that man on `MatchSim.tag_order`
  (`first` the tightest hold, `last` the loosest; `tagger` only if he is a Tagger; `none` follows the same man
  with no tag). `--a "--tag none" --b "--tag last"` is what the loosest tag does against none; the report's Tags
  section gives what each midfielder's tag leaves his man, the tagged man's and tagger's lines and the margin.
- **Play-through calls** (`--through mid|fwd|def|all`, director bug 2026-11-12): side `i % 2` plays through its
  highest-rated man in that call's line from the first bounce (`all`: all three calls), its plan unchanged; the match
  line carries each man's disposals and goals under `through`. A plain match makes no play-through call (rival clubs
  never pick one), so a change to how the calls play needs this flag in both arms to show anything. For main against
  a branch that adds the flag, copy `balance_body.gd` into the main checkout first, so both arms make the same calls.
- **Main against the branch** (every A/B of a change): `--a-root <checkout of origin/main> --b ""` plays
  arm A from that other checkout and arm B from this one, on the same seeds. There are no feature switches:
  a change is in the game once merged, so the only A/B is main against the branch. Each worker log starts with
  `project: <path>`, so `head -1 <run>/a_0.log` proves which checkout arm A played.
- **Team shape** (`tools/balance.sh shape N`, row 201, docs/3D_VIEW_PLAN.md step 1): the same seeded matches,
  each also played through the match view (`MatchDirector`, headless, as the match screen and the 3D oval play it)
  by `shape_probe.gd`, which measures where the 36 men stand without steering anyone. Snapshots at each centre
  bounce, ball-up and throw-in (the umpire's bounce or throw), kick-in and set shot (the kick); open play every
  0.5 s of presentation time, filed per side by possession and where the ball is in that side's frame (its
  defensive 50, its half, their half, its forward 50). Per side: length and width (extremes and 10th-90th
  percentile), convex-hull area, spread, the team centre against the ball, men behind the ball, men of each side
  within 10 and 20 m of the ball, mean distance to the nearest opponent, men with nobody within 5 m, the ball
  carrier's nearest opponent; every general-play kick's length, ground made, move across and whether it switches
  play. `shape_report.py` marks each against `afl_shape_rates.json` (each entry names its published source; IN
  within 10% of the range's ends, the director's pass mark of rule 2.86; NEAR within 20%; OUT) and, for a paired run, gives the called side's change
  B-A with its se. Each ground is marked on its own, never pooled (director: "Stretch to each ground"): the file holds
  the papers' own values and the paper ground's size (`marvel`, 159.5 x 128.8 m); a length reference is the paper's
  value x the match ground's real length (`data/grounds.json`) / 159.5, a width x its real width / 128.8, an area by
  both, and a count of men is never stretched. The report's header lists each ground with its stretch and gives each
  its own section; a ground with no published size is marked as the fallback oval (170.0 x 134.8 m, the length goal
  line to goal line). Kicks and the paired B-A are over every ground together. Calls: `--side-plan P` (side `i % 2` plays plan P), `--burst none|stack|flood|push|surge|hold`
  (side `i % 2` holds that call all match and makes no call of its own; `none` is the baseline), `--tag none|first`
  (the tag, with the tagger's distance to his man), `--switch none|on` (side `i % 2` puts its best defender on
  the rival's best forward; the report gives that pair's distance, share within 5 m and the defender's distance to
  goal). Open play also files a loose ball (nobody has it) as `con_<zone>`, the papers' "contest" phase.
  `tools/balance.sh shape 306 --a "--burst none" --b "--burst flood"`. Many calls against one baseline: run each
  arm alone (on GitHub, `run_on_github.yml` `what=shape`, one runner per arm), then
  `python tools/balance/shape_report.py --a-run <base run> --run <call run> --a=base --b=flood`.
- **Report.** `balance_report.py` prints a markdown page (also saved to `<run>/report.md`): each stat per
  team-match against `afl_team_rates.json` (IN = inside the 18 clubs' lowest..highest, NEAR = within
  mean +-2 sd, OUT), plus margins, 60+/100+ blowouts, home win share against docs/LEAGUE_BALANCE.md.
  A Shots section gives set shots and general-play shots a team, the set-shot share against the real
  55%, and goals per set shot by distance (0-10 ... 50+ m) against Champion Data 2021-25
  (docs/research/SET_SHOT_EVIDENCE.md), from `MatchSim.shot_log`; the pocket set shot has its own row
  against the wide-angle cells, and the set-shot share is also given over scoring shots, because the
  sim logs a general-play shot only when it scores.
  A "Change B against A" table gives B/A-1 with its se for the contest stats (tackles, clangers,
  ground-ball gets, contested possessions, one-percenters, marks, stoppages counted from ball-up and
  throw-in events) and accuracy in points. When B plays a weather and A a perfect day
  (`--a "--weather perfect" --b "--weather wet|windy|hot"`, rows 120 and 61; A must be the perfect day,
  as the real changes are against one) the table widens to every stat the reference holds (marks inside
  50 and rebound 50s among them), with the real change for that condition, its se and an IN/NEAR/OUT
  mark (IN: within 2 combined se of the real change; NEAR: within 4), plus rows for accuracy (overall,
  set shots and general play), the last quarter's share of the scoring and the breeze (how far the
  margin swings each quarter to the end kicking with it, from the quarter margins' extra spread
  against A). Real: `afl_weather_rates.json`
  (AFL Tables 2016-19 and 2021-25 with Open-Meteo's hourly weather at the ground in the match window;
  built by `build_weather_rates.py`, which first checks its method against ABC's 2022-25 wet table;
  `--offline` rebuilds from its cache, `--explore` prints that check at several rain cut-offs).
  How often each condition comes up is fitted to the same file's `share_of_outdoor`:
  `weather_fixture.gd` dumps where and when the game plays 20 seasons of matches, and
  `weather_cutoffs.py` fits `Weather.gd`'s WET_K, WIND_CUT and HOT_CUT to those shares.
  It also prints intercepts a game per player by his listed position (DEF, MID, FWD, RUCK; the
  definition of tools/audit/intercept_impl.gd) against Champion Data 2025, with B-A and se when paired.
  It also prints key forward v key defender contests per duel per match (row 94), from each match's
  `duels` rows ([contests, marks, most v one defender, MatchNotes.duel_verdict]): mean, median, share on
  6+ contests, share with a full-time line (4+), forward marks and the beat / even / held split, and
  for a paired run contests per duel B-A with its se.
  It also prints spoils a team a game by zone, from the spoiling side's end (T2.29, TODO row 11):
  defensive 50 (split into forward-50 entries and goal-square packs, and general play), between the
  arcs, and its own forward 50, from `MatchSim.spoil_log` (bookkeeping, no dice), plus spoils a game per
  player by listed position. Real: `afl_spoil_zones.json` (Champion Data 2026 via Wheelo, built by
  `build_spoil_zones.py`); the total and the by-position rates are measured, the zone split is an
  estimate, because Champion Data does not publish where a spoil happens.
  A Rucks section (T2.31) sets team hit-outs, hit-outs to advantage and the number-one ruck's hit-outs,
  to-advantage rate, share of his side's hit-outs and hit-outs per ruck contest against Champion Data
  2025 and 2026 (`afl_ruck_rates.json`, built by `build_ruck_rates.py` from docs/research/wheelo/);
  the club spread (each club's average over the run against the real 18 clubs' lowest..highest, sd and
  the correlation with its real figure); and the per-match duel spread (team hit-out margin 10+/20+/30+,
  number-one rucks 10+/20+ apart, one side winning 60/65/70%+ of the hit-outs), which has no real
  per-match reference yet. Each team line carries `club` and `ruck1` [hit-outs, to advantage,
  ruck contests, ruck rating] for this.
  A "Tackles and pressure acts per player" section gives each listed line's max, p99, p90 and median
  tackles and pressure acts a game, over 22-game blocks of the run (12+ games). Block k of every man
  makes season k, so a sim season holds about as many men as a real one (about 410 against 420) and
  each figure is the mean over those seasons; the real range is every player with 12+ games, 2021-26
  for all players and 2025-26 by line. The mark is the strict one (IN, NEAR within mean +-2 sd,
  OUT). Then each side's top tackler a match and tackles per player-game against every 2023-25
  match line. Each team line carries `tp` (per player id [tackles, pressure acts, line]) for
  this.
- **Pressure.** A "Pressure a team a game" section sets pressure acts and tackles a team a game, the share of
  pressure acts in the presser's defensive half, tackles per pressure act and the share of tackles inside his
  forward 50 against Champion Data 2025-26 (36 club-seasons; `afl_pressure_rates.json`, built by
  `build_pressure_rates.py` from docs/research/wheelo). The sim counts where each act happened in
  `MatchSim._press_where` (bookkeeping, no dice: team keys `pressure_acts_dhalf`, `tackles_i50`). The sim's
  pressure acts are tackles, rushed disposals and smothers; Champion Data's also hold chases and corrals.
- **Brownlow and tackle reference.** `afl_brownlow.json`, built by `build_brownlow_rates.py`
  (`--offline` to use only the cached pages in data/cache): every season 2015-26 from AFL Tables
  (winner, 2nd, 5th, 10th, men polled, polled 10+ and 20+, the ruck share, 7+ hit-outs a game being a
  ruck; 2020's short season is kept but left out of the pooled ranges), vote and coaches'-vote shares
  by line and pressure acts from Champion Data 2025-26 via docs/research/wheelo (`role_share` by
  Champion Data position, `role_share_listed` by the game's own listing in
  data/players_enriched_2026.csv, which the Brownlow audit uses), and from every 2023-25 match page
  the per-match tackle spread, the winning side's share of the votes and `matches.vote_fit`: a
  Plackett-Luce fit of every umpires' 3-2-1 on disposals, goals, marks, inside 50s, tackles,
  hit-outs, clearances and one-percenters (clangers fit slightly positive and are left out; pressure
  acts have no match record). `with_result` adds the result: those are the game's Brownlow weights
  (Awards.UMPIRE_WEIGHTS and UMPIRE_WIN; every other award stays on CoachReport.influence). `wide`
  adds more stats (reference only), and `replay` re-votes the real matches by the fit (top three
  each match) to show the fit gives real tallies from real stat lines.
- **Rival reads.** `dynasty_run.gd --reads` records, as each off-season of a seeded career opens, how
  often the reads the coach is shown on other clubs hold (`rival_reads.gd`: the POT range on another
  club's player or a free agent, for every club as the reader at every Recruiting level; and the
  free-agency gate's "the best other" figure before and after rivals answer). It reads the career and
  changes nothing in it. `python tools/balance/rival_reads_report.py reads_*.json` adds the careers up.
  Six careers of seven seasons (`--policy board --seasons 7 --manage list`) take about ten minutes.
- **OVR weights** (`tools/balance/weights.sh 1000`, docs/RATING_REBUILD.md §3 Phase 4): one unbumped run, then for
  each AFL position and each of the 18 attributes a run where side `i % 2` has every player at that position +10
  on that attribute (`--bump APOS:KEY:N`, "_" for a space: `Key_Defender`, `Gen._Forward`), on the same seeds.
  `weights_report.py` gives each pair's paired margin and standard error and the measured weight: the margin's share
  of the position's real gains (more than 2 se above 0), out of 100. 127 single-arm runs, about 45 s each on 14
  workers; a stopped run carries on with the same `OUT`. `BUMP=` sets the size.
- **Year mode** (`tools/balance.sh year 1000 --years "1990 2000 2010 2020 2026"`, legacy row 142 L5): one arm
  per season, each played with `--year Y` (the match takes that season's era row, `EraFootball`, and its rules,
  `EraRules.year`: the substitute, the last-disposal free); every stat is
  marked against that season's real rates (`afl_year_rates.json`, built from `data/legacy/*/season_stats.csv` by
  `build_year_rates.py`; 2026 is copied from `afl_team_rates.json`). `year_report.py` writes
  `<run>/year_report.md`, with a shift-against-2026 table when 2026 is in the list. Lists stay the real 2026 ones:
  each season's players are rated against their own season, so the era's level of play is the row alone. A plain
  `match` run takes `--year Y` too, and its report then reads that season's references. Stats AFL Tables did not
  keep that season (inside 50s, clearances, rebounds, contested marks before 1998-99) show `-`.
- **Era fit** (`fit_era.py`): era rows are fitted, not set by hand. One paired step run per rate
  (`--b "--tune KEY=V"`, V = today's value times F; `free_rate` is a multiplier, so V = F) saved as
  `<steps>/<KEY>@<F>.txt` gives the matrix of how each rate moves each stat; each season solves for the shift
  against 2026 (bounded ridge least squares), and `--correct <year run>` takes a Newton step from a year-mode
  run. `--write` rewrites `data/legacy/era_football.csv`.
- **Runs** land in `.balance/<timestamp>/` (git-ignored, `.gdignore`d).

## Behaviour

Answers "do the 36 men behave like AFL players?" from position logs, before there is a brain to measure
(footballing-brain N2). No match is played, so the mode takes a folder and no match count:

```bash
GODOT=<godot console exe> tools/balance.sh behaviour --logs tests/fixtures/poslog
```

- **Position log** (`*.poslog.jsonl`, `poslog.gd`): one JSON object a line, in time order. A header (`poslog`, `hz` 10,
  `kind`, `label`, `seed`, `source`, `ground`, `field` [length, width], `goal_x`, `attack`, 36 `players`), then a
  frame every 0.1 s (`t`, `q`, `p` the 36 men's x and y, `b` the ball, `bs` held, flight, loose or dead, `h` the
  holder, `poss` the side with the ball) and events (gather, kick, handball, mark, free, hitout, bounce, throwup,
  clearance, tackle, spoil, intercept, turnover, goal, behind, inside50, rebound50, interchange, setup, end), each
  written after the frame of its moment. `field` is the ground's real size from `data/grounds.json`, never a 3D
  model's field; a log with no known ground has `ground` "" and is marked on the fallback oval. `poslog.gd` reads,
  writes and checks a log, and refuses a bad one with the fault named (35 players, a 0.2 s step, a missing header
  field, a row out of time order, a named ground missing from `data/grounds.json` or whose `field` is not its size
  there).
- **Scoring is done in Godot.** `behaviour_score.gd` scores every log in the folder, in name order, through
  `behaviour_probe.gd` (`measure(log)`, totals only; the same log always gives the same totals). A refused log is
  named on a `REFUSED` line and fails the run; the others are still reported.
- **Marking and stretching are done in Python.** `behaviour_report.py` prints a markdown page (also saved to
  `<run>/behaviour_report.md`), each ground on its own, with the pass mark of the Team shape report
  (`shape_report.mark`: IN within 10%, NEAR within 20%, edges inclusive, `-` not marked):
  - **Time on the ball, pressure and marked kicks**, against `afl_behaviour_rates.json`: the share of all disposals
    in each band from the man's take to his kick or handball (0-1, 1-2, 2-3, over 3 s; general play after a gather,
    and after a mark or free), general play within 2 s, the opponents within 3 m of the carrier at the disposal
    (none, 1, 2, 3, more than 3), and the length of marked kicks (a kick by a man who marked the ball that a teammate
    marks, kicker to receiver).
  - **On the move** is printed and never marked: the paper coded it by eye and gives no speed, so the report gives
    the carrier's speed at disposal as a mean, sd and spread beside the real 89.39%.
  - **Team shape.** Men in the ball's zone is the main score; length and width are labelled a rough check (one
    match, on one ground). Both come from `shape_probe.side_shape`, the same geometry the Team shape run uses (both
    find the ball's zone by the ground's own 50 m line, 50 m in from its goal line), and are marked against
    `afl_shape_rates.json` stretched to the log's ground (a count of men never). The centre bounce's men-in-zone
    count is reported, not marked.
  - **Top speed** of each of the 36 players (his fastest 0.1 s step; the step across a `setup` is skipped), with the
    published quarter's average peak speed beside it as a check, not marked.
  - **Section D**: the game's counts from the log's events beside a real team's game, not marked: a log is a passage
    of play until the brain plays whole matches (N4).
- **References.** Every value in `afl_behaviour_rates.json` names its source (`src`, a key of `sources`); a value no
  source gives is null with the gap named, and `not_found` lists what the sources do not say.
- **Fixtures and tests.** `tests/fixtures/poslog/` holds three short scripted passages (MCG, Marvel Stadium, no
  ground), written by `python3 -I tests/fixtures/poslog/make_fixtures.py`; they prove the harness runs, and their
  marks say nothing about the game. `tools/run_tests.sh --quick behaviour_probe` tests the log and the scorer;
  `python3 -I tools/balance/test_behaviour_report.py` tests the report (the Tests lint job runs it).

## When to use it
Any balance-gated TODO row, any change to MatchSim rates or constants, and any feature that touches play:
run main vs the branch before opening the PR and paste the report table into the PR body.
Use `tools/audit/` for deeper single-question audits (season, draft, dynasty); this harness is the quick
match-level screen.

## Improving it
Extend it rather than writing a one-off probe: add a mode to `balance.sh` (e.g. `season`) with its own
worker body, add stats to `MAP` in the report when afl_team_rates.json gains them, and add new real
references beside the margins line with their source doc.
