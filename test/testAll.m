c = clock;
fprintf('\n\n      _____   _____   _____   _____     _____     |\n');
fprintf('     /  ___| /  _  \\ |  _  \\ |  _  \\   / ___ \\    |   COnstraint-Based Reconstruction and Analysis\n');
fprintf(['     | |     | | | | | |_| | | |_| |  | |___| |   |   The COBRA Toolbox - ' num2str(c(1)) '\n']);
fprintf('     | |     | | | | |  _  { |  _  /  |  ___  |   |\n');
fprintf('     | |___  | |_| | | |_| | | | \\ \\  | |   | |   |   Test Suite\n');
fprintf(['     \\_____| \\_____/ |_____/ |_|  \\_\\ |_|   |_|   |\n']);
fprintf('                                                  | \n\n');

% define global paths
global CBTDIR
global GUROBI_PATH
global ILOG_CPLEX_PATH
global TOMLAB_PATH

% Define CI boolean
CIenv = false;

% RunMat switch (COBRA_RUNMAT=1): opt-in for running under the RunMat runtime.
% Any RunMat workaround keyed on it is listed in test/runtimeCompatibility/RunMat/debtRegister.md.
runmatSwitch = strcmp(getenv('COBRA_RUNMAT'), '1');

% Detect CI environment
if strcmp(getenv('COBRA_CI'), '1')
    fprintf('Running test in COBRA CI environment\n');

    CIenv = true;

    % Always reset path in CI
    restoredefaultpath;

    launchTestSuite = true;

else
    reply = '';
    while isempty(reply)
        reply = input([' -> Do you want to launch the test suite locally? Time estimate: more than 60 minutes Y/N: '], 's');
    end

    if strcmpi(reply,'y') || strcmpi(reply,'yes')
        launchTestSuite = true;
    else
        launchTestSuite = false;
    end
end

% save the current folder
origDir = pwd;

% if the location of initCobraToolbox is not yet known
if isempty(which('initCobraToolbox.m'))
    % move back to the root of the repository
    cd([fileparts(which('testAll.m')) filesep '..'])

    % assign the path
    CBTDIR = pwd;
else
    CBTDIR = fileparts(which('initCobraToolbox.m'));
    cd(CBTDIR);
end

% change to the root folder of The COBRA TOolbox
cd(CBTDIR);

