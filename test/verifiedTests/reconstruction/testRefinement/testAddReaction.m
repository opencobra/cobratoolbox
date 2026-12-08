% The COBRAToolbox: testAddReaction.m
%
% Purpose:
%     - tests addReaction on a small model (no solver):
%       - a new reaction given by a metaboliteList without stoichCoeffList (or with an empty one)
%         gets the coefficient -1 for every metabolite, as documented;
%       - an existing reaction changed with a metaboliteList but no coefficients stops with the
%         error COBRA:addReaction:missingStoichCoeffs and the model is not changed;
%       - an existing reaction changed without subSystem keeps its subSystems entry exactly
%         (value and type), and an explicit subSystem replaces it;
%       - rxnIDexists is the position in model.rxns of an identical reaction;
%       - the rest of the function: the deprecated positional signature and its errors, an ID
%         that is already a variable, missing stoichiometry, rxnNames and subSystems fields
%         created when needed, the legacy subSystem field, repeated metabolites, gene name
%         translation, printLevel output, several identical reactions, and an inconsistent
%         model, which now stops instead of being returned corrupted.
%
% Tier (Constitution III-Coverage):
%     Tier 2 - model manipulation, no solver; hand-built three-reaction model (createModel).
%
% Function under test:
%     src/reconstruction/refinement/addReaction.m
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found.
%
% Coverage exemptions:
%     None.
%
% Authors:
%     - Feature 20261206-225119-add-rxns-rules-input, 2026-12-06 (the three defects recorded on
%       2026-11-25 by feature 20261113-142115-test-backfill-tiers are fixed and tested here).
%     - Full coverage of addReaction and two more fixes (a swallowed append error, a swallowed
%       parse error of the deprecated signature), same feature, 2026-12-06.

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testAddReaction'));
cd(fileDir);

prepareTest();

% R1: a -> b (gene g1), R2: b ->, R3: c ->; createModel stores each subsystem as a cell
model = createModel({'R1', 'R2', 'R3'}, {'', '', ''}, {'a[c] -> b[c]', 'b[c] -> ', 'c[c] -> '}, ...
    'grRuleList', {'g1', '', ''}, 'printLevel', 0);
% the column of a reaction, as a row in the order of model.mets
column = @(m, rxnID) full(m.S(:, strcmp(m.rxns, rxnID)))';

%% A new reaction from a metaboliteList without coefficients: every coefficient is -1
newModel = addReaction(model, 'N1', 'metaboliteList', {'a[c]', 'b[c]'});
assert(isequal(column(newModel, 'N1'), [-1 -1 0]));
% one metabolite: an exchange, the case the help names
newModel = addReaction(model, 'EX_c', 'metaboliteList', {'c[c]'});
assert(isequal(column(newModel, 'EX_c'), [0 0 -1]));
% an empty stoichCoeffList counts as not given
newModel = addReaction(model, 'N1', 'metaboliteList', {'a[c]', 'b[c]'}, 'stoichCoeffList', []);
assert(isequal(column(newModel, 'N1'), [-1 -1 0]));
% a metabolite new to the model is added, also with -1
newModel = addReaction(model, 'N1', 'metaboliteList', {'a[c]', 'd[c]'});
assert(strcmp(newModel.mets{end}, 'd[c]'));
assert(isequal(column(newModel, 'N1'), [-1 0 0 -1]));
% given coefficients, and a formula, are used as given
newModel = addReaction(model, 'N1', 'metaboliteList', {'a[c]', 'b[c]'}, 'stoichCoeffList', [-1 2]);
assert(isequal(column(newModel, 'N1'), [-1 2 0]));
newModel = addReaction(model, 'N1', 'reactionFormula', 'a[c] -> 2 b[c]');
assert(isequal(column(newModel, 'N1'), [-1 2 0]));

