# REQ-044: short-circuit && and || return double

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo only where RunMat finds no approved spec covers it).
Found in the first full-suite probe (`results/runmat-testAll/probe-4f6e-full-j12`); still failing on `runmat-f043ad69f`. Reproducers (RunMat-observed; MATLAB results recorded on the COBRA side only, in `results/20261115-runmat-testall-optsolver/probe/rc/triage/matlab-results.txt`) under `results/20261115-runmat-testall-optsolver/probe/rc/triage/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

`class(true && true)` is `double`. So `mask = cellfun(@(x) ischar(x) && ~isempty(x), c)` is double, and `c(mask)` indexes element 1 repeatedly instead of selecting. COBRA: `readCbModel` → `getModelOptions` → `getDefinedFieldProperties` builds a scrambled field table, so `readCbModel` rejects valid models ("There were no valid models in the mat file", e.g. iAF1260). Reproducers `c7-iAF1260/shortcircuit`, `relarray`. Related to the relational-operator logical results (feature 093).

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
