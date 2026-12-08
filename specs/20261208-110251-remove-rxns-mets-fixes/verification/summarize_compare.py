#!/usr/bin/env python3
"""Summarise the comparison run of feature 20261208-110251-remove-rxns-mets-fixes (T021).

usage: summarize_compare.py <run folder> <output folder>

Reads <run folder>/records-*.jsonl (one start and one end record per test) and
<run folder>/calls-*.jsonl (one record per call of removeRxns/removeMetabolites, written by the
comparison shim) and writes into <output folder>:
  suite-results.tsv   one row per test: status, seconds, failure site, shim still on the path,
                      number of calls, and calls per class
  calls.tsv           one row per call site and class: function, options, calls, tests
  compare-counts.md   the counts of tests and calls by class, for compare-summary.md

Call classes:
  same             every output equal
  list-unrequested only an empty list changed form ({''} or [] to an empty cell), in an output
                   the caller did not request: the caller's result cannot change
  list-requested   only an empty list changed form, in an output the caller requested
  model            the model differs (field names in the 'differs' column)
  base-error       the base code stopped and the fixed code did not
  new-error        the fixed code stopped
"""
import collections
import glob
import json
import os
import sys

OUTPUTS = {'removeRxns': ['modelOut', 'metRemovedList', 'ctrsRemovedList'],
           'removeMetabolites': ['model', 'rxnRemovedList']}


def classify(c):
    if c.get('newError'):
        return 'new-error'
    if c.get('baseError'):
        return 'base-error'
    if c['same']:
        return 'same'
    differs = c['differs'] if isinstance(c['differs'], list) else [c['differs']]
    if c['listOnly']:
        names = OUTPUTS[c['fn']]
        requested = max(c['nargout'], 1)
        if all(names.index(d) >= requested for d in differs):
            return 'list-unrequested'
        return 'list-requested'
    return 'model'


def main(run, out):
    tests = collections.OrderedDict()
    for f in sorted(glob.glob(os.path.join(run, 'records-*.jsonl'))):
        for line in open(f):
            if line.strip():
                r = json.loads(line)
                if r['event'] == 'end':
                    tests[r['test']] = r
    calls = []
    for f in sorted(glob.glob(os.path.join(run, 'calls-*.jsonl'))):
        for line in open(f):
            if line.strip():
                c = json.loads(line)
                c['class'] = classify(c)
                calls.append(c)
    classes = ['same', 'list-unrequested', 'list-requested', 'model', 'base-error', 'new-error']
    perTest = collections.defaultdict(collections.Counter)
    for c in calls:
        perTest[c['test']][c['class']] += 1
    with open(os.path.join(out, 'suite-results.tsv'), 'w') as fh:
        fh.write('test\tstatus\tseconds\twhere\tshimOnPath\tcalls\t' + '\t'.join(classes) + '\n')
        for t, r in tests.items():
            n = perTest[t]
            fh.write('\t'.join([t, r['status'], str(r.get('seconds')), r.get('where', ''),
                                str(r.get('shimOnPath', '')), str(sum(n.values()))]
                               + [str(n[k]) for k in classes]) + '\n')
    sites = collections.OrderedDict()
    for c in calls:
        differs = c['differs'] if isinstance(c['differs'], list) else [c['differs']]
        key = (c['caller'], c['fn'], c['class'])
        s = sites.setdefault(key, {'n': 0, 'tests': set(), 'methods': set(), 'differs': set(),
                                   'mapped': False, 'hasC': False, 'errors': set()})
        s['n'] += 1
        s['tests'].add(c['test'])
        s['methods'].add(c.get('ctrsMethod', ''))
        s['differs'].update(d for d in differs if d)
        s['mapped'] |= bool(c.get('mapped'))
        s['hasC'] |= bool(c.get('hasC'))
        if c.get('baseError') or c.get('newError'):
            s['errors'].add((c.get('baseError') or '') + ' | ' + (c.get('newError') or ''))
    with open(os.path.join(out, 'calls.tsv'), 'w') as fh:
        fh.write('caller\tfunction\tclass\tcalls\tctrsRemoveMethod\tmapped\tmodelHasC\tdiffers\terrors\ttests\n')
        for (caller, fn, cls), s in sorted(sites.items(), key=lambda kv: (classes.index(kv[0][2]), kv[0][0])):
            fh.write('\t'.join([caller, fn, cls, str(s['n']), ','.join(sorted(s['methods'])),
                                str(s['mapped']), str(s['hasC']), ','.join(sorted(s['differs'])),
                                ' ; '.join(sorted(s['errors'])), ','.join(sorted(s['tests']))]) + '\n')
    status = collections.Counter(r['status'] for r in tests.values())
    byClass = collections.Counter(c['class'] for c in calls)
    testsWithCalls = sum(1 for t in tests if perTest[t])
    offPath = [t for t, r in tests.items() if r.get('shimOnPath') is False]
    with open(os.path.join(out, 'compare-counts.md'), 'w') as fh:
        fh.write('| Tests | |\n|---|---|\n')
        for k, v in sorted(status.items()):
            fh.write('| %s | %d |\n' % (k, v))
        fh.write('| total | %d |\n| calling removeRxns or removeMetabolites | %d |\n\n' % (len(tests), testsWithCalls))
        fh.write('| Call class | Calls | Call sites |\n|---|---|---|\n')
        for k in classes:
            nsites = len({key[0] for key in sites if key[2] == k})
            fh.write('| %s | %d | %d |\n' % (k, byClass[k], nsites))
        fh.write('| total | %d | |\n\n' % len(calls))
        fh.write('Tests after which the shim was no longer first on the path: %s\n'
                 % (', '.join(offPath) if offPath else 'none'))


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
