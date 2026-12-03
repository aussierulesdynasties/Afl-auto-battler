---
command: intake:existing-docs
verified: 6daa5a3d9
sources: []
related: []
---
# Existing Docs

The project had about 470 tracked Markdown and text docs before intake. 34 describe what the code does now and were checked claim by claim, 13 agent instruction files were checked for broken paths, and the rest are rulings, plans, dated evidence or archives that intake lists but does not correct.

The owner set the scope on 2026-12-03 with three rulings: both bibles get a full claim audit, a historical snapshot that cites removed code in the present tense is a finding, and README's "no network access" line is a finding.

"Claims checked" counts the path and symbol references a script resolved against the tree, plus the numbers and behaviours checked by hand where the row says so. A reference the script missed was checked by hand before it was counted as wrong: most misses were bare file names (`MatchSim.gd`) or inherited members (`Trust` extends `Opinion`).

## Inventory

### Full claim audit

| Doc | Topics covered | Coverage | Claims checked | Wrong (finding ids) | Unverified |
|-----|----------------|----------|----------------|---------------------|------------|
| `README.md` | features, user flow, configuration, onboarding, file tree, data model | partial | 50 refs, about 30 values | F-001, F-002, F-003, F-004, F-005, F-006, F-007, F-008, F-009, F-011, F-012 | 5 |
| `CLAUDE.md` | onboarding, configuration | partial | 19 refs, hook variables | none | 0 |
| `docs/DESIGN.md` | data model, features, file tree, user flow | partial | 89 refs, about 20 values | F-010, F-013 | 0 |
| `docs/RATING_REBUILD.md` | data model, features | partial | 40 refs | none (its missing paths are ones it says were deleted) | 0 |
| `docs/MATCH_VIEW.md` | features, user flow | partial | 15 refs, tempo and speeds | none | 1 |
| `docs/LEAGUE_BALANCE.md` | features | partial | 16 refs | none | 0 |
| `docs/DRAFT_EVALUATION.md` | features | partial | 10 refs, AI scouting range | none | 0 |
| `docs/systems/README.md` | features | mention | index only | none | 0 |
| `docs/systems/FOOTBALL_DNA.md` | features, data model | full | 49 refs, row counts | none | 0 |
| `docs/systems/HISTORICAL_STARTS.md` | features, data model | full | 49 refs | none | 0 |
| `docs/systems/OVAL3D_ANIMATION.md` | features | full | 39 refs | none | 0 |
| `docs/systems/RELATIONSHIPS.md` | features, data model | full | 100 refs | none | 0 |
| `docs/systems/STATS_AND_AWARDS.md` | features, user flow | full | 30 refs | none | 0 |
| `docs/RULE_ENFORCEMENT_HOOKS.md` | configuration, onboarding | partial | 8 refs, hook spot checks | none | 0 |
| `docs/HANDOFF_github_ci.md` | integrations, configuration | partial | 16 refs, workflow schedules | none | 0 |
| `docs/EPIC_ASSETS.md` | integrations | partial | 17 refs | none | 0 |
| `docs/GROUND_ASSETS.md` | integrations | partial | 13 refs | none | 0 |
| `docs/ITCH_BUILDS.md` | configuration | partial | 14 refs | none | 0 |
| `docs/ITCH_UPLOAD.md` | integrations | partial | 6 refs | none | 0 |
| `docs/VISUAL_STYLE_GUIDE.md` | user flow (look) | partial | 20 refs, 11 colours | none | 0 |
| `docs/DATA_SOURCES.md` | data model, integrations | partial | 39 refs, pipeline claims only | none | 0 |
| `tests/README.md` | onboarding, file tree | partial | 51 refs, 156 suites | none | 0 |
| `tools/audit/README.md` | onboarding | partial | 16 refs | none | 0 |
| `tools/balance/README.md` | onboarding, configuration | partial | 23 refs | none | 0 |
| `tools/lint/README.md` | onboarding | partial | 9 refs | none | 0 |
| `tools/inspect/README.md` | onboarding | partial | 7 refs | none | 0 |
| `tools/fault_scan/README.md` | onboarding | partial | 3 refs | none | 0 |
| `tools/state_leagues/README.md` | data model | partial | 6 refs | none | 0 |
| `docs/COMPETITIVE_BALANCE.md` | features | partial | 35 refs | F-014 | 0 |
| `docs/SYSTEM_REALITY_AUDIT.md` | features | partial | 33 refs | F-015 | 0 |
| `docs/DESIGN_BIBLE.md` | features, glossary | mention | 4 code-settled claims | F-018 | most (rulings) |
| `docs/DIRECTOR_BIBLE.md` | features, glossary, configuration | partial | 254 path refs, 59 symbol and value claims | F-016, F-017 | most (rulings) |
| `docs/DESIGN_AUDIT.md` | features | partial | 7 refs | none | 0 |
| `docs/TODO.md` | features | mention | 28 refs | none (the missing file it names is stated as missing) | 0 |

