# Intake Findings

Issues found while running intake on 2026-12-03, at intake/2026-12-03 0ac29136d. Found by reading code to
document and test it, not by a dedicated audit, so the list is a starting backlog. Findings are suspected
until triaged.

**Status values:** `open` (default), `ticketed: <ref>`, `accepted-risk`, `fixed`, `invalid`.

## Summary

| ID | Finding | Severity | Area | Status | Surfaced by |
|----|---------|----------|------|--------|-------------|
| F-001 | README says League Draft lists hold 40 players; the code builds 44 | Low | docs | open | intake:existing-docs |
| F-002 | README gives the list size as 32-44; the code's minimum is 37 | Low | docs | open | intake:existing-docs |
| F-003 | README says expansion clubs arrive with a generated list of 36; the code generates 30 | Low | docs | open | intake:existing-docs |
| F-004 | README says a player carries up to two good traits, under old trait names; the code allows five | Low | docs | open | intake:existing-docs |
| F-005 | README's synergy requirements differ from the code's | Low | docs | open | intake:existing-docs |
| F-006 | README's All-Australian line-up differs from the code's | Low | docs | open | intake:existing-docs |
| F-007 | README says CI fails past 7% on any team stat; clearances get 10% | Low | docs | open | intake:existing-docs |
| F-008 | README describes a 13-attribute rating model; the code has 18 attributes | Low | docs | open | intake:existing-docs |
| F-009 | README calls the real-lists start future work; it has shipped | Low | docs | open | intake:existing-docs |
| F-010 | DESIGN.md says the opening draft has 56 prospects; the code loads 77 | Low | docs | open | intake:existing-docs |
| F-011 | README says the game needs no network access; builds without ground models download them | Low | docs | open | intake:existing-docs |
| F-012 | README describes summer growth toward POT and POT-based training prices; the code has neither | Low | docs | open | intake:existing-docs |
| F-013 | DESIGN.md's match-restart tunables are out of date | Low | docs | open | intake:existing-docs |
| F-014 | COMPETITIVE_BALANCE.md cites three removed functions in the present tense | Low | docs | open | intake:existing-docs |
| F-015 | SYSTEM_REALITY_AUDIT.md cites ten removed symbols | Low | docs | open | intake:existing-docs |
| F-016 | DIRECTOR_BIBLE.md links to files that are no longer in the repo | Low | docs | open | intake:existing-docs |
| F-017 | DIRECTOR_BIBLE.md cites removed or renamed code symbols as current | Low | docs | open | intake:existing-docs |
| F-018 | DESIGN_BIBLE.md says the weather system is not designed; weather already drives the match engine | Low | docs | open | intake:existing-docs |
| F-019 | A GameDB comment calls the 2026 draft class the "top 50 plus six"; the class file has 77 rows, and Godot attaches the comment to UNICORNS | Low | core | open | intake:document-codebase |
| F-020 | Banners._milestone_key's comment omits its "club" result | Low | core | open | intake:document-codebase |
| F-021 | ComebackTelling.ORDINALS is never read | Low | core | open | intake:document-codebase |
| F-022 | LeagueStories: the comment for _goals sits above _pt_adj, so Godot attaches it to _pt_adj | Low | core | open | intake:document-codebase |
| F-023 | GameState: the header's lines about real names attach to new_career_setup_requested | Low | state | open | intake:document-codebase |
| F-024 | GameState: the vignettes setting's comment sits above screen_size | Low | state | open | intake:document-codebase |
| F-025 | GameState: autosave's comment sits above the saves_written counter | Low | state | open | intake:document-codebase |
| F-026 | GameState: banner_context's comment sits above BANNER_FINALS and omits two of its keys | Low | state | open | intake:document-codebase |

## Open questions

| # | Command | Question | Draft decision |
|---|---------|----------|----------------|

## Findings

