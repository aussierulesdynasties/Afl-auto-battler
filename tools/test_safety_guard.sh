#!/usr/bin/env bash
# The safety guard (tests/safety_guard.gd) must pass a local run and stop every other one.
# One Godot start per case, a few seconds each:
#   1. everything local (no ground-pack manifest, this run's own data folder) -> passes
#   2. a ground-pack download host on loopback                               -> passes
#   3. a ground-pack download host that is not this machine                  -> stops, naming it
#   4. a user data folder outside this run's folder                          -> stops, naming it
#   5. no TEST_RUN_DATA at all                                               -> stops (fails closed)
# Cases 2 and 3 write a git-ignored res://ground_packs.json at the repo root, as
# tools/check_ground_packs.sh does, and remove it after; if one is already there, the
# self-test stops rather than overwrite it.
#   GODOT=/path/to/godot tools/test_safety_guard.sh
set -u
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-godot}"
tmp=$(mktemp -d)
manifest_made=0
cleanup() {
	[ "$manifest_made" = 1 ] && rm -f ground_packs.json
	rm -rf "$tmp"
}
trap cleanup EXIT
native() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else echo "$1"; fi; }
bad=0
own="$tmp/own"; other="$tmp/other"
mkdir -p "$own" "$other"

if [ -e ground_packs.json ]; then
	echo "FAIL: ground_packs.json already exists at the repo root (another check running?); not overwriting it"
	exit 1
fi

# guard <data folder Godot uses> <TEST_RUN_DATA, or "-" for unset>: runs the guard, output in $tmp/out.txt
guard() {
	local data; data=$(native "$1")
	if [ "$2" = "-" ]; then
		env -u TEST_RUN_DATA XDG_DATA_HOME="$1" APPDATA="$data" timeout 120 \
			"$GODOT" --headless --path . --script tests/safety_guard.gd > "$tmp/out.txt" 2>&1
	else
		XDG_DATA_HOME="$1" APPDATA="$data" TEST_RUN_DATA="$(native "$2")" timeout 120 \
			"$GODOT" --headless --path . --script tests/safety_guard.gd > "$tmp/out.txt" 2>&1
	fi
}
manifest() {  # url
	manifest_made=1
	printf '{"url": "%s", "packs": {}}\n' "$1" > ground_packs.json
}
expect_ok() {  # what
	if [ "$code" = 0 ] && grep -q "^Safety guard: ok" "$tmp/out.txt"; then echo "ok: $1 passes"
	else echo "FAIL: $1 should pass (exit $code)"; tail -15 "$tmp/out.txt"; bad=1; fi
}
expect_stop() {  # what, text the STOP line must hold
	if [ "$code" = 1 ] && grep "^Safety guard: STOP:" "$tmp/out.txt" | grep -qF "$2"; then
		echo "ok: $1 stops the run ($(grep -m1 "^Safety guard: STOP:" "$tmp/out.txt"))"
	else echo "FAIL: $1 should stop the run, naming \"$2\" (exit $code)"; tail -15 "$tmp/out.txt"; bad=1; fi
}

guard "$own" "$own"; code=$?
expect_ok "a local run (no ground-pack manifest, own data folder)"

manifest "http://127.0.0.1:8765/grounds"
guard "$own" "$own"; code=$?
expect_ok "a loopback ground-pack host"

manifest "https://packs.example.invalid/grounds"
guard "$own" "$own"; code=$?
expect_stop "a ground-pack host that is not this machine" "ground packs: the download host packs.example.invalid"
rm -f ground_packs.json; manifest_made=0

guard "$other" "$own"; code=$?
expect_stop "a user data folder outside this run's folder" "user data:"

guard "$own" "-"; code=$?
expect_stop "an unset TEST_RUN_DATA" "user data: TEST_RUN_DATA is not set"

exit "$bad"
