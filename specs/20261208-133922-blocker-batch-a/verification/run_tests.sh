#!/bin/bash
# usage: run_tests.sh <list file of test paths> <log> [baseline folder] [memory cap]
# Runs runFeatureTests.m on the listed tests in one memory-capped MATLAB session; with a baseline
# folder, the base commit's versions of the functions in it are first on the path
# (feature 20261208-133922-blocker-batch-a).
set -u
REPO=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
TOOLS="$REPO/specs/20261208-133922-blocker-batch-a/verification"
LIST=$(realpath "$1"); LOG=$(realpath -m "$2"); BASE=${3:-}; MEM=${4:-6G}
TESTS=$(awk 'NF{printf "%s'"'"'%s'"'"'", (n++?",":""), $0}' "$LIST")
cd "$REPO"
SESSION_TMP=$(mktemp -d)
TMPDIR="$SESSION_TMP" "${MATLAB_SAFE:?set MATLAB_SAFE}" --mem "$MEM" --timeout 7200 -batch \
    "initCobraToolbox(false); addpath('$TOOLS'); runFeatureTests({$TESTS}, '$BASE')" > "$LOG" 2>&1
rm -rf "$SESSION_TMP"
grep '^RESULT' "$LOG"