### F-001 README says League Draft lists hold 40 players; the code builds 44
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/state/GameState.gd::begin_draft`
- **What:** README.md opens with "the 669 players plus the 77 prospects of the 2026 class - in the 2027 League Draft (40-player lists)". The draft pool is every rated player plus every draftee, padded with generated depth players to (`Ratings.LIST_SIZE` + 2) per club, and `scripts/sim/Draft.gd::_init` sets each club's target to `Ratings.LIST_SIZE`, which is 44.
- **Impact:** A reader planning a draft or checking a save expects 40-man lists and a pool of only real players.
- **Recommendation:** Say 44-player lists, and say the pool is topped up with generated depth players.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "LIST_SIZE" scripts/sim/Ratings.gd scripts/sim/Draft.gd scripts/state/GameState.gd`

### F-002 README gives the list size as 32-44; the code's minimum is 37
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/sim/Contracts.gd::MIN_LIST`
- **What:** README.md's free-agency text says "list space (32-44 players)". The code sets `MIN_LIST := 37` and `MAX_LIST := 44`.
- **Impact:** A player reading the README thinks a list can drop to 32.
- **Recommendation:** Say 37-44.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "MIN_LIST\|MAX_LIST" scripts/sim/Contracts.gd`

### F-003 README says expansion clubs arrive with a generated list of 36; the code generates 30
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/sim/Expansion.gd::FOUNDATION_SIZE`
- **What:** README.md's "Next season" row says each expansion club arrives "with a generated list of 36". The code generates `FOUNDATION_SIZE := 30` foundation players and then adds `SIGNINGS := 18` signings from other clubs, before concession picks.
- **Impact:** The README misstates how an expansion club's first list is built.
- **Recommendation:** Describe the 30 generated players plus 18 signings.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "FOUNDATION_SIZE\|SIGNINGS" scripts/sim/Expansion.gd`

### F-004 README says a player carries up to two good traits, under old trait names; the code allows five
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/sim/Traits.gd::MAX_GOOD`
- **What:** README.md says "Each player has up to two good traits" and its trait table names "Ruck king" and "Big-game player". The code sets `MAX_GOOD := 5`, and `scripts/sim/Traits.gd::DEFS` names the traits "Tap ruck" and "Big Game" and adds a Leadership trait the table does not list.
- **Impact:** Players look up traits by names the game does not show, and the trait cap is wrong.
- **Recommendation:** Rebuild the trait table from `Traits.DEFS` and state the five-trait cap.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "MAX_GOOD\|tap_ruck\|big_game\|leadership" scripts/sim/Traits.gd`

### F-005 README's synergy requirements differ from the code's
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/sim/Traits.gd::SYNERGIES`
- **What:** README.md lists Engine room as 2 bulls, Tall-small forward line as an aerial forward and a crumber, Intercept wall as 2 interceptors, Supply line as 2 ball magnets and a playmaker. The code needs 4 bulls; 2 aerials and 2 crumbers; 2 interceptors and 1 lockdown; 3 ball magnets and 1 playmaker. Lockdown unit (3) and Running machine (3) match.
- **Impact:** A coach building toward a synergy from the README falls short of it.
- **Recommendation:** Copy the requirements from `Traits.SYNERGIES`.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n -A3 "SYNERGIES" scripts/sim/Traits.gd`

### F-006 README's All-Australian line-up differs from the code's
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/sim/Awards.gd::AA_SLOTS`
- **What:** README.md gives the team as "1 ruck, 7 mids, 5 defenders, 5 forwards, 4 bench; 12+ games". The code picks 1 ruck, 5 mids, 6 defenders, 6 forwards and `AA_BENCH := 5` bench players; the 12-game minimum (`AA_MIN_GAMES`) holds.
- **Impact:** The award description is wrong in four of its five numbers.
- **Recommendation:** Say 1 ruck, 5 mids, 6 defenders, 6 forwards, 5 bench.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "AA_SLOTS\|AA_BENCH\|AA_MIN_GAMES" scripts/sim/Awards.gd`

