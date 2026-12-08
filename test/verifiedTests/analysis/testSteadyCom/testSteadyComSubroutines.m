% The COBRAToolbox: testSteadyComSubroutines.m
%
% Purpose:
%     - SteadyComSubroutines dispatches the helper routines of SteadyCom, SteadyComFVA and
%       SteadyComPOA: initialize, solveCobraLP_arg, infoCom2indCom, rxnList2objMatrix, updateLPcom
%       and getParams. This test checks each routine on a hand-built two-organism community model:
%       initialize with infoCom only (indCom is built from it), indCom only, both and neither, its
%       parameter arguments and the ibm_cplex settings; the solveCobraLP arguments that SteadyCom
%       treats specially; infoCom2indCom in both directions, with and without the optional fields;
%       every input form of rxnList2objMatrix; the construction and the update of the community LP
%       matrix by updateLPcom; every parameter of getParams and its defaults.
%     - The default values that getParams returns are copied from the default list of the
%       function itself; they guard against an unintended change of a default, not its correctness.
%     - The ibm_cplex settings of initialize are reached by selecting 'ibm_cplex' in the global
%       CBT_LP_SOLVER for three calls (initialize only reads the name; no CPLEX call is made), and
%       the LP solver is restored afterwards.
%
% Function under test:
%     src/analysis/multiSpecies/SteadyCom/subroutines/SteadyComSubroutines.m
%
% Tier (Constitution III-Coverage):
%     Tier 2 - a hand-built community model, no solver (getCobraSolverParams reads parameter
%     values only).
%
% Coverage exemptions:
%     line 404 - the default of grCur when it is not given: a call without grCur has one input,
%     so BMcon is not given either, and the call stops at line 441 (defect below).
%
% Known defects documented (NOT tested, NOT fixed here):
%     - DEFECT: 'updateLPcom' called without BMcon stops although grCur and GRfx have defaults
%       SEVERITY: unusable-option
%       TRIGGER: SteadyComSubroutines('updateLPcom', modelCom), ('updateLPcom', modelCom, grCur)
%       or ('updateLPcom', modelCom, grCur, GRfx), i.e. fewer than four inputs
%       OBSERVED: 'Not enough input arguments.' at line 441 (MATLAB R2025a): LPproblem is not
%       given, so the LP matrix is constructed, and BMcon, which has no default, is read
%       EXPECTED: the LP matrix is constructed, as the help says for an LPproblem that is not
%       given; lines 403-411 set the defaults of grCur and GRfx for these shorter calls, so an
%       absent BMcon would add no biomass constraint
%       LINES: 403-404, 408-413, 441
%
% Authors:
%     - Generated for feature 20261113-142115-test-backfill-tiers, 2026-11-16 (quarantined for the
%       defect of 'initialize', which read modelCom.indCom before building it from infoCom).
%     - Full test of every routine, feature 20261208-133922-blocker-batch-a, 2026-12-08 (that
%       defect is fixed).

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testSteadyComSubroutines'));
cd(fileDir);

% declare the requirements of this test. No routine solves an LP, so this test needs no solver,
% MATLAB toolbox or particular operating system
prepareTest();

%% fixture: a two-organism community model, built by hand
% Org1 and Org2 each take up a[u] from the community space into a[e], transport it into the
% cytosol (TransA) and convert it into biomass (BIOMASS). Org1 also takes up b[u], which Org2
% does not. The organism reactions come first and the community exchange reactions last, as
% createMultipleSpeciesModel orders them (updateLPcom relies on this order).
modelCom = struct();
modelCom.rxns = {'Org1IEX_a[u]tr'; 'Org1IEX_b[u]tr'; 'Org1TransA'; 'Org1BIOMASS'; ...
    'Org2IEX_a[u]tr'; 'Org2TransA'; 'Org2BIOMASS'; 'EX_a[u]'; 'EX_b[u]'};
