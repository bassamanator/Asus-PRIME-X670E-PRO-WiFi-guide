#!/usr/bin/env bash
# core-cycle-menu.sh
# Cycles y-cruncher's Component Stress Tester through one logical core at a
# time, using y-cruncher's own "Logical Cores" menu (the command line has no
# option for this). The script types the menu choices into y-cruncher's stdin.
# Place it next to run-params.sh (inside the ycruncher/ folder).
#
# Usage:   ./ycruncher/core-cycle-menu.sh <minutes-per-core> <test-name> [test-name ...]
# Example: ./ycruncher/core-cycle-menu.sh 15 VT3
#          CORES="2 3" LOOPS=1 ./ycruncher/core-cycle-menu.sh 30 VT3 FFTv4
#
# Test names (same as run-params.sh): BKT BBP SFTv4 SNT SVT FFTv4 N63 VT3
#
# Env vars:
#   CORES      logical CPUs to test, one at a time. Default: the first logical
#              CPU of every physical core (detected with lscpu), so the SMT
#              sibling stays idle.
#   LOOPS      full passes over all cores, 0 = forever (default: 0)
#   MEM_BYTES  stress-test memory in bytes (default: 18379987200, as in run-params.sh)
#   DURATION   seconds per test (default: 180, as in run-params.sh)
#   KEY_DELAY  seconds between typed menu inputs (default: 0.5)
#   DRY_RUN    1 = only print the keystrokes that would be typed, then exit

set -uo pipefail
cd -- "$(dirname -- "$0")"
trap '' PIPE

usage() {
  sed -n '2,24p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 1
}

if [[ $# -lt 2 || ! "$1" =~ ^[0-9]+$ || "$1" -lt 1 ]]; then
  usage
fi
MINUTES=$1
shift

# ---- test names -> y-cruncher menu numbers (from the Component Stress Tester menu)
TEST_NUMS=()
TEST_LOG_NAME=""
for name in "$@"; do
  case "${name^^}" in
  BKT) n=11 ;;
  BBP) n=12 ;;
  SFTV4) n=13 ;;
  SNT) n=14 ;;
  SVT) n=15 ;;
  FFTV4) n=16 ;;
  N63 | NTT63 | N64) n=17 ;;
  VT3 | VSTV3 | VST) n=18 ;;
  *)
    echo "Unknown test name: $name" >&2
    exit 1
    ;;
  esac
  # pressing a number toggles the test, so skip duplicates
  if [[ " ${TEST_NUMS[*]:-} " != *" $n "* ]]; then
    TEST_NUMS+=("$n")
    TEST_LOG_NAME+="${TEST_LOG_NAME:+_}$name"
  fi
done

MEM_BYTES=${MEM_BYTES:-18379987200}
DURATION=${DURATION:-180}
KEY_DELAY=${KEY_DELAY:-0.5}
LOOPS=${LOOPS:-0}
DRY_RUN=${DRY_RUN:-0}
LIMIT_SECS=$((MINUTES * 60))
BACKSTOP=$((LIMIT_SECS + DURATION + 180))

if [[ "$LIMIT_SECS" -lt "$DURATION" ]]; then
  echo "minutes-per-core (${MINUTES} min) is shorter than DURATION (${DURATION} s)." >&2
  exit 1
fi

# ---- cores: first logical CPU of each physical core unless CORES is set
if [[ -n "${CORES:-}" ]]; then
  read -r -a CORE_LIST <<<"$CORES"
else
  mapfile -t CORE_LIST < <(lscpu -p=CPU,CORE | grep -v '^#' |
    sort -t, -k2,2n -k1,1n | awk -F, '!seen[$2]++ {print $1}')
fi

mkdir -p ../logs
STAMP=$(date +%Y%m%d_%H%M)
SUMMARY="../logs/core-cycle_${STAMP}.txt"
child=""
fifo=""

log() { echo "[$(date '+%F %T')] $*" | tee -a "$SUMMARY"; }

build_inputs() {
  # Main menu: 2 = Component Stress Tester, then 1 = Logical Cores,
  # d = disable all cores, <core> = enable that core, blank = done.
  # Then 8 = disable all tests, test numbers = enable, 2 = memory,
  # 4 = seconds per test, 5 = total time limit, 0 = start.
  INPUTS=(2 1 d "$1" "" 8 "${TEST_NUMS[@]}" 2 "$MEM_BYTES" 4 "$DURATION" 5 "$LIMIT_SECS" 0)
}

if [[ "$DRY_RUN" == "1" ]]; then
  for core in "${CORE_LIST[@]}"; do
    build_inputs "$core"
    echo "core ${core}: $(printf '[%s] ' "${INPUTS[@]}")"
  done
  exit 0
fi

cleanup() {
  log "Interrupted, stopping."
  if [[ -n "$child" ]]; then
    kill -INT "$child" 2>/dev/null
    sleep 3
    kill -TERM "$child" 2>/dev/null
    wait "$child" 2>/dev/null
  fi
  exec 9>&- 2>/dev/null
  [[ -n "$fifo" ]] && rm -f "$fifo"
  exit 130
}
trap cleanup INT TERM

