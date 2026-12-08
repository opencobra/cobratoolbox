function knockoutExample(baselineDir)
% The knock-out example of the PR description: FBA after changeRxnBounds(model, 'R1', 0, 'b') on a
% model holding R1 twice, with the changed code and with develop's (baselineDir from
% extract_baseline.sh first on the path). Feature 20261130-122828-duplicate-rxn-ids.
%
% USAGE:
%
%    knockoutExample(baselineDir)
%
m.mets = {'A';'B'}; m.rxns = {'R1';'EX_A';'EX_B';'R1'};
m.S = sparse([-1 1 0 -1; 1 0 -1 1]); m.lb = [0;-10;0;0]; m.ub = [10;10;10;5];
m.c = [0;0;1;0]; m.b = zeros(2,1); m.csense = ['E';'E'];
for v = 1:2
    if v == 2, addpath(baselineDir); label = 'develop'; else, label = 'changed'; end
    ko = changeRxnBounds(m, 'R1', 0, 'b');
    s = optimizeCbModel(ko);
    fprintf('PROBEKO %s knock-out: lb=%s ub=%s f=%g stat=%d\n', label, mat2str(ko.lb'), mat2str(ko.ub'), s.f, s.stat);
    if v == 2, rmpath(baselineDir); end
end
end
