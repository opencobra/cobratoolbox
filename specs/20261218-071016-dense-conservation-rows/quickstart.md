# Quickstart: Why the conservation basis has a few dense rows

Prerequisites: MATLAB R2026a with COBRA initialised (startup.m), Linux, gurobi for the benchmark; iDopaNeuroC at `~/drive/sbgCloud/projects/variationalKinetics/data/iDopaNeuro/iDopaNeuroC.mat`.

Start each command from the repository root and begin it with `cd('<absolute path of specs/20261218-071016-dense-conservation-rows>'); ` inside the `-batch` string, because `startup.m` changes folder (research R7). Below, `FD;` stands for that `cd`.

1. `matlab -batch "FD; analyseDenseRows('ecoli', 1)"`: prints RESULT lines for the network, element vectors, basis, spans, L rows, degrees, TRP and the H1/H2 verdicts. Compare with `analyseDenseRows-expected.md`. Under 1 minute.
2. `matlab -batch "FD; analyseDenseRows('dopa', 1)"`: the same for iDopaNeuroC, under 5 minutes.
3. `matlab -batch "FD; denseTailBenchmark('ecoli', 1)"` and `('dopa', 1)`: rays, MILP over rays, bounds; compare with `denseTailBenchmark-expected.md`. At most 30 minutes each; on timeout the RESULT line says `bounds only`.
4. `matlab -batch "FD; elementSeedGreedy('ecoli', 1)"` and `('dopa', 1)`: the greedy basis with and without the element seed, 3 seeds each; compare with `elementSeedGreedy-expected.md`. Under 1 minute each.
5. Read `findings.md`: one table per hypothesis, one row per model, with the decision numbers (spec SC-001 to SC-003).

Scope check (SC-005): `git status --short` lists only paths under this feature folder.
