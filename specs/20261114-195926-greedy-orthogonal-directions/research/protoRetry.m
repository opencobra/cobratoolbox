function protoRetry(outFile, sched)
% Prototype measurement (not repo code): step schedule plus a sign retry on pure biased draws.
load('/home/rfleming/drive/sbgCloud/projects/variationalKinetics/data/Recon3T/Recon3DModel_301_xomics_input_VK_withL.mat', 'model');
p.internalStoichiometriMatrixLeftNullspace = 1; p.solver = 'gurobi'; p.printLevel = 0;
fid = fopen(outFile, 'w');
fprintf(fid, '# which greedyExtremeRayBasis: %s\n', which('greedyExtremeRayBasis'));
for s = 20261114 + (0:4)
    q = p; q.orthogonalBias = false; rng(s);
    L = greedyExtremeRayBasis(model, q);
    nKeep = floor(0.9*size(L, 1));
    q = p; q.initialBasis = L(1:nKeep, :); q.testHook = struct('biasSchedule', sched);
    rng(s + 1000); t = tic;
    [Lt, ~, st] = greedyExtremeRayBasis(model, q);
    worst = full(max(max(abs(Lt*model.S(:, model.SConsistentRxnBool)), [], 2)));
    fprintf(fid, 'TAIL seed=%d schedule=%s+retry+zerofix outcome=%s rays=%d/%d nLPSolves=%d depRej=%d targeted=%d signRetries=%d biased=%d elapsed=%.1f worst=%.3g target=%.3g nonNeg=%d\n', ...
        s, sched, st.outcome, st.raysFound, st.raysExpected, st.nLPSolves, st.raysRejectedForDependence, ...
        st.nTargetedObjectives, st.nSignRetries, st.nBiasedObjectives, toc(t), worst, st.acceptanceTarget, full(all(Lt(:) >= 0)));
end
fclose(fid);
end
