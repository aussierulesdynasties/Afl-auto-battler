---
command: intake:document-authorization
verified: ebac2ceb8
sources:
  - scripts/core/Router.gd
  - scripts/state/GameState.gd
  - scripts/state/ClubMoves.gd
  - scripts/ui/OptionsSheet.gd
  - scripts/ui/HubScene.gd
  - scripts/ui/Main.gd
related:
  - architecture/api-reference.md
  - domain/user-model.md
  - domain/features.md
  - security/security.md
  - architecture/data-model.md
  - flows/user-flow.md
  - system-description.md
---
# Authorization and Access Control

Whoever runs the game may start every one of its 25 operations, in every career state. No code identifies a caller or reads a role, a claim or an owner.

The authorization model is **none: no access control**. The only things that turn an action away are game rules read from the career's own state (sacked, career over, off-season, challenge, list size, cap, a match in progress). They apply to the same single person whatever their state, so they are listed under [Game-rule state checks](#game-rule-state-checks), not as principals.

> There is no role-based, attribute-based, ownership or access-list control: no accounts, roles, admin tier, sessions or tokens. `OS.has_feature(...)` checks (web, android, mobile, threads, no_3d) pick a platform path and grant nothing.

**Sources of truth (read these if this doc and the code disagree):**
- `scripts/core/Router.gd::go`: opens any screen key or scene path that exists, with no other check.
- `scripts/state/GameState.gd`: the boundary handlers (`import_career`, `export_career`, `load_career`, `restore_saved_career`, `delete_saved_career`) and every game-rule refusal.
- `scripts/ui/OptionsSheet.gd::open`, `scripts/ui/OptionsSheet.gd::_saves`: which file operations a screen offers.
- `scripts/ui/HubScene.gd::_build`: what the hub offers in `sacked` and `career-over`.

No privileged context bypasses anything: there is nothing to bypass.

