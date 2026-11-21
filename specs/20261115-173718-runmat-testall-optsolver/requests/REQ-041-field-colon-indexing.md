# REQ-041: parenthesis indexing with a colon directly on a field (model.S(:,1))

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo only where RunMat finds no approved spec covers it).
Found in the first full-suite probe (`results/runmat-testAll/probe-4f6e-full-j12`); still failing on `runmat-f043ad69f`. Reproducers (RunMat-observed; MATLAB results recorded on the COBRA side only, in `results/20261115-runmat-testall-optsolver/probe/rc/triage/matlab-results.txt`) under `results/20261115-runmat-testall-optsolver/probe/rc/triage/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

`model.S(:,1)`, `s.f(:)`, `s.S(1,:)` → `RunMat:InvalidDottedInvokeArgument: colon is not a standalone dotted-invocation argument`; `model.S(2,3)`, `model.lb(1:2)` and `x = s.S; x(:,1)` work. Fails on all 8 binaries in runmat-bin. Reproducers `c3-dotted-colon/v2`, `v3`, `v4`. This idiom is everywhere in COBRA (`model.S(:,j)`).
