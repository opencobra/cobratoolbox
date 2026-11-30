% The COBRAToolbox: testRemoveRxns.m
%
% Purpose:
%     - removeRxns(model, rxnRemoveList, ...) removes the listed reactions from every reaction
%       field of the model, the metabolites they leave unused (metFlag, metRemoveMethod), the
%       additional constraints they leave behind (ctrsRemoveMethod), and updates the
%       forward-backward match of an irreversible model (irrevFlag). This test checks, on
%       hand-built models: the removed reactions and metabolites with both metRemoveMethod
%       values, metFlag, character input, the positional (old) call form, an unknown reaction,
%       an invalid parameter, irrevFlag, a constraint that involves no removed reaction, and a
%       reaction ID that occurs twice in the model: every copy is removed with a warning, and
%       FBA then carries no flux through it (feature 20261130-122828-duplicate-rxn-ids).
%
% Function under test:
%     src/reconstruction/refinement/removeRxns.m
%
% Tier (Constitution III-Coverage):
%     Tier 3 - hand-built models; one FBA (optimizeCbModel) on a four-reaction model checks that
%     a removed duplicated reaction carries no flux (LP solver).
%
% Coverage exemptions:
%     183-185, 190-214, 222-237 - the ctrsRemoveMethod options 'legacy', 'inclusive' and
%       'infeasible', and the removal of constraints by the default 'exclusive', are not
%       asserted because of the known defects below (input-level rule of III-Defects); only the
%       case in which no constraint is removed is tested.
%
% Known defects documented (NOT tested, NOT fixed here):
%     - DEFECT: ctrsRemoveMethod 'exclusive' and 'inclusive' are swapped
%       SEVERITY: wrong-result
%       TRIGGER: m.S = sparse([-1 0 0 0; 1 -1 0 0; 0 1 -1 0; 0 0 1 -1]); m.mets = {'A';'B';'C';'D'};
%         m.rxns = {'R1';'R2';'R3';'R4'}; m.lb = zeros(4,1); m.ub = 10*ones(4,1);
%         m.c = [0;0;0;1]; m.b = zeros(4,1); m.csense = repmat('E',4,1);
%         m.C = sparse([1 1 0 0; 0 0 1 1; 1 0 0 0; 0 0 0 0]); m.d = [5;6;7;0];
%         m.dsense = ['L';'L';'L';'L']; m.ctrs = {'mixed12';'mixed34';'only1';'empty'};
%         [o, mr, cr] = removeRxns(m, {'R1'}) (default 'exclusive') and the same call with
%         'ctrsRemoveMethod', 'inclusive'
%       OBSERVED: (R2025a, 2026-11-25) default: o.ctrs = {'mixed34'}, cr = {'mixed12','only1',
%         'empty'} (the constraint shared by the removed R1 and the kept R2 is removed);
%         'inclusive': o.ctrs = {'mixed12';'mixed34'}, cr = {'only1','empty'} (the constraint
%         involving the removed R1 is kept). Lines 188 and 192 pass the kept reactions
%         (selectRxns) as the column set, which inverts the meaning of both modes
%       EXPECTED: 'exclusive' (default) removes only constraints exclusively involved in removed
%         reactions (only1, as 'legacy' does); 'inclusive' removes every constraint involving a
%         removed reaction (mixed12 and only1), as the help states
%       LINES: 186-193
%     - DEFECT: ctrsRemoveMethod 'infeasible' keeps constraints the removal makes infeasible
%       SEVERITY: wrong-result
%       TRIGGER: m as above with m.C = sparse([1 1 0 0; 1 0 0 0; 0 0 1 1]); m.d = [15;7;1];
%         m.dsense = ['G';'G';'L']; m.ctrs = {'mixed12';'only1';'mixed34'};
%         o = removeRxns(m, {'R1'}, 'ctrsRemoveMethod', 'infeasible'); s = optimizeCbModel(o)
%         (glpk)
%       OBSERVED: (R2025a, 2026-11-25) o.ctrs = {'mixed12';'only1';'mixed34'}, cr = {''},
%         s.stat = 0: v2 >= 15 (ub 10) and 0 >= 7 remain. Line 198 tests only constraints that
%         involve no kept reaction (mixed12 is never tested) and line 203 tests feasibility with
%         the removed reactions' coefficients (v1 >= 7, feasible) instead of the kept ones
%       EXPECTED: constraints involving a removed reaction that are infeasible without it
%         (mixed12 and only1) are removed and the reduced model stays feasible
%       LINES: 198-203
%     - DEFECT: ctrsRemoveMethod 'legacy' returns {''} as ctrsRemovedList although it removes
%       constraints
%       SEVERITY: wrong-result
%       TRIGGER: [o, mr, cr] = removeRxns(m, {'R1'}, 'ctrsRemoveMethod', 'legacy') with the
%         four-constraint model of the first entry
%       OBSERVED: (R2025a, 2026-11-25) o.ctrs = {'mixed12';'mixed34'} (only1 and empty
%         removed) but cr = {''}: line 185 sets bool = 0, so line 240 reports nothing removed
%       EXPECTED: cr = {'only1';'empty'}, the model.ctrs that were removed
%       LINES: 180-185, 238-240
%     - DEFECT: ctrsRemoveMethod 'legacy' fails on a model with C but no ctrs
%       SEVERITY: error
%       TRIGGER: m2 = rmfield(m, 'ctrs') with the four-constraint model of the first entry;
%         removeRxns(m2, {'R1'}, 'ctrsRemoveMethod', 'legacy')
%       OBSERVED: (R2025a, 2026-11-25) error "Unrecognized field name "ctrs"." from
%         getEmptyConstraints called at line 183; line 242 would then read selectConstraints,
%         which the 'legacy' branch never defines
%       EXPECTED: the empty constraints are removed and ctrsRemovedList is the logical vector of
%         removed rows, as the help documents ctrs as read if present
%       LINES: 183, 242
%     - DEFECT: metRemovedList is {''} when metFlag is false
%       SEVERITY: cosmetic
%       TRIGGER: [o, mr] = removeRxns(m, {'R1'}, 'metFlag', false)
%       OBSERVED: (R2025a, 2026-11-25) mr = {0x0 char}, a list with one empty identifier
%       EXPECTED: an empty cell array: no metabolite was removed
%       LINES: 173
%
% Authors:
%     - Defects found for feature 20261113-142115-test-backfill-tiers, 2026-11-25.
%     - Written for feature 20261130-122828-duplicate-rxn-ids, 2026-11-30.

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testRemoveRxns'));
cd(fileDir);

