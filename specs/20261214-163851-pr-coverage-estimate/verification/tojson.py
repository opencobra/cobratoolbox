"""Codecov report (public API, line codes 0 = hit, 1 = miss, 2 = partial) -> coverage.json in
MOcov's format (per line: null, or an execution count), for a checked-out tree."""
import json, os, sys
report, root, out = sys.argv[1:4]
files = []
for f in json.load(open(report))["files"]:
    path = os.path.join(root, f["name"])
    n = len(open(path, "rb").read().decode("utf-8", "replace").splitlines()) if os.path.isfile(path) else 0
    cov = [None] * max(n, max([l for l, _ in f["line_coverage"]] or [0]))
    for line, code in f["line_coverage"]:
        cov[line - 1] = 0 if code == 1 else 1
    files.append({"name": f["name"], "source_digest": "", "coverage": cov})
json.dump({"service_job_id": "none", "service_name": "none", "source_files": files}, open(out, "w"))
