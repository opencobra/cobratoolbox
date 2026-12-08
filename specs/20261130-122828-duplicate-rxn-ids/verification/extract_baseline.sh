#!/bin/bash
# usage: extract_baseline.sh <output folder> [commit]
# Writes the develop versions of the five functions this feature changes into <output folder>.
# Placed first on the MATLAB path, they shadow the changed versions, so develop's behaviour can be
# run without a checkout (feature 20261130-122828-duplicate-rxn-ids, plan Design 7 and 9).
set -eu
OUT=$1; REV=${2:-fdea52d7b}
REPO=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
mkdir -p "$OUT"
for f in src/analysis/exploration/findRxnIDs.m src/analysis/FBA/changeRxnBounds.m \
         src/reconstruction/refinement/removeRxns.m src/reconstruction/refinement/addMultipleReactions.m \
         src/reconstruction/modelGeneration/modelVerification/verifyModel.m; do
    git -C "$REPO" show "$REV:$f" > "$OUT/$(basename "$f")"
done
ls "$OUT"
