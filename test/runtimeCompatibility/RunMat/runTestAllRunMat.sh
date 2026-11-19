#!/bin/bash
# Run The COBRA Toolbox test suite (test/testAll.m) under RunMat, without MATLAB, and write one result per test.
#
# Usage: runTestAllRunMat.sh [--out DIR] [--time-limit SECONDS] [--tests REGEXP] [--no-solvers] [--jobs N]
#
#   --out DIR            output folder (default: <repo>/results/runmat-testAll/<UTC timestamp>)
#   --time-limit S       per-test limit in seconds (default 1800)
#   --tests REGEXP       only tests whose path under test/ matches REGEXP (passed to testAll as COBRA_TESTS)
#   --no-solvers         do not select the optSolver solvers (COBRA_RUNMAT_NO_SOLVERS=1)
#   --jobs N             run the tests in N RunMat processes at once (default 1)
#
# Configuration: ${COBRA_RUNMAT_ENV:-$HOME/.config/cobratoolbox/runmat.env}, a shell file made from
# runmat.env.template in this folder. Licence files are referred to by path only and never read.
#
# With --jobs N (N > 1) the test list is made once and split into N shards by test folder, balanced by test count,
# so that tests sharing a folder (and any files they write there) never run at the same time. Each shard is a
# normal run of this script in OUT/shard-K (with --list-file, an internal option that supplies the shard's list),
# and the shards' results are merged into OUT.
#
# Each RunMat process ("segment") runs runmatStartup.m and then test/testAll.m with the opt-in result-file hooks
# (COBRA_RUNMAT_RESULTS; see test/runTestSuite.m). The driver watches the file naming the running test. When a test
# exceeds the time limit, or the process ends during a test, that test is recorded as "not runnable" and a new
# segment runs the remaining tests. When a segment ends before any test starts (a start-up failure), every
# remaining test is recorded as "not runnable" with the start-up error.
#
# Output (contract: specs/20261115-173718-runmat-testall-optsolver/contracts/harness-interface.md):
#   run.json       provenance: commit, RunMat binary and version, configuration path, solvers, limits, times
#   results.tsv    test, status (passed | failed | skipped | not runnable), seconds, reason; a test is named by its
#                  path under test/ without the extension (some file names occur in more than one folder)
#   failures.tsv   test, class (unclassified until classified), call, observed, request
#   console/       the console output of each segment
#
# Exit status: 0 when every selected test has a result line; 1 when the run could not start; 2 on a usage error.
# Test failures do not change the exit status.
set -u

usage() {
    sed -n '4,9p' "$0" | sed 's/^# \{0,1\}//' >&2
    exit 2
}

HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../.." && pwd)
OUT=""
LIMIT=1800
TESTS=""
NO_SOLVERS=0
JOBS=1
LIST_FILE=""
while [ $# -gt 0 ]; do
    case "$1" in
        --out) [ $# -ge 2 ] || usage; OUT=$2; shift 2 ;;
        --time-limit) [ $# -ge 2 ] || usage; LIMIT=$2; shift 2 ;;
        --tests) [ $# -ge 2 ] || usage; TESTS=$2; shift 2 ;;
        --no-solvers) NO_SOLVERS=1; shift ;;
        --jobs) [ $# -ge 2 ] || usage; JOBS=$2; shift 2 ;;
        --list-file) [ $# -ge 2 ] || usage; LIST_FILE=$2; shift 2 ;;
        -h|--help) usage ;;
        *) echo "unknown argument: $1" >&2; usage ;;
    esac
done
case "$LIMIT" in ''|*[!0-9]*) echo "--time-limit must be a whole number of seconds" >&2; exit 2 ;; esac
case "$JOBS" in ''|*[!0-9]*|0) echo "--jobs must be a positive whole number" >&2; exit 2 ;; esac
if [ -n "$LIST_FILE" ] && [ ! -f "$LIST_FILE" ]; then
    echo "--list-file not found: $LIST_FILE" >&2
    exit 2
fi

# --- configuration -------------------------------------------------------------------------------------------
CONFIG=${COBRA_RUNMAT_ENV:-$HOME/.config/cobratoolbox/runmat.env}
if [ ! -f "$CONFIG" ]; then
    echo "configuration file not found: $CONFIG (copy $HERE/runmat.env.template there and fill it in)" >&2
    exit 1
