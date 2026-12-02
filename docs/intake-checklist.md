# Intake Checklist

Started 2026-12-03 on branch intake/2026-12-03 at 0ac29136d. One item per command; check an item only
after its verification ran in the same session, and add an indented note with the date, the commit and
the evidence on the lines right below the item.

## Phase 1: Document

- [x] Start the findings tracker: `docs/intake-findings.md` with the shape in `references/intake/findings.md`, commit trailer `Intake: intake:findings-tracker`
  - 2026-12-03: tracker created with the template shape, header names intake/2026-12-03 at 0ac29136d. Findings: none. Run decisions from the owner (attended, 2026-12-03): fresh branch intake/2026-12-03; `document-codebase` lands as its own PRs, one folder at a time (core, state, sim, ui); the four full-suite runs happen on GitHub CI through each phase's PR, not locally; one PR per phase. Stack: Godot 4 / GDScript, no matching `fullstack-dev-skills:` stack skill, so none is loaded; testing items also load the project skill `afl-godot-tests`.
- [x] `intake:existing-docs`: `docs/intake-existing-docs.md`, every doc the project already has, mapped to the intake docs and checked against the code
  - 2026-12-03: existing-docs written: docs/intake-existing-docs.md. About 470 docs. Full claim audit of 34 (the 32 proposed plus both bibles, per the owner's ruling), mechanical check of 13 skill and agent files (10 skills and 3 agents), the rest inventory only. Owner's rulings applied: the bibles get a full claim audit; present-tense claims about removed code in historical snapshots are findings; README's no-network line is a finding. 18 Wrong claims: README 11, DESIGN.md 2, COMPETITIVE_BALANCE 1, SYSTEM_REALITY_AUDIT 1, DIRECTOR_BIBLE 2, DESIGN_BIBLE 1. No coverage: API, user model, security, authorization, analytics. Index path: docs/README.md. Review correction: the agent said all 90 guard docs-check rows in owner docs resolve; 89 do, and the test name cited in SYSTEM_REALITY_AUDIT lacks its `_test` prefix (added to F-015). guard docs-check: 0 rows in intake files (90 in owner docs, inventoried). Findings: F-001 to F-018. Re-rated: none. Skills: fullstack-dev-skills:spec-miner, fullstack-dev-skills:code-documenter. human-voice: by hand
- [ ] `intake:document-codebase`: docstrings across the code; tests pass before and after, no executable line changed
  - 2026-12-03 scripts/core (folder 1 of 5; owner rulings: game scripts only, tests/tools/addons out; every unit documented; one PR per folder in the order core, state, sim, ui/match, ui rest): 268 doc comments added plus 3 correction notes in 28 files, coverage 58% -> 100% of units (public 66% -> 100%). Diff against 4d46a0a19: 409 added lines, all `##`, 0 removed; comment-stripped files identical (28/28); lint.py --changed exit 0. Baseline: Tests run 46901061224 on main 0ac29136d, success. Findings: F-019 to F-022. Box stays open until all five folders land.
  - 2026-12-03 scripts/state (folder 2 of 5): 499 doc comments plus 4 correction notes in 18 of 20 files (BigCalls, LeagueNews already full), coverage 71.5% -> 100% of units (public 74.4% -> 100%). Diff against 65dc6b024: 669 added lines, all `##`, 0 removed; comment-stripped files identical (20/20); lint.py --changed exit 0; hazard-word grep clean. Findings: F-023 to F-026.
  - 2026-12-03 scripts/sim (folder 3 of 5): 1,496 doc blocks plus 30 correction notes in 96 of 103 files (7 already full), coverage 63.9% -> 100% of units (public 66.6% -> 100%). Diff against eb8de40e1: 1,659 added lines, all `##`, 0 removed; comment-stripped files identical (96/96, checked by this session); lint.py --changed exit 0; hazard scan of added lines clean, including the five tests that read scripts/sim source (bonds, council, match game, match visual, club); MatchSim "0.42" count unchanged (2/2). docs-check at its 90-row owner-doc baseline. Godot suites not run locally; CI on the folder PR is the after-run. Findings: F-027 to F-033. Skills loaded: fullstack-dev-skills:code-documenter, fullstack-dev-skills:spec-miner, game-dev:godot.
- [ ] `intake:document-file-tree`
- [ ] `intake:document-data-model`
- [ ] `intake:document-integrations`
- [ ] `intake:document-api`
- [ ] `intake:document-user-model`
- [ ] `intake:document-features`
- [ ] `intake:document-glossary`
- [ ] `intake:document-security`
- [ ] `intake:document-authorization`
- [ ] `intake:document-user-flow`
- [ ] `intake:document-config`
- [ ] `intake:document-analytics`
- [ ] `intake:create-onboarding`: the docs index (`docs/README.md`, or `docs/README-intake.md` beside an owner README) linking every doc above, ending with its `## Accuracy audit`
- [ ] Link the docs index from the project's `CLAUDE.md` so agents find the docs

## Phase 2: Harness

- [ ] `intake:testing-setup`: unit, integration and e2e layers with a smoke test each before any real test, the `test:unit`, `test:integration`, `test:e2e` and `test:all` scripts, and the command's Test paths line in the note

## Phase 3: Test

- [ ] `intake:testing-features`
- [ ] `intake:testing-authorization`
- [ ] `intake:testing-owasp`
- [ ] `intake:testing-user-flows`
- [ ] `intake:create-system-description`: the baseline spec and `docs/system-description.md`

## Phase 4: Gate

- [ ] Wire the PR gate: unit and cheap integration layers on every PR, heavy layers on a schedule
- [ ] Note the gate's environment needs and scope around known pre-existing failures
- [ ] Close out the findings tracker: every finding ticketed, accepted as a risk, fixed or invalid
