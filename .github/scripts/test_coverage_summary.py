"""Unit tests for coverage_summary.py: reading coverage data, the snapshot, the line rules of
the estimate, the text, and every failure the script must survive without failing CI.

Run:  python3 -m unittest discover -s .github/scripts -p "test_coverage_summary.py"

No MATLAB and no network: GitHub is replaced by a stub.
"""
import contextlib
import datetime
import gzip
import io
import json
import os
import subprocess
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import coverage_summary as cs  # noqa: E402

cs.API = "http://127.0.0.1:9"   # the tests never reach GitHub: every call is a stub


def hashes(lines):
    return cs.line_hashes("\n".join(lines) + "\n")


def entry(lines, marks=None):
    return {"h": hashes(lines), "c": marks}


def snap(files, mode="selective", base=None, **extra):
    data = {"version": cs.VERSION, "commit": "a" * 40, "date": "2026-12-10T10:00:00+00:00",
            "branch": "develop", "event": "pull_request", "mode": mode, "test_mode": "fast",
            "tests": 3, "coverage_source": "json", "files": files, "base": base, "notes": []}
    data.update(extra)
    return cs.check_snapshot(json.loads(json.dumps(data)))


def changed_base(changed=None, deleted=None):
    return {"commit": "b" * 40, "changed": changed or {}, "deleted": deleted or {}}


def write(root, rel, text):
    path = Path(root) / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)
    return path


def run_git(root, *args):
    subprocess.run(["git", "-C", str(root), "-c", "user.name=t", "-c", "user.email=t@example.org",
                    "-c", "commit.gpgsign=false"] + list(args), check=True, capture_output=True)


def run_main(argv):
    """Run a command of the script; returns (status, stdout, stderr)."""
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        status = cs.main(argv)
    return status, out.getvalue(), err.getvalue()


