cd('<repo>'); initCobraToolbox(false); changeCobraSolver('gurobi','all',0);
addpath('<scratch>/qrot'); assert(contains(which('greedyExtremeRayBasis'), 'qrot'));
global QROT_SEED ZEROTINY QSIGN
QROT_SEED = 0; ZEROTINY = 0;
ciLP5 = '0.13232463223640936|0.07532987557515633|0.056830459032292988|0.11347657233326788|0.11254403163155921|0.060537261392325577|0.12643543883957556|0.11478780712263945| n=72 sum=7.3267742503760545';
fileDir = fullfile(pwd,'test','verifiedTests','analysis','testTopology');
sf = load(fullfile(fileDir,'greedySparseFixture.mat'));
m = struct('S', sf.S, 'SConsistentRxnBool', true(size(sf.S,2),1));
ref = load(fullfile(fileDir,'greedyReproductionReference.mat'));
E = ref.ecoli.P; tol = 1e-12*max(1,full(max(abs(E.Zpos(:)))));
base = struct('printLevel',0,'solver','gurobi','lusolSeed',false,'remainingDirections','search','sparseBasis',false,'compareSolvers',{{'gurobi'}});
runs = {};
noLusol = base; noLusol.testHook = struct('lusolUnavailable', true); runs(end+1,:) = {'no LUSOL', noLusol, []};
for j = 0:11
  s = ones(11,1); if j > 0, s(j) = -1; end
  runs(end+1,:) = {sprintf('flip column %d', j), base, s};
end
runs(end+1,:) = {'flip all', base, -ones(11,1)};
for i = 1:size(runs,1)
  QSIGN = runs{i,3}; rng(1,'twister');
  [Zpos,~,st] = greedyExtremeRayBasis(m, runs{i,2});
  d = abs(Zpos-E.Zpos); rowsDiff = find(any(d>tol,2) | any(xor(abs(Zpos)>tol,abs(E.Zpos)>tol),2));
  first = 0; if ~isempty(rowsDiff), first = rowsDiff(1); end
  pc = st.pairedComparison; h5 = ''; if numel(pc) >= 5, h5 = pc(5).objectiveHash; end
  fprintf('EXP %s: rays %d LPs %d rows differ %d first %d maxdiff %.3g supportOnlyOne %d | LP5 equals CI %d | LP5 sum %s\n', runs{i,1}, st.raysFound, st.nLPSolves, ...
    numel(rowsDiff), first, full(max(d(:))), full(nnz(xor(abs(Zpos)>tol,abs(E.Zpos)>tol))), strcmp(h5, ciLP5), regexprep(h5,'.*sum=',''));
end
