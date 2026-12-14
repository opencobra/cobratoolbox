function [Zpos, Z, status] = greedyExtremeRayBasis(model, param)
% Computes a non-negative basis for the left/right nullspace of the stoichiometric
% matrix using optimization to pick random extreme rays, then test a
% posteriori if each is linearly independent from the existing stored
% extreme rays.
%
% Each ray is accepted against an accuracy target DERIVED from the singular-value
% separation that a rank determination needs, so that a matrix augmented with the
% returned basis has a well-defined numerical rank. A ray that cannot meet the
% target is dropped and the search continues.
%
% Where `model.S` is too badly scaled for that accuracy to be obtainable at all, no
% basis is returned and `status` carries a diagnosis naming what is badly scaled, by
% how much, and what repair is indicated.
%
% USAGE:
%
%    [Zpos, Z, status] = greedyExtremeRayBasis(model, param)
%    Gives Zpos*N = 0 or Zpos*S = 0
%    Gives Z*N = 0 or Z*S = 0
%
%    param.leftRight = 'right' computes the right nullspace instead:
%    Gives N*Zpos = 0 or S*Zpos = 0
%    Gives N*Z = 0 or S*Z = 0
%
%    Every guarantee below holds IDENTICALLY in both modes. The right nullspace is
%    computed by transposing the operative matrix, which is incidental to the
%    mathematics, so the accuracy target, the regime classification, the status and
%    the completeness rule all carry over unchanged. Read "left nullspace" throughout
%    as "the requested nullspace".
%
% NOTE:
%
%    CHANGE OF DEFAULT NUMERICAL BEHAVIOUR, September 2026, feature
%    20260914-204640-greedy-left-nullspace-conditioning. Rays were previously
%    accepted at an absolute residual of `param.feasTol` (default 1e-6). A basis
%    accepted at that tolerance is accurate to about seven digits, which is not
%    enough for a matrix augmented with it to have a well-defined numerical rank:
%    the singular values that should be zero smear across many orders of
%    magnitude and independent rank routines return different integers.
%    Acceptance is now judged against `status.accuracyTarget`, derived per call.
%    `param.feasTol` is still accepted and may TIGHTEN acceptance, but it can no
%    longer loosen it above the derived target. Results computed with the
%    previous default are NOT reproducible through this function; reproducing
%    them requires a release of the toolbox predating this change.
%
%    CHANGE OF DEFAULT NUMERICAL BEHAVIOUR, October 2026, feature
%    20261003-132730-greedy-recon3d-stall. Each candidate ray is now judged, and
%    returned, as the LP solver computed it, with negative entries clipped to zero.
%    Previously it was judged after `findExtremePool` had zeroed every entry below
%    `10*feasTol`. That truncation turned exact vertices into inaccurate ones: on the
%    Recon3D internal matrix (5824 x 8748, left nullity 251) the search stalled at 237
%    rays after 884 accuracy rejections, and with no `maxTime` set it then ran for the
%    full default budget. It now returns all 251 rays in under a minute. Returned rays
%    may therefore carry small positive entries that were formerly zeroed. They are
%    exact, and every row still meets `status.acceptanceTarget`. Accuracy rejections
%    now also count toward the stall detection, so they escalate to the targeted
%    objective as dependence failures always did. The shortfall classification uses a
%    maximal-support LP, so `shortfallKind` reports `'sampling'` where it formerly
%    reported a false `'structural'`.
%
%    CHANGE OF DEFAULT NUMERICAL BEHAVIOUR, October 2026, feature
%    20261025-235131-greedy-initial-basis. When random objectives stall, the search aims
%    its objective at the direction `g` of the nullspace that the rays held do not yet
%    span. The sign of `g` comes from an SVD and is arbitrary, and when the maximum of
%    `g'*w` is zero the vertex returned can lie in the span of the rays held, which was
%    counted as a failure. At least one of `+g` and `-g` has a positive maximum, and its
%    optimal vertex is a new extreme ray (moietyRank manuscript, Proposition
%    prop:mr:left-basis (c)), so a targeted candidate that is accurate but linearly
%    dependent is now re-solved once with the opposite sign before a failure is counted.
%    The retry draws nothing from the random stream: a run in which it never fires,
%    `status.nSignRetries = 0`, returns exactly what it returned before. The same feature
%    adds `param.initialBasis`, which completes a supplied partial basis instead of
%    computing one from scratch; without it nothing else changes. Feature
%    20261106-213424-greedy-basis-reconcile adds `param.checkpointFile`, which saves the
%    accepted rays during the search and on every exit, in a form that can be passed back
%    as `param.initialBasis` to resume; without it nothing else changes.
%
%    CHANGE OF DEFAULT NUMERICAL BEHAVIOUR, November 2026, feature
%    20261114-195926-greedy-orthogonal-directions. Each random objective is now biased toward
%    the part of the nullspace that the rays already held do not span: a random direction,
%    uniform over that part, is mixed into the uniform draw with a weight that rises from 0
%    with the fraction of rays found (`param.orthogonalBias`, default true). Late in the
%    search a uniform draw points almost entirely into the span of the rays held, so its
%    vertex is usually dependent; once every metabolite is covered, the zeroed draw is
%    all zero and its vertex arbitrary, and the objective is then the unspanned direction
%    alone. On the Recon3D internal matrix (left nullity 251, gurobi, 5 seeds) the last 26
%    rays now take 26 LP solves instead of a median of 81, a full run takes 251 instead of
%    301 and 23.5 s instead of 32.3 s, and with maxNewBasisTime = 0.15 s every seed
%    completes where every unbiased run restarted until its budget ran out. The extra
%    random numbers change the random stream, so a seeded run returns a different, equally
%    valid, basis than before; `param.orthogonalBias = false` reproduces earlier results
%    exactly. Acceptance, the stall remedies and every `status` field are unchanged.
%
%    CHANGE OF DEFAULT NUMERICAL BEHAVIOUR, November 2026, feature
%    20261114-235801-sparse-left-nullspace-basis. The search now aims for the sparsest
%    non-negative basis (`param.sparseBasis`, default true). Each LP is anchored on a
%    reachable metabolite that no held ray covers yet (then on a direction orthogonal to
%    the held span), so every candidate is independent and the sparsest is accepted first;
%    afterwards an exchange pass replaces the largest rays with sparser ones while the basis
%    keeps full rank (`param.sparseExchangeAttempts`). On the ecoli_core internal matrix the
%    basis has 241-242 non-zeros (exact minimum 238) against 244-255 before; on the Recon3D
%    internal matrix (gurobi, 5 seeds) the median weight falls from 41,781 to 34,569 non-zeros
%    (-17%) at 1.7 times the wall time. A seeded run returns a different, equally valid,
%    basis than before; `param.sparseBasis = false` reproduces earlier results exactly.
%    Acceptance, the accuracy target and every earlier `status` field are unchanged.
%
%    CHANGE OF DEFAULT NUMERICAL BEHAVIOUR, November 2026, feature
%    20261115-192306-greedy-lusol-sparse-basis. The basis now starts from the LUSOL nullspace
%    basis that the function already computes. After a row permutation that basis is [X; I], so
%    each column is a fundamental circuit, and a sign-definite column is an EXACT extreme ray,
%    found without an LP (`param.lusolSeed`, default true). The directions it leaves are filled by
%    a pooled completion (`param.remainingDirections = 'pooled'`, the default): anchored LPs posed
%    in the coordinates of the LUSOL basis, with the matroid greedy rule applied to every candidate
%    generated. `param.sparseBasis` now defaults to false: the pooled completion replaces it as the
%    default sparsity aim. On the ecoli_core internal matrix the basis weight is the exact minimum,
%    238 non-zeros, for 10 of 10 seeds (255 with the search alone). On Recon3T fullRankFR (5,795 x
%    8,734, left nullity 236, gurobi, 5 seeds) 220 rays come from the seed and the weight is 31,700
%    to 31,703 (median 31,700) in a median 9.1 s, against a median 32,131 in 24.2 s with the search
%    alone and 35,658 in 38.5 s with the previous defaults. An opt-in exact mode, `'milp'`, then
%    exchanges rays for strictly sparser ones until none can be replaced and reports a certified
%    global minimum; it certifies ecoli_core in 2 s, but on Recon3T a 2 h budget gave one exchange
%    (31,677 non-zeros) without completing the certificate, so it is never on by default. Without LUSOL
%    (Windows, or `lusol_obj` not on the path) the function warns once and runs the search alone.
%    A seeded run returns a different, equally valid, basis than before.
%    `param.lusolSeed = false, param.remainingDirections = 'search', param.sparseBasis = true`
%    reproduces the previous release exactly, and the same with `param.sparseBasis = false` the
%    release before feature 20261114-235801. Acceptance, the accuracy target and every earlier
%    `status` field are unchanged.
%
%    CHANGE OF DEFAULT NUMERICAL BEHAVIOUR, December 2026, feature
%    20261211-155631-fix-three-ci-tests. Two directions took their sign from a factorisation
%    that leaves it arbitrary, so the same seeded call found other rays on another MATLAB
%    release (R2024b against R2025a). The basis of the orthogonal bias is now the Q factor of
%    a QR factorisation with a positive diagonal of R, which is unique, instead of `orth`
%    (an SVD); and the targeted direction, a leading singular vector, is oriented so that its
%    entry of largest magnitude is positive. With the bias on, or once a targeted objective is
%    used, a seeded run can return a different, equally valid, basis than the release before;
%    with `param.orthogonalBias = false` and no targeted objective nothing changes. Where
%    LUSOL is not available the nullspace basis itself comes from `null`, an SVD, and the
%    rays can still differ between MATLAB releases. Acceptance and every `status` field are
%    unchanged.
%
%
% INPUT:
%    model:      COBRA model structure with fields:
%
%                  * .S - `m x (n + k)` stoichiometric matrix, where `n` are internal reactions and `k` are exchange reactions
%                  * .SConsistentRxnBool - `n x 1` boolean of stoichiometrically consistent reactions (used when `param.internalStoichiometriMatrixLeftNullspace` is true)
%
% OPTIONAL INPUT:
%    param:      structure of optional parameters:
%
%                  * .printLevel - verbosity level (default = 1)
%                  * .leftRight - `'left'` or `'right'` nullspace to compute (default = `'left'`)
%                  * .internalStoichiometriMatrixLeftNullspace - if true, restrict `model.S` to `model.SConsistentRxnBool` (default = 0)
%                  * .maxTime - TOTAL time budget in seconds across restarts (default = `param.maxNewBasisTime`, which reproduces the historical behaviour)
%                  * .maxNewBasisTime - seconds to persist without finding a new basis vector before declaring a dead end and restarting from fresh randomness (default = 10000)
%                  * .maxElementsForSpectrum - largest `numel` of the operative matrix for which the dense spectrum is computed to derive the accuracy target and assess the regime; above it the target falls back to `eps*normest` and the regime is `'notAssessed'` (default = 1e8)
%                  * .feasTol - may TIGHTEN ray acceptance below the derived accuracy target; it can no longer loosen it above that target (default = 1e-6, which no longer loosens)
%                  * .solver - LP solver nominated for the duration of this call, restored afterwards on every exit path (default = `'gurobi'`, which returns exact vertices; falls back if it is not installed). Set to `''` to use the session's solver unchanged
%                  * .initialBasis - supplied partial basis to complete (default = `[]`, none). Left mode: `k x m`, one candidate per row; right mode: `n x k`, one candidate per column, where `m` and `n` are the dimensions of the operative matrix after any consistency restriction. A candidate is rejected if any entry is negative, or if it misses the accuracy target that every accepted ray must meet; of the rest, those that raise the rank are kept in supplied order and the others are reported as dependent. Kept candidates are returned unchanged as the leading rows (right mode: columns) of `Zpos`, survive every restart, and only the missing rays are searched for; if they already span the nullspace no LP is solved
%                  * .orthogonalBias - bias each random objective toward the part of the nullspace the rays held do not span, more strongly as the basis fills (default = true). false reproduces the objectives, the random stream and the results of earlier releases exactly. Not applied when the nullspace basis has more than `.maxElementsForSpectrum` elements
%                  * .sparseBasis - aim for the sparsest non-negative basis, with the fewest non-zeros in `Zpos` (default = false since feature 20261115-192306, whose pooled completion replaces it; it applies to directions the search still has to find): each candidate is an anchored LP that minimises the support of a ray independent of the rays held, candidates are accepted sparsest first, and an exchange pass then replaces large rays with sparser ones while the basis keeps full rank. false reproduces the objectives, the random stream and the results of earlier releases exactly. Acceptance (accuracy target, rank, non-negativity) is unchanged
%                  * .sparseExchangeAttempts - anchored LPs tried per large ray in the exchange pass (default = 10); 0 skips the pass and keeps the anchored construction
%                  * .lusolSeed - start from the sign-definite columns of the LUSOL nullspace basis, which are exact extreme rays, held after any kept `initialBasis` vectors and judged like them (default = true). false only to reproduce earlier releases; without LUSOL there is no seed and the `greedyExtremeRayBasis:noLUSOL` warning names `computer('arch')`
%                  * .remainingDirections - how the directions the seed leaves are filled: `'pooled'` (default) pooled anchored LPs in the coordinates of the LUSOL basis and the matroid greedy rule over the pool; `'search'` the randomised search; `'milp'` (opt-in only, slower) `'pooled'`, then MILP exchanges with exact verification until no ray can be replaced by a strictly sparser one, which certifies a global minimum of `nnz(Zpos)` over bases containing the kept `initialBasis` vectors. Every strategy starts from the LUSOL seed; without LUSOL `'pooled'` falls back to `'search'` and `'milp'` exchanges on the basis the search returns
%                  * .remainingPoolSize - anchors per round of the pooled completion (default = 20)
%                  * .milpTimeLimit - seconds per MILP in `'milp'` (default = 300); the whole mode also stops at `param.maxTime`
%                  * .testHook - TEST ONLY; absent by default, which leaves the search unchanged. `.lusolUnavailable` (logical) behaves as without LUSOL; `.noPoolGreedy` (logical) skips the final pool greedy of the pooled completion. `.targetedSignFirst` (+1 or -1) multiplies the targeted direction, which is always oriented so that its largest-magnitude entry is positive, so -1 tries the opposite sign first; `.forceTargeted` (logical) uses the targeted objective whenever some rays are held and some are missing, without waiting for a stall, and skips the anchored candidates; `.biasSchedule` (`'linear'`, `'quadratic'` or `'step'`) replaces the default schedule of the orthogonal bias weight, for comparing schedules; `.sparsePoolSize` and `.sparseExchangeThreshold` replace the default pool size and exchange threshold of the sparsest basis aim
%                  * .checkpointFile - MAT-file to which the accepted rays are written while the search runs and on EVERY exit path: normal return, time budget, error and interrupt; a process stopped by signal has lost at most `checkpointInterval` seconds of rays. It holds the LARGEST basis accepted across restarts, always beginning with the kept supplied vectors, as `Zpos` in the caller's orientation (left mode: `k x m`; right mode: `n x k`), with `nBases`, `leftRight`, `raysExpected`, `acceptanceTarget`, `operativeFingerprint`, `elapsedTime`, `savedUtc` and `final` (true only for the verified basis written on return). Resume an interrupted run on the same model and mode with `C = load(file); param.initialBasis = C.Zpos;` (default = `''`, no checkpoint)
%                  * .checkpointInterval - seconds between checkpoint writes during the search; a write happens at the top of the loop or on acceptance once this much time has passed and unsaved rays exist (default = 300)
%
% OUTPUTS:
%    Zpos:       non-negative linear basis for the left (right) nullspace of N (internal = 1) or S (internal = 0)
%    Z:          linear basis for the left (right) nullspace of N (internal = 1) or S (internal = 0)
%    status:     structure a caller can branch on without parsing console text. Populated
%                on EVERY call, and complete whether or not printing is enabled:
%
%                  * .outcome - one of `'complete'`, `'incomplete'`, `'emptyNullspace'`, `'badlyScaled'`, `'missingField'`; mutually exclusive and exhaustive
%                  * .terminationReason - `'basisComplete'`, `'timeBudget'`, `'accuracyRejection'` or `'notAttempted'`
%                  * .regime - `'wellScaled'`, `'badlyScaled'` or `'notAssessed'`
%                  * .nullspaceSide - which nullspace was requested
%                  * .operativeMatrixSize - size of the matrix actually classified and operated on, after any consistency restriction and transposition
%                  * .message - one human-readable sentence; the console text says the same thing
%                  * .accuracyTarget - the derived residual target each accepted ray had to meet
%                  * .accuracyTargetDerived - true if derived from the spectrum, false if the fallback was used
%                  * .acceptanceTarget - the target actually applied, after any tightening by `param.feasTol`
%                  * .residualAbsolute - largest per-row residual `max(abs(Zpos*Sop), [], 2)` measured on the RETURNED basis, the same metric ray acceptance uses. A row exceeding the target is dropped rather than returned, so this never exceeds `.acceptanceTarget`
%                  * .residualScaled - the same, divided by `norm(Zpos)*norm(Sop)`; reported ALONGSIDE the absolute form, never instead of it
%                  * .nonNegative - non-negativity of `Zpos`, asserted on the returned basis
%                  * .impliedNullity - nullity implied by the returned basis
%                  * .independentRank - rank of the operative matrix, computed independently of the basis
%                  * .scalingValue - smallest non-zero singular value of the operative matrix, reported on every call
%                  * .scalingBoundary - the regime boundary it is compared against, reported on every call
%                  * .raysFound - rays actually ACCEPTED; always equals `size(Zpos, 1)`, because the basis is trimmed to the rays found and never padded with all-zero rows. Judge completeness by comparing it with `.raysExpected`, or by reading `.outcome`
%                  * .raysExpected - rays sought
%                  * .raysExpectedIsEstimate - ALWAYS true: `raysExpected` comes from a rank computation, so it is a target, not ground truth
%                  * .raysRejectedForAccuracy - candidates dropped for failing the accuracy target
%                  * .raysRejectedForDependence - candidates dropped as linearly dependent
%                  * .timedOut - true if the search stopped on its total time budget
%                  * .nRestarts - times the search hit a dead end and restarted from fresh randomness
%                  * .nStallEscalations - times consecutive failed attempts (empty solve, accuracy rejection or dependence) reached the threshold at which the search escalates to its stall remedies
%                  * .nTargetedObjectives - times the search aimed the objective at the unspanned part of the nullspace instead of drawing at random
%                  * .shortfallKind - `'none'`, `'sampling'` (reachable but not found), `'structural'` (not reachable with non-negative weights) or `'notAssessed'`
%                  * .attainableDimension - dimension actually reachable with non-negative weights; equals `.raysExpected` under stoichiometric consistency and is smaller otherwise
%                  * .attainableDimensionAssessed - whether that was determined rather than assumed
%                  * .spectrumTime - seconds spent on the spectrum that derives the accuracy target and regime (0 if it was not computed)
%                  * .elapsedTime - seconds for this call
%                  * .solverRequested - the solver nominated by `param.solver`
%                  * .solverUsed - the solver actually used, which differs if the nominated one was unavailable
%                  * .solverChanged - whether this call switched solver and restored it afterwards
%                  * .initialBasisSupplied - number of candidates in `param.initialBasis` (0 if none)
%                  * .initialBasisKept - number kept, which are the leading rows (right mode: columns) of `Zpos`
%                  * .initialBasisKeptIndex - their indices in supplied order
%                  * .initialBasisDependent - number dropped as linearly dependent on those kept before them
%                  * .initialBasisDependentIndex - their indices
%                  * .initialBasisRejected - number rejected as negative or inaccurate; never returned
%                  * .initialBasisRejectedIndex - their indices
%                  * .initialBasisRejectedReason - `'negative'` or `'accuracy'` for each, aligned with the indices
%                  * .raysAdded - rays found by the search, i.e. `.raysFound` minus `.initialBasisKept`
%                  * .nSignRetries - targeted candidates re-solved with the opposite sign
%                  * .nLPSolves - LPs solved by the search with the nominated solver, sign retries and anchored LPs included (0 when the supplied basis is already complete); excludes the shortfall-classification LP and the reachability LP of the sparsest basis aim
%                  * .checkpointFile - the checkpoint file written, or `''` if none was set or the call returned before the search
%                  * .orthogonalBias - `'on'`, `'off'` (`param.orthogonalBias = false`) or `'notInitialised'` (the nullspace basis exceeds `param.maxElementsForSpectrum`, or the call returned before the search); in the last two cases the objectives were unbiased
%                  * .nBiasedObjectives - objectives passed to the LP with a non-zero orthogonal bias weight; targeted objectives and sign retries are not counted
%                  * .sparseBasis - `'on'`, `'off'` (`param.sparseBasis = false`), `'cutShort'` (`param.maxTime` ended the construction or the exchange pass; the basis returned is still verified) or `'notAttempted'` (the call returned before the search)
%                  * .basisNonzeros - `nnz(Zpos)`, the weight of the returned basis
%                  * .maxRowSupport - the largest number of non-zeros in one ray of `Zpos` (0 if empty)
%                  * .nAnchoredObjectives - anchored LPs solved, in the construction and the exchange pass
%                  * .nExchanges - rays replaced by a sparser one in the exchange pass
%                  * .lusolAvailable - LUSOL was found for `computer('arch')` (and `lusol_obj` is on the path)
%                  * .lusolSeed - `'on'`, `'off'` (`param.lusolSeed = false`), `'unavailable'` (no LUSOL) or `'notAttempted'` (the call returned before the seed, the supplied basis was complete, or `param.maxTime` was already exhausted)
%                  * .lusolSeedCandidates, .lusolSeedKept, .lusolSeedDependent, .lusolSeedRejected - sign-definite LUSOL columns, and how many were kept, found dependent (on kept `initialBasis` vectors) or rejected
%                  * .remainingDirections - strategy used: `'pooled'`, `'search'`, `'milp'`, `'pooledFellBack'` (a non-LUSOL basis without private rows) or `'notAttempted'`
%                  * .raysPooled, .nPooledLPs, .pooledCutShort - rays kept from the pooled completion, its LPs (also counted in `nLPSolves`), and whether `param.maxTime` cut it short
%                  * .nMilpSolves, .nMilpExchanges, .milpCutShort - MILPs solved, rays replaced, and whether `param.maxTime` cut the exchange short (all 0/false unless `'milp'`)
%                  * .globalMinimumCertified - true only in `'milp'` when the final pass proved, MILP by MILP, that no ray can be replaced by a strictly sparser independent one; exact up to replacements whose coordinate along a ray is below 1e-3 per unit mass
%
%                Candidates the search judged are counted by `.raysRejectedForAccuracy` and `.raysRejectedForDependence` exactly as before; supplied candidates are never counted there. If kept candidates outnumber the estimated nullity, every one is still returned, `.outcome` is `'complete'`, and the warning `greedyExtremeRayBasis:keptExceedsNullity` is raised.
%
%                In the `'badlyScaled'` outcome it additionally carries the diagnosis:
%
%                  * .scalingQuantity - which quantity is badly scaled
%                  * .scalingBoundaryBasis - what that boundary is derived from
%                  * .recommendedRepair - the repair to `model.S` that is indicated
%
%                In the `'missingField'` outcome it instead carries:
%
%                  * .missingFieldName - the absent field
%                  * .howToObtain - how to supply or compute it
%
% EXAMPLE:
%
%    param.printLevel = 0;
%    [Zpos, Z, status] = greedyExtremeRayBasis(model, param);
%    switch status.outcome
%        case 'complete'        % safe to augment; status.residualScaled certifies it
%        case 'incomplete'      % valid but spans less than the full nullspace
%        case 'emptyNullspace'  % correct: there is no left nullspace
%        case 'badlyScaled'     % no basis obtainable; see status.recommendedRepair
%        case 'missingField'    % see status.missingFieldName
%    end
%
%    % complete a set of conserved moiety vectors, keeping them as the first rows
%    param.initialBasis = L0;
%    [Zpos, ~, status] = greedyExtremeRayBasis(model, param);
%    addedRays = Zpos(status.initialBasisKept+1:end, :);

