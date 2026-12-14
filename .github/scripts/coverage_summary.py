#!/usr/bin/env python3
"""Coverage summary for a pull request: patch coverage, and the project coverage, measured
when the run executed the whole suite and estimated when it executed selected tests.

Described in ``.github/scripts/README.md`` ("Coverage summary"). In short:

  snapshot        (CI step 1, after the tests) writes, for every tracked ``src/**/*.m``, a
                  short hash of each line and its coverage mark, plus the base version's line
                  hashes of the files the pull request changes, and the facts of the run.
  summarize       turns the run's snapshot and a baseline (the snapshot of the latest full
                  run of the target branch) into Markdown. A baseline is carried forward
                  line by line: a line that did not change keeps the baseline's result.
  fetch-artifact  \\
  fetch-baseline   } read run artifacts through the GitHub API.
  comment         /  creates or updates the one coverage comment of a pull request.

HARD RULE: nothing here may fail a CI run. Every command ends with status 0; when it cannot
do its work it says why on stderr and, for ``summarize``, in the text it writes. Standard
library only.
"""

import argparse
import datetime
import difflib
import gzip
import hashlib
import io
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
import zipfile

VERSION = 1
MARKER = "<!-- cobra-coverage-summary -->"
SNAPSHOT_NAME = "coverage_snapshot.json.gz"
MEASURED_DIR = "src/"
MEASURED_EXT = ".m"

# Limits: what is read can come from a pull request's run, so it is bounded.
MAX_FILES = 50000
MAX_LINES_PER_FILE = 200000
MAX_DOWNLOAD = 200 * 2**20          # bytes, compressed or not
MAX_COMMENT = 60000                 # GitHub's limit is 65536 characters
MAX_LISTED_FILES = 5
MAX_NAME = 120
RENAME_PAIR_BUDGET = 4000           # similarity comparisons when pairing renamed files
RENAME_MIN_RATIO = 0.6
STALE_DAYS = 30
HTTP_TIMEOUT = 60
API = "https://api.github.com"


def log(message):
    """Progress and reasons go to stderr; stdout is for KEY=VALUE results."""
    print("coverage_summary: " + str(message), file=sys.stderr)


# ----------------------------------------------------------------------------- reading


def line_hashes(text):
    """One short hash per line; trailing white space (and CR) does not count."""
    return [hashlib.sha1(line.rstrip().encode("utf-8", "replace")).hexdigest()[:8]
            for line in text.splitlines()]


def read_text(path):
    with open(path, "rb") as handle:
        return handle.read().decode("utf-8", "replace")


def marks_from_counts(counts):
    """MOcov's per-line list (null, or a count) as one character per line."""
    out = []
    for value in counts:
        if value is None:
            out.append("-")
        else:
            try:
                out.append("1" if float(value) > 0 else "0")
            except (TypeError, ValueError):
                out.append("-")
    return "".join(out)


def read_coverage_json(path):
    """{name: marks} from MOcov's coveralls-style JSON. Raises on anything unexpected."""
    data = json.loads(read_text(path))
    result = {}
    for entry in data["source_files"]:
        name, counts = entry["name"], entry["coverage"]
        if isinstance(name, str) and isinstance(counts, list):
            result[name] = marks_from_counts(counts[:MAX_LINES_PER_FILE])
    return result


def read_coverage_xml(path):
    """{name: marks} from a Cobertura XML: only executable lines are listed."""
    result = {}
    for cls in ET.parse(path).getroot().iter("class"):
        name = cls.get("filename")
        if not name:
            continue
        hits = {}
        for line in cls.iter("line"):
            try:
                number = int(line.get("number"))
                if 1 <= number <= MAX_LINES_PER_FILE:
                    hits[number] = hits.get(number, 0) + int(float(line.get("hits", "0")))
            except (TypeError, ValueError):
                continue
        marks = ["-"] * (max(hits) if hits else 0)
        for number, count in hits.items():
            marks[number - 1] = "1" if count > 0 else "0"
        result[name] = "".join(marks)
    return result


def read_coverage(json_path, xml_path, notes):
    """Coverage marks by name, and where they came from ('json', 'xml' or 'none')."""
    for kind, path, reader in (("json", json_path, read_coverage_json),
                               ("xml", xml_path, read_coverage_xml)):
        if not path or not os.path.isfile(path):
            continue
        try:
            marks = reader(path)
        except Exception as error:  # damaged file: try the other format
            notes.append("the coverage %s file could not be read (%s)" % (kind, type(error).__name__))
            continue
        if marks:
            return marks, kind
    return {}, "none"


def resolve_names(marks_by_name, tracked, notes):
    """Map the coverage tool's names onto tracked paths: exact, else a unique suffix."""
    tracked_set = set(tracked)
    by_base = {}
    for path in tracked:
        by_base.setdefault(path.rsplit("/", 1)[-1], []).append(path)
    resolved, dropped = {}, 0
    for name, marks in marks_by_name.items():
        clean = name.replace("\\", "/")
        while clean.startswith("./"):
            clean = clean[2:]
        if clean in tracked_set:
            resolved[clean] = marks
            continue
        candidates = [p for p in by_base.get(clean.rsplit("/", 1)[-1], [])
                      if clean.endswith("/" + p) or p.endswith("/" + clean)]
        if len(candidates) == 1:
            resolved[candidates[0]] = marks
        else:
            dropped += 1
    if dropped:
        notes.append("%d coverage entries matched no measured file" % dropped)
    return resolved


