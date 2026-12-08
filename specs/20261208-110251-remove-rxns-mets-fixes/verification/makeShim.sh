#!/bin/bash
# usage: makeShim.sh <folder> [base commit]
# Writes into <folder> (outside the repository) the comparison shim of feature
# 20261208-110251-remove-rxns-mets-fixes (plan Design 6, T017):
#   removeRxns_base.m, removeMetabolites_base.m  from the base commit (default ffdc57f96)
#   removeRxns_new.m,  removeMetabolites_new.m   from the working tree
#   removeRxns.m, removeMetabolites.m, compareRemoveCall.m   the shims (compareShim/)
# In each copy, the function name and the call to the other function get the copy's suffix, so
# that a copy never calls back into the shim.
set -eu
OUT=$1; REV=${2:-ffdc57f96}
REPO=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT"
for f in removeRxns removeMetabolites; do
    git -C "$REPO" show "$REV:src/reconstruction/refinement/$f.m" \
        | sed -E 's/\b(removeRxns|removeMetabolites)\(/\1_base(/g' > "$OUT/${f}_base.m"
    sed -E 's/\b(removeRxns|removeMetabolites)\(/\1_new(/g' \
        "$REPO/src/reconstruction/refinement/$f.m" > "$OUT/${f}_new.m"
done
cp "$HERE/compareShim/removeRxns.m" "$HERE/compareShim/removeMetabolites.m" \
   "$HERE/compareShim/compareRemoveCall.m" "$OUT/"
grep -c "_base(" "$OUT/removeRxns_base.m" "$OUT/removeMetabolites_base.m"
grep -c "_new(" "$OUT/removeRxns_new.m" "$OUT/removeMetabolites_new.m"
