---
command: intake:document-api
verified: ffb786f67
sources:
  - project.godot
  - scripts/core/WebPacks.gd
  - scripts/core/Router.gd
  - scripts/core/ScreenLayout.gd
  - scripts/core/ScreenTransition.gd
  - scripts/core/MusicManager.gd
  - scripts/core/WebStorage.gd
  - scripts/core/ProblemReport.gd
  - scripts/state/GameState.gd
  - scripts/state/CareerSave.gd
  - scripts/ui/Main.gd
  - scripts/ui/SaveFiles.gd
  - scripts/ui/OptionsSheet.gd
  - scripts/ui/match/GroundPacks.gd
  - scripts/ui/match/Oval3D.gd
related:
  - security/security.md
  - architecture/file-tree.md
  - architecture/data-model.md
  - architecture/external-integrations.md
  - domain/user-model.md
  - domain/features.md
  - security/authorization.md
  - flows/user-flow.md
  - operations/configuration.md
  - operations/analytics-events.md
  - system-description.md
---
# API Reference

The game has no server, no web routes, no remote calls and no accounts. It is one Godot process playing for one person on their own device. This document treats as its API every place where something outside the game's own code starts game code: the operating system, the browser page around the Web build, files the player picks, the ground-pack download, and how the game is launched. Calls between the game's own scripts are not operations here; the `##` comments on each script document them, and [In-game module surface](#in-game-module-surface) says where to start.

**Sources of truth (read these if this doc and the code disagree):**
- `project.godot` (`[autoload]`, `run/main_scene`, `run/main_scene.perf_probe`) and `export_presets.cfg` (`custom_features`)
- `scripts/core/Router.gd`, `scripts/state/GameState.gd`, `scripts/ui/Main.gd`, `scripts/ui/OptionsSheet.gd`: where each outside event lands
- `scripts/core/WebStorage.gd`, `scripts/ui/SaveFiles.gd`, `scripts/core/ScreenLayout.gd`, `scripts/ui/match/GroundPacks.gd`: the browser page and the network
- `scripts/state/CareerSave.gd`: what an imported or restored file must be

## Runtime

| Property | Value | Source |
|---|---|---|
| API style | In-process and event-driven: OS notifications, input events, JavaScript bridge callbacks, file dialogs, one HTTP client. No server side | `project.godot` `[autoload]` |
| Runtime | Godot 4.7, GDScript | `project.godot` `config/features`; see [file-tree.md](file-tree.md) |
| Entry module | `scenes/Main.tscn` (script `scripts/ui/Main.gd`), after the 7 autoloads in `project.godot` order | `project.godot` `run/main_scene` |
| Deploy | Exported builds (Android, Windows, Web) uploaded to itch.io by hand | `export_presets.cfg`; see [external-integrations.md](external-integrations.md#itchio) |

**Authentication and permission, for every row below:** none. There is one principal, the person holding the device, and every operation runs with the game's full rights over its own `user://` folder. The trust boundaries are the files the player picks (OP-013), the browser page, which is the game's own origin (OP-009 to OP-012), and the ground-pack host (OP-018), which no shipped build turns on.

## Operations

Route listing: not run (no router or server exists). The inventory was built by hand from `project.godot` `[autoload]` (7 entries) and this grep of the boundary hooks, 35 matches in 18 files at ffb786f67:

```
git grep -nE "JavaScriptBridge\.(create_callback|eval|download_buffer)|func _notification|func _(unhandled_)?input\(|get_cmdline_args|OS\.get_environment|load_resource_pack|FileDialog\.new|clipboard_set|HTTPRequest\.new" -- scripts
```

Eight of the 18 files (`FormationView`, `MatchScene`, `PagedRows`, `PitchView`, `SkipTap`, `WordPress`, `BenchDrawer`, and `Main`'s resize handler) handle on-screen gestures and resizes inside one screen. Those belong to the user flows, not this inventory. So do the handlers that lay a line or a row out at its own width, added when the menus were rebuilt in December 2026, in `UiKit`, `UiParts`, `DealParts`, `DraftParts`, `ScoutingScene` and `CallParts`. The rows below also cover the menu buttons that reach the career files, found from the callers of `scripts/ui/SaveFiles.gd` and `scripts/state/CareerSave.gd`.

| Id | Method | Path | Source | Handler | Authentication | Permission (resolved) |
|----|--------|------|--------|---------|----------------|------------------------|
| OP-001 | EVENT | launch (Web): mount `textures.pck` | app | `scripts/core/WebPacks.gd::_init` | none | local player (no check in code) |
| OP-002 | EVENT | launch: read `user://settings.cfg` | app | `scripts/state/GameState.gd::_ready` | none | local player (no check in code) |
| OP-003 | EVENT | launch: main scene opens | app | `scripts/ui/Main.gd::_ready` | none | local player (no check in code) |
| OP-004 | EVENT | launch with feature `perf_probe`: probe scene | app | `project.godot` `run/main_scene.perf_probe` | none | local player (no check in code) |
| OP-005 | EVENT | OS back request (Android back gesture) | app | `scripts/core/Router.gd::_notification` | none | local player (no check in code) |
| OP-006 | EVENT | input `ui_cancel` (Escape) | app | `scripts/core/Router.gd::_unhandled_input` | none | local player (no check in code) |
| OP-007 | EVENT | input mouse back button | app | `scripts/core/Router.gd::_input` | none | local player (no check in code) |
| OP-008 | EVENT | OS pause, focus out or close request | app | `scripts/state/GameState.gd::_notification` | none | local player (no check in code) |
| OP-009 | EVENT | browser `popstate` via `window.__aflBack` | app | `scripts/core/Router.gd::_hook_browser_back` | none | same-origin page (no check in code) |
| OP-010 | EVENT | browser storage answer via `window.__aflPersist` | app | `scripts/core/WebStorage.gd::answer` | none | same-origin page (no check in code) |
| OP-011 | EVENT | browser file picker answer via `window.__aflImport` | app | `scripts/ui/SaveFiles.gd::_web_pick` | none | same-origin page (no check in code) |
| OP-012 | QUERY | browser page facts and page lock | app | `scripts/core/ScreenLayout.gd::_web_ratio` | none | same-origin page (no check in code) |
| OP-013 | EVENT | Options, Load a backup (`.ardsave` file) | app | `scripts/state/GameState.gd::import_career` | none | local player (no check in code) |
| OP-014 | EVENT | Options, Back up | app | `scripts/state/GameState.gd::export_career` | none | local player (no check in code) |
| OP-015 | EVENT | Continue the saved career | app | `scripts/state/GameState.gd::load_career` | none | local player (no check in code) |
| OP-016 | EVENT | Restore an earlier save, or the last good save | app | `scripts/state/GameState.gd::restore_saved_career` | none | local player (no check in code) |
| OP-017 | EVENT | Options, Delete career | app | `scripts/state/GameState.gd::delete_saved_career` | none | local player (no check in code) |
| OP-018 | EVENT | ground-pack HTTP GET completes | app | `scripts/ui/match/GroundPacks.gd::_done` | none | unauthenticated GET; integrity by manifest size and sha256 |
| OP-019 | EVENT | ground packs tidied | app | `scripts/ui/match/GroundPacks.gd::tidy` | none | local player (no check in code) |
| OP-020 | EVENT | Options, Report a problem (clipboard) | app | `scripts/core/ProblemReport.gd::copy` | none | local player (no check in code) |
| OP-021 | EVENT | launch with `--script` or `-s` | app | `scripts/core/ScreenLayout.gd::_fit_first_window` | none | whoever starts the process |
| OP-022 | EVENT | environment variable `HEAD_SSS` (removed) | app | none: `Oval3D.socket_head` was removed (F-048) | none | nobody |
| OP-023 | EVENT | open a screen by Router key | app | `scripts/core/Router.gd::go` | none | local player (no check in code) |
| OP-024 | EVENT | input Alt+Enter (desktop) | app | `scripts/core/ScreenLayout.gd::_input` | none | local player (no check in code) |
| OP-025 | EVENT | window resized | app | `scripts/core/ScreenLayout.gd::_update_scale` | none | local player (no check in code) |

## Shared policy constants

| Constant | Value | Meaning |
|---|---|---|
| `scripts/ui/SaveFiles.gd::_web_pick` loop | 1,200 polls, 0.5 s apart | The browser file picker is given up on after ten minutes |
| `scripts/ui/Main.gd::_wait_for_storage_answer` loop | 40 polls, 0.5 s apart | The storage answer is waited on for 20 seconds per visit |
| `scripts/ui/match/GroundPacks.gd::fetch` `timeout` | 120.0 s | One pack download's time limit |
| `GroundPacks.WEB_KEEP_BYTES` | 160,000,000 bytes | On the Web, older packs past this total are deleted |
| `SaveFiles.FILTER`, `SaveFiles.WEB_KEY` | `*.ardsave ; Career backup`, `__aflImport` | The file dialog's filter and the page key the picker answers on |
| `ProblemReport.FEED_LINES` | 20 | Match feed lines a problem report keeps |

The career-file constants (versions, suffixes, how many earlier saves are kept) belong to [data-model.md](data-model.md#stores).

## Operation details

### OP-001 `mount the Web texture pack`
EVENT: launch of the Web build (`scripts/core/WebPacks.gd::_init`)

- **Triggers when:** the engine creates the first autoload, before any other script compiles.
- **Request / event read:** whether the build has the `web` feature and whether `textures.pck` (`WebPacks.PACK`) exists beside the game. The page downloads it ([external-integrations.md](external-integrations.md#browser-host-page)).
- **Steps:** off the Web, or with no file, nothing happens. Otherwise `ProjectSettings.load_resource_pack(PACK, false)`.
- **Returns:** nothing.
- **Side effects:** the pack's files become readable under `res://`. The `false` argument means it never replaces a file the build already has.
- **Errors:** a failed mount calls `push_error` and the game carries on.
- **Auth:** none.

### OP-002 `apply device settings at launch`
EVENT: launch (`scripts/state/GameState.gd::_ready`)

- **Triggers when:** the `GameState` autoload enters the tree.
- **Request / event read:** `user://settings.cfg`, section `ui`. Keys and defaults: [data-model.md](data-model.md) (Settings).
- **Steps:** sets `CareerSave.beat_hook`, reads `PreSeason.data()`, loads the file (a missing file reads as empty), applies the palette, text size, old sound levels, mute, volume, haptics, reduced motion, screen size, fullscreen and battery saver, then `clamp_saved_orientation` and `ScreenLayout.lock_portrait`.
- **Returns:** nothing.
- **Side effects:** none on disk unless `_carry_old_sound_levels` rewrites old sound keys (see its comment).
- **Errors:** none raised. A bad value falls back through each setter's own check.
- **Auth:** none.

### OP-003 `open the main menu`
EVENT: launch, main scene (`scripts/ui/Main.gd::_ready`)

- **Triggers when:** `scenes/Main.tscn` opens at launch, or when `Router.go("main")` opens it.
- **Request / event read:** `GameState.new_career_setup_requested`, the saved new-career choices, and the settings `WebStorage.ASKED_KEY`.
- **Steps:** puts `"main"` at the bottom of `Router.stack` if the stack is empty, builds the menu, asks the browser to keep storage when `WebStorage.should_ask` says so (OP-010), and warms the hub (`Router.warm("hub")`).
- **Returns:** nothing.
- **Side effects:** starts a background load of the hub scene (not on the Web; see `Router.load_on_main_thread`).
- **Errors:** none.
- **Auth:** none.

### OP-004 `perf probe main scene`
EVENT: launch of a build with the `perf_probe` feature (`project.godot` `run/main_scene.perf_probe`)

- **Triggers when:** the "Android 3D probe" preset's build starts. It is the only preset with `custom_features="perf_probe"`.
- **Steps:** Godot opens `res://tools/perf/Oval3DPhone.tscn` in place of `scenes/Main.tscn`.
- **Side effects, errors:** whatever that tool scene does. It sits under `tools/`, outside the game code this doc covers. That preset is the only one that exports `tools/` ([file-tree.md](file-tree.md)).
- **Auth:** none.

### OP-005 `OS back`
EVENT: `NOTIFICATION_WM_GO_BACK_REQUEST` (`scripts/core/Router.gd::_notification`)

- **Triggers when:** Android sends the back gesture or button.
- **Steps:** `handle_back(true)`. `scripts/core/Router.gd::handle_back` does nothing while `ScreenTransition.busy`. Otherwise an open name link closes first (`NameLink.close_open`), then the current scene's own `handle_back()` gets first say. After that it acts on `current()`. On `main` or an empty stack, an OS back quits through `quit_game`. On `hub` or `preseason` it goes to the main menu without wiping. On `draft` it calls the scene's `back_to_menu` or replaces with `main`. Anywhere else it steps back one screen, or goes to the main menu if there is no history.
- **Side effects:** `quit_game` saves a changed career first (`GameState.autosave_if_dirty`), then quits, or calls `quit_hook` in a test.
- **Errors:** none.
- **Auth:** none.

### OP-006 `Escape`
EVENT: `ui_cancel` pressed and not used by any control (`scripts/core/Router.gd::_unhandled_input`)

- **Steps:** marks the input handled and calls `handle_back(false)`, as in OP-005. With `from_os` false the main menu never quits.
- **Auth:** none.

### OP-007 `mouse back button`
EVENT: `MOUSE_BUTTON_XBUTTON1` pressed (`scripts/core/Router.gd::_input`)

- **Steps:** read before the GUI, so it works over any panel. Marks the input handled and calls `handle_back(false)`.
- **Auth:** none.

### OP-008 `save on the way out`
EVENT: `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_WM_CLOSE_REQUEST` or `NOTIFICATION_APPLICATION_FOCUS_OUT` (`scripts/state/GameState.gd::_notification`)

- **Steps:** `autosave_if_dirty`. It saves only when the career is marked changed and `autosave` allows it. `autosave` refuses while a season skip is batching, with autosave off, with no career, or while your prepared match is unplayed.
- **Side effects:** writes the career save through `CareerSave.write` (file layout: [data-model.md](data-model.md#stores)).
- **Errors:** a failed write returns false and nothing is shown.
- **Auth:** none.

### OP-009 `browser Back`
EVENT: the page's `popstate` calls `window.__aflBack` (`scripts/core/Router.gd::_hook_browser_back`)

- **Triggers when:** the Web build starts (`Router._ready`) and the player then presses the browser's Back or makes the phone's back gesture in the browser.
- **Steps:** at start it stores a `JavaScriptBridge.create_callback` in `window.__aflBack`, pushes a history entry, and adds a `popstate` listener that pushes the entry again and calls the callback. The callback runs `handle_back(false)`, as in OP-005.
- **Errors:** none.
- **Auth:** none. Any script on the page could call `window.__aflBack`; the page is the game's own.

### OP-010 `browser storage answer`
EVENT: the page sets `window.__aflPersist` (`scripts/core/WebStorage.gd::ask`, `scripts/core/WebStorage.gd::answer`, `scripts/ui/Main.gd::_wait_for_storage_answer`)

- **Triggers when:** the main menu opens on the Web and the browser has not been asked before (OP-003).
- **Request / event read:** one string: `granted`, `refused`, `unsupported` or `pending`.
- **Steps:** `ask` runs JavaScript that calls `navigator.storage.persisted()` and `persist()` and writes the answer to the window key. Main polls `answer()` 40 times, 0.5 s apart. On a final answer `_on_storage_answer` stores `ASKED_KEY`, and on a first refusal stores `SHOWN_KEY` and shows `WebStorage.REFUSED_LINE`.
- **Side effects:** two settings writes (`GameState.set_setting`).
- **Errors:** a script error in the page sets `unsupported`. If no final answer comes in 20 seconds, nothing is stored and the browser is asked again next visit.
- **Auth:** none.

### OP-011 `browser file picker answer`
EVENT: the page sets `window.__aflImport` (`scripts/ui/SaveFiles.gd::_web_pick`)

- **Triggers when:** the player taps Load a backup on the Web (OP-013).
- **Request / event read:** base64 file bytes, `cancel`, or `""` while the picker is open.
- **Steps:** runs JavaScript that makes a file input (`accept='.ardsave'`), reads the chosen file as base64 into the window key, and sets `cancel` on cancel or a read error. The game polls every 0.5 s for up to 1,200 polls, stops if the host control is freed, clears the key, and passes `Marshalls.base64_to_raw(v)` to the callback unless it was `cancel`.
- **Errors:** cancel, a read error and the ten-minute limit all end silently.
- **Auth:** none. The `accept` filter is only a hint to the browser; OP-013 checks the bytes.

### OP-012 `browser page facts`
QUERY: JavaScript evaluated in the page (`scripts/core/ScreenLayout.gd::_web_ratio`, `scripts/core/ScreenLayout.gd::is_touch`, `scripts/core/ScreenLayout.gd::_hold_page_portrait`, `scripts/ui/match/GroundPacks.gd::base_url`)

- **Request / event read:** `window.devicePixelRatio`; whether the page has touch points and a coarse pointer; whether the page is already held (`PAGE_HELD_JS`); the page URL, to find `grounds/` beside `index.html`.
- **Steps:** `_hold_page_portrait` is the one that asks for something. On the first tap it sends `PAGE_FULLSCREEN_JS` (page fullscreen and the portrait lock) at most once a frame, from `ScreenLayout._input`.
- **Returns:** the values read; `_web_ratio` gives at least 1.0.
- **Auth:** none.

### OP-013 `load a backup`
EVENT: Options, Load a backup (`scripts/ui/OptionsSheet.gd` wires it; `scripts/ui/SaveFiles.gd::pick_from_device`, `scripts/state/GameState.gd::import_career`, `scripts/state/CareerSave.gd::import_bytes`)

- **Triggers when:** the player taps the `SavesImport` button and picks a file: OP-011 on the Web, otherwise a native `FileDialog` over the whole file system (`ACCESS_FILESYSTEM`), filtered to `*.ardsave`.
- **Request / event read:** the whole file's bytes.
- **Steps:**
  1. If a career is in memory and no match is pending, `save_career` runs first.
  2. `import_bytes` writes the bytes to `<save>.import`, decodes them there with `_blob_at`, and deletes the probe file.
  3. A good blob is written as the career save with `_write_blob`. The save it replaces joins the earlier saves, so Restore can undo the import.
  4. On success the sheet calls `load_career` and opens `resume_screen()` (`OptionsSheet._open_saved`).
- **Returns:** `""` on success, or the message shown to the player.
- **Side effects:** the career save files change ([data-model.md](data-model.md#stores)). A rejected file leaves the save as it was.
- **Errors (shown to the player):** `newer` (a newer build wrote it), `older` (before `CareerSave.FIRST_LOADABLE`), or `unreadable` for anything else, including a probe file that cannot be written.
- **Auth:** none. The file may come from anyone. Decoding never allows objects (see [data-model.md](data-model.md#save-envelope-blob-and-meta-header)), and only some keys are type-checked on load (data-model.md, Gotchas).

### OP-014 `back up`
EVENT: Options, Back up (`scripts/state/GameState.gd::export_career`, `scripts/state/GameState.gd::export_file_name`, `scripts/ui/SaveFiles.gd::save_to_device`)

- **Steps:** saves the career first when one is in memory and no match is pending, then `CareerSave.export_bytes` returns the bytes of the newest good file among temp, save and backup. On the Web, `JavaScriptBridge.download_buffer` hands the bytes to the browser. Elsewhere a native save dialog writes them.
- **Returns:** the file name is `ard-<club>-<year>-<stage>.ardsave`.
- **Errors (shown):** no usable save gives "There is no saved career to back up yet."; a failed write gives "The backup could not be written there."
- **Auth:** none.

### OP-015 `continue the saved career`
EVENT: Continue on the main menu (`scripts/ui/Main.gd::_on_continue`), and after OP-013 and OP-016 (`OptionsSheet._open_saved`) (`scripts/state/GameState.gd::load_career`)

- **Steps:** `CareerSave.read(save_path)`, then `_restore_career`. Main runs it under the loading cover (`ScreenTransition.run`) and opens `resume_screen()`.
- **Errors (shown):** `saved_career_problem()`, or `SAVE_UNREADABLE`.
- **Auth:** none.

### OP-016 `restore an earlier save`
EVENT: Options, an earlier save's Restore (`scripts/state/GameState.gd::restore_saved_career` through `scripts/state/CareerSave.gd::restore_history`), or the main menu's last-good-save entry (`scripts/ui/Main.gd::_confirm_restore` through `scripts/state/CareerSave.gd::restore_backup`)

- **Steps, earlier save:** reads the chosen slot first, saves the career in memory when it can, then writes the slot as the career save. The replaced save becomes the newest earlier save. Then OP-015.
- **Steps, last good save:** a confirmation names the backup. `restore_backup` deletes a damaged save or temp file, then writes the backup as the career save, so the two swap and a second restore undoes it.
- **Errors (shown):** "That save could not be read. Your career is unchanged." in Options, `RESTORE_UNREADABLE` on the menu.
- **Auth:** none.

### OP-017 `delete career`
EVENT: Options, Delete career, then confirm (`scripts/state/GameState.gd::delete_saved_career`)

- **Steps:** `CareerSave.delete` removes the save with its temp, backup, earlier saves and index. Then `GameState.reset()` and `Router.to_main_menu(false)`.
- **Side effects:** no way back inside the game. A `.ardsave` the player exported earlier is the only copy left.
- **Errors:** none reported.
- **Auth:** none. The confirm button is the only gate.

### OP-018 `ground-pack download`
EVENT: `HTTPRequest.request_completed` (`scripts/ui/match/GroundPacks.gd::fetch`, `scripts/ui/match/GroundPacks.gd::_done`)

- **Triggers when:** `PitchView` needs a ground the build lacks, or Options fetches every missing pack. A build needs `res://ground_packs.json`, and none ships one ([external-integrations.md](external-integrations.md#ground-pack-host)).
- **Steps:** `fetch` emits `finished(slug, true, "")` at once when the pack is ready, and `finished(false, "This build has no download for this ground.")` with no entry or no base URL. Otherwise it tidies (OP-019) and GETs `base_url() + file`. `_done` accepts only `RESULT_SUCCESS` with HTTP 200, writes the Web's in-memory body to the `.part` file, checks size and sha256 against the manifest, renames the file into place, mounts it with `load_resource_pack(path, false)`, and tidies again.
- **Returns:** signals `progress(slug, done, total)` each frame and `finished(slug, ok, why)`.
- **Errors (as `why`):** "The download could not start (...)", "The download stopped (no connection | the server said N)", "There was no room to keep the download.", "The download came in damaged.", "The ground's file would not load." Each removes the partial or failed file.
- **Auth:** none. Integrity comes from the build's own manifest.

### OP-019 `tidy ground packs`
EVENT: before and after each fetch (`scripts/ui/match/GroundPacks.gd::tidy`)

- **Steps:** deletes every file in `user://grounds/` the manifest no longer lists, except the pack being kept and packs loaded this session. On the Web it also deletes the oldest `.pck` files once the running total passes `WEB_KEEP_BYTES`.
- **Auth:** none.

### OP-020 `report a problem`
EVENT: Options, Report a problem (`scripts/core/ProblemReport.gd::copy`)

- **Steps:** builds `ProblemReport.text(screen)` (build label, career seed, round, screen, the last 20 match feed lines) and puts it on the clipboard with `DisplayServer.clipboard_set`.
- **Side effects:** the clipboard only. Nothing is sent from the game.
- **Auth:** none.

### OP-021 `tool run`
EVENT: process arguments contain `--script` or `-s` (`scripts/core/ScreenLayout.gd::_fit_first_window`, `scripts/core/ScreenLayout.gd::set_fullscreen`)

- **Steps:** with either argument, the game neither resizes its first window nor changes fullscreen, so a tool script keeps its own window. No other command-line argument is read anywhere in `scripts/`.
- **Auth:** none.

### OP-022 `HEAD_SSS`
EVENT: environment variable (removed; was `scripts/ui/match/Oval3D.gd::socket_head`)

- **Removed (F-048, director 2026-12-04):** `socket_head`, its `# TEMP test` read of `HEAD_SSS` and its helpers were deleted from `Oval3D.gd`. Nothing called them, and no code reads the variable now. The ID stays so later IDs keep their numbers.
- **Auth:** none.

### OP-023 `open a screen`
EVENT: a screen asks `Router` to change screen (`scripts/core/Router.gd::go`, `scripts/core/Router.gd::replace`, `scripts/core/Router.gd::go_over`, `scripts/core/Router.gd::back`)

- **Request / event read:** a key of `Router.SCENES` (the 20 keys and their scenes are in [file-tree.md](file-tree.md)), or a scene path.
- **Steps:** `go` checks `ResourceLoader.exists`, pushes the key on `stack`, then swaps under the screen cover when it is on, or at once with an ease-in.
- **Errors:** an unknown key or path gives `push_error` and nothing changes. A swap that fails later still leaves the key on the stack (see `go`'s comment).
- **Auth:** none.

### OP-024 `toggle fullscreen`
EVENT: Alt+Enter on a desktop (`scripts/core/ScreenLayout.gd::_input`)

- **Steps:** on a desktop, a fresh Alt+Enter (or keypad Enter) marks the input handled and calls `GameState.set_fullscreen(not fullscreen())`. That saves the setting and applies it, unless OP-021 holds.
- **Auth:** none.

### OP-025 `window resized`
EVENT: the window's `size_changed` (`scripts/core/ScreenLayout.gd::_update_scale`)

- **Steps:** works out the canvas size in UI units from the window's pixels: the browser ratio on the Web, DPI over 160 on a phone, the desktop rule elsewhere. It caps the scale so the shorter side is never under 320 units, and holds the last scale while a touch keyboard is up.
- **Auth:** none.

## In-game module surface

The calls screens make into the autoloads are internal, so they are not rows above. Each public function carries a `##` comment that is its contract. Counts are functions named without a leading underscore.

| Autoload | Script | Public functions | Signals | Start here |
|---|---|---|---|---|
| `WebPacks` | `scripts/core/WebPacks.gd` | 0 | 0 | OP-001 |
| `ScreenLayout` | `scripts/core/ScreenLayout.gd` | 20 | 0 | device kind (`is_phone`, `is_touch`, `is_desktop`), screen size, fullscreen, safe insets |
| `GameDB` | `scripts/core/GameDB.gd` | 65 | 0 | the shipped league data: clubs, players, kits, grounds, eras (`reload`, `club`, `player_by_id`) |
| `GameState` | `scripts/state/GameState.gd` | 507 | 0 | settings getters and setters, the career save (OP-008, OP-013 to OP-017), career start and every season step; read its `##` comments by section |
| `MusicManager` | `scripts/core/MusicManager.gd` | 1 | 0 | `set_context` pauses music for a match |
| `ScreenTransition` | `scripts/core/ScreenTransition.gd` | 10 | 1 (`cleared`) | the loading cover: `cover`, `run`, `show_line`; swallows all input while `busy` |
| `Router` | `scripts/core/Router.gd` | 12 | 0 | OP-005 to OP-009, OP-023 |

`GroundPacks` (`scripts/ui/match/GroundPacks.gd`) is a class, not an autoload. A screen makes one and listens to its two signals, `progress(slug, done, total)` and `finished(slug, ok, why)` (OP-018).

## Developer entry points

Not part of any build except OP-004's probe. Listed so a reader knows where they start.

| Entry point | What it runs | Owner doc |
|---|---|---|
| `tools/run_tests.sh` | the project import, every Godot test suite under `tests/`, the dataset check | [file-tree.md](file-tree.md) |
| `tools/balance.sh` | seeded matches on parallel headless workers, reported against real AFL rates | [tools/balance/README.md](../../tools/balance/README.md) |
| `tools/export_builds.sh` | the release builds | [ITCH_BUILDS.md](../ITCH_BUILDS.md) |
| `tools/ground_packs/export.sh` | one pack per ground plus `ground_packs.json` (OP-018) | [ITCH_BUILDS.md](../ITCH_BUILDS.md) |
| `tools/epic_assets.sh`, `tools/ground_assets.sh` | fetch or publish files kept in the private asset repo | [EPIC_ASSETS.md](../EPIC_ASSETS.md), [GROUND_ASSETS.md](../GROUND_ASSETS.md) |

## Gotchas for implementers

- **The cover blocks every input.** While `ScreenTransition.busy`, `ScreenTransition._input` swallows keys and touches, and `Router.handle_back` returns at once, so OP-005 to OP-007 and OP-009 do nothing then.
- **Saving is skipped mid-match.** OP-008, OP-013, OP-014 and OP-016 save the career in memory only when no match is pending. Leaving during a match keeps the save from before it.
- **The Web polls; nothing calls back.** OP-010 and OP-011 work by polling a window key. A picker left open longer than ten minutes is dropped without a message.
- **Delete has no undo** (OP-017). It also removes the earlier saves Restore would use.
- **`Router.go` takes a scene path as well as a key** (OP-023), so a typo in a key fails only at run time with `push_error`.
- **`GameState.set_setting` ignores a failed write**: `ConfigFile.save`'s result is not checked, so a setting can fail to stick with no message.
- **Unverified: a backup's declared size.** `scripts/state/CareerSave.gd::unpacked` decompresses with the `size` field read from the file itself. What Godot does with a size that is wrong, negative or huge was not tested; the project's code adds no check of its own.
- **Dead input.** OP-022 is defined but never called (F-048).

## Accuracy audit

2026-12-03, against ffb786f67 (worktree clean apart from this doc and the tracker).

- Re-read every handler cited in the inventory and the details against the code: `WebPacks._init`, `GameState._ready`, `_notification`, `autosave`, `autosave_if_dirty`, `save_career`, `load_career`, `import_career`, `export_career`, `export_file_name`, `restore_saved_career`, `delete_saved_career`, `set_setting`, `set_fullscreen`; `CareerSave.import_bytes`, `export_bytes`, `restore_history`, `restore_backup`, `delete`, `unpacked`, `_blob_at`; `Router.go`, `warm`, `handle_back`, `quit_game`, `to_main_menu`, `_hook_browser_back`, `_notification`, `_unhandled_input`, `_input`; `ScreenLayout._web_ratio`, `is_touch`, `_hold_page_portrait`, `_input`, `_update_scale`, `_fit_first_window`, `set_fullscreen`; `WebStorage.ask`, `answer`; `Main._ready`, `_wait_for_storage_answer`, `_on_storage_answer`, `_on_continue`, `_confirm_restore`; `SaveFiles.save_to_device`, `pick_from_device`, `_dialog`, `_web_pick`; `GroundPacks.fetch`, `_done`, `_fail`, `tidy`, `base_url`; `ProblemReport.text`, `copy`; `OptionsSheet` button wiring for backup, import, restore, delete and report.
- Re-ran the listing grep: 35 matches in 18 files. Every match outside the 8 screen-only files (named above the table) has a row, except `ScreenTransition._input`, which only swallows input under the cover and is covered in Gotchas. The audit added OP-024 (Alt+Enter) and OP-025 (resize) beyond the 23 rows confirmed at the checkpoint, both found by the grep in `ScreenLayout`. It also folded the main menu's last-good-save restore into OP-016. 25 rows, 25 detail entries.
- Corrected one checkpoint claim: `Router.to_main_menu(true)` autosaves and resets memory but deletes no file, so OP-017's handler is `GameState.delete_saved_career` alone.
- Public-function and signal counts from `grep -cE "^(static )?func [a-z]"` and `grep -cE "^signal "` per autoload script.
- `socket_head` callers: `git grep -n "socket_head"` found only its definition and comments, so OP-022 was unreachable; it has since been removed (F-048).
- No route, status code or auth scheme was written, since none exists. Facts other docs own (save layout, settings keys, Router keys, the ground-pack host) are linked, not repeated.
- Findings raised: F-048. The decompress-size question stays a Gotcha marked unverified: what happens depends on engine behaviour the project's code does not show.
