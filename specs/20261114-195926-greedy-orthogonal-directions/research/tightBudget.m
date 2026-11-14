function tightBudget(outDir, budgets, outName)
% T002 (feature 20261114-195926-greedy-orthogonal-directions): find a maxNewBasisTime at which the
% UNMODIFIED greedyExtremeRayBasis restarts on Recon3D in at least 3 of 5 seeds (SC-002). Each
% budget is tried on 5 seeds, from the loosest down; it stops at the first budget that qualifies.
% maxTime caps each run, because a budget below the time of one stall can restart forever.
load('/home/rfleming/drive/sbgCloud/projects/variationalKinetics/data/Recon3T/Recon3DModel_301_xomics_input_VK_withL.mat', 'model');
p.internalStoichiometriMatrixLeftNullspace = 1;
p.solver = 'gurobi';
p.printLevel = 0;
p.maxTime = 180;
if ~exist('budgets', 'var') || isempty(budgets)
    budgets = [2, 1, 0.6, 0.4, 0.25];
end
seeds = 20261114 + (0:4);
if ~exist('outName', 'var') || isempty(outName)
    outName = 'tight-budget.txt';
end
fid = fopen(fullfile(outDir, outName), 'w');
fprintf(fid, '# tightBudget, %s, maxTime %g s\n', version, p.maxTime);
for b = budgets
    p.maxNewBasisTime = b;
    nRestarted = 0;
    for s = seeds
        rng(s);
        t = tic;
        [~, ~, st] = greedyExtremeRayBasis(model, p);
        el = toc(t);
        nRestarted = nRestarted + (st.nRestarts > 0);
        fprintf(fid, 'budget=%g seed=%d outcome=%s rays=%d/%d restarts=%d timedOut=%d nLPSolves=%d elapsed=%.1f\n', ...
            b, s, st.outcome, st.raysFound, st.raysExpected, st.nRestarts, st.timedOut, st.nLPSolves, el);
    end
    fprintf(fid, 'BUDGET %g: restarted in %d of %d seeds\n', b, nRestarted, numel(seeds));
    if nRestarted >= 3
        fprintf(fid, 'CHOSEN maxNewBasisTime = %g\n', b);
        break
    end
end
fclose(fid);
end
