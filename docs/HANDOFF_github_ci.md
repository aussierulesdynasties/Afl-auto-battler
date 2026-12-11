# Handoff: GitHub, CI and repo health

First written 2026-11-27 for a fresh Claude on a different account; cut down 2026-12-02 to what
lasts. The 27 Nov snapshot (open PRs, the CI health issue, that night's runs and thread states) was
removed: **live state is on GitHub**, so read it there, never from this file or a report.
The relationship overhaul has its own handoff: [HANDOFF_relationship_overhaul.md](archive/HANDOFF_relationship_overhaul.md).

The owner is "Baggins" (GitHub `gabebartolo-spec`), called the director in the repo docs. Every Claude
session acts as `gabebartolo-spec` on GitHub, so GitHub can't tell you which session did something.

---

## 0. Start here (do these first, in order)

1. **Read the top of [CLAUDE.md](../CLAUDE.md)**, "How every Claude session works here". Those rules
   are Baggins's and win over anything else. Section 1 below adds the few that aren't there.
2. **Check live GitHub, not your local clone or a report.** List the open PRs (GitHub MCP
   `list_pull_requests` or `gh pr list`) and each one's checks.
3. **Read the CI health issue**, "CI health check: problems found", if it is open. It is rewritten
   every check and closes itself when everything is healthy.
4. **Check main's newest push run of Tests** (`tests.yml`, branch main, event push) and the newest
   nightly (`nightly.yml`). The long suites run only in the nightly.
5. Then pick work from `docs/TODO.md` only when Baggins assigns it.

You don't need to set up any scheduled task on your account: nothing recurring depends on a Claude
account any more (section 3).

---

## 1. How Baggins wants you to work

The rules at the top of CLAUDE.md are the source. In short: merge every green PR without asking (no
PR cap, no batching, no balance re-runs unless he asks; a PR that changes a look waits for his
approval); fix a red PR at once yourself, even another session's; never push a commit you expect to
fail; close obsolete PRs yourself with a comment; no claim without before-and-after evidence from real
runs; check the diff after merging main in; find CI problems yourself and force-cancel stuck runs
without asking (main runs too, since 4 Dec); plain, short messages with no jargon and no personal comments;
nothing may depend on one Claude account.

Also from him, not in CLAUDE.md:

- **Carry out recommended fixes yourself**, including repo settings and cleanup. Take a backup first for
  anything destructive. Ask only when the choice is truly his (money, game design).
- **Long runs go on GitHub** (his pick, 26 Nov): push a branch and read its checks, or use the
  nightly's manual run for long suites. Short runs go ahead locally. (Balance screens are measured
  locally: CLAUDE.md "Balance is measured locally", 2026-11-04.)
- **Watch your PR continuously until it merges** (27 Nov): after a push, keep checking every minute or
  two and start the fix the moment a job fails. (The tools that wake you: CLAUDE.md "Getting a PR merged".)
- **No eye-emoji reactions.**
- **Never rebase or force-push a shared branch.** Merge main in instead.
- The GitHub Support request about the repo size figure was dropped. Don't raise it.

---

## 2. What was done and measured (26 and 27 Nov)

