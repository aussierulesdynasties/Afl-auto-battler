#!/usr/bin/env bash
# Run every check CI runs, locally or in GitHub Actions:
#   1. import the project (a script that fails to compile fails the run)
#   2. every Godot test suite in tests/, each with a time limit so a hang
#      fails fast instead of eating the runner; a suite whose log shows a
#      script error fails even if every check it reached passed
#   3. the dataset check and the intake/development harness
#
# A green suite must mean every test ran:
#   - suites run on a fixed frame clock (--fixed-fps), so a busy machine
#     cannot change how far a match plays between two checks;
#   - every suite calls its test functions through tests/functions_ran.gd and
#     ends with "<Suite> tests: K of M functions, N checks, F failures"; a
#     `_test_*` function that never ran or made no check is a failure by name,
#     and a line short of functions ("functions short") or with no function
#     count fails here;
#   - a check a suite skips on purpose prints one "SKIP: <reason>" line, and
#     the summary shows how many were skipped.
#
#   GODOT=/path/to/godot tools/run_tests.sh          # default: godot on PATH
#   SUITE_TIMEOUT=900 tools/run_tests.sh ai finals   # just some suites
#   tools/run_tests.sh --quick draft_ui              # local loop: no re-import when
#       .godot exists, and no dataset, seeds, export or harness checks (CI runs those)
#   SKIP_GROUNDS=1 tools/run_tests.sh --quick ball_clips   # don't copy in the 2.8 GB of
#       ground models: only for suites that load no ground
#   tools/run_tests.sh --verbose ai                  # or VERBOSE=1: every step and every
#       suite's line. By default only failures and one summary line are printed.
#
# Exits nonzero if anything failed.
set -u
cd "$(dirname "$0")/.." || exit 1

# The 3D suites draw the MetaHuman body, crew, cuts, skin and heads, which live in a private repo
# (docs/EPIC_ASSETS.md). Copy them in when they are missing or stale; say so plainly if we can't.
if ! bash tools/epic_assets.sh check >/dev/null 2>&1 && ! bash tools/epic_assets.sh fetch; then
	echo "WARNING: the Epic/MetaHuman files are not in place, so the 3D suites will fail (docs/EPIC_ASSETS.md)." >&2
fi
# The ground models live in the same private repo (docs/GROUND_ASSETS.md). They are 2.8 GB a worktree, so a
# local run of suites that load no ground can leave them out with SKIP_GROUNDS=1. Never set it in CI.
if [ -n "${SKIP_GROUNDS:-}" ]; then
	echo "SKIP_GROUNDS: ground models not fetched, so this run proves nothing about the ground suites." >&2
elif ! bash tools/ground_assets.sh check >/dev/null 2>&1 && ! bash tools/ground_assets.sh fetch; then
	echo "WARNING: the ground models are not in place, so the ground suites will fail (docs/GROUND_ASSETS.md)." >&2
fi

GODOT="${GODOT:-godot}"
# A caller's SUITE_TIMEOUT applies to every suite. Left unset, a suite listed in
# tools/ci_long_suites.txt gets the nightly's 3000 s and every other suite 900 s:
# story needs 488-857 s on a CI runner, so 900 s left no headroom on a machine
# shared by several Godot runs (TODO row 87).
LONG_TIMEOUT="${SUITE_TIMEOUT:-3000}"
SUITE_TIMEOUT="${SUITE_TIMEOUT:-900}"
# Where the runners live (tools/test_run_tests.sh points this at its fixtures).
RUNNER_DIR="${RUNNER_DIR:-tests}"
# SUITES_ONLY=1 skips the dataset, export and harness steps after the suites.
# SKIP_VERSION_CHECK=1 leaves out the build-number check (CI runs it once, in plan).
# EXTRAS_ONLY=1 runs only those steps (and the harness self-test), no suites.
# SKIP_STATIC=1 leaves out the steps that need no Godot (static lints, dataset, suite seeds,
# intake harness, offline promise): CI runs those in the Tests "lint" job.
# CI splits the work this way: shards run SUITES_ONLY, one job runs EXTRAS_ONLY.
SUITES_ONLY="${SUITES_ONLY:-0}"
# PR CI stops promptly; local/main/diagnostic runs default to all failures.
STOP_ON_FAILURE="${STOP_ON_FAILURE:-0}"
# SUITE_RESULTS=<file> appends one "<suite> <kind>" line per suite run: pass, checks (it ran
# clean and reported failed checks: seeded, so it fails the same way again) or crash (a
# timeout, a script error, no result line or a short function count: may be the engine).
# The CI shard reads it to retry only what might be flaky.
SUITE_RESULTS="${SUITE_RESULTS:-}"
QUICK=0
VERBOSE="${VERBOSE:-0}"
while [ "$#" -gt 0 ]; do
	case "$1" in
		--quick) QUICK=1; SUITES_ONLY=1; shift ;;
		--verbose) VERBOSE=1; shift ;;
		*) break ;;
	esac
