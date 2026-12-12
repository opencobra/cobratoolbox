% The COBRAToolbox: testCheckModelPropertiesSkip.m
%
% Purpose:
%     - checkModelProperties reuses model.SConsistentMetBool and model.SConsistentRxnBool when
%       they are present with the right sizes, and then does not call findStoichConsistentSubset
%       (which does not finish in 6 h on a whole-body model). Without those fields it calls it
%       exactly as before. checkModelProperties also records model.checkModelPropertiesTiming,
%       one element per step.
%     - Requested by variationalKinetics feature 090 (FR-018; contract
%       specs/090-staged-solve-diagnostics/contracts/check-model-properties-skip.md there).
%
% Positive control:
%     A spy that shadows findStoichConsistentSubset counts its calls: 0 with the fields
%     present, 1 without them. The spy returns the fields the skip path reuses, so the other
%     outputs of both paths can be compared.
%
% Function under test:
%     src/reconstruction/modelGeneration/modelProperties/checkModelProperties.m
%
% Tier: Tier 2 - ecoli_core_model, an LP solver.
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found.
%
% Authors:
%     - variationalKinetics feature 090, 2026-11-16.

global SPY090_FSCS_CALLS %#ok<GVMIS> the spy counts calls across the shadowed function

currentDir = pwd;
fileDir = fileparts(which('testCheckModelPropertiesSkip'));
cd(fileDir);

solverPkgs = prepareTest('requiredSolvers', {'gurobi'});
changeCobraSolver('gurobi', 'LP', 0);
rng('default');

model = getDistributedModel('ecoli_core_model.mat');
[nMet, nRxn] = size(model.S);

% Reference: one ordinary run supplies the internal and stoichiometric-consistency booleans.
ref = checkModelProperties(model, 0);

% The spy folder is created here and removed at the end, so it never shadows the real
% function outside this test.
spyDir = tempname;
mkdir(spyDir);
fid = fopen(fullfile(spyDir, 'findStoichConsistentSubset.m'), 'w');
fprintf(fid, '%s\n', ...
    'function [a,b,c,d,e,f,model] = findStoichConsistentSubset(model, varargin)', ...
    '% Test spy (testCheckModelPropertiesSkip): counts calls, returns the stored fields.', ...
    'global SPY090_FSCS_CALLS', ...
    'SPY090_FSCS_CALLS = SPY090_FSCS_CALLS + 1;', ...
    'a = model.spySConsistentMetBool; b = model.spySConsistentRxnBool;', ...
    'c = ~a; d = ~b; e = false(size(a)); f = false(size(b));', ...
    'model.SConsistentMetBool = a; model.SConsistentRxnBool = b;', ...
    'model.SInConsistentMetBool = c; model.SInConsistentRxnBool = d;', ...
    'end');
fclose(fid);
addpath(spyDir, '-begin');
cleanupSpy = onCleanup(@() localRemoveSpy(spyDir));
clear functions %#ok<CLFUNC> the spy must replace the cached function
rehash path
assert(strcmp(which('findStoichConsistentSubset'), fullfile(spyDir, 'findStoichConsistentSubset.m')));

base = model;
base.SIntRxnBool = ref.SIntRxnBool;
base.SIntMetBool = ref.SIntMetBool;
base.fluxConsistentMetBool = ref.fluxConsistentMetBool;
base.fluxConsistentRxnBool = ref.fluxConsistentRxnBool;

%% fields present: the spy is never called
withFields = base;
withFields.SConsistentMetBool = ref.SConsistentMetBool;
withFields.SConsistentRxnBool = ref.SConsistentRxnBool;
SPY090_FSCS_CALLS = 0;
rng('default');
outSkip = checkModelProperties(withFields, 0);
assert(SPY090_FSCS_CALLS == 0, 'findStoichConsistentSubset was called although the fields were present');
assert(isequal(outSkip.SConsistentMetBool, ref.SConsistentMetBool));
assert(isequal(outSkip.SConsistentRxnBool, ref.SConsistentRxnBool));
assert(isequal(outSkip.SInConsistentMetBool, ~ref.SConsistentMetBool));
assert(isequal(outSkip.SInConsistentRxnBool, ~ref.SConsistentRxnBool));

%% fields absent: the spy is called exactly once, and the other outputs agree
withoutFields = base;
withoutFields.spySConsistentMetBool = ref.SConsistentMetBool;
withoutFields.spySConsistentRxnBool = ref.SConsistentRxnBool;
SPY090_FSCS_CALLS = 0;
rng('default');
outCall = checkModelProperties(withoutFields, 0);
assert(SPY090_FSCS_CALLS == 1, 'findStoichConsistentSubset was not called once without the fields');
for f = {'SConsistentMetBool', 'SConsistentRxnBool', 'fluxConsistentRxnBool', 'FRrows', 'FRVcols'}
    assert(isequal(outCall.(f{1}), outSkip.(f{1})), f{1});
end
assert(outCall.rankFR == outSkip.rankFR && outCall.rankFRV == outSkip.rankFRV && outCall.rankS == outSkip.rankS);

%% wrong size: recomputed, not reused
wrong = withoutFields;
wrong.SConsistentMetBool = ref.SConsistentMetBool(1:end-1);
wrong.SConsistentRxnBool = ref.SConsistentRxnBool;
SPY090_FSCS_CALLS = 0;
checkModelProperties(wrong, 0);
assert(SPY090_FSCS_CALLS == 1, 'a wrong-sized SConsistentMetBool was reused');

%% step timing is recorded, with the skipped step marked
t = outSkip.checkModelPropertiesTiming;
assert(isstruct(t) && all(isfield(t, {'step', 'seconds', 'rssBeforeBytes', 'rssAfterBytes'})));
steps = {t.step};
assert(any(strcmp(steps, 'findStoichConsistentSubset (skipped)')));
assert(any(strcmp(outCall.checkModelPropertiesTiming(1).step, {'rankFRvanilla'})));
assert(any(strcmp({outCall.checkModelPropertiesTiming.step}, 'findStoichConsistentSubset')));
assert(all([t.seconds] >= 0));
assert(numel(outSkip.SIntRxnBool) == nRxn && numel(outSkip.SIntMetBool) == nMet);

clear cleanupSpy
cd(currentDir);

function localRemoveSpy(spyDir)
rmpath(spyDir);
rmdir(spyDir, 's');
clear functions %#ok<CLFUNC> restore the real function
rehash path
end
