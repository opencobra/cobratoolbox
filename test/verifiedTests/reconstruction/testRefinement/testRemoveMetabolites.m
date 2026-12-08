% The COBRAToolbox: testRemoveMetabolites.m
%
% Purpose:
%     - removeMetabolites(model, metRemoveList, removeRxnFlag, rxnRemoveMethod) removes the
%       listed metabolites from every metabolite field, and the reactions rxnRemoveMethod selects
%       ('inclusive', the default: every reaction involving a removed metabolite; 'exclusive':
%       reactions involving only removed metabolites; 'legacy': reactions left with an empty
%       column). This test checks, on hand-built models: each method, an unknown method,
%       removeRxnFlag false, the removal of every metabolite, a model without reactions, the
%       "dummy" rule, and the constraints of a model with C (feature
%       20261208-110251-remove-rxns-mets-fixes).
%
% Tier (Constitution III-Coverage):
%     Tier 2 - model manipulation on hand-built models, no solver.
%
% Function under test:
%     src/reconstruction/refinement/removeMetabolites.m
%
% Coverage exemptions:
%     None.
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found.
%
% Authors:
%     - Written for feature 20261208-110251-remove-rxns-mets-fixes, 2026-12-08.

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testRemoveMetabolites'));
cd(fileDir);
prepareTest();

%% fixture: a chain A -> B -> C -> D, one reaction per step

m = struct();
m.S = sparse([-1 0 0 0; 1 -1 0 0; 0 1 -1 0; 0 0 1 -1]);
m.mets = {'A'; 'B'; 'C'; 'D'};
m.metNames = {'alpha'; 'beta'; 'gamma'; 'delta'};
m.rxns = {'R1'; 'R2'; 'R3'; 'R4'};
m.lb = zeros(4, 1);
m.ub = 10 * ones(4, 1);
m.c = [0; 0; 0; 1];
m.b = zeros(4, 1);
m.csense = repmat('E', 4, 1);

%% the default 'inclusive' removes every reaction that involves a removed metabolite

[o, rxnRemoved] = removeMetabolites(m, {'B'});
assert(isequal(o.mets, {'A'; 'C'; 'D'}) && isequal(o.metNames, {'alpha'; 'gamma'; 'delta'}));
assert(isequal(o.b, zeros(3, 1)) && isequal(o.csense, repmat('E', 3, 1)));
% B is made by R1 and used by R2
assert(isequal(rxnRemoved, {'R1'; 'R2'}) && isequal(o.rxns, {'R3'; 'R4'}));
% A stays, although no reaction uses it any more: only the listed metabolites are removed
assert(isequal(full(o.S), [0 0; -1 0; 1 -1]));
% a character vector names one metabolite; the same result
o2 = removeMetabolites(m, 'B');
assert(isequal(o2, o));
% a model with genes keeps them
mG = m;
mG.genes = {'g1'};
o2 = removeMetabolites(mG, {'B'});
assert(isequal(o2.genes, {'g1'}) && isequal(o2.rxns, {'R3'; 'R4'}));

%% 'exclusive' removes only the reactions that involve nothing but removed metabolites

[o, rxnRemoved] = removeMetabolites(m, {'A'; 'B'}, true, 'exclusive');
% R1 (A -> B) involves only removed metabolites; R2 (B -> C) also involves C
assert(isequal(rxnRemoved, {'R1'}));
assert(isequal(o.rxns, {'R2'; 'R3'; 'R4'}) && isequal(o.mets, {'C'; 'D'}));
assert(isequal(full(o.S), [1 -1 0; 0 1 -1]));
% nothing to remove: an empty list
[o, rxnRemoved] = removeMetabolites(m, {'B'}, true, 'exclusive');
assert(isequal(rxnRemoved, cell(0, 1)) && isequal(o.rxns, m.rxns));

%% 'legacy' removes every reaction whose column is empty after the removal

