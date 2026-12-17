function [comparison, fits] = compareThermoPredictions(evidence, model, param)
% Compare thermodynamic models on linked evidence or freeze final design fits.
%
% USAGE:
%
%    [comparison, fits] = compareThermoPredictions(evidence, model, param)
%
% INPUTS:
%    evidence:    version, training (combined model), observations (one table row per
%                 column of S, with id, study, predecessor, type, solvent, validated).
%                 Supply chemical DrG0 in kJ/mol. Optional openTECR contains version,
%                 observations and training on the same species and reference scale.
%    model:       target model for design or reproduction
%    param:       mode ('assessment', 'reproduction', 'design'), seed, variants
%                 (cell array of thermoPrediction requests). Optional runID for export.
%
% OUTPUTS:
%    comparison:  group, fold, per-record status, estimates and paired assessment
%    fits:        frozen predictions for design only
%
% .. Author: COBRA Toolbox contributors, 2026.
%
data = evidence.training;
obs = evidence.observations;
obs.version = repmat(string(evidence.version), height(obs), 1);
if isfield(evidence, 'openTECR')
    added = evidence.openTECR;
    assert(isequal(added.training.mets, data.mets), 'Align openTECR species to the training inventory.');
    amendments = added.observations;
    amendments.version = repmat(string(added.version), height(amendments), 1);
    obs = [obs; amendments];
    data.S = [data.S added.training.S];
    data.rxns = [data.rxns(:); added.training.rxns(:)];
    data.DrG0 = [data.DrG0(:); added.training.DrG0(:)];
end
n = height(obs);
if numel(unique(obs.id)) ~= n || size(data.S, 2) ~= n || ...
        numel(data.DrG0) ~= n || ~ismember(string(param.mode), ["design","reproduction","assessment"])
    error('COBRA:compareThermoPredictions:Input', 'Check mode, unique evidence identifiers and alignment.');
end
status = repmat("eligible", n, 1);
status(~obs.validated | ~isfinite(data.DrG0(:))) = "unverified";
status(string(obs.solvent) ~= "water") = "invalidConditions";
if ismember('units', obs.Properties.VariableNames)
    status(string(obs.units) ~= "kJ/mol") = "invalidUnits";
end
if ismember('correctionCount', obs.Properties.VariableNames)
    status(obs.correctionCount > 1) = "duplicateCorrection";
end
[linked, previous] = ismember(string(obs.predecessor), string(obs.id));
status(strlength(string(obs.predecessor)) > 0 & ~linked) = "missingPredecessor";
status(previous(linked)) = "superseded";
if ismember('duplicateOf', obs.Properties.VariableNames)
    status(strlength(string(obs.duplicateOf)) > 0) = "duplicate";
end
% Study links and exact signed-equation equivalences form one transitive
% partition, including shared corrections and calibration sources.
group = linkedGroups(data.S, obs, linked, previous);
eligible = status == "eligible";
assessment = strcmp(param.mode, 'assessment');
if assessment
    if ismember('pilot', obs.Properties.VariableNames)
        status(ismember(group, group(obs.pilot))) = "developmentPilot";
    end
    eligible = status == "eligible" & string(obs.type) == "reaction";
    status(~eligible & status == "eligible") = "nonReaction";
end
stream = RandStream('mt19937ar', 'Seed', param.seed);
fold = ones(n, 1);
folds = 1;
if assessment
    units = unique(group(eligible));
    folds = min(5, numel(units));
    if folds > 1
        [~, whichGroup] = ismember(group, units(randperm(stream, numel(units))));
        fold = mod(whichGroup - 1, folds) + 1;
    end
end
v = numel(param.variants);
frozen = cell(1, v);
comparison = struct('mode', string(param.mode), 'observations', obs, 'group', group, ...
    'fold', fold, 'status', status, 'seed', param.seed);