def fit_marks(marks, n_lines):
    """Cut or pad the marks to the file's number of lines; True when they had to change."""
    if len(marks) == n_lines:
        return marks, False
    return (marks[:n_lines] + "-" * max(0, n_lines - len(marks))), True


# ----------------------------------------------------------------------------- git


def git(root, *args):
    """Output of a git command, or None when it fails (no git, no repository, bad ref)."""
    try:
        done = subprocess.run(["git", "-C", root] + list(args), capture_output=True, timeout=120)
    except (OSError, subprocess.SubprocessError):
        return None
    if done.returncode != 0:
        return None
    return done.stdout.decode("utf-8", "replace")


def is_measured(path):
    return path.startswith(MEASURED_DIR) and path.endswith(MEASURED_EXT)


def tracked_files(root):
    listed = git(root, "ls-files", "-z", "--", MEASURED_DIR)
    if listed is not None:
        paths = [p for p in listed.split("\0") if p]
    else:
        paths = []
        for folder, _dirs, names in os.walk(os.path.join(root, MEASURED_DIR)):
            for name in names:
                paths.append(os.path.relpath(os.path.join(folder, name), root).replace(os.sep, "/"))
    return sorted(p for p in paths if is_measured(p) and os.path.isfile(os.path.join(root, p)))


def base_versions(root, base_ref, notes):
    """The base version of every measured file the checkout changes against ``base_ref``."""
    if not base_ref:
        return None
    merge_base = git(root, "merge-base", base_ref, "HEAD")
    if merge_base is None:
        notes.append("the base of the pull request could not be found, so changed lines are unknown")
        return None
    merge_base = merge_base.strip()
    status = git(root, "diff", "-M", "--name-status", "-z", merge_base, "HEAD", "--", MEASURED_DIR)
    if status is None:
        notes.append("the changes of the pull request could not be listed")
        return None
    fields = [f for f in status.split("\0") if f != ""]
    changed, deleted, i = {}, {}, 0

    def base_hashes(path):
        text = git(root, "show", "%s:%s" % (merge_base, path))
        return None if text is None else line_hashes(text)

    while i < len(fields):
        code = fields[i]
        if code[:1] in ("R", "C") and i + 2 < len(fields):
            old, new = fields[i + 1], fields[i + 2]
            i += 3
            if is_measured(new):
                # a copy is a new file: its source is still there and is counted as itself
                source = old if (code[:1] == "R" and is_measured(old)) else None
                hashes = base_hashes(old) if source else None
                changed[new] = {"from": source if hashes is not None else None, "h": hashes}
            if code[:1] == "R" and is_measured(old) and not is_measured(new):
                deleted[old] = {"h": base_hashes(old) or []}
            continue
        if i + 1 >= len(fields):
            break
        path = fields[i + 1]
        i += 2
        if not is_measured(path):
            continue
        if code[:1] == "A":
            changed[path] = {"from": None, "h": None}
        elif code[:1] == "D":
            deleted[path] = {"h": base_hashes(path) or []}
        else:
            hashes = base_hashes(path)
            if hashes is None:
                notes.append("the base version of a changed file could not be read")
                continue
            changed[path] = {"from": path, "h": hashes}
    return {"commit": merge_base, "changed": changed, "deleted": deleted}


def count_tests(junit_path):
    """Number of test cases in the JUnit report, or None."""
    if not junit_path or not os.path.isfile(junit_path):
        return None
    try:
        return sum(1 for _ in ET.parse(junit_path).getroot().iter("testcase"))
    except Exception:
        return None


def baseline_branch(event, ref, base_ref, head_repo, repo, mode, coverage_source):
    """The branch this run is a baseline for, or '' (see README: which runs are a baseline)."""
    if mode != "full" or coverage_source == "none":
        return ""
    if event in ("workflow_dispatch", "schedule", "push"):
        for branch in ("develop", "master"):
            if ref == "refs/heads/" + branch:
                return branch
        return ""
    if event == "pull_request" and base_ref == "master" and head_repo and head_repo == repo:
        return "master"
    return ""


# ----------------------------------------------------------------------------- snapshot


def build_snapshot(root, coverage_json, coverage_xml, base_ref, facts, junit=None):
    notes = []
    tracked = tracked_files(root)
    marks_by_name, source = read_coverage(coverage_json, coverage_xml, notes)
    marks = resolve_names(marks_by_name, tracked, notes)
    files, refit = {}, 0
    for path in tracked[:MAX_FILES]:
        hashes = line_hashes(read_text(os.path.join(root, path)))[:MAX_LINES_PER_FILE]
        entry = {"h": hashes, "c": None}
        if path in marks:
            entry["c"], changed = fit_marks(marks[path], len(hashes))
            refit += changed
        files[path] = entry
    if refit:
        notes.append("files with another number of lines than their coverage data: %d" % refit)
    if source == "none":
        notes.append("the run produced no coverage data")
    commit = (git(root, "rev-parse", "HEAD") or "").strip()
    date = (git(root, "show", "-s", "--format=%cI", "HEAD") or "").strip()
    if not date:
        date = datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds")
    snapshot = {"version": VERSION, "commit": commit, "date": date, "coverage_source": source,
                "tests": count_tests(junit), "files": files,
                "base": base_versions(root, base_ref, notes), "notes": notes}
    snapshot.update(facts)
    return snapshot


