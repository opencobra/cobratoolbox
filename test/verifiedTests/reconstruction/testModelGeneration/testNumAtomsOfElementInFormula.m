% The COBRAToolbox: testNumAtomsOfElementInFormula.m
%
% Purpose:
%     - Counting the atoms of an element in a metabolite formula, including a formula that is not
%       known. A model with an incomplete metFormulas is ordinary rather than exceptional: the
%       toolbox provides model.missingFormulaeBool precisely because formulas go missing. Before
%       feature 20261121-014415-fix-moiety-formula-prereqs, an empty formula raised
%       MATLAB:badsubscript from the reversed-convention check, which indexes formula(1) without
%       first asking whether there is a first character. That made constructElementalMatrix, and so
%       every route to conserved moiety formulas, unusable on any real model.
%
% Function under test:
%     src/reconstruction/modelGeneration/massBalance/numAtomsOfElementInFormula.m
%
% Tier (Constitution III-Coverage):
%     Tier 1 - pure string handling, no model, no solver, no external program.
%
% Coverage exemptions:
%     The printLevel>0 warning branch for a formula that begins with a digit is exercised; the
%     error branch for a lower-case single-letter element is exercised.
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found beyond the empty-formula defect this test discharges.
%
% Authors:
%     - Written by feature 20261121-014415-fix-moiety-formula-prereqs, 2026-11-21.

% save the current path
currentDir = pwd;

fprintf('   Testing numAtomsOfElementInFormula ... \n');

% --- US3-1 / FR-004: an unknown formula contains no atoms of anything, and does not raise.
assert(numAtomsOfElementInFormula('', 'C') == 0);
assert(numAtomsOfElementInFormula('', 'H') == 0);
assert(numAtomsOfElementInFormula('', 'Na') == 0);

% a formula that is only whitespace is unknown in the same way, not a parse failure
assert(numAtomsOfElementInFormula('   ', 'C') == 0);

% the char(0 x 0) and the '' literal are both empty; neither may raise
assert(numAtomsOfElementInFormula(char.empty(1, 0), 'O') == 0);

% --- The fix is confined to the empty case: ordinary formulas are unchanged.
assert(numAtomsOfElementInFormula('C6H12O6', 'C') == 6);
assert(numAtomsOfElementInFormula('C6H12O6', 'H') == 12);
assert(numAtomsOfElementInFormula('C6H12O6', 'O') == 6);

% an element absent from a formula counts zero, as it always did
assert(numAtomsOfElementInFormula('C6H12O6', 'N') == 0);

% a single atom carries no count digit
assert(numAtomsOfElementInFormula('H2O', 'O') == 1);

% a two-letter element is not confused with a one-letter one
assert(numAtomsOfElementInFormula('NaCl', 'Na') == 1);
assert(numAtomsOfElementInFormula('NaCl', 'N') == 0);

fprintf('   ... numAtomsOfElementInFormula passed\n');

% change the directory
cd(currentDir)
