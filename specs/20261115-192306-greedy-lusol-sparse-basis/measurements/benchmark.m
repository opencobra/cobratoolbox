function benchmark(tree)
% benchmark  Task T019 of feature 20261115-192306-greedy-lusol-sparse-basis (FR-007, FR-012; SC-001..SC-003).
% Runs greedyExtremeRayBasis of the clone at TREE on the full Recon3T fullRankFR instance and on the ecoli_core
% internal fixture, seeds 1:5, gurobi, in configurations:
%   P       lusolSeed = false, remainingDirections = 'search', sparseBasis = false   (search alone; SC-001 baseline)
%   D       lusolSeed = false, remainingDirections = 'search', sparseBasis = true    (the previous release)
%   S       remainingDirections = 'search'                                           (seed + search)
%   default (seed + pooled completion)
%   milp    remainingDirections = 'milp', seed 1 only                                (opt-in exact mode)
% Writes benchmark.csv and prints a median table. Usage, in a fresh process:
%   matlab -batch "addpath('<this folder>'); benchmark('<tree>')"
addpath(genpath(fullfile(tree, 'src')), '-begin');
changeCobraSolver('gurobi', 'LP', 0);
changeCobraSolver('gurobi', 'MILP', 0);
fprintf('greedyExtremeRayBasis from %s\n', which('greedyExtremeRayBasis'));
source = '/home/rfleming/drive/sbgCloud/projects/variationalKinetics/repo/data/interim/Recon3T_problem_3_fullRankFR.mat';
X = load(source, 'model');
inst(1).name = 'Recon3T_fullRankFR';
inst(1).S = X.model.S(:, X.model.SConsistentRxnBool);
clear X
F = load(fullfile(tree, 'test', 'verifiedTests', 'analysis', 'testTopology', 'greedySparseFixture.mat'));
inst(2).name = 'ecoli_core';
inst(2).S = F.S;
configs = {'P', struct('lusolSeed', false, 'remainingDirections', 'search', 'sparseBasis', false), 1:5; ...
           'D', struct('lusolSeed', false, 'remainingDirections', 'search', 'sparseBasis', true), 1:5; ...
           'S', struct('remainingDirections', 'search'), 1:5; ...
           'default', struct(), 1:5; ...
           'milp', struct('remainingDirections', 'milp'), 1};
rows = {};
for k = 1:numel(inst)
    model = struct('S', inst(k).S, 'SConsistentRxnBool', true(size(inst(k).S, 2), 1));
    for c = 1:size(configs, 1)
        for seed = configs{c, 3}
            param = configs{c, 2};
            param.printLevel = 0;
            param.solver = 'gurobi';
            param.maxTime = 7200;
            param.maxNewBasisTime = 7200;
            rng(seed, 'twister');
            t = tic;
            [Zpos, ~, st] = greedyExtremeRayBasis(model, param);
            elapsed = toc(t);
            rows(end+1, :) = {inst(k).name, configs{c, 1}, seed, st.outcome, size(Zpos, 1), nnz(Zpos), ...
                st.maxRowSupport, elapsed, st.nLPSolves, st.lusolSeedKept, st.raysPooled, st.nMilpSolves, ...
                st.nMilpExchanges, st.globalMinimumCertified, st.residualAbsolute}; %#ok<AGROW>
            fprintf(['%-18s %-8s seed %d: %-9s rays %4d nnz %6d maxSupp %5d time %8.1fs LPs %5d seed %3d ' ...
                'pooled %3d MILPs %4d exch %3d certified %d resid %.1e\n'], rows{end, :});
        end
    end
end
T = cell2table(rows, 'VariableNames', {'instance', 'config', 'seed', 'outcome', 'rays', 'nnz', 'maxSupport', ...
    'time', 'nLP', 'seedKept', 'pooled', 'nMilp', 'milpExchanges', 'certified', 'residual'});
disp(groupsummary(T, {'instance', 'config'}, {'median', 'min', 'max'}, {'nnz', 'time'}))
writetable(T, fullfile(fileparts(mfilename('fullpath')), 'benchmark.csv'));
end
