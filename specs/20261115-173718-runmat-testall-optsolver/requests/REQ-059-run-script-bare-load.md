# REQ-059: in a `run()` script, a variable created by `load(f)` without an output is treated as double, and `s.f` becomes `get(0,'f')` (N21)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-2 probe (known REQs worked around in overlay copies) on `runmat-933f65ef7`; reproducers under `results/20261115-runmat-testall-optsolver/probe/rc/layer2/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (`repro/<id>/main.m`; MATLAB R2026a results recorded on the COBRA side in `repro/matlab-results.txt`).

## Observed

Repro `repro/N21*`. Related to REQ-042/047 but distinct.

## COBRA trigger

testFBA.m:31; 76 test files use bare `load`.

Impact: ≈76 tests.