comparison.observations.chemical = data.DrG0(:);
comparison.mean = nan(n, v);
comparison.sd = nan(n, v);
comparison.reason = repmat("excluded", n, v);
comparison.trainingMembership = false(n, folds);
comparison.costSeconds = zeros(1, v);
comparison.labels = strings(1, v);
comparison.improved = false(1, v);
comparison.intervals = nan(v, 2);
comparison.outcome = "ok";
if assessment && folds < 2
    comparison.outcome = "insufficientGroups";
    fits = {};
    return
end
for f = 1:folds
    train = eligible;
    query = model;
    score = eligible;
    if assessment
        train = eligible & fold ~= f;
        score = eligible & fold == f;
    end
    comparison.trainingMembership(:, f) = train;
    if assessment || strcmp(param.mode, 'reproduction')
        query = struct('S', data.S(:, score), 'mets', {data.mets}, 'rxns', {data.rxns(score)}, ...
            'transportRxnBool', false(nnz(score), 1), 'SIntRxnBool', true(nnz(score), 1));
    end
    for j = 1:v
        started = tic;
        request = param.variants{j};
        request.formationRows = string(obs.type(train)) == "formation";
        request.evidenceID = join(unique(obs.version), '+');
        comparison.labels(j) = string(request.estimator) + "/" + string(request.representation);
        if isfield(request, 'label')
            comparison.labels(j) = string(request.label);
        end
        subset = data;
        subset.S = data.S(:, train);
        subset.rxns = data.rxns(train);
        subset.DrG0 = data.DrG0(train);
        if isfield(request, 'observationError')
            request.observationError = request.observationError(train, :);
        end
        if assessment || strcmp(param.mode, 'reproduction')
            subset.test2CombinedModelMap = (1:size(data.S, 1))';
        end
        if isfield(request, 'radius') && request.radius == 1
            keep = startsWith(data.groups, 'r1|');
            subset.G = data.G(:, keep);
            subset.groups = data.groups(keep);
            comparison.labels(j) = comparison.labels(j) + "/r1";
        end
        % Fixed chemistry counts may be reused. Learned coordinates, support,
        % priors and mapping covers are always recomputed inside each fold.
        if ~strcmp(request.representation, 'fragments')
            if isfield(request, 'mapping') && assessment
                request = rmfield(request, 'mapping');
            end
            if isfield(evidence, 'mapped')
                mappingData = evidence.mapped;
                mappedTrain = ismember(mappingData.groupID, obs.id(train & string(obs.type) == "reaction"));
                records = mappingData.records;
                records.validated = records.validated(:) & mappedTrain(:);
                request.mapping = identifyTrainingMoieties(mappingData.model, records, struct());
            end
        end
        [~, result] = componentContribution(query, subset, struct('thermoPrediction', request));
        pred = result.prediction;
        comparison.costSeconds(j) = comparison.costSeconds(j) + toc(started);
        if strcmp(param.mode, 'design')
            pred.label = comparison.labels(j);
            retained = find(train);
            pred.trainingIDs = obs.id(retained(pred.retained));
            frozen{j} = pred;
            comparison.reason(train, j) = "unsupportedTrainingRow";
            comparison.reason(retained(pred.retained), j) = "training";
        else
            comparison.mean(score, j) = pred.chemical;
            comparison.sd(score, j) = pred.predictiveSD;
            comparison.reason(score, j) = pred.status;
        end
    end
end
fits = {};
if strcmp(param.mode, 'design')
    fits = frozen;
