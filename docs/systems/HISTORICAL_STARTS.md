# Historical starts (Legacy mode, Tasmania and Canberra starts)

## What it is for the player

On the year step of a new career the player picks when the career begins: today (2026), a past season
(1990, 2000, 2010, 2020) on that year's real lists, or a future start where they take over Tasmania (2028)
or Canberra (2030). A past start then plays forward through real football history: Fitzroy may merge into
Brisbane, Adelaide, Fremantle, Port Adelaide, Gold Coast and GWS enter in their real years, each era's
list rules apply, real draft classes arrive, and famous real moves are offered as story cards. A
"Canberra joins?" row lets the player leave Canberra out of the league.

## Files

- `scripts/ui/Main.gd`: the year step (start list, future starts, Canberra row) and how each start begins.
- `scripts/core/Datasets.gd`: the table of start seasons and the data folder each one reads.
- `scripts/core/GameDB.gd`: which clubs exist in which year (`data/legacy/clubs_by_year.csv`), entry years, era pinning.
- `scripts/state/LegacyRollover.gd`: everything a past start adds to the season rollover (classes, foundation lists, Fitzroy merger, brand card, story moves).
- `scripts/state/GameState.gd`: the rollover order, list cuts, Canberra toggle, save keys, history starts.
- `scripts/sim/Expansion.gd`: the rules and sizes of a new club's package.
- `scripts/state/ExpansionBuild.gd`: what a new club's package does to the career (foundation list, approaches, picks, sign-on money).
- `scripts/state/ClubMoves.gd`: a coach moving clubs (new club offers, the merger move).
- `scripts/state/RookieList.gd`: rookie lists by era.
- `scripts/ui/RookieDraftSheet.gd`: the rookie draft sheet.
- `scripts/ui/MergerCutScene.gd` and `scenes/MergerCutScene.tscn`: the list cut after the merger (or an era cut).
- `scripts/state/PremadeHistory.gd`: premade sim-ahead histories for the 2028 and 2030 starts (`data/histories/`).
- `data/legacy/`: era folders (1990, 2000, 2010, 2020), decade folders (1990s to 2020s), `second_tier/`,
  `era_rules.csv`, `classes.csv`, `entry_lists.csv`, `entry_attributes.csv`, `clubs_by_year.csv`, kits, grounds, finals, fixtures.
- `data/clubs.csv`: TAS enters 2028, CANB enters 2030.

## How it works

**Start eras.** `Datasets.gd::_TABLE` holds one row per start: "1990" (data season 1989), "2000" (1999),
"2010" (2009), "2020" (2019) and "2026" (the default, data season 2026, first season 2027). The year step
(`Main.gd::_year_ids`) lists `Datasets.ready_ids` newest first and inserts `FUTURE_STARTS` ("2028" for TAS,
"2030" for CANB) after 2026. `LegacyRollover.gd::on` is true when the loaded data season is older than the
default set's, so the 2026 start runs none of the legacy code.

How each start begins (`Main.gd::_on_pick_year` and the new-career flow):
- 2026: `GameState.reset`, then real lists or the opening draft.
- A past start: `GameState.set_canberra` with the player's choice, then `begin_real_lists` or `begin_draft`.
- 2028 (Tasmania): `_play_until_club("TAS")` loads a premade history (`begin_from_history`) or sims the
  real league forward until Tasmania enters, then the player takes Tasmania (`choose_sim_ahead_club`).
- 2030 (Canberra): `_play_years_without_you` does the same up to `GameState.SIM_AHEAD_TO`.
  `begin_from_history` keeps the Canberra choice and gives the career a new seed.

