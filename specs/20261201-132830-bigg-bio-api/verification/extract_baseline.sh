#!/bin/bash
# usage: extract_baseline.sh <folder>
# Writes develop's (6de698345) listBiGGModels.m and loadBiGGModel.m into <folder>, to put first on
# the MATLAB path when the updated tests are run against develop's code (T001). The folder must
# be outside the repository, so that it is never on the path otherwise.
set -eu
REPO=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
mkdir -p "$1"
for f in listBiGGModels loadBiGGModel; do
    git -C "$REPO" show 6de698345:src/base/io/BiGG/$f.m > "$1/$f.m"
done