%% An existing reaction changed with a metaboliteList needs its coefficients
% before, R1's old coefficients (-1, 1) were paired with the new list by position: {b, a} turned
% R1 into b -> a, {a, c} into a -> c, and a longer list stopped with an index error
for metaboliteList = {{'a[c]', 'c[c]'}, {'b[c]', 'a[c]'}, {'c[c]'}, {'a[c]', 'b[c]', 'c[c]'}}
    try
        addReaction(model, 'R1', 'metaboliteList', metaboliteList{1});
        error('testAddReaction:noError', 'addReaction changed R1 without coefficients');
    catch ME
        assert(strcmp(ME.identifier, 'COBRA:addReaction:missingStoichCoeffs'));
        assert(contains(ME.message, 'R1'));
    end
end
% the same for a reaction with one coefficient
try
    addReaction(model, 'R2', 'metaboliteList', {'a[c]', 'c[c]'}, 'stoichCoeffList', []);
    error('testAddReaction:noError', 'addReaction changed R2 without coefficients');
catch ME
    assert(strcmp(ME.identifier, 'COBRA:addReaction:missingStoichCoeffs'));
end
% with coefficients, or a formula, the change is made
newModel = addReaction(model, 'R1', 'metaboliteList', {'a[c]', 'c[c]'}, 'stoichCoeffList', [-1 1]);
assert(isequal(column(newModel, 'R1'), [-1 0 1]));
newModel = addReaction(model, 'R1', 'reactionFormula', 'b[c] -> a[c]');
assert(isequal(column(newModel, 'R1'), [1 -1 0]));
% both a formula and a metaboliteList: an existing reaction takes the formula (no coefficients
% needed), a new reaction stops with an error, as the help states
newModel = addReaction(model, 'R1', 'metaboliteList', {'c[c]'}, 'reactionFormula', 'b[c] -> a[c]');
assert(isequal(column(newModel, 'R1'), [1 -1 0]));
assert(verifyCobraFunctionError('addReaction', 'inputs', {model, 'N1', 'metaboliteList', {'c[c]'}, ...
    'reactionFormula', 'b[c] -> a[c]'}));
% without a metaboliteList the reaction keeps its metabolites
newModel = addReaction(model, 'R1', 'lowerBound', -5);
assert(isequal(column(newModel, 'R1'), [-1 1 0]));
assert(newModel.lb(1) == -5);

%% Changing an existing reaction keeps its subsystem unless subSystem is given
cellModel = model;
cellModel.subSystems{1} = {'Glyc'};
cellModel.subSystems{2} = {'Tr'};
% a new bound: the bound changes, the subsystem and the gene rule stay
newModel = addReaction(cellModel, 'R1', 'lowerBound', -5);
assert(isequal(newModel.subSystems, cellModel.subSystems));
assert(newModel.lb(1) == -5);
assert(strcmp(newModel.grRules{1}, 'g1'));
% a new formula: the metabolites change, the subsystem stays
newModel = addReaction(cellModel, 'R2', 'reactionFormula', 'b[c] -> 2 c[c]');
assert(isequal(newModel.subSystems, cellModel.subSystems));
assert(isequal(column(newModel, 'R2'), [0 -1 2]));
% subsystems stored as text stay text
textModel = model;
textModel.subSystems = {'Glyc'; 'Tr'; ''};
newModel = addReaction(textModel, 'R1', 'lowerBound', -5);
assert(isequal(newModel.subSystems, textModel.subSystems));
% an explicit subSystem replaces it
newModel = addReaction(cellModel, 'R1', 'lowerBound', -5, 'subSystem', 'New');
assert(isequal(newModel.subSystems{1}, {'New'}));
assert(isequal(newModel.subSystems(2:3), cellModel.subSystems(2:3)));
% a new reaction without subSystem gets an empty subsystem, as before
newModel = addReaction(cellModel, 'N1', 'reactionFormula', 'a[c] -> b[c]');
assert(isequal(newModel.subSystems{end}, {''}));
assert(isequal(newModel.subSystems(1:3), cellModel.subSystems));

