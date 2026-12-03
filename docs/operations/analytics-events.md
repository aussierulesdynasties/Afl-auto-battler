---
command: intake:document-analytics
verified: 4296c54f8
sources:
  - scripts/core/ProblemReport.gd
  - scripts/ui/match/GroundPacks.gd
  - export_presets.cfg
  - tools/check_android_permissions.py
related:
  - architecture/external-integrations.md
  - operations/configuration.md
  - architecture/api-reference.md
  - security/security.md
  - domain/features.md
  - system-description.md
---
# Analytics Events

The game has no product analytics. No code in the repo sends a user-behaviour event anywhere, so the event catalog below is empty. This doc records how that was established, which local data was classed as not analytics, and the one telemetry sender in the project, a developer-editor addon that no build ships.

**Sources of truth (read these if this doc and the code disagree):**
- `scripts/ui/match/GroundPacks.gd::fetch`: the only HTTP client in the game ([external-integrations.md](../architecture/external-integrations.md#ground-pack-host))
- `export_presets.cfg`: each preset's `exclude_filter` and the Web preset's `html/head_include`
- `tools/check_android_permissions.py::ALLOWED`: Android builds may ask for vibrate and nothing else
- `scripts/ui/Main.gd::OFFLINE_PROMISE`: "Plays offline. No ads, no account."

> Crash and error telemetry: none. The nearest thing is the player's own "Report a problem" note, which only goes to the clipboard (OP-020 in [api-reference.md](../architecture/api-reference.md)). There are no metrics or tracing pipelines in the game; CI and developer tooling are covered in [external-integrations.md](../architecture/external-integrations.md).

## Setup and enablement

There is no analytics provider, wrapper, event definition, consent gate or sampling. Nothing is initialized, so nothing is on or off per platform or environment.

Three things keep it that way in shipped builds:

- Every Android preset may request only the vibrate permission (`tools/check_android_permissions.py::problems`), which CI checks. Without the internet permission an Android build can't reach the network at all.
- No preset uses a Gradle build (`gradle_build/use_gradle_build=false`), and the repo holds no Android plugin (`.aar`, `.jar`, `.gdap`), so no third-party SDK is linked in.
- The Web preset's `html/head_include` holds a meta tag, a style block and a device-pixel-ratio cap, with no tracking script; `html/custom_html_shell` is empty, so the page is Godot's default shell.

The ground-pack download is the game's only network call, and no shipped build turns it on ([external-integrations.md](../architecture/external-integrations.md#ground-pack-host)). It is a single unauthenticated GET for a file and carries no identity or event data.

## Event catalog

| Event | When it fires | Params | Call site(s) |
|---|---|---|---|
| none | | | |

0 events defined, 0 emitted. There is no definition to check call sites against, and no emit call site exists.

## Identity, properties, and screen/page logging

| Wrapper | Purpose | Status |
|---|---|---|
| none | | no identify, reset, user or group property, or screen-view call exists |

The game has no accounts ([user-model.md](../domain/user-model.md)), so there is nothing to identify.

## What is not product analytics

Local data that stays on the device, and repo data that never came from one. None of it is sent anywhere by the game.

| Item | Where | How it was classed |
|---|---|---|
| Report a problem | `scripts/core/ProblemReport.gd::copy`, fed by `scripts/core/ProblemReport.gd::start_feed` and `scripts/core/ProblemReport.gd::note_feed` from `scripts/ui/MatchScene.gd`; the button is `scripts/ui/OptionsSheet.gd::_report` | Player-started diagnostic. It goes to the clipboard only and leaves the device only if the player pastes it into a message. Contents: [features.md](../domain/features.md#report-a-problem) |
| Career save and in-game stats | `scripts/state/CareerSave.gd::DEFAULT_PATH` (`user://career.save`) | Local save data ([data-model.md](../architecture/data-model.md)) |
| Device settings | `scripts/state/GameState.gd::settings_path` (`user://settings.cfg`) | Local preferences ([configuration.md](configuration.md)) |
| Engine log output | `print`, `push_error` and `push_warning` calls in `scripts/` | Local console and engine log only. `project.godot` sets no `debug/file_logging` key, so Godot's defaults decide whether a log file is written |
| Phone perf probe | `tools/perf/oval3d_phone.gd`, main scene of the "Android 3D probe" preset (OP-004 in [api-reference.md](../architecture/api-reference.md)) | Developer measuring build. It writes `user://oval3d_phone.txt` and shows a table to screenshot by hand |
| Perf, timing and CI data | `tools/perf/*`, `tools/ci_suite_timings.json`, timing probes under `tools/oval3d/` | Developer and CI data kept in the repo, never collected from a player's device |

## Developer-tool telemetry

The vendored `debug_draw_3d` GDExtension (added in #1922; the editor library names docs version 1.7.3) sends editor usage statistics to a third-party host. Nothing in the game uses it, and no build ships it. See F-058.

- **What it sends:** the addon's README says anonymous editor usage time, with library version, engine version, OS, architecture and locale. It also says libraries without editor support, and previews run from the editor, collect nothing.
- **Where the code is:** the host `telemetry.dmitriysalnikov.ru` appears in the four editor libraries (Windows x86_64, Linux x86_64 and arm64, macOS universal) and in none of the export-template libraries.
- **When it loads:** Godot registers the extension for the project (the git-ignored `.godot/extension_list.cfg` lists it), so it loads whenever the project opens in the editor, even though no script in `scripts/` or `tools/` calls DebugDraw3D or DebugDraw2D.
- **Switch:** the editor setting `debug_draw_3d/settings/telemetry_state`. It is per machine and not in the repo, so its value on any developer machine is unknown.
- **Not in builds:** every preset in `export_presets.cfg` lists `addons/debug_draw_3d/*` in its `exclude_filter`.
- **Unknown:** whether headless test runs, which use the editor binary locally and in CI, send it.

It is out of scope for the event catalog. The service is also listed in [external-integrations.md](../architecture/external-integrations.md#developer-tooling).

## Gotchas for implementers

- **Any analytics breaks the offline promise.** The menu tells players "Plays offline. No ads, no account." (`scripts/ui/Main.gd::OFFLINE_PROMISE`). An Android SDK would also need the internet permission, which `tools/check_android_permissions.py` fails in CI.
- **The problem report is not telemetry.** It stays on the clipboard. Making it send anything would be a new network call, under the same promise.
- **Addons can phone home on their own.** `debug_draw_3d` does it from the editor with no game code calling it (F-058). Check a new addon's binaries and README for telemetry before adding it.
- **If events are ever added, the call site is the contract.** Document each emit where it fires, not only where it is defined.

## Accuracy audit

2026-12-03, at 4296c54f8. Human-voice pass by hand (the human-voice command isn't available here).

- No analytics: grep over all tracked files outside `docs/` for analytics and crash SDK names (analytic, telemetr, firebase, gameanalytics, amplitude, posthog, mixpanel, sentry, crashlytics, admob, gtag, plausible, matomo, sendBeacon, `fetch(`). The only real hit was the `debug_draw_3d` README; the rest were the Analytical archetype and the word "plausible".
- Network code: grep over `.gd`, `.tscn`, `.html`, `.js` and `.cfg` for HTTPRequest, HTTPClient, StreamPeer, WebSocket, PacketPeerUDP, ENet, `shell_open` and JavaScriptBridge. Only `GroundPacks.gd` makes a request; every JavaScriptBridge call is the one external-integrations.md lists.
- Builds: `export_presets.cfg` read for `exclude_filter`, `use_gradle_build` and the Web `html/*` keys; the tracked files searched for `.aar`, `.jar` and `.gdap`; `tools/check_android_permissions.py` read.
- Local items: every `user://` path in `scripts/` listed (three); `ProblemReport.gd` read with its four callers; `oval3d_phone.gd` read for its outputs.
- debug_draw_3d: the README read; `grep -rlaF "telemetry.dmitriysalnikov.ru"` over `addons/debug_draw_3d/libs` matched the four editor libraries only; grep for DebugDraw3D and DebugDraw2D in `scripts/` and `tools/` found nothing; `.godot/extension_list.cfg` read locally.
- Not checked: Godot's own default for file logging; whether the addon sends anything in a headless run; any machine's `telemetry_state` value.
- Findings raised: F-058.