**Rollover order** (`GameState.gd`, season end into the next season):
1. `HonourBoard.sweep`, `LegacyRollover.note_finals` (who played finals, for the merger odds).
2. `LegacyRollover.before_moves` (merger news in 1996, the decision going into 1997).
3. `ClubMoves.apply_move` (the coach's move, including a merger move), `Career.close_season`.
4. `LegacyRollover.merge_lists`, `_era_trim_rivals` (rivals cut to the era's list size).
5. `merger_cut_due` set when the merger has just happened and the player coaches Brisbane.
6. The next draft class: `LegacyRollover.real_class` when `has_class` (the real class from
   `data/legacy/classes.csv`, filtered by `_real_people`), otherwise `Prospects.generate_class`.
7. `_close_contracts`, then `ExpansionBuild.enter` for every club entering next season (news from
   `entry_line`), then `_drop_listed_from_pool`.

At the off-season's opening: `_decide_retirements`, `_real_delistings`, `LegacyRollover.settle_merger`,
free agents kept or relisted through `career_ahead`, `canon_offseason`, then `ExpansionBuild.resolve`;
`canon_requests` runs after trade requests. The first class of a past start also comes from `real_class`
(`_first_class`).

**Club entry.** `GameDB.gd::_load_club_years` reads `clubs_by_year.csv`: a club entering after the data
season enters in that year, clubs gone before the start are removed, and `PAST_CLUBS` maps Fitzroy to
Fremantle's slot. A club entering in a past start builds its first list from
`LegacyRollover.gd::foundation` when `has_foundation` (real men from `entry_lists.csv`, rated from
`entry_attributes.csv`, cut to `Expansion.foundation_size`, the rest into the draft pool), else
`Expansion.gd::foundation_list`. `Expansion.gd::concessions` decides the package: a Forge club and any
season outside the eras always get it; otherwise it follows `era_rules.csv` `expansion_concessions`
(on from Gold Coast's 2011 entry). Without concessions the foundation list is the era's full senior list,
from the home state league (`EARLY_HOME`). With concessions the club gets `FIRST_DRAFT_PICKS`,
`LATER_DRAFT_PICKS` in the next two drafts, `SIGNINGS` out-of-contract approaches, sign-on money
(`SIGN_ON_POOL`, `SIGN_ON_SEASON_MAX`, `SIGN_ON_TAPER`) and `ACADEMY_DRAFTS` of home-state prospects.

**Canberra.** `GameState.set_canberra` sets CANB's entry year to 2030 or `Expansion.NEVER`. The row is
hidden on the Canberra start. When Canberra's first draft and Tasmania's later draft fall together,
`Expansion.gd::share_draft` keeps Canberra's numbers and moves each Tasmanian extra pick to the next free
one (5 to 6, 9 to 10).

**Fitzroy merger.** Constants in `LegacyRollover.gd`: `MERGED` "FIT", `MERGED_INTO` "BRL", `TALKS_YEAR`,
`FINALS_NEEDED`, `MERGE_ANYWAY_PCT`, `LIONS_TAKE`. `_decide` rolls a seeded chance from Fitzroy's recent
finals (`finals_in`). If they merge, `settle_merger` (at the `TALKS_YEAR` off-season, unless the player
coaches Fitzroy) calls `_merge`: Brisbane takes the best `LIONS_TAKE` (marked `merged_from`), the rest go
to that year's National Draft (`fitzroy_left`). A coach at Fitzroy is moved to Brisbane through the club
arcs. `merge_lists` handles the later sweep (`_sweep_leftovers`; older men retire unless `career_ahead`).
If Fitzroy survive, `keep_fitzroy` and the brand card (`brand_card`, Bears or Lions) apply, and
`separate_colours` keeps kits apart. The player's own Brisbane list is cut before Round 1 by
`MergerCutScene` (`GameState.merger_delist`); rivals by `_merger_cut_by_club`.

**Story moves.** `LegacyRollover.gd::CANON` lists real moves (for example Ablett to Gold Coast, Judd to
Carlton, Franklin to Sydney) and two retirements. `canon_week`/`canon_card` offer them as cards from
`CANON_ROUND`; `canon_answered`, `canon_offseason`, `canon_requests`, `canon_moves` carry them out;
`canon_reserved` keeps those men out of expansion approaches (`ExpansionBuild._candidate`).

**Rookie lists.** `RookieList.gd` reads `EraRules` for spots: `in_force` is `EraRules.on("rookie_list")`
(from 1997 in `era_rules.csv`), with Category A and B sizes by era (`rookie_list_max`, `cat_b_rookie`).
`mark_real_types` tags real starting lists. A real foundation man left over may be kept on the rookie list
(`ExpansionBuild._make_room`). `RookieDraftSheet.gd` shows the rookie draft.

**Save keys.** Top level: `dataset`, `legacy`, `expansion`, `canberra_on` (written only when false),
`expansion_from`, `merger_cut_due`, `rookie_draft`, `real_after_draft`, `opening_draft`, `start_mode`;
`sim_ahead` and `sim_ahead_to` are written by `write_history`. Inside `legacy`: `finals`, `fitzroy`
("merged" or "stays"), `fitzroy_regular`, `merge_done`, `brand_asked`, `brand`, `canon` (per story:
`asked`, `missing`, `none`, `live`, `from`, `fight`, `roll`, `kept`, `insist`, `insist_roll`, `card`,
`step`, `no_room`, `done`). On players: `real_class`, `real_last`, `real_first`, `real_peak`,
`merged_from`, `fitzroy_left`, `relisted`, `story_left`, `retiring`, `retire_talk`, `play_on`,
`rookie_list`, `list_type`. Inside `expansion[code]`: `package`, `list`, `approached`, `targets`, `lost`,
`signings`, `relief`, `traded`, plus `traded_picks`, `first_picks_in`, `fa_signings`, `fa_relief`.

## What other systems it touches

The draft (classes, extra and concession picks, `intake_order` skipping a merged club), trades and free
agency (approaches, compensation, story moves), contracts and the cap (sign-on relief, list cuts by
`Contracts.worth`), the season fixture and finals (`data/legacy/fixtures.csv`, `finals.csv`), club arcs
and coach moves, kits and pitch colours (`PitchView.DISC_CLASH`), ratings (`GameDB.pin_era`,
`shade_colours`), honour boards, the Club Forge (a Forge club always gets the modern package), and
premade histories.

## Tests that cover it

Runners in `tools/run_tests.sh` (not run for this doc): `legacy_rollover`, `legacy_2000`,
`legacy_2000_long`, `legacy_2010` (rolls into Gold Coast's 2011), `legacy_2010_long`, `legacy_2020_long`,
`legacy_start_2020`, `legacy_lore`, `legacy_players` (no real player lost from 1990 to 2026),
`expansion` (TAS 2028, CANB 2030), `expansion_package` (Canberra choice, two packages in one draft),
`rookie_list`, `merger_cut` (real taps at 390x844), `premade_history`, `era_rules`.

## Director rulings

In `docs/DIRECTOR_BIBLE.md`:
- Expansion entry years: rule 4.67.
- Expansion list package: rule 4.68 (older than the code; see below).
- State-league players and approaches: rule 4.69.
- Cap-squeezed stars: rule 4.70.
- Club Forge: rule 4.71.
- Real expansion draft model: rule 4.S10.
- Rookie lists: rules 4.44 and 4.44a.
- Merger list cut layout: rule 3.39a.
- Chapter 9, section D10 (unnumbered, by label): "Tasmania at the start", "Legacy mode: the seasons after
  the start", era rules, real history, start dates, "the Fitzroy merger", "the Bears when Fitzroy survive",
  potential is informed, "Story moves", "a start is a campaign, not a year", real retirements, "List
  minimums by era", "A Forge club on real lists joins at once", "Canberra on every start", "Real 2027 lists".

Note: the code follows the 2026-11-09 ruling quoted in `Expansion.gd`'s header (picks 1 to 13, 18
signings, `FIRST_CALL_CAP_SQUEEZED` true). Rules 4.68, 4.70 and 4.S10 in the bible read as the earlier
cut-down package; the bible text has not been brought up to date.