def write_snapshot(snapshot, path):
    with gzip.open(path, "wt", encoding="utf-8") as handle:
        json.dump(snapshot, handle, separators=(",", ":"))


def load_snapshot(path):
    """A checked snapshot. Raises ValueError with a reason a reader can act on."""
    try:
        with open(path, "rb") as handle:
            raw = handle.read(MAX_DOWNLOAD + 1)
    except OSError as error:
        raise ValueError("it could not be opened (%s)" % type(error).__name__)
    if len(raw) > MAX_DOWNLOAD:
        raise ValueError("it is larger than the limit")
    try:
        if raw[:2] == b"\x1f\x8b":
            raw = gzip.GzipFile(fileobj=io.BytesIO(raw)).read(MAX_DOWNLOAD + 1)
            if len(raw) > MAX_DOWNLOAD:
                raise ValueError("it is larger than the limit")
        data = json.loads(raw.decode("utf-8"))
    except ValueError:
        raise
    except Exception as error:
        raise ValueError("it is not a readable snapshot (%s)" % type(error).__name__)
    return check_snapshot(data)


def check_snapshot(data):
    if not isinstance(data, dict) or not isinstance(data.get("files"), dict):
        raise ValueError("it is not a snapshot")
    if data.get("version") != VERSION:
        raise ValueError("it has format version %r, this script reads version %d"
                         % (data.get("version"), VERSION))
    if len(data["files"]) > MAX_FILES:
        raise ValueError("it lists too many files")
    clean = {}
    for path, entry in data["files"].items():
        if not (isinstance(path, str) and isinstance(entry, dict)):
            raise ValueError("it has a malformed file entry")
        hashes, marks = entry.get("h"), entry.get("c")
        if not isinstance(hashes, list) or len(hashes) > MAX_LINES_PER_FILE or \
                not all(isinstance(h, str) for h in hashes):
            raise ValueError("it has malformed line data")
        if marks is not None:
            if not isinstance(marks, str) or set(marks) - set("-01"):
                raise ValueError("it has malformed coverage marks")
            marks, _ = fit_marks(marks, len(hashes))
        clean[path] = {"h": hashes, "c": marks}
    data["files"] = clean
    base = data.get("base")
    if base is not None:
        try:
            changed = {str(p): {"from": e.get("from"), "h": e.get("h")}
                       for p, e in base["changed"].items()}
            deleted = {str(p): {"h": list(e.get("h") or [])} for p, e in base["deleted"].items()}
            for entry in changed.values():
                if entry["h"] is not None and not isinstance(entry["h"], list):
                    raise ValueError
                if entry["from"] is not None and not isinstance(entry["from"], str):
                    raise ValueError
            data["base"] = {"commit": str(base.get("commit", "")), "changed": changed,
                            "deleted": deleted}
        except Exception:
            raise ValueError("it has malformed data on the changed files")
    if not isinstance(data.get("notes"), list):
        data["notes"] = []
    return data


# ----------------------------------------------------------------------------- matching


def match_lines(old, new):
    """For each line of ``new``, the index of the line of ``old`` it equals, or -1."""
    if old == new:
        return list(range(len(new)))
    mapping = [-1] * len(new)
    matcher = difflib.SequenceMatcher(None, old, new, autojunk=False)
    for block in matcher.get_matching_blocks():
        for k in range(block.size):
            mapping[block.b + k] = block.a + k
    return mapping


def pair_renamed(gone, arrived):
    """Pair files that left (``gone``: {path: hashes}) with files that appeared, by content.

    Identical content first; then the most similar candidate above RENAME_MIN_RATIO, same
    base name first, within RENAME_PAIR_BUDGET comparisons. Returns {new path: old path}."""
    pairs, used = {}, set()
    by_content = {}
    for path in sorted(gone):
        by_content.setdefault(tuple(gone[path]), []).append(path)
    for path in sorted(arrived):
        for old in by_content.get(tuple(arrived[path]), []):
            if old not in used and gone[old]:
                pairs[path] = old
                used.add(old)
                break
    budget = RENAME_PAIR_BUDGET
    for path in sorted(arrived):
        if path in pairs or not arrived[path]:
            continue
        base = path.rsplit("/", 1)[-1]
        candidates = sorted((p for p in gone if p not in used and gone[p]),
                            key=lambda p: (p.rsplit("/", 1)[-1] != base, p))
        best, best_ratio = None, RENAME_MIN_RATIO
        for old in candidates:
            if budget <= 0:
                break
            budget -= 1
            matcher = difflib.SequenceMatcher(None, gone[old], arrived[path], autojunk=False)
            if matcher.real_quick_ratio() < best_ratio or matcher.quick_ratio() < best_ratio:
                continue
            ratio = matcher.ratio()
            if ratio >= best_ratio:
                best, best_ratio = old, ratio
                if old.rsplit("/", 1)[-1] == base:
                    break
        if best is not None:
            pairs[path] = best
            used.add(best)
    return pairs