done
say() { if [ "$VERBOSE" = 1 ]; then echo "$@"; fi; }
passed=0
failed_names=()
# Every tests/run_<suite>_tests.gd is a suite: no list to keep (tools/list_suites.sh).
mapfile -t ALL_SUITES < <(tools/list_suites.sh "$RUNNER_DIR")
[ "$#" -gt 0 ] && SUITES=("$@") || SUITES=("${ALL_SUITES[@]}")
# Read once and clear it: the harness self-test runs this script again, and a
# child that inherited EXTRAS_ONLY would run no suites and pass a short one.
extras_only="${EXTRAS_ONLY:-0}"
unset EXTRAS_ONLY
[ "$extras_only" = 1 ] && SUITES=()

LOG_DIR="${LOG_DIR:-$(mktemp -d)}"
mkdir -p "$LOG_DIR"
# Suites save careers and settings under user://, which Godot puts in one
# folder per project name - shared by every checkout and worktree. Give this
# run its own user data (Godot on Linux reads XDG_DATA_HOME), so two runs at
# once cannot overwrite each other's saves. Only the suites use it: the
# import and export steps keep the real data dir and its export templates.
RUN_DATA="$(mktemp -d)"
trap 'rm -rf "$RUN_DATA"' EXIT
# Windows Godot reads APPDATA instead (F-059): give it the same folder as a Windows path, and
# tell the safety guard which folder is this run's own.
RUN_DATA_NATIVE="$RUN_DATA"
command -v cygpath >/dev/null 2>&1 && RUN_DATA_NATIVE="$(cygpath -m "$RUN_DATA")"
failed=0
summary=()
in_ci=0
[ -n "${GITHUB_ACTIONS:-}" ] && in_ci=1

note_error() {  # message
	if [ "$in_ci" = 1 ]; then echo "::error::$1"; else echo "ERROR: $1"; fi
}

say "== Godot: $("$GODOT" --headless --version 2>/dev/null | tail -1)"
# A runner that names, at compile time, a class whose chain reaches an autoload (StoryDeck ->
# StoryEngine -> GameState) does not compile under --script, and Godot then hangs to the suite's
# time limit (3000 s, 2026-11-11). The static check finds it in about a second, before any Godot
# starts (tools/lint/autoload_reach.py); it runs wherever suites run: locally (--quick too), the
# CI shards, nightly.yml and run_on_github.yml.
if [ "${#SUITES[@]}" -gt 0 ] && [ "${SKIP_AUTOLOAD_LINT:-0}" != 1 ]; then
	say "== Autoload reach (no Godot)"
	if ! reach_out=$(python3 -I tools/lint/lint.py --only autoload-reach 2>&1); then
		echo "$reach_out"
		note_error "a script started with godot --script names an autoload-dependent class: it would hang its suite (tools/lint/autoload_reach.py)"
		exit 1
	fi
