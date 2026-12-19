% Check the bundled counter using the configured Python interpreter.
% Function under test: autoFragment.m
% Tier 2, requires Python with RDKit.
% Coverage exemptions: legacy optional external clone and cache writes.
% Authors: COBRA Toolbox contributors, 2026-12-17.

currentDir = pwd;
fileDir = fileparts(mfilename('fullpath'));
cd(fileDir);
prepareTest();

%% Missing RDKit is a prerequisite failure, invalid molecules are data failures.
if strlength(pyenv().Executable) == 0
    error('COBRA:RequirementsNotMet', 'The fresh fragment test requires configured RDKit.');
end
inchi = {'InChI=1S/H2O/h1H2'; 'InChI=1S/C2H6/c1-2/h1-2H3'; 'InChI=1S/Na/q+1'; ...
    'InChI=1S/C3H6O3/c1-2(4)3(5)6/h2,4H,1H3,(H,5,6)/t2-/m0/s1'; ...
    'InChI=1S/C3H6O3/c1-2(4)3(5)6/h2,4H,1H3,(H,5,6)/t2-/m1/s1'; ''; 'invalid'};
[first, valid, present, detail] = autoFragment(inchi, 1, [], false, [], 0, 'dGPredictor');
second = autoFragment(inchi, 2, [], false, [], 0, 'dGPredictor');
assert(isequal(valid, [true(5, 1); false; false]) && ~present(6) && present(7));
assert(first(1).smilesCounts('O') == 1 && first(2).smilesCounts('CC') == 2);
assert(second(2).smilesCounts('C') == 2 && first(3).smilesCounts('[Na+]') == 1);
assert(~isequal(keys(second(4).smilesCounts), keys(second(5).smilesCounts)));
assert(endsWith(detail.origin, 'autofragment.py'));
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
fresh.fragmentationMethod = 'dGPredictor';
[combined, info] = createGroupIncidenceMatrix(query, training, fresh);
assert(isequal(combined.G, counts(1:3, :)));
options.precomputedGroups = info.precomputedGroups;
assert(isequaln(combined, createGroupIncidenceMatrix(query, training, options)));
query.mets = flip(query.mets);
query.inchi.nonstandard = flip(query.inchi.nonstandard);
rebuilt = createGroupIncidenceMatrix(query, training, fresh);
assert(isequal(rebuilt.test2CombinedModelMap, [3; 2; 1]));
cd(currentDir);
