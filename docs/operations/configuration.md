---
command: intake:document-config
verified: 497fe672b
sources:
  - project.godot
  - export_presets.cfg
  - scripts/state/GameState.gd
  - scripts/core/ScreenLayout.gd
  - scripts/core/Router.gd
  - scripts/core/WebPacks.gd
  - scripts/core/BuildInfo.gd
  - scripts/ui/Feel.gd
  - tools/run_tests.sh
  - tools/test_layer.sh
  - tools/test_safety_guard.sh
  - tests/safety_guard.gd
  - tools/export_builds.sh
  - tools/balance.sh
  - tools/prepush.sh
  - tools/check_version.py
  - tools/bump_version.py
  - tools/check_export_data.sh
  - tools/web_texture_packs.py
  - tools/ci_shards.txt
  - tests/balance_gate.gd
  - .github/workflows/tests.yml
  - .github/workflows/web.yml
  - .github/workflows/nightly.yml
  - .github/workflows/audit.yml
related:
  - architecture/external-integrations.md
  - security/security.md
  - architecture/file-tree.md
  - architecture/data-model.md
  - architecture/api-reference.md
  - operations/analytics-events.md
  - README.md
  - system-description.md
---
# Configuration

How Aussie Rules Dynasties is configured, built and tested. The game is offline and single-player, so there is no server, account or per-environment deployment: a build's behaviour is fixed by the export preset it was made from and the platform it runs on, and a player's choices live in one settings file on the device. This doc covers those inputs, the scripts that build and test the game, and the switches the test and CI tooling read.

**Sources of truth (read these if this doc and the code disagree):**
- `project.godot`: engine settings, autoloads, renderer, version
- `export_presets.cfg`: the five build profiles, their feature tags and file filters
- `scripts/state/GameState.gd`: the player settings file and every setting's default
- `tools/run_tests.sh`: how a test run is set up, and its switches
- `.github/workflows/tests.yml`: how CI plans and runs the tests

