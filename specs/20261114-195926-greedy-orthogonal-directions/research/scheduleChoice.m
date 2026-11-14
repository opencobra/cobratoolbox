function scheduleChoice(outDir)
% T011 (feature 20261114-195926-greedy-orthogonal-directions): choose the schedule of the
% orthogonal bias weight by the median LP solves of the Recon3D tail (research.md R1, R3).
% For each seed: one full run with the bias OFF gives the basis whose first 90% is supplied
% as param.initialBasis; then the tail is completed with the bias off and with each schedule,
% from the same seed. The full bias-off run also re-checks R1 (same seeds, same counts).
load('/home/rfleming/drive/sbgCloud/projects/variationalKinetics/data/Recon3T/Recon3DModel_301_xomics_input_VK_withL.mat', 'model');
p.internalStoichiometriMatrixLeftNullspace = 1;
p.solver = 'gurobi';
p.printLevel = 0;
seeds = 20261114 + (0:4);
variants = {'off', 'linear', 'quadratic', 'step'};
fid = fopen(fullfile(outDir, 'schedule-choice.txt'), 'w');
fprintf(fid, '# scheduleChoice, %s\n', version);
for s = seeds
    q = p;
    q.orthogonalBias = false;
    rng(s);
    t = tic;
    [L, ~, st] = greedyExtremeRayBasis(model, q);
    fprintf(fid, 'FULL seed=%d bias=off outcome=%s rays=%d/%d nLPSolves=%d elapsed=%.1f\n', ...
        s, st.outcome, st.raysFound, st.raysExpected, st.nLPSolves, toc(t));
    nKeep = floor(0.9*size(L, 1));
    for v = 1:numel(variants)
        q = p;
        q.initialBasis = L(1:nKeep, :);
        if strcmp(variants{v}, 'off')
            q.orthogonalBias = false;
        else
            q.testHook = struct('biasSchedule', variants{v});
        end
        rng(s + 1000);
        t = tic;
        [Lt, ~, st] = greedyExtremeRayBasis(model, q);
        el = toc(t);
        worst = full(max(max(abs(Lt*model.S(:, model.SConsistentRxnBool)), [], 2)));
        fprintf(fid, ['TAIL seed=%d schedule=%s outcome=%s rays=%d/%d nLPSolves=%d depRej=%d ' ...
            'accRej=%d targeted=%d biased=%d elapsed=%.1f worstResidual=%.3g target=%.3g nonNeg=%d\n'], ...
            s, variants{v}, st.outcome, st.raysFound, st.raysExpected, st.nLPSolves, ...
            st.raysRejectedForDependence, st.raysRejectedForAccuracy, st.nTargetedObjectives, ...
            st.nBiasedObjectives, el, worst, st.acceptanceTarget, full(all(Lt(:) >= 0)));
    end
end
fclose(fid);
end
