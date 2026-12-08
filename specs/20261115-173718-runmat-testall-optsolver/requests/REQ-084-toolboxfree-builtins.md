# REQ-084: builtin gaps for COBRA's toolbox-free statistics functions

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (toolboxFree/tools; MATLAB results still to be observed by the spec repo) (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/toolsfree/repro/L3-misc-builtins`: `betainc`, `betaincinv`, `erfc` missing (plus `gammainc`, REQ-046); `ishold` missing; `usejava('desktop')` -> Foreign:InvalidCall; `cd('')` -> cd:EmptyFolder; `double(categorical)`; `["x"; missing; "y"]` fails; table objects: horzcat/vertcat with a table, `repmat(table)`, row deletion `T(mask,:) = []`; `properties(obj)` parsed as a keyword (REQ-045 form).

## COBRA trigger

src/base/utilities/toolboxFree (cobraChi2cdf, Fcdf, Tcdf, Ttest2, Tinv, Regress, Anova1, Crosstab, Grp2idx, Boxplot, Fitlm, Tabulate, Confusionmat), hyperlink, extendIndicesInDimenion (table concatenation).

Impact: about 25 toolboxFree tests.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
