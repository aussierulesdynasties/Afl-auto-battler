# Intake Checklist

Started 2026-12-03 on branch intake/2026-12-03 at 0ac29136d. One item per command; check an item only
after its verification ran in the same session, and add an indented note with the date, the commit and
the evidence on the lines right below the item.

## Phase 1: Document

- [x] Start the findings tracker: `docs/intake-findings.md` with the shape in `references/intake/findings.md`, commit trailer `Intake: intake:findings-tracker`
  - 2026-12-03: tracker created with the template shape, header names intake/2026-12-03 at 0ac29136d. Findings: none. Run decisions from the owner (attended, 2026-12-03): fresh branch intake/2026-12-03; `document-codebase` lands as its own PRs, one folder at a time (core, state, sim, ui); the four full-suite runs happen on GitHub CI through each phase's PR, not locally; one PR per phase. Stack: Godot 4 / GDScript, no matching `fullstack-dev-skills:` stack skill, so none is loaded; testing items also load the project skill `afl-godot-tests`.
- [ ] `intake:existing-docs`: `docs/intake-existing-docs.md`, every doc the project already has, mapped to the intake docs and checked against the code
- [ ] `intake:document-codebase`: docstrings across the code; tests pass before and after, no executable line changed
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
