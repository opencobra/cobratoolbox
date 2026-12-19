% Check the existing estimator and opt-in predictions on fixed evidence.
% Function under test: componentContribution.m
% Tier 1, small deterministic inputs without a solver.
% Coverage exemptions: unused legacy solver and covariance branches.
% Authors: COBRA Toolbox contributors, 2026-12-17.

currentDir = pwd;
fileDir = fileparts(mfilename('fullpath'));
cd(fileDir);
prepareTest();

%% Legacy ordinary least squares gives mean 3 and preserves constraints.
target.S = sparse([-1 1 0; 1 -1 0; 0 0 1]);
target.mets = {'a'; 'b'; 'c'};
target.rxns = {'forward'; 'reverse'; 'exchange'};
target.transportRxnBool = [false; false; true];
target.SIntRxnBool = ~target.transportRxnBool;
target.lb = [-5; -1; 0];
target.ub = [9; 6; 2];
fixed.S = sparse([-1 -1; 1 1; 0 0]);
fixed.G = speye(3);
fixed.groups = {'A'; 'B'; 'C'};
fixed.DrG0 = [2; 4];
fixed.test2CombinedModelMap = (1:3)';
[baseline, debugInfo] = componentContribution(target, fixed, struct('debug', true));
assert(norm(baseline.DrG0 - [3; -3; 0], inf) < 1e-10);
assert(isequal(baseline.S, target.S) && isequal(baseline.lb, target.lb) && isequal(baseline.ub, target.ub));
assert(isequal(baseline.unconstrainedDfG0_cc, [false; false; true]));
assert(norm(baseline.DrG0_cc_cov - target.S' * baseline.DfG0_cc_cov * target.S, inf) < 1e-10);
assert(abs(debugInfo.MSE_rc - 1) < 1e-10);
snapshot = struct();
%% Independent two-radius counts for water and methane, plus a third species.
training.mets = {'a'; 'b'; 'c'};
training.inchi.nonstandard = {'InChI=1S/H2O/h1H2'; 'InChI=1S/CH4/h1H4'; 'InChI=1S/ClH/h1H'};
training.rxns = {'r1'; 'r2'};
training.S = sparse([-1 -1; 1 1; 0 0]);
training.DrG0 = [2; 4];
query = training;
snapshot.schema = 'dGPredictor-1';
snapshot.producer = 'fixture-1';
snapshot.settings = 'r1+r2|stereo|charged|heavy';
snapshot.ids = [training.mets; query.mets];
snapshot.structures = [training.inchi.nonstandard; query.inchi.nonstandard];
snapshot.states = repmat({''}, 6, 1);
snapshot.labels = {'r1|C'; 'r1|Cl'; 'r1|O'; 'r2|C'; 'r2|Cl'; 'r2|O'};
block = [0 0 1; 1 0 0; 0 1 0];
counts = repmat(block, 2, 2);
snapshot.centres = ones(6, 1);
snapshot.status = repmat({'ok'}, 6, 1);
[row, col, amount] = find(counts);
snapshot.entries = [row col amount];
digest = java.security.MessageDigest.getInstance('SHA-256');
snapshot.digest = lower(reshape(dec2hex(typecast(digest.digest(unicode2native(jsonencode(orderfields(snapshot)), 'UTF-8')), 'uint8'), 2)', 1, []));
options = struct('fragmentationMethod', 'dGPredictor', 'precomputedGroups', snapshot);

generated = createGroupIncidenceMatrix(query, training, options);
control = fixed;
control.G = sparse(counts(1:3, :));
control.groups = snapshot.labels;
fromCounts = componentContribution(target, generated, struct('debug', true));
reference = componentContribution(target, control, struct('debug', true));
assert(isequaln(fromCounts, reference) && isequal(target.S, fromCounts.S));
%% The active estimate and the opt-in mean must agree on measured directions.
request.estimator = 'componentContribution';
request.representation = 'fragments';
request.observationError = eye(2);
request.reference = 'fixture';
request.evidenceID = 'toy-v1';
param.thermoPrediction = request;
[unchanged, sol] = componentContribution(target, fixed, param);
assert(isequaln(target, unchanged));
p = sol.prediction;
assert(norm(p.chemical(1:2) - [3; -3], inf) < 1e-6);
assert(abs(p.fittedSD(1) - sqrt(0.5)) < 1e-6);
assert(isnan(p.chemical(3)) && p.status(3) == "masked");
%% Direct dense posterior, reversal, and a single common-condition correction.
request.estimator = 'bayesianRidge';
request.conditions = struct('temperature', 298.15, 'referenceTemperature', 298.15, ...
    'pH', 7, 'ionicStrength', 0, 'magnesium', 'excluded', 'solvent', 'water', ...
    'pseudoisomers', {{[0 0 0]; [0 1 0]; [0 0 0]}});
param.thermoPrediction = request;
[~, sol] = componentContribution(target, fixed, param);
p = sol.prediction;
X = full(fixed.S' * fixed.G);
C = (p.lambda * eye(3) + p.alpha * (X' * X)) \ eye(3);
b = p.alpha * C * X' * fixed.DrG0;
assert(abs(p.chemical(1) - X(1, :) * b) < 1e-6);
assert(abs(p.fittedSD(1)^2 - X(1, :) * C * X(1, :)') < 1e-6);
assert(abs(p.predictiveSD(1)^2 - p.fittedSD(1)^2 - 1/p.alpha) < 1e-6);
assert(abs(sum(p.chemical(1:2))) < 1e-6 && abs(diff(p.fittedSD(1:2))) < 1e-6);
assert(abs(p.transformed(1) - p.chemical(1) - 8.3144621e-3*298.15*log(10)*7) < 1e-6);
param.thermoPrediction.conditions.temperature = 310;
[~, sol] = componentContribution(target, fixed, param);
assert(isnan(sol.prediction.transformed(1)) && isfinite(sol.prediction.chemical(1)));
param.thermoPrediction.conditions = rmfield(request.conditions, 'magnesium');
[~, sol] = componentContribution(target, fixed, param);
assert(isnan(sol.prediction.transformed(1)));
%% Unseen and cancelling directions cannot become measured zeros.
target.transportRxnBool(3) = false;
target.SIntRxnBool(3) = true;
[~, sol] = componentContribution(target, fixed, param);
assert(sol.prediction.status(3) == "unsupportedChange" && sol.prediction.fittedSD(3) > 0);
cancelled = fixed;
cancelled.G(2, :) = cancelled.G(1, :);
[~, sol] = componentContribution(target, cancelled, param);
assert(sol.prediction.status(1) == "zeroChange" && isnan(sol.prediction.chemical(1)));
param.thermoPrediction.maxIterations = 1;
[~, sol] = componentContribution(target, fixed, param);
assert(sol.prediction.status(1) == "fitFailed" && isnan(sol.prediction.chemical(1)));
param.thermoPrediction = request;

%% The signed moiety coordinate resolves an otherwise cancelling reaction.
mapped = cancelled;
mapped.DrG0 = [3; 3];
request.mapping = struct('verified', true, 'bonds', [0;1;0], ...
    'moieties', [0;1;0], 'available', true(3, 1), 'mets', {target.mets});
mapped.mets = target.mets;
request.representation = 'moieties';
param.thermoPrediction = request;
[~, sol] = componentContribution(target, mapped, param);
assert(abs(sol.prediction.chemical(1) - 3) < 1e-6);
assert(abs(sum(sol.prediction.chemical(1:2))) < 1e-6);
request.representation = 'fragments+moieties';
param.thermoPrediction = request;
[~, sol] = componentContribution(target, mapped, param);
assert(sol.prediction.support(1) && abs(sol.prediction.chemical(1) - 3) < 1e-6);
param.thermoPrediction.mapping.verified = false;
[~, sol] = componentContribution(target, mapped, param);
assert(sol.prediction.status(1) == "unresolvedMap");

%% Anchor absolute energies independently of the signed reaction effect.
anchored = mapped;
anchored.S(:, 3:4) = sparse([1 0; 0 1; 0 0]);
anchored.DrG0 = [3; 3; -100; -97];
request.representation = 'moieties';
request.mapping.trainingStoichiometry = mapped.S(:, 1);
request.formationRows = [false; false; true; true];
param.thermoPrediction = request;
[~, sol] = componentContribution(target, anchored, param);
assert(sol.prediction.referenceDimensions == 1);
assert(abs(sol.prediction.chemical(1) - 3) < 1e-6);

assert(numel(sol.prediction.referenceEvidence) == 2);
assert(sol.prediction.logEvidence == max(sol.prediction.referenceEvidence));
%% A misaligned observation error factor cannot be used for a fit.
param.thermoPrediction = struct('estimator','componentContribution','representation','fragments', ...
    'evidenceID','toy','observationError',ones(3, 1));
failed = false;
try
    [~, ~] = componentContribution(target, fixed, param);
catch exception
    if ~strcmp(exception.identifier, 'COBRA:componentContribution:ObservationError')
        rethrow(exception)
    end
    failed = true;
end
assert(failed);
%% A closed triangle and its reverse are evaluated on a single fitted scale.
triangle = target;
triangle.S = sparse([-1 0 1; 1 -1 0; 0 1 -1]);
fixed.S = [triangle.S triangle.S];
fixed.DrG0 = [2; 3; -5; 2.1; 3.1; -5.2];
param.thermoPrediction = struct('estimator','bayesianRidge','representation','fragments','evidenceID','cycle');
[~, sol] = componentContribution(triangle, fixed, param);
assert(all(sol.prediction.support) && abs(sum(sol.prediction.chemical)) < 1e-6);
assert(norm(sum(sol.prediction.factor, 1)) < 1e-6);

cd(currentDir);
