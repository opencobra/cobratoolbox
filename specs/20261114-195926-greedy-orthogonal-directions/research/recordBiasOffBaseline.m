function recordBiasOffBaseline(fixtureFile)
% T003 (feature 20261114-195926-greedy-orthogonal-directions): records the outputs of the
% UNMODIFIED greedyExtremeRayBasis on two small fixtures, so that testGreedyExtremeRayBasis can
% check that param.orthogonalBias = false reproduces them bit-for-bit (SC-004). Run it once,
% before any edit to greedyExtremeRayBasis.m, and commit the .mat beside the test.
%
% The fixtures are the ecoli_core_model left nullspace and the right nullspace of its S', with
% a fixed seed and gurobi; gurobi returns exact vertices, and the test skips the comparison
% when gurobi is not the solver used, since another solver can return different vertices.
%
% INPUT:
%    fixtureFile:   path of the .mat to write
%
% Author: - feature 20261114-195926-greedy-orthogonal-directions, 2026-11-14

ecoli = load('ecoli_core_model.mat');
S = ecoli.model.S;
p.printLevel = 0;
p.maxNewBasisTime = 60;
p.solver = 'gurobi';

baseline = struct('name', {}, 'leftRight', {}, 'seed', {}, 'Zpos', {}, 'raysFound', {}, ...
    'nLPSolves', {}, 'solverUsed', {});
cases = struct('name', {'ecoliLeft', 'ecoliRight'}, 'leftRight', {'left', 'right'}, ...
    'seed', {20261114, 20261115});
for k = 1:numel(cases)
    model = struct('S', S, 'SConsistentRxnBool', true(size(S, 2), 1));
    if strcmp(cases(k).leftRight, 'right')
        model = struct('S', S', 'SConsistentRxnBool', true(size(S, 1), 1));
    end
    q = p;
    q.leftRight = cases(k).leftRight;
    rng(cases(k).seed, 'twister');
    [Zpos, ~, st] = greedyExtremeRayBasis(model, q);
    baseline(k) = struct('name', cases(k).name, 'leftRight', cases(k).leftRight, ...
        'seed', cases(k).seed, 'Zpos', Zpos, 'raysFound', st.raysFound, ...
        'nLPSolves', st.nLPSolves, 'solverUsed', st.solverUsed);
    fprintf('RECORDED %s: outcome=%s rays=%d/%d nLPSolves=%d solver=%s\n', cases(k).name, ...
        st.outcome, st.raysFound, st.raysExpected, st.nLPSolves, st.solverUsed);
end
recordedWith = sprintf('%s; greedyExtremeRayBasis before feature 20261114-195926; %s', ...
    version, char(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyy-MM-dd''T''HH:mm:ss''Z''')));
save(fixtureFile, 'baseline', 'recordedWith');
end
