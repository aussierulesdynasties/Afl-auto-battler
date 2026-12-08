#!/usr/bin/env bash
# Local balance harness: N seeded matches over parallel headless Godot workers,
# optionally paired against a second arm, then a one-page report against real
# AFL 2026 team rates. See tools/balance/README.md.
#
#   tools/balance.sh match 1000                         # one arm
#   tools/balance.sh match 1000 --a-root <checkout of origin/main> --b "" # paired: main vs this branch
#   tools/balance.sh match 1000 --a "--weather wet" --b "--weather perfect"
#   tools/balance.sh match 1000 --a "--side-plan attacking" --b "--side-plan attacking --coach TA,GAMB"
#   tools/balance.sh year 1000 --years "1990 2000 2010 2020 2026"   # each season's football against that season's real rates
#   tools/balance.sh behaviour --logs tests/fixtures/poslog         # position logs scored against real AFL player behaviour
# Env: GODOT (binary), JOBS (workers, default cores-2), OUT (run dir).
set -euo pipefail
# Behaviour mode (footballing-brain N2): no match is played. Every position log
# (*.poslog.jsonl, tools/balance/poslog.gd) in --logs DIR is scored in Godot
# (behaviour_score.gd) and marked against real AFL, each ground on its own
# (behaviour_report.py). It takes no match count, so it is read before "mode n".
if [ "${1:-}" = "behaviour" ]; then
  shift; logs=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --logs) logs="${2:-}"; shift $(( $# >= 2 ? 2 : 1 )) ;;
      *) echo "unknown arg $1"; exit 2 ;;
    esac
  done
  { [ -n "$logs" ] && [ -d "$logs" ]; } || { echo "behaviour: --logs DIR, a folder of *.poslog.jsonl"; exit 2; }
  root="$(cd "$(dirname "$0")/.." && pwd)"
  godot="${GODOT:-godot}"
  out="${OUT:-$root/.balance/$(date +%Y%m%d-%H%M%S)-behaviour}"
  mkdir -p "$out"; touch "$out/.gdignore"
  [ -d "$root/.godot/imported" ] || "$godot" --headless --path "$root" --editor --import >/dev/null 2>&1 || true
  dir="$(cd "$logs" && pwd -W 2>/dev/null || pwd)"
  f="$(cd "$out" && pwd -W 2>/dev/null || pwd)/a_0.jsonl"
  ad="$out/appdata_a_0"; mkdir -p "$ad"
  code=0
  APPDATA="$(cygpath -w "$ad" 2>/dev/null || echo "$ad")" "$godot" --headless --path "$root" \
    --script res://tools/balance/balance_worker.gd -- --behaviour --logs "$dir" --out "$f" \
    >"$out/a_0.log" 2>&1 || code=$?
  if grep -q "SCRIPT ERROR\|Parse Error" "$out/a_0.log"; then echo "worker failed: $out/a_0.log"; tail -20 "$out/a_0.log"; exit 1; fi
  # A log poslog.gd refuses is named here and fails the run; the others are still reported.
  grep "^REFUSED " "$out/a_0.log" || true
  [ -s "$out/a_0.jsonl" ] || { echo "no position log scored: $out/a_0.log"; tail -20 "$out/a_0.log"; exit 1; }
  python "$root/tools/balance/behaviour_report.py" --run "$out" | tee "$out/behaviour_report.md"
  exit "$code"
fi
mode="${1:-match}"; n="${2:-1000}"; shift $(( $# >= 2 ? 2 : $# ))
arm_a=""; arm_b=""; paired=0; a_root=""; years="1990 2000 2010 2020 2026"
while [ $# -gt 0 ]; do
  case "$1" in
    --years) years="$2"; shift 2 ;;
    --a) arm_a="$2"; shift 2 ;;
    --b) arm_b="$2"; paired=1; shift 2 ;;
    --a-root) a_root="$2"; shift 2 ;;
    *) echo "unknown arg $1"; exit 2 ;;
  esac
done
root="$(cd "$(dirname "$0")/.." && pwd)"
# Year mode (legacy, row 142 L5): one arm a season, each played in its own year
# (worker --year Y, its era's football), then one table against each season's
# real rates (afl_year_rates.json). Seeds are the same in every season.
if [ "$mode" = "year" ]; then
  base="${OUT:-$root/.balance/$(date +%Y%m%d-%H%M%S)-year}"; mkdir -p "$base"; touch "$base/.gdignore"
  for y in $years; do
    OUT="$base/$y" bash "$0" match "$n" --a "--year $y${arm_a:+ $arm_a}" >"$base.$y.log" 2>&1       || { echo "year $y failed: $base.$y.log"; tail -20 "$base.$y.log"; exit 1; }
  done
  rm -f "$base".*.log
  (cd "$root/tools/balance" && python year_report.py --run "$base") | tee "$base/year_report.md"
  exit 0
