---
name: afl-godot-tests
description: Running, adding and debugging this project's Godot test suites on the shared PC - the tools/run_tests.sh command, writing a suite, seeds, autoloads in a --script, and whether a failing test is your change's fault. Use it whenever you run tools/run_tests.sh or a Godot --script, add or change a suite, or a test fails - even if you think you know how to run the tests.
---

# Running Godot tests in the AFL project

Four agents share one Windows machine, one Godot install and (by default) one
Godot user-data folder. Most "mystery" test failures here come from that
sharing or from clock-seeded randomness, not from the change under test. This
skill is the routine that avoids both.

## The command

```bash
APPDATA="<your scratchpad>/appdata-<task>" \
GODOT=/c/Users/DANTE/Desktop/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe \
SUITE_TIMEOUT=900 tools/run_tests.sh --quick matchday assets
```

- **APPDATA, always.** Every worktree's `user://` is the same folder (it is
  keyed by the project name), and the suites write `user://test_career.save`.
  Another agent's run can delete or rewrite it mid-suite. Windows Godot reads
  `APPDATA`; `XDG_DATA_HOME` (which run_tests.sh sets for Linux CI) does
  nothing here. Use a scratch folder per task.
- **Name the suites you touched** (1-3 while iterating). `tests/README.md` maps
  suites to areas; `tools/prepush.sh` names the ones CI will pick. A full local
  run (~20 min, no suite named) is for wide changes or for checking `main`
  itself, and needs the director's go: start the command with
  `GO="<the director's exact words>"` (rule_guard, docs/RULE_ENFORCEMENT_HOOKS.md).
- **`--quick`** (first argument) is the local loop: no re-import when `.godot`
  exists and no dataset, seeds, export or harness checks; CI runs those. Drop
  it after pulling new assets or scripts other agents added (the import must
  rerun). `SUITES_ONLY=1` alone skips only the extras.
- **Long runs go in the background** (`run_in_background`), one long Godot run
  per agent at a time. A background Godot or run_tests run, or one allowed over
  5 minutes, needs the director's go: `GO="<the director's exact words>"` at the
  start of the command. Record the task id or PID. Stop only what you started:
  never `taskkill /IM` or kill Godot by image name - the other agents' runs die
  too.

## A fresh worktree

`git worktree add -b claude/<topic> ../Afl-auto-battler-<topic> origin/main`,
then copy `.godot/` in from another checkout so the first run doesn't spend
minutes re-importing.

Test runs rewrite `*.import` files (line endings only) and leave untracked
`.uid`/`.import` files for scripts other people added. Neither belongs in your
commit:

```bash
git diff --name-only | grep '\.import$' | xargs git checkout --
```

Commit the `.uid` of any `.gd` you created. Stage files by name, never
`git add -A`, and read `git diff --cached --stat` before committing.

## Adding a suite or checks

- Runner: `tests/run_<name>_tests.gd`. Its suite keeps `_check` and the
  two-line `_t` beside it (copy them from any suite; the helper is
  `tests/functions_ran.gd`), calls every test as `_t("_test_x")` (`await
  _t("_test_x", [size])` where it awaits), ends with
  `print(Ran.line("<Name>", self))` and quits 1 on any failure.
- Nothing to register: the runner file is the suite. `tools/run_tests.sh`, the
  compile preflight and CI all discover `tests/run_*_tests.gd`
  (`tools/list_suites.sh`); CI puts a suite with no timing on the lightest shard
  at about 60 s (`python3 tools/ci_shards.py` shows where). Add a row to
  `tests/README.md`. Re-plan all shards weekly from a green main run with
  `tools/plan_ci_shards.py` (its header says how); never edit the plan by hand.
- **Every test function runs and checks something** (this replaced the check
  floors on 2026-10-18). The summary reads "Draft tests: 20 of 20 functions,
  7901 checks, 0 failures". A `_test_*` function that is defined but never
  called through `_t`, or that makes no check (an empty loop, an early
  return), fails by name, and `tools/run_tests.sh` fails a line that is
  "functions short" or has no function count. Adding a test means adding the
  function and its `_t` line in your own suite file: there is no shared count
  to raise. A loop over data that could shrink (18 clubs, 22 players) gets a
  size check before the loop, because a function that drops from 18 checks
  to 16 still passes.
- **Seeds:** a test that starts a season or draft sets
  `GameState.replay_seed` first. `GameState._clock_seed` otherwise uses the
  clock, so every run plays a different match and a check can pass or fail on
  the opponent it drew.
- **Autoloads in a `--script`:** a script that names an autoload-dependent class
  at compile time (GameDB, UiKit, StoppageVignette...) fails to compile before
  the autoloads exist. `load()` it inside `_run()` after `await process_frame`,
  and give typed variables to values returned from a `load()`ed script
  (`var n: int = SV.figure_frame(...)`).

## When a test fails

Work through these before blaming your change:

1. **Did it fail on `main` too?** Check out `origin/main` in a scratch worktree
   and run the same suite isolated.
2. **Is someone else running Godot?** `Get-CimInstance Win32_Process` with a
   Godot filter shows command lines. A save/settings-looking failure during
   another run is usually the shared `user://` - rerun with APPDATA.
3. **Does it pass on a rerun?** Then it's nondeterministic. Find the clock
   seed (or other unseeded randomness) and pin it; a flaky check is a seed to
   fix, not a rerun to hope for.
4. **"1 resources still in use at exit"** and ObjectDB leak warnings are noise.
   A `SCRIPT ERROR` is not: run_tests.sh fails a suite whose log has one even
   when every check passed.

After two or three similar fixes have failed, stop patching and gather different
evidence: a minimal reproduction, the last good commit, the runtime state.

## Static lints first

Rules that only read source text (copy voice, colour cues, type roles, sim boundaries, the
autoload compile rule, gdlint) live in `tools/lint/`, not in a suite:
`python3 -I tools/lint/lint.py` runs them all in about 20 s with no Godot, and the Tests `lint`
job runs them before any shard. A new "this file never contains X" check goes there with a test
in `tools/lint/test_lint.py` (tools/lint/README.md); `run_tests.sh` runs the autoload rule
before every suite run, so a runner that would hang fails in a second.

## Suites on GitHub

- **Run it on GitHub, not on the PC (director, 2026-11-10: "utilise github as much as possible").** `run_on_github.yml`
  runs long suites, balance screens and history regeneration on any branch: `GO="<the director's exact words>"
  gh workflow run run_on_github.yml --ref <branch> -f what=suites -f suites="story preseason"`, `-f what=balance
  -f base=main`, `-f what=histories`. It is a long CI run, so it needs the director's go as `GO="..."`, like
  audits (afl-audit-runs). A local Godot only when a job needs a window or a fast loop.
- What CI runs on a PR, on main and nightly (a green PR has not run the long suites), and red or
  cancelled runs: afl-ci-merge-hygiene.

## Learnings

Proven findings for this project live in `references/learnings.md`. Read it before using this
skill; add to it only what proved effective, with evidence.