modelCom.mets = {'Org1a[e]'; 'Org1b[e]'; 'Org1a[c]'; 'Org2a[e]'; 'Org2a[c]'; 'a[u]'; 'b[u]'};
%                 IEXa IEXb TrA BM1 IEXa TrA BM2 EXa EXb
modelCom.S = sparse([ 1    0   -1   0    0    0    0    0    0;   % Org1a[e]
                      0    1    0   0    0    0    0    0    0;   % Org1b[e]
                      0    0    1  -1    0    0    0    0    0;   % Org1a[c]
                      0    0    0   0    1   -1    0    0    0;   % Org2a[e]
                      0    0    0   0    0    1   -1    0    0;   % Org2a[c]
                     -1    0    0   0   -1    0    0   -1    0;   % a[u]
                      0   -1    0   0    0    0    0    0   -1]); % b[u]
modelCom.b = zeros(7, 1);
modelCom.c = zeros(9, 1);
modelCom.lb = [-1000; -1000; 0; 0; -1000; 0; 0; -10; -5];
modelCom.ub = [1000; 1000; 1000; 1000; 1000; 1000; 1000; 1000; 1000];
[nMets, nRxns] = size(modelCom.S);

% the community structure with reaction and metabolite names (as getMultiSpeciesModelId returns)
infoCom = struct();
infoCom.spAbbr = {'Org1'; 'Org2'};
infoCom.spName = {'Organism one'; 'Organism two'};
infoCom.spBm = {'Org1BIOMASS'; 'Org2BIOMASS'};
infoCom.EXcom = {'EX_a[u]'; 'EX_b[u]'};
infoCom.EXsp = {'Org1IEX_a[u]tr', 'Org2IEX_a[u]tr'; 'Org1IEX_b[u]tr', ''};
infoCom.Mcom = {'a[u]'; 'b[u]'};
infoCom.Msp = {'Org1a[e]', 'Org2a[e]'; 'Org1b[e]', ''};
infoCom.rxnSps = [repmat({'Org1'}, 4, 1); repmat({'Org2'}, 3, 1); {'com'; 'com'}];
infoCom.metSps = [repmat({'Org1'}, 3, 1); repmat({'Org2'}, 2, 1); {'com'; 'com'}];

% the same structure with indices, written out by hand from the fixture above
indCom = struct();
indCom.spBm = [4; 7];
indCom.EXcom = [8; 9];
indCom.EXsp = [1, 5; 2, 0];
indCom.Mcom = [6; 7];
indCom.Msp = [1, 4; 2, 0];
indCom.rxnSps = [1; 1; 1; 1; 2; 2; 2; 0; 0];
indCom.metSps = [1; 1; 1; 2; 2; 0; 0];

modelInfoOnly = modelCom;
modelInfoOnly.infoCom = infoCom;
modelIndOnly = modelCom;
modelIndOnly.indCom = indCom;
modelBoth = modelInfoOnly;
modelBoth.indCom = indCom;

%% dispatcher: an unknown purpose returns an empty output
assert(isempty(SteadyComSubroutines('noSuchPurpose')));

