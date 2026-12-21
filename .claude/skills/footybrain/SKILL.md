---
name: footybrain
description: The players' brain (the footballing brain) - 36 players who think for themselves on a real-size ground with one real ball, replacing the match log's dice and the 3D view's log-driven staging. Use it whenever you touch data/brain/ or scripts/sim/brain/, the footballing-brain spec or numbers sheet, the behaviour probes (tools/balance.sh behaviour, the behaviour_probe and brain_rules suites, position logs), any move of the match engine or 3D match play onto the brain, or before you ask the director anything about how footballers behave - even a one-line data change. Extends docs/specs/todo/footballing-brain/, game-dev:godot, afl-godot-tests and afl-proof-evidence.
---

# footybrain: the players' brain

The brain is the director's number-one priority: "ive said many times this is priority number 1 and a disgusting
oversight" (9 Dec 2026). It is a spatial sim: each of 36 players reads the ball and his job and moves on a ground of
its real size, and the ball is one physical object. "the game is not beholden to a script / the match log doesnt feed
the game / the game feeds the match log"; "the ball should be where the ball is, that simple". It replaces MatchSim's
dice and one-line ground and MatchDirector's log-driven 3D staging. Behaviour first; animation waits.

## 1. Where it stands (9 Dec 2026)

| Piece | Row | What | State |
|---|---|---|---|
| N1 | 230 | The rules as data (`data/brain/`, `scripts/sim/brain/BrainRules.gd`) | merged |
| N2 | 231 | The behaviour harness (`tools/balance.sh behaviour`, position logs) | merged |
| Numbers sheet | 232 | Each unsourced N3 number put to him before code | merged |
| N3 | 232 | The centre ball-up, from the throw to the first clearance kick | next, no code |
| N4 | 233 | Every match, watched or not; coach calls change jobs and shape | after N3 |

Only `BrainRules.gd`, its test and `tools/validate_data.py` (`check_brain_rules`, :477) read `data/brain` (grep of
scripts/, tools/ and tests/, 9 Dec). The validator prints "brain rules: 889 lines, 203 gaps still null, 114
behaviour codes in the register"; `brain_rules` runs 12 functions, 396 checks.

- **Row 232 is done when:** "200 of 200 setups legal, throw to first kick 2.5-3.5 s, no one above his rated top speed;
  the director says the film reads as a centre ball-up". The clock starts at the throw. AC-12: "Nothing goes past N3
  without that."
- **Row 233 is done when:** over 1,000 matches spoils, intercept marks and ground-ball gets are IN or NEAR, watched and
  unwatched show no stat apart, and a season saves. It carries row 220's faults (the seed-555 spill stays loose until
  contested; wingers forgotten after interchanges; the after-goal bounce while men still walk back).
- Row 198 (animation) waits for N3. `implementation-plan.md` is stale: N2 shows "Pending", the header "Draft, waiting
  for owner approval".
