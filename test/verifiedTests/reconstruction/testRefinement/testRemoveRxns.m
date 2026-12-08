% The COBRAToolbox: testRemoveRxns.m
%
% Purpose:
%     - removeRxns(model, rxnRemoveList, ...) removes the listed reactions from every reaction
%       field of the model, the metabolites they leave unused (metFlag, metRemoveMethod), the
%       additional constraints that ctrsRemoveMethod selects, and updates the forward-backward
%       match of an irreversible model (irrevFlag). This test checks, on hand-built models: the
%       removed reactions and metabolites with both metRemoveMethod values, metFlag, character
%       input, the positional (old) call form, an unknown reaction, an invalid parameter,
%       irrevFlag, a constraint that involves no removed reaction, and a reaction ID that occurs
%       twice in the model: every copy is removed with a warning, and FBA then carries no flux
%       through it (feature 20261130-122828-duplicate-rxn-ids).
%     - Every ctrsRemoveMethod ('exclusive', 'inclusive', 'legacy', 'infeasible', an unknown
%       value), with and without ctrs, with ctrNames and with extra variables (D); the forms of
%       the removed lists; FBA on the 'infeasible' results (feature
%       20261208-110251-remove-rxns-mets-fixes).
%
% Function under test:
%     src/reconstruction/refinement/removeRxns.m
%
% Tier (Constitution III-Coverage):
%     Tier 3 - hand-built models; FBA (optimizeCbModel) checks that a removed duplicated reaction
%     carries no flux and the feasibility of the 'infeasible' results, and 'infeasible' itself
%     solves LPs (LP solver).
%
% Coverage exemptions:
%     None.
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found.
%
% Authors:
%     - Defects found for feature 20261113-142115-test-backfill-tiers, 2026-11-25.
%     - Written for feature 20261130-122828-duplicate-rxn-ids, 2026-11-30.
%     - ctrsRemoveMethod, removed lists and extra variables, feature
%       20261208-110251-remove-rxns-mets-fixes, 2026-12-08 (the five defects found on 2026-11-25
%       are fixed).

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testRemoveRxns'));
cd(fileDir);

% an LP solver for the FBA of the duplicate-reaction and 'infeasible' sections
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
% nothing was removed: an empty list (feature 20261208-110251-remove-rxns-mets-fixes; it was {''})
assert(isequal(ctrsRemoved, cell(0, 1)));
% without ctrs, the removed rows are reported as a logical vector
[o, ~, ctrsRemoved] = removeRxns(rmfield(mC, 'ctrs'), {'R1'});
assert(isequal(full(o.C), [0 1 1]) && isequal(ctrsRemoved, false));

%% ctrsRemoveMethod (feature 20261208-110251-remove-rxns-mets-fixes)

% four constraints; R1 is removed:
%   mixed12: v1 + v2 <= 5  shared by the removed R1 and the kept R2
%   mixed34: v3 + v4 <= 6  no removed reaction
%   only1:   v1      <= 7  only the removed R1
%   empty:   no coefficient
m4C = m;
m4C.C = sparse([1 1 0 0; 0 0 1 1; 1 0 0 0; 0 0 0 0]);
m4C.d = [5; 6; 7; 0];
m4C.dsense = ['L'; 'L'; 'L'; 'L'];
m4C.ctrs = {'mixed12'; 'mixed34'; 'only1'; 'empty'};
m4C.ctrNames = {'v1 + v2'; 'v3 + v4'; 'v1'; 'nothing'};

% the default 'exclusive' removes only the constraints left without any reaction; mixed12 is kept
% without R1's coefficient, which is the same as fixing v1 at 0: v2 <= 5
[oDefault, ~, ctrsRemoved] = removeRxns(m4C, {'R1'});
assert(isequal(oDefault.ctrs, {'mixed12'; 'mixed34'}));
assert(isequal(full(oDefault.C), [1 0 0; 0 1 1]));
assert(isequal(oDefault.d, [5; 6]) && isequal(oDefault.dsense, ['L'; 'L']));
assert(isequal(oDefault.ctrNames, {'v1 + v2'; 'v3 + v4'}));
assert(isequal(ctrsRemoved, {'only1'; 'empty'}));

