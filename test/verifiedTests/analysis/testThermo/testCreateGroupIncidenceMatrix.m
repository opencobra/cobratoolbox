% Compare legacy options and two-radius identity and cache rules.
% Function under test: createGroupIncidenceMatrix.m
% Tier 1, small deterministic inputs without a solver.
% Coverage exemptions: legacy external decomposition and file writes require a configured external checkout.
% Authors: COBRA Toolbox contributors, 2026-12-17.

currentDir = pwd;
fileDir = fileparts(mfilename('fullpath'));
cd(fileDir);
prepareTest();

%% Missing InChI must fail before invoking the legacy Python environment.
legacy = struct('mets', {{'a'}});
for options = {struct(), struct('fragmentationMethod', 'abinito', 'radius', 1), struct('radius', 2)}
    caught = false;
    try
        createGroupIncidenceMatrix(legacy, legacy, options{1});
    catch exception
        if ~strcmp(exception.identifier, 'MATLAB:nonExistentField') || ~contains(exception.message, 'inchi')
            rethrow(exception)
        end
        caught = true;
    end
    assert(caught);
end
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

[combined, info] = createGroupIncidenceMatrix(query, training, options);
assert(isequal(combined.G, counts(1:3, :)) && isequal(combined.groups, snapshot.labels));
assert(isequal(combined.test2CombinedModelMap, (1:3)'));
assert(isequal(info.precomputedGroups, snapshot));
assert(isequal(combined.S, training.S));
%% A stale or corrupted snapshot cannot be reused.
bad = options;
bad.precomputedGroups.entries(1, 3) = 2;
verifyGroupError(query, training, bad, 'InvalidSnapshot');
bad = options;
bad.radius = 1;
verifyGroupError(query, training, bad, 'IncompatibleOptions');
query.mets = flip(query.mets);
verifyGroupError(query, training, options, 'InvalidSnapshot');
%% Only explicit manual selection warns, even when legacy input is incomplete.
lastwarn('');
try
    createGroupIncidenceMatrix(legacy, legacy, struct('fragmentationMethod', 'manual'));
catch exception
    if ~contains(exception.identifier, 'nonExistentField')
        rethrow(exception)
    end
end
[~, warningId] = lastwarn;
assert(strcmp(warningId, 'COBRA:createGroupIncidenceMatrix:ManualDeprecated'));
%% Unresolved downstream mapping never changes fragment inputs.
query.mets = training.mets;
independent = createGroupIncidenceMatrix(query, training, options);
assert(isequaln(independent, combined));
%% Identical structure strings cannot establish identity for distinct tautomers.
training.inchi.nonstandard{2} = training.inchi.nonstandard{1};
query = training;
snapshot.structures = [training.inchi.nonstandard; training.inchi.nonstandard];
counts([2 5], :) = counts([1 4], :);
[row, col, amount] = find(counts);
snapshot.entries = [row col amount];
snapshot = rmfield(snapshot, 'digest');
snapshot.digest = lower(reshape(dec2hex(typecast(digest.digest(unicode2native(jsonencode(orderfields(snapshot)), 'UTF-8')), 'uint8'), 2)', 1, []));
options.precomputedGroups = snapshot;
[separate, detail] = createGroupIncidenceMatrix(query, training, options);
assert(size(separate.S, 1) == 3 && ~any(detail.retainedObservations));
cd(currentDir);

function verifyGroupError(query, training, opt, suffix)
try
    createGroupIncidenceMatrix(query, training, opt);
catch exception
    if ~strcmp(exception.identifier, ['COBRA:createGroupIncidenceMatrix:' suffix])
        rethrow(exception)
    end
    return
end
error('Expected a group validation failure.')
end
