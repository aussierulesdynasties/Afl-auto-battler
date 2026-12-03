---
command: intake:document-integrations
verified: 4392311f9
sources:
  - scripts/ui/match/GroundPacks.gd
  - scripts/core/WebPacks.gd
  - scripts/core/WebStorage.gd
  - scripts/ui/SaveFiles.gd
  - .github/workflows/*.yml
  - .github/actions/*/action.yml
  - tools/epic_assets.sh
  - tools/ground_assets.sh
  - tools/ground_packs/export.sh
  - tools/ci_health.py
  - tools/pr_conflicts.py
  - tools/ci_runner/*.sh
  - tools/fault_scan/osm.py
  - .claude/hooks/install_godot.sh
related:
  - security/security.md
  - architecture/file-tree.md
  - architecture/data-model.md
  - architecture/api-reference.md
  - operations/configuration.md
  - operations/analytics-events.md
  - system-description.md
---
# External Integrations

Every outside service the game, its CI and its developer tools talk to: what each is for, where it is set up, and which credentials it needs. The game has no backend, accounts, analytics, ads or crash reporting. Its only network code is the ground-pack download, which no shipped build turns on. Everything else lives in CI and in developer tools.

**Sources of truth (read these if this doc and the code disagree):**
- `scripts/ui/match/GroundPacks.gd`: the only HTTP client in the game
- `export_presets.cfg` and `tools/check_android_permissions.py`: what each build carries, and the Android "vibrate only" permission rule
- `.github/workflows/*.yml` and `.github/actions/epic-assets/action.yml`: every CI trigger, token and download
- `tools/epic_assets.lock`, `tools/ground_assets.lock`: the private asset repo and the pinned commit

> Owner docs cover parts of this in full and are linked, not repeated: [EPIC_ASSETS.md](../EPIC_ASSETS.md) and [GROUND_ASSETS.md](../GROUND_ASSETS.md) (the private asset repo), [ITCH_BUILDS.md](../ITCH_BUILDS.md) and [ITCH_UPLOAD.md](../ITCH_UPLOAD.md) (builds and upload), [HANDOFF_github_ci.md](../HANDOFF_github_ci.md) and [CI_RUNNER.md](../CI_RUNNER.md) (CI). Where downloaded files land on the device: [data-model.md](data-model.md). Where the tools sit in the tree: [file-tree.md](file-tree.md).

## Topology

```mermaid
flowchart TB
  subgraph Device["Player's device"]
    Game["Godot game"]
    Page["Web page (index.html)"]
  end
  subgraph GitHub["GitHub"]
    Repo["Public repo"]
    Actions["Actions workflows"]
    API["REST / GraphQL API"]
    Assets["Private repo ard-asset-pipeline"]
    PC["Self-hosted runners (director's PC, WSL)"]
  end
  subgraph Third["Third-party services"]
    Packs["Ground-pack host (none configured)"]
    Godot["Godot downloads (github.com, godotengine.org)"]
    PyPI["PyPI"]
    OSM["OpenStreetMap / Overpass"]
    Itch["itch.io"]
  end
  Game -->|JavaScriptBridge| Page
  Game -.->|HTTP GET, only with a manifest| Packs
  Repo -.->|push, pull_request, schedule, workflow_run| Actions
  Actions -->|gh / urllib + tokens| API
  Actions -->|git fetch + token| Assets
  Actions -->|curl| Godot
  Actions -->|pip install| PyPI
  Actions -->|fault-scan only| OSM
  Actions -->|tests.yml jobs while QUEUE_RUNNER is pc| PC
  Actions -.->|web build artifact, uploaded by hand| Itch
```

Solid edges are direct calls; dotted edges are triggers, or calls that only happen when something outside the code is set up. The developer tools (data and imagery sources) are left out of the diagram and listed in [Developer tooling](#developer-tooling).

## Integration summary

| Integration | SDK / package | Side | Configured in | Credentials live in |
|---|---|---|---|---|
| Ground-pack host | Godot `HTTPRequest` | client (runtime) | `res://ground_packs.json` `url` (no build ships one) | none |
| Browser host page | Godot `JavaScriptBridge` | client (Web build only) | `index.html` from the Web export | none |
| itch.io | none in code (butler, by hand) | distribution | [ITCH_UPLOAD.md](../ITCH_UPLOAD.md) | outside the repo |
| GitHub Actions and API | `gh` CLI, stdlib `urllib` | build/CI | `.github/workflows/*.yml` | `github.token`, repo secret `MERGE_TOKEN`, repo variable `QUEUE_RUNNER` |
| Private asset repo | `git` over HTTPS | build/CI and developer | `tools/epic_assets.lock`, `tools/ground_assets.lock` | `EPIC_ASSETS_TOKEN` (repo secret in CI, falls back to `MERGE_TOKEN`), else the user's git credentials |
| Godot, export templates, PyPI | `curl`, `pip` | build/CI and cloud sessions | `GODOT_VERSION` in each workflow, `tools/lint/requirements.txt` | none |
| Self-hosted runners | GitHub `actions/runner` | build/CI | `tools/ci_runner/setup_wsl_runners.sh` | `REG_TOKEN` at setup |
| OpenStreetMap / Overpass | stdlib `urllib` | build/CI (fault scan) and developer | `tools/fault_scan/osm.py` | none |
| Data and imagery sources | stdlib `urllib`, headless Chrome | developer only | the scripts in [Developer tooling](#developer-tooling) | none |

## Runtime

### Ground-pack host

**What it is.** A plain HTTP file host that would serve one Godot pack per stadium, for a build that leaves the ground models out. The client is Godot's built-in `HTTPRequest`. Two screens call it: `scripts/ui/PitchView.gd` before a 3D match at a ground with no model, and `scripts/ui/OptionsSheet.gd`, which offers every missing pack at once.

**Where it is initialized / configured.** `scripts/ui/match/GroundPacks.gd::manifest` reads `res://ground_packs.json`, written by `tools/ground_packs/export.sh` (per ground: `file`, `bytes`, `sha256`; plus `url`). `scripts/ui/match/GroundPacks.gd::base_url` uses `url` when set. On the Web with no `url`, it asks the page for the `grounds/` folder beside `index.html`. `scripts/ui/match/GroundPacks.gd::fetch` sets `timeout = 120.0`, runs on threads except on the Web, and writes to `user://grounds/<file>.part` off the Web (the Web hands the body back in memory).

**Not configured in any shipped build.** The repo holds no `ground_packs.json`. The itch presets in `export_presets.cfg` leave `assets/grounds/*` out and carry `no_3d` ([ITCH_BUILDS.md](../ITCH_BUILDS.md)). `tools/check_android_permissions.py` fails CI if an Android preset asks for any permission but vibrate, internet included. So no build fetches anything today. Only `tools/check_ground_packs.sh` (a local server on 127.0.0.1) and `tools/perf/web_memory.sh` exercise the download.

**Integration points.**
- `scripts/ui/match/GroundPacks.gd::ready`: true when the build has the model, or the pack is already loaded or kept in `user://grounds/`
- `scripts/ui/match/GroundPacks.gd::fetch`: one GET of `base_url() + file`
- `scripts/ui/match/GroundPacks.gd::_done`: rejects anything but `RESULT_SUCCESS` with HTTP 200, checks size and sha256 against the manifest, renames the file into place, then `_load` mounts it with `ProjectSettings.load_resource_pack(path, false)` so it never replaces the build's own files
- `scripts/ui/match/GroundPacks.gd::tidy`: deletes packs the manifest no longer lists; on the Web also the oldest past `WEB_KEEP_BYTES` (160 MB)
- Signals: `progress(slug, done, total)` and `finished(slug, ok, why)`

**Credentials / setup.** None: an unauthenticated GET. Setting it up needs a host for the packs and a build that carries their manifest. [ITCH_BUILDS.md](../ITCH_BUILDS.md) explains why no host is chosen (itch's file limits; GitHub release files send no CORS header).

### Browser host page

**What it is.** The page the Web export runs in. The game talks to it through Godot's `JavaScriptBridge`. It is the same origin as the game, so no third party is involved.

**Where it is initialized / configured.** The Web export (`tools/web_texture_packs.py`) writes `index.html`, which preloads `textures.pck`. The `WebPacks` autoload (`scripts/core/WebPacks.gd::_init`), first in `project.godot`, mounts it before any other script compiles. It does nothing off the Web or when the file is absent.

**Integration points.**
- `scripts/core/Router.gd::_hook_browser_back`: sets `window.__aflBack` and pushes a history entry so the browser's Back runs `Router.handle_back`
- `scripts/core/ScreenLayout.gd::_web_ratio`, `scripts/core/ScreenLayout.gd::is_touch`, `scripts/core/ScreenLayout.gd::_hold_page_portrait`: device pixel ratio, touch detection, the fullscreen and portrait lock
- `scripts/core/WebStorage.gd::ask` and `scripts/core/WebStorage.gd::answer`: `navigator.storage.persist`, answered through `window.__aflPersist` (the settings keys are in [data-model.md](data-model.md))
- `scripts/ui/SaveFiles.gd::save_to_device` (`JavaScriptBridge.download_buffer`) and `scripts/ui/SaveFiles.gd::_web_pick` (a file input read into `window`, polled every 0.5 s for up to ten minutes)
- `scripts/ui/match/GroundPacks.gd::base_url`: the page URL, for the packs' folder

**Credentials / setup.** None.

### itch.io

**What it is.** Where the Windows, Android and Web builds are published. No code in the repo calls it. `tools/export_builds.sh` prints the butler `--userversion`, `web.yml` uploads the build as a GitHub artifact, and a person uploads by hand ([ITCH_UPLOAD.md](../ITCH_UPLOAD.md)).

**Credentials / setup.** butler's login lives outside the repo; the repo says nothing about where.

## Build and CI

### GitHub Actions and the GitHub API

**What it is.** CI, plus repo housekeeping that calls the GitHub REST and GraphQL APIs. Most workflows use the `gh` CLI. `tools/ci_health.py::Api.call` uses stdlib `urllib` against `https://api.github.com/repos/<repo>/` with a Bearer token and a 30 s timeout. The actions used are `actions/checkout@v4`, `actions/cache@v4`, `actions/upload-artifact@v4`, `actions/download-artifact@v4` and `actions/setup-python@v5`, plus two local ones (`epic-assets`, `godot-import-cache`).

**Where it is initialized / configured.** Each workflow's `on:` and `permissions:` blocks. Triggers coming in from GitHub:

| Workflow | Triggers | Calls out to the API for |
|---|---|---|
| `tests.yml` | pull_request, push to main, dispatch | the runners API (plan job), PR labels and body |
| `ci_health.yml` (`tools/ci_health.py`) | schedule every 2 h, push, pull_request (dry run), dispatch | reading runs and PRs, force-cancelling stale PR runs, one health issue |
| `docs_fast_merge.yml` | schedule hourly, workflow_run, dispatch | the merge-queue query (GraphQL), rulesets, `gh pr merge --squash --admin` |
| `repo_hygiene.yml` | schedule every 6 h, dispatch | force-cancelling and deleting runs, archiving and deleting branches |
| `pr_conflicts.yml` (`tools/pr_conflicts.py`) | push, schedule hourly, dispatch | PR comments naming merge conflicts |
| `roadmap_close.yml`, `roadmap_rebuild.yml` | pull_request (merged), push, dispatch | the rolling roadmap PR, dispatching Tests |
| `nightly.yml`, `ground-shots.yml` | schedule, dispatch (ground-shots also on a labelled PR) | opening, commenting on and closing a failure issue |
| `audit.yml`, `capture.yml`, `fault-scan.yml`, `run_on_github.yml`, `ui-review.yml`, `web.yml` | dispatch; also schedule (`ui-review`, `web`), a labelled PR (`ui-review`) or a push to `tools/fault_scan/**` (`fault-scan`) | artifacts only |

**Credentials / setup.**
- `github.token` / `secrets.GITHUB_TOKEN`: the workflow's own token, scoped by each workflow's `permissions:`
- `secrets.MERGE_TOKEN`: an admin's token (`docs_fast_merge.yml` header). `docs_fast_merge.yml` uses it to merge past the main ruleset; the `tests.yml` plan job uses it to read the runners API; eight workflows use it as the asset-fetch fallback (F-046). Without it, the merge job falls back to the workflow token, which the ruleset refuses, and the plan job runs everything on GitHub's runners
- `vars.QUEUE_RUNNER`: "pc" sends `tests.yml` jobs to the self-hosted runners
- `tools/ci_health.py::main` reads `GH_TOKEN` and `GH_REPO` and exits 2 without them

### Private asset repo (ard-asset-pipeline)

**What it is.** A private GitHub repo holding the MetaHuman files and the stadium models, which may not live in this public repo. The pins are `tools/epic_assets.lock` (branch `epic-assets`) and `tools/ground_assets.lock` (branch `ground-assets`): repo URL, branch, one commit and a sha256 per file. [EPIC_ASSETS.md](../EPIC_ASSETS.md) and [GROUND_ASSETS.md](../GROUND_ASSETS.md) cover the workflow.

**Where it is initialized / configured.** `tools/epic_assets.sh` (`fetch`, `check`, `publish`). `tools/ground_assets.sh` runs the same script with the ground lock and cache. The git objects are cached in `~/.cache/ard-epic-assets` and `~/.cache/ard-ground-assets` (overridable by `EPIC_ASSETS_CACHE` and `GROUND_ASSETS_CACHE`). In CI the `.github/actions/epic-assets` action runs both fetches in `capture`, `fault-scan`, `ground-shots`, `nightly`, `run_on_github`, `tests`, `ui-review` and `web`. `tools/export_builds.sh` runs both before every export.

**Integration points.** `epic_assets.sh` fetches the pinned commit at depth 1 with `git fetch` and copies only the files whose hash differs. `publish` commits and pushes to the private repo and updates the lock.

**Credentials / setup.** `EPIC_ASSETS_TOKEN`, a GitHub token that can read the private repo. The `gitp` function in `tools/epic_assets.sh` passes it as an HTTP basic auth header for github.com. Without it, git uses the user's own credentials. In CI each workflow passes `secrets.EPIC_ASSETS_TOKEN || secrets.MERGE_TOKEN` (F-046). The action stops with an error when the token is empty, and fork pull requests get no secrets, so they fail here.

### Toolchain downloads: Godot, export templates, PyPI

**What it is.** Nine workflows (`audit`, `capture`, `fault-scan`, `ground-shots`, `nightly`, `run_on_github`, `tests`, `ui-review`, `web`) download Godot at their `GODOT_VERSION` (4.7.2). They try `github.com/godotengine/godot/releases` first and fall back to `downloads.godotengine.org`, with `curl --retry 3`, cached by `actions/cache`. `web.yml` also takes the Web templates out of the export-templates bundle. `.claude/hooks/install_godot.sh` does the same for a cloud Claude session (github.com only) and installs gdlint.

**PyPI.** `tests.yml` (lint) and `install_godot.sh` install `tools/lint/requirements.txt` (`gdtoolkit==4.5.0`). `fault-scan.yml`, `ground-shots.yml` and `ui-review.yml` install their packages with no versions pinned (F-047).

**Credentials / setup.** None.

### Self-hosted runners (the director's PC)

**What it is.** GitHub Actions runners in WSL on the director's PC, labelled `afl-queue` (jobs) and `afl-plan` (planning). Each is a systemd service running as the user `runner`. [CI_RUNNER.md](../CI_RUNNER.md) has the setup.

**Where it is initialized / configured.** `tools/ci_runner/setup_wsl_runners.sh` installs the runner and the tools jobs need. In `tests.yml`, while `vars.QUEUE_RUNNER` is "pc", the plan job runs on `afl-plan` and sends the other jobs to `afl-queue` when a runner there is online and idle (read with `MERGE_TOKEN`). A fork's pull request never goes to the PC.

**Credentials / setup.** `REG_TOKEN`, a repository registration token valid for one hour, made with `gh api` and passed in by hand at setup.

### OpenStreetMap / Overpass (fault scan)

**What it is.** `fault-scan.yml` runs `tools/fault_scan/osm.py` to compare a built stadium with its OpenStreetMap outline. `tools/fault_scan/osm.py::overpass` tries three Overpass mirrors in turn (`overpass-api.de`, `overpass.kumi.systems`, `maps.mail.ru`); `tools/fault_scan/osm.py::from_api` uses the OSM `api/0.6/map` endpoint. It sends a fixed `User-Agent`, and the workflow step has a 1200 s timeout. The same services back many developer tools below.

**Credentials / setup.** None.

## Developer tooling

Run by hand on a developer's machine, outside the game and (but for the fault scan) outside CI. Their output is committed data (`data/`, `tools/*/`) or reference material for the stadium models. None needs credentials; they send their own `User-Agent` strings with stdlib `urllib`. Many other URLs in `tools/` are only source citations in comments or data, and are not listed.

| Host | Purpose | Entry script |
|---|---|---|
| afltables.com | player lists, season stats, history, balance reference rates | `tools/scrape_afltables.py`, `tools/build_history.py`, `tools/build_addition_stats.py`, `tools/balance/afl_goal_runs.py`, `tools/balance/build_brownlow_rates.py` |
| api.squiggle.com.au | fixtures and results for the Legacy eras | `tools/legacy_1990s/fetch.py` (and the 2000s, 2010s, 2020s copies) |
| en.wikipedia.org, query.wikidata.org | club history, player positions | `tools/build_history.py`, `tools/legacy_1990s/fetch.py`, `tools/legacy_1990s/real_positions.py` |
| trove.nla.gov.au, books.google.com.au | 1990s list sources | `tools/legacy_1990s/fetch.py` |
| www.draftguru.com.au | draft origins, trade volume | `tools/build_player_origin.py`, `tools/balance/build_trade_volume.py` |
| www.footywire.com | positions for added players | `tools/fill_addition_positions.py` |
| wafl.com.au, www.footyinfo.com | WAFL lists | `tools/state_leagues/scrape/wafl/build.py` |
| api3.sanflstats.com, vfl.aflmstats.com, www.wheeloratings.com | SANFL, VFL and AFL stats, read from files downloaded by hand (the scripts fetch nothing) | `tools/state_leagues/scrape/sanfl/build.py`, `tools/state_leagues/scrape/vfl_build.py`, `tools/wheelo/extract.py` |
| archive-api.open-meteo.com | historical match-day weather | `tools/balance/build_weather_rates.py`, `tools/balance/weather_turns.py` |
| api.openstreetmap.org, Overpass, api.ohsome.org | stadium surroundings and outlines | `tools/grounds/*/surrounds.py`, `tools/grounds/backdrop/scene/osm_fetch.py`, `tools/grounds/backdrop/scene/ohsome_snap.py` |
| server.arcgisonline.com, wayback.maptiles.arcgis.com, tiles.arcgis.com, services1.arcgis.com | aerial imagery and town data | `tools/grounds/backdrop/scene/sat_fetch.py`, `tools/grounds/backdrop/scene/aerial19.py`, `tools/grounds/manuka/town/common.py` |
| mt1.google.com | satellite tiles | `tools/grounds/kit/sat.py`, `tools/grounds/barossa/satmosaic.py` |
| earth.google.com (local headless Chrome over DevTools at 127.0.0.1) | reference views of each ground | `tools/grounds/*/work/cdp.py`, `tools/grounds/ge_compare.py` |
| AWS open-data buckets (DEA Sentinel-2, sentinel-cogs, Meta dataforgood, ESA WorldCover) and earth-search.aws.element84.com | terrain, tree cover, land cover, satellite scenes | `tools/grounds/backdrop/scene/s2.py`, `tools/grounds/backdrop/scene/s2es.py`, `tools/grounds/bellerive/surrounds.py`, `tools/grounds/york_park/backdrop.py` |
| minedbuildings (Microsoft building footprints) | building footprints | `tools/grounds/barossa/msbuildings.py` |
| maps.six.nsw.gov.au, data.melbourne.vic.gov.au, data.bris.ac.uk, jeodpp.jrc.ec.europa.eu, mapterhorn.com | elevation and city data | `tools/grounds/backdrop/scene/dem_nsw.py`, `tools/grounds/marvel/surrounds.py`, `tools/grounds/terrain/terrain.py`, `tools/grounds/backdrop/horizon/horizon.py` |
| commons.wikimedia.org | reference photos | `tools/grounds/tio_darwin/dl.py` |

**Editor addon telemetry.** One sender runs from the Godot editor itself, with no script calling it. The vendored `debug_draw_3d` GDExtension (version 1.7.3, going by its editor library) reports editor usage to `telemetry.dmitriysalnikov.ru`. That host is in its four editor libraries only, every export preset leaves the addon out, and no script uses it. Its switch is the per-machine editor setting `debug_draw_3d/settings/telemetry_state`. What it sends and when: [analytics-events.md](../operations/analytics-events.md#developer-tool-telemetry) (F-058).

## Gotchas for implementers

- **The game is offline in every shipped build.** `GroundPacks` is wired but has no manifest and no host, and the Android preset may not ask for internet. Adding a download means a manifest in the build, a host that sends CORS headers for the Web, and a change to the permission rule, which the menu's "Plays offline" promise rests on.
- **Ground packs fail closed.** A failed, short or mismatched download is deleted and `finished` reports why in words for the screen; nothing half-loaded stays.
- **CI fails closed on assets.** No token means the asset step errors, so fork PRs can't run the 3D suites.
- **An admin token covers a read-only job** while `EPIC_ASSETS_TOKEN` is unset (F-046).
- **Unpinned PyPI installs** can change what three workflows run between two runs of one commit (F-047).
- **Self-hosted runners run this repo's PR code on the director's PC.** Only same-repo PRs and pushes go there, never forks.
- **Google imagery is used as reference only, and its terms are unverified.** The ground tools download Google satellite tiles and drive Google Earth in a local browser.
- **Hand-downloaded sources.** The SANFL, VFL and Wheelo scripts read files fetched by hand and kept out of the repo, so they can't be rerun from a clean clone.

## Accuracy audit

2026-12-03, at 4392311f9. Checked every claim by reading the cited code: `GroundPacks.gd` (manifest, `base_url`, `fetch` options, `_done` checks, `tidy`) and its callers; every `JavaScriptBridge` call in `scripts/`; `export_presets.cfg` filters and `tools/check_android_permissions.py`; the `on:`, `permissions:`, secrets, variables and download steps of all 15 workflows and both local actions; `tools/epic_assets.sh`, `tools/ground_assets.sh` and both lock files; `tools/ci_health.py::Api`; `tools/ci_runner/setup_wsl_runners.sh`; `tools/fault_scan/osm.py`; `.claude/hooks/install_godot.sh`. The developer-tooling table lists only hosts whose script calls `urlopen` or drives Chrome, found by grep over tracked code, and the hosts read from hand-downloaded files are marked. No secret value appears here: tokens are named by variable or secret name only. A scan of tracked code for key, token and password patterns found no hardcoded credential. Findings raised: F-046, F-047. F-011 (the README's network line) is left as it stands.

2026-12-03, at 4296c54f8 (intake:document-analytics). Developer tooling missed the `debug_draw_3d` editor telemetry, because the table was built from `urlopen` and Chrome calls in scripts and the sender is a vendored binary. Added the "Editor addon telemetry" paragraph, checked with `grep -rlaF "telemetry.dmitriysalnikov.ru"` over `addons/debug_draw_3d/libs` (four editor libraries). Finding raised: F-058.
