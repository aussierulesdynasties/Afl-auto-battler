# Intake Findings

Issues found while running intake on 2026-12-03, at intake/2026-12-03 0ac29136d. Found by reading code to
document and test it, not by a dedicated audit, so the list is a starting backlog. Findings are suspected
until triaged.

**Status values:** `open` (default), `ticketed: <ref>`, `accepted-risk`, `fixed`, `invalid`.

## Summary

| ID | Finding | Severity | Area | Status | Surfaced by |
|----|---------|----------|------|--------|-------------|
| F-001 | README says League Draft lists hold 40 players; the code builds 44 | Low | docs | fixed | intake:existing-docs |
| F-002 | README gives the list size as 32-44; the code's minimum is 37 | Low | docs | fixed | intake:existing-docs |
| F-003 | README says expansion clubs arrive with a generated list of 36; the code generates 30 | Low | docs | fixed | intake:existing-docs |
| F-004 | README says a player carries up to two good traits, under old trait names; the code allows five | Low | docs | fixed | intake:existing-docs |
| F-005 | README's synergy requirements differ from the code's | Low | docs | fixed | intake:existing-docs |
| F-006 | README's All-Australian line-up differs from the code's | Low | docs | fixed | intake:existing-docs |
| F-007 | README says CI fails past 7% on any team stat; clearances get 10% | Low | docs | fixed | intake:existing-docs |
| F-008 | README describes a 13-attribute rating model; the code has 18 attributes | Low | docs | fixed | intake:existing-docs |
| F-009 | README calls the real-lists start future work; it has shipped | Low | docs | fixed | intake:existing-docs |
| F-010 | DESIGN.md says the opening draft has 56 prospects; the code loads 77 | Low | docs | fixed | intake:existing-docs |
| F-011 | README says the game needs no network access; builds without ground models download them | Low | docs | fixed | intake:existing-docs |
| F-012 | README describes summer growth toward POT and POT-based training prices; the code has neither | Low | docs | fixed | intake:existing-docs |
| F-013 | DESIGN.md's match-restart tunables are out of date | Low | docs | fixed | intake:existing-docs |
| F-014 | COMPETITIVE_BALANCE.md cites three removed functions in the present tense | Low | docs | fixed | intake:existing-docs |
| F-015 | SYSTEM_REALITY_AUDIT.md cites ten removed symbols | Low | docs | fixed | intake:existing-docs |
| F-016 | DIRECTOR_BIBLE.md links to files that are no longer in the repo | Low | docs | fixed | intake:existing-docs |
| F-017 | DIRECTOR_BIBLE.md cites removed or renamed code symbols as current | Low | docs | fixed | intake:existing-docs |
| F-018 | DESIGN_BIBLE.md says the weather system is not designed; weather already drives the match engine | Low | docs | fixed | intake:existing-docs |
| F-019 | A GameDB comment calls the 2026 draft class the "top 50 plus six"; the class file has 77 rows, and Godot attaches the comment to UNICORNS | Low | core | fixed | intake:document-codebase |
| F-020 | Banners._milestone_key's comment omits its "club" result | Low | core | fixed | intake:document-codebase |
| F-021 | ComebackTelling.ORDINALS is never read | Low | core | fixed | intake:document-codebase |
| F-022 | LeagueStories: the comment for _goals sits above _pt_adj, so Godot attaches it to _pt_adj | Low | core | fixed | intake:document-codebase |
| F-023 | GameState: the header's lines about real names attach to new_career_setup_requested | Low | state | fixed | intake:document-codebase |
| F-024 | GameState: the vignettes setting's comment sits above screen_size | Low | state | fixed | intake:document-codebase |
| F-025 | GameState: autosave's comment sits above the saves_written counter | Low | state | fixed | intake:document-codebase |
| F-026 | GameState: banner_context's comment sits above BANNER_FINALS and omits two of its keys | Low | state | fixed | intake:document-codebase |
| F-027 | Matchup: standing's comment sits above STANDING_LINES, and line_standings' comment opens with a line about _standing_word | Low | sim | fixed | intake:document-codebase |
| F-028 | A function's comment sits above the constant or variable declared just before it (13 places in scripts/sim) | Low | sim | fixed | intake:document-codebase |
| F-029 | Four constants in scripts/sim are declared and read nowhere | Low | sim | fixed | intake:document-codebase |
| F-030 | Captaincy: LONG_INJURY_WEEKS's comment sits above strip_chance | Low | sim | fixed | intake:document-codebase |
| F-031 | Contracts.offer_score: the comment's fourth line is a fragment and never names the `amb` term | Low | sim | fixed | intake:document-codebase |
| F-032 | A member's comment lines sit above a different member (10 places in scripts/sim) | Low | sim | fixed | intake:document-codebase |
| F-033 | Draft: INTAKE_COVERED's comment says it weighs every covered position; only a third ruck reads it | Low | sim | fixed | intake:document-codebase |
| F-034 | Four generated scripts/ui/match files have undocumented units, and CoachCloseUp's header names the wrong sheets | Low | ui/match | ticketed: docs/TODO.md row 222 | intake:document-codebase |
| F-035 | A member's comment sits above the member declared just before it (41 places in scripts/ui/match) | Low | ui/match | fixed | intake:document-codebase |
| F-036 | A comment block opens with or holds lines about a different member (21 places in scripts/ui/match) | Low | ui/match | fixed | intake:document-codebase |
| F-037 | Nine values in scripts/ui/match are set or declared and read nowhere | Low | ui/match | fixed | intake:document-codebase |
| F-038 | Six owner comments in scripts/ui/match say something the code does not do | Low | ui/match | fixed | intake:document-codebase |
| F-039 | Nine values in scripts/ui are declared and read nowhere | Low | ui | fixed | intake:document-codebase |
| F-040 | A member's comment sits above a different member (27 places in scripts/ui and scripts/ui/stats) | Low | ui | fixed | intake:document-codebase |
| F-041 | StatsLadder's row-height comment says a narrow row is 40 px; it is 44 | Low | ui/stats | fixed | intake:document-codebase |
| F-042 | The project.godot header says the game targets iOS; there is no iOS export preset | Low | config | fixed | intake:document-file-tree |
| F-043 | icon.svg.import has no icon.svg, and DESIGN.md section 6 still lists icon.svg in a layout that covers a small part of the tree | Low | docs | fixed | intake:document-file-tree |
| F-044 | LegacyRollover marks a foundation rookie with rookie_list true; the rookie list rules and two readers expect "A" or "B" | Low | state | fixed | intake:document-data-model |
| F-045 | GameState.training_report's comment says it is saved only when set; _save_state always writes it | Low | state | fixed | intake:document-data-model |
| F-046 | Eight workflows fall back to the admin MERGE_TOKEN for the asset fetch, which only needs to read one private repo | Low | ci | ticketed: docs/TODO.md row 221 | intake:document-integrations |
| F-047 | Three workflows install PyPI packages with no versions pinned | Low | ci | fixed | intake:document-integrations |
| F-048 | Oval3D.socket_head reads a HEAD_SSS environment variable marked "TEMP test" that a handoff said never to commit; nothing calls the function | Low | ui/match | fixed | intake:document-api |
| F-049 | The Hub's sacked card says "Two seasons short of the board's goals"; the sack follows board confidence, and the default board takes three poor seasons | Low | ui | fixed | intake:document-user-model |
| F-050 | DIRECTOR_BIBLE.md rules 5.2.22 and 5.2.24 describe a sacked card with no job offers and coach arcs behind a switch that is off; neither holds | Low | docs | fixed | intake:document-user-model |
| F-051 | The Coaches.gd header lists coach status as club, free, away or out; CoachMarket also stores and reads "retired" | Low | sim | fixed | intake:document-features |
| F-052 | A Youth-only challenge does not stop a new club you coach from signing out-of-contract players up to age 30 in its first season | Low | state | fixed | intake:document-features |
| F-053 | The club page heads the match-day side "Best 22" while it lists 23 names and every other screen calls that side the Best 23 | Low | ui | fixed | intake:document-glossary |
| F-054 | Load a backup reads a file of any size and trusts the unpacked size the file declares | Low | state/input | fixed | intake:document-security |
| F-055 | Going back to the Hub from Season review's draft, a first staff step or a loaded save leaves a second "hub" on the back stack, and it grows every season | Low | ui/navigation | fixed | intake:document-user-flow |
| F-056 | export_builds.sh comments say the Android and Windows builds carry every ground; the presets it exports carry no_3d and leave the grounds out | Low | build | fixed | intake:document-config |
| F-057 | The tests.yml header says the plan job always runs on GitHub; while QUEUE_RUNNER is "pc" it runs on the PC's afl-plan runner | Low | ci | fixed | intake:document-config |
| F-058 | The vendored debug_draw_3d addon is used by no script, loads in every editor session and sends editor-usage telemetry to a third-party host; no intake doc listed it | Low | tooling | fixed | intake:document-analytics |
| F-059 | tools/run_tests.sh gave each run its own user data folder only through XDG_DATA_HOME, which Windows Godot ignores, so local Windows suite runs shared one user:// folder | Low | tooling | fixed | intake:testing-setup |
| F-060 | In a finished career's off-season, GameState still takes recruiting calls (release, trade); only the screens keep them out of reach | Low | state | fixed | intake:testing-authorization |
| F-061 | Mid-match, Load a backup and Restore still replace the career save when called directly; the lock is in the Options screen only | Low | state | fixed | intake:testing-authorization |
| F-062 | Player ids and custom club codes go into link targets unescaped, so markup in a backup's ids changes what a line shows | Low | ui/input | fixed | intake:testing-owasp |
| F-063 | The backup import gate checks shape and version, not field types; a backup with a field of the wrong type is accepted and its restore stops partway | Low | state/input | fixed | intake:testing-owasp |
| F-064 | The settings file is read with ConfigFile, which builds engine objects and loads resources named in its text | Low | state/input | fixed | intake:testing-owasp |
| F-065 | CI actions are pinned by moving tag only and the Godot download is not checksummed | Low | ci | fixed | intake:testing-owasp |
| F-066 | A re-signing's cap check adds salaries in 64-bit integers; a huge salary wraps it, is agreed, and leaves the payroll negative | Low | state | fixed | intake:testing-owasp |

## Open questions

| # | Command | Question | Draft decision |
|---|---------|----------|----------------|

## Findings

### F-001 README says League Draft lists hold 40 players; the code builds 44
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the doc it was surfaced in now says what the code does; code unchanged.
- **Location:** `scripts/state/GameState.gd::begin_draft`
- **What:** README.md opens with "the 669 players plus the 77 prospects of the 2026 class - in the 2027 League Draft (40-player lists)". The draft pool is every rated player plus every draftee, padded with generated depth players to (`Ratings.LIST_SIZE` + 2) per club, and `scripts/sim/Draft.gd::_init` sets each club's target to `Ratings.LIST_SIZE`, which is 44.
- **Impact:** A reader planning a draft or checking a save expects 40-man lists and a pool of only real players.
- **Recommendation:** Say 44-player lists, and say the pool is topped up with generated depth players.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "LIST_SIZE" scripts/sim/Ratings.gd scripts/sim/Draft.gd scripts/state/GameState.gd`

### F-002 README gives the list size as 32-44; the code's minimum is 37
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the doc it was surfaced in now says what the code does; code unchanged.
- **Location:** `scripts/sim/Contracts.gd::MIN_LIST`
- **What:** README.md's free-agency text says "list space (32-44 players)". The code sets `MIN_LIST := 37` and `MAX_LIST := 44`.
- **Impact:** A player reading the README thinks a list can drop to 32.
- **Recommendation:** Say 37-44.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "MIN_LIST\|MAX_LIST" scripts/sim/Contracts.gd`

