function benchmarkBias(outDir)
% T014 (feature 20261114-195926-greedy-orthogonal-directions): Recon3D benchmark of the
% orthogonal bias, for SC-001 (tail LP solves), SC-002 (tight budget), SC-003 (accuracy and
% non-negativity) and SC-006 (overhead per draw against the LP time). Seeds 20261114-20261118,
% gurobi. The bias-off runs are the function before the feature, bit-for-bit (SC-004).
load('/home/rfleming/drive/sbgCloud/projects/variationalKinetics/data/Recon3T/Recon3DModel_301_xomics_input_VK_withL.mat', 'model');
Sint = model.S(:, model.SConsistentRxnBool);
p.internalStoichiometriMatrixLeftNullspace = 1;
p.solver = 'gurobi';
p.printLevel = 0;
seeds = 20261114 + (0:4);
fid = fopen(fullfile(outDir, 'benchmark.txt'), 'w');
fprintf(fid, '# benchmarkBias, %s\n', version);

% full and tail runs, bias off and on
for s = seeds
    for biasOn = [false, true]
        q = p;
        q.orthogonalBias = biasOn;
        rng(s);
        t = tic;
        [L, ~, st] = greedyExtremeRayBasis(model, q);
        logRun(fid, 'FULL', s, biasOn, NaN, st, toc(t), L, Sint);
        if ~biasOn
            Loff = L;
        end
    end
    nKeep = floor(0.9*size(Loff, 1));
    for biasOn = [false, true]
        q = p;
        q.orthogonalBias = biasOn;
        q.initialBasis = Loff(1:nKeep, :);
        rng(s + 1000);
        t = tic;
        [L, ~, st] = greedyExtremeRayBasis(model, q);
        logRun(fid, 'TAIL', s, biasOn, NaN, st, toc(t), L, Sint);
    end
end

% tight budget: the loosest maxNewBasisTime at which the unbiased search restarts in at least
% 3 of 5 seeds (budgets 2 to 0.25 s gave 0 or 2 of 5 on the unmodified function, T002), then
% the biased search under the same budget
q = p;
q.maxTime = 180;
chosen = NaN;
for b = [0.2, 0.15, 0.1, 0.07, 0.05]
    q.maxNewBasisTime = b;
    q.orthogonalBias = false;
    nRestarted = 0;
    for s = seeds
        rng(s);
        t = tic;
        [L, ~, st] = greedyExtremeRayBasis(model, q);
        logRun(fid, 'BUDGET', s, false, b, st, toc(t), L, Sint);
        nRestarted = nRestarted + (st.nRestarts > 0);
    end
    fprintf(fid, 'BUDGET %g bias=off restarted in %d of 5\n', b, nRestarted);
    if nRestarted >= 3
        chosen = b;
        break
    end
end
fprintf(fid, 'CHOSEN maxNewBasisTime = %g\n', chosen);
if ~isnan(chosen)
    q.maxNewBasisTime = chosen;
    q.orthogonalBias = true;
    for s = seeds
        rng(s);
        t = tic;
        [L, ~, st] = greedyExtremeRayBasis(model, q);
        logRun(fid, 'BUDGET', s, true, chosen, st, toc(t), L, Sint);
    end
end

% overhead per draw against the LP time, from the profiler on one biased full run
q = p;
rng(seeds(1));
profile clear
profile on
greedyExtremeRayBasis(model, q);
profile off
info = profile('info');
names = {info.FunctionTable.FunctionName};
for f = {'greedyExtremeRayBasis>initOrthogonalBias', 'greedyExtremeRayBasis>biasedObjective', ...
        'greedyExtremeRayBasis>appendHeldCoordinates', 'greedyExtremeRayBasis>heldCoordinates', ...
        'findExtremePool'}
    k = find(strcmp(names, f{1}), 1);
    if isempty(k)
        fprintf(fid, 'PROFILE %s not called\n', f{1});
    else
        e = info.FunctionTable(k);
        fprintf(fid, 'PROFILE %s calls=%d total=%.3f s per call=%.4f s\n', f{1}, e.NumCalls, ...
            e.TotalTime, e.TotalTime/e.NumCalls);
    end
end
fclose(fid);
end


function logRun(fid, kind, seed, biasOn, budget, st, elapsed, L, Sint)
% One line per run, with the accuracy and non-negativity of the returned basis (SC-003).
worst = full(max([0; max(abs(L*Sint), [], 2)]));
fprintf(fid, ['%s seed=%d bias=%d budget=%g outcome=%s rays=%d/%d nLPSolves=%d depRej=%d ' ...
    'accRej=%d targeted=%d biased=%d restarts=%d timedOut=%d elapsed=%.1f worst=%.3g ' ...
    'target=%.3g nonNeg=%d\n'], kind, seed, biasOn, budget, st.outcome, st.raysFound, ...
    st.raysExpected, st.nLPSolves, st.raysRejectedForDependence, st.raysRejectedForAccuracy, ...
    st.nTargetedObjectives, st.nBiasedObjectives, st.nRestarts, st.timedOut, elapsed, worst, ...
    st.acceptanceTarget, full(all(L(:) >= 0)));
end
