---
command: intake:document-data-model
verified: 61ba8d3e4
sources:
  - scripts/state/CareerSave.gd
  - scripts/state/GameState.gd
  - scripts/state/PremadeHistory.gd
  - scripts/state/RookieList.gd
  - scripts/core/GameDB.gd
  - scripts/core/Datasets.gd
  - scripts/core/WebStorage.gd
  - scripts/sim/Season.gd
  - scripts/sim/Draft.gd
  - scripts/sim/Coaches.gd
  - scripts/sim/ClubForge.gd
  - scripts/sim/Contracts.gd
  - scripts/sim/Career.gd
related:
  - security/security.md
  - architecture/file-tree.md
  - architecture/external-integrations.md
  - architecture/api-reference.md
  - domain/user-model.md
  - domain/features.md
  - domain/glossary.md
  - security/authorization.md
  - operations/configuration.md
  - system-description.md
---
# Data Model

The game has no database. A career lives in memory as GDScript dictionaries and arrays held by the `GameState` autoload, and is written to one binary file with Godot's Variant serializer. Device preferences go in a separate ConfigFile, and the real-league data ships read-only under `data/`. This doc maps those shapes, what writes them and how they refer to each other.

**Sources of truth:** `scripts/state/CareerSave.gd` (file format, player table, versions), `scripts/state/GameState.gd::_save_state` and `scripts/state/GameState.gd::_restore_career` (every saved key and its load default), `scripts/core/GameDB.gd` and `scripts/core/Datasets.gd` (the shipped data), and the `##` comments on each `var`. Trust them over this doc.

There are no accounts, roles or tenants: one person plays one career on one device. So no field carries the `owner` or `privilege` flag. `my_club` picks the club you manage and grants nothing. The difficulty dials (`board_patience`, `rival_recruiting`) tune the game for every club alike. The `money` flag below marks in-game money and counts. The only person who could change them is the player, by editing their own save or settings file, and that reaches no one else. Who may call what is the [authorization doc](../security/authorization.md)'s subject.

## Stores

| Store | Path | Format | Written by | Read by |
|---|---|---|---|---|
| Career save | `user://career.save` (`CareerSave.DEFAULT_PATH`) | Variant bytes: an envelope holding the ZSTD-packed blob | `scripts/state/CareerSave.gd::write` through `_write_blob` | `scripts/state/CareerSave.gd::read`, `read_meta`, `exists` |
| Safe-swap files | `<path>.tmp`, `<path>.bak` (`TEMP_SUFFIX`, `BACKUP_SUFFIX`) | as the save | `scripts/state/CareerSave.gd::_write_blob` | `scripts/state/CareerSave.gd::_read_blob` (temp first, then the file, then the backup) |
| Earlier saves | `<path>.old1` to `<path>.old5` (`HISTORY_SUFFIX`, `HISTORY_MAX`) | as the save | `scripts/state/CareerSave.gd::_keep_history` | Restore, through `scripts/state/GameState.gd::saved_career_history` |
| Earlier-saves index | `<path>.old.json` (`INDEX_SUFFIX`) | JSON of save headers | `scripts/state/CareerSave.gd::_save_index` | `scripts/state/CareerSave.gd::_index`, rebuilt by decoding when lost |
| Backup file | `*.ardsave` (`CareerSave.EXPORT_EXT`), on the device or a browser download | the save file's bytes | `scripts/state/CareerSave.gd::export_bytes`, `scripts/ui/SaveFiles.gd::save_to_device` | `scripts/state/CareerSave.gd::import_bytes` |
| Settings | `user://settings.cfg` (`GameState.settings_path`) | ConfigFile, one section `"ui"` | `scripts/state/GameState.gd::set_setting` | `scripts/state/GameState.gd::get_setting`, `scripts/state/GameState.gd::_ready` |
| Pre-made histories | `res://data/histories/` (`PremadeHistory.DIR`) | a Variant header, then the packed blob | `scripts/state/GameState.gd::write_history` through `scripts/state/CareerSave.gd::write_packed` (generator tool only) | `scripts/state/CareerSave.gd::read_packed`, `scripts/state/GameState.gd::begin_from_history` |
| Shipped data | `res://data/*.csv`, `*.json` and subfolders | CSV and JSON, read-only | the data builders under `tools/` | `GameDB`, `Datasets` and the scripts in the table under "Datasets" |

`user://grounds/` holds downloaded ground models. It is an asset cache, not data; see `scripts/ui/match/GroundPacks.gd` and the integrations doc.

## Entity relationship diagram

```mermaid
erDiagram
  SAVE_ENVELOPE ||--|| SAVE_BLOB : "packs"
  SAVE_BLOB ||--|| SAVE_META : "meta"
  SAVE_BLOB ||--|| CAREER : "state"
  SAVE_BLOB ||--o{ PLAYER : "players table (sid)"
  CAREER ||--o| SEASON : "season"
  CAREER ||--o| DRAFT : "draft"
  CAREER }o--|| CLUB : "my_club"
  CAREER ||--o| CUSTOM_CLUB : "custom_club"
  CAREER ||--o{ COACH : "coaches (cid)"
  CAREER ||--o{ PLAYER : "league_lists, my_list, draftee_pool, free_agents"
  CAREER ||--o{ PICK_OWNERSHIP : "pick_owner"
  SEASON ||--o{ PLAYER : "lists (club -> players)"
  SEASON ||--|{ LADDER_ROW : "ladder"
  SEASON ||--o{ MATCH_RESULT : "results, finals.weeks"
  DRAFT ||--o{ PLAYER : "pool, club_lists"
  DRAFT ||--o{ PICK_ENTRY : "pick_history"
  PICK_ENTRY }o--|| PLAYER : "player_id"
  PLAYER }o--o| CLUB : "club"
  COACH }o--o| CLUB : "club, job"
  COACH }o--o| PLAYER : "former_player_id"
  MATCH_RESULT }o--|| CLUB : "home, away"
  LADDER_ROW }o--|| CLUB : "code"
  PICK_OWNERSHIP }o--|| CLUB : "owner"
  SETTINGS ||--o| FORGE_SPECS : "forge_player, forge_club"

  SAVE_ENVELOPE { int version  Dictionary meta  int size  PackedByteArray packed }
  SAVE_BLOB { int version  Dictionary meta  Dictionary players  Dictionary state }
  PLAYER { String id PK  String club FK  Dictionary attr  String role  int salary  int contract_years }
  CLUB { String code PK  String name  int enter }
  CAREER { int season_year  String my_club FK  String dataset  int career_seed }
  SEASON { int year  int round_index  int seed }
  DRAFT { int pick_index  String user_club FK  bool intake_mode }
  COACH { String cid PK  String club FK  String job  String status }
  LADDER_ROW { String code FK  int pts  float pct }
  MATCH_RESULT { String home FK  String away FK  String winner }
  PICK_ENTRY { int pick  String club FK  String player_id FK }
  PICK_OWNERSHIP { String key PK  String owner FK }
```

