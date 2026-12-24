% The COBRAToolbox: filterNonFluxReactions.m
%
% Purpose:
%     - For testing the IgemRNA post-optimization task called "None-flux reactions" 
%       which filters reactions carrying no flux value and saves the
%       results in an excel file
%
% Function under test:
%     src/analysis/igemRNA/filterNonFluxReactions/filterNonFluxReactions.m
%
% Tier (Constitution III-Coverage):
%     Tier 1 - no model and no optimisation; result files from this folder, and small result files
%     written to a temporary folder for two models of one phenotype.
%
% Coverage exemptions:
%     None. Every executable line is reached below.
%
% Known defects documented (NOT tested, NOT fixed here):
%     None.
%
% Authors:
%     - Kristina Grausa 05/16/2022 - created 
%     - Kristina Grausa 08/22/2022 - standard header and formatting
%     - Farid Zare      02/12/2024 - Repository addresses are corrected
%     - Coverage completed by feature 20261104-115314-test-coverage-100, 2026-11-04.
%
%     - 2026-12-25: CSV fixture and scoped cleanup regression update.
%

executeCsvTest(fileparts(mfilename('fullpath')));

function executeCsvTest(testDir)
originalCallerDir = pwd;
callerGuard = onCleanup(@()cd(originalCallerDir));
cd(testDir);
prepareTest();
fixtureDir=fullfile(testDir,'..','igemRNAFixtures');
oldPath=path; guard=onCleanup(@()path(oldPath));
addpath(fixtureDir,'-begin');
originalDir=pwd;
workDir=tempname;
runIgemRNACsvRegression('nonflux',fixtureDir,workDir);
assert(~isfolder(workDir),'Test leaked its working directory.');
assert(strcmp(pwd,originalDir),'Test changed the current directory.');

end