% run the official initialisation script
if launchTestSuite

    if ~isempty(getenv('MOCOV_PATH')) && ~isempty(getenv('JSONLAB_PATH'))
        addpath(genpath(getenv('MOCOV_PATH')))
        addpath(genpath(getenv('JSONLAB_PATH')))
        COVERAGE = true;
        fprintf('MoCov and JsonLab are on path, coverage will be computed.\n')
    else
        COVERAGE = false;
    end

    if runmatSwitch
        initCobraToolbox(false, 'runmat');
    else
        initCobraToolbox();
    end

    % initialize the cleanup
    currentDir = cd('test');
    testDirContent = getFilesInDir('type', 'all');  % Get all currently present files in the folder.
    testDirPath = pwd;
    cd(currentDir);
    %{
    if ~isempty(strfind(getenv('HOME'), 'jenkins')) || ~isempty(strfind(getenv('USERPROFILE'), 'jenkins'))
        WAITBAR_TYPE = 0;

        % add CellNetAnalyzer for testing purposes
        addpath(genpath(getenv('CNA_PATH')));

        % check the CNA installation
        checkCNAinstallation(0);
    else
        WAITBAR_TYPE = 1;
    end
    %}
    if verLessThan('matlab', '8.2')
        error('The testsuite of The COBRA Toolbox can only be run with MATLAB R2014b+.')
    end

    % define a success exit code
    exit_code = 0;

    % enable profiler
    profile on;

    if COVERAGE
        % Get the ignored Files from gitIgnore
        % only retain the lines that end with .txt and .m and
        % are not comments and point to files in the /src folder
        ignoredPatterns = {'^.{0,3}$', ...  % Is smaller than four.
            ['^[^s][^r][^c][^' regexptranslate('escape', filesep) ']']};  % does not start with src/
        filterPatterns = {'\.txt$', '\.m$'};  % Is either a .m file or a .txt file.
        ignoreFiles = getIgnoredFiles(ignoredPatterns, filterPatterns);

        % check the code quality
        listFiles = getFilesInDir('type', 'tracked', 'restrictToPattern', '^.*\.m$', 'checkSubFolders', true);

        % count the number of failed code quality checks per file
        nMsgs = 0;
        nCodeLines = 0;
        nEmptyLines = 0;
        nCommentLines = 0;

        for i = 1:length(listFiles)
            nMsgs = nMsgs + length(checkcode(listFiles{i}));
            fid = fopen(listFiles{i});

            while ~feof(fid)
                lineOfFile = strtrim(char(fgetl(fid)));
                if length(lineOfFile) > 0 && length(strfind(lineOfFile(1), '%')) ~= 1  ...
                        && length(strfind(lineOfFile, 'end')) ~= 1 && length(strfind(lineOfFile, 'otherwise')) ~= 1 ...
                        && length(strfind(lineOfFile, 'switch')) ~= 1 && length(strfind(lineOfFile, 'else')) ~= 1  ...
                        && length(strfind(lineOfFile, 'case')) ~= 1 && length(strfind(lineOfFile, 'function')) ~= 1
                    nCodeLines = nCodeLines + 1;

                elseif length(lineOfFile) == 0
                    nEmptyLines = nEmptyLines + 1;

                elseif length(strfind(lineOfFile(1), '%')) == 1
                    nCommentLines = nCommentLines + 1;
                end
            end
            fclose(fid);
        end

        % average number of messages per codeLines
        avMsgsPerc = floor(nMsgs / nCodeLines * 100);

        grades = {'A', 'B', 'C', 'D', 'E', 'F'};
        intervals = [0, 3;
            3, 6;
            6, 9;
            9, 12;
            12, 15;
            15, 100];

        grade = 'F';
        for i = 1:length(intervals)
            if avMsgsPerc >= intervals(i, 1) && avMsgsPerc < intervals(i, 2)
                grade = grades{i};
            end
        end

        fprintf('\n\n -> The code grade is %s (%1.2f%%).\n\n', grade, avMsgsPerc);

        % set the new badge
        if ~isempty(strfind(getenv('HOME'), 'jenkins'))
            coverageBadgePath = [getenv('ARTENOLIS_DATA_PATH') filesep 'cobratoolbox' filesep 'codegrade' filesep];
            system(['cp ' coverageBadgePath 'codegrade-', grade, '.svg '  coverageBadgePath 'codegrade.svg']);
        end
    end
end


fprintf ('force-setting launchTestSuite = true\n');
launchTestSuite = true;
fprintf ('launchTestSuite=%s\n', string(launchTestSuite));