%% rxnIDexists is the position in model.rxns of an identical reaction
lastwarn('');
[newModel, rxnIDexists] = addReaction(model, 'N1', 'reactionFormula', 'a[c] -> b[c]', 'checkDuplicate', true);
assert(isequal(rxnIDexists, 1));
assert(strcmp(model.rxns{rxnIDexists}, 'R1'));
assert(isequal(newModel.rxns, model.rxns) && isequal(newModel.S, model.S));
assert(contains(lastwarn, 'Model already has the same reaction you tried to add: R1'));
% no identical reaction: empty, and the reaction is added
[newModel, rxnIDexists] = addReaction(model, 'N1', 'reactionFormula', 'a[c] -> 2 b[c]', 'checkDuplicate', true);
assert(isempty(rxnIDexists));
assert(strcmp(newModel.rxns{end}, 'N1'));

%% The deprecated positional signature
% addReaction(model, rxnID, formula)
newModel = addReaction(model, 'N1', 'a[c] -> 2 b[c]');
assert(isequal(column(newModel, 'N1'), [-1 2 0]));
assert(newModel.lb(end) == 0 && newModel.ub(end) == 1000);
% a {ID, name} pair as rxnID
newModel = addReaction(model, {'N1', 'Name one'}, 'a[c] -> b[c]');
assert(strcmp(newModel.rxns{end}, 'N1') && strcmp(newModel.rxnNames{end}, 'Name one'));
% addReaction(model, rxnID, metaboliteList, stoichCoeffList, revFlag, lowerBound, upperBound,
% objCoeff, subSystem, grRule)
newModel = addReaction(model, 'N1', {'a[c]', 'b[c]'}, [-1 2]);
assert(isequal(column(newModel, 'N1'), [-1 2 0]));
assert(newModel.lb(end) == -1000);
newModel = addReaction(model, 'N1', {'a[c]', 'b[c]'}, [-1 1], false, 0, 10, 1, 'Sub', 'g2');
assert(isequal(column(newModel, 'N1'), [-1 1 0]));
assert(isequal([newModel.lb(end), newModel.ub(end), newModel.c(end)], [0 10 1]));
assert(isequal(newModel.subSystems{end}, {'Sub'}) && strcmp(newModel.grRules{end}, 'g2'));
assert(any(strcmp(newModel.genes, 'g2')));
% a formula with an empty second argument
newModel = addReaction(model, 'N1', 'a[c] -> b[c]', [], false);
assert(isequal(column(newModel, 'N1'), [-1 1 0]) && newModel.lb(end) == 0);
% a metabolite list without coefficients is refused by this signature
assert(verifyCobraFunctionError('addReaction', 'inputs', {model, 'N1', {'a[c]'}}, ...
    'testMessage', 'Missing stoichiometry information'));