if ~exist('param','var')
    param = struct();
end

if ~isfield(param,'printLevel')
    param.printLevel = 1;
end

if ~isfield(param,'leftRight')
    param.leftRight = 'left';
end

if ~isfield(param,'internalStoichiometriMatrixLeftNullspace')
    param.internalStoichiometriMatrixLeftNullspace = 0;
end

if ~isfield(param,'maxNewBasisTime')
    param.maxNewBasisTime = 10000;
end
if ~isfield(param,'maxTime')
    % Total budget across restarts. Defaulting it to the per-basis budget reproduces
    % the historical behaviour, where both timeout checks tested the same value and
    % the first to expire ended the run. A caller wanting restarts sets
    % param.maxTime > param.maxNewBasisTime.
    %
    % The previous guard tested `maxNewBasisTime` but assigned `maxTime`, so a caller
    % who supplied `maxNewBasisTime` and not `maxTime` left `maxTime` never set.
    param.maxTime = param.maxNewBasisTime;
end

if ~isfield(param,'feasTol')
    param.feasTol = 1e-6;
end

if ~isfield(param,'maxElementsForSpectrum')
    % Largest operative matrix whose dense spectrum is computed to derive the accuracy
    % target and assess the regime. Set by measured cost: 5.3 s for the 5824 x 8748
    % Recon3D operative matrix, 8.3 s at 1e8 elements (research.md R3 of feature
    % 20261003-132730-greedy-recon3d-stall). The previous hard-coded 5e7 put Recon3D, at
    % 5.09e7 elements, just outside it.
    param.maxElementsForSpectrum = 1e8;
end


if isfield(param,'solver')
    if strcmp(param.solver,'mosek')
        error('needs an LP solver that returns exact VERTICES, e.g., gurobi')
    end
else
    % This routine needs an LP solver that returns exact VERTICES. Measured on
    % iDopaNeuroC: gurobi returns a basis on every solve and clears the derived accuracy
    % target, reaching 105 of 105 rays in about 5 s, while mosek's interior-point path
    % returns no basis, sits at ~1e-12 per ray against a ~1.19e-12 target, and stalls at
    % 99 of 105. The solver therefore matters more than any parameter here, so gurobi is
    % preferred by default rather than inheriting whatever the session happens to use.
    %
    % Set param.solver = '' to disable nomination and use the session's solver as-is.
    param.solver = 'gurobi';
end

% Switch to the nominated solver for the duration of this call only, and restore the
% caller's solver on EVERY exit path -- the normal return, the three early returns, and
% the error throws. onCleanup is used rather than a restore statement precisely because
% a `return` or an error would skip the latter, and a routine that silently leaves the
% session on a different solver is worse than one that never switched.
solverRequested = param.solver;
solverOnEntry = CobraSolverState.getSolver('LP');
solverUsed = solverOnEntry;
solverChanged = false;
if ~isempty(solverRequested) && ~strcmp(solverRequested, solverOnEntry)
    if changeCobraSolver(solverRequested, 'LP', 0)
        solverUsed = solverRequested;
        solverChanged = true;
    else
        % The nominated solver is not installed. Fall back through solvers that return
        % vertices, and failing that keep the caller's own, which at least works here.
        fallbackSolvers = {'gurobi', 'ibm_cplex', 'glpk'};
        for iFallback = 1:numel(fallbackSolvers)
            if strcmp(fallbackSolvers{iFallback}, solverOnEntry)
                continue
            end
            if changeCobraSolver(fallbackSolvers{iFallback}, 'LP', 0)
                solverUsed = fallbackSolvers{iFallback};
                solverChanged = true;
                break
            end
        end
        if param.printLevel > 0
            fprintf('%s\n', ['greedyExtremeRayBasis: ' solverRequested ' is not ' ...
                'available; using ' solverUsed ' instead.']);
        end
    end
end
if solverChanged
    restoreSolver = onCleanup(@() changeCobraSolver(solverOnEntry, 'LP', 0));
end

if ~isfield(param,'compareSolvers')
    % Paired-comparison instrumentation. Empty is OFF and MUST be inert: with it empty
    % the routine takes the same code path, consumes the random stream identically and
    % returns the same result as before this instrumentation existed.
    param.compareSolvers = {};
end

if ~isfield(param,'solverSettings')
    % Caller override for the built-in tuned sets. Empty means "use whatever the tuned
    % set for the active solver provides, or the solver's defaults if there is none".
    param.solverSettings = struct();
end

if ~isfield(param, 'initialBasis')
    param.initialBasis = [];
end

% Checkpoint (feature 089 large-model-solver-speed, reconciled with the supplied-basis
% semantics in feature 20261106-213424-greedy-basis-reconcile). Inert when absent. On a
% whole-body model a 10 h search reached 2206 of 2212 rays and stopped on its time
% budget, and the accepted rays were lost because nothing was written; the accepted rays
% are therefore saved throughout the search and on every exit path, in the caller's
% orientation, so that a later call resumes with param.initialBasis = C.Zpos.
if ~isfield(param, 'checkpointFile')
    param.checkpointFile = '';
end
if ~isfield(param, 'checkpointInterval')
    param.checkpointInterval = 300;
end

% Orthogonal bias of the random objectives (feature 20261114-195926-greedy-orthogonal-
% directions). On by default; false reproduces the objectives, the consumption of the random
% stream and the results of the function before that feature exactly.
if ~isfield(param, 'orthogonalBias') || isempty(param.orthogonalBias)
    param.orthogonalBias = true;
end
if ~(isscalar(param.orthogonalBias) && (islogical(param.orthogonalBias) || ...
        (isnumeric(param.orthogonalBias) && any(param.orthogonalBias == [0 1]))))
    error('greedyExtremeRayBasis:invalidParam', ...
        'param.orthogonalBias must be a logical scalar (true or false).');
end
param.orthogonalBias = logical(param.orthogonalBias);

% TEST ONLY. The sign of the targeted direction comes from an SVD and is arbitrary, and
% the targeted step is normally reached only after a stall, so recovery from the wrong
% sign cannot otherwise be demonstrated deterministically. Absent, the search behaves
% exactly as without it.
targetedSignFirst = 1;
forceTargeted = false;
if isfield(param, 'testHook') && isstruct(param.testHook)
    if isfield(param.testHook, 'targetedSignFirst') && ~isempty(param.testHook.targetedSignFirst)
        targetedSignFirst = sign(param.testHook.targetedSignFirst);
    end
    if isfield(param.testHook, 'forceTargeted') && ~isempty(param.testHook.forceTargeted)
        forceTargeted = logical(param.testHook.forceTargeted);
    end
end
% TEST ONLY: the schedule of the orthogonal bias weight, used to compare schedules (feature
% 20261114-195926, task T011). Absent, the default schedule applies.
biasSchedule = 'default';
if isfield(param, 'testHook') && isstruct(param.testHook) && isfield(param.testHook, 'biasSchedule') ...
        && ~isempty(param.testHook.biasSchedule)
    biasSchedule = param.testHook.biasSchedule;
end

% Sparsest basis aim (feature 20261114-235801-sparse-left-nullspace-basis). Off by default since
% feature 20261115-192306-greedy-lusol-sparse-basis, whose pooled completion replaces it as the
% default sparsity aim (on Recon3D/Recon3T it made the basis heavier and on prepared Harvey about 4x
% heavier); true applies it to the directions the search still has to find.
if ~isfield(param, 'sparseBasis') || isempty(param.sparseBasis)
    param.sparseBasis = false;
end
if ~(isscalar(param.sparseBasis) && (islogical(param.sparseBasis) || ...
        (isnumeric(param.sparseBasis) && any(param.sparseBasis == [0 1]))))
    error('greedyExtremeRayBasis:invalidParam', ...
        'param.sparseBasis must be a logical scalar (true or false).');
end
param.sparseBasis = logical(param.sparseBasis);
if ~isfield(param, 'sparseExchangeAttempts') || isempty(param.sparseExchangeAttempts)
    param.sparseExchangeAttempts = 10;
end
if ~(isscalar(param.sparseExchangeAttempts) && isnumeric(param.sparseExchangeAttempts) && ...
        isreal(param.sparseExchangeAttempts) && isfinite(param.sparseExchangeAttempts) && ...
        param.sparseExchangeAttempts >= 0 && param.sparseExchangeAttempts == round(param.sparseExchangeAttempts))
    error('greedyExtremeRayBasis:invalidParam', ...
        'param.sparseExchangeAttempts must be a non-negative integer.');
end
% TEST ONLY: the candidate pool size and the exchange threshold, used to choose their defaults
% (feature 20261114-235801, task T010). Absent, the defaults apply.
sparsePoolSizeHook = [];
sparseThresholdHook = [];
if isfield(param, 'testHook') && isstruct(param.testHook)
    if isfield(param.testHook, 'sparsePoolSize') && ~isempty(param.testHook.sparsePoolSize)
        sparsePoolSizeHook = param.testHook.sparsePoolSize;
    end
    if isfield(param.testHook, 'sparseExchangeThreshold') && ~isempty(param.testHook.sparseExchangeThreshold)
        sparseThresholdHook = param.testHook.sparseExchangeThreshold;
    end
end

% LUSOL seed and completion of the remaining directions (feature
% 20261115-192306-greedy-lusol-sparse-basis). The basis starts from the sign-definite columns of
% the LUSOL nullspace basis, which are exact extreme rays, and the directions they leave are
% filled by the pooled completion ('pooled', default), the randomised search ('search'), or the
% pooled completion followed by MILP exchanges to a certified minimum ('milp', opt-in only).
if ~isfield(param, 'lusolSeed') || isempty(param.lusolSeed)
    param.lusolSeed = true;
end
if ~(isscalar(param.lusolSeed) && (islogical(param.lusolSeed) || ...
        (isnumeric(param.lusolSeed) && any(param.lusolSeed == [0 1]))))
    error('greedyExtremeRayBasis:invalidParam', ...
        'param.lusolSeed must be a logical scalar (true or false).');
