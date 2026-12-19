% Verify direct changed bonds, minimum cover and signed reconstruction.
% Function under test: identifyTrainingMoieties.m
% Tier 3, the three aconitase equations are the smallest cyclic mapped pilot.
% Coverage exemptions: production tie fixing beyond the enumerated pilot requires a larger graph.
% Authors: COBRA Toolbox contributors, 2026-12-17.

currentDir = pwd;
fileDir = fileparts(mfilename('fullpath'));
cd(fileDir);
prepareTest('needsMILP', true);

%% Same oriented aconitase subnetwork as the distributed Recon3D test.
pilot.mets = {'h2o[m]'; 'cit[m]'; 'icit[m]'; 'HC00342[m]'};
pilot.rxns = {'ACONTm'; 'r0317'; 'r0426'};
pilot.S = sparse([0 1 1; -1 -1 0; 1 0 -1; 0 1 1]);
pilot.metFormulas = {'H2O'; 'C6H5O7'; 'C6H5O7'; 'C6H3O6'};
pilot.metCharges = [0; -3; -3; -3];
pilot.lb = -ones(3, 1);
pilot.ub = ones(3, 1);
records.directory = fullfile(fileDir, '..', 'testReactingMoieties', 'data', 'rxnFiles');
records.source = 'COBRA pilot explicit hydrogen, unresolved isocitrate stereo';
records.validated = true(3, 1);
records.structureValid = true(4, 1);
records.stereoResolved = [true; true; false; true];
records.tautomerResolved = true(4, 1);
records.rxns = pilot.rxns;
options = struct('diagnosticOnly', true);
mapping = identifyTrainingMoieties(pilot, records, options);
assert(size(mapping.conserved, 1) == 2 && nnz(mapping.conserved * pilot.S) == 0);
assert(mapping.transitionResidual == 0 && mapping.certificate.stat == 1);
assert(isequal(size(mapping.incidence), [7 3]) && numel(mapping.cover) == 2);
assert(size(mapping.alternatives, 1) == 3 && all(mapping.residuals <= 1e-10));
expected = [-1 -1 0; 1 0 -1; 0 1 1; 1 0 -1; 0 1 1; -1 0 1; 0 -1 -1];
assert(isequal(sortrows(full(mapping.changes')), sortrows(expected)));
assert(norm(pilot.S * [1; -1; 1]) == 0 && norm(mapping.weights' * [1; -1; 1]) < 1e-10);
assert(~mapping.verified);
assert(norm(mapping.changes - mapping.weights * mapping.references', inf) < 1e-10);
%% A single column cannot span the observed changes.
testReference = mapping.changes(1, :)';
assert(norm(mapping.changes' - testReference * (pinv(full(testReference)) * mapping.changes'), inf) > 1e-10);
records.validated(:) = false;
missing = identifyTrainingMoieties(pilot, records, struct());
assert(~missing.verified && all(missing.status == "unresolvedMap"));
%% The signed representation is independent of reaction input order.
records.validated(:) = true;
pilot.rxns = flip(pilot.rxns);
pilot.S = fliplr(pilot.S);
records.rxns = pilot.rxns;
permuted = identifyTrainingMoieties(pilot, records, options);
assert(isequal(permuted.changes, mapping.changes));
assert(isequal(permuted.representatives, mapping.representatives));
records.directory = fullfile(fileDir, 'absent');
absent = identifyTrainingMoieties(pilot, records, options);
assert(~absent.verified && ~any(absent.available));
cd(currentDir);
