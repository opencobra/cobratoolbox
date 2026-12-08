function issueConfirmationWarning(message)
% Issues a warning and, on the Jenkins CI machine only, asks the user to
% confirm before execution continues.
%
% USAGE:
%
%    issueConfirmationWarning(message)
%
% INPUTS:
%    message:           The message to be displayed
%
% The message is issued with warning(message), with all warnings switched on
% for the call; the caller's warning state is restored afterwards. Then:
%
%  * when the environment variable HOME contains 'jenkins' (the Jenkins CI
%    machine), the function asks the user to type Y (input), continues for Y
%    or y, and stops with the error 'Aborted by user' for any other answer;
%  * everywhere else, it returns after the warning without asking.
%
% NOTE:
%    2026-12-08 (feature 20261208-133922-blocker-batch-a): this help text
%    corrected to describe the code, on the maintainer's decision; the code is
%    unchanged. Before, the help said that the function always blocks
%    execution until the user confirms. The comment in the code states the
%    opposite intent ('stall only if we are NOT on jenkins'), but the code
%    asks only on jenkins.
%
% .. Author: - Thomas Pfau Sep 2018

warnstat = warning();
finish = onCleanup(@() warning(warnstat));
% forced activation of warnings
warning('on');
warning(message);

if ~isempty(strfind(getenv('HOME'), 'jenkins')) 
    % stall only if we are NOT on jenkins! I.e. not on the CI
    str = input('If you want to continue anyways please type Y\n','s');
    if ~strcmpi(str,'y')
        error('Aborted by user');
    end
end
    
end


