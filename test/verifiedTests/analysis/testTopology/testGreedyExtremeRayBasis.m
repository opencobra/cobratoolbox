% The COBRAToolbox: testGreedyExtremeRayBasis.m
%
% Purpose:
%     - testGreedyExtremeRayBasis tests the functionality of greedyExtremeRayBasis,
%       the non-negative left-nullspace basis routine.
%
%     - The property under test is not merely that a basis is returned, but that the
%       basis is accurate enough that a stoichiometric matrix AUGMENTED with it has a
%       well-defined numerical rank. A basis whose rows satisfy only an absolute
%       feasibility tolerance closes the rank gap of the augmented matrix, and every
%       independent rank routine then returns a different integer.
%
%     - Fixtures F1 to F3 have a non-negative left nullspace known BY CONSTRUCTION
%       rather than by computation, so the expected answer carries no floating-point
%       error of its own. They are verified before being used to judge the routine.
%
% Function under test:
%     src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m
%
% Tier (Constitution III-Coverage):
%     Tier 3 - optimisation; hand-built matrices and ecoli_core_model, needs an LP solver (and a MILP solver for
%     the opt-in MILP exchange). The sections at the end replace findExtremePool and solveCobraLP with stubs in a
%     temporary folder, to obtain rays and failures that no working LP solver returns on a small matrix.
%     Escalation to a genome-scale instance (Recon3T fullRankFR, from the slim fixture greedyRecon3TfullRankFR.mat)
%     in the LUSOL seed and pooled completion sections: it is the instance whose 16 directions not covered by the
%     seed exercise the pooled completion, and the user directed it for this feature (20261115-192306, FR-011).
%
% Coverage exemptions (line numbers of greedyExtremeRayBasis.m as of feature 20261115-192306; measured with
% specs/20261115-192306-greedy-lusol-sparse-basis/measurements/coverageGreedy.m):
%     Unreachable:
%     Line 1184: findExtremePool's ray is clipped at zero by untruncatedRay, so no negative coefficient arrives.
%     Lines 1380-1385: a kept supplied vector passed the same residual metric before the search and is never modified.
%     Lines 1388-1391, 1495: each accepted ray passed the same metric at acceptance, so no row is dropped here, and the search only ends with a complete basis or a timeout.
%     Lines 1421-1423: rays are clipped at zero and supplied vectors with a negative entry are rejected.
%     Line 1764: the caller requires nBases > 0, and Z is empty only when the nullspace is, in which case the search does not run.
%     Line 1780: the Z of a nullspace of dimension above nBases always has a part outside the span of the rays.
%     Lines 1793, 1805-1806: the direction is orthogonal to a non-zero non-negative ray, so it has entries of both signs and the shifted objective is not zero.
%     Line 1810: the direction is a column of a matrix with nVar rows.
%     Lines 786, 2335-2336: a LUSOL basis is [X; I] after a permutation, so every column has a private row; only a non-LUSOL basis lacks one, and without LUSOL the completion is not attempted.
%     Lines 2373-2374, 2376-2377, 2382: seed and pooled rays are clipped at zero and are exact LP vertices or exact circuits; no rejection was observed on any instance measured.
%     Line 2428: the caller calls the completion only when rays are missing.
%     Line 2450: the anchor row sets one entry of w to 1, so an optimal w is never zero.
%     Lines 2683, 2699, 2708, 2713: the MILP's support carries a vector of unit mass with the required coordinate, so the exact check on it finds one.
%     Lines 2691-2692: getNullSpace on the support matrix has not failed on any instance; the dense fallback below it is tested.
%     Lines 2645, 2665: a MILP replacement that fails the exact check or the acceptance target; observed only with gurobi's default tolerances, which the exchange no longer uses (research R4).
%     Depend on wall-clock time (param.maxTime or param.milpTimeLimit ending a step):
%     Lines 2467-2468, 2515-2516, 2535-2536 (pooled completion), 2613-2615, 2639-2640, 2669 (MILP exchange).
%     Pre-existing gaps, not introduced by feature 20261115-192306 and left to a follow-up:
%     Lines 418, 449, 452, 2035, 2037, 2191-2192, 2217: test hooks of the bias schedule and the sparsest-basis aim, used only by research scripts.
%     Lines 901-905, 909, 996-997: failure or exclusion of the reachability LP of the sparsest-basis aim.
%     Lines 925-927, 1220-1222, 1300-1301, 1592, 1615-1619: checkpoint writes during the search, covered by testGreedyExtremeRayBasisResume.
%     Lines 1209, 1238-1242, 2065, 2070, 2129-2130, 2227-2228, 2245-2246: the biased objective kind, phase B of the sparsest-basis aim, early returns of the orthogonal bias, caller solver settings, and the time cut and printing of its exchange pass.
%
% Known defects documented (NOT tested, NOT fixed here):
%     - DEFECT: glpk, one of the solvers the routine falls back on, cannot run the search
%       SEVERITY: error
%       TRIGGER: greedyExtremeRayBasis with glpk as the solver and any LP to solve, for example param.solver = 'glpk' on a model without a supplied complete basis
%       OBSERVED: below printLevel 2 the negative param.printLevel-2 stops glpk with "glpkcc: param.msglev must be 0 ...", and at any level contains(sol.origStat, 'WARNING') stops with "First argument must be text", because the origStat of glpk is a number
%       EXPECTED: the search runs with glpk; the sections here use glpk only where no search with it is needed
%       LINES: 650, 1018, 1167
%
% Authors:
%     - Feature 20260914-204640-greedy-left-nullspace-conditioning, September 2026
%     - Coverage completed by feature 20261104-115314-test-coverage-100, 2026-11-04.
%     - LUSOL seed, pooled completion and MILP exchange: feature 20261115-192306-greedy-lusol-sparse-basis, 2026-11-16.
%
% Reference:
%     specs/20260914-204640-greedy-left-nullspace-conditioning/spec.md
%     research.md R3 records the derivation of the accuracy target asserted here.

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testGreedyExtremeRayBasis'));
cd(fileDir);

% require an LP solver; skip gracefully if none is available
solvers = prepareTest('needsLP', true);

% the greedy search draws random objectives, so an unseeded run is not reproducible
rng(20260914, 'twister');

% Tolerances.
%
% tolExact is for fixtures whose left nullspace is known by construction: the returned
% basis must reproduce it to machine precision, not merely to a feasibility tolerance.
tolExact = 1e-12;

% tolRankSpan is the span of RELATIVE rank tolerances over which the augmented matrix
% must report the same rank integer. Spanning three orders of magnitude is what makes
% the rank "unambiguous" rather than "unambiguous at one tolerance".
tolRankSpan = [1e-9, 1e-10, 1e-11, 1e-12];

param.printLevel = 0;
param.maxNewBasisTime = 60;
% The sections up to the LUSOL seed test the randomised search, so they run it as before feature
% 20261115-192306 (no LUSOL seed, no pooled completion, the sparsest-basis aim on); see withPreviousDefaults.
param = withPreviousDefaults(param);

% Fixtures with an exactly known non-negative left nullspace
%
% F1 -- square, 3 x 3. A closed cycle A -> B -> C -> A.
%       Left nullspace is spanned by [1 1 1]: the total pool is conserved.
F1.S = sparse([-1, 0, 1;
                1, -1, 0;
                0, 1, -1]);
F1.Lexact = [1, 1, 1];
F1.name = 'F1 square 3x3 cycle';

% F2 -- non-square, 3 x 2 (m ~= n). An open chain A -> B -> C.
F2.S = sparse([-1, 0;
                1, -1;
                0, 1]);
F2.Lexact = [1, 1, 1];
F2.name = 'F2 non-square 3x2 chain';

% F2b -- non-square, 4 x 2, with TWO independent conserved pools, so the left
%        nullspace has dimension 2 and the routine must find more than one ray.
F2b.S = sparse([-1, 0;
                 1, 0;
                 0, -1;
                 0, 1]);
F2b.Lexact = [1, 1, 0, 0;
              0, 0, 1, 1];
F2b.name = 'F2b two conserved pools 4x2';

% F3 -- EMPTY left nullspace, 2 x 3. Full row rank, so no non-zero vector x
%       satisfies x'*S = 0. An empty basis is the CORRECT answer here.
F3.S = sparse([-1, 1, 0;
                0, -1, 1]);
F3.Lexact = zeros(0, 2);
F3.name = 'F3 empty left nullspace 2x3';

fixtures = {F1, F2, F2b, F3};
for k = 1:numel(fixtures)
    fixtures{k}.SConsistentRxnBool = true(size(fixtures{k}.S, 2), 1);
end

% verify the fixtures really are what they claim to be, before using them to judge the
% routine under test -- a fixture asserted rather than checked is not evidence
for k = 1:numel(fixtures)
    f = fixtures{k};
    assert(isempty(f.Lexact) || norm(f.Lexact * f.S, inf) == 0, ...
        sprintf('%s: claimed exact left nullspace does not annihilate S', f.name));
    expectedNullity = size(f.S, 1) - rank(full(f.S));
    assert(size(f.Lexact, 1) == expectedNullity, ...
        sprintf('%s: claimed nullity %d disagrees with rank deficiency %d', ...
        f.name, size(f.Lexact, 1), expectedNullity));
end

% genome-scale case. ecoli_core ships with the test suite and depends on no git
% submodule content, which SC-011 requires of anything run in CI.
ecoli.model = getDistributedModel('ecoli_core_model.mat');
ecoliModel.S = ecoli.model.S;
ecoliModel.SConsistentRxnBool = true(size(ecoliModel.S, 2), 1);

