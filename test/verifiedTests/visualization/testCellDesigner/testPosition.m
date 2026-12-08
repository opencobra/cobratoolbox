% The COBRAToolbox: testPosition.m
%
% Purpose:
%     - position returns the value of the attribute str_ID in an XML line (a character vector,
%       or a cell holding one) and the first and last index of that value in the line. The test
%       checks the width and color attributes of a '<celldesigner:line width=... color=...>'
%       line (the use made by writeCD, writeXML and repairXML), the first and last attribute
%       of a line, an attribute whose name also occurs inside another attribute name (id in
%       metaid), an empty value, that nothing is printed, and the error for an absent
%       attribute (feature 20261208-133922-blocker-batch-a; before, a repeated name stopped the
%       function and every call printed debug output).
%
% Function under test:
%     src/visualization/cellDesigner/position.m
%
% Tier (Constitution III-Coverage):
%     Tier 1 - no model, no solver, hand-written XML lines.
%
% Coverage exemptions:
%     None.
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found.
%
% Authors:
%     - Generated for feature 20261113-142115-test-backfill-tiers, 2026-11-15.
%     - Written in full and the two defects fixed, feature 20261208-133922-blocker-batch-a,
%       2026-12-08.

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testPosition'));
cd(fileDir);

% declare the requirements of this test. A Tier 1 test needs no solver, MATLAB toolbox
% or particular operating system, so none is listed; the call is the standard opening
% of a COBRA test and the place where a requirement would be added later
prepareTest();

%% width and color of a CellDesigner line, as writeCD reads them (a cellstr of one line)

line = '<celldesigner:line width="1.0" color="ff000000"/>';
% the value of width starts after 'width="' (index 27) and ends before the next quote
[value, pStart, pEnd] = position({line}, 'width');
assert(strcmp(value, '1.0'));
assert(pStart == strfind(line, '1.0') && pEnd == pStart + 2);
assert(strcmp(line(pStart:pEnd), value));
% nothing is printed (before: the start index, the rest of the line and the end index)
printed = evalc('[value, pStart, pEnd] = position({line}, ''color'');');
assert(isempty(printed));
assert(strcmp(value, 'ff000000'));
assert(strcmp(line(pStart:pEnd), 'ff000000') && pEnd == numel(line) - 3);

%% a character vector is accepted as well; the first attribute of a line

line = '<reaction metaid="re1" id="re2" reversible="false">';
[value, pStart, pEnd] = position(line, 'metaid');
assert(strcmp(value, 're1') && strcmp(line(pStart:pEnd), 're1'));
% the last attribute
[value, pStart, pEnd] = position(line, 'reversible');
assert(strcmp(value, 'false') && strcmp(line(pStart:pEnd), 'false'));

%% an attribute name that occurs inside another name: the attribute itself is found

% 'id' occurs inside 'metaid'; before, both matches were kept and the call stopped
[value, pStart, pEnd] = position({line}, 'id');
assert(strcmp(value, 're2'));
assert(pStart == strfind(line, 're2') && pEnd == pStart + 2);
% a namespaced name is found when it is asked for in full, and not for its local part
line = '<celldesigner:species celldesigner:id="s1" id="s2">';
assert(strcmp(position(line, 'celldesigner:id'), 's1'));
assert(strcmp(position(line, 'id'), 's2'));

%% an empty value: an empty character vector, with pEnd = pStart - 1

line = '<species name="" id="s1">';
[value, pStart, pEnd] = position(line, 'name');
assert(ischar(value) && isempty(value));
assert(pStart == strfind(line, '""') + 1 && pEnd == pStart - 1);

%% an attribute that is not in the line stops with an error

assert(verifyCobraFunctionError('position', 'inputs', {{line}, 'color'}, ...
    'testMessage', 'The attribute color is not in the line.'));

% change the directory
cd(currentDir)