% a text that is not a parameter name
assert(verifyCobraFunctionError('addReaction', 'inputs', {model, 'N1', 'bogus', 5}, 'testMessage', ...
    '''bogus'' is not a valid parameter name or it does not fit to the deprecated signature of addReaction.'));
% an invalid input stops with the parser's error (before, a text coefficient was ignored)
assert(verifyCobraFunctionError('addReaction', 'inputs', {model, 'N1', {'a[c]', 'b[c]'}, 'x'}));

%% Inputs that stop
% an ID that is already a variable of the model
modelWithVar = addCOBRAVariables(model, {'V1'});
assert(verifyCobraFunctionError('addReaction', 'inputs', {modelWithVar, 'V1', 'reactionFormula', 'a[c] -> b[c]'}, ...
    'testMessage', 'V1 is already the ID of a variable in the model, reactions and variables are not allowed to have the same ID!'));
% no stoichiometry
assert(verifyCobraFunctionError('addReaction', 'inputs', {model, 'N1', 'lowerBound', -1}));
% an inconsistent model (S has more rows than mets): the call stops, before it printed 'test'
% and returned the reaction added to rxns and the bounds but not to S
badModel = model;
badModel.S(end + 1, :) = 0;
assert(verifyCobraFunctionError('addReaction', 'inputs', {badModel, 'N1', 'reactionFormula', 'a[c] -> b[c]'}));

%% Fields created when needed, and the legacy subSystem field
% rxnNames: created for a reactionName, otherwise not
noNames = rmfield(model, 'rxnNames');
newModel = addReaction(noNames, 'N1', 'reactionFormula', 'a[c] -> b[c]', 'reactionName', 'nm');
assert(isequal(newModel.rxnNames, {''; ''; ''; 'nm'}));
newModel = addReaction(noNames, 'N1', 'reactionFormula', 'a[c] -> b[c]');
assert(~isfield(newModel, 'rxnNames'));
% subSystems: created for a subSystem, otherwise not
noSub = rmfield(model, 'subSystems');
newModel = addReaction(noSub, 'N1', 'reactionFormula', 'a[c] -> b[c]', 'subSystem', 'S1');
assert(isequal(newModel.subSystems, {{''}; {''}; {''}; {'S1'}}));
newModel = addReaction(noSub, 'N1', 'reactionFormula', 'a[c] -> b[c]');
assert(~isfield(newModel, 'subSystems'));
% the legacy subSystem field is not used for the result: an existing reaction changed without
% subSystem leaves it as it is, and no subSystems field is created
legacyModel = noSub;
legacyModel.subSystem = {'L1'; 'L2'; 'L3'};
newModel = addReaction(legacyModel, 'R1', 'lowerBound', -5);
assert(isequal(newModel.subSystem, legacyModel.subSystem) && ~isfield(newModel, 'subSystems'));
assert(newModel.lb(1) == -5);

%% Repeated metabolites are combined, with a warning
lastwarn('');
newModel = addReaction(model, 'N1', 'reactionFormula', 'a[c] + a[c] -> b[c]');
assert(isequal(column(newModel, 'N1'), [-2 1 0]));
assert(strcmp(lastwarn, 'Repeated mets in the formula for rxn ''N1''. Combine the stoichiometry.'));
newModel = addReaction(model, 'N1', 'metaboliteList', {'a[c]', 'b[c]', 'a[c]'}, 'stoichCoeffList', [-1 1 -2]);
assert(isequal(column(newModel, 'N1'), [-3 1 0]));

%% Gene rules: translated names, and a model without genes
newModel = addReaction(model, 'N1', 'reactionFormula', 'a[c] -> b[c]', 'geneRule', 'cA or cB', ...
    'geneNameList', {'cA'; 'cB'}, 'systNameList', {'g1'; 'sB'});
assert(strcmp(newModel.grRules{end}, 'g1 or sB'));
% (the gene list itself is changeGeneAssociation's work, whose translation defect is fixed and
% tested in #2730; it is not asserted here)
noGenes = rmfield(model, {'genes', 'rules', 'grRules'});
newModel = addReaction(noGenes, 'N1', 'reactionFormula', 'a[c] -> b[c]');
assert(~isfield(newModel, 'genes') && isequal(column(newModel, 'N1'), [-1 1 0]));

%% printLevel output
output = evalc('addReaction(model, ''N1'', ''reactionFormula'', ''a[c] -> d[c]'', ''printLevel'', 1);');
assert(contains(output, 'N1') && contains(output, 'a[c]') && contains(output, 'd[c]'));
assert(~contains(output, 'not in model'));
output = evalc('addReaction(model, ''N1'', ''reactionFormula'', ''a[c] -> d[c]'', ''printLevel'', 2);');
assert(contains(output, 'Metabolite d[c] not in model - added to the model'));

%% Several identical reactions: the first is returned
twoSame = addReaction(model, 'R4', 'reactionFormula', 'a[c] -> b[c]');
[newModel, rxnIDexists] = addReaction(twoSame, 'N1', 'reactionFormula', 'a[c] -> b[c]', 'checkDuplicate', true);
assert(isequal(rxnIDexists, 1));
assert(isequal(newModel.rxns, twoSame.rxns));

% change the directory
cd(currentDir)
