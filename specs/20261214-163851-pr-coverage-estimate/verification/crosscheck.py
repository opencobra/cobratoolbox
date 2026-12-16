"""Independent check of the estimate on real data: the line mapping is taken from
`git diff -U0` (not from the script's own matcher), and the estimate is recomputed."""
import json, re, subprocess, sys
sys.path.insert(0, sys.argv[1]); import coverage_summary as cs
base_sha, head_sha = sys.argv[2:4]
B = cs.load_snapshot("snap_baseline.json.gz"); P = cs.load_snapshot("snap_selected.json.gz")
fig = json.load(open("fig-estimated.json"))
def git(*a): return subprocess.run(["git", "-C", "repo"] + list(a), capture_output=True, text=True, check=True).stdout
status = git("diff", "-M", "--name-status", base_sha, head_sha, "--", "src").splitlines()
renamed = {}; touched = set()
for line in status:
    parts = line.split("\t")
    if parts[0].startswith("R"): renamed[parts[2]] = parts[1]; touched.add(parts[2])
    else: touched.add(parts[1])
after_cov = after_tot = 0
for path, e in P["files"].items():
    marks = e["c"]
    if marks is None: continue
    old_path = renamed.get(path, path)
    old_marks = (B["files"].get(old_path) or {}).get("c")
    n = len(marks); old_of = list(range(n)) if path not in touched else None
    if old_of is None:
        old_of = [-1] * n
        if old_path in B["files"]:
            diff = git("diff", "-U0", base_sha, head_sha, "--", old_path, path) if old_path != path else git("diff", "-U0", base_sha, head_sha, "--", path)
            o = nline = 1; hunks = []
            for h in re.finditer(r"^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@", diff, re.M):
                hunks.append((int(h.group(1)), int(h.group(2) or 1), int(h.group(3)), int(h.group(4) or 1)))
            oi = ni = 1
            for (os_, ol, ns, nl) in hunks:
                ostart = os_ if ol else os_ + 1; nstart = ns if nl else ns + 1
                while ni < nstart:
                    old_of[ni - 1] = oi - 1; ni += 1; oi += 1
                oi = ostart + ol; ni = nstart + nl
            while ni <= n:
                old_of[ni - 1] = oi - 1; ni += 1; oi += 1
    for j, m in enumerate(marks):
        if m == "-": continue
        after_tot += 1
        kept = old_marks is not None and old_of[j] != -1 and old_of[j] < len(old_marks) and old_marks[old_of[j]] == "1"
        if m == "1" or kept: after_cov += 1
print("script: after covered/total", fig["after_covered"], fig["after_total"])
print("git   : after covered/total", after_cov, after_tot, "(files with coverage data in the run)")
print("invariant before_total == after_total - added + removed:", fig["before_total"] == fig["after_total"] - fig["added"] + fig["removed"])
print("invariant after_covered - before_covered == newly + added_covered - removed_covered:", fig["after_covered"] - fig["before_covered"] == fig["newly_covered"] + fig["added_covered"] - fig["removed_covered"])
print("sum of per-file gains:", sum(fig["gains"].values()), "| after - before + removed covered of deleted files")