- **DNA (17 Dec 2026): read `docs/DNA.md`.** Every real player carries his DNA in `p["dna"]`
  (`data/player_dna_2026.csv`; his 19 DNA, e.g. Tagger, Mosquito, Brick Wall, each Bronze to Legend), approved by
  him player by player. Never call them jobs: "theyre not jobs its DNA"; "it should indicate the way they play"; "it
  should inform their tendencies". His aim: "My plan for the DNA is to directly tie into their onfield behaviours
  for the Brain". The brain does not read them yet; they come in as its per-player layer is built. How each DNA
  makes a player play is in his own words in `docs/DNA.md` (his DNA sheet, 17 Dec): they become `DIR-` codes when the
  layer is built; never re-ask what they answer. Where a boost starts is his 17 Dec ladder (`docs/DNA.md`, "What a
  tier is worth"; plan in `docs/specs/dna-tiers.spec.md`); anything he has not ruled stays null with a gap.
  His words that day: "the whole brain is not written essentially, even the ruck contest will likely need to be
  reworked now".
  The brain's own jobs (`jobs.json`: what a player is doing at one moment, e.g. `tag`, `crumb`) are a different
  thing from a player's DNA, and keep the word job. `adjust.json` `identity.traits` (tagger, interceptor, crumber)
  comes from the old traits, made before the DNA.

## 2. The first hour

1. This folder's handoff in `~/.claude/handoffs/` (the SessionStart hook names it).
2. `docs/TODO.md` rows 232 and 233, then `references/rulings.md`.
3. `docs/research/REAL_AFL_GF2026_Q4_STUDY.md`, then `REAL_AFL_GF2021_HIGHLIGHTS_STUDY.md`.
4. `docs/specs/todo/footballing-brain/`: `overview.md` (design, the five pre-mortem fixes), `requirements.md`,
   `implementation-plan.md` (N3 and its do-not-repeat list), `numbers-sheet.md`, `goal-prompt.md`.
   When they disagree, `goal-prompt.md:27-30` sets the order: the goal prompt, then the plan, requirements, overview,
   then the two research docs; "Text that differs from <decisions_already_made> is not a contradiction: the decision
   wins. Report any conflict you resolve." Three of those decisions are not his words: `goal-prompt.md:40`
   (commitment), :42 (the near-side wing joins) and :45 (the "spot" ban); see sections 3 and 8.
5. `data/brain/sources.json`, `scripts/sim/brain/BrainRules.gd`, `tests/test_brain_rules.gd`.
6. The Source register in `docs/research/AFL_PLAYER_BEHAVIOUR_RESEARCH.md`; the headings of
   `docs/research/FOOTBALL_AI_METHODS_RESEARCH.md`.
7. `references/learnings.md`.
8. `references/n3-build.md`: the N3 build list, the known N3 blockers, N2's report limits, the film rules and the open points.
9. `docs/DNA.md`: each player's DNA (never "jobs"; the brain's own jobs in `jobs.json` are a different thing), the
   stats behind each, and what is still his call.

Load game-dev:godot, afl-godot-tests, afl-proof-evidence and every skill he links: "you know when i link skills in the
chat its not a suggestion, its a demand".

## 3. Rules for numbers

- **A source on every line.** Each number carries `src` with registered codes. Real footy is the target, "Within 10%"
  (IN within 10%, NEAR within 20%).
- **Gaps stay null and named.** No source: `value: null` and a gap code. `BrainRules.number()` returns null, never a
  default. A gap gets a source or a question for him, never a guess.
- **No invented formulas.** An agent's 0.72 + 0.25 x marking mark chance: "disgusting". Stats out of range go to him
  with the table; no made-up formula or hidden bonus fixes them.
- **His words only.** A ruling is a `DIR-` code with his exact words and Melbourne date: "read only the words that i
  say and dont infer". Never wrap a rule round his answer or credit him a choice: "that was never my choice".
- **Not sources:** the 3D view's numbers; speeds from animation clips ("a lot of our animations are in slowmotion or
  double time"); the made-up logs in `tests/fixtures/poslog`; agent guesses. Also:
  - MatchSim's dice and per-roll fudges: they "go when the brain plays every match" (`overview.md:125`). The wet-day
    fumble formula came in only because he picked it ("3. Wet-day formula (Recommended)", 9 Dec 16:11;
    REPO-WET-FUMBLE, `sources.json:863-867`).
  - `docs/research/RULES_2026.md`: "agent research and not a director ruling" (`DIRECTOR_BIBLE.md:1928`).
  - The vignettes' default ground, 160 x 136 (`data/grounds.json:5-6`; the file is "Looks only", :2). An unsized
    ground plays the fallback oval (`requirements.md:22, :183`).
  - A number in the Bible, a code comment or a brief that credits him without his quoted words. The Bible's "at least
    8 m from Balanced" floor was struck (17 Nov): "thats not my rule. idc about metrage, i just want the play to look
    like AFL footy" (`DIRECTOR_BIBLE.md:247`).
