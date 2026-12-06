#!/bin/bash
# usage: extract_baseline.sh <folder>
# Writes the base branch's (2b5ee4f69, duplicate reaction IDs) addMultipleReactions.m into <folder>,
# to put first on the MATLAB path when the tests are run against the code before this fix (T001).
# The folder must be outside the repository, so that it is never on the path otherwise.
set -eu
REPO=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
mkdir -p "$1"
git -C "$REPO" show 2b5ee4f69:src/reconstruction/refinement/addMultipleReactions.m > "$1/addMultipleReactions.m"
