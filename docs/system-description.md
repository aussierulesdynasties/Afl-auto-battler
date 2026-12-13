---
command: intake:create-system-description
verified: f10382166
sources:
  - project.godot
  - export_presets.cfg
  - scripts/core/Router.gd
  - scripts/state/GameState.gd
  - scripts/state/CareerSave.gd
  - scripts/sim/Season.gd
  - scripts/sim/MatchSim.gd
  - scripts/ui/match/GroundPacks.gd
related:
  - architecture/file-tree.md
  - architecture/data-model.md
  - architecture/api-reference.md
  - architecture/external-integrations.md
  - domain/features.md
  - domain/user-model.md
  - domain/glossary.md
  - security/security.md
  - security/authorization.md
  - flows/user-flow.md
  - operations/configuration.md
  - operations/analytics-events.md
---
# System Description

Aussie Rules Dynasties is a single-player, offline AFL coaching game in which one person coaches one club through drafts, seasons, match days and off-seasons. It is one Godot 4.7 process written in GDScript, built for Android phones in portrait first, with Windows and Web builds beside it. There is no server, account or remote database.

**Sources:** the intake docs under `docs/` (listed in `related:`), the spec index [specs/INDEX.md](specs/INDEX.md) and the one completed spec, `baseline`. **Last updated:** 2026-12-04 at f10382166

## 1. Purpose and scope

The game lets a coach run a club over many seasons: recruit and manage the list, set the week, pick the side and a game plan, watch the simulated match and make calls at decision points, then carry the club through the finals and the off-season. The area-by-area catalogue is [domain/features.md](domain/features.md). The one actor is whoever holds the device ([domain/user-model.md](domain/user-model.md)).

In scope: the game (`scripts/`, `scenes/`, `data/`, `assets/`), its builds and the CI and tools that build, test and publish it. Out of scope: the private asset repo's contents, which this public repo only fetches.

**Outstanding owner plan.** `docs/specs/game-plan-overhaul.spec.md`, approved by the director on 2026-12-03, would replace today's five game plans with four parts of the game, each with two styles. Nothing in it is built, and it sits outside the specs layout, so the spec index does not list it. No component below comes from it.

Sources: [domain/features.md](domain/features.md), [domain/user-model.md](domain/user-model.md), [README.md](README.md), `docs/specs/game-plan-overhaul.spec.md` (its status line only).

## 2. Components

The process boots seven autoloads in `project.godot` order, then opens `scenes/Main.tscn`. Screens are thin scenes whose scripts build their own nodes; the `Router` autoload moves between them with a back stack. Code sits in four layers: `scripts/core` (data loading and app services), `scripts/sim` (the rules of football and the club), `scripts/state` (the career and the save) and `scripts/ui` (drawing), kept apart by the lint rules in `tools/lint/boundaries.py` and `tools/lint/autoload_reach.py`.

```mermaid
graph TD
  subgraph Process["Godot process (one per device)"]
    Main["Main scene and 20 screen scenes (scripts/ui)"]
    Router["Router autoload"]
    Layout["ScreenLayout, ScreenTransition, MusicManager autoloads"]
    WebPacks["WebPacks autoload (Web only)"]
    GameDB["GameDB autoload: league data"]
    GameState["GameState autoload: the career"]
    Sim["Sim classes (scripts/sim): Season, MatchSim, Draft, Contracts and others"]
    View["Match view (scripts/ui/match): 2D view, vignettes, 3D oval"]
    Packs["GroundPacks: ground-pack download"]
    Save["CareerSave: save file I/O"]
  end
  Data[("res://data: CSV and JSON, read-only")]
  SaveFile[("user://career.save and earlier saves")]
  Settings[("user://settings.cfg")]
  Page["Browser page (Web build)"]
  Host["Ground-pack host (none configured)"]

  Main --> Router
  Main --> GameState
  Main --> View
  GameDB --> Data
  GameState --> GameDB
  GameState --> Sim
  GameState --> Save
  Save --> SaveFile
  GameState --> Settings
  View --> Packs
  Packs -.-> Host
  WebPacks --> Page
  Router --> Page
```

The dotted edge is code that runs only when a build carries a ground-pack manifest, which no shipped build does.