cpu_snap() {
  awk '/^cpu[0-9]+ / { idle=$5+$6; tot=0; for (i=2;i<=NF;i++) tot+=$i; print $1, idle, tot }' /proc/stat
}

# Prints the logical CPUs that were >=70% busy over a 5 second window.
busy_cpus() {
  local a b
  a=$(cpu_snap)
  sleep 5
  b=$(cpu_snap)
  awk -v th=70 '
    NR==FNR { idle0[$1]=$2; tot0[$1]=$3; next }
    { dt=$3-tot0[$1]; di=$2-idle0[$1]
      if (dt>0 && 100*(dt-di)/dt >= th) { id=$1; sub(/^cpu/,"",id); print id } }
  ' <(printf '%s\n' "$a") <(printf '%s\n' "$b") | sort -n | xargs
}

stop_child() {
  kill -INT "$child" 2>/dev/null
  sleep 5
  kill -TERM "$child" 2>/dev/null
  wait "$child" 2>/dev/null
}

# run_core <core> <logfile>  ->  0 = passed, 1 = failed/aborted
run_core() {
  local core=$1 ylog=$2 rc k busy ok attempt passes bad finished

  fifo=$(mktemp -u /tmp/ycc.XXXXXX)
  mkfifo "$fifo"
  build_inputs "$core"

  # Same startup flags as run-params.sh. No [option], so y-cruncher shows its
  # menu and reads our keystrokes from the fifo.
  timeout --signal=INT --kill-after=60 "$BACKSTOP" \
    ../y-cruncher \
    skip-warnings \
    pause:-2 \
    priority:0 \
    PII:1 \
    logfile:"$ylog" \
    <"$fifo" &
  child=$!
  exec 9>"$fifo"

  for k in "${INPUTS[@]}"; do
    printf '%s\n' "$k" >&9 || break
    sleep "$KEY_DELAY"
  done

  # Independent check: exactly the intended logical CPU must be busy.
  ok=0
  sleep 20
  for attempt in 1 2 3 4 5 6; do
    kill -0 "$child" 2>/dev/null || break
    busy=$(busy_cpus)
    if [[ "$busy" == "$core" ]]; then
      ok=1
      break
    fi
    log "Core ${core}: check ${attempt}/6, busy CPUs: '${busy:-none}' (expected only ${core})"
    sleep 5
  done

  if [[ "$ok" -ne 1 ]]; then
    log "Core ${core}: ABORTED. y-cruncher was not running on only CPU ${core}. See ${ylog}"
    stop_child
    exec 9>&-
    rm -f "$fifo"
    child=""
    return 1
  fi
  log "Core ${core}: verified, only CPU ${core} is busy"
  grep -E 'Time Limit:|Memory: ' "$ylog" 2>/dev/null | tail -n 2 | sed 's/^ */    applied: /' | tee -a "$SUMMARY"

  wait "$child"
  rc=$?
  exec 9>&-
  rm -f "$fifo"
  child=""

  passes=$(grep -c 'Running .*: Passed' "$ylog" 2>/dev/null)
  bad=$({
    grep -E 'Running .*: ' "$ylog" | grep -v 'Passed'
    grep -iE 'failed|mismatch' "$ylog"
  } 2>/dev/null | head -n 3)
  finished=$(grep -c 'Test Finished' "$ylog" 2>/dev/null)

  if [[ -n "$bad" ]]; then
    log "Core ${core}: FAILED. y-cruncher reported:"
    log "$bad"
    return 1
  fi
  if [[ "${passes:-0}" -lt 1 || "${finished:-0}" -lt 1 ]]; then
    log "Core ${core}: FAILED or incomplete (passes=${passes:-0}, finished=${finished:-0}, exit code ${rc}). See ${ylog}"
    return 1
  fi
  log "Core ${core}: PASSED (${passes} test runs, exit code ${rc})"
  return 0
}

log "Tests: ${TEST_LOG_NAME} | ${MINUTES} min per core | ${DURATION} s per test | cores: ${CORE_LIST[*]} | loops: ${LOOPS} (0 = forever)"

pass=0
while :; do
  pass=$((pass + 1))
  log "=== Pass ${pass} ==="
  for core in "${CORE_LIST[@]}"; do
    YLOG="../logs/${TEST_LOG_NAME}_core${core}_$(date +%Y%m%d_%H%M).log"
    log "Core ${core}: starting, y-cruncher log: ${YLOG}"
    if ! run_core "$core" "$YLOG"; then
      log "Stopping. Lower the Curve Optimizer offset (less negative) for the physical core containing CPU ${core} and retest."
      exit 1
    fi
  done
  if [[ "$LOOPS" -ne 0 && "$pass" -ge "$LOOPS" ]]; then
    log "Completed ${pass} pass(es). All cores passed."
    break
  fi
done
