#!/usr/bin/env bash
# core-cycle-menu.sh
# Cycles y-cruncher's Component Stress Tester through one physical core at a
# time, using y-cruncher's own "Logical Cores" menu (the command line has no
# option for this). The script types the menu choices into y-cruncher's stdin.
# Place it next to run-params.sh (inside the ycruncher/ folder).
#
# Usage:   ./ycruncher/core-cycle-menu.sh <minutes-per-core> <test-name> [test-name ...]
# Example: ./ycruncher/core-cycle-menu.sh 30 VT3
#          BOTH_THREADS=1 KEEP_YLOGS=0 LOOPS=4 ./ycruncher/core-cycle-menu.sh 30 VT3
#          BOTH_THREADS=1 ./ycruncher/core-cycle-menu.sh 30 VT3
#          CORES="4" BOTH_THREADS=1 ./ycruncher/core-cycle-menu.sh 0 VT3
#          ALL_CORES=1 ./ycruncher/core-cycle-menu.sh 720 VT3
#
# minutes-per-core = 0 sets no time limit: y-cruncher keeps its default "Run
# Forever" and each core runs until you press Ctrl-C or a test fails. With more
# than one core, only the first is ever reached, so use it with a single core or with ALL_CORES=1.
#
# Test names (same as run-params.sh): BKT BBP SFTv4 SNT SVT FFTv4 N63 VT3
#
# Master log: ../logs/core-cycle_<timestamp>-<tests>.log. When the script ends
# (finished, failed or stopped) it logs the total runtime and renames the file
# to add it, e.g. core-cycle_20261205_0616-VT3-5hr55min.log or ...-VT3-55min.log
#
# Env vars:
#   BOTH_THREADS  0 = load one thread per core, SMT sibling idle (default)
#                 1 = load both SMT threads of each core at once
#   ALL_CORES     1 = no cycling: one run on all cores and threads at once, like
#                     run-params.sh. Ignores CORES and BOTH_THREADS. The
#                     minutes argument is then the length of that single run.
#   KEEP_YLOGS    0 = keep only the master log; each y-cruncher log is parsed,
#                     then deleted (its last lines are copied into the master
#                     log if a run fails) (default)
#                 1 = also keep one y-cruncher log per core run in ../logs
#                 A run you stop with Ctrl-C never leaves a y-cruncher log in
#                 either mode; the master log just records the interruption.
#   CORES         logical CPUs to test. Default: one CPU per physical core
#                 (detected with lscpu). With BOTH_THREADS=1 each listed CPU is
#                 expanded to all threads of its core, duplicates are skipped.
#   LOOPS         full passes over all cores, 0 = forever (default: 0)
#   MEM_BYTES     stress-test memory in bytes (default: 18379987200)
#   DURATION      seconds per test (default: 180)
#   KEY_DELAY     seconds between typed menu inputs (default: 0.5)
#   DRY_RUN       1 = only print the keystrokes that would be typed, then exit

set -uo pipefail
cd -- "$(dirname -- "$0")"
trap '' PIPE

usage() {
  awk 'NR>1 && /^#/ { sub(/^# ?/, ""); print; next } NR>1 { exit }' "$0" >&2
  exit 1
}