| Component | What it does | Status | Source |
|---|---|---|---|
| `WebPacks` (`scripts/core/WebPacks.gd`) | Mounts the Web build's texture pack before other scripts compile | wired (Web build) | [file-tree.md](architecture/file-tree.md#godot-structure-convention), OP-001 |
| `ScreenLayout` (`scripts/core/ScreenLayout.gd`) | UI scale, safe areas, device kind, the Web page lock | wired | [file-tree.md](architecture/file-tree.md#godot-structure-convention) |
| `GameDB` (`scripts/core/GameDB.gd`) | Reads the shipped league data once, per dataset (1990, 2000, 2010, 2020, 2026) | wired | [data-model.md](architecture/data-model.md#datasets) |
| `GameState` (`scripts/state/GameState.gd`) | Holds the career in memory, runs every season step, owns settings and the save | wired | [data-model.md](architecture/data-model.md), [api-reference.md](architecture/api-reference.md#in-game-module-surface) |
| `MusicManager` (`scripts/core/MusicManager.gd`) | Menu music; the playlist is empty on purpose | wired | [file-tree.md](architecture/file-tree.md#godot-structure-convention) |
| `ScreenTransition` (`scripts/core/ScreenTransition.gd`) | The screen wipe and loading cover; swallows input while busy | wired | [api-reference.md](architecture/api-reference.md#in-game-module-surface) |
| `Router` (`scripts/core/Router.gd`) | Screen keys to scenes, the back stack, Android, Escape, mouse and browser Back | wired | [flows/user-flow.md](flows/user-flow.md#routing-model) |
| Screens (`scenes/*.tscn`, `scripts/ui/*Scene.gd`, `scripts/ui/Main.gd`) | The 20 screens in `Router.SCENES` | wired | [file-tree.md](architecture/file-tree.md#screen-map) |
| Sim (`scripts/sim/`, 103 classes) | The match engine (`MatchSim`, run by `Season.simulate`), ratings, growth, season, draft, contracts, coaches, relationships, story decks, weather, the Club Forge | wired | [file-tree.md](architecture/file-tree.md#annotated-directory-tree), [features.md](domain/features.md) |
| `CareerSave` (`scripts/state/CareerSave.gd`) | Writes and reads the save with a temp-file swap, a backup and five earlier saves; exports and imports `.ardsave` backups | wired | [data-model.md](architecture/data-model.md#stores) |
| 2D match view and vignettes (`scripts/ui/match/`) | Draws the simulated match and its scenes | wired | [file-tree.md](architecture/file-tree.md#annotated-directory-tree) |
| 3D oval (`scripts/ui/match/Oval3D*.gd`) | The 3D match view | wired only where the build lacks the `no_3d` feature; the Android, Windows and Web builds all carry `no_3d` | [configuration.md](operations/configuration.md#build--deploy-profiles) |
| `GroundPacks` download (`scripts/ui/match/GroundPacks.gd::fetch`) | Fetches one stadium pack per ground and checks its size and sha256 | built, not wired: the screens call it, but no build ships `res://ground_packs.json`, so nothing is fetched | [external-integrations.md](architecture/external-integrations.md#ground-pack-host) |
| `Oval3D.socket_head` (`scripts/ui/match/Oval3D.gd::socket_head`) | Puts a head mesh on a body's neck socket; reads `HEAD_SSS` | built, not wired: nothing calls it (F-048) | [api-reference.md](architecture/api-reference.md#op-022-head_sss) |
| `debug_draw_3d` addon (`addons/debug_draw_3d/`) | Vendored debug drawing GDExtension | built, not wired: no script uses it and every preset leaves it out; it still loads in the editor and sends editor telemetry (F-058) | [analytics-events.md](operations/analytics-events.md#developer-tool-telemetry) |
| `sky_3d`, `openvat_animated` addons | Sky and baked vertex animation for the 3D view | enabled in the editor (`project.godot` `[editor_plugins]`); every preset leaves `openvat_animated` out | [configuration.md](operations/configuration.md#library-security-settings) |
| Tests (`tests/`, 177 suites by `tools/list_suites.sh`) | Headless Godot suites, including the intake suites `characterize_features`, `access_matrix`, `owasp`, `owasp_logic`, `user_flows` and `user_flows_2` | wired in CI (`tests.yml`) | [configuration.md](operations/configuration.md#test-layers-and-the-safety-guard) |
| Tools (`tools/`) | Test runner, CI planning, lint, balance and audit harnesses, data builders, the stadium and art pipelines | developer and CI only; in no player build | [file-tree.md](architecture/file-tree.md#tools) |

Open findings on this section: F-042 (the `project.godot` header names iOS, which has no preset), F-043, F-048, F-058.

## 3. Data flow

```mermaid
flowchart LR
  CSV[("res://data CSV and JSON")] -->|GameDB.reload| DB["GameDB"]
  DB -->|new career, real lists or redraft| GS["GameState: career in memory"]
  Hist[("res://data/histories/*.hist")] -->|begin_from_history| GS
  Player["Player taps"] -->|Router, screens| GS
  GS -->|Season.play_round, Season.simulate| Sim["MatchSim and the other sim classes"]
  Sim -->|results, stats, events| GS
  GS -->|"_save_state, CareerSave.write"| SaveFile[("user://career.save, .bak, .old1-5")]
  SaveFile -->|"CareerSave.read, _restore_career"| GS
  GS -->|set_setting| Cfg[("user://settings.cfg")]
  Cfg -->|get_setting, _ready| GS
  GS -->|export_career| Backup[("*.ardsave on the device or a browser download")]
  Backup -->|"import_career, CareerSave.import_bytes"| GS
  GS -->|screens draw| Screen["Screens and match view"]
  Screen -->|ProblemReport.copy| Clip["Clipboard"]
```

- **In.** The shipped data loads once through `GameDB` ([data-model.md, Datasets](architecture/data-model.md#datasets)). A career starts from that data, a premade history, or a loaded save or backup. Player input arrives as taps and the OS and browser events in [api-reference.md](architecture/api-reference.md#operations).
- **Moves.** Screens call `GameState`, which runs the week through the sim classes (`scripts/state/GameState.gd::sim_week`, `scripts/sim/Season.gd::play_round`, `scripts/sim/Season.gd::simulate`, which builds a `MatchSim`) and keeps the results in memory.
- **Stored.** `scripts/state/GameState.gd::save_career` and `autosave` write the career through `scripts/state/CareerSave.gd::write`. The game also saves when the OS pauses or closes it (`scripts/state/GameState.gd::_notification`, OP-008). The stores, the file format and the save versions are in [data-model.md](architecture/data-model.md#stores).
- **Leaves.** Only by the player's own action: a backup file (OP-014), the Report a problem text on the clipboard (OP-020). The game sends no analytics ([analytics-events.md](operations/analytics-events.md)) and makes no network call in any shipped build.
- **Personal data.** No account or device id exists. The only personal data is what the player types: the coach's name, player nicknames and Club Forge creations ([security.md, Text the player types](security/security.md#text-the-player-types)). It lives in the career save and the settings file on the device, and in any backup the player makes. On Android, `user_data_backup/allow=true` lets the OS's own backup copy the game's private files ([security.md](security/security.md#build-contents-and-platform-settings)). Real footballers' names and records come from the shipped data, which is public.

Open findings on this section: F-044, F-045, F-054, F-063.

## 4. Security architecture

Sources: [security/security.md](security/security.md), [security/authorization.md](security/authorization.md), [external-integrations.md](architecture/external-integrations.md).

- **Authentication.** None. No login, account, session, token or device check exists in `scripts/`. Every operation in the inventory has authentication `none`.
- **Authorization model.** None: whoever runs the game may start all 25 operations in every career state, and the default rule is allow (`scripts/core/Router.gd::go` opens any screen that exists). What turns an action away is a game rule read from the career's own state (sacked, career over, off-season, list size, cap, a match in progress), recorded in [authorization.md, Game-rule state checks](security/authorization.md#game-rule-state-checks). An edited backup can set any career field; the director accepted that on 2026-12-03, since only the person who edits the file is affected.
- **Trust boundaries.** The backup file the player picks, the game's own web page through `JavaScriptBridge`, the ground-pack host (off in every shipped build), and the process arguments and environment.
- **Controls on those boundaries.** The backup import gate (`scripts/state/CareerSave.gd::import_bytes`) decodes plain data only, with objects refused, and fails closed on a wrong shape or version. Every `JavaScriptBridge.eval` string is a constant. Resource packs mount with `replace_files` false, and a downloaded ground pack must match the size and sha256 in the build's manifest. Names drawn as rich text are escaped. The full layer table is in [security.md, Defense layers](security/security.md#defense-layers-at-a-glance).
- **Data at rest.** Saves are written with a read-back check and a swap, so a short write cannot replace a good save. They carry no encryption, signature or MAC.
- **Secrets.** The game holds none. Android signing credentials reach the export only from the environment, through `ARD_KEYSTORE`, `ARD_KEYSTORE_PASS_FILE` and `ARD_KEYSTORE_ALIAS` read by `tools/export_builds.sh`; `export_presets.cfg` holds no credential. CI uses the workflow token, `MERGE_TOKEN` and `EPIC_ASSETS_TOKEN` as GitHub secrets ([external-integrations.md](architecture/external-integrations.md#github-actions-and-the-github-api)). A pattern search of tracked files found no committed secret.
- **Build and platform.** The only Android permission is vibrate (checked in CI by `tools/check_android_permissions.py`). Builds leave out `docs/`, `tests/` and, but for the 3D probe, `tools/`. The Web page sets no Content-Security-Policy.
- **CI.** Every workflow declares a top-level `permissions:` block, none uses `pull_request_target`, and fork pull requests get no secrets and never run on the self-hosted runners.
- **Agent guards.** `.claude/hooks/pr_guard.py` and `.claude/hooks/git_guard.py` refuse damaging commands in Claude sessions only ([RULE_ENFORCEMENT_HOOKS.md](RULE_ENFORCEMENT_HOOKS.md)).

Open security findings, all Low: F-046 (an admin token as the asset-fetch fallback), F-047 (unpinned PyPI installs), F-054 (backup size not checked), F-060 (recruiting calls open in a finished career, screens only), F-061 (mid-match file lock in the Options screen only), F-062 (ids in link targets unescaped), F-063 (backup field types not checked), F-064 (settings read with ConfigFile), F-065 (CI actions pinned by tag, Godot download not checksummed), F-066 (re-signing cap check overflows). Reproduction detail for the security findings is kept out of the repo.

## 5. API surface

No server, web route or remote API exists. The interface is the set of 25 places where something outside the game's code starts game code: OS lifecycle and back events, input, the browser page's callbacks, file pickers, the ground-pack download and the launch arguments and environment. They are listed as OP-001 to OP-025 in [architecture/api-reference.md](architecture/api-reference.md#operations). Inside the process, screens call the autoloads' public functions, whose `##` comments are their contracts ([api-reference.md, In-game module surface](architecture/api-reference.md#in-game-module-surface)). Developer entry points (`tools/run_tests.sh`, `tools/balance.sh`, the build and asset scripts) are in the same doc.

Open findings on this section: F-048.

## 6. External dependencies

Source: [architecture/external-integrations.md](architecture/external-integrations.md).

| Dependency | Used for | What breaks without it |
|---|---|---|
| Godot 4.7.2 (standard build) | Engine, editor, export templates; CI downloads it per run | Nothing builds or tests |
| Browser host page | The Web build's Back, storage, file picker and page facts | Only the Web build; it is the game's own origin |
| Ground-pack host | Stadium downloads for a build without ground models | Nothing today: no build is configured to use one |
| itch.io (butler, by hand) | Publishing the Windows, Android and Web builds | Releases; the game itself is unaffected |
| GitHub Actions and API | CI, merges, repo upkeep, Web builds | CI and the merge path |
| Private repo `ard-asset-pipeline` | MetaHuman files and stadium models, pinned by `tools/epic_assets.lock` and `tools/ground_assets.lock` | The 3D view's assets in a fresh clone; CI's 3D suites (fork PRs fail here by design) |
| Self-hosted runners (director's PC) | `tests.yml` jobs while `QUEUE_RUNNER` is "pc" | CI falls back to GitHub's runners |
| PyPI | `gdtoolkit==4.5.0` for lint; unpinned packages in three workflows | Lint and those three workflows |
| OpenStreetMap / Overpass and other data hosts | The fault scan and the developer data and stadium tools | Rebuilding data or stadiums; the game is unaffected |
| Vendored addons `sky_3d` 2.1, `openvat_animated` 0.0.2, `debug_draw_3d` | 3D sky and animation; debug drawing | The 3D view (`debug_draw_3d` is used by nothing) |

Open findings on this section: F-011, F-046, F-047, F-058, F-065.

## 7. Infrastructure and operations

Source: [operations/configuration.md](operations/configuration.md).

- **Environments.** One target built several ways; nothing names a dev, staging or production environment. Behaviour comes from the export preset's feature tags and file filters, the platform's own tags, and whether the release template or the editor binary runs.
- **Configuration.** Engine settings in `project.godot`; the player's settings in `user://settings.cfg`; the one environment variable game code reads is `HEAD_SSS`, in a function nothing calls. Test and tooling switches are environment variables read by `tools/run_tests.sh` and the harnesses.
- **Builds and release.** Five presets in `export_presets.cfg`; the Android, Windows and Web builds carry `no_3d`. `tools/export_builds.sh` makes the Android, Windows and Web builds, and `web.yml` also makes the Web build nightly as a GitHub artifact. A person uploads them to itch.io ([ITCH_UPLOAD.md](ITCH_UPLOAD.md)). `application/config/version` is the one version number, checked by `tools/check_version.py`.
- **Monitoring.** None at run time: no crash reporting, analytics or logs leave the device. The player can copy a problem report to the clipboard. On the CI side, `ci_health.yml` checks runs and PRs every two hours and `nightly.yml` runs the long suites.
- **Tests.** 177 suites listed by `tools/list_suites.sh`, run by `tools/run_tests.sh` in a fresh user data folder per run behind a safety guard, and in CI split into 12 shards.

Open findings on this section: F-042, F-056, F-057. F-059 (Windows runs shared one user data folder) is fixed.

## 8. Change management

Sources: [CLAUDE.md](../CLAUDE.md), [operations/configuration.md](operations/configuration.md#ci-settings), [RULE_ENFORCEMENT_HOOKS.md](RULE_ENFORCEMENT_HOOKS.md), [HANDOFF_github_ci.md](HANDOFF_github_ci.md).

- **Who decides.** The director decides design, balance and look; `docs/DESIGN_BIBLE.md` rules on what the game is and `docs/TODO.md` holds the work not done.
- **Branches and review.** Work goes on a branch and reaches `main` by a squash-merged pull request. A PR that changes how something looks waits for the director's approval of the look; others merge on green. A branch is brought up to date by merging main in, never by a rebase or force-push.
- **CI gates.** `tests.yml` runs on every PR and on pushes to main: a plan job picks the suites a change selects, then lint, a compile preflight for PRs, the sharded suites and extras; `test` is the required check. `tools/prepush.sh` runs the Godot-free checks before a push.
- **Agent guards.** The Claude session hooks refuse risky merges, pushes, cancels and long runs, with named override variables.
- **The spec workflow.** The spec index [specs/INDEX.md](specs/INDEX.md) starts with the `baseline` spec, the system as intake found it. Later specs name their feature areas so `spec:create` finds the baseline. The approved game-plan overhaul (`docs/specs/game-plan-overhaul.spec.md`) is an outstanding owner plan, not yet in the spec layout.

## Change history

| Spec | Folded in | Sections changed |
|------|-----------|------------------|
| baseline | 2026-12-04 | all |

## Accuracy audit

2026-12-04, at commit f10382166.

- Each section was written from the intake docs it cites, then checked against the code. Autoloads and their order: `project.godot` `[autoload]`. Enabled plugins: `project.godot` `[editor_plugins]` (`openvat_animated`, `sky_3d`) and the three folders under `addons/`. Screens: the screen map in `file-tree.md`, from `scripts/core/Router.gd::SCENES`. The match path: `scripts/state/GameState.gd::sim_week`, the `season.play_round()` call in `GameState.gd`, and `scripts/sim/Season.gd::simulate`, which builds a `MatchSim`. Save path: `scripts/state/GameState.gd::save_career` calls `scripts/state/CareerSave.gd::write` with `_save_state()`; `import_bytes`, `export_bytes` and `read` exist in `CareerSave.gd`.
- Statuses: `Oval3D.socket_head` has no caller under `scripts/` (`git grep socket_head`); no script or test names `DebugDraw`; `GroundPacks` is called from `scripts/ui/OptionsSheet.gd` and the repo has no `ground_packs.json`.
- Signing: only the three environment variable names were checked, by searching `tools/export_builds.sh` for `ARD_KEYSTORE`.
- Suite count: 177 from `tools/list_suites.sh` at this commit. `configuration.md` and `file-tree.md` still say 156, their count from 2026-12-03, before this run's testing items added suites.
- Findings: 66 in `docs/intake-findings.md`, F-001 to F-066, all Low; 65 open and F-059 fixed.
- Human-voice pass made by hand. Findings raised: none.
