% The COBRAToolbox: testUseDiet.m
%
% Purpose:
%     - useDiet closes the uptake of every exchange reaction of a model (Diet_EX_ for
%       microbiota models, EX_ otherwise: lower bound 0) and then sets the lower (and, with a
%       third column, the upper) bounds of the exchanges listed in a diet table, one row per
%       exchange. The test checks a three-row diet, diets with fewer rows than columns (feature
%       20261208-133922-blocker-batch-a; before, they stopped with an index error), bounds
%       given as numbers (before, they became NaN) and as text, a two-column diet, a microbiota
%       model, printLevel 0, and the error for an empty diet.
%
% Function under test:
%     src/analysis/multiSpecies/microbiomeModelingToolbox/pairwiseInteractionModeling/useDiet.m
%
% Tier (Constitution III-Coverage):
%     Tier 2 - hand-built models (createModel) with exchange reactions, no solver.
%
% Coverage exemptions:
%     None.
%
% Known defects documented (NOT tested, NOT fixed here):
%     - DEFECT: printLevel 0 switches every warning on when it returns
%       SEVERITY: cosmetic
%       TRIGGER: warning('off', 'all'); useDiet(model, diet, 0)
%       OBSERVED: (R2025a, 2026-12-08) every warning is on after the call: each changeRxnBounds
%         call of printLevel 0 is wrapped in warning('off','all') ... warning('on','all'), which
%         does not restore the caller's warning state
%       EXPECTED: the caller's warning state unchanged
%       LINES: 37-39, 46-48, 56-58, 64-66
%
% Authors:
%     - Generated for feature 20261113-142115-test-backfill-tiers, 2026-11-16.
%     - Written in full and the two defects fixed, feature 20261208-133922-blocker-batch-a,
%       2026-12-08 (one cosmetic defect found and recorded).

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testUseDiet'));
cd(fileDir);

% declare the requirements of this test. A Tier 2 test needs no solver, MATLAB toolbox
% or particular operating system, so none is listed; the call is the standard opening
% of a COBRA test and the place where a requirement would be added later
prepareTest();

% the printLevel 0 calls change the warning state (defect above); it is restored at the end
originalWarnings = warning();

% three exchanges and one internal reaction; every bound starts at -1000 / 1000
model = createModel({'EX_a(e)', 'EX_b(e)', 'EX_c(e)', 'R1'}, {'', '', '', ''}, ...
    {'a[e] <=> ', 'b[e] <=> ', 'c[e] <=> ', 'a[e] + b[e] -> c[e]'}, ...
    'lowerBoundList', [-1000 -1000 -1000 0], 'upperBoundList', [1000 1000 1000 1000], ...
    'printLevel', 0);
ex = findRxnIDs(model, {'EX_a(e)'; 'EX_b(e)'; 'EX_c(e)'});
r1 = findRxnIDs(model, 'R1');

%% a three-row diet with lower and upper bounds as text

diet = {'EX_a(e)', '-5', '10'; 'EX_b(e)', '-2', '3'; 'EX_c(e)', '-1', '1'};
out = useDiet(model, diet);
assert(isequal(out.lb(ex), [-5; -2; -1]) && isequal(out.ub(ex), [10; 3; 1]));
% the internal reaction is untouched
assert(out.lb(r1) == 0 && out.ub(r1) == 1000);

%% fewer rows than columns: only the listed exchanges get bounds, the others are closed

% one row of three columns (before: "Index in position 1 exceeds array bounds")
out = useDiet(model, {'EX_a(e)', '-5', '10'});
assert(isequal(out.lb(ex), [-5; 0; 0]) && isequal(out.ub(ex), [10; 1000; 1000]));
% two rows of three columns
out = useDiet(model, {'EX_a(e)', '-5', '10'; 'EX_b(e)', '-2', '3'});
assert(isequal(out.lb(ex), [-5; -2; 0]) && isequal(out.ub(ex), [10; 3; 1000]));
% one row of two columns: the lower bound only
out = useDiet(model, {'EX_a(e)', '-5'});
assert(isequal(out.lb(ex), [-5; 0; 0]) && isequal(out.ub(ex), [1000; 1000; 1000]));

%% bounds given as numbers, or mixed with text

% before: str2double of a number is NaN, so the bounds became NaN
out = useDiet(model, {'EX_a(e)', -5; 'EX_b(e)', -2});
assert(isequal(out.lb(ex), [-5; -2; 0]) && isequal(out.ub(ex), [1000; 1000; 1000]));
out = useDiet(model, {'EX_a(e)', '-5', 10; 'EX_c(e)', -1, '2'});
assert(isequal(out.lb(ex), [-5; 0; -1]) && isequal(out.ub(ex), [10; 1000; 2]));

%% printLevel 0 gives the same bounds

out = useDiet(model, diet, 0);
assert(isequal(out.lb(ex), [-5; -2; -1]) && isequal(out.ub(ex), [10; 3; 1]));

%% a microbiota model: only the Diet_EX_ reactions are closed

dietModel = createModel({'Diet_EX_a[d]', 'Diet_EX_b[d]', 'EX_a[fe]'}, {'', '', ''}, ...
    {'a[d] <=> ', 'b[d] <=> ', 'a[fe] <=> '}, 'lowerBoundList', [-1000 -1000 -1000], ...
    'upperBoundList', [1000 1000 1000], 'printLevel', 0);
for printLevel = [1 0]
    out = useDiet(dietModel, {'Diet_EX_a[d]', '-3'}, printLevel);
    assert(isequal(out.lb, [-3; 0; -1000]));
end

%% an empty diet, or a diet without bounds, stops with an error

assert(verifyCobraFunctionError('useDiet', 'inputs', {model, {}}, ...
    'testMessage', 'No dietary constraints entered.'));
assert(verifyCobraFunctionError('useDiet', 'inputs', {model, {'EX_a(e)'}}, ...
    'testMessage', 'No dietary constraints entered.'));

% restore the warning state
warning(originalWarnings);

% change the directory
cd(currentDir)