- **Checks are not settings.** Lines whose text ends "A check, not a setting." (`body.json:105, :318`;
  `phases.json:75, :86, :201, :210, :796`) and `on_ball.json:171` ("A target for marked kicks, not a setting.") are
  measured against: "they never decide a single contest" (`numbers-sheet.md:82`).
- **The validators refuse the word "spot" in the rule files** (`BrainRules.gd:38` BANNED, `validate_data.py:541`).
  This is an agent's check, written into `goal-prompt.md:45`; he did not order it. His words that prompted it,
  replying to the note that the 3D view sends a future receiver or tackler "to his spot before the ball is even
  kicked": "i KNEW "spot" was codework for "im ignoring your explicit instructions and creating a predetermined
  script"" (5 Dec 22:30; transcript 7431eeff, 11:30:48 UTC).

## 4. Asking him a brain question

- **Plain football words.** "this sentence makes no sense"; "sentence means nothing" (two
  replies, 5 Dec 22:30); "what is a 'crasher', its not a
  football term"; no other sports ("why are you talking about baseball").
- **A worked example with real players, saying which way is better.** Fumble box, 9 Dec 16:09: board 2 worked
  Charlie Cameron (2.44 ground ball gets a game) and Lachie Neale (8.26) with the average player at 9 in 100, and did
  not say which way is better; he answered "wait why is Lachie Neale bad at it?". The 16:11 re-ask began "Smaller is
  safer", and he chose "3. Wet-day formula (Recommended)" (transcript 13a6b2b8, 05:09 and 05:11 UTC).
- **Check the example against real footy.** "theres no way a ruck tap can cause an afl ball to roll that far
  unimpeded".
- **Pictures of every option on one board; motion at real pace.** "you must provide visual examples so i can
  compare"; "maybe if you showed it in real time not sped up i would be able to tell"; "HOW CAN I LOOK AT SOMETHING I
  HAVENT SEEN".
- **One question per box, no gotchas, context in.** "that was the hidden gotcha in your question"; "context and
  nuance matters, and your question lacks both". The box hides any text written above it in the same turn, so put
  what he must read inside the question (memory `as-real-is-the-default.md:19-20`).
- **The picked board is the spec.** Build the picked option exactly; never re-ask it: "scorebug was already solved"
  (memory `RULES_SHORT.md:17`, rule 13).
- **A gap an existing game system answers** uses that system, never a question: "why arent they simply dual role"
  (27 Nov; memory `RULES_SHORT.md:3`, rule 2).
- **Never re-ask.** Search `references/rulings.md` and the transcripts first. Answered: throw, bounce, hand, tap,
  fumble, whose ground-ball figure, roll, pick-up, contest (9 Dec); ground, shape, wings, sprint, kick, ball, log
  (5 Dec). Commitment was refused, not answered (5 Dec; transcript 7431eeff, 11:58, 12:02 and 12:05 UTC): 22:58 "i
  feel like this is a gotcha, youre not explaining it well, and your footballing language is autistic"; 23:02 "we
  didnt resolve this"; 23:05 "but you are asking me to make a huge design decision ..."; DIR-2026-12-05-COMMIT
  quotes part of the 23:05 reply (`sources.json:730-735`). Refused or unanswered: the read error (N3-READ: 9 Dec
  03:51 "i dont understand, why are you talking about baseball"; the 07:44 box rejected with no words; transcript
  13a6b2b8, 8 Dec 16:51 and 20:44 UTC); the ball changing hands once a second; a note that a man bends to pick up the
  ball; a free kick for "dropping the ball"; the 3 Dec "Backs up" and "Turnover" boxes.
- Drafted but unasked questions are under "Open questions for him" in `references/rulings.md`; they are not rulings.

## 5. The critic loop

