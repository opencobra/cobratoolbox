% The COBRAToolbox: testConvertToIrreversible.m
%
% Purpose:
%     - convertToIrreversible(model, ...) splits reversible reactions into forward (_f) and
%       backward (_b) reactions, flips reactions that can only carry negative flux (_r), and
%       extends or reorders every field associated with the reactions. This test checks, on a
%       hand-built model of three reactions: the reaction IDs, S, bounds, objective, the
%       coupling constraints C and the mappings (matchRev, rev2irrev, irrev2rev) for the
%       default call, orderReactions, flipOrientation false and a list sRxns; the other
%       reaction fields (rows and an unknown row field); a model without C; a model without
%       reversible reactions; extra variables (E, D) left unchanged.
%     - The mapping of fluxes: for random fluxes v within the bounds of the original model, the
%       irreversible fluxes (forward part max(v, 0), backward part max(-v, 0), flipped
%       reactions -v) are within the irreversible bounds and give the same S*v, C*v and c'*v,
%       with and without orderReactions and flipOrientation, for 1, 2, n (reactions of the
%       original model) and nIrrev (reactions of the irreversible model) coupling constraints
%       (feature 20261208-133922-blocker-batch-a).
%
% Function under test:
%     src/reconstruction/refinement/convertToIrreversible.m
%
% Tier (Constitution III-Coverage):
%     Tier 2 - a hand-built model of three reactions (createModel) with coupling constraints;
%     no solver.
%
% Coverage exemptions:
%     None.
%
% Known defects documented (NOT tested, NOT fixed here):
%     - DEFECT: orderReactions reorders the rows of S when the model has as many metabolites as
%         the irreversible model has reactions
%       SEVERITY: wrong-result
%       TRIGGER: model = createModel({'R1', 'R2', 'R3'}, {'', '', ''}, {'a[c] <=> b[c] + d[c]',
%         'b[c] <=> c[c]', 'c[c] <=> a[c] + e[c]'}, 'lowerBoundList', [-10 -10 -10],
%         'upperBoundList', [10 0 10], 'printLevel', 0);
%         irrev = convertToIrreversible(model, 'orderReactions', true)
%       OBSERVED: (R2025a, 2026-12-08) irrev.rxns = {R1_f, R1_b, R2_r, R3_f, R3_b} and
%         irrev.mets keep the order a, b, c, d, e, but the rows of irrev.S are reordered (a, d,
%         b, c, e) and its columns are not: column 2 of irrev.S is R2_r, not R1_b. Line 203
%         takes the dimension of S whose size is the number of reactions, and checks the rows
%         first
%       EXPECTED: the columns of S reordered with the reactions and its rows unchanged, as for
%         any other number of metabolites (the fixtures of this test have 3 metabolites and 4
%         or 5 irreversible reactions)
%       LINES: 203-204
%
% Authors:
%     - Defects found for feature 20261113-142115-test-backfill-tiers, 2026-11-23.
%     - Written for feature 20261208-133922-blocker-batch-a, 2026-12-08 (the two coupling
%       constraint defects found on 2026-11-23 are fixed).

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testConvertToIrreversible'));
cd(fileDir);

% no solver: the function only rewrites the model
prepareTest();

% exact arithmetic on small integers and sums of a few products: a tolerance of 1e-9 only
% absorbs the rounding of the matrix products
tol = 1e-9;

%% fixture: R1 and R3 reversible, R2 can only carry negative flux; one coupling constraint

model = createModel({'R1', 'R2', 'R3'}, {'one', 'two', 'three'}, {'a[c] <=> b[c]', ...
    'b[c] <=> c[c]', 'c[c] <=> a[c]'}, 'lowerBoundList', [-10 -10 -10], ...
    'upperBoundList', [10 0 10], 'printLevel', 0);
model.c = [1; 2; 3];
model.C = sparse([1 2 3]);
model.d = 5;
model.dsense = 'L';
model.ctrs = {'k1'};
model.ctrNames = {'k1'};
% an unknown field with one column per reaction
model.rxnRowTest = [10 20 30];

%% default call: R1 and R3 are split, R2 is flipped

