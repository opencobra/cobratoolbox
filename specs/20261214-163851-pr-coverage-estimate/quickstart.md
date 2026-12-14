# Quickstart: checking the coverage summary

```sh
# unit tests (no MATLAB, no network)
python3 -m unittest discover -s .github/scripts -p "test_coverage_summary.py"

# a snapshot of the working tree (coverage.json / coverage.xml as MOcov writes them)
python3 .github/scripts/coverage_summary.py snapshot --root . --coverage-json coverage.json \
    --coverage-xml coverage.xml --base-ref origin/develop --mode selective --out snapshot.json.gz

# the summary, with and without a baseline
python3 .github/scripts/coverage_summary.py summarize --snapshot snapshot.json.gz \
    --baseline baseline.json.gz --out-md summary.md --out-json summary.json
python3 .github/scripts/coverage_summary.py summarize --snapshot snapshot.json.gz \
    --baseline-missing "no full run has stored a baseline yet" --out-md summary.md
```

Every command ends with status 0; when it cannot do its work, the reason is in its output and in
the summary text.