> Every outside service, CI token and secret (the workflow token, `MERGE_TOKEN`, `EPIC_ASSETS_TOKEN`, `REG_TOKEN`) is in [external-integrations.md](../architecture/external-integrations.md). Platform security settings (Android permissions, backup, the Web page script, save decoding) are in [security.md](../security/security.md). Where each config file sits: [file-tree.md](../architecture/file-tree.md#config-files). The settings file's keys and types: [data-model.md](../architecture/data-model.md). Owner runbooks: [ITCH_BUILDS.md](../ITCH_BUILDS.md) and [ITCH_UPLOAD.md](../ITCH_UPLOAD.md) (building and uploading), [CI_RUNNER.md](../CI_RUNNER.md) and [HANDOFF_github_ci.md](../HANDOFF_github_ci.md) (CI), [EPIC_ASSETS.md](../EPIC_ASSETS.md) and [GROUND_ASSETS.md](../GROUND_ASSETS.md) (private assets), [RULE_ENFORCEMENT_HOOKS.md](../RULE_ENFORCEMENT_HOOKS.md) (the Claude session hooks and their override variables).

## Environment model

There is one target, built several ways. Nothing in the repo names a dev, staging or production environment, and no setting points at a server. Three things decide how a running copy behaves:

1. **The export preset.** Each preset in `export_presets.cfg` sets `custom_features` (a feature tag the code tests with `OS.has_feature`) and include and exclude filters (which files ship).
2. **The platform's own feature tags.** Godot sets `web`, `threads` (a threaded Web export), `android`, `ios`, `mobile`, `web_android`, `web_ios` and `editor` itself. Game code tests them in 31 `OS.has_feature` calls under `scripts/`.
3. **Release or editor binary.** Builds are exported with `--export-release`. Tests run the editor binary headless with `--script`, so no custom feature tag is set.

| Concern | How it is determined | File |
|---|---|---|
| 3D match view in the build | `not OS.has_feature("no_3d")` | `scripts/state/GameState.gd::three_d_in_build` |
| Main scene | `run/main_scene`, overridden by the feature tag in `run/main_scene.perf_probe` | `project.godot` |
| Renderer | `renderer/rendering_method` "mobile"; `.web` "gl_compatibility" | `project.godot` |
| Desktop, phone or browser layout | `android`, `ios`, `web`, `web_android`, `web_ios` tags | `scripts/core/ScreenLayout.gd::is_phone`, `scripts/core/ScreenLayout.gd::is_desktop`, `scripts/core/ScreenLayout.gd::wants_page_lock` |
| Haptics and phone feel | `mobile` tag | `scripts/ui/Feel.gd::phone`, `scripts/ui/Feel.gd::buzz` |
| Screen loads on the main thread | `web` tag | `scripts/core/Router.gd::load_on_main_thread` |
| Threads for a week's matches | `web` and `threads` tags; a Web build uses 2 workers | `scripts/sim/Season.gd::threads_available`, `scripts/sim/Season.gd::web_cores` |
| Web texture pack mounted | `web` tag and `res://textures.pck` present | `scripts/core/WebPacks.gd::_init` |
| Save to and load from device | `web` tag (browser download and file input) | `scripts/ui/SaveFiles.gd::save_to_device` |
| Ground download offered | `web` tag and the manifest (absent in every build) | `scripts/ui/OptionsSheet.gd::_grounds` |
| Build label | `application/config/version` plus `build_info.txt` | `scripts/core/BuildInfo.gd::label` |

> Not defaulted in code: none of the game's own behaviour waits on an outside value. Game code reads no environment variable (the old `HEAD_SSS` test hook was removed, F-048). Android signing and CI secrets come from outside the repo (see Secrets).

## Settings

### Project settings (hardcoded, `project.godot`)

| Setting | Controls | Value |
|---|---|---|
| `application/config/version` | The build number, read by `BuildInfo.label`; the only copy (`tools/check_version.py`) | "0.1.38" |
| `application/run/main_scene` | First scene | `res://scenes/Main.tscn` |
| `application/run/main_scene.perf_probe` | First scene when the `perf_probe` tag is set (OP-004 in [api-reference.md](../architecture/api-reference.md)) | `res://tools/perf/Oval3DPhone.tscn` |
| `application/config/quit_on_go_back` | Android Back goes to `Router.handle_back` instead of quitting | false |
| `application/run/low_processor_mode`, `application/run/max_fps` | Redraw only on change; frame cap | true, 60 |
| `application/boot_splash/*` | Splash image and colour | `res://assets/ui/boot_splash.png` |
| `[autoload]` | Seven singletons, loaded in this order: `WebPacks`, `ScreenLayout`, `GameDB`, `GameState`, `MusicManager`, `ScreenTransition`, `Router` | |
| `display/window/size/viewport_width`, `viewport_height` | Base viewport | 1280 x 720 |
| `display/window/stretch/mode`, `aspect` | Scaling | "canvas_items", "expand" |
| `display/window/handheld/orientation` | Phone orientation lock | 1 (portrait) |
| `display/window/dpi/allow_hidpi` | HiDPI on desktop | true |
| `input_devices/pointing/emulate_touch_from_mouse`, `emulate_mouse_from_touch` | Mouse acts as touch and the reverse | true, true |
| `rendering/renderer/rendering_method` (and `.mobile`, `.web`) | Renderer per platform | "mobile"; Web "gl_compatibility" |
| `rendering/anti_aliasing/quality/msaa_2d` (and `.web`) | 2D MSAA | 1 (2x); Web 0 |
| `rendering/textures/vram_compression/import_etc2_astc` | Import phone texture formats too | true |
| `[shader_globals]` `oval_wet`, `oval_night`, `oval_city` | Global inputs to the 3D oval's shaders | 0.0, 0.0, 1.0 |
| `editor_plugins/enabled` | Plugins on in the editor | `openvat_animated`, `sky_3d` |

`project.godot` sets no `use_custom_user_dir`, so `user://` is Godot's default folder for the project name "Aussie Rules Dynasties".

### Player settings (`user://settings.cfg`, section `"ui"`)

The player's choices, per device and outside any career. [data-model.md](../architecture/data-model.md#settings-usersettingscfg-section-ui) owns the keys, types and constraints. This table adds each key's default and the function that reads it. All reads go through `scripts/state/GameState.gd::get_setting`, which returns the default when the file can't be loaded or the key is absent. `scripts/state/GameState.gd::_ready` applies the display, sound and motion keys at launch with the same defaults.

| Key | Default | Read by |
|---|---|---|
| `text_size` | "standard" | `scripts/state/GameState.gd::text_size` |
| `mute_sounds` | false | `scripts/state/GameState.gd::sounds_muted` |
| `volume` | `AudioLevels.DEFAULT_VOLUME` (100) | `scripts/state/GameState.gd::volume` |
| `haptics` | true | `scripts/state/GameState.gd::haptics_on` |
| `reduced_motion` | false | `scripts/state/GameState.gd::reduced_motion` |
| `confirm_sim_round` | true | `scripts/state/GameState.gd::confirm_sim_round` |
| `screen_size` | "standard" | `scripts/state/GameState.gd::screen_size` |
| `screen_orientation` | none; rewritten to portrait on launch | `scripts/state/GameState.gd::clamp_saved_orientation` |
| `fullscreen` | true | `scripts/state/GameState.gd::fullscreen` |
| `battery_saver` | false | `scripts/state/GameState.gd::battery_saver` |
| `screen_shake` | true | `scripts/state/GameState.gd::screen_shake_on` |
| `vignettes` | true | `scripts/state/GameState.gd::vignettes_on` |
| `match_figures` | false | `scripts/state/GameState.gd::match_figures_on` |
| `match_3d` | false, and off whatever is saved in a `no_3d` build | `scripts/state/GameState.gd::match_3d_on` |
| `graphics` | `Oval3DQuality.HIGH` ("high") | `scripts/state/GameState.gd::graphics_quality` |
| `match_speed` | 4.0; anything but 1, 2, 4 or 8 reads as 4 | `scripts/state/GameState.gd::match_speed` |
| `match_way` | "watch"; anything but "watch" or "skip" reads as "watch" | `scripts/state/GameState.gd::match_way` |
| `tutorials` | true | `scripts/state/GameState.gd::new_career_tutorials` |
| `controversies` | true | `scripts/state/GameState.gd::new_career_controversies` |
| `supplements` | the `controversies` value | `scripts/state/GameState.gd::new_career_supplements` |
| `board_patience`, `rival_recruiting` | board: `DifficultyDials.default_key`; rivals: from the old `difficulty` key ("normal") | `scripts/state/GameState.gd::new_career_dial` |
| `seen_<name>_intro` | false | `scripts/state/GameState.gd::intro_due`, `scripts/ui/HubScene.gd::_show_weekly_loop_intro` |
| `storage_asked`, `storage_notice_shown` | false | `scripts/ui/Main.gd` (`WebStorage.ASKED_KEY`, `SHOWN_KEY`) |
| `forge_player`, `forge_club` | {} | `scripts/state/GameState.gd::forge_player`, `scripts/state/GameState.gd::forge_club` |

### Environment variables read by game code

| Setting | Controls | Source | Default | Required | Read in |
|---|---|---|---|---|---|
| `HEAD_SSS` | Removed: was the subsurface strength of the 3D head shader | env | n/a | no | none: `Oval3D.socket_head` and its read were removed (F-048) |
| `dpr` URL query | Caps the Web page's device pixel ratio (else 3 with a fine pointer, 2 without) | page URL | as stated | no | the `Web` preset's `html/head_include` script |

### Test seams (hardcoded, set only by tests and captures)

Static or instance flags in game code that a test sets to stand in for a platform. They default to off and no shipped code path sets them.

| Flag | Stands in for | Declared in |
|---|---|---|
| `test_main_thread_load`, `test_warm` | a browser's main-thread load; a background warm load in a headless run | `scripts/core/Router.gd` |
| `web_ratio_test`, `force_web`, `force_web_phone`, `force_touch` | a browser's pixel ratio; a browser; a phone's browser; a touch screen | `scripts/core/ScreenLayout.gd` |
| `test_cover` | the loading cover in a headless run | `scripts/core/ScreenTransition.gd` |
| `force_phone`, `test_motion` | a phone; motion in a headless run | `scripts/ui/Feel.gd` |
| `web_still` | a browser's still loading ball | `scripts/ui/LoadFlair.gd` |

### Test and tooling switches (env-driven)

`tools/run_tests.sh`:

| Setting | Controls | Default |
|---|---|---|
| `GODOT` | Godot binary | `godot` on PATH |
| `SUITE_TIMEOUT` | Time limit per suite, in seconds; when set it applies to every suite | 900, or 3000 for a suite in `tools/ci_long_suites.txt` |
| `SUITES_ONLY` | Skip the dataset, export and harness steps after the suites | 0 |
| `EXTRAS_ONLY` | Run only those steps and the harness self-test, no suites | 0 |
| `SKIP_STATIC` | Leave out the steps that need no Godot (static lints, dataset, suite seeds, intake harness, offline promise) | 0 |
| `SKIP_VERSION_CHECK` | Leave out `tools/check_version.py` | 0 |
| `SKIP_AUTOLOAD_LINT` | Leave out `tools/lint/autoload_reach.py` before the suites | 0 |
| `STOP_ON_FAILURE` | Stop at the first failing suite | 0 |
| `SUITE_RESULTS` | File that gets one "<suite> <pass, checks or crash>" line per suite | unset |
| `VERBOSE` (or `--verbose`) | Print every step | 0 |
| `--quick` | No re-import when `.godot/` exists, and `SUITES_ONLY=1` | off |
| `LOG_DIR` | Where logs go | a new temp folder |
| `RUNNER_DIR` | Where the suite runners are | `tests` |
| `FN_TIMINGS` | Per-function timing file (passed to each suite) | `$LOG_DIR/fn-timings.tsv` |
| `GITHUB_ACTIONS` | Print errors as job annotations | unset |

The script also sets `SUITE_NAME`, `FN_TIMINGS`, `XDG_DATA_HOME` and `APPDATA` (both the same new temp folder, `APPDATA` as a Windows path) for each suite process. Before the first suite it runs the safety guard with those two and `TEST_RUN_DATA` (the same folder) set; see [Test layers and the safety guard](#test-layers-and-the-safety-guard).

Read by test suites: `BALANCE_CHECKS=1` makes balance-gated checks fail instead of logging `BALANCE_DEFERRED` (`tests/balance_gate.gd::on`; no workflow sets it). `CI` (any value) cuts `tests/test_coach_arcs.gd` from 10 seasons to 3, and `COACH_ARCS_SEASONS` overrides it. `ERA_MONEY_TO` (default 2000), `NOEMU`, `HUBSHOT` and `AWARDS_SNAPSHOT_WRITE` tune or dump single suites.

Other scripts:

| Script | Settings |
|---|---|
| `tools/export_builds.sh` | `GODOT`; `ALLOW_DIRTY=1` to export with uncommitted changes (never upload such a build); `ARD_KEYSTORE`, `ARD_KEYSTORE_PASS_FILE`, `ARD_KEYSTORE_ALIAS` for Android signing (see Secrets) |
| `tools/balance.sh` | `GODOT`; `JOBS` (workers, default cores minus 2); `OUT` (run folder, default `.balance/<timestamp>`) |
| `tools/prepush.sh` | `BASE` (default `origin/main`); `ALLOW_TODO=1` for a PR that edits `docs/TODO.md` |
| `tools/epic_assets.sh`, `tools/ground_assets.sh` | `EPIC_ASSETS_TOKEN`; `EPIC_ASSETS_CACHE`, `GROUND_ASSETS_CACHE` ([external-integrations.md](../architecture/external-integrations.md#private-asset-repo-ard-asset-pipeline)) |

The scripts under `tools/` written in GDScript read about 158 more variable names across 91 files, one family per folder. `tools/audit/` (59 names) reads `AUDIT_SEED` (the first match seed, default 2026 in `tools/audit/parity_impl.gd`) and per-audit sizes and arms such as `SYN_REPS` and `TIRED_REPS`. `audit.yml` passes them through its `env` input as `KEY=VALUE` pairs. `tools/visual/` (85 names) reads the capture output and frame (`CAP_OUT`, `CAP_W`, `CAP_H`, `CAP_CLUB`, `CAP_DIR`) and per-shot knobs. `tools/oval3d/` (13) reads animation retime and render knobs. `tools/balance/` reads `AUDIT_SEED`, and `tools/fault_scan/` reads `FAULTSCAN_BASE`. Each script's header comment names its own.

### CI settings

| Setting | Controls | Where |
|---|---|---|
| `GODOT_VERSION` | Godot downloaded by CI ("4.7.2") | `env:` in `audit`, `capture`, `fault-scan`, `ground-shots`, `nightly`, `run_on_github`, `tests`, `ui-review` (twice) and `web`; `.claude/hooks/install_godot.sh` copies it from `tests.yml` |
| `vars.QUEUE_RUNNER` | "pc" sends `tests.yml` jobs to the self-hosted runners | repo variable ([external-integrations.md](../architecture/external-integrations.md#self-hosted-runners-the-directors-pc)) |
| `workflow_dispatch` input `changed_files` | Pretend a PR changed these files and run only the suites they select | `tests.yml` |
| PR label `roadmap` | Allows a PR to edit `docs/TODO.md` | `tests.yml` plan job |
| `tools/ci_shards.txt` | Which suites each of the 12 shards runs; re-planned by `tools/plan_ci_shards.py` from a green main run's timings | read by `tools/ci_shards.py` |
| `tools/ci_long_suites.txt` | Suites that never run on a PR; `nightly.yml` runs them | read by `tools/run_tests.sh`, `nightly.yml` |

## Secrets

The game holds none. Nothing in the repo stores a secret value.

- **Android release signing.** The key lives outside the repo. `tools/export_builds.sh` reads `ARD_KEYSTORE`, `ARD_KEYSTORE_PASS_FILE` and `ARD_KEYSTORE_ALIAS` (each has a default outside the repo), and passes the key to Godot only as `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER` and `_PASSWORD` for the export process. `export_presets.cfg` holds `package/signed=true` and no credential, and `export_credentials.cfg` is git-ignored. The mechanism is described in [security.md](../security/security.md#secrets-and-attestation).
- **CI secrets** (`MERGE_TOKEN`, `EPIC_ASSETS_TOKEN`, the workflow token, the runner registration token) are GitHub Actions secrets or typed in at setup. [external-integrations.md](../architecture/external-integrations.md#github-actions-and-the-github-api) owns them, including the admin-token fallback (F-046).
- **itch.io upload.** butler's login lives outside the repo ([ITCH_UPLOAD.md](../ITCH_UPLOAD.md)).

## Build / deploy profiles

All five presets export `all_resources`, ship `build_info.txt` and `data/histories/*.hist`, and leave out `docs/*`, `tests/*` and the `debug_draw_3d` and `openvat_animated` addons (`debug_draw_3d` itself was removed from `addons/`, F-058; its filter entry is left in the presets). The Android presets build `armeabi-v7a` and `arm64-v8a` and carry version code 20138.

| Profile | Selected by | Differences | Notes |
|---|---|---|---|
| `Android` | `tools/export_builds.sh android` | `no_3d`; leaves out `tools/*`, `assets/grounds/*` and the heavy `assets/oval3d/` files; package `com.gabebartolo.aussierulesdynasties` | itch APK |
| `Windows Desktop` | `tools/export_builds.sh windows` (and by default) | `no_3d`; same exclusions; S3TC/BPTC textures only; `codesign/enable=false` | itch exe |
| `Web` | `web.yml` through `tools/web_texture_packs.py`; `tools/export_builds.sh web` | `no_3d`; same exclusions; `variant/thread_support=true` (needs itch's SharedArrayBuffer option); `html/experimental_virtual_keyboard=true` (checked by `tools/check_export_data.sh`); PWA off | Textures split into `index.textures_pc.pck` and `index.textures_phone.pck` |
| `Android 3D probe` | by hand | `perf_probe` (opens the probe scene); keeps `tools/*`, ground models and the grounds' `.bin` files; package suffix `.probe`; `runnable=false` | Performance probe, OP-004 |
| `Android with 3D` | by hand | no custom feature; keeps the 3D files and the grounds' `.bin` files; same package as `Android` | Not exported by any script |

**Versioning.** `application/config/version` is the one build number. `tools/check_version.py` fails when another copy appears in `scripts/` or `export_presets.cfg` (the Android `version/name` and Windows file and product versions must stay empty), and when an Android `version/code` is not 20000 + major x 10000 + minor x 100 + patch. `tools/bump_version.py` raises the patch and the code together. The `tests.yml` plan job runs the check once.

**Build label.** `tools/export_builds.sh` and `web.yml` write `git rev-parse --short HEAD` to `build_info.txt` (git-ignored) before exporting. `BuildInfo.label` shows "<version> (<sha7>)".

**Web build.** `web.yml` runs at 15:30 UTC (02:30 Melbourne in summer) and on dispatch. It imports, runs `tools/web_texture_packs.py`, which rewrites `export_presets.cfg` for one `--export-release` of `Web` and two `--export-pack` family presets and then puts the file back, and uploads `build/web/` as an artifact kept 14 days. `scripts/core/WebPacks.gd::_init` mounts the family pack the page fetched.

**CI layout (`tests.yml`).** A pull request, a push to main (outside `docs/**` and `**/*.md`) or a dispatch starts it. Jobs: `plan` decides whether game files changed, which suites the change selects (`tools/select_suites.py`, plus a smoke set), the shard matrix and the runner; `lint` runs the static checks and pinned gdlint; `preflight` (pull requests only) imports and compile-checks every suite runner (`tools/ci_preflight_compile.sh`); `shard` runs each shard's suites with `SUITES_ONLY=1` and retries a crash once; `extras` runs `SKIP_STATIC=1 SKIP_VERSION_CHECK=1 EXTRAS_ONLY=1`; `test`, the required check, passes when the others did. Drafts run only `test`. `nightly.yml` (16:00 UTC) runs the long suites with longer limits. The header comment says the plan job always runs on GitHub, while its `runs-on` sends it to `afl-plan` when `QUEUE_RUNNER` is "pc" (F-057).

## Library security settings

None apply. The project installs no authentication, session, admin, API, CORS or rate-limit library; the game has no accounts and no server. The installed addons are `sky_3d` 2.1 and `openvat_animated` 0.0.2 (both enabled in the editor); `debug_draw_3d` (a GDExtension, 1.7.3, with editor telemetry) was removed from `addons/` (F-058; see [analytics-events.md](analytics-events.md#developer-tool-telemetry)). The one dev-only Python dependency is `gdtoolkit==4.5.0` (`tools/lint/requirements.txt`). The platform settings that bear on security are listed in [security.md](../security/security.md#build-contents-and-platform-settings).

## Security settings: test versus deployed

Test settings: `tools/run_tests.sh`, which runs each suite as `"$GODOT" --headless --fixed-fps 60 --path . --script tests/run_<suite>_tests.gd` with the editor binary. Deployed settings: the `Android`, `Windows Desktop` and `Web` presets in `export_presets.cfg`, selected by `tools/export_builds.sh` and `web.yml` with `--export-release`.

| Setting | Test value | Deployed value | Differs | Effect on tests |
|---|---|---|---|---|
| Binary | editor, headless (debug features on) | release export template | yes | Release-only behaviour isn't exercised |
| `no_3d` feature | not set: 3D code paths on, `match_3d` honoured | set: `three_d_in_build` false | yes | The suites test the 3D view that the itch builds leave out; the `no_3d` path of `match_3d_on` and the Forge's 2D fallback run only where a test fakes it |
| `web`, `threads`, `mobile`, phone tags | not set; tests use the seams above | set by the platform | yes | Browser and phone paths are proven only through `force_*` and `test_*` flags, not the real tags |
| File set | the whole source tree | the preset's include and exclude filters | yes | `tools/check_export_data.sh` closes part of the gap: it exports a pack with the Android preset's filters and loads the player data from it |
| User data folder | a new temp folder per run, passed as `XDG_DATA_HOME` (Linux) and `APPDATA` (Windows); the safety guard stops a run whose folder is anywhere else | Godot's default `user://` | yes | None for behaviour. Before 2026-12-03 the script set only `XDG_DATA_HOME`, so local Windows runs shared one `user://` (F-059, fixed) |
| Android permissions | not used | `permissions/vibrate` only | n/a | Checked statically by `tools/check_android_permissions.py` in the lint job, not at run time |
| `user_data_backup/allow` | not used | true | n/a | No test covers Android's backup of saves |
| Web `html/head_include` | not used | constant style and script, no CSP | n/a | The page script and the `dpr` query aren't run by any suite |
| Save decoding (`allow_objects`) | the same code | the same code | no | Tests exercise the real gate |
| Ground-pack manifest | absent | absent | no | `tools/check_ground_packs.sh` tests the download against a local server |
| Frame clock | fixed 60 fps (`--fixed-fps 60`) | real time, `max_fps` 60 | yes | Timing under a slow device isn't tested |
| Balance-gated checks | logged, not failed (`BALANCE_CHECKS` unset) | n/a | n/a | Balance thresholds aren't enforced until `BALANCE_CHECKS=1` |

## Scripts

| Script | Command | Purpose |
|---|---|---|
| Tests | `tools/run_tests.sh [suites]`, `tools/run_tests.sh --quick <suite>` | Import, every suite (or the named ones), then the dataset, export, harness and offline checks |
| Test layers | `tools/test_layer.sh <unit\|integration\|e2e\|all> [--list\|--smoke] [--quick]` | `test:unit`, `test:integration`, `test:e2e` and `test:all`: one layer's suites through `tools/run_tests.sh` (below) |
| Runner self-test | `tools/test_run_tests.sh` | Proves the runner fails on a test that never ran, and runs the safety guard's self-test |
| Safety guard self-test | `tools/test_safety_guard.sh` | Proves the guard passes a local run and stops a non-local one |
| Before a push | `tools/prepush.sh` | The Godot-free checks CI's lint and plan jobs run, then the suites CI will pick |
| Suite list | `tools/list_suites.sh`, `python3 tools/select_suites.py --base origin/main` | Every suite; the suites a change selects |
| Balance | `tools/balance.sh match 1000 [--a-root <main checkout> --b ""]` | Seeded matches against real AFL rates ([tools/balance/README.md](../../tools/balance/README.md)) |
| Behaviour | `tools/balance.sh behaviour --logs <folder of *.poslog.jsonl>` | Position logs scored against real AFL player behaviour, each ground on its own; no match is played ([tools/balance/README.md](../../tools/balance/README.md#behaviour)) |
| Lint | `tools/run_screen_lint.sh`, gdlint with `tools/lint/gdlintrc` | Static rules ([tools/lint/README.md](../../tools/lint/README.md)) |
| Version | `python3 -I tools/bump_version.py`, `python3 -I tools/check_version.py` | Raise the build number; check it has one source |
| Builds | `tools/export_builds.sh [windows] [android] [web]` | Release builds into `builds/` ([ITCH_BUILDS.md](../ITCH_BUILDS.md)) |
| Private assets | `tools/epic_assets.sh fetch`, `tools/ground_assets.sh fetch` | Copy in the MetaHuman files and ground models |
| Ground packs | `tools/ground_packs/export.sh <android\|windows\|web> <out>` | One pack per ground plus `ground_packs.json` |
| Audits on CI | `gh workflow run audit.yml -f env="KEY=VALUE ..."` | Long seeded runs off this machine ([tools/audit/README.md](../../tools/audit/README.md)) |

### Test layers and the safety guard

There is no package manifest, so the four entry points are shell commands. Each runs suites through `tools/run_tests.sh`:

| Entry point | Command | Suites | Smoke suite (`--smoke`) |
|---|---|---|---|
| `test:unit` | `tools/test_layer.sh unit` | 66: suites that neither tap nor touch a career save | `attributes` |
| `test:integration` | `tools/test_layer.sh integration` | 76: suites whose runner or `tests/test_<name>.gd` names `CareerSave`, `save_career` or `load_career`; they read and write real save files in the run's own folder, with no mock | `save_release`: every frozen save from version 1 on opens and saves, an older one is refused in words |
| `test:e2e` | `tools/test_layer.sh e2e` | 78: suites that name `tests/tap.gd` or `tests/screens/`, so they tap the screen like a finger, headless | `full_route`: real taps from the main menu to the hub |
| `test:all` | `tools/run_tests.sh` | all 177, plus the dataset, export and harness checks | `tools/test_layer.sh all --smoke` runs the three smoke suites |

Counts are from 2026-12-03. A suite's layer comes from what its files name, so a new suite joins one with no list to edit, and a suite that taps and saves (`save_release`) is in both e2e and integration. `--list` prints a layer's suites without starting Godot. Outside CI (`GITHUB_ACTIONS` unset) a whole layer runs only with `GO` set, since each is 40 to 85 minutes of suites; `--list` and `--smoke` always run. CI is unchanged: `tests.yml` still runs every suite in its shards, so the layers are a way to pick suites, not a new job.

The safety guard is `tests/safety_guard.gd`. `tools/run_tests.sh` starts it once per run, before the first suite, with the suites' own environment, and the run stops if it doesn't print `Safety guard: ok`. It reads the values the suites will really get and fails closed:

| Target | Read from | Test value | Passes when |
|---|---|---|---|
| Ground-pack download host, the one place game code fetches from | `scripts/ui/match/GroundPacks.gd::base_url`, from the `url` in `res://ground_packs.json` | none: a source checkout has no manifest. `tools/check_ground_packs.sh` writes one pointing at `http://127.0.0.1:<port>/grounds` while it runs | there is no url, or its host is `localhost`, `::1` or `127.x.x.x` |
| Storage: the user data folder for saves, settings and fetched packs | `OS.get_user_data_dir()` | the run's own temp folder (`TEST_RUN_DATA`) | it lies inside `TEST_RUN_DATA`; an unset `TEST_RUN_DATA` stops the run |

The game has no database, mail, payment, account or other external API to check. `JavaScriptBridge` runs only in a Web build. The `epic_assets.sh` and `ground_assets.sh` fetches at the top of `run_tests.sh` read build inputs from the private asset repo before any test starts, and neither is something the code under test talks to (the `debug_draw_3d` editor telemetry, F-058, went with the addon's removal). Each guard start loads the project's autoloads, about 25 s on the shared PC.

## Local dev setup

1. Install Godot 4.7.2 (the version CI pins in `GODOT_VERSION`) and point `GODOT` at its console binary, or put it on PATH as `godot`. For lint, `pip install -r tools/lint/requirements.txt`.
2. For the 3D suites and any export, run `tools/epic_assets.sh fetch` and `tools/ground_assets.sh fetch`. They need read access to the private asset repo, through `EPIC_ASSETS_TOKEN` or your own git credentials. A fresh clone has no stadium models or MetaHuman files.
3. Run `godot --headless --import` once, or let `tools/run_tests.sh` do it.
4. Run `tools/run_tests.sh <suite>` (or `--quick`), or one layer's smoke suite with `tools/test_layer.sh <layer> --smoke --quick`. The editor run uses no custom feature tag, so it behaves like the `Android with 3D` build, not like the itch builds.
5. For an Android release build, supply the three `ARD_KEYSTORE*` variables (or their defaults outside the repo) and the Android SDK path in Godot's editor settings, then run `tools/export_builds.sh android`.

## Gotchas for implementers

- **The editor is not the itch build.** Tests and editor runs have the 3D view; the itch presets carry `no_3d`. Check `GameState.three_d_in_build()` before relying on anything 3D.
- **`export_builds.sh` comments overstate what ships.** They say the Android and Windows builds carry every ground; the presets leave the grounds out (F-056).
- **One version number.** Never write the version or an Android version code anywhere but `project.godot` and the code `bump_version.py` keeps; `check_version.py` fails CI.
- **`web_texture_packs.py` rewrites `export_presets.cfg`** during a Web export and puts it back. An interrupted run can leave the file changed.
- **The `perf_probe` main scene lives in `tools/`,** which only the probe preset ships.
- **Player settings are read fresh each time.** `get_setting` loads the file on every call, so a default changed in code applies at once to any device that never saved the key.
- **A test seam left on changes behaviour for every later test in the same process,** since most are static. Reset them in the test that sets them.
- **`HEAD_SSS`**, the only environment variable game code read, was a leftover test hook and was removed (F-048).

## Accuracy audit

2026-12-03, at 497fe672b. Human-voice pass by hand (the human-voice command isn't available here).

- `project.godot` and `export_presets.cfg`: each key and value in the tables was read from the files. The preset filters, feature tags, architectures, version codes and Web options were read line by line. The keystore fields were not read.
- Feature-tag readers: every `OS.has_feature` call in `scripts/` was listed with grep, and each cited function was found by its enclosing `func`.
- Player settings: every `get_setting` call in `scripts/` was listed with its default, and every `set_setting` key was matched against the table. `match_3d` was missing from data-model.md and is added there.
- Environment variables: every `OS.get_environment` and `OS.has_environment` call in `scripts/` (one), `tests/` (nine names) and `tools/**/*.gd` (counted per folder) was listed. `tools/*.sh` switches were read from the scripts' assignments and header comments; `tools/export_builds.sh` was read only with targeted searches that avoid its keystore lines.
- CI: `GODOT_VERSION` in each workflow, `tests.yml` triggers, jobs, `runs-on` and the run lines that set `run_tests.sh` switches, and the `web.yml` and `nightly.yml` schedules.
- No secret value, key path, password or alias appears in this doc.
- Findings raised: F-056 (`export_builds.sh` comments against the presets), F-057 (`tests.yml` header against the plan job's runner). Cited: F-046, F-048.
- Not checked: Godot engine defaults for settings `project.godot` doesn't set, and each `tools/` GDScript variable's own default.

2026-12-03, at 4296c54f8 (intake:document-analytics). Library security settings said the `debug_draw_3d` version isn't recorded. The editor library `libdd3d.windows.editor.x86_64.dll` carries the docs URL `dd3d.dmitriysalnikov.ru/docs/1.7.3`, so the line now gives 1.7.3 and links the addon's editor telemetry. Finding raised: F-058.

2026-12-03 (intake:testing-setup). The user data row said local Windows runs share one `user://`; `tools/run_tests.sh` now also sets `APPDATA` per run, so the row, the suite-environment line and the Scripts table changed, and the new section Test layers and the safety guard was added. Checked against `tools/run_tests.sh`, `tools/test_layer.sh`, `tests/safety_guard.gd` and `tools/test_safety_guard.sh` as written, with layer counts from `tools/test_layer.sh <layer> --list`. Finding raised and fixed: F-059.
