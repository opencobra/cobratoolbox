#!/bin/bash
# usage: extract_baseline.sh <folder> [commit]
# Writes the base commit's (default ffdc57f96, tip of 20261206-225119-add-rxns-rules-input)
# removeRxns.m, removeMetabolites.m and the 7 src callers whose ctrsRemoveMethod this feature
# switches, into <folder>. Put first on the MATLAB path, they run the code before this fix
# (feature 20261208-110251-remove-rxns-mets-fixes, T001). The folder must be outside the
# repository, so that it is never on the path otherwise.
set -eu
REV=${2:-ffdc57f96}
REPO=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
mkdir -p "$1"
for f in src/reconstruction/refinement/removeRxns.m \
         src/reconstruction/refinement/removeMetabolites.m \
         src/reconstruction/modelGeneration/fluxConsistency/findFluxConsistentSubset.m \
         src/reconstruction/modelGeneration/fluxConsistency/findSignedCyclicFluxConsistentSubset.m \
         src/reconstruction/modelGeneration/stoichConsistency/findStoichConsistentSubset.m \
         src/analysis/thermo/findThermoConsistentFluxSubset/findThermoConsistentFluxSubset.m \
         src/dataIntegration/XomicsToModel/thermoKernel/thermoKernel.m \
         src/dataIntegration/transcriptomics/createTissueSpecificModel.m; do
    git -C "$REPO" show "$REV:$f" > "$1/$(basename "$f")"
done