| What | Result, measured | Where |
|---|---|---|
| **History rewrite** | Whole repo history 9.9 GB down to 1.04 GB; main 6.55 GB down to 793 MB. Every commit message kept (3,931 commits). Removed: Epic/MetaHuman files, `.claude/review/` boards, ground imagery, old stadium model versions. Full test run on the new main passed (16 of 16 jobs). Done 26 Nov 22:06 UTC, main was `6939384`. | Backups: next row |
| **Backups before the rewrite** | Full mirror in the private repo `aussierulesdynasties/afl-review-archive`, branches `backup-afl-auto-battler/*`. 205 `archive/*` tags re-pointed at the rewritten commits and checked on GitHub (205 of 205 match). | |
| **Review boards moved out** | `.claude/review/` now lives in `afl-review-archive` at the same paths, and is git-ignored here. | CLAUDE.md "Review boards and imagery" |
| **Stadium models moved out** | Ground models live in the private repo `gabebartolo-spec/ard-asset-pipeline`, branch `ground-assets`. `tools/ground_assets.sh fetch` copies them in; `publish` uploads changes and updates `tools/ground_assets.lock`. Never `git add` them. (PR #2199) | [GROUND_ASSETS.md](GROUND_ASSETS.md) |
| **Force-push block on main** | Main's ruleset has three rules: requires the "test" check, blocks deletion, blocks force pushes. Only admins can bypass. | GitHub repo settings > Rules |
| **Merge queue removed** | The merge-queue ruleset was removed, and #2201 stripped its leftovers from `tests.yml`. Only the "test" check is required, and "branch must be up to date" is off. | |
| **Branch cleanup** | Branches from closed, unmerged PRs are deleted, each saved first as an `archive/<name>` tag. | `repo_hygiene.yml` |
| **PR cap bot deleted** | On Baggins's order ("delete the bot"), #2236 removed `pr_cap.yml`. It also added a hook guard that refuses merging a workflow change with no green run (its guard on cancelling main runs was removed 4 Dec). | `.claude/hooks/pr_guard.py` |
| **Flaky seed fix** | Tests were "seeded" but the first career of each run took a clock seed, so match_story and dataset failed at random (161 failure events in two weeks). #2197 fixed it: three runs started 4 s apart now give identical logs. | Section 4 |
| **Test split and shard re-plan** | career_ui split into two suites (`career_ui`, `career_ui_2`), shards re-planned from fresh timings. The run log lists "Suites off their timing". | `tools/ci_shards.txt`, `tools/ci_suite_timings.json` |
| **Godot import cache** | #2196 caches the `.godot` import between runs. Compile check 12-14 min down to 75 s; each shard 15-28 min down to 6.5-14 min. | `.github/actions/godot-import-cache`, `tools/ci_import_cache.py` |
| **Main push runs** | Pushes to main share one Tests group: only the newest waiting run is kept, older waiting ones are skipped (that's why many main runs show "cancelled"; it's on purpose). Web build runs nightly instead of on every push (#2190). | `tests.yml`, `web.yml` |
| **Force-cancel tool** | Repo hygiene force-cancels runs from closed or superseded PRs by itself, and its `force_cancel: <run ids>` input force-cancels named runs (GitHub MCP `actions_run_trigger`, or `gh workflow run repo_hygiene.yml -f force_cancel="<ids>"`). A normal cancel doesn't stop shards on branches last synced before 26 Nov. (#2224) | `repo_hygiene.yml` |
| **Stale test checksums** | Main went red when two engine PRs both moved the seeded checksums (`GOLDEN_SEASON` in `tests/test_dataset.gd`, `GOLDEN` in `tests/test_season_rules.gd`). Fixed by #2243 and #2245. | |
| **CI health check** | In the repo, so it runs for any account. `.github/workflows/ci_health.yml` runs every 2 hours and after pushes to main. It force-cancels runs still holding runners for a closed PR or an old commit, and reports long waits, stuck runs, a red main or nightly, and PRs nobody is driving on one issue, "CI health check: problems found". The issue closes itself when all is healthy. Rules: `tools/ci_health.py`. | Issue "CI health check: problems found" |
| **Session rules in the repo** | Baggins's standing rules sit at the top of CLAUDE.md, so every session on any account loads them (#2267). | [CLAUDE.md](../CLAUDE.md) |
| **Self-hosted PC runners** | Removed 26 Nov. Everything runs on GitHub's runners. | [CI_RUNNER.md](CI_RUNNER.md) |

---

## 3. Scheduled jobs (all in the repo; none on a Claude account)

| Workflow | When | What it does |
|---|---|---|
| `ci_health.yml` | Every 2 h at :43, and after each push to main (skipped if one ran in the last hour) | The CI health check (section 2). Rules in `tools/ci_health.py`. |
| `repo_hygiene.yml` | Every 6 h at :17, and on demand | Deletes dead branches, force-cancels stale PR runs; `force_cancel` input stops named runs. |
| `nightly.yml` | 16:00 UTC (03:00 Melbourne) | The long test suites listed in `tools/ci_long_suites.txt`. |
| `web.yml` | 15:30 UTC | The web build. |
| `ground-shots.yml` | 18:00 UTC | Shots of every ground compared to a baseline (issue "Ground shots: what changed"). |
| `ui-review.yml` | 17:30 UTC | The UI review sweep on main. |
| `docs_fast_merge.yml` | Hourly backstop | Merges docs-only PRs; its Tests trigger does the real work. |
| `pr_conflicts.yml` | Hourly at :17 | Flags PRs that conflict with main. |

GitHub drops or delays most scheduled runs on this repo (measured: hourly jobs fired about 1 time in 8,
the nightly 5 to 11 hours late), so never rely on a timer alone.

---

## 4. Known risks and lessons

1. **Re-check GitHub; don't trust local state or another session's report.** On 27 Nov a thread told the
   coordinator a PR hadn't merged an hour after it had, because it was reading its local copy.
2. **A main merge can silently drop fixes.** Resolving conflicts by taking the branch's side of a whole
   hunk lost main's changes on #2229 twice. After any conflicted merge, check
   `git diff origin/main...HEAD` and every conflicted file against main. Re-measure seeded checksums only
   on the repaired tree.
3. **Coordinators must run their own timed checks.** A PR notice doesn't always wake the session that
   owns it. Whoever coordinates sets a timed check-in for each open PR, not only a subscription.
4. **A long-queued run is usually just a runner backlog**, not a stuck runner. The free plan runs about
   20 jobs at once and a full Tests run needs up to 30; during a burst of 15 PRs runs waited 40+ min.
   Check the jobs before cancelling anything.
5. **Two sessions on one PR toggle each other** (auto-merge off and on, back to draft, rival pushes).
   Read a PR's latest commits and comments before you touch it.
6. **Rewriting main's history auto-closes every open PR for good.** GitHub won't reopen them.
7. **Seeded checksums go stale** when two engine PRs merge one after another. If a PR is red on the
   dataset or season_rules shard, check main's own push run first.
8. **Workflows sharing a concurrency group lose events** (one running plus one waiting per group).
9. **Draft PRs skip the game tests**, and PRs never run the long suites. A draft can fail the moment
   it's marked ready, and a PR can break a nightly suite and still merge green.
10. **Push once.** Each push cancels the run in progress and goes to the back of the queue.
11. **Ghost runs** that can't be cancelled and hold no runner exist (six from 11 Nov); the health check
    ignores them.

Not done as of 27 Nov (check `docs/TODO.md` and GitHub for current state):

- 88 MCG texture files are rewritten by every fresh Godot import; committing the regenerated files once
  would stop it.
- Test-suite audit ideas: one Godot process for a shard's small suites (about 16 runner-minutes of
  start-up per full run), a shared "season already played" save, a nightly fixture that runs twice, five
  legacy long careers covering the same years (about 58 min a night), two wall-clock checks that can
  flake, and a seeded contracts check that is always skipped. Deleting or merging tests needs Baggins's yes.
- GitHub's repo size figure still reads about 10 GB because old PR refs keep old files. Cosmetic; leave it.

## 4b. Detail moved here from CLAUDE.md (10 Dec 2026)

- CI is a shared pool of about 20 GitHub runners. A full Tests run needs up to 30 jobs, so every extra push or PR makes
  every other PR wait. On 26 Nov PRs waited hours for runners while the jobs took about 30 min; each push cancels the
  run in progress and goes to the back of the queue (45 cancelled PR runs that day).
- Watchers after a push: cloud `subscribe_pr_activity` or `send_later`; desktop `mcp__ccd_pr__set_monitor` or
  `Monitor`; or `gh pr checks <n> --watch`.
- Force-cancel: a branch last synced before 26 Nov keeps running its shards after a plain cancel. Use
  `POST actions/runs/<id>/force-cancel`, or `gh workflow run repo_hygiene.yml -f force_cancel="<run ids>"` (cloud MCP
  `actions_run_trigger`), or merge main in. Merging a conflicting PR is refused.
- A cloud session gets Godot and gdlint at start, so run the suites there too.
- Balance screen: `tools/balance.sh match 1000` takes about 85 s for 1,000 paired matches on 14 parallel Godot
  workers; the report marks each stat IN/NEAR/OUT of real AFL 2026 team rates and gives B-A with its standard error.
  There are no feature switches. Improve the harness (modes, stats, references) instead of writing one-off probes.

---

## 5. Files worth reading

- [CLAUDE.md](../CLAUDE.md): repo rules, especially "PRs and CI".
- [GROUND_ASSETS.md](GROUND_ASSETS.md) and [EPIC_ASSETS.md](EPIC_ASSETS.md): files that live in private repos.
- [CI_RUNNER.md](CI_RUNNER.md): the removed PC runners, kept as a record.
- `tools/ci_health.py`: what the health check looks for.
- `.claude/hooks/pr_guard.py` (merging a conflicting or unproven-workflow PR) and `git_guard.py` (force-push and
  destructive git): hooks that refuse real damage ([RULE_ENFORCEMENT_HOOKS.md](RULE_ENFORCEMENT_HOOKS.md)).
- `tools/balance/README.md`: the balance harness.
- Skills in `.claude/skills/`: `afl-ci-merge-hygiene`, `afl-godot-tests`, `afl-team-pr`, `afl-handoff`.
