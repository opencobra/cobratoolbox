#!/usr/bin/env python3
"""Summarise a full-suite run of feature 20261130-122828-duplicate-rxn-ids (plan Design 7).

usage: summarize_suite.py <out.tsv> <records.jsonl>... -- <session.log>...

Reads the end records written by runSuite.m and the session logs, which mark each test with
"SUITE-START <test>" / "SUITE-END <test>". Writes one line per test: test, status, seconds,
error location, and the duplicate-ID warnings that test printed (function: count). Prints the
counts per status and the tests with a duplicate warning.
"""
import json
import sys
from collections import Counter, defaultdict

MARKERS = {
    'findRxnIDs': 'findRxnIDs: these reaction IDs occur more than once',
    'changeRxnBounds': 'changeRxnBounds: these reactions occur more than once',
    'removeRxns': 'removeRxns: these reactions occur more than once',
    'addMultipleReactions-existing': 'already IDs of variables in the model',
    'addMultipleReactions-repeated': 'repeated in rxnIDs; only their first occurrence',
}


def main(argv):
    out = argv[0]
    split = argv.index('--')
    record_files, logs = argv[1:split], argv[split + 1:]
    records = {}
    for path in record_files:
        for line in open(path):
            if line.strip():
                rec = json.loads(line)
                if rec['event'] == 'end':
                    records[rec['test']] = rec
    warnings = defaultdict(Counter)
    for path in logs:
        current = None
        for line in open(path, errors='replace'):
            if line.startswith('SUITE-START '):
                current = line.split(' ', 1)[1].strip()
            elif line.startswith('SUITE-END '):
                current = None
            elif current:
                for name, marker in MARKERS.items():
                    if marker in line:
                        warnings[current][name] += 1
    with open(out, 'w') as f:
        f.write('test\tstatus\tseconds\twhere\tduplicate warnings\n')
        for test in sorted(records):
            rec = records[test]
            dup = ', '.join('%s: %d' % kv for kv in sorted(warnings[test].items()))
            f.write('%s\t%s\t%s\t%s\t%s\n' % (test, rec['status'], rec.get('seconds'),
                                                rec.get('where', ''), dup))
    print(dict(Counter(r['status'] for r in records.values())))
    for test in sorted(t for t in warnings if warnings[t]):
        status = records.get(test, {}).get('status', '?')
        print('DUP %s [%s] %s' % (test, status, dict(warnings[test])))


if __name__ == '__main__':
    main(sys.argv[1:])
