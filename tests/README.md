# Regression checks

Use the standard Godot 4.7 editor/runtime. The quickest way to run
everything CI runs (import, every suite below, the dataset check and the
intake harness), with a pass/fail table at the end:

```sh
GODOT=/path/to/godot tools/run_tests.sh ai save  # just some suites
tools/run_tests.sh --verbose ai                  # every step and suite line (default: failures and one summary line)
GODOT=/path/to/godot tools/run_tests.sh  # everything (long: prefer CI)
```

The full run takes a long time on this PC; run only the suites your change touches and let CI run the rest.

GitHub Actions (`.github/workflows/tests.yml`) runs the same script on every
pull request and every push to `main`, with Godot 4.7.2 downloaded and cached.
A suite that hangs is stopped after 15 minutes (`SUITE_TIMEOUT`; 50 minutes for a suite in
`tools/ci_long_suites.txt`) and fails the
run; a failing run uploads the logs as an artifact.

CI runs the suites as twelve parallel shards. `tools/ci_shards.txt` says which suites each
shard runs, planned from measured timings. Every `tests/run_<name>_tests.gd`
is a suite, so a new one needs no list entry: `tools/ci_shards.py` puts it on
the lightest shard until the weekly re-plan. Runners in `tests/engine_off/` are not suites: they
play matches, and no match is played until the footballing brain does (row 233; the dice were
removed 2026-12-10). Move one back to `tests/` when the brain can run it. Before the shards, the `lint` job runs the
static rules that need no Godot (`python3 -I tools/lint/lint.py`, see
[tools/lint/README.md](../tools/lint/README.md): copy voice, colour cues, type roles, sim
boundaries, the autoload compile rule, gdlint) and the dataset, suite-seed, intake-harness and
offline-promise checks; a rule that only reads source text belongs there, not in a suite. One
more job runs the export-data and harness self-test once (`EXTRAS_ONLY=1 tools/run_tests.sh`).
The required check named `test` is the last job and passes only when lint, every shard and
that job did.

Run only the suites your change touches while you work; CI runs the rest.

**Pull requests run the suites that cover their files.** `tools/select_suites.py` finds, for each suite, the
scripts and scenes its runner and test file name (by `res://` path, scene reference or `class_name`), and a PR runs
the suites whose own files name a changed file, plus a smoke set (`chronology`, `career_ui`, `ratings`). It does not
follow what a named script calls in turn: that wider net is the full wall, which every push to main runs.
`data/`, `project.godot`, the harness (`tests/functions_ran.gd`, `tests/tap.gd`, `tools/run_tests.sh`), the workflow,
an autoload, a deleted file or any file type it does not follow runs every suite. The plan job prints the selection in
the run summary, and `tools/test_select_suites.py` guards the rules. To try a selection without a PR, start the Tests
workflow by hand with `changed_files` set.

**Every test function runs.** A suite calls each test through `_t("_test_x")`
(`tests/functions_ran.gd`) and ends with a line such as "Draft tests: 20 of 20
functions, 7901 checks, 0 failures". A `_test_*` function that is never called,
or that makes no check (an empty loop, an early return), fails by name, and
`tools/run_tests.sh` fails a line that is "functions short" or has no function
count. There is no shared count file: a PR that adds a test edits only its own
suite. (This replaced the check floors on 2026-10-18, test suite audit section 4.)

**Screen wrappers.** `tests/screens/` holds one file per screen with its buttons by name (`main_menu.gd`, `new_career.gd`, `club_pick.gd`, `interview.gd`, `preseason.gd`, `hub.gd`, `match_preview.gd`, `match.gd`, `press.gd`; the shared waits and taps in `screen.gd`). A suite preloads the screen and says what the coach does: `await MainMenu.new_career(self)` taps New career and returns "" when the tap landed, as `Tap.tap` does. A renamed button is fixed once, in its screen's file. The route screens came first (director, 2026-12-02); other screens join as suites move over.

**Taps and seeds.** A test that stands for a player's tap uses `tests/tap.gd` (`await Tap.tap(button)` returns "" when the tap reached it). It sends a touch at the button's place on screen, so a covering sheet or an off-screen button fails. A test that starts a season sets `GameState.replay_seed` first: a clock seed makes a different match every run (ROADMAP §0.4a, proof practices). Every suite that starts a season or draft sets `SUITE_SEED` (a `const` in the suite, 2027) as `GameState.replay_seed` in `run()` and resets it to 0 before the summary line (C15). A suite already deterministic another way (explicit `MatchSim` or `Draft` seeds) says so in one line, `## Seeded by design: <why>`; `tools/check_suite_seeds.sh` runs with the dataset checks and fails, naming the suite, if a suite has neither. If a seeded suite fails, fix the code or report it to the suite's owner, do not edit the check to pass.

### Which suite covers what

Pick the suites for the code you changed and run just those (`tools/run_tests.sh <suites>`).