fi
# Shape mode (row 201): the same seeded matches, each also played through the
# match view (MatchDirector) to measure where the 36 men stand; the report marks
# each phase's shape against afl_shape_rates.json. Paired calls:
#   tools/balance.sh shape 306 --a "--burst none" --b "--burst flood"
#   tools/balance.sh shape 306 --a "--side-plan balanced" --b "--side-plan defensive"
shape=0
if [ "$mode" = "shape" ]; then
  shape=1; mode=match; arm_a="$arm_a --shape"; [ "$paired" = 1 ] && arm_b="$arm_b --shape"
fi
[ "$mode" = "match" ] || { echo "modes: match, year, shape, behaviour"; exit 2; }
godot="${GODOT:-godot}"
cores="$(nproc 2>/dev/null || echo 4)"
jobs="${JOBS:-$(( cores > 3 ? cores - 2 : 1 ))}"
out="${OUT:-$root/.balance/$(date +%Y%m%d-%H%M%S)}"
mkdir -p "$out"; touch "$out/.gdignore"
# Arm A may play from another checkout (main against the branch); B always plays from this one.
root_a="$root"
if [ -n "$a_root" ]; then
  [ -f "$a_root/project.godot" ] || { echo "--a-root: no project.godot in $a_root"; exit 2; }
  root_a="$(cd "$a_root" && pwd)"; paired=1
fi
for r in "$root_a" "$root"; do
  [ -d "$r/.godot/imported" ] || "$godot" --headless --path "$r" --editor --import >/dev/null 2>&1 || true
done
start=$(date +%s)
run_arm() { # name, extra args, project root
  local name="$1" extra="$2" proj="$3" per=$(( (n + jobs - 1) / jobs )) w=0 from=0
  while [ "$from" -lt "$n" ]; do
    local c=$(( n - from < per ? n - from : per ))
    local ad="$out/appdata_${name}_$w"; mkdir -p "$ad"
    local f; f="$(cd "$out" && pwd -W 2>/dev/null || pwd)/${name}_$w.jsonl"
    echo "project: $proj" >"$out/${name}_$w.log"
    # shellcheck disable=SC2086
    APPDATA="$(cygpath -w "$ad" 2>/dev/null || echo "$ad")" "$godot" --headless --path "$proj" \
      --script res://tools/balance/balance_worker.gd -- --from "$from" --count "$c" --out "$f" $extra \
      >>"$out/${name}_$w.log" 2>&1 &
    from=$(( from + c )); w=$(( w + 1 ))
  done
}
run_arm a "$arm_a" "$root_a"
[ "$paired" = 1 ] && run_arm b "$arm_b" "$root"
wait
secs=$(( $(date +%s) - start ))
for l in "$out"/*.log; do grep -q "SCRIPT ERROR\|Parse Error" "$l" && { echo "worker failed: $l"; tail -20 "$l"; exit 1; }; done
if [ "$shape" = 1 ]; then
  sargs=(--run "$out" "--a=${arm_a% --shape}${a_root:+ (from $a_root)}")
  [ "$paired" = 1 ] && sargs+=("--b=${arm_b% --shape}")
  echo "($n matches, ${secs}s)" | tee "$out/shape_report.md"
  python "$root/tools/balance/shape_report.py" "${sargs[@]}" | tee -a "$out/shape_report.md"
  exit 0
fi
args=(--run "$out" --n "$n" --secs "$secs" "--a=${arm_a:-base}${a_root:+ (from $a_root)}")
b_label="${arm_b:-base}"; [ -z "$arm_b" ] && [ -n "$a_root" ] && b_label="this branch"
# "--a=" and "--b=": a one-word label such as "--rival-traits" would read as a flag.
[ "$paired" = 1 ] && args+=("--b=$b_label")
python "$root/tools/balance/balance_report.py" "${args[@]}" | tee "$out/report.md"
# Paired: the margin of side i%2 (the side --coach, --side-plan and --plan-trait set), arm B against A.
# (an if, not &&: as the last line, a false test made a one-arm run exit 1)
if [ "$paired" = 1 ]; then python3 "$root/tools/balance/side_compare.py" "$out" | tee -a "$out/report.md"; fi
