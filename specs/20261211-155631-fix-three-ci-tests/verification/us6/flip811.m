cd('<repo>'); initCobraToolbox(false); changeCobraSolver('gurobi','all',0);
addpath('<scratch>/qrot'); assert(contains(which('greedyExtremeRayBasis'), 'qrot'));
global QROT_SEED ZEROTINY QSIGN
QROT_SEED = 0; ZEROTINY = 0; QSIGN = ones(11,1); QSIGN([8 11]) = -1;
fileDir = fullfile(pwd,'test','verifiedTests','analysis','testTopology');
sf = load(fullfile(fileDir,'greedySparseFixture.mat'));
m = struct('S', sf.S, 'SConsistentRxnBool', true(size(sf.S,2),1));
ref = load(fullfile(fileDir,'greedyReproductionReference.mat'));
E = ref.ecoli.P; tol = 1e-12*max(1,full(max(abs(E.Zpos(:)))));
rng(1,'twister');
[Zpos,~,st] = greedyExtremeRayBasis(m, struct('printLevel',0,'solver','gurobi','lusolSeed',false,'remainingDirections','search','sparseBasis',false,'compareSolvers',{{'gurobi'}}));
d = abs(Zpos-E.Zpos); rowsDiff = find(any(d>tol,2));
fprintf('EXP flip 8,11: rays %d LPs %d | supportOnlyOne %d rows %d maxdiff %.3g first %d\n', st.raysFound, st.nLPSolves, full(nnz(xor(abs(Zpos)>tol,abs(E.Zpos)>tol))), numel(rowsDiff), full(max(d(:))), rowsDiff(1));
fprintf('EXP LP5 %s\n', st.pairedComparison(5).objectiveHash);
r5 = full(Zpos(5,:)); k = find(r5); fprintf('EXP ray5 %s\n', strjoin(arrayfun(@(i) sprintf('%d:%.6g', i, r5(i)), k, 'UniformOutput', false), ' '));
