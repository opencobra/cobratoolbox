cd('<repo>'); initCobraToolbox(false); changeCobraSolver('gurobi','all',0);
addpath('<scratch>/zpert'); assert(contains(which('greedyExtremeRayBasis'), 'zpert'));
global ZPERT_SCALE QDUMP
QDUMP = {};
fileDir = fullfile(pwd,'test','verifiedTests','analysis','testTopology');
sf = load(fullfile(fileDir,'greedySparseFixture.mat'));
m = struct('S', sf.S, 'SConsistentRxnBool', true(size(sf.S,2),1));
for sc = [0 1e-15]
  ZPERT_SCALE = sc; rng(1,'twister');
  greedyExtremeRayBasis(m, struct('printLevel',0,'solver','gurobi','lusolSeed',false,'remainingDirections','search','sparseBasis',false));
end
Zn = null(full(sf.S'))';
fprintf('EXP Z in function %s, class %s, |Z - null(S'')''| %.3g, |Zbias-Z| %.3g\n', mat2str(size(QDUMP{1}{1})), class(QDUMP{1}{1}), max(abs(full(QDUMP{1}{1}(:))-Zn(:))), max(abs(full(QDUMP{2}{2}(:)-QDUMP{2}{1}(:)))));
fprintf('EXP biasQ %s; perturbed run moves biasQ by %.3g\n', mat2str(size(QDUMP{1}{3})), max(abs(QDUMP{2}{3}(:)-QDUMP{1}{3}(:))));
