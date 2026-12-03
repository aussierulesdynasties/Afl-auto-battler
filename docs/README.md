---
command: intake:create-onboarding
verified: 516aeee29
sources: []
related:
  - operations/configuration.md
  - architecture/file-tree.md
---
# Aussie Rules Dynasties Documentation

Aussie Rules Dynasties (the repo is Afl-auto-battler) is a single-player, offline AFL coaching game: you coach one club through drafts, seasons, match days and off-seasons. It is a Godot 4.7 project written in GDScript, built for Android phones in portrait first, with Windows and Web builds beside it (`project.godot`, `export_presets.cfg`).

## Quickstart

1. **Install Godot 4.7.2**, the standard build (not .NET). CI pins this version in `GODOT_VERSION` in `.github/workflows/tests.yml`.
2. **Open the project.** In the editor, Import this folder's `project.godot` and press F5. From a shell, `godot --path .` starts the main scene, `res://scenes/Main.tscn` (`project.godot` `run/main_scene`).
3. **Fetch the private files if you need the 3D view.** A fresh clone has no MetaHuman files and no stadium models. `tools/epic_assets.sh fetch` and `tools/ground_assets.sh fetch` copy them in from a private repo, and you need read access to it ([EPIC_ASSETS.md](EPIC_ASSETS.md), [GROUND_ASSETS.md](GROUND_ASSETS.md)). The root README says the game needs no network access; a build without the ground models downloads them (F-011).
4. **Run tests.** `GODOT=<path to the Godot console binary> tools/run_tests.sh <suite>` imports the project and runs the named suites; `--quick` as the first argument skips the re-import and the extra checks. With no suite named it runs all 156 suites, which takes a long time. The script gives the suites a new user data folder on every run, and a safety guard stops the run before any suite if they would use another folder or a download host off this machine. One layer's smoke suite runs with `tools/test_layer.sh <unit|integration|e2e> --smoke --quick` ([configuration.md](operations/configuration.md#test-layers-and-the-safety-guard)). On a PC shared with other Godot runs, still give the command its own `APPDATA` folder for the import step ([afl-godot-tests skill](../.claude/skills/afl-godot-tests/SKILL.md)). [tests/README.md](../tests/README.md) maps suites to areas.
5. **Lint.** `pip install -r tools/lint/requirements.txt`, then `python3 -I tools/lint/lint.py` ([tools/lint/README.md](../tools/lint/README.md)). `tools/prepush.sh` runs the Godot-free checks CI runs first.

Builds, balance runs, audits on CI and every other script are in the Scripts table and Local dev setup of [operations/configuration.md](operations/configuration.md). There is one project: no sub-package has its own setup.

## Project structure

Game code is under `scripts/` (core, sim, state, ui), scenes under `scenes/`, the real-league data under `data/`, tests under `tests/` and developer tools under `tools/`. [architecture/file-tree.md](architecture/file-tree.md) maps the tree, the screens and where new code goes.

## Documentation index

### Architecture
- [File tree](architecture/file-tree.md): where each kind of code and data lives, the screen map and the layer rules.
- [Data model](architecture/data-model.md): the career held in `GameState`, the save file, settings and the read-only league data.
- [API reference](architecture/api-reference.md): every entry point from outside the game's code (the OS, the Web page, command-line scripts); there is no server.
- [External integrations](architecture/external-integrations.md): the outside services the game, CI and tools talk to, and the credentials each needs.

### Domain
- [User model](domain/user-model.md): the one actor (the coach on the device), what identifies "you" in a career, and the career states.
- [Features](domain/features.md): what the game does today, area by area.
- [Glossary](domain/glossary.md): the football words on screen and the code names behind them.

### Security
- [Security](security/security.md): what protects the player's data, the builds and the repo.
- [Authorization](security/authorization.md): the 25 operations and who may start them (anyone holding the device).

### Flows
- [User flow](flows/user-flow.md): how a coach moves between screens, through the `Router` autoload.

### Operations
- [Configuration](operations/configuration.md): project and player settings, environment switches, CI settings, build profiles, scripts and local setup.
- [Analytics events](operations/analytics-events.md): the game sends no analytics; the one telemetry sender is an editor addon.