### F-003 README says expansion clubs arrive with a generated list of 36; the code generates 30
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the doc it was surfaced in now says what the code does; code unchanged.
- **Location:** `scripts/sim/Expansion.gd::FOUNDATION_SIZE`
- **What:** README.md's "Next season" row says each expansion club arrives "with a generated list of 36". The code generates `FOUNDATION_SIZE := 30` foundation players and then adds `SIGNINGS := 18` signings from other clubs, before concession picks.
- **Impact:** The README misstates how an expansion club's first list is built.
- **Recommendation:** Describe the 30 generated players plus 18 signings.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "FOUNDATION_SIZE\|SIGNINGS" scripts/sim/Expansion.gd`

### F-004 README says a player carries up to two good traits, under old trait names; the code allows five
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the doc it was surfaced in now says what the code does; code unchanged.
- **Location:** `scripts/sim/Traits.gd::MAX_GOOD`
- **What:** README.md says "Each player has up to two good traits" and its trait table names "Ruck king" and "Big-game player". The code sets `MAX_GOOD := 5`, and `scripts/sim/Traits.gd::DEFS` names the traits "Tap ruck" and "Big Game" and adds a Leadership trait the table does not list.
- **Impact:** Players look up traits by names the game does not show, and the trait cap is wrong.
- **Recommendation:** Rebuild the trait table from `Traits.DEFS` and state the five-trait cap.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "MAX_GOOD\|tap_ruck\|big_game\|leadership" scripts/sim/Traits.gd`

### F-005 README's synergy requirements differ from the code's
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the doc it was surfaced in now says what the code does; code unchanged.
- **Location:** `scripts/sim/Traits.gd::SYNERGIES`
- **What:** README.md lists Engine room as 2 bulls, Tall-small forward line as an aerial forward and a crumber, Intercept wall as 2 interceptors, Supply line as 2 ball magnets and a playmaker. The code needs 4 bulls; 2 aerials and 2 crumbers; 2 interceptors and 1 lockdown; 3 ball magnets and 1 playmaker. Lockdown unit (3) and Running machine (3) match.
- **Impact:** A coach building toward a synergy from the README falls short of it.
- **Recommendation:** Copy the requirements from `Traits.SYNERGIES`.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n -A3 "SYNERGIES" scripts/sim/Traits.gd`

### F-006 README's All-Australian line-up differs from the code's
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the doc it was surfaced in now says what the code does; code unchanged.
- **Location:** `scripts/sim/Awards.gd::AA_SLOTS`
- **What:** README.md gives the team as "1 ruck, 7 mids, 5 defenders, 5 forwards, 4 bench; 12+ games". The code picks 1 ruck, 5 mids, 6 defenders, 6 forwards and `AA_BENCH := 5` bench players; the 12-game minimum (`AA_MIN_GAMES`) holds.
- **Impact:** The award description is wrong in four of its five numbers.
- **Recommendation:** Say 1 ruck, 5 mids, 6 defenders, 6 forwards, 5 bench.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "AA_SLOTS\|AA_BENCH\|AA_MIN_GAMES" scripts/sim/Awards.gd`

### F-007 README says CI fails past 7% on any team stat; clearances get 10%
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the doc it was surfaced in now says what the code does; code unchanged.
- **Location:** `tests/run_calibration_tests.gd::STAT_TOLERANCE`
- **What:** README.md says CI fails when a team stat drifts "past 7%". The calibration suite uses `TOLERANCE := 0.07` with an override `STAT_TOLERANCE := {"Clearances": 0.10}`.
- **Impact:** Someone reading a clearance drift of 8% would expect a red check that never comes.
- **Recommendation:** Name the clearances exception.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "TOLERANCE" tests/run_calibration_tests.gd`

### F-008 README describes a 13-attribute rating model; the code has 18 attributes
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the doc it was surfaced in now says what the code does; code unchanged.
- **Location:** `scripts/sim/Attributes.gd::KEYS`
- **What:** README.md says "Ratings.gd: real season stats -> 13 attributes", says the Stat guide "explains all 13 stats", and calls `tools/sim_harness.py` a "ratings mirror". `Attributes.KEYS` has 18 attributes, and the overall rating is computed in `scripts/sim/Rating.gd::stretch`, not in Ratings.gd. Whether sim_harness still mirrors the ratings is unknown.
- **Impact:** A reader looking for how ratings work goes to the wrong file and counts the wrong number of stats.
- **Recommendation:** Say 18 attributes, point at Attributes.gd and Rating.gd, and recheck the sim_harness line.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n -A6 "const KEYS" scripts/sim/Attributes.gd`

### F-009 README calls the real-lists start future work; it has shipped
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the doc it was surfaced in now says what the code does; code unchanged.
- **Location:** `scripts/state/GameState.gd::begin_real_lists`
- **What:** README.md says "Accepted future work, not current behaviour: ARD-M5-016 will offer Inherit 2026 lists". `GameState.begin_real_lists` exists and `scripts/ui/Main.gd` offers the real-lists start.
- **Impact:** Readers think a shipped start mode is missing.
- **Recommendation:** Move the paragraph into the current-behaviour description.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "begin_real_lists" scripts/state/GameState.gd scripts/ui/Main.gd`

### F-010 DESIGN.md says the opening draft has 56 prospects; the code loads 77
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the doc it was surfaced in now says what the code does; code unchanged.
- **Location:** `scripts/core/GameDB.gd::_load_draftees`
- **What:** docs/DESIGN.md's introduction says "669 appearance-based 2026 players plus 56 researched 2026 prospects". `_load_draftees` loads every row of `data/draftees_2026.csv`, which has 77, and README.md itself says 77.
- **Impact:** The two top docs disagree on the size of the draft class.
- **Recommendation:** Say 77.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `tail -n +2 data/draftees_2026.csv | wc -l`

### F-011 README says the game needs no network access; builds without ground models download them
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the doc it was surfaced in now says what the code does; code unchanged.
- **Location:** `scripts/ui/match/GroundPacks.gd::fetch`
- **What:** README.md says "No network access is required by the game." `GroundPacks.fetch` downloads a ground pack over HTTP from the manifest's `base_url` (`res://ground_packs.json`) and caches it in `user://grounds/`, for builds that do not carry the ground models.
- **Impact:** Offline players of a pack build get no 3D ground, and the README gives no warning.
- **Recommendation:** Say which builds download ground packs and what happens offline.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "HTTPRequest\|base_url\|func fetch" scripts/ui/match/GroundPacks.gd`

### F-012 README describes summer growth toward POT and POT-based training prices; the code has neither
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the doc it was surfaced in now says what the code does; code unchanged.
- **Location:** `scripts/sim/Prospects.gd::age_player`
- **What:** README.md says the off-season closes part of the gap to POT "(30% at 21, 15% by 28)" and "Training is up to half price below POT and 50% dearer above it." `Prospects.age_player` says there is no growth toward potential in the summer (director, 2026-11-17), and `scripts/sim/Growth.gd::cost` is "the training price; no potential pricing".
- **Impact:** Two development rules a player plans around do not exist.
- **Recommendation:** Remove both sentences, or replace them with the current development rule.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "potential" scripts/sim/Prospects.gd scripts/sim/Growth.gd`

### F-013 DESIGN.md's match-restart tunables are out of date
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the doc it was surfaced in now says what the code does; code unchanged.
- **Location:** `scripts/sim/Ratings.gd::FLOW`
- **What:** docs/DESIGN.md section 3 gives `stoppage_share` 0.50, `metres_gain_mean` 8.8, `max_touches_per_chain` 14 (and "max 11" in its loop diagram) and `rebound_from` -18. In `Ratings.T` they are 0.42, 9.7 and 14; `Ratings.FLOW`, which replaces T for every match, sets 11.3 and 10. `rebound_from` exists only in `tools/sim_harness.py`, not in game code.
- **Impact:** Anyone tuning the match engine from DESIGN.md starts from the wrong numbers.
- **Recommendation:** Quote the values from T and FLOW and drop `rebound_from`.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "stoppage_share\|metres_gain_mean\|max_touches_per_chain" scripts/sim/Ratings.gd; grep -rn "rebound_from" scripts`

### F-014 COMPETITIVE_BALANCE.md cites three removed functions in the present tense
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: docs/COMPETITIVE_BALANCE.md corrected to the code.
- **Location:** `docs/COMPETITIVE_BALANCE.md`
- **What:** The doc says, in the present tense ("Now ..."), that the game works through Potential.growth, Prospects.renormalise_league and ClubLife.pick_event. All three are gone: Potential.growth removed in 80acbc474 (2026-11-30), Prospects.renormalise_league in b987c07d9 (2026-11-17), ClubLife.pick_event in fc7f554f6 (2026-10-11).
- **Impact:** A reader takes a historical balance report as a description of today's game.
- **Recommendation:** Mark the doc as a dated snapshot, or update the "Now" lines.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -rn "func growth\|func renormalise_league\|func pick_event" scripts`

### F-015 SYSTEM_REALITY_AUDIT.md cites ten removed symbols
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: docs/SYSTEM_REALITY_AUDIT.md corrected to the code.
- **Location:** `docs/SYSTEM_REALITY_AUDIT.md`
- **What:** The audit describes current behaviour through ten symbols that no longer exist: CoachReport.PLAN_EFFECTS, CoachReport.PLAN_SUMMARY, Draft.ai_lists, Draft.is_complete_size, Draft.pick_number_in_round, MatchSim.average_energy, MatchSim.counter_to, Matchup.STANDING_WORDS (now in `scripts/sim/MediaConference.gd`), Potential.growth and Squad.best_on_ground. It also cites the test _plan_at_first_bounce in run_matchday_tests.gd, whose real name is `tests/run_matchday_tests.gd::_test_plan_at_first_bounce`.
- **Impact:** The doc's verdicts on which systems are real can no longer be traced to code.
- **Recommendation:** Mark it as a dated snapshot, or redo the audit against current code.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -rn "PLAN_EFFECTS\|ai_lists\|average_energy\|counter_to\|best_on_ground" scripts`

### F-016 DIRECTOR_BIBLE.md links to files that are no longer in the repo
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: Director Bible links fixed (director: "Fix links").
- **Location:** `docs/DIRECTOR_BIBLE.md`
- **What:** The bible makes 109 references to 94 distinct paths that do not exist; 85 of them are under the removed docs/roadmap/ folder. 90 of the lines say the file was removed; 19 do not, for example docs/agents/STATUS.md (six references), tests/expected_checks.txt, docs/STORYLINES.md, docs/ROADMAP.md, docs/roadmap/open-requirements.md, docs/handoff/trade_e_growth.patch and docs/superpowers.
- **Impact:** A reader following a ruling's source finds nothing, and the 19 unmarked links read as live.
- **Recommendation:** The director decides; one option is to mark the 19 unmarked references as removed. The bible changes only with his consent.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -o "docs/roadmap/[A-Za-z0-9_./-]*" docs/DIRECTOR_BIBLE.md | sort -u | wc -l; ls docs/roadmap`

### F-017 DIRECTOR_BIBLE.md cites removed or renamed code symbols as current
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: Director Bible code names fixed (director: "Fix links").
- **Location:** `docs/DIRECTOR_BIBLE.md`
- **What:** Rule 36 cites Potential.growth, rule 48 cites Ratings.listed_secondary, two question entries cite Ratings.build_norm_params, and a draft ruling cites Draft.AI_EVAL_SD. The first three are gone; the last is now `scripts/sim/Draft.gd::AI_EVAL_SD_MIN` and `AI_EVAL_SD_MAX` (the 1-5 range it quotes holds).
- **Impact:** Rulings point at code that cannot be found, so checking a ruling against the game takes a git search.
- **Recommendation:** The director decides; one option is a note on each naming the current symbol or saying it was removed.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -rn "listed_secondary\|build_norm_params\|AI_EVAL_SD" scripts`

### F-018 DESIGN_BIBLE.md says the weather system is not designed; weather already drives the match engine
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: design bible weather line reworded to the code (director, question box: "Yes, use that wording").
- **Location:** `scripts/sim/MatchSim.gd::WEATHER_RATES`
- **What:** The bible's open questions say "How does weather affect a match? It is decided that it matters; the system is not designed." `scripts/sim/Weather.gd::CONDITIONS` defines perfect, wet, windy and hot, and `MatchSim.WEATHER_RATES` changes match rates by condition.
- **Impact:** The open question reads as if no weather rule exists, so a session could build a second one.
- **Recommendation:** The director decides whether the current weather rule answers his question; the bible changes only with his consent.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "CONDITIONS\|WEATHER_RATES" scripts/sim/Weather.gd scripts/sim/MatchSim.gd`