# ----------------------------------------------------------------------------- arithmetic


def percent(covered, total):
    return 100.0 * covered / total if total else 0.0


def own_totals(snapshot):
    """(covered, executable) as the snapshot's own run measured them."""
    covered = total = 0
    for entry in snapshot["files"].values():
        marks = entry["c"] or ""
        covered += marks.count("1")
        total += marks.count("1") + marks.count("0")
    return covered, total


def compute(snapshot, baseline):
    """All figures of the summary. ``baseline`` may be None."""
    files = snapshot["files"]
    base = snapshot.get("base") or {"changed": {}, "deleted": {}}
    changed, deleted = base["changed"], base["deleted"]
    measured = snapshot.get("mode") == "full"
    result = {"measured": measured, "has_baseline": baseline is not None, "notes": []}

    # ---- patch coverage: lines of changed files that do not match their base version
    patch_cov = patch_tot = 0
    untested, unmeasured_changed = {}, 0
    to_base = {}                                   # path -> merged line index -> base line index
    for path, info in changed.items():
        entry = files.get(path)
        if entry is None:
            continue
        mapping = match_lines(info["h"] or [], entry["h"])
        to_base[path] = mapping
        if entry["c"] is None:
            unmeasured_changed += 1
            continue
        missed = 0
        for j, old in enumerate(mapping):
            if old == -1 and entry["c"][j] != "-":
                patch_tot += 1
                if entry["c"][j] == "1":
                    patch_cov += 1
                else:
                    missed += 1
        if missed:
            untested[path] = missed
    result.update(patch_covered=patch_cov, patch_total=patch_tot, untested=untested,
                  has_patch=snapshot.get("base") is not None)
    if unmeasured_changed:
        result["notes"].append("%d changed files have no coverage data and are not counted"
                               % unmeasured_changed)

    run_cov, run_tot = own_totals(snapshot)
    result.update(run_covered=run_cov, run_total=run_tot)
    if baseline is None:
        return result

    # ---- the baseline carried forward
    bfiles = baseline["files"]
    result["baseline_covered"], result["baseline_total"] = own_totals(baseline)

    # the tree before the pull request: merged tree, changed files in their base version
    before_hashes = {}                             # before path -> hashes
    before_of = {}                                 # merged path -> before path (None: new file)
    for path, entry in files.items():
        if path in changed:
            source = changed[path]["from"]
            if source is None or changed[path]["h"] is None:
                before_of[path] = None
                continue
            before_of[path] = source
            before_hashes[source] = changed[path]["h"]
        else:
            before_of[path] = path
            before_hashes[path] = entry["h"]
    for path, info in deleted.items():
        before_hashes[path] = info["h"]

    # files renamed or moved since the baseline
    gone = {p: e["h"] for p, e in bfiles.items() if p not in before_hashes}
    arrived = {p: h for p, h in before_hashes.items() if p not in bfiles}
    renamed = pair_renamed(gone, arrived) if gone and arrived else {}

    def baseline_marks_at(before_path):
        """Baseline mark for each line of the before version of a file ('' = no credit)."""
        source = before_path if before_path in bfiles else renamed.get(before_path)
        hashes = before_hashes[before_path]
        if source is None or bfiles[source]["c"] is None:
            return [""] * len(hashes)
        marks = bfiles[source]["c"]
        return [marks[i] if i != -1 else "" for i in match_lines(bfiles[source]["h"], hashes)]

    before_cov = before_tot = after_cov = after_tot = 0
    newly = added = added_cov = removed = removed_cov = 0
    gains, uncounted = {}, 0
    for path, entry in files.items():
        marks = entry["c"]
        bpath = before_of[path]
        credit = baseline_marks_at(bpath) if bpath is not None else []
        mapping = to_base.get(path) if path in changed else None
        if bpath is None:
            mapping = [-1] * len(entry["h"])
        elif mapping is None:
            mapping = range(len(entry["h"]))
        file_before = file_after = 0
        matched_before = set()
        for j, old in enumerate(mapping):
            was = credit[old] if old != -1 else ""
            if old != -1:
                matched_before.add(old)
            if marks is None:                      # no data from this run: baseline only
                if was in ("0", "1"):
                    before_tot += 1
                    after_tot += 1
                    if was == "1":
                        before_cov += 1
                        after_cov += 1
                        file_before += 1
                        file_after += 1
                elif old == -1 or was == "":
                    uncounted += 1
                continue
            if marks[j] == "-":
                continue
            ran = marks[j] == "1"
            kept = (not measured) and was == "1"
            after_tot += 1
            if ran or kept:
                after_cov += 1
                file_after += 1
            if old == -1:
                added += 1
                added_cov += ran
            else:
                before_tot += 1
                if was == "1":
                    before_cov += 1
                    file_before += 1
                elif ran:
                    newly += 1
        if bpath is not None and path in changed:  # lines the pull request removed
            for i, was in enumerate(credit):
                if i not in matched_before and was in ("0", "1"):
                    removed += 1
                    before_tot += 1
                    if was == "1":
                        removed_cov += 1
                        before_cov += 1
                        file_before += 1
        if file_after != file_before:
            gains[path] = file_after - file_before
    for path in deleted:                           # files the pull request deleted
        for was in baseline_marks_at(path):
            if was in ("0", "1"):
                removed += 1
                before_tot += 1
                if was == "1":
                    removed_cov += 1
                    before_cov += 1
    if uncounted:
        result["notes"].append("lines of files without coverage data in this run that could not "
                               "be counted: %d" % uncounted)
    if renamed:
        result["notes"].append("%d files were matched to a renamed or moved file of the baseline"
                               % len(renamed))
    result.update(before_covered=before_cov, before_total=before_tot, after_covered=after_cov,
                  after_total=after_tot, newly_covered=newly, added=added, added_covered=added_cov,
                  removed=removed, removed_covered=removed_cov, gains=gains)
    return result


