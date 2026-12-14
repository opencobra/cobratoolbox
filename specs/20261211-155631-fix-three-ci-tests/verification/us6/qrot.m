cd('<repo>'); initCobraToolbox(false); changeCobraSolver('gurobi','all',0);
addpath('<scratch>/qrot'); assert(contains(which('greedyExtremeRayBasis'), 'qrot'));
global QROT_SEED ZEROTINY
fileDir = fullfile(pwd,'test','verifiedTests','analysis','testTopology');
sf = load(fullfile(fileDir,'greedySparseFixture.mat'));
m = struct('S', sf.S, 'SConsistentRxnBool', true(size(sf.S,2),1));
ref = load(fullfile(fileDir,'greedyReproductionReference.mat'));
E = ref.ecoli.P; tol = 1e-12*max(1,full(max(abs(E.Zpos(:)))));
opt = struct('printLevel',0,'solver','gurobi','lusolSeed',false,'remainingDirections','search','sparseBasis',false,'compareSolvers',{{'gurobi'}});
% tiny entries in the reference and in this run's first rays
for k = 1:size(E.Zpos,1)
  r = full(E.Zpos(k,:)); fprintf('EXP ref ray %d: tiny nonzero (0<|x|<=1e-12) %d, nnz %d\n', k, nnz(r~=0 & abs(r)<=1e-12), nnz(r));
end
cases = [0 0; 1 0; 2 0; 3 0; 4 0; 5 0; 6 0; 7 0; 8 0; 0 1e-15; 0 1e-12];
for i = 1:size(cases,1)
  QROT_SEED = cases(i,1); ZEROTINY = cases(i,2); rng(1,'twister');
  [Zpos,~,st] = greedyExtremeRayBasis(m, opt);
  d = abs(Zpos-E.Zpos); rowsDiff = find(any(d>tol,2) | any(xor(abs(Zpos)>tol,abs(E.Zpos)>tol),2));
  first = 0; if ~isempty(rowsDiff), first = rowsDiff(1); end
  pc = st.pairedComparison; mask = [pc.supportMaskCount];
  fprintf('EXP Qrot %d zeroTiny %g: rays %d LPs %d, rows differ %d, first %d, maxdiff %.3g, mask counts %s, LP1 sum %s, LP5 %s\n', ...
    cases(i,1), cases(i,2), st.raysFound, st.nLPSolves, numel(rowsDiff), first, full(max(d(:))), mat2str(mask), ...
    regexprep(pc(1).objectiveHash,'.*sum=',''), pc(min(5,end)).objectiveHash(1:min(40,end)));
end
