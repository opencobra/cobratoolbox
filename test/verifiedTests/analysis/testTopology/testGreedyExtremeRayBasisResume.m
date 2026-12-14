% The COBRAToolbox: testGreedyExtremeRayBasisResume.m
%
% Purpose:
%     - Tests the checkpoint (param.checkpointFile) of greedyExtremeRayBasis and resuming
%       from it through param.initialBasis, which completes a supplied partial basis.
%     - Both options are inert when absent: the result without them is unchanged, and on
%       iDopaNeuroC it equals a recorded baseline (of the code before these options; its rays
%       recorded again after the targeted direction was oriented, see 1b; skipped, with the
%       reason printed, without the papers submodule).
%     - A complete seed is returned without solving any LP.
%     - A supplied vector is judged by the acceptance rule, so a corrupted one is
%       rejected for accuracy and reported, and the others are kept.
%     - The partial basis is written on every exit path, including the time budget, in
%       the caller's orientation, so it resumes without a transpose in either mode.
%     - Rays are compared with isequal deliberately: kept vectors are COPIED, not
%       computed, and must come back bit-for-bit unchanged (FR-001, SC-002). The exception
%       is the stored iDopaNeuroC baseline (1b), recorded on another machine: it is compared
%       up to rounding.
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

% 1b. Absent options reproduce the code before the resume and checkpoint options, on
% iDopaNeuroC. Reference: greedyIDopaNeuroCLeftBaseline.mat beside this test, a byte-identical
% copy of baseline/iDopaNeuroCLeft.mat of the fork feature
% 20261025-235131-greedy-initial-basis, recorded by its baselineRecord('record') from
% greedyExtremeRayBasis at 980e532b2, whose source is identical to 467094a5d, the parent of
% the commit that added these options (variational kinetics feature 089). Same model
% construction, seed and budgets as baselineRecord.
% Both bases are compared up to rounding (sameBasisUpToRounding: same size, same support, every
% entry within 1e-12 times the largest reference entry), and the counts exactly. The baseline was
% recorded on R2026a; on R2025a with gurobi 11.0.3 the bases have the same rays, rows and supports,
% and differ by at most 1.4e-15 (feature 20261211-155631-fix-three-ci-tests). Z holds entries of
% rounding size (down to 9.3e-33), which is why the support counts only entries above the tolerance.
% Since US6 of that feature, Zpos and status of the baseline are those of the fixed function, with
% the same call (generator: verification/us6/regenerateReferences.m of the feature): the targeted
% objective took its direction from an SVD with the sign the library returned, and it is now
% oriented by its largest entry. This run uses 7 targeted objectives, and the orientation changed
% 6 of its 105 rays, with every count unchanged. Z is the copy described above, unchanged. So the
% comparison now checks that the same call gives the same rays on every MATLAB release.
cobraRoot = fileparts(which('initCobraToolbox'));
dopaFile = fullfile(cobraRoot, 'papers', '2023_iDopaNeuro', 'models', 'iDopaNeuroC.mat');
baselineFile = fullfile(fileDir, 'greedyIDopaNeuroCLeftBaseline.mat');
if ~isfile(dopaFile)
    fprintf(['testGreedyExtremeRayBasisResume: SKIPPED the comparison with the code before ' ...
        'the options: %s is absent (papers is a git submodule; run "git submodule update ' ...
        '--init papers").\n'], dopaFile);
else
    loaded = load(dopaFile);
    S = loaded.iDopaNeuroC.S(:, loaded.iDopaNeuroC.SConsistentRxnBool);
    dopa = struct('S', S, 'SConsistentRxnBool', true(size(S, 2), 1));
    reference = load(baselineFile);
    rng(20261025, 'twister');
    % orthogonalBias = false: since feature 20261114-195926-greedy-orthogonal-directions the
    % random objectives are biased by default, which draws more from the random stream. The
    % bias is switched off here so that the comparison isolates the resume and checkpoint
    % options, as it did before; off, the function reproduces the earlier objectives exactly.
    % sparseBasis = false likewise (feature 20261114-235801-sparse-left-nullspace-basis), whose
    % anchored objectives replace the random draws when on. lusolSeed = false and
    % remainingDirections = 'search' likewise (feature 20261115-192306-greedy-lusol-sparse-basis),
    % whose LUSOL seed and pooled completion supply rays before the search when on.
    [ZposD, ZD, sD] = greedyExtremeRayBasis(dopa, struct('printLevel', 0, 'leftRight', 'left', ...
        'maxNewBasisTime', 30, 'maxTime', 180, 'orthogonalBias', false, 'sparseBasis', false, ...
        'lusolSeed', false, 'remainingDirections', 'search'));
    assert(sD.nRestarts == 0 && reference.status.nRestarts == 0, ...
        'a restart makes the path depend on wall-clock time');
    % on failure, the message says what differs: CI (gurobi 12) failed here, with only the message
    % in its log (US4)
    dopaMessage = sprintf(['absent options do not reproduce the basis of the code before them ' ...
        '(iDopaNeuroC). Zpos: %s; Z: %s; rays found %d (reference %d); targeted objectives %d ' ...
        '(reference %d); rays rejected for dependence %d (reference %d); %s.'], ...
        basisDifference(ZposD, reference.Zpos), basisDifference(ZD, reference.Z), sD.raysFound, ...
        reference.status.raysFound, sD.nTargetedObjectives, reference.status.nTargetedObjectives, ...
        sD.raysRejectedForDependence, reference.status.raysRejectedForDependence, runEnvironment());
    assert(sameBasisUpToRounding(ZposD, reference.Zpos) && sameBasisUpToRounding(ZD, reference.Z), ...
        '%s', dopaMessage);
    assert(isequal(sD.raysFound, reference.status.raysFound) && ...
        isequal(sD.nTargetedObjectives, reference.status.nTargetedObjectives) && ...
        isequal(sD.raysRejectedForDependence, reference.status.raysRejectedForDependence), ...
        'absent options change the search path on iDopaNeuroC');
    % negative controls: a copy of the baseline changed beyond the tolerance, in a value or in
    % the support, or in size, is not the same basis
    assertSameBasisControls(reference.Zpos);
    fprintf('testGreedyExtremeRayBasisResume: iDopaNeuroC basis equal to the code before the options, up to rounding (%d rays).\n', ...
        size(ZposD, 1));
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

