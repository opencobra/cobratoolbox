function [metabolites, reactions, coverage] = rankThermoCalculations(model, fits, param)
% Prioritise Gibbs energy calculations by conditional fitted variance reduction.
%
% USAGE:
%
%    [metabolites, reactions, coverage] = rankThermoCalculations(model, fits, param)
%
% INPUTS:
%    model:    target COBRA model with charges, formulas and original net equations
%    fits:     cell of design predictions with speciesFactor, support, rxns and mets
%    param:    modelID, reference, conditions, and aligned species table with
%              id (canonical chemical state), state, structure, validated, anchored.
%              Optional runID exports tables under results/thermo.
%
% OUTPUTS:
%    metabolites:    ranked formation observables under a common reference
%    reactions:      ranked reaction contrasts, including gain after formation data
%    coverage:       population, conditional gains and sensitivity by scenario
%
% .. Author: COBRA Toolbox contributors, 2026.
%
metabolites = table();
reactions = table();
S = model.S;
sp = param.species;
if ~isfield(param, 'reference')
    param.reference = '';
end
[n, m] = size(S);
if numel(unique(model.mets)) ~= n || numel(unique(model.rxns)) ~= m || height(sp) ~= n ...
        || any(~isfinite(nonzeros(S))) || ~isreal(S)
    error('COBRA:rankThermoCalculations:Alignment', 'Require unique identifiers and finite net coefficients.');
end
% Always count distinct original rows, including water, protons and cofactors.
coverage.participantCount = full(sum(S ~= 0, 1))';
sizeOK = coverage.participantCount > 0 & coverage.participantCount <= 7;
both = any(S < 0, 1)' & any(S > 0, 1)';
coverage.modelID = string(param.modelID);
coverage.conditions = param.conditions;
coverage.reference = string(param.reference);
coverage.counts = struct('input', m, 'size', nnz(sizeOK), 'bothSigns', nnz(sizeOK & both));
coverage.status = "emptyIntersection";
reason = repmat("eligible", m, 1);
reason(~sizeOK) = "participantCount";
reason(sizeOK & ~both) = "oneSided";
if ~isfield(model, 'SIntRxnBool')
    model = findSExRxnInd(model);
end
if ~isfield(model, 'transportRxnBool')
    model.transportRxnBool = transportReactionBool(model);
end
internal = model.SIntRxnBool(:) & ~model.transportRxnBool(:);
if isfield(model, 'SConsistentRxnBool')
    internal = internal & model.SConsistentRxnBool(:);
end
if isfield(param, 'artificial')
    internal = internal & ~param.artificial(:);
end
reason(reason == "eligible" & ~internal) = "boundaryOrTransport";
coverage.counts.internal = nnz(reason == "eligible");
[~, ~, charge, imbalance] = checkMassChargeBalance(model, 0);
unresolved = ~isfinite(model.metCharges(:)) | cellfun(@isempty, model.metFormulas(:));
invalid = imbalance(:) | ~isfinite(charge(:)) | charge(:) ~= 0 | any(S(unresolved, :) ~= 0, 1)';
reason(reason == "eligible" & invalid) = "unbalanced";
coverage.counts.balanced = nnz(reason == "eligible");
resolved = sp.validated & strlength(string(sp.id)) > 0 & strlength(string(sp.state)) > 0 ...
    & strlength(string(sp.structure)) > 0;
