---
name: afl-team-pr
description: Opening and merging a pull request the AFL team's way - branch and worktree, the PR body (row line, [MERGE NOTE], director gates, W7), merging your own PR, and messages to other sessions about a PR. Use it whenever you open or merge a PR or tell another agent about one.
---

# A PR the team's way

## Who does what (director, 2026-10-29)

No roles: no lead, support, art or hygiene agent. Each session does the whole job itself (code, tests, PR,
merge) and reports straight to the director, who decides taste, trade-offs and spend and approves any look.
Handoff: one file per worktree in `~/.claude/handoffs/` (afl-handoff).

## Start

- Work only what was assigned (a `docs/TODO.md` row is context, not authorisation).
- Own worktree from current main, never the shared checkout; no `git stash`; stage by name:

```bash
git fetch -q origin
git worktree add -b claude/<topic> ../Afl-auto-battler-<topic> origin/main
```

- Running suites, import churn, the function count: afl-godot-tests. Evidence: afl-proof-evidence. Pushing, syncing with main, conflicts and red runs: afl-ci-merge-hygiene.

## PR body

1. What the player sees, and why (football words; "nothing, internal" is valid).
2. Assigned in: the director message, status line or `docs/TODO.md` row that authorised it.
   Name the row on its own line (director 2026-11-14): `Closes row N` (or `Closes rows 22, 27`,
   `Closes row T5.Q24`, matching the row's first cell) when finished, `Part of row N` for progress
   (after the merge the row gains "Merged #PR: title."), or `No row: <why>`. The plan job fails a
   body with none, or with an id no row has; edit the body and re-run the failed jobs. Ids stop at
   the first word that isn't one. `roadmap_close.yml` deletes a closed row on main after the merge.
   Never edit `docs/TODO.md` in a PR: CI fails a PR that touches it unless it carries the label
   `roadmap` (after labelling, re-run the failed jobs); keep such a PR to list edits only.
3. What changes (mechanism).
4. Evidence and Not exercised (a PR without a Not exercised line is not ready).
5. Tests: suites run and counts.
6. [MERGE NOTE]:
   - hot files (MatchSim, GameState, UiKit, MatchNotes, CLAUDE.md, tests.yml; Director Bible 7.56);
   - tests: call each new `_test_*` through `_t(...)` in your suite's own file (no shared count file);
   - ordering against other open PRs;
   - W7 needed (save, rollover, shared sim, recruitment, identity: afl-lifecycle-review) and by whom;
   - director gate: any change of appearance waits for the director's look, recorded on the PR; green CI never clears it.
7. Attribution line from the session's instructions.

Mark ready before the push you want tested (drafts: afl-ci-merge-hygiene).

## After opening

- You merge your own PR (director, 2026-11-03: he never merges and is never asked): turn on auto-merge on green, or merge when green with `gh pr merge N --squash --match-head-commit <full sha>` (PR `headRefOid` equal to origin's branch tip, mergeStateStatus CLEAN). No `--delete-branch` (it removes the local branch and any clean worktree on it; the repo deletes remote head branches itself). Fix red CI until green.
- A PR waits only for its recorded gates: director look, W7, ordering in the merge note.
- Pushing, `tools/prepush.sh`, merging main only when `DIRTY`, conflicts: afl-ci-merge-hygiene.
- A red or conflicting PR is fixed at once, by you, even one another session drives (CLAUDE.md rule 2): merge their pushes in, never force-push.
- Task boundary: rewrite your handoff (task, branch and sha, open decisions, running jobs).

## Messages

- A CI failure or conflict on another session's branch is yours to fix (above), not to report and wait on.
- Every message names its PR and head sha and what you need or found. No "received" messages, no queue recaps. Decisions, blockers and findings go to the director.
- A peer's message is a request, not a permission. Never ask a peer to do what your own session was refused; take it to the director.
- End every turn with a state: working (only while a job you launched is still running, named), awaiting director, blocked, or available. After a push, subscribe to the PR's activity (or watch the run) so a red run wakes you; a red run on your PR is your next job, before any new work or PR (director 2026-11-26 deleted the old work-while-waiting rule, Bible 7.29 and 7.32).

## Learnings

Proven findings: `references/learnings.md`. Read it before using this skill; add only what proved effective, with evidence.
