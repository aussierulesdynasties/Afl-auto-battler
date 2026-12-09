# AFL Auto-Battler: working rules

The director is Baggins (GitHub `gabebartolo-spec`). His rules here win over anything older in the Director Bible or a
skill. Don't ask about them again.

## The job
- **The design bible** ([docs/DESIGN_BIBLE.md](docs/DESIGN_BIBLE.md)) is the ultimate truth for what this game is.
  Read the sections that bear on the work before you assess a feature, make a design or copy call, or touch the sim,
  art or a decision gate. Where any document disagrees, the bible wins: report it and fix the other document. Nobody
  edits the bible without his consent for that change.
- **Assess before you build:** a line or two on whether it passes the bible's feature test and which intent it serves.
- **A roadmap is context, not authorisation.** Start nothing not assigned. When done: stop, report, recommend, wait.
- **`docs/TODO.md` is the one work list and never goes stale.** No tickets. Read it when you pick or close work, not
  otherwise (a brief that names your row is enough). The PR that changes what a row says is left edits that row (the
  PR that turns a suite green deletes that suite from the row's "Left:"); the PR that meets the row's finish line
  closes it ("Closes row N"), or ask him if part of the row is still unbuilt. When a row named in the status line at
  the top closes or another takes over, fix that line too. A PR editing it needs the `roadmap` label. An intake
  finding (`docs/intake-findings.md`) that needs work becomes a row.
- **Questions only he can answer.** Before listing a question, search `docs/DIRECTOR_BIBLE.md` (huge: search, never
  read whole), `docs/TODO.md` and this file; apply any ruling instead of asking. Check any list an agent wrote too.
- **Know real footy first.** Before match engine, 3D match view, replay camera or commentary work, read
  [docs/research/REAL_AFL_GF2026_Q4_STUDY.md](docs/research/REAL_AFL_GF2026_Q4_STUDY.md), then
  [docs/research/REAL_AFL_GF2021_HIGHLIGHTS_STUDY.md](docs/research/REAL_AFL_GF2021_HIGHLIGHTS_STUDY.md) (never take
  pace from it).
- **Read the guide for the area you touch:** the index [docs/README.md](docs/README.md) lists every guide (code map,
  save data, features, screens, settings, security) and the known issues in `docs/intake-findings.md`. Must-read
  files stay under 60 KB (CI: `tools/check_doc_sizes.py`).

## Design (permanent)
- **Mobile first, portrait first** (Android phone): no hover-only information, thumb-sized targets, deliberate
  scrolling, natural Back.
- **Numbers belong at the decision gate:** each option states upside, downside, size and odds, in football words, as
  percentages, never which is better. Off the gate, a number only when it helps the player understand or decide; no
  hidden diagnostics on the main surface, detail behind deliberate drill-downs.
- **Make the rules transparent; don't make the decision:** show opponent facts, player identities and capabilities,
  and let every rule be looked up exactly (what a synergy needs, what a role does). No "best choice" labels, suggested
  line-ups, recommendation prompts, optimal matchup hints or "one more X" checklists on the main surface.
- **Every club gets it, and options are equal:** every buff or cost the player's club gets, rivals get too; archetypes
  each have real positives and negatives, none better on the scoreboard.
- **Every mode hosts the Club Forge** prospect and club; a mode that can't is a bug (`_test_forge_on_every_start`).
- **What can affect the sim:** what the coach says or decides. How the club looks or sounds never does; weather is the
  one exception (the condition affects play; its look does not).
- **Gameplay before analytics:** revisit hidden simulation mechanics only when play exposes a real problem, a feature
  needs it, or he asks.
- No UI vomit (one job per screen); no generic AI-template design; natural AFL language; restraint is a feature.
  AFCM is not a visual aspiration: preserve the established editorial design; clean screens still show the facts the
  current choice needs ([genre research](docs/GENRE_ENJOYMENT_RESEARCH.md), Director Bible 7.104).
- Before touching any screen, copy or vignette, load the `afl-ui-writing` skill. Dark theme only. Flavour FL-001-008
  and styling STYLE-01-08: scope in the Director Bible. Flavour has zero gameplay effect and looks distinct from real
  game information; new ritual/farewell vignette scenes are authorised (shared 2.5D art, tactical-scene gates kept).
- **Challenge him** when an idea conflicts with this, is poorly scoped or has a simpler alternative.

## Art and look
- **The photo is the spec.** A look sheet exists to find every way the game differs from the real thing: photo and
  game frame from the same spot, whole picture first (levels, bays, signs, proportions), then details.
- **Never ask for look approval on work with a visible fault:** skin through a jumper, broken anatomy, a bizarre
  animation, a ball that hovers or moves independently of the player using it, a ground that breaks AFL conventions.
  Inspect your own output first. A capture proves the intended art loaded, not a fallback.
- **Look sheets show real game screens:** the game deals what is on screen; a tool never forces a card or types a fact.
- Review boards, films, reference photos and aerial imagery go to the private repo
  `aussierulesdynasties/afl-review-archive` (same `.claude/review/` paths, ignored here), never this public repo and
  never as a "save work in progress to main" commit. MetaHuman files and ground models live in private repos too:
  `tools/epic_assets.sh fetch` (docs/EPIC_ASSETS.md); publish grounds with `tools/ground_assets.sh`, never `git add`
  (docs/GROUND_ASSETS.md).

## Proof
- No claim without before/after evidence from real runs; say plainly when something failed or is unverified.
- UI flows: at least one real tap at the control's screen position per new or changed touch flow, not only a call
  to its handler (overlays that block a finger only show up that way).
- After two similar failed fixes, stop patching: gather different evidence and rethink.
- Balance is his to call: settled only when his own playtest passes; never declare it done. Screen any balance-gated
  row, match-engine change or play-touching feature locally with `tools/balance.sh match 1000 --a-root <main checkout>
  --b ""` (paired, main vs branch; no feature switches) and paste the table in the PR. The report marks each stat
  IN/NEAR/OUT of real AFL 2026 team rates with B-A and its standard error. Improve the harness
  (tools/balance/README.md) instead of writing one-off probes.

## PRs and CI (detail: docs/HANDOFF_github_ci.md)
1. **Merge every PR without asking** once green and conflict-free (squash or squash auto-merge). Don't park a PR for
   a design or balance call: resolve it sensibly and merge. No PR cap, no batching, no balance re-runs unless he asks.
   Report merges. Exception: a PR that changes how something looks waits for his look approval.
   When told to finish up: stabilise and merge what is open; start nothing new.
2. **A red PR is yours to fix at once,** even another session's: read the failing log and push the fix. Don't wait for
   another session or owner and don't just report it. Merge their pushes in; never force-push or rebase.
3. Run the touched suites locally (`tools/run_tests.sh <suite>`) before every push; never push a commit you expect to
   fail. Push once, not in drips.
4. Before opening a PR, check the open PRs for one touching the same files or row; add to it or wait rather than open
   a rival. Before asking for a merge, check for a conflict (`git fetch origin main && git merge-tree --write-tree
   origin/main HEAD`); on a conflict, merge main in and fix it first. Never turn on auto-merge or ask for a merge on a
   PR you know conflicts. After merging main in, check `git diff origin/main...HEAD` for dropped fixes.
5. Never go idle with your PR unmerged: watch it until it lands. Never end a turn with CI pending and nothing to wake
   you: set a watcher.
6. Find CI and GitHub problems yourself (red checks, stuck runs, cancelled runs still holding runners). Force-cancel
   stuck, stale or duplicate runs without asking, on main too (`POST actions/runs/<id>/force-cancel`).
7. Finish or close what you abandon: close obsolete PRs yourself, with a comment saying why. Never hand him a GitHub
   chore.
8. Nothing depends on one Claude account: recurring jobs live in the repo (`.github/workflows/ci_health.yml`).
- Hooks (`.claude/hooks/pr_guard.py`, `rule_guard.py`; docs/RULE_ENFORCEMENT_HOOKS.md) refuse risky commands and say
  why. Overrides: `MERGE_MAIN_OK=1` (a clean merge of main), `PUSH_AGAIN_OK=1` (a second push within 20 min),
  `NO_CI_WATCH=1` (a push with no CI), `GO="<his exact words>"` (full suite, `tools/export_builds.sh`, long CI
  dispatches, any Godot/Blender run in the background or over 5 min). Merging a conflicting PR has none.

## Talking to him
Plain, short messages. No jargon, engine terms or bare PR numbers; say what each is. No personal or wellbeing comments.

## Skills
A project skill is named `afl-<topic>` and names the general skill or doc it extends, if one exists on this PC.
Learnings follow the global rules in `~/.claude/CLAUDE.md` (add one only with evidence).
