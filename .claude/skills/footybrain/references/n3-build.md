# N3, the centre ball-up: build notes (as of 9 Dec 2026)

These notes go stale as N3 is built: delete a line when it is settled, and the spec (`docs/specs/todo/footballing-brain/`) wins over this file.

"plan" is `docs/specs/todo/footballing-brain/implementation-plan.md`, "requirements" is `requirements.md` in the same
folder, "research" is `docs/research/AFL_PLAYER_BEHAVIOUR_RESEARCH.md`; JSON files are in `data/brain/`. Times are
Melbourne (AEDT, UTC+11). A line marked **Agent's proposal** or **Agent's note** is not the director's.

## Build list and tests

- **Finish line (row 232):** "200 of 200 setups legal, throw to first kick 2.5-3.5 s, no one above his rated top
  speed; the director says the film reads as a centre ball-up" (`docs/TODO.md:63`).
- **Classes**, all in `scripts/sim/brain/`, "one world per match, no statics" (plan:263-264): `BrainGround`,
  `BrainBall`, `BrainPlayer`, `BrainMovement`, `BrainShape`, `BrainJobs`, `BrainContest`, `BrainCentreSetup`,
  `BrainWorld`, `BrainView`, `BrainLog`, `BrainData` (plan:265-275). Outside that folder: `FormationView.gd`'s
  `_assign` lifted into a static `assign` (plan:276-277); `scripts/ui/match/BrainReplay.gd` extends `MatchDirector`
  (plan:278); `tools/brain/centre_ballups.gd` and `tools/visual/film_brain_centre.gd` (plan:279-281).
- **The ground:** `BrainGround` takes the real length and width from `data/grounds.json` and the boundary's shape from
  `GroundModels.shape_for` scaled to that size. "Never `GroundModels.field_for` (a model's field: Marvel's model is
  169 x 140 m against the real 160 x 129 m) and never `MatchMotion.use_field` or its statics" (plan:265-268).
- **Build order** (plan:293-297): 1 numbers sheet (merged: PRs 2617, 2619, 2620); 2 `BrainGround`; 3 `BrainBall`;
  4 `BrainMovement`; 5 static `assign` and `BrainCentreSetup`; 6 `BrainShape` and `BrainView`; 7 `BrainJobs`;
  8 `BrainContest`, then on-ball choices; 9 `BrainLog` and the same-seed digest; 10 `centre_ballups.gd`, read through
  N2's report ("anything OUT goes to the director with the table, no tuning"); 11 `BrainReplay` and the film.
- **Tests written to fail first**, (a) to (i): `tests/test_brain_centre.gd` and `tests/run_brain_centre_tests.gd`
  (plan:299-313). Command: `APPDATA=<scratch>/appdata-n3 GODOT=<exe> tools/run_tests.sh --quick brain_centre`;
  "every test fails as a check, no SCRIPT ERROR" (plan:315-316).
- **Acceptance**, AC-1 to AC-12 (plan:318-329): `brain_centre` passes (AC-1, 2, 3, 7, 7b and the PC half of 8); AC-4,
  median throw to first kick 2.5-3.5 s, from `summary.json`; AC-5, the hit-outs (see Known blockers); AC-6, the
  film's speeds and clock; N2's report runs on the 200 logs; AC-8's phone half "reported as not checked" (no tool);
  AC-12, his verdict on the film.
- **Suites:** `brain_centre` (quick) and `brain_ballups` (200 seeds, run on GitHub:
  `gh workflow run run_on_github.yml --ref <branch> -f what=suites -f suites="brain_ballups"`) (plan:282-283).
- **Two sides for the tool:** `tools/balance/balance_body.gd` already builds them: `GameDB.reload()` (:53), the
  venue (:135-136), club lists and `Squad.new` (:138-141).
- **Position logs** follow plan:173-183. `tools/balance/poslog.gd` refuses a header whose `field` is not the named
  ground's real size in `data/grounds.json`, or whose `goal_x` is not above 0 (poslog.gd:162-176).
