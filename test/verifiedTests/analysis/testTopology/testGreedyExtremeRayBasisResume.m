% The COBRAToolbox: testGreedyExtremeRayBasisResume.m
%
% Purpose:
%     - Tests the checkpoint (param.checkpointFile) of greedyExtremeRayBasis and resuming
%       from it through param.initialBasis, which completes a supplied partial basis.
%     - Both options are inert when absent: the result without them is unchanged within a
%       session, and on iDopaNeuroC it is a valid basis of extreme rays, reproducible within a
%       session (1b; skipped, with the reason printed, without the papers submodule).
%     - A complete seed is returned without solving any LP.
%     - A supplied vector is judged by the acceptance rule, so a corrupted one is
%       rejected for accuracy and reported, and the others are kept.
%     - The partial basis is written on every exit path, including the time budget, in
%       the caller's orientation, so it resumes without a transpose in either mode.
%     - Rays are compared with isequal deliberately: kept vectors are COPIED, not
%       computed, and must come back bit-for-bit unchanged (FR-001, SC-002); so are two runs
%       in the same session. A COMPUTED basis is never compared with one stored from another
%       run: a non-negative nullspace basis is not unique (each ray can be rescaled by any
%       positive factor, an integer basis by any positive integer, and other extreme rays can
%       replace it), so it is judged by its properties instead (assertValidBasis; feature
%       20261214-121151-greedy-basis-property-tests).
%
% Authors:
%     - Variational kinetics feature 089 large-model-solver-speed, November 2026
%     - Feature 20261106-213424-greedy-basis-reconcile (supplied-basis semantics), November 2026

currentDir = pwd;
fileDir = fileparts(which('testGreedyExtremeRayBasisResume'));
cd(fileDir);

solvers = prepareTest('needsLP', true);

% A model whose internal left nullspace has several rays.
model = getDistributedModel('ecoli_core_model.mat');
[~, ~, ~, ~, ~, ~, model] = findStoichConsistentSubset(model, 0, 0);

param = struct('printLevel', 0, 'internalStoichiometriMatrixLeftNullspace', 1, ...
    'maxTime', 600, 'maxNewBasisTime', 600);
N = model.S(:, model.SConsistentRxnBool);

% 1. Without the new options: a complete basis, and the same basis as a second
% identically seeded call (the options are inert when absent).
rng(89, 'twister');
[L0, ~, s0] = greedyExtremeRayBasis(model, param);
assert(strcmp(s0.outcome, 'complete'), 'reference basis incomplete');
assert(s0.initialBasisKept == 0 && isempty(s0.checkpointFile));
nRays = size(L0, 1);
assert(nRays >= 3, 'fixture needs at least three rays');

% 1b. Absent options give a valid basis at genome scale, on iDopaNeuroC (105 x 1244 after the
% stoichiometrically consistent restriction), with the call the feature that added these options used
% for its baseline (fork feature 20261025-235131-greedy-initial-basis, baselineRecord): same model
% construction, seed and budgets. The basis is judged by the properties every valid answer has
% (assertValidBasis), not against that baseline: a non-negative nullspace basis is not unique, and on
% this model a relative change of 1e-15 in one LP objective already gives another, equally valid, ray
% (feature 20261211-155631-fix-three-ci-tests), so a stored basis tests the machine, not the function
% (feature 20261214-121151-greedy-basis-property-tests). Every ray comes from the LP search, so
% extremality is checked too. Skipped, with the reason printed, without the papers submodule.
cobraRoot = fileparts(which('initCobraToolbox'));
dopaFile = fullfile(cobraRoot, 'papers', '2023_iDopaNeuro', 'models', 'iDopaNeuroC.mat');
if ~isfile(dopaFile)
    fprintf(['testGreedyExtremeRayBasisResume: SKIPPED the iDopaNeuroC section: %s is absent ' ...
        '(papers is a git submodule; run "git submodule update --init papers").\n'], dopaFile);
