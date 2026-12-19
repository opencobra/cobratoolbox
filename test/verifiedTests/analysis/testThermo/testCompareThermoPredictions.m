% Keep related evidence together and compare paired errors.
% Function under test: compareThermoPredictions.m
% Tier 1, small deterministic inputs without a solver.
% Coverage exemptions: none intended for the new path.
% Authors: COBRA Toolbox contributors, 2026-12-17.

currentDir = pwd;
fileDir = fileparts(mfilename('fullpath'));
cd(fileDir);
prepareTest();

%% Two studies share an equation, one record amends its predecessor.
evidence.version = 'fixture-1';
evidence.training.mets = {'a'; 'b'; 'c'};
evidence.training.S = sparse([-1 2 -1 0 -1; 1 -2 0 -1 1; 0 0 1 1 0]);
evidence.training.rxns = {'r1'; 'r2'; 'r3'; 'r4'; 'r5'};
evidence.training.DrG0 = [2; -4; 5; 3; 2];
evidence.training.G = speye(3);
evidence.training.groups = {'A'; 'B'; 'C'};
evidence.training.test2CombinedModelMap = (1:3)';
evidence.observations = table(["one";"two";"three";"four";"five"], ...
    ["s1";"s2";"s3";"s4";"s1"], ["";"";"";"";"one"], ...
    repmat("reaction", 5, 1), repmat("water", 5, 1), true(5, 1), ...
    'VariableNames', {'id','study','predecessor','type','solvent','validated'});
model.mets = evidence.training.mets;
model.rxns = evidence.training.rxns;
model.S = evidence.training.S;
model.transportRxnBool = false(5, 1);
model.SIntRxnBool = true(5, 1);
options.mode = 'assessment';
options.seed = 13;
options.variants = {struct('estimator','bayesianRidge','representation','fragments'), ...
    struct('estimator','bayesianRidge','representation','fragments')};
[report, fits] = compareThermoPredictions(evidence, model, options);
assert(isempty(fits) && report.group(1) == report.group(2) && report.group(2) == report.group(5));
assert(report.status(1) == "superseded" && ~any(report.improved));
assert(~any(report.trainingMembership(report.group == report.group(5), report.fold(5))));
perturbed = evidence;
perturbed.training.DrG0(5) = 900;
changed = compareThermoPredictions(perturbed, model, options);
assert(isequaln(report.mean(5, :), changed.mean(5, :)));
options.mode = 'design';
evidence.observations.solvent(3) = "unknown";
[report, fits] = compareThermoPredictions(evidence, model, options);
assert(numel(fits) == 2 && report.status(3) == "invalidConditions");
%% Additional versioned openTECR rows do not overwrite the original table.
added = evidence.training;
added.S = added.S(:, 1);
added.DrG0 = 2.2;
added.rxns = {'r6'};
newObservation = evidence.observations(1, :);
newObservation.id = "six";
newObservation.predecessor = "five";
evidence.openTECR = struct('version', 'open-2', 'training', added, 'observations', newObservation);
[amended, ~] = compareThermoPredictions(evidence, model, options);
assert(amended.status(5) == "superseded" && amended.observations.version(6) == "open-2");
assert(numel(evidence.training.DrG0) == 5);
options.mode = 'reproduction';
reproduced = compareThermoPredictions(evidence, model, options);
assert(isfinite(reproduced.mean(6, 1)) && ~any(reproduced.improved));

cd(currentDir);