for k = 1:length(solvers.LP)

    fprintf('   Testing greedyExtremeRayBasis using %s ... ', solvers.LP{k});

    solverOK = changeCobraSolver(solvers.LP{k}, 'LP', 0);

    if solverOK == 1

        % T018 / SC-001: exact fixtures, including m ~= n and an empty left nullspace
        for iF = 1:numel(fixtures)
            f = fixtures{iF};
            testModel = struct('S', f.S, 'SConsistentRxnBool', f.SConsistentRxnBool);
            [Zpos, Z, status] = greedyExtremeRayBasis(testModel, param);

            % FR-004: non-negativity is a hard requirement, asserted on the returned object
            assert(full(all(Zpos(:) >= 0)), ...
                sprintf('%s: Zpos has a negative entry', f.name));
            assert(status.nonNegative, ...
                sprintf('%s: status.nonNegative disagrees with the returned basis', f.name));

            % the returned basis must have the nullity the fixture is known to have
            assert(status.raysFound == size(f.Lexact, 1), ...
                sprintf('%s: found %d rays, expected exactly %d', ...
                f.name, status.raysFound, size(f.Lexact, 1)));

            if ~isempty(f.Lexact)
                % FR-003: every returned row annihilates S to the derived target,
                % verified on the RETURNED object
                assert(norm(Zpos * f.S, inf) < tolExact, ...
                    sprintf('%s: returned basis does not annihilate S', f.name));

                % and it must SPAN the known nullspace, not merely lie inside it
                assert(rank(full([Zpos; f.Lexact])) == size(f.Lexact, 1), ...
                    sprintf('%s: returned basis does not span the known left nullspace', f.name));
            else
                % FR-009: an empty left nullspace is the correct answer, not a failure
                assert(isempty(Zpos) || size(Zpos, 1) == 0, ...
                    sprintf('%s: expected an empty basis', f.name));
            end

            % FR-016: both residual forms are reported, never one instead of the other
            assert(isfield(status, 'residualAbsolute') && isfield(status, 'residualScaled'), ...
                sprintf('%s: status must report absolute AND scaled residual', f.name));
        end

        % T019 / SC-002: the augmented matrix has an unambiguous rank
        [L, ~, statusEcoli] = greedyExtremeRayBasis(ecoliModel, param);

        if statusEcoli.raysFound == statusEcoli.raysExpected

            S = ecoliModel.S;
            nMet = size(S, 1);

            % the augmented matrix a caller forms
            M = [S, -speye(nMet); sparse(size(L, 1), size(S, 2)), L];

            % structural rank when L spans the left nullspace
            structuralRank = size(M, 1) - size(L, 1);

            % rank by singular values, across a span of relative tolerances
            sM = svd(full(M));
            ranksAcrossSpan = arrayfun(@(t) sum(sM > t * sM(1)), tolRankSpan);

            % NOTE: agreement alone is NOT sufficient. A sufficiently wrong basis makes
            % every tolerance agree on the FULL rank. The rank must agree AT the
            % structurally expected value (research.md R3).
            assert(all(ranksAcrossSpan == structuralRank), ...
                sprintf(['augmented rank is ambiguous or wrong across the tolerance span: ' ...
                'got %s, expected %d everywhere'], mat2str(ranksAcrossSpan), structuralRank));

            % the same integer from an independent rank routine
            assert(getRankLUSOL(M) == structuralRank, ...
                sprintf('getRankLUSOL reports %d, expected %d', getRankLUSOL(M), structuralRank));

            % T020 / SC-003: the rank gap is genuinely restored
            % a nullspace basis of the augmented matrix must actually annihilate it
            [Znull, ~] = getNullSpace(M, 0);
            assert(norm(M * Znull, inf) < 1e-9, ...
                sprintf('nullspace basis of the augmented matrix has residual %g', ...
                norm(M * Znull, inf)));
        end

        % T021 / SC-014 / FR-019: the accuracy guard exercised against the failure it
        % guards, not only against success.
        %
        % A merely TINY positive target does not force the rejection path: on a
        % well-conditioned fixture the LP returns vertices whose residual is EXACTLY
        % zero, and zero passes any positive target. Measured: ecoli_core and several
        % deliberately ill-scaled fixtures all return residual 0 under both gurobi and
        % mosek. Which solver rounds, and on which fixture, is not something a test may
        % depend on.
        %
        % An IMPOSSIBLE (negative) target is therefore used, since param.feasTol may
        % only tighten (FR-015a). Every candidate must then be rejected, and the run
        % must still terminate on its budget rather than spin -- which is the
        % regression this guard protects: before the budget was moved to the top of the
        % search loop, a run that rejected every candidate never consulted it at all.
        impossibleParam = param;
        impossibleParam.feasTol = -1;
        impossibleParam.maxNewBasisTime = 5;
        [ZposStrict, ~, statusStrict] = greedyExtremeRayBasis(ecoliModel, impossibleParam);

        assert(statusStrict.acceptanceTarget < 0, ...
            'param.feasTol must be able to tighten acceptance below the derived target');
        assert(statusStrict.raysRejectedForAccuracy > 0, ...
            'an unreachable acceptance target must produce accuracy rejections');
        assert(statusStrict.raysFound == 0, ...
            'no ray can be accepted against an impossible target');
        assert(statusStrict.raysFound < statusStrict.raysExpected, ...
            'an unreachable acceptance target must not yield a complete basis');

        % FR-003a: a rejected candidate is dropped, never returned
        assert(full(all(ZposStrict(:) >= 0)), ...
            'Zpos must stay non-negative even when candidates are rejected');

        % the time budget must govern the rejection path too
        assert(statusStrict.elapsedTime < 10 * impossibleParam.maxNewBasisTime, ...
            'the time budget must bound a run that rejects every candidate');
        assert(statusStrict.timedOut, ...
            'a run that rejects every candidate must report that it timed out');

        % ---- User Story 3: an incomplete basis that admits it is incomplete ----
        %
        % T034 / SC-006 / FR-010. A basis preallocated to its expected height and
        % padded with all-zero rows reads as COMPLETE to any caller that tests only
        % size(Zpos, 1) -- which is exactly what the known downstream guards do. Zero
        % rows are also rank-deficient by construction, so they destroy the rank gap of
        % whatever the basis is spliced into.
        %
        % The impossible-target run above accepted nothing at all, so it is the
        % sharpest case: the expected height is non-zero while the rays found is zero.
        assert(size(ZposStrict, 1) == statusStrict.raysFound, ...
            sprintf(['FR-010: returned %d rows for %d rays actually accepted; the row ' ...
            'count must not overstate the basis'], size(ZposStrict, 1), statusStrict.raysFound));
        assert(statusStrict.raysExpected > statusStrict.raysFound, ...
            'this case must genuinely be incomplete for the assertion above to mean anything');
        assert(isempty(ZposStrict) || all(any(ZposStrict ~= 0, 2)), ...
            'FR-010: no all-zero placeholder row may be returned');
        assert(strcmp(statusStrict.outcome, 'incomplete'), ...
            'an incomplete basis must be reported as incomplete');

        % a caller that inspects ONLY the row count must not be able to mistake this
        % for a complete basis
        assert(size(ZposStrict, 1) ~= statusStrict.raysExpected, ...
            'the row count of an incomplete basis must differ from the expected count');

        % and the same property on a partially-complete run: force early termination
        % with a budget too short to finish, rather than one that finds nothing
        shortParam = param;
        shortParam.maxNewBasisTime = 0.05;
        shortParam.maxTime = 0.05;
        warnState = warning('off', 'greedyExtremeRayBasis:incompleteBasis');
        [ZposShort, ~, statusShort] = greedyExtremeRayBasis(ecoliModel, shortParam);
        warning(warnState);
        assert(size(ZposShort, 1) == statusShort.raysFound, ...
            'FR-010: row count must equal rays found on a time-terminated run too');
        assert(isempty(ZposShort) || all(any(ZposShort ~= 0, 2)), ...
            'FR-010: no all-zero row after early termination');
        if statusShort.raysFound < statusShort.raysExpected
            assert(strcmp(statusShort.outcome, 'incomplete'), ...
                'a time-terminated partial basis must report itself incomplete');
            assert(statusShort.raysExpectedIsEstimate, ...
                'raysExpected must be flagged an estimate, not ground truth');
        end

        % ---- User Story 2: Regime-B diagnosis on badly scaled input ----
        %
        % The badly scaled fixture pairs a conserved pool (rows 1-2, which give it a
        % left nullspace to find) with two nearly-parallel rows (3-4), whose near
        % dependence drives the smallest non-zero singular value of the operative
        % matrix below the measured regime boundary. Scaling a row does NOT achieve
        % this: it leaves the rank-2 subspace, and hence sigmaMinPlus, untouched.
        badlyScaledOf = @(g) sparse([-1, 0, 0;
                                      1, 0, 0;
                                      0, 1, 0;
                                      0, 1, g]);

        % T028 / SC-004: no basis of EITHER kind, no error raised, diagnosis populated
        illModel = struct('S', badlyScaledOf(1e-12), ...
            'SConsistentRxnBool', true(3, 1));
        warnState = warning('off', 'greedyExtremeRayBasis:badlyScaled');
        [ZposBad, ZBad, statusBad] = greedyExtremeRayBasis(illModel, param);
        warning(warnState);

        assert(strcmp(statusBad.outcome, 'badlyScaled'), ...
            sprintf('badly scaled input gave outcome ''%s''', statusBad.outcome));
        assert(isempty(ZposBad), 'FR-007: the non-negative basis must be withheld');
        assert(isempty(ZBad), 'FR-007: the sign-unrestricted basis must be withheld too');

        % FR-008: what is badly scaled, by how much, against what, and what to do
        assert(~isempty(statusBad.scalingQuantity), 'the diagnosis must name what is badly scaled');
        assert(isfinite(statusBad.scalingValue), 'the diagnosis must give the measured value');
        assert(isfinite(statusBad.scalingBoundary), 'the diagnosis must give the boundary violated');
        assert(statusBad.scalingValue < statusBad.scalingBoundary, ...
            'the reported value must actually violate the reported boundary');
        assert(~isempty(statusBad.scalingBoundaryBasis), ...
            'the boundary must say what it is derived from, so it can be re-derived');
        assert(~isempty(statusBad.recommendedRepair), 'the diagnosis must state the repair');

        % T029 / FR-017: a caller that suppresses ALL output is entitled to the same
        % information. Nothing above was read from the console.
        warnState = warning('off', 'all');
        quietParam = param;
        quietParam.printLevel = 0;
        [~, ~, statusQuiet] = greedyExtremeRayBasis(illModel, quietParam);
        warning(warnState);
        assert(strcmp(statusQuiet.outcome, 'badlyScaled') && ...
            ~isempty(statusQuiet.recommendedRepair) && isfinite(statusQuiet.scalingValue), ...
            'the diagnosis must be complete from the status alone, with output suppressed');

        % T030 / FR-019: the guard exercised on BOTH sides of the boundary, so it is
        % tested against a false positive as well as against the failure it guards
        wellModel = struct('S', badlyScaledOf(1), 'SConsistentRxnBool', true(3, 1));
        [ZposWell, ~, statusWell] = greedyExtremeRayBasis(wellModel, param);
        assert(strcmp(statusWell.regime, 'wellScaled'), ...
            'a well-conditioned matrix must not be classified as badly scaled');
        assert(~isempty(ZposWell), 'a well-scaled input must still yield a basis');
        assert(statusBad.scalingValue < statusWell.scalingValue, ...
            'the badly scaled fixture must actually be worse conditioned than the good one');

        % T031 / FR-009: the terminal outcomes are distinguishable from the status
        % alone. Four of the five are reachable today; 'missingField' is specified and
        % documented but is not yet produced -- that is US4 / FR-013, unimplemented.
        outcomesSeen = {statusEcoli.outcome, statusBad.outcome, statusStrict.outcome};
        for iF = 1:numel(fixtures)
            testModel = struct('S', fixtures{iF}.S, ...
                'SConsistentRxnBool', fixtures{iF}.SConsistentRxnBool);
            [~, ~, st] = greedyExtremeRayBasis(testModel, param);
            outcomesSeen{end+1} = st.outcome; %#ok<SAGROW>
        end
        assert(any(strcmp(outcomesSeen, 'complete')), 'the complete outcome must be reachable');
        assert(any(strcmp(outcomesSeen, 'emptyNullspace')), 'the emptyNullspace outcome must be reachable');
        assert(any(strcmp(outcomesSeen, 'badlyScaled')), 'the badlyScaled outcome must be reachable');
        assert(any(strcmp(outcomesSeen, 'incomplete')), 'the incomplete outcome must be reachable');
        assert(numel(unique(outcomesSeen)) >= 4, ...
            'the terminal outcomes must be distinguishable from one another');

        % every call carries a populated status, not only the failing ones
        assert(~isempty(statusEcoli.outcome) && ~isempty(statusEcoli.message) && ...
            islogical(statusEcoli.raysExpectedIsEstimate) && statusEcoli.raysExpectedIsEstimate, ...
            'status must be populated on every call, with raysExpected flagged an estimate');

        % ---- User Story 4: parameters and documentation that mean what they say ----

        % T038 / SC-015 / FR-013: the no-argument call that optimalExtremePoolDriver.m:121
        % makes must be DIAGNOSED, not crash on an undefined field.
        bareModel = struct('S', ecoliModel.S);        % deliberately no SConsistentRxnBool
        warnState = warning('off', 'greedyExtremeRayBasis:missingField');
        [ZposBare, ZBare, statusBare] = greedyExtremeRayBasis(bareModel);
        warning(warnState);
        assert(strcmp(statusBare.outcome, 'missingField'), ...
            sprintf('a model without SConsistentRxnBool gave outcome ''%s''', statusBare.outcome));
        assert(isempty(ZposBare) && isempty(ZBare), ...
            'no basis may be returned when a required field is missing');
        assert(strcmp(statusBare.missingFieldName, 'SConsistentRxnBool'), ...
            'the diagnosis must name the missing field');
        assert(~isempty(statusBare.howToObtain), ...
            'the diagnosis must say how to obtain the missing field');

        % T039 / FR-011, FR-012: each time budget governs what its documentation says,
        % and a caller supplying only the per-basis budget is not left with an
        % undefined total budget.
        budgetParam.printLevel = 0;
        budgetParam.maxNewBasisTime = 3;              % deliberately NOT setting maxTime
        budgetParam = withPreviousDefaults(budgetParam);
        warnState = warning('off', 'all');
        [~, ~, statusBudget] = greedyExtremeRayBasis(ecoliModel, budgetParam);
        warning(warnState);
        assert(isfinite(statusBudget.elapsedTime), ...
            'supplying only maxNewBasisTime must not leave the total budget undefined');
        assert(statusBudget.elapsedTime < 60, ...
            'the total budget must bound the run when only maxNewBasisTime was supplied');

        % a total budget shorter than the per-basis budget must be the binding one
        totalParam = param;
        totalParam.maxNewBasisTime = 600;
        totalParam.maxTime = 2;
        warnState = warning('off', 'all');
        [~, ~, statusTotal] = greedyExtremeRayBasis(illModel, totalParam);
        warning(warnState);
        assert(statusTotal.elapsedTime < 60, 'param.maxTime must bound the total run');

        % T041 / SC-013 / FR-020: the same contract in the RIGHT nullspace mode.
        % F2 is 3 x 2, so its right nullspace is empty while its left nullspace is not;
        % F2 transposed exercises the mirror case with a non-empty right nullspace.
        rightParam = param;
        rightParam.leftRight = 'right';
        rightModel = struct('S', F2.S', 'SConsistentRxnBool', true(size(F2.S', 2), 1));
        [ZposRight, ~, statusRight] = greedyExtremeRayBasis(rightModel, rightParam);
        assert(strcmp(statusRight.nullspaceSide, 'right'), ...
            'the status must record which nullspace was requested');
        assert(full(all(ZposRight(:) >= 0)), 'non-negativity must hold in right mode too');
        assert(isfield(statusRight, 'accuracyTarget') && isfinite(statusRight.accuracyTarget), ...
            'the accuracy target must be derived in right mode too');
        assert(~strcmp(statusRight.regime, 'notAssessed'), ...
            'the regime must be classified in right mode too');
        % right mode returns the transpose, so the basis multiplies on the other side
        assert(norm(rightModel.S * ZposRight, inf) < tolExact, ...
            'the right-nullspace basis must annihilate S from the right');

        % ---- Coverage feature: 20260915-082551-extreme-ray-coverage ----

        % T007 / SC-011: the paired-comparison instrumentation is INERT when off.
        % Measurement apparatus that perturbs what it measures is worthless, so this is
        % asserted rather than assumed.
        rng(20260915, 'twister');
        [Zoff, ~, statusOff] = greedyExtremeRayBasis(ecoliModel, param);
        instrParam = param;
        instrParam.compareSolvers = {};
        rng(20260915, 'twister');
        [Zempty, ~, statusEmpty] = greedyExtremeRayBasis(ecoliModel, instrParam);
        assert(isequal(Zoff, Zempty), ...
            'SC-011: an empty compareSolvers must give an identical basis');
        assert(statusOff.raysFound == statusEmpty.raysFound, ...
            'SC-011: an empty compareSolvers must give an identical ray count');
        assert(isempty(statusOff.pairedComparison), ...
            'SC-011: no paired record may be produced when the comparison is off');

        % T021 / SC-001 / FR-001: complete AND accurate in one call.
        %
        % Coverage is decided by the OBJECTIVE, not the solver: for a random objective
        % this LP has a unique optimum, so no solver setting can change which vertex is
        % returned. When random draws stall, the search aims the objective at the part
        % of the nullspace it has not yet spanned.
        assert(statusOff.raysFound == statusOff.raysExpected, ...
            sprintf('SC-001: found %d of %d rays', statusOff.raysFound, statusOff.raysExpected));
        assert(statusOff.residualAbsolute <= statusOff.accuracyTarget, ...
            'SC-001: the complete basis must also meet the derived accuracy target');
        assert(strcmp(statusOff.outcome, 'complete'), ...
            'SC-001: a complete accurate basis must be reported as complete');
        assert(full(all(Zoff(:) >= 0)), 'coverage must not be bought at the cost of non-negativity');

        % T022 / SC-002: the augmented matrix has one unambiguous rank
        Scov = ecoliModel.S;
        nMetCov = size(Scov, 1);
        Mcov = [Scov, -speye(nMetCov); sparse(size(Zoff, 1), size(Scov, 2)), Zoff];
        structuralRankCov = size(Mcov, 1) - size(Zoff, 1);
        sCov = svd(full(Mcov));
        ranksCov = arrayfun(@(t) sum(sCov > t * sCov(1)), tolRankSpan);
        assert(all(ranksCov == structuralRankCov), ...
            sprintf('SC-002: augmented rank %s, expected %d everywhere', ...
            mat2str(ranksCov), structuralRankCov));

        % T028 / SC-005 / FR-005, FR-006: a STRUCTURAL shortfall is reported as such,
        % against the ATTAINABLE dimension rather than the nullity.
        %
        % G1 is stoichiometrically inconsistent by construction: one reaction creates
        % mass from nothing, so its left-nullspace direction needs opposite signs and is
        % unreachable with non-negative weights. No amount of searching can find it.
        G1.S = sparse([1, -1;
                       1, 0;
                       0, 1]);
        G1.SConsistentRxnBool = true(size(G1.S, 2), 1);
        warnState = warning('off', 'all');
        [ZG1, ~, statusG1] = greedyExtremeRayBasis(G1, param);
        warning(warnState);
        assert(full(all(ZG1(:) >= 0)), 'non-negativity must hold on the inconsistent fixture');
        assert(any(strcmp(statusG1.shortfallKind, {'none', 'sampling', 'structural', 'notAssessed'})), ...
            'shortfallKind must be one of the four defined values');
        if statusG1.raysFound < statusG1.raysExpected
            assert(strcmp(statusG1.shortfallKind, 'structural'), ...
                sprintf(['FR-005: a stoichiometrically inconsistent input must give a ' ...
                'structural shortfall, got ''%s'''], statusG1.shortfallKind));
            assert(statusG1.attainableDimension <= statusG1.raysExpected, ...
                'FR-006: the attainable dimension may not exceed the nullity');
            assert(statusG1.attainableDimensionAssessed, ...
                'FR-006: a structural verdict must be assessed, not assumed');
        end

        % T029 / SC-005: a SAMPLING shortfall is classified distinctly from a structural
        % one. Forced by an impossible accuracy target on an input whose directions ARE
        % all reachable, so nothing is accepted although nothing is unreachable. F1 is
        % used rather than ecoli_core: ecoli_core's full S carries exchange reactions, so
        % it has no strictly positive conservation vector, and it makes a poor probe of
        % the sampling case.
        samplingModel = struct('S', F1.S, 'SConsistentRxnBool', true(size(F1.S, 2), 1));
        samplingParam = param;
        samplingParam.feasTol = -1;
        samplingParam.maxNewBasisTime = 5;
        warnState = warning('off', 'all');
        [~, ~, statusSampling] = greedyExtremeRayBasis(samplingModel, samplingParam);
        warning(warnState);
        assert(statusSampling.raysFound < statusSampling.raysExpected, ...
            'this case must genuinely fall short for the classification to mean anything');
        assert(strcmp(statusSampling.shortfallKind, 'sampling'), ...
            sprintf(['FR-005: a consistent input must give a sampling shortfall, ' ...
            'got ''%s'''], statusSampling.shortfallKind));
        assert(~strcmp(statusSampling.shortfallKind, statusG1.shortfallKind) || ...
            statusG1.raysFound == statusG1.raysExpected, ...
            'FR-005: sampling and structural shortfalls must be distinguishable');

        % ---- Stall feature: 20261003-132730-greedy-recon3d-stall ----

        % T007 / US1 / FR-001, FR-002, FR-003: a ray is judged, and returned, as the
        % solver computed it, not after findExtremePool zeroes its entries below
        % 10*feasTol. On Recon3D that truncation turned exact vertices (residual
        % <= 3e-16) into rejected ones (~1.6e-4), and the search stalled at 237 of 251.
        %
        % ecoli_core does not exhibit it as shipped: its rays have no entries that
        % small. Rescaling one conserved metabolite's row is a change of units: it
        % divides that metabolite's entry in every conservation vector by the same
        % factor and leaves the nullspace structure intact, which reproduces the
        % mechanism. Measured before the fix: 7 of 11 rays, 1814 accuracy rejections.
        [~, ~, ~, ~, ~, ~, ecoliConsistent] = findStoichConsistentSubset(ecoli.model, 0, 0);
        Sinternal = ecoliConsistent.S(:, ecoliConsistent.SConsistentRxnBool);
        linearLeftBasis = getNullSpace(Sinternal', 0);
        % the metabolite present in the most nullspace directions, chosen
        % programmatically so the test does not depend on a metabolite name
        [~, iRescaled] = max(sum(abs(linearLeftBasis) > 1e-9, 1));
        Srescaled = Sinternal;
        Srescaled(iRescaled, :) = Srescaled(iRescaled, :)*2e5;
        rescaledModel = struct('S', Srescaled, 'SConsistentRxnBool', true(size(Srescaled, 2), 1));
        rescaledParam = param;
        rescaledParam.internalStoichiometriMatrixLeftNullspace = 1;
        rescaledParam.maxTime = 60;
        rng(20261003, 'twister');
        warnState = warning('off', 'greedyExtremeRayBasis:incompleteBasis');
        [ZposRescaled, ~, statusRescaled] = greedyExtremeRayBasis(rescaledModel, rescaledParam);
        warning(warnState);
        assert(strcmp(statusRescaled.regime, 'wellScaled'), ...
            'the rescaled fixture must stay well scaled, or it tests the wrong regime');
        assert(strcmp(statusRescaled.outcome, 'complete'), ...
            sprintf(['FR-001: rescaled ecoli_core gave %d of %d rays (%s), with %d ' ...
            'accuracy rejections'], statusRescaled.raysFound, statusRescaled.raysExpected, ...
            statusRescaled.outcome, statusRescaled.raysRejectedForAccuracy));
        assert(statusRescaled.raysRejectedForAccuracy == 0, ...
            sprintf(['FR-002: %d exact rays were rejected for accuracy; post-solve ' ...
            'processing must not manufacture accuracy failures'], ...
            statusRescaled.raysRejectedForAccuracy));
        assert(all(full(max(abs(ZposRescaled*Srescaled), [], 2)) <= statusRescaled.acceptanceTarget), ...
            'FR-016: every returned row must meet the acceptance target');
        assert(full(min(ZposRescaled(:))) >= 0, 'FR-003: non-negativity is exact');
        assert(any(ZposRescaled(:) > 0 & ZposRescaled(:) < 1e-5), ...
            ['the fixture must contain the legitimately tiny entries that truncation ' ...
            'used to destroy, or it does not test FR-002']);

        % the same in the right-nullspace mode (spec edge case: identical behaviour)
        rightRescaledParam = rescaledParam;
        rightRescaledParam.leftRight = 'right';
        rightRescaledParam.internalStoichiometriMatrixLeftNullspace = 0;
        rightRescaledModel = struct('S', Srescaled', 'SConsistentRxnBool', true(size(Srescaled, 1), 1));
        rng(20261003, 'twister');
        warnState = warning('off', 'greedyExtremeRayBasis:incompleteBasis');
        [ZposRightRescaled, ~, statusRightRescaled] = greedyExtremeRayBasis(rightRescaledModel, rightRescaledParam);
        warning(warnState);
        assert(strcmp(statusRightRescaled.outcome, 'complete') && ...
            statusRightRescaled.raysFound == statusRescaled.raysFound && ...
            statusRightRescaled.raysRejectedForAccuracy == 0, ...
            sprintf('right mode must behave identically: %d of %d rays, %d accuracy rejections', ...
            statusRightRescaled.raysFound, statusRightRescaled.raysExpected, ...
            statusRightRescaled.raysRejectedForAccuracy));
        assert(all(full(max(abs(rightRescaledModel.S*ZposRightRescaled), [], 1)) <= ...
            statusRightRescaled.acceptanceTarget), ...
            'right mode: every returned column must meet the acceptance target');

        % T008 / US1 / FR-004: an accuracy rejection counts toward the stall
        % detection, so a run of them escalates exactly as a run of dependence failures
        % does. Before the fix the targeted objective could never fire on accuracy
        % failures (Recon3D: nTargetedObjectives = 0 after 884 rejections).
        assert(isfield(statusStrict, 'nStallEscalations') && statusStrict.nStallEscalations > 0, ...
            'FR-004: a run that rejects every candidate for accuracy must escalate');
        assert(isfield(statusRescaled, 'nStallEscalations') && ...
            statusRescaled.nStallEscalations >= 0 && ...
            statusRescaled.nStallEscalations == round(statusRescaled.nStallEscalations), ...
            'nStallEscalations must be a non-negative count on a complete run');
        % the field exists on every return path
        emptyModel = struct('S', ecoliModel.S, 'SConsistentRxnBool', false(size(ecoliModel.S, 2), 1));
        [~, ~, statusEmptyPath] = greedyExtremeRayBasis(emptyModel, param);
        assert(strcmp(statusEmptyPath.outcome, 'emptyNullspace'), ...
            'no consistent reaction must take the emptyNullspace early return');
        for earlyStatus = {statusBad, statusBare, statusEmptyPath}
            assert(isfield(earlyStatus{1}, 'nStallEscalations') && ...
                earlyStatus{1}.nStallEscalations == 0, ...
                sprintf('the ''%s'' return must carry nStallEscalations = 0', earlyStatus{1}.outcome));
        end

        % T015 / US2 / FR-008, FR-009: the attainable dimension is the dimension of
        % the subspace reachable with non-negative weights, which needs the MAXIMAL
        % support of the non-negative cone. Maximising sum(y) with y <= 1 does not
        % give it. F4's cone has extreme rays (1,1,0) and (0,2,1); that LP prefers
        % (1,1,0) (sum 2 beats 1.5), so it excluded metabolite 3, which is reachable,
        % and reported 1 instead of 2. On Recon3D the same defect reported 237 of 251
        % and a false 'structural' verdict.
        F4 = struct('S', sparse([1; -1; 2]), 'SConsistentRxnBool', true);
        shortfallParam = param;
        shortfallParam.feasTol = -1;              % forces a shortfall, so it is classified
        shortfallParam.maxNewBasisTime = 2;
        shortfallParam.maxTime = 2;
        warnState = warning('off', 'greedyExtremeRayBasis:incompleteBasis');
        [~, ~, statusF4] = greedyExtremeRayBasis(F4, shortfallParam);
        warning(warnState);
        assert(statusF4.raysFound < statusF4.raysExpected, ...
            'F4 must genuinely fall short for its classification to mean anything');
        assert(statusF4.attainableDimensionAssessed, 'FR-008: the attainable dimension must be assessed');
        assert(statusF4.attainableDimension == 2 && statusF4.raysExpected == 2, ...
            sprintf(['FR-008: F4''s whole nullspace is reachable with non-negative ' ...
            'weights, so the attainable dimension is 2, got %d'], statusF4.attainableDimension));
        assert(strcmp(statusF4.shortfallKind, 'sampling'), ...
            sprintf('FR-008: F4''s shortfall is sampling, got ''%s''', statusF4.shortfallKind));
        % FR-009: an input whose direction needs opposite signs still reads structural,
        % now with its true attainable dimension
        if statusG1.raysFound < statusG1.raysExpected
            assert(statusG1.attainableDimension == 0, ...
                sprintf(['FR-009: no non-negative vector annihilates G1, so its ' ...
                'attainable dimension is 0, got %d'], statusG1.attainableDimension));
        end

        % T018 / US3 / FR-006, FR-007: the size ceiling for the dense spectrum is a
        % parameter, and its cost is reported. Recon3D's operative matrix (5.09e7
        % elements) sat just above the old hard-coded 5e7, which silently replaced the
        % derived target with a 13-times stricter fallback and left the regime
        % unassessed. A small matrix exercises both sides of the ceiling.
        assert(isfield(statusRescaled, 'spectrumTime') && statusRescaled.accuracyTargetDerived && ...
            statusRescaled.spectrumTime >= 0, ...
            'FR-006: the default ceiling must derive the target and report the spectrum cost');
        fallbackParam = rescaledParam;
        fallbackParam.maxElementsForSpectrum = 1;
        rng(20261003, 'twister');
        warnState = warning('off', 'greedyExtremeRayBasis:incompleteBasis');
        [ZposFallback, ~, statusFallback] = greedyExtremeRayBasis(rescaledModel, fallbackParam);
        warning(warnState);
        assert(~statusFallback.accuracyTargetDerived && strcmp(statusFallback.regime, 'notAssessed'), ...
            'FR-007: above the ceiling the documented fallback must apply and say so');
        assert(statusFallback.spectrumTime == 0, 'no spectrum cost may be reported when none was incurred');
        assert(~isempty(ZposFallback) && ...
            all(full(max(abs(ZposFallback*Srescaled), [], 2)) <= statusFallback.acceptanceTarget), ...
            'FR-007: the fallback must still return a basis that meets its own target');
        % the field exists on every return path
        for earlyStatus = {statusBad, statusBare, statusEmptyPath}
            assert(isfield(earlyStatus{1}, 'spectrumTime') && earlyStatus{1}.spectrumTime >= 0, ...
                sprintf('the ''%s'' return must carry spectrumTime', earlyStatus{1}.outcome));
        end

        % Feature 20261025-235131 FR-011: the supplied-basis partition, raysAdded,
        % nSignRetries and nLPSolves are reported on EVERY return path. Without a supplied
        % basis nothing is supplied, kept, dependent or rejected, and every ray is added.
        newCountFields = {'initialBasisSupplied', 'initialBasisKept', ...
            'initialBasisDependent', 'initialBasisRejected', 'nSignRetries'};
        newIndexFields = {'initialBasisKeptIndex', 'initialBasisDependentIndex', ...
            'initialBasisRejectedIndex', 'initialBasisRejectedReason'};
        for anyStatus = {statusEcoli, statusBad, statusBare, statusEmptyPath}
            thisStatus = anyStatus{1};
            for iField = 1:numel(newCountFields)
                assert(isfield(thisStatus, newCountFields{iField}) && ...
                    thisStatus.(newCountFields{iField}) == 0, ...
                    sprintf('the ''%s'' return must report %s = 0 without a supplied basis', ...
                    thisStatus.outcome, newCountFields{iField}));
            end
            for iField = 1:numel(newIndexFields)
                assert(isfield(thisStatus, newIndexFields{iField}) && ...
                    isempty(thisStatus.(newIndexFields{iField})), ...
                    sprintf('the ''%s'' return must report an empty %s without a supplied basis', ...
                    thisStatus.outcome, newIndexFields{iField}));
            end
            assert(isfield(thisStatus, 'raysAdded') && thisStatus.raysAdded == thisStatus.raysFound, ...
                sprintf('the ''%s'' return must report raysAdded == raysFound', thisStatus.outcome));
            assert(isfield(thisStatus, 'nLPSolves') && thisStatus.nLPSolves >= thisStatus.raysFound, ...
                sprintf('the ''%s'' return must count at least one LP per ray found', thisStatus.outcome));
        end
        for earlyStatus = {statusBad, statusBare, statusEmptyPath}
            assert(earlyStatus{1}.nLPSolves == 0, ...
                sprintf('the ''%s'' return solves no LP', earlyStatus{1}.outcome));
        end

        % FR-015 / SC-010: the historical two-output call still works unmodified
        [ZposTwo, ZTwo] = greedyExtremeRayBasis(ecoliModel, param);
        assert(full(all(ZposTwo(:) >= 0)), 'two-output call must still return a valid basis');
        assert(~isempty(ZTwo), 'two-output call must still return the linear basis');

        fprintf('Done.\n');
    end
end

% Feature 20261025-235131: complete a SUPPLIED partial non-negative basis
% (param.initialBasis), as in Proposition prop:mr:left-basis of the moietyRank
% manuscript. Fixtures are internal stoichiometric matrices with species as rows. Rays
% are compared up to positive scaling, in exact rational form.
%
% Fixtures 1 and 3 are complete from the supplied basis alone, so they solve no LP and
% run with whatever solver the session has. Fixture 2 and the rejection case need LP
% vertices, so they run once per vertex-returning solver that is available.
fprintf('   Testing greedyExtremeRayBasis with a supplied initial basis ... \n');
rng(20261025, 'twister');
vertexSolvers = intersect({'gurobi', 'ibm_cplex', 'glpk'}, solvers.LP, 'stable');
basisModel = @(N) struct('S', sparse(N), 'SConsistentRxnBool', true(size(N, 2), 1));
% a non-negative ray scaled so that its smallest non-zero entry is 1
scaledRay = @(r) full(r(:)')/min(full(r(r > 0)));
isIntegerRay = @(r) all(abs(r - round(r)) < 1e-9);
ibParam = struct('printLevel', 0, 'maxNewBasisTime', 60, 'solver', '');
ibParam = withPreviousDefaults(ibParam);

% fixture 1, the dimer: N = [-1 0 2; 1 -2 0; 0 1 -1], rank 2, nullity 1. The supplied
% conserved moiety vector already spans the left nullspace, so nothing is searched.
N1 = [-1 0 2; 1 -2 0; 0 1 -1];
ibParam.initialBasis = [1 1 2];
[Zpos, ~, status] = greedyExtremeRayBasis(basisModel(N1), ibParam);
assert(isequal(full(Zpos), [1 1 2]), 'F1: the supplied vector must be returned unchanged');
assert(strcmp(status.outcome, 'complete') && status.raysAdded == 0 && ...
    status.nLPSolves == 0, 'F1: complete immediately, 0 rays added, no LP solved');
assert(isequal(status.initialBasisKeptIndex, 1) && status.initialBasisSupplied == 1, ...
    'F1: the supplied vector must be reported as kept');

% an all-zero supplied vector adds no rank, so it is reported as dependent
ibParam.initialBasis = [0 0 0; 1 1 2];
[Zpos, ~, status] = greedyExtremeRayBasis(basisModel(N1), ibParam);
assert(isequal(full(Zpos), [1 1 2]) && isequal(status.initialBasisDependentIndex, 1) && ...
    isequal(status.initialBasisKeptIndex, 2), 'F1: an all-zero row must be reported dependent');

% fixture 3, exchange with transport: rank 5, nullity 3. Rows 1-3 are independent and
% row 4 = row 2 + row 3 - row 1 is a dependent conserved moiety vector.
N3 = [-1 0 0 0 1 0; -1 0 0 0 0 1; 1 -1 0 0 0 0; 1 0 -1 0 0 0;
    0 0 0 1 -1 0; 0 0 0 1 0 -1; 0 1 0 -1 0 0; 0 0 1 -1 0 0];
B3 = [1 0 1 0 1 0 1 0; 1 0 0 1 1 0 0 1; 0 1 1 0 0 1 1 0; 0 1 0 1 0 1 0 1];
ibParam.initialBasis = B3;
[Zpos, ~, status] = greedyExtremeRayBasis(basisModel(N3), ibParam);
assert(isequal(status.initialBasisKeptIndex, [1 2 3]) && ...
    isequal(status.initialBasisDependentIndex, 4) && status.initialBasisRejected == 0, ...
    'F3: rows 1-3 must be kept and row 4 reported dependent');
assert(isequal(full(Zpos), B3(1:3, :)), 'F3: the kept rows must be returned unchanged');
assert(strcmp(status.outcome, 'complete') && status.raysAdded == 0 && status.nLPSolves == 0, ...
    'F3: complete with 0 rays added and no LP solved');

% a supplied basis of the wrong length is an error naming the expected size
ibParam.initialBasis = [1 1];
assert(verifyCobraFunctionError('greedyExtremeRayBasis', ...
    'inputs', {basisModel(N1), ibParam}), 'a wrongly sized initialBasis must be an error');

% fixture 2, coupled antiport, species (Xe, Xp, Xc, Yc, Ye, Yp): rank 3, nullity 3. The
% two conserved moieties do not span the left nullspace, so exactly one ray, which is
% not a moiety, must be added: the cytosolic total or the outer total.
N2 = [-1 1 0 0; 0 -1 1 0; 1 0 -1 0; -1 0 1 0; 1 0 0 -1; 0 0 -1 1];
L0 = [1 1 1 0 0 0; 0 0 0 1 1 1];
for k = 1:numel(vertexSolvers)
    vParam = ibParam;
    vParam.solver = vertexSolvers{k};
    vParam.initialBasis = L0;
    rng(20261025, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(basisModel(N2), vParam);
    assert(isequal(full(Zpos(1:2, :)), L0), ...
        sprintf('F2 (%s): the first two rows must equal L0 exactly', vertexSolvers{k}));
    assert(strcmp(status.outcome, 'complete') && status.raysAdded == 1 && ...
        size(Zpos, 1) == 3, sprintf('F2 (%s): exactly one ray must be added', vertexSolvers{k}));
    added = scaledRay(Zpos(3, :));
    assert(isIntegerRay(added) && (isequal(round(added), [0 0 1 1 0 0]) || ...
        isequal(round(added), [1 1 0 0 1 1])), ...
        sprintf('F2 (%s): the added ray must be the cytosolic or the outer total', vertexSolvers{k}));
    assert(full(all(Zpos(:) >= 0)) && ...
        all(full(max(abs(Zpos*N2), [], 2)) <= status.acceptanceTarget) && ...
        rank(full(Zpos)) == status.raysFound, ...
        sprintf('F2 (%s): every row must be non-negative, accurate and independent', vertexSolvers{k}));

    % rejection: row 3 has one entry of -1e-20, so only the exact sign rule rejects it,
    % and row 4 is not in the left nullspace, so it fails the accuracy target
    vParam.initialBasis = [L0; 1 1 1 -1e-20 0 0; 1 0 0 0 0 0];
    rng(20261025, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(basisModel(N2), vParam);
    assert(isequal(status.initialBasisRejectedIndex, [3 4]) && ...
        isequal(status.initialBasisRejectedReason, {'negative', 'accuracy'}), ...
        sprintf('F2 (%s): rows 3 and 4 must be rejected as negative and inaccurate', vertexSolvers{k}));
    assert(isequal(status.initialBasisKeptIndex, [1 2]) && isequal(full(Zpos(1:2, :)), L0) && ...
        strcmp(status.outcome, 'complete') && status.raysAdded == 1, ...
        sprintf('F2 (%s): a rejected vector must not be returned', vertexSolvers{k}));
end
% fixture 4, sign recovery: S = [1; -1; 0], whose left-nullspace cone has the extreme
% rays (1,1,0) and (0,0,1). With (1,1,0) supplied, the targeted direction g is
% proportional to (0,0,1). Maximising -g returns (1/2,1/2,0), which is dependent, so the
% search must re-solve with +g and recover (0,0,1). The test hook forces the targeted
% objective on the first draw and the wrong sign first; without it a random objective
% finds (0,0,1) about half the time and the targeted step is never reached.
S4 = [1; -1; 0];
for k = 1:numel(vertexSolvers)
    vParam = ibParam;
    vParam.solver = vertexSolvers{k};
    vParam.initialBasis = [1 1 0];
    vParam.testHook = struct('targetedSignFirst', -1, 'forceTargeted', true);
    rng(20261025, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(basisModel(S4), vParam);
    assert(isequal(full(Zpos(1, :)), [1 1 0]) && strcmp(status.outcome, 'complete') && ...
        status.raysAdded == 1, sprintf('F4 (%s): the missing ray must be added', vertexSolvers{k}));
    assert(isequal(round(scaledRay(Zpos(2, :))), [0 0 1]) && isIntegerRay(scaledRay(Zpos(2, :))), ...
        sprintf('F4 (%s): the added ray must be (0,0,1)', vertexSolvers{k}));
    assert(status.nSignRetries == 1 && status.nLPSolves == 2 && ...
        status.nTargetedObjectives == 1 && status.raysRejectedForDependence == 1, ...
        sprintf(['F4 (%s): the wrong-sign vertex must be dropped as dependent and ' ...
        'recovered by one retry with the opposite sign'], vertexSolvers{k}));

    % control: the right sign first needs no retry
    vParam.testHook.targetedSignFirst = 1;
    rng(20261025, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(basisModel(S4), vParam);
    assert(isequal(round(scaledRay(Zpos(2, :))), [0 0 1]) && status.nSignRetries == 0 && ...
        status.nLPSolves == 1, sprintf('F4 (%s): the right sign must need no retry', vertexSolvers{k}));
end
if isempty(vertexSolvers)
    fprintf('   no vertex-returning LP solver available; fixtures 2 and 4 skipped.\n');
end

% The same fixtures in RIGHT-nullspace mode, posed on the transposed matrix with the
% supplied basis given one candidate per COLUMN, as the right-mode Zpos is returned.
rightIbParam = ibParam;
rightIbParam.leftRight = 'right';
rightIbParam.initialBasis = [1 1 2]';
[ZposR, ~, statusR] = greedyExtremeRayBasis(basisModel(N1'), rightIbParam);
assert(isequal(full(ZposR), [1 1 2]') && strcmp(statusR.outcome, 'complete') && ...
    statusR.nLPSolves == 0, 'F1 right: the supplied column must be returned unchanged');
rightIbParam.initialBasis = B3';
[ZposR, ~, statusR] = greedyExtremeRayBasis(basisModel(N3'), rightIbParam);
assert(isequal(full(ZposR), B3(1:3, :)') && isequal(statusR.initialBasisKeptIndex, [1 2 3]) && ...
    isequal(statusR.initialBasisDependentIndex, 4) && strcmp(statusR.outcome, 'complete') && ...
    statusR.nLPSolves == 0, 'F3 right: columns 1-3 kept, column 4 dependent, nothing searched');
% a k x n basis in right mode has the wrong orientation
rightIbParam.initialBasis = B3;
assert(verifyCobraFunctionError('greedyExtremeRayBasis', ...
    'inputs', {basisModel(N3'), rightIbParam}), ...
    'a right-mode initialBasis must have one candidate per column');
for k = 1:numel(vertexSolvers)
    vParam = rightIbParam;
    vParam.solver = vertexSolvers{k};
    vParam.initialBasis = L0';
    rng(20261025, 'twister');
    [ZposR, ~, statusR] = greedyExtremeRayBasis(basisModel(N2'), vParam);
    added = scaledRay(ZposR(:, 3));
    assert(isequal(full(ZposR(:, 1:2)), L0') && strcmp(statusR.outcome, 'complete') && ...
        statusR.raysAdded == 1 && size(ZposR, 2) == 3 && isIntegerRay(added) && ...
        (isequal(round(added), [0 0 1 1 0 0]) || isequal(round(added), [1 1 0 0 1 1])), ...
        sprintf('F2 right (%s): L0'' kept and one valid ray added', vertexSolvers{k}));
end
fprintf('Done.\n');

%% Input handling of the solver: mosek is refused, others are switched to and restored
assert(verifyCobraFunctionError('greedyExtremeRayBasis', 'inputs', {struct('S', F1.S), ...
    struct('solver', 'mosek')}, 'testMessage', ...
    'needs an LP solver that returns exact VERTICES, e.g., gurobi'));

cycleModel = basisModel(F1.S);
quietParam = struct('printLevel', 0, 'maxNewBasisTime', 60);
quietParam = withPreviousDefaults(quietParam);
% prepareTest lists the solvers of its own default; these two are the vertex solvers that matter here
workingSolvers = {};
for candidate = {'gurobi', 'glpk'}
    if changeCobraSolver(candidate{1}, 'LP', 0)
        workingSolvers{end + 1} = candidate{1}; %#ok<SAGROW>
    end
end
if numel(workingSolvers) == 2
    % a nominated solver is used for the call, and the session's solver comes back
    % (the session is on glpk and solves nothing itself, see the known defect)
    changeCobraSolver(workingSolvers{2}, 'LP', 0);
    switchParam = quietParam;
    switchParam.solver = workingSolvers{1};
    [~, ~, status] = greedyExtremeRayBasis(cycleModel, switchParam);
    assert(strcmp(status.outcome, 'complete') && status.solverChanged && ...
        strcmp(status.solverUsed, workingSolvers{1}), 'The nominated solver must be used.');
    assert(strcmp(CobraSolverState.getSolver('LP'), workingSolvers{2}), 'The solver of the session must come back.');

    % a nominated solver that is not installed: the next vertex solver is used, and that is printed
    unavailableSolver = '';
    for candidate = {'tomlab_cplex', 'cplexlp', 'cplex_direct', 'lp_solve'}
        if ~changeCobraSolver(candidate{1}, 'LP', 0)
            unavailableSolver = candidate{1};
            break
        end
    end
    changeCobraSolver('gurobi', 'LP', 0);
    if ~isempty(unavailableSolver)
        % (the basis supplied is complete: glpk has nothing to solve, see the known defect)
        missingParam = struct('printLevel', 1, 'solver', unavailableSolver, 'initialBasis', [1 1 1]);
        missingParam = withPreviousDefaults(missingParam);
        consoleText = evalc('[~, ~, status] = greedyExtremeRayBasis(cycleModel, missingParam);');
        assert(strcmp(status.solverUsed, 'glpk') && status.solverChanged, ...
            'The first vertex solver other than the current one must be used.');
        assert(contains(consoleText, [unavailableSolver ' is not available; using glpk instead.']), ...
            'The change of solver must be printed.');
        assert(strcmp(CobraSolverState.getSolver('LP'), 'gurobi'), 'The solver of the session must come back.');
    end
end
if ~isempty(workingSolvers)
    changeCobraSolver(workingSolvers{1}, 'LP', 0);
end

%% The stoichiometrically consistent subset is computed when it is asked for and missing
internalParam = quietParam;
internalParam.internalStoichiometriMatrixLeftNullspace = 1;
[Zpos, ~, status] = greedyExtremeRayBasis(ecoli.model, internalParam);
assert(strcmp(status.outcome, 'complete') && size(Zpos, 2) == size(ecoli.model.S, 1), ...
    'The consistent subset must be computed by the routine.');

%% Printing: a complete basis, a completed supplied basis, and an incomplete basis
printParam = struct('printLevel', 1, 'maxNewBasisTime', 60);
printParam = withPreviousDefaults(printParam);
consoleText = evalc('[Zpos, ~, status] = greedyExtremeRayBasis(cycleModel, printParam);');
assert(strcmp(status.outcome, 'complete'), 'The basis of a closed cycle must be complete.');
assert(contains(consoleText, '1 extreme rays. Basis complete.') && contains(consoleText, 'Hit fraction') && ...
    contains(consoleText, 'accuracy target') && contains(consoleText, '|| S''*Zpos||_inf'), ...
    'A complete basis must be reported.');
printParam.initialBasis = [1 1 1];
consoleText = evalc('greedyExtremeRayBasis(cycleModel, printParam);');
assert(contains(consoleText, 'Supplied basis: 1 supplied, 1 kept, 0 dependent, 0 rejected; 0 rays added.'), ...
    'The supplied basis must be reported.');
printParam = rmfield(printParam, 'initialBasis');
printParam.maxTime = -1;                    % the budget is spent before the first solve
consoleText = evalc('[Zpos, ~, status] = greedyExtremeRayBasis(cycleModel, printParam);');
assert(status.timedOut && strcmp(status.outcome, 'incomplete') && strcmp(status.terminationReason, 'timeBudget'), ...
    'A spent time budget must be the reason of an incomplete basis.');
assert(contains(consoleText, 'exhausted param.maxTime') && contains(consoleText, '0 extreme rays computed.') && ...
    contains(consoleText, 'extreme rays required. Basis incomplete.'), 'An incomplete basis must be reported.');

%% A search that stalls: the rays above its structural limit are not found, and it restarts
% x1 + x2 = 0 forces both to zero, so only e3 and e4 are non-negative rays of a nullity of three
if ~isempty(vertexSolvers)
    stallModel = basisModel([1; 1; 0; 0]);
    stallParam = struct('printLevel', 3, 'maxNewBasisTime', 0.3, 'maxTime', 1.5);
    stallParam = withPreviousDefaults(stallParam);
    rng(20261104, 'twister');
    consoleText = evalc('[Zpos, ~, status] = greedyExtremeRayBasis(stallModel, stallParam);');
    assert(status.nRestarts >= 1 && status.timedOut && strcmp(status.shortfallKind, 'structural'), ...
        'The search must restart until its budget ends, on a structural shortfall.');
    assert(status.raysFound == 2 && status.attainableDimension == 2 && strcmp(status.terminationReason, 'timeBudget'), ...
        'The two reachable rays must be kept.');
    assert(contains(consoleText, 'no new basis vector within 0.3 s') && ...
        contains(consoleText, 'Linearly dependent pool vector discarded') && ...
        contains(consoleText, '2 of 3 linearly independent kernel rays'), 'The stall must be reported.');

    % the supplied vectors survive a restart
    stallParam = struct('printLevel', 0, 'maxNewBasisTime', 0.2, 'maxTime', 0.6, 'initialBasis', [0 0 1 0]);
    stallParam = withPreviousDefaults(stallParam);
    [Zpos, ~, status] = greedyExtremeRayBasis(stallModel, stallParam);
    assert(status.nRestarts >= 1 && isequal(full(Zpos(1, :)), [0 0 1 0]) && status.initialBasisKept == 1, ...
        'A restart must keep the supplied vector.');

    % the sign retry is printed
    retryParam = struct('printLevel', 3, 'maxNewBasisTime', 60, 'solver', '', 'initialBasis', [1 1 0]);
    retryParam = withPreviousDefaults(retryParam);
    retryParam.testHook = struct('targetedSignFirst', -1, 'forceTargeted', true);
    consoleText = evalc('[~, ~, status] = greedyExtremeRayBasis(basisModel(S4), retryParam);');
    assert(status.nSignRetries == 1 && contains(consoleText, 're-solving with the opposite sign.'), ...
        'The retry with the opposite sign must be reported.');
end

%% Kept supplied vectors can exceed the nullity, when two floating point rank decisions disagree
% 1e-12 is within the accuracy target eps*1e4, so [0 1] is accepted, while the rank of S is two;
% only the fallback target (matrix above the spectrum ceiling) has this regime not assessed
keptParam = struct('printLevel', 0, 'maxElementsForSpectrum', 0, 'initialBasis', [0 1], 'solver', '');
keptParam = withPreviousDefaults(keptParam);
lastwarn('');
[Zpos, ~, status] = greedyExtremeRayBasis(basisModel(sparse([1e4 0; 0 1e-12])), keptParam);
assert(strcmp(status.outcome, 'complete') && isequal(full(Zpos), [0 1]) && status.raysExpected == 0, ...
    'All the kept vectors must be returned.');
assert(contains(lastwarn, '1 supplied vectors were kept as independent'), 'The disagreement must be reported.');

%% Paired comparison of solvers on each search state
if ~isempty(workingSolvers)
    compareParam = struct('printLevel', 2, 'maxNewBasisTime', 60, 'solver', '');
    compareParam = withPreviousDefaults(compareParam);
    % printLevel 2 because glpk stops on a negative print level, see the known defect
    compareParam.compareSolvers = workingSolvers(:)';
    rng(20261104, 'twister');
    twoPools = basisModel(F2b.S);
    evalc('[Zpos, ~, status] = greedyExtremeRayBasis(twoPools, compareParam);');
    assert(strcmp(status.outcome, 'complete') && size(Zpos, 1) == 2, 'The comparison must not change the result.');
    paired = status.pairedComparison;
    assert(numel(paired) >= 2*numel(workingSolvers), 'Each solver must have a row at each point.');
    assert(all(ismember({paired.solver}, workingSolvers)) && all([paired.meetsTarget]) && all([paired.stat] == 1), ...
        'Each solver must meet the target on this exact fixture.');
    assert(all([paired.residualAbsolute] <= status.acceptanceTarget), 'The residuals must be measured.');
    assert(strcmp(CobraSolverState.getSolver('LP'), workingSolvers{1}), 'The comparison must leave the solver as it was.');

    % the nominated solver joins a list without it, and an unavailable solver gets no row
    compareParam.compareSolvers = {'tomlab_cplex'};
    evalc('[~, ~, status] = greedyExtremeRayBasis(cycleModel, compareParam);');
    assert(isequal(unique({status.pairedComparison.solver}), workingSolvers(1)), ...
        'Only the nominated solver must have a row.');

    % an infeasible LP has no ray to measure: x1 + x2 = 0 and x1 + x2 = 1
    compareParam.compareSolvers = workingSolvers(1);
    compareParam.maxTime = 0.1;
    infeasibleModel = basisModel([1; 1]);
    evalc('[~, ~, status] = greedyExtremeRayBasis(infeasibleModel, compareParam);');
    paired = status.pairedComparison;
    assert(~isempty(paired) && isnan(paired(1).residualAbsolute) && ~paired(1).meetsTarget, ...
        'A solver without a solution must have an empty row.');
end

%% Orthogonal bias and sparse basis off: bit-for-bit the function before feature 20261114-195926 (SC-004)
% greedyBiasOffBaseline.mat was recorded by the unmodified function with gurobi and a fixed seed
% (specs/20261114-195926-greedy-orthogonal-directions/research/recordBiasOffBaseline.m). Another
% solver can return different vertices, so the comparison needs gurobi. The sparse basis aim
% (feature 20261114-235801-sparse-left-nullspace-basis) is switched off as well: off, both
% reproduce the earlier objectives and random stream exactly.
fixture = load(fullfile(fileDir, 'greedyBiasOffBaseline.mat'));
for k = 1:numel(fixture.baseline)
    b = fixture.baseline(k);
    if strcmp(b.leftRight, 'left')
        fixtureModel = struct('S', ecoliModel.S, 'SConsistentRxnBool', true(size(ecoliModel.S, 2), 1));
    else
        fixtureModel = struct('S', ecoliModel.S', 'SConsistentRxnBool', true(size(ecoliModel.S, 1), 1));
    end
    offParam = struct('printLevel', 0, 'maxNewBasisTime', 60, 'solver', 'gurobi', ...
        'leftRight', b.leftRight, 'orthogonalBias', false, 'sparseBasis', false);
    offParam = withPreviousDefaults(offParam);
    rng(b.seed, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(fixtureModel, offParam);
    if ~strcmp(status.solverUsed, b.solverUsed)
        fprintf('%s\n', ['Bias-off baseline ' b.name ' skipped: recorded with ' b.solverUsed ...
            ', run with ' status.solverUsed '.']);
        continue
    end
    assert(isequal(Zpos, b.Zpos) && status.raysFound == b.raysFound && status.nLPSolves == b.nLPSolves, ...
        sprintf('%s: with param.orthogonalBias = false the result must equal the recorded baseline.', b.name));
    assert(strcmp(status.orthogonalBias, 'off') && status.nBiasedObjectives == 0, ...
        sprintf('%s: the bias must be reported off, with no biased objective.', b.name));
end

%% Orthogonal bias on (the default): the guarantees hold and the bias is used
% The sparse basis aim (feature 20261114-235801) is switched off here: on, anchored LPs replace
% the random draws that the bias acts on, so this section tests the bias on the draws it biases.
for side = ["left", "right"]
    leftRight = char(side);
    if strcmp(leftRight, 'left')
        biasModel = struct('S', ecoliModel.S, 'SConsistentRxnBool', true(size(ecoliModel.S, 2), 1));
    else
        biasModel = struct('S', ecoliModel.S', 'SConsistentRxnBool', true(size(ecoliModel.S, 1), 1));
    end
    biasParam = struct('printLevel', 0, 'maxNewBasisTime', 60, 'leftRight', leftRight, 'sparseBasis', false);
    biasParam = withPreviousDefaults(biasParam);
    rng(20261114, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(biasModel, biasParam);
    assert(strcmp(status.outcome, 'complete') && status.raysFound == status.raysExpected, ...
        sprintf('ecoli_core %s: the biased search must return a complete basis.', leftRight));
    assert(strcmp(status.orthogonalBias, 'on') && status.nBiasedObjectives > 0, ...
        sprintf('ecoli_core %s: the bias must be on and used.', leftRight));
    assert(status.nBiasedObjectives <= status.nLPSolves, ...
        'Biased objectives are a subset of the LPs solved.');
    assert(all(Zpos(:) >= 0) && status.residualAbsolute <= status.acceptanceTarget, ...
        sprintf('ecoli_core %s: every ray must be non-negative and meet the acceptance target.', leftRight));
end

% above the size gate the bias is not initialised and the search is unbiased
gateParam = struct('printLevel', 0, 'maxNewBasisTime', 60, 'maxElementsForSpectrum', 1);
gateParam = withPreviousDefaults(gateParam);
rng(20261114, 'twister');
[~, ~, status] = greedyExtremeRayBasis(struct('S', ecoliModel.S, ...
    'SConsistentRxnBool', true(size(ecoliModel.S, 2), 1)), gateParam);
assert(strcmp(status.orthogonalBias, 'notInitialised') && status.nBiasedObjectives == 0, ...
    'Above maxElementsForSpectrum the bias must not be initialised.');

% an invalid value is refused, naming the field
try
    greedyExtremeRayBasis(cycleModel, struct('printLevel', 0, 'orthogonalBias', 'yes'));
    error('testGreedyExtremeRayBasis:noError', 'An invalid orthogonalBias must be refused.');
catch ME
    assert(strcmp(ME.identifier, 'greedyExtremeRayBasis:invalidParam') && contains(ME.message, 'orthogonalBias'), ...
        'An invalid orthogonalBias must raise greedyExtremeRayBasis:invalidParam.');
end

% the status fields exist on an early return
[~, ~, status] = greedyExtremeRayBasis(struct('S', sparse([1 0; 0 1])), struct('printLevel', 0));
assert(isfield(status, 'orthogonalBias') && isfield(status, 'nBiasedObjectives') && status.nBiasedObjectives == 0, ...
    'The bias fields must be present on every return.');

%% Sparsest basis (feature 20261114-235801-sparse-left-nullspace-basis): near the minimum on the fixture (SC-002)
% greedySparseFixture.mat holds the ecoli_core internal S and the weight of its minimum-weight
% non-negative left nullspace basis, 238 non-zeros, found by enumerating every elementary support
% (specs/20261114-235801-sparse-left-nullspace-basis/research/recordSparseFixture.m). The aim is a
% heuristic: with the defaults chosen in task T010 it must be lighter than the aim off and within
% 2% of the minimum. The fixture was recorded with gurobi; another solver can return different
% vertices, so the weight is checked with gurobi only.
sparseFixture = load(fullfile(fileDir, 'greedySparseFixture.mat'));
sparseModel = struct('S', sparseFixture.S, 'SConsistentRxnBool', true(size(sparseFixture.S, 2), 1));
sparseParam = struct('printLevel', 0, 'maxNewBasisTime', 60);
sparseParam = withPreviousDefaults(sparseParam);
for seed = 1:3
    rng(seed, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(sparseModel, sparseParam);
    assert(strcmp(status.outcome, 'complete') && all(Zpos(:) >= 0) && ...
        status.residualAbsolute <= status.acceptanceTarget, ...
        sprintf('Sparse fixture, seed %d: the basis must be complete, non-negative and accurate.', seed));
    assert(strcmp(status.sparseBasis, 'on') && status.nAnchoredObjectives > 0 && ...
        status.nAnchoredObjectives <= status.nLPSolves, ...
        sprintf('Sparse fixture, seed %d: the aim must be on, with anchored LPs among those solved.', seed));
    assert(status.basisNonzeros == nnz(Zpos) && status.maxRowSupport == full(max(sum(Zpos ~= 0, 2))), ...
        sprintf('Sparse fixture, seed %d: basisNonzeros and maxRowSupport must describe Zpos.', seed));
    if strcmp(status.solverUsed, 'gurobi')
        rng(seed, 'twister');
        ZposOff = greedyExtremeRayBasis(sparseModel, setfield(sparseParam, 'sparseBasis', false)); %#ok<SFLD>
        assert(nnz(Zpos) < nnz(ZposOff) && nnz(Zpos) <= floor(1.02*sparseFixture.exactWeight), ...
            sprintf(['Sparse fixture, seed %d: %d non-zeros; the aim off gives %d and the minimum ' ...
            'is %d.'], seed, nnz(Zpos), nnz(ZposOff), sparseFixture.exactWeight));
    else
        fprintf('%s\n', ['Sparse fixture exactness skipped: recorded with gurobi, run with ' ...
            status.solverUsed '.']);
    end
end

% the same seed gives the same basis
rng(7, 'twister');
ZposFirst = greedyExtremeRayBasis(sparseModel, sparseParam);
rng(7, 'twister');
ZposSecond = greedyExtremeRayBasis(sparseModel, sparseParam);
assert(isequal(ZposFirst, ZposSecond), 'The sparse basis must be reproducible from the seed.');

% right mode: the same guarantees on the transposed fixture, one ray per column
rng(1, 'twister');
[ZposR, ~, statusR] = greedyExtremeRayBasis(struct('S', sparseFixture.S', ...
    'SConsistentRxnBool', true(size(sparseFixture.S, 1), 1)), ...
    withPreviousDefaults(struct('printLevel', 0, 'maxNewBasisTime', 60, 'leftRight', 'right')));
assert(strcmp(statusR.outcome, 'complete') && all(ZposR(:) >= 0) && ...
    statusR.residualAbsolute <= statusR.acceptanceTarget && strcmp(statusR.sparseBasis, 'on') && ...
    statusR.basisNonzeros == nnz(ZposR) && statusR.maxRowSupport == full(max(sum(ZposR ~= 0, 1))), ...
    'Right mode: the sparse basis must be complete, non-negative and accurate.');

% a structural shortfall stays structural: G1 creates mass from nothing
G1sparse = struct('S', sparse([1, -1; 1, 0; 0, 1]), 'SConsistentRxnBool', true(2, 1));
warnState = warning('off', 'greedyExtremeRayBasis:incompleteBasis');
[~, ~, status] = greedyExtremeRayBasis(G1sparse, withPreviousDefaults(struct('printLevel', 0, 'maxNewBasisTime', 1, 'maxTime', 2)));
warning(warnState);
if status.raysFound < status.raysExpected
    assert(strcmp(status.shortfallKind, 'structural'), ...
        'With the aim on, the shortfall of G1 must still be structural.');
end

% supplied vectors are kept as the leading rows, unchanged, and never exchanged
rng(1, 'twister');
supplied = sparseFixture.exactRays(1:2, :);
[Zpos, ~, status] = greedyExtremeRayBasis(sparseModel, ...
    withPreviousDefaults(struct('printLevel', 0, 'maxNewBasisTime', 60, 'initialBasis', supplied)));
assert(status.initialBasisKept == 2 && isequal(Zpos(1:2, :), sparse(supplied)) && ...
    strcmp(status.outcome, 'complete'), 'The supplied vectors must lead the sparse basis, unchanged.');

% the aim off is reported, with no anchored LP
rng(1, 'twister');
[~, ~, status] = greedyExtremeRayBasis(sparseModel, ...
    withPreviousDefaults(struct('printLevel', 0, 'maxNewBasisTime', 60, 'sparseBasis', false)));
assert(strcmp(status.sparseBasis, 'off') && status.nAnchoredObjectives == 0 && status.nExchanges == 0, ...
    'With param.sparseBasis = false no anchored LP may be solved.');

% invalid values are refused, naming the field
invalidSparse = struct('sparseBasis', 'yes', 'sparseExchangeAttempts', -1);
for field = ["sparseBasis", "sparseExchangeAttempts"]
    try
        greedyExtremeRayBasis(cycleModel, struct('printLevel', 0, char(field), invalidSparse.(field)));
        error('testGreedyExtremeRayBasis:noError', 'An invalid %s must be refused.', field);
    catch ME
        assert(strcmp(ME.identifier, 'greedyExtremeRayBasis:invalidParam') && contains(ME.message, field), ...
            sprintf('An invalid %s must raise greedyExtremeRayBasis:invalidParam.', field));
    end
end

% the five fields exist on an early return
[~, ~, status] = greedyExtremeRayBasis(struct('S', sparse([1 0; 0 1])), struct('printLevel', 0));
assert(strcmp(status.sparseBasis, 'notAttempted') && status.basisNonzeros == 0 && ...
    status.maxRowSupport == 0 && status.nAnchoredObjectives == 0 && status.nExchanges == 0, ...
    'The sparse basis fields must be present on every return.');

%% LUSOL seed (feature 20261115-192306-greedy-lusol-sparse-basis, US1; FR-001, FR-002, FR-008)
% By default the basis starts from the sign-definite columns of the LUSOL nullspace basis, which are
% exact extreme rays (fundamental circuits, research R1). On the ecoli_core internal fixture 6 of its
% 11 LUSOL columns are sign-definite, on the Recon3T fullRankFR fixture 220 of 236. The Recon3T
% instance is genome scale on purpose (user directive, spec FR-011): it is the instance whose 16
% directions not covered by the seed exercise the pooled completion. It is loaded from the slim
% fixture greedyRecon3TfullRankFR.mat (N only, with provenance), not from a distributed model.
recon3t = load(fullfile(fileDir, 'greedyRecon3TfullRankFR.mat'));
recon3tModel = struct('S', recon3t.N, 'SConsistentRxnBool', true(size(recon3t.N, 2), 1));
seedCases = {sparseModel, 6, 11, 'ecoli_core fixture'; recon3tModel, 220, 236, 'Recon3T fullRankFR fixture'};
lusolOnPath = any(strcmp(computer('arch'), {'glnxa64', 'maci64'})) && ~isempty(which('lusol_obj'));
if ~lusolOnPath
    fprintf('%s\n', 'LUSOL seed sections skipped: LUSOL is not available on this computer.');
end
for iCase = 1:size(seedCases, 1) * lusolOnPath
    caseModel = seedCases{iCase, 1};
    rng(1, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(caseModel, struct('printLevel', 0));
    % the seed is used, every sign-definite column is kept, and none is rejected
    assert(status.lusolAvailable && strcmp(status.lusolSeed, 'on') && ...
        status.lusolSeedCandidates == seedCases{iCase, 2} && status.lusolSeedKept == seedCases{iCase, 2} && ...
        status.lusolSeedRejected == 0 && status.lusolSeedDependent == 0, ...
        sprintf('%s: %d of %d seed columns kept, %d expected.', seedCases{iCase, 4}, ...
        status.lusolSeedKept, status.lusolSeedCandidates, seedCases{iCase, 2}));
    % the basis is complete, non-negative and every row meets the acceptance target, which proves
    % the seeded rows are rays of the left nullspace to the accuracy a rank determination needs
    assert(strcmp(status.outcome, 'complete') && size(Zpos, 1) == seedCases{iCase, 3} && all(Zpos(:) >= 0) && ...
        full(max(max(abs(Zpos * caseModel.S)))) <= status.acceptanceTarget && ...
        getRankLUSOL(Zpos(:, full(any(Zpos ~= 0, 1)))) == seedCases{iCase, 3}, ...
        sprintf('%s: the seeded basis must be complete, non-negative, accurate and of full rank.', seedCases{iCase, 4}));
end
if lusolOnPath
    % the seed rows are the sign-definite LUSOL columns themselves: same supports (ecoli_core)
    Zlusol = getNullSpace(sparseModel.S', 0);
    colMax = full(max(abs(Zlusol), [], 1));
    Zlusol(abs(Zlusol) < 1e-9 * colMax) = 0;
    signDefinite = full(all(Zlusol >= 0, 1) | all(Zlusol <= 0, 1));
    rng(1, 'twister');
    Zpos = greedyExtremeRayBasis(sparseModel, struct('printLevel', 0));
    seedSupports = sortrows(full(Zlusol(:, signDefinite) ~= 0)');
    assert(isequal(sortrows(full(Zpos(1:nnz(signDefinite), :) ~= 0)), seedSupports), ...
        'The seed rows must have the supports of the sign-definite LUSOL columns.');
end

%% LUSOL unavailable: one visible warning, and the search finds every ray (FR-003, SC-005)
% param.testHook.lusolUnavailable makes the function behave as on a computer without LUSOL. The
% warning names computer('arch'); it is issued once per call and is not suppressed.
warningState = warning('on', 'greedyExtremeRayBasis:noLUSOL');
lastwarn('');
rng(1, 'twister');
[Zpos, ~, status] = greedyExtremeRayBasis(sparseModel, struct('printLevel', 0, ...
    'testHook', struct('lusolUnavailable', true)));
[warnMessage, warnId] = lastwarn;
warning(warningState);
assert(strcmp(warnId, 'greedyExtremeRayBasis:noLUSOL') && contains(warnMessage, computer('arch')), ...
    'Without LUSOL the noLUSOL warning naming computer(''arch'') must be issued.');
assert(~status.lusolAvailable && strcmp(status.lusolSeed, 'unavailable') && ...
    strcmp(status.remainingDirections, 'search') && strcmp(status.outcome, 'complete') && ...
    all(Zpos(:) >= 0) && status.residualAbsolute <= status.acceptanceTarget, ...
    'Without LUSOL the search must still return a complete, verified basis.');
% the warning is not issued when neither the seed nor the pooled completion was asked for
lastwarn('');
rng(1, 'twister');
greedyExtremeRayBasis(sparseModel, struct('printLevel', 0, 'lusolSeed', false, ...
    'remainingDirections', 'search', 'testHook', struct('lusolUnavailable', true)));
[~, warnId] = lastwarn;
assert(~strcmp(warnId, 'greedyExtremeRayBasis:noLUSOL'), ...
    'The noLUSOL warning must not be issued when the seed and the completion are off.');

%% Reproduction of earlier releases, up to rounding (FR-004, SC-004)
% greedyReproductionReference.mat holds the output of develop 1cf14bd32 (before this feature) with
% rng(1) and gurobi on the ecoli_core fixture: P with param.sparseBasis = false, D with the defaults
% of that release (sparseBasis = true). lusolSeed = false and remainingDirections = 'search' must
% reproduce both. Recon3T is not compared here: on a genome-scale LP gurobi's vertex can
% depend on CPU load (a run beside the test suite differed), so its reproduction is recorded by the
% benchmark of the feature instead (specs/20261115-192306-greedy-lusol-sparse-basis/measurements).
% The basis is compared up to rounding (sameBasisUpToRounding: same size, same support, every entry
% within 1e-12 times the largest reference entry), and the counts exactly. The reference was recorded
% on R2026a with gurobi 13.0.3; on R2025a with gurobi 11.0.3 the basis has the same rays, rows,
% supports and LP count, and differs by at most 4.2e-17 (feature 20261211-155631-fix-three-ci-tests).
% Another vertex changes entries at the scale of the rays (smallest non-zero entry 2.8e-3) and fails.
% On failure the message adds what differs (basisDifference), the counts and their reference
% values, and the MATLAB release and gurobi version: CI (gurobi 12) failed here, with only the message
% in its log (US4). CI then reported other rays for P (149 support entries, 6 rows, counts equal),
% which no LP method, thread count, objective change up to 1e-10 or MKL code path reproduces on
% R2025a with gurobi 11.0.3, so a failure also reruns the call with the function's record of every
% LP and reports the LP whose ray first differs (reproductionTrace, US5).
% That trace gave the cause: the basis of the orthogonal bias came from orth, an SVD, and CI's
% MATLAB returned two of its eleven columns with the opposite sign, which changed the objective of
% LP 5. The function now builds that basis by a QR factorisation with a positive diagonal, which
% leaves no sign to the library (US6). P runs with the bias on, so its rays changed once with that
% fix, and its reference was recorded again with the fixed function (R2025a, gurobi 11.0.3; the
% generator is verification/us6/regenerateReferences.m of the feature): P now checks that the same
% call gives the same rays on every MATLAB release, not the output of 1cf14bd32. D does not use
% the bias; its reference is unchanged and still the output of that release.
reference = load(fullfile(fileDir, 'greedyReproductionReference.mat'));
reproCases = {sparseModel, 'ecoli'};
if strcmp(CobraSolverState.getSolver('LP'), 'gurobi') || any(strcmp(solvers.LP, 'gurobi'))
    for iCase = 1:size(reproCases, 1)
        for config = {'P', 'D'}
            reproOptions = struct('printLevel', 0, 'solver', 'gurobi', 'lusolSeed', false, ...
                'remainingDirections', 'search', 'sparseBasis', strcmp(config{1}, 'D'));
            rng(1, 'twister');
            [Zpos, ~, status] = greedyExtremeRayBasis(reproCases{iCase, 1}, reproOptions);
            expected = reference.(reproCases{iCase, 2}).(config{1});
            reproduced = sameBasisUpToRounding(Zpos, expected.Zpos) && ...
                status.raysFound == expected.raysFound && status.nLPSolves == expected.nLPSolves;
            % on failure, the message says what differs (US4) and traces the LP that diverged (US5)
            reproMessage = sprintf(['%s, %s: the reproduction settings must give the release''s ' ...
                'output bit for bit. Basis: %s; rays found %d (reference %d); LP solves %d ' ...
                '(reference %d); %s.'], reproCases{iCase, 2}, config{1}, ...
                basisDifference(Zpos, expected.Zpos), status.raysFound, expected.raysFound, ...
                status.nLPSolves, expected.nLPSolves, runEnvironment());
            if ~reproduced
                reproMessage = sprintf('%s Trace: %s.', reproMessage, ...
                    reproductionTrace(reproCases{iCase, 1}, reproOptions, expected.Zpos, Zpos));
            end
            assert(reproduced, '%s', reproMessage);
            assert(strcmp(status.lusolSeed, 'off') && strcmp(status.remainingDirections, 'search'), ...
                'The reproduction settings must report the seed off and the search.');
            if strcmp(config{1}, 'P')
                [optionsP, ZposP] = deal(reproOptions, Zpos);
            end
        end
    end
    % negative controls: a copy of the reference changed beyond the tolerance, in a value or in
    % the support, or in size, is not the same basis
    assertSameBasisControls(reference.ecoli.P.Zpos);
    % negative controls of the trace: it names the ray that differs and the LP that found it (US5)
    assertTraceControls(sparseModel, optionsP, ZposP, reference.ecoli.P.Zpos);
else
    fprintf('%s\n', 'Reproduction section skipped: the reference was recorded with gurobi.');
end

%% Supplied vectors keep precedence over the seed, and right mode is symmetric (FR-005)
if lusolOnPath
    rng(1, 'twister');
    ZposLeft = greedyExtremeRayBasis(sparseModel, struct('printLevel', 0));
    supplied = ZposLeft([1, end], :);              % one seed ray and one pooled ray
    rng(1, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(sparseModel, struct('printLevel', 0, 'initialBasis', supplied));
    assert(isequal(Zpos(1:2, :), supplied) && status.initialBasisKept == 2 && ...
        status.lusolSeedDependent >= 1 && strcmp(status.outcome, 'complete') && ...
        status.lusolSeedKept + status.raysPooled + status.initialBasisKept == size(Zpos, 1), ...
        'Supplied vectors must lead unchanged; a seed they already span is reported dependent.');
    rightModel = struct('S', sparseModel.S', 'SConsistentRxnBool', true(size(sparseModel.S, 1), 1));
    rng(1, 'twister');
    ZposRight = greedyExtremeRayBasis(rightModel, struct('printLevel', 0, 'leftRight', 'right'));
    assert(isequal(ZposRight, ZposLeft'), 'Right mode must return the transpose of left mode.');
end

%% Pooled completion of the remaining directions (US2; FR-006, FR-013, SC-002, SC-003)
% The default completion reaches the minimum weight of the ecoli_core fixture, 238 non-zeros, found
% by enumerating every elementary support; on the Recon3T fullRankFR fixture the weight must be at
% most 31,750 (Gate 2 margin: the prototype and the benchmark give 31,700 to 31,703). Recorded with
% gurobi; another solver can return different vertices, so the weights are checked with gurobi only.
if lusolOnPath && strcmp(CobraSolverState.getSolver('LP'), 'gurobi')
    for seed = 1:3
        rng(seed, 'twister');
        [Zpos, ~, status] = greedyExtremeRayBasis(sparseModel, struct('printLevel', 0));
        assert(strcmp(status.outcome, 'complete') && strcmp(status.remainingDirections, 'pooled') && ...
            status.raysPooled == 5 && nnz(Zpos) == sparseFixture.exactWeight && ...
            status.basisNonzeros == nnz(Zpos) && status.nPooledLPs > 0, ...
            sprintf('Pooled completion, ecoli_core seed %d: %d non-zeros, minimum %d.', seed, ...
            nnz(Zpos), sparseFixture.exactWeight));
    end
    rng(1, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(recon3tModel, struct('printLevel', 0));
    assert(strcmp(status.outcome, 'complete') && status.lusolSeedKept + status.raysPooled == 236 && ...
        nnz(Zpos) <= 31750 && strcmp(status.sparseBasis, 'off'), ...
        sprintf('Pooled completion, Recon3T: %d non-zeros, at most 31,750 expected.', nnz(Zpos)));
end

%% MILP exchange, opt-in only: a certified minimum (FR-014)
% With param.remainingDirections = 'milp' the basis is improved by exchanges until no ray can be
% replaced by a strictly sparser one, which certifies a global minimum of the weight. Started from a
% deliberately worse basis (testHook.noPoolGreedy, pool of 5: 253 non-zeros for rng(1)), it must make
% exchanges and reach the enumerated minimum 238.
milpSolvers = prepareTest('needsMILP', true);
if lusolOnPath && any(strcmp(milpSolvers.MILP, 'gurobi')) && strcmp(CobraSolverState.getSolver('LP'), 'gurobi')
    changeCobraSolver('gurobi', 'MILP', 0);
    rng(1, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(sparseModel, struct('printLevel', 0, 'remainingDirections', 'milp'));
    assert(status.globalMinimumCertified && nnz(Zpos) == sparseFixture.exactWeight && status.nMilpSolves > 0, ...
        'MILP mode from the default completion must certify the minimum 238.');
    rng(1, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(sparseModel, struct('printLevel', 0, ...
        'remainingDirections', 'milp', 'remainingPoolSize', 5, 'testHook', struct('noPoolGreedy', true)));
    assert(status.nMilpExchanges > 0 && status.globalMinimumCertified && ...
        nnz(Zpos) == sparseFixture.exactWeight && all(Zpos(:) >= 0) && ...
        status.residualAbsolute <= status.acceptanceTarget, ...
        sprintf('MILP mode from a worse basis: %d non-zeros after %d exchanges.', nnz(Zpos), status.nMilpExchanges));
    % the MILP mode is never on by default
    rng(1, 'twister');
    [~, ~, status] = greedyExtremeRayBasis(sparseModel, struct('printLevel', 0));
    assert(status.nMilpSolves == 0 && ~status.globalMinimumCertified, 'The MILP exchange must be opt-in.');
end

%% Edge cases of the seed, the completion and the MILP exchange
if lusolOnPath && strcmp(CobraSolverState.getSolver('LP'), 'gurobi')
    % No sign-definite LUSOL column and no non-negative ray at all: S = [1; 1] has the left nullspace
    % [1 -1], whose cone {w >= 0} is {0}. The seed is empty, every anchor is unreachable, and the
    % completion stops; the shortfall is structural, as without this feature.
    warningState = warning('off', 'greedyExtremeRayBasis:incompleteBasis');
    rng(1, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(struct('S', sparse([1; 1]), 'SConsistentRxnBool', true), ...
        struct('printLevel', 0, 'maxNewBasisTime', 1, 'maxTime', 2));   % the search can find nothing
    warning(warningState);
    assert(status.lusolSeedCandidates == 0 && status.lusolSeedKept == 0 && status.raysPooled == 0 && ...
        size(Zpos, 1) == 0 && strcmp(status.outcome, 'incomplete') && strcmp(status.shortfallKind, 'structural'), ...
        'With no non-negative ray the seed and the completion must add nothing and the shortfall be structural.');

    % printLevel 1 reports the seed and the completion in one line
    consoleText = evalc('greedyExtremeRayBasis(sparseModel, struct(''printLevel'', 1));');
    assert(contains(consoleText, 'LUSOL seed 6 of 6 sign-definite columns kept'), ...
        'printLevel 1 must report the seed and the completion.');

    if lusolOnPath && any(strcmp(milpSolvers.MILP, 'gurobi'))
        % a metabolite in no reaction is a ray of support 1, which no exchange can improve; the MILP
        % solver of the session is used for the call only and restored afterwards
        oneZeroRow = struct('S', sparse([-1; 1; 0]), 'SConsistentRxnBool', true);
        milpOnEntry = CobraSolverState.getSolver('MILP');
        changeCobraSolver('glpk', 'MILP', 0);      % a session MILP solver other than the LP solver, if glpk is present
        milpBefore = CobraSolverState.getSolver('MILP');
        rng(1, 'twister');
        [Zpos, ~, status] = greedyExtremeRayBasis(oneZeroRow, struct('printLevel', 0, 'remainingDirections', 'milp'));
        assert(strcmp(status.outcome, 'complete') && size(Zpos, 1) == 2 && status.globalMinimumCertified && ...
            any(full(sum(Zpos ~= 0, 2)) == 1), 'A support-1 ray must be kept and the basis certified.');
        assert(strcmp(CobraSolverState.getSolver('MILP'), milpBefore), 'The MILP solver of the session must be restored.');
        changeCobraSolver(milpOnEntry, 'MILP', 0);

        % without LUSOL the exchange runs on the basis the search returns, and verifies supports with a
        % dense nullspace; the checkpoint holds the exchanged basis; printLevel 1 reports each exchange
        checkpoint = [tempname '.mat'];
        warningState = warning('off', 'greedyExtremeRayBasis:noLUSOL');
        rng(4, 'twister');
        consoleText = evalc(['[Zpos, ~, status] = greedyExtremeRayBasis(sparseModel, struct(''printLevel'', 1, ' ...
            '''remainingDirections'', ''milp'', ''checkpointFile'', checkpoint, ' ...
            '''testHook'', struct(''lusolUnavailable'', true)));']);
        warning(warningState);
        saved = load(checkpoint);
        delete(checkpoint);
        assert(strcmp(status.lusolSeed, 'unavailable') && status.nMilpExchanges > 0 && ...
            status.globalMinimumCertified && nnz(Zpos) == sparseFixture.exactWeight && ...
            isequal(saved.Zpos, Zpos) && contains(consoleText, 'MILP exchange, ray'), ...
            sprintf(['Without LUSOL the MILP exchange must reach the minimum 238 from the search''s basis ' ...
            '(%d non-zeros, %d exchanges).'], nnz(Zpos), status.nMilpExchanges));
    end
end

%% Parameter validation of the new options
invalid = {struct('lusolSeed', 'yes'), struct('remainingDirections', 'exact'), ...
    struct('remainingPoolSize', 0), struct('milpTimeLimit', -1)};
for iInvalid = 1:numel(invalid)
    p = invalid{iInvalid};
    p.printLevel = 0;
    try
        greedyExtremeRayBasis(sparseModel, p);
        error('testGreedyExtremeRayBasis:noError', 'An invalid parameter was accepted.');
    catch ME
        assert(strcmp(ME.identifier, 'greedyExtremeRayBasis:invalidParam'), ...
            sprintf('Invalid %s must raise invalidParam, got %s.', strjoin(fieldnames(invalid{iInvalid}), ''), ME.identifier));
    end
end

%% Rays and failures that no LP solver returns here, from stubs of findExtremePool and solveCobraLP
% each call of findExtremePool takes the next step of a script, kept in the application data
stubDir = tempname;
mkdir(stubDir);
fid = fopen(fullfile(stubDir, 'findExtremePool.m'), 'w');
fprintf(fid, ['function [x, sol] = findExtremePool(~, ~, ~, ~, ~, ~)\n' ...
    'steps = getappdata(0, ''greedySteps'');\nnextStep = getappdata(0, ''greedyNextStep'');\n' ...
    'setappdata(0, ''greedyNextStep'', nextStep + 1);\n' ...
    'step = steps(min(nextStep, numel(steps)));\npause(step.wait);\n' ...
    'sol = struct(''full'', step.full, ''stat'', step.stat, ''origStat'', step.origStat);\n' ...
    'x = step.full;\nend\n']);
fclose(fid);
fid = fopen(fullfile(stubDir, 'solveCobraLP.m'), 'w');
fprintf(fid, ['function sol = solveCobraLP(~, varargin)\n' ...
    'if getappdata(0, ''greedyLpFails'')\n    error(''greedyTest:noLP'', ''no solver today'');\nend\n' ...
    'sol = struct(''stat'', 0, ''full'', []);\nend\n']);
fclose(fid);
removeStubs = onCleanup(@() removeGreedyStubs(stubDir));
% The stubs script findExtremePool, which the sparse basis aim (feature 20261114-235801)
% bypasses with its own anchored LPs, so the aim is off in these sections.
quietParam.sparseBasis = false;
ray = @(x, wait) struct('full', x, 'stat', 1, 'origStat', 'OPTIMAL', 'wait', wait);
noRay = @(wait) struct('full', [], 'stat', 0, 'origStat', 'INFEASIBLE', 'wait', wait);
addpath(stubDir);
rehash path
setappdata(0, 'greedyLpFails', false);

% a solver warning counts as a stall at once, and the ray is still judged
warningRay = ray(ones(3, 1)/3, 0);
warningRay.origStat = 'OPTIMAL WARNING';
setappdata(0, 'greedySteps', warningRay);
setappdata(0, 'greedyNextStep', 1);
[Zpos, ~, status] = greedyExtremeRayBasis(cycleModel, quietParam);
assert(strcmp(status.outcome, 'complete') && status.nStallEscalations == 1 && size(Zpos, 1) == 1, ...
    'A warning of the solver must escalate at once and keep the ray.');

% an all-zero ray satisfies the residual, and is caught on the returned basis
setappdata(0, 'greedySteps', ray(zeros(3, 1), 0));
setappdata(0, 'greedyNextStep', 1);
zeroRowId = '';
try
    greedyExtremeRayBasis(cycleModel, quietParam);
catch ME
    zeroRowId = ME.identifier;
end
assert(strcmp(zeroRowId, 'greedyExtremeRayBasis:zeroBasisRow'), 'An all-zero row must be an error.');

% the best basis survives a restart that finds less before the budget ends:
% a ray at once, then three seconds without a new ray (restart at 1.5 s), then another three
restartModel = basisModel([1; 1; 0; 0]);
restartParam = struct('printLevel', 0, 'maxNewBasisTime', 1.5, 'maxTime', 5.1, 'sparseBasis', false);
restartParam = withPreviousDefaults(restartParam);
setappdata(0, 'greedySteps', [ray([0; 0; 1; 0], 0), ray([0; 0; 1; 0], 3), noRay(3)]);
setappdata(0, 'greedyNextStep', 1);
setappdata(0, 'greedyLpFails', true);
consoleText = evalc('[Zpos, ~, status] = greedyExtremeRayBasis(restartModel, restartParam);');
assert(status.nRestarts == 1 && status.timedOut && isequal(full(Zpos), [0 0 1 0]), ...
    'The best basis must be returned, not the last one.');
assert(status.raysFound == 1 && strcmp(status.terminationReason, 'timeBudget'), 'The ray kept must be counted.');

% a failed attainability LP leaves the shortfall not assessed, and says why
oneLine = regexprep(consoleText, '\s+', ' ');
assert(strcmp(status.shortfallKind, 'notAssessed') && ~status.attainableDimensionAssessed, ...
    'Without the attainability LP the shortfall must not be classified.');
assert(contains(oneLine, 'Could not compute the attainable dimension (no solver today'), ...
    'The failure of the attainability LP must be reported.');
% and so does an attainability LP without an optimal solution
setappdata(0, 'greedyLpFails', false);
timeoutParam = struct('printLevel', 0, 'maxTime', -1, 'sparseBasis', false);
timeoutParam = withPreviousDefaults(timeoutParam);
[~, ~, status] = greedyExtremeRayBasis(restartModel, timeoutParam);
assert(strcmp(status.shortfallKind, 'notAssessed'), 'An LP without a solution must not classify the shortfall.');

% rays too close to each other to aim at what they leave out: the objective stays random
% (S = 0, so every vector is in the nullspace; nullspaceAccuracyTarget gives a target of zero)
nearlyParallel = basisModel(sparse(3, 1));
setappdata(0, 'greedySteps', [ray([1; 1; 0], 0), ray([1; 1 + 1e-9; 0], 0), ray([0; 0; 1], 0)]);
setappdata(0, 'greedyNextStep', 1);
targetParam = quietParam;
targetParam.testHook = struct('forceTargeted', true);
[Zpos, ~, status] = greedyExtremeRayBasis(nearlyParallel, targetParam);
assert(strcmp(status.outcome, 'complete') && size(Zpos, 1) == 3, 'The three rays must be accepted.');
assert(status.nTargetedObjectives == 1, 'Only the search state with one ray can be aimed at.');
clear removeStubs

% change back to the current directory
cd(currentDir);

function p = withPreviousDefaults(p)
% The sections written before feature 20261115-192306-greedy-lusol-sparse-basis test the randomised
% search and the sparsest-basis aim, so they run them as that release did: no LUSOL seed, no pooled
% completion, and param.sparseBasis on (its former default). A field the section sets itself is kept.
previous = struct('lusolSeed', false, 'remainingDirections', 'search', 'sparseBasis', true);
for name = fieldnames(previous)'
    if ~isfield(p, name{1})
        p.(name{1}) = previous.(name{1});
    end
end
end


function removeGreedyStubs(stubDir)
% Remove the stubs and their application data, on every exit from these sections.
rmpath(stubDir);
rmdir(stubDir, 's');
for name = {'greedySteps', 'greedyNextStep', 'greedyLpFails'}
    if isappdata(0, name{1})
        rmappdata(0, name{1});
    end
end
rehash path
end

function same = sameBasisUpToRounding(A, B)
% True when the basis A equals the reference B up to rounding: the same size, the same support
% (the entries larger than tol in magnitude) and every entry within tol, with
% tol = 1e-12 * max(1, max(abs(B(:)))). Entries below tol are rounding noise. The tolerance is
% about 700 times the largest difference measured between releases and solver versions (1.4e-15),
% and far below the entries of a ray (feature 20261211-155631-fix-three-ci-tests).
same = isequal(size(A), size(B));
if same
    tol = 1e-12 * max(1, full(max(abs(B(:)))));
    same = isequal(abs(A) > tol, abs(B) > tol) && full(max(abs(A(:) - B(:)))) <= tol;
end
end

function assertSameBasisControls(B)
% Negative controls of sameBasisUpToRounding on a non-empty reference basis B with a zero entry.
tol = 1e-12 * max(1, full(max(abs(B(:)))));
nonZero = find(B, 1);
zeroEntry = find(B == 0, 1);
changedValue = B;
changedValue(nonZero) = changedValue(nonZero) + 10 * tol;
removedEntry = B;
removedEntry(nonZero) = 0;
addedEntry = B;
addedEntry(zeroEntry) = 10 * tol;
assert(sameBasisUpToRounding(B, B), 'A basis must be the same basis as itself.');
assert(~sameBasisUpToRounding(changedValue, B), 'An entry changed beyond the tolerance must be detected.');
assert(~sameBasisUpToRounding(removedEntry, B), 'An entry removed from the support must be detected.');
assert(~sameBasisUpToRounding(addedEntry, B), 'An entry added to the support must be detected.');
assert(~sameBasisUpToRounding(B(:, 2:end), B), 'A basis of another size must be detected.');
% the description of the difference names each change (US4)
assert(contains(basisDifference(B, B), ', 0 entries in the support of only one, 0 rows'), ...
    'The description of a basis equal to the reference must report no difference.');
assert(contains(basisDifference(changedValue, B), ', 0 entries in the support of only one, 1 rows'), ...
    'The description must report a row changed beyond the tolerance.');
assert(contains(basisDifference(removedEntry, B), ', 1 entries in the support of only one, 1 rows'), ...
    'The description must report an entry removed from the support.');
assert(contains(basisDifference(addedEntry, B), ', 1 entries in the support of only one, 1 rows'), ...
    'The description must report an entry added to the support.');
assert(contains(basisDifference(B(:, 2:end), B), sprintf('reference %dx%d', size(B, 1), size(B, 2))), ...
    'The description must report the sizes when they differ.');
environment = runEnvironment();
assert(startsWith(environment, ['MATLAB ' version('-release') ', gurobi ']) && ...
    contains(environment, ', LP feasTol '), ...
    'The environment must name the MATLAB release, the gurobi version and the LP tolerances.');
end

function text = basisDifference(A, B)
% How the basis A differs from the reference B, for a failure message, with the tolerance of
% sameBasisUpToRounding: the sizes when they differ; otherwise the number of entries in the support
% of only one, the number of rows with an entry beyond tol, the largest difference and tol
% (feature 20261211-155631-fix-three-ci-tests, US4).
if ~isequal(size(A), size(B))
    text = sprintf('size %dx%d, reference %dx%d', size(A, 1), size(A, 2), size(B, 1), size(B, 2));
    return
end
tol = 1e-12 * max(1, full(max(abs(B(:)))));
difference = abs(A - B);
text = sprintf(['size %dx%d as the reference, %d entries in the support of only one, %d rows ' ...
    'differ beyond tol, largest difference %.3g, tol %.3g'], size(A, 1), size(A, 2), ...
    full(nnz(xor(abs(A) > tol, abs(B) > tol))), full(nnz(any(difference > tol, 2))), ...
    full(max(difference(:))), tol);
end

function text = runEnvironment()
% The MATLAB release, the gurobi version and the LP tolerances in effect, for a failure message.
% The LP solves of greedyExtremeRayBasis take feasTol and optTol from the global LP parameters, so a
% value left by an earlier test of the suite would show here. The gurobi version is read from the
% gurobi path (getCobraSolverVersion); 'unknown' when it cannot be read.
try
    gurobiVersion = getCobraSolverVersion('gurobi', 0);
catch
    gurobiVersion = '';
end
if isempty(gurobiVersion)
    gurobiVersion = 'unknown';
end
[feasTol, optTol] = getCobraSolverParams('LP', {'feasTol', 'optTol'});
text = sprintf('MATLAB %s, gurobi %s, LP feasTol %g, optTol %g', version('-release'), gurobiVersion, ...
    feasTol, optTol);
end

function text = reproductionTrace(model, options, expectedZpos, failedZpos)
% For a failure message of the reproduction: reruns greedyExtremeRayBasis(model, options) with the
% same seed and options.compareSolvers = {'gurobi'}. Its status.pairedComparison holds one record
% per LP of the search (rays held, gurobi status, residual, entries at a bound, accuracy,
% independence, and a digest of the objective: its first 8 entries and its sum) and the search is
% unchanged, each LP being solved once. Reports the first ray of failedZpos that differs from
% expectedZpos beyond the tolerance of sameBasisUpToRounding (the common height + 1 when the
% common rays agree), the records of the LPs solved while it was searched for (at most three), the
% digest of the first LP (the first draw of the random stream), that ray as index:value pairs,
% whether the rerun returns failedZpos exactly, and the LP parameters not at their default
% (feature 20261211-155631-fix-three-ci-tests, US5).
rng(1, 'twister');
options.compareSolvers = {'gurobi'};
[tracedZpos, ~, tracedStatus] = greedyExtremeRayBasis(model, options);
record = tracedStatus.pairedComparison;
nCommon = min(size(failedZpos, 1), size(expectedZpos, 1));
tol = 1e-12 * max(1, full(max(abs(expectedZpos(:)))));
firstRay = find(any(abs(failedZpos(1:nCommon, :) - expectedZpos(1:nCommon, :)) > tol, 2), 1);
if isempty(firstRay)
    firstRay = nCommon + 1;
end
atRay = find([record.raysAccepted] == firstRay - 1);
atRay = atRay(1:min(3, end));
lpText = strjoin(arrayfun(@(i) sprintf(['LP record %d: %s, residual %.3g, %d at a bound, ' ...
    'meets target %d, independent %d, objective %s'], i, record(i).origStat, ...
    record(i).residualAbsolute, record(i).atBoundCount, record(i).meetsTarget, ...
    record(i).independentOfBasis, record(i).objectiveHash), atRay, 'UniformOutput', false), '; ');
firstObjective = strjoin({record(1:min(1, end)).objectiveHash}, '');
[~, rayIndex, rayValue] = find(failedZpos(firstRay:min(firstRay, size(failedZpos, 1)), :));
rayText = strjoin(arrayfun(@(j, v) sprintf('%d:%.6g', j, v), rayIndex(:)', full(rayValue(:))', ...
    'UniformOutput', false), ' ');
verdicts = {'does not reproduce', 'reproduces'};
text = sprintf(['first ray that differs %d; LP records with %d rays held (%d): %s; first LP ' ...
    'objective %s; ray %d of this run %s; the traced rerun %s this run''s basis; LP parameters ' ...
    'not at their default: %s'], firstRay, firstRay - 1, numel(atRay), lpText, firstObjective, ...
    firstRay, rayText, verdicts{1 + isequal(tracedZpos, failedZpos)}, nonDefaultLPParameters());
end

function text = nonDefaultLPParameters()
% The LP parameters whose global value differs from their default, as 'name = value', or 'none':
% a value left by an earlier test of the session shows here (US5).
names = getCobraSolverParamsOptionsForType('LP');
current = cell(size(names));
defaults = cell(size(names));
[current{:}] = getCobraSolverParams('LP', names);
[defaults{:}] = getCobraSolverParams('LP', names, 'default');
changed = find(~cellfun(@isequaln, current, defaults));
text = strjoin(arrayfun(@(i) sprintf('%s = %s', names{i}, parameterValue(current{i})), changed, ...
    'UniformOutput', false), ', ');
if isempty(text)
    text = 'none';
end
end

function text = parameterValue(value)
% A parameter value as text: characters as they are, a numeric or logical scalar with %g, anything
% else as its class and size (US5).
if ischar(value)
    text = value;
elseif (isnumeric(value) || islogical(value)) && isscalar(value)
    text = sprintf('%g', value);
else
    text = sprintf('%s %s', class(value), mat2str(size(value)));
end
end

function assertTraceControls(model, options, Zpos, B)
% Negative controls of reproductionTrace, nonDefaultLPParameters and parameterValue, with the
% options and the basis Zpos of a reproduction that passed, and its reference B (US5).
tol = 1e-12 * max(1, full(max(abs(B(:)))));
% the reference altered in ray 3: the trace names ray 3, found with 2 rays held, and the rerun
% returns this run's basis
alteredReference = B;
column = find(B(3, :), 1);
alteredReference(3, column) = B(3, column) + 10 * tol;
trace = reproductionTrace(model, options, alteredReference, Zpos);
assert(contains(trace, 'first ray that differs 3; LP records with 2 rays held (1): LP record 3: ') && ...
    contains(trace, ', objective ') && contains(trace, 'the traced rerun reproduces this run'), ...
    'The trace must name the altered ray and the LP that found it: %s', trace);
% the run altered in ray 1: the trace names ray 1 and its entries, and the rerun differs from it
alteredRun = Zpos;
column = find(Zpos(1, :), 1);
alteredRun(1, column) = Zpos(1, column) + 10 * tol;
trace = reproductionTrace(model, options, B, alteredRun);
assert(contains(trace, 'first ray that differs 1; LP records with 0 rays held (1): LP record 1: ') && ...
    contains(trace, sprintf('ray 1 of this run %d:', column)) && ...
    contains(trace, 'the traced rerun does not reproduce this run'), ...
    'The trace must name the first ray and say that the rerun differs from the run: %s', trace);
% a reference with one ray fewer: the common rays agree, so the first ray that differs is the next
trace = reproductionTrace(model, options, B(1:end - 1, :), Zpos);
assert(contains(trace, sprintf('first ray that differs %d; LP records with %d rays held (1)', ...
    size(B, 1), size(B, 1) - 1)), 'The trace must name the ray after the common ones: %s', trace);
% an LP parameter changed from its default is listed, and restored
feasTolBefore = getCobraSolverParams('LP', 'feasTol');
restoreFeasTol = onCleanup(@() changeCobraSolverParams('LP', 'feasTol', feasTolBefore));
changeCobraSolverParams('LP', 'feasTol', 1e-7);
listed = nonDefaultLPParameters();
changeCobraSolverParams('LP', 'feasTol', feasTolBefore);
assert(contains(listed, 'feasTol = 1e-07'), 'A changed LP parameter must be listed: %s', listed);
assert(~contains(nonDefaultLPParameters(), 'feasTol = 1e-07'), 'The LP parameter must be restored.');
clear restoreFeasTol
assert(strcmp(parameterValue('abc'), 'abc') && strcmp(parameterValue(2), '2') && ...
    strcmp(parameterValue({1}), 'cell [1 1]'), 'Parameter values must be written as text.');
end