### Mechanical check (paths and symbols resolve)

| Doc | Topics covered | Coverage | Claims checked | Wrong (finding ids) | Unverified |
|-----|----------------|----------|----------------|---------------------|------------|
| `.claude/skills/afl-*/SKILL.md` (10 files) | onboarding | partial | 79 refs | none | 0 |
| `.claude/agents/*.md` (3 files) | onboarding | mention | paths only | none | 0 |

### Inventory only

| Doc | Topics covered | Coverage | Claims checked | Wrong (finding ids) | Unverified |
|-----|----------------|----------|----------------|---------------------|------------|
| `docs/TODO_MERGED.md`, `docs/TODO_RULINGS.md` | features | mention | 0 | none | 0 |
| `docs/COACH_RATE_EVIDENCE_2026-11-06.md`, `docs/COMEBACKS_EVIDENCE_2026-11-05.md`, `docs/FLAGS_EVIDENCE_2026-10-06.md`, `docs/PRESS_REPEAT_EVIDENCE_2026-11-10.md` | features | mention | refs only | none | measurements |
| `docs/KEY_MATCHUPS_AUDIT_2026-10-06.md`, `docs/DRAFT_COMPRESSION.md`, `docs/draft_compression_report.md`, `docs/draft_evaluation_calibration.md`, `docs/PHONE_3D_BUDGET.md` | features | mention | refs only | none | measurements |
| `docs/3D_INVENTORY.md` | file tree | mention | refs only | none (its missing paths are in the private review archive) | 0 |
| `docs/3D_1_0_RELEASE.md`, `docs/3D_ASSET_PLAN.md`, `docs/3D_TRAILER_PLAN.md`, `docs/3D_VIEW_PLAN.md`, `docs/3D_PREINSPECTION.md` | features | mention | refs only | none | plans |
| `docs/MCG_STANDARD.md`, `docs/MCG_ERAS.md`, `docs/CREDITS_3D.md` | features | mention | refs only | none | art standards |
| `docs/GENRE_ENJOYMENT_RESEARCH.md`, `docs/agents/AGENT_TEAMS.md`, `docs/CI_RUNNER.md` | onboarding | mention | refs only | none | 0 |
| `docs/handoff/` (3 files), `docs/faults/adelaide.md` | features | mention | refs only | none (missing paths point at the private review archive) | 0 |
| `docs/archive/` (69 files) | various | archived | 0 | none | 0 |
| `docs/research/` (70 files) | various | mention | 0 | none | 0 |
| `docs/brainstorms/` (2 files) | features | mention | 0 | none | intent |
| `docs/captures/` (11 check notes) | user flow | mention | 0 | none | 0 |
| `tools/grounds/` (100 build notes) | file tree | mention | 0 | none | 0 |
| Asset READMEs: `assets/audio/` (3), `tools/audio/crowd_sources/README.md`, `tools/oval3d/heads/README.md`, the guernsey kit notes | file tree | mention | refs only | none | 0 |

### guard docs-check rows in owner docs

`guard docs-check` reports bare class-name citations in owner docs (for example Contracts.worth in `docs/RATING_REBUILD.md`, GameState._save_state in `docs/systems/RELATIONSHIPS.md`, Oval3D.build in `docs/systems/OVAL3D_ANIMATION.md`) as unresolved, because it cannot map a class name to its file. Every one was checked by hand and exists, except _plan_at_first_bounce in run_matchday_tests.gd in `docs/SYSTEM_REALITY_AUDIT.md`, which drops the `_test` prefix of the real test (added to F-015). They stay in the owner docs as written; they are not findings.

## Coverage gaps