### F-007 README says CI fails past 7% on any team stat; clearances get 10%
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `tests/run_calibration_tests.gd::STAT_TOLERANCE`
- **What:** README.md says CI fails when a team stat drifts "past 7%". The calibration suite uses `TOLERANCE := 0.07` with an override `STAT_TOLERANCE := {"Clearances": 0.10}`.
- **Impact:** Someone reading a clearance drift of 8% would expect a red check that never comes.
- **Recommendation:** Name the clearances exception.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "TOLERANCE" tests/run_calibration_tests.gd`

### F-008 README describes a 13-attribute rating model; the code has 18 attributes
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/sim/Attributes.gd::KEYS`
- **What:** README.md says "Ratings.gd: real season stats -> 13 attributes", says the Stat guide "explains all 13 stats", and calls `tools/sim_harness.py` a "ratings mirror". `Attributes.KEYS` has 18 attributes, and the overall rating is computed in `scripts/sim/Rating.gd::stretch`, not in Ratings.gd. Whether sim_harness still mirrors the ratings is unknown.
- **Impact:** A reader looking for how ratings work goes to the wrong file and counts the wrong number of stats.
- **Recommendation:** Say 18 attributes, point at Attributes.gd and Rating.gd, and recheck the sim_harness line.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n -A6 "const KEYS" scripts/sim/Attributes.gd`

### F-009 README calls the real-lists start future work; it has shipped
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/state/GameState.gd::begin_real_lists`
- **What:** README.md says "Accepted future work, not current behaviour: ARD-M5-016 will offer Inherit 2026 lists". `GameState.begin_real_lists` exists and `scripts/ui/Main.gd` offers the real-lists start.
- **Impact:** Readers think a shipped start mode is missing.
- **Recommendation:** Move the paragraph into the current-behaviour description.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "begin_real_lists" scripts/state/GameState.gd scripts/ui/Main.gd`

### F-010 DESIGN.md says the opening draft has 56 prospects; the code loads 77
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/core/GameDB.gd::_load_draftees`
- **What:** docs/DESIGN.md's introduction says "669 appearance-based 2026 players plus 56 researched 2026 prospects". `_load_draftees` loads every row of `data/draftees_2026.csv`, which has 77, and README.md itself says 77.
- **Impact:** The two top docs disagree on the size of the draft class.
- **Recommendation:** Say 77.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `tail -n +2 data/draftees_2026.csv | wc -l`

### F-011 README says the game needs no network access; builds without ground models download them
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/ui/match/GroundPacks.gd::fetch`
- **What:** README.md says "No network access is required by the game." `GroundPacks.fetch` downloads a ground pack over HTTP from the manifest's `base_url` (`res://ground_packs.json`) and caches it in `user://grounds/`, for builds that do not carry the ground models.
- **Impact:** Offline players of a pack build get no 3D ground, and the README gives no warning.
- **Recommendation:** Say which builds download ground packs and what happens offline.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "HTTPRequest\|base_url\|func fetch" scripts/ui/match/GroundPacks.gd`

### F-012 README describes summer growth toward POT and POT-based training prices; the code has neither
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/sim/Prospects.gd::age_player`
- **What:** README.md says the off-season closes part of the gap to POT "(30% at 21, 15% by 28)" and "Training is up to half price below POT and 50% dearer above it." `Prospects.age_player` says there is no growth toward potential in the summer (director, 2026-11-17), and `scripts/sim/Growth.gd::cost` is "the training price; no potential pricing".
- **Impact:** Two development rules a player plans around do not exist.
- **Recommendation:** Remove both sentences, or replace them with the current development rule.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "potential" scripts/sim/Prospects.gd scripts/sim/Growth.gd`

### F-013 DESIGN.md's match-restart tunables are out of date
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/sim/Ratings.gd::FLOW`
- **What:** docs/DESIGN.md section 3 gives `stoppage_share` 0.50, `metres_gain_mean` 8.8, `max_touches_per_chain` 14 (and "max 11" in its loop diagram) and `rebound_from` -18. In `Ratings.T` they are 0.42, 9.7 and 14; `Ratings.FLOW`, which replaces T for every match, sets 11.3 and 10. `rebound_from` exists only in `tools/sim_harness.py`, not in game code.
- **Impact:** Anyone tuning the match engine from DESIGN.md starts from the wrong numbers.
- **Recommendation:** Quote the values from T and FLOW and drop `rebound_from`.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "stoppage_share\|metres_gain_mean\|max_touches_per_chain" scripts/sim/Ratings.gd; grep -rn "rebound_from" scripts`

### F-014 COMPETITIVE_BALANCE.md cites three removed functions in the present tense
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `docs/COMPETITIVE_BALANCE.md`
- **What:** The doc says, in the present tense ("Now ..."), that the game works through Potential.growth, Prospects.renormalise_league and ClubLife.pick_event. All three are gone: Potential.growth removed in 80acbc474 (2026-11-30), Prospects.renormalise_league in b987c07d9 (2026-11-17), ClubLife.pick_event in fc7f554f6 (2026-10-11).
- **Impact:** A reader takes a historical balance report as a description of today's game.
- **Recommendation:** Mark the doc as a dated snapshot, or update the "Now" lines.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -rn "func growth\|func renormalise_league\|func pick_event" scripts`