end
comparison.residual = comparison.mean - data.DrG0(:);
comparison.common = eligible & all(isfinite(comparison.mean), 2);
comparison.counts = sum(isfinite(comparison.mean), 1);
residual = comparison.residual(comparison.common, :);
sd = comparison.sd(comparison.common, :);
comparison.mae = mean(abs(residual), 1);
comparison.bias = mean(residual, 1);
comparison.width = 2 * 1.96 * mean(sd, 1);
comparison.coverage = mean(abs(residual) <= 1.96 * sd, 1);
comparison.coverage(any(~isfinite(sd), 1)) = NaN;
if assessment
    [~, ~, unit] = unique(group(comparison.common));
    if numel(unique(unit)) < 2
        comparison.outcome = "insufficientCommonGroups";
    else
        % Resample whole linked groups together for every variant. Each
        % observation retains its original weight within a sampled group.
        membership = sparse(unit, 1:numel(unit), 1);
        totals = membership * (abs(residual) - abs(residual(:, 1)));
        sizes = full(sum(membership, 2));
        draws = zeros(2000, v);
        for b = 1:size(draws, 1)
            draw = randi(stream, numel(sizes), numel(sizes), 1);
            draws(b, :) = sum(totals(draw, :), 1) / sum(sizes(draw));
        end
        draws = sort(draws, 1);
        comparison.intervals = draws([50 1950], :)';
        comparison.improved = comparison.intervals(:, 2)' < 0;
    end
end
if isfield(param, 'runID')
    comparison.manifest = exportComparison(comparison, param.runID);
end
end

function group = linkedGroups(S, obs, linked, previous)
n = height(obs);
edgeBlocks = cell(6, 1);
edgeBlocks{1} = [find(linked) previous(linked)];
block = 1;
for field = intersect({'study','family','correction','calibration','duplicateOf'}, obs.Properties.VariableNames, 'stable')
    labels = string(obs.(field{1}));
    valid = ~ismissing(labels) & strlength(labels) > 0;
    ids = find(valid);
    [~, first, membership] = unique(labels(valid));
    block = block + 1;
    edgeBlocks{block} = [ids ids(first(membership))];
end
key = strings(n, 1);
for i = 1:n
    [ids, ~, coefficient] = find(S(:, i));
    if ~isempty(ids)
        key(i) = string(sprintf('%d:%.15g,', [ids coefficient/coefficient(1)]'));
    end
end
[~, first, membership] = unique(key);
edges = [vertcat(edgeBlocks{:}); (1:n)' first(membership)];
group = conncomp(graph(edges(:, 1), edges(:, 2), [], n))';
end

function manifest = exportComparison(report, runID)
if isempty(regexp(char(runID), '^[A-Za-z0-9][A-Za-z0-9_-]*$', 'once'))
    error('COBRA:compareThermoPredictions:Path', 'Use a new simple run identifier.');
end
root = fileparts(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))));
folder = fullfile(root, 'results', 'thermo', runID);
assert(~isfolder(folder), 'Choose an unused comparison run identifier.');
mkdir(folder);
out = report.observations;
out.disposition = report.status;
out.group = report.group;
out.fold = report.fold;
out.means = report.mean;
out.standardDeviations = report.sd;
out.residuals = report.residual;
out.support = report.reason;
writetable(out, fullfile(folder, 'comparisons.tsv'), 'FileType', 'text', 'Delimiter', 'tab');
metadata = rmfield(report, {'observations','mean','sd','residual','reason','trainingMembership'});
metadata.runID = runID;
metadata.versions = unique(out.version);
metadata.schema = 1;
metadata.matlab = version;
metadata.observationFile = 'comparisons.tsv';
md = java.security.MessageDigest.getInstance('SHA-256');
bytes = md.digest(unicode2native(fileread(fullfile(folder, 'comparisons.tsv')), 'UTF-8'));
metadata.observationSHA256 = lower(reshape(dec2hex(typecast(bytes, 'uint8'), 2)', 1, []));
metadata.recordIDs = out.id;
encoded = jsonencode(metadata);
writelines(string(encoded), fullfile(folder, 'manifest.json'), 'Encoding', 'UTF-8');
digest = java.security.MessageDigest.getInstance('SHA-256');
digestBytes = digest.digest(unicode2native(fileread(fullfile(folder, 'manifest.json')), 'UTF-8'));
manifest = struct('runID', runID, 'sha256', lower(reshape(dec2hex(typecast(digestBytes, 'uint8'), 2)', 1, [])));
end
