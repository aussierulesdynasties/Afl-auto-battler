---
name: afl-ci-merge-hygiene
description: What this repo's CI runs (PR, main push, nightly) and how to keep it green - pushing, syncing with main, conflicts, and a triage tree for a red or cancelled Tests run. Use it before pushing or merging origin/main into a branch, when a Tests run is red or cancelled, when two PRs fail the same check, or when PRs conflict.
---

# CI and merge hygiene (AFL auto-battler)

Built from 150 Tests runs (85 green, 22 red, 41 cancelled) and kept current since. Update the
"Seen so far" table whenever you meet a new cause - that is how this skill stays true. General
lessons belong in the claude-kit repo.

## What CI runs (tests.yml, nightly.yml, tools/select_suites.py)

- `tests.yml`: `plan` and `lint` (tools/lint, ~1 min) -> twelve `shard` jobs (`tools/ci_shards.py`
  lays out `tools/ci_shards.txt` plus any suite added since the last re-plan) -> `extras` (dataset,
  export, harness) -> `test`, the required aggregate, which posts last. While shards run, "no
  `test` result yet" is normal.
- **A pull request runs only the suites `tools/select_suites.py` traces to its changed files, plus
  the smoke set (chronology, career_ui, ratings).** A file it cannot trace (data/, project.godot,
  the harness, tests.yml) runs everything. `calibration` runs only when `scripts/sim/` or `data/`
  changed. Drafts run nothing; docs-only changes skip the game tests.
