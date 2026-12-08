% The COBRAToolbox: testCalcdGHT.m
%
% Purpose:
%     - calcdGHT returns the standard transformed Gibbs energy of formation of a reactant (a
%       group of pseudoisomer species) at a given real pH, ionic strength and temperature, with
%       the mole fraction, average bound protons, average charge and activity coefficient of each
%       species (Alberty 2003), and, when the standard enthalpies of the species are given and
%       the reactant has 1, 2 or 3 species, its standard transformed enthalpy of formation. This
%       test checks one and two species, the Legendre transformation for pH switched on and off,
%       the (no-op) electrical potential option, the van't Hoff adjustment when standard
%       enthalpies are given, numerically large energies (log-sum-exp), the pH-range warning and
%       the temperature and ionic-strength errors; and the enthalpy for 1, 2 and 3 species, NaN
%       without an error or warning for 4 species, NaN with a warning when the closed form
%       overflows or an input is NaN (feature 20261208-133922-blocker-batch-a).
%     - Expected Gibbs energies come from Alberty's equations written out independently here
%       (Eq. 3.6-3, 3.7-4, 4.4-9/10 of Alberty 2003): RTalpha = 9.20483e-3 T - 1.284668e-5 T^2
%       + 4.95199e-8 T^3, the extended Debye-Hueckel term RTalpha (z^2 - nH) sqrt(I) / (1 + 1.6
%       sqrt(I)), the pH term nH R T ln(10^-pH) and the partition function of the pseudoisomers.
%       Two literature anchors are checked as well: RTalpha = 2.91482 kJ/mol at 298.15 K (the
%       value Alberty 2003 uses at 298.15 K) and the pKa of acetic acid (4.76) obtained from
%       Alberty's species values (dGf0 acetic acid -396.46, acetate -369.31 kJ/mol).
%     - Expected enthalpies are checked two independent ways: (1) the Gibbs-Helmholtz
%       relation dHf0 = -T^2 d(dGf0/T)/dT, with the derivative a central difference of
%       calcdGHT's own dGf0 at T +/- 1e-3 K with the same dHzero (the closed forms of the
%       function were derived from it in Mathematica); (2) the species enthalpies of Alberty
%       2003, Eq. 4.4-11, dHzero + RT^2 (d alpha/dT) (z^2 - nH) sqrt(I) / (1 + 1.6 sqrt(I)), with
%       RT^2 (d alpha/dT) = T^2 (2 * 4.95199e-8 T - 1.284668e-5) from differentiating Eq. 3.7-4,
%       averaged with the returned mole fractions. The species data
%       of acetate, CO2 (total) and ADP are those of the Alberty2006 data shipped with the
%       toolbox (src/analysis/thermo/experimentalData/alberty2006/Alberty2006.mat).
%
% Function under test:
%     src/analysis/thermo/reactantContribution/calcdGHT.m
%
% Tier (Constitution III-Coverage):
%     Tier 1 - no model, no solver, hand-built inputs.
%
% Coverage exemptions:
%     Line 95: inside "if 0" (the error for a pH outside 5 - 9 is switched off), dead code.
%     Line 177: inside "if 0" (electrical potential term), dead code.
%     Lines 426-648: the multiple precision toolbox branch; the condition on line 115 ends in
%     "|| 1", so the else branch is unreachable by any input.
%     Lines 699, 709-712, 723-759: the local helper maxstar is called only as maxstar(x) (line
%     199), so its argument-count error, its two- and three-argument forms and its weighted sum
%     are unreachable through calcdGHT.
%
% Known defects documented (NOT tested, NOT fixed here):
%     - DEFECT: With Legendre = 0, dHf0 is not the enthalpy of the returned dGf0
%       SEVERITY: limitation
%       TRIGGER: calcdGHT([-396.45; -369.31], [-485.76; -486.01], [0; -1], [4; 3], 7, 0.25,
%       310.15, 0, 0)
%       OBSERVED: dHf0 is the enthalpy of the reactant transformed at pHr (the closed forms
%       always use the pH factor (10^-pHr)^nH and the ionic-strength term with z^2 - nH), while
%       dGf0 is computed without the Legendre transformation for pH (no pH term, z^2 only)
%       EXPECTED: Legendre is documented as the "Legendre Transformation for specific pHr", so
%       with Legendre = 0 dHf0 = -T^2 d(dGf0/T)/dT of the returned dGf0 (no transformation);
%       the help (2026-12-08) states that the Legendre option does not apply to dHf0
%       LINES: 162-165, 232, 244-249, 285-310
%
% Authors:
%     - Generated for feature 20261113-142115-test-backfill-tiers, 2026-11-15.
%     - Converted to the quarantine layout after the severity audit 2026-11-15 (T009a).
%     - Restored and extended to the enthalpy, feature 20261208-133922-blocker-batch-a,
%       2026-12-08 (the defect "dHf0 is always NaN" is fixed).

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testCalcdGHT'));
cd(fileDir);