**Now (11 Dec 2026, step C):** with AGY's Gemini allowance used up for the week, the director: "screw agy, just spawn
yourself a haiku and a sonnet critic, brief them well". The critics are two of Claude's own agents, one on Haiku and
one on Sonnet, each briefed on the whole job (his critic words, his standing rules, every file the proposal builds
on, the questions) and run side by side. The cycle below is unchanged; only who critiques changed.

Before 11 Dec: "use Gemini as a sounding board for each build ... Repeat the cycle until the job is complete" (1 Dec); "make sure to
bounce the ideas off of gemini for review" (9 Dec, brain). Cycle: proposal (in a file; send the path), Gemini says what
to change, build the revised proposal, Gemini critiques the finished work and lists fixes, fix, repeat until the job
is complete (memory `gemini-propose-build-critique-loop.md:11-18`). The stopped 5 Dec brains attempt
(infallible-archimedes) skipped it and called Gemini "unavailable" (its handoff, item 15). Gemini's edits never count
as his approval for new rules, systems or spend; visual work still goes to him (same memory, :24).

- Herdr: `hc ls` finds "antigravity"; `hc send <address> "<message>"`; long text in a file, send the path
  (`/c/Users/DANTE/AppData/Local/Programs/herdr-core/hc`).
- No Antigravity: from the worktree, `agy -p "<prompt naming the proposal file>" --mode plan --print-timeout 600s`
  (`/c/Users/DANTE/AppData/Local/agy/bin/agy`; worked 9 Dec).

## 6. Adding or changing a data line

`data/brain/`: `sources.json` and seven rule files (`body`, `phases`, `slots`, `jobs`, `on_ball`, `adjust`, `dna`). A dict
with `text`, `src`, `value`, `range` or `gap` is a line and may carry only `id text value unit range src gap note job
until side` (`BrainRules.LINE_KEYS`; `validate_data.py` fails if its list differs).

| Rule | Refusal (`tools/validate_data.py:522-570`) |
|---|---|
| a number has a non-empty src | "a number with no source" |
| a text line has src or gap | "a line with no source" |
| every code is registered | "unknown source <code>" |
| a director code has words and date | "a ruling needs his words and the date" |
| a behaviour code is in the research register | "<code>: not in the research source register" |
| every register code is copied into sources.json | "register code <code> was not copied in" |

Also: a range is [low, high], sourced, the value inside; a null value names its gap; a gap line holds no number;
`job` is a `jobs.json` key, `until` one of its end ids, `side` near or far; no bare number outside a line.

- **Codes:** behaviour (source, year, url; mirrored both ways with the register); method `M-` (doc, section = a
  methods-doc heading, what); director `DIR-<YYYY-MM-DD>-<TOPIC>` (Melbourne date, words verbatim, where, what; a
  re-ask joins answers with " / "); repo `REPO-` (path that exists, what).
- **Shapes:** `phases` P1-P12 (no ids, so `number()` cannot reach facts); `slots` 18 positions by P1-P12, each a duty
  and an M-SBSP shape, an empty duty marked `unsourced` (gap S-slot-duty); `jobs` 13, each with starts and ends (id,
  text, src); `adjust` five plans, effects null (S-plan-effects).

Steps: register the source (both places for a behaviour code); write the line, close its gap if covered; put a new
check in both `BrainRules.problems_of` and `check_brain_rules` (`tools/validate_data.py`) with a fault in
`tests/fixtures/brain_rules_broken.json`; move any pin in `tests/test_brain_rules.gd` in the same commit; update
`numbers-sheet.md`; run both validators.

`BrainRules` has no autoloads and returns deep copies. `warm()` is meant to run on the main thread before
`Season.start_all` (`BrainRules.gd:15-16`); nothing calls it yet, so it runs on first use (`BrainRules.gd:61, 88`).
Any fault empties the cache (push_error) and the body maths return NAN. Readers: `data()`, `rules_for()`, `body()`,
`job()`, `number()` (`BrainRules.gd:59-131`).

