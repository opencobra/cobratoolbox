#!/bin/bash
# usage: run_compare_suite.sh <list file> <records.jsonl> <calls.jsonl> <session log> <shim folder> [memory cap]
# Runs runCompareSuite.m on a list of tests in memory-capped MATLAB sessions, restarting a session
# that is killed (time-out of one test or memory) until every test has an end record
# (feature 20261208-110251-remove-rxns-mets-fixes, plan Design 7, T019; the design of
# run_suite.sh of feature 20261130-122828-duplicate-rxn-ids).
set -u
REPO=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
TOOLS="$REPO/specs/20261208-110251-remove-rxns-mets-fixes/verification"
LIST=$(realpath "$1"); OUT=$(realpath -m "$2"); CALLS=$(realpath -m "$3"); LOG=$(realpath -m "$4")
SHIM=$(realpath "$5"); MEM=${6:-5G}
N=$(grep -c . "$LIST")
touch "$OUT" "$CALLS"
cd "$REPO"
for attempt in $(seq 1 200); do
    DONE=$(grep -c '"event":"end"' "$OUT")
    [ "$DONE" -ge "$N" ] && break
    echo "== session $attempt: $DONE/$N done" >> "$LOG"
    SESSION_TMP=$(mktemp -d)
    TMPDIR="$SESSION_TMP" "${MATLAB_SAFE:?set MATLAB_SAFE to a memory-capping MATLAB launcher that accepts --mem, --timeout, --idle-file and --idle-timeout}" --mem "$MEM" --timeout 43200 \
        --idle-file "$OUT" --idle-timeout 2400 -batch \
        "initCobraToolbox(false); addpath('$TOOLS'); runCompareSuite('$LIST', '$OUT', '$CALLS', '$SHIM')" >> "$LOG" 2>&1
    rm -rf "$SESSION_TMP"
done
echo "== finished: $(grep -c '"event":"end"' "$OUT")/$N" >> "$LOG"