> Related: the [operation inventory](../architecture/api-reference.md#operations), the [blocking states](../domain/user-model.md#blocking-states), the [project invariants](../domain/features.md#project-invariants), the [security mechanisms](./security.md) and the [data model](../architecture/data-model.md).

## Identity model

There is no principal identifier. The game reads no credential, account, device id or token ([security.md, Tokens](./security.md#tokens)). Inside a career, "you" is the club code `GameState.my_club` ([user model, Identity](../domain/user-model.md#identity)). It is a join key for game data and grants nothing. The values read before an operation runs are platform feature tags and the career's own state (`board.sacked`, `coach_arcs`, `pending_match`, the off-season fields).

## Authorization primitives

None decide who may act. The predicates below decide what the career's state allows, and the matrix's blocking-state columns are built from them.

| Helper / primitive | Definition | Meaning |
|---|---|---|
| `is_sacked()` | `scripts/state/GameState.gd::is_sacked` | `board.sacked` is true. Stays true after retiring |
| `career_over` | `scripts/state/ClubMoves.gd::career_over` | `is_sacked()` and no job offers left |
| `retired` | `scripts/state/ClubMoves.gd::retired` | the coach record's `retired` year is set |
| `_sacking_settled` | `scripts/state/GameState.gd::_sacking_settled` | the season may roll on; takes the first offer when one is open |
| `locked` (mid-match) | `scripts/ui/OptionsSheet.gd::_saves` | `pending_match` is not empty, so Back up, Load a backup and Restore are disabled on screen |
| screen exists | `scripts/core/Router.gd::go` (`ResourceLoader.exists`) | the only check before a screen opens |

## Principals

| Column | Who | Credentials held |
|---|---|---|
| local player | Whoever holds the device or starts the process. This one column stands for `anonymous`, `authenticated` and `owner`, which are the same person here | none |
| sacked | The local player with the loaded career in `sacked` ([user model](../domain/user-model.md#sacked)) | none. Saves taken before the sacking survive |
| career-over | The local player with the loaded career in `career-over` ([user model](../domain/user-model.md#career-over)) | none, as for `sacked` |

Other sources start some operations. The game's own web page starts OP-009 to OP-012, the ground-pack host answers OP-018, and whoever launches the process sets OP-021 and OP-022. They hold no credential the local player lacks, so they appear as row notes, and their trust boundaries are in [security.md, Request topology](./security.md#request-topology).

## Access invariants

| Id | Invariant | Source |
|---|---|---|
| INV-1 | Anonymous changes nothing, apart from the operations listed as public | intake default |
| INV-2 | A blocking state allows no operation, no self-service way out of the state, and no credential that outlives entering it | intake default |
| INV-3 | A non-owner neither reads nor changes the object, and every list returns only what the caller may read | intake default |
| INV-4 | No principal raises its own privilege or writes its own role, state or ownership fields | intake default |
| INV-5 | The server refuses whatever the UI hides, and whatever the UI offers changes server state | intake default |
| INV-6 | Every state transition has a named actor allowed to make it; no route reaches a transition its actor list omits | intake default |
| INV-7 to INV-15 | The game's own rules: XP once, list size, cap, off-season recruiting, challenge intake, the Forge on every start, promises, finals order, every club gets it | [features.md, Project invariants](../domain/features.md#project-invariants) |

No access-only invariant is added.

INV-3 has no cell to break: there is one person and one career per device, and no operation reaches another person's data. INV-5 is read here as the split the [user model](../domain/user-model.md#representations) draws, between a refusal in `GameState` and a button a screen hides. The UI and `GameState` run in one process for one person, so no caller reaches a handler except through a screen. Two places where only the screen gates are recorded as Gotchas: the mid-match lock on the file buttons and the recruiting calls in `career-over`.

Deviations with intent evidence:

| Invariant | Operations | Principal | Intent evidence |
|---|---|---|---|
| INV-1 | OP-001 to OP-025 | local player | `scripts/ui/Main.gd::OFFLINE_PROMISE` ("Plays offline. No ads, no account."); [api-reference.md, Runtime](../architecture/api-reference.md#runtime) records authentication `none` for every row |
| INV-2 | OP-001 to OP-012, OP-015, OP-018 to OP-025 | sacked, career-over | The two states are career outcomes the game shows, not bans. `scripts/ui/HubScene.gd::_build` opens on the sacked card with the record and any job offers. The rulings and tests are cited in the [user model](../domain/user-model.md#sacked): Director Bible 5.2.19 to 5.2.21, `tests/test_coach_arcs.gd::_test_sacked_way_back`, `tests/test_coach_arcs.gd::_test_second_sacking_and_retire`, `tests/run_career_ui_tests.gd::_test_sacked_job_choice_taps` |
| INV-2 | OP-013, OP-014, OP-016 | sacked, career-over | The owner's ruling of 2026-12-03 that Restore and Load a backup are intended ways back, in line with Director Bible rule 7.84 (export, import and restore are Tier A). Recorded in the [user model](../domain/user-model.md#sacked) |
| INV-2 | OP-017 | sacked, career-over | Deleting is a chosen way out, behind two confirms: the Options delete confirm in `scripts/ui/OptionsSheet.gd::open` ("This deletes your saved career for good. It cannot be undone.") and the New career replace confirm in `scripts/ui/Main.gd::_confirm_new_career` ("This replaces ... It cannot be undone."). The [user model](../domain/user-model.md#career-over) lists New career and Delete career as the ways out. Accepted at the scope check, 2026-12-03 |
| INV-2, INV-4, INV-6 | OP-013 (OP-011 carries the bytes on the Web) | local player, sacked, career-over | Edited backups. A backup file can carry any plain value for any career field, `board.sacked` and `coach_arcs` included, and `scripts/state/GameState.gd::_restore_career` does not check them against each other. So an edited file can lift a blocking state or set any other state field without the transition's actor. Director's ruling, question box 2026-12-03: "Acceptable, note it": the game is offline and single-player, and only the person who edits the file is affected. Save files carry no signature ([security.md, Saves at rest](./security.md#saves-at-rest)) |

The last row's ruling was asked about lifting a blocking state. The same edit can set fields INV-7 to INV-11 guard (the XP key, list size, cap, the off-season fields, the challenge). This doc reads the ruling's reason, that only the editor is affected, as covering those fields too.

## Access matrix

Rows: 25 operations from the [inventory](../architecture/api-reference.md#operations) (all of them). Cells: expected outcome, then status.

| Op | local player | sacked | career-over | Fields written | List scope |
|----|--------------|--------|-------------|----------------|------------|
| OP-001 | allow [n: Web build only; the harness has no browser] | allow [n: Web build only; the harness has no browser] | allow [n: Web build only; the harness has no browser] | none (files added under `res://`, never replacing one) | none |
| OP-002 | allow [t] | allow [t] | allow [t] | old sound keys in `user://settings.cfg`, only when `_carry_old_sound_levels` rewrites them | none |
| OP-003 | allow [t] | allow [t] | allow [t] | `Router.stack` | none |
| OP-004 | allow [n: needs the perf_probe build; a test run cannot add the feature] | n/a [n: n/a, the probe build loads no career] | n/a [n: n/a, the probe build loads no career] | unknown (a tool scene outside `scripts/`) | none |
| OP-005 | allow [t] | allow [t] | allow [t] | `Router.stack`; the career save when quitting (`autosave_if_dirty`) | none |
| OP-006 | allow [t] | allow [t] | allow [t] | `Router.stack` | none |
| OP-007 | allow [t] | allow [t] | allow [t] | `Router.stack` | none |
| OP-008 | allow [t] | allow [t] | allow [t] | the whole career save, when `autosave` allows it | none |
| OP-009 | allow [n: Web build only; the harness has no browser] | allow [n: Web build only; the harness has no browser] | allow [n: Web build only; the harness has no browser] | `Router.stack` | none |
| OP-010 | allow [n: Web build only; the harness has no browser] | allow [n: Web build only; the harness has no browser] | allow [n: Web build only; the harness has no browser] | settings `WebStorage.ASKED_KEY`, `WebStorage.SHOWN_KEY` | none |
| OP-011 | allow [n: Web build only; the harness has no browser] | allow [n: Web build only; the harness has no browser] | allow [n: Web build only; the harness has no browser] | none (hands the bytes to OP-013) | none |
| OP-012 | allow [n: Web build only; the harness has no browser] | allow [n: Web build only; the harness has no browser] | allow [n: Web build only; the harness has no browser] | none (page fullscreen and portrait lock) | none |
| OP-013 | allow [t] | allow [t] | allow [t] | every career field the file carries, state fields included | none |
| OP-014 | allow [t] | allow [t] | allow [t] | the career save first, then a file outside the game | none |
| OP-015 | allow [t] | allow [t] | allow [t] | the career in memory | none |
| OP-016 | allow [t] | allow [t] | allow [t] | the career save set | the earlier saves on this device (`saved_career_history`) |
| OP-017 | allow [t] | allow [t] | allow [t] | deletes the career save set; clears the career in memory | none |
| OP-018 | allow [n: no build carries the pack manifest; the suite opens no network connection] | allow [n: no build carries the pack manifest; the suite opens no network connection] | allow [n: no build carries the pack manifest; the suite opens no network connection] | one pack file in `user://grounds/` | none |
| OP-019 | allow [t] | allow [t] | allow [t] | deletes files in `user://grounds/` | none |
| OP-020 | allow [t] | allow [t] | allow [t] | the clipboard | none |
| OP-021 | allow [n: a headless run returns before the launch arguments are read] | allow [n: a headless run returns before the launch arguments are read] | allow [n: a headless run returns before the launch arguments are read] | none | none |
| OP-022 | n/a [n: n/a, socket_head was removed (F-048)] | n/a [n: n/a, socket_head was removed (F-048)] | n/a [n: n/a, socket_head was removed (F-048)] | none | none |
| OP-023 | allow [t] | allow [t] | allow [t] | `Router.stack`; the career save (`autosave_if_dirty`) | none |
| OP-024 | allow [t] | allow [t] | allow [t] | setting `fullscreen` | none |
| OP-025 | allow [t] | allow [t] | allow [t] | none | none |

Row notes:

- **Statuses.** `[t]` cells are rows in `tests/run_access_matrix_tests.gd`, named `<op>-<column>`. Most start where the player does: a real tap (OP-016, OP-017), the window's input (OP-006, OP-007, OP-024) or a screen key (OP-023). Four start one layer in, at the real handler: OP-002 runs `GameState._ready` in the test process (no relaunch), OP-005 calls `Router._notification` (sent down the whole tree, a headless screen swap runs inside the walk and the engine refuses it), OP-008 sends the notifications to `GameState`, and OP-013 calls `GameState.import_career` (the file picker is native). No row uses a stand-in for the game's code.
- **`allow` here is `own`.** Every object an operation touches belongs to the one person on the device, so allowed and allowed-on-your-own-object are the same outcome.
- **No state column changes an outcome.** None of the 25 handlers reads `is_sacked()`, `career_over` or `retired`. In both blocking states the hub keeps its Settings button (`scripts/ui/HubScene.gd::_build`), so Options and its file operations stay reachable.
- **OP-013, OP-014, OP-016 mid-match.** The buttons are disabled while a match is pending (`locked` in `scripts/ui/OptionsSheet.gd::_saves`). That is a screen gate: `GameState.import_career` and `restore_saved_career` only skip their save-first step then ([api-reference.md, Gotchas](../architecture/api-reference.md#gotchas-for-implementers)). F-061: called directly mid-match, both still replace the career save; only the screen keeps them out of reach.
- **OP-013 protected fields.** Every state field is accepted from the file, `board.sacked`, `coach_arcs`, `my_club` and the off-season fields among them. This is the accepted deviation above.
- **OP-017** is offered only inside a career (`OptionsSheet.open` with `in_career` true, from the hub or pre-season), never from the main menu's Options.
- **OP-004** runs only in the "Android 3D probe" build. That build opens the tool scene in place of the main menu and loads no career, so a career can never be `sacked` or `career-over` there: `n/a`.
- **OP-009 to OP-012** are started or answered by the game's own page. Any script on that page can call `window.__aflBack` or set the answer keys.
- **OP-018, OP-019** are scaffolded: no shipped build carries the manifest they need ([security.md, Resource packs](./security.md#resource-packs)). OP-018's input comes from the pack host.
- **OP-021** is set by whoever launches the process.
- **OP-024** acts on a desktop only (`scripts/core/ScreenLayout.gd::_input`); a phone or browser build ignores the keys whatever the column.
- **OP-022** is `n/a`: `scripts/ui/match/Oval3D.gd::socket_head` and its `HEAD_SSS` read were removed (F-048, director 2026-12-04).

## Channels per protected object

Every object below belongs to the one person on the device. "Ownership rule holds?" asks whether the channel reaches only that person's data. With no second person, each one does.

### Career save set
`user://career.save` with its temp, `.bak`, `.old1` to `.old5` and index ([data-model.md, Stores](../architecture/data-model.md#stores)).

| Channel | Operations | Ownership rule holds? |
|---|---|---|
| read at Continue, after import and restore | OP-015 | yes |
| write on the way out, on screen change, on quit | OP-008, OP-023, OP-005 | yes |
| replace from a picked file | OP-013, OP-011 | yes (edited files: accepted deviation above) |
| replace from an earlier save or the last good save | OP-016 | yes |
| copy out | OP-014 | yes |
| delete | OP-017 | yes |
| Android's own app-data backup (`user_data_backup/allow=true`) | none: an OS channel outside the inventory ([security.md, Build contents](./security.md#build-contents-and-platform-settings)) | yes, to the same device owner's backup |

### Backup file (`.ardsave`)

| Channel | Operations | Ownership rule holds? |
|---|---|---|
| written where the player chooses | OP-014 | yes |
| read from anywhere the picker can reach | OP-013, OP-011 | yes |

### Device settings (`user://settings.cfg`, including the Club Forge creations)

| Channel | Operations | Ownership rule holds? |
|---|---|---|
| read at launch | OP-002 | yes |
| written by the storage answer and Alt+Enter | OP-010, OP-024 | yes |
| survives Delete career | OP-017 | yes |

The other settings writers sit behind screens (`GameState.set_setting`), reached through OP-023.

### Cached ground packs (`user://grounds/`)

| Channel | Operations | Ownership rule holds? |
|---|---|---|
| download and mount | OP-018 | yes |
| tidy | OP-019 | yes |

### Problem report (clipboard)

| Channel | Operations | Ownership rule holds? |
|---|---|---|
| copied to the clipboard, never sent | OP-020 | yes |

### Web texture pack (`textures.pck`)

| Channel | Operations | Ownership rule holds? |
|---|---|---|
| mounted at launch, never replacing a build file | OP-001 | yes |

Indirect leaks: none. There is no filter, search, sort or error answered to another person.

On the Web, any script running in the game's page could set `window.__aflImport` while the picker is open (`scripts/ui/SaveFiles.gd::_web_pick` polls it for up to ten minutes) and hand OP-013 bytes the player never picked. Such a script already runs in the game's own origin, where Godot's Web export keeps `user://`, so the key gives it no reach it lacks. The page is the game's own, and the only script the Web preset adds to it is constant ([security.md, Build contents](./security.md#build-contents-and-platform-settings)).

## Game-rule state checks

These refusals depend on the career's state, not on who calls. The user model and the features doc own them. This section says only where each is decided.

| State or rule | Decided in `GameState` (refused) | Decided only by a screen (hidden) | Owner doc |
|---|---|---|---|
| `sacked` | `skip_begin`, `skip_step`, `skip_step_async`, `skip_finish`, `_next_week_event`, `open_offseason` (holds the off-season while offers are open), `begin_intake_draft` and `start_next_season` through `_sacking_settled` | the hub's sacked branch in `scripts/ui/HubScene.gd::_build`, `SeasonReviewScene._on_intake_draft` | [user model, sacked](../domain/user-model.md#sacked) |
| `career-over` | `begin_intake_draft`, `start_next_season` (`_sacking_settled` stays false) | recruiting: `offer_contract`, `release_player`, `offer_free_agent`, `evaluate_trade`/`make_trade`, `accept_trade_offer` check no blocking state; no button reaches them (F-060) | [user model, career-over](../domain/user-model.md#career-over) |
| off-season only | `offer_contract`, `release_player`, `offer_free_agent`, `evaluate_trade` | | [features, INV-10](../domain/features.md#project-invariants) |
| list size, cap, challenge intake | `Contracts`, `fits_cap`, `Challenge.block_reason` | | [features, INV-8, INV-9, INV-11](../domain/features.md#project-invariants) (F-052) |
| a match in progress | `autosave` refuses | Back up, Load a backup, Restore disabled (`OptionsSheet._saves`) (F-061) | [api-reference, Gotchas](../architecture/api-reference.md#gotchas-for-implementers) |

## Server-only and internal resources

There is no server. The nearest thing is what no operation can change from outside:

- **Build files under `res://`.** Packs mount with `replace_files` false (OP-001, OP-018), so they add files and never replace one ([security.md, Resource packs](./security.md#resource-packs)).
- **The ground-pack manifest** `res://ground_packs.json` ships inside the build, and no shipped build has one.
- **The data files** under `res://data/` are read-only build contents. A career's own copy of player data lives in its save.

## Default rule

Allow. No default-deny exists: `scripts/core/Router.gd::go` opens any key in `Router.SCENES`, or any scene path, that exists. Each screen then decides from the career's state what it shows. A new operation or screen gets no check unless its own code adds one.

## Gotchas for implementers

- **Authority is the career's state, decided in two layers.** Some rules refuse in `GameState`; others are only a hidden button. A new screen that reaches the recruiting calls must check `ClubMoves.career_over` itself ([user model, Gotchas](../domain/user-model.md#gotchas-for-implementers)).
- **Test `career_over`, not `is_sacked()`.** `ClubMoves.retire_coach` sets `board.sacked` too, so `is_sacked()` alone does not tell a sacked coach with offers from a finished career.
- **The file buttons' mid-match lock is screen-only.** A new caller of `import_career`, `restore_saved_career` or `export_career` must check `pending_match` itself if it needs the same lock.
- **A backup is trusted input for every field.** Edited files are an accepted risk (director, 2026-12-03). Code that assumes two saved fields agree (`board.sacked` and `coach_arcs.offers`, a list and the cap) can meet a file where they don't.
- **Headless runs take the first job.** `_sacking_settled` moves a sacked coach on without asking; only the UI stops a tap reaching it.

## Accuracy audit

2026-12-03, against `ebac2ceb8` (tree clean before this doc). Human-voice pass by hand.

- Model: searched `scripts/` for role, admin, permission, cheat and debug-build checks. Only `OS.has_feature` platform switches turned up, and none grants an action.
- Matrix: 25 rows against the 25 operations in the inventory; three principal columns. Each handler named in the inventory was re-read for a state check: `scripts/core/Router.gd::go`, `scripts/core/Router.gd::handle_back`, `scripts/state/GameState.gd::_notification`, `import_career`, `export_career`, `load_career`, `restore_saved_career`, `delete_saved_career`, `scripts/ui/OptionsSheet.gd::open`, `scripts/ui/OptionsSheet.gd::_saves`. None reads `is_sacked()`, `career_over` or `retired`. `scripts/ui/HubScene.gd::_build` builds the Settings button before its sacked branch.
- State checks: every `is_sacked()` call in `scripts/state/GameState.gd` was mapped to its function (`_preseason_cards`, `open_offseason`, `_next_week_event`, the four skip functions, `_sacking_settled`). The predicates were read in `scripts/state/ClubMoves.gd` (`career_over`, `retired`, `retire_coach`).
- Intent evidence: `scripts/ui/Main.gd::OFFLINE_PROMISE`, the two confirms (`scripts/ui/OptionsSheet.gd::open`, `scripts/ui/Main.gd::_confirm_new_career`), the three tests by name, Director Bible rule 7.84; the director's ruling on edited backups (question box, 2026-12-03).
- Findings raised: none. Cited: F-048, F-052.
- Second pass: one blind reader derived all 75 cells from a copy of `4d46a0a19`, the commit before the docstring pass. They disagreed with this matrix on 5 cells:
  - OP-004 `sacked` and `career-over`: the reader had `n/a`, the matrix had `allow`. The reader was right: the probe build loads no career. Both cells were corrected.
  - OP-022, all three columns: the reader had `allow`. The matrix keeps `n/a`: `git grep socket_head` finds only its definition in `scripts/ui/match/Oval3D.gd`, so nothing calls it (F-048). It has since been removed.
  - The reader's `own` on OP-013 to OP-017 means the same as `allow` here (row note), so it is not a disagreement.
- The reader listed 8 other defects. Each was probed in the code, and none was filed:
  - HEAD_SSS is F-048 (since removed).
  - The cached ground pack and the Web texture pack are already in [security.md](./security.md#resource-packs). The director ruled the cached pack a note.
  - `Router.go` takes any `res://` path, but every caller passes a key from code (`git grep "Router\.(go|replace|go_over)\("`), and no outside input reaches it.
  - `_sacking_settled` taking the first job is a headless path. Its UI callers refuse first (`scripts/ui/HubScene.gd::_on_intake_draft`, `scripts/ui/SeasonReviewScene.gd::_on_intake_draft`). Its other callers, `sim_ahead_step` and `offseason_without_you`, run only with no coach (`my_club` empty) or after a job is taken. The user model's Gotcha already covers it.
  - `open_offseason` opening in `career-over` is the user model's Gotcha. No button reaches the recruiting calls then: they are called only from `OffseasonScene` and `DraftTradeSheet`, and the sacked hub returns before `_week_actions`.
  - `window.__aflImport` gives a page script no new reach (Channels above).
  - Import and restore pushing out the oldest of five earlier saves is how every save rotates: `scripts/state/CareerSave.gd::_write_blob` calls `_keep_history` on every write. `OptionsSheet.SAVES_INFO` promises only that the replaced career is kept, and it is.
  - The reader's OP-023 INV-5 question does not hold, for the same reason as the `Router.go` defect: no outside input chooses the screen.
- Second-pass totals: 75 cells derived, 5 disagreements, 2 matrix cells corrected, 8 other defects reported, 0 new findings. The scratch copy is deleted.
- 2026-12-03, intake:testing-authorization: matrix statuses moved from `[x]` to `[t]` (48 cells, 16 operations) and to `[n: <reason>]` (27 cells: 22 that no local run reaches, 5 `n/a`), from the rows in `tests/run_access_matrix_tests.gd`. The suite also pins 9 object, 108 field, 11 transition and 12 blocking rows, and a ratchet over the autoloads, main scenes, screen keys and boundary hooks. Findings raised: F-060 (a finished career's off-season still takes recruiting calls in `GameState`) and F-061 (the mid-match file lock is screen-only).
