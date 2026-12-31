# Stats, history and awards

## What it is for the player

Season stats shows the whole season: the ladder, every player's numbers, player ratings, the awards races, the fixture and your record as coach. The awards season has three nights, as real. AFL Awards night, the week after Round 24, gives each award a short beat and ends on the All-Australian team. Brownlow night, in Grand Final week, counts the Brownlow round by round from the real votes. Your club's best and fairest comes after the match that ends your season, counted game by game. The Norm Smith Medal gets its own beat at the Grand Final siren, before the cup. A club's Trophies sheet shows its premierships and its players' honours. The club almanac keeps one page per season of your career. Achievements unlock at season's end, for each club and for you as coach. Screens read only what the save recorded; nothing is back-filled.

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
| scripts/sim/DraftClasses.gd | Names each National Draft class, keeps what its men did and gives it a lasting name. |
| scripts/sim/Almanac.gd | Writes almanac pages, legends, club records, the season story and the season hero. |
| scripts/sim/Farewell.gd | A legend's goodbye when he retires, in the words of data/tales/farewell.json: his career, what he won, and what passed between him and you. |
| scripts/core/PastHonours.gd | What a real player won before the career began, from data/legacy/honours/ and data/club_premierships.csv. |
| scripts/sim/Awards.gd | The season tally, the Brownlow vote draw, every season award, league records. |
| scripts/sim/AwardsCount.gd | Keeps each round's votes for the awards-night count and reads them back. |
| scripts/ui/AwardsCountView.gd | The count view: live or a round at a time, with the board so far. |
| scripts/ui/SeasonAwards.gd | The count sheet for Brownlow night ("brownlow"), your club's night ("club") and the post-Grand-Final night ("season"); a winner-by-winner reveal when the record is incomplete. |
| scripts/ui/AwardsNight.gd, AwardsNightScene.gd | AFL Awards night: one AwardBeat per award, the All-Australian team last, a results sheet on skip. |
| scripts/ui/BrownlowNight.gd, BrownlowNightScene.gd | When Brownlow night is due, opened or done; its screen. |
| scripts/ui/ClubNight.gd, ClubNightScene.gd | When your club's best-and-fairest night is due; its top three and club as they stood; its screen. |
| scripts/ui/AwardBeat.gd | One award's short beat: art on the winner's club stripes, name, number counting up, one line. |
| scripts/ui/match/NormSmithBeat.gd | The Norm Smith beat at the Grand Final siren, handed over to the premiership ceremony. |
| scripts/sim/Achievements.gd | Achievement definitions (two per club plus coach-only ones) and the season check. |
| scripts/core/ClubHistory.gd | A club's real flags before the career, read from data/club_premierships.csv (`PATH`). |

## How it works