### F-019 A GameDB comment calls the 2026 draft class the "top 50 plus six"; the class file has 77 rows, and Godot attaches the comment to UNICORNS
- **Severity:** Low (core). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/core/GameDB.gd::UNICORNS`
- **What:** The `##` block above UNICORNS opens with four lines about data/draftees_2026.csv, "Rookie Me Central August-2026 top 50 plus six names it missed" (56 players). The file has 77 player rows, which `scripts/core/GameDB.gd::_load_draftees` loads in full. Because the block sits directly above UNICORNS, Godot's documentation shows those four lines as part of UNICORNS's description. Related to F-010 (DESIGN.md's 56).
- **Impact:** A reader of the comment or the generated docs expects a 56-man class and finds the draft text on the wrong member.
- **Recommendation:** The owner decides; one option is to move the four lines above _load_draftees and give the current count. The document-codebase pass added a note under the block rather than changing it.
- **Surfaced in:** [scripts/core/GameDB.gd](../scripts/core/GameDB.gd)
- **Tests:** none: comment drift, no test can express a wrong sentence in a comment; evidence: `tail -n +2 data/draftees_2026.csv | wc -l; grep -n "top 50 plus six" scripts/core/GameDB.gd`

### F-020 Banners._milestone_key's comment omits its "club" result
- **Severity:** Low (core). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/core/Banners.gd::_milestone_key`
- **What:** The comment says the function returns "debut", "farewell", a round milestone or "". The code also returns "club" when the milestone is games at this club (ms["club"] true), and checks that first.
- **Impact:** A reader adding banner text for a club milestone would not learn its key from the comment.
- **Recommendation:** The owner decides; one option is to add "club" to the comment. The document-codebase pass added a note under it.
- **Surfaced in:** [scripts/core/Banners.gd](../scripts/core/Banners.gd)
- **Tests:** none: comment drift, no test can express a wrong sentence in a comment; evidence: `grep -n -A8 "func _milestone_key" scripts/core/Banners.gd`

### F-021 ComebackTelling.ORDINALS is never read
- **Severity:** Low (core). Row: Low, dead code; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/core/ComebackTelling.gd::ORDINALS`
- **What:** The constant lists the quarter words "first" to "fourth", but nothing in scripts/, tests/ or tools/ reads it; `scripts/core/ComebackTelling.gd::_quarter_word` holds its own list, with "last" for the fourth.
- **Impact:** A change to ORDINALS would have no effect, and the two lists can drift apart.
- **Recommendation:** The owner decides whether to remove it or have _quarter_word read it.
- **Surfaced in:** [scripts/core/ComebackTelling.gd](../scripts/core/ComebackTelling.gd)
- **Tests:** none: dead code, nothing to run; evidence: `grep -rn "ORDINALS" scripts tests tools`

### F-022 LeagueStories: the comment for _goals sits above _pt_adj, so Godot attaches it to _pt_adj
- **Severity:** Low (core). Row: Low, inconsistency; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/core/LeagueStories.gd::_pt_adj`
- **What:** The line `## "one goal", "seven goals"` describes `_goals` but sits directly above `_pt_adj`'s own comment, so Godot's documentation shows it as the first line of _pt_adj's description; _goals had no comment.
- **Impact:** The generated docs describe _pt_adj with an example of a different function.
- **Recommendation:** The owner decides; one option is to move the line above _goals. The document-codebase pass added a note above _pt_adj and a comment on _goals.
- **Surfaced in:** [scripts/core/LeagueStories.gd](../scripts/core/LeagueStories.gd)
- **Tests:** none: comment placement, no test can express it; evidence: `grep -n -B2 "func _pt_adj" scripts/core/LeagueStories.gd`

### F-023 GameState: the header's lines about real names attach to new_career_setup_requested
- **Severity:** Low (state). Row: Low, inconsistency; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/state/GameState.gd::new_career_setup_requested`
- **What:** Three `##` lines near the top of the file ("Every real player is shown under his AFL name ... An old settings file's display/real_names is ignored.") sit directly above the flag's own comment, with no blank line between, so Godot's documentation shows them as the first part of new_career_setup_requested's description. They describe how players are named (see `scripts/state/RealNamesSwap.gd`), not the flag.
- **Impact:** The generated docs describe a navigation flag with a naming rule, and the naming rule has no home of its own.
- **Recommendation:** The owner decides; one option is to move the three lines into the file's header block. The document-codebase pass added a note above the flag.
- **Surfaced in:** [scripts/state/GameState.gd](../scripts/state/GameState.gd)
- **Tests:** none: comment placement, no test can express it; evidence: `sed -n 8,13p scripts/state/GameState.gd`

### F-024 GameState: the vignettes setting's comment sits above screen_size
- **Severity:** Low (state). Row: Low, inconsistency; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/state/GameState.gd::screen_size`
- **What:** The comment "Vignettes (ROADMAP §1.11): the match-day scenes ... On by default." sits directly above `func screen_size`, so Godot attaches it to screen_size, which returns the saved screen size. The setting it describes is `scripts/state/GameState.gd::vignettes_on`, which had no comment.
- **Impact:** The generated docs describe screen_size as the vignettes switch.
- **Recommendation:** The owner decides; one option is to move the comment above vignettes_on. The document-codebase pass added a note above screen_size and a comment on vignettes_on.
- **Surfaced in:** [scripts/state/GameState.gd](../scripts/state/GameState.gd)
- **Tests:** none: comment placement, no test can express it; evidence: `grep -n -B5 "func screen_size" scripts/state/GameState.gd`

### F-025 GameState: autosave's comment sits above the saves_written counter
- **Severity:** Low (state). Row: Low, inconsistency; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/state/GameState.gd::saves_written`
- **What:** The lines "Save if there is a career and no live match is half played ... the last save (from before the match) is the consistent one to keep." describe `scripts/state/GameState.gd::autosave`, but they sit directly above the counter's own comment ("Full saves written this run"), so Godot attaches both to saves_written; autosave, further down, had no comment.
- **Impact:** The generated docs give a counter the save rule and give autosave nothing.
- **Recommendation:** The owner decides; one option is to move the three lines above autosave. The document-codebase pass added a note above saves_written and a comment on autosave.
- **Surfaced in:** [scripts/state/GameState.gd](../scripts/state/GameState.gd)
- **Tests:** none: comment placement, no test can express it; evidence: `grep -n -B5 "^var saves_written" scripts/state/GameState.gd`

### F-026 GameState: banner_context's comment sits above BANNER_FINALS and omits two of its keys
- **Severity:** Low (state). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/state/GameState.gd::banner_context`
- **What:** The comment "The run-through banner's occasion for a match ... {home, away, us, round, marquee, final, must_win, spoon, first_game, premiers, milestone, year, seed}" sits directly above `const BANNER_FINALS`, so Godot attaches it to the constant, and banner_context had no comment. The function's result also carries "flags" (your premiership years, at your own home games) and "weather", which the list leaves out.
- **Impact:** A reader of the generated docs finds the banner's occasion on a lookup table, and a reader of the comment misses two keys the banner scene can read.
- **Recommendation:** The owner decides; one option is to move the comment above banner_context and add the two keys. The document-codebase pass added a note above BANNER_FINALS and a comment on banner_context.
- **Surfaced in:** [scripts/state/GameState.gd](../scripts/state/GameState.gd)
- **Tests:** none: comment drift, no test can express a wrong sentence in a comment; evidence: `grep -n -A30 "func banner_context" scripts/state/GameState.gd`

### F-027 Matchup: standing's comment sits above STANDING_LINES, and line_standings' comment opens with a line about _standing_word
- **Severity:** Low (sim). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/sim/Matchup.gd::standing` (also `::STANDING_LINES`, `::line_standings`, `::_standing_word`)
- **What:** The comment "Where `code`'s lines rank in the league, in words ..." sits directly above `const STANDING_LINES`, so Godot attaches it to the constant, not to standing() below it. The comment above line_standings opens with "A league rank (1 = best of n) in the standing words.", which describes _standing_word further down.
- **Impact:** A reader of the generated docs finds standing()'s description on a lookup table and a stray line on line_standings.
- **Recommendation:** The owner decides; one option is to move each line above the member it describes. The document-codebase pass added notes above STANDING_LINES and line_standings and comments on standing and _standing_word.
- **Surfaced in:** [scripts/sim/Matchup.gd](../scripts/sim/Matchup.gd)
- **Tests:** none: comment drift, no test can express a misplaced comment; evidence: `grep -n -B5 "const STANDING_LINES\|static func line_standings" scripts/sim/Matchup.gd`

### F-028 A function's comment sits above the constant or variable declared just before it (13 places in scripts/sim)
- **Severity:** Low (sim). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/sim/Combine.gd::MEASURES` (measured); `scripts/sim/Potential.gd::OUTLOOK_GAMES` (outlook); `scripts/sim/Roles.gd::SECOND_POST` (key_post_order); `scripts/sim/Prospects.gd::FINE_WINE_RECORD_BORN` (roll_fine_wine); `scripts/sim/ClubLife.gd::MATCH_MORALE_WIN` (morale_after_match); `scripts/sim/CoachReport.gd::READ_STATS` (glance); `scripts/sim/StoryEngine.gd::GAIN_MARK` (stakes_lines); `scripts/sim/MatchSim.gd::TAGGER_COST` (_tag_drag), `::CARD_KEYS` (card_line), `::RUCK_FREE_SHARE` (_chain_free_cause), `::HB_ROLL` (_tv), `::CLANGER_TURNOVER_ENDS` (clanger_why), `::RUCK_WEIGHT` (_ruck_tap)
- **What:** In each place the comment that describes a function sits above a constant declared just before the function, so Godot attaches it to the constant, and the function has no comment of its own.
- **Impact:** A reader of the generated docs finds a function's description on a constant, and the function looks undocumented.
- **Recommendation:** The owner decides; one option is to move each comment down to its function. The document-codebase pass added a note above each constant and a comment on each function that points back to the moved text.
- **Surfaced in:** [scripts/sim/MatchSim.gd](../scripts/sim/MatchSim.gd) and the other files named in Location
- **Tests:** none: comment drift, no test can express a misplaced comment; evidence: `grep -n -A3 "const TAGGER_COST\|const CARD_KEYS\|const RUCK_FREE_SHARE\|const HB_ROLL\|const CLANGER_TURNOVER_ENDS\|const RUCK_WEIGHT" scripts/sim/MatchSim.gd`

### F-029 Four constants in scripts/sim are declared and read nowhere
- **Severity:** Low (sim). Row: Low, dead code; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/sim/Leadership.gd::SEASON`, `scripts/sim/PreSeason.gd::PAPER_KINDS`, `scripts/sim/ClubLife.gd::TALK_CASES`, `scripts/sim/Bonds.gd::KINDS`
- **What:** Nothing in scripts, tests or tools reads any of the four constants.
- **Impact:** A reader may take a constant for the list the code works from when the code uses its own literals.
- **Recommendation:** The owner decides; one option is to remove them or read them where the literals are. The document-codebase pass added a note on each.
- **Surfaced in:** [scripts/sim/Bonds.gd](../scripts/sim/Bonds.gd) and the other files named in Location
- **Tests:** none: dead code, nothing to call; evidence: `git grep -n -w "TALK_CASES\|PAPER_KINDS" -- scripts tests tools` (and the same for `Leadership.SEASON` and `Bonds.KINDS`)

