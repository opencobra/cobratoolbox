% The COBRAToolbox: testFASTCC.m
%
% Purpose:
%     - test FASTCC algorithm
%
% Function under test:
%     src/dataIntegration/transcriptomics/FASTCORE/fastcc.m
%
% Known defects documented (NOT tested, NOT fixed here):
%     - DEFECT: A reaction whose bounds exclude zero but lie below 0.99*epsilon is never flux consistent
%       SEVERITY: wrong-result
%       TRIGGER: fastcc on a feasible model with such a reaction, e.g. the Harvey whole-body model with
%         epsilon = 1e-5: Diet_EX_vitd3[d] (ub -7.0e-6) and Diet_EX_adpcbl[d] (bounds [-4.3e-6, -2.9e-6])
%       OBSERVED: (feature 20261216-143300-certified-zero-flux, exploration E9-E14) both are reported
%         flux inconsistent: LP7 rewards only |v_j| >= epsilon and the support is abs(v) >= 0.99*epsilon
%       EXPECTED: in a feasible model such a reaction is nonzero in every steady state, so it is flux
%         consistent; see specs/20261216-143300-certified-zero-flux/follow-up-fastcc.md
%       LINES: 122, 180
%     - DEFECT: The noise allowance of the support test is absolute
%       SEVERITY: limitation
%       TRIGGER: any model whose columns have coefficients far from 1
%       OBSERVED: abs(v) >= 0.99*epsilon allows 0.01*epsilon of noise whatever the coefficients of the
%         column, too loose for large coefficients and too tight for small ones
%       EXPECTED: support decided on exact zeros from the solver layer or on certified signs
%         (certifyFluxSigns); see follow-up-fastcc.md
%       LINES: 122, 180
%
% Authors:
%     - Original file: Thomas Pfau, May 2016
%     - Fix by @fplanes July 2017
%     - CI integration: Laurent Heirendt July 2017
%

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testFASTCC'));
cd(fileDir);

%load a model
model = getDistributedModel('ecoli_core_model.mat');
% create a model with fructose
modelWithFru = changeRxnBounds(model,'EX_fru(e)',-100,'l');

% set paarmeters
epsilon = 1e-4;
printLevel = 2;
modeFlag = 0;

%by default, fructose updatek, fumarate uptake and corresponding reactions
%cannot be used.
inactives = {'EX_fru(e)', 'EX_fum(e)','EX_gln_L(e)', 'EX_mal_L(e)', 'FRUpts2', 'FUMt2_2', 'GLNabc','MALt2_2' };
fructoseRelated = {'EX_fru(e)', 'FRUpts2'};

% define the solver packages to be used to run this test
solverPkgs = prepareTest('needsLP',true);

for k = 1:length(solverPkgs.LP)
    % change the COBRA solver (LP)
    solverOK = changeCobraSolver(solverPkgs.LP{k}, 'LP', 0);
    fprintf('   Testing FASTCC using %s ... \n', solverPkgs.LP{k});
    A = fastcc(model, epsilon, printLevel,modeFlag);
    assert(isempty(setxor(setdiff(model.rxns,model.rxns(A)),inactives)));
    % Open up the Fructose channel
    A = fastcc(modelWithFru, epsilon, printLevel,modeFlag);
    % now, everything from the inactives except the fructose reactions are
    % not in A
    assert(isempty(setxor(setdiff(modelWithFru.rxns,modelWithFru.rxns(A)),setdiff(inactives,fructoseRelated))));
    % output a success message
    fprintf('Done.\n');
end

% change the directory
cd(currentDir)
