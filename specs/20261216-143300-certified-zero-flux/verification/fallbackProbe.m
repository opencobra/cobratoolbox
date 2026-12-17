% T021 (research R9): which inputs make the exact-zero LP of cycleFreeFlux infeasible, so that the
% regularised result is returned with the warning COBRA:cycleFreeFlux:exactZeroFallback?
% Run with matlab -batch; writes fallback-probe.txt next to this file.
fd = fileparts(mfilename('fullpath'));
addpath(fd);
model = buildLoopModel();
internal = model.SIntRxnBool;
cases = {
    'on steady state, no objective',           [-1; 1; 1; 1; 1; 1],         zeros(6, 1), 'max'
    'EX_D off steady state by +1e-4',          [-1; 1 + 1e-4; 1; 1; 1; 1],  zeros(6, 1), 'max'
    'EX_D off steady state by -1e-4',          [-1; 1 - 1e-4; 1; 1; 1; 1],  zeros(6, 1), 'max'
    'EX_A off steady state by +1e-4',          [-1 + 1e-4; 1; 1; 1; 1; 1],  zeros(6, 1), 'max'
    'min sense, positive objective on R1',     [-1; 1; 1; 1; 1; 1],         [0; 0; 1; 0; 0; 0], 'min'
    'max sense, positive objective on R1',     [-1; 1; 1; 1; 1; 1],         [0; 0; 1; 0; 0; 0], 'max'
    };
fid = fopen(fullfile(fd, 'fallback-probe.txt'), 'w');
fprintf(fid, '%s; cycleFreeFlux exact-zero LP fallback probe on the loop model (buildLoopModel)\n', version);
fprintf(fid, '%-40s %-8s %-6s %-22s %-10s %s\n', 'input', 'applied', 'stat', 'origStat', '|Sv|inf', 'warning');
for i = 1:size(cases, 1)
    m = model;
    m.osenseStr = cases{i, 4};
    lastwarn('');
    [v, ~, info] = cycleFreeFlux(cases{i, 2}, cases{i, 3}, m, internal);
    [~, warningId] = lastwarn;
    fprintf(fid, '%-40s %-8d %-6g %-22s %-10.2e %s\n', cases{i, 1}, info.applied, info.stat, ...
        char(string(info.origStat)), norm(m.S * v, inf), warningId);
end
fclose(fid);
type(fullfile(fd, 'fallback-probe.txt'))