% declare the requirements of this test. A Tier 1 test needs no solver, MATLAB toolbox
% or particular operating system, so none is listed; the call is the standard opening
% of a COBRA test and the place where a requirement would be added later
prepareTest();

% constants of calcdGHT (kJ/mol/K, K)
R = 8.31451e-3;
Tstd = 298.15;
% Alberty 2003, Eq. 3.7-4: RT times the Debye-Hueckel coefficient alpha
rtAlpha = @(temp) 9.20483e-3 * temp - 1.284668e-5 * temp^2 + 4.95199e-8 * temp^3;
% the coefficient of the enthalpy, RT^2 (d alpha/dT) = T^2 d(RTalpha/T)/dT
% = T^2 d/dT (9.20483e-3 - 1.284668e-5 T + 4.95199e-8 T^2)
rt2dAlpha = @(temp) temp^2 * (2 * 4.95199e-8 * temp - 1.284668e-5);
% extended Debye-Hueckel factor sqrt(I) / (1 + 1.6 sqrt(I))
dhFactor = @(is) sqrt(is) / (1 + 1.6 * sqrt(is));
% the inputs are energies of order 1e2 - 1e3 kJ/mol; double arithmetic in a different order
% agrees to about 1e-12 relative, so 1e-9 kJ/mol (absolute) is a safe tolerance
tol = 1e-9;
% Gibbs-Helmholtz with a central difference of calcdGHT's own dGf0 at temp +/- h:
% -T^2 d(dGf0/T)/dT. With h = 1e-3 K the truncation error is below 1e-8 kJ/mol for the
% reactants used here and the rounding error about 1e-7 kJ/mol (eps * |dGf0/T| / h * T^2), so the
% enthalpy is compared to 1e-6 kJ/mol
h = 1e-3;
gibbsHelmholtz = @(dGzero, dHzero, zi, nH, pHr, is, temp) -temp^2 * ...
    (calcdGHT(dGzero, dHzero, zi, nH, pHr, is, temp + h) / (temp + h) ...
    - calcdGHT(dGzero, dHzero, zi, nH, pHr, is, temp - h) / (temp - h)) / (2 * h);
tolH = 1e-6;
% species enthalpies of Alberty 2003, Eq. 4.4-11 (transformed at pHr: z^2 - nH)
speciesH = @(dHzero, zi, nH, is, temp) dHzero + rt2dAlpha(temp) * (zi.^2 - nH) * dhFactor(is);

%% one species, default options: transformed Gibbs energy at pH 7, I = 0.25 M, 298.15 K