## 7. Tools, suites and CI

```
APPDATA="<scratch>/appdata-brain" \
GODOT=/c/Users/DANTE/Desktop/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe \
timeout 290 bash tools/run_tests.sh --quick brain_rules behaviour_probe
```

- `tools/balance.sh shape 36` took 616 s on the shared PC (handoff wf-ef56e972-b91-5.md:31).
- A fresh worktree's first run copies assets (about 7 min, handoff wf-ef56e972-b91-5.md:29); after main moves, run
  Godot `--headless --path . --import`.
- `python3 tools/validate_data.py` (CI "Dataset check"); `python3 -I tools/balance/test_behaviour_report.py`;
  `bash tools/balance.sh behaviour --logs <folder of *.poslog.jsonl>`.
- The 200-seed suite `brain_ballups` runs on GitHub: `gh workflow run run_on_github.yml --ref <branch> -f what=suites
  -f suites="brain_ballups"` (`implementation-plan.md:283-284`), with `GO` (above). The job stops at 60 minutes and
  each suite at SUITE_TIMEOUT=3000 s (`run_on_github.yml:101, :146`).
- New suite: `tests/run_<name>_tests.gd` plus `tests/test_<name>.gd`. Suites are found by file name
  (`tools/list_suites.sh:2-4`); `tools/ci_shards.txt` is not edited (`implementation-plan.md:110-111`). The runner or
  suite file needs `## Seeded by design: <why>` or a pinned SUITE_SEED / replay_seed, or `tools/check_suite_seeds.sh`
  fails (:4-6, :34-35); copy the header of `tests/run_brain_rules_tests.gd:1-4`. Load each brain class through the
  guard in `implementation-plan.md:116-130` (ResourceLoader.exists, then can_instantiate) so a missing class fails as
  a check. On a fresh clone run a headless editor import first to register global classes. Commit each new `.uid`.
- Reuse before writing (`overview.md:108-119`): `tools/balance.sh` and `tools/balance/afl_*_rates.json`;
  `MatchMotion.gd` steering, braking and boundary; `data/grounds.json` with `GroundModels.shape_for` (never
  `field_for`); `MatchSim.kick_range` and `Attributes.KEYS`; `tests/picture_truth.gd`;
  `docs/research/LOOSE_BALL_TRAVEL.md`; from the stopped attempt, each piece rechecked against the research first:
  ball flight and bounce, the five tackle types, judging a pass by the receiver's space. Output keeps today's event
  fields and `result()` keys, about 30 readers (`overview.md:106`).
- Error cases (`requirements.md:179-187`): a ground with no known size plays the fallback oval and names the ground in
  the report; an injured or off player's job is freed at once and re-offered; a ball over the boundary is a throw-in
  or free under the 2026 rules, from where it crossed; a missing rating on an old save takes the `Attributes.KEYS`
  defaults, never a crash; a stat OUT in N2 goes to him with the table, no formula or bonus.
- CI: a full Tests run takes 27-33 min, open to merge 53-56 min; editing `tests.yml` runs every suite.
- Before push, besides the touched suites: `bash tools/check_suite_seeds.sh`, `python3 -I tools/lint/lint.py`,
  `python3 tools/check_doc_sizes.py` (all in CI, `tests.yml:232, :333, :342`). A change that leaves the pre-made
  histories stale fails the premade_history suite ("stale: run tools/histories/regen.sh and commit data/histories",
  `tests/test_premade_history.gd:10`). A match-engine change gets the paired balance screen (project CLAUDE.md,
  Verification). AC-8's phone half has no tool: report it as not checked (`implementation-plan.md:328`).
