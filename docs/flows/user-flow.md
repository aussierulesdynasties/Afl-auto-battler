---
command: intake:document-user-flow
verified: 2580b3da5
sources:
  - scripts/core/Router.gd
  - scripts/ui/*Scene.gd
  - scripts/ui/Main.gd
  - scripts/ui/OptionsSheet.gd
  - scripts/ui/DraftSpotsSheet.gd
  - scripts/ui/MatchKickoff.gd
related:
  - architecture/api-reference.md
  - domain/user-model.md
  - domain/features.md
  - domain/glossary.md
  - security/authorization.md
  - system-description.md
---
# User Flows

How a coach moves through the game's screens, from launch to the main menu and back. Every step below is a call to the `Router` autoload or a sheet opened inside a scene, cited where it happens.

**Sources of truth:** `scripts/core/Router.gd` (the screen keys, the back stack and Back handling), each screen's `_ready` (the state checks that send you elsewhere as it opens) and `handle_back`, and the `GameState` calls the steps name. When this doc and the code disagree, trust the code.

## Vocabulary

The game is a Godot 4 app played in portrait on a phone. It has no URL routes. Its words are these:

| Term | Meaning |
|------|---------|
| Screen key | A key of `Router.SCENES` (`scripts/core/Router.gd::SCENES`). There are 20: `main`, `draft`, `hub`, `match`, `preview`, `stats`, `list`, `scouting`, `selection`, `offseason`, `training`, `staff`, `coaching`, `season_review`, `forge`, `preseason`, `almanac`, `press`, `interview`, `merger_cut`. Each names one `.tscn` under `scenes/` (listed in [file-tree.md](../architecture/file-tree.md)) |
| Back stack | `Router.stack`, the keys opened so far, oldest first. The last key is the current screen (`Router.current`) |
| push | `scripts/core/Router.gd::go`: adds the key and swaps the scene |
| replace | `scripts/core/Router.gd::replace`: drops the current key, and any copies of the new key directly beneath it, then `go` |
| over | `scripts/core/Router.gd::go_over`: pushes a key that is never loaded, then `go`, so Back lands on it |
| back | `scripts/core/Router.gd::back`: drops the current key and opens the one below it (a push of that key). With one key or none it does nothing |
| to menu | `scripts/core/Router.gd::to_main_menu`: empties the stack and opens `main`. With its default argument it saves the career and clears it from memory first; `to_main_menu(false)` keeps it in memory |
| sheet | A panel opened inside a scene (Settings, the draft-spots sheet, the pre-match scene, a player card). It never changes the stack unless it calls the Router itself |

Every screen change saves a career with unsaved changes first (`scripts/core/Router.gd::_swap`, `_covered_swap`, through `GameState.autosave_if_dirty`). The six keys in `Router.LINES` (draft, list, selection, offseason, season_review, preseason) show their own line on the loading cover. Opening a screen is OP-023 in [api-reference.md](../architecture/api-reference.md).

## Routing model

Access control plays no part here ([authorization.md](../security/authorization.md)). What decides the screen is the career's state, read in three places:

1. **Launch.** The engine opens `res://scenes/Main.tscn` itself (`project.godot`, `run/main_scene`), not through the Router. `scripts/ui/Main.gd::_ready` puts `main` at the bottom of an empty stack. No deep link, intent or URL scheme exists: `export_presets.cfg` declares none, and no script reads the launch arguments for a screen. A `perf_probe` feature build opens the tool scene `tools/perf/Oval3DPhone.tscn` instead (`run/main_scene.perf_probe`); it is no player path.
2. **Screen guards.** A screen that opens without what it needs moves on in its `_ready`, by replace, before drawing anything:

| Screen | Condition | Goes to |
|--------|-----------|---------|
| hub | `GameState.season == null` | main |
| hub | `GameState.interview_due` and a club set | interview |
| hub | `GameState.merger_cut_left() > 0` | merger_cut |
| hub | `GameState.preseason_active()` and no season wrap waiting | preseason |
| draft | `GameState.interview_before_draft()` | interview (sets `InterviewScene.back_to_draft`) |
| draft | `_season_without_draft()`: an opening draft with no draftees (a past season, or today's real lists) and the club taken | hub |
| preview | no season, or no match to play live (`MatchKickoff.upcoming_match`) | hub |
| match | nothing to show (no pending match and no last match) | hub |
| preseason | no season / no pre-season running | main / hub |
| press | no press conference pending | hub, or main with no season |
| almanac | no season | main |
| season_review, offseason, merger_cut, staff, stats, coaching | no season | main |
| selection | no season or an empty list | main |
| list, training | no club or an empty list | main |
| scouting | no club | main |

   Sources: `scripts/ui/HubScene.gd::_ready`, `scripts/ui/DraftScene.gd::_ready`, `scripts/ui/DraftScene.gd::_season_without_draft`, `scripts/ui/MatchPreviewScene.gd::_ready`, `scripts/ui/MatchScene.gd::_ready`, `scripts/ui/PreSeasonScene.gd::_ready`, `scripts/ui/PressScene.gd::_ready`, `scripts/ui/AlmanacScene.gd::_ready`, and the `_ready` of each other scene.
3. **Back.** Android's back gesture (`NOTIFICATION_WM_GO_BACK_REQUEST`, OP-005), Escape (`ui_cancel`), the mouse's thumb button and, on the Web, the browser's Back (`Router._hook_browser_back` keeps one history entry ahead) all reach `scripts/core/Router.gd::handle_back`. It does nothing while the loading cover is busy. Then an open player link closes (`NameLink.close_open`). Then the scene's own `handle_back` may take the press (close a sheet, refuse to leave a live match). Otherwise the key decides: on `main`, only the OS back quits (`quit_game`, which saves first); on `hub` or `preseason`, `to_main_menu(false)`; on `draft`, the scene's `back_to_menu`; anywhere else, `back`, or the main menu when nothing is below. The on-screen back arrow (`scripts/ui/UiKit.gd::top_bar`) gives the scene's callback first say, then calls `back` directly, so it skips the per-key rules.

```mermaid
flowchart TD
  Boot["Main.tscn (run/main_scene)"] --> Menu["main"]
  Menu -->|"Continue / start"| Hub["hub"]
  Hub --> G1{"season loaded?"}
  G1 -->|"no"| Menu
  G1 -->|"yes"| G2{"interview due?"}
  G2 -->|"yes"| Interview["interview"]
  G2 -->|"no"| G3{"players to cut?"}
  G3 -->|"yes"| Cut["merger_cut"]
  G3 -->|"no"| G4{"pre-season running, no wrap?"}
  G4 -->|"yes"| Pre["preseason"]
  G4 -->|"no"| HubShown["hub drawn"]
  Back["Back press"] --> B1{"cover busy?"}
  B1 -->|"yes"| Ignore["ignored"]
  B1 -->|"no"| B2{"scene handle_back takes it?"}
  B2 -->|"yes"| Stay["stays on screen"]
  B2 -->|"no"| B3{"current key"}
  B3 -->|"main, OS back"| Quit["quit_game"]
  B3 -->|"hub or preseason"| ToMenu["to_main_menu(false)"]
  B3 -->|"draft"| DraftBack["DraftScene.back_to_menu"]
  B3 -->|"other"| Pop["Router.back"]
```

## 1. Launch and main menu

The `main` screen in its home mode, and everything that leaves it. One scene draws the home, the year step and the setup by `_mode` (`scripts/ui/Main.gd::_render`).

1. The engine opens `Main.tscn`. `scripts/ui/Main.gd::_ready` seeds the stack with `main`, draws the home (`_show_home`) and starts loading the Hub in the background (`Router.warm("hub")`). The patch notes open over it once per new version (`_patch_notes_once`).
2. **Continue** appears when a career is in memory or on disk (`_show_home`). With one in memory it pushes `draft` when a draft is still to finish (a chosen club, and no season yet, a club yet to play, or the first off-season open), else `hub`. With one on disk only, `scripts/ui/Main.gd::_on_continue` loads it under the cover (`GameState.load_career`) and pushes `GameState.resume_screen()`: `hub`, or `draft` when the club has yet to play or the first off-season is open (`scripts/state/GameState.gd::resume_screen`). A failed load stays on the menu and shows why (`_show_load_error`).
3. **Restore last good save** shows when a career is on disk with a backup. Its confirm swaps the two saves and redraws the menu (`_confirm_restore`, `CareerSave.restore_backup`); it changes no screen.
4. **New career** opens the year step or the setup in place (`_on_new_career`): journey 2.
5. **Club Forge** pushes `forge`: journey 3.
6. **Settings** opens `OptionsSheet.open(self, false, true)` over the menu (`_show_settings`). Its Load a backup and Earlier saves rows load a career and push `GameState.resume_screen()` (`scripts/ui/OptionsSheet.gd::_open_saved`). Off the Web it has a Quit game button that calls `get_tree().quit()` directly.
7. **Exit game** (desktop only) calls `Router.quit_game`, which saves a dirty career, then quits.
8. Back on the menu: `scripts/ui/Main.gd::handle_back` closes the stat guide, a confirm, Settings or How to play, or steps the setup back to the year step and the year step back to the home. On the home it returns false, so Android's back quits and Escape does nothing.

```mermaid
flowchart TD
  Boot["Main.tscn"] --> Home["main: home"]
  Home -->|"Continue, career in memory"| Pick{"draft to finish?"}
  Pick -->|"yes"| Draft["draft"]
  Pick -->|"no"| Hub["hub"]
  Home -->|"Continue, career on disk"| Load{"load_career ok?"}
  Load -->|"no"| Home
  Load -->|"yes"| Resume{"resume_screen"}
  Resume -->|"hub"| Hub
  Resume -->|"draft"| Draft
  Home -->|"New career"| Setup["main: year step or setup"]
  Home -->|"Club Forge"| Forge["forge"]
  Home -->|"Settings: load a save"| Resume
  Home -->|"Exit game / OS back"| Quit["quit"]
```

## 2. New career to the first season

From the year step on `main` to the Hub (or the first pre-season) of a new career. Career states are named in [user-model.md](../domain/user-model.md).

### Setup on the main menu
1. `_on_new_career` resets the setup's choices and opens the year step when more than one start ships (`_has_year_step`), else the setup. Picking a start (`_on_pick_year`) opens the setup; the Tasmania (2028) and Canberra (2030) starts set `_pick_future`.
2. **Start** (`_on_start`): a start that plays years without you first opens the warning sheet (`_open_sim_ahead_sheet`); its confirm calls `_on_start` again. With a career in memory or on disk, the confirm sheet comes next (`_confirm_new_career`). Then `_start_new_career`.
3. `scripts/ui/Main.gd::_start_new_career` stores the dials, resets the game for the chosen league (`GameState.reset`), sets `interview_due`, brings in the Club Forge creations (`_bring_forged`) and goes one of three ways:
   - a past season or a start today: `begin_real_lists` or `begin_draft`, then push `draft`;
   - Tasmania: `_play_until_club("TAS")` plays the year without you under the cover, takes the club for you (`choose_sim_ahead_club`) and pushes `draft`;
   - Canberra: `_play_years_without_you` plays 2027 to 2029 under the cover, then pushes `draft` (Choose your club opens at the 2029 National Draft).

### Draft, interview and first season
4. `draft` opens. With no club chosen it shows Choose your club (`_phase` "club"). Picking a club (`_on_club_chosen`) takes it (`choose_sim_ahead_club`, `choose_real_club` or the redraft's `start_for_user`). A club that joins later (Tasmania, Canberra) opens a sheet whose confirm runs `_wait_for_club`: the years play under the cover, then `draft` is pushed again.
5. A new coach meets the press before his first pick: `interview_before_draft()` makes the draft replace itself with `interview`. The interview cannot be skipped (`scripts/ui/InterviewScene.gd::handle_back` returns true). Its Continue (`_leave`) replaces it with `draft` while a draft is to come, else `hub` (`main` with no season).
6. Back on the draft, the board or the first off-season shows. A past season or today's real lists have no National Draft: once the club and the interview are done, `_season_without_draft` calls `GameState.finish_intake_draft()` and replaces the draft with `hub`. When the first off-season is open (`first_offseason == 1`), the draft shows it instead (`_show_first_offseason`): **Trades & Contracts** pushes `offseason`, and **Start** closes it under the cover (`_end_first_offseason`, `_close_first_offseason`), then either starts the season or shows the board.
7. **Start season** on an opening draft's board, any draft but an intake draft (`scripts/ui/DraftScene.gd::_on_finish`) needs a finished, valid draft. It calls `GameState.start_season`, `open_preseason`, `autosave`, then pushes `hub`, or `staff` over `hub` when a created club still has its first staff to hire (`GameState.first_staff_open`). The hub then sends a running pre-season on to `preseason` (journey 6).
8. Back on Choose your club goes to the setup again: `back_to_menu` sets `new_career_setup_requested` and replaces the draft with `main`, which opens in setup mode. Back once a club is chosen goes to the main menu, where Continue resumes the draft.

```mermaid
flowchart TD
  Year["main: year step"] -->|"pick a start"| Setup["main: setup"]
  Setup -->|"Start"| Warn{"plays years without you?"}
  Warn -->|"yes, confirmed"| Replace{"career exists?"}
  Warn -->|"no"| Replace
  Replace -->|"yes, confirmed"| Begin["_start_new_career"]
  Replace -->|"no"| Begin
  Begin -->|"past or today"| Draft["draft"]
  Begin -->|"Tasmania / Canberra, years simmed"| Draft
  Draft --> Iv{"interview_before_draft?"}
  Iv -->|"yes, replace"| Interview["interview"]
  Interview -->|"Continue, replace"| Draft
  Iv -->|"no"| NoDraft{"season without a draft?"}
  NoDraft -->|"yes, replace"| Hub["hub"]
  NoDraft -->|"no"| Board["draft: club choice, first off-season or board"]
  Board -->|"Trades and Contracts"| Off["offseason"]
  Board -->|"Start season"| Staff{"first staff to hire?"}
  Staff -->|"yes"| StaffS["staff over hub"]
  Staff -->|"no"| Hub
  Board -->|"Back from club choice"| Setup
```

## 3. Club Forge

1. **Club Forge** on the home pushes `forge` (`scripts/ui/Main.gd::_show_home`): stack `main, forge`.
2. The page offers the player form and the club form (`scripts/ui/ClubForgeScene.gd::_build`). Saving stores them in settings, outside any career; they enter a career from New career (`scripts/ui/Main.gd::_bring_forged`).
3. Back, from the top-bar arrow or the device: `scripts/ui/ClubForgeScene.gd::handle_back` closes an open form first. On the home cards it returns false, and the arrow's `Router.back` or the device's Back (key `forge`, so `back`) returns to `main`.

```mermaid
flowchart TD
  Menu["main"] -->|"Club Forge"| Forge["forge: home cards"]
  Forge -->|"open a form"| Form["forge: player or club form"]
  Form -->|"Back"| Forge
  Forge -->|"Back"| Menu
```

## 4. The coaching week on the Hub

The Hub (`hub`) is the base of a season. Every screen in this journey is pushed over it and steps back to it.

1. `scripts/ui/HubScene.gd::_ready` runs the guards in the routing model, then builds the page. A season wrap waiting opens over it (journey 7); otherwise the weekly-loop intro on a first visit, else the week's asks in order (`_show_week_ask`): the post-season intro, a new event card, a top-up sheet, the carnival, a mid-season pick, the rookie list, a backing talk, the press conference, the training report. A sacked coach gets none of them.
2. The footer pushes `training`, `list` and `coaching` (`_footer`, `_coaching_button`). The week's row pushes `selection` (Team or Pick the side) and holds the play and sim buttons (`_week_actions`). The ladder's full table pushes `stats`, the standing card and the season wrap push `almanac`, the staff notice pushes `staff` (`_staff_notice`), and a training report's player pushes `training` at that player (`_go_retrain`).
3. Each job on the week's list (`_week_job_row`) pushes its route (`list`, `selection`, `staff`, `training`). A job whose route is the current screen (`hub`, for an answer given on the Hub) replaces the Hub with itself, so the page reloads without stacking twice. The fitness plan job opens `SeasonPlanSheet` over the Hub instead.
4. From those screens: `list` pushes `training` and `scouting` (`scripts/ui/ListScene.gd::_build`, `_scouting_link`); `coaching` pushes `list` and `staff` (`scripts/ui/CoachingScene.gd::_list_and_cap`, `_staff_button`, `_staff_row`). Each has the top-bar arrow, which steps back.
5. **The press conference.** When one is pending and the Hub is the running scene, `_show_media_conference` pushes `press` on the next frame; otherwise it embeds `PressScene` over the Hub. Back before answering skips it (`GameState.skip_media_conference`). Leaving steps back to the Hub, or replaces with `hub` when nothing is below (`scripts/ui/PressScene.gd::_leave`).
6. **Sim the week** plays the round on the Hub and rebuilds it; no screen changes.
7. Settings on the Hub opens `OptionsSheet` (journey 9). Back on the Hub with nothing open goes to the main menu with the career kept in memory (`Router.handle_back`, key `hub`).

```mermaid
flowchart TD
  Hub["hub"] -->|"Training"| Training["training"]
  Hub -->|"My list"| List["list"]
  Hub -->|"Coaching"| Coaching["coaching"]
  Hub -->|"Team / Pick the side"| Selection["selection"]
  Hub -->|"full ladder"| Stats["stats"]
  Hub -->|"Club Almanac"| Almanac["almanac"]
  Hub -->|"Appoint a replacement"| Staff["staff"]
  Hub -->|"press conference due"| Press["press"]
  List -->|"Training"| Training
  List -->|"Scouting list"| Scouting["scouting"]
  Coaching -->|"list"| List
  Coaching -->|"staff"| Staff
  Training -->|"Back"| Hub
  Selection -->|"Back"| Hub
  Press -->|"answer or skip"| Hub
  Hub -->|"Back"| Menu["main (to_main_menu false)"]
```

## 5. Match day

From the Hub's play button to full time and back. A practice match in the pre-season uses the same `match` screen (journey 6).

1. **Play** (`scripts/ui/HubScene.gd::_on_play_pressed`) pushes `preview`. When a kickoff is already under way, there is no match, or the coach set match day to Skip, it starts the match straight from the Hub instead (`_on_play_match`), and sims the round when nothing can be played live.
2. `preview` shows the week's facts. **Continue** (`scripts/ui/MatchPreviewScene.gd::_on_continue`) calls `MatchKickoff.start(get_tree(), true)`; when it returns false (nothing to play after all) the preview replaces itself with `hub`. Back, or the arrow, steps back to the Hub with nothing started; Back waits while a kickoff is busy (`handle_back`).
3. `scripts/ui/MatchKickoff.gd::start` sets up the match (`GameState.prepare_interactive_match`). With vignettes off, Skip chosen, or the 3D picture on, it runs under the cover ("Heading to the ground..."); otherwise the pre-match scene plays over the screen first. Then `_go` replaces the preview with `match` (from the preview) or pushes `match` (from the Hub). Either way the stack reads `..., hub, match`.
4. On `match`, a live match cannot be left: Back closes sheets in turn, then says "Finish the match first" until full time (`scripts/ui/MatchScene.gd::handle_back`). **Change the side** in the coach box stores the calls, sets `GameState.side_from_match` and pushes `selection` (`_show_coach_box`). There **Back to match day** steps back (`scripts/ui/SelectionScene.gd::_build`), and `match` rebuilds the pending side (`GameState.rebuild_pending_side`).
5. At full time (`_show_fulltime`), **Continue** steps back, to the Hub. **Training** (your own match, live or reviewed) replaces the match with `training`, whose Back is the Hub.
6. **Review your last match** on the Hub (`scripts/ui/HubScene.gd::_review_match`) sets `review_requested` and pushes `match`, which opens at full time. A match that is not live has a **Back to hub** button that steps back (`_controls`).

```mermaid
flowchart TD
  Hub["hub"] -->|"Play"| Way{"Skip, busy or no match?"}
  Way -->|"no"| Preview["preview"]
  Way -->|"yes"| Kick["MatchKickoff.start"]
  Preview -->|"Continue"| Kick
  Preview -->|"Back"| Hub
  Kick -->|"no live match"| Sim["round simmed, hub"]
  Kick -->|"set up, replace or push"| Match["match (live)"]
  Match -->|"Change the side"| Sel["selection"]
  Sel -->|"Back to match day"| Match
  Match -->|"full time: Continue"| Hub
  Match -->|"full time: Training, replace"| Training["training"]
  Training -->|"Back"| Hub
  Hub -->|"review last match"| Review["match (review)"]
  Review -->|"Continue / Back to hub"| Hub
```

## 6. Pre-season

1. The Hub replaces itself with `preseason` while one is running (`scripts/ui/HubScene.gd::_ready`), or when the season wrap's button starts it (`_begin_from_wrap`). From a Hub opened by Continue the stack then reads `main, preseason`.
2. The page pushes `list` and `training` from its foot (`scripts/ui/PreSeasonScene.gd::_actions`), and `selection` and `coaching` from the practice match card (`_practice_setup`). Each steps back to `preseason`.
3. **Coach the practice match** (`_on_coach_practice`) prepares it (`GameState.prepare_practice_match`) and pushes `match`; full time's Continue steps back to `preseason`. Simming it (`_on_sim_practice`) rebuilds the page.
4. The main button moves the pre-season on (`_on_go`, `GameState.preseason_advance`). **Sim to Round 1** asks first when Settings says so, then plays out the rest under the cover (`_on_sim`). Both end in `_after`: done, it replaces itself with `hub`; not done, it rebuilds.
5. Back with no sheet open goes to the main menu with the career kept (`Router.handle_back`, key `preseason`). Settings opens `OptionsSheet` (journey 9).

```mermaid
flowchart TD
  Hub["hub"] -->|"pre-season running, replace"| Pre["preseason"]
  Pre -->|"My list / Training"| Sub["list / training"]
  Sub -->|"Back"| Pre
  Pre -->|"Selection / Game plan"| Prep["selection / coaching"]
  Prep -->|"Back"| Pre
  Pre -->|"coach the practice match"| Match["match"]
  Match -->|"full time: Continue"| Pre
  Pre -->|"next step or Sim to Round 1"| Done{"pre-season done?"}
  Done -->|"no"| Pre
  Done -->|"yes, replace"| Hub2["hub"]
  Pre -->|"Back"| Menu["main"]
```

## 7. Season end and the off-season

From the last match to the next season's Hub. The order is the real AFL year's: review, National Draft, off-season, pre-season.

1. With the season over, the Hub's footer pushes `season_review`, and the week's row offers **Trades & Contracts** (pushes `offseason`) and the **National Draft** (`_week_actions`). A rival board's open letter holds both until it is answered. Season review's own **National Draft** button does the same as the Hub's (`scripts/ui/SeasonReviewScene.gd::_on_intake_draft`), or replaces itself with `hub` when the coach is sacked or a letter is open. Its **Main Menu** calls `to_main_menu()`, which saves and clears the career from memory.
2. Both draft buttons open `DraftSpotsSheet` first when a pick has no senior list spot (`DraftSpotsSheet.needed`). Its Delist, Trade or Trades & Contracts buttons push `offseason` (setting `route_tab`); its Start runs the draft.
3. `_start_intake_draft` (Hub or Season review) rolls the season over under the cover: when `GameState.begin_intake_draft()` opens a draft it pushes `draft`; with no draft, `start_next_season()` rebuilds the Hub (from the Hub) or replaces Season review with `hub`.
4. **Finish draft** in an intake draft (`scripts/ui/DraftScene.gd::_on_finish`): when `GameState.finish_intake_draft()` succeeds, the draft is replaced with `hub`, or popped and `staff` opened over `hub` when the first staff are to be hired. Back on an intake draft goes to the main menu (`back_to_menu`), where Continue resumes it.
5. The new season's Hub opens the season wrap (`_show_season_wrap`): who came and went and the board's goal, with a link to the Almanac. Its button (`_begin_from_wrap`) starts the season or replaces the Hub with `preseason` (journey 6).
6. **The list cut.** When the list is over the season's spots (the Fitzroy merger, or a Legacy season with fewer spots), the Hub replaces itself with `merger_cut` before anything else. **Confirm** delists, saves and replaces with `hub` (`scripts/ui/MergerCutScene.gd::_confirm`); Back goes to the main menu with the career kept (`handle_back`).

```mermaid
flowchart TD
  Hub["hub, season over"] -->|"Season review"| Review["season_review"]
  Hub -->|"Trades and Contracts"| Off["offseason"]
  Hub -->|"National Draft"| Spots{"pick without a list spot?"}
  Review -->|"National Draft"| Gate{"sacked or letter open?"}
  Gate -->|"yes, replace"| Hub
  Gate -->|"no"| Spots
  Review -->|"Main Menu"| Menu["main"]
  Spots -->|"yes: sheet, Delist or Trade"| Off
  Spots -->|"no, or sheet Start"| Roll{"begin_intake_draft?"}
  Roll -->|"draft opens"| Draft["draft (intake)"]
  Roll -->|"no draft"| NewHub["hub, new season"]
  Draft -->|"Finish draft"| Staff{"first staff to hire?"}
  Staff -->|"yes"| StaffS["staff over hub"]
  Staff -->|"no, replace"| NewHub
  NewHub --> Cut{"players to cut?"}
  Cut -->|"yes, replace"| Merger["merger_cut"]
  Merger -->|"Confirm, replace"| NewHub
  Cut -->|"no"| Wrap["season wrap on hub"]
  Wrap -->|"Start the pre-season, replace"| Pre["preseason"]
  Wrap -->|"Start the season"| NewHub
```

## 8. Sacked, retired or moving clubs

When the board sacks the coach, the Hub shows only the sacked card (`scripts/ui/HubScene.gd::_sacked_card`); the week's asks stop. The states are in [user-model.md](../domain/user-model.md).

1. The card lists any clubs with a job open (`ClubMoves.offers`). Taking one runs `_move_clubs` under the cover: when the move goes through and the new club has yet to play (a new club's first National Draft), it pushes `draft`; otherwise it rebuilds the Hub at the new club.
2. **Season review** pushes `season_review`, whose first button reads Back and replaces itself with `hub` (`_on_intake_draft`).
3. **Main menu** calls `to_main_menu()`. With no job left, that is the end of the career.

```mermaid
flowchart TD
  Hub["hub: sacked card"] -->|"take a job"| Move{"new club yet to play?"}
  Move -->|"yes"| Draft["draft"]
  Move -->|"no"| Hub2["hub at the new club"]
  Hub -->|"Season review"| Review["season_review"]
  Review -->|"Back, replace"| Hub
  Hub -->|"Main menu"| Menu["main"]
```

## 9. Leaving a career from inside it

`OptionsSheet.open(self, true)` opens Settings over the Hub (`scripts/ui/HubScene.gd`) or the pre-season (`scripts/ui/PreSeasonScene.gd`). Its rows that leave the screen:

1. **Main menu**: `to_main_menu()`, which saves the career, clears it from memory and empties the stack.
2. **New career**: `Router.to_new_career_setup()` saves, resets memory to the same league, sets `new_career_setup_requested` and opens `main` in setup mode. The save on disk stays until the new career's confirm (journey 2).
3. **Delete career**, after its own confirm: deletes the save, resets and calls `to_main_menu(false)`.
4. **Load a backup** and **Earlier saves**: load the chosen career and push `GameState.resume_screen()` (`scripts/ui/OptionsSheet.gd::_open_saved`). From the Hub this pushes a second `hub` (F-055).
5. **Text size**: when the size changes, the sheet closes and the current scene reloads (`get_tree().reload_current_scene()`), outside the Router. The stack, the music and the career in memory stay as they are; the reloaded scene runs its `_ready` guards again.

```mermaid
flowchart TD
  Screen["hub or preseason"] -->|"Settings"| Sheet["OptionsSheet"]
  Sheet -->|"Main menu"| Menu["main (career saved, cleared)"]
  Sheet -->|"New career"| Setup["main: setup"]
  Sheet -->|"Delete career, confirmed"| Menu
  Sheet -->|"Load a backup / Earlier saves"| Resume{"resume_screen"}
  Resume -->|"hub"| Hub["hub (pushed)"]
  Resume -->|"draft"| Draft["draft"]
  Sheet -->|"Text size changed"| Reload["same scene reloaded"]
```

## Gotchas for implementers

- **The screen guards are the real navigation rules.** The Hub sends you to the interview, the list cut or the pre-season in its `_ready`, so `Router.go("hub")` does not mean the Hub is what shows. Test the state, not the call.
- **Back has three routes with different rules.** Android's back, Escape and the browser's Back go through `Router.handle_back` and its per-key match. The top-bar arrow calls `Router.back` after the scene's callback, and buttons such as full time's Continue call `Router.back` directly. On `draft` the device Back goes to the main menu, while a `Router.back` would step down the stack.
- **`back` pushes again.** `Router.back` pops two keys and pushes the one below, so the screen below is loaded fresh and runs its guards again.
- **`replace` only removes copies directly below.** A `hub` further down the stack stays, so some paths leave two (F-055). Nothing visible depends on it today, because Back on the Hub always clears to the main menu.
- **`to_main_menu()` and `to_main_menu(false)` differ.** The first saves and clears the career from memory, so the menu's Continue loads from disk. The second keeps it, so Continue reopens it at once (`scripts/ui/Main.gd::_show_home`, the `ResumeCareer` button).
- **A live match cannot be left** until full time, and a kickoff in progress (`MatchKickoff.busy`) swallows Back on the Hub and the preview.
- **The interview has no way back.** Its `handle_back` always returns true; only Continue leaves.
- **One deferred push.** The press conference opens with `Router.go.call_deferred("press")`, one frame after the Hub is built.
- **`AlmanacScene._ready`'s guard always goes to `main`.** It sits inside `if GameState.season == null`, so its `"hub" if GameState.season != null` branch never runs.
- **No deep links.** Every journey starts at `Main.tscn`; nothing outside the game can open a screen.

## Accuracy audit

2026-12-03, against `2580b3da5` (tree clean before this doc). Human-voice pass by hand (no `writing-with-agents:human-voice` command here).

- Routing layer: read `scripts/core/Router.gd` in full (`SCENES`, `LINES`, `go`, `_covered_swap`, `_swap`, `go_over`, `replace`, `back`, `handle_back`, `quit_game`, `to_main_menu`, `to_new_career_setup`, `_hook_browser_back`, `_notification`, `_input`, `_unhandled_input`) and `project.godot` (`run/main_scene`, `run/main_scene.perf_probe`, `config/quit_on_go_back`). Searched `scripts/` for `change_scene` and `reload_current_scene` outside the Router: only `scripts/ui/OptionsSheet.gd::open` (text size). Searched for launch arguments, intents and URL schemes: none for screens.
- Transitions: listed every `Router.go`, `replace`, `go_over`, `back`, `to_main_menu` and `to_new_career_setup` call in `scripts/` with its enclosing function (24 files) and re-read each one cited above, including the button or event that triggers it. Every one of the 20 keys is reached by at least one call; no orphaned screen.
- Guards: re-read each scene's `_ready` guard and each `handle_back` (20 scenes have one). The table in the routing model lists every `_ready` redirect found.
- Push or replace: checked per step against the call (for example `MatchKickoff._go` replaces from the preview and pushes from the Hub; `PreSeasonScene._after` and `MergerCutScene._confirm` replace).
- Leads checked. Kept: a second `hub` left on the stack (F-055, Low), traced through `Router.replace`, `DraftScene._on_finish`, `SeasonReviewScene._start_intake_draft` and `OptionsSheet._open_saved`. Dropped: the text-size reload outside the Router. The career lives in the `GameState` autoload, which a scene reload does not free; the stack's current key and the music context name the same screen; the next screen change saves through `autosave_if_dirty`, and so do the app pausing, losing focus or closing (`scripts/state/GameState.gd::_notification`). Nothing is lost that a normal stay on the screen would keep.
- Diagrams: each Mermaid block uses quoted labels and only `flowchart TD` syntax; node ids are plain words.
- Findings raised: F-055.
