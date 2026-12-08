% The COBRAToolbox: testReadGeneRules.m
%
% Purpose:
%     - readGeneRules parses the gene-protein-reaction rules (model.grRules) into Boolean
%       terms (and, or, equal) with internal terms term_<n> and one reactionKO_<i> term per
%       reaction with a rule, the internal terms first, and returns the numbers of genes,
%       internal terms, reactions and repressible reactions, and the map reactionKO2term from
%       each reaction to its term. The test checks the terms of hand-built rules (a single
%       gene, and, nested and/or, an empty rule), rules enclosed in parentheses and genes whose
%       names contain "or" or "and" (feature 20261208-133922-blocker-batch-a; before, they
%       stopped with an error or were split on the substring), a model without rules (before,
%       an error), that reactionKO2term indexes the returned term list (before, the list before
%       its reordering), the error for mixed operators without parentheses, and the rules of
%       the distributed E. coli core model.
%
% Function under test:
%     src/design/TrimGdel/readGeneRules.m
%
% Tier (Constitution III-Coverage):
%     Tier 2 - gene rules of hand-built and distributed models, no solver.
%
% Coverage exemptions:
%     None.
%
% Known defects documented (NOT tested, NOT fixed here):
%     - DEFECT: The error for mixed operators writes the workspace to readGeneRules.mat
%       SEVERITY: cosmetic
%       TRIGGER: readGeneRules(model) with model.grRules = {'g1 and g2 or g3'}
%       OBSERVED: (R2025a, 2026-12-08) before the error 'Boolean functions are inappropriate.'
%         the function saves its workspace to readGeneRules.mat in the current folder
%       EXPECTED: the error, without a file written in the caller's folder
%       LINES: 106
%
% Authors:
%     - Generated for feature 20261113-142115-test-backfill-tiers, 2026-11-16.
%     - Written in full and the three defects fixed, feature 20261208-133922-blocker-batch-a,
%       2026-12-08 (one cosmetic defect found and recorded).

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testReadGeneRules'));
cd(fileDir);

% declare the requirements of this test. A Tier 2 test needs no solver, MATLAB toolbox
% or particular operating system, so none is listed; the call is the standard opening
% of a COBRA test and the place where a requirement would be added later
prepareTest();

% the names, operators and input names of a term list, as character arrays
termOutputs = @(term) arrayfun(@(t) char(t.output), term, 'UniformOutput', false);
termFunctions = @(term) arrayfun(@(t) char(t.function), term, 'UniformOutput', false);
termInputs = @(t) cellfun(@char, t.input, 'UniformOutput', false)';

%% a single gene, and, nested and/or, an empty rule

model = struct();
model.rxns = {'r1'; 'r2'; 'r3'; 'r4'; 'r5'};
model.genes = {'g1'; 'g2'; 'g3'; 'g4'};
model.grRules = {'g1'; 'g1 and g2'; ''; '(g1 and g2) or g3'; 'g3 or g4'};
[term, ng, nt, nr, nko, reactionKO, reactionKO2term] = readGeneRules(model);
% the inner (g1 and g2) of r4 is the only internal term; it comes first
assert(isequal(termOutputs(term), {'term_2', 'reactionKO_1', 'reactionKO_2', 'reactionKO_4', 'reactionKO_5'}));
assert(isequal(termFunctions(term), {'and', 'equal', 'and', 'or', 'or'}));
assert(isequal(termInputs(term(1)), {'g1', 'g2'}));
assert(isequal(termInputs(term(2)), {'g1'}));
assert(isequal(termInputs(term(3)), {'g1', 'g2'}));
assert(isequal(termInputs(term(4)), {'term_2', 'g3'}));
assert(isequal(termInputs(term(5)), {'g3', 'g4'}));
assert(ng == 4 && nt == 1 && nr == 5 && nko == 4 && reactionKO == 4);
% reactionKO2term points into the returned list (before: [1 2 0 4 5], the list before the
% internal terms were moved first); 0 for the reaction without a rule
assert(isequal(reactionKO2term, [2; 3; 0; 4; 5]));
for i = find(reactionKO2term)'
    assert(strcmp(term(reactionKO2term(i)).output, sprintf('reactionKO_%d', i)));
