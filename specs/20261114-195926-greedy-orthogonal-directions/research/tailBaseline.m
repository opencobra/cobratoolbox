function tailBaseline(outDir)
% Plan-phase research (R1): how much of greedyExtremeRayBasis's work on Recon3D is in its last rays?
% Full runs over 5 seeds, then tail runs: supply the first 90% of a complete basis as initialBasis and
% count the LP solves needed for the remaining 10%.
cd('/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox');
load('/home/rfleming/drive/sbgCloud/projects/variationalKinetics/data/Recon3T/Recon3DModel_301_xomics_input_VK_withL.mat', 'model');
p.internalStoichiometriMatrixLeftNullspace = 1; p.solver = 'gurobi'; p.printLevel = 0;
seeds = 20261114 + (0:4);
fid = fopen(fullfile(outDir, 'tail-baseline.txt'), 'w');
fprintf(fid, '# greedyExtremeRayBasis on Recon3D (develop bb0bdafd9), gurobi, %s\n', version);
for s = seeds
    rng(s);
    t = tic; [L, ~, st] = greedyExtremeRayBasis(model, p); el = toc(t);
    fprintf(fid, 'FULL seed=%d outcome=%s rays=%d/%d nLPSolves=%d accRej=%d depRej=%d targeted=%d escalations=%d restarts=%d elapsed=%.1f\n', ...
        s, st.outcome, st.raysFound, st.raysExpected, st.nLPSolves, st.raysRejectedForAccuracy, ...
        st.raysRejectedForDependence, st.nTargetedObjectives, st.nStallEscalations, st.nRestarts, el);
    nKeep = floor(0.9*size(L,1));
    q = p; q.initialBasis = L(1:nKeep, :);
    rng(s + 1000);
    t = tic; [~, ~, st2] = greedyExtremeRayBasis(model, q); el2 = toc(t);
    fprintf(fid, 'TAIL seed=%d kept=%d outcome=%s rays=%d/%d nLPSolves=%d accRej=%d depRej=%d targeted=%d escalations=%d elapsed=%.1f\n', ...
        s, nKeep, st2.outcome, st2.raysFound, st2.raysExpected, st2.nLPSolves, st2.raysRejectedForAccuracy, ...
        st2.raysRejectedForDependence, st2.nTargetedObjectives, st2.nStallEscalations, el2);
end
fclose(fid);
end
