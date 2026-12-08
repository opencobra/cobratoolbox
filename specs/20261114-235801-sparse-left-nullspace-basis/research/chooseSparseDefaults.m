function chooseSparseDefaults(modelName, seeds, poolSizes, thresholds)
% chooseSparseDefaults  T010: compare candidate pool sizes (and exchange thresholds) of the
% sparsest basis aim, with the exchange pass on, against the aim off. One line per run:
% weight nnz(Zpos), largest row, LP solves, anchored LPs, exchanges, wall time, outcome.
% thresholds: [] uses the default (median support + 1); NaN in the list also means the default.
changeCobraSolver('gurobi', 'all', 0);
switch modelName
    case 'ecoli'
        F = load(fullfile(fileparts(which('testGreedyExtremeRayBasis')), 'greedySparseFixture.mat'));
        S = F.S;
    case 'recon3d'
        L = load(['/home/rfleming/drive/sbgCloud/projects/variationalKinetics/data/Recon3T/' ...
            'Recon3DModel_301_xomics_input_VK_withL.mat'], 'model');
        S = L.model.S(:, L.model.SConsistentRxnBool);
end
model = struct('S', S, 'SConsistentRxnBool', true(size(S, 2), 1));
d = size(S, 1) - getRankLUSOL(S);
if isempty(thresholds)
    thresholds = NaN;
end
for seed = seeds
    rng(seed, 'twister');
    t = tic;
    [Zpos, ~, st] = greedyExtremeRayBasis(model, struct('printLevel', 0, 'sparseBasis', false));
    report(modelName, 'off', NaN, NaN, seed, Zpos, st, toc(t));
    for pool = poolSizes
        if pool == 0
            pool = max(1, round(d/10)); %#ok<FXSET>
        end
        for thr = thresholds
            hook = struct('sparsePoolSize', pool);
            if ~isnan(thr)
                hook.sparseExchangeThreshold = thr;
            end
            rng(seed, 'twister');
            t = tic;
            [Zpos, ~, st] = greedyExtremeRayBasis(model, struct('printLevel', 0, 'testHook', hook));
            report(modelName, 'on', pool, thr, seed, Zpos, st, toc(t));
        end
    end
end
end

function report(modelName, aim, pool, thr, seed, Zpos, st, elapsed)
fprintf(['VARIANT model=%s aim=%s pool=%g thr=%g seed=%d outcome=%s rays=%d/%d nnz=%d maxRow=%d ' ...
    'nLP=%d anchored=%d exch=%d elapsed=%.1f worst=%.3g target=%.3g nonNeg=%d\n'], modelName, aim, pool, ...
    thr, seed, st.outcome, st.raysFound, st.raysExpected, nnz(Zpos), full(max(sum(Zpos ~= 0, 2))), ...
    st.nLPSolves, st.nAnchoredObjectives, st.nExchanges, elapsed, full(st.residualAbsolute), ...
    st.acceptanceTarget, full(all(Zpos(:) >= 0)));
end