# ----------------------------------------------------------------------------- text


def safe_name(text):
    """A file name or ref as data: no control or markup characters, bounded length."""
    text = re.sub(r"[^A-Za-z0-9_./+@ -]", "?", str(text))
    return text if len(text) <= MAX_NAME else "..." + text[-(MAX_NAME - 3):]


def safe_sha(text):
    text = str(text or "")
    return text[:7] if re.fullmatch(r"[0-9a-fA-F]{7,64}", text) else "unknown"


def safe_date(text):
    match = re.match(r"\d{4}-\d{2}-\d{2}", str(text or ""))
    return match.group(0) if match else "unknown date"


def age_days(date_text, now=None):
    try:
        then = datetime.date.fromisoformat(str(date_text)[:10])
    except ValueError:
        return None
    return ((now or datetime.datetime.now(datetime.timezone.utc).date()) - then).days


def lines_text(count, singular="line", plural="lines"):
    return "%d %s" % (count, singular if count == 1 else plural)


def points(before, after):
    return "%+.2f points" % (after - before)


def file_list(counts, suffix):
    """Up to MAX_LISTED_FILES lines '- `file`: N suffix', largest first."""
    ordered = sorted(counts.items(), key=lambda item: (-abs(item[1]), item[0]))
    lines = ["- `%s`: %s" % (safe_name(path), suffix(count))
             for path, count in ordered[:MAX_LISTED_FILES]]
    if len(ordered) > MAX_LISTED_FILES:
        lines.append("- and %d more files" % (len(ordered) - MAX_LISTED_FILES))
    return lines


