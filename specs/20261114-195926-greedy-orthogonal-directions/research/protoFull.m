function protoFull(outFile)
% Prototype measurement (not repo code): full Recon3D runs with the zero-objective fix.
load('/home/rfleming/drive/sbgCloud/projects/variationalKinetics/data/Recon3T/Recon3DModel_301_xomics_input_VK_withL.mat', 'model');
p.internalStoichiometriMatrixLeftNullspace = 1; p.solver = 'gurobi'; p.printLevel = 0;
fid = fopen(outFile, 'w');
for sched = {'linear', 'quadratic', 'step'}
    for s = 20261114 + (0:4)
        q = p; q.testHook = struct('biasSchedule', sched{1});
        rng(s); t = tic;
        [L, ~, st] = greedyExtremeRayBasis(model, q);
        worst = full(max(max(abs(L*model.S(:, model.SConsistentRxnBool)), [], 2)));
        fprintf(fid, 'FULL seed=%d schedule=%s outcome=%s rays=%d/%d nLPSolves=%d depRej=%d accRej=%d targeted=%d biased=%d elapsed=%.1f worst=%.3g nonNeg=%d\n', ...
            s, sched{1}, st.outcome, st.raysFound, st.raysExpected, st.nLPSolves, st.raysRejectedForDependence, ...
            st.raysRejectedForAccuracy, st.nTargetedObjectives, st.nBiasedObjectives, toc(t), worst, full(all(L(:) >= 0)));
    end
end
fclose(fid);
end
