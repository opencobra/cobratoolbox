# Expected output: analyseDenseRows

Recorded with MATLAB R2026a, gurobi, LUSOL (glnxa64), COBRA Toolbox of this working tree, 2026-12-18. Each run is `matlab -batch "cd('<absolute feature folder>'); ..."` started from the repository root (research R7). A rerun is accepted when it prints the same RESULT lines (times may differ).

## Networks (T003)

```text
RESULT network ecoli m 72 n 74 nullity 11 certificate 1.37e-16 (LP stat 1)
RESULT network dopa m 1244 n 1710 nullity 105 certificate 7.58e-17 (LP stat 1)
```

Times: E. coli core 0.3 s, iDopaNeuroC 0.5 s. All 72 E. coli core metabolites are consistent; its 74 consistent reactions are the internal reactions left after `findSExRxnInd`.

## E. coli core: H1 and H2 (T006, T008)

```text
RESULT charge ecoli absent (no metCharges field)
RESULT element ecoli C support 62 residualFull 0.00e+00 nUnbalancedFull 0 residualRestricted 0.00e+00 nUnbalancedRestricted 0 conserved 1
RESULT element ecoli H support 68 residualFull 0.00e+00 nUnbalancedFull 0 residualRestricted 0.00e+00 nUnbalancedRestricted 0 conserved 1
RESULT element ecoli O support 68 residualFull 0.00e+00 nUnbalancedFull 0 residualRestricted 0.00e+00 nUnbalancedRestricted 0 conserved 1
RESULT element ecoli N support 16 residualFull 0.00e+00 nUnbalancedFull 0 residualRestricted 0.00e+00 nUnbalancedRestricted 0 conserved 1
RESULT element ecoli P support 29 residualFull 0.00e+00 nUnbalancedFull 0 residualRestricted 0.00e+00 nUnbalancedRestricted 0 conserved 1
RESULT element ecoli S support 3 residualFull 0.00e+00 nUnbalancedFull 0 residualRestricted 0.00e+00 nUnbalancedRestricted 0 conserved 1
RESULT excluded ecoli 0 restrictedRxns 74 of 74
RESULT basis ecoli rank 61 nullity 11 residual 5.20e-16 dense 5 (support > 7)
RESULT supports ecoli sorted [57 56 55 54 51 6 3 3 2 2 2]
RESULT span ecoli C conserved 1 support 62 distToDense 9.35e-01 distToAll 1.04e-15
RESULT span ecoli H conserved 1 support 68 distToDense 9.48e-01 distToAll 9.96e-16
RESULT span ecoli O conserved 1 support 68 distToDense 7.46e-01 distToAll 1.08e-15
RESULT span ecoli N conserved 1 support 16 distToDense 9.72e-01 distToAll 1.23e-15
RESULT span ecoli P conserved 1 support 29 distToDense 8.26e-01 distToAll 9.46e-16
RESULT span ecoli S conserved 1 support 3 distToDense 9.92e-01 distToAll 1.95e-15
RESULT denseOutsideElements ecoli [0.726 0.437 0.516 0.525 0.617]
RESULT H1 ecoli refuted nDense 5 rE 6 maxDistConservedToDense 9.92e-01
RESULT denseColumn ecoli support 51 unpivoted co2[c] degree 9 percentile 86.1
RESULT denseColumn ecoli support 55 unpivoted pep[c] degree 7 percentile 80.6
RESULT denseColumn ecoli support 57 unpivoted h2o[c] degree 17 percentile 97.2
RESULT denseColumn ecoli support 54 unpivoted h[c] degree 34 percentile 98.6
RESULT denseColumn ecoli support 56 unpivoted pi[c] degree 11 percentile 88.9
RESULT hubs ecoli namedHubs 12 unpivoted 6 of 11 unpivoted metabolites
RESULT Lrows ecoli unpivoted median 8 max 26 | pivoted median 1 max 12
RESULT TRP ecoli rank 61 residual 3.21e-16 dense 7 denseTotal 340 (TPP 273) orderMatters 1 sorted [54 50 48 48 47 47 46 6 3 2 2]
RESULT H2 ecoli partly confirmed rho 0.459 denseHubPercentiles [86.1 80.6 97.2 98.6 88.9] denseBelowMedian 0 TRPdense 7
RESULT time ecoli 0.8 s
```

