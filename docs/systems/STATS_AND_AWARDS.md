# Stats, history and awards

## What it is for the player

Season stats shows the whole season: the ladder, every player's numbers, player ratings, the awards races, the fixture and your record as coach. At season's end, awards night counts the Brownlow and your club's best and fairest round by round from the real votes, with the Golden Fist and All-Australian team between. A club's Trophies sheet shows its premierships and its players' honours. The club almanac keeps one page per season of your career. Achievements unlock at season's end, for each club and for you as coach. Screens read only what the save recorded; nothing is back-filled.

## Files

| Path | What it does |
|---|---|
| scripts/ui/StatsHubScene.gd | The Season stats scene: one tab row (`SECTIONS`: ladder, players, ratings, awards, fixture, coach), one section at a time, sheets over it. |
| scripts/ui/stats/StatsLadder.gd | Ladder in true order (Season.ladder_sorted), a per-game team view, sort and filters. |
| scripts/ui/stats/StatsPlayers.gd | Every player's season from the StatBook: a phone leaderboard, a wide-screen table, filters, a player sheet. |
| scripts/ui/stats/StatsRatings.gd | Players ranked by Player rating a game. |
| scripts/ui/stats/StatsAwards.gd | The races so far, the projected All-Australian team, Rising Star nominations. After presentation, the honours come first. |
| scripts/ui/stats/StatsFixture.gd | Every round and finals week. A played match opens its box score; an upcoming one opens a preview. |
| scripts/ui/stats/StatsCoach.gd | Your record in charge, your draftees who won honours, the board's verdicts (CoachLedger). |
| scripts/ui/stats/StatsSide.gd | Club-colour ink and row styles. |
| scripts/ui/ClubTrophies.gd | A club's trophies, on its club page. |
| scripts/ui/AlmanacScene.gd | The almanac screen. |
| scripts/sim/Almanac.gd | Writes almanac pages, legends, club records, the season story and the season hero. |
| scripts/sim/Awards.gd | The season tally, the Brownlow vote draw, every season award, league records. |
| scripts/sim/AwardsCount.gd | Keeps each round's votes for the awards-night count and reads them back. |
| scripts/ui/AwardsCountView.gd | The count view: live or a round at a time, with the board so far. |
| scripts/ui/SeasonAwards.gd | The awards-night overlay: the count, or a winner-by-winner reveal. |
| scripts/sim/Achievements.gd | Achievement definitions (two per club plus coach-only ones) and the season check. |
| scripts/core/ClubHistory.gd | A club's real flags before the career, read from data/club_premierships.csv (`PATH`). |

## How it works

