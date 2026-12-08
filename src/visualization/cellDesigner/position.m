function [string, p_st, p_ed] = position(str_long, str_ID)
% Retrieve the value of an attribute (`str_ID`) in the line (`str_long`) of the
% XML file and identify the starting and ending indices of the value in the
% attribute line of the XML file.
%
% USAGE:
%
%    [string, p_st, p_ed] = position(str_long, str_ID)
%
% INPUTS:
%    str_long:       The line of the XML file: a character vector, or a cell
%                    array holding it as its first element (as cellstr returns)
%    str_ID:         The name of the attribute, e.g. 'width' or
%                    'celldesigner:id'
%
% OUTPUTS:
%    string:         The value of the attribute (the text between the quotes
%                    of str_ID="...")
%    p_st:           The starting index of the value in the line
%    p_ed:           The ending index of the value in the line (p_st - 1 for
%                    an empty value)
%
% The attribute is matched as a whole name: str_ID must start the line or
% follow white space, and be followed by =". So 'id' does not match inside
% 'metaid' or 'celldesigner:id'. The first such attribute is used. When the
% line has no such attribute, the function stops with the error 'The
% attribute <str_ID> is not in the line.'. Nothing is printed.
%
% NOTE:
%    2026-12-08 (feature 20261208-133922-blocker-batch-a): the attribute is
%    matched as a whole name, a character vector is accepted, and nothing is
%    printed. Before, every occurrence of the text str_ID was used, so a name
%    that also occurred inside another (id in metaid) stopped the function with
%    'Colon operands must be real scalars.'; each call printed the start index,
%    the rest of the line and the end index; and an absent attribute stopped
%    with an indexing error.
%
% .. Author: - Longfei Mao Oct/2014

if iscell(str_long)
    str_long = str_long{1};
end
% the value between the quotes of str_ID="...", str_ID a whole attribute name
[tokens, tokenExtents] = regexp(str_long, ['(?<=^|\s)' regexptranslate('escape', str_ID) '="([^"]*)"'], 'tokens', 'tokenExtents', 'once');
if isempty(tokens)
    error('The attribute %s is not in the line.', str_ID);
end
string = tokens{1};
p_st = tokenExtents(1, 1);
p_ed = tokenExtents(1, 2);

end