reason(reason == "eligible" & any(S(~resolved, :) ~= 0, 1)') = "unresolvedStructure";
coverage.counts.structures = nnz(reason == "eligible");
coverage.exclusions = table(string(model.rxns(:)), reason, 'VariableNames', {'rxn','reason'});
variants = numel(fits);
if variants == 0
    coverage.status = "missingVariant";
    return
end
coverage.variants = strings(1, variants);
coverage.evidence = strings(1, variants);
available = false(m, variants);
for j = 1:variants
    p = fits{j};
    if isempty(p) || ~isfield(p, 'speciesFactor') || isempty(p.speciesFactor)
        coverage.status = "missingVariant";
        return
    end
    if ~isequal(model.mets(:), p.mets(:)) || ~isequal(model.rxns(:), p.rxns(:)) || numel(p.support) ~= m
        error('COBRA:rankThermoCalculations:Alignment', 'Align target identifiers with each frozen fit.');
    end
    if size(p.speciesFactor, 1) ~= n || ~isreal(p.speciesFactor) || any(~isfinite(nonzeros(p.speciesFactor)))
        coverage.status = "invalidCovariance";
        return
    end
    if ~isfield(p, 'reference') || string(p.reference) ~= coverage.reference
        coverage.status = "missingReference";
        return
    end
    coverage.variants(j) = string(p.estimator) + "/" + string(p.representation);
    if isfield(p, 'label')
        coverage.variants(j) = p.label;
    end
    coverage.evidence(j) = string(p.evidenceID);
    available(:, j) = p.support(:) & reason == "eligible";
end
coverage.variantCounts = sum(available, 1);
reason(reason == "eligible" & ~all(available, 2)) = "unsupported";
coverage.exclusions.reason = reason;
coverage.counts.common = nnz(reason == "eligible");
if ~any(reason == "eligible")
    return
end
[population, coverage] = canonicalPopulation(model, sp, fits, coverage);
if isempty(population)
    return
end
Y = cell(1, variants);
F = Y;
nm = numel(population.met);
nr = numel(population.rxn);
coverage.counts.uniqueTargets = nr;
coverage.counts.formationCandidates = nm;
coverage.counts.reactionCandidates = nr;
for j = 1:variants
    W = fits{j}.speciesFactor;
    Y{j} = population.net' * W;
    F{j} = [W(population.met, :); Y{j}];
end
base = prepareFactors(Y, F);
coverage.initial = [base.trace];
if any(~isfinite(coverage.initial) | coverage.initial <= 0)
    coverage.status = "zeroTotalVariant";
    return
end
coverage.status = "ok";
if isfield(param, 'inputs')
    coverage.inputs = param.inputs;
end
coverage.scenarios = ["exact", "independentHalf", "independentFull", "sharedHalf", "sharedFull"];
scales = [0 0.5 1 0.5 1];
ids = [population.metID; population.rxnID];
for scenario = 1:numel(scales)
    scale = scales(scenario);
    shared = scenario > 3;
    a = selectSequence(base, 1:nm, scale, shared, false);
    b = selectSequence(base, nm+(1:nr), scale, shared, false);
    joint = selectSequence(base, [a.order; b.order], scale, shared, true);
    coverage.metaboliteOrders{scenario} = ids(a.order);
    coverage.reactionOrders{scenario} = ids(b.order);
    coverage.sensitivity(scenario).formation = a;
    coverage.sensitivity(scenario).reaction = b;
    coverage.sensitivity(scenario).joint = joint;
    if scenario == 1
        metabolites = rankedTable(a, ids, coverage, population.met, sp, model);
        reactions = rankedTable(b, ids, coverage, population.rxn, sp, model, population);
        reactions.afterFormation = joint.gain(numel(a.order)+1:end, :);
        coverage.remaining = a.remaining;
        coverage.reactionRemaining = b.remaining;
        coverage.jointRemaining = joint.remaining;
        coverage.formationShortfall = a.stop;
        coverage.reactionShortfall = b.stop;
    end
    [~, pos] = ismember(metabolites.id, ids(a.order));
    metabolites.scenarioRank(:, scenario) = pos;
    metabolites.scenarioGain(:, scenario) = lookupGain(a, pos);
    [~, pos] = ismember(reactions.id, ids(b.order));
    reactions.scenarioRank(:, scenario) = pos;
    reactions.scenarioGain(:, scenario) = lookupGain(b, pos);
end
if isfield(param, 'runID')
    exportRankings(metabolites, reactions, coverage, param);
end
end

function [pop, coverage] = canonicalPopulation(model, sp, fits, coverage)
pop = [];
% Use canonical chemical IDs independent of model aliases. Reject ambiguous
% state IDs or differing factor rows for the same proposed calculation.
eligible = find(coverage.exclusions.reason == "eligible");
used = find(any(model.S(:, eligible), 2));
[id, first, alias] = unique(string(sp.id(used)));
representative = used(first);
if any(string(sp.state(used)) ~= string(sp.state(representative(alias)))) || ...
        any(model.metCharges(used) ~= model.metCharges(representative(alias)))
    coverage.status = "inconsistentAliases";
    return
end
for j = 1:numel(fits)
    W = fits{j}.speciesFactor;
    if norm(W(used, :) - W(representative(alias), :), inf) > 1e-9
        coverage.status = "inconsistentAliases";
        return
    end
end
reduced = sparse(alias, used, 1, numel(id), numel(model.mets)) * model.S(:, eligible);
names = strings(numel(eligible), 1);
multipliers = zeros(size(eligible));
for k = 1:numel(eligible)
    [idx, ~, value] = find(reduced(:, k));
    if ~any(value < 0) || ~any(value > 0)
        continue
    end
    % Reduce rational stoichiometry to a primitive signed integer equation.
    [num, den] = rat(value / abs(value(1)), 1e-12);
    denominator = 1;
    for d = den'
        denominator = lcm(denominator, d);
        if denominator > 1e6
            break
        end
    end
    if denominator > 1e6 || any(abs(num) > 1e8)
        continue
    end
    canonical = -sign(value(1)) * num .* (denominator ./ den);
    multipliers(k) = value(1) / canonical(1);
    reduced(idx, k) = canonical;
    names(k) = join(id(idx) + "=" + string(canonical), "|");
end
coverage.exclusions.reason(eligible(names == "")) = "collapsedOrAmbiguous";
[rxnID, first] = unique(names);
first = first(rxnID ~= "");
rxnID = names(first);
if isempty(first)
    return
end
pop.rxn = eligible(first);
pop.rxnID = rxnID;
pop.scale = multipliers(first);
pop.net = sparse(representative, 1:numel(id), 1, numel(model.mets), numel(id)) * reduced(:, first);
participating = any(reduced(:, first), 2);
anchored = sp.anchored(representative) & participating & strlength(coverage.reference) > 0;
coverage.missingReference = id(participating & ~anchored);
pop.met = representative(anchored);
pop.metID = id(anchored);
coverage.exclusions.canonical = strings(height(coverage.exclusions), 1);
coverage.exclusions.canonical(eligible) = names;
coverage.exclusions.scale = zeros(height(coverage.exclusions), 1);
coverage.exclusions.scale(eligible) = multipliers;
duplicates = setdiff(eligible(names ~= ""), pop.rxn);
coverage.exclusions.reason(duplicates) = "duplicate";
end

function base = prepareFactors(Y, F)
% The diagonal of F*Y'*Y*F' is accumulated in blocks. No square matrix
% over all candidates or targets is materialised.
for j = numel(Y):-1:1
    base(j).Y = Y{j};
    base(j).F = F{j};
    base(j).trace = full(sum(nonzeros(Y{j}).^2));
    base(j).variance = full(sum(F{j}.^2, 2));
    base(j).numerator = zeros(size(F{j}, 1), 1);
    for pos = 1:128:size(F{j}, 1)
        block = pos:min(size(F{j}, 1), pos+127);
        base(j).numerator(block) = sum((F{j}(block, :) * Y{j}').^2, 2);
    end
end
end

function out = selectSequence(base, pool, scale, shared, fixed)
% Conditional cross-covariance is Y*F' - U*V'. Update the two sufficient
% diagonals using normalised columns of this low-rank correction.
v = numel(base);
pool = pool(:);
limit = numel(pool);
if ~fixed
    limit = min(100, limit);
end
out.order = zeros(limit, 1);
out.gain = zeros(limit, v);
out.initialSD = out.gain;
out.remaining = out.gain;
out.score = zeros(limit, 1);
out.ties = cell(limit, 1);
out.stop = "poolExhausted";
initial = [base.trace];
num = [base.numerator];
den = [base.variance] * (1 + scale^2);
variance0 = den;
U = cell(1, v);
V = U;
for j = 1:v
    U{j} = zeros(size(base(j).Y, 1), limit);
    V{j} = zeros(size(base(j).F, 1), limit);
end
count = 0;
for k = 1:limit
    prev = 1:k-1;
    usable = den > 1e-12 * variance0;
    gain = zeros(size(num));
    gain(usable) = max(0, num(usable)) ./ den(usable);
    scores = mean(gain ./ initial, 2);
    if fixed
        chosen = pool(k);
    else
        peak = max(scores(pool));
        if peak <= 1e-12
            out.stop = "negligibleGain";
            break
        end
        near = pool(scores(pool) > 1e-12 & scores(pool) >= peak - 1e-12);
        % Recheck near ties from the projected cross-covariance.
        if numel(near) > 1
            for j = 1:v
                rows = near(usable(near, j));
                for b = 1:128:numel(rows)
                    block = rows(b:min(b+127, numel(rows)));
                    cross = base(j).F(block, :) * base(j).Y' - V{j}(block, prev) * U{j}(:, prev)';
                    gain(block, j) = sum(cross.^2, 2) ./ den(block, j);
                end
            end
            scores = mean(gain ./ initial, 2);
            near = pool(scores(pool) > 1e-12 & scores(pool) >= max(scores(pool))-1e-12);
        end
        if isempty(near)
            out.stop = "negligibleGain";
            break
        end
        % Pools have already been sorted by stable chemical or equation ID.
        chosen = near(1);
        out.ties{k} = near;
        pool(pool == chosen) = [];
    end
    count = k;
    out.order(k) = chosen;
    for j = 1:v
        out.initialSD(k, j) = sqrt(base(j).variance(chosen));
        if ~usable(chosen, j)
            continue
        end
        F = base(j).F;
        Y = base(j).Y;
        f = F(chosen, :)';
        divisor = sqrt(den(chosen, j));
        cross = F * f;
        if shared
            % A second, independent copy of the clean species factor carries
            % the error. Reusing the same species reuses its error as well.
            cross = cross * (1 + scale^2);
        else
            cross(chosen) = cross(chosen) + scale^2 * base(j).variance(chosen);
        end
        u = (Y * f - U{j}(:, prev) * V{j}(chosen, prev)') / divisor;
        w = (cross - V{j}(:, prev) * V{j}(chosen, prev)') / divisor;
        q = F * (Y' * u) - V{j}(:, prev) * (U{j}(:, prev)' * u);
        delta = full(u' * u);
        num(:, j) = num(:, j) - 2*w.*q + delta*w.^2;
        den(:, j) = den(:, j) - w.^2;
        if any(den(:, j) < -1e-8 * max(1, variance0(:, j))) || delta > initial(j) * (1 + 1e-9)
            error('COBRA:rankThermoCalculations:Covariance', 'Inconsistent conditional variance.');
        end
        U{j}(:, k) = u;
        V{j}(:, k) = w;
        out.gain(k, j) = delta;
    end
    out.score(k) = mean(out.gain(k, :) ./ initial);
    out.remaining(k, :) = initial - sum(out.gain(1:k, :), 1);
    if any(out.remaining(k, :) < -1e-6)
        error('COBRA:rankThermoCalculations:Covariance', 'Negative residual trace.');
    end
    out.remaining(k, :) = max(0, out.remaining(k, :));
end
if count == 100
    out.stop = "quota";
end
for field = {'order','score','gain','initialSD','remaining','ties'}
    out.(field{1}) = out.(field{1})(1:count, :);
end
end

function rows = rankedTable(result, ids, coverage, index, sp, model, population)
isReaction = exist('population', 'var') == 1;
n = numel(result.order);
rows = table((1:n)', ids(result.order), result.initialSD, result.gain, result.score, ...
    cumsum(result.gain, 1), result.remaining, 'VariableNames', ...
    {'rank','id','initialSD','gain','score','cumulative','remaining'});
rows.reference = repmat(coverage.reference, n, 1);
rows.source = strings(n, 1);
rows.name = strings(n, 1);
rows.state = strings(n, 1);
rows.charge = strings(n, 1);
rows.structure = strings(n, 1);
rows.inputs = strings(n, 1);
rows.links = strings(n, 1);
rows.tied = strings(n, 1);
for i = 1:n
    id = rows.id(i);
    rows.tied(i) = join(ids(result.ties{i}), ";");
    if isReaction
        entry = result.order(i) - numel(population.met);
        source = coverage.exclusions.canonical == id;
        members = find(population.net(:, entry));
        [ordered, permutation] = sort(coverage.exclusions.rxn(source));
        rows.source(i) = join(ordered, ";");
        rows.name(i) = id;
        scales = coverage.exclusions.scale(source);
        rows.links(i) = string(jsonencode(full(scales(permutation))));
    else
        members = index(result.order(i));
        aliases = string(sp.id) == id;
        rows.source(i) = join(sort(string(model.mets(aliases))), ";");
        rows.name(i) = id;
        if isfield(model, 'metNames')
            rows.name(i) = string(model.metNames{members});
        end
        related = any(model.S(aliases, :) ~= 0, 1)' & coverage.exclusions.canonical ~= "";
        rows.links(i) = join(sort(coverage.exclusions.rxn(related)), ";");
    end
    rows.inputs(i) = join(string(sp.id(members)), ";");
    rows.structure(i) = join(string(sp.structure(members)), ";");
    rows.state(i) = join(string(sp.state(members)), ";");
    rows.charge(i) = join(string(model.metCharges(members)), ";");
end
end

function score = lookupGain(sequence, position)
score = nan(size(position));
present = position > 0;
score(present) = sequence.score(position(present));
end

function exportRankings(metabolites, reactions, coverage, param)
if isempty(regexp(char(param.runID), '^[A-Za-z0-9][A-Za-z0-9_-]*$', 'once'))
    error('COBRA:rankThermoCalculations:Path', 'Use a new simple run identifier.');
end
root = fileparts(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))));
folder = fullfile(root, 'results', 'thermo', param.runID);
assert(~isfolder(folder), 'Choose an unused ranking run identifier.');
mkdir(folder);
writetable(metabolites, fullfile(folder, 'metabolites.tsv'), 'FileType', 'text', 'Delimiter', 'tab');
writetable(reactions, fullfile(folder, 'reactions.tsv'), 'FileType', 'text', 'Delimiter', 'tab');
out = coverage.exclusions;
out.participants = coverage.participantCount;
writetable(out, fullfile(folder, 'coverage.tsv'), 'FileType', 'text', 'Delimiter', 'tab');
manifest = rmfield(coverage, {'exclusions','participantCount'});
manifest.schema = 1;
manifest.runID = param.runID;
manifest.release = version;
manifest.tolerance = 1e-12;
manifest.quantity = 'fitted reaction variance in (kJ/mol)^2';
if isfield(param, 'comparisonManifest')
    manifest.comparison = param.comparisonManifest;
end
for field = ["remaining", "reactionRemaining", "jointRemaining"]
    values = coverage.(field);
    idx = unique(min(size(values, 1), [10 25 50 100]));
    idx = idx(idx > 0);
    manifest.checkpoints.(field) = [idx' values(idx, :)];
end
writelines(string(jsonencode(manifest)), fullfile(folder, 'manifest.json'), 'Encoding', 'UTF-8');
end