% 'exclusive' given explicitly, and 'legacy', give the same model and list
[o, ~, ctrsRemoved2] = removeRxns(m4C, {'R1'}, 'ctrsRemoveMethod', 'exclusive');
assert(isequal(o, oDefault) && isequal(ctrsRemoved2, ctrsRemoved));
[o, ~, ctrsRemoved2] = removeRxns(m4C, {'R1'}, 'ctrsRemoveMethod', 'legacy');
assert(isequal(o, oDefault) && isequal(ctrsRemoved2, ctrsRemoved));
% removing every reaction removes every constraint; 'legacy' then also removes the constraint
% fields, as it did before, while 'exclusive' keeps an empty C
[o, ~, ctrsRemoved] = removeRxns(m4C, m4C.rxns, 'ctrsRemoveMethod', 'legacy');
assert(~any(isfield(o, {'C', 'd', 'dsense', 'ctrs', 'ctrNames'})) && isequal(ctrsRemoved, m4C.ctrs));
o = removeRxns(m4C, m4C.rxns);
assert(isfield(o, 'C') && isempty(o.C) && isempty(o.ctrs));

% 'inclusive' also removes every constraint that involves a removed reaction
[o, ~, ctrsRemoved] = removeRxns(m4C, {'R1'}, 'ctrsRemoveMethod', 'inclusive');
assert(isequal(o.ctrs, {'mixed34'}) && isequal(full(o.C), [0 1 1]));
assert(isequal(o.d, 6) && isequal(o.dsense, 'L') && isequal(o.ctrNames, {'v3 + v4'}));
assert(isequal(ctrsRemoved, {'mixed12'; 'only1'; 'empty'}));

% an option that does not exist stops
try
    removeRxns(m4C, {'R1'}, 'ctrsRemoveMethod', 'noSuchMethod');
    error('removeRxns accepted an unknown ctrsRemoveMethod');
catch ME
    assert(strcmp(ME.identifier, 'COBRA:removeRxns:ctrsRemoveMethod'), ME.message);
end

%% ctrsRemoveMethod 'infeasible' (feature 20261208-110251-remove-rxns-mets-fixes)

% mixed12: v1 + v2 >= 15; without R1 it needs v2 >= 15, but ub(R2) = 10
% only1:   v1      >= 7;  without R1 it reads 0 >= 7
% mixed34: v3 + v4 <= 1;  no removed reaction
mi = m;
mi.C = sparse([1 1 0 0; 1 0 0 0; 0 0 1 1]);
mi.d = [15; 7; 1];
mi.dsense = ['G'; 'G'; 'L'];
mi.ctrs = {'mixed12'; 'only1'; 'mixed34'};
[o, ~, ctrsRemoved] = removeRxns(mi, {'R1'}, 'ctrsRemoveMethod', 'infeasible');
assert(isequal(o.ctrs, {'mixed34'}) && isequal(full(o.C), [0 1 1]));
assert(isequal(ctrsRemoved, {'mixed12'; 'only1'}));
sol = optimizeCbModel(o);
assert(sol.stat == 1);

% with d = 5, v2 >= 5 can be met within R2's bounds, so mixed12 is kept without R1
mi.d(1) = 5;
[o, ~, ctrsRemoved] = removeRxns(mi, {'R1'}, 'ctrsRemoveMethod', 'infeasible');
assert(isequal(o.ctrs, {'mixed12'; 'mixed34'}));
assert(isequal(full(o.C), [1 0 0; 0 1 1]) && isequal(o.d, [5; 1]));
assert(isequal(ctrsRemoved, {'only1'}));
% each constraint is tested alone, against the bounds only (see the help): here S v = 0 forces
% v2 = 0 once R1 is gone, so the reduced model is infeasible although each row passed the test
sol = optimizeCbModel(o);
assert(sol.stat ~= 1);

