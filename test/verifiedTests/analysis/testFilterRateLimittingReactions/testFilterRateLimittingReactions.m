% The COBRAToolbox: filterRateLimittingReactions.m
%
% Purpose:
%     - For testing the IgemRNA post-optimization task called "Rate
%     limitting reactions" which filters reactions from a result model
%     where FVA max equals reacrion upper bound
%
% Function under test:
%     src/analysis/igemRNA/filterRateLimittingReactions/filterRateLimittingReactions.m
%
% Tier (Constitution III-Coverage):
%     Tier 1 - no model and no optimisation; a result file from this folder, and small result files
%     written to a temporary folder for two models of one phenotype and for a file without MaxFlux.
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
%     - Farid Zare      11/21/2023 - Correction of repository address format 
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
runIgemRNACsvRegression('rate',fixtureDir,workDir);
assert(~isfolder(workDir),'Test leaked its working directory.');
assert(strcmp(pwd,originalDir),'Test changed the current directory.');

end
