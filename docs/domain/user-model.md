---
command: intake:document-user-model
verified: 60d000b57
sources:
  - scripts/state/GameState.gd
  - scripts/state/ClubMoves.gd
  - scripts/state/ClubArcs.gd
  - scripts/state/Challenge.gd
  - scripts/sim/CoachArcs.gd
  - scripts/sim/ClubLife.gd
  - scripts/sim/DifficultyDials.gd
  - scripts/ui/Main.gd
  - scripts/ui/HubScene.gd
  - scripts/ui/InterviewScene.gd
  - scripts/ui/DraftScene.gd
  - scripts/ui/SeasonReviewScene.gd
  - scripts/ui/OptionsSheet.gd
  - data/difficulty_dials.json
related:
  - security/security.md
  - architecture/api-reference.md
  - architecture/data-model.md
  - domain/features.md
  - domain/glossary.md
  - security/authorization.md
  - flows/user-flow.md
  - system-description.md
---
# Coach (Local Player) Model

The game has one actor: the person holding the device, playing as senior coach of one club in one career. There are no accounts, logins, sessions or user ids. This document covers how that coach is represented, what identifies "you" inside a career, the states a career moves through, and the two states that stop the coach: `sacked` and `career-over`.

**Sources of truth:** `scripts/state/GameState.gd` (the career in memory, `has_career`, `resume_screen`, `is_sacked`, `reset`), `scripts/state/ClubMoves.gd` (sacking, job offers, retirement, moves), `scripts/sim/ClubLife.gd::season_end` (when the board sacks), `scripts/ui/Main.gd` (New career and Continue), `scripts/ui/HubScene.gd::_ready` and `_build` (which screen a state opens). Trust them over this doc.

## Representations

