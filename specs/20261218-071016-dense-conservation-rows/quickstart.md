# Quickstart: Why the conservation basis has a few dense rows

Prerequisites: MATLAB R2026a with COBRA initialised (startup.m), Linux, gurobi for the benchmark; iDopaNeuroC at `~/drive/sbgCloud/projects/variationalKinetics/data/iDopaNeuro/iDopaNeuroC.mat`.

From `specs/20261218-071016-dense-conservation-rows/`:

1. `matlab -batch "analyseDenseRows('ecoli', 1)"`: prints RESULT lines for the network, element vectors, basis, spans, L rows, degrees, TRP and the H1/H2 verdicts. Compare with `analyseDenseRows-expected.md`. Under 1 minute.
2. `matlab -batch "analyseDenseRows('dopa', 1)"`: the same for iDopaNeuroC, under 5 minutes.
3. `matlab -batch "denseTailBenchmark('ecoli', 1)"` and `('dopa', 1)`: rays, MILP over rays, bounds; compare with `denseTailBenchmark-expected.md`. At most 30 minutes each; on timeout the RESULT line says `bounds only`.
4. Read `findings.md`: one table per hypothesis, one row per model, with the decision numbers (spec SC-001 to SC-003).

Scope check (SC-005): `git status --short` lists only paths under this feature folder.