**Every round.** GameState::_after_round runs these steps in order:
1. AwardsCount::snapshot takes a copy of the votes before the round.
2. For each result, Awards::tally_match adds to `season_tally` (games, goals, home-and-away goals, disposals, distance run, influence, Brownlow votes, polled, best-and-fairest points, coaches' votes), and StatBook::add_match adds to `season_stats`.
3. GameState::_record_award_counts stores the change as the round's votes, through AwardsCount::record_round.
4. GameState::_nominate_rising_star picks the round's nominee with Awards::rising_star_nominee (age at most `RISING_STAR_AGE`, one nomination a season). It skips seasons where EraRules has `rising_star` off.
5. Almanac::update_club_records checks every club's records against the round's results.
6. GameState::_settle_home_and_away_awards, once, in the week the home-and-away season ends: settles `ha_awards` (GameState::_home_and_away_awards: Awards::season_awards plus the Golden Fist, home-and-away only) and makes AFL Awards night due.
7. GameState::_mark_brownlow_due makes Brownlow night due when Grand Final week opens (BrownlowNight::arrives).
8. GameState::_mark_club_night_due makes your club's night due after the match that ends your season (ClubNight::arrives), keeping your club's top three and club code with it.

When the Grand Final has been played, the same function calls GameState::_close_season_awards.

**Votes.** In a home-and-away match, Awards::umpire_score rates each player's match line by `UMPIRE_WEIGHTS`, plus `UMPIRE_WIN` when his side won. Awards::brownlow_three then draws the 3, the 2 and the 1, weighted by `UMPIRE_DRAW`. The draw is seeded by the match, so the same result always gives the same votes. Finals give no Brownlow votes. Best-and-fairest points go 5-4-3-2-1 within each side in every match, finals included, ranked by CoachReport.influence. Coaches' votes come from MatchNotes.coaches_votes.

**Season close.** GameState::_close_season_awards does the following:
- Calls Career.close_season and FootballDNA.offseason_update.
- Builds `season_awards` from `ha_awards` (settled now if an older save has none), with the best and fairest read afresh so it counts the finals. Finals never change the other awards. The result holds year, brownlow (top ten in vote order), brownlow_winners (every eligible player level on top: a tie is shared; Awards::brownlow_medallists reads older seasons' single brownlow_winner too), coleman, coaches_award, rising_star, best_and_fairest (top three per club) and all_australian. Awards::_all_australian picks the team from `AA_SLOTS`, `AA_BENCH` and `AA_MIN_GAMES` on home-and-away average game, never Brownlow votes; Awards::_captains names the captain and vice-captain (the best two average games in the team). EraRules can leave out the coaches award and the Rising Star in early seasons.
- Adds norm_smith (Awards::norm_smith: the most influential player in the Grand Final).
- Keeps golden_fist from `ha_awards` (Awards::golden_fist, home-and-away only: role-DEF players ranked on `FIST_LOCKDOWN` or `FIST_INTERCEPT` rates, each divided by the average for eligible defenders). Awards::golden_fist_name gives the award's name for the year, with `FRAWLEY_FROM` deciding which name.
- Updates league `records` with Awards::update_records: most goals, most votes, highest score, biggest win and comeback records.
- Calls Almanac::count_honours, which writes each player's `p["honours"]`.
- Appends an `honour_roll` entry with these keys: year, premier, runner_up, premier_side, brownlow, coleman, rising_star, coaches_award, coach_of_year, norm_smith, golden_fist, my_bf, my_club, my_position, my_record, my_finals, my_aa, ladder_order, finalists. It then adds season_hero (Almanac::season_hero) and my_drafted (CoachLedger.snapshot).
- When you coach a club, appends the page from Almanac::season_entry to `almanac`, after Challenge.mark_season.
- Runs GameState::_close_season_achievements. That builds the season context and calls Achievements::check_season. New unlocks go into `achievements` as id -> {year, club}.

**Rollover.** Almanac::add_legends adds the retirees who reached a mark in `LEGEND_MARKS` (Almanac::legend_marks) to the season's page and its story. Each row keeps his `farewell` {title, paras} (Farewell::tell), shown on the page and, before Round 1, on the off-season wrap (HubScene, Almanac::goodbyes). `season_tally`, `season_stats` and `rising_star_noms` reset. `award_counts` restarts through AwardsCount::fresh.

**Awards season** (rule 5.125, spec docs/specs/awards-season.spec.md). Three nights, each kept in `awards_nights` with "due", "opened" or "done". The hub opens each night by itself the first time it opens in that night's week (HubScene, `opens_itself()`), unless a press conference or a pop-up is up. A button opens it again until it is seen or skipped. Back keeps the place. A night passed by unopened counts as skipped: the season review replays it and Stats shows its result.
- **AFL Awards night** (AwardsNight, AwardsNightScene), the week after Round 24: one AwardBeat each for Coach of the Year, the Coaches Award, the Golden Fist, the Rising Star and the Coleman, then the All-Australian team line by line with its captains. Skip the night, there from every beat's first frame, opens a results sheet with every winner. Its place is `awards_nights["afl_beat"]`.
- **Brownlow night** (BrownlowNight, BrownlowNightScene, SeasonAwards "brownlow"), in Grand Final week: the count round by round, then the medallist's walk-on with 24 gold sparkles. Until it comes, Stats keeps the Brownlow sealed (StatsAwards::_sealed). Its place is `awards_nights["brownlow_at"]`.
- **Your club's night** (ClubNight, ClubNightScene, SeasonAwards "club"), after the match that ends your season (after AFL Awards night if you missed the finals): the count game by game, finals included, the winner's beat, then the top three. Its place is `awards_nights["club_at"]`. A coach who has left the club since has none.
- **The Norm Smith** (NormSmithBeat), at the Grand Final siren, watched (MatchScene) or simmed from the hub (HubScene): its beat, then the premiership ceremony. NormSmithBeat::hand_over keeps the beat under the cup until the cup's page is up, so the hub never shows between them.
- **After the Grand Final**, SeasonReviewScene opens SeasonAwards "season" only for what no night presented. A season with AFL Awards night has nothing left. An older save already in the finals when the nights shipped keeps the one night with every award.

**The count.** AwardsCount::complete checks that the record holds the whole home-and-away season for your club. If it does, the Brownlow is counted round by round (AwardsCount::brownlow_steps) and your club's award game by game (AwardsCount::club_steps); if not, the winners are revealed one by one (rule 8.79: no count is rebuilt). AwardsCountView shows the board with AwardsCount::board: only votes read so far, level players listed by name. Each round lands at once, about 3 s; the last 4 rounds are read game by game. Its controls are watch, next_round, skip_round and skip_all. Its four stops (a new leader, he can't be caught, your players polling, an ineligible man on top) come from AwardsCountView::stops_between and AwardsCountView::caught, one line held over the board.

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
| `ha_awards` | The home-and-away awards, settled the week the home-and-away season ends. |
| `awards_nights` | This season's nights: year, afl, afl_beat, brownlow, brownlow_at, club, club_at, club_rows, club_weeks, club_code. |
| `rising_star_noms` | {from, rounds: [{round, id, club}]}. |
| `award_counts` | The round-by-round vote record (AwardsCount). |
| `coach_of_year` | Coach of the Year by season. |
| `honour_roll` | One entry per finished season. |
| `almanac` | One page per season you coached. |
| `draft_classes` | One class per National Draft: its name, why, its men by pick, and the careers of those who have left the game. |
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
- tests/run_awards_night_tests.gd covers the three nights at 390x844 with real taps: when each comes and opens itself (once), skip from the first frame, Back and resume, a sacked coach's hub, the replay writing nothing, the save, finals, Brownlow night, and your club's night after a final and after a move to another club. tests/run_stats_tests.gd checks the sealed Brownlow in Stats.
- tests/run_premiership_tests.gd covers the Norm Smith beat before the cup, watched and simmed, and its hand-over.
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
| 5.125 | Awards season: three nights, his ten answers |
| 8.78 | Season stats hub |
| 8.79 | Brownlow records are real |