fi
if [ "$QUICK" = 1 ] && [ -d .godot ]; then
say "== Quick: skipping the import (.godot exists; a script error still fails its suite)"
summary+=("| import | skipped | --quick |")
else
say "== Importing the project"
timeout 1200 "$GODOT" --headless --path . --editor --import > "$LOG_DIR/import.log" 2>&1
import_code=$?
if [ "$import_code" != 0 ] || grep -qE "SCRIPT ERROR|Parse Error|Compile Error" "$LOG_DIR/import.log"; then
	grep -E -A3 "SCRIPT ERROR|Parse Error|Compile Error" "$LOG_DIR/import.log" || true
	note_error "scripts failed to compile during import (exit $import_code)"
	summary+=("| import | FAIL | scripts failed to compile |")
	echo "Logs: $LOG_DIR"
	exit 1
else
	summary+=("| import | pass | |")
fi
fi

# The safety guard (tests/safety_guard.gd): before any suite, with the suites' own environment,
# check that every place a test could reach is local and this run's own (the ground-pack
# download host, the user data folder). It fails closed: anything else stops the run here.
if [ "${#SUITES[@]}" -gt 0 ]; then
	say "== Safety guard"
	XDG_DATA_HOME="$RUN_DATA" APPDATA="$RUN_DATA_NATIVE" TEST_RUN_DATA="$RUN_DATA_NATIVE" timeout 300 \
		"$GODOT" --headless --path . --script tests/safety_guard.gd > "$LOG_DIR/safety_guard.log" 2>&1
	guard_code=$?
	if [ "$guard_code" != 0 ] || ! grep -q "^Safety guard: ok" "$LOG_DIR/safety_guard.log"; then
		grep -E "^Safety guard|SCRIPT ERROR" "$LOG_DIR/safety_guard.log" || tail -15 "$LOG_DIR/safety_guard.log"
		note_error "the safety guard stopped the run before any suite (exit $guard_code): a test could reach something that is not local (tests/safety_guard.gd)"
		summary+=("| safety_guard | FAIL | see log |")
		echo "Logs: $LOG_DIR"
		exit 1
	fi
	say "$(grep "^Safety guard" "$LOG_DIR/safety_guard.log")"
	summary+=("| safety_guard | pass | |")
fi