end

%% parentheses around a whole rule or a single gene; gene names containing or / and

parModel = struct();
parModel.rxns = {'r1'; 'r2'; 'r3'; 'r4'; 'r5'};
parModel.genes = {'g1'; 'g2'; 'gor'; 'gand'};
parModel.grRules = {'(g1 or g2)'; '(g1)'; 'gor'; ' (gand) '; '( gor and gand )'};
[term, ng, nt, nr, nko, reactionKO, reactionKO2term] = readGeneRules(parModel);
assert(isequal(termOutputs(term), {'reactionKO_1', 'reactionKO_2', 'reactionKO_3', 'reactionKO_4', 'reactionKO_5'}));
assert(isequal(termFunctions(term), {'or', 'equal', 'equal', 'equal', 'and'}));
assert(isequal(termInputs(term(1)), {'g1', 'g2'}));
assert(isequal(termInputs(term(2)), {'g1'}));
assert(isequal(termInputs(term(3)), {'gor'}));
assert(isequal(termInputs(term(4)), {'gand'}));
assert(isequal(termInputs(term(5)), {'gor', 'gand'}));
assert(ng == 4 && nt == 0 && nr == 5 && nko == 5 && reactionKO == 5);
assert(isequal(reactionKO2term, (1:5)'));
% the rule in parentheses gives the same term as without them
noParModel = parModel;
noParModel.grRules = {'g1 or g2'};
noParModel.rxns = {'r1'};
noParTerm = readGeneRules(noParModel);
assert(isequal(noParTerm(1), term(1)));

%% a model without any rule: an empty term list and zero counts

emptyModel = struct('rxns', {{'r1'; 'r2'}}, 'genes', {{'g1'}}, 'grRules', {{''; ''}});
[term, ng, nt, nr, nko, reactionKO, reactionKO2term] = readGeneRules(emptyModel);
assert(isempty(term) && all(isfield(term, {'output', 'function', 'input'})));
assert(ng == 1 && nt == 0 && nr == 2 && nko == 0 && reactionKO == 0);
assert(isequal(reactionKO2term, [0; 0]));

%% mixed operators without parentheses stop with an error

% the function writes readGeneRules.mat in the current folder before the error (defect
% above), so the call runs in a temporary folder
mixedModel = struct('rxns', {{'r1'}}, 'genes', {{'g1'; 'g2'; 'g3'}}, 'grRules', {{'g1 and g2 or g3'}});
tmpFolder = tempname;
mkdir(tmpFolder);
cd(tmpFolder);
assert(verifyCobraFunctionError('readGeneRules', 'inputs', {mixedModel}, ...
    'testMessage', 'Boolean functions are inappropriate.'));
cd(fileDir);
rmdir(tmpFolder, 's');

%% the distributed E. coli core model: every reaction with a rule maps to its term

ecoli = getDistributedModel('ecoli_core_model.mat');
[term, ng, nt, nr, nko] = readGeneRules(ecoli);
[~, ~, ~, ~, ~, ~, reactionKO2term] = readGeneRules(ecoli);
hasRule = ~cellfun(@isempty, ecoli.grRules);
assert(ng == numel(ecoli.genes) && nr == numel(ecoli.rxns) && nko == nnz(hasRule));
assert(numel(term) == nt + nko);
assert(isequal(reactionKO2term ~= 0, hasRule));
for i = find(hasRule)'
    assert(strcmp(term(reactionKO2term(i)).output, sprintf('reactionKO_%d', i)));
end
% the internal terms come first
outputs = termOutputs(term);
assert(all(startsWith(outputs(1:nt), 'term_')) && all(startsWith(outputs(nt + 1:end), 'reactionKO_')));

% change the directory
cd(currentDir)