fi
set -a
# shellcheck source=/dev/null
. "$CONFIG"
set +a

if [ -z "${RUNMAT_BIN:-}" ] || [ ! -x "$RUNMAT_BIN" ]; then
    echo "RUNMAT_BIN is not an executable file: '${RUNMAT_BIN:-}' (set in $CONFIG)" >&2
    exit 1
fi
RUNMAT_REAL=$(realpath "$RUNMAT_BIN")
case "$(basename "$RUNMAT_REAL")" in
    *[Mm][Aa][Tt][Ll][Aa][Bb]*) echo "RUNMAT_BIN points at MATLAB ($RUNMAT_REAL); refusing to run" >&2; exit 1 ;;
esac
RUNMAT_VERSION=$("$RUNMAT_BIN" --version 2>/dev/null | grep -v WARN | head -1)
case "$RUNMAT_VERSION" in
    runmat*) ;;
    *) echo "RUNMAT_BIN does not identify itself as RunMat ('$RUNMAT_VERSION'); refusing to run" >&2; exit 1 ;;
esac
RUNMAT_COMMIT=""
if git -C "$(dirname "$RUNMAT_REAL")" rev-parse --git-dir > /dev/null 2>&1; then
    RUNMAT_COMMIT=$(git -C "$(dirname "$RUNMAT_REAL")" rev-parse HEAD)
fi

NOTES=""
note() {
    NOTES="${NOTES}${NOTES:+; }$1"
    echo "note: $1" >&2
}
for var in GUROBI_HOME MOSEK_BINDIR OPTSOLVER_LIB_DIR COBRA_MODELS_DIR; do
    value=${!var:-}
    if [ -z "$value" ]; then
        note "$var not set"
    elif [ ! -d "$value" ]; then
        note "$var=$value is not a folder"
    fi
done
for var in GRB_LICENSE_FILE MOSEKLM_LICENSE_FILE; do
    value=${!var:-}
    if [ -z "$value" ]; then
        note "$var not set"
    elif [ ! -f "$value" ]; then
        note "$var=$value does not exist"
    fi
done

LIBS=""
for dir in "${OPTSOLVER_LIB_DIR:-}" "${GUROBI_HOME:+$GUROBI_HOME/lib}" "${MOSEK_BINDIR:-}"; do
    [ -n "$dir" ] && [ -d "$dir" ] && LIBS="${LIBS}${LIBS:+:}$dir"
done
export LD_LIBRARY_PATH="${LIBS}${LD_LIBRARY_PATH:+${LIBS:+:}$LD_LIBRARY_PATH}"

# --- output folder and segment script ------------------------------------------------------------------------
[ -n "$OUT" ] || OUT="$ROOT/results/runmat-testAll/$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$OUT/console" "$OUT/segment" || exit 1
OUT=$(cd "$OUT" && pwd)
RAW="$OUT/raw.tsv"
NOTRUN="$OUT/notrunnable.tsv"
LIST="$OUT/tests.txt"
rm -f "$RAW" "$RAW.current" "$RAW.list" "$NOTRUN" "$LIST"
touch "$RAW" "$NOTRUN"

# RunMat compiles every .m file in the folder of the script it runs, so the segment script has a folder of its own.
# testAll is started with run(), as runScriptFile starts each test, rather than by name.
# The segment script only calls harnessMain, so that testAll (started with run) executes in a function workspace,
# as runTestSuite's tests do, rather than as the top-level program.
cat > "$OUT/segment/harnessSegment.m" <<EOF
harnessMain();
EOF
cat > "$OUT/segment/harnessMain.m" <<EOF
function harnessMain()
% Generated by runTestAllRunMat.sh: sets up RunMat and runs testAll in this function's workspace.
    addpath('$HERE');
    runmatStartup();
    cd('$ROOT/test');
    run('$ROOT/test/testAll.m');
end
EOF

unset COBRA_CI
export COBRA_RUNMAT=1
export COBRA_RUNMAT_RESULTS="$RAW"
if [ "$NO_SOLVERS" = 1 ]; then
    export COBRA_RUNMAT_NO_SOLVERS=1
else
    unset COBRA_RUNMAT_NO_SOLVERS
fi

STARTED=$(date -u +%Y-%m-%dT%H:%M:%SZ)
SEGMENT=0

