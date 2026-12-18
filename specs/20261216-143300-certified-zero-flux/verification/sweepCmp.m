D = load('/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox/specs/20261216-143300-certified-zero-flux/verification/sweep-develop.mat'); F = load('/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox/specs/20261216-143300-certified-zero-flux/verification/sweep-feature.mat');
ud = any(D.T, 2); uf = any(F.T, 2);
fprintf('only develop: %s\n', strjoin(D.rxns(ud & ~uf)', ', '));
fprintf('only feature: %s\n', strjoin(D.rxns(uf & ~ud)', ', '));
fprintf('never: %s\n', strjoin(D.rxns(~ud & ~uf)', ', '));
fd = sum(D.T, 2); ff = sum(F.T, 2);
fprintf('per-reaction hit counts (develop/feature, of 10):\n');
for j = find(fd ~= ff)'
    fprintf('  %-28s %2d %2d\n', D.rxns{j}, fd(j), ff(j));
end