if [[ $# -lt 2 || ! "$1" =~ ^[0-9]+$ ]]; then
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

BOTH_THREADS=${BOTH_THREADS:-0}
ALL_CORES=${ALL_CORES:-0}
KEEP_YLOGS=${KEEP_YLOGS:-0}
MEM_BYTES=${MEM_BYTES:-18379987200}
DURATION=${DURATION:-180}
KEY_DELAY=${KEY_DELAY:-0.5}
LOOPS=${LOOPS:-0}
DRY_RUN=${DRY_RUN:-0}
LIMIT_SECS=$((MINUTES * 60))
if [[ "$LIMIT_SECS" -eq 0 ]]; then
  BACKSTOP=0 # timeout treats a duration of 0 as "no timeout"
  TIME_DESC="until stopped"
else
  BACKSTOP=$((LIMIT_SECS + DURATION + 180))
  TIME_DESC="${MINUTES} min per core"
  if [[ "$LIMIT_SECS" -lt "$DURATION" ]]; then
    echo "minutes-per-core (${MINUTES} min) is shorter than DURATION (${DURATION} s)." >&2
    exit 1
  fi
fi

# ---- topology: which logical CPUs share a physical core
declare -A CORE_OF
while IFS=, read -r cpu core; do
  CORE_OF["$cpu"]=$core
done < <(lscpu -p=CPU,CORE | grep -v '^#')

siblings_of() {
  local cpu=$1 c out=()
  for c in "${!CORE_OF[@]}"; do
    [[ "${CORE_OF[$c]}" == "${CORE_OF[$cpu]}" ]] && out+=("$c")
  done
  printf '%s\n' "${out[@]}" | sort -n | xargs
}

if [[ -n "${CORES:-}" ]]; then
  read -r -a CORE_LIST <<<"$CORES"
else
  CORE_LIST=()
  declare -A seen_core
  for cpu in $(printf '%s\n' "${!CORE_OF[@]}" | sort -n); do
    c=${CORE_OF[$cpu]}
    if [[ -z "${seen_core[$c]:-}" ]]; then
      seen_core["$c"]=1
      CORE_LIST+=("$cpu")
    fi
  done
fi

# ---- units to test: a single CPU, or all threads of one physical core
UNITS=()
declare -A seen_unit
for cpu in "${CORE_LIST[@]}"; do
  if [[ -z "${CORE_OF[$cpu]:-}" ]]; then
    echo "Unknown logical CPU: $cpu" >&2
    exit 1
  fi
  if [[ "$BOTH_THREADS" == "1" ]]; then
    unit=$(siblings_of "$cpu")
  else
    unit=$cpu
  fi
  if [[ -z "${seen_unit["$unit"]:-}" ]]; then
    seen_unit["$unit"]=1
    UNITS+=("$unit")
  fi
done

# ALL_CORES=1: replace the list with one unit that means every logical CPU.
ALL_CPUS=$(printf '%s\n' "${!CORE_OF[@]}" | sort -n | xargs)
if [[ "$ALL_CORES" == "1" ]]; then
  UNITS=("all")
fi

mkdir -p ../logs
STAMP=$(date +%Y%m%d_%H%M)
SUMMARY="../logs/core-cycle_${STAMP}-${TEST_LOG_NAME}.log"
START_EPOCH=$(date +%s)
child=""
fifo=""
cur_ylog=""
cur_unit=""

log() { echo "[$(date '+%F %T')] $*" | tee -a "$SUMMARY"; }

build_inputs() {
  # Main menu: 2 = Component Stress Tester, then 1 = Logical Cores,
  # d = disable all cores, one line per CPU to enable, blank = done.
  # Then 8 = disable all tests, test numbers = enable, 2 = memory,
  # 4 = seconds per test, 5 = total time limit, 0 = start.
  local c
  if [[ "$1" == "all" ]]; then
    INPUTS=(2 1 a) # a = enable all logical cores
  else
    INPUTS=(2 1 d)
    for c in $1; do INPUTS+=("$c"); done
  fi
  INPUTS+=("" 8 "${TEST_NUMS[@]}" 2 "$MEM_BYTES" 4 "$DURATION")
  # Option 5 is skipped when there is no limit, leaving y-cruncher's default "Run Forever".
  if [[ "$LIMIT_SECS" -gt 0 ]]; then INPUTS+=(5 "$LIMIT_SECS"); fi
  INPUTS+=(0)
}

if [[ "$DRY_RUN" == "1" ]]; then
  for unit in "${UNITS[@]}"; do
    build_inputs "$unit"
    echo "CPUs ${unit}: $(printf '[%s] ' "${INPUTS[@]}")"
  done
  exit 0
fi

fmt_runtime() {
  local mins=$((($1 + 30) / 60))
  if ((mins < 60)); then
    echo "${mins}min"
  else
    echo "$((mins / 60))hr$((mins % 60))min"
  fi
}

# Runs on every exit: logs the total runtime, then renames the master log to
# include it. Nothing may write to the old path after the rename.
finalize() {
  local rc=$? elapsed rt dest
  trap - EXIT INT TERM
  elapsed=$(($(date +%s) - START_EPOCH))
  rt=$(fmt_runtime "$elapsed")
  log "Total runtime: ${rt} (${elapsed} s)"
  dest="../logs/core-cycle_${STAMP}-${TEST_LOG_NAME}-${rt}.log"
  if mv -n "$SUMMARY" "$dest" 2>/dev/null && [[ ! -e "$SUMMARY" ]]; then
    SUMMARY=$dest
  fi
  echo "Master log: ${SUMMARY}"
  exit "$rc"
}
trap finalize EXIT

cleanup() {
  local passes bad
  log "Interrupted, stopping."
  if [[ -n "$child" ]]; then
    kill -INT "$child" 2>/dev/null
    sleep 3
    kill -TERM "$child" 2>/dev/null
    wait "$child" 2>/dev/null
  fi
  exec 9>&- 2>/dev/null
  [[ -n "$fifo" ]] && rm -f "$fifo"

  # Report how far the interrupted run got, then discard its y-cruncher log.
  if [[ -n "$cur_ylog" && -f "$cur_ylog" ]]; then
    passes=$(grep -c 'Running .*: Passed' "$cur_ylog" 2>/dev/null)
    bad=$({
      grep -E 'Running .*: ' "$cur_ylog" | grep -v 'Passed'
      grep -iE 'failed|mismatch' "$cur_ylog"
    } 2>/dev/null | head -n 3)
    if [[ -n "$bad" ]]; then
      log "CPUs ${cur_unit}: stopped manually, but y-cruncher had reported:"
      log "$bad"
    else
      log "CPUs ${cur_unit}: stopped manually after ${passes:-0} passed test runs, no errors reported"
    fi
    rm -f "$cur_ylog"
    log "y-cruncher log not saved (manual stop)"
  fi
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

# Handles the y-cruncher log after a run: keep it, or delete it.
# With KEEP_YLOGS=0, a failed run's last lines are copied to the master log.
finish_ylog() {
  local status=$1 ylog=$2
  if [[ "$KEEP_YLOGS" == "0" ]]; then
    if [[ "$status" -ne 0 && -f "$ylog" ]]; then
      log "Last lines of the y-cruncher output:"
      tail -n 20 "$ylog" | tr -d '\r' | sed 's/^/    /' | tee -a "$SUMMARY"
    fi
    rm -f "$ylog"
  fi
  cur_ylog=""
}

# run_core <unit: space-separated CPUs> <ylog path>  ->  0 = passed, 1 = failed/aborted
run_core() {
  local unit=$1 ylog=$2 rc k busy ok attempt passes bad finished result expected hint=""
  cur_ylog=$ylog
  cur_unit=$unit
  expected=$unit
  [[ "$unit" == "all" ]] && expected=$ALL_CPUS
  [[ "$KEEP_YLOGS" == "1" ]] && hint=" See ${ylog}"

  fifo=$(mktemp -u /tmp/ycc.XXXXXX)
  mkfifo "$fifo"
  build_inputs "$unit"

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

  # Independent check: exactly the intended logical CPU(s) must be busy.
  ok=0
  sleep 20
  for attempt in 1 2 3 4 5 6; do
    kill -0 "$child" 2>/dev/null || break
    busy=$(busy_cpus)
    if [[ "$busy" == "$expected" ]]; then
      ok=1
      break
    fi
    log "CPUs ${unit}: check ${attempt}/6, busy CPUs: '${busy:-none}' (expected '${expected}')"
    sleep 5
  done

  if [[ "$ok" -ne 1 ]]; then
    log "CPUs ${unit}: ABORTED. y-cruncher was not busy on exactly CPU(s) ${expected}.${hint}"
    stop_child
    exec 9>&-
    rm -f "$fifo"
    child=""
    finish_ylog 1 "$ylog"
    return 1
  fi
  log "CPUs ${unit}: verified, busy CPUs: ${busy}"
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

  result=0
  if [[ -n "$bad" ]]; then
    log "CPUs ${unit}: FAILED. y-cruncher reported:"
    log "$bad"
    result=1
  elif [[ "${passes:-0}" -lt 1 || "${finished:-0}" -lt 1 ]]; then
    log "CPUs ${unit}: FAILED or incomplete (passes=${passes:-0}, finished=${finished:-0}, exit code ${rc}).${hint}"
    result=1
  else
    log "CPUs ${unit}: PASSED (${passes} test runs, exit code ${rc})"
  fi
  finish_ylog "$result" "$ylog"
  return "$result"
}

MODE="one thread per core"
[[ "$BOTH_THREADS" == "1" ]] && MODE="both SMT threads per core"
[[ "$ALL_CORES" == "1" ]] && MODE="all cores and threads at once (no cycling)"
YLOG_MODE="per-run y-cruncher logs kept"
[[ "$KEEP_YLOGS" == "0" ]] && YLOG_MODE="master log only"
log "Tests: ${TEST_LOG_NAME} | ${TIME_DESC} | ${DURATION} s per test | ${MODE} | ${YLOG_MODE}"
log "Units to test (logical CPUs): $(printf '[%s] ' "${UNITS[@]}") | loops: ${LOOPS} (0 = forever)"

pass=0
while :; do
  pass=$((pass + 1))
  log "=== Pass ${pass} ==="
  for unit in "${UNITS[@]}"; do
    if [[ "$KEEP_YLOGS" == "0" ]]; then
      YLOG=$(mktemp -u /tmp/ycc_ylog.XXXXXX)
    else
      YLOG="../logs/${TEST_LOG_NAME}_cpu${unit// /+}_$(date +%Y%m%d_%H%M).log"
    fi
    log "CPUs ${unit}: starting"
    if ! run_core "$unit" "$YLOG"; then
      if [[ "$unit" == "all" ]]; then
        log "Stopping. An all-core run can't tell which core failed; run the per-core mode (without ALL_CORES) to find it."
      else
        log "Stopping. Lower the Curve Optimizer offset (less negative) for the physical core containing CPU(s) ${unit} and retest."
      fi
      exit 1
    fi
  done
  if [[ "$LOOPS" -ne 0 && "$pass" -ge "$LOOPS" ]]; then
    log "Completed ${pass} pass(es). All cores passed."
    break
  fi
done