# run_segment LOGNAME: run one RunMat segment with the current environment, enforcing the per-test time limit.
# Sets TIMED_OUT to the test that exceeded the limit (empty otherwise).
run_segment() {
    local log="$OUT/console/$1.log" current="" previous="" since
    TIMED_OUT=""
    rm -f "$RAW.current"
    (cd "$OUT/segment" && printf 'y\n' | exec "$RUNMAT_BIN" run --color never harnessSegment.m) > "$log" 2>&1 &
    local pid=$!
    since=$(date +%s)
    while kill -0 "$pid" 2> /dev/null; do
        sleep 2
        current=$(cat "$RAW.current" 2> /dev/null)
        if [ "$current" != "$previous" ]; then
            previous=$current
            since=$(date +%s)
        fi
        if [ -n "$current" ] && [ $(( $(date +%s) - since )) -gt "$LIMIT" ]; then
            TIMED_OUT=$current
            pkill -TERM -P "$pid" 2> /dev/null
            kill -TERM "$pid" 2> /dev/null
            sleep 5
            pkill -KILL -P "$pid" 2> /dev/null
            kill -KILL "$pid" 2> /dev/null
            break
        fi
    done
    wait "$pid" 2> /dev/null
}

# last_error LOG: the RunMat error message and identifier at the end of a console log, on one line.
last_error() {
    grep -v 'WARN' "$1" | awk '
        /^error: / { msg = substr($0, 8); id = ""; next }
        /^id: / && msg != "" { id = substr($0, 5) }
        END { if (msg != "") { if (id != "") printf "%s: %s", id, msg; else printf "%s", msg } }' \
        | tr '\t\r\n' '   ' | cut -c1-400
}

# --- test list -----------------------------------------------------------------------------------------------
LIST_SOURCE="testAll"
if [ -n "$LIST_FILE" ]; then
    # a shard of a parallel run: the parent made the list
    LIST_SOURCE="parent"
    cp "$LIST_FILE" "$RAW.list"
else
    SEGMENT=$((SEGMENT + 1))
    COBRA_RUNMAT_LIST_ONLY=1 COBRA_TESTS="$TESTS" run_segment "segment-$SEGMENT-list"
fi
if [ -s "$RAW.list" ]; then
    cp "$RAW.list" "$LIST"
else
    LIST_SOURCE="glob"
    reason=$(last_error "$OUT/console/segment-$SEGMENT-list.log")
    note "testAll could not list the tests under RunMat (${reason:-no error message}); listed with the same pattern instead"
    (cd "$ROOT/test" && find verifiedTests -name 'test*.m' -type f | LC_ALL=C sort) \
        | { if [ -n "$TESTS" ]; then grep -E -- "$TESTS"; else cat; fi; } \
        | sed -E 's#\.m$##' > "$LIST"
fi
rm -f "$RAW.list"
: > "$RAW"
TOTAL=$(wc -l < "$LIST")
echo "tests selected: $TOTAL (list from $LIST_SOURCE)" >&2