for suite in ${SUITES[@]+"${SUITES[@]}"}; do
	runner="$RUNNER_DIR/run_${suite}_tests.gd"
	log="$LOG_DIR/$suite.log"
	start=$(date +%s)
	limit="$SUITE_TIMEOUT"
	grep -qx "$suite" tools/ci_long_suites.txt 2>/dev/null && limit="$LONG_TIMEOUT"
	SUITE_NAME="$suite" FN_TIMINGS="${FN_TIMINGS:-$LOG_DIR/fn-timings.tsv}" XDG_DATA_HOME="$RUN_DATA" APPDATA="$RUN_DATA_NATIVE" timeout "$limit" "$GODOT" --headless --fixed-fps 60 --path . --script "$runner" > "$log" 2>&1
	code=$?
	secs=$(( $(date +%s) - start ))
	printf '%s\t%s\n' "$suite" "$secs" >> "$LOG_DIR/suite-timings.tsv"
	result=$(grep -E "[0-9]+ checks, [0-9]+ failures" "$log" | tail -1)
	if [ "$code" = 124 ]; then
		status="FAIL"; detail="timed out after ${limit}s"
	elif [ "$code" != 0 ] || [ -z "$result" ]; then
		status="FAIL"; detail="${result:-no result (exit $code)}"
	elif grep -qE "SCRIPT ERROR|Parse Error|Compile Error" "$log"; then
		# A runtime error aborts the test function it hit, so the checks after
		# it never run and the suite can still report 0 failures.
		status="FAIL"; detail="$result, but a script error stopped part of the suite"
	else
		status="pass"; detail="$result"
	fi
	# Every test function must have run: "K of M functions" with K = M.
	ran=$(echo "$result" | grep -oE "[0-9]+ of [0-9]+ functions" | head -1)
	ran_k=$(echo "$ran" | awk '{print $1}')
	ran_m=$(echo "$ran" | awk '{print $3}')
	skipped=$(grep -c "^SKIP:" "$log")
	short=""
	if [ -n "$result" ] && [ -z "$ran" ]; then
		short="the line has no function count (call tests through tests/functions_ran.gd)"
	elif [ -n "$ran" ] && [ "$ran_k" -lt "$ran_m" ]; then
		short="functions short: $((ran_m - ran_k)) never ran (named in the log)"
	elif [ -n "$ran" ] && [ "$ran_m" -eq 0 ]; then
		short="the suite has no _test_ functions"
	fi
	if [ -n "$short" ] && [ "$code" != 124 ]; then
		status="FAIL"; detail="$detail; $short"
	fi
	if [ "$skipped" -gt 0 ]; then
		detail="$detail ($skipped skipped on purpose)"
	fi
	if [ "$status" = FAIL ] || [ "$VERBOSE" = 1 ]; then
		printf '%-5s %-11s %4ss  %s\n' "$status" "$suite" "$secs" "$detail"
	fi
	if [ "$status" = FAIL ]; then failed_names+=("$suite"); else passed=$((passed + 1)); fi
	if [ -n "$SUITE_RESULTS" ]; then
		kind=pass
		if [ "$status" = FAIL ]; then
			kind=crash
			fails=$(echo "$result" | grep -oE "[0-9]+ failures" | grep -oE "[0-9]+")
			# A runner quits 1 when a check failed (tests/run_*_tests.gd), so exit 1 with a
			# result line is a seeded check failure, not a crash: retrying it only repeats it.
			if { [ "$code" = 0 ] || [ "$code" = 1 ]; } && [ -z "$short" ] && [ "${fails:-0}" -gt 0 ] \
				&& ! grep -qE "SCRIPT ERROR|Parse Error|Compile Error" "$log"; then kind=checks; fi
		fi
		printf '%s %s\n' "$suite" "$kind" >> "$SUITE_RESULTS"
	fi
	if [ "$status" = FAIL ]; then
		failed=1
		note_error "suite '$suite' failed: $detail"
	[ "$in_ci" = 1 ] && echo "::group::$suite log (errors)"
	grep -E -A4 "^ERROR|SCRIPT ERROR" "$log" | head -60
	[ "$in_ci" = 1 ] && echo "::endgroup::"
	# Surface parse errors and failed-check messages as job annotations so a
	# red run is diagnosable without downloading the full log.
	if [ "$in_ci" = 1 ]; then
		grep -E "SCRIPT ERROR|Parse Error|Compile Error" "$log" | head -20 | while IFS= read -r l; do
			printf '::error::%s-log::%s\n' "$suite" "$l"
		done
		grep -E "^ERROR" "$log" | head -30 | while IFS= read -r l; do
			printf '::error::%s-check::%s\n' "$suite" "${l#ERROR: }"
		done
	fi
	fi
	summary+=("| $suite | $status | $detail (${secs}s) |")
	if [ "$status" = FAIL ] && [ "$STOP_ON_FAILURE" = 1 ]; then
		echo "Stopping after failed suite '$suite'; remaining checks did not run."
		break
	fi
done

if [ "$SUITES_ONLY" != 1 ]; then
# SKIP_STATIC=1 (CI's extras job): the pure-Python checks below and the static lints run in the
# Tests "lint" job instead, which needs no Godot and fails in the first minute.
if [ "${SKIP_STATIC:-0}" != 1 ]; then
say "== Static lints (tools/lint)"
if python3 -I tools/lint/lint.py > "$LOG_DIR/lint.log" 2>&1; then
	summary+=("| lint | pass | |")
else
	grep -vE "^::" "$LOG_DIR/lint.log" | tail -25
	note_error "tools/lint/lint.py found problems (each line names the file, line and rule)"
	failed=1
	summary+=("| lint | FAIL | see log |")
fi

say "== Dataset check"
if python3 tools/validate_data.py > "$LOG_DIR/validate.log" 2>&1; then
	summary+=("| validate_data | pass | |")
else
	tail -15 "$LOG_DIR/validate.log"
	note_error "tools/validate_data.py found problems"
	failed=1
	summary+=("| validate_data | FAIL | see log |")
