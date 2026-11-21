# REQ-068: `regexprep` does not evaluate `${expr}` dynamic expressions

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

`regexprep('abc','(b)','${upper($1)}')` gives `'a(b)c'`; `regexprep('foo-bar','([^0-9_a-zA-Z])','__${num2str($1+0)}__')` gives `'foo__(-+0)__bar'`. Expressions may read caller locals and local functions. Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/io-solvers/repro/L3B-dynexpr/c1,c3,c4`.

## COBRA trigger

convertSBMLID.m (whole SBML path), parseGPR.m:80, removeFieldEntriesForType.m:194 (removeRxns/removeGenes), addMultipleReactions.m:207,228, creategrRulesField.m:56, printRxnFormula.m:224, writeSBML.

Impact: about 17 test files plus model manipulation.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