def render(snapshot, baseline, figures, baseline_problem=None, now=None):
    """The Markdown of the comment and of the job summary."""
    out = [MARKER, "### Coverage summary", ""]
    selected = snapshot.get("mode") != "full"
    tests = snapshot.get("tests")
    run = "selected tests" if selected else "the whole suite"
    if isinstance(tests, int) and not isinstance(tests, bool) and \
            snapshot.get("coverage_source") != "none":
        run += ", %d test files" % tests
    out.append("Commit `%s`, %s." % (safe_sha(snapshot.get("commit")), run))
    out.append("")
    if snapshot.get("coverage_source") == "none":
        out.append("**No coverage was measured in this run**, so there is nothing to report. "
                   "The tests may have stopped early, or no test was selected.")
        return finish(out, snapshot, figures)

    # patch coverage
    if not figures["has_patch"]:
        out.append("**Changed lines**: not available (the base of the pull request was not "
                   "found in the run).")
    elif figures["patch_total"] == 0:
        out.append("**Changed lines**: this pull request changes no executable line of `src/`.")
    else:
        out.append("**Changed lines tested: %.1f%%** (%d of %d executable lines added or modified "
                   "in `src/`)." % (percent(figures["patch_covered"], figures["patch_total"]),
                                    figures["patch_covered"], figures["patch_total"]))
        if figures["untested"]:
            out.append("")
            out.append("Untested changed lines:")
            out.extend(file_list(figures["untested"], lines_text))
    out.append("")

    # project coverage
    label = "estimated" if selected else "measured"
    if baseline is None:
        if selected:
            out.append("**Project coverage (estimated)**: not available, because %s. "
                       "This run executed selected tests only, so its own figure is not the "
                       "project's coverage." % (baseline_problem or "there is no baseline"))
        else:
            out.append("**Project coverage (measured): %.2f%%** (%d of %d executable lines). "
                       "Nothing to compare it with, because %s."
                       % (percent(figures["run_covered"], figures["run_total"]),
                          figures["run_covered"], figures["run_total"],
                          baseline_problem or "there is no baseline"))
        return finish(out, snapshot, figures)

    before = percent(figures["before_covered"], figures["before_total"])
    after = percent(figures["after_covered"], figures["after_total"])
    out.append("**Project coverage (%s): %.2f%% → %.2f%% (%s)**"
               % (label, before, after, points(before, after)))
    out.append("")
    out.append("- existing lines newly covered by this run: %d" % figures["newly_covered"])
    out.append("- executable lines added: %d, of which tested: %d"
               % (figures["added"], figures["added_covered"]))
    out.append("- executable lines removed: %d, of which were covered: %d"
               % (figures["removed"], figures["removed_covered"]))
    gains = {p: g for p, g in figures["gains"].items() if g > 0}
    losses = {p: g for p, g in figures["gains"].items() if g < 0}
    if gains:
        out.append("")
        out.append("Largest gains in covered lines:")
        out.extend(file_list(gains, lambda n: "%+d" % n))
    if losses:
        out.append("")
        out.append("Largest losses in covered lines:")
        out.extend(file_list(losses, lambda n: "%+d" % n))
    out.append("")
    out.append("Baseline: the latest full run of `%s`, commit `%s` (%s), which measured %.2f%%. "
               "\"Before\" is that run carried forward to the target branch as it is now."
               % (safe_name(baseline.get("branch", "?")), safe_sha(baseline.get("commit")),
                  safe_date(baseline.get("date")),
                  percent(figures["baseline_covered"], figures["baseline_total"])))
    if selected:
        out.append("")
        out.append("This run executed selected tests only, so the project figure is an "
                   "**estimate**: lines that did not change keep the baseline's result. It can be "
                   "too high when a test that did not run was removed or weakened. For the "
                   "measured figure, run the whole suite: add the `ci-full` label to the pull "
                   "request, or open a pull request to `master`.")
    days = age_days(baseline.get("date"), now)
    if days is not None and days > STALE_DAYS:
        figures["notes"].append("the baseline is %d days old; a full run of the target branch "
                                "would refresh it" % days)
    if baseline.get("test_mode") and snapshot.get("test_mode") and \
            baseline.get("test_mode") != snapshot.get("test_mode"):
        figures["notes"].append("the baseline ran in test mode '%s' and this run in '%s'"
                                % (safe_name(baseline["test_mode"]), safe_name(snapshot["test_mode"])))
    if "tests" in baseline and isinstance(baseline["tests"], dict):
        figures["notes"].append("the baseline holds a per-test record, which this version does "
                                "not use yet")
    return finish(out, snapshot, figures)


def finish(out, snapshot, figures):
    notes = [str(n) for n in figures.get("notes", [])] + [str(n) for n in snapshot.get("notes", [])]
    if notes:
        out.append("")
        out.append("Notes: " + "; ".join(re.sub(r"[^A-Za-z0-9_.,:()'%/ -]", "?", n)[:300]
                                         for n in notes[:8]) + ".")
    text = "\n".join(out) + "\n"
    if len(text) > MAX_COMMENT:
        text = text[:MAX_COMMENT - 40] + "\n\n(The summary was cut.)\n"
    return text


def unavailable(reason):
    return "%s\n### Coverage summary\n\nThe coverage summary is not available: %s.\n" % (
        MARKER, re.sub(r"[^A-Za-z0-9_.,:()'%/ -]", "?", str(reason))[:300])


def summarize(snapshot_path, baseline_path, baseline_missing):
    """(markdown, figures or None). Never raises."""
    try:
        snapshot = load_snapshot(snapshot_path)
    except ValueError as error:
        return unavailable("the run's coverage snapshot could not be used, %s" % error), None
    except Exception as error:
        return unavailable("the run's coverage snapshot could not be read (%s)"
                           % type(error).__name__), None
    baseline, problem = None, re.sub(r"[^A-Za-z0-9_.,:()'%/ -]", "?", str(baseline_missing or ""))[:300]
    if baseline_path:
        try:
            baseline = load_snapshot(baseline_path)
        except ValueError as error:
            problem = "the stored baseline could not be used, %s" % error
        except Exception as error:
            problem = "the stored baseline could not be read (%s)" % type(error).__name__
    try:
        figures = compute(snapshot, baseline)
        return render(snapshot, baseline, figures, problem), figures
    except Exception as error:
        log("summary failed: %r" % (error,))
        return unavailable("an internal error stopped it (%s)" % type(error).__name__), None


# ----------------------------------------------------------------------------- GitHub


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


def api(method, url, token, body=None, raw=False, opener=None):
    """One GitHub API call. Returns parsed JSON, or bytes when ``raw``. Raises on failure."""
    headers = {"Accept": "application/vnd.github+json", "User-Agent": "cobratoolbox-ci",
               "X-GitHub-Api-Version": "2022-11-28"}
    if token:
        headers["Authorization"] = "Bearer " + token
    data = None if body is None else json.dumps(body).encode("utf-8")
    request = urllib.request.Request(url, data=data, headers=headers, method=method)
    opener = opener or urllib.request.build_opener(_NoRedirect)
    try:
        with opener.open(request, timeout=HTTP_TIMEOUT) as response:
            payload = response.read(MAX_DOWNLOAD + 1)
    except urllib.error.HTTPError as error:
        location = error.headers.get("Location") if error.code in (301, 302, 303, 307, 308) else None
        if not location:
            raise
        # the download is served elsewhere: follow once, without the token
        plain = urllib.request.Request(location, headers={"User-Agent": "cobratoolbox-ci"})
        with urllib.request.urlopen(plain, timeout=HTTP_TIMEOUT) as response:
            payload = response.read(MAX_DOWNLOAD + 1)
    if len(payload) > MAX_DOWNLOAD:
        raise ValueError("the download is larger than the limit")
    return payload if raw else json.loads(payload.decode("utf-8"))


