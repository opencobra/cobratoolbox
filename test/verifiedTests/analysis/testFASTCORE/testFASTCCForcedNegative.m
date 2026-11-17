% The COBRAToolbox: testFASTCCForcedNegative.m
%
% Purpose:
%     - LP7 with allowNegative = true is feasible when the network forces the flux of a
%       reversible reaction in J negative; with the default (false) the same LP is
%       infeasible (positive control). fastcc uses allowNegative = true, solves no
%       infeasible LP7 on such a model, and returns the expected consistent set.
%
% Toy model (epsilon = 1e-2):
%     EX_A: A ->        [0, 10]
%     EX_B:   -> B      [1e-3, 10]   forced uptake, below epsilon
%     r1:   A -> B      [-5e-3, 10]  reversible; steady state of B forces r1 = -EX_B <= -1e-3
%     EX_C: C ->        [-10, 10]
%     r2:   C -> A      [0, 10]
% EX_B and r1 carry at most 5e-3 < epsilon, so they are flux inconsistent at this epsilon;
% EX_A, EX_C and r2 are consistent. After the first LP7, J = {r1}, and LP7 on J needs
% v_r1 >= 0 unless allowNegative is set.
%
% Authors:
%     - Ronan Fleming, 2026

currentDir = pwd;
fileDir = fileparts(which('testFASTCCForcedNegative'));
cd(fileDir);

solverPkgs = prepareTest('needsLP', true);

model = struct();
model.mets = {'A'; 'B'; 'C'};
model.rxns = {'EX_A'; 'EX_B'; 'r1'; 'EX_C'; 'r2'};
model.S = sparse([-1 0 -1  0  1;
                   0 1  1  0  0;
                   0 0  0 -1 -1]);
model.lb = [0; 1e-3; -5e-3; -10; 0];
model.ub = [10; 10; 10; 10; 10];
model.b = zeros(3, 1);
model.c = zeros(5, 1);
model.csense = repmat('E', 3, 1);
model.osenseStr = 'max';
epsilon = 1e-2;
r1 = find(strcmp(model.rxns, 'r1'));

for k = 1:length(solverPkgs.LP)
    changeCobraSolver(solverPkgs.LP{k}, 'LP', 0);
    fprintf('   Testing LP7 allowNegative and fastcc using %s ... \n', solverPkgs.LP{k});
    LPproblem = buildOptProblemFromModel(model);

    % positive control: the default LP7 on J = {r1} is infeasible (no point returned)
    warning('off', 'all');
    vDefault = LP7(r1, model, LPproblem, epsilon);
    warning('on', 'all');
    assert(all(isnan(vDefault)), 'LP7 default on a forced-negative reversible reaction should be infeasible');

    % allowNegative: feasible, and the point satisfies the model
    vNeg = LP7(r1, model, LPproblem, epsilon, [], true);
    assert(all(isfinite(vNeg)), 'LP7 allowNegative returned no point');
    assert(norm(model.S * vNeg(1:5), inf) <= 1e-6, 'LP7 allowNegative point violates S*v = 0');
    assert(all(vNeg(1:5) >= model.lb - 1e-6) && all(vNeg(1:5) <= model.ub + 1e-6), 'bounds violated');
    assert(vNeg(r1) < 0, 'r1 should be forced negative');

    % the same LP as the default when every lower bound in J is nonnegative: same support
    J0 = find(model.lb >= 0);
    vA = LP7(J0, model, LPproblem, epsilon);
    vB = LP7(J0, model, LPproblem, epsilon, [], true);
    assert(isequal(abs(vA(1:5)) >= 0.99 * epsilon, abs(vB(1:5)) >= 0.99 * epsilon), ...
        'allowNegative changed LP7 on a J with nonnegative lower bounds');

    % fastcc: no LP7 warning, expected consistent set
    lastwarn('');
    A = fastcc(model, epsilon, 0, 0);
    [msg, ~] = lastwarn();
    assert(~contains(msg, 'LP solution may not be optimal'), 'fastcc solved a non-optimal LP7: %s', msg);
    assert(isempty(setxor(model.rxns(A), {'EX_A'; 'EX_C'; 'r2'})), 'unexpected consistent set');
    fprintf('Done.\n');
end

cd(currentDir)