### F-015 SYSTEM_REALITY_AUDIT.md cites ten removed symbols
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `docs/SYSTEM_REALITY_AUDIT.md`
- **What:** The audit describes current behaviour through ten symbols that no longer exist: CoachReport.PLAN_EFFECTS, CoachReport.PLAN_SUMMARY, Draft.ai_lists, Draft.is_complete_size, Draft.pick_number_in_round, MatchSim.average_energy, MatchSim.counter_to, Matchup.STANDING_WORDS (now in `scripts/sim/MediaConference.gd`), Potential.growth and Squad.best_on_ground. It also cites the test _plan_at_first_bounce in run_matchday_tests.gd, whose real name is `tests/run_matchday_tests.gd::_test_plan_at_first_bounce`.
- **Impact:** The doc's verdicts on which systems are real can no longer be traced to code.
- **Recommendation:** Mark it as a dated snapshot, or redo the audit against current code.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -rn "PLAN_EFFECTS\|ai_lists\|average_energy\|counter_to\|best_on_ground" scripts`

### F-016 DIRECTOR_BIBLE.md links to files that are no longer in the repo
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `docs/DIRECTOR_BIBLE.md`
- **What:** The bible makes 109 references to 94 distinct paths that do not exist; 85 of them are under the removed docs/roadmap/ folder. 90 of the lines say the file was removed; 19 do not, for example docs/agents/STATUS.md (six references), tests/expected_checks.txt, docs/STORYLINES.md, docs/ROADMAP.md, docs/roadmap/open-requirements.md, docs/handoff/trade_e_growth.patch and docs/superpowers.
- **Impact:** A reader following a ruling's source finds nothing, and the 19 unmarked links read as live.
- **Recommendation:** The director decides; one option is to mark the 19 unmarked references as removed. The bible changes only with his consent.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -o "docs/roadmap/[A-Za-z0-9_./-]*" docs/DIRECTOR_BIBLE.md | sort -u | wc -l; ls docs/roadmap`

### F-017 DIRECTOR_BIBLE.md cites removed or renamed code symbols as current
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `docs/DIRECTOR_BIBLE.md`
- **What:** Rule 36 cites Potential.growth, rule 48 cites Ratings.listed_secondary, two question entries cite Ratings.build_norm_params, and a draft ruling cites Draft.AI_EVAL_SD. The first three are gone; the last is now `scripts/sim/Draft.gd::AI_EVAL_SD_MIN` and `AI_EVAL_SD_MAX` (the 1-5 range it quotes holds).
- **Impact:** Rulings point at code that cannot be found, so checking a ruling against the game takes a git search.
- **Recommendation:** The director decides; one option is a note on each naming the current symbol or saying it was removed.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -rn "listed_secondary\|build_norm_params\|AI_EVAL_SD" scripts`

### F-018 DESIGN_BIBLE.md says the weather system is not designed; weather already drives the match engine
- **Severity:** Low (docs). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/sim/MatchSim.gd::WEATHER_RATES`
- **What:** The bible's open questions say "How does weather affect a match? It is decided that it matters; the system is not designed." `scripts/sim/Weather.gd::CONDITIONS` defines perfect, wet, windy and hot, and `MatchSim.WEATHER_RATES` changes match rates by condition.
- **Impact:** The open question reads as if no weather rule exists, so a session could build a second one.
- **Recommendation:** The director decides whether the current weather rule answers his question; the bible changes only with his consent.
- **Surfaced in:** [intake-existing-docs.md](intake-existing-docs.md)
- **Tests:** none: doc drift, no test can express a wrong sentence in a doc; evidence: `grep -n "CONDITIONS\|WEATHER_RATES" scripts/sim/Weather.gd scripts/sim/MatchSim.gd`