else
    loaded = load(dopaFile);
    S = loaded.iDopaNeuroC.S(:, loaded.iDopaNeuroC.SConsistentRxnBool);
    dopa = struct('S', S, 'SConsistentRxnBool', true(size(S, 2), 1));
    % orthogonalBias = false: since feature 20261114-195926-greedy-orthogonal-directions the
    % random objectives are biased by default, which draws more from the random stream. The
    % bias is switched off here so that the section runs the search as it was before these
    % options. sparseBasis = false likewise (feature 20261114-235801-sparse-left-nullspace-basis),
    % whose anchored objectives replace the random draws when on. lusolSeed = false and
    % remainingDirections = 'search' likewise (feature 20261115-192306-greedy-lusol-sparse-basis),
    % whose LUSOL seed and pooled completion supply rays before the search when on.
    dopaOptions = struct('printLevel', 0, 'leftRight', 'left', 'maxNewBasisTime', 30, 'maxTime', 180, ...
        'orthogonalBias', false, 'sparseBasis', false, 'lusolSeed', false, 'remainingDirections', 'search');
    rng(20261025, 'twister');
    [ZposD, ~, sD] = greedyExtremeRayBasis(dopa, dopaOptions);
    assertValidBasis(dopa, ZposD, sD, dopaOptions, 'iDopaNeuroC', true, true);
    % within one session the same seeded call gives the same basis, bit for bit (feature 20261214-121151,
    % FR-007); a restart would make the path depend on wall-clock time, so none may occur for this check
    assert(sD.nRestarts == 0, 'iDopaNeuroC: a restart makes the path depend on wall-clock time.');
    rng(20261025, 'twister');
    [ZposD2, ~, sD2] = greedyExtremeRayBasis(dopa, dopaOptions);
    assert(isequal(ZposD2, ZposD) && isequal(sD2.raysFound, sD.raysFound) && ...
        isequal(sD2.nLPSolves, sD.nLPSolves), ...
        'iDopaNeuroC: the same seeded call must give the same basis within a session.');
    fprintf('testGreedyExtremeRayBasisResume: iDopaNeuroC basis valid, %d extreme rays.\n', size(ZposD, 1));
end

% 2. Checkpoint on success holds the returned basis, marked final.
ck = [tempname '.mat'];
cleanupFile = onCleanup(@() delete(ck));
rng(89, 'twister');
[L1, ~, s1] = greedyExtremeRayBasis(model, setfield(param, 'checkpointFile', ck)); %#ok<SFLD>
assert(isequal(L1, L0), 'checkpointing changed the result');
assert(strcmp(s1.checkpointFile, ck));
C = load(ck);
assert(C.final && C.nBases == nRays && isequal(C.Zpos, L0), 'final checkpoint wrong');
assert(strcmp(C.leftRight, 'left'), 'checkpoint must record its mode');
assert(isequal(C.operativeFingerprint(1:2), size(N)), 'fingerprint wrong');

% 3. Seed with the complete basis: returned unchanged, and no LP is solved. A stand-in
% solveCobraLP that errors shadows the real one for this call only; as a positive control,
% a seed one ray short does reach it.
lpGuard = tempname;
mkdir(lpGuard);
fid = fopen(fullfile(lpGuard, 'solveCobraLP.m'), 'w');
fprintf(fid, ['function varargout = solveCobraLP(varargin)\n', ...
    'error(''testGreedyExtremeRayBasisResume:lpSolved'', ''an LP was solved'');\nend\n']);
fclose(fid);
addpath(lpGuard);
removeGuard = onCleanup(@() rmpath(lpGuard));
assert(strcmp(which('solveCobraLP'), fullfile(lpGuard, 'solveCobraLP.m')), 'LP guard not in place');
[L2, ~, s2] = greedyExtremeRayBasis(model, setfield(param, 'initialBasis', L0)); %#ok<SFLD>
assert(strcmp(s2.outcome, 'complete') && s2.initialBasisKept == nRays && s2.nLPSolves == 0);
assert(isequal(L2, L0), 'complete seed not returned unchanged');
lpReached = false;
try
    greedyExtremeRayBasis(model, setfield(param, 'initialBasis', L0(1:end-1, :))); %#ok<SFLD>