dGzero = -100; zi = -1; nH = 3; pHr = 7; is = 0.25; temp = 298.15;
[dGf0, dHf0, mf, aveHbound, aveZi, lambda, gpfnsp] = calcdGHT(dGzero, [], zi, nH, pHr, is, temp);
expected = dGzero - nH * R * temp * log(10^-pHr) - rtAlpha(temp) * (zi^2 - nH) * dhFactor(is);
assert(abs(dGf0 - expected) < tol);
% a single species is the whole reactant: mole fraction 1, averages equal the species values
assert(abs(gpfnsp - dGf0) < tol);
assert(abs(mf - 1) < 1e-12);
assert(abs(aveHbound - nH) < 1e-12 && abs(aveZi - zi) < 1e-12);
% activity coefficient ln(gamma) = -alpha z^2 sqrt(I) / (1 + 1.6 sqrt(I))
assert(abs(lambda - exp(-rtAlpha(temp) * zi^2 * dhFactor(is) / (R * temp))) < 1e-12);
% literature anchor: RTalpha = 2.91482 kJ/mol at 298.15 K (Alberty 2003), recovered from lambda
% of a monovalent ion; the temperature polynomial of Eq. 3.7-4 gives 2.91489 at 298.15 K, so the
% tolerance is 1e-4 kJ/mol
rtAlphaFromLambda = -log(lambda) * R * temp / dhFactor(is);
assert(abs(rtAlphaFromLambda - 2.91482) < 1e-4);
% no standard enthalpy given (dHzero empty): the enthalpy is NaN, as documented
assert(isnan(dHf0));

%% all optional inputs given, printLevel 1 (prints that no multiple precision toolbox is used)

[dGf0Full, dHf0Full] = calcdGHT(dGzero, [], zi, nH, pHr, is, temp, 0, 1, 1, 1);
assert(abs(dGf0Full - dGf0) < tol && isnan(dHf0Full));