### F-019 A GameDB comment calls the 2026 draft class the "top 50 plus six"; the class file has 77 rows, and Godot attaches the comment to UNICORNS
- **Severity:** Low (core). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/core/GameDB.gd::UNICORNS`
- **What:** The `##` block above UNICORNS opens with four lines about data/draftees_2026.csv, "Rookie Me Central August-2026 top 50 plus six names it missed" (56 players). The file has 77 player rows, which `scripts/core/GameDB.gd::_load_draftees` loads in full. Because the block sits directly above UNICORNS, Godot's documentation shows those four lines as part of UNICORNS's description. Related to F-010 (DESIGN.md's 56).
- **Impact:** A reader of the comment or the generated docs expects a 56-man class and finds the draft text on the wrong member.
- **Recommendation:** The owner decides; one option is to move the four lines above _load_draftees and give the current count. The document-codebase pass added a note under the block rather than changing it.
- **Surfaced in:** [scripts/core/GameDB.gd](../scripts/core/GameDB.gd)
- **Tests:** none: comment drift, no test can express a wrong sentence in a comment; evidence: `tail -n +2 data/draftees_2026.csv | wc -l; grep -n "top 50 plus six" scripts/core/GameDB.gd`

### F-020 Banners._milestone_key's comment omits its "club" result
- **Severity:** Low (core). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/core/Banners.gd::_milestone_key`
- **What:** The comment says the function returns "debut", "farewell", a round milestone or "". The code also returns "club" when the milestone is games at this club (ms["club"] true), and checks that first.
- **Impact:** A reader adding banner text for a club milestone would not learn its key from the comment.
- **Recommendation:** The owner decides; one option is to add "club" to the comment. The document-codebase pass added a note under it.
- **Surfaced in:** [scripts/core/Banners.gd](../scripts/core/Banners.gd)
- **Tests:** none: comment drift, no test can express a wrong sentence in a comment; evidence: `grep -n -A8 "func _milestone_key" scripts/core/Banners.gd`

### F-021 ComebackTelling.ORDINALS is never read
- **Severity:** Low (core). Row: Low, dead code; no adjustment
- **Status:** open
- **Location:** `scripts/core/ComebackTelling.gd::ORDINALS`
- **What:** The constant lists the quarter words "first" to "fourth", but nothing in scripts/, tests/ or tools/ reads it; `scripts/core/ComebackTelling.gd::_quarter_word` holds its own list, with "last" for the fourth.
- **Impact:** A change to ORDINALS would have no effect, and the two lists can drift apart.
- **Recommendation:** The owner decides whether to remove it or have _quarter_word read it.
- **Surfaced in:** [scripts/core/ComebackTelling.gd](../scripts/core/ComebackTelling.gd)
- **Tests:** none: dead code, nothing to run; evidence: `grep -rn "ORDINALS" scripts tests tools`

### F-022 LeagueStories: the comment for _goals sits above _pt_adj, so Godot attaches it to _pt_adj
- **Severity:** Low (core). Row: Low, inconsistency; no adjustment
- **Status:** open
- **Location:** `scripts/core/LeagueStories.gd::_pt_adj`
- **What:** The line `## "one goal", "seven goals"` describes `_goals` but sits directly above `_pt_adj`'s own comment, so Godot's documentation shows it as the first line of _pt_adj's description; _goals had no comment.
- **Impact:** The generated docs describe _pt_adj with an example of a different function.
- **Recommendation:** The owner decides; one option is to move the line above _goals. The document-codebase pass added a note above _pt_adj and a comment on _goals.
- **Surfaced in:** [scripts/core/LeagueStories.gd](../scripts/core/LeagueStories.gd)
- **Tests:** none: comment placement, no test can express it; evidence: `grep -n -B2 "func _pt_adj" scripts/core/LeagueStories.gd`