catch ME
    lpReached = strcmp(ME.identifier, 'testGreedyExtremeRayBasisResume:lpSolved');
    if ~lpReached
        rethrow(ME);
    end
end
assert(lpReached, 'positive control: a seed one ray short did not solve an LP');
clear removeGuard
rmdir(lpGuard, 's');

% 4. Seed with a partial basis whose first row is corrupted: that row is rejected for
% accuracy and reported, the others are kept, and the search completes the basis.
seed = L0(1:end-1, :);
seed(1, :) = seed(1, :) + 1e-3*double(seed(2, :) == 0);   % breaks L*N = 0
[L3, ~, s3] = greedyExtremeRayBasis(model, setfield(param, 'initialBasis', seed)); %#ok<SFLD>
assert(s3.initialBasisKept == nRays - 2, 'corrupted seed row not dropped');
assert(s3.initialBasisRejected == 1 && isequal(s3.initialBasisRejectedIndex, 1) && ...
    strcmp(s3.initialBasisRejectedReason{1}, 'accuracy'), 'corrupted row not reported as an accuracy rejection');
assert(strcmp(s3.outcome, 'complete') && size(L3, 1) == nRays);
assert(isequal(L3(1:nRays-2, :), L0(2:end-1, :)), 'kept seed rows not at the top');
assert(max(abs(L3*N), [], 'all') <= s3.acceptanceTarget);

% 5. Time budget: an exhausted budget still writes the partial basis, marked final
% (it is the verified returned object), and resuming from it completes the basis.
delete(ck);
p5 = param;
p5.maxTime = 0;
p5.checkpointFile = ck;
p5.initialBasis = L0(1:2, :);
[L5, ~, s5] = greedyExtremeRayBasis(model, p5);
assert(strcmp(s5.outcome, 'incomplete') && s5.timedOut && size(L5, 1) == 2);
C = load(ck);
assert(C.nBases == 2 && isequal(C.Zpos, L5), 'partial basis not saved on time budget');
[L6, ~, s6] = greedyExtremeRayBasis(model, setfield(param, 'initialBasis', C.Zpos)); %#ok<SFLD>
assert(strcmp(s6.outcome, 'complete') && s6.initialBasisKept == 2 && size(L6, 1) == nRays);
assert(isequal(L6(1:2, :), C.Zpos), 'checkpointed rays not returned unchanged as leading rows (SC-002)');

% 6. A seed of the wrong width is an error, not a silent truncation.
try
    greedyExtremeRayBasis(model, setfield(param, 'initialBasis', L0(:, 1:end-1))); %#ok<SFLD>
    error('testGreedyExtremeRayBasisResume:noError', 'wrong-width seed accepted');
catch ME
    assert(strcmp(ME.identifier, 'greedyExtremeRayBasis:initialBasisSize'), ME.message);
end