fi

say "== Suite seeds"
if bash tools/check_suite_seeds.sh > "$LOG_DIR/suite_seeds.log" 2>&1; then
	summary+=("| suite_seeds | pass | |")
else
	cat "$LOG_DIR/suite_seeds.log"
	note_error "tools/check_suite_seeds.sh: a suite starts from the clock"
	failed=1
	summary+=("| suite_seeds | FAIL | see log |")
fi

fi

say "== Exported-build data check"
if GODOT="$GODOT" tools/check_export_data.sh > "$LOG_DIR/export_data.log" 2>&1; then
	summary+=("| export_data | pass | |")
else
	tail -15 "$LOG_DIR/export_data.log"
	note_error "tools/check_export_data.sh: an exported build would not load complete player data"
	failed=1
	summary+=("| export_data | FAIL | see log |")
fi

if [ "${SKIP_STATIC:-0}" != 1 ]; then
say "== Draft-class data check"
if python3 tools/intake_harness.py --quiet > "$LOG_DIR/intake_harness.log" 2>&1; then
	summary+=("| intake_harness | pass | |")
else
	tail -15 "$LOG_DIR/intake_harness.log"
	note_error "tools/intake_harness.py failed"
	failed=1
	summary+=("| intake_harness | FAIL | see log |")
fi
fi

# CI runs the build-number check once, in the plan job, and sets SKIP_VERSION_CHECK=1 here.
if [ "${SKIP_VERSION_CHECK:-0}" != 1 ]; then
say "== One version (project.godot config/version is the only copy)"
if python3 tools/test_check_version.py > "$LOG_DIR/one_version.log" 2>&1 && python3 -I tools/check_version.py >> "$LOG_DIR/one_version.log" 2>&1; then
	summary+=("| one_version | pass | |")
else
	tail -15 "$LOG_DIR/one_version.log"
	note_error "tools/check_version.py: a second copy of the build number (see tools/bump_version.py)"
	failed=1
	summary+=("| one_version | FAIL | see log |")
fi
fi

if [ "${SKIP_STATIC:-0}" != 1 ]; then
say "== Offline promise (Android preset requests vibrate only)"
if python3 tools/test_android_permissions.py > "$LOG_DIR/offline_promise.log" 2>&1 		&& python3 tools/check_android_permissions.py >> "$LOG_DIR/offline_promise.log" 2>&1; then
	summary+=("| offline_promise | pass | |")
else
	tail -15 "$LOG_DIR/offline_promise.log"
	note_error "tools/check_android_permissions.py: the Android preset asks for more than vibrate, which breaks the menu's offline promise"
	failed=1
	summary+=("| offline_promise | FAIL | see log |")
fi
fi
fi

# The harness checks itself: a test function that never ran must fail.
if [ "$SUITES_ONLY" != 1 ] && [ "$#" -eq 0 ]; then
	say "== Harness self-test"
	if GODOT="$GODOT" tools/test_run_tests.sh > "$LOG_DIR/harness_selftest.log" 2>&1; then
		summary+=("| harness_selftest | pass | |")
	else
		tail -15 "$LOG_DIR/harness_selftest.log"
		note_error "tools/test_run_tests.sh: the test runner no longer catches a test function that never ran"
		failed=1
		summary+=("| harness_selftest | FAIL | see log |")
	fi
fi

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
	{
		echo "### Test results"
		echo "| Check | Result | Detail |"
		echo "|---|---|---|"
		printf '%s\n' "${summary[@]}"
	} >> "$GITHUB_STEP_SUMMARY"
fi
if [ "$failed" = 0 ]; then
	echo "All checks passed: $passed suites$([ "$SUITES_ONLY" != 1 ] && echo ' and the dataset, export and harness checks'). Logs: $LOG_DIR"
else
	echo "Some checks FAILED${failed_names[0]+: suites ${failed_names[*]}} ($passed suites passed). Logs: $LOG_DIR"
fi
exit "$failed"
