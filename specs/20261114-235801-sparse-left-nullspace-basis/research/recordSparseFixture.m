function recordSparseFixture()
% recordSparseFixture  T002: record the ecoli_core internal S and its exact minimum-weight non-negative
% left nullspace basis weight (exactMinBasis.m) as greedySparseFixture.mat beside testGreedyExtremeRayBasis.
repoRoot = '/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox';
changeCobraSolver('gurobi', 'all', 0);
model = findSExRxnInd(getDistributedModel('ecoli_core_model.mat'));
S = model.S(:, model.SIntRxnBool);
[exactWeight, exactRays, nSupports] = exactMinBasis(S, 1000);
nullity = size(S, 1) - getRankLUSOL(S);
assert(size(exactRays, 1) == nullity, 'exact basis has %d rays, nullity %d', size(exactRays, 1), nullity);
v = ver('MATLAB');
[~, gurobiVersion] = system('gurobi_cl --version 2>/dev/null | head -1');
provenance = struct('script', 'specs/20261114-235801-sparse-left-nullspace-basis/research/recordSparseFixture.m', ...
    'model', 'ecoli_core_model.mat, internal reactions (findSExRxnInd)', 'matlab', v.Version, ...
    'gurobi', strtrim(gurobiVersion), 'nSupportsEnumerated', nSupports, 'recordedUtc', ...
    char(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyy-MM-dd''T''HH:mm:ss''Z''')));
fixture = fullfile(repoRoot, 'test', 'verifiedTests', 'analysis', 'testTopology', 'greedySparseFixture.mat');
save(fixture, 'S', 'exactWeight', 'exactRays', 'provenance');
fprintf('FIXTURE S %d x %d, nullity %d, exactWeight %d, supports %d, saved %s\n', size(S), nullity, ...
    exactWeight, nSupports, fixture);
end