%% initialize: a model with infoCom only gets indCom built from infoCom
% (before feature 20261208-133922-blocker-batch-a, this call stopped with 'Unrecognized field
% name "indCom"' because nSp and nRxnSp were read from indCom before it was built)
[modelOut, ibm_cplex, feasTol, solverParams, parameters, varNameDisp, xName, m, n, nSp, nRxnSp] = ...
    SteadyComSubroutines('initialize', modelInfoOnly);
% indCom is added and equals the indices of the hand-built fixture; nothing else changes
assert(isequal(modelOut.indCom, indCom));
assert(isequal(rmfield(modelOut, 'indCom'), modelInfoOnly));
% sizes, organisms and organism-specific reactions come from the built indCom
assert(m == nMets && n == nRxns && nSp == 2 && nRxnSp == 7);
% no solver-specific structure and no name-value pair is given
assert(isequal(solverParams, struct()) && isempty(fieldnames(parameters)));
% the feasibility tolerance is the global LP setting
assert(feasTol == getCobraSolverParams('LP', 'feasTol'));
% the solver is not ibm_cplex in this test (see the ibm_cplex section below)
assert(~ibm_cplex);
% with infoCom, the biomass variables are named after the organism abbreviations, and xName
% holds the alternative names X_1, X_2
assert(isequal(varNameDisp, [modelCom.rxns; {'X_Org1'; 'X_Org2'}]));
assert(isequal(xName, {'X_1'; 'X_2'}));

%% initialize: a model with indCom only, and with both
[modelOut, ~, ~, ~, ~, varNameDisp, xName, m, n, nSp, nRxnSp] = ...
    SteadyComSubroutines('initialize', modelIndOnly);
% the model is returned unchanged; without infoCom the biomass variables are X_1, X_2 and there
% is no alternative name
assert(isequal(modelOut, modelIndOnly));
assert(m == nMets && n == nRxns && nSp == 2 && nRxnSp == 7);
assert(isequal(varNameDisp, [modelCom.rxns; {'X_1'; 'X_2'}]));
assert(isequal(xName, {}));

% a given indCom is kept as it is, even when infoCom is present
modelBothMarked = modelBoth;
modelBothMarked.indCom.spBm = [7; 4];
modelOut = SteadyComSubroutines('initialize', modelBothMarked);
assert(isequal(modelOut, modelBothMarked));

%% initialize: neither infoCom nor indCom, or an infoCom without a required field, is an error
% (the message ends with the two characters \n, as error prints a single argument literally)
assert(verifyCobraFunctionError('SteadyComSubroutines', 'inputs', {'initialize', modelCom}, ...
    'testMessage', '*.infoCom or *.indCom must be provided.\n'));
modelBadInfo = modelCom;
modelBadInfo.infoCom = rmfield(infoCom, 'metSps');
assert(verifyCobraFunctionError('SteadyComSubroutines', 'inputs', {'initialize', modelBadInfo}, ...
    'testMessage', '*.infoCom or *.indCom must be provided.\n'));
modelBadInfo.infoCom = 'not a structure';
assert(verifyCobraFunctionError('SteadyComSubroutines', 'inputs', {'initialize', modelBadInfo}, ...
    'testMessage', '*.infoCom or *.indCom must be provided.\n'));

%% initialize: parameter arguments
% name-value pairs set the parameters, and a given feasTol is returned; 'default' is ignored;
% solver-specific structures, first and last, are merged into solverParams
[~, ~, feasTol, solverParams, parameters] = SteadyComSubroutines('initialize', modelIndOnly, ...
    struct('first', 1), 'default', 'feasTol', 1e-8, 'printLevel', 0, struct('last', 2));
assert(feasTol == 1e-8);
assert(isequal(parameters, struct('feasTol', 1e-8, 'printLevel', 0)));
assert(isequal(solverParams, struct('first', 1, 'last', 2)));

% a solver-specific structure between the name-value pairs is an error
assert(verifyCobraFunctionError('SteadyComSubroutines', 'inputs', ...
    {'initialize', modelIndOnly, 'feasTol', struct('a', 1), 1e-8}, 'testMessage', ...
    ['Invalid parameter input (solver-specific parameter structure must be either the 1st or ' ...
    'the last arguement among the parameter arguments.']));
% an incomplete name-value pair is an error
assert(verifyCobraFunctionError('SteadyComSubroutines', 'inputs', ...
    {'initialize', modelIndOnly, 'feasTol', 1e-8, 'printLevel'}, 'testMessage', ...
    'Invalid parameter name-value pairs.'));

%% initialize: the settings for the solver ibm_cplex
% initialize only reads the name of the LP solver, so selecting 'ibm_cplex' in the global
% reaches these settings without CPLEX; the LP solver is restored at the end of the section,
% also when an assertion fails
global CBT_LP_SOLVER
savedLPsolver = CBT_LP_SOLVER;
CBT_LP_SOLVER = 'ibm_cplex';
try
    % without a solver-specific structure, the default CPLEX parameters are used, with the
    % feasibility tolerance of the COBRA settings
    [~, ibm_cplex, feasTol, solverParams] = SteadyComSubroutines('initialize', modelIndOnly, 'feasTol', 1e-7);
    cplexDefault = SteadyComSubroutines('getParams', 'CplexParam');
    cplexDefault.simplex.tolerances.feasibility = 1e-7;
    assert(ibm_cplex && feasTol == 1e-7);
    assert(isequal(solverParams, cplexDefault));
    % a feasibility tolerance in the CPLEX structure overrides the COBRA setting
    cplexGiven = struct('simplex', struct('tolerances', struct('feasibility', 1e-9)));
    [~, ~, feasTol, solverParams] = SteadyComSubroutines('initialize', modelIndOnly, 'feasTol', 1e-7, cplexGiven);
    assert(feasTol == 1e-9);
    assert(isequal(solverParams, cplexGiven));
    % a CPLEX structure without it receives the COBRA setting
    [~, ~, feasTol, solverParams] = SteadyComSubroutines('initialize', modelIndOnly, 'feasTol', 1e-7, ...
        struct('threads', 1));
    assert(feasTol == 1e-7);
    assert(isequal(solverParams.threads, 1) && solverParams.simplex.tolerances.feasibility == 1e-7);
catch cplexError
    CBT_LP_SOLVER = savedLPsolver;
    rethrow(cplexError);
end
CBT_LP_SOLVER = savedLPsolver;

%% solveCobraLP_arg: printLevel, minNorm and saveInput are passed to the SteadyCom options
arg = {'printLevel', 2, 'minNorm', 1e-6, 'saveInput', 'LPfile'};
parameters = struct('printLevel', 2, 'minNorm', 1e-6, 'saveInput', 'LPfile');
[options, argOut] = SteadyComSubroutines('solveCobraLP_arg', struct('other', 1), parameters, arg);
% printLevel becomes verbFlag; a nonzero minNorm switches minNorm on and is set to 0 in the
% arguments passed on; saveInput names the saved model, FVA and POA files and is removed
assert(isequal(options, struct('other', 1, 'verbFlag', 2, 'minNorm', true, ...
    'saveModel', 'LPfile', 'saveFVA', 'LPfile_fva', 'savePOA', 'LPfile_poa')));
assert(isequal(argOut, {'printLevel', 2, 'minNorm', 0}));
% a zero minNorm switches it off; without these parameters nothing changes
[options, argOut] = SteadyComSubroutines('solveCobraLP_arg', struct(), struct('minNorm', 0), {'minNorm', 0});
assert(isequal(options, struct('minNorm', false)) && isequal(argOut, {'minNorm', 0}));
[options, argOut] = SteadyComSubroutines('solveCobraLP_arg', struct('other', 1), struct(), {'feasTol', 1e-8});
assert(isequal(options, struct('other', 1)) && isequal(argOut, {'feasTol', 1e-8}));

%% infoCom2indCom: from names to indices
% infoCom is taken from the model when it is not given
assert(isequal(SteadyComSubroutines('infoCom2indCom', modelInfoOnly), indCom));
assert(isequal(SteadyComSubroutines('infoCom2indCom', modelCom, infoCom), indCom));
% without infoCom in the model and in the call, it is an error
assert(verifyCobraFunctionError('SteadyComSubroutines', 'inputs', {'infoCom2indCom', modelCom}, ...
    'testMessage', 'infoCom must be provided.\n'));

% the optional fields: ATP maintenance, the reactions of rxnSD, and the host exchange
% reactions and metabolites, given and empty
infoComFull = infoCom;
infoComFull.spATPM = {'Org1TransA'; 'Org2TransA'};
infoComFull.rxnSD = {'Org1IEX_b[u]tr'};
infoComFull.EXhost = {'EX_b[u]'};
infoComFull.Mhost = {'b[u]'};
indComFull = SteadyComSubroutines('infoCom2indCom', modelCom, infoComFull);
expected = indCom;
expected.spATPM = [3; 6];
expected.rxnSD = 2;
expected.EXhost = 9;
expected.Mhost = 7;
assert(isequal(orderfields(indComFull), orderfields(expected)));
infoComEmptyHost = infoCom;
infoComEmptyHost.EXhost = {};
infoComEmptyHost.Mhost = {};
indComEmptyHost = SteadyComSubroutines('infoCom2indCom', modelCom, infoComEmptyHost);
assert(isequal(indComEmptyHost.EXhost, zeros(0, 1)) && isequal(indComEmptyHost.Mhost, zeros(0, 1)));

% without spBm, only the required fields are converted
indComNoBm = SteadyComSubroutines('infoCom2indCom', modelCom, rmfield(infoCom, 'spBm'));
assert(isequal(indComNoBm, rmfield(indCom, 'spBm')));

%% infoCom2indCom: from indices back to names
% with spAbbr and spName, the indices of every field give back the names
infoComBack = SteadyComSubroutines('infoCom2indCom', modelCom, indComFull, true, ...
    infoCom.spAbbr, infoCom.spName);
assert(isequal(orderfields(infoComBack), orderfields(infoComFull)));
% empty host fields give empty cell arrays
infoComBack = SteadyComSubroutines('infoCom2indCom', modelCom, indComEmptyHost, true, infoCom.spAbbr);
assert(isequal(infoComBack.EXhost, cell(0, 1)) && isequal(infoComBack.Mhost, cell(0, 1)));
% spName defaults to spAbbr
assert(isequal(infoComBack.spName, infoCom.spAbbr));
% without the optional fields, only the required fields are converted
infoComBack = SteadyComSubroutines('infoCom2indCom', modelCom, rmfield(indCom, 'spBm'), true, infoCom.spAbbr);
expected = rmfield(infoCom, 'spBm');
expected.spName = infoCom.spAbbr;
assert(isequal(orderfields(infoComBack), orderfields(expected)));
% the organisms' abbreviations are required
assert(verifyCobraFunctionError('SteadyComSubroutines', 'inputs', ...
    {'infoCom2indCom', modelCom, indCom, true}, 'testMessage', ...
    'spAbbr must be provided to get the organisms'' abbreviations'));

%% rxnList2objMatrix: every input form gives a (#rxns + #organisms)-by-K matrix
nVar = nRxns + 2;
varNameDisp = [modelCom.rxns; {'X_Org1'; 'X_Org2'}];
xName = {'X_1'; 'X_2'};
% a single reaction ID
objMatrix = SteadyComSubroutines('rxnList2objMatrix', 'Org1BIOMASS', varNameDisp, xName, nRxns, nVar, 'rxnNameList');
assert(isequal(objMatrix, sparse(4, 1, 1, nVar, 1)));
% a cell array of reaction IDs, biomass variable names (also the alternative names X_k) and a
% cell array of IDs for the uniform sum of these variables
objMatrix = SteadyComSubroutines('rxnList2objMatrix', {'X_Org2'; 'X_1'; {'EX_a[u]', 'X_2'}}, ...
    varNameDisp, xName, nRxns, nVar, 'rxnNameList');
assert(isequal(objMatrix, sparse([11; 10; 8; 11], [1; 2; 3; 3], 1, nVar, 3)));
% a numeric matrix with #rxns to #rxns + #organisms rows is padded with zero rows
objIn = [eye(nRxns, 2)];
objMatrix = SteadyComSubroutines('rxnList2objMatrix', objIn, varNameDisp, xName, nRxns, nVar, 'rxnNameList');
assert(isequal(objMatrix, sparse([objIn; zeros(2, 2)])));
% a row vector of indices, the biomass of organism k being #rxns + k
objMatrix = SteadyComSubroutines('rxnList2objMatrix', [3, 10], varNameDisp, xName, nRxns, nVar, 'rxnNameList');
assert(isequal(objMatrix, sparse([3; 10], [1; 2], 1, nVar, 2)));

% invalid inputs are errors that name the option
assert(verifyCobraFunctionError('SteadyComSubroutines', 'inputs', ...
    {'rxnList2objMatrix', ones(2, 2), varNameDisp, xName, nRxns, nVar, 'rxnNameList'}, 'testMessage', ...
    sprintf(['Invalid numerical input of rxnNameList.\n', ...
    'Either a (#rxns + #organisms)-by-K matrix for K targets to be analyzed,\n' ...
    'or an index row vector v (but not column vector)'])));
% an unknown name, alone or in a cell array of names, with or without alternative names
assert(verifyCobraFunctionError('SteadyComSubroutines', 'inputs', ...
    {'rxnList2objMatrix', {'Org1BIOMASS'; 'noSuchRxn'}, varNameDisp, xName, nRxns, nVar, 'rxnNameList'}, ...
    'testMessage', 'Invalid names in options.rxnNameList: #2 noSuchRxn'));
assert(verifyCobraFunctionError('SteadyComSubroutines', 'inputs', ...
    {'rxnList2objMatrix', {{'Org1BIOMASS', 'noSuchRxn', 'X_3'}}, varNameDisp, xName, nRxns, nVar, 'pairList'}, ...
    'testMessage', 'Invalid names in options.pairList: #1 noSuchRxn, X_3'));
assert(verifyCobraFunctionError('SteadyComSubroutines', 'inputs', ...
    {'rxnList2objMatrix', 'X_1', modelCom.rxns, {}, nRxns, nVar, 'rxnNameList'}, ...
    'testMessage', 'Invalid names in options.rxnNameList: #1 X_1'));
% an input that is neither numeric nor a cell array
assert(verifyCobraFunctionError('SteadyComSubroutines', 'inputs', ...
    {'rxnList2objMatrix', struct(), varNameDisp, xName, nRxns, nVar, 'rxnNameList'}, ...
    'testMessage', 'Invalid input of rxnNameList. Either cell array or numeric input.'));

%% updateLPcom: construction of the community LP matrix
% The variables are the fluxes v (n) and the biomasses X (nSp). The rows are S*v = b, then
% v_j - ub_j*X_k <= 0 and -v_j + lb_j*X_k <= 0 for each reaction j of organism k, then
% BMgdw_k*v_biomass(k) - gr_k*X_k = 0, then the biomass constraints BMcon*X. The expected matrix
% is written row by row from this definition.
nRxnSp = 7;
expectedA = @(gr, BMgdw) [full(modelCom.S), zeros(nMets, 2); ...
    eye(nRxnSp, nRxns), -diag(modelCom.ub(1:nRxnSp)) * full(sparse(1:nRxnSp, indCom.rxnSps(1:nRxnSp), 1, nRxnSp, 2)); ...
    -eye(nRxnSp, nRxns), diag(modelCom.lb(1:nRxnSp)) * full(sparse(1:nRxnSp, indCom.rxnSps(1:nRxnSp), 1, nRxnSp, 2)); ...
    full(sparse([1; 2], indCom.spBm, BMgdw, 2, nRxns)), -diag(gr)];

% a fixed growth rate (GRfx) replaces grCur for its organism; BMgdw defaults to 1; an empty
% LPproblem gives a matrix
GRfx = [NaN; 0.3];
A = SteadyComSubroutines('updateLPcom', modelBoth, 0.1, GRfx, [], []);
assert(~isstruct(A) && isequal(full(A), expectedA([0.1; 0.3], [1; 1])));
% the gram dry weights of the organisms scale the biomass reactions
A = SteadyComSubroutines('updateLPcom', modelBoth, 0.1, GRfx, [], [], [2; 3]);
assert(isequal(full(A), expectedA([0.1; 0.3], [2; 3])));
% an empty grCur is 0; an empty GRfx fixes no growth rate (getParams default)
A = SteadyComSubroutines('updateLPcom', modelBoth, [], [], [], []);
assert(isequal(full(A), expectedA([0; 0], [1; 1])));
% biomass constraints are added below, on the biomass variables only
BMcon = [1, 1; 1, -1];
A = SteadyComSubroutines('updateLPcom', modelBoth, 0.1, GRfx, BMcon, []);
assert(isequal(full(A), [expectedA([0.1; 0.3], [1; 1]); zeros(2, nRxns), BMcon]));
% a structure without A, or an LPproblem that is not given, gets the matrix in its field A
LP = SteadyComSubroutines('updateLPcom', modelBoth, 0.1, GRfx, [], struct('b', 1));
assert(isequal(LP.b, 1) && isequal(full(LP.A), expectedA([0.1; 0.3], [1; 1])));
LP = SteadyComSubroutines('updateLPcom', modelBoth, 0.1, GRfx, []);
assert(isequal(fieldnames(LP), {'A'}) && isequal(full(LP.A), expectedA([0.1; 0.3], [1; 1])));

%% updateLPcom: update of the growth rate in a given LP matrix
% updating a matrix built at one growth rate gives the matrix built at the new rate, for a
% structure with A and for the matrix itself; the fixed growth rate of Org2 stays
A = SteadyComSubroutines('updateLPcom', modelBoth, 0.1, GRfx, [], []);
LP = SteadyComSubroutines('updateLPcom', modelBoth, 0.5, GRfx, [], struct('A', A));
assert(isequal(full(LP.A), expectedA([0.5; 0.3], [1; 1])));
A = SteadyComSubroutines('updateLPcom', modelBoth, 0.5, GRfx, [], A);
assert(isequal(full(A), expectedA([0.5; 0.3], [1; 1])));

%% getParams: every parameter and its default
names = {'threads', 'verbFlag', 'loadModel', 'CplexParam', 'GRguess', 'BMtol', 'BMtolAbs', 'GR0', ...
    'GRtol', 'GRdev', 'maxIter', 'feasCrit', 'algorithm', 'BMgdw', 'saveModel', 'BMobj', ...
    'BMweight', 'LPonly', 'solveGR0', 'resultTmp', 'optBMpercent', 'rxnNameList', 'rxnFluxList', ...
    'BMmaxLB', 'BMmaxUB', 'optGRpercent', 'saveFVA', 'saveFre', 'Nstep', 'NstepScale', ...
    'symmetric', 'savePOA', 'GRfx', 'noSuchParameter'};
cplexParam = struct();
[cplexParam.simplex.display, cplexParam.tune.display, cplexParam.barrier.display, ...
    cplexParam.sifting.display, cplexParam.conflict.display] = deal(0);
[cplexParam.simplex.tolerances.optimality, cplexParam.simplex.tolerances.feasibility] = deal(1e-9, 1e-8);
cplexParam.read.scale = -1;
resultTmp = struct('GRmax', [], 'vBM', [], 'BM', [], 'Ut', [], 'Ex', [], 'flux', [], 'iter0', [], ...
    'iter', [], 'stat', '');
defaults = {1, 3, '', cplexParam, 0.2, 0.8, 1e-5, 0.001, ...
    1e-5, 1e-5, 1e3, 1, 1, ones(2, 1), '', ones(2, 1), ...
    1, false, false, resultTmp, 99.99, {'X_1'; 'X_2'}, infoCom.spBm, ...
    1, 1, 99.99, '', 0.1, 10, 'lin', ...
    true, ['POAtmp' filesep 'POA'], NaN(2, 1), []};
values = cell(1, numel(names));
[values{:}] = SteadyComSubroutines('getParams', names, struct(), modelBoth);
for k = 1:numel(names)
    assert(isequaln(values{k}, defaults{k}), sprintf('default of %s', names{k}));
end

% a parameter given in the options is returned as it is
assert(isequal(SteadyComSubroutines('getParams', {'GRguess'}, struct('GRguess', 0.5), modelBoth), 0.5));
% without options (or empty options) and without a model, the defaults are returned
assert(isequal(SteadyComSubroutines('getParams', 'GRguess'), 0.2));
assert(isequal(SteadyComSubroutines('getParams', 'GRguess', []), 0.2));
assert(isequal(SteadyComSubroutines('getParams', 'CplexParam'), cplexParam));

% GRfx is a vector with one entry per organism (NaN: not fixed); given as [organism, rate]
% rows it is transformed into that vector, and given as a vector it is returned as it is
assert(isequaln(SteadyComSubroutines('getParams', {'GRfx'}, struct('GRfx', [2, 0.1]), modelBoth), [NaN; 0.1]));
assert(isequaln(SteadyComSubroutines('getParams', {'GRfx'}, struct('GRfx', [0.2; NaN]), modelBoth), [0.2; NaN]));

% the default targets of the analyses: the biomass variables X_1 ... X_nSp, the number of
% organisms coming from indCom, from infoCom.spAbbr or from infoCom.rxnSps (all but 'com'); the
% reaction IDs for a model without the community structures
assert(isequal(SteadyComSubroutines('getParams', 'rxnNameList', struct(), modelInfoOnly), {'X_1'; 'X_2'}));
modelRxnSpsOnly = modelCom;
modelRxnSpsOnly.infoCom = struct('rxnSps', {infoCom.rxnSps});
assert(isequal(SteadyComSubroutines('getParams', 'rxnNameList', struct(), modelRxnSpsOnly), {'X_1'; 'X_2'}));
assert(isequal(SteadyComSubroutines('getParams', 'rxnNameList', struct(), modelCom), modelCom.rxns));
% the default reactions whose fluxes are reported: the biomass reactions, from infoCom or
% indCom, or every reaction
assert(isequal(SteadyComSubroutines('getParams', 'rxnFluxList', struct(), modelIndOnly), infoCom.spBm));
assert(isequal(SteadyComSubroutines('getParams', 'rxnFluxList', struct(), modelCom), modelCom.rxns));

% change the directory
cd(currentDir)