% R5 has no metabolite at all
mE = m;
mE.S = [m.S, sparse(4, 1)];
mE.rxns{5} = 'R5';
mE.lb(5) = 0;
mE.ub(5) = 10;
mE.c(5) = 0;
[o, rxnRemoved] = removeMetabolites(mE, {'A'; 'B'}, true, 'legacy');
assert(isequal(rxnRemoved, {'R1'; 'R5'}) && isequal(o.rxns, {'R2'; 'R3'; 'R4'}));
% 'exclusive' keeps R5, which involves no removed metabolite
[~, rxnRemoved] = removeMetabolites(mE, {'A'; 'B'}, true, 'exclusive');
assert(isequal(rxnRemoved, {'R1'}));

%% an unknown method stops

assert(verifyCobraFunctionError('removeMetabolites', 'inputs', {m, {'A'}, true, 'noSuchMethod'}, ...
    'testMessage', 'rxnRemoveMethod not recognised'));

%% removeRxnFlag false keeps every reaction

[o, rxnRemoved] = removeMetabolites(m, {'B'}, false);
assert(isequal(o.rxns, m.rxns) && isequal(o.mets, {'A'; 'C'; 'D'}));
assert(isequal(size(o.S), [3 4]));
% an empty list of reactions (it was the number [])
assert(isequal(rxnRemoved, cell(0, 1)));

%% removing every metabolite removes every reaction (it used to return the input model)

[o, rxnRemoved] = removeMetabolites(m, m.mets);
assert(isequal(size(o.S), [0 0]) && isempty(o.mets) && isempty(o.rxns));
assert(isempty(o.lb) && isempty(o.ub) && isempty(o.c) && isempty(o.b));
assert(isequal(rxnRemoved, m.rxns));
% with one output too
o = removeMetabolites(m, m.mets);
assert(isequal(size(o.S), [0 0]));

%% a model without reactions

e0 = struct();
e0.S = sparse(2, 0);
e0.mets = {'A'; 'B'};
e0.rxns = cell(0, 1);
e0.lb = zeros(0, 1);
e0.ub = zeros(0, 1);
e0.c = zeros(0, 1);
e0.b = zeros(2, 1);
e0.csense = ['E'; 'E'];
[o, rxnRemoved] = removeMetabolites(e0, {'A'});
assert(isequal(o.mets, {'B'}) && isequal(size(o.S), [1 0]) && isequal(o.b, 0));
assert(isempty(rxnRemoved) && iscell(rxnRemoved));

%% a "dummy" metabolite with a method given: no reaction is removed, with a warning

mDummy = m;
mDummy.mets{2} = 'B_dummy';
lastwarn('');
[o, rxnRemoved] = removeMetabolites(mDummy, {'B_dummy'}, true, 'inclusive');
assert(strcmp(lastwarn(), 'Detected the removal of dummy metabolites, not removing reactions'));
assert(isequal(o.rxns, m.rxns) && isequal(o.mets, {'A'; 'C'; 'D'}));
assert(isequal(rxnRemoved, cell(0, 1)));
% without a method, the dummy rule does not apply: the default removes R1 and R2
[~, rxnRemoved] = removeMetabolites(mDummy, {'B_dummy'});
assert(isequal(rxnRemoved, {'R1'; 'R2'}));

%% a model with constraints: they follow removeRxns' default

% mixed12: v1 + v2 <= 5 (shared by R1 and R2); only1: v1 <= 7
mC = m;
mC.C = sparse([1 1 0 0; 1 0 0 0]);
mC.d = [5; 7];
mC.dsense = ['L'; 'L'];
mC.ctrs = {'mixed12'; 'only1'};
[o, rxnRemoved] = removeMetabolites(mC, {'A'});
assert(isequal(rxnRemoved, {'R1'}));
% only1 is left without any reaction and is removed; mixed12 is kept as v2 <= 5
assert(isequal(o.ctrs, {'mixed12'}) && isequal(full(o.C), [1 0 0]) && isequal(o.d, 5));

% change the directory
cd(currentDir)
