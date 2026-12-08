% The COBRAToolbox: testIssueConfirmationWarning.m
%
% Purpose:
%     - issueConfirmationWarning issues the given message as a warning, with all warnings
%       switched on for the call and the warning state restored afterwards. On a machine whose
%       HOME contains 'jenkins' (the Jenkins CI machine) it then asks the user to type Y, and
%       stops with 'Aborted by user' for any other answer; everywhere else it returns after the
%       warning, without asking. The help text said that it always blocks until the user
%       confirms; on the maintainer's decision (feature 20261208-133922-blocker-batch-a,
%       2026-12-08) the help now describes the code, which is unchanged.
%     - The answer is supplied by a stand-in input.m put first on the path for the jenkins
%       cases, so the test never waits for a person.
%
% Function under test:
%     src/base/utilities/issueConfirmationWarning.m
%
% Tier (Constitution III-Coverage):
%     Tier 1 - no model and no solver.
%
% Coverage exemptions:
%     None.
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found.
%
% Authors:
%     - Generated for feature 20261113-142115-test-backfill-tiers, 2026-11-15.
%     - Written in full after the help was corrected, feature 20261208-133922-blocker-batch-a,
%       2026-12-08.

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testIssueConfirmationWarning'));
cd(fileDir);

% declare the requirements of this test. A Tier 1 test needs no solver, MATLAB toolbox
% or particular operating system, so none is listed; the call is the standard opening
% of a COBRA test and the place where a requirement would be added later
prepareTest();

% the environment and warning state changed below are restored at the end
originalHome = getenv('HOME');
originalWarnings = warning();
[originalMsg, originalId] = lastwarn();

%% outside jenkins: the warning is issued, even with warnings off, and nothing is asked

setenv('HOME', fullfile(tempdir, 'cobraUser'));
warning('off', 'all');
lastwarn('');
% in a -batch session a call to input would stop with an error, so returning shows that no
% confirmation was asked
issueConfirmationWarning('probe message');
assert(strcmp(lastwarn(), 'probe message'));
% the warning state of the caller is restored (all warnings off again)
state = warning('query', 'all');
assert(strcmp(state(1).state, 'off'));
warning(originalWarnings);

%% on jenkins: the user is asked; Y (either case) continues, anything else aborts

% a stand-in for input returns the answer held in an environment variable
inputDir = tempname;
mkdir(inputDir);
fid = fopen(fullfile(inputDir, 'input.m'), 'w');
fprintf(fid, 'function answer = input(prompt, varargin)\n');
% like input, the prompt is printed with its escape sequences (\n) interpreted
fprintf(fid, 'fprintf(prompt);\n');
fprintf(fid, 'answer = getenv(''COBRA_TEST_INPUT_ANSWER'');\n');
fprintf(fid, 'end\n');
fclose(fid);
warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(inputDir, '-begin');
setenv('HOME', '/var/lib/jenkins');

setenv('COBRA_TEST_INPUT_ANSWER', 'y');
printed = evalc('issueConfirmationWarning(''jenkins message'')');
assert(contains(printed, 'If you want to continue anyways please type Y'));
assert(strcmp(lastwarn(), 'jenkins message'));

setenv('COBRA_TEST_INPUT_ANSWER', 'Y');
issueConfirmationWarning('jenkins message');

setenv('COBRA_TEST_INPUT_ANSWER', 'n');
assert(verifyCobraFunctionError('issueConfirmationWarning', 'inputs', {'jenkins message'}, ...
    'testMessage', 'Aborted by user'));

%% restore the environment, the path and the warning state

rmpath(inputDir);
rmdir(inputDir, 's');
setenv('COBRA_TEST_INPUT_ANSWER', '');
setenv('HOME', originalHome);
warning(originalWarnings);
lastwarn(originalMsg, originalId);

% change the directory
cd(currentDir)