### Intake records
- [Findings](intake-findings.md): every issue intake found (F-001 onward), with severity, status and tests.
- [Existing docs](intake-existing-docs.md): the docs the project already had, mapped to these topics and checked against the code.
- [Checklist](intake-checklist.md): intake's progress, item by item, with the evidence for each.
- `docs/intake-findings-restricted.md` is a local, git-ignored file. It holds the reproduction detail for security findings and is not in the repo, so it is not linked here. Keep a copy wherever intake ran.

### Owner docs

Written by the project before intake. Intake never edits them; a wrong claim is a finding in [intake-findings.md](intake-findings.md).

Checked claim by claim:
- [README.md](../README.md) (root): owner-written; open findings F-001, F-002, F-003, F-004, F-005, F-006, F-007, F-008, F-009, F-011, F-012
- [CLAUDE.md](../CLAUDE.md): owner-written; open findings none
- [DESIGN_BIBLE.md](DESIGN_BIBLE.md): owner-written; open findings F-018
- [DIRECTOR_BIBLE.md](DIRECTOR_BIBLE.md): owner-written; open findings F-016, F-017, F-050
- [DESIGN.md](DESIGN.md): owner-written; open findings F-010, F-013, F-043
- [TODO.md](TODO.md): owner-written; open findings none
- [RATING_REBUILD.md](RATING_REBUILD.md): owner-written; open findings none
- [MATCH_VIEW.md](MATCH_VIEW.md): owner-written; open findings none
- [LEAGUE_BALANCE.md](LEAGUE_BALANCE.md): owner-written; open findings none
- [DRAFT_EVALUATION.md](DRAFT_EVALUATION.md): owner-written; open findings none
- [COMPETITIVE_BALANCE.md](COMPETITIVE_BALANCE.md): owner-written; open findings F-014
- [SYSTEM_REALITY_AUDIT.md](SYSTEM_REALITY_AUDIT.md): owner-written; open findings F-015
- [DESIGN_AUDIT.md](DESIGN_AUDIT.md): owner-written; open findings none
- [systems/README.md](systems/README.md): owner-written; open findings none
- [systems/FOOTBALL_DNA.md](systems/FOOTBALL_DNA.md): owner-written; open findings none
- [systems/HISTORICAL_STARTS.md](systems/HISTORICAL_STARTS.md): owner-written; open findings none
- [systems/OVAL3D_ANIMATION.md](systems/OVAL3D_ANIMATION.md): owner-written; open findings none
- [systems/RELATIONSHIPS.md](systems/RELATIONSHIPS.md): owner-written; open findings none
- [systems/STATS_AND_AWARDS.md](systems/STATS_AND_AWARDS.md): owner-written; open findings none
- [RULE_ENFORCEMENT_HOOKS.md](RULE_ENFORCEMENT_HOOKS.md): owner-written; open findings none
- [HANDOFF_github_ci.md](HANDOFF_github_ci.md): owner-written; open findings none
- [EPIC_ASSETS.md](EPIC_ASSETS.md): owner-written; open findings none
- [GROUND_ASSETS.md](GROUND_ASSETS.md): owner-written; open findings none
- [ITCH_BUILDS.md](ITCH_BUILDS.md): owner-written; open findings none
- [ITCH_UPLOAD.md](ITCH_UPLOAD.md): owner-written; open findings none
- [VISUAL_STYLE_GUIDE.md](VISUAL_STYLE_GUIDE.md): owner-written; open findings none
- [DATA_SOURCES.md](DATA_SOURCES.md): owner-written; open findings none
- [tests/README.md](../tests/README.md): owner-written; open findings none
- [tools/audit/README.md](../tools/audit/README.md): owner-written; open findings none
- [tools/balance/README.md](../tools/balance/README.md): owner-written; open findings none
- [tools/lint/README.md](../tools/lint/README.md): owner-written; open findings none
- [tools/inspect/README.md](../tools/inspect/README.md): owner-written; open findings none
- [tools/fault_scan/README.md](../tools/fault_scan/README.md): owner-written; open findings none
- [tools/state_leagues/README.md](../tools/state_leagues/README.md): owner-written; open findings none

