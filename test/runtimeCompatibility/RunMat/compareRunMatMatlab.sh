#!/bin/bash
# Compare a RunMat harness result file with a MATLAB result file written through the same hook.
#
# Usage: compareRunMatMatlab.sh RUNMAT_RESULTS.tsv MATLAB_RESULTS.tsv
#
# Both files have lines "test<TAB>status<TAB>seconds<TAB>reason"; a header line starting with "test<TAB>status" is
# ignored. The MATLAB file comes from MATLAB fast-mode testAll run with COBRA_RUNMAT_RESULTS set (and COBRA_RUNMAT
# off). Prints
#   1. a count of tests per (RunMat status, MATLAB status) pair;
#   2. the tests whose status differs, with both statuses and the RunMat reason;
#   3. the tests present in only one file.
# Exit status: 0 on success (differences do not change it); 2 on a usage error or a missing file.
set -u
if [ $# -ne 2 ] || [ ! -f "$1" ] || [ ! -f "$2" ]; then
    sed -n '4,4p' "$0" | sed 's/^# //' >&2
    exit 2
fi
awk -F'\t' '
    FNR == 1 && $1 == "test" && $2 == "status" { next }
    NR == FNR { runmat[$1] = $2; reason[$1] = $4; next }
    { matlab[$1] = $2 }
    END {
        print "## Status pairs (RunMat -> MATLAB)"
        for (t in runmat) if (t in matlab) pair[runmat[t] " -> " matlab[t]]++
        for (p in pair) printf "%6d  %s\n", pair[p], p | "sort -k2"
        close("sort -k2")
        print ""
        print "## Status differs (test, RunMat, MATLAB, RunMat reason)"
        n = 0
        for (t in runmat) if ((t in matlab) && runmat[t] != matlab[t]) {
            printf "%s\t%s\t%s\t%s\n", t, runmat[t], matlab[t], reason[t] | "sort"; n++
        }
        close("sort")
        printf "(%d tests)\n\n", n
        print "## Only in the RunMat file"
        n = 0
        for (t in runmat) if (!(t in matlab)) { print t | "sort"; n++ }
        close("sort")
        printf "(%d tests)\n\n", n
        print "## Only in the MATLAB file"
        n = 0
        for (t in matlab) if (!(t in runmat)) { print t | "sort"; n++ }
        close("sort")
        printf "(%d tests)\n", n
    }' "$1" "$2"