The relations are references by value (an id or club code in a string). Nothing checks them, except the player dicts, which are shared objects (see "Relationships and integrity rules").

## View models vs stored shapes

The game keeps one live shape and a slimmer saved copy of some of it. `CareerSave` makes the saved copies while writing.

| Live shape | Saved as | Notes |
|---|---|---|
| Player dict | The same dict without `SKIP_PLAYER_KEYS` (`overall`, `value`, `rates`, `norm`, `role_scores`, `attr_unrecorded`), stored once in the blob's `players` table and referenced as `{"__player_ref": sid}` | OVR and value are worked out from `attr` again after a load (`CareerSave.SKIP_PLAYER_KEYS` comment) |
| Match result (MatchSim output, about 1,100 events) | A slim result with `RESULT_KEYS` only (`scripts/state/CareerSave.gd::slim_results`). Season rounds and finals weeks also keep the box score packed by `scripts/sim/StatBook.gd::pack` | `season_log` keeps scores only, so no match is saved twice (`scripts/state/GameState.gd::_season_to_save`) |
| Your last match | `RESULT_KEYS` plus `REVIEW_KEYS`, with only the `REVIEW_EVENT_KINDS` events (`goal`, `behind`, `quarter`, `final`) (`scripts/state/CareerSave.gd::review_result`) | Lets the full-time review open again after a reload |
| `Season` and `Draft` objects | Their script variables as a plain dict (`scripts/state/CareerSave.gd::object_vars`), put back with `apply_vars` | `Season.rules` is not saved; it is rebuilt from the year (`SeasonRules.for_year`) |
| `GameState.season_stats` | `scripts/sim/StatBook.gd::pack_book`, read with `unpack_book` | |
| Club Forge spec | The spec itself; `scripts/sim/ClubForge.gd::row` turns it into a club row on every load | A saved club loads without being judged again (`ClubForge.row` comment) |

## Entities

### Save envelope, blob and meta header

Written by `scripts/state/CareerSave.gd::write`; the envelope comes from `scripts/state/CareerSave.gd::_packed`.

| Field | Type | Constraint | Flags | Notes |
|---|---|---|---|---|
| envelope `version` | int | `upgrade` accepts `FIRST_LOADABLE` (4) to `VERSION` (4); anything else does not load | state | Read without unpacking (`_version_at`). `problem()` names "newer", "older" or "unreadable" |
| envelope `meta` | Dictionary | none | | A copy of the header, readable without unpacking |
| envelope `size` | int | none | | The unpacked length, passed to `decompress` |
| envelope `packed` | PackedByteArray | must decompress (ZSTD) to a Dictionary, or `unpacked` returns `{}` | | A save from before packing is the bare blob and still opens (`unpacked`) |
| blob `players` | Dictionary int -> player body | none | | The player table (see Player) |
| blob `state` | Dictionary | must be present, or `_blob_at` returns `{}` | | The career root (see Career) |
| meta `club`, `club_name`, `year`, `stage`, `saved_at` | String, String, int, String, String | none | | `scripts/state/GameState.gd::_save_meta`. `stage` is "Draft", a round name, "Finals", "National draft" or "Season complete" |

Loading decodes with `get_var` and `bytes_to_var` with objects not allowed (the Godot default), so a save holds plain data only. Old club codes are renamed on load (`CareerSave.RENAMED_CLUBS`, `SKN` to `STK`, through `migrate_club_codes`).

### Career (the `state` root)

The career root is the dict `scripts/state/GameState.gd::_save_state` builds: 148 top-level keys. `scripts/state/GameState.gd::_restore_career` reads each key back with a default, so a save without a key loads with that key's default. It checks only that the dataset ships (`Datasets.ready`) and the container type of some keys (`is Dictionary`, `is Array`). It checks no ranges or enums.

Core keys in full:

| Field | Type | Constraint | Flags | Notes |
|---|---|---|---|---|
| `season_year` | int | default 2026 on load | state | The season in play. Its setter moves `EraRules.list_ahead` |
| `my_club` | String (club code) | none on load | | Your club. Setting it reshades the screens (`UiKit.shade_ground`) |
| `dataset` | String | must be a row of `Datasets._TABLE`, or the load fails | | Which real league the career started from; GameDB reloads it first |
| `start_mode` | String | "redraft" or "real" by comment; not checked | state | How the career began |
| `season` | Dictionary or null | see Season | | `scripts/state/GameState.gd::_season_to_save` |
| `draft` | Dictionary or null | see Draft | | Written only while the draft is not spent (`keep_draft` in `_save_state`) |
| `league_lists`, `league_links` | Dictionary code -> Array of players; Array of codes | none | | Lists the season already holds are written as links, not copies (`_unlinked_lists`, `_linked_codes`) |
| `my_list`, `my_list_link` | Array of players; String | none | | `[]` plus a link when your list is the season's list for your club (`_linked_code`, `_season_list`) |
| `draftee_pool` | Array of players | none | | Every prospect not yet drafted |
| `free_agents` | Array of players | none | | Players no club kept this off-season |
| `offseason_year` | int | 0 for none | state | Setting it moves the money year (`_sync_money_year`) |
| `fa_closed_year` | int | none | state | The season whose free agency has closed |
| `first_offseason` | int | 0 not yet, 1 open, 2 over (comment); default 2 | state | A real-lists career's off-season before the opening draft |
| `opening_draft` | bool | none | state | The opening National Draft is under way, with no season yet |
| `interview_due` | bool | written only when true | state | The new coach's interview is still to come |
| `salary_cap` | int (dollars a year) | none on load; two old-save fixes in `_restore_career` | money | Set from `scripts/sim/Contracts.gd::salary_cap_for_year` at career start and rollover |
| `dead_cap` | Dictionary code -> `{year, amount}` | none | money | Released contracts still counting against a club's cap (ListCosts) |
| `cap_book` | Dictionary code -> `{year, bank, fine, over}` (dollars; `bank` is season -> room) | `{}`: nothing banked, no penalty | money | Each club's unspent cap room by the season it came from (good for four), breach penalty and chosen overspend for `year` (`CapRules`). A loaded deal is on the player: `wages`, one a season from the one `salary` is for |
| `afl_help` | Dictionary `{year, bad, given}` (`bad` is code -> seasons running, `given` code -> season) | `{}`: the count starts again from the season being played | state | Each club's run of seasons under five wins up to `year`, and the season the AFL last helped it after (`AflHelp`) |
| `board_pitch` | Dictionary `{boards, asked}` (`boards` is rival -> `{conf, losing, warned, poor, coach}`, `asked` club -> `{year, yes, chance, least}`) | `{}`: every rival board starts at 80, nobody has asked | state | How far each rival's board backs its senior coach, and each club's last pitch for football money (`BoardPitch`) |
| `club_money` | Dictionary code -> `{revenue, was, finish, over}` (2027 dollars; `over` the years it was taxed), plus `settled`, `locked`, `kept` (years) | `{}`: every club opens on its real revenue | money | Each club's revenue and where it came from, and the years it passed the soft cap (`ClubMoney`). A coach's wage is on him: `wage`, what he asked when he signed plus anything over it |
| `department_budget`, `department_budget_year` | Dictionary; int | defaults from `ClubBudget.defaults()`, then `_ensure_department_budget` | money | A yearly allocation, not cash carried over (comment) |
| `rival_budgets` | Dictionary code -> `{recruiting, development, high_performance}` levels | `{}`: Standard at every rival until the next off-season or new season | money | Every club's own department split (`ClubBudget.ai_allocation`), set at career start and each off-season |
| `compensation` | Array of `{club, player, name, to, salary, years, value, after}` | none | money | Free-agency compensation picks for the next National Draft |
| `pick_owner` | Dictionary `"year:round:origin club"` -> club code | none | money | Traded picks; a pick not listed belongs to its own club |
| `pick_got` | Dictionary, same keys | none | | What was given for each traded pick |
| `untouchable` | Dictionary player id -> true | none | | Rivals stop asking for these players |
| `xp_grant_key` | String `"round|label|home|away"` | match XP is granted once per key (`scripts/state/GameState.gd::_grant_match_xp`) | money | The guard that stops a reload granting a match's XP twice |
| `career_seed` | int | none | | Rolls each generated class's tier (`Prospects.class_tier`); a new one on `begin_from_history` |
| `custom_prospect_id` | String (player id) | none | | The Club Forge prospect, one per career |
| `custom_club` | Dictionary (Club Forge spec) | none on load | | Registered with GameDB on every load |
| `challenge` | Dictionary `{kind, ...}` or `{}` | none | state | `kind` is "youth", "rebuild" or "goal" (comment) |
| `board_patience`, `rival_recruiting` | String | normalised on load (`DifficultyDials.normalize`) | | The career's difficulty dials |
| `board` | Dictionary | none | state | Confidence, goal, warnings, the sacking and its history |
| `coaches` | Dictionary cid -> coach record | none | | See Coach |
| `season_stats` | Dictionary (packed book) | none | | See "View models vs stored shapes" |
| `career_version` | int (`CAREER_VERSION`, 2) | none | | Marks saves whose players carry `p["career"]` |
| `class_ages` | int (always 2) | below 2 puts draft prospects' ages right once on load (`DraftAges.mend`) | | |
| `names_real` | int (always 1) | below 1 runs `RealNamesSwap` once on load | | |
| `sim_ahead`, `sim_ahead_to` | bool, int | not in `_save_state`; only a pre-made history has them (`write_history`) | state | A history stops where Choose your club opens |

