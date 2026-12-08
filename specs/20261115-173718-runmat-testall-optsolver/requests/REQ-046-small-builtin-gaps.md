# REQ-046: smaller builtin gaps

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo only where RunMat finds no approved spec covers it).
Found in the first full-suite probe (`results/runmat-testAll/probe-4f6e-full-j12`); still failing on `runmat-f043ad69f`. Reproducers (RunMat-observed; MATLAB results recorded on the COBRA side only, in `results/20261115-runmat-testall-optsolver/probe/rc/triage/matlab-results.txt`) under `results/20261115-runmat-testall-optsolver/probe/rc/triage/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

Reproducers `c8-small/iso`, `iso2`.
- `cellfun(..., 'Uniform', false)` (abbreviated name-value) rejected.
- `[sparse, sparse]`, `[sparse, zeros]`, empty sparse in horzcat fail.
- 2-D cell deletion `c(:,1) = []`, `c(1,:) = []`, `c([1 2]) = []` → UnsupportedCellDeletion.
- `x = []; x{2} = 2` and `x = ''; x{1} = 'a'` → CellAssignmentOnNonCell.
- `s = struct('a',{}); s(1).a = 1` → "Index out of bounds".
- `get(0,'UserData')` unsupported root property.
- `[m, i] = cellfun(@max, c)` → TransientSequenceBelowDispatch.
- `gammainc` missing (`cobraChi2cdf`).

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
