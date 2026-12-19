function mapping = identifyTrainingMoieties(trainingModel, records, param)
% Identify conserved groups and signed reacting-moiety coordinates on training equations.
%
% USAGE:
%
%    mapping = identifyTrainingMoieties(trainingModel, records, param)
%
% INPUTS:
%    trainingModel:    model of unique oriented training equations with explicit states
%    records:          directory of RXN files, source, rxns, validated (equation flags),
%                      structureValid, stereoResolved, tautomerResolved (species flags).
%                      For production, molFiles links each species to a checked MOL file.
%
% OPTIONAL INPUTS:
%    param:            diagnosticOnly permits unresolved stereo for diagnostics only.
%                      timeLimit in seconds can lower the solver budget.
%
% OUTPUT:
%    mapping:          conserved counts, raw events, direct incidence, cover certificate,
%                      bond inventory and signed minimum-norm moiety coordinates.
%                      Only verified coordinates are admissible for estimation.
%
% .. Author: COBRA Toolbox contributors, 2026.
%
if ~exist('param', 'var')
    param = struct();
end
diagnostic = isfield(param, 'diagnosticOnly') && param.diagnosticOnly;
mapping.source = records.source;
mapping.mets = trainingModel.mets(:);
mapping.rxns = trainingModel.rxns(:);
mapping.verified = false;
mapping.available = false(numel(mapping.mets), 1);
mapping.status = repmat("unresolvedMap", numel(mapping.rxns), 1);
mapping.tolerance = 1e-10;
if ~isequal(records.rxns(:), mapping.rxns) || numel(unique(mapping.rxns)) ~= numel(mapping.rxns)
    error('COBRA:identifyTrainingMoieties:Identity', 'Align the unique training equations and mapping records.');
end
valid = records.structureValid(:) & records.tautomerResolved(:);
if ~diagnostic
    valid = valid & records.stereoResolved(:);
    if ~isfield(records, 'molFiles')
        return
    end
    valid = valid & isfile(string(records.molFiles(:)));