### F-030 Captaincy: LONG_INJURY_WEEKS's comment sits above strip_chance
- **Severity:** Low (sim). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/sim/Captaincy.gd::LONG_INJURY_WEEKS` (also `::strip_chance`)
- **What:** "A rival captain out this long with injury stands down." is the first line of the comment above `static var strip_chance`, so Godot attaches it to strip_chance; LONG_INJURY_WEEKS, the next line down, has no comment.
- **Impact:** The generated docs describe the weekly strip chance as an injury length.
- **Recommendation:** The owner decides; one option is to move the line above LONG_INJURY_WEEKS. The document-codebase pass added a note above strip_chance and a comment on LONG_INJURY_WEEKS.
- **Surfaced in:** [scripts/sim/Captaincy.gd](../scripts/sim/Captaincy.gd)
- **Tests:** none: comment drift; evidence: `grep -n -B3 "static var strip_chance" scripts/sim/Captaincy.gd`

### F-031 Contracts.offer_score: the comment's fourth line is a fragment and never names the `amb` term
- **Severity:** Low (sim). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/sim/Contracts.gd::offer_score`
- **What:** The comment's fourth line, "that finished high last year (`finish_t`: 0 premiers, 1 wooden spoon).", starts mid-sentence, and the comment does not mention the offer's `amb` value that the score adds.
- **Impact:** A reader cannot tell from the comment what the club-finish term is or that the ambition term exists.
- **Recommendation:** The owner decides; one option is to restore the missing words. The document-codebase pass added a note above offer_score.
- **Surfaced in:** [scripts/sim/Contracts.gd](../scripts/sim/Contracts.gd)
- **Tests:** none: comment drift; evidence: `grep -n -B6 "static func offer_score" scripts/sim/Contracts.gd`

### F-032 A member's comment lines sit above a different member (10 places in scripts/sim)
- **Severity:** Low (sim). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/sim/StoryEngine.gd::_standing_words` (_delegate_words); `scripts/sim/MediaConference.gd::STORY_KEYS` (LOSING_RUN_AT, WINNING_RUN_AT); `scripts/sim/CoachMarket.gd::assistant_stance` (release); `scripts/sim/MatchSim.gd::_minder_others` (_minder_pick_shift), `::_deck_memo` (_deck_ev), `::D50_TACKLE_RETAIN` (D50_CHIP, D50_CHIP_MARK), `::carry_log` (KICK_RANGE_BASE, kick_range), `::_general_mark_chance` (_general_aerial_contest), `::synergy_forced` (_refresh_synergies), `::_synergies_played` (_synergy_share)
- **What:** In each place, lines that describe the member in brackets sit in the comment Godot attaches to the member named first. In the last case, _synergies_played's comment says it gives the share of chains each synergy was on; that share is returned by _synergy_share.
- **Impact:** A reader of the generated docs finds a description on the wrong member.
- **Recommendation:** The owner decides; one option is to move each line to its member. The document-codebase pass added a note above each named member and a comment on each bracketed one.
- **Surfaced in:** [scripts/sim/MatchSim.gd](../scripts/sim/MatchSim.gd) and the other files named in Location
- **Tests:** none: comment drift; evidence: `grep -n -B7 "^var _minder_others\|^var _deck_memo\|^var synergy_forced\|^var carry_log" scripts/sim/MatchSim.gd`

### F-033 Draft: INTAKE_COVERED's comment says it weighs every covered position; only a third ruck reads it
- **Severity:** Low (sim). Row: Low, inconsistency; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/sim/Draft.gd::INTAKE_COVERED`
- **What:** The comment above INTAKE_COVERED (0.92) says a prospect at a position the club already covers is worth this share. _need_weight uses _intake_covered, which returns AI_INTAKE_COVERED (0.97) for covered positions; INTAKE_COVERED is read only by _intake_ruck_need and _need_by_count, for a third ruck.
- **Impact:** A reader tuning the draft's position needs from the comment would change a value that does not move most covered picks.
- **Recommendation:** The owner decides; one option is to reword the comment or use one value. The document-codebase pass added a note above INTAKE_COVERED.
- **Surfaced in:** [scripts/sim/Draft.gd](../scripts/sim/Draft.gd)
- **Tests:** none: comment drift; tests/test_draft.gd and tests/test_intake.gd read both values; evidence: `grep -n "INTAKE_COVERED\|_intake_covered" scripts/sim/Draft.gd`

### F-034 Four generated scripts/ui/match files have undocumented units, and CoachCloseUp's header names the wrong sheets
- **Severity:** Low (ui/match). Row: Low, drift; no adjustment
- **Status:** ticketed: docs/TODO.md row 222
- **Ticketed:** 2026-12-04, intake Phase 4: the files are generated in the ard-asset-pipeline repo; the fix belongs in its generators.
- **Location:** `scripts/ui/match/VignetteLooks.gd` (tools/add_hair_styles.py), `scripts/ui/match/VignetteInk.gd` (tools/add_ink.py), `scripts/ui/match/VignetteFigures.gd` and `scripts/ui/match/CoachCloseUp.gd` (tools/combine_sheets.py)
- **What:** Each file's header says it is generated by ard-asset-pipeline ("rebuild, don't edit by hand"), and the afl-art-pipeline skill forbids hand-editing VignetteFigures.gd. The generators live in that repo, not this one, so the document-codebase pass left all four files unchanged: their undocumented units stay undocumented here. CoachCloseUp's header also describes the figures_*.png sheets, while its own first line and sheets are coach_hd_*.
- **Impact:** These four files are the only scripts/ui/match files without full doc coverage; a reader of CoachCloseUp's header is pointed at the wrong sheets.
- **Recommendation:** Carry doc comments and the corrected CoachCloseUp header into the generators (tools/add_hair_styles.py, tools/add_ink.py, tools/combine_sheets.py) in ard-asset-pipeline, then rebuild.
- **Surfaced in:** [scripts/ui/match/VignetteFigures.gd](../scripts/ui/match/VignetteFigures.gd) and the other files named in Location
- **Tests:** none: generated source, no behaviour to test; evidence: `grep -n "GENERATED" scripts/ui/match/*.gd`

### F-035 A member's comment sits above the member declared just before it (41 places in scripts/ui/match)
- **Severity:** Low (ui/match). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/ui/match/VignetteCrowd.gd::SEAT_COLS` (seats), `::STAND_W` (stand); `scripts/ui/match/VignetteWeather.gd::GLARE` (draw_sheen); `scripts/ui/match/MatchMotion.gd::FENCE_LOOK` (_fence_brake); `scripts/ui/match/GroundModels.gd::RING_SKIRT` (_ring_mesh); `scripts/ui/match/MatchNotes.gd::CALLS_DID_NOTE` (calls_lines), `::MAX_DUEL_LINES` (duel_feed_line), `::MAX_STORY_LINES` (story_feed_line), `::MAX_HIGH_LINES` (career_high_lines); `scripts/ui/match/Oval3DTurf.gd::_night` (TOWERS_ON), `::_indoor` (INDOOR_AMBIENT), `::_outdoor` (STREET_LIGHT), `::_bounce_tint` (STAND_BOUNCE), `::_golden` (GOLDEN_FROM), `::open_up` (OPEN_ALTS); `scripts/ui/match/PreMatchVignette.gd::_run_path` (RUN_SPAN), `::_ground_to_scene` (BOUNDARY_AT), `::_banner_face` (FACE); `scripts/ui/match/StoppageVignette.gd::contact_shadow` (_contact_tex); `scripts/ui/match/VignetteGround.gd::_ring_columns` (_ring_cache), `::_mcg_trusses` (MCG_TRUSS_EVERY), `::_mcg_towers` (MCG_MAST), `::_ellipse_ring` (_geometry); `scripts/ui/match/Oval3DBroadcast.gd::_replay_shot` (_kick_at); `scripts/ui/match/Oval3DAnim.gd::_start` (_mid_move), `::_end_once` (_off_hands); `scripts/ui/match/Oval3D.gd::sync` (anim_event), `::_on_cheek` (FACE_ROW), `::_kit_edges` (BIND_REACH); `scripts/ui/match/MatchDirector.gd::_restart` (_prev_play), `::_pressure_phases` (_smother_phases), `::_behind_mark` (MARK_PAST_LINE), `::_short_set_shot` (_short_spot), `::_pass_line` (PASS_SIDE), `::SCOOPS` (SCOOP_AT_PACE), `::_injury_kind` and `::_injury_weeks` (injuries), `::down_s` (waits_for_trainers), `::trainers_eta` (TRAINER_REACT), `::press_zone_level` (PRESS_ZONE_STANDING), `::press_zone_field` (PRESS_ZONE_FEATHER)
- **What:** In each pair, the comment that describes one member sits directly above the other, declared just before it, so Godot attaches it to the wrong one. Each entry names the member carrying the note and, in brackets, the other member of the pair.
- **Impact:** A reader of the generated docs finds a description on the wrong member, and the described member looks undocumented.
- **Recommendation:** The owner decides; one option is to move each comment to its member. The document-codebase pass added a `## Note: ... (F-035)` line at each member named in Location and, where the member had none, a comment of its own.
- **Surfaced in:** [scripts/ui/match/MatchDirector.gd](../scripts/ui/match/MatchDirector.gd) and the other files named in Location
- **Tests:** none: comment drift, no test can express a misplaced comment; evidence: `grep -n "(F-035)" scripts/ui/match/*.gd`

### F-036 A comment block opens with or holds lines about a different member (21 places in scripts/ui/match)
- **Severity:** Low (ui/match). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/ui/match/Oval3DRain.gd::haze` (haze_colour); `scripts/ui/match/BroadcastVignette.gd::_sf_face` (_sf_ready); `scripts/ui/match/GroundModels.gd::SEAT_FAR_SHADER` (SEAT_FAR), `::_add_part` (_fix_materials); `scripts/ui/match/MatchNotes.gd::PLAN_UNTIL` (call_lines), `::MIN_DUELS` (duel_story); `scripts/ui/match/Oval3DTowers.gd::DOT_SIZE` (GLOW_PRIORITY); `scripts/ui/match/Oval3DTurf.gd::BALANCE` (_balance), `::EXPOSURE_WET` (WET_NIGHT_OUTSIDE); `scripts/ui/match/OvalStadium.gd::LAMPS` (a line naming no member); `scripts/ui/match/VignetteGround.gd::_arc` (_line); `scripts/ui/match/Oval3DBroadcast.gd::_kick_at` (_replay_shot); `scripts/ui/match/Oval3DAnim.gd::_mid_move` (_start), `::_off_hands` (_end_once); `scripts/ui/match/Oval3D.gd::anim_event` (sync); `scripts/ui/match/MatchDirector.gd::_prev_play` (_restart), `::_smother_phases` (_pressure_phases), `::_short_spot` (_short_set_shot), `::SCOOP_AT_PACE` (SCOOPS), `::injuries` (_injury_kind, _injury_weeks), `::waits_for_trainers` (down_s)
- **What:** In each place a comment block holds lines that describe the member in brackets (or, for LAMPS, no member in the file), next to or instead of lines about the member Godot attaches it to.
- **Impact:** A reader of the generated docs reads another member's description as part of this one's.
- **Recommendation:** The owner decides; one option is to move each line to its member. The document-codebase pass added a `## Note: ... (F-036)` line at each member named in Location.
- **Surfaced in:** [scripts/ui/match/MatchDirector.gd](../scripts/ui/match/MatchDirector.gd) and the other files named in Location
- **Tests:** none: comment drift; evidence: `grep -n "(F-036)" scripts/ui/match/*.gd`

