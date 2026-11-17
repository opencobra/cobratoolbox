# REQ-043: brace indexing with a colon where one value is expected

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo only where RunMat finds no approved spec covers it).
Found in the first full-suite probe (`results/runmat-testAll/probe-4f6e-full-j12`); still failing on `runmat-f043ad69f`. Reproducers (RunMat-observed; MATLAB results recorded on the COBRA side only, in `results/20261115-runmat-testall-optsolver/probe/rc/triage/matlab-results.txt`) under `results/20261115-runmat-testall-optsolver/probe/rc/triage/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

`a = c{:,2}`, `a = c{1,:}`, `a = T{:,[1 3]}`, `a = T{:,'Var2'}`, `c{:} = v` → `MirCellIndexPlanInvalid: MIR cell index lowering expects expression selectors` (works inside `[...]` or as a function argument). `T{:,end}` returns a wrong value. Reproducers `c5-cell-index-plan/cases4/case1`, `cases3/case1`, `cases3/case3`, `cases3/case4`, `cases2/case10`. COBRA: `setInSilicoDiet.m:193, 273, 291`.
