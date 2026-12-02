# Football DNA and the rival coach read

Two systems that tell the coach how players and the other side play, beside how good they are.

## What it is for the player

Football DNA is how a player plays, shown next to his OVR: up to five kinds such as Sharpshooter, Lockdown or Tagger, each at a tier (Bronze, Silver, Gold, Hall of Fame, Legend), plus a Basketball background on top. Tiers change match effects, feed synergies and climb or slip over a career. The rival coach read is what the Assistant's report and the break sheet say about the opposition coach, his box and his list, in football words only, worked out from the same rules his calls use.

## Files

| Path | What it is |
|---|---|
| `scripts/sim/FootballDNA.gd` | Works out a player's DNA and tiers; stamps real players; the season-end climb and slip. |
| `scripts/sim/RivalRead.gd` | Builds every rival-read sentence. No state, no dice. |
| `data/football_dna_2026.csv` | 514 real players' 2026 numbers a game: club, name, games, possessions, metres_gained, bounces, rebound50s. |
| `data/football_dna_curated.csv` | 57 rows of the director's curated lists: club, name, dna, tier, note. |
| `tools/wheelo/football_dna.py` | Tool named in `FootballDNA.LINES`'s comment as the source of the line numbers. |
| `tools/visual/capture_rival_read.gd` | Visual capture of the rival read. |

## How it works

### Football DNA

**Kinds.** `FootballDNA.LINES` holds the skill and production kinds: what each reads, who can hold it (`roles`, or one AFL position in `apos`), and four lines [Hall of Fame, Gold, Silver, Bronze]. `FootballDNA.CURATED` lists the curated kinds (tagger, evasion, stoppage_craft, leadership, big_game, torpedo). `FootballDNA.FLAVOUR` is `basketball`: no slot, shown on top.

**Reading a player.** Nothing is cached on the player. `scripts/sim/FootballDNA.gd::of` works his DNA out each time:

1. `games_cap(career_games(p))` gives the highest tier his career games allow (`GAMES`: 25, 50, 100, 200, 300). `career_games` adds the data season's `gm` while his career record stops before `Career.last_real`.
2. Curated kinds come from `curated_of` (`p["dna_curated"]`). A tier marked `fixed` stands whatever his games; otherwise it is capped by games.
3. Each `LINES` kind goes through `raw_tier`: `can_hold` (via `lines_of`, `Rating.apos_of`), the Crumber small-forward check (`SMALL_MAX_CM`), then `stat_value` and `tier_on`. Skill kinds read an attribute or a blend (`ruck_mobility`, `gorilla`, `leading`); production kinds read `season_stats` (`p["dna_stats"]`, ignored under `MIN_SEASON_GAMES`; `line_breaking` is metres gained plus 40 x bounces).
4. Hall of Fame becomes Legend only when his games allow Legend; then the games cap applies. A curated-list row on a skill or production kind is a floor.
5. Curated picks first, then the rest by tier and by how far past the line; at most `MAX` (5). Basketball is appended after.

`tiers_of`, `tier`, `tier_name`, `share` (`SHARE`), `points` (`POINTS`) and `full` (`FULL`, a per-kind size factor) are the readers other systems use.

**Real players.** `scripts/core/GameDB.gd::reload` calls `FootballDNA::stamp_real` for each player when the dataset season equals `DATA_SEASON` (2026). `stamp_real` matches on club, first and last name (`data_club` first), gives every real player a `dna_curated` key (empty when on no list, as fixed tiers) and a `dna_stats` from the 2026 file. `FootballDNA::unmatched_curated` returns list rows no player took (`GameDB.dna_unmatched`).

**Generated players.** `scripts/sim/Prospects.gd::generate_class` calls `FootballDNA::roll_innate`: per kind, a chance in `INNATE`, tier split by `ROLL_SPLIT`, its own seeded dice; only players marked `generated` roll. Every player in the class leaves with a `dna_curated` key.