# --- parallel shards (--jobs N) -------------------------------------------------------------------------------
RESTARTS=0
FIRST_RUN_SEGMENT=""
SHARDS=0
if [ "$JOBS" -gt 1 ] && [ "$TOTAL" -gt 0 ]; then
    # Assign whole folders to NSHARD = 4 x JOBS shards (fewer if there are fewer folders), largest folder first, each
    # to the shard with the fewest tests so far. The shards run from a pool of JOBS RunMat processes, so a shard of slow
    # tests does not hold up the others: a process that finishes its shard takes the next one.
    NSHARD=$(awk -F/ '{ dir = $0; sub("/[^/]*$", "", dir); n[dir] = 1 } END { print length(n) }' "$LIST")
    [ "$NSHARD" -gt $((4 * JOBS)) ] && NSHARD=$((4 * JOBS))
    awk -F/ '{ dir = $0; sub("/[^/]*$", "", dir); n[dir]++ } END { for (d in n) printf "%d\t%s\n", n[d], d }' "$LIST" \
        | LC_ALL=C sort -t$'\t' -k1,1nr -k2,2 \
        | awk -F'\t' -v jobs="$NSHARD" '{ best = 1; for (k = 2; k <= jobs; k++) if (load[k] < load[best]) best = k;
                                       load[best] += $1; printf "%d\t%s\n", best, $2 }' > "$OUT/shard-folders.tsv"
    for ((k = 1; k <= NSHARD; k++)); do
        awk -F'\t' -v k="$k" 'NR == FNR { if ($1 == k) mine[$2] = 1; next }
                               { dir = $0; sub("/[^/]*$", "", dir); if (dir in mine) print }' \
            "$OUT/shard-folders.tsv" "$LIST" > "$OUT/shard-$k.list"
        [ -s "$OUT/shard-$k.list" ] || { rm -f "$OUT/shard-$k.list"; continue; }
        SHARDS=$((SHARDS + 1))
        args=(--out "$OUT/shard-$k" --time-limit "$LIMIT" --list-file "$OUT/shard-$k.list")
        [ "$NO_SOLVERS" = 1 ] && args+=(--no-solvers)
        while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do
            wait -n
        done
        "$0" "${args[@]}" > "$OUT/console/shard-$k.log" 2>&1 &
    done
    echo "ran $SHARDS shards, $JOBS at a time" >&2
    wait
    for ((k = 1; k <= NSHARD; k++)); do
        [ -d "$OUT/shard-$k" ] || continue
        cat "$OUT/shard-$k/raw.tsv" >> "$RAW" 2> /dev/null
        cat "$OUT/shard-$k/notrunnable.tsv" >> "$NOTRUN" 2> /dev/null
        if [ -f "$OUT/shard-$k/run.json" ]; then
            shardSegments=$(sed -n 's/.*"segments": \([0-9]*\).*/\1/p' "$OUT/shard-$k/run.json")
            shardRestarts=$(sed -n 's/.*"restarts": \([0-9]*\).*/\1/p' "$OUT/shard-$k/run.json")
            SEGMENT=$((SEGMENT + ${shardSegments:-0}))
            RESTARTS=$((RESTARTS + ${shardRestarts:-0}))
            [ -n "$FIRST_RUN_SEGMENT" ] || FIRST_RUN_SEGMENT="shard-$k"
        fi
        # tests a shard did not report (for example if it could not start) are recorded as not runnable
        cut -f1 "$OUT/shard-$k/raw.tsv" "$OUT/shard-$k/notrunnable.tsv" 2> /dev/null | sort -u > "$OUT/done.txt"
        grep -vxF -f "$OUT/done.txt" "$OUT/shard-$k.list" | while read -r test; do
            printf '%s\tnot runnable\t\tparallel shard %s produced no result for this test (see console/shard-%s.log)\n' \
                "$test" "$k" "$k"
        done >> "$NOTRUN"
    done
    rm -f "$OUT/done.txt"
fi

# --- segments ------------------------------------------------------------------------------------------------
while [ "$SHARDS" -eq 0 ]; do
    cut -f1 "$RAW" "$NOTRUN" | sort -u > "$OUT/done.txt"
    grep -vxF -f "$OUT/done.txt" "$LIST" > "$OUT/remaining.txt"
    [ -s "$OUT/remaining.txt" ] || break
    regexp="^($(paste -sd'|' "$OUT/remaining.txt"))\\.m\$"
    before=$(wc -l < "$RAW")
    SEGMENT=$((SEGMENT + 1))
    [ -n "$FIRST_RUN_SEGMENT" ] || FIRST_RUN_SEGMENT=$SEGMENT
    [ "$SEGMENT" -gt "$FIRST_RUN_SEGMENT" ] && RESTARTS=$((RESTARTS + 1))
    COBRA_TESTS="$regexp" run_segment "segment-$SEGMENT"
    log="$OUT/console/segment-$SEGMENT.log"
    after=$(wc -l < "$RAW")
    current=$(cat "$RAW.current" 2> /dev/null)
    if [ -n "$TIMED_OUT" ]; then
        printf '%s\tnot runnable\t%s\ttime limit of %s s exceeded\n' "$TIMED_OUT" "$LIMIT" "$LIMIT" >> "$NOTRUN"
    elif [ -n "$current" ] && ! cut -f1 "$RAW" | grep -qxF "$current"; then
        reason=$(last_error "$log")
        printf '%s\tnot runnable\t\tRunMat process ended during the test: %s\n' "$current" "${reason:-no error message}" >> "$NOTRUN"
    elif [ "$after" -eq "$before" ]; then
        # nothing ran: the start-up or testAll itself failed before the first test
        reason=$(last_error "$log")
        cut -f1 "$RAW" "$NOTRUN" > "$OUT/done.txt"
        grep -vxF -f "$OUT/done.txt" "$OUT/remaining.txt" > "$OUT/startup-victims.txt"
        while read -r test; do
            printf '%s\tnot runnable\t\tstart-up failed before any test ran: %s\n' "$test" "${reason:-no error message}"
        done < "$OUT/startup-victims.txt" >> "$NOTRUN"
        rm -f "$OUT/startup-victims.txt"
        break
    fi