% 7. Right mode: the checkpoint holds columns, as the caller supplies them, and resumes
% with no transpose. The right nullspace of N' is the left nullspace of N.
rightModel = struct('S', N', 'SConsistentRxnBool', true(size(N, 1), 1));
rightParam = param;
rightParam.leftRight = 'right';
rightParam.internalStoichiometriMatrixLeftNullspace = 0;
delete(ck);
p7 = rightParam;
p7.maxTime = 0;
p7.checkpointFile = ck;
p7.initialBasis = L0(1:2, :)';
[R7, ~, s7] = greedyExtremeRayBasis(rightModel, p7);
assert(strcmp(s7.outcome, 'incomplete') && size(R7, 2) == 2 && s7.initialBasisKept == 2);
C = load(ck);
assert(strcmp(C.leftRight, 'right') && C.nBases == 2 && isequal(size(C.Zpos), [size(N, 1), 2]), ...
    'right-mode checkpoint not in the caller''s (column) orientation');
assert(isequal(C.Zpos, R7), 'right-mode checkpoint differs from the returned basis');
[R8, ~, s8] = greedyExtremeRayBasis(rightModel, setfield(rightParam, 'initialBasis', C.Zpos)); %#ok<SFLD>
assert(strcmp(s8.outcome, 'complete') && s8.initialBasisKept == 2 && size(R8, 2) == nRays);
assert(isequal(R8(:, 1:2), C.Zpos), 'right-mode resume did not keep the checkpointed columns');
assert(max(abs(N'*R8), [], 'all') <= s8.acceptanceTarget);

fprintf('testGreedyExtremeRayBasisResume: all checks passed (%d rays).\n', nRays);
cd(currentDir);

function verdict = assertValidBasis(model, Zpos, status, param, label, checkExtreme, mustPass)
% Judges a returned basis by the properties every valid answer has, never against a stored basis:
% a non-negative nullspace basis is not unique (each ray can be rescaled by any positive factor, an
% integer basis by any positive integer, and other extreme rays can replace it), so which one is
% returned depends on the seed, the LP solver and the numerical libraries.
% Properties, in this order: the run is complete; checkNullspaceBasis finds the basis valid (non-negative,
% every ray within the acceptance target greedyExtremeRayBasis certifies against, full rank); rank, rays,
% nullity and status.raysFound agree; and, if checkExtreme, every ray is extreme (the restriction of
% the operative matrix to its support has nullity 1). checkExtreme only where every ray comes from
% the LUSOL seed or the LP search, the rays the function documents as extreme.
% mustPass = true asserts; false returns the verdict for negative controls. Identical text in
% testGreedyExtremeRayBasis.m and testGreedyExtremeRayBasisResume.m (feature 20261214-121151).
if ~exist('checkExtreme', 'var') || isempty(checkExtreme)
    checkExtreme = false;
end
if ~exist('mustPass', 'var') || isempty(mustPass)
    mustPass = true;
end
leftRight = 'left';
if isfield(param, 'leftRight')
    leftRight = param.leftRight;
end
checkParam = struct('printLevel', 0, 'leftRight', leftRight);
for name = {'internalStoichiometriMatrixLeftNullspace', 'feasTol'}
    if isfield(param, name{1})
        checkParam.(name{1}) = param.(name{1});
    end
end
report = checkNullspaceBasis(model, Zpos, checkParam);

% rays as rows, on the operative matrix built as checkNullspaceBasis builds it
Sop = model.S;
if isfield(checkParam, 'internalStoichiometriMatrixLeftNullspace') && checkParam.internalStoichiometriMatrixLeftNullspace
    Sop = model.S(:, model.SConsistentRxnBool);
end
rays = Zpos;
if strcmp(leftRight, 'right')
    Sop = Sop';
    rays = Zpos';
end
nRays = size(rays, 1);

verdict.complete = strcmp(status.outcome, 'complete');
verdict.outcome = report.outcome;
verdict.countsMatch = report.rankB == nRays && nRays == report.nullity && status.raysFound == report.nullity;
verdict.nonExtreme = [];
if checkExtreme
    for i = 1:nRays
        support = full(rays(i, :) > 0);
        if nnz(support) - rank(full(Sop(support, :))) ~= 1
            verdict.nonExtreme(end + 1) = i;
        end
    end
end

if ~verdict.complete
    verdict.failed = 'incomplete';
    verdict.message = sprintf('%s: the run is %s, not complete.', label, status.outcome);
elseif ~strcmp(report.outcome, 'valid')
    verdict.failed = report.outcome;
    verdict.message = sprintf('%s: %s', label, report.message);
elseif ~verdict.countsMatch
    verdict.failed = 'count';
    verdict.message = sprintf('%s: %d rays of rank %d, nullity %d, raysFound %d; all four must agree.', ...
        label, nRays, report.rankB, report.nullity, status.raysFound);
elseif ~isempty(verdict.nonExtreme)
    verdict.failed = 'nonExtreme';
    verdict.message = sprintf('%s: not an extreme ray of the cone: ray(s) %s.', label, mat2str(verdict.nonExtreme));
else
    verdict.failed = '';
    verdict.message = sprintf('%s: valid, %d rays.', label, nRays);
end
if mustPass
    assert(isempty(verdict.failed), '%s', verdict.message);
end
end