Everything runs in one Godot process with full rights over its own `user://` folder ([api-reference.md](../architecture/api-reference.md#runtime)). Nothing is enforced server-side because there is no server. The split that matters is whether a rule sits in `GameState`, where a call is refused, or only in a screen, where the button is hidden.

| # | Representation | Shape and where it lives | Used by | Carries | Leaves out |
|---|---|---|---|---|---|
| R1 | Device settings | `user://settings.cfg`, section `ui` (`GameState.get_setting`, `set_setting`) | New career setup, Club Forge, Options | The next career's defaults (`board_patience`, `rival_recruiting`, `tutorials`, `controversies`, `supplements`) and the Club Forge creations (`scripts/state/GameState.gd::forge_player`, `forge_club`) | All career data. It survives Delete career and New career |
| R2 | Career in memory | The `GameState` autoload's variables | Every screen | `my_club`, `coach_name`, `coach_arch`, `interview_due`, `board`, `coach_arcs` (the coach record in `coach_arcs.coach`: seasons, games, flags, clubs, `sackings`, `reprieves`, `retired`; plus `offers`, `sack`, `move`, `letter`), `challenge`, `start_mode`, `dataset`, `sim_ahead`, `custom_prospect_id`, `custom_club` | Unsaved run-time fields: `pending_match`, `_sim_ahead_challenge`, `_batching`, `_dirty` |
| R3 | Saved career | `user://career.save`, the blob's `state` dict (`scripts/state/GameState.gd::_save_state`) | Continue, Restore, Back up | The 147 keys in [data-model.md](../architecture/data-model.md#career-the-state-root) | `pending_match` and the round in progress; `sim_ahead` except in a shipped history |
| R4 | Save meta header | `club`, `club_name`, `year`, `stage`, `saved_at` (`scripts/state/GameState.gd::_save_meta`) | The main menu's line under Continue (`scripts/ui/Main.gd::_show_home`) | Enough to name the career | The coach's name, the board, the state |
| R5 | Backup file | `*.ardsave`, a copy of the newest good save's bytes (OP-014) | Load a backup (OP-013) | R3 and R4 | Nothing; it is the whole save |
| R6 | Earlier saves | `.old1` to `.old5`, their index, and `.bak` ([data-model.md](../architecture/data-model.md#stores)) | Restore (OP-016) | Earlier career moments | |
| R7 | Coach record, read out | `scripts/state/ClubMoves.gd::record_lines`, `record_summary` | The sacked card, the retire sheet (`scripts/ui/HubScene.gd::_sacked_card`, `_confirm_retire`) | Seasons, wins and losses, flags, finals, each club and how he left | Board confidence, the reprieve count |
| R8 | Problem report | `scripts/core/ProblemReport.gd::text`, clipboard only (OP-020) | Options | Build, career seed, round, screen, the last 20 feed lines | The coach's name and club |

## Identity

- **Which career.** The save path, `GameState.save_path` (`CareerSave.DEFAULT_PATH`, `user://career.save`). There is one career per device or browser profile. Tests point `save_path` and `settings_path` elsewhere.
- **"You" inside a career.** The club code `GameState.my_club`. It is the join key for the coach everywhere: your list is `season.lists[my_club]`, your match is the one with `my_club` home or away (`scripts/state/GameState.gd::is_my_match`), and the board, goal and pick order are read for `my_club`. During a League redraft, before `my_club` is set, `scripts/state/GameState.gd::coach_club` falls back to `draft.user_club`.
- **The coach's own record** lives in `coach_arcs.coach` (`scripts/sim/CoachArcs.gd::new_state`) and follows him from club to club (`scripts/state/ClubMoves.gd::apply_move`). He is not one of the records in `GameState.coaches`. When he takes a club, its AI senior coach leaves that job (`scripts/state/GameState.gd::choose_sim_ahead_club`, `ClubMoves.apply_move`).
- **Authentication.** None. Opening the app gives full use of whatever career is on the device.
- **Not identity.** `coach_name` is free text up to 28 characters, typed on the interview's name page (`scripts/ui/InterviewScene.gd::_name_page`). An older save loads with it empty. `coach_arch`, `club_name` and the meta line are display only. The Club Forge prospect is a player, identified by `custom_prospect_id` like any other player id.

## Lifecycle state machine

```mermaid
stateDiagram-v2
  [*] --> NoCareer
  NoCareer --> SavedOnDisk: launch finds a file
  SavedOnDisk --> InSeason: Continue (OP-015)
  SavedOnDisk --> ClubPicked: Continue, no season yet
  SavedOnDisk --> Unreadable: file newer, older or damaged
  NoCareer --> YearsWithoutYou: New career, Tasmania or Canberra start
  NoCareer --> ClubPicked: New career, pick a club
  YearsWithoutYou --> ChoosingClub: years played under the cover
  ChoosingClub --> ClubPicked: choose your club
  ClubPicked --> InterviewDue: interview_due set
  InterviewDue --> ClubPicked: finish the interview
  ClubPicked --> ClubYetToPlay: a joining club
  ClubPicked --> InSeason: draft done, first season starts
  ClubYetToPlay --> InSeason: rollover
  InSeason --> OffSeason: season close
  OffSeason --> InSeason: draft and rollover
  InSeason --> Leaving: a rival's letter or poached
  Leaving --> OffSeason: answer the letter or move
  InSeason --> sacked: season close, board sacks, a reprieve left
  InSeason --> career_over: season close, board sacks, no reprieve or no club
  sacked --> OffSeason: Take the job
  sacked --> career_over: Retire from coaching
  career_over --> NoCareer: Delete career or New career
  sacked --> InSeason: Restore or Load a backup
  career_over --> InSeason: Restore or Load a backup
```

`InSeason` stands for the hub with a season in play. Saves are taken at each screen change and when the app is backgrounded (OP-008), so any state with a career can be left and reached again through Continue.

### States

| State | Runtime condition | What it grants | Where defined |
|---|---|---|---|
| No career | `has_career()` false and no file | New career, Club Forge, Settings | `scripts/state/GameState.gd::has_career`, `has_saved_career` |
| Saved on disk | `has_saved_career()` and no career in memory | Continue, Restore last good save when a `.bak` exists | `scripts/ui/Main.gd::_show_home` |
| Unreadable | `saved_career_problem()` is not `""` (newer, older, unreadable) | New career only; the menu warns that it overwrites the file | `scripts/state/GameState.gd::saved_career_problem` |
| Years without you | `sim_ahead` and `my_club == ""` | Nothing; the cover plays the years. `has_career()` is false, so the old save stays on disk | `scripts/state/GameState.gd::_hold_years_without_you`, `sim_ahead_step` |
| Choosing club | `choosing_club()`: `sim_ahead`, no club, an intake draft open in the year before the first season | Pick any club at that National Draft | `scripts/state/GameState.gd::choosing_club` |
| Club picked, no season | `draft.user_club` set and `season == null`, or a real-lists career with `opening_draft` or `first_offseason == 1` | The draft screen (`resume_screen()` returns `draft`); the career saves from here | `scripts/state/GameState.gd::resume_screen`, `scripts/state/GameState.gd::choose_real_club` |
| Interview due (gate) | `interview_due` and `coach_club() != ""` | Only the interview; DraftScene and HubScene send you there first | `scripts/state/GameState.gd::interview_before_draft`, `scripts/ui/HubScene.gd::_ready` |
| Club yet to play | `club_yet_to_play()`: your club has no list in the season on file | The draft screen until the rollover | `scripts/state/GameState.gd::club_yet_to_play` |
| In season | `season != null`, not over | The hub and every week's decision. Sub-gates: `pending_match` stops autosave; `merger_cut_left() > 0` sends you to the delist screen first | `scripts/state/GameState.gd::autosave`, `merger_cut_left`, `scripts/ui/HubScene.gd::_ready` |
| Off-season | `offseason_open()`: the season is over, the off-season opened this year, the National Draft not started | Contracts, releases, free agency, trades (each call checks `offseason_open()`) | `scripts/state/GameState.gd::offseason_open`, `open_offseason` |
| Leaving | A rival board's letter unanswered (`ClubMoves.letter_open`) or a move waiting in `coach_arcs.move` | The letter's two buttons; the off-season waits | `scripts/state/ClubMoves.gd::letter_open`, `season_close` |
| `sacked` (blocking) | `is_sacked()` and `ClubMoves.offers()` not empty | The sacked card: the clubs with a job open, Retire, Season review, Main menu | `scripts/state/GameState.gd::is_sacked`, `scripts/state/ClubMoves.gd::offers` |
| `career-over` (blocking, terminal) | `ClubMoves.career_over()`: sacked with no offers (no reprieve left, no club with a job, or retired) | The record, Season review, Main menu, and Carry on as someone else when an heir can take over (`scripts/state/Heirs.gd::choosing`) | `scripts/state/ClubMoves.gd::career_over`, `retired` |

Starts and modes change what the coach may do inside these states. They are not states of their own:

- **Start mode.** `start_mode` is `redraft` (`begin_draft`) or `real` (`begin_real_lists`).
- **Dataset.** `dataset` is 1990, 2000, 2010, 2020 or 2026, chosen on the year step (`scripts/ui/Main.gd::_start_new_career`). It changes the clubs and rules, not the coach's states.
- **New-club starts.** The Tasmania and Canberra starts go through Years without you first (`scripts/ui/Main.gd::_play_until_club`, `_play_years_without_you`). They may load a shipped history instead (`scripts/state/GameState.gd::begin_from_history`).
- **Challenge.** `challenge.kind` is `youth`, `rebuild` or `goal`. Youth and Rebuild refuse some signings for your club only, in `GameState` (`scripts/state/Challenge.gd::block_reason`). During Years without you the challenge is held back and starts with your first season (`_hold_years_without_you`, `choose_sim_ahead_club`).
- **Club Forge.** The prospect and the club in R1 are brought into the career on every start when picked (`scripts/ui/Main.gd::_bring_forged`, `scripts/state/GameState.gd::add_custom_prospect`, `create_club`).
- **Difficulty dials.** `board_patience` sets how many poor seasons lead to a sacking (see `sacked`). `rival_recruiting` sets the trade margin.

### Transitions

Routes cite the boundary operations in [api-reference.md](../architecture/api-reference.md#operations). A step taken by a tap inside the game is `none (in-game)`, with its screen and handler. The inventory lists only the places where something outside the game starts game code. "Local player" is the only caller anywhere, and no code checks who it is.

| From | To | Trigger | Routes | Who may call | Mechanism |
|------|----|---------|--------|--------------|-----------|
| any | No career (memory) | New career's reset; Main menu from a career | none (in-game): Main, Options, the sacked card | local player | `scripts/state/GameState.gd::reset`, `scripts/core/Router.gd::to_main_menu` |
| Saved on disk | Club picked / In season | Continue | OP-015 | local player | `scripts/ui/Main.gd::_on_continue`, `scripts/state/GameState.gd::load_career`, `_restore_career` |
| No career | Club picked | New career, redraft or past-season start; then pick a club | none (in-game): Main, DraftScene | local player (confirm first when a career exists, `scripts/ui/Main.gd::_confirm_new_career`) | `scripts/ui/Main.gd::_start_new_career`, `scripts/state/GameState.gd::begin_draft`, `begin_real_lists`, `choose_real_club`, `scripts/ui/DraftScene.gd::_on_club_chosen`, `scripts/sim/Draft.gd::start_for_user` |
| No career | Years without you | Tasmania or Canberra start, after the warning | none (in-game): Main | local player | `scripts/ui/Main.gd::_on_start`, `scripts/state/GameState.gd::begin_sim_ahead`, `begin_wait_for_club` |
| Club picked (opening draft) | Years without you | Wait for a joining club at the 2026 draft | none (in-game): DraftScene | local player | `scripts/ui/DraftScene.gd::_wait_for_club`, `scripts/state/GameState.gd::begin_wait_for_club` |
| Years without you | Choosing club | The cover plays each step | none | the game (under the cover) | `scripts/state/GameState.gd::sim_ahead_step` |
| Choosing club | Club picked | Pick a club | none (in-game): DraftScene, Main | local player | `scripts/state/GameState.gd::choose_sim_ahead_club` (clears `board`, sets `my_club`, autosaves) |
| any new career | Interview due | Career start | none (in-game): Main | local player | `scripts/ui/Main.gd::_start_new_career` sets `interview_due` |
| Interview due | (gate cleared) | Answer the questions | none (in-game): InterviewScene | local player | `scripts/ui/InterviewScene.gd::_reveal`, `scripts/state/GameState.gd::finish_interview` |
| Club picked | In season | The draft ends, the first season starts | none (in-game): DraftScene | local player | `scripts/state/GameState.gd::start_season`, `close_first_offseason` |
| In season | Off-season | The last match closes the season | none | the game | `scripts/state/GameState.gd::open_offseason` (after `_board_season_end` and `ClubMoves.season_close`) |
| Off-season | In season | Run the National Draft, or roll on | none (in-game): Hub, SeasonReview | local player | `scripts/state/GameState.gd::begin_intake_draft`, `start_next_season` |
| In season | Leaving | A rival board writes, or a poach completes | none | the game | `scripts/state/ClubMoves.gd::season_close` |
| Leaving | Off-season (new or same club) | Take or decline the letter | none (in-game): Hub letter card | local player | `scripts/state/ClubMoves.gd::accept_letter`, `decline_letter`; headless: `settle_letter` |
| In season | `sacked` / `career-over` | Board confidence ends a poor season after a warning | none | the game | `scripts/state/GameState.gd::_board_season_end` sets `board.sacked`; `scripts/state/ClubMoves.gd::_sacked` sets `offers` (empty with no reprieve or no club) |
| In season (poached) | Leaving | Sacked while already signed elsewhere | none | the game | `scripts/state/ClubMoves.gd::season_close` clears `board.sacked`, counts the sacking, spends no reprieve |
| `sacked` | Off-season at the new club | Take the job | none (in-game): Hub sacked card | local player | `scripts/state/ClubMoves.gd::take_job` (clears `board.sacked`, spends a reprieve, `apply_move` or `offseason_without_you`) |
| `sacked` | Off-season at the new club | A season-ending step reached while sacked | none | headless runs only (tests, audits) | `scripts/state/GameState.gd::_sacking_settled` calls `ClubMoves.take_first_offer` |
| `sacked` | `career-over` | Retire from coaching, confirmed | none (in-game): Hub retire sheet | local player | `scripts/state/ClubMoves.gd::retire_coach` (offers emptied, `retired` year set, `board.sacked` stays true) |
| new club | In season | Move applied | none | the game | `scripts/state/ClubMoves.gd::apply_move` (new `board`, `my_club` set) |
| `sacked`, `career-over`, any | an earlier career moment | Restore an earlier save, Restore last good save, Load a backup | OP-016, OP-013 | local player | `scripts/state/GameState.gd::restore_saved_career`, `import_career`, `scripts/ui/Main.gd::_confirm_restore` |
| any | No career | Delete career, confirmed | OP-017 | local player | `scripts/ui/OptionsSheet.gd::open` (confirm), `scripts/state/GameState.gd::delete_saved_career`, `reset` |
| (load) | any | A saved state is read back | OP-015, OP-016, OP-013 | local player | `scripts/state/GameState.gd::_restore_career`; `scripts/sim/CoachArcs.gd::ensure` sets `reprieves` to 0 for an old save that already has a sacking |
| (season close) | (reprieve earned) | Your club wins the flag | none | the game | `scripts/state/ClubMoves.gd::season_close` raises `reprieves` to at least 1 |

Writers searched per state field, with `git grep` over `scripts/`. Each write is one of the rows above:

| Field | Writers |
|---|---|
| `board` / `board["sacked"]` | 10: `_restore_career`, `reset`, `choose_sim_ahead_club`, `_open_board_season` (new board, not sacked), `_board_season_end` (true), `ClubMoves.season_close` (false), `take_job` (false), `retire_coach` (true), `apply_move` (cleared, then a new board) |
| `coach_arcs` offers, reprieves, retired | 7: `ClubMoves._sacked`, `season_close`, `take_job` (2), `retire_coach` (2), `CoachArcs.ensure` |
| `my_club` | 10: its setter, `_restore_career`, `reset`, `begin_real_lists`, `choose_real_club`, `choose_sim_ahead_club`, `start_season`, `offseason_without_you` (cleared, then put back), `ClubMoves.apply_move`, and one local variable of the same name in `PlayerRelations.gd` |
| `season` / `draft` | 7 / 8, all in `GameState.gd`: load, `reset`, the start builders, the intake draft, the rollover |
| `sim_ahead` / `opening_draft` / `first_offseason` / `start_mode` | 4 / 4 / 6 / 3: load, `reset`, `begin_real_lists`, `_hold_years_without_you`, `choose_sim_ahead_club`, `open_first_offseason`, `close_first_offseason`, and the end of the opening draft |
| `interview_due` | 5: `Main._start_new_career` (two paths), `finish_interview`, `reset`, load (plus `begin_from_history`, which keeps the value it had) |

Every transition has a caller: the local player through a screen, the game itself at a season step, or a headless run. No route reaches a transition its caller list leaves out (INV-6).

## Blocking states

### sacked
- **How it starts.** At the season's close, `scripts/sim/ClubLife.gd::season_end` sacks a coach whose board confidence ends under the board step's `poor_season_below` while a final warning stands. The step comes from `board_patience` (`scripts/state/GameState.gd::difficulty_rules`, `data/difficulty_dials.json`). Patient, the default, warns on the second poor season and sacks on the third. Fair and Ruthless warn on the first and sack on the second. Only a season that meets the goal clears the count. The card's reason line says otherwise (F-049). With a reprieve left, `ClubMoves._sacked` offers up to `OFFERS` (3) clubs from the bottom `SACKED_FROM_BOTTOM` (6).
- **Operations still allowed.** Options and its file operations (OP-013, OP-014, OP-016, OP-017, OP-020), OP-005 to OP-009, OP-015, and opening screens (OP-023). On the hub, `scripts/ui/HubScene.gd::_build` shows only the standing card and the sacked card. `_show_week_ask` and `_show_training_report` show nothing, and `_with_bulk_skip`, `_open_skip_choice`, `_open_skip_confirm` and `_on_intake_draft` refuse. SeasonReviewScene's draft button reads "Back" and returns to the hub (`scripts/ui/SeasonReviewScene.gd::_on_intake_draft`). In `GameState`, `skip_begin` and `skip_step` refuse, `_next_week_event` deals no club cards, `open_offseason` holds the off-season while offers are open, and `begin_intake_draft` and `start_next_season` settle the sacking first. Because the off-season is held, `offseason_open()` is false, so `offer_contract`, `release_player`, `offer_free_agent` and `evaluate_trade` refuse with their off-season reasons. None of them checks `is_sacked()` itself.
- **Ways out.** Take the job (`ClubMoves.take_job`). Retire (`retire_coach`), which leads to `career-over`. Restore an earlier save, Restore last good save, or Load a backup (OP-016, OP-013) bring back a career from before the sacking. The owner ruled this intended (2026-12-03), in line with Director Bible rule 7.84 ("Restore last good save"; export, import and restore are Tier A), so it is no INV-2 finding. Rule 8.29 calls sacking "the hard career-ending state". Intent for job offers: Director Bible 5.2.19 to 5.2.21 and `tests/test_coach_arcs.gd::_test_sacked_way_back`, `tests/run_career_ui_tests.gd::_test_sacked_job_choice_taps`.
- **Credentials that survive entry.** None exist: no sessions, tokens or keys. Saves taken before the sacking survive: `.old1` to `.old5`, `.bak`, and any `.ardsave` exported earlier. They are the restore paths above.

### career-over
- **How it starts.** Sacked with no offers: no reprieve left, no club with a job, or the coach retired (`scripts/state/ClubMoves.gd::career_over`, `retired`). Intent: Director Bible 5.2.21 and `tests/test_coach_arcs.gd::_test_second_sacking_and_retire`.
- **Operations still allowed.** The same boundary operations as `sacked`. The hub shows the sacked card with the record and no standing card (`_build`, `_sacked_card`). `_sacking_settled` returns false, so `begin_intake_draft` and `start_next_season` refuse: the career never rolls on. `open_offseason` does not hold here, so the off-season opens at the club that sacked him and `offseason_open()` is true. `offer_contract`, `release_player`, `offer_free_agent`, `evaluate_trade`/`make_trade` and `accept_trade_offer` would then accept calls on that club's list, because none checks `is_sacked()`. Only the screens stop it: the hub never shows Trades & Contracts (`_week_actions` is not built), and those calls are made only from `scripts/ui/OffseasonScene.gd` and `scripts/ui/DraftTradeSheet.gd`, which a finished career cannot reach through any button found. This is not enforced in `GameState`.
- **Ways out.** None inside the career. Restore or Load a backup bring back an earlier moment (intended, as above). New career replaces it after a confirm, and Delete career removes it (OP-017).
- **Credentials that survive entry.** As for `sacked`.

## Completeness and validation rules

- **Who counts as "having a career".** `scripts/state/GameState.gd::has_career`: a season, or a draft where you have picked your club. Years without you are excluded on purpose (the comment: "nothing is saved, and the old save stays, until you choose your club"). Saving (`save_career`, `autosave`) and Back up's pre-save use this test.
- **Ready to coach.** The interview gate: `interview_due` set at every start (`scripts/ui/Main.gd::_start_new_career`) and cleared only by `finish_interview`. DraftScene and HubScene send you to it first. The name page will not start with an empty name (its button stays disabled until the field holds text, in `InterviewScene._name_page`). `finish_interview` does not check the name, and a save loads with `coach_name` empty.
- **List over the season's spots.** `merger_cut_left() > 0` sends the hub to the delist screen first (`HubScene._ready`).
- **On load.** `_restore_career` refuses an empty state or an unknown dataset. It normalises the dials, and checks container types for some keys only ([data-model.md](../architecture/data-model.md#gotchas-for-implementers)). Nothing checks that `board.sacked` agrees with `coach_arcs.offers`. A hand-edited save can put a career in any state.
- **New career setup.** Start stays disabled with no player data, and for the goal challenge until a goal is picked (`scripts/ui/Main.gd::_refresh_start`).

## Account lifecycle

- **Creation.** New career (`scripts/ui/Main.gd::_start_new_career`) saves the dial and tip choices to R1, then `GameState.reset(dataset)`. Reset clears memory only. The old save stays on disk until the new career's first save replaces it. The first save happens once a club is picked (`has_career`). When a career or a saved file exists, a confirm comes first ("This replaces ... It cannot be undone.").
- **Verification.** None. The interview gate above is the closest step.
- **Suspension and reactivation.** `sacked` and `career-over` above. Reactivation inside a career happens only through Take the job.
- **Deletion.** Options, Delete career, confirm (`scripts/ui/OptionsSheet.gd::open`). It runs `CareerSave.delete` (the save, temp, backup, earlier saves and index), then `GameState.reset()`, then `Router.to_main_menu(false)`. There is no undo inside the game (OP-017). R1 survives, including the Club Forge creations and the next career's defaults. So does any `.ardsave` already exported. Nothing is held anywhere else: there is no server.

## Gotchas for implementers

- **`board.sacked` stays true after retiring.** `career_over` is `is_sacked()` with no offers, so test `ClubMoves.career_over` and `ClubMoves.retired` rather than `is_sacked()` alone.
- **Recruiting calls never check the sacking.** In `sacked` they refuse only because the off-season is held. In `career-over` they would succeed, and only the hub hides them. A new screen that reaches `OffseasonScene` or `DraftTradeSheet` must check `ClubMoves.career_over` itself.
- **Headless runs take the first job.** `begin_intake_draft` and `start_next_season` call `_sacking_settled`, which takes the first offer. The UI guards stop a tap getting there. A tool that rolls seasons on will move a sacked coach to a new club without asking.
- **`my_club` is briefly empty in `offseason_without_you`.** Rules run "as a rival" while it runs. Code that reads `my_club` during that call sees `""`.
- **The coach is not in `coaches`.** Staff queries for your club read the AI records. The coach's own record is `coach_arcs.coach`.
- **The sacked card's reason line is fixed text** (F-049). Director Bible 5.2.22 and 5.2.24 describe an older build (F-050).
- **Main menu from the sacked card unloads the career** (`Router.to_main_menu` autosaves, then resets). Continue loads it again, sacked.

## Accuracy audit

2026-12-03, against 60d000b57 (tree clean apart from this doc and the tracker). Human-voice pass by hand.

- Re-read every function cited above. The state conditions were checked against `has_career`, `choosing_club`, `club_yet_to_play`, `resume_screen`, `offseason_open`, `interview_before_draft`, `is_sacked`, `ClubMoves.offers`, `career_over` and `retired`. The hub gates were checked against each `is_sacked()` call in `HubScene.gd` and `SeasonReviewScene.gd`.
- Writer search: `git grep -nE "(gs\.|\b)board *= |board\[\"sacked\"\] *="`, the `coach_arcs` offers, reprieves and retired writes, and `my_club`, `season`, `draft`, `sim_ahead`, `opening_draft`, `first_offseason`, `start_mode` and `interview_due` assignments over `scripts/`. Every write maps to a transition row. `BroadcastVignette.gd`'s `board` is a different variable.
- Sack timing: worked through `ClubLife.season_end` for each `board_patience` step in `data/difficulty_dials.json` (`patient` 2, `fair` 1, `ruthless` 1 for `poor_seasons_before_warning`). The season close runs `_board_season_end`, then `ClubMoves.season_close`, then `open_offseason(true)`, so the offers exist before the off-season decides whether to hold.
- Recruiting calls: read the opening guards of `offer_contract` (through `resign_player`), `release_player`, `offer_free_agent` (through `sign_free_agent`), `evaluate_trade` (through `make_trade`), and `accept_trade_offer`. No `is_sacked()` check. UI callers found with `git grep` over `scripts/ui`: only `OffseasonScene.gd` and `DraftTradeSheet.gd`.
- Routes: every OP id cited exists in the inventory. In-game steps have no inventory row, by the owner's boundary-only ruling.
- The restore paths were recorded as intended, by the owner's answer of 2026-12-03.
- Facts owned by other docs (save layout, the 147 keys, settings keys, OP details) are linked, not repeated.
- Findings raised: F-049, F-050.
