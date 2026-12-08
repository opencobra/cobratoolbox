function benchmarkSparse(which_, seeds, maxTime)
% benchmarkSparse  T013 (quickstart 4-5). 'recon3d': aim off and on (defaults), per seed.
% 'harvey': the prepared Harvey instance (research R0), aim on with the defaults, against the
% T001 baseline (harveyBaseline.m, aim off). One BENCH line per run.
root = '/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox/results/20261114-sparse-left-nullspace-basis';
changeCobraSolver('gurobi', 'all', 0);
switch which_
    case 'recon3d'
        L = load(['/home/rfleming/drive/sbgCloud/projects/variationalKinetics/data/Recon3T/' ...
            'Recon3DModel_301_xomics_input_VK_withL.mat'], 'model');
        S = L.model.S(:, L.model.SConsistentRxnBool);
        model = struct('S', S, 'SConsistentRxnBool', true(size(S, 2), 1));
        for seed = seeds
            for aim = [false true]
                rng(seed, 'twister');
                t = tic;
                [Zpos, ~, st] = greedyExtremeRayBasis(model, struct('printLevel', 0, 'sparseBasis', aim));
                report('RECON3D', aim, seed, Zpos, st, toc(t));
            end
        end
    case 'harvey'
        L = load(fullfile(root, 'cache', 'harveyPreparedN.mat'), 'model');
        for seed = seeds
            param = struct('internalStoichiometriMatrixLeftNullspace', 1, 'solver', 'gurobi', ...
                'printLevel', 2, 'maxTime', maxTime, 'checkpointFile', ...
                fullfile(root, 'research', sprintf('harveyCheckpoint_sparse_%d.mat', seed)));
            rng(seed, 'twister');
            t = tic;
            [Zpos, ~, st] = greedyExtremeRayBasis(L.model, param);
            elapsed = toc(t);
            report('HARVEY', true, seed, Zpos, st, elapsed);
            save(fullfile(root, 'research', sprintf('harveyBasis_sparse_%d.mat', seed)), 'Zpos', 'st', ...
                'elapsed', '-v7.3');
        end
end
end

function report(label, aim, seed, Zpos, st, elapsed)
rowSupport = full(sum(Zpos ~= 0, 2));
fprintf(['BENCH %s aim=%d seed=%d outcome=%s reason=%s shortfall=%s sparse=%s rays=%d/%d nnz=%d ' ...
    'maxRow=%d medianRow=%g nLP=%d anchored=%d exch=%d elapsed=%.1f worst=%.3g target=%.3g ' ...
    'nonNeg=%d\n'], label, aim, seed, st.outcome, st.terminationReason, st.shortfallKind, ...
    st.sparseBasis, st.raysFound, st.raysExpected, sum(rowSupport), max([0; rowSupport]), ...
    median(rowSupport), st.nLPSolves, st.nAnchoredObjectives, st.nExchanges, elapsed, ...
    full(st.residualAbsolute), st.acceptanceTarget, full(all(Zpos(:) >= 0)));
end
