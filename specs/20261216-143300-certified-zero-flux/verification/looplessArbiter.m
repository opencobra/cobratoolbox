% loopless FBA (MILP) arbiter: can a thermodynamically feasible (loopless) steady state use reaction j?
S = load('ecoli_core_model.mat'); ecoli = S.model;
changeCobraSolver('gurobi', 'MILP', 0);
n = numel(ecoli.rxns);
maxV = nan(n, 1); minV = nan(n, 1);
for j = 1:n
    m = ecoli; m.c(:) = 0; m.c(j) = 1;
    s = optimizeCbModel(m, 'max', 0, 0); if s.stat == 1, maxV(j) = s.f; end
    s = optimizeCbModel(m, 'min', 0, 0); if s.stat == 1, minV(j) = s.f; end
end
feasible = maxV > 1e-6 | minV < -1e-6;
D = load('/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox/specs/20261216-143300-certified-zero-flux/verification/sweep-develop.mat'); F = load('/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox/specs/20261216-143300-certified-zero-flux/verification/sweep-feature.mat');
ud = any(D.T, 2); uf = any(F.T, 2);
fprintf('loopless-feasible reactions: %d of %d\n', nnz(feasible), n);
fprintf('develop reports, loopless infeasible (false positives): %s\n', strjoin(ecoli.rxns(ud & ~feasible)', ', '));
fprintf('feature reports, loopless infeasible (false positives): %s\n', strjoin(ecoli.rxns(uf & ~feasible)', ', '));
fprintf('loopless feasible, never reported by develop: %s\n', strjoin(ecoli.rxns(feasible & ~ud)', ', '));
fprintf('loopless feasible, never reported by feature: %s\n', strjoin(ecoli.rxns(feasible & ~uf)', ', '));
for r = {'FBP', 'PFK', 'THD2', 'NADTRHD', 'ME1', 'PPCK', 'ATPS4r', 'GLUN', 'ENO', 'PGM'}
    j = find(strcmp(ecoli.rxns, r{1}));
    fprintf('  %-8s loopless max %10.4g min %10.4g\n', r{1}, maxV(j), minV(j));
end
save('/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox/specs/20261216-143300-certified-zero-flux/verification/loopless.mat', 'maxV', 'minV', 'feasible');