| Intake topic | Covered by | What the intake doc must add |
|--------------|------------|------------------------------|
| data model | `docs/DESIGN.md` section 1, `docs/RATING_REBUILD.md`, `docs/systems/FOOTBALL_DNA.md`, `docs/systems/RELATIONSHIPS.md` (partial) | The whole save schema and GameState shape, the player record, every `data/` CSV |
| file tree | `docs/DESIGN.md` section 6, `README.md`, `tests/README.md` (partial) | The full tree: `scripts/ui`, `tools/`, `assets/`, the 3D folders |
| integrations | `docs/EPIC_ASSETS.md`, `docs/GROUND_ASSETS.md`, `docs/ITCH_UPLOAD.md`, `docs/DATA_SOURCES.md`, `docs/HANDOFF_github_ci.md` (partial) | The runtime ground-pack download (`scripts/ui/match/GroundPacks.gd::fetch`, F-011) and the web JavaScript bridge (`scripts/core/Router.gd`, `scripts/core/WebStorage.gd`) |
| API | none | There is no HTTP API: it is an offline single-player game. The doc says so |
| user model | none | One player, no accounts. The doc says so |
| features | `README.md`, `docs/DESIGN.md` section 4, `docs/systems/*`, `docs/MATCH_VIEW.md`, `docs/DRAFT_EVALUATION.md`, `docs/LEAGUE_BALANCE.md` (partial) | A features index that links the systems docs and covers what they don't |
| glossary | `README.md`, `docs/DESIGN.md`, the bibles (mention) | AFL terms and game terms such as OVR, POT, DNA and synergies |
| security | none | Save files, web storage, the ground-pack download, the signing key kept out of the repo |
| authorization | none | No roles. The doc says so |
| user flow | `README.md`, `docs/DESIGN.md` section 3, `docs/systems/STATS_AND_AWARDS.md` (partial) | The full screen flow through `scripts/core/Router.gd` |
| configuration | `README.md` "Exporting", `docs/RULE_ENFORCEMENT_HOOKS.md`, `CLAUDE.md`, `docs/ITCH_BUILDS.md`, `tools/balance/README.md` (partial) | Settings keys, autoloads, difficulty dials, CI variables |
| analytics | none | No analytics or telemetry in `scripts/`. The doc says so |
| onboarding | `README.md` "Running it", `tests/README.md`, `CLAUDE.md` (partial) | The docs index, at `docs/README.md` |

## Unverified claims

| Doc | Claim | Why no code can settle it |
|-----|-------|---------------------------|
| `README.md` | A match takes "about ninety seconds" at the default 4x | A wall-clock timing. It also conflicts with `docs/MATCH_VIEW.md`'s "4 to 5 minutes at 4x"; one of them is out of date |
| `docs/MATCH_VIEW.md` | A match takes 4 to 5 minutes at 4x | A wall-clock timing; see the row above |
| `README.md` | Morale nudges form by up to 3% | Not checked in this pass |
| `README.md` | An unhappy player asks 25% more to re-sign | Not checked in this pass |
| `README.md` | A rival gains at most 2 rating points a season from training | Not checked in this pass |
| `README.md` | Rising Star needs 8 or more games | Not checked in this pass; the age limit of 21 holds (`scripts/sim/Awards.gd::RISING_STAR_AGE`) |
| `docs/DESIGN_BIBLE.md` | Vision, pillars, principles, the feature test, balance, what the game will not have | Design intent. Three code-settled lines hold: portrait only on phones, no light theme, no real-money purchases |
| `docs/DIRECTOR_BIBLE.md` | The director's rulings | Design intent and team process; its code-settled numbers (18 plus 5 interchange, an All-Australian team of 23, five good traits, growth counting 0.6, dual-ruck margin 5) hold; the wrong ones are F-016 and F-017 |
| Evidence docs (`*_EVIDENCE_*`, `docs/KEY_MATCHUPS_AUDIT_2026-10-06.md`, `docs/draft_*`) | Measured rates from audit runs | Measurements taken on a past commit; rerunning them is a balance task, not a doc check |

## Accuracy audit

Run at 6daa5a3d9. Human-voice pass: done by hand (no plugin installed).

Each Wrong row was rechecked:

- F-001 to F-018 each have a Summary row and a Findings entry in `docs/intake-findings.md`.
- Every Location resolves: `scripts/state/GameState.gd::begin_draft`, `scripts/sim/Contracts.gd::MIN_LIST`, `scripts/sim/Expansion.gd::FOUNDATION_SIZE`, `scripts/sim/Traits.gd::MAX_GOOD`, `scripts/sim/Traits.gd::SYNERGIES`, `scripts/sim/Awards.gd::AA_SLOTS`, `tests/run_calibration_tests.gd::STAT_TOLERANCE`, `scripts/sim/Attributes.gd::KEYS`, `scripts/state/GameState.gd::begin_real_lists`, `scripts/core/GameDB.gd::_load_draftees`, `scripts/ui/match/GroundPacks.gd::fetch`, `scripts/sim/Prospects.gd::age_player`, `scripts/sim/Ratings.gd::FLOW`, `scripts/sim/MatchSim.gd::WEATHER_RATES`. F-014 to F-017 point at the doc file, since the code they cite is gone.
- The quoted text was matched against the docs with grep at this commit: README "40-player lists", "32-44", "generated list of 36", "up to two good traits", the six synergy lines, the All-Australian line, "past 7%", "13 attributes", "Inherit 2026 lists", "No network access is required by the game", "(30% at 21, 15% by 28)"; DESIGN.md "56 researched 2026 prospects" and the `stoppage_share` line; COMPETITIVE_BALANCE's "Now" lines; DESIGN_BIBLE's weather question.
- The removed symbols in F-014, F-015 and F-017 were searched for in `scripts/` and not found; the removing commits for F-014 are named in the finding.

Not checked: the four README rows marked "Not checked" above, and anything inside the archive, research, ground notes and evidence docs beyond their path references.
