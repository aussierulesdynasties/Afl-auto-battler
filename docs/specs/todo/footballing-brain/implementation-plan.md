# A footballing brain for every player implementation plan

**Spec:** footballing-brain
**Status:** Draft, waiting for owner approval

Requirements and acceptance tests are in requirements.md; the design, readiness and rulings are in overview.md (this
folder). Sources in square brackets are the codes of `docs/research/AFL_PLAYER_BEHAVIOUR_RESEARCH.md` (behaviour
research) and `docs/research/FOOTBALL_AI_METHODS_RESEARCH.md` (methods research, codes starting `M-`). `DIR-` codes are
the director's own rulings, quoted word for word in `data/brain/sources.json`.

## Summary

| Metric | Value |
|--------|-------|
| **Tickets** | 3 (N1, N2, N3; N4 waits on N3's film and has no section) |
| **Branch** | `claude/football-player-ai-spec-f2dd02` (spec); each ticket on its own branch off main |
| **Verification** | `tools/run_tests.sh --quick brain_rules`, `tools/run_tests.sh --quick behaviour_probe`, `python3 -I tools/balance/test_behaviour_report.py`, `tools/run_tests.sh --quick brain_centre`, `python3 tools/validate_data.py`, `bash tools/check_suite_seeds.sh`, `python3 -I tools/lint/lint.py` |

Every Godot command runs from the worktree root in Git Bash with its own user folder, for example
`APPDATA="D:/Temp/claude/s/<session>/scratchpad/appdata-n1" GODOT=<Godot 4.7.2 console exe> SUITE_TIMEOUT=900
tools/run_tests.sh --quick brain_rules`. A Godot run over 5 minutes or in the background needs `GO="<the director's
exact words>"` (CLAUDE.md).

---

## Completion Status

| Ticket | Status | Completed Date | Notes |
|--------|--------|----------------|-------|
| N1 | Done | 2026-12-09 | GREEN: `tools/run_tests.sh --quick brain_rules` exit 0, "Brain rules tests: 12 of 12 functions, 391 checks, 0 failures", no SCRIPT ERROR; `validate_data.py` (829 lines, 217 gaps still null, 107 behaviour codes), `check_suite_seeds.sh`, `lint.py`, `check_doc_sizes.py`, histories `--check` all exit 0 |
| N2 | Pending | - | - |
| N3 | Pending | - | - |

`ticket:complete` updates a row and commits it with the ticket, so the table holds no SHAs; `git log --grep "Ticket: <ID>"` finds the commit. Notes carry the evidence summary from `guard summary`. `guard block` writes Blocked rows and commits each one on its own.

---

## Execution Order

| # | Ticket | Summary | Risk | Dependencies |
|---|--------|---------|------|--------------|
| 1 | N1 | The brain's football written down as sourced data by picked position and phase, with a loader that refuses anything unsourced | Medium | None |
| 2 | N2 | The balance harness measures behaviour from a position log against real AFL, stretched to each ground | Medium | N1 |
| 3 | N3 | The brain plays a centre ball-up from the throw to the first clearance kick; 200 seeds and one real-pace film | High | N1, N2 |

One ticket at a time. N2 needs N1 only for the source register; N3 needs both (its rules come from N1, its proof is
read by N2's tools).

---

## Tickets

### N1: the brain's football, written down

**Skill:** game-dev:godot, afl-godot-tests
**Docs:** `tests/README.md` (new suite row), `docs/architecture/file-tree.md` (new `scripts/sim/brain/` and `data/brain/`), `docs/architecture/data-model.md` (new read-only league data); commits `docs/research/AFL_PLAYER_BEHAVIOUR_RESEARCH.md` and `docs/research/FOOTBALL_AI_METHODS_RESEARCH.md` if the spec PR has not
**Depends on:** none
**Type:** test

What each player does, by the position he is picked in and the phase of play, written as data with a source on every
line. Nothing moves yet. Tendencies come from three things (director, 2026-12-05: "gameplan gives it shape and
scope"): the game plan, the player's identity (his ratings in `Attributes.KEYS`, rated position in
`Rating.POSITIONS`, traits in `Traits.DEFS`) and the position he is picked in on the day (the 18 keys of
`scripts/ui/FormationView.gd::SLOTS`). No new position list.

Files:

- `data/brain/sources.json`: every behaviour-research code copied from its source register; method codes pointing
  at sections of the methods research (`M-FM` Football Manager thinks every 0.25 s, `M-PC` pitch-control reaction
  0.7 s, `M-SBSP` formation blend); `DIR-2026-12-05-*` rulings with his exact words; the gap list from research
  sections F and G. `RUN19-snippet` and "DIRECTOR_BIBLE line 1916" (cited in P11, missing from the register) are
  added to the register with what they are.
- `data/brain/body.json`:
  - top speed 32.5 + (Speed − 70) / 8 km/h (`tools/wheelo/attributes.py:155-161`): 9.03 m/s at 70, 8.33 at 50,
    10.0 at 98;
  - acceleration v(t) = top x (1 − e^(−t/tau)) [VESC21], tau fitted so he runs 20 m in his combine time
    2.80 + (90 − Speed) / 133.3 s (`attributes.py:577-584`) plus 0.3 s timing-gate correction; Speed 70 gives
    tau about 1.09 s and 5.42 m/s after 1 s (research G7; director: "Sprint curve, with fix");
  - think every 0.25 s [M-FM]; reaction 0.7 s [M-PC];
  - every other body number (radius, avoidance, ruck reach) as the research gives it, or null and UNSOURCED.
- `data/brain/phases.json`: P1 to P12 from the research, each with the shape facts it sources; F-gaps stay null.
- `data/brain/slots.json`: one entry per `FormationView.SLOTS` key (FB, BPL, BPR, HBFL, HBFR, CB, C, IL, IR, WL,
  WR, RUCK, FF, HFFL, HFFR, FPL, FPR, HFF), the role cards it reads and its duty in each phase. Slot to card: FB
  and CB A5, BPL/BPR and HBFL/HBFR A7, FF and HFF A1, HFFL/HFFR A3 and A4, FPL/FPR A2, C/IL/IR A9, WL/WR A10, RUCK A11.
  The director, 11 Dec 2026: "the high half forwards are only the two positions on the forward half flanks, the
  centre half forward is generally another key forward or aerially capable forward" (DIR-2026-12-11-HHF).
  His identity moves him off that card where his rated position says so (a small forward picked at full forward
  works like A2). Where the research has no duty for a slot in a phase, the cell holds the shape [M-SBSP] and an
  UNSOURCED note, never a guessed duty.
- `data/brain/jobs.json`: contest, ruck, lead, press, support, chase, man, spoil, crumb, intercept, tag, wing_join,
  wing_hold. Each job lists what starts it, the ratings it reads, and **its own reasons to end, each with a
  source**. There is no shared list of events that ends every job (director, 2026-12-05: "context and nuance
  matters ... a player shouldnt suddenly do a 180 ... because someone executed a short, lateral handball 80 metres
  away"). Example: the ruck's job at a ball-up ends when the ball has gone past his reach; a back minding his man
  keeps that job through a handball at the other end. The `man` job is held by all 18, not only the backs (FR-5a):
  each player's man is his direct opposite by picked position unless the coach sets a tag, a loose man or a
  match-up; zone and press jobs sit on top and never clear who his man is.
- `data/brain/on_ball.json`: research B3 (pressure within 3 m, space, marked or not, field position); the odds
  null under gap F8.
- `data/brain/adjust.json`: what the plan and identity change. Plan keys from `MatchSim.PLANS` plus "balanced".
  Each plan's meaning is the game's own copy (copy is the spec): attacking ↔ P5 corridor, defensive ↔ P6 press,
  controlled ↔ P4, contest = "Numbers at every contest. It leans on our ball-winners and ruck."
  (`scripts/sim/CoachReport.gd:51`; also `scripts/state/GameState.gd:17677`: "they put numbers at the stoppages to
  win the clearances, and the ball moves slower"). Every effect size null until sourced or ruled.
- `scripts/sim/brain/BrainRules.gd`: `class_name BrainRules extends RefCounted`, reaches no autoload. `data()`,
  `warm()` (fill the read-once cache on the main thread before `Season.start_all` threads start), `rules_for(slot,
  phase)`, `body(key)`, `job(id)`, `number(rules, id)` (null for an unsourced value, never a default),
  `problems_of(d) -> Array` (a pure check), `load_shipped() -> {errors, rules}`.
- `tests/test_brain_rules.gd` and `tests/run_brain_rules_tests.gd` (copy of `tests/run_kick_range_tests.gd`; header
  `## Seeded by design: reads data files only; no match, season or draft is played.`),
  `tests/fixtures/brain_rules_broken.json`.
- `tools/validate_data.py`: `check_brain_rules()` checks every behaviour code against the research register and that
  every gap is still null.
- Commit each new `.gd` file's `.uid`. `tools/ci_shards.txt` is not edited: a new suite joins the lightest shard on
  its own.

Build order: sources, body, phases, jobs, slots, on_ball, adjust, loader, suite, validator, README row, then the
checks in the acceptance list.

**RED:** write `tests/test_brain_rules.gd` first. It loads the loader only through a guard, so a missing class fails
as a check, not a script error:

```gdscript
const RULES_PATH := "res://scripts/sim/brain/BrainRules.gd"
func _loader():
	if not ResourceLoader.exists(RULES_PATH):
		_check(false, "N1 loader missing: %s does not exist yet" % RULES_PATH)
		return null
	var s = load(RULES_PATH)
	if s == null or not s.can_instantiate():
		_check(false, "N1 loader %s failed to compile" % RULES_PATH)
		return null
	return s
```

Twelve tests:
1. a valid set has no problems;
2. a line with no source is refused, by name;
3. an unknown slot is refused;
4. an unknown phase, job or end reason, and a job with no end reasons, are refused;
5. a number outside its sourced range is refused (edges included; a backwards range and a non-number refused);
6. an unsourced value is never given a number (`number()` returns null);
7. the loader hands out copies, never shared state;
8. the shipped rules load clean, every slot in every phase;
9. body numbers: top speed 9.03 / 8.33 / 10.0 m/s at Speed 70 / 50 / 98; tau at 70 is 1.09 s and 5.42 m/s after
   1 s; think 0.25 s [M-FM]; reaction 0.7 s [M-PC];
10. every job has its own sourced end reasons, and there is no list shared by all jobs;
11. gaps stay unsourced (null, named);
12. wings split at a stoppage: near side joins, far side holds width [WINGART; DIR wings].

Command: `APPDATA=<scratch>/appdata-n1 GODOT=<exe> SUITE_TIMEOUT=900 tools/run_tests.sh --quick brain_rules`.
Expected before the build: "Brain rules tests: 12 of 12 functions, 12 checks, 12 failures", exit 1, and no SCRIPT
ERROR line.

**Acceptance criteria:**
- [ ] `tools/run_tests.sh --quick brain_rules`: 12 of 12 functions, 0 failures
- [ ] `python3 tools/validate_data.py`: clean, `check_brain_rules` included, every behaviour code found in the register
- [ ] `bash tools/check_suite_seeds.sh`: clean
- [ ] `python3 -I tools/lint/lint.py`: clean
- [ ] `slots.json` keys equal the 18 `FormationView.SLOTS` keys; every slot has every phase P1-P12
- [ ] Every rating, rated position, trait and plan named in `data/brain/` exists in `Attributes.KEYS`,
  `Rating.POSITIONS`, `Traits.DEFS` and `MatchSim.PLANS` (or "balanced")
- [ ] No number without a source, and every unsourced value null with its gap named

---

### N2: measuring how the players behave

**Skill:** afl-audit-runs, game-dev:godot
**Docs:** `tools/balance/README.md` (Behaviour section), `docs/operations/configuration.md` (scripts table: `balance.sh behaviour`)
**Depends on:** N1
**Type:** test

The balance harness learns to read a position log and mark behaviour against real AFL, IN/NEAR/OUT, before there is
a brain to measure. Scoring is done in Godot; marking and stretching in Python.

Position log (`*.poslog.jsonl`, one JSON object a line, in time order):
- header `{"poslog":1, "hz":10, "kind", "label", "seed", "source", "ground", "field":[len, wid], "goal_x",
  "attack", "players":[...]}`; `field` is the ground's real size from `data/grounds.json` (director: "Real size"),
  never a 3D model's field;
- frames `{"t", "q", "p":[72 numbers], "b":[x, y, z], "bs", "h", "poss"}` every 0.1 s;
- events: gather, kick, handball, mark, free, hitout, bounce/throwup, clearance, tackle, spoil, intercept,
  turnover, goal, behind, inside50, rebound50, interchange, setup, end.

Files:
- new `tools/balance/poslog.gd` (read, write, check: 36 players, 0.1 s step, header fields, events in order;
  a bad log refused with the fault named);
- new `tools/balance/behaviour_probe.gd` (`static func measure(log) -> Dictionary`, totals only): time on the
  ball, on the move, opponents within 3 m of the carrier, marked-kick length, men in the ball's zone, length and
  width by phase, each player's top speed, section D counts from events;
- new `tools/balance/behaviour_score.gd` (scores every log in `--logs DIR`);
- new `tools/balance/behaviour_report.py` and `tools/balance/afl_behaviour_rates.json` (every value with its
  source: [WOODS19] time on the ball as shares of all disposals, 89.4% on the move, 35.6 / 29.0 / 18.1 / 9.6 /
  7.7% opponents within 3 m; [SPEN19] marked kicks 25.0 ± 11.8 m; [WING21] a quarter's average peak
  7.0-7.2 m/s as a check, not a top speed; section D);
- changed `tools/balance/afl_shape_rates.json` (unscaled paper values with their stretch kind, and
  `"marvel": [159.5, 128.8]`), `tools/balance/shape_probe.gd` (geometry lifted into `side_shape(...)`; output
  unchanged on the fallback oval), `tools/balance/shape_report.py` (stretch per match), `tools/balance.sh`
  (`behaviour` mode), `tools/balance/balance_body.gd` (`--behaviour`), `.github/workflows/tests.yml` (one line in
  the lint job for the Python test);
- new `tests/test_behaviour_probe.gd`, `tests/run_behaviour_probe_tests.gd`, `tests/fixtures/poslog/`,
  `tools/balance/test_behaviour_report.py`.

Rules folded in:
- Stretch to each ground (director: "Stretch to each ground"): length references x the match ground's real length
  / 159.5, width x real width / 128.8, area by both; men-in-zone counts are never stretched.
- Each ground is marked on its own; matches on different grounds are not pooled into one band.
- Team shape is scored mainly by men in the ball's zone [ALX21]; length and width [ALX19, one match] are labelled a
  rough check (fix 5).
- Pass mark is `shape_report.mark`: within 10% IN, within 20% NEAR, edges inclusive.
- "On the move" uses [WOODS19]'s own definition, read from the paper (https://researchonline.jcu.edu.au/58920/)
  before the analyser is written.
- The centre ball-up men-in-zone count is reported, not marked.
- The full-match recorder for today's match view is dropped: full-match logs come with N4.

**RED:** two parts, written before any analyser code.
- Godot, `tests/test_behaviour_probe.gd` (loads `behaviour_probe.gd` through the same exists/compile guard as N1):
  synthetic logs give known answers: gather 0.0 s and kick 0.5 s lands in the 0-1 s band; a kick 3.4 s after a mark
  in the over-3 s after-mark band; opponents 2.0, 2.9 and 3.1 m away count 2; a runner moving 0.8 m a frame has
  top speed 8.000 m/s; a step across a `setup` is skipped; a marked kick (0,0) to (25,0) is 25.0 m; a known
  36-man layout gives its length, width and men in zone; a 35-player log or a 0.2 s step is refused by name; the
  same log scored twice is byte-identical; `shape_probe` totals unchanged on the fallback oval.
  Command: `APPDATA=<scratch>/appdata-n2 GODOT=<exe> tools/run_tests.sh --quick behaviour_probe`; every function
  fails as a check, no SCRIPT ERROR.
- Python, `tools/balance/test_behaviour_report.py` (run with `python3 -I`; the report's functions are stubs that
  raise `NotImplementedError`, so each test fails on that, not on an import): pressure counts; shares of all
  disposals; on the move; marked kicks only; men in zone for both teams; length and width; the MCG stretch
  (76.630 and 82.257); unstretched at Marvel; men-in-zone counts not stretched; top speeds 10.0 and 8.0 over 36
  players; pass mark at its edges (27.5 IN, 27.6 NEAR, 30.1 OUT for a 25 reference); an empty log prints "-".

**Acceptance criteria:**
- [ ] `tools/run_tests.sh --quick behaviour_probe`: every function passes
- [ ] `python3 -I tools/balance/test_behaviour_report.py`: every test passes
- [ ] `bash tools/balance.sh behaviour --logs tests/fixtures/poslog`: every section printed, section D unmarked, a
  speed for each of the 36 players
- [ ] `bash tools/balance.sh shape 36`: runs, and the header names each ground's stretch
- [ ] `bash tools/check_suite_seeds.sh` and `python3 -I tools/lint/lint.py`: clean

---

### N3: the brain plays a centre ball-up

**Skill:** game-dev:godot, afl-proof-evidence
**Docs:** `tests/README.md` (two suite rows), `docs/architecture/file-tree.md` (brain classes, `tools/brain/`), `docs/MATCH_VIEW.md` (`BrainReplay` feeds the 3D view from a log)
**Depends on:** N1, N2
**Type:** test

From the umpire's throw to the first clearance kick, 36 players think for themselves on the real ground with one
physical ball. The only centre-only code is the legal setup before the throw (fix 1). Everything after the throw is
the same brain as open play.

**Step 1 is a numbers sheet, and nothing after it starts until it is settled.** Every number N3 needs goes into
`data/brain/*.json` with its source. Each one still without a source goes to the director one at a time, in plain
words with a picture and a worked example, before any code uses it. The second research pass (behaviour research
G8) gives partial answers, each still to be put to him where it is not AFL on grass: mids start at least 5 m from
the centre (the ten-metre circle, [LAWS26] 13.2(b)); pressure is counted within 3 m [TEU21, WOODS19]; maximal
handball hand speed 9.9-10.4 m/s [PAR]; a turf-standard ball rebounds at about 0.55-0.71 and rolls 4-12 m off a 1 m
ramp [AFLCA18, round ball]; an oval ball's bounce [CROSS] is measured on carpet, not grass. Still with no source:
mid distances at the setup beyond that minimum; which wing joins at a centre ball-up;
forward and back positions inside the 50s at the setup; the ruck's hitting side; the movement step; ruck top speed;
body radius and avoidance (shepherds only within 5 m, [LAWS26] 18.3.4); the throw-up's height and drift (apex about 4 m per [AFLQ-UMP26]); ruck reach (research
G7 has 337-362 cm); how ratings set the ruck's hit; tap speed; aim error; bounce and roll; when a ball is gathered;
choice odds under pressure; tackle success; the tackle timings from the 2021 and 2026 grand finals (need a study
doc before they are a source); read error; what the plan means in space; each slot's job menu and distances; what
counts as the first clearance kick.

Classes, all in `scripts/sim/brain/`, one world per match, no statics, so background matches on `Season.start_all`
threads share nothing:
- `BrainGround`: the real length and width from `data/grounds.json`, the boundary's shape from
  `GroundModels.shape_for` scaled to that size, the fallback oval where no size is known (named in the report).
  Never `GroundModels.field_for` (a model's field: Marvel's model is 169 x 140 m against the real 160 x 129 m) and
  never `MatchMotion.use_field` or its statics.
- `BrainBall`: one ball, modes dead / up / flight / loose / held, moved only by flight, bounce, roll or a holder.
- `BrainPlayer`, `BrainMovement` (sprint curve from N1, 0.7 s reaction carry, never above his own rated top speed),
  `BrainShape` (place in the shape recomputed every think from the ball now, plan, slot and identity),
  `BrainJobs` (offers jobs, ranks who takes each by FR-5, ends a job only on that job's own reasons),
  `BrainContest` (ruck hit, gather, tackle, release, the same at every stoppage; no dice for who wins the tap),
  `BrainCentreSetup` (legal setup only), `BrainWorld` (clock, fixed player order, one seeded RNG, loop),
  `BrainView` (read-only present, no log), `BrainLog` (write-only), `BrainData` (frozen data per world).
- `scripts/ui/FormationView.gd`: `_assign` lifted into a static `assign` the instance method calls (screen
  unchanged).
- `scripts/ui/match/BrainReplay.gd` extends `MatchDirector` so the 3D view replays a brain log.
- `tools/brain/centre_ballups.gd` (`-- --seeds 200 --home GEE --away HAW --out D:/afl-brain/n3`, writes one
  position log per seed and `summary.json`); `tools/visual/film_brain_centre.gd` (one seed, real pace,
  whole-ground camera, every player's m/s on screen).
- Suites: `brain_centre` (quick) and `brain_ballups` (the 200-seed checks, run on GitHub:
  `gh workflow run run_on_github.yml --ref <branch> -f what=suites -f suites="brain_ballups"`).

Loop: every player thinks every 0.25 s, staggered; movement steps finer (the step size is on the numbers sheet).
An event wakes only the players whose job names it; everyone else keeps his job and thinks on his own clock.

Do not repeat (from the stopped attempt in `D:/afl-wt/brains`): re-picking targets every 0.1 s (jitter); tackles
just for being close; invented formulas for hitouts, contests, catches, gathers or tackles; made-up kick and
handball times; straight-line ball flights; a 3 m/s² roll; speeds or accelerations measured from clips; the
standard-oval constants; `MatchDirector.CENTRE` places; unsourced read numbers; `_into_hands`.

Build steps: 1 numbers sheet; 2 `BrainGround`; 3 `BrainBall`; 4 `BrainMovement`; 5 static `assign` and
`BrainCentreSetup`; 6 `BrainShape` and `BrainView`; 7 `BrainJobs`; 8 `BrainContest`, then on-ball choices by B3;
9 `BrainLog` and the same-seed digest; 10 `centre_ballups.gd`, read through N2's harness (anything OUT goes to the
director with the table, no tuning: fix 2); 11 `BrainReplay` and the film, self-checked frame by frame before he
sees it.

**RED:** `tests/test_brain_centre.gd` and `tests/run_brain_centre_tests.gd`, loading every class through the
exists/compile guard:
- (a) no reading ahead: the log swapped for one that fails on any read; zero reads; `BrainView` holds no log;
- (b) legal setup, 200 seeds (40000-40199) on the MCG and Marvel (director, 11 Dec: "trace just the mcg and
  marvel"; both play on their published sizes: Marvel by his 29 Nov pick, its roof hiding the painted line, the MCG
  by his 11 Dec "the dimensions of the ground are easily googlable"): one nominated ruck a side, six of each
  side in each 50, four a side in the square;
- (c) commitment: no job changes without one of that job's own reasons; a handball far from a player whose job it
  does not touch changes nothing for him;
- (d) shape follows the ball: moved 20 m along and 20 m across, every jobless player gets a new target, and a
  second position gives different targets again;
- (e) the ball is where it is: `tests/picture_truth.gd` ball checks silent on every frame;
- (f) same seed, same passage: seeds 7, 21 and 3003 step by step, with `randomize()` between runs;
- (g) median time from the throw to the first clearance kick 2.5-3.5 s [GF26] (hit to kick printed too),
  seeds 50000-50199;
- (h) equal rucks each win 40-60% of at least 150 taps; a ruck rated 30 higher wins more (McNemar);
- (i) no one runs faster than his own rated top speed.

Command: `APPDATA=<scratch>/appdata-n3 GODOT=<exe> tools/run_tests.sh --quick brain_centre`; every test fails as a
check, no SCRIPT ERROR.

**Acceptance criteria:**
- [ ] AC-1, AC-2, AC-3, AC-7, AC-7b, AC-8 (PC half): `tools/run_tests.sh --quick brain_centre` passes
- [ ] AC-4: median from the throw to the first clearance kick 2.5-3.5 s, from `summary.json`
- [ ] AC-5: counted as Champion Data counts a hitout: equal rucks win about the same share and about 21% of
  contests go to neither; the 2026's best regular ruck against an average No. 1 sits near 51.8% against 42.47%
  (`tools/balance/afl_ruck_rates.json`); hitouts to advantage reported against 28.72%; Cameron's 58% [TW-CB]
  reported only; who wins, the exit and first hands vary across the 200 and shift when ratings change
- [ ] AC-6: on the film, runners at full tilt do 7-9 m/s, no one beats his own rated top speed, every player's
  m/s is printed, and the clock shows 2.5-3.5 s from throw to first kick
- [ ] `bash tools/balance.sh behaviour --logs D:/afl-brain/n3`: N2's report runs on the 200 logs
- [ ] AC-8 phone half: no tool exists to run it (searched `tools/` for adb: 0 files); reported as not checked
- [ ] AC-12: the director watches the film and says it reads as a centre ball-up. Nothing goes past N3 without it

---

## Proposed tracker changes

| # | Change | Plain example | Files | Duplicate check |
|---|--------|---------------|-------|-----------------|
| 1 | Add rows 230 (N1), 231 (N2), 232 (N3), 233 (N4, After: 232) to `docs/TODO.md` (director approved the four rows, 2026-12-05). Applied in the spec's own PR | "230: the brain's football written down as sourced data ..." | `docs/TODO.md` | Row 229 is the awards season (main, #2549); no row names the footballing brain |
| 2 | Row 198: a pointer that the brain its clips wait on is now this spec (rows 230-233). Left for after PR 2542 (open, also edits row 198) lands | "The brain is specced: docs/specs/todo/footballing-brain" | `docs/TODO.md` | Row 198 names the stopped brains attempt |
| 3 | Row 201: a pointer that its position harness is row 231 and its full-match shape check row 233. Applied in the spec's own PR | "Its harness is built in row 231" | `docs/TODO.md` | Row 201 is the only team-shape row |

---

## Open questions

| # | Ticket | Question | Asked by |
|---|--------|----------|----------|
| 1 | N2 | How does [WOODS19] define "on the move" (speed threshold or coded by eye)? Read from the paper before the analyser is written | N2 planner |
| 2 | N2 | Are [ALX21]'s men-in-zone medians per match or over all frames, and how does it count centre bounces? | N2 planner |