done
rm -f "$OUT/done.txt" "$OUT/remaining.txt"
FINISHED=$(date -u +%Y-%m-%dT%H:%M:%SZ)

# --- results -------------------------------------------------------------------------------------------------
{
    printf 'test\tstatus\tseconds\treason\n'
    awk -F'\t' 'NR == FNR { line[$1] = $0; next } ($1 in line) { print line[$1] }' "$RAW" "$LIST"
    awk -F'\t' 'NR == FNR { line[$1] = $0; next } ($1 in line) { print line[$1] }' "$NOTRUN" "$LIST"
} > "$OUT/results.tsv.tmp"
# keep the test-list order
{
    head -1 "$OUT/results.tsv.tmp"
    awk -F'\t' 'NR == FNR { if (FNR > 1) line[$1] = $0; next } ($1 in line) { print line[$1] }' \
        "$OUT/results.tsv.tmp" "$LIST"
} > "$OUT/results.tsv"
rm -f "$OUT/results.tsv.tmp"
{
    printf 'test\tclass\tcall\tobserved\trequest\n'
    awk -F'\t' 'FNR > 1 && $2 != "passed" { printf "%s\tunclassified\t\t%s\t\n", $1, $4 }' "$OUT/results.tsv"
} > "$OUT/failures.tsv"

RESULT_LINES=$(( $(wc -l < "$OUT/results.tsv") - 1 ))

# --- provenance ----------------------------------------------------------------------------------------------
json() {
    printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr -d '\n'
}
solver_of() {
    local log="$OUT/console/segment-${FIRST_RUN_SEGMENT:-1}.log"
    case "${FIRST_RUN_SEGMENT:-}" in
        shard-*)
            for candidate in "$OUT/$FIRST_RUN_SEGMENT"/console/segment-*.log; do
                case "$candidate" in *-list.log) continue ;; esac
                log=$candidate
                break
            done
            ;;
    esac
    [ -f "$log" ] || { printf ''; return; }
    grep -E "^ > runmatStartup: $1 solver" "$log" | head -1 | awk '{print $NF}'
}
COMMIT=$(git -C "$ROOT" rev-parse HEAD)
DIRTY=false
[ -n "$(git -C "$ROOT" status --porcelain --untracked-files=no)" ] && DIRTY=true
cat > "$OUT/run.json" <<EOF
{
  "commit": "$COMMIT",
  "dirty": $DIRTY,
  "runmatBin": "$(json "$RUNMAT_REAL")",
  "runmatVersion": "$(json "$RUNMAT_VERSION")",
  "runmatCommit": "$RUNMAT_COMMIT",
  "configPath": "$(json "$CONFIG")",
  "solvers": {"LP": "$(json "$(solver_of LP)")", "QP": "$(json "$(solver_of QP)")", "CLP": "$(json "$(solver_of CLP)")", "MILP": "$(json "$(solver_of MILP)")"},
  "noSolvers": $([ "$NO_SOLVERS" = 1 ] && echo true || echo false),
  "testFilter": "$(json "$TESTS")",
  "listSource": "$LIST_SOURCE",
  "testsSelected": $TOTAL,
  "resultLines": $RESULT_LINES,
  "timeLimit": $LIMIT,
  "started": "$STARTED",
  "finished": "$FINISHED",
  "jobs": $JOBS,
  "shards": $SHARDS,
  "segments": $SEGMENT,
  "restarts": $RESTARTS,
  "notes": "$(json "$NOTES")"
}
EOF

awk -F'\t' 'FNR > 1 { n[$2]++ } END { for (s in n) printf "%s: %d\n", s, n[s] }' "$OUT/results.tsv" | sort >&2
echo "results: $OUT/results.tsv" >&2
if [ "$RESULT_LINES" -ne "$TOTAL" ]; then
    echo "result lines ($RESULT_LINES) differ from tests selected ($TOTAL)" >&2
    exit 1
fi
exit 0