[irrev, matchRev, rev2irrev, irrev2rev] = convertToIrreversible(model);
assert(isequal(irrev.rxns, {'R1_f'; 'R2_r'; 'R3_f'; 'R1_b'; 'R3_b'}));
% the backward reactions are the negated columns, the flipped R2 is negated
assert(isequal(full(irrev.S), full([model.S(:, 1), -model.S(:, 2), model.S(:, 3), ...
    -model.S(:, 1), -model.S(:, 3)])));
assert(isequal(irrev.lb, [0; 0; 0; 0; 0]));
assert(isequal(irrev.ub, [10; 10; 10; 10; 10]));
assert(isequal(irrev.c, [1; -2; 3; -1; -3]));
% the coupling constraint v1 + 2*v2 + 3*v3 <= 5 keeps its meaning: the columns of the backward
% and of the flipped reactions are negated
assert(isequal(full(irrev.C), [1 -2 3 -1 -3]));
assert(isequal(irrev.d, 5) && isequal(irrev.dsense, 'L') && isequal(irrev.ctrs, {'k1'}));
% every other reaction field follows its reaction
assert(isequal(irrev.rxnNames, {'one'; 'two'; 'three'; 'one'; 'three'}));
assert(isequal(irrev.rxnRowTest, [10 20 30 10 30]));
assert(isequal(size(irrev.rxnGeneMat, 1), 5) && isequal(numel(irrev.rules), 5));
% the mappings between the reversible and the irreversible reactions
assert(isequal(matchRev, [4; 0; 5; 1; 3]));
assert(isequal(rev2irrev, {[1 4]; 2; [3 5]}));
assert(isequal(irrev2rev, [1; 2; 3; 1; 3]));
assert(isequal(irrev.match, matchRev) && irrev.reversibleModel == false);

%% orderReactions: each backward reaction directly follows its forward reaction

[irrev, matchRev, rev2irrev, irrev2rev] = convertToIrreversible(model, 'orderReactions', true);
assert(isequal(irrev.rxns, {'R1_f'; 'R1_b'; 'R2_r'; 'R3_f'; 'R3_b'}));
assert(isequal(irrev.c, [1; -1; -2; 3; -3]));
% the columns of C are reordered with the reactions, with the signs of the default call
assert(isequal(full(irrev.C), [1 -1 -2 3 -3]));
assert(isequal(irrev.rxnNames, {'one'; 'one'; 'two'; 'three'; 'three'}));
assert(isequal(irrev.rxnRowTest, [10 10 20 30 30]));
assert(isequal(matchRev, [2; 1; 0; 5; 4]));
assert(isequal(rev2irrev, {[1 2]; 3; [4 5]}));
assert(isequal(irrev2rev, [1; 1; 2; 3; 3]));
assert(isequal(irrev.match, matchRev));

%% flipOrientation false: R2 is kept as it is

irrev = convertToIrreversible(model, 'flipOrientation', false);
assert(isequal(irrev.rxns, {'R1_f'; 'R2'; 'R3_f'; 'R1_b'; 'R3_b'}));
assert(isequal(irrev.lb, [0; -10; 0; 0; 0]) && isequal(irrev.ub, [10; 0; 10; 10; 10]));
assert(isequal(irrev.c, [1; 2; 3; -1; -3]));
assert(isequal(full(irrev.C), [1 2 3 -1 -3]));

%% sRxns: only the listed reactions are converted

[irrev, matchRev] = convertToIrreversible(model, 'sRxns', {'R1'});
assert(isequal(irrev.rxns, {'R1_f'; 'R2'; 'R3'; 'R1_b'}));
assert(isequal(irrev.lb, [0; -10; -10; 0]) && isequal(irrev.ub, [10; 0; 10; 10]));
assert(isequal(full(irrev.C), [1 2 3 -1]));
assert(isequal(matchRev, [4; 0; 0; 1]));
% a listed reaction that can only carry negative flux is flipped
irrev = convertToIrreversible(model, 'sRxns', {'R2'});
assert(isequal(irrev.rxns, {'R1'; 'R2_r'; 'R3'}));
assert(isequal(full(irrev.C), [1 -2 3]) && isequal(irrev.lb, [-10; 0; -10]));

%% a model without coupling constraints: no C is created

noCModel = rmfield(model, {'C', 'd', 'dsense', 'ctrs', 'ctrNames'});
irrev = convertToIrreversible(noCModel, 'orderReactions', true);
assert(~isfield(irrev, 'C') && isequal(irrev.rxns, {'R1_f'; 'R1_b'; 'R2_r'; 'R3_f'; 'R3_b'}));
assert(isequal(irrev.c, [1; -1; -2; 3; -3]));