function same = sameBasisUpToRounding(A, B)
% True when the basis A equals the reference B up to rounding: the same size, the same support
% (the entries larger than tol in magnitude) and every entry within tol, with
% tol = 1e-12 * max(1, max(abs(B(:)))). Entries below tol are rounding noise. The tolerance is
% about 700 times the largest difference measured between releases and solver versions (1.4e-15),
% and far below the entries of a ray (feature 20261211-155631-fix-three-ci-tests).
same = isequal(size(A), size(B));
if same
    tol = 1e-12 * max(1, full(max(abs(B(:)))));
    same = isequal(abs(A) > tol, abs(B) > tol) && full(max(abs(A(:) - B(:)))) <= tol;
end
end

function assertSameBasisControls(B)
% Negative controls of sameBasisUpToRounding on a non-empty reference basis B with a zero entry.
tol = 1e-12 * max(1, full(max(abs(B(:)))));
nonZero = find(B, 1);
zeroEntry = find(B == 0, 1);
changedValue = B;
changedValue(nonZero) = changedValue(nonZero) + 10 * tol;
removedEntry = B;
removedEntry(nonZero) = 0;
addedEntry = B;
addedEntry(zeroEntry) = 10 * tol;
assert(sameBasisUpToRounding(B, B), 'A basis must be the same basis as itself.');
assert(~sameBasisUpToRounding(changedValue, B), 'An entry changed beyond the tolerance must be detected.');
assert(~sameBasisUpToRounding(removedEntry, B), 'An entry removed from the support must be detected.');
assert(~sameBasisUpToRounding(addedEntry, B), 'An entry added to the support must be detected.');
assert(~sameBasisUpToRounding(B(:, 2:end), B), 'A basis of another size must be detected.');
% the description of the difference names each change (US4)
assert(contains(basisDifference(B, B), ', 0 entries in the support of only one, 0 rows'), ...
    'The description of a basis equal to the reference must report no difference.');
assert(contains(basisDifference(changedValue, B), ', 0 entries in the support of only one, 1 rows'), ...
    'The description must report a row changed beyond the tolerance.');
assert(contains(basisDifference(removedEntry, B), ', 1 entries in the support of only one, 1 rows'), ...
    'The description must report an entry removed from the support.');
assert(contains(basisDifference(addedEntry, B), ', 1 entries in the support of only one, 1 rows'), ...
    'The description must report an entry added to the support.');
assert(contains(basisDifference(B(:, 2:end), B), sprintf('reference %dx%d', size(B, 1), size(B, 2))), ...
    'The description must report the sizes when they differ.');
environment = runEnvironment();
assert(startsWith(environment, ['MATLAB ' version('-release') ', gurobi ']) && ...
    contains(environment, ', LP feasTol '), ...
    'The environment must name the MATLAB release, the gurobi version and the LP tolerances.');
end

function text = basisDifference(A, B)
% How the basis A differs from the reference B, for a failure message, with the tolerance of
% sameBasisUpToRounding: the sizes when they differ; otherwise the number of entries in the support
% of only one, the number of rows with an entry beyond tol, the largest difference and tol
% (feature 20261211-155631-fix-three-ci-tests, US4).
if ~isequal(size(A), size(B))
    text = sprintf('size %dx%d, reference %dx%d', size(A, 1), size(A, 2), size(B, 1), size(B, 2));
    return
end
tol = 1e-12 * max(1, full(max(abs(B(:)))));
difference = abs(A - B);
text = sprintf(['size %dx%d as the reference, %d entries in the support of only one, %d rows ' ...
    'differ beyond tol, largest difference %.3g, tol %.3g'], size(A, 1), size(A, 2), ...
    full(nnz(xor(abs(A) > tol, abs(B) > tol))), full(nnz(any(difference > tol, 2))), ...
    full(max(difference(:))), tol);
end

function text = runEnvironment()
% The MATLAB release, the gurobi version and the LP tolerances in effect, for a failure message.
% The LP solves of greedyExtremeRayBasis take feasTol and optTol from the global LP parameters, so a
% value left by an earlier test of the suite would show here. The gurobi version is read from the
% gurobi path (getCobraSolverVersion); 'unknown' when it cannot be read.
try
    gurobiVersion = getCobraSolverVersion('gurobi', 0);
catch
    gurobiVersion = '';
end
if isempty(gurobiVersion)
    gurobiVersion = 'unknown';
end
[feasTol, optTol] = getCobraSolverParams('LP', {'feasTol', 'optTol'});
text = sprintf('MATLAB %s, gurobi %s, LP feasTol %g, optTol %g', version('-release'), gurobiVersion, ...
    feasTol, optTol);
end
