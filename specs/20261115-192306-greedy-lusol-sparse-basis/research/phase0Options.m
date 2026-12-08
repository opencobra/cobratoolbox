% Phase 0 options benchmark (research only). Remaining-direction options of protoRemaining on Recon3T fullRankFR
% and ecoli_core, seeds 1..5, gurobi. Compare with phase0Baseline.csv (P, S, D, DS).
recon3tFile = '/home/rfleming/drive/sbgCloud/projects/variationalKinetics/repo/data/interim/Recon3T_problem_3_fullRankFR.mat';
X = load(recon3tFile, 'model');
inst(1).name = 'Recon3T_fullRankFR'; inst(1).N = X.model.S(:, X.model.SConsistentRxnBool); clear X
here = fileparts(mfilename('fullpath'));
F = load(fullfile(here, '..', '..', '..', 'test', 'verifiedTests', 'analysis', 'testTopology', 'greedySparseFixture.mat'));
inst(2).name = 'ecoli_core'; inst(2).N = F.S;
opts = {{'b',5,0}, {'c',5,0}, {'d',5,0}, {'g',10,0}, {'g',20,0}, {'g',10,50}, {'g',20,100}, {'h',10,0}};
rows = {};
for k = 1:numel(inst)
    for o = 1:numel(opts)
        for s = 1:5
            op = opts{o};
            try
                R = protoRemaining(inst(k).N, op{1}, s, op{2}, op{3});
                rows(end+1, :) = {inst(k).name, sprintf('%s K%d X%d', op{:}), s, R.complete, R.rays, R.nnz, R.nnzRemaining, R.maxSupport, R.time, R.nLP, R.residual}; %#ok<SAGROW>
                fprintf('%-18s %-12s seed %d: complete %d nnz %6d (rem %6d) maxSupp %5d time %7.1fs LPs %5d resid %.1e\n', rows{end, :});
                if s == 1
                    % end-to-end: the basis must pass greedyExtremeRayBasis's own acceptance as a supplied basis
                    mm = struct('S', inst(k).N, 'SConsistentRxnBool', true(size(inst(k).N, 2), 1));
                    [~, ~, st] = greedyExtremeRayBasis(mm, struct('printLevel', 0, 'initialBasis', R.Zpos, 'sparseBasis', false));
                    fprintf('    acceptance via initialBasis: outcome %s kept %d dependent %d rejected %d (target %.2e) LPs %d\n', ...
                        st.outcome, st.initialBasisKept, st.initialBasisDependent, st.initialBasisRejected, st.acceptanceTarget, st.nLPSolves);
                end
            catch ME
                fprintf('%-18s %s seed %d: ERROR %s\n', inst(k).name, op{1}, s, ME.message);
            end
        end
    end
end
T = cell2table(rows, 'VariableNames', {'instance','option','seed','complete','rays','nnz','nnzRemaining','maxSupport','time','nLP','residual'});
disp(groupsummary(T, {'instance','option'}, 'median', {'nnz','maxSupport','time','nLP'}))
writetable(T, fullfile(here, 'phase0Options.csv'));