def extract_member(zip_bytes, member, out_path):
    """Write one named member of a ZIP to ``out_path``."""
    with zipfile.ZipFile(io.BytesIO(zip_bytes)) as archive:
        names = [n for n in archive.namelist() if n.rsplit("/", 1)[-1] == member]
        if not names:
            raise ValueError("the artifact does not hold %s" % member)
        info = archive.getinfo(names[0])
        if info.file_size > MAX_DOWNLOAD:
            raise ValueError("the artifact member is larger than the limit")
        with open(out_path, "wb") as handle:
            handle.write(archive.read(names[0]))


def fetch_artifact(repo, run_id, name, member, out_path, token, call=None):
    call = call or api
    listing = call("GET", "%s/repos/%s/actions/runs/%s/artifacts?per_page=100"
                   % (API, repo, int(run_id)), token)
    for artifact in listing.get("artifacts", []):
        if artifact.get("name") == name and not artifact.get("expired"):
            extract_member(call("GET", artifact["archive_download_url"], token, raw=True),
                           member, out_path)
            return
    raise ValueError("the run has no artifact named %s" % name)


def fetch_baseline(repo, branches, out_path, token, call=None, exclude_run=""):
    """Newest unexpired baseline of the first branch that has one. Returns that branch.

    Only baselines stored by runs of the repository itself count (not of a fork), and never
    the one stored by the run that is being summarized (``exclude_run``)."""
    call = call or api
    repo_info = call("GET", "%s/repos/%s" % (API, repo), token)
    for branch in branches:
        listing = call("GET", "%s/repos/%s/actions/artifacts?name=coverage-baseline-%s&per_page=30"
                       % (API, repo, branch), token)
        usable = [a for a in listing.get("artifacts", [])
                  if not a.get("expired")
                  and (a.get("workflow_run") or {}).get("head_repository_id") == repo_info.get("id")
                  and str((a.get("workflow_run") or {}).get("id")) != str(exclude_run)]
        usable.sort(key=lambda a: a.get("created_at", ""), reverse=True)
        for artifact in usable[:3]:
            try:
                extract_member(call("GET", artifact["archive_download_url"], token, raw=True),
                               SNAPSHOT_NAME, out_path)
                return branch
            except Exception as error:
                log("baseline artifact %s skipped: %r" % (artifact.get("id"), error))
    raise ValueError("no full run of %s has stored a baseline that can still be read"
                     % " or ".join(branches))


def post_comment(repo, pr_text, head_sha, body, token, call=None):
    """Create or update the coverage comment. Returns 'created', 'updated' or raises."""
    call = call or api
    pr_text = str(pr_text).strip()
    if not re.fullmatch(r"[0-9]{1,9}", pr_text):
        raise ValueError("the pull request number is not a number")
    number = int(pr_text)
    pull = call("GET", "%s/repos/%s/pulls/%d" % (API, repo, number), token)
    if head_sha and (pull.get("head") or {}).get("sha") != head_sha:
        raise ValueError("the pull request's head is not the commit of this run")
    if not body.startswith(MARKER):
        raise ValueError("the summary does not start with its marker")
    body = body[:MAX_COMMENT]
    for page in range(1, 11):
        comments = call("GET", "%s/repos/%s/issues/%d/comments?per_page=100&page=%d"
                        % (API, repo, number, page), token)
        for comment in comments:
            if str(comment.get("body", "")).startswith(MARKER):
                call("PATCH", "%s/repos/%s/issues/comments/%d" % (API, repo, int(comment["id"])),
                     token, body={"body": body})
                return "updated"
        if len(comments) < 100:
            break
    call("POST", "%s/repos/%s/issues/%d/comments" % (API, repo, number), token, body={"body": body})
    return "created"


# ----------------------------------------------------------------------------- commands


def cmd_snapshot(args):
    facts = {"branch": args.branch or "", "event": args.event or "", "mode": args.mode or "",
             "test_mode": args.test_mode or ""}
    snapshot = build_snapshot(args.root, args.coverage_json, args.coverage_xml, args.base_ref,
                              facts, args.junit)
    write_snapshot(snapshot, args.out)
    branch = baseline_branch(args.event, args.ref, args.branch, args.head_repo, args.repo,
                             args.mode, snapshot["coverage_source"])
    print("baseline_branch=%s" % branch)
    print("coverage_source=%s" % snapshot["coverage_source"])
    log("snapshot of %d files written to %s" % (len(snapshot["files"]), args.out))


