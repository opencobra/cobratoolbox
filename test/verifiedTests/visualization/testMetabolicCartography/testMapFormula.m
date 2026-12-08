% The COBRAToolbox: testMapFormula.m
%
% Purpose:
%     - mapFormula writes the formula of each reaction of rxnList found in a CellDesigner map
%       structure (species names of base and secondary reactants joined by ' + ', '->' or
%       '<=>' by reversibility, then the products), one formula per drawing of a reaction,
%       and returns the reactions found, the reactions of rxnList absent from the map and the
%       reaction names drawn more than once. Expected formulas are written by hand from the
%       documentation.
%     - A list whose reactions are all absent from the map returns empty lists (feature
%       20261208-133922-blocker-batch-a; before, it stopped with an unassigned output).
%
% Function under test:
%     src/visualization/metabolicCartography/mapFormula.m
%
% Tier (Constitution III-Coverage):
%     Tier 1 - no model, no solver, hand-built map structure.
%
% Coverage exemptions:
%     None.
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found.
%
% Authors:
%     - Generated for feature 20261113-142115-test-backfill-tiers, 2026-11-15.
%     - Converted to the quarantine layout after the severity audit 2026-11-15 (T009a).
%     - Help text of mapFormula corrected to match the code (feature 20261120-151023-doc-matches-code), 2026-11-20.
%     - Checks restored and the defect fixed, feature 20261208-133922-blocker-batch-a,
%       2026-12-08.

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testMapFormula'));
cd(fileDir);

% declare the requirements of this test. A Tier 1 test needs no solver, MATLAB toolbox
% or particular operating system, so none is listed; the call is the standard opening
% of a COBRA test and the place where a requirement would be added later
prepareTest();

% a map of four reaction drawings (HEX1 drawn twice); reactions without secondary
% reactants or products hold '' as transformXML2Map writes it
%   HEX1 (1st): glc + atp (secondary) -> g6p + adp (secondary), irreversible
%   PGI:        g6p <=> f6p
%   HEX1 (2nd): glc -> g6p, irreversible
%   PFK:        f6p + atp -> fdp + adp, not requested below
map.rxnName = {'HEX1'; 'PGI'; 'HEX1'; 'PFK'};
map.specID = {'s1'; 's2'; 's3'; 's4'; 's5'; 's6'};
map.specName = {'glc'; 'atp'; 'g6p'; 'adp'; 'f6p'; 'fdp'};
map.rxnBaseReactantID = {{'s1'}; {'s3'}; {'s1'}; {'s5'}};
map.rxnReactantID = {{'s2'}; ''; ''; {'s2'}};
map.rxnBaseProductID = {{'s3'}; {'s5'}; {'s3'}; {'s6'}};
map.rxnProductID = {{'s4'}; ''; ''; {'s4'}};
map.rxnReversibility = {'false'; 'true'; 'false'; 'false'};

%% formulas of the listed reactions; absent and duplicated reactions are reported

% the present reactions are taken in sorted order (HEX1, PGI) and each drawing gives a row;
% GAPD is not in the map (a message is printed)
[formulaList, rxnsList, absentRxns, duplicatedRxns] = mapFormula(map, {'PGI'; 'HEX1'; 'GAPD'});
assert(isequal(formulaList, {'glc + atp -> g6p + adp'; 'glc -> g6p'; 'g6p <=> f6p'}));
assert(isequal(rxnsList, {'HEX1'; 'HEX1'; 'PGI'}));
assert(isequal(absentRxns, {'GAPD'}));
assert(isequal(duplicatedRxns, {'HEX1'}));

%% all listed reactions present, none duplicated

[formulaList, rxnsList, absentRxns, duplicatedRxns] = mapFormula(map, {'PFK'; 'PGI'});
assert(isequal(formulaList, {'f6p + atp -> fdp + adp'; 'g6p <=> f6p'}));
assert(isequal(rxnsList, {'PFK'; 'PGI'}));
assert(isempty(absentRxns));
assert(isempty(duplicatedRxns));

%% no listed reaction in the map: empty lists, the absent reactions listed

[formulaList, rxnsList, absentRxns, duplicatedRxns] = mapFormula(map, {'RX'});
assert(iscell(formulaList) && isempty(formulaList));
assert(iscell(rxnsList) && isempty(rxnsList));
assert(isequal(absentRxns, {'RX'}));
assert(isempty(duplicatedRxns));

% the first output alone
formulaList = mapFormula(map, {'RX'; 'RY'});
assert(iscell(formulaList) && isempty(formulaList));

% change the directory
cd(currentDir)
