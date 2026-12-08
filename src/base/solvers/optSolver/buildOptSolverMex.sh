#!/bin/bash
# Build the optsolver_solve MEX gateway for RunMat.
#
# Usage: buildOptSolverMex.sh
#
# Compiles optsolver_solve.c (in this folder) with `runmat mex` against optSolver's C interface (optSolver feature
# 005-c-abi) and writes the module to $OPTSOLVER_MEX_DIR, outside the repository. Only the RunMat start-up
# (test/runtimeCompatibility/RunMat/runmatStartup.m) puts that folder on the path, so MATLAB never sees the module
# and keeps its vendor interfaces to Gurobi and MOSEK.
#
# Configuration: ${COBRA_RUNMAT_ENV:-$HOME/.config/cobratoolbox/runmat.env} (template:
# test/runtimeCompatibility/RunMat/runmat.env.template):
#   RUNMAT_BIN               RunMat executable
#   OPTSOLVER_INCLUDE_DIR    folder holding optSolver's C header
#   OPTSOLVER_LIB_DIR        folder holding optSolver's C library
#   OPTSOLVER_LIB            library name for -l (default: optsolver)
#   OPTSOLVER_MEX_DIR        output folder (default: $HOME/.cache/cobratoolbox/optSolver)
#
# Contract: specs/20261115-173718-runmat-testall-optsolver/contracts/optsolver-mex.md
# Exit status: 0 on success; 1 on a missing configuration value or a failed build.
set -u

HERE=$(cd "$(dirname "$0")" && pwd)
CONFIG=${COBRA_RUNMAT_ENV:-$HOME/.config/cobratoolbox/runmat.env}
if [ ! -f "$CONFIG" ]; then
    echo "configuration file not found: $CONFIG" >&2
    exit 1
fi
set -a
# shellcheck source=/dev/null
. "$CONFIG"
set +a

missing=0
for var in RUNMAT_BIN OPTSOLVER_INCLUDE_DIR OPTSOLVER_LIB_DIR; do
    if [ -z "${!var:-}" ]; then
        echo "$var is not set in $CONFIG" >&2
        missing=1
    fi
done
[ "$missing" = 0 ] || exit 1
if [ ! -x "$RUNMAT_BIN" ]; then
    echo "RUNMAT_BIN is not executable: $RUNMAT_BIN" >&2
    exit 1
fi
for dir in "$OPTSOLVER_INCLUDE_DIR" "$OPTSOLVER_LIB_DIR"; do
    if [ ! -d "$dir" ]; then
        echo "not a folder: $dir" >&2
        exit 1
    fi
done
SOURCE="$HERE/optsolver_solve.c"
if [ ! -f "$SOURCE" ]; then
    echo "gateway source not found: $SOURCE (it is written once optSolver's C interface exists)" >&2
    exit 1
fi

LIB=${OPTSOLVER_LIB:-optsolver}
OUTDIR=${OPTSOLVER_MEX_DIR:-$HOME/.cache/cobratoolbox/optSolver}
mkdir -p "$OUTDIR" || exit 1

"$RUNMAT_BIN" mex --color never --R2018a -v \
    -I "$OPTSOLVER_INCLUDE_DIR" \
    --linker-argument "-L$OPTSOLVER_LIB_DIR" \
    --linker-argument "-l$LIB" \
    --linker-argument "-Wl,-rpath,$OPTSOLVER_LIB_DIR" \
    --out-dir "$OUTDIR" \
    -o optsolver_solve \
    "$SOURCE" || exit 1

echo "built: $(ls "$OUTDIR"/optsolver_solve.mex* 2> /dev/null)"