end
param.lusolSeed = logical(param.lusolSeed);
if ~isfield(param, 'remainingDirections') || isempty(param.remainingDirections)
    param.remainingDirections = 'pooled';
end
if ~((ischar(param.remainingDirections) || (isstring(param.remainingDirections) && ...
        isscalar(param.remainingDirections))) && ...
        any(strcmp(char(param.remainingDirections), {'pooled', 'search', 'milp'})))
    error('greedyExtremeRayBasis:invalidParam', ...
        'param.remainingDirections must be ''pooled'', ''search'' or ''milp''.');
end
param.remainingDirections = char(param.remainingDirections);
if ~isfield(param, 'remainingPoolSize') || isempty(param.remainingPoolSize)
    param.remainingPoolSize = 20;
end
if ~(isscalar(param.remainingPoolSize) && isnumeric(param.remainingPoolSize) && ...
        isreal(param.remainingPoolSize) && isfinite(param.remainingPoolSize) && ...
        param.remainingPoolSize >= 1 && param.remainingPoolSize == round(param.remainingPoolSize))
    error('greedyExtremeRayBasis:invalidParam', ...
        'param.remainingPoolSize must be a positive integer.');
end
if ~isfield(param, 'milpTimeLimit') || isempty(param.milpTimeLimit)
    param.milpTimeLimit = 300;
end
if ~(isscalar(param.milpTimeLimit) && isnumeric(param.milpTimeLimit) && ...
        isreal(param.milpTimeLimit) && param.milpTimeLimit > 0)
    error('greedyExtremeRayBasis:invalidParam', ...
        'param.milpTimeLimit must be a positive scalar (seconds).');
end
% TEST ONLY: behave as if LUSOL were unavailable, and skip the final pool greedy of the pooled
% completion. Absent, neither changes anything.
lusolUnavailableHook = false;
noPoolGreedyHook = false;
if isfield(param, 'testHook') && isstruct(param.testHook)
    if isfield(param.testHook, 'lusolUnavailable') && ~isempty(param.testHook.lusolUnavailable)
        lusolUnavailableHook = logical(param.testHook.lusolUnavailable);
    end
    if isfield(param.testHook, 'noPoolGreedy') && ~isempty(param.testHook.noPoolGreedy)
        noPoolGreedyHook = logical(param.testHook.noPoolGreedy);
    end
end
lusolInfo = emptyLusolInfo();

% Partition of the supplied basis into kept, dependent and rejected vectors. It is
% reported on every return path, including those that return before the supplied
% vectors can be judged, where the count supplied is recorded and nothing is kept.
% Candidates are rows in left mode and columns in right mode, as in the returned Zpos.
if strcmp(param.leftRight, 'right')
    nSuppliedVectors = size(param.initialBasis, 2);
else
    nSuppliedVectors = size(param.initialBasis, 1);
end
if isempty(param.initialBasis)
    nSuppliedVectors = 0;
end
initialBasisPartition = emptyInitialBasisPartition(nSuppliedVectors);


if param.internalStoichiometriMatrixLeftNullspace
    if ~isfield(model,'SConsistentRxnBool')
        [~, ~, ~, ~, ~, ~, model, ~] = findStoichConsistentSubset(model, 1, 0);
    end
end

if ~isfield(model,'SConsistentRxnBool')
    % The guard below reads this field on EVERY path, but it is only computed above
    % when param.internalStoichiometriMatrixLeftNullspace is set, whose default is 0.
    % A caller using default parameters therefore used to reach an undefined-field
    % error raised from inside this routine. Diagnose it instead, and return
    % gracefully, so the caller learns the field name and how to obtain it.
    %
    % This path is live rather than hypothetical: the in-repo caller
    % src/analysis/topology/extremeRays/optimalRays/optimalExtremePoolDriver.m:121
    % invokes this routine with no param argument at all.
    Zpos = [];
    Z = [];
    status = struct('outcome', 'missingField', 'terminationReason', 'notAttempted', ...
        'regime', 'notAssessed', 'nullspaceSide', param.leftRight, ...
        'operativeMatrixSize', size(model.S), 'scalingValue', NaN, ...
        'scalingBoundary', NaN, 'accuracyTarget', NaN, ...
        'accuracyTargetDerived', false, 'acceptanceTarget', NaN, ...
        'residualAbsolute', NaN, 'residualScaled', NaN, 'nonNegative', true, ...
        'impliedNullity', NaN, 'independentRank', NaN, 'raysFound', 0, ...
        'raysExpected', NaN, 'raysExpectedIsEstimate', true, ...
        'raysRejectedForAccuracy', 0, 'raysRejectedForDependence', 0, ...
        'timedOut', false, 'nRestarts', 0, 'nTargetedObjectives', 0, 'nStallEscalations', 0, 'spectrumTime', 0, 'shortfallKind', 'none', 'attainableDimension', 0, 'attainableDimensionAssessed', false, 'elapsedTime', 0, 'solverRequested', solverRequested, 'solverUsed', solverUsed, 'solverChanged', solverChanged, ...
        'missingFieldName', 'SConsistentRxnBool', ...
        'howToObtain', ['Set param.internalStoichiometriMatrixLeftNullspace = true ' ...
        'to have it computed by findStoichConsistentSubset, or supply ' ...
        'model.SConsistentRxnBool directly as an n x 1 logical over the reactions.'], ...
        'message', ['model.SConsistentRxnBool is required but absent, and was not ' ...
        'computed because param.internalStoichiometriMatrixLeftNullspace is false. ' ...
        'No basis returned.']);
    status = addInitialBasisStatus(status, initialBasisPartition, 0, 0, 0);
    status = addOrthogonalBiasStatus(status, param.orthogonalBias, 'notInitialised', 0);
    status = addSparseBasisStatus(status, 'notAttempted', [], 0, 0);
    status = addLusolStatus(status, lusolInfo);
    status.checkpointFile = '';   % returned before the search: nothing to checkpoint
    warning('greedyExtremeRayBasis:missingField', '%s %s', status.message, status.howToObtain);
    return;
end

if ~any(model.SConsistentRxnBool) %check if positive vector in left nullspace
    Zpos=[];
    Z=[]; % Returning empty vector for left nullspace so if it is expected matlab will keep running
    % status must be assigned on every return path, or a three-output caller gets
    % an "output argument not assigned" error instead of an answer.
    status = struct('outcome', 'emptyNullspace', 'terminationReason', 'notAttempted', ...
        'regime', 'notAssessed', 'nullspaceSide', param.leftRight, ...
        'operativeMatrixSize', size(model.S), 'accuracyTarget', NaN, ...
        'accuracyTargetDerived', false, 'acceptanceTarget', NaN, ...
        'residualAbsolute', NaN, 'residualScaled', NaN, 'nonNegative', true, ...
        'impliedNullity', 0, 'independentRank', NaN, 'scalingValue', NaN, ...
        'scalingBoundary', NaN, 'raysFound', 0, ...
        'raysExpected', 0, 'raysExpectedIsEstimate', true, ...
        'raysRejectedForAccuracy', 0, 'raysRejectedForDependence', 0, ...
        'timedOut', false, 'nRestarts', 0, 'nTargetedObjectives', 0, 'nStallEscalations', 0, 'spectrumTime', 0, 'shortfallKind', 'none', 'attainableDimension', 0, 'attainableDimensionAssessed', false, 'elapsedTime', 0, 'solverRequested', solverRequested, 'solverUsed', solverUsed, 'solverChanged', solverChanged, ...
        'message', ['No stoichiometrically consistent reaction, so there is no ' ...
        'positive vector in the left nullspace to find.']);
    status = addInitialBasisStatus(status, initialBasisPartition, 0, 0, 0);
    status = addOrthogonalBiasStatus(status, param.orthogonalBias, 'notInitialised', 0);
    status = addSparseBasisStatus(status, 'notAttempted', [], 0, 0);
    status = addLusolStatus(status, lusolInfo);
    status.checkpointFile = '';   % returned before the search: nothing to checkpoint
    return;
end

if param.internalStoichiometriMatrixLeftNullspace
    model.S = model.S(:,model.SConsistentRxnBool);
end

switch param.leftRight
    case 'right'
        model.S = model.S';
end

[nVar,nRxn]=size(model.S);

% Derive the accuracy target each accepted ray must meet, and the scaling regime, from
% the spectrum of the operative matrix. The derivation (Weyl's inequality applied to a
% rank determination on the augmented matrix; see
% specs/20260914-204640-greedy-left-nullspace-conditioning/research.md R3) lives in
% nullspaceAccuracyTarget, so that checkNullspaceBasis judges a supplied basis by the
% identical contract.
target = nullspaceAccuracyTarget(model.S, param);
accuracyTarget = target.accuracyTarget;
accuracyTargetDerived = target.accuracyTargetDerived;
regime = target.regime;
sigmaMinPlus = target.sigmaMinPlus;
regimeBoundary = target.regimeBoundary;
spectrumTime = target.spectrumTime;

% param.feasTol may TIGHTEN acceptance but must never loosen it above the derived
% target (see the NOTE in the help header).
acceptanceTarget = min(accuracyTarget, param.feasTol);

if strcmp(regime, 'badlyScaled')
    % Regime B. No basis of either kind is returned: the accuracy a rank
    % determination needs is not obtainable from this matrix, so any basis returned
    % here would silently destroy the rank gap of whatever it is spliced into. The
    % sign-unrestricted basis is withheld too, because it comes from a rank
    % computation on the same matrix whose conditioning is the problem.
    %
    % This is a GRACEFUL return, not an error: the caller gets an answer it can
    % branch on. The warning is raised as well as, never instead of, the status.
    Zpos = [];
    Z = [];
    status = struct();
    status.outcome = 'badlyScaled';
    status.terminationReason = 'notAttempted';
    status.regime = regime;
    status.nullspaceSide = param.leftRight;
    status.operativeMatrixSize = [nVar, nRxn];
    status.accuracyTarget = accuracyTarget;
    status.accuracyTargetDerived = accuracyTargetDerived;
    status.acceptanceTarget = acceptanceTarget;
    status.residualAbsolute = NaN;
    status.residualScaled = NaN;
    status.nonNegative = true;
    status.impliedNullity = NaN;
    status.independentRank = NaN;
    status.raysFound = 0;
    status.raysExpected = NaN;
    status.raysExpectedIsEstimate = true;
    status.raysRejectedForAccuracy = 0;
    status.raysRejectedForDependence = 0;
    status.timedOut = false;
    status.nRestarts = 0;
    status.nStallEscalations = 0;
    status.spectrumTime = spectrumTime;
    status.elapsedTime = 0;
    status.solverRequested = solverRequested;
    status.solverUsed = solverUsed;
    status.solverChanged = solverChanged;
    % what is badly scaled, by how much, against what, and what to do about it
    status.scalingQuantity = 'smallest non-zero singular value of the operative matrix';
    status.scalingValue = sigmaMinPlus;
    status.scalingBoundary = regimeBoundary;
    status.scalingBoundaryBasis = ['machine-precision residual floor divided by ' ...
        '(eps*max(size(M)) * largest singular value); see research.md R2 and R4'];
    status.recommendedRepair = ['Rescale model.S so that its smallest non-zero ' ...
        'singular value rises above the boundary, for example by equilibrating rows ' ...
        'and columns, or by removing the near-dependent rows that depress it. No ' ...
        'basis routine can give this matrix a well-defined augmented rank as it stands.'];
    status.message = sprintf(['model.S is too badly scaled for a usable ' ...
        'left-nullspace basis: smallest non-zero singular value %g is below the %g ' ...
        'needed for the accuracy a rank determination requires. No basis returned.'], ...
        sigmaMinPlus, regimeBoundary);
    status = addInitialBasisStatus(status, initialBasisPartition, 0, 0, 0);
    status = addOrthogonalBiasStatus(status, param.orthogonalBias, 'notInitialised', 0);
    status = addSparseBasisStatus(status, 'notAttempted', [], 0, 0);
    status = addLusolStatus(status, lusolInfo);
    status.checkpointFile = '';   % returned before the search: nothing to checkpoint
    warning('greedyExtremeRayBasis:badlyScaled', '%s', status.message);
    return
end

%compute linear basis for left nullspace
%
% LUSOL (feature 20261115-192306, research R8). getNullSpace uses a sparse LUSOL factorisation on
% glnxa64 and maci64, whose basis has the structure the seed and the pooled completion need; on
% those architectures without lusol_obj on the path it raises an error. Without LUSOL the basis
% does not start from the LUSOL nullspace: the search finds every ray, and the caller is told so.
lusolInfo.lusolAvailable = ~lusolUnavailableHook && ...
    any(strcmp(computer('arch'), {'glnxa64', 'maci64'})) && ~isempty(which('lusol_obj'));
if ~lusolInfo.lusolAvailable && (param.lusolSeed || ~strcmp(param.remainingDirections, 'search'))
    warning('greedyExtremeRayBasis:noLUSOL', ['LUSOL is not available on this computer ' ...
        '(computer(''arch'') = %s), so the basis does not start from the LUSOL nullspace: the ' ...
        'seed and the pooled completion are skipped and the randomised search finds every ray.'], ...
        computer('arch'));
