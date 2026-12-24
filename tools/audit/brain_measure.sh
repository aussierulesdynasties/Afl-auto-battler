#!/usr/bin/env bash
# On the measuring branch only, never merged. MODE=pulls|long|moves S0=first seed PARTS=how many PER=ball-ups each AT=at once
set -u
G="$HOME/godot/godot"; R="${RUNNER_TEMP:-/tmp}/brain"; mkdir -p "$R"
PULLS="$(cat tools/audit/brain_pulls.txt 2>/dev/null)"
EDGES="$(cat tools/audit/brain_edges.txt 2>/dev/null)"
CLUBS="${CLUBS:-COL-BRL-MCG}"
one() {
  j=$1; s=$((S0 + (j - 1) * PER)); d="$R/u$j"; mkdir -p "$d"
  case "$MODE" in
    pulls) XDG_DATA_HOME="$d" DNA_PULLS="$PULLS" timeout 3000 "$G" --headless --path . --script tools/brain/dna_pulls.gd -- "${CLUBS%%-*}" "$(c=${CLUBS#*-}; echo "${c%%-*}")" "$(g=${CLUBS##*-}; echo "${g//_/ }")" "$s" "$PER" > "$R/$j.txt" 2>&1 ;;
    edges) XDG_DATA_HOME="$d" DNA_PULLS="$PULLS" DNA_EDGES="$EDGES" timeout 3000 "$G" --headless --path . --script tests/_scratch_edges.gd -- "${CLUBS%%-*}" "$(c=${CLUBS#*-}; echo "${c%%-*}")" "$(g=${CLUBS##*-}; echo "${g//_/ }")" "$s" "$PER" > "$R/$j.txt" 2>&1 ;;
    moments) XDG_DATA_HOME="$d" TAG="$(t="${TAG//_/ }"; echo "${t//+/>}")" timeout 3000 "$G" --headless --path . --script tests/_scratch_moments.gd -- "${CLUBS%%-*}" "$(c=${CLUBS#*-}; echo "${c%%-*}")" "$(g=${CLUBS##*-}; echo "${g//_/ }")" "$s" "$PER" > "$R/$j.txt" 2>&1 ;;
    calltrace) XDG_DATA_HOME="$d" timeout 3000 "$G" --headless --path . --script tests/_scratch_calltrace.gd -- "${CLUBS%%-*}" "$(c=${CLUBS#*-}; echo "${c%%-*}")" "$(g=${CLUBS##*-}; echo "${g//_/ }")" "$s" "$PER" > "$R/$j.txt" 2>&1 ;;
    optrace) XDG_DATA_HOME="$d" timeout 3000 "$G" --headless --path . --script tests/_scratch_optrace.gd -- "${CLUBS%%-*}" "$(c=${CLUBS#*-}; echo "${c%%-*}")" "$(g=${CLUBS##*-}; echo "${g//_/ }")" "$s" "$PER" > "$R/$j.txt" 2>&1 ;;
    onrun) XDG_DATA_HOME="$d" timeout 3000 "$G" --headless --path . --script tests/_scratch_onrun.gd -- "${CLUBS%%-*}" "$(c=${CLUBS#*-}; echo "${c%%-*}")" "$(g=${CLUBS##*-}; echo "${g//_/ }")" "$s" "$PER" > "$R/$j.txt" 2>&1 ;;
    kd) XDG_DATA_HOME="$d" timeout 3000 "$G" --headless --path . --script tests/_scratch_kd.gd -- "${CLUBS%%-*}" "$(c=${CLUBS#*-}; echo "${c%%-*}")" "$(g=${CLUBS##*-}; echo "${g//_/ }")" "$s" "$PER" > "$R/$j.txt" 2>&1 ;;
    lbj) XDG_DATA_HOME="$d" timeout 3000 "$G" --headless --path . --script tests/_scratch_lbj.gd -- "${CLUBS%%-*}" "$(c=${CLUBS#*-}; echo "${c%%-*}")" "$(g=${CLUBS##*-}; echo "${g//_/ }")" "$s" "$PER" > "$R/$j.txt" 2>&1 ;;
    loose) XDG_DATA_HOME="$d" timeout 3000 "$G" --headless --path . --script tests/_scratch_loose.gd -- "${CLUBS%%-*}" "$(c=${CLUBS#*-}; echo "${c%%-*}")" "$(g=${CLUBS##*-}; echo "${g//_/ }")" "$s" "$PER" > "$R/$j.txt" 2>&1 ;;
    script) XDG_DATA_HOME="$d" SEED0=$s SEEDS=$PER timeout 3000 "$G" --headless --path . --script tests/_scratch_$NAME.gd -- $(echo "$ARGS" | tr ',' ' ') > "$R/$j.txt" 2>&1 ;;
    one) XDG_DATA_HOME="$d" BEND=6.0 timeout 3000 "$G" --headless --path . --script tests/_scratch_one.gd > "$R/$j.txt" 2>&1 ;;
    long) XDG_DATA_HOME="$d" SEED0=$s SEEDS=$PER timeout 3000 "$G" --headless --path . --script tests/_scratch_long.gd > "$R/$j.txt" 2>&1 ;;
    moves) XDG_DATA_HOME="$d" SEED0=$s SEEDS=$PER timeout 3000 "$G" --headless --path . --script tests/_scratch_moves.gd > "$R/$j.txt" 2>&1 ;;
    jump) XDG_DATA_HOME="$d" SEED0=$s SEEDS=$PER timeout 3000 "$G" --headless --path . --script tests/_scratch_jump.gd > "$R/$j.txt" 2>&1 ;;
    swarm) XDG_DATA_HOME="$d" SEED0=$s SEEDS=$PER timeout 3000 "$G" --headless --path . --script tests/_scratch_swarm.gd > "$R/$j.txt" 2>&1 ;;
  esac
  echo "PARTEXIT $j $?" >> "$R/$j.txt"
}
export -f one; export G R S0 PER MODE PULLS EDGES CLUBS; export TAG="${TAG:-}"
# OLD=BP_x,BB_y: the checks run on older copies of those files. NOGOT=1: without got_it().
for o in $(echo "${OLD:-}" | tr ',' ' '); do
  case "$o" in BP_*) f=BrainPlayer ;; BB_*) f=BrainBall ;; BW_*) f=BrainWorld ;; BM_*) f=BrainMovement ;; BT_*) f=BrainTap ;; BV_*) f=BrainView ;; esac
  cp "tools/audit/old/$o.txt" "scripts/sim/brain/$f.gd" && echo "OLD $o in $f"