- **Long suites never run on a PR or a main push**: the suites in `tools/ci_long_suites.txt`
  (matchday, career, save, story, preseason, balance, league_balance ...) run in `nightly.yml` at
  03:00 Melbourne. A green PR has not run them; dispatch `nightly.yml --ref <branch>` (a long CI
  run: it needs the director's go, `GO="<the director's exact words>"`) when your change reaches them.
- **A push to main runs the full wall** (minus the long suites), unless `tools/ci_same_tree.sh`
  finds the tree already tested on its PR.
- **Concurrency (2026-11-26, "Tests only, web build nightly")**: a newer push to a PR cancels its
  older run. Pushes to main share one group, `main-push`, never cancelled in progress: one main run
  at a time, and only the newest waiting push is kept, so one main run may cover two or three merges.
- Check floors are retired (2026-10-18, Director Bible 7.120): nothing in CI reads a check count.

## Before you push

1. **Never push while your CI runs.** A push cancels the PR's run and throws away its work. A
   docs-only commit on a PR whose shards are running cancels them too (#522). Batch edits, push
   once. Check `gh run list --branch <b> --limit 2`. (pr_guard refuses a second push within 20 min:
   `PUSH_AGAIN_OK=1` once the earlier run has finished or failed.)
2. **Run `tools/prepush.sh`** (the lint and plan checks CI runs, ~40 s, no Godot; it names the
   suites CI will pick), then those suites locally (afl-godot-tests).
3. **After a merge of `origin/main`, run the suites main just brought in**, not only yours. A merge
   of two green branches can be red: set-share (#484) + the Stats patch (#509) were each green, the
   merge failed `stats`. Look at `git diff ORIG_HEAD --stat` for `tests/run_*_tests.gd` and for
   scripts your branch also edits.
4. Work list rows (`Closes row N`, never editing `docs/TODO.md`): afl-team-pr, PR body.
5. Seeds, staging by name, `.import` churn, new suites: afl-godot-tests.
6. Art/sheet changes: the `assets` suite compares the club-design sheet to the figures. Regenerate
   the sheet from the same pipeline commit as the figures in the same push (#522).
7. Iterate as a draft PR (drafts run no game suites); mark it ready before the push you want tested.

## Merge conflicts

- **Landing orders, all at once:** `python3 tools/pr_conflicts.py` merges every open ready PR
  onto main, and each pair both ways, with `git merge-tree` (no checkout; about 50 s for 15
  PRs). The `PR conflicts` workflow runs it after every push to main and hourly, and comments on
  a PR when its conflict list changes. Run it before arming PRs that share a file.
- **Seeded-snapshot files conflict between any two sim PRs** (2026-11-16: 5 of 13 conflicting
  pairs): `tests/test_dataset.gd`, `tests/test_season_rules.gd` and
  `tests/fixtures/awards_round4_snapshot.txt` hold hashes every sim change rewrites. The PR that
  lands second re-runs those suites on the merged tree and takes the new hashes; never pick a side.
- Docs: keep both sides. `StatsHubScene.gd`, `MatchSim.gd`, capture tools are the other hot
  files; a PR touching them says so in its [MERGE NOTE].
- **Merge `origin/main` into a branch only when GitHub reports a conflict**
  (`gh pr view <n> --json mergeStateStatus` says `DIRTY`) or the branch needs code that
  exists only on main (2026-11-12). Pull-request CI already tests the merge of your branch
  with current main, so a clean sync proves nothing new: it re-ran ~40 min of CI per push,
  and half of the 54 clean syncs of 2026-11-10/11 turned a green branch red with main's own
  breakage. pr_guard refuses a clean merge of main; when the branch needs main's code, use
  `MERGE_MAIN_OK=1 git merge origin/main`. When main's breakage is fixed, re-run your check
  (`gh run rerun <id> --failed`); do not merge main to pick the fix up.
- **Another session's PR** (CLAUDE.md rule 2): a red or conflicting PR is fixed at once by
  whoever sees it, even one another session drives. Merge their pushes in, never force-push.

## When a run is red - triage in this order

1. `gh run view <id> --log-failed | grep "##\[error\]"` - the suite and check.
2. **Same check red on 2+ unrelated PRs, or on a `main` push?** It is main (or
   the runner), not the PRs. Do not touch the PRs; fix main once. On 10-06
   `matchday` "No position is shut out" was red on main and on 12 PRs until (most likely) the
   clock-seeded suites were pinned (C15, #320-#336).
3. **Cancelled?** Look at the job list: no steps = never started; or a newer
   push superseded it. Not a test result. Rerun only if nothing newer exists.
4. **Fails on your branch only?** Reproduce on `origin/main` in a scratch
   worktree, same suite, isolated `APPDATA` (afl-godot-tests). If main is green, it is your
   change or the merge (see Before you push 3).
5. **Passes on rerun?** Flaky = unpinned randomness. Fix the seed; a rerun is
   not a fix. Record it below.
6. **Two similar failed fixes** -> stop; get new evidence (diff of the sheet,
   the exact numbers, last green sha) before a third push.
7. Fix it yourself and push the fix, on any session's PR (CLAUDE.md rule 2); report the merge.

## Seen so far

| Cause | Examples | Prevention |
|---|---|---|
| Clock-seeded check red on main, infects every PR | matchday "shut out of big ratings" x12 (10-06) | seed suites; triage rule 2 |
| Rare seed in a lifecycle check | contracts rival-takes-starter, league_balance draft, match_game playtest call | pin the seed; add the failing seed as a case |
| New suite not in shards/timing (retired 2026-10-19) | stats-hub/ladder/fixture/events, 5 runs | gone: suites are discovered, a new one joins the lightest shard |
| Floor drift (retired 2026-10-18) | contracts 232 of 233 | gone: suites now report "K of M functions" (`afl-godot-tests`) |
| Merge of two green PRs red | set-share + Stats patch (`stats` bounce count) | run the suites main brought in |
| Sheet and figures out of step (inferred from the fix commit) | kit-sleeves-v2 `assets` | regenerate together |
| UI check at two sizes (cause not yet investigated) | stats-book "players kept" 1280x720 + 390x844 | run the suite at both sizes locally |
| Push cancels running CI | 41 cancelled; 20 are `main` | one push per CI cycle |
| Data/ratings change reshuffles seeded line-ups | #530 rating lift: match_game, selection, training, potential | full suite before pushing (with the director's go, `GO="..."`); measure with/without before touching a check |
| Bot-opened close PR's Tests run held at `action_required`; required `test` never reports | #1060-#1113 BLOCKED for a day (2026-11-06) | roadmap_close.yml approves the held run; by hand: `gh api -X POST repos/<repo>/actions/runs/<id>/approve` |
| New `data/*.csv` without a `keep` import | #546: `dataset and harness checks` (check_export_data.sh) | commit `<file>.csv.import` with `importer="keep"`; a local Godot import can write `csv_translation`, so open the file and check |

## Handing over to the other Claude account

The handoff file: afl-handoff. Verify claims against GitHub right before writing it (`gh pr list`,
`gh run list`): a handoff naming a merged PR as open wastes the next hour. Anything the next session
must not repeat goes in "Seen so far", not only in the handoff.

## Learnings

Proven findings live in `references/learnings.md`. Read it before using this skill; add to it
only what proved effective, with evidence.