% a constraint with an extra variable w (0 <= w <= 10) is tested with w:
% v1 + v2 + w >= 15 becomes v2 + w >= 15, which can be met (10 + 10)
me = m;
me.C = sparse([1 1 0 0]);
me.d = 15;
me.dsense = 'G';
me.ctrs = {'withW'};
me.evars = {'w'};
me.evarNames = {'extra'};
me.evarlb = 0;
me.evarub = 10;
me.evarc = 0;
me.D = sparse(1);
me.E = sparse(4, 1);
[o, ~, ctrsRemoved] = removeRxns(me, {'R1'}, 'ctrsRemoveMethod', 'infeasible');
assert(isequal(o.ctrs, {'withW'}) && isequal(full(o.C), [1 0 0]) && isequal(full(o.D), 1));
assert(isequal(ctrsRemoved, cell(0, 1)));
% with w <= 4 it cannot be met (10 + 4 < 15), and the row goes with its D entry
me.evarub = 4;
[o, ~, ctrsRemoved] = removeRxns(me, {'R1'}, 'ctrsRemoveMethod', 'infeasible');
assert(isempty(o.ctrs) && isequal(size(o.C), [0 3]) && isequal(size(o.D), [0 1]));
assert(isequal(ctrsRemoved, {'withW'}));

%% removed lists and extra variables (feature 20261208-110251-remove-rxns-mets-fixes)

% metFlag false: no metabolite removed, an empty list (it was {''})
[~, metRemoved] = removeRxns(m, {'R1'}, 'metFlag', false);
assert(isequal(metRemoved, cell(0, 1)));
% a model without C: an empty list of constraints (it was {''})
[~, ~, ctrsRemoved] = removeRxns(m, {'R1'});
assert(isequal(ctrsRemoved, cell(0, 1)));

% without ctrs, every option works and reports the removed rows as a logical vector
m4Cn = rmfield(m4C, 'ctrs');
[o, ~, ctrsRemoved] = removeRxns(m4Cn, {'R1'});
assert(isequal(ctrsRemoved, [false; false; true; true]) && isequal(full(o.C), [1 0 0; 0 1 1]));
[~, ~, ctrsRemoved] = removeRxns(m4Cn, {'R1'}, 'ctrsRemoveMethod', 'legacy');
assert(isequal(ctrsRemoved, [false; false; true; true]));
[~, ~, ctrsRemoved] = removeRxns(m4Cn, {'R1'}, 'ctrsRemoveMethod', 'inclusive');
assert(isequal(ctrsRemoved, [true; false; true; true]));
[~, ~, ctrsRemoved] = removeRxns(m4Cn, {'R1'}, 'ctrsRemoveMethod', 'infeasible');
assert(isequal(ctrsRemoved, [false; false; true; true]));

% an extra variable w with an entry in only1 (v1 + w <= 7): the row still constrains w, so it is
% kept as w <= 7, and D loses the same rows as C
mD = m4C;
mD.evars = {'w'};
mD.evarNames = {'extra'};
mD.evarlb = 0;
mD.evarub = 10;
mD.evarc = 0;
mD.D = sparse([0; 0; 1; 0]);
mD.E = sparse(4, 1);
[o, ~, ctrsRemoved] = removeRxns(mD, {'R1'});
assert(isequal(o.ctrs, {'mixed12'; 'mixed34'; 'only1'}) && isequal(ctrsRemoved, {'empty'}));
assert(isequal(full(o.C), [1 0 0; 0 1 1; 0 0 0]) && isequal(full(o.D), [0; 0; 1]));
results = verifyModel(o);
assert(~isfield(results, 'Errors') || ~isfield(results.Errors, 'inconsistentFields'));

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
