% The COBRAToolbox: testConstructElementalMatrix.m
%
% Purpose:
%     - The elemental matrix of a set of metabolites: how many atoms of each element each one
%       holds. It is the input estimateMoietyFormulas needs, so it is the only route from a
%       model's moiety matrix to the formulas, and hence the masses, of its conserved moieties.
%       Before feature 20261121-014415-fix-moiety-formula-prereqs the function could not run at
%       all: it loads atomicNumbers.mat, and that file was deleted from the repository by commit
%       008e0e4f5 (2020-10-31), collateral to a reorganisation that moved three sibling files into
%       old/ while leaving this loader in place. A second defect then blocked any real model: an
%       unknown metabolite formula raised from numAtomsOfElementInFormula.
%
% Function under test:
%     src/analysis/topology/conservedMoieties/constructElementalMatrix.m
%
% Tier (Constitution III-Coverage):
%     Tier 1 - hand-written formulas, no model file, no solver, no external program.
%
% Coverage exemptions:
%     None. Both arities are exercised, with and without metCharges.
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found.
%
% Authors:
%     - Written by feature 20261121-014415-fix-moiety-formula-prereqs, 2026-11-21. It replaces
%       the quarantine test of feature 20261113-142115-test-backfill-tiers (2026-11-15), whose
%       defect (atomicNumbers.mat missing) that feature fixed.

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testConstructElementalMatrix'));
cd(fileDir);

% declare the requirements of this test. A Tier 1 test needs no solver, MATLAB toolbox
% or particular operating system, so none is listed
prepareTest();

fprintf('   Testing constructElementalMatrix ... \n');

% --- US2-1 / FR-003: the function runs at all, which requires its reference data to be present.
[E, elements] = constructElementalMatrix({'C6H12O6'});
assert(size(E, 1) == 1);
assert(numel(elements) == size(E, 2));
assert(iscellstr(elements) || isstring(elements));

carbon = strcmp(elements, 'C');
hydrogen = strcmp(elements, 'H');
oxygen = strcmp(elements, 'O');
assert(any(carbon) && any(hydrogen) && any(oxygen));
assert(full(E(1, carbon)) == 6);
assert(full(E(1, hydrogen)) == 12);
assert(full(E(1, oxygen)) == 6);

% every element the formula does not mention is zero, so the row sums to the atom count
assert(full(sum(E(1, :))) == 24);

% --- US3-2 / FR-005: a list containing an unknown formula is accepted, with a zero row for it.
[E2, elements2] = constructElementalMatrix({'C6H12O6'; ''; 'H2O'});
assert(size(E2, 1) == 3);
assert(full(sum(E2(2, :))) == 0);               % the unknown formula contributes nothing
assert(full(E2(3, strcmp(elements2, 'O'))) == 1);
assert(full(E2(1, strcmp(elements2, 'C'))) == 6);

% the known rows are unaffected by an unknown one sitting between them
assert(isequal(full(E2(1, strcmp(elements2, 'C'))), full(E(1, strcmp(elements, 'C')))));

% --- US2-2 / FR-003: with charges supplied, the electron column is computed as documented.
[E3, elements3] = constructElementalMatrix({'C6H12O6'; 'H2O'}, [0; 0]);
assert(any(strcmp(elements3, 'e')));
assert(size(E3, 2) == numel(elements3));
% a neutral metabolite's electron count is its summed atomic numbers
assert(full(E3(2, strcmp(elements3, 'e'))) == 10);   % H2O: 1 + 1 + 8

% a charged metabolite has that many electrons fewer. Its element list is its own: built from one
% formula it is shorter than elements3, so it must not be indexed with elements3's mask.
[E4, elements4] = constructElementalMatrix({'H2O'}, 1);
assert(full(E4(1, strcmp(elements4, 'e'))) == 9);

fprintf('   ... constructElementalMatrix passed\n');

% change the directory
cd(currentDir)
