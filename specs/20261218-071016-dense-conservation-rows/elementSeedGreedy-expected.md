# Expected output: elementSeedGreedy

Recorded with MATLAB R2026a, gurobi, LUSOL (glnxa64), COBRA Toolbox of this working tree, 2026-12-18. Run as `matlab -batch "cd('<absolute feature folder>'); elementSeedGreedy('ecoli', 1); elementSeedGreedy('dopa', 1)"` from the repository root (research R7).

```text
RESULT seedElements ecoli kept C N O H P S rank 6 dropped  excludedMets 0
RESULT seed ecoli seed 1 elementSeed 0 rays 11/11 nnz 238 elementRows 0 elementNnz 0 maxRow 52 denseRows 5 time 0.6 s residual 2.22e-16
RESULT seed ecoli seed 2 elementSeed 0 rays 11/11 nnz 238 elementRows 0 elementNnz 0 maxRow 52 denseRows 5 time 0.3 s residual 2.22e-16
RESULT seed ecoli seed 3 elementSeed 0 rays 11/11 nnz 238 elementRows 0 elementNnz 0 maxRow 52 denseRows 5 time 0.2 s residual 2.22e-16
RESULT seed ecoli seed 1 elementSeed 1 rays 11/11 nnz 310 elementRows 6 elementNnz 246 maxRow 68 denseRows 6 time 0.2 s residual 1.46e-18
RESULT seed ecoli seed 2 elementSeed 1 rays 11/11 nnz 310 elementRows 6 elementNnz 246 maxRow 68 denseRows 6 time 0.2 s residual 1.46e-18
RESULT seed ecoli seed 3 elementSeed 1 rays 11/11 nnz 310 elementRows 6 elementNnz 246 maxRow 68 denseRows 6 time 0.2 s residual 1.46e-18
RESULT seedSummary ecoli defaultNnz 238-238 seededNnz 310-310 change +30.3% sparser no
RESULT seedElements dopa kept Na F K Ca Cl Fe Se I rank 8 dropped C:58 N:33 O:86 H:100 P:43 S:13 U:0 excludedMets 89
RESULT seed dopa seed 1 elementSeed 0 rays 105/105 nnz 4608 elementRows 0 elementNnz 0 maxRow 1059 denseRows 5 time 1.6 s residual 2.22e-16
RESULT seed dopa seed 2 elementSeed 0 rays 105/105 nnz 4637 elementRows 0 elementNnz 0 maxRow 1059 denseRows 5 time 1.4 s residual 2.53e-16
RESULT seed dopa seed 3 elementSeed 0 rays 105/105 nnz 4640 elementRows 0 elementNnz 0 maxRow 1062 denseRows 5 time 1.7 s residual 2.57e-16
RESULT seed dopa seed 1 elementSeed 1 rays 105/105 nnz 4610 elementRows 8 elementNnz 19 maxRow 1059 denseRows 5 time 2.5 s residual 5.55e-17
RESULT seed dopa seed 2 elementSeed 1 rays 105/105 nnz 4639 elementRows 8 elementNnz 19 maxRow 1059 denseRows 5 time 2.2 s residual 6.33e-17
RESULT seed dopa seed 3 elementSeed 1 rays 105/105 nnz 4642 elementRows 8 elementNnz 19 maxRow 1062 denseRows 5 time 2.7 s residual 6.42e-17
RESULT seedSummary dopa defaultNnz 4608-4640 seededNnz 4610-4642 change +0.0% sparser no
```

Times: E. coli core 2.5 s and iDopaNeuroC 13.3 s for all 6 runs and the set-up.

The pre-spec trial (scratchpad) is reproduced exactly on E. coli core. On iDopaNeuroC the seed differs from the trial, as the spec anticipated: under the R2 exclusions (89 metabolites, among them phospholipids with R groups) P is no longer conserved, and F enters (fluorine in a non-excluded metabolite), so the seed is Na, F, K, Ca, Cl, Fe, Se, I with 19 nonzeros in all.