% an LP solver for the one FBA of the duplicate-reaction section
solverPkgs = prepareTest('needsLP', true);
solverOK = changeCobraSolver(solverPkgs.LP{1}, 'LP', 0);
assert(solverOK == 1);

%% fixture: a chain A -> B -> C -> D, one reaction per step

m = struct();
m.S = sparse([-1 0 0 0; 1 -1 0 0; 0 1 -1 0; 0 0 1 -1]);
m.mets = {'A'; 'B'; 'C'; 'D'};
m.rxns = {'R1'; 'R2'; 'R3'; 'R4'};
m.lb = zeros(4, 1);
m.ub = 10 * ones(4, 1);
m.c = [0; 0; 0; 1];
m.b = zeros(4, 1);
m.csense = repmat('E', 4, 1);
m.rxnNames = {'one'; 'two'; 'three'; 'four'};

%% removing one reaction: every reaction field shrinks, A is no longer used

lastwarn('');
[o, metRemoved] = removeRxns(m, {'R1'});
assert(isequal(o.rxns, {'R2'; 'R3'; 'R4'}));
assert(isequal(o.rxnNames, {'two'; 'three'; 'four'}));
assert(isequal(o.lb, zeros(3, 1)) && isequal(o.ub, 10 * ones(3, 1)) && isequal(o.c, [0; 0; 1]));
% the default metRemoveMethod 'exclusive' removes only A, used by R1 alone
assert(isequal(metRemoved, {'A'}));
assert(isequal(o.mets, {'B'; 'C'; 'D'}));
assert(isequal(full(o.S), [-1 0 0; 1 -1 0; 0 1 -1]));
% no reaction ID is duplicated, so no warning
assert(isempty(lastwarn));

% 'inclusive' also removes B, which R1 shares with R2
[o, metRemoved] = removeRxns(m, {'R1'}, 'metRemoveMethod', 'inclusive');
assert(isequal(metRemoved, {'A'; 'B'}));
assert(isequal(o.mets, {'C'; 'D'}));

% metFlag false keeps every metabolite
o = removeRxns(m, {'R1'}, 'metFlag', false);
assert(isequal(o.mets, m.mets) && isequal(size(o.S), [4 3]));

% a character vector names one reaction; D, still made by R3, is kept
o = removeRxns(m, 'R4');
assert(isequal(o.rxns, {'R1'; 'R2'; 'R3'}) && isequal(o.mets, m.mets));

