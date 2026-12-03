---
command: intake:document-security
verified: b5052d2af
sources:
  - scripts/state/CareerSave.gd
  - scripts/ui/SaveFiles.gd
  - scripts/ui/match/GroundPacks.gd
  - scripts/core/WebPacks.gd
  - scripts/core/Router.gd
  - scripts/core/WebStorage.gd
  - scripts/core/ScreenLayout.gd
  - scripts/ui/NameLink.gd
  - scripts/ui/NameInk.gd
  - scripts/ui/TraitLink.gd
  - export_presets.cfg
  - tools/export_builds.sh
  - .github/workflows/*.yml
  - .claude/hooks/pr_guard.py
  - .claude/hooks/rule_guard.py
  - .claude/settings.json
related:
  - architecture/api-reference.md
  - architecture/data-model.md
  - architecture/external-integrations.md
  - domain/user-model.md
  - security/authorization.md
  - operations/configuration.md
  - operations/analytics-events.md
  - system-description.md
---
# Security Mechanisms

A single-player, offline Godot 4.7 game: one process works on its own `user://` folder, with no application server, no account and no remote database in the path. This document maps the mechanisms that protect the player's data, the build and the repo. Who may do what through each operation belongs to the [authorization document](./authorization.md).

**Sources of truth (read these if this doc and the code disagree):**
- `scripts/state/CareerSave.gd`: the backup import gate and the save write checks.
- `scripts/ui/SaveFiles.gd`: how backup bytes enter and leave the game.
- `scripts/ui/match/GroundPacks.gd`, `scripts/core/WebPacks.gd`: loading extra resource packs.
- `scripts/core/Router.gd`, `scripts/core/WebStorage.gd`, `scripts/core/ScreenLayout.gd`: the JavaScript bridge on the Web build.
- `export_presets.cfg`, `tools/export_builds.sh`: build contents, permissions and signing-credential supply.
- `.github/workflows/*.yml`: CI token scopes.
- `.claude/hooks/pr_guard.py`, `.claude/hooks/rule_guard.py`, `.claude/settings.json`: guards on Claude sessions.

> Related: the [API reference](../architecture/api-reference.md) (the operations OP-001 to OP-025, each with `Auth: none`), the [data model](../architecture/data-model.md) (the save envelope and stores), the [external integrations](../architecture/external-integrations.md) (CI credentials, the ground-pack host, the private asset repo) and the [user model](../domain/user-model.md) (one actor, the local player).

## Request topology

There is one principal: whoever holds the device ([user model](../domain/user-model.md)). Every operation runs with the game's full rights over `user://`. The trust boundaries are the backup file the player picks (OP-013, OP-011), the game's own web page through the JavaScript bridge (OP-009 to OP-012), the ground-pack HTTP host (OP-018, off in every shipped build), and the process arguments and environment (OP-021, OP-022). No layer stands between one person and another person's data, because no other person's data is reachable.

## Defense layers at a glance

| Layer | Where | Authoritative? | Enforced |
|---|---|---|---|
| Backup import gate | `scripts/state/CareerSave.gd::import_bytes` | yes, fails closed | on Load a backup, before the save is replaced |
| Plain-data decoding | `scripts/state/CareerSave.gd::_blob_at`, `scripts/state/CareerSave.gd::unpacked` | yes | on every save read |
| Restore type checks (some keys) | `scripts/state/GameState.gd::_restore_career` | partial | on every career load |
| Save write check and swap | `scripts/state/CareerSave.gd::_write_blob`, `scripts/state/CareerSave.gd::_wrote` | yes (damage, not tampering) | on every save |
| Ground-pack size and sha256 | `scripts/ui/match/GroundPacks.gd::_done` | yes, fails closed; scaffolded, unreachable in shipped builds | after each download |
| Packs never replace build files | `scripts/ui/match/GroundPacks.gd::_load`, `scripts/core/WebPacks.gd::_init` | yes | on each pack mount |
| Constant JavaScript only | `scripts/core/Router.gd::_hook_browser_back`, `scripts/ui/SaveFiles.gd::_web_pick` and the other `JavaScriptBridge.eval` callers | yes | Web build |
| BBCode escaping of names | `scripts/ui/NameLink.gd::_escape` and siblings | yes, for display | when a name is drawn |
| Text length limits | LineEdit `max_length` | UX-only | while typing |
| File filters (`*.ardsave`, `accept`) | `scripts/ui/SaveFiles.gd::_dialog`, `scripts/ui/SaveFiles.gd::_web_pick` | UX-only | in the picker |
| Delete-career confirmation | OP-017 | UX-only | before `GameState.delete_saved_career` |
| Android permissions and build contents | `export_presets.cfg` | yes, at build time | at export |
| Signing credentials from the environment | `tools/export_builds.sh` | yes, at build time | at Android export |
| CI token scopes | each workflow's top-level `permissions:` | yes | each CI run |
| Agent command guards | `.claude/hooks/pr_guard.py::pretool`, `.claude/hooks/rule_guard.py::pretool` | for Claude sessions only | before each matching tool call |

## Authentication and verification gates

Not present. No code identifies a caller: there is no login, account, session, PIN or device check anywhere in `scripts/`. Every row of the [operation inventory](../architecture/api-reference.md#operations) has authentication `none`. Confirmation dialogs (the delete-career confirm in OP-017, the last-good-save confirm in `scripts/ui/Main.gd::_confirm_restore`) guard against slips, not against another person.

## Tokens

None issued. Nothing in `scripts/` creates a session, cookie, API key, signed link or one-time code, and the game sends nothing to a server of its own. With no token type, there are no rows and no token property to void.

| Token | Issued by | Expiry | Single use | Bound to user | Bound to purpose | Voided by | Finding |
|---|---|---|---|---|---|---|---|
| none | n/a: the game issues no token | n/a | n/a | n/a | n/a | n/a | none |

The CI and build credentials the project consumes (not issues) are under "Secrets and attestation".

## Input and field validation

### Backup files (OP-013, OP-011)

Bytes arrive through `scripts/ui/SaveFiles.gd::pick_from_device`: a native file dialog with `FileDialog.ACCESS_FILESYSTEM`, or on the Web the browser file input in `scripts/ui/SaveFiles.gd::_web_pick`, which hands back base64 through `window.__aflImport`. `scripts/state/GameState.gd::import_career` saves the live career first, then calls `scripts/state/CareerSave.gd::import_bytes`:

1. The bytes are written to a probe file (`<save>.import`) and decoded there by `_blob_at`; the probe is then deleted.
2. `_blob_at` reads with `FileAccess.get_var` and `unpacked` decodes with `bytes_to_var`, both with objects not allowed (the engine default; no call site in `scripts/` passes `true`). A save can hold plain data only: no object or script comes back from it.
3. The decoded value must be a Dictionary with a `state` key, and `upgrade` must accept its version (`FIRST_LOADABLE` to `VERSION`, both 4 today). Anything else gives `{}`.
4. A rejected file returns `newer`, `older` or `unreadable` (from `_version_at`), and the live save is never touched. A good blob is re-encoded by `_write_blob`, so the stored save carries the game's own envelope, not the file's.

This gate is synchronous and fails closed. `tests/test_save.gd::_test_bad_backup_leaves_career` pins the rejections (not a save, a truncated save, an empty file, a newer version) and checks that no earlier save is spent on a bad file.

Sizes (F-054, director 2026-12-04): the gate refuses a file over 128 MB, an envelope declaring an unpacked `size` over 512 MB (checked before unpacking), and one that does not unpack to the size it declares (`CareerSave._envelope_sound`). Restoring then checks container types on some keys only; the rest load as stored ([data model, gotchas](../architecture/data-model.md#gotchas-for-implementers)).

### Text the player types

| Field | Limit | Where |
|---|---|---|
| Club Forge text fields | `max_length` per field, set by the caller | `scripts/ui/ClubForgeScene.gd::_field` |
| Coach name at the interview | `max_length` 28 | `scripts/ui/InterviewScene.gd::_name_page` |
| Player nickname | `GameState.NICKNAME_MAX` (16) | `scripts/ui/PlayerSheet.gd::_identity` |

The limits live in the LineEdit only (UX-only); nothing re-checks a length when a value is restored from a save. Names drawn in rich text are escaped so a typed `[` cannot open a BBCode tag: `scripts/ui/NameLink.gd::_escape`, `scripts/ui/NameInk.gd::_escape`, `scripts/ui/TraitLink.gd::_escape`, `scripts/ui/ClubLink.gd::ink`, `scripts/ui/ClubPage.gd::_esc`. A tapped link goes to `scripts/ui/NameLink.gd::_on_meta`, which acts only on the game's own link schemes; nothing in `scripts/` calls `OS.shell_open`, `OS.execute` or `OS.create_process`.

### The web page (OP-009 to OP-012)

Every `JavaScriptBridge.eval` string is a constant or is built from constants: `scripts/core/Router.gd::_hook_browser_back`, `scripts/core/ScreenLayout.gd::_web_ratio`, `scripts/core/ScreenLayout.gd::_hold_page_portrait`, `scripts/core/ScreenLayout.gd::is_touch`, `scripts/core/WebStorage.gd::ask`, `scripts/core/WebStorage.gd::answer`, `scripts/ui/SaveFiles.gd::_web_pick`, `scripts/ui/match/GroundPacks.gd::base_url`. No save or player data is written into page script. The values read back are a number, a flag, a fixed set of storage answers, a URL, or base64 that goes through the import gate above. `window.__aflBack` can be called by any script on the page, and only steps back a screen.

### Files the game writes

Every write goes to a fixed `user://` path (`CareerSave.DEFAULT_PATH` and its suffixes, `GroundPacks.DIR`, the `GameState.settings_path` default), except two: the place the player picks in the save dialog (`scripts/ui/SaveFiles.gd::save_to_device`), and the pack file names, which come from the build's own manifest (`scripts/ui/match/GroundPacks.gd::fetch`).

## Rate limiting and quota

Not present; the game takes no remote requests. The nearest things are limits on waiting, listed in the [API reference](../architecture/api-reference.md#shared-policy-constants), and `GroundPacks.WEB_KEEP_BYTES`, a storage cap on the Web.

## Content moderation

Not present. Typed names stay on the device and are shown only to the player who typed them.

## Resource packs

Packs add files to `res://` at run time, so they are code-bearing input.

- **Ground packs** (`scripts/ui/match/GroundPacks.gd`). `_done` accepts a download only with `RESULT_SUCCESS` and HTTP 200, then checks the file's size and sha256 against the manifest inside the build (`res://ground_packs.json`). A mismatch deletes the file and reports "The download came in damaged." `_load` mounts with `load_resource_pack(path, false)`, so a pack can add files but never replace one the build has. TLS is the engine's default; the project sets no TLS option. The whole path is scaffolded: no shipped build carries a manifest ([integrations](../architecture/external-integrations.md#ground-pack-host)), and the Android presets ask for no internet permission.
- **A pack already on the device.** `scripts/ui/match/GroundPacks.gd::ready` loads a pack found in `user://grounds/` without checking its size or hash again. The file's header comment states this intent ("loaded from there next time").
- **Web texture pack.** `scripts/core/WebPacks.gd::_init` mounts `textures.pck`, which the page places beside the game, with `replace_files` false and no hash check.

## Saves at rest

`scripts/state/CareerSave.gd::_write_blob` writes to a temp file, checks it reads back as exactly the bytes meant (`_wrote`: length and MD5), sets the old save aside as `.bak`, then moves the new one in. `_read_blob` falls back from temp to save to backup. Up to `HISTORY_MAX` (5) earlier saves are kept (`_keep_history`). This guards against a short or damaged write. Save files carry no signature or MAC, so an edited file loads like any other; only the person who loads it is affected.

## Secrets and attestation

- **Android signing.** The release keystore, alias and password reach Godot only through `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` and `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`, which `tools/export_builds.sh` exports from files outside the repo just before the Android export and unsets after it. The script stops the Android export when either file is missing. `export_presets.cfg` holds `package/signed=true` and no credential. `export_credentials.cfg` is in `.gitignore`.
- **CI credentials.** The workflow token, `MERGE_TOKEN`, `EPIC_ASSETS_TOKEN` and the runner registration token are owned by the [integrations doc](../architecture/external-integrations.md#github-actions-and-the-github-api). The asset fetch falls back to the admin token while `EPIC_ASSETS_TOKEN` is unset (F-046).
- **Committed secrets.** A search of tracked files for key and token patterns (GitHub tokens, AWS keys, private-key blocks) and key-file names (`.keystore`, `.jks`, `.pem`, `.p12`, `.env`) found none at `b5052d2af`. This was a pattern search, not a dedicated scanner.
- **Attestation and bot defence.** Not present: no device-integrity API, CAPTCHA or licence check.

## Build contents and platform settings

From `export_presets.cfg`:

- The only Android permission set is `permissions/vibrate`, in all three Android presets.
- `user_data_backup/allow=true` on the Android presets lets Android's own backup copy the game's private data, career saves included.
- `exclude_filter` keeps `docs/*`, `tools/*` and `tests/*` out of the Android, Windows, Web and "Android with 3D" builds. The "Android 3D probe" preset does not exclude `tools/*`, and its `perf_probe` feature opens a tool scene at launch (OP-004).
- The Web preset sets `html/head_include` to a constant style and script, and no Content-Security-Policy.

## Abuse controls

Not present. There are no other users to report, block or ban.

## Deny-by-default

- **Save decoding** refuses objects by default and treats anything without a readable `state` as no save.
- **Pack mounting** never replaces a build file (`replace_files` false).
- **CI tokens.** All 15 files in `.github/workflows/` declare a top-level `permissions:` block, most of them `contents: read`. The housekeeping workflows add write scopes they name in that block. None uses `pull_request_target`, and the `${{ github.event.* }}` values that reach a `run:` step are PR numbers, SHAs, the draft flag and the head repo name, never a title or body. Fork pull requests get no secrets and never run on the self-hosted runners ([integrations](../architecture/external-integrations.md#self-hosted-runners-the-directors-pc)).
- **Agent guards.** `.claude/settings.json` runs `.claude/hooks/pr_guard.py` (`start`, `pretool`, `stop`) and `.claude/hooks/rule_guard.py` (`pretool`, `stop`) on Claude sessions. `pretool` refuses merges of conflicting or unproven PRs, risky pushes, run cancels and long runs, each with a reason; `permissions.deny` blocks the Blender MCP tools. These bind Claude sessions only, and documented override variables lift some refusals ([RULE_ENFORCEMENT_HOOKS.md](../RULE_ENFORCEMENT_HOOKS.md)).

## Gotchas for implementers

- **UX-only gates.** The file filters, the text `max_length` limits and the delete confirm are conveniences. The import gate in `CareerSave.import_bytes` is the only check on a backup's bytes.
- **The import gate caps size.** A file over 128 MB, or one declaring over 512 MB unpacked, is refused before it is unpacked; so is one whose declared size is wrong (F-054). Extra bytes after the save, under the cap, are still ignored.
- **Restored values are partly typed.** Read saved keys with a default and a type check; an edited backup can carry any plain value.
- **A cached ground pack is trusted.** Once a pack sits in `user://grounds/`, later launches load it without re-checking its hash. If downloads are switched on, anything that can write that folder can supply a pack.
- **Keep `allow_objects` off.** Turning it on for any `get_var` or `bytes_to_var` call would let a backup file carry objects.
- **Keep page script constant.** Building a `JavaScriptBridge.eval` string from save or player data would put that data into the page's script.
- **Turning on downloads** needs a manifest in the build and an internet permission on Android, and changes the "plays offline" promise ([integrations, gotchas](../architecture/external-integrations.md#gotchas-for-implementers)).

## Accuracy audit

2026-12-03, at `b5052d2af`. Every mechanism was re-read in its cited function: the import path (`SaveFiles.pick_from_device`, `GameState.import_career`, `CareerSave.import_bytes`, `_blob_at`, `unpacked`, `upgrade`, `_version_at`), the write path (`_write_blob`, `_wrote`, `_read_blob`), the pack paths (`GroundPacks.fetch`, `_done`, `_load`, `ready`, `base_url`, `WebPacks._init`), every `JavaScriptBridge` call site (found with `git grep "JavaScriptBridge\."`), the LineEdit limits and escape helpers, the presets in `export_presets.cfg`, the signing block of `tools/export_builds.sh`, the `permissions:` block and `github.event` expressions of every workflow, and the hook wiring in `.claude/settings.json`. Absences were checked by search: no `allow_objects` or `true` decode flag, no `OS.shell_open`/`OS.execute`/`OS.create_process`, no `pull_request_target`, no internet permission. The size behavior in F-054 was read from the code and not run. Findings raised: F-054. Cited: F-046. `guard docs-check` was run after the last edit.

2026-12-03, from intake:document-authorization at `ebac2ceb8`: linked the authorization document, now written, in place of "not written yet". No claim changed.