The other 111 keys, grouped by the script that owns their meaning (key names are as written in `_save_state`; "only when set" means the key is left out while empty or default):

| Area | Owner (`##` comment on each `var`) | Keys | Count |
|---|---|---|---|
| Round just played | `GameState.gd` | `last_phase`, `last_label`, `last_match`, `last_pos_before`, `season_log`, `last_injuries`, `last_mro`, `last_medical`, `medical_retired`, `last_side`, `losing_streak` | 11 |
| Drafts and intake | `GameState.gd`, `MidseasonDraft.gd`, `RookieList.gd` | `midseason`, `drafted_draftees`, `intake_assignments`, `intake_summary`, `db_draftees`, `db_late_draftees`, `db_alias_next`, `class_tiers`, `draft_meeting_year`, `real_after_draft`, `rookie_draft` (only when set) | 11 |
| Training and form | `GameState.gd`, `TrainingReport.gd`, `ReservesForm.gd` | `last_training_report`, `default_train_plan`, `club_plan`, `form_log`, `reserves_log`, `role_trial`, `trial_result`, `pos_ratings`, `pos_ovrs`, `conditioning`, `preseason`, `training_block`, `training_report` (F-045), `preseason_run_debt` (only when set), `user_dual_ruck` | 15 |
| The TV show about a club | `Documentary.gd` | `documentary` | 1 |
| Stats, awards and records | `GameState.gd`, `Awards.gd`, `AwardsCount.gd`, `Almanac.gd`, `DraftClasses.gd`; see [Stats and awards](../systems/STATS_AND_AWARDS.md) | `season_tally`, `season_stats_from`, `season_team`, `season_awards`, `rising_star_noms`, `coach_of_year`, `award_counts`, `honour_roll`, `almanac`, `honour_board`, `honour_boards`, `draft_classes`, `records`, `rivalry_history`, `finals_counted_since`, `achievements`, `career_facts`, `milestone_log`, `last_finish`, `departed_names`, `club_records` (only when set), `match_stories` (only when set), `match_story_digest` (only when set) | 23 |
| Off-season, trades and staff | `GameState.gd`, `Contracts.gd`, `CoachMarket.gd` | `offseason_staff`, `season_wrap`, `offseason_log`, `trade_offers`, `trade_declined`, `trade_table`, `trade_requests`, `coach_archive`, `staff_vacancies`, `coach_approaches`, `coach_approach_year`, `club_expect`, `club_goals`, `captaincy`, `scouting_list`, `offseason_cards` | 16 |
| Club life and people | `GameState.gd`, `Opinion.gd`, `Bonds.gd`, `Council.gd`, `Factions.gd`, `StoryEngine.gd`; see [Relationships](../systems/RELATIONSHIPS.md) | `relations`, `coach_word`, `coach_standing`, `club_standing`, `bonds`, `council`, `factions`, `feuds`, `standoffs`, `story`, `media_conference`, `backing_talk`, `media_memory`, `week_events`, `week_checks`, `year_events`, `news`, `sir_doug` (only when set), `coach_arcs` (only when set), `coach_name` (only when set), `coach_arch` (only when set) | 20 |
| Options kept with the career | `GameState.gd` | `tutorials`, `controversies`, `supplements`, `postseason_intro_seen`, `best23`, `shortlist`, `sim_orders` | 7 |
| Historical starts and new clubs | `GameState.gd`, `ExpansionBuild.gd`, `LegacyRollover.gd`; see [Historical starts](../systems/HISTORICAL_STARTS.md) | `merger_cut_due`, `my_first_season`, `expansion` (only when set), `canberra_on` (only when false), `expansion_from` (only when set), `legacy` (only when set) | 6 |
| Club Forge prospect | `OwnProspect.gd` | `custom_prospect_story` (only when set) | 1 |
| Game plans | `GameState.gd` | `plan_known` and `plan_idle` (only when `plan_known` is set), `rival_plans` (only when set) | 3 |

`news` is trimmed to `MAX_NEWS` (120) items by `scripts/state/GameState.gd::add_news`. That is the one size limit the career root enforces on write.

### Player (`<CLUB>_<num>` and others, see "ID conventions")