% the positional (old) call form: irrevFlag, metFlag
o = removeRxns(m, {'R2'; 'R3'}, false, false);
assert(isequal(o.rxns, {'R1'; 'R4'}) && isequal(o.mets, m.mets));

% a reaction that is not in the model changes nothing
o = removeRxns(m, {'notARxn'});
assert(isequal(o.rxns, m.rxns) && isequal(o.mets, m.mets));

% a parameter name that does not exist is refused
assert(verifyCobraFunctionError('removeRxns', 'inputs', {m, {'R1'}, 'noSuchParameter', true}, ...
    'testMessage', 'Invalid parameter provided. noSuchParameter is not an accepted parameter'));

%% irrevFlag: removing one direction gives the other direction back its plain name

mIrrev = m;
mIrrev.S = [m.S(:, 1), m.S(:, 2), -m.S(:, 2), m.S(:, 3:4)];
mIrrev.rxns = {'R1'; 'R2_f'; 'R2_b'; 'R3'; 'R4'};
mIrrev.rxnNames = {'one'; 'two'; 'two back'; 'three'; 'four'};
mIrrev.lb = zeros(5, 1);
mIrrev.ub = 10 * ones(5, 1);
mIrrev.c = [0; 0; 0; 0; 1];
mIrrev.match = [0; 3; 2; 0; 0];
o = removeRxns(mIrrev, {'R2_f'}, 'irrevFlag', true);
assert(isequal(o.rxns, {'R1'; 'R2'; 'R3'; 'R4'}));
% the remaining direction has no partner any more
assert(isequal(o.match, [0; 0; 0; 0]));

%% a constraint that involves no removed reaction is kept

mC = m;
mC.C = sparse([0 0 1 1]);
mC.d = 6;
mC.dsense = 'L';
mC.ctrs = {'c34'};
[o, ~, ctrsRemoved] = removeRxns(mC, {'R1'});
assert(isequal(o.ctrs, {'c34'}) && isequal(full(o.C), [0 1 1]));
assert(isequal(ctrsRemoved, {''}));
% without ctrs, the removed rows are reported as a logical vector
[o, ~, ctrsRemoved] = removeRxns(rmfield(mC, 'ctrs'), {'R1'});
assert(isequal(full(o.C), [0 1 1]) && isequal(ctrsRemoved, false));

%% a reaction ID that occurs twice: every copy is removed, with a warning

% R1 converts A to B at positions 1 and 4; EX_A supplies A, EX_B (the objective) drains B
dup = struct();
dup.mets = {'A'; 'B'};
dup.rxns = {'R1'; 'EX_A'; 'EX_B'; 'R1'};
dup.S = sparse([-1 1 0 -1; 1 0 -1 1]);
dup.lb = [0; -10; 0; 0];
dup.ub = [10; 10; 10; 5];
dup.c = [0; 0; 1; 0];
dup.b = zeros(2, 1);
dup.csense = repmat('E', 2, 1);
dup.rxnNames = {'first copy'; 'A supply'; 'B drain'; 'second copy'};
% both copies are catalysed by the gene g1
dup.genes = {'g1'};
dup.rules = {'x(1)'; ''; ''; 'x(1)'};
% with both copies, B can be drained at the full rate
sol = optimizeCbModel(dup);
assert(sol.stat == 1 && abs(sol.f - 10) < 1e-6);

lastwarn('');
[o, metRemoved] = removeRxns(dup, {'R1'});
assert(isequal(o.rxns, {'EX_A'; 'EX_B'}));
assert(isequal(o.rxnNames, {'A supply'; 'B drain'}));
% the gene stays, the rules of the removed copies go with them
assert(isequal(o.genes, {'g1'}) && isequal(o.rules, {''; ''}));
assert(isequal(full(o.S), [1 0; 0 -1]));
% A and B are still used by the exchanges
assert(isempty(metRemoved) && isequal(o.mets, dup.mets));
[msg, msgID] = lastwarn();
assert(strcmp(msg, ['removeRxns: these reactions occur more than once in the model, and all ' ...
    'copies were removed: R1 (2 copies)']));
assert(strcmp(msgID, 'COBRA:removeRxns:duplicateRxns'));
% with R1 removed, no copy is left to make B, so the objective is 0
sol = optimizeCbModel(o);
assert(sol.stat == 1 && abs(sol.f) < 1e-9);

% removing a reaction that is not duplicated leaves both copies, without the warning
lastwarn('');
o = removeRxns(dup, {'EX_A'});
assert(isequal(o.rxns, {'R1'; 'EX_B'; 'R1'}));
assert(isempty(lastwarn));

% change the directory
cd(currentDir)
