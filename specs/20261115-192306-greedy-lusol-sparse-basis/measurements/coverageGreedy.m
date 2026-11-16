function coverageGreedy(tree)
% coverageGreedy  Line coverage of greedyExtremeRayBasis by testGreedyExtremeRayBasis (Constitution III-Coverage),
% feature 20261115-192306. Wraps the script test in a one-method test class so CodeCoveragePlugin can measure it,
% writes Cobertura XML beside this file and prints the unexecuted lines.
addpath(genpath(fullfile(tree, 'src')), '-begin');
addpath(genpath(fullfile(tree, 'test', 'verifiedTests')), '-begin');
changeCobraSolver('gurobi', 'LP', 0);
changeCobraSolver('gurobi', 'MILP', 0);
source = which('greedyExtremeRayBasis');
wrapDir = tempname; mkdir(wrapDir); addpath(wrapDir);
cleanup = onCleanup(@() rmdir(wrapDir, 's'));
fid = fopen(fullfile(wrapDir, 'GreedyCoverageWrapper.m'), 'w');
fprintf(fid, ['classdef GreedyCoverageWrapper < matlab.unittest.TestCase\n methods (Test)\n  function runScript(~)\n' ...
    '   run(which(''testGreedyExtremeRayBasis''));\n  end\n end\nend\n']);
fclose(fid);
xmlFile = fullfile(fileparts(mfilename('fullpath')), 'coverageGreedy.xml');
runner = matlab.unittest.TestRunner.withTextOutput;
runner.addPlugin(matlab.unittest.plugins.CodeCoveragePlugin.forFile(source, ...
    'Producing', matlab.unittest.plugins.codecoverage.CoberturaFormat(xmlFile)));
result = runner.run(matlab.unittest.TestSuite.fromClass(?GreedyCoverageWrapper));
fprintf('test passed: %d\n', all([result.Passed]));
doc = xmlread(xmlFile);
lines = doc.getElementsByTagName('line');
missed = [];
for i = 0:lines.getLength - 1
    el = lines.item(i);
    if str2double(el.getAttribute('hits')) == 0
        missed(end + 1) = str2double(el.getAttribute('number')); %#ok<AGROW>
    end
end
missed = unique(missed);
fprintf('executable lines %d, unexecuted %d\nUNEXECUTED: %s\n', lines.getLength, numel(missed), mat2str(missed));
end