- **A player's ground-ball figure** (DIR-2026-12-09-GBSOURCE, `body.json:277-285`): the game keeps it in `StatBook`
  (`ground_ball_gets` in `FIRST_KEYS`, `scripts/sim/StatBook.gd:19`; `per_game`, `StatBook.gd:185`).
- **A man's hand** (DIR-2026-12-09-HAND; `body.json` `left_handed_share`, 0.1): `BrainData.hand_of`. A "hand" on the
  player (a source) wins; a real player is right-handed; a new (`generated`) player is left-handed when
  `BrainData.id_share("hand", id)` (SHA-256 of `"hand|" + id`, first 4 bytes little-endian over 2^32; the test pins
  D2027_01 at 0.934880891116336) is under the share. A hand that is not R or L, or a new player with no id, refuses
  (`hand_unknown_why`). Nothing is stored and no dice are drawn. Over 10,200 ids the share is 9.94 in 100; the 2027-2036 classes hold 40 of 514. Real
  rucks stay right-handed until a source names a left-handed one, so ball-ups between today's real lists still all
  lean right (AGY, 11 Dec).
- **Disk:** one test run's last step copied the whole game (4.8 GB) into the temp folder and filled D: at 01:40 on
  9 Dec; the brain test runs then put their temp files on C: (transcript 13a6b2b8, 2026-12-08T14:40-14:43Z). After
  the 13:30 clean-up D: had 86.3 GB free (same transcript, 2026-12-09T02:31Z).

## Known blockers

Settle each before writing the test or class it names.

- **AC-5's "21%" is two different real figures.**
  - phases.json:198-205 [AFL7, AFLRC26]: "Centre contests where at least one ruck jumped: 21% in 2025 (63% in 2023).
    A check, not a setting." Meaning: a ruck jumped at all in 21 of 100 centre bounces of 2025, the year before the
    throw-up (research:831).
  - research:725-727 (G3): "Won by neither ruck: about 21% of ruck contests in 2026 (19.7% in 2025) ... Derived here,
    not published; it assumes each contest is logged once per side." Meaning: contests where neither ruck got a
    hit-out, worked out from Champion Data player totals over every stoppage, not only centre ball-ups. No line in
    data/brain holds it.
  - AC-5 says "about 21% of contests go to neither" (plan:321-322; requirements:127-128), which is the second figure,
    while phases.json and numbers-sheet.md:86 carry only the first. Settle which figure the check counts, and how,
    before writing AC-5 and test (h).
  - **Agent's note** (9 Dec): if about 21 in 100 go to neither, two equal rucks each win about 39-40 in 100 of all
    contests, under test (h)'s "40-60% of at least 150 taps" (plan:312), unless (h) counts only taps one of them won.
- **"One nominated ruck a side" in test (b)** (plan:302-303; requirements:117) against research:27-28: "Each side may
  nominate one ruck. With no nomination play restarts at once ... (Corrected 2026-12-05: nominations are not
  required.)" phases.json:12 carries both: "One nominated ruck a side; with none, play restarts at once and the ball
  must hit the ground first." Whether a side in the brain ever plays without a nominated ruck is not ruled.
- **research:222 still says "4 mids a side around the circle [GF26]".** Law 13.1 puts four a side in the centre
  square, the ruck one of them (research:704, :829); numbers-sheet.md:21 says "3, with the ruck the four the square
  allows". Test (b)'s "four a side in the square" matches the law; do not copy :222.
- **The Laws disagree on the ruck's circle:** Law 13.2 keeps him in the 10 m circle, Law 18.4.3(e) says the 3 m
  "Centre Circle" (research:700-703). `slots.json:2725` uses the 10 m circle.