**Season close.** `scripts/state/GameState.gd::_close_season_awards` calls `FootballDNA::offseason_update` for all players, with captains and vice-captains as leaders. It:

- rewrites `dna_stats` from this season's StatBook numbers a game;
- marks a season strong (`CLIMB_GAMES` games and influence a game in the top `STRONG_SHARE`) and tagging (pressure acts a game in the top `TAG_SHARE`);
- keeps counters in `dna_marks` (`lead`, `finals`, `tag`) and `dna_finals_seen`;
- awards Leadership at Bronze after `LEAD_SEASONS` leading seasons with a final played, and Tagger after `TAG_SEASONS` tagging seasons running;
- climbs a held curated kind one tier after a good season when his games allow the next tier, or slips it one tier at `DECLINE_AGE` or older after a season that was not good. Leadership, Tagger and Big Game each have their own test for a good season.

`FootballDNA::give` and `curated_tier` are the write and cheap-read helpers.

**Save fields.** On each player dict, saved whole by `scripts/state/CareerSave.gd::_encode` (none of these is in `SKIP_PLAYER_KEYS`): `dna_curated` ({key: {"tier", "fixed"}}), `dna_stats` ({"year", "games", "possessions", "metres_gained", "bounces", "rebound50s"}), `dna_marks` ({"lead", "finals", "tag"}), `dna_finals_seen`. A retired player's name card in `departed_names` carries `basketball` when he had it (`GameState::_career_over`). No GameState-level key.

### Rival read

RivalRead has no state; it reads MatchSim's constants and rules (`COACH_STYLES`, `tag_quarter`, `TAG_SHARP_READ`, `TAG_Q_SHARP`, `COUNTER_Q`, `PLANS`, `PEP_*`, `plan_key`), `PlanFit` and `PreSeason`.

**Assistant's report.** `scripts/state/GameState.gd::opponent_report` builds three parts:

