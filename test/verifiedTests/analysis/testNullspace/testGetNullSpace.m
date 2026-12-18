% The COBRAToolbox: testGetNullSpace.m
%
% Purpose:
%     - tests the accuracy contract of getNullSpace: the third output `residual`
%       (max over columns of max|S*z| / max|z|), the retries when the residual
%       exceeds param.tol, the warning or error `getNullSpace:inaccurate`, the
%       LUSOL storage override param.nzinit, and the zero-nullity case
%
% Authors:
%     - Ronan Fleming, feature 20261217-190153-lusol-nullspace-accuracy, Dec 2026
%
% Note:
%     - LUSOL must have been installed, usually this is done by initCobraToolbox.
%     - The storage defect this feature repairs (one corrupt column of Z when LUSOL
%       starts with nzinit = 0) was found on a 78,381 x 57,983 matrix that is not in
%       the repository; it does not reproduce on modelLargeA.mat (feature research R6),
%       so it is checked by the feature's reproducibility script instead.

% save the current path
currentDir = pwd;

% the Windows path does not use LUSOL (as testNullspace)
prepareTest('needsUnix', true);

% initialize the test
fileDir = fileparts(which('testGetNullSpace'));
cd(fileDir);

if ~exist('modelLargeA.mat', 'file')
    error('testGetNullSpace could not complete because modelLargeA.mat could not be found');
end
load('modelLargeA.mat', 'A');

% the accurate basis of A has relative residual about 5e-12 (research R6)
accurateTol = 1e-10;

% (a) third output: the residual, with Z and rankS as in the two-output call
[Z2, rankS2] = getNullSpace(A, 0);
[Z, rankS, residual] = getNullSpace(A, 0);
assert(isequal(Z, Z2) && rankS == rankS2, '(a) Z and rankS differ from the two-output call');
colScale = full(max(abs(Z), [], 1));
expectedResidual = max(full(max(abs(A * Z), [], 1)) ./ colScale);
assert(abs(residual - expectedResidual) <= 1e-3 * expectedResidual, '(a) residual is not max|S*z|/max|z|');
assert(residual <= accurateTol, sprintf('(a) residual %.2g above %.2g', residual, accurateTol));
fprintf('(a) passed: %d columns, rank %d, residual %.2g\n', size(Z, 2), rankS, residual);

% (b) and (c) use the smaller E. coli core S (each forced retry on modelLargeA takes
% about 8 s): its basis has a nonzero residual (about 6e-16), so tol = 0 is never
% met and every retry runs (the residual of E. coli S' is exactly 0 and would not do)
ecoli = load('ecoli_core_model.mat', 'model');
Secoli = ecoli.model.S;
[Zecoli, rankSecoli, residualEcoli] = getNullSpace(Secoli, 0);
assert(residualEcoli > 0, '(b) the E. coli core basis has residual 0, so tol = 0 would be met');

% (b) an unreachable tolerance runs every retry, then warns and still returns a basis
lastwarn('');
param = struct('tol', 0);
[Zb, rankSb, residualb] = getNullSpace(Secoli, 0, param);
[~, warnId] = lastwarn;
assert(strcmp(warnId, 'getNullSpace:inaccurate'), '(b) warning getNullSpace:inaccurate was not raised');
assert(rankSb == rankSecoli && size(Zb, 2) == size(Zecoli, 2), '(b) the returned basis has the wrong size');
assert(residualb <= accurateTol, sprintf('(b) the smallest-residual basis has residual %.2g', residualb));
fprintf('(b) passed: warning raised, residual of the returned basis %.2g\n', residualb);

% (c) onInaccurate = 'error' raises the error instead
param = struct('tol', 0, 'onInaccurate', 'error');
isRaised = false;
try
    getNullSpace(Secoli, 0, param);
catch ME
    if ~strcmp(ME.identifier, 'getNullSpace:inaccurate')
        rethrow(ME);
    end
    isRaised = true;
end
assert(isRaised, '(c) error getNullSpace:inaccurate was not raised');
fprintf('(c) passed: error raised\n');

% (d) zero nullity: empty basis and residual 0
[Zd, rankSd, residuald] = getNullSpace(speye(3), 0);
assert(isempty(Zd) && size(Zd, 1) == 3 && rankSd == 3 && residuald == 0, '(d) zero-nullity case');
fprintf('(d) passed: zero nullity\n');

% (e) a tiny LUSOL storage override is passed through and the basis stays accurate
% (the storage defect itself does not reproduce on modelLargeA, research R6)
param = struct('nzinit', 1);
[Ze, rankSe, residuale] = getNullSpace(A, 0, param);
assert(rankSe == rankS && size(Ze, 2) == size(Z, 2) && residuale <= accurateTol, '(e) tiny nzinit');
fprintf('(e) passed: nzinit 1 gives residual %.2g (storage defect not reproducible on this matrix)\n', residuale);

% change the directory
cd(currentDir)
