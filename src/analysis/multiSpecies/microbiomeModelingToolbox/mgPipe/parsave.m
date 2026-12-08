function parsave(fname, data)
% Saves a data variable (e.g., model) from a parfor loop - might not work in R2105b
%
% USAGE:
%
%    parsave(fname, data)
%
% INPUTS:
%    fname:    name of file
%    data:     name of variable
%
% A structure with a field rxns (a model) is saved under the name 'model',
% in a version 7.3 MAT-file when it has 300000 reactions or more. Any other
% value, a structure without rxns included, is saved under the name 'data'.
%
% NOTE:
%    2026-12-08 (feature 20261208-133922-blocker-batch-a): a structure
%    without a field rxns is saved under the name 'data'. Before, it was
%    silently not saved.
%

% need to use v7.3 switch for very large variables
if isstruct(data)
    if isfield(data,'rxns')
        model = data;
        if length(model.rxns) < 300000
            save(fname, 'model')
        else
            save(fname, 'model','-v7.3')
        end
    else
        save(fname, 'data')
    end
else
    save(fname, 'data')
end

end
