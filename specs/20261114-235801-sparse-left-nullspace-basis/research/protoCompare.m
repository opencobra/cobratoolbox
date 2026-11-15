function protoCompare(modelName, seeds)
% protoCompare  Research (plan phase): basis weight of the current greedyExtremeRayBasis against
% the protoSparse variants, and, on small fixtures, the exact minimum.
switch modelName
    case 'ecoli'
        model = getDistributedModel('ecoli_core_model.mat');
        model = findSExRxnInd(model);
        S = model.S(:, model.SIntRxnBool);
    case 'recon3d'
        L = load('/home/rfleming/drive/sbgCloud/projects/variationalKinetics/data/Recon3T/Recon3DModel_301_xomics_input_VK_withL.mat', 'model');
        S = L.model.S(:, L.model.SConsistentRxnBool);
    case 'dopa'
        L = load(fullfile(fileparts(which('initCobraToolbox')), 'papers', '2023_iDopaNeuro', 'models', 'iDopaNeuroC.mat'));
        f = fieldnames(L); model = L.(f{1});
        S = model.S(:, model.SConsistentRxnBool);
end
fprintf('MODEL %s S %d x %d\n', modelName, size(S, 1), size(S, 2));
base = struct('S', S, 'SConsistentRxnBool', true(size(S, 2), 1));
p = struct('internalStoichiometriMatrixLeftNullspace', 1, 'solver', 'gurobi', 'printLevel', 0);
changeCobraSolver('gurobi', 'all', 0);
if size(S, 1) <= 100
    t = tic; [w, ~, ns] = exactMinBasis(S, 5000);
    fprintf('EXACT %s weight=%d supports=%d (%.1f s)\n', modelName, w, ns, toc(t));
end
for s = seeds
    rng(s, 'twister'); t = tic;
    [Z, ~, st] = greedyExtremeRayBasis(base, p);
    rs = full(sum(Z ~= 0, 2));
    fprintf('CURRENT %s seed=%d rays=%d/%d nnz=%d maxRow=%d nLP=%d elapsed=%.1f\n', modelName, s, ...
        st.raysFound, st.raysExpected, sum(rs), max(rs), st.nLPSolves, toc(t));
    target = st.acceptanceTarget;
    variants = {struct('poolSize', 1, 'anchorOrder', 'random', 'reweight', 0), ...
        struct('poolSize', 20, 'anchorOrder', 'random', 'reweight', 0), ...
        struct('poolSize', 100, 'anchorOrder', 'random', 'reweight', 0)};
    for v = 1:numel(variants)
        o = variants{v}; o.seed = s; o.acceptanceTarget = target;
        r = protoSparse(S, o);
        fprintf(['PROTO %s seed=%d pool=%d order=%s reweight=%d rays=%d/%d nnz=%d maxRow=%d nLP=%d ', ...
            'accRej=%d dep=%d phaseB=%d elapsed=%.1f worst=%.3g nonNeg=%d\n'], modelName, s, o.poolSize, ...
            o.anchorOrder, o.reweight, r.rays, r.expected, r.nnz, r.maxRow, r.nLP, r.nAccuracyReject, ...
            r.nDependent, r.nPhaseB, r.elapsed, r.worst, r.nonNeg);
    end
end
end