### F-037 Nine values in scripts/ui/match are set or declared and read nowhere
- **Severity:** Low (ui/match). Row: Low, dead code; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/ui/match/AwardWinnerVignette.gd::number`, `scripts/ui/match/BroadcastVignette.gd::SF_PUSH`, `scripts/ui/match/MatchNotes.gd::focus_effect_text`, `scripts/ui/match/Oval3DBannerCloth.gd::_t`, `scripts/ui/match/Oval3DInjury.gd::scenes` (its "seen" key), `scripts/ui/match/VignetteGround.gd::STAND_DEPTH`, `::STAND_RISE`, `::CROWD_TILE`, `scripts/ui/match/VignetteFigures.gd::HAS_TRIM`
- **What:** Nothing in scripts, tests or tools reads these values or calls focus_effect_text. AwardWinnerVignette's number is set by setup_winner, so its jumper number has no effect; Oval3D and a capture tool keep their own copies of STAND_DEPTH and STAND_RISE; HAS_TRIM's own comment already says it is read nowhere.
- **Impact:** A reader may change a value, or pass a number, expecting an effect that never comes.
- **Recommendation:** The owner decides; one option is to remove them or read them where they belong. The document-codebase pass added a note on each but HAS_TRIM.
- **Surfaced in:** [scripts/ui/match/VignetteGround.gd](../scripts/ui/match/VignetteGround.gd) and the other files named in Location
- **Tests:** none: dead code, nothing to call; evidence: `git grep -n -w "SF_PUSH\|focus_effect_text\|CROWD_TILE\|HAS_TRIM" -- scripts tests tools`

### F-038 Six owner comments in scripts/ui/match say something the code does not do
- **Severity:** Low (ui/match). Row: Low, inconsistency; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/ui/match/BroadcastVignette.gd::SF_TALL`, `scripts/ui/match/Oval3DCrowd.gd::_seat`, `scripts/ui/match/Oval3DInjury.gd::scenes`, `scripts/ui/match/PreMatchVignette.gd::set_progress`, `scripts/ui/match/Oval3D.gd::_fig`, `scripts/ui/match/Oval3D.gd::_ump_free`
- **What:** SF_TALL's comment says "(a wide screen)", but _scene_cam uses SF_TALL_WIDE on a wide screen and SF_TALL otherwise. _seat's comment says each sector leans to one club (40-80% home); each supporter's side comes from _side_at (the cheer squads, the members, the away lean toward their end and each bay's own lean). The scenes comment names a "how" key that is never set. set_progress's comment says the players gather "a third of the way"; they gather in at HUDDLE_FROM, 0.2. _fig's comment names "cols", which build() never stores. _ump_free's comment says the field umpire, but for a ball out of bounds _free_umpire picks the boundary umpire.
- **Impact:** A reader tuning the scene from a comment gets a different result from the one it describes.
- **Recommendation:** The owner decides; one option is to reword each comment. The document-codebase pass added a `## Note: ... (F-038)` line at each.
- **Surfaced in:** [scripts/ui/match/Oval3D.gd](../scripts/ui/match/Oval3D.gd) and the other files named in Location
- **Tests:** none: comment drift; evidence: `grep -n "(F-038)" scripts/ui/match/*.gd`

### F-039 Nine values in scripts/ui are declared and read nowhere
- **Severity:** Low (ui). Row: Low, dead code; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/ui/ClubBackdrop.gd::GOLD_EDGE`, `scripts/ui/SeasonReviewScene.gd::_awards_reveal`, `scripts/ui/AwardsCountView.gd::year`, `scripts/ui/SelectionScene.gd::_line_cache`, `scripts/ui/TrainingScene.gd::ROLES`, `scripts/ui/TrainingScene.gd::ROLE_TABS`, `scripts/ui/PitchView.gd::GOAL_LINE_M`, `scripts/ui/MatchScene.gd::BEST_ROW_GAP_PC`
- **What:** GOLD_EDGE is never read; the shader's own edge uniform defaults to 6.0 and is never set. _awards_reveal and _line_cache are never read or written after they are declared. SeasonAwards sets AwardsCountView.year, and nothing reads it. TrainingScene.ROLES is never read. Only the first item of each ROLE_TABS pair is read; the tab words come from GRID_TAB_NAMES. PitchView never reads its GOAL_LINE_M (FormationView has its own copy). MatchScene never reads BEST_ROW_GAP_PC.
- **Impact:** A reader who changes one of these values sees no change on screen.
- **Recommendation:** The owner decides; one option is to delete each unused value, or wire it in where it was meant to apply. The document-codebase pass added a `## Note: ... (F-039)` line at each.
- **Surfaced in:** [scripts/ui/TrainingScene.gd](../scripts/ui/TrainingScene.gd) and the other files named in Location
- **Tests:** none: dead code; evidence: `grep -n "(F-039)" scripts/ui/*.gd`

### F-040 A member's comment sits above a different member (27 places in scripts/ui and scripts/ui/stats)
- **Severity:** Low (ui). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/ui/DraftScene.gd::_detail_id`, `::_side_shape`, `::_row_line`; `scripts/ui/FinalsBracket.gd::_premiers`; `scripts/ui/HubScene.gd::FINALS_WORDS`, `::_upcoming_match`; `scripts/ui/MatchScene.gd::_res`, `::_banner_first`, `::_show_coach_box`, `::_break_line`, `::_plan_row`, `::_call_block`, `::_farewell_for`; `scripts/ui/OffseasonScene.gd::_compact_actions`; `scripts/ui/PitchView.gd::_cue_turnover`, `::caption_origin`, `::_light_texture`; `scripts/ui/PreSeasonScene.gd::_meeting_row`; `scripts/ui/SeasonReviewScene.gd::_start_intake_draft`; `scripts/ui/TeamBuilder.gd::SPINE`, `::_read_only`; `scripts/ui/UiKit.gd::shade_ground`, `::score_colour`, `::club_code_colour`, `::team_wash`, `::team_button`; `scripts/ui/stats/StatsLadder.gd::CLUB_NAME_INSET`
- **What:** Each member's description sits above a neighbouring member, usually the one declared just before it, and sometimes runs into that member's own description. Examples: FinalsBracket._premiers' description sits above HERO_CUP_NARROW; UiKit.team_button's sits above BLACK_CLUB_BUTTON_LUM; the first two lines above HubScene.FINALS_WORDS describe the play button; the doc above PitchView._light_tex starts with paint_kit's description; the comment above StatsLadder.CLUB_NAME_INSET describes the Rating column. Each `## Note` line names where the description actually sits.
- **Impact:** A reader takes the wrong member's description for the one below it.
- **Recommendation:** The owner decides; one option is to move each description back above its member. The document-codebase pass added a `## Note: ... (F-040)` line at each and gave each member its own `##` description.
- **Surfaced in:** [scripts/ui/UiKit.gd](../scripts/ui/UiKit.gd) and the other files named in Location
- **Tests:** none: comment drift; evidence: `grep -n "(F-040)" scripts/ui/*.gd scripts/ui/stats/*.gd`

### F-041 StatsLadder's row-height comment says a narrow row is 40 px; it is 44
- **Severity:** Low (ui/stats). Row: Low, inconsistency; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/ui/stats/StatsLadder.gd::ROW_H`
- **What:** The owner comment by ROW_H says a narrow-screen row is 40 px; ROW_H_NARROW, declared just below, is 44.
- **Impact:** A reader sizing the ladder from the comment expects shorter rows than the phone shows.
- **Recommendation:** The owner decides; one option is to reword the comment to 44. The document-codebase pass added a `## Note: ... (F-041)` line.
- **Surfaced in:** [scripts/ui/stats/StatsLadder.gd](../scripts/ui/stats/StatsLadder.gd)
- **Tests:** none: comment drift; evidence: `grep -n "(F-041)" scripts/ui/stats/*.gd`

### F-042 The project.godot header says the game targets iOS; there is no iOS export preset
- **Severity:** Low (config). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: project.godot's header comment corrected (comment only).
- **Location:** `project.godot`, `export_presets.cfg`
- **What:** The comment at the top of project.godot says the project "Targets desktop (Windows/macOS/Linux) and mobile (Android/iOS)". export_presets.cfg has five presets: Android, Windows Desktop, Web, Android 3D probe and Android with 3D. None is for iOS, macOS or Linux.
- **Impact:** A reader planning a release from the header expects an iOS, macOS or Linux build that the project cannot export as configured.
- **Recommendation:** The owner decides whether to reword the header to the platforms the presets cover or to add the missing presets.
- **Surfaced in:** [architecture/file-tree.md](architecture/file-tree.md)
- **Tests:** none: a config comment, nothing to run; evidence: `grep -n "platform=" export_presets.cfg`

### F-043 icon.svg.import has no icon.svg, and DESIGN.md section 6 still lists icon.svg in a layout that covers a small part of the tree
- **Severity:** Low (docs). Row: Low, dead code and drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the stray icon.svg.import removed; docs/DESIGN.md corrected.
- **Location:** `icon.svg.import`, `docs/DESIGN.md`
- **What:** Commit 7efb2e632 deleted icon.svg and left its import file behind. Nothing references icon.svg; the app icon is `assets/ui/app_icon/app_icon_512.png` (`config/icon` in project.godot). docs/DESIGN.md section 6 ("Repository layout") still lists icon.svg. The same section names 3 of the 32 CSVs in data/ and 24 of the 301 scripts under scripts/, with no scripts/ui/match beyond two files, no scripts/ui/stats, assets/, addons/ or tests/.
- **Impact:** The orphan sidecar is clutter. A reader who takes DESIGN.md section 6 as the map of the repo misses most of it.
- **Recommendation:** The owner decides whether to delete icon.svg.import and whether to trim DESIGN.md section 6 to a pointer to docs/architecture/file-tree.md.
- **Surfaced in:** [architecture/file-tree.md](architecture/file-tree.md)
- **Tests:** none: a stray file and doc drift, nothing to run; evidence: `git log --diff-filter=D --oneline -- icon.svg`

### F-044 LegacyRollover marks a foundation rookie with rookie_list true; the rookie list rules and two readers expect "A" or "B"
- **Severity:** Low (state). Row: Low, type drift and inconsistency; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: LegacyRollover stores "A" for a foundation rookie; a save holding true is lifted to "A" on load (GameState._migrate_rookie_flags), so old saves still load.
- **Location:** `scripts/state/LegacyRollover.gd::_new_player`, `scripts/state/RookieList.gd::is_rookie`, `scripts/state/GameState.gd::_least_worth`, `scripts/ui/MergerCutScene.gd`
- **What:** RookieList's header says a rookie carries `p["rookie_list"]` "A" (Category A) or "B" (Category B), and every other writer sets one of those strings (RookieList, MidseasonDraft, ExpansionBuild). `LegacyRollover._new_player` sets `p["rookie_list"] = true` for a Legacy foundation player whose list is "rookie". `RookieList.is_rookie` and `cat_a_count` still count him as a Category A rookie (`str(true)` is "true", not "" or "B"), but `GameState._least_worth(list, "A")` and MergerCutScene compare the value with "A" and skip him. Confirmed by test: `GameState._least_worth([him], "A")` returns nothing, while `RookieList.cat_a_count` counts him.
- **Impact:** In a Legacy career, a rival that must delist a Category A rookie never picks a foundation rookie stored as `true`, and the merger cut screen would not list him under Category A. Today's 2026 start never runs this code.
- **Recommendation:** Set "A" in `LegacyRollover._new_player`, as the other writers do, and lift a saved `true` to "A" on load.
- **Surfaced in:** [architecture/data-model.md](architecture/data-model.md)
- **Tests:** `tests/run_characterize_features_tests.gd::_test_f044_foundation_rookie_is_category_a`, `tests/run_characterize_features_tests.gd::_test_f044_saved_true_reads_as_category_a` (the characterization tests went with the fix; these pass now)