Checked for broken paths only:
- [Project skills](../.claude/skills/) (`afl-*/SKILL.md`, 10 files): owner-written; open findings none
- [Agent briefs](../.claude/agents/) (3 files): owner-written; open findings none

Listed, not checked (rulings, plans, dated evidence and archives); the full list is in [intake-existing-docs.md](intake-existing-docs.md):
- Roadmap side files: [TODO_MERGED.md](TODO_MERGED.md), [TODO_RULINGS.md](TODO_RULINGS.md)
- Dated evidence and measurements: the `*_EVIDENCE_*.md` files, [KEY_MATCHUPS_AUDIT_2026-10-06.md](KEY_MATCHUPS_AUDIT_2026-10-06.md), [DRAFT_COMPRESSION.md](DRAFT_COMPRESSION.md), [PHONE_3D_BUDGET.md](PHONE_3D_BUDGET.md)
- 3D plans and art standards: the `3D_*.md` files, [MCG_STANDARD.md](MCG_STANDARD.md), [MCG_ERAS.md](MCG_ERAS.md), [CREDITS_3D.md](CREDITS_3D.md)
- Research and team notes: [GENRE_ENJOYMENT_RESEARCH.md](GENRE_ENJOYMENT_RESEARCH.md), [CI_RUNNER.md](CI_RUNNER.md), [agents/](agents/), [research/](research/), [brainstorms/](brainstorms/)
- Handoffs, faults and capture notes: [handoff/](handoff/), [faults/](faults/), [captures/](captures/)
- Archived docs: [archive/](archive/)
- Ground build notes: [tools/grounds/](../tools/grounds/)
- Asset notes: [assets/audio/](../assets/audio/) and the other asset READMEs

## Where to start

1. The quickstart above, to get the game and one suite running.
2. [DESIGN_BIBLE.md](DESIGN_BIBLE.md), the sections that bear on your work: it decides what the game is.
3. [CLAUDE.md](../CLAUDE.md), the working rules for every session.
4. [architecture/file-tree.md](architecture/file-tree.md), then [domain/features.md](domain/features.md) and [domain/glossary.md](domain/glossary.md).
5. [flows/user-flow.md](flows/user-flow.md) and [architecture/data-model.md](architecture/data-model.md).
6. [operations/configuration.md](operations/configuration.md) and [tests/README.md](../tests/README.md) before you change a setting or a test.
7. [intake-findings.md](intake-findings.md) for the known issues in the area you are about to touch.

## Accuracy audit

2026-12-03, at commit 516aeee29.

- Every link in this file was checked to exist with a script that resolves each relative target from `docs/`. Folder links (`agents/`, `research/`, `archive/` and the rest) point at folders that exist.
- Commands: `tools/run_tests.sh` and its `--quick`, `GODOT` and suite arguments are taken from the script's header and option parsing; the Godot version from `GODOT_VERSION` in `.github/workflows/tests.yml`; the main scene from `project.godot` `run/main_scene`; lint from `tools/lint/README.md` and the "Install gdlint" step in tests.yml; `tools/prepush.sh` from its header; the asset fetch commands from the root README and the top of `tools/run_tests.sh`. `bash tools/list_suites.sh` listed 156 suites, and `python3 -I tools/lint/lint.py --list` named 16 rules ending in gdlint. No Godot suite was run, at the owner's direction, because `tools/run_tests.sh` fetches private assets and writes Godot's shared user folder; the test command is grounded in the script and in CI instead.
- No build or signing command is shown here. Builds are left to [operations/configuration.md](operations/configuration.md).
- Owner docs and their finding ids come from the inventory in [intake-existing-docs.md](intake-existing-docs.md) and the `Location:` lines in [intake-findings.md](intake-findings.md); F-043 and F-050 were raised after the inventory and are added to `DESIGN.md` and `DIRECTOR_BIBLE.md`.
- Human-voice pass made by hand; the human-voice command is not available here.
- Findings raised: none.

2026-12-03 (intake:testing-setup). The Run tests step said to set `APPDATA` so suites' saves don't collide; `tools/run_tests.sh` now sets it per run for the suites (F-059), so the step says that and names the layer smoke command. Checked against `tools/run_tests.sh` and `tools/test_layer.sh`.