- How they play: usual plan with `RivalRead::called` and `legs_clause`; `fit_line` (this week's side, `PlanFit.edge` against `PlanFit.STANDING_EDGE`); `know_line` (plan levels from `PreSeason`); and from the season record `season_line` (needs `SEASON_MIN` matches; leaves out the usual plan), `last_line`, `vs_line` (built with `plan_story`, `where`, `in_quarter`).
- Who matters: `tagger_line` (`MatchSim.tagger_for` plus `Roles.is_tagger`), `loose_line` (`MatchSim.loose_pick`, put back on a man by the style's `loose_q`), `minder_line` (`Matchups.minder_candidates`).
- Their coach, only when the squad's `ai_plans` is on: `coach_line` (`habit`, `fire_clause`), `box_line` (box speed from `Squad.tactics_read` against `TAG_SHARP_READ` and `BOX_USUAL_READ`; tag timing from `tag_quarter`), `counter_line`.

`scripts/ui/WeekPreview.gd::show_report` shows it.

**Break sheet.** `scripts/ui/MatchScene.gd::_quarter_view` adds `RivalRead::break_line`: what they played (`played_line`), their answer to your plan when `why` was `counter`, and from quarter 2 to 4 their mood from `MatchSim.ai_mood` (`MOODS`). A `lost_q` mood is said only when `well_behind` (margin at or past the style's `fire_at`). `MatchScene::_opp_legs_reason` uses `legs_reason` over `calls_of` both sides: said only when their last call cost legs and their calls cost more than yours.

**Season record.** `GameState::_note_rival_plans` (from `_after_round`) turns each result into a row with `RivalRead::record_row` (`l` label, `v` other club, `p` plans, `w` why from `MatchSim.ai_why`) and adds `c`, the senior coach at the time. `GameState::rival_rows` returns this season's rows for the coach there now. `GameState::_settle_usual_plans` sets each rival's usual plan for the season.

**Save fields.** GameState key `rival_plans`: {"year", "clubs": {code: [row]}, "usual": {code: plan}}. Written by `GameState::_save_state` only when non-empty; read by `GameState::_restore_career` (missing loads as {}). Reset when the year changes.

## What other systems it touches

Football DNA:

- `scripts/sim/Traits.gd`: `of`, `tier`, `tier_map`, `label_with_tier`, `stat_of` read FootballDNA; `levels` gives synergy points by tier (`FootballDNA.points`), a part full at `max(4, 2 x need) x SYNERGY_POINTS_MULT`, at least `MIN_HOLDERS` holders, a per-match cache keyed by id and role. `Traits.DEFS` holds labels and a Bronze `min` that must match `LINES`.
- `scripts/sim/MatchSim.gd`: `_tier` (cached per match in `_dna_tiers`) and `_ds` (tier `share` x `full`) size each effect, held inside `DNA_EVENT_CAP` by `_dna_mult`; used in `_time_and_space`, `_dna_gain`, `_forward_dna_edge` and others.
- `scripts/sim/Roles.gd`: `is_tagger` (a player with `dna_curated` tags only with Tagger DNA); `tag_keep` scales the tag by tier share.
- `scripts/sim/Leadership.gd::of`: `DNA_PER_POINT` per Leadership point.
- `scripts/sim/FamilyTies.gd`: `listed_entries` and `assign` pass Basketball from father to son.
- UI: `scripts/state/GameState.gd::focus_trait` (next tier's line), `scripts/ui/TraitLink.gd::earn_text`, `scripts/ui/UiKit.gd::dna_ink` (Legend colour).

Rival read: MatchSim's AI call rules (read, not changed), `PlanFit`, `PreSeason`, `CoachReport` (`plan_label`; `CoachReport::glance` uses `RivalRead::plan_story` at full time), `scripts/sim/Archetypes.gd` (comment only), WeekPreview and MatchScene.

## Tests that cover it

| Test file | Functions | Runner |
|---|---|---|
| `tests/test_rival_read.gd` | `_test_reads_match_calls`, `_test_coach_words`, `_test_break_words`, `_test_record_words`, `_test_in_career`, `_test_plain_words` | `tests/run_rival_read_tests.gd` |
| `tests/test_match_game.gd` | `_test_traits` (games gate, Legend, cap of five, curated Tagger, `DEFS` min vs `LINES`), `_test_general_contest_player_edge`, `_test_bash5_traits`, `_test_tag_hold`, `_test_lockdown_midfielder` | `tests/run_match_game_tests.gd` |
| `tests/test_club.gd` | `_test_coaching_hub` | `tests/run_club_tests.gd` |
| `tests/test_selection.gd` | `_test_complete_synergy_reentry` (comment only) | `tests/run_selection_tests.gd` |
| `tests/test_training.gd` | `_test_unicorn` (comment only) | `tests/run_training_tests.gd` |

`tests/test_back_carries.gd` sets `dna_curated` without naming FootballDNA. No test names `offseason_update`, `stamp_real` or `roll_innate`.

## Director rulings

`docs/DIRECTOR_BIBLE.md` (draft dated 2026-11-04) has no entry for "DNA"; the Football DNA sign-off is on issue #2344 (merged in #2372, then #2415 and #2452). Rulings the bible holds on nearby topics:

### Football DNA

- Rule 2.72: positions, Unicorn and synergy difficulty.
- Rule 4.22: Unicorn as a synergy wildcard.
- Rule 4.23: synergies as build specialisations.
- Rule 8.37: synergy findings.

### Rival read

- Rule 2.35: competent AI, no psychic AI, coach styles and counters.
- Rule 2.58: tagging.
- Rule 2.68: facts the coach can act on.
- Rule 2.69: reports inform and never prescribe (Assistant's report).
- Rule 3.30: show opponent facts, never how to win.
- 5.S entry S30: rivals never act on information they could not know.
- 9.S entry 23: option cards under opposition facts cut.