class ReadingCoverage(unittest.TestCase):
    def test_json_as_mocov_writes_it(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = write(tmp, "coverage.json", json.dumps({
                "service_job_id": "none", "service_name": "none",
                "source_files": [{"name": "src/a.m", "source_digest": "x",
                                  "coverage": [None, 0, 3, None, 1]}]}))
            self.assertEqual(cs.read_coverage_json(str(path)), {"src/a.m": "-01-1"})

    def test_cobertura_xml_lists_only_executable_lines(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = write(tmp, "coverage.xml", (
                '<?xml version="1.0"?><coverage><packages><package><classes>'
                '<class name="a" filename="src/a.m" line-rate="0.5" branch-rate="0.0">'
                '<methods></methods><lines>'
                '<line number="2" hits="0" branch="false"/><line number="3" hits="4" branch="false"/>'
                '<line number="5" hits="1" branch="false"/></lines></class>'
                '</classes></package></packages></coverage>'))
            self.assertEqual(cs.read_coverage_xml(str(path)), {"src/a.m": "-01-1"})

    def test_damaged_json_falls_back_to_xml_then_to_none(self):
        with tempfile.TemporaryDirectory() as tmp:
            bad = write(tmp, "coverage.json", "{ not json")
            xml = write(tmp, "coverage.xml", '<coverage><class filename="src/a.m"><lines>'
                        '<line number="1" hits="1"/></lines></class></coverage>')
            notes = []
            marks, source = cs.read_coverage(str(bad), str(xml), notes)
            self.assertEqual((marks, source), ({"src/a.m": "1"}, "xml"))
            self.assertEqual(len(notes), 1)
            xml.write_text("<coverage")
            notes = []
            self.assertEqual(cs.read_coverage(str(bad), str(xml), notes), ({}, "none"))
            self.assertEqual(len(notes), 2)
            self.assertEqual(cs.read_coverage(str(Path(tmp) / "no.json"), "", []), ({}, "none"))

    def test_names_are_resolved_exactly_or_by_a_unique_suffix(self):
        tracked = ["src/x/a.m", "src/y/a.m", "src/x/b.m"]
        notes = []
        resolved = cs.resolve_names({"./src/x/a.m": "1", "/work/src/x/b.m": "0", "a.m": "1",
                                     "elsewhere/c.m": "1", "src\\y\\a.m": "0"}, tracked, notes)
        self.assertEqual(resolved, {"src/x/a.m": "1", "src/x/b.m": "0", "src/y/a.m": "0"})
        self.assertIn("2 coverage entries", notes[0])

    def test_marks_are_fitted_to_the_file(self):
        self.assertEqual(cs.fit_marks("01", 2), ("01", False))
        self.assertEqual(cs.fit_marks("011", 2), ("01", True))
        self.assertEqual(cs.fit_marks("0", 3), ("0--", True))
        self.assertEqual(cs.marks_from_counts([None, 0, 2.0, "x"]), "-01-")

    def test_line_hashes_ignore_trailing_white_space(self):
        self.assertEqual(cs.line_hashes("a = 1;  \r\nb\n"), cs.line_hashes("a = 1;\nb"))
        self.assertNotEqual(cs.line_hashes("a")[0], cs.line_hashes(" a")[0])


class Snapshot(unittest.TestCase):
    def make_repo(self, tmp):
        run_git(tmp, "init", "-q", "-b", "develop")
        write(tmp, "src/keep.m", "function keep\nx = 1;\nend\n")
        write(tmp, "src/edit.m", "function edit\nx = 1;\ny = 2;\nend\n")
        write(tmp, "src/old.m", "function old\na = 1;\nb = 2;\nc = 3;\nend\n")
        write(tmp, "src/gone.m", "function gone\nq = 1;\nend\n")
        write(tmp, "test/testKeep.m", "keep\n")
        write(tmp, "src/data.txt", "not measured\n")
        run_git(tmp, "add", "-A")
        run_git(tmp, "commit", "-q", "-m", "base")
        run_git(tmp, "checkout", "-q", "-b", "feature")
        write(tmp, "src/edit.m", "function edit\nx = 1;\ny = 3;\nz = 4;\nend\n")
        run_git(tmp, "mv", "src/old.m", "src/new.m")
        run_git(tmp, "rm", "-q", "src/gone.m")
        write(tmp, "src/added.m", "function added\nw = 1;\nend\n")
        run_git(tmp, "add", "-A")
        run_git(tmp, "commit", "-q", "-m", "change")

    def test_snapshot_of_a_pull_request(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.make_repo(tmp)
            write(tmp, "coverage.json", json.dumps({"source_files": [
                {"name": "src/edit.m", "coverage": [None, 1, 0, 1, None]},
                {"name": "src/keep.m", "coverage": [None, 1, None, None, None]}]}))
            write(tmp, "testReport.junit.xml", "<testsuites><testsuite><testcase name='a'/>"
                  "<testcase name='b'/></testsuite></testsuites>")
            out = os.path.join(tmp, "snap.json.gz")
            status, stdout, _ = run_main(["snapshot", "--root", tmp, "--coverage-json",
                                          os.path.join(tmp, "coverage.json"), "--coverage-xml", "",
                                          "--junit", os.path.join(tmp, "testReport.junit.xml"),
                                          "--base-ref", "develop", "--branch", "develop",
                                          "--event", "pull_request", "--mode", "selective",
                                          "--test-mode", "fast", "--out", out])
            self.assertEqual(status, 0)
            self.assertIn("baseline_branch=\n", stdout)
            data = cs.load_snapshot(out)
            self.assertEqual(sorted(data["files"]), ["src/added.m", "src/edit.m", "src/keep.m",
                                                     "src/new.m"])
            self.assertEqual(data["files"]["src/edit.m"]["c"], "-101-")
            self.assertEqual(data["files"]["src/keep.m"]["c"], "-1-")     # cut to the file
            self.assertIsNone(data["files"]["src/new.m"]["c"])
            self.assertEqual(data["tests"], 2)
            base = data["base"]
            self.assertEqual(base["changed"]["src/added.m"], {"from": None, "h": None})
            self.assertEqual(base["changed"]["src/new.m"]["from"], "src/old.m")
            self.assertEqual(len(base["changed"]["src/edit.m"]["h"]), 4)
            self.assertEqual(list(base["deleted"]), ["src/gone.m"])
            self.assertTrue(any("another number of lines" in n for n in data["notes"]))

    def test_snapshot_without_git_and_without_coverage(self):
        with tempfile.TemporaryDirectory() as tmp:
            write(tmp, "src/a.m", "x = 1;\n")
            env = dict(os.environ, GIT_DIR=os.path.join(tmp, "nowhere"))
            old = os.environ.copy()
            os.environ.update(env)
            try:
                data = cs.build_snapshot(tmp, "", "", "origin/develop", {"mode": "selective"})
            finally:
                os.environ.clear()
                os.environ.update(old)
            self.assertEqual(list(data["files"]), ["src/a.m"])
            self.assertEqual(data["coverage_source"], "none")
            self.assertIsNone(data["base"])
            self.assertTrue(data["date"])

    def test_which_runs_are_a_baseline(self):
        rule = cs.baseline_branch
        repo = "opencobra/cobratoolbox"
        self.assertEqual(rule("workflow_dispatch", "refs/heads/develop", "", "", repo, "full", "json"), "develop")
        self.assertEqual(rule("push", "refs/heads/master", "", "", repo, "full", "xml"), "master")
        self.assertEqual(rule("workflow_dispatch", "refs/heads/feature", "", "", repo, "full", "json"), "")
        self.assertEqual(rule("workflow_dispatch", "refs/heads/develop", "", "", repo, "selective", "json"), "")
        self.assertEqual(rule("workflow_dispatch", "refs/heads/develop", "", "", repo, "full", "none"), "")
        self.assertEqual(rule("pull_request", "refs/pull/1/merge", "master", repo, repo, "full", "json"), "master")
        self.assertEqual(rule("pull_request", "refs/pull/1/merge", "master", "fork/cobratoolbox", repo, "full", "json"), "")
        self.assertEqual(rule("pull_request", "refs/pull/1/merge", "develop", repo, repo, "full", "json"), "")


class LineRules(unittest.TestCase):
    """Each rule of the estimate, with figures worked by hand (spec US3, SC-003)."""

    def test_unchanged_lines_keep_the_baseline_or_take_the_run(self):
        lines = ["f", "a", "b", "c", "end"]
        baseline = snap({"src/a.m": entry(lines, "-100-")}, mode="full")
        run = snap({"src/a.m": entry(lines, "-010-")}, base=changed_base())
        f = cs.compute(run, baseline)
        self.assertEqual((f["before_covered"], f["before_total"]), (1, 3))
        self.assertEqual((f["after_covered"], f["after_total"]), (2, 3))     # a kept, b from the run
        self.assertEqual((f["newly_covered"], f["added"], f["removed"]), (1, 0, 0))
        self.assertEqual(f["gains"], {"src/a.m": 1})
        self.assertEqual(f["patch_total"], 0)

    def test_shifted_lines_keep_their_result(self):
        old = ["f", "a", "b", "end"]
        new = ["% comment", "", "f", "a", "b", "end"]
        baseline = snap({"src/a.m": entry(old, "-10-")}, mode="full")
        run = snap({"src/a.m": entry(new, "---00-")},
                   base=changed_base({"src/a.m": {"from": "src/a.m", "h": hashes(old)}}))
        f = cs.compute(run, baseline)
        self.assertEqual((f["after_covered"], f["after_total"]), (1, 2))
        self.assertEqual((f["before_covered"], f["before_total"]), (1, 2))
        self.assertEqual((f["added"], f["removed"], f["patch_total"]), (0, 0, 0))

    def test_added_and_modified_lines_count_only_from_the_run(self):
        old = ["f", "a", "b", "end"]
        new = ["f", "a", "B", "n1", "n2", "end"]        # b modified, two lines added
        baseline = snap({"src/a.m": entry(old, "-11-")}, mode="full")
        run = snap({"src/a.m": entry(new, "-0101-")},
                   base=changed_base({"src/a.m": {"from": "src/a.m", "h": hashes(old)}}))
        f = cs.compute(run, baseline)
        self.assertEqual((f["before_covered"], f["before_total"]), (2, 2))
        # after: a kept from the baseline (1), B run (1), n1 not run (0), n2 run (1)
        self.assertEqual((f["after_covered"], f["after_total"]), (3, 4))
        self.assertEqual((f["added"], f["added_covered"]), (3, 2))
        self.assertEqual((f["removed"], f["removed_covered"]), (1, 1))          # the old b
        self.assertEqual((f["patch_covered"], f["patch_total"]), (2, 3))
        self.assertEqual(f["untested"], {"src/a.m": 1})

    def test_removed_lines_and_deleted_files_leave_both_counts(self):
        old = ["f", "a", "b", "c", "end"]
        new = ["f", "a", "end"]
        gone = ["g", "p", "q", "end"]
        baseline = snap({"src/a.m": entry(old, "-110-"), "src/gone.m": entry(gone, "-10-")},
                        mode="full")
        run = snap({"src/a.m": entry(new, "-0-")},
                   base=changed_base({"src/a.m": {"from": "src/a.m", "h": hashes(old)}},
                                     {"src/gone.m": {"h": hashes(gone)}}))
        f = cs.compute(run, baseline)
        self.assertEqual((f["before_covered"], f["before_total"]), (3, 5))
        self.assertEqual((f["after_covered"], f["after_total"]), (1, 1))
        self.assertEqual((f["removed"], f["removed_covered"]), (4, 2))

    def test_renamed_file_keeps_its_results(self):
        lines = ["f", "a", "b", "end"]
        baseline = snap({"src/old.m": entry(lines, "-10-")}, mode="full")
        run = snap({"src/new.m": entry(lines, "-00-")},
                   base=changed_base({"src/new.m": {"from": "src/old.m", "h": hashes(lines)}}))
        f = cs.compute(run, baseline)
        self.assertEqual((f["before_covered"], f["before_total"]), (1, 2))
        self.assertEqual((f["after_covered"], f["after_total"]), (1, 2))
        self.assertEqual((f["added"], f["removed"]), (0, 0))

    def test_file_renamed_since_the_baseline_is_paired_by_content(self):
        lines = ["f", "a", "b", "c", "d", "end"]
        edited = ["f", "a", "b", "c", "D", "end"]
        baseline = snap({"src/x/old.m": entry(lines, "-1111-"), "src/x/other.m": entry(["z"], "1")},
                        mode="full")
        run = snap({"src/y/old.m": entry(edited, "-0000-"), "src/x/other.m": entry(["z"], "0")},
                   base=changed_base())
        f = cs.compute(run, baseline)
        # a, b, c keep the baseline; D was added by another merge and is not run
        self.assertEqual((f["after_covered"], f["after_total"]), (4, 5))
        self.assertEqual((f["before_covered"], f["before_total"]), (4, 5))
        self.assertTrue(any("renamed or moved" in n for n in f["notes"]))

    def test_new_file_counts_only_from_the_run(self):
        baseline = snap({"src/a.m": entry(["f", "a"], "-1")}, mode="full")
        run = snap({"src/a.m": entry(["f", "a"], "-0"), "src/n.m": entry(["g", "p", "q"], "-10")},
                   base=changed_base({"src/n.m": {"from": None, "h": None}}))
        f = cs.compute(run, baseline)
        self.assertEqual((f["before_covered"], f["before_total"]), (1, 1))
        self.assertEqual((f["after_covered"], f["after_total"]), (2, 3))
        self.assertEqual((f["added"], f["added_covered"]), (2, 1))
        self.assertEqual((f["patch_covered"], f["patch_total"]), (1, 2))

    def test_stale_baseline_lines_of_other_merges_count_in_before_and_after(self):
        old = ["f", "a", "end"]
        now = ["f", "a", "m1", "m2", "end"]             # m1, m2 merged since the baseline
        baseline = snap({"src/a.m": entry(old, "-1-")}, mode="full")
        run = snap({"src/a.m": entry(now, "-000-")}, base=changed_base())
        f = cs.compute(run, baseline)
        self.assertEqual((f["before_covered"], f["before_total"]), (1, 3))
        self.assertEqual((f["after_covered"], f["after_total"]), (1, 3))
        self.assertEqual((f["added"], f["newly_covered"]), (0, 0))

    def test_a_pull_request_that_only_adds_tests_is_not_below_before(self):
        lines = ["f", "a", "b", "c", "end"]
        baseline = snap({"src/a.m": entry(lines, "-100-"), "src/b.m": entry(lines, "-111-")},
                        mode="full")
        run = snap({"src/a.m": entry(lines, "-011-"), "src/b.m": entry(lines, "-000-")},
                   base=changed_base())
        f = cs.compute(run, baseline)
        self.assertGreaterEqual(f["after_covered"], f["before_covered"])
        self.assertEqual((f["before_covered"], f["after_covered"], f["after_total"]), (4, 6, 6))

    def test_measured_run_uses_its_own_marks(self):
        lines = ["f", "a", "b", "end"]
        baseline = snap({"src/a.m": entry(lines, "-11-")}, mode="full")
        run = snap({"src/a.m": entry(lines, "-10-")}, mode="full", base=changed_base())
        f = cs.compute(run, baseline)
        self.assertTrue(f["measured"])
        self.assertEqual((f["before_covered"], f["before_total"]), (2, 2))
        self.assertEqual((f["after_covered"], f["after_total"]), (1, 2))      # no credit kept
        self.assertEqual((f["run_covered"], f["run_total"]), (1, 2))
        self.assertEqual(f["gains"], {"src/a.m": -1})

    def test_file_without_coverage_in_this_run_keeps_the_baseline(self):
        lines = ["f", "a", "b", "end"]
        baseline = snap({"src/a.m": entry(lines, "-10-")}, mode="full")
        run = snap({"src/a.m": entry(lines + ["x"], None)}, base=changed_base())
        f = cs.compute(run, baseline)
        self.assertEqual((f["after_covered"], f["after_total"]), (1, 2))
        self.assertTrue(any("could not" in n for n in f["notes"]))

    def test_tool_disagreement_follows_the_run(self):
        lines = ["f", "a", "end"]
        baseline = snap({"src/a.m": entry(lines, "-11")}, mode="full")     # 'end' executable then
        run = snap({"src/a.m": entry(lines, "-0-")}, base=changed_base())
        f = cs.compute(run, baseline)
        self.assertEqual((f["after_covered"], f["after_total"]), (1, 1))

    def test_same_inputs_give_the_same_figures(self):
        old = ["f"] + ["l%d" % i for i in range(200)] + ["end"]
        new = old[:50] + ["n1", "n2"] + old[60:]
        baseline = snap({"src/a.m": entry(old, "-" + "10" * 100 + "-")}, mode="full")
        base = changed_base({"src/a.m": {"from": "src/a.m", "h": hashes(old)}})
        first = cs.compute(snap({"src/a.m": entry(new, "-" + "0" * 192 + "-")}, base=base), baseline)
        second = cs.compute(snap({"src/a.m": entry(new, "-" + "0" * 192 + "-")}, base=base), baseline)
        self.assertEqual(first, second)
        self.assertEqual(first["removed"], 10)
        self.assertEqual(first["added"], 2)

    def test_totals_equal_the_sums_of_the_coverage_data(self):
        run = snap({"src/a.m": entry(["a", "b", "c"], "10-"), "src/b.m": entry(["a", "b"], "11"),
                    "src/c.m": entry(["a"], None)}, mode="full")
        self.assertEqual(cs.own_totals(run), (3, 4))

    def test_match_lines(self):
        self.assertEqual(cs.match_lines(["a", "b"], ["a", "b"]), [0, 1])
        self.assertEqual(cs.match_lines(["a", "b", "c"], ["a", "x", "c"]), [0, -1, 2])
        self.assertEqual(cs.match_lines([], ["a"]), [-1])
        self.assertEqual(cs.match_lines(["a"], []), [])


class Text(unittest.TestCase):
    def figures_and_text(self, run, baseline, problem=None, now=None):
        figures = cs.compute(run, baseline)
        return figures, cs.render(run, baseline, figures, problem, now)

    def pull_request(self, mode="selective"):
        old = ["f", "a", "b", "end"]
        new = ["f", "a", "B", "n", "end"]
        baseline = snap({"src/a.m": entry(old, "-10-")}, mode="full", commit="c" * 40,
                        date="2026-12-01T00:00:00+00:00")
        run = snap({"src/a.m": entry(new, "-110-")}, mode=mode,
                   base=changed_base({"src/a.m": {"from": "src/a.m", "h": hashes(old)}}))
        return run, baseline

    def test_estimated_comment(self):
        run, baseline = self.pull_request()
        _, text = self.figures_and_text(run, baseline, now=datetime.date(2026, 12, 14))
        self.assertTrue(text.startswith(cs.MARKER))
        self.assertIn("Commit `aaaaaaa`, selected tests, 3 test files.", text)
        self.assertIn("**Changed lines tested: 50.0%** (1 of 2 executable lines", text)
        self.assertIn("- `src/a.m`: 1 line\n", text)
        self.assertIn("**Project coverage (estimated): 50.00% → 66.67% (+16.67 points)**", text)
        self.assertIn("- existing lines newly covered by this run: 0", text)
        self.assertIn("- executable lines added: 2, of which tested: 1", text)
        self.assertIn("- executable lines removed: 1, of which were covered: 0", text)
        self.assertIn("commit `ccccccc` (2026-12-01), which measured 50.00%", text)
        self.assertIn("add the `ci-full` label", text)
        self.assertIn("pull request to `master`", text)
        self.assertNotIn("days old", text)
        self.assertLessEqual(len(text.splitlines()), 25)

    def test_measured_comment_has_no_estimate_sentence(self):
        run, baseline = self.pull_request(mode="full")
        _, text = self.figures_and_text(run, baseline)
        self.assertIn("the whole suite", text)
        self.assertIn("**Project coverage (measured): 50.00% → 66.67%", text)
        self.assertNotIn("estimate", text)

    def test_no_baseline(self):
        run, _ = self.pull_request()
        _, text = self.figures_and_text(run, None, "no full run has stored a baseline yet")
        self.assertIn("**Changed lines tested: 50.0%**", text)
        self.assertIn("**Project coverage (estimated)**: not available, because no full run", text)
        run, _ = self.pull_request(mode="full")
        _, text = self.figures_and_text(run, None, "the stored baseline could not be used, x")
        self.assertIn("**Project coverage (measured): 66.67%** (2 of 3 executable lines)", text)
        self.assertIn("Nothing to compare it with, because the stored baseline", text)

    def test_no_executable_change_and_no_base(self):
        lines = ["f", "a"]
        baseline = snap({"src/a.m": entry(lines, "-1")}, mode="full")
        _, text = self.figures_and_text(snap({"src/a.m": entry(lines, "-0")}, base=changed_base()),
                                        baseline)
        self.assertIn("changes no executable line", text)
        _, text = self.figures_and_text(snap({"src/a.m": entry(lines, "-0")}, base=None), baseline)
        self.assertIn("**Changed lines**: not available", text)

    def test_no_coverage_measured(self):
        run = snap({"src/a.m": entry(["a"], None)}, coverage_source="none",
                   notes=["the run produced no coverage data"])
        _, text = self.figures_and_text(run, None)
        self.assertIn("No coverage was measured in this run", text)

    def test_long_lists_are_cut_and_names_are_data(self):
        files, changed = {}, {}
        for i in range(15):
            files["src/f%02d.m" % i] = entry(["a", "b"], "00")
            changed["src/f%02d.m" % i] = {"from": None, "h": None}
        files["src/we`ird<script>|x.m"] = entry(["a"] * 5, "00000")
        changed["src/we`ird<script>|x.m"] = {"from": None, "h": None}
        run = snap(files, base=changed_base(changed))
        baseline = snap({}, mode="full")
        _, text = self.figures_and_text(run, baseline)
        self.assertIn("- and 11 more files", text)
        self.assertIn("`src/we?ird?script??x.m`: 5 lines", text)
        self.assertNotIn("<script>", text)
        self.assertEqual(cs.safe_name("a" * 300)[:3], "...")
        self.assertEqual(len(cs.safe_name("a" * 300)), cs.MAX_NAME)
        self.assertEqual(cs.safe_sha("zz; rm -rf"), "unknown")
        self.assertEqual(cs.safe_date("<b>"), "unknown date")

    def test_notes_on_age_test_mode_and_per_test_record(self):
        run, baseline = self.pull_request()
        baseline["test_mode"] = "full"
        baseline["tests"] = {"testA": ["src/a.m"]}
        _, text = self.figures_and_text(run, baseline, now=datetime.date(2027, 3, 1))
        self.assertIn("the baseline is 90 days old", text)
        self.assertIn("test mode 'full' and this run in 'fast'", text)
        self.assertIn("per-test record, which this version does not use yet", text)

    def test_very_long_text_is_cut(self):
        text = cs.finish(["x" * (cs.MAX_COMMENT + 10)], {"notes": []}, {"notes": []})
        self.assertLessEqual(len(text), cs.MAX_COMMENT)
        self.assertIn("The summary was cut", text)


class FakeGitHub:
    """Stands in for coverage_summary.api: answers from a table, records the calls."""

    def __init__(self, answers):
        self.answers, self.calls = answers, []

    def __call__(self, method, url, token, body=None, raw=False):
        self.calls.append((method, url, body))
        for (verb, fragment), answer in self.answers.items():
            if verb == method and fragment in url:
                if isinstance(answer, Exception):
                    raise answer
                return answer
        raise ValueError("unexpected call %s %s" % (method, url))


def zip_of(name, data):
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w") as archive:
        archive.writestr(name, data)
    return buffer.getvalue()


def gz_snapshot(snapshot):
    return gzip.compress(json.dumps(snapshot).encode())


class GitHubAndFailures(unittest.TestCase):
    """Every failure ends with status 0 and a reason (spec US4, SC-006)."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.dir = self.tmp.name
        lines = ["f", "a", "b", "end"]
        self.baseline = snap({"src/a.m": entry(lines, "-10-")}, mode="full")
        self.run = snap({"src/a.m": entry(lines, "-01-")}, base=changed_base())
        self.run_path = os.path.join(self.dir, "run.json.gz")
        self.base_path = os.path.join(self.dir, "base.json.gz")
        cs.write_snapshot(self.run, self.run_path)
        cs.write_snapshot(self.baseline, self.base_path)
        self.md = os.path.join(self.dir, "summary.md")

    def summarize(self, *extra):
        status, _, _ = run_main(["summarize", "--snapshot", self.run_path, "--out-md", self.md]
                                + list(extra))
        self.assertEqual(status, 0)
        return Path(self.md).read_text()

    def test_01_normal_run_writes_markdown_and_json(self):
        out_json = os.path.join(self.dir, "summary.json")
        text = self.summarize("--baseline", self.base_path, "--out-json", out_json)
        self.assertIn("Project coverage (estimated): 50.00% → 100.00%", text)
        self.assertEqual(json.loads(Path(out_json).read_text())["after_covered"], 2)

    def test_02_no_baseline_file(self):
        text = self.summarize("--baseline", os.path.join(self.dir, "absent.gz"))
        self.assertIn("not available, because no full run has stored a baseline yet", text)

    def test_03_damaged_baseline(self):
        Path(self.base_path).write_bytes(b"\x1f\x8bnot gzip at all")
        text = self.summarize("--baseline", self.base_path)
        self.assertIn("the stored baseline could not be used", text)
        self.assertIn("Changed lines", text)

    def test_04_baseline_of_another_format_version(self):
        other = dict(self.baseline, version=99)
        Path(self.base_path).write_bytes(gz_snapshot(other))
        text = self.summarize("--baseline", self.base_path)
        self.assertIn("format version 99", text)

    def test_05_baseline_with_malformed_content(self):
        for bad in ({"version": cs.VERSION, "files": {"src/a.m": {"h": "x", "c": "1"}}},
                    {"version": cs.VERSION, "files": {"src/a.m": {"h": ["x"], "c": "9"}}},
                    {"version": cs.VERSION, "files": []}, ["list"]):
            Path(self.base_path).write_bytes(gz_snapshot(bad))
            self.assertIn("the stored baseline could not be used",
                          self.summarize("--baseline", self.base_path))

    def test_06_missing_or_damaged_run_snapshot(self):
        os.remove(self.run_path)
        self.assertIn("The coverage summary is not available: the run's coverage snapshot",
                      self.summarize())
        Path(self.run_path).write_text("{")
        self.assertIn("The coverage summary is not available", self.summarize())

    def test_07_internal_error_in_the_summary(self):
        original = cs.compute
        cs.compute = lambda *a: 1 / 0
        try:
            text = self.summarize("--baseline", self.base_path)
        finally:
            cs.compute = original
        self.assertTrue(text.startswith(cs.MARKER))
        self.assertIn("an internal error stopped it (ZeroDivisionError)", text)

    def test_08_wrong_arguments_and_unknown_command(self):
        for argv in (["summarize", "--no-such-option"], ["nonsense"], []):
            status, _, err = run_main(argv)
            self.assertEqual(status, 0)
            self.assertTrue(err)

    def test_09_unwritable_output(self):
        status, out, err = run_main(["summarize", "--snapshot", self.run_path, "--out-md",
                                     os.path.join(self.dir, "no", "such", "dir", "s.md")])
        self.assertEqual(status, 0)
        self.assertIn("failed=true", out)
        self.assertIn("did not finish", err)

    def test_10_network_error_and_missing_baseline_when_fetching(self):
        gh = FakeGitHub({("GET", "/repos/o/r"): OSError("network down")})
        with self.assertRaises(OSError):
            cs.fetch_baseline("o/r", ["develop"], self.base_path, "t", call=gh)
        original = cs.api
        cs.api = gh
        try:
            status, out, err = run_main(["fetch-baseline", "--repo", "o/r", "--branch", "develop",
                                         "--out", self.base_path])
        finally:
            cs.api = original
        self.assertEqual((status, "failed=true" in out), (0, True))
        gh = FakeGitHub({("GET", "actions/artifacts"): {"artifacts": []},
                         ("GET", "/repos/o/r"): {"id": 7}})
        with self.assertRaisesRegex(ValueError, "no full run of develop or master"):
            cs.fetch_baseline("o/r", ["develop", "master"], self.base_path, "t", call=gh)

    def test_11_baseline_is_taken_from_the_newest_run_that_is_not_a_fork(self):
        good = zip_of(cs.SNAPSHOT_NAME, gz_snapshot(self.baseline))
        artifacts = [
            {"id": 1, "expired": False, "created_at": "2026-12-12", "archive_download_url": "dl/fork",
             "workflow_run": {"head_repository_id": 99}},
            {"id": 2, "expired": True, "created_at": "2026-12-11", "archive_download_url": "dl/expired",
             "workflow_run": {"head_repository_id": 7}},
            {"id": 3, "expired": False, "created_at": "2026-12-09", "archive_download_url": "dl/broken",
             "workflow_run": {"head_repository_id": 7}},
            {"id": 4, "expired": False, "created_at": "2026-12-08", "archive_download_url": "dl/good",
             "workflow_run": {"head_repository_id": 7}}]
        gh = FakeGitHub({("GET", "dl/good"): good, ("GET", "dl/broken"): b"not a zip",
                         ("GET", "name=coverage-baseline-develop"): {"artifacts": []},
                         ("GET", "name=coverage-baseline-master"): {"artifacts": artifacts},
                         ("GET", "/repos/o/r"): {"id": 7}})
        out = os.path.join(self.dir, "fetched.gz")
        self.assertEqual(cs.fetch_baseline("o/r", ["develop", "master"], out, "t", call=gh), "master")
        self.assertEqual(cs.load_snapshot(out)["files"], self.baseline["files"])
        self.assertFalse(any("dl/fork" in c[1] or "dl/expired" in c[1] for c in gh.calls))

    def test_11b_own_run_is_never_its_own_baseline_and_reason_is_passed_on(self):
        good = zip_of(cs.SNAPSHOT_NAME, gz_snapshot(self.baseline))
        artifacts = [{"id": 1, "expired": False, "created_at": "2026-12-12",
                      "archive_download_url": "dl/own",
                      "workflow_run": {"head_repository_id": 7, "id": 555}}]
        gh = FakeGitHub({("GET", "dl/own"): good, ("GET", "actions/artifacts"): {"artifacts": artifacts},
                         ("GET", "/repos/o/r"): {"id": 7}})
        self.assertEqual(cs.fetch_baseline("o/r", ["develop"], self.base_path, "t", call=gh), "develop")
        with self.assertRaises(ValueError):
            cs.fetch_baseline("o/r", ["develop"], self.base_path, "t", call=gh, exclude_run="555")
        self.assertEqual(cs.baseline_branches(self.run_path, ""), ["develop", "master"])
        self.assertEqual(cs.baseline_branches("", "master"), ["master", "develop"])
        self.assertEqual(cs.baseline_branches("", "feature; x"), ["develop", "master"])
        reason = os.path.join(self.dir, "reason.txt")
        original = cs.api
        cs.api = gh
        try:
            status, out, _ = run_main(["fetch-baseline", "--repo", "o/r", "--snapshot", self.run_path,
                                       "--exclude-run", "555", "--reason-out", reason,
                                       "--out", os.path.join(self.dir, "b.gz")])
        finally:
            cs.api = original
        self.assertEqual((status, "failed=true" in out), (0, True))
        self.assertIn("no full run of develop or master", Path(reason).read_text())
        text = self.summarize("--baseline", os.path.join(self.dir, "b.gz"),
                              "--baseline-missing-file", reason)
        self.assertIn("not available, because no full run of develop or master has stored", text)

    def test_11c_api_follows_a_redirect_without_the_token(self):
        import http.server
        import threading
        seen = []

        class Handler(http.server.BaseHTTPRequestHandler):
            def do_GET(self):
                seen.append((self.path, self.headers.get("Authorization")))
                if self.path == "/api":
                    self.send_response(302)
                    self.send_header("Location", "http://127.0.0.1:%d/blob" % self.server.server_port)
                    self.end_headers()
                elif self.path == "/json":
                    self.send_response(200)
                    self.end_headers()
                    self.wfile.write(b'{"ok": true}')
                elif self.path == "/gone":
                    self.send_response(404)
                    self.end_headers()
                else:
                    self.send_response(200)
                    self.end_headers()
                    self.wfile.write(b"payload")

            def do_POST(self):
                length = int(self.headers.get("Content-Length", "0"))
                seen.append((self.path, json.loads(self.rfile.read(length))))
                self.send_response(201)
                self.end_headers()
                self.wfile.write(b"{}")

            def log_message(self, *args):
                pass

        server = http.server.HTTPServer(("127.0.0.1", 0), Handler)
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            root = "http://127.0.0.1:%d" % server.server_port
            self.assertEqual(cs.api("GET", root + "/api", "secret", raw=True), b"payload")
            self.assertEqual(seen, [("/api", "Bearer secret"), ("/blob", None)])
            self.assertEqual(cs.api("GET", root + "/json", ""), {"ok": True})
            self.assertEqual(cs.api("POST", root + "/post", "t", body={"body": "x"}), {})
            self.assertEqual(seen[-1], ("/post", {"body": "x"}))
            with self.assertRaises(Exception):
                cs.api("GET", root + "/gone", "t")
        finally:
            server.shutdown()
            server.server_close()

    def test_12_oversized_or_wrong_artifact(self):
        with self.assertRaisesRegex(ValueError, "does not hold"):
            cs.extract_member(zip_of("other.txt", b"x"), cs.SNAPSHOT_NAME, self.base_path)
        limit = cs.MAX_DOWNLOAD
        cs.MAX_DOWNLOAD = 10
        try:
            with self.assertRaisesRegex(ValueError, "larger than the limit"):
                cs.extract_member(zip_of(cs.SNAPSHOT_NAME, b"x" * 100), cs.SNAPSHOT_NAME, self.base_path)
            with self.assertRaisesRegex(ValueError, "larger than the limit"):
                cs.load_snapshot(self.run_path)
        finally:
            cs.MAX_DOWNLOAD = limit
        gh = FakeGitHub({("GET", "/artifacts"): {"artifacts": [{"name": "x", "expired": False}]}})
        with self.assertRaisesRegex(ValueError, "no artifact named coverage_snapshot"):
            cs.fetch_artifact("o/r", "5", "coverage_snapshot", cs.SNAPSHOT_NAME, self.base_path, "t", call=gh)
        with self.assertRaises(ValueError):
            cs.fetch_artifact("o/r", "5; rm", "a", "b", self.base_path, "t", call=gh)

    def test_13_comment_is_created_then_updated_in_place(self):
        body = cs.MARKER + "\ntext\n"
        gh = FakeGitHub({("GET", "/pulls/12"): {"head": {"sha": "abc"}},
                         ("GET", "/issues/12/comments"): [{"id": 5, "body": "another comment"}],
                         ("POST", "/issues/12/comments"): {}})
        self.assertEqual(cs.post_comment("o/r", "12\n", "abc", body, "t", call=gh), "created")
        gh = FakeGitHub({("GET", "/pulls/12"): {"head": {"sha": "abc"}},
                         ("GET", "/issues/12/comments"): [{"id": 5, "body": "x"},
                                                          {"id": 6, "body": cs.MARKER + "\nold"}],
                         ("PATCH", "/issues/comments/6"): {}})
        self.assertEqual(cs.post_comment("o/r", "12", "abc", body, "t", call=gh), "updated")
        self.assertEqual(gh.calls[-1][2], {"body": body})

    def test_14_comment_refuses_bad_input(self):
        body = cs.MARKER + "\ntext\n"
        gh = FakeGitHub({("GET", "/pulls/12"): {"head": {"sha": "other"}}})
        for pr_text in ("12; echo", "", "-3", "1" * 12):
            with self.assertRaisesRegex(ValueError, "not a number"):
                cs.post_comment("o/r", pr_text, "abc", body, "t", call=gh)
        with self.assertRaisesRegex(ValueError, "not the commit of this run"):
            cs.post_comment("o/r", "12", "abc", body, "t", call=gh)
        gh = FakeGitHub({("GET", "/pulls/12"): {"head": {"sha": "abc"}}})
        with self.assertRaisesRegex(ValueError, "marker"):
            cs.post_comment("o/r", "12", "abc", "no marker", "t", call=gh)
        self.assertEqual(gh.calls, [("GET", cs.API + "/repos/o/r/pulls/12", None)])
        pr_file = write(self.dir, "pr_number.txt", "12; echo\n")
        original = cs.api
        cs.api = gh
        try:
            status, out, _ = run_main(["comment", "--repo", "o/r", "--pr-file", str(pr_file),
                                       "--body", self.md if os.path.isfile(self.md) else str(pr_file)])
        finally:
            cs.api = original
        self.assertEqual((status, "failed=true" in out), (0, True))

    def test_15_snapshot_command_survives_a_missing_tree(self):
        status, out, _ = run_main(["snapshot", "--root", os.path.join(self.dir, "nowhere"),
                                   "--out", os.path.join(self.dir, "s.json.gz")])
        self.assertEqual(status, 0)
        self.assertIn("baseline_branch=\n", out)
        self.assertEqual(cs.load_snapshot(os.path.join(self.dir, "s.json.gz"))["files"], {})


if __name__ == "__main__":
    unittest.main()
