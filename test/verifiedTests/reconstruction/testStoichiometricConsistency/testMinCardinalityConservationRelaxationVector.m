% The COBRAToolbox: testMinCardinalityConservationRelaxationVector.m
%
% Purpose:
%     - [relaxRxnBool, solutionRelax] = minCardinalityConservationRelaxationVector(S, param,
%       printLevel) finds the fewest reactions whose relaxation x makes x + S'*z = 0 hold with
%       1 <= z <= 1/epsilon, by cardinality optimisation (optimizeCardinality), or, with
%       param.checkConsistency, first checks the stoichiometric consistency of S with an LP and
%       relaxes only when S is inconsistent. The test checks, on hand-built matrices: a
%       consistent cycle with and without the check, an inconsistent network with the check
%       (feature 20261208-133922-blocker-batch-a; before, it stopped with an error), a network
%       that needs more than one relaxation (before, the bounds had swapped lengths and the
%       call stopped), reactions that may not be relaxed, the printed output, the defaults,
%       and the error when no relaxation exists.
%
% Function under test:
%     src/reconstruction/modelGeneration/stoichConsistency/minCardinalityConservationRelaxationVector.m
%
% Tier (Constitution III-Coverage):
%     Tier 3 - an LP for the consistency check and the cardinality optimisation
%     (optimizeCardinality); hand-built stoichiometric matrices.
%
% Coverage exemptions:
%     - line 116, cardProblem.A = [sparse(mlt, mlt), S']: the else branch of 'if 1', which
%       never runs.
%
% Known defects documented (NOT tested, NOT fixed here):
%     - DEFECT: printLevel 3 labels the largest z as the smallest
%       SEVERITY: cosmetic
%       TRIGGER: minCardinalityConservationRelaxationVector(S, [], 3) for any S
%       OBSERVED: (R2025a, 2026-12-08) the line printed for max(solutionRelax.z) ends with
%         ' = min(z_i)', the same text as the line before it
%       EXPECTED: ' = max(z_i)'
%       LINES: 150
%
% Authors:
%     - Generated for feature 20261113-142115-test-backfill-tiers, 2026-11-25.
%     - Written in full and the two defects fixed, feature 20261208-133922-blocker-batch-a,
%       2026-12-08 (one cosmetic defect found and recorded).

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testMinCardinalityConservationRelaxationVector'));
cd(fileDir);

% an LP solver for the consistency check and the cardinality optimisation
solverPkgs = prepareTest('needsLP', true);
solverOK = changeCobraSolver(solverPkgs.LP{1}, 'LP', 0);
assert(solverOK == 1);

% a consistent cycle A -> B -> C -> A (every metabolite can have mass 1)
Scycle = sparse([-1 0 1; 1 -1 0; 0 1 -1]);
% the same cycle with R4: A -> 2 C, which makes the network inconsistent: only R4 is relaxed
Sinc = sparse([-1 0 1 -1; 1 -1 0 0; 0 1 -1 2]);

%% a consistent network: nothing is relaxed, with or without the consistency check

% param omitted: no check (checkConsistency 0), the relaxation finds x = 0
[relaxRxnBool, solutionRelax] = minCardinalityConservationRelaxationVector(Scycle);
assert(isequal(relaxRxnBool, false(3, 1)));
assert(solutionRelax.stat == 1 && all(solutionRelax.z >= 1 - 1e-6));
% param given without checkConsistency: the check runs (default 1 in that case) and the
% consistent network is returned after it, with x = S'*z = 0
[relaxRxnBool, solutionRelax] = minCardinalityConservationRelaxationVector(Scycle, struct('epsilon', 1e-4), 0);
assert(isequal(relaxRxnBool, false(3, 1)));
assert(solutionRelax.stat == 1 && all(solutionRelax.z >= 1 - 1e-6));
assert(norm(solutionRelax.x) < 1e-6 && norm(solutionRelax.x - Scycle' * solutionRelax.z) < 1e-9);

%% an inconsistent network with the check: the relaxation follows the failed check

% before: the check's infeasible LP set done = 1 and the call stopped with "solve for minimum
% cardinality of conservation relaxation vector failed"
relaxRxnBool = minCardinalityConservationRelaxationVector(Sinc, struct('epsilon', 1e-4), 0);
assert(isequal(relaxRxnBool, [false; false; false; true]));
relaxRxnBool = minCardinalityConservationRelaxationVector(Sinc, ...
    struct('epsilon', 1e-4, 'checkConsistency', 1), 0);
assert(isequal(relaxRxnBool, [false; false; false; true]));
% and without the check, the same answer
[relaxRxnBool, solutionRelax] = minCardinalityConservationRelaxationVector(Sinc, ...
    struct('epsilon', 1e-4, 'checkConsistency', 0), 0);
assert(isequal(relaxRxnBool, [false; false; false; true]));
% x + S'*z = 0 with 1 <= z <= 1/epsilon
assert(norm(solutionRelax.x + Sinc' * solutionRelax.z) < 1e-6);
assert(all(solutionRelax.z >= 1 - 1e-6) && all(solutionRelax.z <= 1e4 + 1e-6));

%% two relaxations, with z capped at 1/epsilon = 2 (one metabolite, two reactions)

% x + S'*z = 0 gives x = [-z; 3z], both nonzero. Before: the upper bounds of x and z were
% swapped, so x(2) = 3*z >= 3 was capped at 2 and the problem was infeasible
[relaxRxnBool, solutionRelax] = minCardinalityConservationRelaxationVector(sparse([1 -3]), ...
    struct('epsilon', 0.5, 'checkConsistency', 0), 0);
assert(isequal(relaxRxnBool, [true; true]));
assert(solutionRelax.z >= 1 - 1e-6 && solutionRelax.z <= 2 + 1e-6);
assert(norm(solutionRelax.x + [1; -3] * solutionRelax.z) < 1e-6);

%% reactions that may not be relaxed: other reactions are relaxed instead

% with R4 (A -> 2 C) kept, zA = 2*zC; R3 (C -> A) needs zA = zC, so it is relaxed, and R1, R2
% need zA = zB = zC, so one of them is relaxed as well: two relaxations
param = struct('epsilon', 1e-4, 'checkConsistency', 0, 'nonRelaxBool', [false; false; false; true]);
relaxRxnBool = minCardinalityConservationRelaxationVector(Sinc, param, 0);
assert(~relaxRxnBool(4) && relaxRxnBool(3) && nnz(relaxRxnBool) == 2);

%% printed output (printLevel 3) of a relaxation

printed = evalc('minCardinalityConservationRelaxationVector(Sinc, struct(''checkConsistency'', 0), 3);');
assert(contains(printed, ' = ||x + S''*z||'));
assert(contains(printed, ' = min(x_i)') && contains(printed, ' = max(x_i)'));
assert(contains(printed, ' = ||N''*z|| (should be zero)'));
assert(contains(printed, '1/4 reactions relaxed.'));

%% no relaxation possible: every reaction of an inconsistent network is non-relaxable

param.nonRelaxBool = true(4, 1);
assert(verifyCobraFunctionError('minCardinalityConservationRelaxationVector', ...
    'inputs', {Sinc, param, 0}, ...
    'testMessage', 'solve for minimum cardinality of conservation relaxation vector failed'));

% change the directory
cd(currentDir)