end
S = trainingModel.S;
files = fullfile(records.directory, string(mapping.rxns) + ".rxn");
candidate = records.validated(:) & isfile(files) & ~any(S(~valid, :), 1)' & ...
    any(S < 0, 1)' & any(S > 0, 1)' & (S' * double(trainingModel.metCharges(:)) == 0);
if ~any(candidate)
    return
end
% Validate stoichiometry before invoking graph routines that can ignore protons.
raw = cell(numel(candidate), 1);
for i = find(candidate)'
    [atoms, bonds] = readABRXNFile(mapping.rxns{i}, records.directory);
    [found, met] = ismember(atoms.mets, mapping.mets);
    if ~all(found) || any(atoms.atomTransitionNrs <= 0) || any(~ismember(bonds.bTypes, 1:3))
        candidate(i) = false;
        continue
    end
    molecules = unique([met full(atoms.instances) double(atoms.isSubstrate)], 'rows');
    signed = accumarray(molecules(:, 1), 1 - 2*molecules(:, 3), [size(S, 1) 1]);
    candidate(i) = isequal(signed, full(S(:, i)));
    raw{i} = bonds;
end
if ~any(candidate)
    return
end
[~, order] = sort(mapping.rxns(candidate));
columns = find(candidate);
columns = columns(order);
rows = any(S(:, columns), 2);
model.mets = mapping.mets(rows);
model.rxns = mapping.rxns(columns);
model.S = S(rows, columns);
model.metFormulas = trainingModel.metFormulas(rows);
model.metCharges = trainingModel.metCharges(rows);
model.lb = trainingModel.lb(columns);
model.ub = trainingModel.ub(columns);
model.SIntRxnBool = true(numel(columns), 1);
graphOptions = struct('directed', 0, 'sanityChecks', 1);
[at, metMapped, eqMapped, ~, ~, ~, bg, bt] = ...
    buildAtomAndBondTransitionMultigraph(model, records.directory, graphOptions);
if ~all(metMapped) || ~all(eqMapped)
    return
end
% Conserved-only decomposition avoids invoking the endpoint cover estimator.
% Independently check both exact invariants below.
opts = struct('conservedMoietiesOnly', true, 'computeMoietyGraphs', false, 'sanityChecks', 0);
arm = identifyConservedReactingMoieties(model, bg, at, opts);
mapping.conserved = arm.L;
mapping.transitionResidual = norm(arm.M2M * arm.M2M' * model.S - ...
    arm.M2M * incidence(arm.MTG) * arm.M2R, inf);
if nnz(arm.L * model.S) || mapping.transitionResidual ~= 0
    mapping.status(columns) = "incompleteReconstruction";
    return
end
[mapping.broken, mapping.formed] = identifyConservedReactingSubgraphs(model, at, bt);
mapping.trainingColumns = columns;
mapping.trainingStoichiometry = S(:, columns);
mapping.trainingRows = find(rows);
mapping.events = raw(columns);
% Keep the original RXN bond orders. Graph endpoint incidences alone do
% not encode which orders were gained and lost at a mapped site.
[H, pairs, before, after, consistent] = directInventory(model, at, mapping.events);
if ~consistent
    mapping.status(columns) = "ambiguousMap";
    return
end
B = model.S' * H;
changed = any(B, 1);
mapping.pairs = pairs(changed, :);
mapping.atomComponents = table(at.Nodes.mets, at.Nodes.AtomNumber, at.Nodes.Element, ...
    conncomp(at, 'Type', 'weak')', 'VariableNames', {'met','atom','element','component'});
mapping.before = before(:, changed);
mapping.after = after(:, changed);
mapping.changes = B(:, changed);
mapping.incidence = sparse(double(mapping.changes' ~= 0));
mapping.bonds = sparse(size(S, 1), nnz(changed));
mapping.bonds(rows, :) = H(:, changed);
[mapping.cover, mapping.certificate, mapping.alternatives] = ...
    minimumCover(mapping.incidence, param);
if mapping.certificate.stat ~= 1
    mapping.status(columns) = "unverifiedCover";
    return
end
mapping.representatives = model.rxns(mapping.cover);
mapping.references = full(mapping.changes(mapping.cover, :)');
mapping.rank = rank(mapping.references);
mapping.moieties = mapping.bonds * pinv(mapping.references)';
mapping.weights = model.S' * mapping.moieties(rows, :);
mapping.residuals = zeros(size(mapping.alternatives, 1), 1);
for i = 1:numel(mapping.residuals)
    basis = full(mapping.changes(mapping.alternatives(i, :), :)');
    residual = mapping.changes' - basis * (pinv(basis) * mapping.changes');
    mapping.residuals(i) = max([0; abs(residual(:))]);
end
if mapping.residuals(1) > mapping.tolerance
    mapping.status(columns) = "incompleteReconstruction";
    return
end
mapping.available = rows;
mapping.verified = ~diagnostic;
mapping.status(columns) = "ok";
if diagnostic
    mapping.status(columns) = "diagnosticOnly";
end
end

function [H, pairs, before, after, consistent] = directInventory(model, at, events)
% Each atom transition component identifies a site in the frozen training graph.
component = conncomp(at, 'Type', 'weak')';
key = string(at.Nodes.mets) + "#" + string(full(at.Nodes.AtomNumber));
pairsByReaction = cell(size(events));
species = cell(size(events));
for i = 1:numel(events)
    b = events{i};
    [~, left] = ismember(string(b.mets) + "#" + string(full(b.headAtoms)), key);
    [~, right] = ismember(string(b.mets) + "#" + string(full(b.tailAtoms)), key);
    [~, species{i}] = ismember(b.mets, model.mets);
    pairsByReaction{i} = sort([component(left) component(right)], 2);
end
[pairs, ~, pairIndex] = unique(vertcat(pairsByReaction{:}), 'rows');
H = sparse(size(model.S, 1), size(pairs, 1));
before = sparse(numel(events), size(pairs, 1));
after = before;
assigned = false(size(model.S, 1), 1);
offset = 0;
for i = 1:numel(events)
    b = events{i};
    idx = pairIndex(offset + (1:height(b)));
    offset = offset + height(b);
    matrix = sparse(species{i}, idx, double(b.bTypes), size(H, 1), size(H, 2));
    participants = model.S(:, i) ~= 0;
    % Multiplicity is already represented by S. Every molecular copy must
    % give the same inventory, including on repeated appearances.
    singleCopy = spdiags(1 ./ max(1, abs(model.S(:, i))), 0, size(H, 1), size(H, 1)) * matrix;
    overlap = participants & assigned;
    if nnz(H(overlap, :) - singleCopy(overlap, :)) || any(mod(nonzeros(singleCopy), 1))
        consistent = false;
        return
    end
    H = H + spdiags(double(participants & ~assigned), 0, size(H, 1), size(H, 1)) * singleCopy;
    assigned = assigned | participants;
    before = before + sparse(i, 1, 1, numel(events), 1) * sum(matrix(model.S(:, i) < 0, :), 1);
    after = after + sparse(i, 1, 1, numel(events), 1) * sum(matrix(model.S(:, i) > 0, :), 1);
end
consistent = nnz(after - before - model.S' * H) == 0;
end

function [cover, certificate, alternatives] = minimumCover(Q, param)
% Require a certified binary optimum. Check the rounded solution independently.
n = size(Q, 2);
cover = [];
alternatives = zeros(1, 0);
certificate = struct('stat', 1, 'objective', 0);
if isempty(Q)
    return
end
[intTol, timeLimit, absGap] = getCobraSolverParams('MILP', {'intTol','timeLimit','absMipGapTol'});
budget = min(timeLimit, 300);
if isfield(param, 'timeLimit')
    budget = min(budget, param.timeLimit);
end
settings = struct('timeLimit', budget, 'relMipGapTol', 0, 'absMipGapTol', min(absGap, 1e-12), 'printLevel', 0);
problem = struct('A', Q, 'b', ones(size(Q, 1), 1), 'c', ones(n, 1), ...
    'lb', zeros(n, 1), 'ub', ones(n, 1), 'csense', repmat('G', size(Q, 1), 1), ...
    'vartype', repmat('B', n, 1), 'osense', 1);
start = tic;
answer = solveCobraMILP(problem, settings);
certificate = answer;
certificate.settings = settings;
certificate.elapsed = toc(start);
if answer.stat ~= 1
    return
end
x = round(answer.full);
certificate.integrality = norm(answer.full - x, inf);
certificate.objective = sum(x);
if certificate.integrality > min(intTol, 1e-6) || any(Q * x < 1) || ...
        any(x < 0 | x > 1) || abs(answer.obj - sum(x)) > 1e-6
    certificate.stat = -1;
    return
end
if n <= 12
    candidates = nchoosek(1:n, sum(x));
    ok = false(size(candidates, 1), 1);
    for i = 1:numel(ok)
        ok(i) = all(any(Q(:, candidates(i, :)), 2));
    end
    alternatives = candidates(ok, :);
    cover = alternatives(1, :);
else
    % Fix the cardinality, then prefer the earliest sorted identifier whenever
    % feasible. All feasibility solves share the same elapsed-time budget.
    problem.A(end+1, :) = 1;
    problem.csense(end+1, 1) = 'E';
    problem.b(end+1, 1) = sum(x);
    problem.c(:) = 0;
    for i = 1:n
        if sum(problem.lb) == sum(x)
            break
        end
        settings.timeLimit = budget - toc(start);
        if settings.timeLimit <= 0
            certificate.stat = -1;
            return
        end
        problem.lb(i) = 1;
        trial = solveCobraMILP(problem, settings);
        if trial.stat == 0
            problem.lb(i) = 0;
            problem.ub(i) = 0;
        elseif trial.stat ~= 1
            certificate.stat = -1;
            return
        end
    end
    cover = find(problem.lb)';
    alternatives = cover;
    if numel(cover) ~= sum(x) || ~all(any(Q(:, cover), 2))
        certificate.stat = -1;
    end
end
end