One dictionary per player, shared by reference across `Season.lists`, `my_list`, `league_lists`, the draft pool, the prospect pool and GameDB's lists. `CareerSave` writes each one once (`scripts/state/CareerSave.gd::_encode`) and hands back one shared dict per player on load (`_decode`). `scripts/state/CareerSave.gd::_is_player` treats a dict as a player when it has `id`, `attr` and `role`. Coach records avoid that set of keys on purpose (`Coaches.gd` header).

The base record comes from `scripts/core/GameDB.gd::_load_players` (real players), `scripts/core/GameDB.gd::_load_draftees`, `scripts/core/GameDB.gd::_load_list_additions`, `scripts/sim/Prospects.gd::generate_class`, `Prospects.gd` (the custom prospect, expansion lists), `scripts/state/LegacyRollover.gd::_new_player` and `InternationalProspects.gd`. Dozens of systems add keys during a career.

ID conventions (string `id`, the primary key):

| Pattern | Who | Where made |
|---|---|---|
| `<CLUB>_<num>`, then `<CLUB>_<num>_<n>` from 2 for a second player on one number | A listed player of the data season | `scripts/core/GameDB.gd::_load_players` (`seen_ids`) |
| `D<year>_<rank>` (two-digit rank) | A draft-class prospect, shipped or generated | `scripts/core/GameDB.gd::_load_draftees`, `scripts/sim/Prospects.gd::generate_class` |
| `L<season>_<club>_<nnn>` | A list addition (listed, no game that season) | `scripts/core/GameDB.gd::_load_list_additions` |
| `C<year>_<career_seed>` | The Club Forge prospect | `Prospects.gd` (custom prospect) |
| `EXP_<code>_<nn>`, `FND_<code>_<salt>_<nn>` | An expansion club's generated list | `Prospects.gd` (expansion list) |
| `R<year>_<nnn>` | A Legacy year's real draft class | `LegacyRollover.gd` |
| `FND_<code>_L<year>_<nnn>` | A Legacy foundation signing | `scripts/state/LegacyRollover.gd::_new_player` |

Uniqueness is enforced only inside one load of `players_enriched` (the suffix loop). The other patterns are unique by construction (year, rank, club and counter), not checked.

Core keys in full (types as the writers set them):

| Field | Type | Constraint | Flags | Notes |
|---|---|---|---|---|
| `id` | String | see ID conventions | | Never changes after creation; history, awards and coaches refer to it |
| `club` | String (club code), `""` for none | none | | The club whose list he is on. Written by GameState (trades, drafts, free agency), ExpansionBuild, LegacyRollover, Prospects |
| `data_club` | String | none | | The club he played the data season for; his career record starts there |
| `num` | int | none | | Guernsey number |
| `first`, `last` | String | none | | Generated players carry `""` (`scripts/core/GameDB.gd::card_surname` comment) |
| `real_name` | String | none | | `first + " " + last` for a real player, `""` for a generated one. Denormalised from `first` and `last` |
| `name`, `generic_name` | String | none | | The fictional alias pool's label; shown only for a generated player (`scripts/core/GameDB.gd::player_display_name`) |
| `dob` | String `YYYY-MM-DD` | the players file must have the column (`_load_players`) | | |
| `age` | float (years) | must be above 0 at load, or no players load (`_load_players`) | | Taken at the first season's start (`scripts/core/GameDB.gd::age_at_start`); aged each rollover. A prospect of a career's own draft classes has his from his birth date: draft night while he waits, 1 March once listed (`scripts/sim/DraftAges.gd`) |
| `height_cm`, `weight_kg` | float | none | | |
| stat keys (`gm`, `ki`, `mk`, ... 24 keys, `Ratings.STATS_ZERO_KEYS`) | float | none | | The data season's numbers; `blank` (Array) lists the ones not recorded |
| `src` | int | none | | The season the numbers come from |
| `attr` | Dictionary of 18 attributes (`Attributes.KEYS`) -> int | 1 to 99 where Growth, Rating and Prospects write them (`clampi(..., 1, 99)`) | | The only thing a rating is; OVR is worked out from it (`Rating.ovr`) |
| `apos` | String | none | | The AFL position from the attributes file |
| `role`, `role2` | String | `role` is RUCK, MID, DEF or FWD from `Rating.line_of` (MID when unknown); `role2` the same or `""` | | His line and second line |
| `potential` | int | clamped to his OVR .. `Potential.MAX_POT` (97) where Potential writes it | | Removed and re-derived on re-projection (`Prospects.gd`) |
| `contract_years` | int | 1 to 4 for a first contract (`scripts/sim/Contracts.gd::assign_initial`), `ROOKIE_YEARS` (2) for a draftee (`draftee_deal`); 0 when his club releases him | state, money | Seasons left, counting the current one (`Contracts.gd` header). Written by Contracts, GameState (re-signing, trades), RookieList, MidseasonDraft, ExpansionBuild, LegacyRollover, Challenge, ClubStories, YearEvents |
| `salary` | int (dollars a year) | When a list is over its cap, `scripts/sim/Contracts.gd::fit_to_cap` cuts every new first contract by the same share, never under the senior minimum | money | Same writers as `contract_years` |
| `manager` | String | Absent until he is one of his club's five best (`scripts/sim/PlayerManagers.gd::ensure`), then his for good | | Which player manager looks after him |
| `list_type` | String | "rookie", "cat_b" or `""` (senior) from the data files | state | How the real club listed him at the start (`scripts/core/GameDB.gd::_apply_list_types`) |
| `rookie_list` | String "A" or "B", key absent for a senior player | not checked | state | Category A or B rookie (`RookieList.gd` header). `scripts/state/LegacyRollover.gd::_new_player` writes `true` instead (F-044) |
| `injury_weeks`, `injury_kind` | int, String | none | state | Set by `Injuries.gd`; counted down by his club's matches |
| `suspension_weeks` | int | none | state | Set and counted down in `GameState.gd` (tribunal) |
| `retiring` | int (year) | none | state | Announced retirement year (`CareerEnd.gd`, GameState, LegacyRollover) |
| `retired` | bool | none | state | Set by `Prospects.gd` (age and retirement) when he leaves the league |
| `morale` | int | 5 to 100 where `ClubLife.gd` writes it (default `MORALE_BASE`, 70) | | |
| `xp`, `xp_games` | float or int, int | `ClubStories.gd` keeps `xp` at 0 or more; no other bound | money | Training points to spend; granted per match (`scripts/state/GameState.gd::_grant_match_xp`), reset by drafts and rollovers |
| `career` | Dictionary `{games, goals, stints, through, lines, unknown}` | `through` stops a season being counted twice (`Career.gd` header) | | His senior career across the dynasty |
| `history` | Array `[[year, overall, games], ...]` | none | | Rated past seasons for the potential model; must not change (`Career.gd` header) |
| `generated` | bool | none | | A generated player, not a real one |