| Suite | Covers |
|---|---|
| `draft` | The League Draft model: cap, snake order, rival picks, pick log |
| `draft_ui` | The draft screen's layout and state: containers, widths, rotate and resume |
| `load_flair` | The load screens: logo and set shot on every wait with a line, the logo file named in one place (GameLogo) and marked a stand-in there, the ball's flight, Reduced motion, the boot splash, the rollover's beats changing nothing |
| `intake` | The National Draft model: the 2026 class, projection, draft night (part one of `tests/test_intake.gd`) |
| `intake_2` | A career rolled through its off-season (part two) |
| `intake_3` | Class tiers, retirement talks, custom prospects, panel fit lines (part three) |
| `intake_4` | The real 2026 lists and opening picks, generated traits, tied rookies (part four) |
| `intake_ui` | The National Draft on the shared draft screen: by taps, pass and pick for me, the pick order (part one of two) |
| `intake_ui_2` | Part two of intake_ui: draft night, the trade-picks sheet and the full list before and during the draft |
| `predraft_card` | The recruiting panel's "Before the draft" card on a fresh career, by real taps: after the press interview and before the first pick, straight after the club tap when no interview is due, never twice after backing out and reloading, none on the League redraft |
| `rookie_list` | The rookie list: the National Draft fills the senior list (38), the Rookie Draft after it fills six rookie spots, upgrading a rookie, old saves, both lists on the list screen, real taps on the sheet and the upgrade (part one of `tests/test_rookie_list.gd`) |
| `rookie_list_2` | Part two of rookie_list: the mid-season pool after the off-season, real lists and their rookie categories, the 44 rule, youth-only careers, and (row 64) every prospect the National Draft passed over gets his rookie list chance |
| `opinion` | The opinion engine (Opinion.gd, relationship overhaul Phase 1): the permanent part and the live fading marks, the marks file, older relations maps, club moves, Trust as its older name, story card moves and scars, every club's left-out marks after a round, morale drift, the save round trip |
| `relations_wiring` | Relationship overhaul Phase 1 wired together: leaders about four or five a club, temperaments sizing drop marks and their fade, a drop, a backing and a trade reaching the men tied to him at that club (every club), the selection preview giving the moves the round applies, a broken promise costing Respect and no Authority |
| `factions` | Relationship overhaul, factions: unhappy players standing together by grievance and temperament at every club, pressure to a demand and an ultimatum, meeting, refusing or breaking up a group (opinion, Respect and Authority, Togetherness, the leader's trade ask), rival coaches answering by their standing, morale settling lower, the demand cards on the leader, the profile line, season end and the save, and a season played through |
| `ambitions` | Relationship overhaul, ambitions and Council-faction wiring: every club's players hold ambitions picked by facts and temperament, progress each round, met ones lift opinion and Respect, soured ones feed the fringe faction and a trade ask, injury lapses one, a contract signed or a leadership group missed, the profile words; two council members clashing on one card (+4, -3, or your own way); a restless line or development coach withholding his man-management and seated on the leak, board and faction cards; council sway on a faction; the season's climate; a season played through |
| `sir_doug_round` | Sir Doug Nicholls Round: Round 11 is marked, a club with a bye in it marks it the next round, a design slot per club ("none"), the record survives save and reload, old saves, the fixture page and match card on a 390-wide phone |
| `own_prospect` | Row 64: the prospect you create (Alastair McNeil) in the first National Draft in both starts, the news lines of his career, the marks on his draft row and profile |
| `plays_like` | "Plays like: <real AFL player>" on every draftee: position, height, rating spread and level each decide it on made-up players; 500 generated prospects name 40+ real players of their own position and level, never themselves, the same after the lists age and on reload; two real players with one name are told apart by club; a league with only a players file has a pool and an empty pool shows no line; the line on the scouting list and the National (with My list), League, Rookie and mid-season draft screens on a phone after real taps |
| `league_news` | Row 76: the premiership item's flag-history sentence (first ever, back-to-back, a 10+ year wait) from the honour roll and the sourced pre-career flags, its front-page standfirst, and a seeded season played through (the sentence true) |
| `draft_preview` | The draft preview in the finals news (row 165, DraftPreview.gd): filed once after the finals' first week, ten different men of the class, every bio true to the man's own DNA and ratings in the game's words, nothing else moved, kept by a save, drawn whole on the news page at 320, 390 and 1280 wide |
| `league_stories` | The round's league stories (LeagueStories.gd): comebacks, blown leads, held-on wins, thrashings, close finishes and injuries each fire on the match's facts and stay silent without them; at most four a round, biggest first; the same round reads the same; your own headline is never repeated; results unchanged; a real tap at 390 x 844 opens the front page with the story |
| `expansion` | Tasmania in 2028 and Canberra in 2030: entry years, the fixture builder at 18 to 21 clubs, one career from 2027 to 2030 (part one of `tests/test_expansion.gd`) |
| `expansion_2` | Real 2026 lists played without you to the 2029 National Draft, Canberra taken, on into 2031 (part two) |
| `expansion_3` | A Club Forge club entering with the career, League redraft careers, Tasmania taken at the 2027 National Draft (part three) |
| `expansion_package` | How a new club builds its list: state-league signings, early picks, the traded pick, out-of-contract signings, sign-on money, the Canberra choice, the approach card, premiers picking last (part one of `tests/test_expansion_package.gd`) |
| `expansion_package_2` | A new club's build saved and loaded mid-way (part two) |
| `expansion_package_3` | Saves made before the package existed: before and after 2028, Canberra kept (part three) |
| `finals` | The wildcard finals bracket, extra time, draws |
| `season_rules` | Season rules by year (legacy mode): the 1990-2025 table, each past year's fixture (14, 15, 16 and 18 clubs, a bye every round at 15), the final five, six and McIntyre eight played to a premier with the real years' pairings, a drawn final replayed, the Grand Final's venue, no Gather Round before 2023, and the 2026 league's fixture and finals byte-identical to before (golden digest) |
| `real_fixture` | Real fixtures (Legacy mode L6): every season 1990-2026 loads from data/legacy/fixtures.csv, a season of the year's real clubs plays its real rounds at their real grounds (2015's unplayed Adelaide v Geelong included), the real Gather Round, a season whose clubs differ (Fitzroy surviving) draws its own, the real 2026 with its Opening Round and round names, a 2027 season's fixture unchanged (golden digest), a real season played and saved, a 1990 career rolled to 1997 picking up each year's real fixture, and a career whose clubs differ drawing its own |
| `gather_round` | Gather Round: one of rounds 3 to 7 at the host grounds, the home edge only at a club's own ground, the odd-count bye, its name in the fixture, hub and match, a live round across a save and load |
| `save` | Saving and loading a career, including old-save migrations and the safe write: a failed or interrupted write never loses the career, and a failed swap leaves the newer save readable |
| `chronology` | 2026 is history, careers start in 2027, and every system agrees |
| `dataset` | The career's dataset (Legacy mode): GameDB loads the chosen set, the save keeps it, clubs by year (who plays each season, era names, grounds and codes), and the 2026 load, real-lists opening and seeded season match golden fingerprints from before the choice |
| `legacy_start_2020` | The 2020 Legacy start: the set loads (18 clubs rated on 2019), a Richmond career replaces Damien Hardwick, every club has its real coach and captain, the hub season's clock, and the 2020 season rolls into 2021 |
| `legacy_2020_long` | Nightly: the seeded 2020 Richmond career skips and rolls every season from 2020 to 2028, no end year |
| `career` | Games, goals and club stints across a dynasty |
| `coaches` | The coaching world: six jobs a club, records, grades, the Staff screen, the coach board, watchlist, signing a coach out of work, approaching a rival's and making room in a filled job, and rival clubs doing the same (sideways moves, making room) |
| `coach_market` | Coach moves, hiring, sackings, retirements, assistant contracts |
| `coach_pathway` | Retired players becoming coaches, and the record they carry |
| `coach_effects` | What coaching does: teaching, tactics, man-management |
| `career_ui` | Main menu and save flow, Back, the Hub, Training, selection and trade screens, at 320, 360 and 430 wide (part 1; parts 2-7 are `career_ui_2` to `_7`) |
| `full_route` | The whole route end to end by real taps through the screen wrappers: main menu, New career on the Real 2027 lists, a club, the press interview, the pre-season simmed to Round 1, Play match, the preview, Skip to full time, Continue, and back on the hub with Round 1 on the ladder and Round 2 ready |
| `user_flows` | The critical journeys by real taps through the screen wrappers, each re-read from the save on disk: Continue (and an unreadable or missing save), New career over a saved one, Sim the week, Back from the preview, Back from the pre-season, leaving and deleting a career from Settings; F-055 path 3, one hub after a restore from the hub (part 1; part 2 is `user_flows_2`) |
| `user_flows_2` | User flows part 2: season end through Season review and the National Draft into the next season, the sacked coach's held draft; F-055 path 1, one hub after the review's draft |
| `ui_motion` | Menu motion: tokens, hardened helpers, sheet_in, fill_bar, the result sheet on a win and a loss, Reduced motion, real taps during the rise and a land |
| `premiership` | Row 170, the premiership ceremony (Full goosebumps): who gets one and what it says, its beats in order and its time to the final frame, the final frame for all 18 clubs and for a Club Forge club at the Forge's longest name (premiers or beaten) at standard and largest text, a tap jumping to the final frame, real taps on Continue, Back, Reduced motion, shake off, the cup before a farewell, full time still after it, another club's flag, the hub's sim path |
| `potential` | Potential (POT) rules, rehab years, draft pedigree |
| `ratings` | The overall rating model |
| `attributes` | The one attribute list (scripts/sim/Attributes.gd) every screen reads, each attribute once in every list with the labels the screens show, and the one OVR door (Rating.ovr) returning every real player's stored OVR unchanged |
| `ai` | Rival clubs' drafting and selection |
| `training` | Training plans and the stat guide; the stat focus (row 97): once a season, the lock, unlock at rollover, old saves, a club move, real taps at 390x844 |
| `selection` | Team selection and named sides |
| `matchup` | This week's opponent facts |
| `matchday` | Match-day wording: the feed, quarter breaks, full time, the match screen |
| `roles` | Roles, wings, taggers and rucks as real jobs |
| `injuries` | Injury rates, durability, healing, and played v simulated parity |
| `awards` | Brownlow, Coleman, best and fairest, All-Australian |
| `achievements` | The 100 achievements (club and coach) |
| `contracts` | Contracts, free agency and trades (seeded: a clock seed once made the pick-limit check flaky) |
| `era_money` | Legacy money (row 142, L3): GameDB.era_rule reads data/legacy/era_rules.csv; a 1990 career shows the $1.5m cap and 1990-dollar contracts, minimums, offer steps and club budget; 2026 on scale by exactly 1; the off-season's salary cap news line (P-55), over three off-seasons of today's career and a 1990 one |
| `recruit_promises` | A promise that wins a free agent (RecruitPromises.gd): games, his position or the captaincy, what each is worth to him, a man who would refuse hearing you out, kept and broken at every club, the costs, the half-price word, rivals promising, the captaincy and counting-the-rounds cards, undo and the save |
| `recruit_undo` | Undo for a delisting, a free-agent signing and a re-signing (row 119): exact restore of list, cap, contracts, pool and news; an unsettled offer has none (part one of two) |
| `recruit_undo_2` | Part two of recruit_undo: newest first, gone once the national draft starts or after a reload, a real tap on Undo at 390 x 844 |
| `league` | The two difficulty dials (saved, old saves mapped, trade bargaining) and the league news feed |
| `club` | The board, morale and the weekly event card: the season, its end card and the weekly events (part one of `tests/test_club.gd`) |
| `club_2` | Backing a player, promised games and selection talks (part two) |
| `club_3` | Firsts, board patience and confidence, team form, the Coaching hub (part three) |
| `story` | The week's story cards: the deck's checks, cooldowns, arcs, trust, ten seasons of repeats, the save round trip, cards never moving the dice |
| `nameink` | A player's name in running text wears his club's ink: the index from the lists, the markup, every club's ink readable on dark, the match feed and goal rows carrying both clubs' colours |
| `match_game` | Legs and rotations, match moments and calls, the rival coach, key match-ups, Play through by job |
| `set_shots` | Set shots (row 77): a closer set shot converts more than a longer one, the set-shot share rises toward the real 55% and the score a team holds; the shot log the balance harness reads has every shot and goal |
| `mid_intercepts` | Row 89: the taker is the other side's midfielder; on seeded matches midfielders intercept near the real 2.5 a game and scores stay real |
| `pressure` | Pressure acts and the team Pressure Rating |
| `workload` | Workload across the campaign |
| `fitness` | Season conditioning: each plan's curve, the high-performance department, late changes, AI plans by phase, the save, the plan screens in words and real taps |
| `preseason` | The pre-season: blocks, load and focus in words, the fitness base handed to the season plan, development inside the season limit, AI clubs by the same rules, its own dice, old saves, and the stops by real taps on a phone and a PC |
| `match_visual` | The live match view is presentation only (PitchView, MatchDirector, MatchMotion) |
| `league_balance` | Smoke checks for the balance harness in `tools/balance` |
| `calibration` | The engine against real 2026 numbers (seeded matches) |
| `back_carries` | Back-zone carrying (row 92): the back zone's role weights, the defender leading it |
| `state_leagues_data` | The VFL, SANFL and WAFL 2026 files in data/state_leagues/ (row 128, step 1): schema, pinned counts, AFL links to real ids, no AFL man as a state man, one side per AFL club, 30 senior men per list, the 2026 ladders and finals |
| `state_leagues_gamedb` | GameDB loads the state leagues (row 128, step 2): 3 leagues and 42 clubs from the 2026 set, the AFL load exactly as without them, no state leagues for a set without the key, club lookups for state codes, state men shown under their real names, mature-age recruits' VFL clubs from the data |
| `sacked_state_job` | An AFL coach sacked at the season's close is offered one job in each state league beside the AFL jobs (row 128), none once his last go is used too; the job taken by a tap; the old club left with a full staff; the rollover and the save; a strong state season's AFL letter, never from a club that sacked him, then the way back story and his whole AFL record. Seasons are finished without the match engine by tests/made_season.gd |
| `last_climb` | One last go in a state league for an AFL coach sacked with no second chance (LastClimb.gd, row 128): one job in each state league near its foot and none in the AFL, who gets none (his go used, or too old), the page by taps with the heirs and back, an heir taken instead, a strong season that isn't enough, the premiership that brings an AFL letter with no second chance, once only, the sack that ends it there, and a coach with a second chance unchanged. Seasons are finished by tests/made_season.gd |
| `state_seasons` | The state leagues' seasons beside the AFL (row 128): state men rated from real 2026 stats and below the AFL, the real 2026 VFL, SANFL and WAFL draws in their AFL weeks, the quick result model, a whole state season to its Grand Final before the AFL's, a later year's shuffled draw, reserves sides picking the AFL club's men outside its last side, a career's weeks with the AFL lists untouched and the state leagues' share of the week, the save and an older save |
| `state_career` | A career at a standalone state club (row 128): the start from the Forge with the AFL lists and no club of his, only the 24 standalone clubs taken on, his side's matches played in full and the rest quick, each man's games, the state board's verdict, the AFL letter taken and declined, his men ageing and the lists topped up at the rollover, the lists saved, the sacking with one reprieve and offers from low clubs |
| `state_screens` | The state league screens (row 128): the start on the year step keeps an old save until Take, Choose your club's three league tabs and the club's sheet (Back and Android Back close only the sheet), Take saves and opens the State Hub, Sim the week, the Ladder, List, News and Club views, Continue and the PC width, the AFL letter taken and declined, the offers after a sacking (the old club's season, the new job, its colours) and Retire to his career's record |
| `balance` | A long-career guard: three seasons must not inflate the league |
| `decision_scenes` | The in-match calls (tired, duel, hot, momentum, set shot) opening on a vignette scene: real players in their own kits, ball only at a palm, sheet frames in range, text card with vignettes off, a real tap on the call |
| `weather_look` | The weather and the time of day in the match scenes: no wind lines over the grass (flags and the big screen's arrow follow the breeze end), a match's day, twilight or night slot by its ground's real 2026 share (stable per match, Grand Final by day, a hot day never at night, closed roof lit), the night look pinned as it was, a hot day's grade, turf and shadow apart from a mild day's by set margins, and the same seed playing the same match under every sky and weather |
| `assets` | The art and music as shipped: figure-sheet frames against the layout, vignettes playing their moves through, banners, music files, levels and the player |
| `keyboard` | The phone keyboard on every screen with a text field: the window loses the keyboard's height (phone on its side, upright, tablet) and the same field keeps the focus and its text; text arriving the way the engine's web keyboard sends it fills the field and filters the list (the web export's keyboard preset is the `export-presets` lint) |
| `international` | International prospects: one or two per generated class over 150 seeded years, never none or three, from seven countries; names from their own country's lists; raw but high-ceiling ratings shaped by their code; one drafted, kept across a save and a season rollover; an old save loads |
| `namelink` | A player's name opens his profile: real touches at 390x844 and 1280x720 on the Training header, a row's Profile tap and a name in the week's news; a drag that starts on a name still scrolls; Back closes the profile and leaves the screen as it was. |
| `nav_economy` | Weekly facts within two taps of the hub, the overflow walk at every text size, long-press football words, hub search and shortlist, the Sim the week standing orders |
| `trainrep` | The monthly training report: the block snapshot, a known riser with his stats, the retraining list matching the Training menu's own (and the club's two-project limit), an old save, and real taps on a phone and a PC (open, a name, a retraining entry, Close, Android Back) |
| `match_story` | The match makes the story: the hero is the winners' best by goals, disposals, tackles, clearances and clutch late goals; every reason traces to a number in the result; one record per match of yours persists through save and load and Sim the week; an old save loads; the Summary shows the story above How it went on a phone and a PC |
| `key_duels` | Key forward v key defender (row 94): the key-forward target share; contests per duel on seeded matches; every logged mark is a mark event tagged to that forward, against the man the log names; the full-time line's "N marks from M contests" and its beat / held reading are the log's and the verdict rule's |
| `coach_arcs` | The coach's career arcs: all fourteen catalogue arcs pass the deck's card checks; phase 2's club changes: a rival's offer taken (poached) and a sacking each move the coach to another club at the rollover, the other club's coach or his own assistant takes the job he left, the career record (every club, its chairman, every season and player) carries on and persists through save and load with the move pending or made, the way back, the old-club reunion and the assistant arcs trigger, progress and resolve; arcs start only from real game state (a board below 40 by round 8, a trade request); every beat dealt comes from an active arc and is the week's big call; the state persists through save and load and an old save loads empty; a 10-season Sim-the-week career (three on CI; COACH_ARCS_SEASONS overrides) writes its story log to tests/output/coach_arcs_story.txt (not committed) |

By area:

- `MatchSim.gd`, `MatchNotes.gd`: `match_game`, `matchday`, `roles`; add `pressure` for pressure changes. `calibration` and `balance` only when you changed scoring or ratings (they are the slow ones).
- `UiKit.gd` or any screen: `career_ui`, plus that screen's own suite (`draft_ui`, `intake_ui`, `matchday`, `match_visual`).
- The draft, prospects or potential: `draft`, `intake`, `potential`, `ai`.
- Contracts, money or trades: `contracts`, `era_money`, `recruit_undo`, `save`.
- Anything stored on a player or a club: `save` as well, so an old career still loads.
- Coaches and staff: `coaches`, `coach_market`, `coach_pathway`, `coach_effects`.

More suites, A to Z (one line each from the suite's header comment):

| Suite | Covers |
|---|---|
| `access_matrix` | The access matrix in docs/security/authorization.md, one row per cell (local player, sacked, career-over), plus object, field, transition and blocking-state rows, a ratchet over autoloads, main scenes, screen keys and boundary hooks, and current plus expected-fail rows for F-060 and F-061 |
| `club_eras` | The named eras of every club (ClubEras.gd): great, terrible and near-miss years start and end by one rule at every club, no terrible one is named after a person, no name twice, who made each, its news, save and older saves, the club page and the almanac |
| `draft_ages` | Made-up draft prospects at their real age: draft night, first season and after, passed over, signed mid-season, an older save put right, real players unmoved |
| `draft_classes` | Draft classes by name: named from what the room could see and never from the class's hidden strength, careers kept after retirement, the lasting name, the look back, save and old save |
| `hall_of_fame` | The Australian Football Hall of Fame (HallOfFame.gd): who is good enough, the three-year wait, two players and a coach a year at most, who misses out, your night and what each speech does, what the men you coached say, the coach before your heir, save and older saves, the night's sheet and the almanac |
| `lifetime_kid` | The once-in-a-lifetime kid (LifetimeKid.gd): when he comes, a nameless piece a season from 15, every clue true of him and two more, nothing on him to see before draft night, named and 99 after it, his draft's picks, his price and ask, the question at 25, save and old save |
| `almanac` | The club almanac: a season's page written from the real results, kept across save and load, older saves |
| `archetypes` | The coach's two archetypes (Archetypes.gd): the interview's totals and tie rule, drift, match levers, saves |
| `awards_count` | Awards night's Brownlow count on a phone in portrait: a round at a tap, live, Watch, Pause, Skip |
| `back_nav` | Back on every screen, opened the way a player gets to it |
| `speccy_clips` | The speccies read off footage (assets/oval3d/speccy_pairs.json): both men's clips on every player as filmed and on one clock, no tackle plays one, the ball stays in his hands, or where it spills goes out of them and back on its filmed path |
| `ball_flight` | The ball in the 3D match (BallPath.gd, the brain's ball): kicks take as long as real ones timed off film, one nobody takes bounces and rolls until it stops, a loose ball stops where the match has it, none goes through the fence; a kick is low to a lead, over a man in front, floated or driven to a pack by his leg, scrubbed or high under pressure (director 24 Dec 2026); drawn, it never jumps or stops dead. Plays no match |
| `loose_ball_clips` | The loose-ball moments read off footage (assets/oval3d/loose_ball_clips.json): every man's clip on every player as it is in the file, every key of it, and the ball in his hands from the second the entry gives, but for the time a fumble or a drop has it loose, on the fingers that tap or smother it for as long as the entry says, and on the boot that kicks it, when no hand ever has it too |
| `ball_clips` | Kicks, handballs and marks in the 3D match (Oval3DAnim.gd): the contact pose is drawn on the touch, once; his run falls in with a kick's stride; a kick straight after his mark starts on time; the running drop punt never lurches and keeps the film's own ball and head; the jogging handball (not played yet) is on every man, its ball in his right hand until his left fist hits it |
| `ruck_contest_clips` | The ruck contest read off footage (ruck_contest_win_01, ruck_contest_loss_01): both load on the footballer unchanged, every bone keyed on every frame, their ground paths and the tap agree with the clips. |
| `mark_punt_clips` | The mark and drop punt clip, either foot: on the figures with every key, left as approved by the joint limits, and its catch, ball and ground path agree (Oval3D.PUNT_CLIPS) |
| `behaviour_probe` | The behaviour harness (`tools/balance.sh behaviour`): a position log read, checked and refused by name, and scored into known answers from hand-written logs and tests/fixtures/poslog/ |
| `big_call` | The Hub's weekly "one big call": which beat, press item or approach comes first |
| `body_contact` | Real body contact on the 3D oval (Oval3DBodies): untouched men are drawn exactly as their clips, men who meet part and are pushed, and in a tackle or a speccy (`fixtures/two_man_clips.json`) no head, arm or boot is spun or flicked off its clip |
| `bonds` | Player bonds: seeded by one rule at every club, both sides of a tie, the cap, the fallout of a drop, trade or delisting |
| `brain_centre` | The players' brain at a centre ball-up, the ground, the bodies and the rucks: the MCG and Marvel at their published sizes (a ground with no line, as the SCG, refused by name), the arc, square and circle from the Laws; a legal setup on 200 seeds at each for every man a line places; the ball under gravity, off the turf, losing speed on every hop as it does rolling (a grubber goes on as far as one that only rolls), rolling and still when dead; no man faster than his rated top speed, none turning sharper than real players can (his path bent by at most a 6.0 m/s² sideways push, braking at up to 6.0 m/s² to turn sharper, as Neale running east at 6.1 m/s brakes for 1.0 s before he sets off west) or pulling up harder, each new thing answered 0.7 s after it happened by a man whose run it changes, and running with a man on the move; the world over time, the same twice on one seed; the umpire's throw and the rucks' hit against the reference port; and the winner's tap from his palm, push and body. Its worlds and helpers are shared with the three below (`tests/brain_kit.gd`) |
| `brain_with_ball` | The man with the ball at a centre ball-up: each option weighed in points of the next score (running on, a handball or a kick to each team-mate, a long kick at goal) and the best taken, running on only when it is worth more than giving it off, and rid of it before he is over the line, his Vision deciding only whether he sees the open man; bouncing it at least every 15 m he runs, slower while it is out of his hands, as late as he can, or sooner when a man coming at him would get there with it out of his hands, and a free kick for running too far; a handball harder the further his man is off, meeting him on the run and his alone, now and then going straight to the man on him; how far to one side his kick strays, by his Kicking and who is on him, and how it flies; and a shot at goal in his reach worth what it scores (about the set-shot figures from 25, 35 and 45 m) |
| `brain_without_ball` | Everyone without the ball at a centre ball-up: each man's job from the throw until someone has it, with opposite numbers thinking together so neither side gains; both rucks making their call before the throw goes up, and the man the tap is meant for on the move as it is hit, first to it and running on with it, no tap planned harder than a handball; the nearest man going at the man with it, a man in front with a man of his own to mind only when he is 80 in 100 to have a hand on him before he can answer, the next backing him up only when that leaves them worse off than minding his man, and a chaser dropping off once a team-mate is sooner with the 0.7 s that man must spend first counted in, but never one whose own man has it; a man with another to go at now, or whose own man is given the ball, answering that 0.7 s later, only the Tagger set on him going straight on; with the goal in the runner's range, the nearest back leaving his man to go at him when that leaves them less than leaving him alone, one at a time; a back who reads the play well leaving his man to cut off the kick he reads coming, one at most, an Interceptor ahead of a team-mate, alike at every tier and making more only of what his going brings, never for a shot or when his man would then be the better kick; a mid meeting a loose ball where it will be, or, beaten to it, going at the man who will have it first when that is his own man or he is on his way at him already, whoever is nearer, and else to his own man when theirs are the likelier to have it and that is worth most, none of them with anything new to answer as the ball is taken; a Tagger staying with his man as the tap comes to that man, and going for it himself when his man will not have it first; nobody going in too or blocking when it makes next to no difference who wins the ball, and a block holding its man up, only with the ball within 5 m of them as they meet (Law 18.3.4); a back running with his man; a man running round whoever is in his way and never backwards, and at a loose ball only a step from touching him; and nobody running off the ground |
| `brain_contest` | Men at the ball together at a centre ball-up: who gets there first, a ball two or three reach at once shared by their Contested ball ratings; the tackle, Pressure against Strength 0.7 s after the gather, each man one go and each further one counting less, the man getting it away first by Contested ball against Pressure; a tackler and the man he has pulling up together; a caught man handballing, held with it or spilling it, or penalised for holding the ball once he has had his chance or has it out of his hands in a bounce; solid bodies, two men stopping at shoulder width with nobody listed first gaining; and every ball-up ending in a kick, a free kick or another ball-up |
| `brain_loose_ball` | A man at a ball bouncing or running along ahead of him at a centre ball-up (the director, 25 Dec 2026): the hop he expects of it, over every way up an oval ball can land; waiting for the top of its hop with nobody near and not with a man on his back; tapping it on for himself or onto a team-mate's run instead of being caught with it, his Vision deciding whether he spots the team-mate and his Handballing how straight it goes; the way his hand can and can not send it; one too quick to hold tapped on or let go by; no taking his own tap on before it is out of his reach, down or stopped; a team-mate who would have it back past him still leaves him a tap on; a wing on his way to it who turns out to be first going straight on; and the away side doing just what the home side does |
| `brain_marks` | The players' brain past the first kick, for a world that plays on (`past_kick`; without it a ball-up still ends at the kick): a kick seen coming down where it does; a man on his own marking it; one on one held by Contested marking against 2.34 times the other man's One-on-one, 26 in 100 over the league's own pairings as in the 2026 season; only the man in front going to mark it, a second man making it harder, a Brick Wall better one on one; a spoil coming off away from the man who got to it; under 15 m no mark; over the line out; the man it is for going to where it lands 8 m off line, his own man going to spoil it, a third man only when he reads the play, a forward waiting at the foot of the pack, and nobody answering a kick before 0.7 s; the kicker reckoning with the same chance; and the same passage twice on one seed |
| `brain_dna` | Each man's DNA at a centre ball-up: the match's DNA table, the same for every club; each ball-up DNA's boost in its own moment (Grundy's Ruck 91 at the hitout and his Vision 63 on the ruck's look, Bontempelli's kick 75 sent forward on the move, Walsh's supporting Pressure 87 and block 71); a locked one tried with no boost; a ruck looking for his playmaker first, and for another mid when a man is tight on him; a Tagger set only by hand, only a Tagger, taking 4 off Bontempelli's skills within a tackle and none 20 m clear, his own Pressure 56 on his man; a holder making a more of his DNA's thing by that thing's own pull, measured to 12 for 10 (his 12 in 20 against 10; tools/brain/dna_pulls.gd), a Bronze choosing as a Legend does; nobody first of his side to a loose ball standing off it; the stronger giving less when two bodies meet; and the same ball-up twice on one seed, with or without a Basketball background |
| `brain_rules` | The brain's rules as data (data/brain/): a source on every line, gaps null and named, every position in every phase, each job's own reasons to end |
| `break_talks` | Quarter-break talks (BreakTalks): the dice rules, the sit-down and half-time speech, rival clubs |
| `calls` | The match calls: old calls (main ruck, play-through, rotation) load cleanly and are ignored |
| `career_highs` | Career highs (CareerHighs.gd): a new best said once in the news and once in the match feed |
| `career_tale` | A player's career story (CareerTale.gd): pinned stories, nothing for a thin career, every number traced |
| `coach_tale` | Your coaching career in chapters (CoachTale.gd): a pinned career, nothing for a coach with nothing to tell, every number traced, old clubs and state league jobs, and where it is shown |
| `rival_tale` | Rival senior coaches' careers as stories (RivalTale.gd): three pinned careers, every way a job starts and ends, nothing claimed that the save can't show, the archive keeps how a coach went, and the club page's coach name and past coaches |
| `departures` | How every player left a club, kept for good (Departures.gd): who let him go, for whom and where he went, the words his story and the one who got away say, one real off-season with everyone who left on record, an older save |
| `passed_on` | The kid you passed on (PassedOn.gd, data/stories/passed_on.json): who counts as a star you could have drafted, who you took instead, the papers' words both ways, each star told once, and the card from the player you took: dealt once the next season, each choice a gain and a cost; on two real drafts with made-up honours, and an older save |
| `comebacks` | A player traded or delisted without asking to leave comes back a little hurt (Comebacks.gd): who takes the mark and who does not, its size and fade, the words on his page and in the news, a rival club by the same rule, a signing undone, a new coach, a save and an older save |
| `trade_verdicts` | Who won your old trades (TradeVerdicts.gd): a trade read back from how its players left, what each did for the club that got him, who won, what isn't judged, the journalists' words, and one real trade judged once, three seasons on, with the board's move |
| `club_ties` | What each club thinks of the coaches it trades with (ClubTies.gd): a fair trade and a generous one, a favour returned once and never under the price list, a club you walked out on, how a grudge fades, the job it won't offer, the words, and the save |
| `great_numbers` | A club great's old number (GreatNumbers.gd): one real off-season in which one finishes, the kids it could go to, giving it and leaving it a year, being left out in it, the kid who goes and the one who becomes a great, every other club, the pre-season's page, an older save, and the number a Club Forge player asks for |
| `farewell` | A club great's goodbye (Farewell.gd) and what a real player won before the career (PastHonours.gd): each kind of goodbye, what is said of you and him, nothing claimed that is off the record, one real off-season in which a great finishes, on the wrap and the almanac's page, after a save, and on an older page |
| `career_ui_2` | Career UI part 2 (LATER_PARTS row 2 of run_career_ui_tests.gd): season awards, Back, finals cards, event cards, then new careers to the interview |
| `career_ui_3` | Career UI part 3 (LATER_PARTS row 3 of run_career_ui_tests.gd): the year step, PC and phone layouts, contracts, restoring a save, topping up the list |
| `career_ui_4` | Career UI part 4 (LATER_PARTS row 4 of run_career_ui_tests.gd): every event card fits, the sacked coach's offers, the season review |
| `career_ui_5` | Career UI part 5 (LATER_PARTS row 5 of run_career_ui_tests.gd): the rival board's letter, the ask before a sim, holding skip, skipping a season |
| `career_ui_6` | Career UI part 6 (LATER_PARTS row 6 of run_career_ui_tests.gd): skipping the home-and-away season, with and without the kids |
| `career_ui_7` | Career UI part 7 (LATER_PARTS row 7 of run_career_ui_tests.gd): skip orders, the list tabs, remembered players, the list problem and asking around |
| `characterize_features` | Characterization tests (intake): RealFinals venues and finals-data parity, Potential's pure helpers and the 8-games history rule, the Youth challenge's age rule, and the fixed findings F-044 (foundation rookie is Category A), F-049 (sacked card counts the poor seasons), F-052 (Youth challenge at a new club) and F-053 (Best 23 heading) |
| `clublink` | The club honour board and every club's page |
| `club_decks` | Each club's own deck of event cards: about 25 a club, each valid, a gain and a cost on every choice |
| `office_jobs` | The list manager and head of high performance on the coach market: grade, wage, hiring, poaching, old saves, and what each does (recovery, re-signings) |
| `coach_of_year` | Coach of the Year (CoachOfYear.gd): given when the home-and-away season ends, never changed by finals |
| `combine_screen` | The Combine screen: reached by real taps from the draft room, each test's class best first, search |
| `contrast` | The elevation scale and the automatic contrast test (club colours on buttons) |
| `presidents` | The club presidents (Presidents.gd): one at every club by the same rules, each of the six wants judged on what happened, two misses and he turns, a third sacks you with the goal met, a flag protects you, promises, the vote and the first meeting do what their cards say, a rival coach sacked the same way, an older save, and the coach page and hub. Seasons are staged: no match engine |
| `heirs` | Playing on as your coach's heir (Heirs.gd): the coach's age and his son, the card where the son asks for a job (yes, no, no answer), retiring by choice and at 69, who can take over and at which club, what carries on and what starts fresh, the first-day card, a rival senior coach as heir, the old coach's story in the third person, a state league coach, older saves under way and already finished, and the screens. Seasons are staged: no match engine |
| `club_rivals` | Rivalries a career makes (Rivalries.gd, ClubRivals.gd): two hurts within five seasons make two clubs rivals for good, what counts as a hurt, a star in his prime traded or signing elsewhere, the fixed rivalries keep their history too, the news, your board after a rival's game and a star sold to one, the coaching story and a president's rival, the club page, saves and older saves |
| `old_assistants` | Coaches who worked under you and moved on (OldAssistants.gd): how each exit is kept and what it does to his opinion of you, the news when one becomes a rival's senior coach, the card the week you play him (every way it ended, both answers, a second meeting, no third), his profile, an older save, a save and load |
| `offseason_cards` | The four trade and draft cards (OffseasonCards.gd): the player you tried to trade, a rival's unhappy star and yours, your staff over your first pick, the veteran who rings about the kid you drafted: who gets one, what each answer does, the save and an older one, the Trade tab and the draft page by taps |
| `player_managers` | Player managers (PlayerManagers.gd): who has one, what each kind of deal does to his opinion of a coach, what good and bad terms do to a price, a free agent's choice and a trade request, the words, the talks sheet, undo, an older save, a save and load |
| `council` | The Council (Council.gd): eight seats at every club, agendas, loyalty, signed pitches |
| `inner_circle` | The Inner Circle (InnerCircleScene, row 215): its button on the hub by a real tap, the Council, players, groups and ties it lists against the live systems, tabs on a phone and columns on a PC, Back, nothing changed by opening it, and every line inside the screen at the largest text |
| `crowd` | The crowd knows the score: one seeded match watched to full time on the real match screen |
| `nemesis` | Your nemesis (Nemesis.gd): always invented and never yours, day one, an older save, his senior job and its card, the week you play him (every count, how often, a final), the night he rings, your old job and his, his end, his profile, your coaching story, a save and a load |
| `era_football` | Each season's football by era (Legacy L5): era rows, 2026 unchanged, 1990 and 2010 seasons play their own year |
| `era_rules` | Legacy season rules by year (L4): list sizes, rookie list, Category B, free agency, mid-season draft, bench, sub |
| `family` | Family ties in the bio (data/player_relations.csv): the profile and draft card lines, both directions |
| `family_trees` | Footy families (FamilyTree.gd, FamilyPage.gd): the real families and their words, made-up fathers, sons and grandsons, what a card keeps when a man goes, an older save, no made-up brother where the real family is known, the almanac's Families tab and the sheet by real taps |
| `fend_off_clips` | The don't argues read off footage (assets/oval3d/fend_off_pairs.json): both men's clips on every player as filmed and on one clock, no tackle plays one, the palm is on the chest when the entry says, the ball stays in his hand |
| `first_visit_intro` | First-visit intros on the main screens: each opens once, "Got it" closes it, tips off opens none |
| `foot_plant` | The 3D match's foot plant (Oval3DAnim) on men walking, running, backing off and side-stepping: no knee jumps or bends backwards, a held foot stays put, both feet take their turn; a man sent back the way he came does not jump, or hang on one leg as he pulls up |
| `form_marks` | Form marks on Team selection: the three worst- and best-form players in the side |
| `goal_run_moves` | A run of goals against you offers two football moves, each with gain and cost, neither called better |
| `ground_seats` | Every ground's instanced seats keep the shared seat rule (tools/grounds/seat_rule.gd) |
| `international_dealt` | An international's own story cards can come up in his first season |
| `international_tap` | An international player's story card on a phone, by real taps |
| `kick_range` | Kick range: the receiver is within the kicker's reach on every match path |
| `lead_mark` | A key forward's uncontested mark on the lead (Oval3D.LEAD_CLIP): the clip loads on the footballer and plays once, the joint limits leave it as approved, the ball meets both hands overhead and stays in his left, and its ground path fits |
| `legacy_2000` | The 2000 Legacy start: real 2000 lists rated on 1999, coaches, captains, a seeded career |
| `legacy_2000_long` | Nightly, part 1: a seeded 2000 Geelong career rolls to 2014 (Gold Coast 2011, GWS 2012) and saves |
| `legacy_2000_long_2` | Nightly, part 2: loads part 1's 2014 save and rolls past 2027, no end year (run part 1 first) |
| `legacy_2010` | The 2010 Legacy start: a real club and list rated on 2009, its real coach, the season played |
| `legacy_2010_long` | Nightly: a seeded 2010 Carlton career rolls past 2027 (Tasmania 2028), no end year |
| `legacy_lore` | Each past season true to its era: ground names of that season and the like |
| `legacy_players` | No real player goes missing or is axed early in a Legacy career |
| `legacy_rollover` | Legacy rollovers (LegacyRollover): a seeded 1990 Fitzroy career drafts the real class and rolls into 1991 |
| `list_turnover` | Every list turns over, the coach's included, over ten seasons on today's and the 1990 lists |
| `loop_clips` | The 3D match's walk, jog, sprint, backing-off and side-step loops: each has every key its file has, closes on itself, nothing jumps as it comes round, no boot is thrown across in one picture |
| `matchday_breaks` | Every break fits its sheet: three pairings at a PC and a phone size, each break of the match |
| `match_flow` | Match flow: stoppages come from locked contests, shorter and more numerous chains |
| `match_marks` | The oval marks the call: corridor shade and contest ring in the side's colour, under the players |
| `match_motion` | How the live match moves at phone size: motion limits and the coach's calls against Balanced |
| `medical_panel` | The concussion medical panel: five concussions in five years forces a medical retirement check |
| `merger_cut` | After the Fitzroy merger you pick who goes from a list over the era's spots |
| `midseason_draft` | The under-18 carnival week and the mid-season rookie draft (MidseasonDraft), across save and load |
| `milestones` | Milestone games (Milestones.gd): found at the right game, recorded once, kept by a save |
| `newsfront` | League news as a front page: a lead story, secondary stories and grouped briefs |
| `onboarding_walk` | Onboarding walked on genuinely fresh saves with full onboarding on |
| `orbit` | The aerial orbit round a ground (Oval3DOrbit.gd), measured on a made-up ground |
| `mark_turn` | The mark, turn and handball in one take: when MatchDirector stages it, and the clip and its ball on the figures (Oval3DAnim.TURN_CLIP) |
| `set_off` | How every man sets off, turns and stops: 36 men with no ball, nobody thrown back as a start ends, no boot he has down sliding as a move ends |
| `owasp` | OWASP Top 10 (2025) pass, no career (intake): shipped export presets, markup escapes, Forge validators, backups carrying objects or the wrong field type, the settings file, ground-pack download checks; current plus expected-fail tests for F-054, F-062, F-063 and F-064 |
| `owasp_logic` | OWASP pass on one seeded career (intake): recruiting refused in season, match XP once across a reload, contract terms clamped, repeated releases, signings and trade accepts refused, the minimum list; current plus expected-fail tests for F-066 |
| `papers` | The pre-season papers: the predicted ladder, the one story they ask you and the three answers |
| `picture_truth` | The picture and the truth never disagree: one seeded match through the real match screen on a phone |
| `planpane` | The break's Game plan, Pep talk and Rotations panes |
| `plan_know` | Plan familiarity (PreSeason.gd): drilling a plan moves it up a step, the off-season fade |
| `player_condition` | Fatigue, morale and form shown as numbers on team selection |
| `ball_carrier` | The man running with the ball in 3D: both hands on it on every size of man from a jog to flat out, standing, through a turn and into a kick or a handball, on the run's own legs, his head out in front and his eyes up; out of every turn at a run, into his run, a kick or a handball, his body goes no further in a picture than his pace allows. Plays no match |
| `guernseys` | The 3D guernseys: home or away, every club's picture, bindings and body cut. Plays no match |
| `player_looks` | Player looks: hair styles and the face overlay, so players don't look like clones |
| `practice` | The pre-season practice match (PreSeason.gd): pairings, sides, what it leaves behind, AI clubs, saves |
| `premade_history` | Pre-made histories: every shipped file fresh against the save format and real lists, plays on and reloads |
| `promises` | Promises.gd: every promise through one door, the coach's record, Respect and Authority for every club |
| `relations_ui` | The relationship overhaul's Phase 1 screens (RelationsView): temperament, opinion, bonds |
| `remembered` | People remembered: the selection drop says what the club remembers about the player left out |
| `old_grudges` | A player brings up what you did to him in an earlier season (Grudges.gd, data/stories/grudges.json): the three cards read only real marks, name the right year, come once and never for a player with nothing on the record |
| `temper_turns` | Good years with a coach lasting (GoodYears.gd), and how a coach changes who a player is (TemperTurns.gd, data/relations/turns.json, data/stories/turns.json): each of the eight turns at your club and a rival's, the odds, once in three seasons, room for a Leader, the previews, the eight cards, a real season's close, a save and a load; no match is played |
| `new_dilemmas` | The first new dilemmas (PlayerCalls.gd, CultureCrisis.gd): a dropped man's mate, a blue on the bench, a veteran told about the twos and what he decides, the culture crisis from spark to verdict; no match is played |
| `documentary` | The documentary crew (Documentary.gd): whose turn it is, the offer, each private scene and its answers, the one cut, what the show does when it goes on TV, a rival's year, saves; no match is played |
| `feuds` | Two teammates who can't stand each other (Feuds.gd): how it starts, grows and ends, the "him or me" card and its answers, rival clubs, trades closing on a promise, saves; no match is played |
| `standoffs` | A star who won't train until he is paid (Standoffs.gd): who and why, the card and its answers, rival clubs, the walk back in, the trade he asks for and what his new club pays him, saves; no match is played |
| `player_books` | Retired players' books about the coach they had (PlayerBooks.gd): what is kept when it happens, who has a book in him and its tone, an invented man in his own words and a real one never quoted, when it comes out, his mates, the card after a bitter one, a rival coach's, a save. Careers are staged: no match is played |
| `sons` | Sons who remember how you treated their dads (Sons.gd): what is kept when a dad leaves, where his son starts, who won't nominate, the two cards, dads of this career first, a real draft, an older save |
| `rival_read` | The rival coach read (RivalRead.gd): the Assistant's report and break sheet match what his calls do |
| `rowgap` | A number sits next to the name it belongs to |
| `save_release` | Release engineering for saves: a frozen fixture for every save version written |
| `score_clock` | The score and the clock never leave the match screen on an upright phone |
| `economy` | Every club's money by the same rules: rivals' department splits and what they drive, fines, save and load |
| `club_money` | Club revenue, the soft cap and its tax, coach wages, paying over a coach's ask, the Budget tab and the offers |
| `scouting_list` | The scouting list: add and remove, the cap, a listed prospect's read narrowing faster |
| `scroll` | Scrolling never fights the player (no sticky bar or jump back up) |
| `second_tier` | The real second tier by season (Legacy L7, SecondTier); a 2026 career unchanged |
| `stats` | Season stats: the hub's button, every section and the numbers behind them |
| `story_culture` | Nightly: Melbourne's season with culture's effects on and off, four seeds each, plus the growth arm |
| `team_familiarity` | Team familiarity: the 2026-11-09 rulings as numbers, every way onto a list, every club, the save, the screens |
| `temperament` | Player temperaments (Temperament.gd): the data file, one or two per player that never clash, stable |
| `text_size` | Text size (Standard, Larger, Largest) through UiKit.px, kept in the settings file |
| `tipping` | The papers' tipping panel (Tipping.gd): every tip from the match's facts |
| `traitlink` | A trait's name explains itself: hover tooltip, a real touch on a phone |
| `weekly_checklist` | The Hub's weekly checklist (WeekChecklist.gd): jobs read from real state, ticked when done |
| `year_events` | The league's real year events 1990-2026 (Legacy L10): valid story cards fired in their real seasons |

To run suites one at a time, from the repository root:

```sh
# Registers class_name scripts and imports the bundled fonts on a fresh clone.
godot --headless --path . --editor --import

godot --headless --path . --script tests/run_draft_tests.gd
godot --headless --path . --script tests/run_draft_ui_tests.gd
godot --headless --path . --script tests/run_intake_tests.gd
godot --headless --path . --script tests/run_intake_ui_tests.gd
godot --headless --path . --script tests/run_finals_tests.gd
godot --headless --path . --script tests/run_save_tests.gd
godot --headless --path . --script tests/run_career_tests.gd
godot --headless --path . --script tests/run_coaches_tests.gd
godot --headless --path . --script tests/run_career_ui_tests.gd
godot --headless --path . --script tests/run_potential_tests.gd
godot --headless --path . --script tests/run_ai_tests.gd
godot --headless --path . --script tests/run_training_tests.gd
```

The intake suites cover the 2026 draft-class file (77 prospects: unique ids/
ranks/aliases, role validity, projection band, ruck cover, valid tied-club
tags), the projection maths (rank taper, date maths, idempotent re-projection),
the reversed-ladder intake flow (one order every round, truncation when the pool runs
dry, extra rounds until lists are full, passing, Pick for me, capped-club skips, contiguous logs), and the full rollover (year
advance, list merges with jumper numbers, ageing + retirement bounds, the
generated 2027 class, determinism, and reset restoring the pristine 2026
data). The UI suite runs the shared DraftScene in intake mode across the same
ten viewports. The finals suite checks the bracket opens straight after
round 24, that a qualifying club plays every final live through the same
prepare / quarter-by-quarter / finish path the match screen uses (nothing is
recorded mid-match, each week records the right number of matches, the
higher seed hosts every final but the Grand Final, which is always at the
MCG, where only an MCG club has a home-ground edge, in either slot), that
simming the series still crowns a premier,
that a level final goes to extra time (one siren, a fifth period, the tie
broken) while a home-and-away draw stays a draw, and that the finals status
(alive / week off / knocked out) and outcome line are right each week.

The career suite checks career records against the match results
themselves: one season (finals included, every club), three seasons in a row,
a star changing clubs (two stints), a save in Grand Final week and reloads
before and after the close and the rollover (never counted twice), career
draftees' draft keys (potential unchanged, first season counted from zero),
the 2026 dataset (every player known, totals equal their stints,
`p["history"]` untouched) and older saves (loaded, nothing invented, the
seasons they played marked unknown, tracked normally afterwards).

The save suite reloads a career at every stage (mid-season, mid-draft, mid
national draft, second season) and checks it is the same career: the next
round replays identically after loading, training survives, shared player
dicts stay shared, generated draft classes come back, a half-played live
match is never saved, and a file from another save version is ignored. The
career UI suite drives the main menu (Continue, Settings, the New Career setup
and its confirmation)
and the back button on the hub, ladder, a live match and the menu.

The potential suite checks every player and prospect has a POT (generated
ones within the position caps), recent history flags the injured stars for a
rehab year that closes most of the gap at the first rollover (and only
because of that history), a young top pick gets a higher ceiling than the
same player as a rookie listing, growth never passes POT, training is cheaper
below POT, earlier picks carry more POT, and POT, history and pedigree
survive a save (older saves get POT filled in).

The AI suite runs all-AI career drafts (every club two or three rucks, no
club hoarding good rucks while another has none, the best ruck and an elite
player in round one), checks the national-draft AI prefers potential, and
plays rounds to check rivals with room to grow train after games, never past potential,
and never with your players' XP.

The training suite checks the Position plan trains most of the list after a
game (a ruck only ruck stats), Manual is no longer a plan (cut 2026-11-03), a single-stat focus touches
only that stat, switching a player's or the club plan spends banked XP at
once, a player's own plan beats the club plan, plans survive a save, and every
stat has a full guide entry. A player takes one stat
focus a season (a second pick refused, still locked after a reload), it takes
about a third of his training, the next season unlocks it, an old
`focus_<stat>` plan becomes his focus, a club move clears it, and real taps
pick and lock one on a phone. The career UI suite also checks the one-time
training intro, the stat guide (and Back closing it) and the plan picker.

The achievements suite checks all 100 achievements (two per club, Fitzroy and
the Club Forge club included, and 56 for the coach) unlock exactly on what the
season recorded (`tests/run_achievements_tests.gd`, part of
`tools/run_tests.sh`).

The league-balance suite smoke-tests the competitive-balance harness in
`tools/balance/` (seeded career draft reproducible, seasons replay exactly,
a +10 OVR list beats +0 on identical seeds). It asserts no balance target;
the full drafted-league measurement is a manual run described in
`docs/LEAGUE_BALANCE.md`.

`tools/check_export_data.sh` (also run by `tools/run_tests.sh`) guards the
exported build's data path, which the editor and the suites above never see:
every `data/*.csv` must use the `keep` importer, and a real exported `.pck`,
run on its own, must load every player with an age and date of birth
(`tests/export_data_check.gd`). A CSV left on Godot's default translation
importer is silently dropped from exports.

Every runner points saves and settings at `user://test_*` files and turns
autosave off, so running the tests never touches a real career.
`tools/run_tests.sh` also gives each run its own user data folder (a temp
`XDG_DATA_HOME`, removed afterwards), so two runs at once - two worktrees,
two branches - cannot overwrite each other's test saves. Running a single
runner by hand still uses Godot's normal user folder.
`python3 tools/intake_harness.py` checks the draft-class CSV (header, ranks,
names, positions, heights, birth dates, under-18 stats) without Godot.

Both runners exit nonzero on failure. They use the shipped GDScript, not a
Python/JavaScript reimplementation.

### Adding a suite

1. Write `tests/test_<name>.gd` and a runner `tests/run_<name>_tests.gd` (copy a small one such as `run_league_tests.gd`, which points saves and settings at test files). Copy `_check` and the two-line `_t` with it, call each test as `_t("_test_x")`, and end `run()` with `print(Ran.line("<Name>", self))`.
2. Add a row to the A to Z table above.

That is all: `tools/run_tests.sh` and CI find the runner by its name. `python3 tools/ci_shards.py` shows which shard CI will run it in.

**Check a loop once, and check its size.** A function that loses some of a loop's checks but keeps one still passes, and a `_check` inside a loop over players, matches or list entries reads as many failures for one cause. Check the size before the loop when it could shrink, collect the failures in the loop, then check once.

```gdscript
var twice := []
for p in players:
	if seen.has(p["id"]):
		twice.append(p["id"])
	seen[p["id"]] = true
_check(twice.is_empty(), "No player is on two lists: %s" % str(twice))
```

### Long audits on GitHub (`audit.yml`)

A seeded audit in `tools/audit/` that takes more than a few minutes should not tie up a machine. Dispatch it against any branch:

```sh
gh workflow run audit.yml --ref <branch> -f impl=<name> -f env="KEY=VAL KEY2=VAL2" -f args=""
gh run watch
gh run download <run-id> -n audit-<name>
```

- `impl` is the file in `tools/audit` without `.gd`, the same word you pass to `tools/audit/run_audit.gd` after `--`. `args` is anything the script reads after it (optional).
- `env` is space-separated `KEY=VALUE` pairs the script reads with `OS.get_environment`; values cannot contain spaces. Both are checked before the run starts.
- The run summary shows the last 60 lines of the log; the whole log is the artifact `audit-<name>`, kept 14 days.
- Every dispatch runs on its own, so variants of one audit can go at once. There is a 180 minute limit and a read-only token: the workflow only measures and never pushes or comments.
- It runs the audit script as it is on the branch you pass to `--ref`.
- For a short audit, run it locally: `godot --headless --path . --script tools/audit/run_audit.gd -- <name>`, with `APPDATA=<scratch dir>` on Windows so it does not share saves with another run.

## Balance checks wait (director 2026-11-10)

Checks that hold the sim to a real-AFL number (a rate, share, percentile or
gap over seeded matches) wait for the balance pass in TODO section Z. Wrap
the condition: `_check(BalanceGate.held(cond, "short name"), message)` with
`const BalanceGate := preload("res://tests/balance_gate.gd")`. A miss prints
`BALANCE_DEFERRED| short name` and passes; with `BALANCE_CHECKS=1` it fails.
Checks that guard a rule or catch breakage stay ordinary checks.

## Automated coverage

**Model:** initial rival selections; contiguous global pick numbers and rounds;
reversed and back-to-back snake turns; destination versus original club;
rejected/duplicate picks leaving history and cap unchanged; live position
counts and clamped needs; complete small and real-data league drafts; unique
ownership; equal list sizes and salary caps; taken-player filters and upcoming
pick numbers; fictional generated labels (no numbered placeholders), real-name
mode showing the AFL name on its own, and stable ID-based name resolution.

**UI:** all four draft tabs at 390×844, 844×390, 320×568, 360×800, 430×932,
768×1024, 1024×768, 667×375, 915×412 and 1280×800. Tests check the actual viewport
size, panel/footer bounds, ≥44-unit touch targets, position counts, every filter
surviving resize, no-results recovery, disabled premature season starts and
reopening without replaying AI selections.

The two suites also ran in a Godot **4.7.2 web runtime** during the draft UI rebuild (2026-09-22;
figures from then, not re-run since):
**4,203 model checks** and **1,076 UI checks**, zero failures. Browser automation
added **352 checks**, including actual touch taps to choose a club and sign a
player, opening rival picks, keyboard-controlled dropdowns, rotation with
active filters, draft resume, older-pick pagination and the handoff to the
existing season hub. Additional touch regressions verified swipes starting on
club cards, player info, role badges and draft buttons, plus the rival log:
they scroll without signing players, while a tap still signs exactly one.
HiDPI checks also confirm a 2× phone canvas retains a 390×844 logical viewport.
The web preview runs the game's GDScript/scene files, not an HTML mock-up.

## On-device smoke test

Native Android/iOS exports still need this pass (browser viewport resizing
cannot verify a hardware orientation sensor or OS safe-area values):

1. Start in portrait, choose a club, and check the whole league's opening picks.
2. Tap DEF / MID / RUCK / FWD counters to filter; tap again to clear. Sign a
   player. Confirm your counts/cap and every subsequent rival pick update.
3. Scroll the pool with a finger starting on a player row. It must scroll, not
   accidentally sign someone. Draft actions should remain at least 44 UI units.
4. Search with the software keyboard open, then rotate. Check the query/caret,
   selected position, sort and roster survive.
5. Rotate with Picks / My list / Order open. The pool and activity panel should
   split on sufficiently wide landscape screens, otherwise use tabs. On short
   screens scroll to reach the pool controls rather than losing the action footer.
6. Verify notches, the status bar and the home/gesture indicator do not overlap
   the draft's back button, tabs or Start Season action.
7. A signed player must leave the pool and show in the pick log with his new
   club/pick (the pool shows available players only; filters cut 2026-11-03).
8. Complete a valid list, open older rival picks, then start the season.

Position targets are **guidance**, except for the existing two-ruck rule. This
UI change intentionally does not rebalance the draft AI, salary cap, positional
classification or match engine.


## Weekly workload

`tools/run_tests.sh workload save selection finals` checks accumulated effort,
recovery, duplicate-week protection, match energy limits, stepped-match parity,
automatic/manual selection, save replay, older saves, finals byes, Grand Final
recovery, offseason reset, and readiness copy at 360-pixel portrait width.

`godot --headless --path . --script tools/workload_probe.gd` measures 128
paired matches (same squads and seeds; one home squad fresh versus loaded),
then reports readiness across a regular season with automatic selection.
It uses the shipped Godot engine, not a second simulation.
