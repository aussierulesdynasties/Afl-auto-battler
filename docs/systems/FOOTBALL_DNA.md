# The rival coach read (and where the old Football DNA went)

The rival coach read tells the coach how the other side plays, beside how good they are.

**The old Football DNA retired on 21 Dec 2026** (director: "Now, before the brain"). `FootballDNA.gd`,
`dna_curated`, `dna_stats`, `dna_marks`, `dna_finals_seen`, `data/football_dna_2026.csv`,
`data/football_dna_curated.csv` and `tools/wheelo/football_dna.py` are gone, and so are its six synergies ("They go
with the old DNA") and every match edge it gave ("No DNA edges until the brain"). A save's old keys are ignored. A
player's DNA is now the director's 19 (`p["dna"]`, `PlayerDNA.gd`): see [docs/DNA.md](../DNA.md). The traits kept
beside it are Unicorn, Fine Wine, Wet-weather player, Hothead and Basketball background (`scripts/sim/Traits.gd`;
Basketball is `p["basketball"]`, a tier 1-5, Scott Pendlebury's from `Traits.BASKETBALL_REAL`, one made-up player
a draft class from `Traits.roll_basketball`, passed to a son by `FamilyTies`).

## What it is for the player

The rival coach read is what the Assistant's report and the break sheet say about the opposition coach, his box and his list, in football words only, worked out from the same rules his calls use.

## Files

| Path | What it is |
|---|---|
| `scripts/sim/RivalRead.gd` | Builds every rival-read sentence. No state, no dice. |
| `tools/visual/capture_rival_read.gd` | Visual capture of the rival read. |

## How the rival read works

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

Rival read: MatchSim's AI call rules (read, not changed), `PlanFit`, `PreSeason`, `CoachReport` (`plan_label`; `CoachReport::glance` uses `RivalRead::plan_story` at full time), `scripts/sim/Archetypes.gd` (comment only), WeekPreview and MatchScene.

## Tests that cover it

| Test file | Functions | Runner |
|---|---|---|
| `tests/test_rival_read.gd` | `_test_reads_match_calls`, `_test_coach_words`, `_test_break_words`, `_test_record_words`, `_test_in_career`, `_test_plain_words` | `tests/run_rival_read_tests.gd` |
| `tests/test_club.gd` | `_test_coaching_hub` | `tests/run_club_tests.gd` |

## Director rulings

- Rule 2.35: competent AI, no psychic AI, coach styles and counters.
- Rule 2.58: tagging.
- Rule 2.68: facts the coach can act on.
- Rule 2.69: reports inform and never prescribe (Assistant's report).
- Rule 3.30: show opponent facts, never how to win.
- 5.S entry S30: rivals never act on information they could not know.
- 9.S entry 23: option cards under opposition facts cut.