### F-023 GameState: the header's lines about real names attach to new_career_setup_requested
- **Severity:** Low (state). Row: Low, inconsistency; no adjustment
- **Status:** open
- **Location:** `scripts/state/GameState.gd::new_career_setup_requested`
- **What:** Three `##` lines near the top of the file ("Every real player is shown under his AFL name ... An old settings file's display/real_names is ignored.") sit directly above the flag's own comment, with no blank line between, so Godot's documentation shows them as the first part of new_career_setup_requested's description. They describe how players are named (see `scripts/state/RealNamesSwap.gd`), not the flag.
- **Impact:** The generated docs describe a navigation flag with a naming rule, and the naming rule has no home of its own.
- **Recommendation:** The owner decides; one option is to move the three lines into the file's header block. The document-codebase pass added a note above the flag.
- **Surfaced in:** [scripts/state/GameState.gd](../scripts/state/GameState.gd)
- **Tests:** none: comment placement, no test can express it; evidence: `sed -n 8,13p scripts/state/GameState.gd`

### F-024 GameState: the vignettes setting's comment sits above screen_size
- **Severity:** Low (state). Row: Low, inconsistency; no adjustment
- **Status:** open
- **Location:** `scripts/state/GameState.gd::screen_size`
- **What:** The comment "Vignettes (ROADMAP §1.11): the match-day scenes ... On by default." sits directly above `func screen_size`, so Godot attaches it to screen_size, which returns the saved screen size. The setting it describes is `scripts/state/GameState.gd::vignettes_on`, which had no comment.
- **Impact:** The generated docs describe screen_size as the vignettes switch.
- **Recommendation:** The owner decides; one option is to move the comment above vignettes_on. The document-codebase pass added a note above screen_size and a comment on vignettes_on.
- **Surfaced in:** [scripts/state/GameState.gd](../scripts/state/GameState.gd)
- **Tests:** none: comment placement, no test can express it; evidence: `grep -n -B5 "func screen_size" scripts/state/GameState.gd`

### F-025 GameState: autosave's comment sits above the saves_written counter
- **Severity:** Low (state). Row: Low, inconsistency; no adjustment
- **Status:** open
- **Location:** `scripts/state/GameState.gd::saves_written`
- **What:** The lines "Save if there is a career and no live match is half played ... the last save (from before the match) is the consistent one to keep." describe `scripts/state/GameState.gd::autosave`, but they sit directly above the counter's own comment ("Full saves written this run"), so Godot attaches both to saves_written; autosave, further down, had no comment.
- **Impact:** The generated docs give a counter the save rule and give autosave nothing.
- **Recommendation:** The owner decides; one option is to move the three lines above autosave. The document-codebase pass added a note above saves_written and a comment on autosave.
- **Surfaced in:** [scripts/state/GameState.gd](../scripts/state/GameState.gd)
- **Tests:** none: comment placement, no test can express it; evidence: `grep -n -B5 "^var saves_written" scripts/state/GameState.gd`

### F-026 GameState: banner_context's comment sits above BANNER_FINALS and omits two of its keys
- **Severity:** Low (state). Row: Low, drift; no adjustment
- **Status:** open
- **Location:** `scripts/state/GameState.gd::banner_context`
- **What:** The comment "The run-through banner's occasion for a match ... {home, away, us, round, marquee, final, must_win, spoon, first_game, premiers, milestone, year, seed}" sits directly above `const BANNER_FINALS`, so Godot attaches it to the constant, and banner_context had no comment. The function's result also carries "flags" (your premiership years, at your own home games) and "weather", which the list leaves out.
- **Impact:** A reader of the generated docs finds the banner's occasion on a lookup table, and a reader of the comment misses two keys the banner scene can read.
- **Recommendation:** The owner decides; one option is to move the comment above banner_context and add the two keys. The document-codebase pass added a note above BANNER_FINALS and a comment on banner_context.
- **Surfaced in:** [scripts/state/GameState.gd](../scripts/state/GameState.gd)
- **Tests:** none: comment drift, no test can express a wrong sentence in a comment; evidence: `grep -n -A30 "func banner_context" scripts/state/GameState.gd`

## Test coverage

| ID | Characterization test | Intended-behavior test |
|----|-----------------------|------------------------|