- The PR body names its row ("Part of row 232"; `python tools/roadmap_close.py --check --body-file <body>
  --base-todo <main's TODO.md> --roadmap-label`). A "Part of row N" PR changes row N's text or says "Row N still
  accurate" on its own line (`roadmap_close.py:14-24`). `docs/TODO.md` is 60,608 bytes against the 60 KB cap
  (`check_doc_sizes.py:21`); editing it needs the `roadmap` label. N3's docs: `tests/README.md`,
  `docs/architecture/file-tree.md`, `docs/MATCH_VIEW.md` (`implementation-plan.md:240`). `docs/specs/INDEX.md` is
  made by `guard spec-index`; never edit it by hand (`INDEX.md:3`).
- The worktree hook refuses git fed by xargs and compound git pipelines: run plain git commands (handoff
  wf-ef56e972-b91-5.md:30).
- Never stage `.import` churn, other sessions' `.uid` files, the handoff, `.claude/review/` or epic files. When the PR
  lands, remove the worktree and its APPDATA temp.

## 8. Do not repeat

- Timing from the tap: time from the throw (`overview.md` fix 4 still says "tap").
- Building on MatchDirector or the match log: neither is the brain; the log never places the ball.
- The stopped attempts (claude/player-brains; claude/brains-moves-2 firing clips from angle and speed bands; 0.1 s
  re-target jitter): read the plan's do-not-repeat list first.
- An invented number (the 36 m lead) or formula: make it a gap and a question.
- A source told from memory (bounce as grass, but AFLCA18 is synthetic turf and a round ball; OUDE97 and PSU
  baseball; WOODS19 as a lone pick-up figure; a 21% handball figure; wrong ISSS authors, it is Gabrielsen 2004): open
  it and quote it.
- A researcher's file:line (off by 1-5): re-read each cited line.
- An unregistered code (ESPN2, ABC): register it first.
- A rule wrapped round his answer (`slots.json` HFF P1 said on other plans the high half-forward had "no job", under
  his contest code; removed 11 Dec): write only what he said.
- Crediting him a choice: `MatchMotion.gd:374` credits him with "Yes, both" for MOVE_QUIT, and `requirements.md:57`
  (FR-12) credits "director, 2026-12-05" with the near-side wing joining, while his WINGS words are only "yes usually
  theres a wing holding shape on the 'fat side', yorue right" (5 Dec 22:30; transcript 7431eeff, 11:30:48 UTC). The
  9 Dec 04:07 box repeated it ("the near wings join (your 5 Dec rule)"; transcript 13a6b2b8, 8 Dec 17:07 UTC). His
  words or nothing.
- Miscounting mids: the square holds the ruck and 3 mids (6-6-6, 4 in the square).
- The GF26 study's "Only centre bounces were bounced" (:557) contradicts its line 131.
- Bible 2.15, 2.17 and 2.39 still describe the log-first engine; his 5 Dec log ruling is newer, the conflict is
  unrecorded, and only he edits the bible.
- `goal-prompt.md:40` and `implementation-plan.md:90-92` misquote the commitment ruling: copy DIR-2026-12-05-COMMIT.
- A clean pick-up past the limit: the ball meeting his hands faster than 5 m/s (his run plus the ball's roll or drop
  toward him), or beyond arm's reach (0.835 m), stays loose (`numbers-sheet.md:69`; his "B. 5 m/s", 9 Dec 14:49,
  transcript 13a6b2b8, 03:49 UTC). The option he picked named "A full sprint onto it, a bouncing ball, or a sprint
  into an oncoming ball" as staying loose.
- 43 start, stop and turn motions per man per minute in the old view (an agent's count, 8 Dec 23:46; transcript
  13a6b2b8, 12:46:36 UTC): the N3 plan wakes only the players whose job an event names (`implementation-plan.md:286`).
- The 5 Dec session's faults: hand-keyed animation, ignoring the live game's tackles, engine changes without his OK
  (BRAKE 8 to 5), an unreported `--no-verify`.
- 25 GB of worktrees in a day: remove each when its PR lands.

## Learnings

Proven findings for this project live in `references/learnings.md`. Read it before using this skill; add to it only
what proved effective, with evidence.