- **No line for the 50 m arc.** Test (b) counts six a side in each 50 (Law 13.1, research:829), but data/brain has
  the arc only inside text (phases.json:248, :327). Code uses a bare 50: `tools/balance/behaviour_probe.gd:42`
  (`ARC_M`) and `scripts/ui/match/MatchMotion.gd:239` (`GOAL_X - 50.0`, a straight line at the arc's top).
- **No line for gravity.** Only the 3D view's code holds it: `MatchDirector.gd:2938` (9.81), `Oval3DAnim.gd:215`
  (9.8), `Oval3DBannerCloth.gd:22` (9.8), all in `scripts/ui/match/`.
- **`BrainRules.number()` cannot reach most N3 numbers.** It finds a line by `id` and returns only its `value`
  (`scripts/sim/brain/BrainRules.gd:117-131`). phases.json has no `id` keys, so no P1 or P8 fact is reachable through
  it, and a line that holds only a range returns null (the bounce, 0.6-1.0 m, phases.json:763-783;
  `lone_fumble_scale`, body.json:255-266). No range reader exists.
- **Weight is 0 for some men.** The ruck's `weight_worth` is per kg (`jobs.json:100-106`), but
  `scripts/core/GameDB.gd` sets `weight_kg` to 0.0 for draftees (:756, `_load_draftees`) and list additions (:831,
  `_load_list_additions`). No data line says what a 0 means.
- **Neither side's game plan reaches the tool.** The Win Contest high half-forward (`adjust.json` contest
  `centre_ballup`, `slots.json` HFFL and HFFR P1) depends on the plan. MatchSim keeps it in `tactics[side].gameplan` (`MatchSim.gd:67`;
  `set_tactics` :1271; `_plan` :1510); the tool's command (plan:279) has no plan option.
- **Test (b)'s grounds are the MCG and Marvel** (director 11 Dec: "trace just the mcg and marvel"; Norwood and
  Bellerive dropped). `data/ground_boundaries.json` has 10 grounds (blacktown, cazalys, gmhba, manuka, north_hobart,
  norwood, people_first, riverway, marvel, mcg). Marvel's and the MCG's are their published sizes, not traces
  (`fit_boundary.py` PUBLISHED): Marvel by his 29 Nov pick (the shut roof hides the line), the MCG by his 11 Dec
  "the dimensions of the ground are easily googlable". Don't trace a ground whose published size will do.
  `fit_boundary.py` stops if a published line reaches the model's fence (MCG run-off 2.9-7.2 m, Marvel 10.7-11.5 m).
  For N4 (every match): every other ground with a published size and no line is refused today, and adding each to
  PUBLISHED needs a FIT row (a 3D model). Give the brain a published-size ellipse straight from grounds.json then,
  so no ground meets the MCG's roadblock again (AGY, 11 Dec).
- **plan:248-261's "Still with no source" list predates the numbers sheet** (PRs 2617, 2619, 2620): the hitting
  side, bounce and roll, aim error and the tackle timings now have lines (numbers-sheet.md:16-17, :64-72; GF26 and
  GF21 registered at sources.json:46, :52). Check numbers-sheet.md before treating a plan item as open.

## What N2's report cannot judge yet

From PR 2613's body (piece 2, merged 9 Dec 06:04):
- Its test logs are made up: "these marks say nothing about the game yet".
- "No speed line for 'on the move'": Woods 2019 judged running by eye, so the report shows the carrier's speed
  spread; the share of disposals on the move is still marked.
- "Marvel is stretched very slightly (160 x 129 m in our ground file against 159.5 x 128.8 m in the study)".
- Marked-kick length counts teammates only, from the kick to the mark (Spencer 2019).
- "Interchange: a swap ... can show as one false burst of speed; no skip for that yet."
- "the shape run's count of kicks into the forward 50 still uses 35 m on every ground".
- The centre ball-up men-in-zone count is "reported, not marked" (plan:209).
- Baselines (rerun on d16cd6bb6): `behaviour_probe` "28 of 28 functions, 109 checks, 0 failures";
  `tools/balance/test_behaviour_report.py` 24 tests.

## Films for the director

