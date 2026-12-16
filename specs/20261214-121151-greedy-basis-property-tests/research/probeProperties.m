% probeProperties: for each configuration the greedy tests compare with a stored basis, run it as the
% test does and report the property verdicts the feature will assert instead (checkNullspaceBasis,
% minimum entry, extremality of every ray), the cost of a second identically seeded run, and whether
% the two runs agree bit for bit. Research for plan.md (feature 20261214-121151); not a test.
testDir = fullfile(fileparts(which('initCobraToolbox')), 'test', 'verifiedTests', 'analysis', 'testTopology');
prev = struct('lusolSeed', false, 'remainingDirections', 'search', 'sparseBasis', true);
cases = {};

ecoli = getDistributedModel('ecoli_core_model.mat');
fixture = load(fullfile(testDir, 'greedyBiasOffBaseline.mat'));
for k = 1:numel(fixture.baseline)
    b = fixture.baseline(k);
    if strcmp(b.leftRight, 'left')
        m = struct('S', ecoli.S, 'SConsistentRxnBool', true(size(ecoli.S, 2), 1));
    else
        m = struct('S', ecoli.S', 'SConsistentRxnBool', true(size(ecoli.S, 1), 1));
    end
    p = struct('printLevel', 0, 'maxNewBasisTime', 60, 'solver', 'gurobi', 'leftRight', b.leftRight, ...
        'orthogonalBias', false, 'sparseBasis', false);
    for f = fieldnames(prev)'
        if ~isfield(p, f{1}), p.(f{1}) = prev.(f{1}); end
    end
    cases(end + 1, :) = {['biasOff ' b.name], m, p, b.seed}; %#ok<SAGROW>
end

sf = load(fullfile(testDir, 'greedySparseFixture.mat'));
sparseModel = struct('S', sf.S, 'SConsistentRxnBool', true(size(sf.S, 2), 1));
for config = {'P', 'D'}
    p = struct('printLevel', 0, 'solver', 'gurobi', 'lusolSeed', false, ...
        'remainingDirections', 'search', 'sparseBasis', strcmp(config{1}, 'D'));
    cases(end + 1, :) = {['repro ecoli ' config{1}], sparseModel, p, 1}; %#ok<SAGROW>
    pr = p; pr.leftRight = 'right';
    cases(end + 1, :) = {['repro ecoli ' config{1} ' right(S'')'], ...
        struct('S', sf.S', 'SConsistentRxnBool', true(size(sf.S, 1), 1)), pr, 1}; %#ok<SAGROW>
end

dopaFile = fullfile(fileparts(which('initCobraToolbox')), 'papers', '2023_iDopaNeuro', 'models', 'iDopaNeuroC.mat');
if isfile(dopaFile)
    loaded = load(dopaFile);
    S = loaded.iDopaNeuroC.S(:, loaded.iDopaNeuroC.SConsistentRxnBool);
    dopa = struct('S', S, 'SConsistentRxnBool', true(size(S, 2), 1));
    p = struct('printLevel', 0, 'leftRight', 'left', 'maxNewBasisTime', 30, 'maxTime', 180, ...
        'orthogonalBias', false, 'sparseBasis', false, 'lusolSeed', false, 'remainingDirections', 'search');
    cases(end + 1, :) = {'iDopaNeuroC 1b', dopa, p, 20261025};
end

fprintf('%-26s %6s %6s %8s %8s %6s %9s %9s %8s %7s %7s %s\n', 'case', 'rays', 'null', 'outcome', ...
    'minZ', 'ext', 'maxSupp', 'tExt(s)', 'run1(s)', 'run2(s)', 'same', 'lusolSeed/remaining');
for c = 1:size(cases, 1)
    [name, m, p, seed] = cases{c, :};
    if ~isfield(p, 'leftRight'), p.leftRight = 'left'; end
    rng(seed, 'twister'); t = tic;
    [Z1, ~, s1] = greedyExtremeRayBasis(m, p); t1 = toc(t);
    rng(seed, 'twister'); t = tic;
    Z2 = greedyExtremeRayBasis(m, p); t2 = toc(t);
    rep = checkNullspaceBasis(m, Z1, struct('printLevel', 0, 'leftRight', p.leftRight));
    % operative matrix and rays as rows, in the left orientation
    if strcmp(p.leftRight, 'right'), Sop = m.S'; R = Z1'; else, Sop = m.S; R = Z1; end
    t = tic; extreme = true(size(R, 1), 1); supp = zeros(size(R, 1), 1);
    for i = 1:size(R, 1)
        s = full(R(i, :) > 0);
        supp(i) = nnz(s);
        extreme(i) = nnz(s) - rank(full(Sop(s, :))) == 1;
    end
    tE = toc(t);
    fprintf('%-26s %6d %6d %8s %8.1e %3d/%-3d %6d %9.3f %8.1f %7.1f %7d %s/%s\n', name, size(R, 1), ...
        rep.nullity, rep.outcome, full(min(Z1(:))), nnz(extreme), numel(extreme), max([supp; 0]), tE, ...
        t1, t2, isequal(Z1, Z2), s1.lusolSeed, s1.remainingDirections);
end