%% two species (acetic acid / acetate, Alberty's dGf0 at 298.15 K) at pH 7, I = 0

% species ordered acid (z = 0, nH = 4) then acetate (z = -1, nH = 3)
dGzero = [-396.46; -369.31]; zi = [0; -1]; nH = [4; 3];
[dGf0, ~, mf, aveHbound, aveZi, lambda, gpfnsp] = calcdGHT(dGzero, [], zi, nH, 7, 0, Tstd);
speciesG = dGzero - nH * R * Tstd * log(10^-7);
assert(norm(gpfnsp - speciesG) < tol);
% reactant energy from the partition function (no overflow at these magnitudes)
assert(abs(dGf0 - (-R * Tstd * log(sum(exp(-speciesG / (R * Tstd)))))) < 1e-8);
% mole fractions sum to one; their ratio follows Henderson-Hasselbalch with
% pKa = (dGf0(acetate) - dGf0(acid)) / (R T ln 10)
pKa = (dGzero(2) - dGzero(1)) / (R * Tstd * log(10));
assert(abs(pKa - 4.76) < 0.01);            % literature pKa of acetic acid, to 2 decimals
assert(abs(sum(mf) - 1) < 1e-12);
assert(abs(mf(2) / mf(1) - 10^(7 - pKa)) / 10^(7 - pKa) < 1e-9);
assert(abs(aveHbound - mf' * nH) < 1e-12 && abs(aveZi - mf' * zi) < 1e-12);
% at zero ionic strength every activity coefficient is one
assert(all(abs(lambda - 1) < 1e-15));

%% no Legendre transformation for pH: no pH term, ionic-strength term without -nH

dGzero = [-396.46; -369.31]; zi = [0; -1]; nH = [4; 3]; is = 0.1;
[~, ~, ~, ~, ~, ~, gpfnsp] = calcdGHT(dGzero, [], zi, nH, 7, is, Tstd, 0, 0);
assert(norm(gpfnsp - (dGzero - rtAlpha(Tstd) * zi.^2 * dhFactor(is))) < tol);

%% electrical potential: with or without its Legendre transformation the result is unchanged

% the electrical term is always 0 (the term itself is inside "if 0")
dGf0Chi0 = calcdGHT(dGzero, [], zi, nH, 7, is, Tstd, 0, 1, 1);
dGf0Chi = calcdGHT(dGzero, [], zi, nH, 7, is, Tstd, 50, 1, 1);
dGf0NoChi = calcdGHT(dGzero, [], zi, nH, 7, is, Tstd, 50, 1, 0);
assert(abs(dGf0Chi - dGf0Chi0) < tol && abs(dGf0NoChi - dGf0Chi0) < tol);

%% standard enthalpies given, one species: van't Hoff adjustment to 310.15 K and the enthalpy

dGzero = -100; dHzero = -50; zi = -1; nH = 3; is = 0.25; temp = 310.15;
lastwarn('');
[~, dHf0, ~, ~, ~, ~, gpfnsp] = calcdGHT(dGzero, dHzero, zi, nH, 7, is, temp);
dGzeroT = dGzero * temp / Tstd + dHzero * (1 - temp / Tstd);
expected = dGzeroT - nH * R * temp * log(10^-7) - rtAlpha(temp) * (zi^2 - nH) * dhFactor(is);
assert(abs(gpfnsp - expected) < tol);
% the enthalpy is Alberty's Eq. 4.4-11 for the species (a single species is the reactant)
assert(abs(dHf0 - speciesH(dHzero, zi, nH, is, temp)) < tol);
% and the Gibbs-Helmholtz derivative of the returned dGf0
assert(abs(dHf0 - gibbsHelmholtz(dGzero, dHzero, zi, nH, 7, is, temp)) < tolH);
% no warning for a finite enthalpy
assert(isempty(lastwarn));

%% at zero ionic strength the reactant enthalpy is the species enthalpy

zi = -2; nH = 1;
% at zero ionic strength the reactant enthalpy is the species enthalpy
[~, dHf0] = calcdGHT(-100, -50, zi, nH, 7, 0, Tstd);
assert(abs(dHf0 - (-50)) < tol);

%% two species with enthalpies (acetate, Alberty2006 data): pKa near pH, both species present

% species acetate (z = -1, nH = 3) and acetic acid (z = 0, nH = 4)
dGzero = [-369.31; -396.45]; dHzero = [-486.01; -485.76]; zi = [-1; 0]; nH = [3; 4];
conditions = [4.76 0.1 298.15; 5.5 0.25 310.15; 7 0 280; 6 0.35 313];
for k = 1:size(conditions, 1)
    pHr = conditions(k, 1); is = conditions(k, 2); temp = conditions(k, 3);
    [~, dHf0, mf] = calcdGHT(dGzero, dHzero, zi, nH, pHr, is, temp);
    % Gibbs-Helmholtz on calcdGHT's own dGf0
    assert(abs(dHf0 - gibbsHelmholtz(dGzero, dHzero, zi, nH, pHr, is, temp)) < tolH);
    % the mole-fraction weighted species enthalpies (Alberty 2003); the mole fractions are of
    % order 1 and the species enthalpies about 500 kJ/mol, so 1e-9 kJ/mol
    assert(abs(dHf0 - mf' * speciesH(dHzero, zi, nH, is, temp)) < tol);
end

%% three species with enthalpies (CO2 total: carbonate, bicarbonate, CO2(aq); Alberty2006 data)

dGzero = [-527.81; -586.77; -623.11]; dHzero = [-677.14; -691.99; -699.63];
zi = [-2; -1; 0]; nH = [0; 1; 2];
conditions = [6.3 0.25 298.15; 7 0.25 310.15; 9 0.1 280; 5 0 313];
for k = 1:size(conditions, 1)
    pHr = conditions(k, 1); is = conditions(k, 2); temp = conditions(k, 3);
    [~, dHf0, mf] = calcdGHT(dGzero, dHzero, zi, nH, pHr, is, temp);
    assert(abs(dHf0 - gibbsHelmholtz(dGzero, dHzero, zi, nH, pHr, is, temp)) < tolH);
    assert(abs(dHf0 - mf' * speciesH(dHzero, zi, nH, is, temp)) < tol);
end

%% four species: no closed form, dHf0 is NaN without an error or a warning

dGzero = [-527.81; -586.77; -623.11; -600]; dHzero = [-677.14; -691.99; -699.63; -690];
zi = [-2; -1; 0; -1]; nH = [0; 1; 2; 1];
lastwarn('');
[dGf0, dHf0, mf] = calcdGHT(dGzero, dHzero, zi, nH, 7, 0.25, 310.15);
assert(isnan(dHf0));
assert(isempty(lastwarn));
% the Gibbs energy and mole fractions are still computed
assert(isfinite(dGf0) && abs(sum(mf) - 1) < 1e-12);

%% overflow in the closed form (ADP, Alberty2006 data): NaN with a warning, no error

% exp(-dGzero/(R T)) overflows for species energies of about -1760 kJ/mol or lower
dGzero = [-1906.13; -1947.10; -1971.98]; dHzero = [-2626.54; -2620.94; -2638.54];
zi = [-3; -2; -1]; nH = [12; 13; 14];
lastwarn('');
[dGf0, dHf0, mf] = calcdGHT(dGzero, dHzero, zi, nH, 7, 0.25, Tstd);
assert(isnan(dHf0));
[~, warnId] = lastwarn();
assert(strcmp(warnId, 'COBRA:calcdGHT:dHf0NaN'));
% the Gibbs energy uses the log-sum-exp and is still finite
assert(isfinite(dGf0) && abs(sum(mf) - 1) < 1e-12);

%% a NaN standard enthalpy (one species): NaN with the same warning

lastwarn('');
[~, dHf0] = calcdGHT(-100, NaN, -1, 3, 7, 0.25, Tstd);
assert(isnan(dHf0));
[~, warnId] = lastwarn();
assert(strcmp(warnId, 'COBRA:calcdGHT:dHf0NaN'));

%% large energies: the log-sum-exp (local maxstar) stays finite where exp would overflow

% -gpfnsp/(RT) is about 1.2e3, beyond exp's range (about 709)
dGzero = [-3000; -2990]; zi = [0; 0]; nH = [0; 0];
[dGf0, ~, mf] = calcdGHT(dGzero, [], zi, nH, 7, 0, Tstd);
x = -dGzero / (R * Tstd);
assert(isinf(exp(x(1))));
% closed form for two terms: log(e^x1 + e^x2) = x1 + log(1 + e^(x2 - x1))
assert(abs(dGf0 - (-R * Tstd * (x(1) + log1p(exp(x(2) - x(1)))))) < 1e-9);
assert(all(isfinite(mf)) && abs(sum(mf) - 1) < 1e-12);

%% pH outside 5 - 9: a warning, the result is still computed

lastwarn('');
dGf0 = calcdGHT(-100, [], -1, 3, 4, 0, Tstd);
assert(strcmp(lastwarn, 'pHr out of applicable range, 5 - 9.'));
assert(abs(dGf0 - (-100 - 3 * R * Tstd * log(10^-4))) < tol);

%% temperature or ionic strength outside the tabulated range: errors

assert(verifyCobraFunctionError('calcdGHT', 'inputs', {-100, [], -1, 3, 7, 0, 260}, ...
    'testMessage', 'temperature out of applicable range, 273.15 - 313.15'));
assert(verifyCobraFunctionError('calcdGHT', 'inputs', {-100, [], -1, 3, 7, 0, 320}, ...
    'testMessage', 'temperature out of applicable range, 273.15 - 313.15'));
assert(verifyCobraFunctionError('calcdGHT', 'inputs', {-100, [], -1, 3, 7, 0.5, Tstd}, ...
    'testMessage', 'ionic strength out of applicable range, 0 - 0.35'));
assert(verifyCobraFunctionError('calcdGHT', 'inputs', {-100, [], -1, 3, 7, -0.1, Tstd}, ...
    'testMessage', 'ionic strength out of applicable range, 0 - 0.35'));

% restore the directory
cd(currentDir)
