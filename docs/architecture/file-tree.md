---
command: intake:document-file-tree
verified: 81ae196c1
sources:
  - project.godot
  - export_presets.cfg
  - scenes/*.tscn
  - scripts/core/Router.gd
  - scripts/core/Datasets.gd
  - tools/list_suites.sh
  - tools/test_layer.sh
related:
  - architecture/data-model.md
  - architecture/external-integrations.md
  - architecture/api-reference.md
  - domain/features.md
  - operations/configuration.md
  - README.md
  - system-description.md
---
# File Tree

Aussie Rules Dynasties is a Godot 4.7 game written in GDScript. This map shows where each kind of code and data lives, how Godot turns the layout into screens, and where new work goes. Generated and vendored paths are left out.

**Sources of truth (read these if this doc and the repo disagree):**
- `scripts/core/Router.gd::SCENES`: every screen key and its scene
- `project.godot`: the main scene, the autoloads, the enabled plugins and the renderer
- `export_presets.cfg`: what each build ships and leaves out
- `tools/list_suites.sh`: what counts as a test suite

> Related owner docs: [DESIGN.md](../DESIGN.md) section 6 is an older, shorter layout (see F-043). [tests/README.md](../../tests/README.md) owns the test harness and CI sharding. [GROUND_ASSETS.md](../GROUND_ASSETS.md) and [EPIC_ASSETS.md](../EPIC_ASSETS.md) cover the files fetched from private repos. [RULE_ENFORCEMENT_HOOKS.md](../RULE_ENFORCEMENT_HOOKS.md) covers the agent hooks, and [HANDOFF_github_ci.md](../HANDOFF_github_ci.md) the workflows.

## Annotated directory tree

```
project.godot             engine config: main scene, 7 autoloads, plugins, renderer, portrait lock
export_presets.cfg        5 export presets (Android, Windows Desktop, Web, Android 3D probe, Android with 3D)
icon.svg.import           import sidecar with no icon.svg beside it (F-043)
README.md, CLAUDE.md      owner docs: the project overview and the working rules for agents
.gitignore                ignores .godot/, builds/, review captures, *.blend, ground textures Godot extracts
.gitattributes            LF for .gd .sh .md .json .txt; *.hist binary
scenes/                   20 screen scenes, one Control root each, script in scripts/ui/
scripts/
  core/                   28 scripts: data loading, navigation, layout, audio, shared text helpers;
                          6 of the 7 autoloads live here
  sim/                    119 scripts, every one a class_name: the match engine, ratings,
                          season, draft, contracts, relationships and story decks
    brain/                The players' brain (footballing-brain): BrainRules.gd reads data/brain/
                          and refuses a line with no source (N1); BrainData.gd, one match's frozen
                          copy of it and the grounds; BrainGround.gd, the ground at its real size;
                          BrainBall.gd, the one ball; BrainMovement.gd, a man's body at no more
                          than his rated top speed; BrainCentreSetup.gd, the legal setup before
                          a centre throw (N3, steps 2-5); BrainWorld.gd, the 36 men, the ball and
                          the clock over time, with BrainLog.gd and BrainView.gd (step B);
                          BrainRuckContest.gd, the throw and the rucks' hit (C1); BrainTap.gd,
                          the winner's tap from his palm, push and body (C2); BrainPlayer.gd,
                          one man's mind: his job, why, and where it sends him (C3);
                          BrainDNA.gd, one match's DNA table: what each man holds, his boosts;
                          BrainBodies.gd, solid bodies: two men stop at shoulder width
  state/                  20 scripts: the career in progress (GameState autoload), the save file,
                          rollovers and career-level records
  ui/                     81 scripts: the 20 screen scripts (Main.gd and 19 *Scene.gd),
                          shared widgets (UiKit.gd), panels and sheets
    match/                62 scripts plus 24 shader files: the 2D match view, the 3D oval
                          (Oval3D*.gd, oval3d_*.gdshader) and the vignettes (*Vignette.gd)
    stats/                7 scripts: the stats hub's tables and ladder
data/                     32 CSVs (each with a "keep" .import) and JSON tables read at runtime
  legacy/                 older real seasons (1990, 2000, 2010, 2020 sets, by year and decade)
                          and era tables (fixtures, kits, rules, heights)
  state_leagues/          VFL, SANFL and WAFL 2026 data (built by tools/state_leagues/)
  stories/, tales/, arcs/ story card decks and season, career and coach story text
  relations/              ambitions, bonds, agendas, factions, opinion modifiers, temperaments and how they turn
  brain/                  what each position does in each phase of play, a source on every line
                          (sources, body, phases, slots, jobs, on_ball, adjust; checked by
                          tools/validate_data.py check_brain_rules)
  histories/              4 premade league histories (.hist, binary), shipped through include_filter
  raw/                    source tables the Python tools read (fixtures, standings, attendance)
  research/               research CSV; Godot ignores it (.gdignore)
assets/
  audio/                  crowd and "feel" sound effects; music/ holds only a README
  fonts/                  6 TTF faces and 3 licence files
  honours/                award and medal art, honours.json and a tint shader
  oval3d/                 3D match models, clips and textures; part of it is left out of
                          the 2D builds (see Gotchas)
  shaders/                the screen wipe shader (transition.gdshader)
  ui/                     app icon, boot splash, badge parts, culture icons, model renders
  vignette/               figure sheets and the figure and grade shaders for vignettes
  grounds/                stadium models: only Godot's .import files are in git
addons/                   vendored plugins: openvat_animated, sky_3d (debug_draw_3d removed, F-058)
tests/                    the suite runners (run_<name>_tests.gd), their test bodies
                          (test_<name>.gd), helpers (tap.gd, functions_ran.gd, brain_kit.gd: what
                          the four centre ball-up suites share), the session safety guard
                          (safety_guard.gd), fixtures/ (old saves,
                          a 1989 dataset), screens/ (screen walk-through scripts), floor_deltas/
tools/                    work outside the game (in no build but Android 3D probe): run_tests.sh, CI,
                          data builders, balance and audit harnesses, art and 3D pipelines (below)
docs/                     owner docs and intake docs; Godot ignores it (.gdignore)
captures/                 committed screen captures; Godot ignores it (.gdignore)
.github/
  workflows/              15 workflows: Tests, Web build, Nightly long suites, Audit, Capture,
                          Run on GitHub, CI health check, repo and roadmap upkeep, ground checks
  actions/                2 composite actions: epic-assets, godot-import-cache
  hygiene/                retire_branches.tsv, the branch list Repo hygiene reads
.claude/
  hooks/                  pr_guard.py and git_guard.py (wired in settings.json), rule_guard.py (unwired), install_godot.sh
  skills/                 10 project skills (afl-*)
  agents/                 3 agent definitions
  settings.json           the project's Claude Code settings and hooks
```

### tools/

| Folder or file | Role |
|---|---|
| `run_tests.sh`, `list_suites.sh`, `select_suites.py`, `ci_shards.py`, `ci_shards.txt`, `plan_ci_shards.py`, `ci_long_suites.txt`, `ci_needs_3d.txt`, `ci_suite_timings.json` | run the suites locally and split them across CI shards |
| `test_layer.sh` | the test:unit, test:integration, test:e2e and test:all entry points: picks a layer's suites and runs them through `run_tests.sh` ([configuration.md](../operations/configuration.md#test-layers-and-the-safety-guard)) |
| `test_run_tests.sh`, `test_safety_guard.sh` | self-tests: the runner fails a test that never ran; the safety guard passes a local run and stops a non-local one |
| `prepush.sh`, `hooks/pre-push` | the Godot-free checks CI runs first, before a push |
| `ci_preflight_compile.sh`, `ci_preflight_compile.gd` | compile check of every test runner with Godot before the CI shards start |
| `lint/` | static rules that need no Godot (copy voice, boundaries, autoload reach, gdlint); its own `requirements.txt` |
| `audit/` | headless seeded audits, `<name>_impl.gd`, started by `audit/run_audit.gd` |
| `balance/`, `balance.sh` | the local balance harness and its real AFL reference numbers |
| `perf/` | performance probes, including the `Oval3DPhone.tscn` second main scene |
| `visual/` | capture scripts for screens, vignettes and the match view |
| `brain/` | the brain's pictures: `draw_brain_log.gd` draws a position log from above; `film_brain_centre.gd` plays one centre ball-up and films it at real pace, the whole ground beside the 40 m round the ball; `dna_pulls.gd` counts how often each DNA's thing is done with its pull and without, in the same moments, to set each pull to 12 for 10 |
| `grounds/`, `ground_packs/`, `fault_scan/`, `inspect/`, `ground_assets.sh`, `ground_assets.lock` | the stadium pipeline: build, pack, scan, fly-through inspector, private-repo fetch |
| `kits/`, `oval3d/`, `audio/`, `typeface/`, `bugbash3d/` | guernsey, 3D crowd and player, sound, font and 3D bug-bash tools |
| `epic_assets.sh`, `epic_assets.lock`, `epic_purge.sh`, `check_epic_files.py` | the MetaHuman fetch from the private repo and the guard that keeps those files out |
| `legacy_1990s/`, `legacy_2000s/`, `legacy_2010s/`, `legacy_2020s/`, `legacy_fixtures/`, `histories/`, `state_leagues/`, `wheelo/`, `attendance/`, `scrape_afltables.py`, `build_*.py`, `validate_data.py` | data builders and checks for `data/` |
| `sim_harness.py`, `intake_harness.py`, `ratings_check.py` | Python mirrors and checks of the ratings and the draft class |
| `bump_version.py`, `check_version.py`, `web_texture_packs.py`, `check_export_data.sh`, `check_android_permissions.py` | versioning and build checks |
| `roadmap_close.py`, `roadmap_batch.sh`, `ci_health.py`, `pr_conflicts.py` | scripts the upkeep workflows run |
| `ci_runner/` | one script that sets up self-hosted GitHub runners in WSL |
| `output/` | one coach-arcs story log; its purpose beyond that is unknown |

## Godot structure convention

There is no file-based routing. Godot finds code in three ways, and the project adds one map of its own.

| Convention | Meaning | Example in repo |
|---|---|---|
| Main scene | The first scene Godot opens | `run/main_scene` in `project.godot` is `res://scenes/Main.tscn` |
| Autoload | A script Godot instantiates once at boot, reachable by name everywhere, loaded in the listed order | `WebPacks`, `ScreenLayout`, `GameDB`, `GameState`, `MusicManager`, `ScreenTransition`, `Router` |
| `class_name` | Registers a global class, so other scripts name it without a path | 273 of the 301 scripts under `scripts/`, every script in `scripts/sim/` |
| `res://` path | A scene or script loaded by path | `scripts/core/ScreenTransition.gd::SHADER` preloads `res://assets/shaders/transition.gdshader` |
| Screen key | `Router.go(key)` opens the scene the key maps to; an unknown key is taken as a scene path | `scripts/core/Router.gd::SCENES`, `scripts/core/Router.gd::go` |
| Thin scene | Each screen `.tscn` is a single full-rect `Control` node with its script attached; the script builds the rest in code | `scenes/HubScene.tscn` holds one node and `scripts/ui/HubScene.gd` |
| `.gdignore` | Godot skips the folder | `docs/`, `captures/`, `.claude/`, `data/research/`, `tools/grounds/` and 7 others |

The autoloads, in boot order:

| Autoload | Script | Job |
|---|---|---|
| `WebPacks` | `scripts/core/WebPacks.gd` | mounts the browser build's texture pack before anything else compiles |
| `ScreenLayout` | `scripts/core/ScreenLayout.gd` | device-independent UI scale and safe areas |
| `GameDB` | `scripts/core/GameDB.gd` | reads the season data once (`scripts/core/GameDB.gd::reload`) |
| `GameState` | `scripts/state/GameState.gd` | the career in progress |
| `MusicManager` | `scripts/core/MusicManager.gd` | menu music (the playlist is empty on purpose) |
| `ScreenTransition` | `scripts/core/ScreenTransition.gd` | the wipe and the loading cover |
| `Router` | `scripts/core/Router.gd` | screen navigation with a back stack |

### Screen map

| Router key | Scene | Script |
|---|---|---|
| `main` | `scenes/Main.tscn` | `scripts/ui/Main.gd` |
| `draft` | `scenes/DraftScene.tscn` | `scripts/ui/DraftScene.gd` |
| `hub` | `scenes/HubScene.tscn` | `scripts/ui/HubScene.gd` |
| `match` | `scenes/MatchScene.tscn` | `scripts/ui/MatchScene.gd` |
| `preview` | `scenes/MatchPreviewScene.tscn` | `scripts/ui/MatchPreviewScene.gd` |
| `stats` | `scenes/StatsHubScene.tscn` | `scripts/ui/StatsHubScene.gd` |
| `list` | `scenes/ListScene.tscn` | `scripts/ui/ListScene.gd` |
| `scouting` | `scenes/ScoutingScene.tscn` | `scripts/ui/ScoutingScene.gd` |
| `selection` | `scenes/SelectionScene.tscn` | `scripts/ui/SelectionScene.gd` |
| `offseason` | `scenes/OffseasonScene.tscn` | `scripts/ui/OffseasonScene.gd` |
| `training` | `scenes/TrainingScene.tscn` | `scripts/ui/TrainingScene.gd` |
| `staff` | `scenes/StaffScene.tscn` | `scripts/ui/StaffScene.gd` |
| `coaching` | `scenes/CoachingScene.tscn` | `scripts/ui/CoachingScene.gd` |
| `season_review` | `scenes/SeasonReviewScene.tscn` | `scripts/ui/SeasonReviewScene.gd` |
| `forge` | `scenes/ClubForgeScene.tscn` | `scripts/ui/ClubForgeScene.gd` |
| `preseason` | `scenes/PreSeasonScene.tscn` | `scripts/ui/PreSeasonScene.gd` |
| `almanac` | `scenes/AlmanacScene.tscn` | `scripts/ui/AlmanacScene.gd` |
| `press` | `scenes/PressScene.tscn` | `scripts/ui/PressScene.gd` |
| `interview` | `scenes/InterviewScene.tscn` | `scripts/ui/InterviewScene.gd` |
| `merger_cut` | `scenes/MergerCutScene.tscn` | `scripts/ui/MergerCutScene.gd` |

Every file in `scenes/` has a key, and every key has a file. Screen flow is documented in the user-flow doc when it exists.

### Layers and the rules that hold them apart

- `scripts/core` loads data and runs app services. `scripts/sim` holds the rules of football and the club. `scripts/state` holds the career and the save. `scripts/ui` draws.
- `tools/lint/boundaries.py::BANNED` stops named calls from reaching the sim and state: for example, no script in `scripts/sim` or `scripts/state` may name `PlayerRelations`, and `MatchSim.gd` may not read coaches or old club lines. `tools/lint/boundaries.py::EXEMPT` lists the one exception.
- `tools/lint/autoload_reach.py` stops a script run with `godot --script` (every test runner, audit and capture) from naming an autoload, or a class that reaches one, at compile time. Such scripts load those classes by path after the first frame.

## Where new code goes

| You are adding... | Put it in... | Notes |
|---|---|---|
| A new screen | `scenes/<Name>Scene.tscn` (one `Control` root) and `scripts/ui/<Name>Scene.gd` | Add its key to `scripts/core/Router.gd::SCENES`; a slow screen can get a loading line in `scripts/core/Router.gd::LINES`. Load the `afl-ui-writing` skill first (CLAUDE.md) |
| A widget or panel shared across screens | `scripts/ui/` | Shared styling and widgets live in `scripts/ui/UiKit.gd` |
| Match view, 3D oval or vignette code | `scripts/ui/match/` | Its shaders sit beside the scripts, not in `assets/shaders/` |
| A football or club rule | `scripts/sim/<Name>.gd` with a `class_name` | Check `tools/lint/boundaries.py::BANNED` before reading presentation data from the sim |
| Career state or a save field | `scripts/state/` | `scripts/state/GameState.gd` holds the career; `scripts/state/CareerSave.gd` writes the file. A save change gets the W7 review (`afl-lifecycle-review` skill) |
| Data read at runtime | `data/` | A new CSV needs a `.import` with `importer="keep"`, or the exported build drops it (`scripts/core/GameDB.gd` header, `tools/check_export_data.sh`). A file per dataset goes in `scripts/core/Datasets.gd::_TABLE` |
| Story or relationship text | `data/stories/`, `data/tales/`, `data/relations/` | Read through constants such as `scripts/sim/StoryDeck.gd::DIR` and `scripts/sim/Bonds.gd::PATH` |
| A test suite | `tests/run_<name>_tests.gd`, usually with `tests/test_<name>.gd` | Found by `tools/list_suites.sh`; no list to edit. CI places it on a shard by itself (tests/README.md) |
| A long seeded measurement | `tools/audit/<name>_impl.gd` | Run by `tools/audit/run_audit.gd`, or on GitHub through `audit.yml` |
| A static source rule | `tools/lint/<rule>.py` | Register it in `lint.py` and test it in `test_lint.py` (tools/lint/README.md) |
| A capture or review tool | `tools/visual/` | Run on GitHub through `capture.yml` |
| Art | `assets/<kind>/` | Ground models and MetaHuman files never go in git (see Gotchas) |

## Config files

| File | Purpose |
|---|---|
| `project.godot` | Name, version (`config/version`), main scene, autoloads, portrait lock (`window/handheld/orientation`), low-processor mode and 60 fps cap, enabled plugins, oval shader globals, renderer per platform |
| `export_presets.cfg` | Five presets. Each ships `data/histories/*.hist` and leaves out `docs/`, `tests/` and the debug and OpenVAT addons. The three 2D presets also leave out `tools/`, `assets/grounds/` and the heavy `assets/oval3d/` files. The two 3D Android presets keep the grounds' `.bin` seat files, and "Android with 3D" still leaves out `tools/` |
| `.gitignore` | Build output, `.godot/`, review captures, Blender files, extracted ground textures |
| `.gitattributes` | Line endings (LF) and binary `.hist` |
| `assets/grounds/.gitignore` | Keeps everything but `.import` files out of `assets/grounds/` |
| `tools/ci_shards.txt` | Which suites each CI shard runs |
| `tools/lint/gdlintrc`, `tools/lint/gdlint_baseline.txt` | gdlint settings and its accepted baseline |
| `tools/ground_assets.lock`, `tools/epic_assets.lock` | The pinned private-repo files to fetch |
| `.claude/settings.json` | Claude Code settings, wiring `pr_guard.py` and `git_guard.py` |

## Gotchas for implementers

- **Files from private repos.** `assets/grounds/` holds only `.import` files in git; `tools/ground_assets.sh` fetches the models. MetaHuman files come through `tools/epic_assets.sh` and must never be committed. A fresh clone has no stadium models.
- **`.uid` sidecars.** Every `.gd` and `.gdshader` file under `scripts/` and `tests/` has a `.uid` file beside it. Godot 4 writes them; move or delete them together with their file.
- **CSV import mode.** A CSV left on Godot's default translation importer works in the editor and in tests but is missing from an exported build.
- **What a build leaves out.** Code under `tests/` is in no build, and `tools/` is in none but the "Android 3D probe", so game code must not load from there. The `perf_probe` main scene points into `tools/perf/`.
- **Autoloads and `godot --script`.** A test or audit entry script compiles before the autoloads exist; naming `GameDB` or a class that reaches it fails, and Godot hangs.
- **Two shader homes.** Screen-wide and vignette shaders live in `assets/`; the 3D oval's shaders live in `scripts/ui/match/`.
- **Ignored folders.** Godot skips folders with a `.gdignore`, so nothing under `docs/`, `captures/` or `tools/grounds/` can be loaded with `res://`.
- **Stale layout notes.** `docs/DESIGN.md` section 6 names `icon.svg`, which was deleted, and only a small part of today's tree (F-043). The `project.godot` header says it targets iOS, and no iOS preset exists (F-042).

## Accuracy audit

2026-12-03, at 81ae196c1. Every path in the tree and tables was checked against `git ls-files`. Counts come from listing each folder. The screen map was compared line by line with `scripts/core/Router.gd::SCENES` and with each `.tscn`'s single node and script path. The autoload list and order, the presets' include and exclude filters, the `.gdignore` folders and the CSV import mode were read from the files themselves. Each placement row matches an existing example of the kind. The purpose of `tools/output/` is unknown. Findings raised: F-042, F-043.

2026-12-03 (intake:testing-setup). Added the test trees this item created: `tests/safety_guard.gd` in the tree, and `tools/test_layer.sh` and `tools/test_safety_guard.sh` (with the existing `tools/test_run_tests.sh`) in the tools table. Checked with `git status` and `ls`. Findings raised: none.