### F-045 GameState.training_report's comment says it is saved only when set; _save_state always writes it
- **Severity:** Low (state). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/state/GameState.gd::training_report`, `scripts/state/GameState.gd::_save_state`
- **What:** The comment on `training_report` reads "Saved only when set". `_save_state` writes `state["training_report"]` (and `training_block`) on every save, empty or not. Keys that really are saved only when set (`coach_arch`, `plan_known`, `rival_plans`) sit behind an `if not ...is_empty()` check.
- **Impact:** A reader who trusts the comment expects an older save without the key to be the normal case and may skip its default. Loading is unaffected: `_restore_career` reads it with a `{}` default.
- **Recommendation:** Reword the comment to "Saved" or move the write behind an emptiness check like its neighbours.
- **Surfaced in:** [architecture/data-model.md](architecture/data-model.md)
- **Tests:** none: comment drift; evidence: `grep -n "training_report" scripts/state/GameState.gd`

### F-046 Eight workflows fall back to the admin MERGE_TOKEN for the asset fetch, which only needs to read one private repo
- **Severity:** Low (ci). Row: Low, hardening gap with no exploit path shown; no adjustment
- **Status:** ticketed: docs/TODO.md row 221
- **Ticketed:** 2026-12-04, intake Phase 4: the director creates a read-only EPIC_ASSETS_TOKEN later (question box: "Later, make a TODO row"); then the MERGE_TOKEN fallback comes out of the workflows.
- **Location:** `.github/actions/epic-assets/action.yml`, the `token:` input in `.github/workflows/capture.yml`, `fault-scan.yml`, `ground-shots.yml`, `nightly.yml`, `run_on_github.yml`, `tests.yml`, `ui-review.yml` and `web.yml`
- **What:** Each workflow passes `secrets.EPIC_ASSETS_TOKEN || secrets.MERGE_TOKEN` to the Epic assets action, which hands it to `tools/epic_assets.sh` and `tools/ground_assets.sh` as `EPIC_ASSETS_TOKEN`. The fetch only reads the private asset repo. `MERGE_TOKEN` is described in `docs_fast_merge.yml` as an admin's token, used there to merge past the main ruleset. When `EPIC_ASSETS_TOKEN` is unset, an admin credential reaches every job that fetches assets, pull request jobs from this repo included. Anyone who can push a branch here can already reach repo secrets through a workflow, so no new path is shown. Reproduction: restricted file.
- **Impact:** A leak from any of those jobs would expose an admin token instead of a read-only one.
- **Recommendation:** Set `EPIC_ASSETS_TOKEN` to a fine-grained token that can only read the asset repo, and drop the `|| secrets.MERGE_TOKEN` fallback.
- **Surfaced in:** [architecture/external-integrations.md](architecture/external-integrations.md)
- **Tests:** none: a CI credential setting, nothing to run; evidence: `grep -n "EPIC_ASSETS_TOKEN || secrets.MERGE_TOKEN" .github/workflows/*.yml`

### F-047 Three workflows install PyPI packages with no versions pinned
- **Severity:** Low (ci). Row: Low, hardening gap with no exploit path shown; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the three jobs install pinned versions from tools/fault_scan, tools/grounds and tools/visual requirements.txt; SciPy added for ground-shots (director: "Yes, add it").
- **Location:** `.github/workflows/fault-scan.yml`, `.github/workflows/ground-shots.yml`, `.github/workflows/ui-review.yml` (their `pip install` steps)
- **What:** `fault-scan.yml` installs numpy, scipy, trimesh, embreex, shapely, pillow and pytesseract; `ground-shots.yml` installs pillow and numpy; `ui-review.yml` installs pillow. None gives a version, so each run takes whatever PyPI serves that day. The lint job pins its one package (`tools/lint/requirements.txt`: `gdtoolkit==4.5.0`).
- **Impact:** A new release can change or break these jobs between two runs of the same commit, and a bad release would run in CI unreviewed.
- **Recommendation:** Pin the versions in a requirements file per job, as `tools/lint/requirements.txt` does.
- **Surfaced in:** [architecture/external-integrations.md](architecture/external-integrations.md)
- **Tests:** none: a build setting, nothing to run; evidence: `grep -n "pip install" .github/workflows/*.yml`

### F-048 Oval3D.socket_head reads a HEAD_SSS environment variable marked "TEMP test" that a handoff said never to commit; nothing calls the function
- **Severity:** Low (ui/match). Row: Low, drift and dead code with no exploit path shown; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: Oval3D.socket_head, its HEAD_SSS read and _socket_heads removed.
- **Location:** `scripts/ui/match/Oval3D.gd::socket_head`
- **What:** `socket_head` sets the head shader's `sss` value from the environment variable `HEAD_SSS` when it is set, otherwise 0.0. The line carries the comment `# TEMP test`. The player-heads handoff lists "Oval3D.gd HEAD_SSS" under "TEMP, never commit" (`docs/archive/handoffs/player_heads.md`), and the `afl-head-pipeline` skill says the same. Nothing in `scripts/`, `tools/` or `tests/` calls `socket_head`, so no build runs the line today.
- **Impact:** None today. If the function is wired up later, a shipped 3D build would read a test-only environment variable, and the head's look would depend on the machine it runs on.
- **Recommendation:** Remove the environment read (keep the 0.0 default), or remove `socket_head` if the socket-head approach is parked.
- **Surfaced in:** [architecture/api-reference.md](architecture/api-reference.md)
- **Tests:** none: dead code, nothing runs it; evidence: `git grep -n "socket_head\|HEAD_SSS"`

### F-049 The Hub's sacked card says "Two seasons short of the board's goals"; the sack follows board confidence, and the default board takes three poor seasons
- **Severity:** Low (ui). Row: Low, wrong behavior that stores nothing (a wrong line of text); no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the sacked card counts the board's poor seasons: "Three poor seasons and the board ran out of patience." (director: count from history).
- **Location:** `scripts/ui/HubScene.gd::_sacked_card`
- **What:** The card's reason line is fixed: "Two seasons short of the board's goals. Your time at <club> is over." The sacking comes from `scripts/sim/ClubLife.gd::season_end`. A season is poor when the board's confidence ends under the dial step's `poor_season_below`, and missing the goal is not the test ("The sack rides on confidence, not the goal", its comment). The step comes from `scripts/state/GameState.gd::difficulty_rules` through `scripts/sim/DifficultyDials.gd::step`. In `data/difficulty_dials.json`, `board_patience` has `patient` (the default) with `poor_seasons_before_warning` 2, and `fair` and `ruthless` with 1. So Patient warns on the second poor season and sacks on the third. Fair and Ruthless warn on the first and sack on the second. The count is cleared only by a season that meets the goal, so the poor seasons need not be back to back. Confirmed by test: on the Patient board, three poor seasons through `GameState._board_season_end` sack the coach, and the card still reads "Two seasons short of the board's goals."; poor, missed-goal-above-the-line, poor, poor sacks in the fourth year.
- **Impact:** A sacked coach on the default board is told he fell two seasons short when it took three, and is told it was about goals when confidence decided it. The dial's own text ("the third the sack") and the card disagree.
- **Recommendation:** Build the line from the board's history and the dial step (the poor seasons it took, and that confidence decides), or drop the count.
- **Surfaced in:** [domain/user-model.md](domain/user-model.md)
- **Tests:** `tests/run_characterize_features_tests.gd::_test_f049_board_sacks_on_the_third_poor_season`, `tests/run_characterize_features_tests.gd::_test_f049_sacked_card_count_matches_board` (the characterization tests went with the fix; these pass now)

### F-050 DIRECTOR_BIBLE.md rules 5.2.22 and 5.2.24 describe a sacked card with no job offers and coach arcs behind a switch that is off; neither holds
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: Director Bible 5.2.22, 5.2.24 and rules 34, 162, Q4, O6, 19, 116 reworded (director approved each wording in the question box).
- **Location:** `docs/DIRECTOR_BIBLE.md`
- **What:** Rule 5.2.22 says "Today HubScene._sacked_card() only offers Season review and Main menu". The card now lists the clubs with a job open, each with Take the job, and a Retire from coaching button (`scripts/ui/HubScene.gd::_job_offers`). Rule 5.2.24 says coach arcs "are built behind the coach_arcs switch ... off until the director plays a career". No such switch exists. `scripts/state/ClubArcs.gd::on` returns true for any career with a club, so arcs, sackings with offers and club moves run in every career. The switch came in with #867 ("switch coach_arcs, off") and is gone from `scripts/` and `tests/`.
- **Impact:** A reader of the rulings expects sacking to end with only a menu, and coach arcs to be off in the shipped game. Both are wrong for the build.
- **Recommendation:** The director decides; one option is a dated note on each rule saying what shipped.
- **Surfaced in:** [domain/user-model.md](domain/user-model.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `git grep -niE "arcs_on|coach_arcs switch" -- scripts tests` and `grep -n "static func on" scripts/state/ClubArcs.gd`

### F-051 The Coaches.gd header lists coach status as club, free, away or out; CoachMarket also stores and reads "retired"
- **Severity:** Low (sim). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: comments moved to the member they describe or corrected, unused declarations deleted; no behaviour change.
- **Location:** `scripts/sim/Coaches.gd` (the `status` line of the file header), `scripts/sim/CoachMarket.gd::offseason`
- **What:** The header of `Coaches.gd` describes a coach record's `status` as "club (in a job), free (available), away (working outside an AFL coaching job), out (unavailable)". `CoachMarket.offseason` also sets `c["status"] = "retired"` when a coach retires, after `_leave_job(c, year, "retired")`. `CoachMarket._develop` and `CoachMarket._prune` read that value back to skip or archive the coach. `docs/architecture/data-model.md` copied the four values from the header.
- **Impact:** A reader who trusts the header or the data-model doc misses the end state every retired coach ends in, and code written against the four values would treat a retired coach as unknown.
- **Recommendation:** Add `retired` to the header's list. The data-model doc is corrected in this intake.
- **Surfaced in:** [domain/features.md](domain/features.md)
- **Tests:** none: comment drift; evidence: `grep -n "\"retired\"" scripts/sim/CoachMarket.gd` and `grep -n "status" scripts/sim/Coaches.gd`

### F-052 A Youth-only challenge does not stop a new club you coach from signing out-of-contract players up to age 30 in its first season
- **Severity:** Low (state). Row: Low, a challenge rule broken in the player's own single-player career; nothing reaches another account; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: ExpansionBuild skips targets Challenge.block_reason refuses, so a Youth club signs nobody over 24.
- **Location:** `scripts/state/ExpansionBuild.gd::week`, `approach`, `resolve`, `_settle`, `_sign`, `_available`
- **What:** The Youth-only challenge promises "no trades for, or signings of, players over 24" (`scripts/state/Challenge.gd` header), and `Challenge.block_reason` says it is "Called wherever your club acquires a player: trades, free agency and every draft". A new club with the expansion package makes a second round of approaches in its first season (`ExpansionBuild.week` and `resolve` both loop over `first_season(gs)`). `_available` accepts a target under `Expansion.TARGET_MAX_AGE` (30.0), and `_settle` signs him through `_sign` with no call to `Challenge.block_reason`. A Tasmania or Canberra career that keeps the challenge reaches this: the Canberra start keeps it (`scripts/ui/Main.gd::_start_new_career`), and the wait path holds it until you take the club (`scripts/state/GameState.gd::begin_wait_for_club`, `choose_sim_ahead_club`; `tests/test_expansion.gd` keeps a Youth challenge through Tasmania that way). The `ExpansionBuild.gd` header says a coach running the new club himself "comes later", so the club's own choices are made for it. Confirmed by test at the `ExpansionBuild.resolve` seam: a 27-year-old from a rival club, placed as a target for the coach's own first-season club (Geelong standing in, its entry year set to the season), joins under a Youth challenge. The full Tasmania path is not driven. Whether `ExpansionBuild.forced_trade` brings over-24 players to your club under the challenge is not checked.
- **Impact:** A Youth-only career at a new club can field players aged 25 to 29 who arrived without a trade or signing the coach made, against the challenge's own words.
- **Recommendation:** Have the approaches skip, for a club under a challenge, any target `Challenge.block_reason` refuses, or state the exception in the challenge's text.
- **Surfaced in:** [domain/features.md](domain/features.md)
- **Tests:** `tests/run_characterize_features_tests.gd::_test_f052_youth_club_signs_nobody_over_24` (the characterization tests went with the fix; these pass now)

### F-053 The club page heads the match-day side "Best 22" while it lists 23 names and every other screen calls that side the Best 23
- **Severity:** Low (ui). Row: Low, inconsistency in visible copy; stores nothing and reaches no other account; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the heading reads "Best 23" ("Your best 23").
- **Location:** `scripts/ui/ClubPage.gd::_best22`, `scripts/ui/ClubPage.gd::LINES`
- **What:** The club page builds a section headed "Best 22" ("Your best 22" for your own club) and fills it through `_best22` from `GameState.current_side` or `GameState.opponent_side`. Both return `_as_selection(ground, bench)`, and `ClubPage.LINES` lists every line including `BENCH` ("Interchange"). In the game's league the side is 18 on the ground plus `Ratings.INTERCHANGE` (5) on the bench, which `scripts/sim/Ratings.gd::select_22` calls "the match-day 23" and says its own name "predates the fifth interchange". Team selection and contracts call the same side the Best 23 ("Save as my Best 23", `scripts/state/GameState.gd::best23`, the `Contracts.WEIGH_LINE` "best-23 spot"), and `docs/DIRECTOR_BIBLE.md` ruling 60 records "now best 23 after 18+5". The owner doc `docs/VISUAL_STYLE_GUIDE.md` section 5.1 still lists "best 22" among the AFL nouns, and `tests/run_clublink_tests.gd` checks for the "Best 22" heading. In a Legacy season the bench follows the year's interchange (`Ratings.bench`), so a fixed number in the heading is wrong in some years whichever number it uses. Confirmed by test: both MEL's page and your own list 23 names under "Best 22" and "Your best 22".
- **Impact:** The player sees one side under two names, 22 on the club page and 23 everywhere else, and a list of 23 under a heading that says 22.
- **Recommendation:** Head the club page section "Best 23" (or a heading with no number), update the style guide's word list and the club-link test with it.
- **Surfaced in:** [domain/glossary.md](domain/glossary.md)
- **Tests:** `tests/run_characterize_features_tests.gd::_test_f053_club_page_heads_best_23` (the characterization tests went with the fix; these pass now)

### F-054 Load a backup reads a file of any size and trusts the unpacked size the file declares
- **Severity:** Low (state/input). Row: Low, a crash without harm; the only actor shown is someone who hands the player a crafted backup, the target is the game of whoever loads it, and nothing is stored; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: backups over 128 MB, or unpacking past 512 MB, are refused, and a declared size that doesn't match what the save unpacks to is refused; the live save is untouched (director: "Bigger: 128 MB and 512 MB"). Extra bytes under the cap still import, bounded by the cap.
- **Location:** `scripts/ui/SaveFiles.gd::pick_from_device`, `scripts/state/CareerSave.gd::unpacked`, `scripts/state/CareerSave.gd::import_bytes`
- **What:** On desktop and Android the picked file is read whole with `FileAccess.get_file_as_bytes`, with no size limit; on the Web the browser reads it whole into base64. The import gate then decodes the envelope, and `unpacked` passes the envelope's own `size` field to `decompress` as the output buffer size, with no upper bound. The gate checks the shape and the version, not either size. A crafted backup can make the game set aside as much memory as the file asks for. Confirmed by tests/test_owasp.gd (intake:testing-owasp). Reproduction: restricted file.
- **Impact:** Loading such a file could stall or crash the game of whoever loads it. The live save is written only after a good decode, so the career on the device is not changed, though the probe file (`<save>.import`) may be left behind if the game dies mid-decode.
- **Recommendation:** Refuse a backup file above a fixed size before reading it, and refuse an envelope whose declared `size` is above a fixed cap (or more than a set multiple of its packed length) before calling `decompress`.
- **Surfaced in:** [security/security.md](security/security.md)
- **Tests:** `tests/test_owasp.gd::_test_backup_size_caps`, `tests/test_owasp.gd::_test_backup_trailing_bytes_under_cap_import` (the characterization tests went with the fix; these pass now)

### F-055 Going back to the Hub from Season review's draft, a first staff step or a loaded save leaves a second "hub" on the back stack
- **Severity:** Low (ui/navigation). Row: Low, drift: wrong behavior that stores nothing (the back stack lives in memory only); no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: Router.go_over and replace drop an earlier copy of the screen and everything above it; Options' earlier save uses the new Router.go_once.
- **Location:** `scripts/core/Router.gd::replace`, `scripts/core/Router.gd::go_over`, `scripts/ui/DraftScene.gd::_on_finish`, `scripts/ui/SeasonReviewScene.gd::_start_intake_draft`, `scripts/ui/OptionsSheet.gd::_open_saved`
- **What:** `Router.replace` drops the current key and then only the keys equal to the new one sitting directly beneath it, so a "hub" further down stays. Three paths leave two "hub" entries on `Router.stack`. (1) Hub, Season review (`go`), then the National Draft (`go("draft")`): finishing it calls `replace("hub")`, and the stack reads `main, hub, season_review, hub`. (2) Finishing an intake draft when `GameState.first_staff_open()` holds pops the draft and calls `go_over("hub", "staff")`, which pushes "hub" on top of the hub already below (`main, hub, hub, staff` from the Hub's own draft button). (3) Settings on the Hub, then Load a backup or Earlier saves: `_open_saved` calls `go(GameState.resume_screen())`, which pushes a second "hub" over the first. Path (1) repeats every season played through Season review, adding two entries each time until the stack is cleared by `to_main_menu`. Paths (1) and (3) confirmed by real-tap runs in tests/run_user_flows_2_tests.gd and tests/run_user_flows_tests.gd (intake:testing-user-flows); path (2) by reading the code, not run.
- **Impact:** None visible found. Back on the Hub always goes to the main menu (`Router.handle_back`, key "hub") and clears the stack, and every screen opened from the Hub steps back to the top "hub". Code that later steps back past the Hub, or reads `Router.can_go_back()` there, would land on a stale Season review or Hub.
- **Recommendation:** Have `replace` (and `go_over`, `_open_saved`) drop every entry above and including an earlier copy of the key, or reset the stack to `main, hub` whenever the Hub opens.
- **Surfaced in:** [flows/user-flow.md](flows/user-flow.md)
- **Tests:** `tests/run_user_flows_tests.gd::_test_f055_review_draft_leaves_one_hub`, `tests/run_user_flows_tests.gd::_test_f055_earlier_save_leaves_one_hub` (the characterization tests went with the fix; these pass now)

### F-056 export_builds.sh comments say the Android and Windows builds carry every ground; the presets it exports carry no_3d and leave the grounds out
- **Severity:** Low (build). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: tools/export_builds.sh comments corrected (comments only).
- **Location:** `tools/export_builds.sh`, `export_presets.cfg`
- **What:** Before it exports, `tools/export_builds.sh` runs `tools/ground_assets.sh fetch` under the comment "the Android and Windows builds carry every ground", and its size-ceiling comment says "the APK carries every stadium". The script exports the `Android` and `Windows Desktop` presets. Both set `custom_features="no_3d"`, and both list `assets/grounds/*` in `exclude_filter`, so neither build carries a ground model. docs/ITCH_BUILDS.md agrees with the presets: the itch presets carry `no_3d` and leave the 3D files out until 3D 1.0. Only the `Android with 3D` preset keeps the grounds' seat files, and the script never exports it.
- **Impact:** Someone reading the script expects an APK with every stadium and plans size and upload around it. The ground fetch before every export downloads files the exported builds never contain.
- **Recommendation:** The owner decides whether to reword the two comments to match the `no_3d` presets (and drop or keep the ground fetch), or to export `Android with 3D` when 3D ships.
- **Surfaced in:** [operations/configuration.md](operations/configuration.md)
- **Tests:** none: a script comment against a preset filter, nothing to run; evidence: `grep -n "custom_features\|exclude_filter" export_presets.cfg` and `grep -n "ground" tools/export_builds.sh`

### F-057 The tests.yml header says the plan job always runs on GitHub; while QUEUE_RUNNER is "pc" it runs on the PC's afl-plan runner
- **Severity:** Low (ci). Row: Low, drift; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: tests.yml header comment corrected (comment only).
- **Location:** `.github/workflows/tests.yml` (header comment and the `plan` job's `runs-on`)
- **What:** The comment above `concurrency:` in `tests.yml` says "The plan job, always on GitHub, checks that with the runners API". The `plan` job's own comment and its `runs-on` expression send it to the self-hosted `afl-plan` runner whenever `vars.QUEUE_RUNNER` is "pc" and the run is not a fork's pull request; it falls back to `ubuntu-latest` otherwise.
- **Impact:** A reader debugging a stuck plan job looks for it on GitHub's runners while it waits for the PC.
- **Recommendation:** Reword the header to say the plan job runs on `afl-plan` while `QUEUE_RUNNER` is "pc", and on GitHub otherwise.
- **Surfaced in:** [operations/configuration.md](operations/configuration.md)
- **Tests:** none: a workflow comment, nothing to run; evidence: `grep -n "always on GitHub\|afl-plan" .github/workflows/tests.yml`

### F-058 The vendored debug_draw_3d addon is used by no script, loads in every editor session and sends editor-usage telemetry to a third-party host; no intake doc listed it
- **Severity:** Low (tooling). Row: Low, drift and dead code; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: addons/debug_draw_3d removed (40 files).
- **Location:** `addons/debug_draw_3d/debug_draw_3d.gdextension` (vendored, added in bd9dc021a, #1922); `export_presets.cfg` (every preset's `exclude_filter`)
- **What:** No script in `scripts/` or `tools/` calls DebugDraw3D or DebugDraw2D, yet Godot registers the extension (the git-ignored `.godot/extension_list.cfg` lists it) and loads it whenever the project opens in the editor. The addon's README says it collects anonymous editor-usage statistics (library version, engine version, OS, architecture, locale), switched by the editor setting `debug_draw_3d/settings/telemetry_state`. The host `telemetry.dmitriysalnikov.ru` appears in the four editor libraries (Windows x86_64, Linux x86_64 and arm64, macOS universal) and in none of the export-template libraries. Every export preset leaves the addon out, so no player build carries it. `docs/architecture/external-integrations.md` listed every outside service the developer tools talk to without it, and `docs/operations/configuration.md` said its version wasn't recorded (the editor library names docs version 1.7.3).
- **Impact:** Developers' editors report usage to a third party that no doc names, for an addon nothing uses. Whether headless test runs (local and CI, which use the editor binary) also send it is unknown.
- **Recommendation:** Remove the unused addon, or keep it and record `telemetry_state` off as the team's editor setting. Either way, keep it listed in external-integrations.md.
- **Surfaced in:** [operations/analytics-events.md](operations/analytics-events.md), [architecture/external-integrations.md](architecture/external-integrations.md), [operations/configuration.md](operations/configuration.md)
- **Tests:** none: an editor-only vendored binary, no game code to run; evidence: `grep -rlaF "telemetry.dmitriysalnikov.ru" addons/debug_draw_3d/libs` and `grep -rln "DebugDraw3D\|DebugDraw2D" scripts tools --include=*.gd`

### F-059 tools/run_tests.sh gave each run its own user data folder only through XDG_DATA_HOME, which Windows Godot ignores, so local Windows suite runs shared one user:// folder
- **Severity:** Low (tooling). Row: Low, a hardening gap with no harm shown; no adjustment
- **Status:** fixed
- **Location:** `tools/run_tests.sh` (`RUN_DATA` and the suite command line)
- **What:** The script made a new temp folder per run and passed it to every suite process as `XDG_DATA_HOME`. Godot reads that variable on Linux only; on Windows it puts `user://` under `%APPDATA%`, which the script didn't set. Local Windows runs therefore wrote their test saves and settings into Godot's one folder for the project name "Aussie Rules Dynasties", shared by every checkout and worktree on the machine and by the game run from source. Each suite points its saves at `user://test_*` names, so no player save was shown overwritten, but two runs at once could rewrite each other's test saves (the afl-godot-tests skill's APPDATA rule worked around it by hand).
- **Impact:** Parallel local runs on the shared Windows PC could fail on each other's files; a test writing a default `user://` path would have reached the folder the game itself uses.
- **Recommendation:** Applied in intake:testing-setup (a test-script change): the suites also get `APPDATA` set to the run's folder, and the safety guard `tests/safety_guard.gd` stops any run whose user data folder is not inside it.
- **Surfaced in:** [operations/configuration.md](operations/configuration.md)
- **Tests:** none: test tooling, no game code to run; evidence: `bash tools/test_safety_guard.sh` (the "user data folder outside this run's folder" and "unset TEST_RUN_DATA" cases stop the run; the local case passes with the run's own folder), and the `safety_guard` line of any `tools/run_tests.sh` run

### F-060 In a finished career's off-season, GameState still takes recruiting calls (release, trade); only the screens keep them out of reach
- **Severity:** Low (state). Row: Low, a hardening gap with no exploit path shown; a single-player save on the player's own device, and no button reaches the calls; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the recruiting calls answer "career_over" once a career is over.
- **Location:** `scripts/state/GameState.gd::release_player`, `scripts/state/GameState.gd::make_trade` (also `evaluate_trade`, `offer_contract`, `offer_free_agent`, `accept_trade_offer`)
- **What:** A career-over career should accept no list changes. The recruiting calls check the off-season but no blocking state, so once a finished career reaches its off-season, a release or a trade made through `GameState` goes through and is saved. The screens hide these controls, so the gate is screen-only ([authorization matrix, blocking states](security/authorization.md)). Confirmed by tests/run_access_matrix_tests.gd. Reproduction: restricted file.
- **Impact:** None through the screens today. Any future path to these calls (a new button, a cheat or a debug screen) would change a finished career's list.
- **Recommendation:** Refuse the recruiting calls in `GameState` while the career is over, the way `start_next_season` does through `_sacking_settled`.
- **Surfaced in:** [security/authorization.md](security/authorization.md)
- **Tests:** `tests/run_access_matrix_tests.gd::_test_blocking_rows` (B-career-over-release-player, B-career-over-make-trade) (the characterization tests went with the fix; these pass now)

### F-061 Mid-match, Load a backup and Restore still replace the career save when called directly; the lock is in the Options screen only
- **Severity:** Low (state). Row: Low, a hardening gap with no exploit path shown; only the player can call these, and the screen disables them mid-match; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: GameState refuses import and restore while a match is pending: "Finish your match before loading a backup. Your career is unchanged."
- **Location:** `scripts/state/GameState.gd::import_career`, `scripts/state/GameState.gd::restore_saved_career`; the screen lock is `scripts/ui/OptionsSheet.gd::_saves` (`locked`)
- **What:** While a match is pending, `autosave` refuses to write, but `import_career` and `restore_saved_career` only skip their save-first step and still replace the career save. Only the Options screen disables the buttons. Confirmed by tests/run_access_matrix_tests.gd. Reproduction: restricted file.
- **Impact:** None through the screens today. A future path to these calls mid-match would swap the career under a running match.
- **Recommendation:** Refuse import and restore in `GameState` while `pending_match` is set, as `autosave` does.
- **Surfaced in:** [security/authorization.md](security/authorization.md)
- **Tests:** `tests/run_access_matrix_tests.gd::_test_blocking_rows` (B-mid-match-import, B-mid-match-restore) (the characterization tests went with the fix; these pass now)

### F-062 Player ids and custom club codes go into link targets unescaped, so markup in a backup's ids changes what a line shows
- **Severity:** Low (ui/input). Row: Low, wrong display with no harm; the only actor shown is someone who hands the player a crafted backup; links act only on the game's own schemes; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: NameLink.target strips [ and ] from link targets (ClubLink, TraitLink use it); a save whose created club has [ or ] in its code or name drops that club with a warning, other old created clubs still load.
- **Location:** `scripts/ui/NameLink.gd::url`, `scripts/ui/ClubLink.gd::url`, `scripts/state/GameState.gd::_restore_career` (the custom club is registered without `ClubForge.club_problem`)
- **What:** The shown text is escaped, but the id or club code goes into `[url=...]` as it is. An id holding markup characters closes the link early and adds its own markup and link targets. Ids and a custom club's code come from the save, and a restore does not check them again. Confirmed by tests/test_owasp.gd. Reproduction: restricted file.
- **Impact:** A crafted backup can change what name lines show and add links. `_on_meta` acts only on player:, trait: and club: targets, so the worst shown is a mislabelled line or a tap that opens a different player or club.
- **Recommendation:** Escape or refuse markup characters in ids and codes at `NameLink.url` and `ClubLink.url`, and check a restored custom club with `ClubForge.club_problem`.
- **Surfaced in:** none: found by the intake:testing-owasp tests, not by an earlier doc
- **Tests:** `tests/test_owasp.gd::_test_link_target_markup_stays_plain` (the characterization tests went with the fix; these pass now)

### F-063 The backup import gate checks shape and version, not field types; a backup with a field of the wrong type is accepted and its restore stops partway
- **Severity:** Low (state/input). Row: Low, a failed load with no harm to the earlier career; actor: someone who hands the player a crafted backup; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: import_bytes checks each saved field's type (CareerSave.field_problem) and refuses a wrong one.
- **Location:** `scripts/state/CareerSave.gd::import_bytes`, `_blob_at`, `upgrade`; `scripts/state/GameState.gd::_restore_career`
- **What:** The gate needs a Dictionary with a state and a loadable version, then writes the backup as the live save. A state field of the wrong type passes. Loading it then raises a script error in `_restore_career` and returns false with the career half reset. The gate's acceptance is confirmed by tests/test_owasp.gd; the restore failure was confirmed by a one-off scratch probe. Reproduction: restricted file.
- **Impact:** The imported career will not load and the screen it was loading from is left with no career. `import_career` saves the career in memory first, so the previous career stays among the earlier saves (from reading the code).
- **Recommendation:** Check each restored field's type at the gate, or in `_restore_career` before anything is reset, and refuse the backup with the usual "not a career backup" message.
- **Surfaced in:** none: found by the intake:testing-owasp tests, not by an earlier doc
- **Tests:** `tests/test_owasp.gd::_test_backup_field_type_refused` (the characterization tests went with the fix; these pass now)

### F-064 The settings file is read with ConfigFile, which builds engine objects and loads resources named in its text
- **Severity:** Low (state/input). Row: Low, a hardening gap; actor: whoever can already write the app's user data folder (the same person); no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: an object value in settings, or a list holding one, reads as the default.
- **Location:** `scripts/state/GameState.gd::get_setting` (`ConfigFile.load` of `settings_path`)
- **What:** ConfigFile parses its values as engine Variants, so a `[ui]` value can come back as an object, and a resource value makes it load the named resource. Callers such as `forge_player` check the type, but not every caller does. Confirmed by tests/test_owasp.gd and a scratch probe. Reproduction: restricted file.
- **Impact:** None shown from outside the device. It widens what a changed settings file can do beyond plain values.
- **Recommendation:** Read settings as plain values only: refuse any value that is an Object, or store the settings as JSON.
- **Surfaced in:** none: found by the intake:testing-owasp tests, not by an earlier doc
- **Tests:** `tests/test_owasp.gd::_test_settings_value_type_plain` (the characterization tests went with the fix; these pass now)

### F-065 CI actions are pinned by moving tag only and the Godot download is not checksummed
- **Severity:** Low (ci). Row: Low, a supply-chain hardening gap with no harm shown; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: every uses: line pinned to a commit SHA (tag in a comment); every Godot download checked against the release's SHA512-SUMS.txt.
- **Location:** `.github/workflows/*.yml` (`uses: actions/checkout@v4` and others; the `curl -fsSL` Godot download in the 9 workflows that fetch Godot)
- **What:** 67 action references use moving tags (`@v4`, `@v5`) and none is pinned to a commit SHA. The 9 workflows that download Godot do not compare it with a known checksum.
- **Impact:** A changed tag or a swapped download would run in CI with the workflow's token and secrets.
- **Recommendation:** Pin each action to a commit SHA (with Dependabot to bump it), and check the Godot archive against the release's published SHA-512 before unpacking.
- **Surfaced in:** none: found by the intake:testing-owasp evidence commands, not by an earlier doc
- **Tests:** none: CI configuration, no game code to run; evidence: `grep -rhoE "uses: [^ ]+@[^ ]+" .github/workflows | sort | uniq -c` (0 SHA-pinned) and `grep -rn "sha256sum\|sha512sum" .github/workflows` (0 lines)

### F-066 A re-signing's cap check adds salaries in 64-bit integers; a huge salary wraps it, is agreed, and leaves the payroll negative
- **Severity:** Low (state). Row: Low, drift with no actor shown: the offer screen's stepper moves by `Contracts.salary_step()`, so no tap reaches such a salary; no adjustment
- **Status:** fixed
- **Fixed:** 2026-12-04, intake Phase 4: the cap check compares salary with cap room plus the player's own salary, so a huge salary can't overflow past it.
- **Location:** `scripts/state/GameState.gd::offer_contract` (the payroll-plus-salary cap check and the held-room check after it)
- **What:** The salary is floored but has no upper bound. A salary near the 64-bit limit wraps the sum negative, so both cap checks pass, the player accepts, and `my_payroll()` reads negative afterwards, leaving huge cap room. `offer_free_agent` compares `salary > cap_room()` and refuses the same salary. Confirmed by tests/test_owasp_logic.gd. Reproduction: restricted file.
- **Impact:** None through the screens today. Any future input path that takes a typed salary would break the cap.
- **Recommendation:** Compare `salary > cap_room() + int(p.salary)` (as offer_free_agent does), or clamp the salary to the cap before summing.
- **Surfaced in:** none: found by the intake:testing-owasp tests, not by an earlier doc
- **Tests:** `tests/test_owasp_logic.gd::_test_huge_contract_salary_refused` (the characterization tests went with the fix; these pass now)

## Test coverage

| ID | Characterization test | Intended-behavior test |
|----|-----------------------|------------------------|
| F-044 | removed: fixed in intake Phase 4 | `tests/run_characterize_features_tests.gd::_test_f044_foundation_rookie_is_category_a`, `tests/run_characterize_features_tests.gd::_test_f044_saved_true_reads_as_category_a` |
| F-049 | removed: fixed in intake Phase 4 | `tests/run_characterize_features_tests.gd::_test_f049_board_sacks_on_the_third_poor_season`, `tests/run_characterize_features_tests.gd::_test_f049_sacked_card_count_matches_board` |
| F-052 | removed: fixed in intake Phase 4 | `tests/run_characterize_features_tests.gd::_test_f052_youth_club_signs_nobody_over_24` |
| F-053 | removed: fixed in intake Phase 4 | `tests/run_characterize_features_tests.gd::_test_f053_club_page_heads_best_23` |
| F-054 | removed: fixed in intake Phase 4 | `tests/test_owasp.gd::_test_backup_size_caps`, `tests/test_owasp.gd::_test_backup_trailing_bytes_under_cap_import` |
| F-055 | removed: fixed in intake Phase 4 | `tests/run_user_flows_tests.gd::_test_f055_review_draft_leaves_one_hub`, `tests/run_user_flows_tests.gd::_test_f055_earlier_save_leaves_one_hub` |
| F-060 | removed: fixed in intake Phase 4 | `tests/run_access_matrix_tests.gd::_test_blocking_rows` (B-career-over-release-player, B-career-over-make-trade) |
| F-061 | removed: fixed in intake Phase 4 | `tests/run_access_matrix_tests.gd::_test_blocking_rows` (B-mid-match-import, B-mid-match-restore) |
| F-062 | removed: fixed in intake Phase 4 | `tests/test_owasp.gd::_test_link_target_markup_stays_plain` |
| F-063 | removed: fixed in intake Phase 4 | `tests/test_owasp.gd::_test_backup_field_type_refused` |
| F-064 | removed: fixed in intake Phase 4 | `tests/test_owasp.gd::_test_settings_value_type_plain` |
| F-065 | none (CI configuration; evidence commands) | none |
| F-066 | removed: fixed in intake Phase 4 | `tests/test_owasp_logic.gd::_test_huge_contract_salary_refused` |