done
if [ "${NOGOT:-}" = 1 ]; then sed -i 's/^\(\t*\)\(.*\)\.got_it()$/\1pass/' scripts/sim/brain/BrainWorld.gd; echo "got_it left in: $(grep -c 'got_it()' scripts/sim/brain/BrainWorld.gd)"; fi
# MODE=breaks BREAKS=a,b,c SUITE= ONLY=: the checks run on each deliberate break in turn (tools/audit/old/BP_brk_a.txt).
if [ "$MODE" = breaks ]; then
  cp scripts/sim/brain/BrainPlayer.gd "$R/base.gd"; echo "=== PART 1"
  for b in $(echo "$BREAKS" | tr ',' ' '); do
    cp "tools/audit/old/BP_brk_$b.txt" scripts/sim/brain/BrainPlayer.gd || exit 1
    mkdir -p "$R/u_$b"; XDG_DATA_HOME="$R/u_$b" BEND=6.0 timeout 900 "$G" --headless --path . --script tests/_scratch_one.gd > "$R/b.txt" 2>&1; x=$?
    echo "BREAK $b exit $x"; grep "^FAILS\|^F: \|Parse Error: [^S]" "$R/b.txt" | grep -v "Preload\|sky_3d" | cut -c1-330
  done
  cp "$R/base.gd" scripts/sim/brain/BrainPlayer.gd; echo "PARTEXIT 1 0"; exit 0
fi
seq 1 "$PARTS" | xargs -P "$AT" -I{} bash -c 'one {}'
for j in $(seq 1 "$PARTS"); do echo "=== PART $j"; cat "$R/$j.txt"; done
