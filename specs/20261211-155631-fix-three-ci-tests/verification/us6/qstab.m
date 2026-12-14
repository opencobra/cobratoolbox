cd('<repo>'); initCobraToolbox(false);
fileDir = fullfile(pwd,'test','verifiedTests','analysis','testTopology');
sf = load(fullfile(fileDir,'greedySparseFixture.mat'));
Z = null(full(sf.S'))';
Q0 = orth(full(Z')); [R0,~] = qr(full(Z'),0);
for sc = [1e-16 1e-15 1e-14]
  Zp = Z .* (1 + sc*(2*rand(RandStream('twister','Seed',7), size(Z)) - 1));
  Q1 = orth(full(Zp')); [R1,~] = qr(full(Zp'),0);
  fprintf('EXP Z perturbed %g: orth basis moves %.3g (subspace moves %.3g); qr basis moves %.3g\n', sc, max(abs(Q1(:)-Q0(:))), norm(Q1*Q1'-Q0*Q0'), max(abs(R1(:)-R0(:))));
end