end
printLevelL=0;
if lusolInfo.lusolAvailable || ispc
    % on Windows getNullSpace has its own non-LUSOL path, unchanged
    [Z,rankS]=getNullSpace(model.S',printLevelL);
else
    Z = null(full(model.S'));
    rankS = nVar - size(Z, 2);
end

Z=Z';

% SUPPLIED PARTIAL BASIS (param.initialBasis).
%
% A caller holding independent non-negative vectors of the nullspace, such as conserved
% moiety vectors, needs the basis completed AROUND them, not an unrelated basis computed
% from scratch: when they do not span the nullspace, the rays added are exactly the
% conservation relations they do not account for (moietyRank manuscript, Proposition
% prop:mr:left-basis). Each supplied vector is held to the same contract as a ray the
% search accepts -- exactly non-negative, and within the acceptance target -- and those
% that pass are kept, in supplied order, while they raise the rank. Kept vectors are
% returned exactly as supplied, as the leading rows of Zpos, and only the missing rays
% are searched for.
keptBasis = sparse(0, nVar);
if ~isempty(param.initialBasis)
    suppliedBasis = param.initialBasis;
    if strcmp(param.leftRight, 'right')
        suppliedBasis = suppliedBasis';
        expectedShape = sprintf('%d x k, one candidate per column', nVar);
    else
        expectedShape = sprintf('k x %d, one candidate per row', nVar);
    end
    if ~(isnumeric(suppliedBasis) && isreal(suppliedBasis)) || size(suppliedBasis, 2) ~= nVar
        error('greedyExtremeRayBasis:initialBasisSize', ...
            ['param.initialBasis must be a real numeric matrix of size %s for the ' ...
            '%s nullspace of the operative matrix; it is %s.'], expectedShape, ...
            param.leftRight, mat2str(size(param.initialBasis)));
    end
    [keptBasis, initialBasisPartition] = partitionInitialBasis(double(suppliedBasis), ...
        model.S, acceptanceTarget);
end
nKept = size(keptBasis, 1);
% the caller's kept vectors only; nKept grows below with the seed and the pooled rays
nKeptSupplied = nKept;

% LUSOL SEED AND POOLED COMPLETION (feature 20261115-192306-greedy-lusol-sparse-basis,
% research R1-R3).
%
% After a row permutation and a positive column scaling, the LUSOL basis is [X; I]: each column
% j is non-zero on one free metabolite of its own plus pivot metabolites only, so it is the only
% nullspace vector, up to scale, with support in that set -- a fundamental circuit. A
% sign-definite circuit is an EXACT extreme ray of {w >= 0 : S'*w = 0}, found without an LP: the
% seed. Each column also has a private row r_j, non-zero in that column only, so any nullspace
% vector w equals Z'*lambda with lambda_j = w(r_j)/Z(j,r_j): its coordinates, and its
% independence from the rays held, are read off d entries of w. The pooled completion uses
% them to fill the directions the seed leaves (pooledCompletion). Seed and pooled rays are
% judged like supplied vectors (non-negative, within the acceptance target, raising the rank),
% are kept after the caller's vectors, and survive every restart; the search only looks for what
% is still missing.
tStart = tic;
remainingStrategy = param.remainingDirections;
if ~lusolInfo.lusolAvailable && strcmp(remainingStrategy, 'pooled')
    remainingStrategy = 'search';
end
lusolInfo.remainingDirections = remainingStrategy;
if ~param.lusolSeed
    lusolInfo.lusolSeed = 'off';
elseif ~lusolInfo.lusolAvailable
    lusolInfo.lusolSeed = 'unavailable';
end
nSeedKept = 0;
% the seed and the completion are part of the search: an exhausted budget (param.maxTime = 0) skips them
if lusolInfo.lusolAvailable && nKept < nVar - rankS && toc(tStart) <= param.maxTime && ...
        (param.lusolSeed || any(strcmp(remainingStrategy, {'pooled', 'milp'})))
    [lusolColumns, privateRow, privateValue] = lusolCoordinates(Z');
    if param.lusolSeed
        seedRows = lusolSeedRows(lusolColumns);
        [keptBasis, seedPartition] = partitionCandidates(keptBasis, seedRows, model.S, acceptanceTarget);
        lusolInfo.lusolSeed = 'on';
        lusolInfo.lusolSeedCandidates = size(seedRows, 1);
        lusolInfo.lusolSeedKept = numel(seedPartition.keptIndex);
        lusolInfo.lusolSeedDependent = numel(seedPartition.dependentIndex);
        lusolInfo.lusolSeedRejected = numel(seedPartition.rejectedIndex);
        nSeedKept = lusolInfo.lusolSeedKept;
        nKept = size(keptBasis, 1);
    end
    if any(strcmp(remainingStrategy, {'pooled', 'milp'})) && nKept < nVar - rankS
        if isempty(privateRow)
            lusolInfo.remainingDirections = 'pooledFellBack';
        else
            [pooledRows, lusolInfo.nPooledLPs, lusolInfo.pooledCutShort] = pooledCompletion( ...
                lusolColumns, privateRow, privateValue, keptBasis, nVar - rankS, param, ...
                noPoolGreedyHook, tStart);
            [keptBasis, pooledPartition] = partitionCandidates(keptBasis, pooledRows, model.S, ...
                acceptanceTarget);
            lusolInfo.raysPooled = numel(pooledPartition.keptIndex);
            nKept = size(keptBasis, 1);
        end
    end
    if param.printLevel > 0
        fprintf('%s\n', sprintf(['greedyExtremeRayBasis: LUSOL seed %d of %d sign-definite ' ...
            'columns kept; %d rays from the pooled completion (%d LPs); %d of %d rays held.'], ...
            lusolInfo.lusolSeedKept, lusolInfo.lusolSeedCandidates, lusolInfo.raysPooled, ...
            lusolInfo.nPooledLPs, nKept, nVar - rankS));
    end
end

% ORTHOGONAL BIAS STATE (research R2). Q is an orthonormal basis of the nullspace, built
% once; C holds the coordinates of the held rays in it, one row per held ray. The
% unspanned part of the nullspace is then the orthogonal complement of the rows of C,
% which a draw reaches in O(nVar*d) without recomputing a projection in R^nVar.
[biasQ, biasVerdict] = initOrthogonalBias(Z, param.orthogonalBias, param.maxElementsForSpectrum);
biasC = heldCoordinates(keptBasis, biasQ);
nBiasedObjectives = 0;

% Zpos is preallocated to the expected height, or to the number of kept vectors if the
% rank estimate puts the nullity below that, so that no kept vector is ever truncated.
Zpos=sparse(max(nVar-rankS, nKept),nVar);
if nKept > 0
    Zpos(1:nKept, :) = keptBasis;
end



nBases=nKept;
nTry=0;
% the total budget param.maxTime runs from the LUSOL seed and pooled completion, which are part of the search
t1 = tStart;
% t2 times the search for the CURRENT basis vector. It must be initialised here, not
% only when a ray is first accepted: a run in which no ray is ever accepted would
% otherwise reach toc(t2) with t2 undefined.
t2 = tic;
nfail=0;
nfailMax = 5;
% times nfail reached nfailMax, i.e. the search escalated from random draws towards the
% stall remedies; reported so that an escalation path that never fires is visible
nStallEscalations = 0;
nRejectedForAccuracy = 0;
nRejectedForDependence = 0;
timedOut = false;
pairedRecord = struct([]);
% Support mask over metabolites already carrying weight. Only READ once nBases >= 2, by
% which point the loop has assigned it, but it must exist from the start because the
% paired harness records it at every comparison point including the first. Kept supplied
% vectors count as accepted rays in this respect as in every other.
nonZeroColumnsBool = keptSupport(keptBasis, nVar);
nTargetedObjectives = 0;
% targeted solves repeated with the opposite sign, and LPs solved by the nominated solver
nSignRetries = 0;
nLPSolves = 0;
% The search is stochastic, and zeroing the objective on already-covered metabolites
% drives it into dead ends: once only a few metabolites remain uncovered, the LP keeps
% returning rays that are linearly dependent on those already accepted. Measured on
% iDopaNeuroC, the hit rate collapses to 0.46% and the search stalls short of a
% complete basis. Persisting in a dead end is worse than drawing again, so on
% exhausting the per-basis budget the accumulated basis is DISCARDED and the search
% restarts from fresh randomness, keeping the best basis found across restarts. Only the
% rays the search added are discarded: kept supplied vectors survive every restart.
bestZpos = Zpos;
bestNBases = nKept;
nRestarts = 0;

% Checkpoint state lives in a handle object so that the cleanup, which runs on error and
% on interrupt as well as on return, writes the rays accepted up to that moment. It
% starts from the kept supplied vectors, and only ever grows (the LARGEST basis accepted
% across restarts), so a resume of a resume loses nothing.
checkpointState = containers.Map('KeyType', 'char', 'ValueType', 'any');
checkpointState('Zpos') = Zpos(1:nBases, :);
checkpointState('done') = false;
% 'dirty' marks accepted rays not yet on disk. It is checked at the TOP of the loop, so a
% search that stalls after accepting rays still writes them within checkpointInterval;
% writing only on acceptance left the last rays before a long stall unsaved (feature
% 089 T016c: 53 accepted rays lost when the stalled process was stopped by signal,
% which skips onCleanup).
checkpointState('dirty') = false;
tCheckpoint = tic;
if ~isempty(param.checkpointFile)
    checkpointMeta = struct('raysExpected', nVar - rankS, 'acceptanceTarget', acceptanceTarget, ...
        'operativeFingerprint', [nVar, nRxn, nnz(model.S), full(sum(abs(model.S(:))))], ...
        'leftRight', param.leftRight, 't1', t1);
    writeCheckpoint(param.checkpointFile, Zpos(1:nBases, :), checkpointMeta, false);
    checkpointCleanup = onCleanup(@() finalCheckpoint(param.checkpointFile, checkpointState, checkpointMeta));
end

% SPARSEST BASIS STATE (feature 20261114-235801-sparse-left-nullspace-basis, research R2).
% With the aim on, each candidate is an ANCHORED ray: the LP minimises the number-weighted
% support, sum(w), over {w >= 0, S'*w = 0, g'*w = 1}, with g orthogonal to every held ray, so
% any feasible w is independent of them, and every optimal vertex lies on an extreme ray.
%   phase A: g = e_i for a metabolite i that no held ray covers;
%   phase B: once every reachable metabolite is covered, g = a random vector projected off the
%            span of the held rays, then -g.
% Candidates are pooled and accepted sparsest first, the matroid greedy rule for a
% minimum-weight basis. Metabolites that no non-negative vector reaches are found once, by
% the maximal-support LP of the shortfall classification, and never anchored.
sparseOn = param.sparseBasis;
nAnchoredObjectives = 0;
nExchanges = 0;
sparseCutShort = false;
if sparseOn
    % the only extra draw from the random stream in phase A
    anchorOrder = randperm(nVar);
    try
        [reachableBool, reachableKnown] = maximalNonNegativeSupport(model.S);
    catch ME
        warning('greedyExtremeRayBasis:reachabilityFailed', ...
            ['Could not compute the reachable metabolites (%s at %s:%d); every metabolite ' ...
            'is a candidate anchor.'], ME.message, ME.stack(1).file, ME.stack(1).line);
        reachableKnown = false;
    end
    if ~reachableKnown
        % unknown: every metabolite is a candidate anchor, and an infeasible one is excluded
        reachableBool = true(nVar, 1);
    end
    anchorExcluded = ~reachableBool';
    coveredBool = keptSupport(keptBasis, nVar);
    poolSize = sparsePoolSize(sparsePoolSizeHook);
    poolW = sparse(nVar, 0);
    poolAnchor = zeros(1, 0);
    poolSupport = zeros(1, 0);
    phaseBBlocked = false;
    anchoredFallback = false;
    SopT = model.S';
end

while nBases < (nVar-rankS)
    if ~isempty(param.checkpointFile) && checkpointState('dirty') && ...
            toc(tCheckpoint) >= param.checkpointInterval
        writeCheckpoint(param.checkpointFile, checkpointState('Zpos'), checkpointMeta, false);
        checkpointState('dirty') = false;
        tCheckpoint = tic;
    end
    % Budgets are checked at the TOP of the loop so they govern every iteration,
    % including those that reject a candidate. Checking only after a candidate is
    % accepted means a run that rejects every candidate never consults its budget at
    % all and spins until the caller kills it.
    if toc(t1) > param.maxTime
        timedOut = true;
        if param.printLevel > 0
            disp('greedyExtremeRayBasis exhausted param.maxTime. Increase param.maxTime ?')
        end
        break
    end
    if toc(t2) > param.maxNewBasisTime
        % dead end: keep the best basis so far, then restart from fresh randomness
        if nBases > bestNBases
            bestZpos = Zpos;
            bestNBases = nBases;
        end
        nRestarts = nRestarts + 1;
        if param.printLevel > 0
            fprintf('%s\n', ['greedyExtremeRayBasis: no new basis vector within ' ...
                num2str(param.maxNewBasisTime) ' s at ' int2str(nBases) ' of ' ...
                int2str(nVar-rankS) ' rays; restarting (' int2str(nRestarts) ').']);
        end
        % restart from the kept supplied vectors, which are never discarded
        Zpos = sparse(max(nVar-rankS, nKept), nVar);
        if nKept > 0
            Zpos(1:nKept, :) = keptBasis;
        end
        nBases = nKept;
        nfail = 0;
        nonZeroColumnsBool = keptSupport(keptBasis, nVar);
        biasC = heldCoordinates(keptBasis, biasQ);
        if sparseOn
            % the pool and the coverage are rebuilt from the kept vectors; excluded anchors stay
            coveredBool = keptSupport(keptBasis, nVar);
            poolW = sparse(nVar, 0);
            poolAnchor = zeros(1, 0);
            poolSupport = zeros(1, 0);
            phaseBBlocked = false;
            anchoredFallback = false;
        end
        t2 = tic;
        continue
    end
    % ANCHORED CANDIDATE (sparsest basis aim). An accuracy rejection of an anchored candidate,
    % or phase B infeasible in both signs, hands this attempt to the random or targeted
    % objectives below, so the stall remedies and restarts stay reachable.
    anchoredX = [];
    anchoredSol = [];
    anchoredAnchor = 0;
    if sparseOn && ~anchoredFallback && ~forceTargeted
        % phase A: top the pool up from uncovered, reachable anchors, in the order drawn once
        freeAnchor = anchorOrder(~coveredBool(anchorOrder) & ~anchorExcluded(anchorOrder));
        freeAnchor = freeAnchor(~ismember(freeAnchor, poolAnchor));
        iFree = 1;
        while numel(poolAnchor) < poolSize && iFree <= numel(freeAnchor) && toc(t1) <= param.maxTime
            anchor = freeAnchor(iFree);
            iFree = iFree + 1;
            nLPSolves = nLPSolves + 1;
            nAnchoredObjectives = nAnchoredObjectives + 1;
            [w, ~, rowsA] = anchoredCandidate(model, SopT, sparse(anchor, 1, 1, nVar, 1), ...
                ones(nVar, 1), param, Zpos, nBases, acceptanceTarget, nTry, nonZeroColumnsBool);
            if ~isempty(param.compareSolvers)
                pairedRecord = [pairedRecord; rowsA]; %#ok<AGROW>
            end
            if isempty(w)
                % no non-negative conservation vector contains this metabolite
                anchorExcluded(anchor) = true;
                continue
            end
            poolW = [poolW, sparse(w)]; %#ok<AGROW>
            poolAnchor = [poolAnchor, anchor]; %#ok<AGROW>
            poolSupport = [poolSupport, nnz(w)]; %#ok<AGROW>
        end
        if isempty(poolAnchor) && ~phaseBBlocked && toc(t1) <= param.maxTime
            % phase B: every reachable metabolite is covered and rays are still missing
            g = phaseBAnchor(Zpos(1:nBases, :), nVar);
            for anchorSign = [1, -1]
                nLPSolves = nLPSolves + 1;
                nAnchoredObjectives = nAnchoredObjectives + 1;
                [w, solB, rowsB] = anchoredCandidate(model, SopT, anchorSign*g, ones(nVar, 1), ...
                    param, Zpos, nBases, acceptanceTarget, nTry, nonZeroColumnsBool);
                if ~isempty(param.compareSolvers)
                    pairedRecord = [pairedRecord; rowsB]; %#ok<AGROW>
                end
                if ~isempty(w)
                    anchoredX = w;
                    anchoredSol = solB;
                    break
                end
            end
            if isempty(anchoredX)
                % the held rays span every direction a non-negative vector reaches; phase B
                % stays off until the held set changes
                phaseBBlocked = true;
                if param.printLevel > 2
                    fprintf('%s\n', 'Phase B anchored LP infeasible in both signs.');
                end
            end
        elseif ~isempty(poolAnchor)
            % the sparsest pooled candidate; the rank test below drops it if its anchor was
            % covered meanwhile and it became dependent
            [~, best] = min(poolSupport);
            anchoredX = full(poolW(:, best));
            anchoredAnchor = poolAnchor(best);
            anchoredSol = struct('origStat', 'OPTIMAL', 'stat', 1);
            keepPooled = true(1, numel(poolAnchor));
            keepPooled(best) = false;
            poolW = poolW(:, keepPooled);
            poolAnchor = poolAnchor(keepPooled);
            poolSupport = poolSupport(keepPooled);
        end
    end
    anchoredFallback = false;
    if isempty(anchoredX)
        if nBases<2
            obj = rand(nVar,1);
        else
            obj = rand(nVar,1);
            if nfail < nfailMax
                %zero out metabolites that already have support in left nullspace
                obj(nonZeroColumnsBool)=0;
            else
                if param.printLevel>1
                    fprintf('%s\n',[int2str(nBases) ' of ' int2str(nVar-rankS) ' linearly independent kernel rays, at time ' num2str(round(toc)) ', not zeroing out, with ' num2str(nfail+1) ' attempt(s).']);
                    %disp('not zeroing out metabolites that already have support in left nullspace');
                end
            end
        end
        % ORTHOGONAL BIAS (feature 20261114-195926-greedy-orthogonal-directions). Late in the
        % search a uniform draw points almost entirely into the span of the rays held, so its
        % vertex is usually dependent: on Recon3D the last 26 of 251 rays cost a median of 81
        % LP solves, 55 of them dependent draws. A random direction drawn from the unspanned part
        % of the nullspace is mixed in, with a weight that grows with the fraction of rays found.
        % With the bias off, or no ray held, the draw above is used unchanged and nothing more is
        % drawn from the random stream.
        biasedDraw = false;
        biasWeight = 0;
        if strcmp(biasVerdict, 'on') && nBases > 0
            biasWeight = orthogonalBiasWeight(nBases/(nVar - rankS), biasSchedule);
            if biasWeight > 0
                [obj, biasedDraw] = biasedObjective(obj, biasQ, biasC, biasWeight, nVar);
            end
        end
        % TARGETED OBJECTIVE.
        %
        % When the random draw stops producing new independent rays, the shortfall is NOT
        % the solver's doing. Measured: for a random objective this LP has a UNIQUE optimum
        % (maximising any other direction subject to staying optimal returns the identical
        % point), so no solver setting can change which vertex comes back -- Seed, Method,
        % NumericFocus, Presolve and Crossover were each verified to reach gurobi and each
        % returned the same ray. What decides coverage is the objective.
        %
        % Measured at a basis stalled on 98 of 105 rays with 7 directions unspanned: a fresh
        % random objective produced a new independent accurate ray in 0 of 40 trials, while
        % an objective aimed at the unspanned part of the left nullspace produced one in
        % 40 of 40. So on a stall, aim.
        targetDirection = [];
        if (nfail >= nfailMax || forceTargeted) && nBases > 0 && nBases < (nVar - rankS)
            [targetedObj, targetDirection] = targetedObjective(Z, Zpos, nBases, nVar, ...
                targetedSignFirst);
            if ~isempty(targetedObj)
                obj = targetedObj;
                nTargetedObjectives = nTargetedObjectives + 1;
            else
                targetDirection = [];
            end
        end
        if biasedDraw && isempty(targetDirection)
            % the biased objective, not a targeted one, goes to the LP
            nBiasedObjectives = nBiasedObjectives + 1;
        end
    else
        % an anchored candidate is judged below; no objective is drawn
        biasedDraw = false;
        biasWeight = 0;
        targetDirection = [];
    end

    % SIGN RETRY. Maximising g'*w with g orthogonal to the rays held returns, whenever the
    % optimum is positive, a vertex outside their span. The sign of g is arbitrary, and
    % when the maximum of g'*w is zero the returned vertex can lie in their span. At least
    % one of +g and -g has a positive maximum (moietyRank manuscript, Proposition
    % prop:mr:left-basis (c)), so a targeted candidate that is accurate but DEPENDENT is
    % re-solved once with the opposite sign before a failure is counted. A dependent
    % vertex always has g'*w = 0, so the rank test is the trigger and no separate
    % tolerance on g'*w is needed (feature 20261025-235131, research R1). The retry draws
    % nothing from the random stream; without a dependent targeted candidate this loop
    % runs exactly once and the search proceeds as it did before the retry existed.
    signRetried = false;
    candidateRejected = false;
    while true
        positive = 1;
        anchoredUsed = ~isempty(anchoredX);
        if anchoredUsed
            % the anchored candidate, already solved (and counted) above
            x = anchoredX;
            sol = anchoredSol;
            anchoredX = [];
        else
            nLPSolves = nLPSolves + 1;
            % Judge, and return, the ray the solver computed, not findExtremePool's first
            % output, which zeroes every entry below 10*feasTol (see solveCandidate).
            [x, sol, pairedRows] = solveCandidate(model, obj, param, positive, Zpos, nBases, ...
                acceptanceTarget, nTry, nonZeroColumnsBool, nVar);
            if ~isempty(param.compareSolvers)
                pairedRecord = [pairedRecord; pairedRows]; %#ok<AGROW>
            end
        end

        if contains(sol.origStat,'WARNING')
            if nfail < nfailMax
                % a solver warning escalates at once, which is a crossing like any other
                nStallEscalations = nStallEscalations + 1;
            end
            nfail = nfailMax;
        end

        % An infeasible or failed solve returns no ray at all. This is not a tolerance
        % effect and must not be treated as one: on a stoichiometrically inconsistent
        % input the only non-negative vector in the left nullspace is zero, which cannot
        % satisfy the normalisation, so the LP is genuinely infeasible and there is
        % nothing to find. Guard it before the residual is taken, or S' is multiplied by
        % an empty vector.
        if isempty(x) || numel(x) ~= nVar
            [nfail, nStallEscalations] = countFailure(nfail, nfailMax, nStallEscalations);
            nRejectedForAccuracy = nRejectedForAccuracy + 1;
            candidateRejected = true;
            break
        end

        % A candidate that cannot meet the derived accuracy target is DROPPED and the
        % search continues; it is never returned. The rejection count is the evidence
        % that the attainable residual floor sits above the target, which is the
        % signature of a solver that cannot serve this use.
        if norm(model.S'*x,inf) > acceptanceTarget
            nRejectedForAccuracy = nRejectedForAccuracy + 1;
            % An accuracy rejection is as much a failed attempt as a dependent ray or an
            % empty solve, so it counts toward the stall detection. Not counting it meant
            % a run of accuracy failures could never relax coverage-zeroing or reach the
            % targeted objective: on Recon3D, 884 rejections and 0 targeted objectives.
            [nfail, nStallEscalations] = countFailure(nfail, nfailMax, nStallEscalations);
            candidateRejected = true;
            if anchoredUsed
                % the next attempt uses the random or targeted objectives, and this anchor is
                % not tried again
                anchoredFallback = true;
                if anchoredAnchor > 0
                    anchorExcluded(anchoredAnchor) = true;
                end
            end
            break
        end

        if positive && min(x)<0
            error('findExtremePool returned negative coefficient')
        end
        Zpos(nBases+1,:)=x';
        if nBases==0
            rankB=1;
        else
            nonZeroColumnsBool=(Zpos~=0);
            nonZeroColumnsBool=sum(nonZeroColumnsBool,1)~=0;
            rankB = getRankLUSOL(Zpos(1:nBases+1,nonZeroColumnsBool));
            % %error as reports wrong rank if zero columns
            % rankB = getRankLUSOL(B(1:nBases+1,:));
        end
        if rankB==(nBases+1)
            t2 = tic;
            nBases=nBases+1;
            biasC = appendHeldCoordinates(biasC, Zpos(nBases, :), biasQ);
            if sparseOn
                coveredBool = coveredBool | full(Zpos(nBases, :) ~= 0);
                phaseBBlocked = false;
            end
            if param.printLevel > 1 && strcmp(biasVerdict, 'on')
                objectiveKind = 'uniform';
                if ~isempty(targetDirection)
                    objectiveKind = 'targeted';
                elseif biasedDraw
                    objectiveKind = 'biased';
                end
                fprintf('%s\n', sprintf('Ray %d accepted from a %s objective; orthogonal bias weight %.3g.', ...
                    nBases, objectiveKind, biasWeight));
            end
            % After a restart the search rebuilds from the kept vectors, so the checkpoint
            % keeps the LARGEST basis accepted so far, not the current, possibly smaller, one.
            if ~isempty(param.checkpointFile) && nBases >= size(checkpointState('Zpos'), 1)
                checkpointState('Zpos') = Zpos(1:nBases, :);
                checkpointState('dirty') = true;
                if toc(tCheckpoint) >= param.checkpointInterval
                    writeCheckpoint(param.checkpointFile, Zpos(1:nBases, :), checkpointMeta, false);
                    checkpointState('dirty') = false;
                    tCheckpoint = tic;
                end
            end
            if param.printLevel>1
                fprintf('%s\n',[int2str(nBases) ' of ' int2str(nVar-rankS) ' linearly independent kernel rays, at time ' num2str(round(toc)) ', with ' num2str(nfail+1) ' attempt(s).']);
            end
            nfail=0;
            break
        end

        nRejectedForDependence = nRejectedForDependence + 1;
        if anchoredUsed
            % A pooled candidate whose anchor was covered meanwhile can be dependent; that is
            % the pool working, not a stall, so it is not counted as a failure. A phase B
            % candidate is independent by construction, so a dependent one means the held
            % span was not resolved numerically: phase B stays off until the held set changes.
            if anchoredAnchor == 0
                phaseBBlocked = true;
                [nfail, nStallEscalations] = countFailure(nfail, nfailMax, nStallEscalations);
            end
            break
        end
        if ~isempty(targetDirection) && ~signRetried
            retryObj = objectiveFromDirection(-targetDirection, nVar);
            if ~isempty(retryObj)
                if param.printLevel>2
                    fprintf('%s\n', sprintf(['Targeted vertex dependent (g''*w = %g); ' ...
                        're-solving with the opposite sign.'], full(targetDirection'*x)));
                end
                signRetried = true;
                nSignRetries = nSignRetries + 1;
                obj = retryObj;
                targetDirection = -targetDirection;
                continue
            end
        end
        [nfail, nStallEscalations] = countFailure(nfail, nfailMax, nStallEscalations);
        if param.printLevel>2
            fprintf('%s\n','Linearly dependent pool vector discarded');
        end
        break
    end
    if candidateRejected
        continue
    end
    nTry=nTry+1;
    % the budgets are enforced at the top of the loop, where they govern rejected
    % candidates as well as accepted ones
end

% a restart discards its accumulated basis, so return the best one found across all
% attempts rather than whatever the final attempt happened to reach
if bestNBases > nBases
    Zpos = bestZpos;
    nBases = bestNBases;
end

% Zpos is preallocated to the expected height so that accepted rays can be written
% without growing it. When the search ends early the unfilled trailing rows are all
% ZERO, and returning them would let a caller that tests only size(Zpos, 1) read an
% incomplete basis as a complete one -- which is exactly what the known downstream
% guards do. Trim to the rays actually accepted, so the shape of the returned basis
% cannot overstate what was found.
Zpos = Zpos(1:nBases, :);

% EXCHANGE PASS (sparsest basis aim, research R3). For a matroid, a basis is minimum-weight
% if and only if no single exchange makes it lighter. The pass tests the exchanges most likely
% to pay off: the largest rays the search added, against anchored candidates that avoid their
% support. A replacement must be sparser, meet the acceptance target and keep the basis at
% full rank, so a complete basis stays complete. Kept supplied vectors are never exchanged.
% The pass stops at param.maxTime; the basis it holds then is still verified below.
if sparseOn && nBases > nKept && param.sparseExchangeAttempts > 0 && ~timedOut
    [Zpos, nExchanges, nExchangeLPs, exchangeCut] = sparseExchange(model, SopT, Zpos, nKept, ...
        param, acceptanceTarget, sparseThresholdHook, t1, max(10, ceil((nVar - rankS)/20)));
    nLPSolves = nLPSolves + nExchangeLPs;
    nAnchoredObjectives = nAnchoredObjectives + nExchangeLPs;
    sparseCutShort = exchangeCut;
    if nExchanges > 0 && ~isempty(param.checkpointFile) && nBases >= size(checkpointState('Zpos'), 1)
        checkpointState('Zpos') = Zpos;
        checkpointState('dirty') = true;
    end
end
% maxTime ended the construction before the pass could run
sparseCutShort = sparseOn && (sparseCutShort || timedOut);
if sparseOn && param.printLevel > 1
    fprintf('%s\n', sprintf(['Sparse basis: %d non-zeros, largest ray %d, %d anchored LPs, ' ...
        '%d exchanges.'], nnz(Zpos), full(max([0; sum(Zpos ~= 0, 2)])), nAnchoredObjectives, nExchanges));
end

if param.printLevel>0
    if initialBasisPartition.supplied > 0
        fprintf('%s\n', sprintf(['Supplied basis: %d supplied, %d kept, %d dependent, ' ...
            '%d rejected; %d rays added.'], initialBasisPartition.supplied, nKept, ...
            numel(initialBasisPartition.dependentIndex), ...
            numel(initialBasisPartition.rejectedIndex), nBases - nKept));
    end
    if nBases >= (nVar-rankS)
        fprintf('%u%s\n',nVar-rankS, ' extreme rays. Basis complete.');
        fprintf('%.2f%% nozero Zpos.\n', 100 * (nnz(Zpos) / (nVar * (nVar - rankS))));
        fprintf('%.2f%% nozero Z.\n', 100 * (nnz(Z) / (nVar * (nVar - rankS))));
    else
        fprintf('%u%s\n',nBases, ' extreme rays computed.');
        fprintf('%u%s\n',nVar-rankS, ' extreme rays required. Basis incomplete.');

    end
    % rays the search had to find per attempt; kept supplied vectors were not searched for
    if nTry > 0
        fprintf('%s%g\n','Hit fraction ',(nVar-rankS-nKept)/nTry);
    end
end

% MILP EXCHANGE (opt-in only: param.remainingDirections = 'milp'; feature 20261115-192306,
% research R4). A matroid basis is of minimum weight iff no single exchange makes it lighter, so
% every ray except the caller's kept vectors is offered, largest first, to a MILP for the sparsest
% independent non-negative replacement; a replacement is used only after it is verified exactly on
% its support. Without LUSOL it runs on the basis the search returned.
if strcmp(param.remainingDirections, 'milp') && nBases == nVar - rankS && nBases > nKeptSupplied
    milpSolverOnEntry = CobraSolverState.getSolver('MILP');
    if ~strcmp(milpSolverOnEntry, solverUsed) && changeCobraSolver(solverUsed, 'MILP', 0) && ...
            ~isempty(milpSolverOnEntry)
        restoreMilpSolver = onCleanup(@() changeCobraSolver(milpSolverOnEntry, 'MILP', 0));
    end
    [Zpos(1:nBases, :), lusolInfo.nMilpSolves, lusolInfo.nMilpExchanges, ...
        lusolInfo.globalMinimumCertified, lusolInfo.milpCutShort] = milpExchange(Zpos(1:nBases, :), ...
        nKeptSupplied + 1, model.S, acceptanceTarget, param, t1, lusolInfo.lusolAvailable);
    if lusolInfo.nMilpExchanges > 0 && ~isempty(param.checkpointFile)
        checkpointState('Zpos') = Zpos(1:nBases, :);
        checkpointState('dirty') = true;
    end
end

% Verify the accuracy and non-negativity that were required, ON THE RETURNED
% OBJECT. Inferring them from the acceptance path that produced each row is not
% sufficient: the defect this guards against is a basis that satisfied every
% check along the way and is still unfit for the rank determination it feeds.
% Verify the accuracy target ON THE RETURNED OBJECT and ACT on the result (FR-003).
%
% Two defects are fixed here, both found by sweeping mosek across models:
%
% 1. The acceptance test uses a VECTOR inf-norm, max|entry|, while this verification
%    used a MATRIX inf-norm, which is the max ROW SUM. They are different quantities,
%    so a row admitted at the target could be reported above it. Both now use the same
%    per-row max-entry metric, so acceptance and verification are comparable.
% 2. The residual was computed and reported but never CHECKED against the target, so
%    `outcome = 'complete'` could be returned for a basis whose measured residual
%    exceeded it -- mosek on iAF1260 did exactly that at 3.047e-12 against a target of
%    ~1e-12. Rows that fail verification are now dropped, exactly as a candidate that
%    fails acceptance is dropped (FR-003a), so a returned basis always means what it says.
residualByRow = zeros(nBases, 1);
if nBases > 0
    residualByRow = full(max(abs(Zpos*model.S), [], 2));
end
failsTarget = residualByRow > acceptanceTarget;
if any(failsTarget(1:nKeptSupplied))
    % A kept supplied vector passed this very check before the search began and is never
    % modified, so it cannot fail here. If it does, something has altered it, and
    % dropping it silently would return a basis that no longer contains what the caller
    % supplied. (Seed and pooled rays held after them are dropped like any other ray.)
    failedKept = find(failsTarget(1:nKeptSupplied));
    error('greedyExtremeRayBasis:keptRowFailedVerification', ...
        ['Kept supplied vector(s) %s failed the final accuracy verification ' ...
        '(largest residual %g against target %g), which they passed on entry.'], ...
        mat2str(initialBasisPartition.keptIndex(failedKept)), ...
        max(residualByRow(failedKept)), acceptanceTarget);
end
if any(failsTarget)
    nRejectedForAccuracy = nRejectedForAccuracy + nnz(failsTarget);
    Zpos = Zpos(~failsTarget, :);
    nBases = size(Zpos, 1);
    residualByRow = residualByRow(~failsTarget);
end

if nBases > 0
    residualAbsolute = max(residualByRow);
else
    residualAbsolute = 0;
end
% Frobenius norms taken on the sparse operands: equal to the dense values, without
% densifying a whole-body operative matrix (feature 089 large-model-solver-speed).
normZpos = norm(Zpos,'fro');
normSop = norm(model.S,'fro');
if normZpos > 0 && normSop > 0
    residualScaled = residualAbsolute/(normZpos*normSop);
else
    residualScaled = 0;
end

% Non-negativity of Zpos is a hard requirement, not a preference. The selected
% remedy is subtractive -- rows are kept exactly as computed or dropped whole --
% so this can only fail if something upstream changed, and it must be loud.
% FR-010 asserted on the returned object: no all-zero placeholder row survives
if nBases > 0 && ~full(all(any(Zpos ~= 0, 2)))
    error('greedyExtremeRayBasis:zeroBasisRow', ...
        ['Zpos contains an all-zero row, which would let a caller reading only ' ...
        'size(Zpos, 1) mistake an incomplete basis for a complete one.']);
end

nonNegative = full(all(Zpos(:) >= 0));
if ~nonNegative
    error('greedyExtremeRayBasis:negativeBasisEntry', ...
        'Zpos contains a negative entry (min %g); non-negativity is a hard requirement.', ...
        full(min(Zpos(:))));
end

raysExpected = nVar - rankS;

% SHORTFALL CLASSIFICATION (FR-005, FR-006).
%
% A shortfall has two entirely different causes with opposite remedies, and reporting
% them identically is the defect this guards against:
%
%   'sampling'   - the directions are reachable but were not found. More search helps.
%   'structural' - part of the nullspace cannot be reached with NON-NEGATIVE weights at
%                  all, so raysExpected was never an attainable target and no amount of
%                  search helps.
%
% The classification is decided by the ATTAINABLE DIMENSION, not by stoichiometric
% consistency. A strictly positive vector in ker(S') is SUFFICIENT for the non-negative
% cone to span the whole nullspace, but its ABSENCE is not sufficient for the converse:
% coordinates can be forced to zero while the remaining ones still span. Testing only
% for a strictly positive vector therefore reports false 'structural' verdicts on
% ordinary models -- ecoli_core with its exchange reactions is one, and it reaches full
% coverage regardless.
%
% The attainable dimension is computed instead, and only on a shortfall, so a complete
% basis pays nothing for it.
shortfallKind = 'none';
attainableDimension = raysExpected;
attainableDimensionAssessed = false;
if nBases < raysExpected
    [attainable, attainableKnown] = attainableNullspaceDimension(model.S, nVar);
    if ~attainableKnown
        shortfallKind = 'notAssessed';
    else
        attainableDimension = attainable;
        attainableDimensionAssessed = true;
        if attainable > nBases
            shortfallKind = 'sampling';
        else
            shortfallKind = 'structural';
        end
    end
end

status = struct();
% Terminal outcome. Exactly one of five, mutually exclusive and exhaustive, so a
% caller can branch on the status alone without inspecting the matrices.
if raysExpected == 0 && nBases == 0
    status.outcome = 'emptyNullspace';
    status.terminationReason = 'basisComplete';
elseif nBases >= raysExpected
    % More rays than the estimated nullity is possible only when kept supplied vectors
    % outnumber it, i.e. when two floating-point rank decisions disagree. Every kept
    % vector is still returned, because truncating what the caller supplied would be
    % worse, and the disagreement is reported.
    status.outcome = 'complete';
    status.terminationReason = 'basisComplete';
    if nKept > raysExpected
        warning('greedyExtremeRayBasis:keptExceedsNullity', ...
            ['%d supplied vectors were kept as independent, but the rank estimate of ' ...
            'the operative matrix gives a nullity of only %d. All kept vectors are ' ...
            'returned; raysFound exceeds raysExpected, which is an estimate.'], ...
            nKept, raysExpected);
    end
else
    status.outcome = 'incomplete';
    if nRejectedForAccuracy > 0 && nBases == 0
        % nothing could meet the accuracy target: the evidence that the attainable
        % residual floor sits above what a rank determination needs
        status.terminationReason = 'accuracyRejection';
    elseif timedOut
        status.terminationReason = 'timeBudget';
    else
        status.terminationReason = 'accuracyRejection';
    end
end
status.regime = regime;
status.nullspaceSide = param.leftRight;
status.operativeMatrixSize = [nVar, nRxn];
% The scaling measurement is reported on EVERY call, not only when it fails, so a
% caller can see how much margin it has rather than only that it had some.
status.scalingValue = sigmaMinPlus;
status.scalingBoundary = regimeBoundary;
status.accuracyTarget = accuracyTarget;
status.accuracyTargetDerived = accuracyTargetDerived;
status.acceptanceTarget = acceptanceTarget;
status.residualAbsolute = residualAbsolute;
status.residualScaled = residualScaled;
status.nonNegative = nonNegative;
status.impliedNullity = nBases;
status.independentRank = rankS;
status.raysFound = nBases;
status.raysExpected = raysExpected;
% ALWAYS true: raysExpected comes from a rank computation on the operative matrix,
% the same class of computation whose reliability under poor conditioning this
% routine exists to question. It is a target, not ground truth.
status.raysExpectedIsEstimate = true;
status.raysRejectedForAccuracy = nRejectedForAccuracy;
status.raysRejectedForDependence = nRejectedForDependence;
status.timedOut = timedOut;
status.nRestarts = nRestarts;
status.pairedComparison = pairedRecord;
status.solverRequested = solverRequested;
status.solverUsed = solverUsed;
status.solverChanged = solverChanged;
status.nTargetedObjectives = nTargetedObjectives;
status.nStallEscalations = nStallEscalations;
status.spectrumTime = spectrumTime;
status.shortfallKind = shortfallKind;
status.attainableDimension = attainableDimension;
status.attainableDimensionAssessed = attainableDimensionAssessed;
% the LPs of the pooled completion count among the LPs solved
nLPSolves = nLPSolves + lusolInfo.nPooledLPs;
status = addInitialBasisStatus(status, initialBasisPartition, nBases, nSignRetries, nLPSolves);
status = addOrthogonalBiasStatus(status, param.orthogonalBias, biasVerdict, nBiasedObjectives);
if ~sparseOn
    sparseVerdict = 'off';
elseif sparseCutShort
    sparseVerdict = 'cutShort';
else
    sparseVerdict = 'on';
end
status = addSparseBasisStatus(status, sparseVerdict, Zpos, nAnchoredObjectives, nExchanges);
status = addLusolStatus(status, lusolInfo);
status.elapsedTime = toc(t1);
status.checkpointFile = param.checkpointFile;
if ~isempty(param.checkpointFile)
    % the returned basis, after verification, is the final checkpoint
    writeCheckpoint(param.checkpointFile, Zpos, checkpointMeta, true);
    checkpointState('done') = true; %#ok<NASGU> handle object, read by the cleanup
end
switch status.outcome
    case 'complete'
        status.message = sprintf('Complete basis: %d of %d rays, scaled residual %g.', ...
            nBases, raysExpected, residualScaled);
    case 'emptyNullspace'
        status.message = ['The operative matrix has full row rank: its left nullspace ' ...
            'is empty. An empty basis is the correct answer, not a failure.'];
    otherwise
        status.message = sprintf(['Incomplete basis: %d of %d rays (%s). Do not treat ' ...
            'the row count as evidence of completeness.'], nBases, raysExpected, ...
            status.terminationReason);
end
if ~strcmp(status.outcome, 'complete') && ~strcmp(status.outcome, 'emptyNullspace')
    warning('greedyExtremeRayBasis:incompleteBasis', '%s', status.message);
end

if param.printLevel>0
    fprintf('%s%g\n','|| S''*Zpos||_inf ',residualAbsolute);
    fprintf('%s%g\n','|| S''*Zpos|| scaled ',residualScaled);
    fprintf('%s%g\n','accuracy target ',accuracyTarget);
    fprintf('%s%g\n','|| S''*Z||_inf ',norm(Z*model.S,inf));
end

switch param.leftRight
    case 'right'
        Z= Z';
        Zpos= Zpos';
end
end


function writeCheckpoint(file, ZposOperative, meta, final)
% Write the accepted rays atomically: to a temporary file first, then moved into place,
% so an interrupt during the write never leaves a truncated checkpoint behind. The rays
% are stored in the CALLER's orientation (rows in left mode, columns in right mode), so
% that `C = load(file); param.initialBasis = C.Zpos;` resumes without a transpose.
nBases = size(ZposOperative, 1);
leftRight = meta.leftRight;
if strcmp(leftRight, 'right')
    Zpos = ZposOperative';
else
    Zpos = ZposOperative;
end
raysExpected = meta.raysExpected;
acceptanceTarget = meta.acceptanceTarget;
operativeFingerprint = meta.operativeFingerprint;
elapsedTime = toc(meta.t1);
savedUtc = char(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyy-MM-dd''T''HH:mm:ss''Z'''));
tmp = [file '.tmp.mat'];
save(tmp, 'Zpos', 'nBases', 'raysExpected', 'acceptanceTarget', 'operativeFingerprint', ...
    'leftRight', 'elapsedTime', 'savedUtc', 'final', '-v7.3');
movefile(tmp, file, 'f');
end


function finalCheckpoint(file, state, meta)
% onCleanup target: on error or interrupt, write the rays accepted so far. A normal
% return has already written the verified basis and marked the state done. A failed
% write is reported as a warning and never masks the error that is unwinding the call.
if state('done')
    return
end
try
    writeCheckpoint(file, state('Zpos'), meta, false);
catch ME
    warning('greedyExtremeRayBasis:checkpointFailed', ...
        'Could not write the checkpoint %s on exit: %s', file, ME.message);
end
end


function [x, sol, rows] = compareSolversAtState(model, obj, param, positive, ...
    Zpos, nBases, acceptanceTarget, pointIndex, nonZeroColumnsBool, anchoredLP)
% Solves the SAME LP with each solver in param.compareSolvers and records one row per
% solver, then returns the ray from the nominated solver so the search advances exactly
% as it would have without instrumentation.
%
% With `anchoredLP` supplied (the sparsest basis aim), that LP is solved by every solver
% instead of findExtremePool's, and `obj` is its cost vector, so the pairing is unchanged.
%
% The nominated solver is whichever was active on entry. Its result is REUSED from this
% loop rather than re-solved, so enabling the comparison does not double its work or
% give it a second, differently-seeded solve.

% the solver the caller had active; read through the state accessor rather than a
% global, which the code analyser rightly objects to
nominated = CobraSolverState.getSolver('LP');

% one digest of the objective, shared by every row at this point, so a reader can
% CONFIRM the pairing rather than take it on trust
objectiveHash = sprintf('%.17g|', obj(1:min(8, numel(obj))));
objectiveHash = sprintf('%s n=%d sum=%.17g', objectiveHash, numel(obj), full(sum(obj)));

normSop = norm(model.S, 'fro');
solvers = param.compareSolvers;
if ~any(strcmp(solvers, nominated))
    solvers = [solvers(:)', {nominated}];
end

rows = struct([]);
x = [];
sol = struct('origStat', 'NOT SOLVED', 'stat', -1, 'full', []);

for iS = 1:numel(solvers)
    thisSolver = solvers{iS};
    if ~changeCobraSolver(thisSolver, 'LP', 0)
        continue
    end
    tSolve = tic;
    if exist('anchoredLP', 'var') && ~isempty(anchoredLP)
        anchoredArgs = solverArguments(param);
        soli = solveCobraLP(anchoredLP, anchoredArgs{:});
    else
        [~, soli] = findExtremePool(model, obj, param.printLevel-2, positive, 0, ...
            param.solverSettings);
    end
    elapsed = toc(tSolve);
    % the same untruncated ray the ordinary path judges, so that the instrumentation
    % stays inert: switching it on must not change how a ray is judged
    xi = untruncatedRay(soli, numel(obj));

    row = struct();
    row.pointIndex = pointIndex;
    row.raysAccepted = nBases;
    row.objectiveHash = objectiveHash;
    row.supportMaskCount = nnz(nonZeroColumnsBool);
    row.solver = thisSolver;
    row.stat = soli.stat;
    row.origStat = soli.origStat;
    row.solveTime = elapsed;
    if isempty(xi)
        [row.residualAbsolute, row.residualScaled, row.atBoundCount] = deal(NaN);
        [row.meetsTarget, row.independentOfBasis, row.basisReturned] = deal(false);
    else
        row.residualAbsolute = norm(model.S'*xi, inf);
        row.residualScaled = row.residualAbsolute/max(normSop*norm(xi), eps);
        row.meetsTarget = row.residualAbsolute <= acceptanceTarget;
        % vertex indicator that does not depend on the solver's own claims
        row.atBoundCount = nnz(xi <= 0) + nnz(abs(xi - 100) < 1e-9);
        % a basis is returned only if crossover ran or a simplex method was used, so its
        % presence discriminates a vertex solution from an interior one
        row.basisReturned = isfield(soli, 'basis') && ~isempty(soli.basis) && ...
            (isfield(soli.basis, 'vbasis') || isfield(soli.basis, 'cbasis'));
        if nBases == 0
            row.independentOfBasis = any(xi ~= 0);
        else
            Ztest = [Zpos(1:nBases, :); xi'];
            nzb = full(sum(Ztest ~= 0, 1) ~= 0);
            row.independentOfBasis = getRankLUSOL(Ztest(:, nzb)) == nBases + 1;
        end
    end
    if isempty(rows)
        rows = row;
    else
        rows(end+1) = row; %#ok<AGROW>
    end

    if strcmp(thisSolver, nominated)
        x = xi;
        sol = soli;
    end
end

% restore the solver the caller had active, so the comparison leaves no trace
changeCobraSolver(nominated, 'LP', 0);
end


function x = untruncatedRay(sol, nVar)
% The ray as the solver computed it, with any negative entries clipped to zero, since
% non-negativity is a hard requirement. Empty if the solve returned no usable vector.
%
% Clipping is a guard, not a correction: gurobi returned no negative entry on any of the
% Recon3D solves measured. A clipped ray is still judged against the acceptance target
% like any other, so a clip large enough to matter is rejected, never returned.
x = [];
if isfield(sol, 'full') && numel(sol.full) == nVar
    x = sol.full;
    x(x < 0) = 0;
end
end


function [nfail, nStallEscalations] = countFailure(nfail, nfailMax, nStallEscalations)
% One failed attempt at a new ray. Crossing nfailMax is what moves the search from
% random draws to its stall remedies, so that crossing is counted.
nfail = nfail + 1;
if nfail == nfailMax
    nStallEscalations = nStallEscalations + 1;
end
end


function [obj, direction] = targetedObjective(Z, Zpos, nBases, nVar, firstSign)
% Builds a non-negative objective aimed at the part of the left nullspace that the
% partial basis does not yet span, for use when random draws have stopped finding new
% independent rays. Also returns the signed direction it favours, so that the caller can
% re-solve with the opposite sign.
%
% `Z` already holds a basis of the requested nullspace, computed once at the top of the
% search, so no new nullspace computation is needed here.
%
% The direction is the leading singular vector, whose sign the SVD leaves arbitrary (it
% differed between MATLAB releases), so it is oriented: its entry of largest magnitude is made
% positive, taking the lowest index among the entries within 1e-8 of the largest so that
% rounding does not choose between tied entries (feature 20261211-155631-fix-three-ci-tests,
% US6). It is then multiplied by `firstSign`, which is 1 unless the test hook sets it.

obj = [];
direction = [];
if isempty(Z) || nBases < 1
    return
end

nullBasis = full(Z');                       % nVar x nullity, columns span the nullspace
found = full(Zpos(1:nBases, :));            % rays already accepted

% remove from the nullspace basis everything the accepted rays already span
gram = found*found';
if rcond(gram) < eps
    return
end
residualDirections = nullBasis - found'*(gram\(found*nullBasis));

[leftVectors, singularValues] = svd(residualDirections, 'econ');
singularValues = diag(singularValues);
if isempty(singularValues) || singularValues(1) <= 1e-8
    return                                  % nothing left unspanned to aim at
end

direction = leftVectors(:, 1);
magnitude = abs(direction);
iLargest = find(magnitude >= (1 - 1e-8)*max(magnitude), 1);
if direction(iLargest) < 0
    direction = -direction;
end
direction = firstSign*direction;
obj = objectiveFromDirection(direction, nVar);
if isempty(obj)
    direction = [];
end
end


function obj = objectiveFromDirection(direction, nVar)
% The ray is constrained non-negative, so the objective is shifted to be non-negative.
% On the feasible set, where the entries of a ray sum to one, the shift adds a constant,
% so the LP still maximises direction'*w and the sign of `direction` decides which side
% of the unspanned subspace it favours.
obj = direction - min(0, min(direction));
if norm(obj) == 0
    obj = [];
    return
end
obj = obj/norm(obj);
if numel(obj) ~= nVar
    obj = [];
end
end


function [x, sol, pairedRows] = solveCandidate(model, obj, param, positive, Zpos, nBases, ...
    acceptanceTarget, nTry, nonZeroColumnsBool, nVar)
% One candidate ray for objective `obj`, from the nominated solver, or from the paired
% comparison when `param.compareSolvers` is set.
pairedRows = struct([]);
if isempty(param.compareSolvers)
    [~, sol] = findExtremePool(model,obj,param.printLevel-2,positive,0,param.solverSettings);
    % Judge, and return, the ray the solver computed, not findExtremePool's first
    % output, which zeroes every entry below 10*feasTol. That truncation is a
    % sparsity convenience for findExtremePool's other callers, but here it destroys
    % exact vertices: on Recon3D, once the objective is zeroed on covered
    % metabolites, gurobi returns rays with ~200 entries below 1e-5 whose residual is
    % <= 3.2e-16 as solved and ~1.6e-4 once truncated, so every one was rejected for
    % accuracy and the search stalled at 237 of 251 rays (feature
    % 20261003-132730-greedy-recon3d-stall, research.md R1).
    x = untruncatedRay(sol, nVar);
else
    % PAIRED comparison. Every solver is handed the identical LP built from the
    % identical partial basis and the identical objective vector drawn above, so a
    % solver's contribution is separated from the search path it would otherwise
    % diverge onto. A comparison assembled from independent whole runs cannot do
    % this: after the first accepted ray the runs no longer share a state.
    %
    % The comparison consumes NO draws from the random stream -- `obj` is already
    % drawn -- and the search advances on the nominated solver's ray, reused from
    % within the loop rather than re-solved. Both are what make the instrumentation
    % inert when it is off.
    [x, sol, pairedRows] = compareSolversAtState(model, obj, param, positive, ...
        Zpos, nBases, acceptanceTarget, nTry, nonZeroColumnsBool);
end
end


function [keptBasis, partition] = partitionInitialBasis(suppliedBasis, S, acceptanceTarget)
% Partitions the supplied candidate rows into rejected, dependent and kept ones, in
% supplied order, and returns the kept rows unchanged.
%
% A row is rejected as 'negative' if any entry is below zero, however small, because the
% returned basis must be exactly non-negative and kept rows are never clipped. Otherwise
% it is rejected as 'accuracy' if its largest residual entry exceeds the acceptance
% target, the metric that judges every ray the search accepts. A row passing both is
% kept if it raises the rank of the rows already kept, decided exactly as the search
% decides independence, and is otherwise reported as dependent.
[nSupplied, nVar] = size(suppliedBasis);
partition = emptyInitialBasisPartition(nSupplied);
keptBasis = sparse(0, nVar);
for iSupplied = 1:nSupplied
    candidate = suppliedBasis(iSupplied, :);
    if any(candidate < 0)
        partition.rejectedIndex(end+1) = iSupplied;
        partition.rejectedReason{end+1} = 'negative';
        continue
    end
    if full(max(abs(candidate*S))) > acceptanceTarget
        partition.rejectedIndex(end+1) = iSupplied;
        partition.rejectedReason{end+1} = 'accuracy';
        continue
    end
    trialBasis = [keptBasis; sparse(candidate)];
    supportBool = full(any(trialBasis ~= 0, 1));
    if ~any(supportBool)
        isIndependent = false;
    elseif size(trialBasis, 1) == 1
        isIndependent = true;
    else
        isIndependent = getRankLUSOL(trialBasis(:, supportBool)) == size(trialBasis, 1);
    end
    if isIndependent
        keptBasis = trialBasis;
        partition.keptIndex(end+1) = iSupplied;
    else
        partition.dependentIndex(end+1) = iSupplied;
    end
end
end


function supportBool = keptSupport(keptBasis, nVar)
% Metabolites carrying weight in the kept supplied vectors; none when nothing is kept.
supportBool = false(1, nVar);
if ~isempty(keptBasis)
    supportBool = full(any(keptBasis ~= 0, 1));
end
end


function partition = emptyInitialBasisPartition(nSupplied)
% A partition of nSupplied supplied vectors in which none has yet been judged: nothing is
% kept, dependent or rejected.
partition = struct();
partition.supplied = nSupplied;
partition.keptIndex = zeros(1, 0);
partition.dependentIndex = zeros(1, 0);
partition.rejectedIndex = zeros(1, 0);
partition.rejectedReason = cell(1, 0);
end


function status = addInitialBasisStatus(status, partition, nBases, nSignRetries, nLPSolves)
% Adds the supplied-basis partition and the sign-retry and LP counts to a status
% structure. Fields are assigned one at a time, rather than through struct(...), because
% struct(...) turns a cell value into a structure array.
nKept = numel(partition.keptIndex);
status.initialBasisSupplied = partition.supplied;
status.initialBasisKept = nKept;
status.initialBasisKeptIndex = partition.keptIndex;
status.initialBasisDependent = numel(partition.dependentIndex);
status.initialBasisDependentIndex = partition.dependentIndex;
status.initialBasisRejected = numel(partition.rejectedIndex);
status.initialBasisRejectedIndex = partition.rejectedIndex;
status.initialBasisRejectedReason = partition.rejectedReason;
% rays the search added, which is every returned ray beyond the kept supplied vectors
status.raysAdded = max(nBases - nKept, 0);
status.nSignRetries = nSignRetries;
status.nLPSolves = nLPSolves;
end


function [attainable, known] = attainableNullspaceDimension(S, ~)
% Dimension of the subspace of ker(S') that is reachable with NON-NEGATIVE weights,
% i.e. dim span(ker(S') n R^m_+).
%
% Method: one LP finds the MAXIMAL support of a non-negative nullspace vector,
%
%     maximise sum(z)  subject to  S'x = 0,  0 <= z <= x,  z <= 1,  x >= 0 (unbounded),
%
% and the reachable subspace is exactly the part of ker(S') living on that support,
% whose dimension is |support| - rank(S(support, :)). Because the feasible x form a cone,
% any coordinate that SOME non-negative nullspace vector can carry can be scaled up
% until its z reaches 1, so at the optimum z is 0/1 and z = 1 marks exactly the
% reachable coordinates.
%
% The earlier formulation, maximising sum(x) over {S'x = 0, 0 <= x <= 1}, does NOT
% attain maximal support: a vertex optimum can leave a reachable coordinate at zero when
% raising it would cost weight elsewhere. The smallest exhibit is S = [1; -1; 2], whose
% cone has extreme rays (1,1,0) and (0,2,1). Maximising the sum prefers (1,1,0) (2 beats
% 1.5), excludes metabolite 3, and reports 1 instead of 2. On the Recon3D internal
% matrix it excluded 19 metabolites and reported 237 instead of 251, which turned a
% sampling shortfall into a false 'structural' verdict (feature
% 20261003-132730-greedy-recon3d-stall, research.md R4).
%
% This is sound in both directions, unlike a test for a strictly positive vector, whose
% absence does NOT imply the cone fails to span.

attainable = NaN;
known = false;
try
    [supportBool, solved] = maximalNonNegativeSupport(S);
catch ME
    % Do not swallow this: an unsolved LP is why the shortfall is reported unclassified
    % rather than as sampling or structural.
    warning('greedyExtremeRayBasis:attainableDimensionFailed', ...
        ['Could not compute the attainable dimension (%s at %s:%d); reporting the ' ...
        'shortfall as notAssessed rather than guessing.'], ...
        ME.message, ME.stack(1).file, ME.stack(1).line);
    return
end
if ~solved
    return
end
if ~any(supportBool)
    attainable = 0;                         % only the zero vector is non-negative here
    known = true;
    return
end

attainable = nnz(supportBool) - getRankLUSOL(S(supportBool, :));
attainable = max(attainable, 0);
known = true;
end


function [Q, verdict] = initOrthogonalBias(Z, biasOn, maxElements)
% Orthonormal basis Q (nVar x d) of the requested nullspace, from the basis Z (d x nVar) the
% search already holds, and the verdict reported in status.orthogonalBias. Q is not built
% when the bias is off, when the nullspace is empty, or when it would have more elements
% than param.maxElementsForSpectrum, the same ceiling that bounds the dense spectrum.
Q = [];
if ~biasOn
    verdict = 'off';
    return
end
if isempty(Z) || numel(Z) > maxElements
    verdict = 'notInitialised';
    return
end
% QR with a positive diagonal of R, not orth: orth takes Q from an SVD, which fixes each column
% only up to its sign, and the sign differed between MATLAB releases (R2024b against R2025a,
% two columns of eleven), so the same seeded call found other rays. Z is a basis, of full row
% rank, so this factorisation is unique and Q spans the same subspace as before (feature
% 20261211-155631-fix-three-ci-tests, US6).
[Q, R] = qr(full(Z'), 0);
flip = diag(R) < 0;
Q(:, flip) = -Q(:, flip);
verdict = 'on';
end


function C = heldCoordinates(heldRays, Q)
% Coordinates in Q of the held rays, one row per ray; empty when Q is.
if isempty(Q)
    C = [];
    return
end
C = full(heldRays)*Q;
end


function C = appendHeldCoordinates(C, ray, Q)
% Adds the coordinates of one newly accepted ray.
if isempty(Q)
    return
end
C = [C; full(ray)*Q];
end


function biasWeight = orthogonalBiasWeight(fractionFound, schedule)
% Weight of the unspanned random direction in the objective, as a function of the fraction
% of rays found: 0 when no ray is held, rising to its maximum for the last rays (spec FR-002).
% The default is linear, chosen by measurement on Recon3D (research.md R3): with the
% zero-objective fallback in biasedObjective, linear, quadratic and step each reach the
% ideal one LP per ray in the tail, and linear gives the shortest full run (22.1 s median
% against 24.5 s and 28.2 s). The others serve comparisons through param.testHook.biasSchedule.
fractionFound = min(max(fractionFound, 0), 1);
switch schedule
    case 'quadratic'
        biasWeight = fractionFound^2;
    case 'step'
        biasWeight = double(fractionFound >= 0.9);
    otherwise   % 'default' and 'linear'
        biasWeight = fractionFound;
end
end


function [obj, biased] = biasedObjective(uniformObj, Q, C, biasWeight, nVar)
% Mixes the uniform draw with a random direction from the part of the nullspace that the
% held rays (coordinates C in the orthonormal basis Q) do not span:
%     obj = (1 - biasWeight)*u/norm(u) + biasWeight*objectiveFromDirection(g).
% g is uniformly distributed over the unit sphere of the unspanned subspace. Both terms are
% non-negative, so obj is. Falls back to the uniform draw, unchanged, when the unspanned
% part is numerically empty or the shifted direction degenerates (spec edge cases).
%
% When the uniform draw is all zero -- late in the search the zeroing of covered metabolites
% removes every entry -- the objective is the unspanned direction alone. A zero objective
% leaves the LP's vertex arbitrary, and it was usually dependent: on Recon3D this was the
% source of the five dependent draws that preceded every targeted objective (research.md R3).
obj = uniformObj;
biased = false;
d = size(Q, 2);
r = randn(d, 1);
if ~isempty(C)
    [Qc, ~] = qr(C', 0);
    r = r - Qc*(Qc'*r);
end
if norm(r) <= 1e-8*sqrt(d)
    return
end
g = Q*(r/norm(r));
h = objectiveFromDirection(g, nVar);
if isempty(h)
    return
end
if norm(uniformObj) == 0
    obj = h;
else
    obj = (1 - biasWeight)*uniformObj/norm(uniformObj) + biasWeight*h;
end
biased = true;
end


function status = addOrthogonalBiasStatus(status, biasOn, verdict, nBiasedObjectives)
% Adds status.orthogonalBias and status.nBiasedObjectives. On a return before the search the
% verdict is 'notInitialised' when the bias is on, and 'off' when it is off.
if ~biasOn
    verdict = 'off';
end
status.orthogonalBias = verdict;
status.nBiasedObjectives = nBiasedObjectives;
end


function [supportBool, solved] = maximalNonNegativeSupport(S)
% The metabolites that SOME non-negative vector of ker(S') carries, from one LP:
%
%     maximise sum(z)  subject to  S'x = 0,  0 <= z <= x,  z <= 1,  x >= 0 (unbounded).
%
% See attainableNullspaceDimension for why this, and not maximising sum(x), attains the
% maximal support. `solved` is false if the LP returned no usable solution; errors propagate.
[nMet, nRxn] = size(S);
supportBool = false(nMet, 1);
solved = false;
% variables [x; z]
LPproblem.A = [sparse(S'), sparse(nRxn, nMet);
               -speye(nMet), speye(nMet)];
LPproblem.b = zeros(nRxn + nMet, 1);
LPproblem.csense = [repmat('E', nRxn, 1); repmat('L', nMet, 1)];
LPproblem.lb = zeros(2*nMet, 1);
LPproblem.ub = [inf(nMet, 1); ones(nMet, 1)];
LPproblem.c = [zeros(nMet, 1); ones(nMet, 1)];
LPproblem.osense = -1;                      % maximise the number of reachable coordinates
sol = solveCobraLP(LPproblem, 'printLevel', 0);
if sol.stat ~= 1 || isempty(sol.full) || numel(sol.full) ~= 2*nMet
    return
end
% z is 0/1 at the optimum, so the midpoint separates reachable from unreachable robustly
supportBool = sol.full(nMet+1:end) > 0.5;
solved = true;
end


function args = solverArguments(param)
% Name-value arguments for solveCobraLP: the print level findExtremePool uses, then any
% caller settings, so an anchored LP is solved under the same settings as the random ones.
names = fieldnames(param.solverSettings);
args = cell(1, 2 + 2*numel(names));
args{1} = 'printLevel';
args{2} = param.printLevel - 2;
for iName = 1:numel(names)
    args{2*iName + 1} = names{iName};
    args{2*iName + 2} = param.solverSettings.(names{iName});
end
end


function [x, sol, rows] = anchoredCandidate(model, SopT, g, cost, param, Zpos, nBases, ...
    acceptanceTarget, pointIndex, nonZeroColumnsBool)
% One anchored candidate (sparsest basis aim, research R2 and R5):
%
%     minimise cost'*w  subject to  S'*w = 0,  g'*w = 1,  w >= 0,
%
% where S is the operative matrix and SopT = S'. The objective is bounded below by zero, so
% the LP is either infeasible or has an optimal vertex, which lies on an extreme ray. Returns
% the untruncated ray, as solveCandidate does, or empty if the solve is not optimal. With
% param.compareSolvers set, the identical LP goes to every solver of the comparison.
nVar = size(SopT, 2);
nRxn = size(SopT, 1);
LP.A = [SopT; sparse(g(:)')];
LP.b = [zeros(nRxn, 1); 1];
LP.c = cost;
LP.lb = zeros(nVar, 1);
LP.ub = inf(nVar, 1);
LP.csense = repmat('E', nRxn + 1, 1);
LP.osense = 1;
rows = struct([]);
if isempty(param.compareSolvers)
    args = solverArguments(param);
    sol = solveCobraLP(LP, args{:});
    x = untruncatedRay(sol, nVar);
else
    [x, sol, rows] = compareSolversAtState(model, cost, param, 1, Zpos, nBases, ...
        acceptanceTarget, pointIndex, nonZeroColumnsBool, LP);
end
if sol.stat ~= 1
    x = [];
end
if param.printLevel > 2
    fprintf('%s\n', ['Anchored LP: ' sol.origStat]);
end
end


function g = phaseBAnchor(held, nVar)
% A random direction orthogonal to the span of the held rays (rows of `held`), from a sparse
% least-squares projection. A feasible anchored ray w has g'*w = 1 while every held ray h has
% g'*h = 0, so w is independent of them.
g = randn(nVar, 1);
if ~isempty(held)
    H = held';
    g = g - H*(H\g);
end
g = sparse(g);
end


function poolSize = sparsePoolSize(hook)
% Candidates held in the pool of anchored rays. One, chosen in task T010 (measurements/
% sparse-defaults.md): on Recon3D, pools of 10 to 25 gave heavier bases than the aim off on
% most seeds, because larger candidates left in the pool are accepted once their anchors are
% covered; a pool of 20 is exact on ecoli_core only.
if ~isempty(hook)
    poolSize = max(1, round(hook));
    return
end
poolSize = 1;
end


function [Zpos, nExchanges, nLPs, cutShort] = sparseExchange(model, SopT, Zpos, nKept, param, ...
    acceptanceTarget, thresholdHook, t1, maxVisits)
% Exchange pass (research R3). Rays added by the search with more non-zeros than the
% threshold, the median support plus one, are visited largest first, at most `maxVisits` of
% them (max(10, nullity/20), task T010: on Recon3D the weight cut comes from the dozen largest
% rays, and visiting every ray above the median took 2.9x the time of the aim off). For each ray h, param.sparseExchangeAttempts anchored
% LPs are solved at a random metabolite u of its support, with cost 1 off supp(h) and u, and
% 10 on the rest of supp(h). A candidate replaces h if it is sparser, meets the acceptance
% target, and the basis with h replaced keeps full rank.
nVar = size(Zpos, 2);
nBases = size(Zpos, 1);
nExchanges = 0;
nLPs = 0;
cutShort = false;
rowSupport = full(sum(Zpos ~= 0, 2));
added = (nKept + 1:nBases)';
if isempty(thresholdHook)
    threshold = median(rowSupport(added)) + 1;
else
    threshold = thresholdHook;
end
[~, order] = sort(rowSupport(added), 'descend');
visit = added(order);
visit = visit(rowSupport(visit) > threshold);
visit = visit(1:min(numel(visit), maxVisits));
for h = reshape(visit, 1, [])
    support = find(Zpos(h, :));
    for attempt = 1:param.sparseExchangeAttempts
        if toc(t1) > param.maxTime
            cutShort = true;
            return
        end
        u = support(randi(numel(support)));
        cost = ones(nVar, 1);
        cost(support) = 10;
        cost(u) = 1;
        nLPs = nLPs + 1;
        x = anchoredCandidate(model, SopT, sparse(u, 1, 1, nVar, 1), cost, ...
            setfield(param, 'compareSolvers', cell(1, 0)), Zpos, nBases, acceptanceTarget, 0, []); %#ok<SFLD>
        if isempty(x) || nnz(x) >= nnz(Zpos(h, :)) || norm(SopT*x, inf) > acceptanceTarget
            continue
        end
        trial = Zpos;
        trial(h, :) = x';
        nonZeroColumns = full(any(trial ~= 0, 1));
        if getRankLUSOL(trial(:, nonZeroColumns)) == nBases
            if param.printLevel > 1
                fprintf('%s\n', sprintf('Exchange: ray %d, %d -> %d non-zeros.', h, ...
                    nnz(Zpos(h, :)), nnz(x)));
            end
            Zpos = trial;
            support = find(x');
            nExchanges = nExchanges + 1;
        end
    end
end
end


function status = addSparseBasisStatus(status, verdict, Zpos, nAnchoredObjectives, nExchanges)
% Adds the sparsest basis fields (feature 20261114-235801) on every return path. `Zpos` is
% the returned basis in the operative orientation, one ray per row; empty on early returns.
status.sparseBasis = verdict;
status.basisNonzeros = nnz(Zpos);
if isempty(Zpos)
    status.maxRowSupport = 0;
else
    status.maxRowSupport = full(max(sum(Zpos ~= 0, 2)));
end
status.nAnchoredObjectives = nAnchoredObjectives;
status.nExchanges = nExchanges;
end


function info = emptyLusolInfo()
% State of the LUSOL seed, the completion of the remaining directions and the MILP exchange
% (feature 20261115-192306), as reported in status on every return path.
info = struct();
info.lusolAvailable = false;
info.lusolSeed = 'notAttempted';
info.lusolSeedCandidates = 0;
info.lusolSeedKept = 0;
info.lusolSeedDependent = 0;
info.lusolSeedRejected = 0;
info.remainingDirections = 'notAttempted';
info.raysPooled = 0;
info.nPooledLPs = 0;
info.pooledCutShort = false;
info.nMilpSolves = 0;
info.nMilpExchanges = 0;
info.globalMinimumCertified = false;
info.milpCutShort = false;
end


function status = addLusolStatus(status, info)
% Adds the LUSOL seed and completion fields to a status structure, one at a time.
names = fieldnames(info);
for iName = 1:numel(names)
    status.(names{iName}) = info.(names{iName});
end
end


function [Zc, privateRow, privateValue] = lusolCoordinates(Zt)
% The LUSOL nullspace basis Zt (m x d, one basis vector per column) with round-off removed: entries
% below 1e-9 of their column's largest magnitude are zeroed (research R2: the number of
% sign-definite columns of Recon3T is flat from 1e-12 to 1e-6). privateRow(j) is a row non-zero in
% column j only, the one of largest magnitude, and privateValue(j) its entry, so that a nullspace
% vector w has coordinates w(privateRow)./privateValue in this basis (research R1). Both are empty
% when some column has no private row, which a LUSOL basis always has but another basis need not.
[m, d] = size(Zt);
[iRow, jCol, value] = find(Zt);
iRow = iRow(:);                             % find returns rows for a one-row matrix
jCol = jCol(:);
value = full(value(:));
colMax = full(max(abs(Zt), [], 1));
keep = abs(value) >= 1e-9 * reshape(colMax(jCol), [], 1);
Zc = sparse(iRow(keep), jCol(keep), value(keep), m, d);
[iRow, jCol, value] = find(Zc);
iRow = iRow(:);
jCol = jCol(:);
value = full(value(:));
rowCount = full(sum(Zc ~= 0, 2));
single = rowCount(iRow) == 1;
privateRow = zeros(1, d);
privateValue = zeros(1, d);
best = zeros(1, d);
for iEntry = reshape(find(single), 1, [])
    j = jCol(iEntry);
    if abs(value(iEntry)) > best(j)
        best(j) = abs(value(iEntry));
        privateRow(j) = iRow(iEntry);
        privateValue(j) = value(iEntry);
    end
end
if any(privateRow == 0)
    privateRow = [];
    privateValue = [];
end
end


function seedRows = lusolSeedRows(Zc)
% The sign-definite columns of the cleaned LUSOL basis, as non-negative rows of unit mass (as the
% search normalises its rays). Each is a fundamental circuit, so an exact extreme ray (research R1).
hasNegative = full(any(Zc < 0, 1));
hasPositive = full(any(Zc > 0, 1));
signOf = zeros(1, size(Zc, 2));
signOf(hasPositive & ~hasNegative) = 1;
signOf(hasNegative & ~hasPositive) = -1;
selected = find(signOf ~= 0);
if isempty(selected)
    seedRows = sparse(0, size(Zc, 1));
    return
end
seedRows = (Zc(:, selected) .* signOf(selected))';
seedRows = seedRows ./ full(sum(seedRows, 2));
end


function [keptBasis, partition] = partitionCandidates(keptBasis, candidates, S, acceptanceTarget)
% Appends to keptBasis the candidate rows that pass the acceptance of supplied vectors (no negative
% entry; largest residual entry within the target; raising the rank), in order, exactly as
% partitionInitialBasis judges them. The rank of all passing rows is tested at once first, which is
% what the seed and the pooled rays almost always need, and row by row only if that fails.
nCandidates = size(candidates, 1);
partition = emptyInitialBasisPartition(nCandidates);
if nCandidates == 0
    return
end
isNegative = full(any(candidates < 0, 2));
residual = full(max(abs(candidates * S), [], 2));
for iCandidate = 1:nCandidates
    if isNegative(iCandidate)
        partition.rejectedIndex(end+1) = iCandidate;
        partition.rejectedReason{end+1} = 'negative';
    elseif residual(iCandidate) > acceptanceTarget
        partition.rejectedIndex(end+1) = iCandidate;
        partition.rejectedReason{end+1} = 'accuracy';
    end
end
passing = setdiff(1:nCandidates, partition.rejectedIndex);
if isempty(passing)
    return
end
trialBasis = [keptBasis; candidates(passing, :)];
supportBool = full(any(trialBasis ~= 0, 1));
if getRankLUSOL(trialBasis(:, supportBool)) == size(trialBasis, 1)
    keptBasis = trialBasis;
    partition.keptIndex = passing;
    return
end
for iCandidate = passing
    trialBasis = [keptBasis; candidates(iCandidate, :)];
    supportBool = full(any(trialBasis ~= 0, 1));
    if size(trialBasis, 1) == 1 || getRankLUSOL(trialBasis(:, supportBool)) == size(trialBasis, 1)
        keptBasis = trialBasis;
        partition.keptIndex(end+1) = iCandidate;
    else
        partition.dependentIndex(end+1) = iCandidate;
    end
end
end


function [rays, nLPs, cutShort] = pooledCompletion(Zc, privateRow, privateValue, held, nTarget, ...
    param, noPoolGreedy, tStart)
% Pooled completion of the directions the held rays do not span (research R3, option (g)).
%
% Every candidate is the optimal vertex of an anchored LP posed in the coordinates lambda of the
% LUSOL basis (d free variables, w = Zc*lambda):
%
%     minimise 1'*Zc*lambda  subject to  Zc*lambda >= 0,  a'*lambda = 1,
%
% so w = Zc*lambda is a non-negative nullspace vector of least mass, on an extreme ray. In rounds,
% param.remainingPoolSize metabolites that no held ray covers are drawn and anchored (a = Zc(i,:)';
% an infeasible anchor reaches no non-negative vector and is never drawn again), and the sparsest
% candidate is accepted. Each is independent of the held rays because they are zero at its anchor.
% Once every reachable metabolite is covered, a random direction g of the coordinates, orthogonal
% to those held, is the anchor (a = g, then -g). Finally the matroid greedy rule is applied to every
% candidate generated -- sorted by support, each accepted while it raises the rank -- and its
% basis is kept if it is no heavier: this makes the completion exact on ecoli_core (238), where
% accepting each round's sparsest alone gives 241.
[m, d] = size(Zc);
nMissing = nTarget - size(held, 1);
rays = sparse(0, m);
nLPs = 0;
cutShort = false;
if nMissing <= 0
    return
end
coordinates = @(W) full(W(:, privateRow)) ./ privateValue;
Q = orth(coordinates(held)');           % orthonormal basis of the coordinates held
covered = full(any(held ~= 0, 1));
unreachable = false(1, m);
pool = sparse(0, m);
cost = full(sum(Zc, 1))';
args = solverArguments(param);
    function [w, solved] = anchored(anchorRow)
        LP = struct('A', [Zc; anchorRow], 'b', [zeros(m, 1); 1], 'c', cost, ...
            'lb', -inf(d, 1), 'ub', inf(d, 1), 'csense', [repmat('G', m, 1); 'E'], 'osense', 1);
        sol = solveCobraLP(LP, args{:});
        nLPs = nLPs + 1;
        w = [];
        solved = sol.stat == 1 && isfield(sol, 'full') && numel(sol.full) == d;
        if solved
            x = Zc * sol.full;
            x(x < 1e-12 * max(x)) = 0;
            if any(x > 0)
                w = sparse(x' / sum(x));
            else
                solved = false;
            end
        end
    end
    function isNew = raisesRank(Qcur, w)
        lambda = coordinates(w)';
        residual = lambda - Qcur * (Qcur' * lambda);
        isNew = norm(residual) > 1e-8 * max(1, norm(lambda));
    end
    function Qcur = extend(Qcur, w)
        lambda = coordinates(w)';
        r = lambda - Qcur * (Qcur' * lambda);
        r = r - Qcur * (Qcur' * r);
        Qcur = [Qcur, r / norm(r)];
    end
while size(rays, 1) < nMissing
    if toc(tStart) > param.maxTime
        cutShort = true;
        break
    end
    candidatesAt = find(~covered & ~unreachable);
    if isempty(candidatesAt)
        break
    end
    pick = candidatesAt(randperm(numel(candidatesAt), min(param.remainingPoolSize, numel(candidatesAt))));
    roundPool = sparse(0, m);
    for iAnchor = pick
        w = anchored(Zc(iAnchor, :));
        if isempty(w)
            unreachable(iAnchor) = true;
        else
            roundPool = [roundPool; w]; %#ok<AGROW>
        end
    end
    if isempty(roundPool)
        continue
    end
    pool = [pool; roundPool]; %#ok<AGROW>
    [~, order] = sort(full(sum(roundPool ~= 0, 2)));
    for k = order'
        if raisesRank(Q, roundPool(k, :))
            rays = [rays; roundPool(k, :)]; %#ok<AGROW>
            Q = extend(Q, roundPool(k, :));
            covered = covered | full(roundPool(k, :) ~= 0);
            break
        end
    end
end
% Every reachable metabolite is covered and rays are missing: anchor on the private rows of the
% basis vectors whose coordinate direction is least spanned (w(r_j) = 1, i.e. lambda_j > 0), all
% of them in one pool, accepted sparsest first while they raise the rank. Directions chosen at
% random in the coordinates give far heavier rays (research R3), so they are the last resort.
tried = false(1, d);
while size(rays, 1) < nMissing && ~cutShort
    unspanned = 1 - sum(Q.^2, 2)';            % squared distance of e_j from the span held
    unspanned(tried) = 0;
    [value, order] = sort(unspanned, 'descend');
    order = order(value > 1e-8);
    order = order(1:min(numel(order), 2 * (nMissing - size(rays, 1))));
    if isempty(order)
        break
    end
    roundPool = sparse(0, m);
    for j = order
        if toc(tStart) > param.maxTime
            cutShort = true;
            break
        end
        tried(j) = true;
        w = anchored(Zc(privateRow(j), :));
        if ~isempty(w)
            roundPool = [roundPool; w]; %#ok<AGROW>
        end
    end
    pool = [pool; roundPool]; %#ok<AGROW>
    [~, sortOrder] = sort(full(sum(roundPool ~= 0, 2)));
    for k = sortOrder'
        if size(rays, 1) < nMissing && raisesRank(Q, roundPool(k, :))
            rays = [rays; roundPool(k, :)]; %#ok<AGROW>
            Q = extend(Q, roundPool(k, :));
        end
    end
end
while size(rays, 1) < nMissing && ~cutShort
    if toc(tStart) > param.maxTime
        cutShort = true;
        break
    end
    g = randn(d, 1);
    g = g - Q * (Q' * g);
    w = [];
    for anchorSign = [1, -1]
        w = anchored(anchorSign * g');
        if ~isempty(w)
            break
        end
    end
    if isempty(w) || ~raisesRank(Q, w)
        break                                   % the rest is not reachable with non-negative weights
    end
    rays = [rays; w]; %#ok<AGROW>
    pool = [pool; w]; %#ok<AGROW>
    Q = extend(Q, w);
end
if ~noPoolGreedy && size(rays, 1) == nMissing && ~isempty(pool)
    Q2 = orth(coordinates(held)');
    rays2 = sparse(0, m);
    [~, order] = sort(full(sum(pool ~= 0, 2)));
    for k = order'
        if raisesRank(Q2, pool(k, :))
            rays2 = [rays2; pool(k, :)]; %#ok<AGROW>
            Q2 = extend(Q2, pool(k, :));
            if size(rays2, 1) == nMissing
                break
            end
        end
    end
    if size(rays2, 1) == nMissing && nnz(rays2) <= nnz(rays)
        rays = rays2;
    end
end
end


function [B, nSolves, nExchanges, certified, cutShort] = milpExchange(B, first, S, acceptanceTarget, ...
    param, t1, lusolAvailable)
% MILP exchange to a basis of minimum weight (opt-in; research R4). B is the complete basis, one ray
% per row; rays first:end may be replaced (the rows before are the caller's kept vectors). For ray k,
% the vectors that can replace it are the non-negative nullspace vectors w with a non-zero
% coordinate alpha_k = g_k'*w along it, g_k = B'*((B*B')\e_k). For each sign s, the MILP
%
%     minimise 1'*z  s.t.  S'*w = 0, 1'*w = 1, 0 <= w <= z, z binary, s*g_k'*w >= delta,
%                          1'*z <= nnz(ray k) - 1
%
% finds a strictly sparser replacement or proves there is none (infeasible). Its tolerances are
% 1e-9 and its gap 0: with gurobi's defaults, entries below the feasibility tolerance escape w <= z
% and a false support of 423 was found for a true 5,353 on Recon3T. Every candidate is therefore
% verified EXACTLY on its support (verifiedOnSupport) and that vector, not the MILP's w, replaces
% the ray if the basis keeps full rank and it meets the acceptance target. Passes repeat, largest
% ray first, until one makes no exchange; the basis is then certified a global minimum of the
% weight if every MILP of that pass proved infeasibility. delta = 1e-3 of the coordinate of the ray
% itself per unit mass keeps the constraint above solver tolerances: replacements whose coordinate
% is smaller are not considered.
[nB, m] = size(B);
n = size(S, 2);
delta = 1e-3;
nSolves = 0;
nExchanges = 0;
certified = false;
cutShort = false;
milpArgs = {'timeLimit', param.milpTimeLimit, 'feasTol', 1e-9, 'intTol', 1e-9, ...
    'relMipGapTol', 0, 'printLevel', max(param.printLevel - 2, 0)};
changed = true;
while changed
    changed = false;
    allProved = true;
    support = full(sum(B ~= 0, 2));
    eligible = first:nB;
    [~, order] = sort(support(eligible), 'descend');
    eligible = eligible(order);
    G = (full(B * B') \ B)';                % m x nB, column k is g_k
    for k = eligible
        if toc(t1) > param.maxTime
            cutShort = true;
            allProved = false;
            break
        end
        if support(k) <= 1
            continue
        end
        g = full(G(:, k)) * full(sum(B(k, :)));
        best = [];
        for s = [1, -1]
            MILP = struct();
            MILP.A = [S', sparse(n, m); ones(1, m), sparse(1, m); speye(m), -speye(m); ...
                s * g', sparse(1, m); sparse(1, m), ones(1, m)];
            MILP.b = [zeros(n, 1); 1; zeros(m, 1); delta; support(k) - 1];
            MILP.c = [zeros(m, 1); ones(m, 1)];
            MILP.lb = zeros(2*m, 1);
            MILP.ub = ones(2*m, 1);
            MILP.csense = [repmat('E', n + 1, 1); repmat('L', m, 1); 'G'; 'L'];
            MILP.osense = 1;
            MILP.vartype = [repmat('C', m, 1); repmat('B', m, 1)];
            MILP.x0 = [];
            sol = solveCobraMILP(MILP, milpArgs{:});
            nSolves = nSolves + 1;
            if sol.stat == 0
                continue                            % proved: no sparser replacement of this sign
            elseif sol.stat ~= 1 || ~isfield(sol, 'full') || isempty(sol.full)
                allProved = false;                  % time limit or failure: not proved
                continue
            end
            supportZ = find(sol.full(m + 1:end) > 0.5)';
            w = verifiedOnSupport(S, supportZ, s * g, delta, param, lusolAvailable);
            if isempty(w)
                allProved = false;                  % the MILP's vector did not survive exact checking
            elseif nnz(w) < support(k) && (isempty(best) || nnz(w) < nnz(best))
                best = w;
            end
        end
        if ~isempty(best) && full(max(abs(best * S))) <= acceptanceTarget
            trial = B;
            trial(k, :) = best;
            supportBool = full(any(trial ~= 0, 1));
            if getRankLUSOL(trial(:, supportBool)) == nB
                if param.printLevel > 0
                    fprintf('%s\n', sprintf('greedyExtremeRayBasis: MILP exchange, ray %d: %d -> %d non-zeros.', ...
                        k, support(k), nnz(best)));
                end
                B = trial;
                nExchanges = nExchanges + 1;
                changed = true;
                break                               % recompute the coordinates of the new basis
            end
        elseif ~isempty(best)
            allProved = false;
        end
    end
    if cutShort
        break
    end
end
certified = ~cutShort && allProved;
end


function w = verifiedOnSupport(S, supportZ, g, delta, param, lusolAvailable)
% Exact check of a MILP support (research R4): the non-negative left-nullspace vectors of S
% supported on supportZ are K*c with K a basis of the nullspace of S(supportZ,:)'; an LP over c
% finds one of unit mass with coordinate g'*w >= delta, or none. Returns it as a row, or empty.
m = size(S, 1);
w = [];
if isempty(supportZ)
    return
end
A = S(supportZ, :);
A = A(:, full(any(A ~= 0, 1)));
K = [];
if lusolAvailable
    try
        K = getNullSpace(A', 0);
    catch
        K = [];
    end
end
if isempty(K) || norm(A' * K, inf) > 1e-9
    K = null(full(A'));
end
if isempty(K)
    return
end
q = size(K, 2);
LP = struct('A', [K; ones(1, numel(supportZ)) * K; g(supportZ)' * K], ...
    'b', [zeros(numel(supportZ), 1); 1; delta], 'c', zeros(q, 1), 'lb', -inf(q, 1), 'ub', inf(q, 1), ...
    'csense', [repmat('G', numel(supportZ), 1); 'E'; 'G'], 'osense', 1);
args = solverArguments(param);
sol = solveCobraLP(LP, args{:});
if sol.stat ~= 1
    return
end
v = full(K * sol.full);
v(v < 1e-12 * max(v)) = 0;
if ~any(v > 0)
    return
end
w = sparse(1, supportZ, v / sum(v), 1, m);
end