try
    if launchTestSuite
        % save the userpath
        originalUserPath = path;

        % Feature 002 (testAll performance modes): resolve and announce the
        % execution mode. Fast is the default; CI forces full. prepareTest and
        % individual tests read the same resolver for consistent behaviour.
        testMode = getCobraTestMode();
        fprintf('\n > Test execution mode: %s (set COBRA_TEST_MODE=full for the complete suite).\n\n', testMode);

        % Change-based selective testing: when CI has analysed the PR's changed
        % files (.github/scripts/select_tests.py) it passes a runTestSuite regexp
        % in COBRA_TESTS naming only the relevant tests. Empty/unset => full suite.
        testFilter = getenv('COBRA_TESTS');

        % List-only mode of the result-file hooks (see runTestSuite): write the selected test names and stop
        % before any test runs. Off unless COBRA_RUNMAT_RESULTS and COBRA_RUNMAT_LIST_ONLY=1 are both set.
        if ~isempty(getenv('COBRA_RUNMAT_RESULTS')) && strcmp(getenv('COBRA_RUNMAT_LIST_ONLY'), '1')
            if isempty(testFilter)
                runTestSuite();
            else
                runTestSuite(testFilter);
            end
            fprintf('\n > List-only mode: test names written to %s.list; no test was run.\n\n', ...
                getenv('COBRA_RUNMAT_RESULTS'));
            cd(origDir);
            return
        end

        if isempty(testFilter)
            % run the tests in the subfolder verifiedTests/ recursively
            [result, resultTable] = runTestSuite();
        else
            fprintf('\n > Selective testing enabled. Test filter: %s\n\n', testFilter);
            [result, resultTable] = runTestSuite(testFilter);
        end

        sumSkipped = sum(resultTable.Skipped);
        sumFailed = sum(resultTable.Failed);

        fprintf(['\n > ', num2str(sumFailed), ' tests failed. ', num2str(sumSkipped), ' tests were skipped due to missing requirements.\n\n']);

        if CIenv
            %% NEW: Generate JUnit XML report for Codecov

            xmlFileName = 'testReport.junit.xml';

            fid = fopen(xmlFileName, 'w');
            if fid == -1
                error('Could not open file for writing: %s', xmlFileName);
            end

            fprintf(fid, '<?xml version="1.0" encoding="UTF-8"?>\n');

            numTests    = height(resultTable);
            numFailures = sum(resultTable.Failed);
            numErrors   = sum(resultTable.Failed);
            numSkipped  = sum(resultTable.Skipped);

            % Compute total time and also count how many are "failures" vs. "errors"
            totalTime = sum(resultTable.Time);

            % 1) Wrap in <testsuites> -- typical JUnit format
            fprintf(fid, '<testsuites name="" tests="%d" failures="%d" errors="%d" time="%.3f">\n', ...
                numTests, numFailures, numErrors, totalTime);

            % 2) A single <testsuite> inside
            fprintf(fid, '  <testsuite name="" tests="%d" failures="%d" errors="%d" skipped="%d" time="%.3f">\n', ...
                numTests, numFailures, numErrors, numSkipped, totalTime);

            % 3) Loop over each test case
            for i = 1:numTests
                testName = resultTable.TestName{i};
                if isnan(resultTable.Time(i))
                    tVal = 0;
                else
                    tVal = resultTable.Time(i);
                end

                % Start the <testcase> tag
                fprintf(fid, '    <testcase name="%s" time="%.3f"', testName, tVal);

                if resultTable.Passed(i)
                    % Passed => just close
                    fprintf(fid, '/>\n');
                elseif resultTable.Skipped(i)
                    % Skipped => <skipped/>
                    fprintf(fid, '>\n');
                    fprintf(fid, '      <skipped message="%s"/>\n', escapeXML(resultTable.Details{i}));
                    fprintf(fid, '    </testcase>\n');
                else
                    % Not passed, not skipped => either <failure> or <error>
                    % Check the .Error or .Details to decide
                    errMsg = result(i).Error.message;  % or getReport()

                    % Heuristic: if "Assertion" => <failure>, else <error>.
                    if contains(errMsg, 'Assertion') || contains(errMsg, 'assert')
                        fprintf(fid, '>\n');
                        fprintf(fid, '      <failure message="%s"/>\n', escapeXML(errMsg));
                    else
                        fprintf(fid, '>\n');
                        fprintf(fid, '      <error message="%s"/>\n', escapeXML(errMsg));
                    end

                    fprintf(fid, '    </testcase>\n');
                end
            end

            % Close out the suite and suites
            fprintf(fid, '  </testsuite>\n');
            fprintf(fid, '</testsuites>\n');
            fclose(fid);
        end
        %% End of XML generation

        % Feature 002 (testAll performance modes): opt-in profiling report.
        % Enabled with the environment variable COBRA_PERF=1 or the workspace
        % variable PERFORMANCE_REPORT=true. Surfaces the per-test timing that
        % runTestSuite already collects plus profiler hotspots. Best-effort:
        % a failure here MUST NOT fail the (already reported) test run and does
        % not change any test's pass/fail/skip outcome.
        PERFORMANCE_REPORT_ON = strcmp(getenv('COBRA_PERF'), '1');
        if ~PERFORMANCE_REPORT_ON && exist('PERFORMANCE_REPORT', 'var')
            PERFORMANCE_REPORT_ON = ~isempty(PERFORMANCE_REPORT) && PERFORMANCE_REPORT;
        end
        if PERFORMANCE_REPORT_ON
            try
                perfDir = [CBTDIR filesep 'test' filesep 'performance'];
                if ~exist(perfDir, 'dir')
                    mkdir(perfDir);
                end

                % (1) ranked per-test wall time (already collected by runTestSuite)
                [~, perfOrder] = sort(resultTable.Time, 'descend', 'MissingPlacement', 'last');
                perfTable = resultTable(perfOrder, {'TestName', 'Status', 'Time'});
                writetable(perfTable, [perfDir filesep 'testTiming.csv']);
                fprintf('\n==== Slowest tests ====\n');
                for pI = 1:min(20, height(perfTable))
                    [~, perfName] = fileparts(perfTable.TestName{pI});
                    fprintf('%3d. %-42s %8.2f s  %s\n', pI, perfName, perfTable.Time(pI), perfTable.Status{pI});
                end

                % (2) function-level hotspots from the already-running profiler
                perfInfo = profile('info');
                save([perfDir filesep 'profileInfo.mat'], 'perfInfo');
                try
                    profsave(perfInfo, [perfDir filesep 'html']);
                catch ME_profsave
                    fprintf(2, '::warning:: Could not save HTML profile report: %s\n', ME_profsave.message);
                end
                [~, perfFx] = sort([perfInfo.FunctionTable.TotalTime], 'descend');
                fprintf('\n==== Hottest functions ====\n');
                for pI = 1:min(20, numel(perfFx))
                    perfFcn = perfInfo.FunctionTable(perfFx(pI));
                    fprintf('%3d. %-42s %8.2f s  %8d calls\n', pI, perfFcn.FunctionName, perfFcn.TotalTime, perfFcn.NumCalls);
                end
                fprintf('\nPerformance artifacts written to: %s\n', perfDir);
            catch ME_perf
                fprintf(2, '::warning:: Performance report failed: %s\n', ME_perf.message);
            end
        end

        % count the number of covered lines of code
        if COVERAGE
            % Coverage is best-effort: a failure of the coverage tooling MUST be
            % surfaced explicitly but MUST NOT fail the (already reported) pass/fail
            % run. See feature 001-ci-coverage-gating (FR-004).
            try
                % write coverage based on profile('info'); also emit Cobertura XML
                % (coverage.xml) so CI can upload it as an artifact and to Codecov.
                fprintf('Running MoCov ... \n')
                mocov('-cover', 'src', ...
                    '-profile_info', ...
                    '-cover_json_file', 'coverage.json', ...
                    '-cover_xml_file', 'coverage.xml', ...
                    '-cover_html_dir', 'coverage_html', ...
                    '-cover_method', 'profile', ...
                    '-verbose');

                % load the coverage file
                data = loadjson('coverage.json', 'SimplifyCell', 1);

                sf = data.source_files;
                clFiles = zeros(length(sf), 1);
                tlFiles = zeros(length(sf), 1);

                for i = 1:length(sf)
                    clFiles(i) = nnz(sf(i).coverage);
                    tlFiles(i) = length(sf(i).coverage);
                end

                % average the values for each file
                cl = sum(clFiles);
                tl = sum(tlFiles);

                % print out the coverage
                fprintf('Covered Lines: %i, Total Lines: %i, Coverage: %f%%.\n', cl, tl, cl / tl * 100);
            catch ME_cov
                if ~isempty(ME_cov.stack)
                    fprintf(2, '::warning:: Coverage measurement failed: %s (%s line %d)\n', ...
                        ME_cov.message, ME_cov.stack(1).file, ME_cov.stack(1).line);
                else
                    fprintf(2, '::warning:: Coverage measurement failed: %s\n', ME_cov.message);
                end
            end
        end

        % print out a summary table
        resultTable

        % Print some information on failed and skipped tests.
        skippedTests = find(resultTable.Skipped);
        if sum(skippedTests > 0)
            fprintf('The following tests were skipped:\n%s\n\n', strjoin(resultTable.TestName(skippedTests), '\n'));
            fprintf('The reasons were as follows:\n')
            for i = 1:numel(skippedTests)
                fprintf('------------------------------------------------\n')
                fprintf('%s:\n', resultTable.TestName{skippedTests(i)});
                fprintf('%s\n', resultTable.Details{skippedTests(i)});
                fprintf('------------------------------------------------\n')
            end
            fprintf('\n\n')
        end

        failedTests = find(resultTable.Failed & ~resultTable.Skipped);
        if sum(failedTests > 0)
            fprintf('The following tests failed:\n%s\n\n', strjoin(resultTable.TestName(failedTests), '\n'));
            fprintf('The reasons were as follows:\n')
            for i = 1:numel(failedTests)
                fprintf('------------------------------------------------\n')
                fprintf('%s:\n', resultTable.TestName{failedTests(i)});
                trace = result(failedTests(i)).Error.getReport();
                tracePerLine = strsplit(trace, '\n');

                % Find a single index for 'runTestSuite'
                testSuitePosition = find(cellfun(@(x) contains(x, 'runTestSuite'), tracePerLine), 1, 'first');

                % Choose a safe cutoff
                if isempty(testSuitePosition)
                    cutoff = numel(tracePerLine);
                else
                    cutoff = max(testSuitePosition - 7, 1);
                end

                % Keep sprintf to avoid changing behaviour
                trace = sprintf(strjoin(tracePerLine(1:cutoff), '\n'));  % Remove the testSuiteTrace.
                fprintf('%s\n', trace);
                fprintf('------------------------------------------------\n')
            end
            fprintf('\n\n')
        end


        % restore the original path
        restoredefaultpath;
        addpath(originalUserPath);

        if sumFailed > 0
            exit_code = 1;
        end

        fprintf(['\n > The exit code is ', num2str(exit_code), '.\n\n']);

        % clean up temporary files.
        removeTempFiles(testDirPath, testDirContent);

        % ensure that we ALWAYS call exit
        if ~isempty(strfind(getenv('HOME'), 'jenkins')) || ~isempty(strfind(getenv('USERPROFILE'), 'jenkins'))
            %exit(exit_code);
        end
    end
catch ME
    fprintf('exception %s while running test: %s\n', ME.identifier, ME.message);
    removeTempFiles(testDirPath, testDirContent);
    if ~isempty(strfind(getenv('HOME'), 'jenkins')) || ~isempty(strfind(getenv('USERPROFILE'), 'jenkins')) ...
            || strcmp(getenv('COBRA_CI'), '1')
        exit(1);
    else
        cd(origDir);
        rethrow(ME);
    end
end


% switch back to the original directory
cd(origDir)
if contains(getenv('HOME'), 'vmhadmin') || contains(getenv('HOME'), 'jenkins') ...
        || strcmp(getenv('COBRA_CI'), '1')
    fprintf('Running test in CI environment\n');
    exit()
end

%% Local helper function to escape XML special characters.
function out = escapeXML(in)
if isempty(in)
    out = '';
    return;
end
out = strrep(in, '&', '&amp;');
out = strrep(out, '<', '&lt;');
out = strrep(out, '>', '&gt;');
out = strrep(out, '"', '&quot;');
out = strrep(out, '''', '&apos;');
end