- **What AC-6 asks** (plan:325-326): "runners at full tilt do 7-9 m/s, no one beats his own rated top speed, every
  player's m/s is printed, and the clock shows 2.5-3.5 s from throw to first kick". The tool films "one seed, real
  pace, whole-ground camera, every player's m/s on screen" (plan:280-281).
- **Real pace.** "maybe if you showed it in real time not sped up i would be able to tell. fucking idiot" (27 Nov
  04:18; transcript 9bb19dd8, 2026-11-26T17:18Z). The old 3D replay's 1x ran about 2.3x real: carrier 17.4 m/s,
  chaser 20.8 m/s (memory clips-at-real-pace.md:14-16). Measure m/s from the logged positions, never assume a replay
  speed, and put the m/s in the caption (memory RULES_SHORT.md rule 30).
- **Self-check every frame first:** "self-checked frame by frame before he sees it" (plan:296-297; also
  ~/.claude/CLAUDE.md, art and animation output, 31 Oct). Check the whole frame, not only the fault in question:
  "yeah its bad, and theres 100 other things retarded going on in that video / just stop / youre wasting time and
  energy / you dont do QA properly" (5 Dec 21:38; transcript 48fd7a67, 2026-12-05T10:38Z; memory
  predict-before-building-visuals.md:15).
- **Predict before filming:** if it cannot look right, say so and do not film (memory
  predict-before-building-visuals.md:11).
- **Camera:** work out the framing from the logged positions before filming (~/.claude/CLAUDE.md, Captures, 9 Nov).
- **The verdict is his:** AC-12, "the director watches the film and says it reads as a centre ball-up. Nothing goes
  past N3 without it" (plan:329).

## Open points (not ruled by him)

- **Can the N3 PR merge before his film verdict?** CLAUDE.md rule 1, "Look gate stays" (2 Dec): "a PR that changes
  how something looks waits for his approval of the look (green CI is not enough); everything else merges at once".
  AC-12: "Nothing goes past N3 without it" (plan:329). Which one governs the N3 PR is not ruled.
- **Agent's proposal: rules switched OFF for N3.** The 9 Dec gap audit (an agents' workflow in transcript 13a6b2b8,
  written 17:40, 2026-12-09T06:40Z; not in the repo) marks these OFF for N3: air drag; kick speed and flight; a
  wet-day fumble at the ball-up; the choice odds for kick, handball, run and bomb (F8); time held after a mark (F5);
  the first clearance kick's length and direction; the plans' effects (S-plan-effects); lead and crumb distances
  (F11); how far a man may leave his opponent; job ends that lack a number (chase not_gaining and man_lost, ruck
  ball_past_reach); and the think stagger (all 36 on one quarter-second beat, where plan:285 says "staggered"). None
  is his ruling; switching a rule off needs his OK (~/.claude/CLAUDE.md, 17 Nov).
- **Agent's proposal: points an agent called "settled"** in its 17:40 report to him (transcript 13a6b2b8,
  2026-12-09T06:40:35Z), with no answer from him: a ground with no traced fence plays as an oval at its real length
  and width; the right-hand inside mid stands level with the ruck and the centreman sweeps behind; backs pair with
  forwards by the game's own matchups; when the ruck slot holds no ruckman, the game's backup order picks who rucks.
- **The footage is gone.** "delete the footage, delete asset-forge" (9 Dec 13:24; transcript 13a6b2b8,
  2026-12-09T02:24:44Z). At 13:29-13:30 the 2026 grand final last-quarter video, the 2021 grand final highlights
  video and the afl_footage folder were deleted (same transcript, 2026-12-09T02:29-02:30Z). The N3-READ count came
  from those two videos (sources.json:1007-1010); any new measurement from them needs a new copy.
- **The lone fumble has no real-AFL rate to check against.** FR-11: any chance a contest uses "shall be checked
  against a real-AFL rate (section D) before it merges" (requirements:54-56). `lone_fumble_rate` (body.json:246-253,
  6 in 100) comes from the game's wet-day fumble and his ruling; data/brain holds no real fumble rate. Whether FR-11
  covers a man alone is not settled.
