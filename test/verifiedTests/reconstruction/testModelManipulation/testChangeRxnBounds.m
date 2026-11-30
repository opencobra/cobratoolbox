% The COBRAToolbox: testChangeRxnBounds.m
%
% Purpose:
%     - Tests the changeRxnBounds function
%     - A reaction ID that occurs more than once in the model: the bounds of every copy are
%       changed, each copy getting the value and bound type given for its name, with a warning
%       naming the duplicated reaction (feature 20261130-122828-duplicate-rxn-ids).
%
% Function under test:
%     src/analysis/FBA/changeRxnBounds.m
%
% Tier (Constitution III-Coverage):
%     Tier 1 - no genome-scale model, no solver; the toy model is written by hand.
%
% Coverage exemptions:
%     None. Every executable line is reached below.
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found.
%
% Author:
%     - Original file: Stefania Magnusdottir
%     - Coverage completed by feature 20261104-115314-test-coverage-100, 2026-11-04.
%     - Duplicate reaction IDs, feature 20261130-122828-duplicate-rxn-ids, 2026-11-30.

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testChangeRxnBounds'));
cd(fileDir);

% this test needs no solver, toolbox or particular operating system
prepareTest();

% define the test model
toyModel = struct;
toyModel.rxns = {'Rxn1'; 'Rxn2'; 'Rxn3'};
toyModel.lb = [0; 0; 0];
toyModel.ub = [0; 0; 0];

% test default ('b') on one rxn
modelNew = changeRxnBounds(toyModel, 'Rxn1', 10);
assert(isequal(modelNew.lb, [10; 0; 0]))
assert(isequal(modelNew.ub, [10; 0; 0]))

% test different values and multiple bound types, include rxn not in model
modelNew = changeRxnBounds(toyModel, {'Rxn1'; 'Rxn2'; 'Rxn3'; 'Rxn4'}, ...
    [10; 20; 30; 40], {'l'; 'u'; 'b'; 'l'});
assert(isequal(modelNew.lb, [10 ; 0; 30]))
assert(isequal(modelNew.ub, [0; 20; 30]))

%try single and variable boundary value with different bound types
boundType={'l'; 'u'; 'b'};
for i = 1:length(boundType) - 1
    % test different values with single bound type
    modelNew = changeRxnBounds(toyModel, toyModel.rxns, [10; 20; 30], boundType{i});
    switch lower(boundType{i})
        case 'u'
            assert(isequal(modelNew.lb, toyModel.lb))
            assert(isequal(modelNew.ub, [10; 20; 30]))
        case 'l'
            assert(isequal(modelNew.ub, toyModel.ub))
            assert(isequal(modelNew.lb, [10; 20; 30]))
        case 'b'
            assert(isequal(modelNew.ub, [10; 20; 30]))
            assert(isequal(modelNew.lb, [10; 20; 30]))
    end
    % test single value with single bound type
    modelNew = changeRxnBounds(toyModel, toyModel.rxns, 10, boundType{i});
    switch lower(boundType{i})
        case 'u'
            assert(isequal(modelNew.lb, toyModel.lb))
            assert(isequal(modelNew.ub, 10 * ones(3, 1)))
        case 'l'
            assert(isequal(modelNew.ub, toyModel.ub))
            assert(isequal(modelNew.lb, 10 * ones(3, 1)))
        case 'b'
            assert(isequal(modelNew.ub, 10 * ones(3, 1)))
            assert(isequal(modelNew.lb, 10 * ones(3, 1)))
    end
end

% test single rxn input, not in model. Should not affect model bounds.
% Affects a different line in the code than the Rxn4 in test above
modelNew = changeRxnBounds(toyModel, 'Rxn4', 10);
assert(isequal(modelNew.lb, toyModel.lb))
assert(isequal(modelNew.ub, toyModel.ub))

% test that error is thrown if values and rxn list have different lengths
try
    modelNew = changeRxnBounds(toyModel, 'Rxn1', [10; 20], 'l');
catch ME
    assert(length(ME.message) > 0)
end

%% one value with a list of bound types is applied to every listed reaction
modelNew = changeRxnBounds(toyModel, {'Rxn1'; 'Rxn2'; 'Rxn3'}, 7, {'l'; 'u'; 'b'});
assert(isequal(modelNew.lb, [7; 0; 7]))
assert(isequal(modelNew.ub, [0; 7; 7]))

%% a reaction ID that occurs twice: every copy is changed, with a warning

% Rxn1 at positions 1 and 4
dupModel = toyModel;
dupModel.rxns = {'Rxn1'; 'Rxn2'; 'Rxn3'; 'Rxn1'};
dupModel.lb = [0; 0; 0; 0];
dupModel.ub = [10; 10; 10; 5];
dupMessage = ['changeRxnBounds: these reactions occur more than once in the model, and the ' ...
    'bounds were changed on all copies: Rxn1 (2 copies)'];

% one name, one bound type: both copies get the new upper bound
lastwarn('');
modelNew = changeRxnBounds(dupModel, 'Rxn1', 0, 'u');
assert(isequal(modelNew.ub, [0; 10; 10; 0]))
assert(isequal(modelNew.lb, dupModel.lb))
[msg, msgID] = lastwarn();
assert(strcmp(msg, dupMessage) && strcmp(msgID, 'COBRA:changeRxnBounds:duplicateRxns'))

% the default bound type ('b') on a cell list
modelNew = changeRxnBounds(dupModel, {'Rxn1'}, 3);
assert(isequal(modelNew.lb, [3; 0; 0; 3]) && isequal(modelNew.ub, [3; 10; 10; 3]))

% one value per name: each copy of Rxn1 gets Rxn1's value, Rxn2 its own
modelNew = changeRxnBounds(dupModel, {'Rxn1'; 'Rxn2'}, [0; 7], 'u');
assert(isequal(modelNew.ub, [0; 7; 10; 0]))

% one value and one bound type per name, with a name that is not in the model
lastwarn('');
modelNew = changeRxnBounds(dupModel, {'Rxn2'; 'Rxn1'; 'Rxn9'}, [7; -1; 4], {'u'; 'l'; 'b'});
assert(isequal(modelNew.ub, [10; 7; 10; 5]))
assert(isequal(modelNew.lb, [-1; 0; 0; -1]))
% the missing name is still reported, as before
assert(strcmp(lastwarn, 'Reaction Rxn9 not in model'))

% a list that names no duplicated reaction changes what it names, without the new warning
lastwarn('');
modelNew = changeRxnBounds(dupModel, {'Rxn2'; 'Rxn3'}, 1, 'l');
assert(isequal(modelNew.lb, [0; 1; 1; 0]))
assert(isempty(lastwarn))

% change the directory
cd(currentDir)