**Every round.** GameState::_after_round runs these steps in order:
1. AwardsCount::snapshot takes a copy of the votes before the round.
2. For each result, Awards::tally_match adds to `season_tally` (games, goals, home-and-away goals, disposals, distance run, influence, Brownlow votes, polled, best-and-fairest points, coaches' votes), and StatBook::add_match adds to `season_stats`.
3. GameState::_record_award_counts stores the change as the round's votes, through AwardsCount::record_round.
4. GameState::_nominate_rising_star picks the round's nominee with Awards::rising_star_nominee (age at most `RISING_STAR_AGE`, one nomination a season). It skips seasons where EraRules has `rising_star` off.
5. Almanac::update_club_records checks every club's records against the round's results.

When the Grand Final has been played, the same function calls GameState::_close_season_awards.

**Votes.** In a home-and-away match, Awards::umpire_score rates each player's match line by `UMPIRE_WEIGHTS`, plus `UMPIRE_WIN` when his side won. Awards::brownlow_three then draws the 3, the 2 and the 1, weighted by `UMPIRE_DRAW`. The draw is seeded by the match, so the same result always gives the same votes. Finals give no Brownlow votes. Best-and-fairest points go 5-4-3-2-1 within each side in every match, finals included, ranked by CoachReport.influence. Coaches' votes come from MatchNotes.coaches_votes.

**Season close.** GameState::_close_season_awards does the following:
- Calls Career.close_season and FootballDNA.offseason_update.
- Builds `season_awards` with Awards::season_awards. The result holds year, brownlow (top ten in vote order), brownlow_winner (the first eligible player), coleman, coaches_award, rising_star, best_and_fairest (top three per club) and all_australian. Awards::_all_australian picks the team from `AA_SLOTS`, `AA_BENCH` and `AA_MIN_GAMES`. EraRules can leave out the coaches award and the Rising Star in early seasons.
- Adds norm_smith (Awards::norm_smith: the most influential player in the Grand Final).
- Adds golden_fist (Awards::golden_fist: role-DEF players ranked on `FIST_LOCKDOWN` or `FIST_INTERCEPT` rates, each divided by the average for eligible defenders). Awards::golden_fist_name gives the award's name for the year, with `FRAWLEY_FROM` deciding which name.
- Updates league `records` with Awards::update_records: most goals, most votes, highest score, biggest win and comeback records.
- Calls Almanac::count_honours, which writes each player's `p["honours"]`.
- Appends an `honour_roll` entry with these keys: year, premier, runner_up, premier_side, brownlow, coleman, rising_star, coaches_award, coach_of_year, norm_smith, golden_fist, my_bf, my_club, my_position, my_record, my_finals, my_aa, ladder_order, finalists. It then adds season_hero (Almanac::season_hero) and my_drafted (CoachLedger.snapshot).
- When you coach a club, appends the page from Almanac::season_entry to `almanac`, after Challenge.mark_season.
- Runs GameState::_close_season_achievements. That builds the season context and calls Achievements::check_season. New unlocks go into `achievements` as id -> {year, club}.

**Rollover.** Almanac::add_legends adds the retirees who reached a mark in `LEGEND_MARKS` (Almanac::legend_marks) to the season's page and its story. `season_tally`, `season_stats` and `rising_star_noms` reset. `award_counts` restarts through AwardsCount::fresh.

**Awards night.** SeasonReviewScene opens SeasonAwards::open until `season_awards["presentation_seen"]` is set. A replay button opens it again. AwardsCount::complete checks that the record holds the whole home-and-away season for your club.
- If it does, the night counts the Brownlow round by round (AwardsCount::brownlow_steps). Then come the Golden Fist and the All-Australian team. Last is your club's best and fairest, game by game, finals included (AwardsCount::club_steps).
- If it does not, the night reveals the winners one by one, with the Coleman as its own stage.

AwardsCountView shows the board with AwardsCount::board: only votes read so far, with level players listed by name. Its controls are watch, next_round, skip_round and skip_all. If you leave part way, the place is kept in `season_awards["count_at"]`.

**Season stats.** HubScene's "Season stats" link opens it with Router.go("stats"). StatsHubScene::_section builds the chosen tab.
- Players and Ratings read `season_stats` and `season_stats_from`.
- Awards reads `season_tally`, `season_awards` and `rising_star_noms`. Its projected team comes from Awards::projected_all_australian, ranked by influence only, so Brownlow votes stay sealed. Its minimum games come from Awards::aa_min_games.
- Coach reads `honour_roll` and `almanac` through Almanac::rows and Almanac::coach_record, plus CoachLedger.
- Ladder and Fixture read the live Season. Fixture unpacks a saved box score with StatBook.full.

**Trophies.** ClubPage::open_trophies calls ClubTrophies::build(host, code, rebuild). For your club it shows three groups: club honours (with its achievement), your players' honours, and your seasons in charge (ClubTrophies::tenure). For another club: its pre-career flags (ClubHistory::before_career), then this career's flags and players' honours. All from `honour_roll` and `achievements`.

**Almanac.** HubScene opens it with Router.go("almanac"), from the hub and from the season wrap. AlmanacScene::_build shows Almanac::rows: the almanac pages, plus partial rows from the honour roll for seasons before the almanac existed. It also shows the coach card, a records card (Almanac::club_record_rows) and a legends card.

**Save fields** (GameState save and load):

| Key | Holds |
|---|---|
| `season_tally` | Running award numbers per player. |
| `season_stats`, `season_stats_from` | The StatBook (StatBook.pack_book) and the round it started (0: whole season). |
| `season_awards` | The finished season's awards, plus `count_at` and `presentation_seen`. |
| `rising_star_noms` | {from, rounds: [{round, id, club}]}. |
| `award_counts` | The round-by-round vote record (AwardsCount). |
| `coach_of_year` | Coach of the Year by season. |
| `honour_roll` | One entry per finished season. |
| `almanac` | One page per season you coached. |
| `records` | League records. |
| `achievements` | Unlocked ids. On load, ids not in `DEFINITIONS` are dropped. |
| `honour_board` | The club honour board. |
| `departed_names` | Name cards for players who left the game. |
| `club_records`, `match_story_digest` | Saved only once non-empty. |

## What other systems it touches

- MatchSim results (via StatBook, CoachReport.influence); Season (ladder, fixture, finals).
- EraRules (`rising_star`, `coaches_votes`); Career.close_season; FootballDNA.offseason_update.
- HonourBoard, CoachLedger, CoachOfYear, Challenge, PremiershipInk (premier_side), Headlines._break_leads (comebacks).
- News items "almanac_story" and "achievement".
- SeasonReviewScene (awards night, achievements panel); ClubPage (Trophies); data/club_premierships.csv.

## Tests that cover it

- tests/run_stats_tests.gd covers the hub button, every section, the season book and its rates, ladder order and team view, the fixture and its finals, the awards races and ties, the Rising Star rules and saves, awarded honours, club colours, and Trophies (early, unplayed and full, with ClubHistory.use). tests/test_stats_events.gd, run through it, checks that match stats come from events and add up.
- tests/run_awards_tests.gd runs tests/test_awards.gd. It covers vote arithmetic, the umpires' measure and draw, Brownlow eligibility, Norm Smith, premiership ink, a full season (with the honour roll, records and the save), the Golden Fist rule and its trophy-room line, comeback records, and the award-count record (including a late start).
- tests/run_awards_count_tests.gd tests the awards-night count at 390x844 with real taps: watch, pause, skip, the Rising Star break, the club count with its final, resume and Back. It uses the hand-made record in tests/award_count_fixture.gd.
- tests/run_almanac_tests.gd runs tests/test_almanac.gd. It covers the hub way in, the page written at season's end, save round trip and old saves, legends, rows, coach record, the screen, club records, the story and arcs.
- tests/run_achievements_tests.gd runs tests/test_achievements.gd. It covers the catalogue, each kind of check, the Forge club, coach career and awards, no double unlock, and a full season.
- Also: run_remembered_tests (opens StatsCoach), test_legacy_lore (ClubHistory.before_career); SeasonAwards appears in run_back_nav, run_career_ui, run_matchday, run_ui_motion.

## Director rulings

From docs/DIRECTOR_BIBLE.md:

| Rule | Topic |
|---|---|
| 2.18, 4.2 | All-Australian team size |
| 3.51 | Season stats replaces the full ladder |
| 3.51a | Club line colour on the Players rows |
| 3.51b | Finals cell in the Trophies season table |
| 3.57 | Brownlow viewer controls |
| 5.109 | History, records and recognition from stored facts |
| 5.111 | Club annual and almanac, legend marks, season hero |
| 5.112 | Club honour board |
| 5.118 | Trophy room spec |
| 5.118a | Trophies on the club page |
| 5.119 | Awards race |
| 5.120 | Fixture and match history |
| 5.121 | Awards-night ceremonies |
| 5.122 | Danny Frawley Golden Fist |
| 5.124 | Occasion screens |
| 8.78 | Season stats hub |
| 8.79 | Brownlow records are real |