## iDopaNeuroC (T009)

```text
RESULT element dopa C support 1089 residualFull 3.56e-01 nUnbalancedFull 58 residualRestricted 0.00e+00 nUnbalancedRestricted 0 conserved 0
RESULT element dopa H support 1125 residualFull 4.24e-01 nUnbalancedFull 100 residualRestricted 0.00e+00 nUnbalancedRestricted 0 conserved 0
RESULT element dopa O support 1121 residualFull 5.93e-01 nUnbalancedFull 86 residualRestricted 1.11e-01 nUnbalancedRestricted 5 conserved 0
RESULT element dopa N support 746 residualFull 5.38e-01 nUnbalancedFull 33 residualRestricted 0.00e+00 nUnbalancedRestricted 0 conserved 0
RESULT element dopa P support 367 residualFull 4.29e-01 nUnbalancedFull 43 residualRestricted 0.00e+00 nUnbalancedRestricted 0 conserved 0
RESULT element dopa S support 227 residualFull 5.00e-01 nUnbalancedFull 13 residualRestricted 5.00e-01 nUnbalancedRestricted 5 conserved 0
RESULT element dopa charge support 792 residualFull 6.15e-01 nUnbalancedFull 80 residualRestricted 6.15e-01 nUnbalancedRestricted 14 conserved 0
RESULT excluded dopa 89 restrictedRxns 1571 of 1710 empty_formula:3 more_than_1,000_atoms_of_one_element:4 non-element_symbol:82
RESULT basis dopa rank 1139 nullity 105 residual 1.06e-15 dense 6 (support > 124)
RESULT supports dopa sorted [951 918 818 806 517 399 81 59 50 48 36 32 30 30 28 23 23 23 19 19 18 16 13 12 10 10 8 5 4 4 4 4 4 4 4 4 4 4 4 4 3 3 3 3 3 3 3 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2]
RESULT span dopa C conserved 0 support 1089 distToDense 6.72e-01 distToAll 1.32e-01
RESULT span dopa H conserved 0 support 1125 distToDense 6.67e-01 distToAll 1.52e-01
RESULT span dopa O conserved 0 support 1121 distToDense 7.02e-01 distToAll 1.94e-01
RESULT span dopa N conserved 0 support 746 distToDense 7.38e-01 distToAll 8.62e-02
RESULT span dopa P conserved 0 support 367 distToDense 6.83e-01 distToAll 1.44e-01
RESULT span dopa S conserved 0 support 227 distToDense 7.53e-01 distToAll 1.02e-01
RESULT span dopa charge conserved 0 support 792 distToDense 6.79e-01 distToAll 2.79e-01
RESULT denseOutsideElements dopa [NaN NaN NaN NaN NaN NaN]
RESULT H1 dopa not testable nDense 6 rE 0 maxDistConservedToDense NaN
RESULT denseColumn dopa support 806 unpivoted accoa[m] degree 35 percentile 98.0
RESULT denseColumn dopa support 818 unpivoted coa[m] degree 72 percentile 99.0
RESULT denseColumn dopa support 951 unpivoted h2o[c] degree 280 percentile 99.8
RESULT denseColumn dopa support 918 unpivoted h[c] degree 434 percentile 99.9
RESULT denseColumn dopa support 399 unpivoted atp[c] degree 153 percentile 99.8
RESULT denseColumn dopa support 517 unpivoted pi[c] degree 139 percentile 99.7
RESULT hubs dopa namedHubs 51 unpivoted 9 of 105 unpivoted metabolites
RESULT Lrows dopa unpivoted median 2 max 263 | pivoted median 1 max 63
RESULT TRP dopa rank 1139 residual 1.23e-15 dense 6 denseTotal 5192 (TPP 4409) orderMatters 1 sorted [1055 1007 1006 1002 967 155 81 59 50 48 38 34 34 30 30 28 23 23 23 19 19 18 16 13 10 10 8 5 4 4 4 4 4 4 4 4 4 4 4 4 3 3 3 3 3 3 3 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2]
RESULT H2 dopa confirmed rho 0.630 denseHubPercentiles [98 99 99.8 99.9 99.8 99.7] denseBelowMedian 0 TRPdense 6
RESULT time dopa 1.2 s
```

Run time (SC-004): E. coli core 0.8 s, iDopaNeuroC 1.2 s, each well under 5 minutes.
