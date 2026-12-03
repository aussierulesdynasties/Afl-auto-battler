#!/usr/bin/env bash
# Run one test layer (intake:testing-setup): the test:unit, test:integration, test:e2e and
# test:all entry points. Every layer runs through tools/run_tests.sh; this script only picks the
# suites. A suite's layer comes from what its runner and its tests/test_<name>.gd name, so a new
# suite joins a layer with no list to edit:
#   e2e          taps the screen like a finger: names tests/tap.gd or tests/screens/
#   integration  reads or writes a real career save: names CareerSave, save_career or load_career
#   unit         neither
# A suite that taps and saves is in both e2e and integration (save_release). Together the
# layers hold every suite; "all" is tools/run_tests.sh itself (every suite plus the dataset,
# export and harness checks).
#
#   tools/test_layer.sh <unit|integration|e2e|all> --list     the layer's suites, no Godot
#   tools/test_layer.sh <layer> --smoke [--quick]             the layer's smoke suite only
#   tools/test_layer.sh <layer> [--quick] [--verbose]         the whole layer
#
# Smoke suites: unit attributes; integration save_release (every frozen save from version 1 on
# opens and saves, an older one is refused in words); e2e full_route (real taps from the main
# menu to the hub). "all --smoke" runs the three.
#
# A whole layer is 40 to 85 minutes of suites. Outside CI (GITHUB_ACTIONS unset) it runs only
# with GO set to the director's go, the same rule the repo hook applies to a full run
# (docs/RULE_ENFORCEMENT_HOOKS.md); --list and --smoke always run.
set -u
cd "$(dirname "$0")/.." || exit 1

usage() { echo "usage: tools/test_layer.sh <unit|integration|e2e|all> [--list|--smoke] [--quick] [--verbose]" >&2; exit 2; }
[ "$#" -ge 1 ] || usage
layer="$1"; shift
case "$layer" in unit|integration|e2e|all) ;; *) usage ;; esac
mode=whole
flags=()
for a in "$@"; do
	case "$a" in
		--list) mode=list ;;
		--smoke) mode=smoke ;;
		--quick|--verbose) flags+=("$a") ;;
		*) usage ;;
	esac
done

# Which layers a suite is in: prints "unit", or "e2e" and/or "integration", one per line.
layers_of() {  # suite
	local files=("tests/run_$1_tests.gd")
	[ -f "tests/test_$1.gd" ] && files+=("tests/test_$1.gd")
	local tap=0 sav=0
	grep -qE 'tests/tap\.gd|tests/screens/' "${files[@]}" && tap=1
	grep -qE 'CareerSave|save_career|load_career' "${files[@]}" && sav=1
	[ "$tap" = 1 ] && echo e2e
	[ "$sav" = 1 ] && echo integration
	[ "$tap" = 0 ] && [ "$sav" = 0 ] && echo unit
	return 0
}
members() {  # layer
	local s
	while IFS= read -r s; do
		if [ "$1" = all ] || layers_of "$s" | grep -qx "$1"; then echo "$s"; fi
	done < <(tools/list_suites.sh)
}
smoke_of() {  # layer
	case "$1" in
		unit) echo attributes ;;
		integration) echo save_release ;;
		e2e) echo full_route ;;
		all) printf '%s\n' attributes save_release full_route ;;
	esac
}

if [ "$mode" = list ]; then
	members "$layer"
	exit 0
fi

if [ "$mode" = smoke ]; then
	mapfile -t picks < <(smoke_of "$layer")
	# A smoke suite that has left its layer no longer proves that layer's wiring.
	for l in unit integration e2e; do
		[ "$layer" = all ] || [ "$layer" = "$l" ] || continue
		s=$(smoke_of "$l")
		if ! layers_of "$s" | grep -qx "$l"; then
			echo "ERROR: the $l smoke suite '$s' is no longer in the $l layer; pick another in tools/test_layer.sh" >&2
			exit 1
		fi
	done
	exec tools/run_tests.sh ${flags[@]+"${flags[@]}"} "${picks[@]}"
fi

if [ -z "${GITHUB_ACTIONS:-}" ] && [ -z "${GO:-}" ]; then
	echo "Refused: a whole test layer runs 40 to 85 minutes of suites, and long local runs need the director's go." >&2
	echo "Run it on GitHub CI, or put GO=\"<the director's exact words>\" in front of the command. --list and --smoke always run." >&2
	exit 2
fi
if [ "$layer" = all ]; then
	exec tools/run_tests.sh ${flags[@]+"${flags[@]}"}
fi
mapfile -t picks < <(members "$layer")
[ "${#picks[@]}" -gt 0 ] || { echo "ERROR: the $layer layer has no suites" >&2; exit 1; }
exec tools/run_tests.sh ${flags[@]+"${flags[@]}"} "${picks[@]}"