def cmd_summarize(args):
    missing = args.baseline_missing
    if args.baseline_missing_file and os.path.isfile(args.baseline_missing_file):
        with open(args.baseline_missing_file, encoding="utf-8", errors="replace") as handle:
            missing = handle.read(300).strip() or missing
    text, figures = summarize(args.snapshot, args.baseline if args.baseline and
                              os.path.isfile(args.baseline) else None, missing)
    with open(args.out_md, "w", encoding="utf-8") as handle:
        handle.write(text)
    if args.out_json and figures is not None:
        with open(args.out_json, "w", encoding="utf-8") as handle:
            json.dump(figures, handle, indent=1, sort_keys=True)


def cmd_fetch_artifact(args):
    fetch_artifact(args.repo, args.run_id, args.name, args.member, args.out,
                   os.environ.get(args.token_env, ""))
    print("fetched=true")


def baseline_branches(snapshot_path, branch):
    """The target branch first, then the other one. The snapshot's word is checked."""
    if snapshot_path:
        try:
            branch = load_snapshot(snapshot_path).get("branch") or branch
        except Exception:
            pass
    first = branch if branch in ("develop", "master") else "develop"
    return [first, "master" if first == "develop" else "develop"]


def cmd_fetch_baseline(args):
    try:
        branch = fetch_baseline(args.repo, baseline_branches(args.snapshot, args.branch), args.out,
                                os.environ.get(args.token_env, ""), exclude_run=args.exclude_run)
    except BaseException as error:
        reason = str(error) if isinstance(error, ValueError) else \
            "the stored baseline could not be fetched (%s)" % type(error).__name__
        if args.reason_out:
            with open(args.reason_out, "w", encoding="utf-8") as handle:
                handle.write(reason)
        raise
    print("baseline_from=%s" % branch)


def cmd_comment(args):
    with open(args.pr_file, encoding="utf-8", errors="replace") as handle:
        pr_text = handle.read(64)
    with open(args.body, encoding="utf-8", errors="replace") as handle:
        body = handle.read(MAX_COMMENT + 1)
    print("comment=%s" % post_comment(args.repo, pr_text, args.head_sha, body,
                                      os.environ.get(args.token_env, "")))


def build_parser():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    sub = parser.add_subparsers(dest="command")

    p = sub.add_parser("snapshot")
    p.add_argument("--root", default=".")
    p.add_argument("--coverage-json", default="coverage.json")
    p.add_argument("--coverage-xml", default="coverage.xml")
    p.add_argument("--junit", default="testReport.junit.xml")
    p.add_argument("--base-ref", default="")
    p.add_argument("--branch", default="")
    p.add_argument("--event", default="")
    p.add_argument("--ref", default="")
    p.add_argument("--repo", default="")
    p.add_argument("--head-repo", default="")
    p.add_argument("--mode", default="")
    p.add_argument("--test-mode", default="")
    p.add_argument("--out", default=SNAPSHOT_NAME)
    p.set_defaults(run=cmd_snapshot)

    p = sub.add_parser("summarize")
    p.add_argument("--snapshot", default=SNAPSHOT_NAME)
    p.add_argument("--baseline", default="")
    p.add_argument("--baseline-missing", default="no full run has stored a baseline yet")
    p.add_argument("--baseline-missing-file", default="")
    p.add_argument("--out-md", default="coverage_summary.md")
    p.add_argument("--out-json", default="")
    p.set_defaults(run=cmd_summarize)

    p = sub.add_parser("fetch-artifact")
    p.add_argument("--repo", required=True)
    p.add_argument("--run-id", required=True)
    p.add_argument("--name", required=True)
    p.add_argument("--member", required=True)
    p.add_argument("--out", required=True)
    p.add_argument("--token-env", default="GITHUB_TOKEN")
    p.set_defaults(run=cmd_fetch_artifact)

    p = sub.add_parser("fetch-baseline")
    p.add_argument("--repo", required=True)
    p.add_argument("--branch", default="")
    p.add_argument("--snapshot", default="")
    p.add_argument("--exclude-run", default="")
    p.add_argument("--reason-out", default="")
    p.add_argument("--out", required=True)
    p.add_argument("--token-env", default="GITHUB_TOKEN")
    p.set_defaults(run=cmd_fetch_baseline)

    p = sub.add_parser("comment")
    p.add_argument("--repo", required=True)
    p.add_argument("--pr-file", required=True)
    p.add_argument("--head-sha", default="")
    p.add_argument("--body", required=True)
    p.add_argument("--token-env", default="GITHUB_TOKEN")
    p.set_defaults(run=cmd_comment)
    return parser


def main(argv=None):
    """Runs one command. Always returns 0: this script must never fail a CI run."""
    try:
        args = build_parser().parse_args(argv)
        if not getattr(args, "run", None):
            log("no command given")
            return 0
        args.run(args)
    except SystemExit:                              # argparse: wrong arguments
        log("the arguments could not be read")
    except BaseException as error:                  # noqa: B902 - by design, see module docstring
        log("%s did not finish: %r" % (" ".join((argv or sys.argv[1:])[:1]) or "command", error))
        print("failed=true")
    return 0


if __name__ == "__main__":
    sys.exit(main())