Every other key, grouped by the script that writes it. Found with `grep -rnoE '\bp\["[a-z_0-9]+"\] *=' scripts/core scripts/sim scripts/state`. A key set through another variable name is not counted, so treat each count as a floor:

| Area | Writers | Keys | Count |
|---|---|---|---|
| Load and identity extras | `GameDB.gd`, `Prospects.gd`, `LegacyRollover.gd`, `InternationalProspects.gd` | `debut`, `height_source`, `real_pos`, `speed_src`, `stat_cols`, `stats_year`, `data_src`, `note`, `role_estimated`, `unicorn`, `unranked`, `home_state`, `indigenous`, `user_created`, `look`, `nickname`, `number_pref`, `fav_club`, `foot`, `fine_wine`, `sample`, `projected`, `type`, `state`, `intl`, `intl_first`, `intl_last`, `attr_bias`, `class_ceiling`, `class_shift` | 30 |
| Draft pedigree | `GameDB.gd`, `Prospects.gd`, `Expansion.gd`, `GameState.gd`, `LegacyRollover.gd` | `draft_class`, `draft_rank`, `draft_league`, `draft_state`, `draft_team`, `draft_year`, `draft_pick`, `draft_round`, `drafted_club`, `drafted_pick`, `drafted_type`, `drafted_year`, `tied_club`, `tied_type`, `u18_di`, `u18_gl`, `u18_gm`, `u18_ho`, `u18_if50`, `u18_mk`, `u18_tk` | 21 |
| Real record and Legacy | `GameDB.gd`, `GameState.gd`, `LegacyRollover.gd` | `real_last`, `real_peak`, `real_first`, `real_class`, `real_end`, `real_end_years`, `merged_from`, `fitzroy_left`, `story_left`, `relisted` | 10 |
| Contracts and list moves | `GameState.gd`, `Contracts.gd`, `Challenge.gd`, `ExpansionBuild.gd` | `released_by`, `comp_eligible`, `talks`, `resigned`, `offers`, `market_round`, `market_log`, `fa_kept`, `haggle_points`, `haggle_sting`, `home_offer`, `home_offer_year`, `joined`, `worth_form` | 14 |
| Development | `Growth.gd`, `GameState.gd`, `YearEvents.gd`, `Potential.gd` | `xp_match`, `xp_split`, `train_plan`, `train_focus`, `train_focus_year`, `project`, `project_year`, `learned`, `season_gains`, `season_start_ov`, `breakouts`, `decline_n`, `career_last`, `age_carry`, `top_up`, `rehab`, `tested`, `dev_talk` | 18 |
| Availability | `Injuries.gd`, `Workload.gd`, `ClubStories.gd`, `GameState.gd` | `games_missed_injured`, `cond_injury`, `workload`, `workload_week`, `sore`, `rested`, `last_game` | 7 |
| Retirement | `Retirement.gd`, `CareerEnd.gd`, `LegacyRollover.gd` | `retire_talk`, `end_talk`, `play_on`, `talked_round`, `old_legs` | 5 |
| People and stories | `Ambitions.gd`, `Backing.gd`, `MediaConference.gd`, `FamilyTies.gd`, `Sons.gd`, `TeamFamiliarity.gd`, `ClubStories.gd`, `GameState.gd` | `ambition`, `backed`, `back_asked`, `press_lift`, `press_wait`, `family`, `family_real_last`, `team_fam`, `team_fam_first`, `team_fam_kind`, `expects_game`, `chasers`, `seen`, `son`, `no_nomination` | 15 |
| Records and DNA | `CareerHighs.gd`, `Firsts.gd`, `Almanac.gd`, `PlayerDNA.gd`, `Traits.gd`, `Roles.gd`, `GameState.gd`; DNA in [DNA.md](../DNA.md) (the old Football DNA keys `dna_curated`, `dna_finals_seen`, `dna_marks`, `dna_stats` retired 21 Dec 2026; an old save's are ignored) | `highs`, `firsts`, `honours`, `dna`, `basketball`, `line`, `brownlow_ineligible`, `brownlow_ineligible_cases` | 8 |
| Scouting | `ScoutingList.gd` | `watch` | 1 |

The rating model behind `attr`, OVR and the old keys in `SKIP_PLAYER_KEYS` is in [docs/RATING_REBUILD.md](../RATING_REBUILD.md).

### Club (`code`, two to four capital letters)

A row of `GameDB.clubs`, keyed by code. `scripts/core/GameDB.gd::_load_club_rows` loads it from `data/clubs.csv` (columns `code,name,short,primary,secondary,accent,ground,enter,guernsey`) and turns the colours into `Color` and `enter` into int (kept again as `enter_data`). Past clubs and era looks come from `data/legacy/` (`scripts/core/GameDB.gd::_load_clubs`, `apply_era`). Clubs are not saved in the career. A career's changes to them (entry years, kept clubs, era pins, shades) are applied again from career keys on load.

| Field | Type | Constraint | Flags | Notes |
|---|---|---|---|---|
| `code` | String | `CLUB_ORDER` and the past clubs; a created club's code must pass `scripts/sim/ClubForge.gd::club_problem` when made | | The key every other entity uses |
| `name`, `short` | String | none | | |
| `primary`, `secondary`, `accent` | Color | defaults `#FFFFFF`, `#808080`, `#FFD700` when blank | | |
| `ground` | String | none | | Home ground name |
| `enter` | int (year) | none | state | The first season the club fields a team; `scripts/core/GameDB.gd::set_enter_year` changes it for one career |
| `guernsey` | String `<design>:<colours>` | parsed by `scripts/core/GameDB.gd::club_guernsey`; unknown reads as plain | | |
| `custom` | bool | only on a created club | | Added by `scripts/sim/ClubForge.gd::row` with `location`, `place`, `state` |

A created club is saved as its Club Forge spec in `custom_club`: `{name, short, code, location, ground, primary, secondary, accent, design, kit}` (`ClubForge.gd` header). `GameState.gd` checks it with `ClubForge.club_problem` when you create it. On load, `scripts/sim/ClubForge.gd::row` rebuilds it without checking again.

### Season (one per career, `year`)

The `Season` object (`scripts/sim/Season.gd`), saved as its script variables.

| Field | Type | Constraint | Flags | Notes |
|---|---|---|---|---|
| `year` | int | 0 for the game's own league | | |
| `clubs` | Array of club codes | none | | The clubs playing this season (`GameDB.active_clubs`) |
| `lists` | Dictionary code -> Array of players | none | | Shared with `league_lists` and `my_list` |
| `fixture` | Array of rounds, each an Array of matches | none | | |
| `results` | Array of rounds of slim results | none | | Packed box scores kept (`_slim_rounds`) |
| `ladder` | Dictionary code -> ladder row | none | | See below |
| `round_index` | int | none | state | The next home-and-away round, 0-based |
| `seed` | int | none | | Seeds the fixture and every match |
| `finals` | Dictionary | cleared on load when its `top` size differs from `finalists()` (`_restore_career`) | state | Empty until the finals start |
| `selections`, `plans` | Dictionary code -> side; code -> plan | none | | Absent means picked for the club, or balanced |
| `fitness_plans` | Dictionary | none | | |
| `rules` | Dictionary | not saved | | Rebuilt from `SeasonRules.for_year` |

Ladder row: `{code, p, w, l, d, pf, pa, pts, pct}`. Ints apart from `pct` (float), all zero at season start (`Season.gd` constructor).

Slim match result: the `RESULT_KEYS`, which are `home`, `away`, `score`, `goals`, `behinds`, `quarters`, `q_goals`, `q_behinds`, `winner`, `margin`, `round`, `label`, `tag`, `venue`, `decided_on_ladder`, `extra_time`, `scoring`, plus a packed box when kept.

### Draft (one at a time)

The `Draft` object (`scripts/sim/Draft.gd`), saved as its script variables only while not spent.

| Field | Type | Constraint | Flags | Notes |
|---|---|---|---|---|
| `pool` | Array of players | none | | Best overall first |
| `clubs`, `user_club` | Array of codes; String | none | | |
| `draft_order`, `pick_sequence`, `pick_rounds`, `pick_origin` | Arrays | none | | Club code per pick, its round and its original club |
| `pick_owners` | Dictionary `"round:origin club"` -> owner | none | money | Traded picks inside this draft |
| `pick_index` | int | none | state | The next pick in `pick_sequence` |
| `pick_history` | Array of `{pick, round, club, player_id, player_name, role, overall, value, source_club}` | appended per successful pick | | A `released` entry (let go for cap room, back in the pool) is left out of the pick-by-player lookup rebuilt on load (`_restore_career`) |
| `comp_picks`, `guests`, `real_slots`, `pick_matched`, `night_trades` | Arrays | none | | |
| `club_lists` | Dictionary code -> Array of players | none | | What each club took |
| `budget` | int | none | money | The cap each club drafts under |
| `club_spend` | Dictionary code -> int | none | money | Spent in this draft |
| `club_room`, `room_spent`, `room_year` | Dictionaries; int | a club with a `club_room` entry is checked against it; none means not checked (comment) | money | Cap room for the night ("Hold room") |
| `intake_mode`, `league_mode` | bool | none | state | The end-of-season intake draft, or the League Draft |
| `target_size`, `senior_cap`, `user_max_age` | int | none | | |
| `seed` | int | none | | |

### Coach (`cid`)

One record per coach in `GameState.coaches`, keyed by `cid` (`Coaches.gd` header): `C_<slug>` seeded, `C_G<year>_<n>` generated, `C_P_<player id>` for an ex-player. A club's staff is not stored. It is read from each record's `club` and `job`, so a coach cannot exist twice.

| Field | Type | Constraint | Flags | Notes |
|---|---|---|---|---|
| `cid` | String | see above | | |
| `real_name`, `generic_name` | String | none | | |
| `former_player_id` | String (player id) or `""` | none | | |
| `skills` | Dictionary `{teach, tactics, manage}`; `{list}` or `{fitness}` for an `office` record | 55 to 92 (comment) | | Never shown as numbers |
| `office` | String | LM, HP, or absent for a coach | | A list manager or head of high performance; he never holds a coaching job |
| `spec` | String | MID, RUCK, FWD, DEF, DEV or `""` (comment) | | |
| `status` | String | club, free, away, out (comment); retired (set by `CoachMarket.offseason`, F-051) | state | |
| `club`, `job` | String | `""` when not at a club | | |
| `free_from` | int | none | state | When an "out" coach is available |
| `stints` | Array `[[club, job, from, to], ...]` | `to` 0 means still there | | |
| `left_you` | Array `[{club, year, how}, ...]` | Absent until he leaves your staff (`OldAssistants.gone`) | | How his time as your coach ended |
| `you_met` | Dictionary `{n, said, year}` | Absent until you're asked about him (`OldAssistants.said`) | | What you last said about him |
| `shuns` | String | Only on your nemesis while the feud runs (`Nemesis.gd`) | | The club he won't work for: yours |

`coach_archive` keeps slim records of notable coaches who have left (`CoachMarket`).

### Settings (`user://settings.cfg`, section `"ui"`)

A ConfigFile; every key goes through `scripts/state/GameState.gd::get_setting` and `set_setting`. It is per device and never part of a career.

| Key | Type | Constraint | Flags | Notes |
|---|---|---|---|---|
| `text_size` | String | must be a `UiKit.TEXT_SCALE` key, else read as standard (`scripts/state/GameState.gd::text_size`) | | |
| `volume` | int | `AudioLevels.valid` | | Replaces the old `music_level`, `crowd_level`, `button_sounds` (`_carry_old_sound_levels`) |
| `mute_sounds`, `haptics`, `reduced_motion`, `fullscreen`, `battery_saver`, `screen_shake` | bool | none | | |
| `screen_size` | String | `ScreenLayout.set_screen_size` | | |
| `screen_orientation` | String | read as portrait whatever it holds (`ScreenLayout.clamp_orientation`) | | |
| `graphics`, `match_figures`, `vignettes`, `match_speed`, `match_way`, `confirm_sim_round` | as set | none | | Match and display choices |
| `match_3d` | bool | read as off in a build with the `no_3d` feature (`scripts/state/GameState.gd::match_3d_on`) | | The 3D oval |
| `tutorials`, `controversies`, `supplements` | bool | none | | The defaults for the next career |
| `board_patience`, `rival_recruiting` | String | normalised by `DifficultyDials.normalize` | | The next career's dials; the old `difficulty` key is read once as a fallback (`scripts/state/GameState.gd::new_career_dial`) |
| `seen_weekly_loop_intro`, `seen_momentum_intro`, `seen_season_stats_intro`, `seen_training_intro` | bool | none | | Intros already shown |
| `storage_asked`, `storage_notice_shown` | bool (`WebStorage.ASKED_KEY`, `SHOWN_KEY`) | web only | | Whether the browser was asked to keep the save |
| `forge_player`, `forge_club` | Dictionary | copied on read and write (`scripts/state/GameState.gd::forge_player`, `forge_club`) | | Club Forge creations kept outside any career |

## Datasets

The shipped data is read-only. `Datasets._TABLE` names, per dataset id (`1990`, `2000`, `2010`, `2020`, `2026`), the data season, the first playable year and a path for each file it has. `scripts/core/GameDB.gd::_use_dataset` points GameDB at that row. `Datasets.DEFAULT` is `2026`. Only the players file is required. The file layout and the `.import` rule are in [file-tree.md](file-tree.md). How the files were built is in [docs/DATA_SOURCES.md](../DATA_SOURCES.md) and [docs/DESIGN.md](../DESIGN.md) section 1.

| File (2026 set) | Loader | Key columns | Feeds | Owner doc |
|---|---|---|---|---|
| `players_enriched_2026.csv` | `scripts/core/GameDB.gd::_load_players` | `club`, `num`, `first`, `last`; needs `dob`, `age`, `height_cm` | Player | DATA_SOURCES.md |
| `attributes_2026.csv` | `scripts/core/GameDB.gd::_apply_attributes` | `club`, `first`, `last` | Player `attr`, `apos`, `role`, `role2` | RATING_REBUILD.md |
| `player_history_2026.csv` | `scripts/core/GameDB.gd::_apply_history_rows` | `club`, `num` | Player `career`, `history`, `drafted_*` | DATA_SOURCES.md |
| `draftees_2026.csv` | `scripts/core/GameDB.gd::_load_draftees` | rank | Player (`D2026_*`) | DESIGN.md section 1 |
| `list_additions_2026.csv`, `list_additions_stats.csv` | `scripts/core/GameDB.gd::_load_list_additions`, `_load_addition_stats` | `club`, `first`, `last` | Player (`L2026_*`) | none |
| `list_types_2026.csv` | `scripts/core/GameDB.gd::_apply_list_types` | `club`, `first`, `last` | Player `list_type` | none |
| `departures_2026.csv`, `club_moves_2026.csv` | `scripts/core/GameDB.gd::_load_departures`, `_load_club_moves` | `first\|last\|dob` | Real-lists start moves | none |
| `national_draft_2026.csv` | `scripts/core/GameDB.gd::_load_national_draft` | `pick`; matched on name and dob | Real-lists start picks | DATA_SOURCES.md |
| `player_bests_2026.csv` | `scripts/core/GameDB.gd::_apply_bests` | `club`, `num` | Player `highs` (best games before the career) | DATA_SOURCES.md |
| `player_origin_2026.csv`, `player_indigenous_2026.csv` | `scripts/core/GameDB.gd::_apply_origin`, `_apply_indigenous` | `club`, `num`, `first`, `last` | Player `home_state`, `indigenous` | none |
| `potential_overrides.csv` | `GameDB.gd`, `Potential.gd` | `file\|club\|first\|last` | Player `potential` | none |
| `player_appearance.csv` | `scripts/core/GameDB.gd::_load_appearance` | `first\|last\|dob` | Looks (not saved) | none |
| `ladder_2026.csv` | `scripts/core/GameDB.gd::_read_ladder` | `pos`, `club` | The data season's ladder | none |
| `coaches_2026.csv`, `leadership_2026.csv` | `Coaches.gd`, `Leadership.gd` | `club`, role | Coach, captains | DESIGN.md section 1 |
| `clubs.csv` | `scripts/core/GameDB.gd::_load_club_rows` | `code` | Club | HISTORICAL_STARTS.md |
| `player_relations.csv`, `relations/*.json`, `stories/` | `PlayerRelations.gd`, `Bonds.gd`, `StoryDeck.gd` and others | player names; card ids | Bonds, council, stories | [RELATIONSHIPS.md](../systems/RELATIONSHIPS.md) |
| `club_premierships.csv` | `ClubHistory.gd` | club | Club honours | [STATS_AND_AWARDS.md](../systems/STATS_AND_AWARDS.md) |
| `legacy/` (era rules, ladders, fixtures, finals, kits, clubs by year), `histories/` | `EraRules.gd`, `GameDB.gd`, `RealFixture.gd`, `RealFinals.gd`, `LegacyRollover.gd`, `PremadeHistory.gd` | year, club | Legacy starts | [HISTORICAL_STARTS.md](../systems/HISTORICAL_STARTS.md) |
| `state_leagues/` | `GameDB.gd` (`STATE_LEAGUES_DIR`) | state club code | State league men (not saved in the AFL lists) | [tools/state_leagues/README.md](../../tools/state_leagues/README.md) |
| `age_curves.csv`, `fine_wine.csv`, `draftee_ranges.csv` | `Growth.gd` (`CURVES_CSV`, fine wine), `Prospects.gd` (`RANGES_CSV`) | age, rank | Growth and prospect rules | RATING_REBUILD.md |
| `season_rules.csv`, `league_seasons.csv` | `SeasonRules.gd`, `PlaysLike.gd` | year | Season shape, "Plays like" | none |
| `brain/*.json` (`sources`, `body`, `phases`, `slots`, `jobs`, `on_ball`, `adjust`) | `scripts/sim/brain/BrainRules.gd` (`DIR`; `problems_of` refuses a number with no source, and `number` gives null for an unsourced value) | position key (`FormationView.SLOTS`), phase `P1`-`P12`, job id, source code | Nothing yet: the brain's rules as data, read by no match code (footballing-brain N1) | [implementation-plan.md](../specs/todo/footballing-brain/implementation-plan.md) |
| `tales/`, `arcs/`, and JSON tables (`ai_reasons`, `banners`, `bf_medals`, `culture_effects`, `difficulty_dials`, `fictional_identity`, `forge_locations`, `international_prospects`, `preseason`, `weather_by_venue`, ground and kickoff tables) | the script named in each file's constant (for example `Weather.gd`, `ClubForge.gd`, `DifficultyDials.gd`) | id per table | Rules, text and looks | none |

`players_2026.csv`, `weights_2026_sources.csv`, `afltables_bio_cache.json`, `raw/` and `research/` are not read by the game; the `tools/` builders use them (`GameDB.gd` header for `players_2026.csv`).

## Enumerations

| Values | Defined | Checked |
|---|---|---|
| Player line: RUCK, MID, DEF, FWD (plus WING as a selection slot) | `scripts/sim/Rating.gd::line_of`, `Ratings.GROUND_SLOTS` | `line_of` falls back to MID; nothing checks a saved value |
| Rookie list: "A", "B", key absent for senior | `RookieList.gd` header | Compared as strings by `scripts/state/RookieList.gd::is_rookie`, `is_cat_b`; one writer breaks it (F-044) |
| `list_type`: "rookie", "cat_b", `""` | `scripts/core/GameDB.gd::LIST_TYPES_CSV` comment | Not checked |
| Departure kinds: retired, delisted, rookie_delisted, catb_delisted | `scripts/core/GameDB.gd::departures` comment | Not checked |
| Coach `status`: club, free, away, out, retired (F-051); `spec`: MID, RUCK, FWD, DEF, DEV, `""` | `Coaches.gd` header | Not checked on load |
| `start_mode`: redraft, real | `scripts/state/GameState.gd::start_mode` comment | Not checked |
| `challenge.kind`: youth, rebuild, goal | `scripts/state/GameState.gd::challenge` comment | Not checked |
| Club game plan | `GameState.CLUB_PLANS` | On load: unknown reads as "balanced" (`_restore_career`) |
| Difficulty dials | `data/difficulty_dials.json`, `DifficultyDials.DIALS` | `DifficultyDials.normalize` on load and from settings |
| Save problem: "", newer, older, unreadable | `scripts/state/CareerSave.gd::problem` | |
| Save stage: Draft, a round name, Finals, National draft, Season complete | `scripts/state/GameState.gd::_save_meta` | |
| Dataset ids: 1990, 2000, 2010, 2020, 2026 | `Datasets._TABLE` | `Datasets.ready` on load; an unknown one refuses the load |

## Relationships and integrity rules

- **Shared player dicts.** A player appears in several containers at once (`Season.lists[club]`, `league_lists[club]`, `my_list`, `Draft.pool`, `Draft.club_lists`, `draftee_pool`, `free_agents`, `GameDB.players`). They are one object, so a change in one place shows in all. The save keeps that by its player table. Arrays are saved by value, so `GameState` relinks the shared lists after a load through `league_links` and `my_list_link` (`CareerSave.gd` header, `scripts/state/GameState.gd::_season_list`).
- **Player to club.** `Player.club` names a club code; `""` means no club (draft pool, free agent). Nothing checks that the code exists. A player's club and the list he sits in are kept in step by the code that moves him (trades, drafts, free agency in `GameState.gd`), not by a constraint.
- **Ids held elsewhere.** These refer to players by `id` string with no check: `drafted_draftees` (id -> club), `untouchable`, `season_tally`, `form_log`, `last_side`, `career_facts`, `honour_boards`, `best23`, `Season.selections`, `Draft.pick_history.player_id`, `Coach.former_player_id`, `custom_prospect_id`. `scripts/core/GameDB.gd::player_by_id` returns null for an unknown id, and `scripts/state/GameState.gd::season_player_name` falls back to `departed_names`.
- **Denormalised names.** `departed_names` (id -> name card) is the canonical name of a player who has left; honour rolls, records and pick entries (`player_name`) keep their own copy of a name. `real_name` copies `first` and `last`.
- **Club staff.** Derived from the coach records' `club` and `job`; never stored (`Coaches.gd` header).
- **Picks.** `pick_owner` (career, `"year:round:origin"`) and `Draft.pick_owners` (one draft, `"round:origin"`) map a pick to its owning club. A pick with no entry is its own club's. A draft year's entries go once that draft is done (`scripts/state/GameState.gd::pick_owner` comment).
- **Cascade.** There is none. Removing a player from a list leaves every id reference in place, and the name lookups above cover the gap.
- **Uniqueness.** One coach per `cid` (by the derived-staff design). One player per `id` within a load of the players file (suffix loop). Match XP is granted once per match key (`xp_grant_key`).
- **Save integrity.** A new save is written to the temp file, checked by length and MD5 (`scripts/state/CareerSave.gd::_wrote`), and moved into place, with the previous save kept as `.bak`. A save that replaces a different career moment joins the earlier saves (`scripts/state/CareerSave.gd::_keep_history`). An imported backup must decode to a blob with a `state` and a loadable version before it replaces anything (`scripts/state/CareerSave.gd::import_bytes`).

## Gotchas for implementers

- Adding a saved key: write it in `scripts/state/GameState.gd::_save_state` and read it with a default in `_restore_career`, since older saves will not have it. Changing a key's meaning: bump `CareerSave.VERSION` and add the step to `scripts/state/CareerSave.gd::upgrade`, or older saves stop loading.
- A new dict that holds `id`, `attr` and `role` is saved as a player and shared by reference. Coach records avoid that set of keys on purpose.
- `autosave` does nothing while a match is prepared (`pending_match` not empty); the save from before the match is the consistent one. `pending_match`, `pending_sim`, `last_results` and the round's other matches are never saved.
- A key written only when set is absent from most saves. Read it with `.get(key, default)`.
- `Season.rules` is not saved. A season loads its shape from its year, so a rule change reaches loaded careers.
- Restoring checks container types on some keys only. An edited or damaged `.ardsave` can carry any value a Variant can hold, and the game will load it. Nobody but the person who made the file is affected.
- Pre-made histories are tied to the data and sim code by a stamp (`PremadeHistory.LIST_FILES`, `SIM_CODE`). Changing `data/*.csv` or the sim makes them stale.
- The settings file is per device: a Forge creation survives a new career, while career options (`tutorials`, the dials) are copied into the career at its start.

## Accuracy audit

2026-12-03, at 61ba8d3e4. Human-voice pass by hand.

- Listed every key in `scripts/state/GameState.gd::_save_state` by script (the dict literal plus the `state[...] =` lines): 147. Each appears in the career tables: 37 in the core table, 110 in the groups, none missing and none extra (`sim_ahead` and `sim_ahead_to` are marked as history-only). Read each key's default in `_restore_career`.
- Checked the envelope, blob and meta shapes against `scripts/state/CareerSave.gd::_packed`, `write`, `write_packed` and `scripts/state/GameState.gd::_save_meta`; the version constants, suffixes and `SKIP_PLAYER_KEYS`, `RESULT_KEYS` and `REVIEW_EVENT_KINDS` values against the file.
- Player ids: each pattern was matched to its `format` string in `GameDB.gd`, `Prospects.gd` and `LegacyRollover.gd`. Player keys: regenerated the writer map with the grep named above, dropping the `ui/match` hits, which are figure dicts, not players. Constraints were taken only from `clampi` calls and checks seen in the writers.
- Flags: searched the player, career, draft and club fields again for state, ownership, privilege and money. No account, tenant or role field exists. The in-game money and count fields carry `money`. Each flagged writer was read: `Contracts.gd` (salary, term, cap fit), `scripts/state/GameState.gd::_restore_career` (cap fixes, budget defaults), `scripts/state/GameState.gd::_grant_match_xp`, `Injuries.gd`, `CareerEnd.gd`, `Prospects.gd`, `RookieList.gd`, `LegacyRollover.gd`.
- Settings keys: every `get_setting` and `set_setting` call with a literal or constant key in `scripts/`.
- Dataset loaders: each file name was searched in `scripts/`, and owner docs are linked where their file lists name the file.
- Findings raised: F-044 (`rookie_list` written as `true`), F-045 (`training_report` comment). No other enforcement contradicts stated intent.
- Not checked: the inner shape of most grouped career keys (their owner scripts' comments describe them), and the column lists of the JSON tables.
- 2026-12-03, from intake:document-features at 63385645d: added `retired` to the coach `status` values in the Coach table and the Enumerations row. `scripts/sim/CoachMarket.gd::offseason` sets it and `_develop` and `_prune` read it; the `Coaches.gd` header leaves it out (F-051).
- 2026-12-03, from intake:document-authorization at ebac2ceb8: linked the authorization doc, now written, in place of "not written yet". No claim changed.
- 2026-12-03, from intake:document-config at 497fe672b: added the `match_3d` settings key, which `scripts/state/GameState.gd::match_3d_on` reads and `set_match_3d_on` writes; the Settings table had left it out. Defaults per key are in [operations/configuration.md](../operations/configuration.md#player-settings).