%% a model without reversible reactions is unchanged, apart from the match

forwardModel = model;
forwardModel.lb = [0; 0; 0];
[irrev, matchRev, rev2irrev, irrev2rev] = convertToIrreversible(forwardModel, 'orderReactions', true);
assert(isequal(irrev.rxns, model.rxns) && isequal(full(irrev.S), full(model.S)));
assert(isequal(full(irrev.C), [1 2 3]) && isequal(irrev.c, model.c));
assert(isequal(matchRev, [0; 0; 0]) && isequal(rev2irrev, {1; 2; 3}) && isequal(irrev2rev, [1; 2; 3]));

%% extra variables (E, D): not reaction fields, left unchanged

evarModel = model;
evarModel.evars = {'w1'};
evarModel.evarlb = 0;
evarModel.evarub = 1;
evarModel.evarc = 0;
evarModel.E = sparse([1; 0; -1]);
evarModel.D = sparse(4);
irrev = convertToIrreversible(evarModel, 'orderReactions', true);
assert(isequal(full(irrev.E), [1; 0; -1]) && isequal(full(irrev.D), 4));
assert(isequal(full(irrev.C), [1 -1 -2 3 -3]));

%% mapping of fluxes: S*v, C*v and c'*v are kept, the fluxes are within the bounds

% random fluxes and constraint coefficients from a private stream (the global stream is not
% changed)
stream = RandStream('mt19937ar', 'Seed', 1);
n = numel(model.rxns);
for flipOrientation = [true, false]
    for orderReactions = [false, true]
        for sRxns = {model.rxns, {'R1'; 'R2'}}
            % the reactions that are split and those that are flipped, from the original model
            listed = ismember(model.rxns, sRxns{1});
            split = listed & model.lb < 0 & model.ub > 0;
            flipped = flipOrientation & listed & model.lb < 0 & model.ub <= 0;
            nIrrev = n + sum(split);
            for k = [1, 2, n, nIrrev]
                cModel = model;
                cModel.C = sparse(round(10 * randn(stream, k, n)));
                cModel.d = 5 * ones(k, 1);
                cModel.dsense = repmat('L', k, 1);
                cModel.ctrs = strcat('k', cellstr(num2str((1:k)')));
                cModel.ctrNames = cModel.ctrs;
                cModel.c = round(10 * randn(stream, n, 1));
                [irrev, ~, rev2irrev, irrev2rev] = convertToIrreversible(cModel, 'sRxns', ...
                    sRxns{1}, 'flipOrientation', flipOrientation, 'orderReactions', orderReactions);
                assert(numel(irrev.rxns) == nIrrev);
                assert(isequal(size(irrev.C), [k, nIrrev]) && isequal(irrev.d, cModel.d));
                assert(isequal(irrev.ctrs, cModel.ctrs) && isequal(irrev.dsense, cModel.dsense));
                for sample = 1:5
                    v = cModel.lb + rand(stream, n, 1) .* (cModel.ub - cModel.lb);
                    vIrr = zeros(nIrrev, 1);
                    for j = 1:n
                        positions = rev2irrev{j};
                        assert(all(irrev2rev(positions) == j));
                        if split(j)
                            % forward part, then backward part (adjacent with orderReactions)
                            assert(numel(positions) == 2);
                            assert(~orderReactions || positions(2) == positions(1) + 1);
                            vIrr(positions(1)) = max(v(j), 0);
                            vIrr(positions(2)) = max(-v(j), 0);
                        elseif flipped(j)
                            vIrr(positions) = -v(j);
                        else
                            vIrr(positions) = v(j);
                        end
                    end
                    % the irreversible fluxes are within the irreversible bounds
                    assert(all(vIrr >= irrev.lb - tol) && all(vIrr <= irrev.ub + tol));
                    % the same mass balance, coupling constraint values and objective
                    assert(norm(irrev.S * vIrr - cModel.S * v, inf) < tol);
                    assert(norm(irrev.C * vIrr - cModel.C * v, inf) < tol);
                    assert(abs(irrev.c' * vIrr - cModel.c' * v) < tol);
                end
            end
        end
    end
end

% change the directory
cd(currentDir)
