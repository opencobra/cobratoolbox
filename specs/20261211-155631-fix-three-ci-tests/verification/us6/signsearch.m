cd('<repo>'); initCobraToolbox(false); changeCobraSolver('gurobi','all',0);
addpath('<scratch>/zpert'); assert(contains(which('greedyExtremeRayBasis'), 'zpert'));
global ZPERT_SCALE QDUMP
ZPERT_SCALE = 0; QDUMP = {};
fileDir = fullfile(pwd,'test','verifiedTests','analysis','testTopology');
sf = load(fullfile(fileDir,'greedySparseFixture.mat'));
m = struct('S', sf.S, 'SConsistentRxnBool', true(size(sf.S,2),1));
rng(1,'twister');
[Zpos,~,st] = greedyExtremeRayBasis(m, struct('printLevel',0,'solver','gurobi','lusolSeed',false,'remainingDirections','search','sparseBasis',false,'compareSolvers',{{'gurobi'}}));
Q = QDUMP{1}{3}; [nVar, d] = size(Q); Zpos = full(Zpos);
ci = [0.13232463223640936 0.07532987557515633 0.056830459032292988 0.11347657233326788 0.11254403163155921 0.060537261392325577 0.12643543883957556 0.11478780712263945 7.3267742503760545];
% replay the random stream of LPs 1 to 5 (one LP per ray)
rng(1,'twister'); U = cell(5,1); R = cell(5,1);
for k = 1:5
  nB = k-1; u = rand(nVar,1);
  if nB >= 2, u(any(Zpos(1:nB,:) ~= 0, 1)) = 0; end
  U{k} = u; if nB > 0, R{k} = randn(d,1); end
end
digest = @(o) sprintf('%.17g|', o(1:8));
best = inf(1,2); local = [];
for p = 0:2^d-1
  s = 1 - 2*double(bitget(p, 1:d));
  Qs = Q.*s; o = cell(5,1);
  for k = 2:5
    nB = k-1; C = Zpos(1:nB,:)*Qs; [Qc,~] = qr(C',0); r = R{k} - Qc*(Qc'*R{k});
    g = Qs*(r/norm(r)); h = g - min(0, min(g)); h = h/norm(h);
    o{k} = (1 - nB/d)*U{k}/norm(U{k}) + (nB/d)*h;
  end
  if p == 0
    for k = 1:5
      if k == 1, ok = U{1}; else, ok = o{k}; end
      fprintf('EXP replay LP%d vs recorded: %s\n', k, mat2str(strcmp([digest(ok) sprintf(' n=%d sum=%.17g', nVar, sum(ok))], st.pairedComparison(k).objectiveHash)));
    end
  end
  dist = max(abs([o{5}(1:8)' sum(o{5})] - ci));
  if dist < best(1), best = [dist p]; end
end
s = 1 - 2*double(bitget(best(2), 1:d));
fprintf('EXP closest sign pattern to CI LP5: max difference %.3g, columns flipped %s\n', best(1), mat2str(find(s < 0)));
