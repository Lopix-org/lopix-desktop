#!/usr/bin/env python3
"""Run every feature suite and say by name what was left out and why.

A suite is one makefile. Its public *-test targets run without being listed.
feature-suites.tsv lists all others: more targets to run, known failures with
their board task, and targets that are left out with a reason. A makefile
that is neither found nor listed stops the run.
"""
import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
from collections import namedtuple
from pathlib import Path

RULE_RE = re.compile(r'^([a-z0-9][a-z0-9 -]*):(?![=:])', re.M)
INCLUDE_RE = re.compile(r'^include\s', re.M)
NESTED_RE = re.compile(r'\$\(MAKE\)')
LEGACY_RE = re.compile(r'^\s*SETTINGS_HOST\s*:?=\s*legacy', re.M)
TASK_RE = re.compile(r'^[A-Z]+-[0-9]+\b')
TABLE = 'feature-suites.tsv'
# Programs a suite takes from the caller. The value is the default, if any.
TOOLS = {
    'SERVER': '../lopix-server/build/lopix-server',
    'COMPOSITE': '../lopix-composite/build/lopix-composite',
    'ORCA_ROOT': None, 'DUMMY_DRIVERS': None, 'XCOMPMGR': None, 'XINIT': None,
    'XEPHYR': None, 'XLIBRE': None, 'FEATHERPAD_ROOT': None,
}
# Other folders the makefiles find beside this one.
BESIDE = {'LOPIX_LIBS_REPO': '../lopix-libs', 'COMPOSITE_REPO': '../lopix-composite',
          'LOPIX_CONCEPT': 'build/references'}
COMMON = ['all', 'build/lopix-shell']
Suite = namedtuple('Suite', 'mk targets known legacy files nested')
Result = namedtuple('Result', 'suite rc seconds log again')


def name_of(suite):
    return suite.mk.removesuffix('.mk')


def load(root):
    """Return (suites, left out, errors)."""
    rows = {}
    left, errors = [], []
    path = root / TABLE
    for number, line in enumerate(path.read_text().splitlines(), 1):
        if not line or line.startswith('#'):
            continue
        parts = line.split('\t')
        if len(parts) == 3:
            parts.append('')
        if len(parts) != 4 or parts[1] not in ('run', 'known', 'skip'):
            errors.append(f'{TABLE}:{number}: expected file, run|known|skip, targets, note')
            continue
        mk, action, targets, note = parts
        if not (root / mk).is_file():
            errors.append(f'{TABLE}:{number}: {mk} does not exist')
        elif action == 'known' and not TASK_RE.match(note):
            errors.append(f'{TABLE}:{number}: a known failure needs a board task')
        elif action == 'skip' and len(note) < 10:
            errors.append(f'{TABLE}:{number}: a suite is left out without a reason')
        else:
            rows.setdefault(mk, []).append((action, targets.split(), note))
    suites = []
    for file in sorted(root.glob('*.mk')):
        text = file.read_text()
        legacy = bool(LEGACY_RE.search(text))
        nested = bool(NESTED_RE.search(text))
        files = ['-f', file.name]
        if not INCLUDE_RE.search(text):
            files = ['-f', 'Makefile', *files]
        run = sorted({t for rule in RULE_RE.findall(text) for t in rule.split() if t.endswith('-test')})
        listed = rows.get(file.name, [])
        if not run and not listed:
            errors.append(f'{file.name}: no *-test target and not in {TABLE}')
        for action, targets, note in listed:
            run = [t for t in run if t not in targets]
            if action == 'skip':
                left.append((file.name, targets, note))
            elif action == 'known':
                suites.append(Suite(file.name, targets, note, legacy, files, nested))
            else:
                run += targets
        if run:
            suites.append(Suite(file.name, run, None, legacy, files, nested))
    return suites, left, errors


def missing_tools(root, env):
    missing = {}
    for name, default in TOOLS.items():
        value = env.get(name) or default
        if value:
            path = Path(value)
            path = path if path.is_absolute() else root / path
            if path.exists():
                continue
        missing[name] = value
    return missing


def unavailable(root, suite, env, missing):
    if 'graphics-paths-test' in suite.targets and not Path('/dev/dri/renderD128').exists():
        return 'needs /dev/dri/renderD128 (a hardware render node)'
    if not missing:
        return None
    # Ask Make for the commands with a marker in place of each missing program.
    marks = [f'{name}=/missing-{name}' for name in missing]
    plan = subprocess.run(['make', '-n', '-k', *suite.files, *suite.targets, *marks], cwd=root, env=env,
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors='replace').stdout
    used = [name for name in missing if f'/missing-{name}' in plan]
    return 'needs ' + ' and '.join(used) if used else None


class Sweep:
    def __init__(self, args, env):
        self.args, self.env = args, env
        self.lock = threading.Lock()
        self.results = []

    def make(self, tree, goal, log, mode='w'):
        cmd = ['make', f'-j{self.args.jobs}', *goal, f'FLAGS={self.args.flags}']
        with log.open(mode) as out:
            out.write(' '.join(cmd) + '\n')
            out.flush()
            return subprocess.call(cmd, cwd=tree, env=self.env, stdin=subprocess.DEVNULL,
                                   stdout=out, stderr=subprocess.STDOUT)

    def run(self, tree, suite, again=False):
        name = name_of(suite) + ('.again' if again else '')
        if suite.known:
            name += '.known'
        log = Path(self.args.log_dir) / f'{name}.log'
        start = os.times().elapsed
        # Two targets that call Make again could both write the same program at once.
        goals = [[t] for t in suite.targets] if suite.nested else [suite.targets]
        rc = 0
        log.unlink(missing_ok=True)
        for goal in goals:
            rc = self.make(tree, ['-k', *suite.files, *goal], log, 'a') or rc
        result = Result(suite, rc, os.times().elapsed - start, log, again)
        word = 'PASS' if rc == 0 else 'KNOWN' if suite.known else 'FAIL'
        with self.lock:
            print(f'{word} {name} {result.seconds:.0f}s', flush=True)
        return result

    def lane(self, tree, queues):
        for queue in queues:
            while True:
                with self.lock:
                    if not queue:
                        break
                    suite = queue.pop(0)
                result = self.run(tree, suite)
                with self.lock:
                    self.results.append(result)


def absolute_paths(root, env):
    """A copy of the tree lies elsewhere, so paths beside the root must not be relative."""
    for name, default in {**TOOLS, **BESIDE}.items():
        value = env.get(name) or default
        if value and not Path(value).is_absolute():
            path = (root / value).resolve()
            if path.exists():
                env[name] = str(path)


def copy_tree(root, lane):
    """Copy the sources and the programs from COMMON, not what suites have built or written."""
    lane.mkdir()
    (lane / 'build').mkdir()
    build = root / 'build'
    parts = [p for p in root.iterdir() if p.name not in ('build', '.git')]
    kept = [p for p in build.iterdir() if p.name.startswith(('lopix-', '.settings-'))]
    for items, to in ((parts, lane), (kept, lane / 'build')):
        subprocess.check_call(['cp', '-a', '--reflink=auto', '-t', str(to), *map(str, items)])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', required=True)
    ap.add_argument('--log-dir', required=True)
    ap.add_argument('--flags', default='-O2 --memory=fast')
    ap.add_argument('--jobs', default='16')
    ap.add_argument('--lanes', type=int, default=6, help='suites that run at the same time')
    ap.add_argument('--list', action='store_true')
    ap.add_argument('--only', nargs='*', help='run only these makefiles')
    args = ap.parse_args()
    root = Path(args.root).resolve()
    suites, left, errors = load(root)
    if errors:
        for line in errors:
            print(f'feature-suites: {line}', file=sys.stderr)
        print(f'Add a *-test target or a line in {TABLE}.', file=sys.stderr)
        return 2
    if args.only:
        suites = [s for s in suites if s.mk in args.only]
    if args.list:
        for s in suites:
            print(f'{s.mk}: {" ".join(s.targets)}' + (f'  [known failure: {s.known}]' if s.known else ''))
        for mk, targets, note in left:
            print(f'{mk}: {" ".join(targets)}  [left out: {note}]')
        return 0
    log_dir = Path(args.log_dir).resolve()
    log_dir.mkdir(parents=True, exist_ok=True)
    args.log_dir = log_dir
    env = os.environ.copy()
    env.pop('MAKEFLAGS', None)
    env.pop('MFLAGS', None)
    absolute_paths(root, env)
    sweep = Sweep(args, env)
    start = os.times().elapsed

    ready, absent = [], []
    missing = missing_tools(root, env)
    for suite in suites:
        reason = unavailable(root, suite, env, missing)
        if reason:
            absent.append((suite, reason))
            print(f'NOT RUN {name_of(suite)}: {reason}', flush=True)
        else:
            ready.append(suite)

    # Every lane starts from the same built programs. Suites for the classic
    # editor stay in one lane, because a change of editor builds it again.
    if sweep.make(root, ['-k', *COMMON], log_dir / 'build.log'):
        print(f'feature-suites: the build failed ({log_dir / "build.log"})')
        return 1
    legacy = [s for s in ready if s.legacy]
    native = [s for s in ready if not s.legacy]
    native.sort(key=lambda s: not s.mk.startswith('settings-'))  # the long ones first
    count = max(1, min(args.lanes, len(ready)))
    scratch = Path(tempfile.mkdtemp(prefix='feature-suites.'))
    try:
        trees = [root]
        for i in range(1, count):
            copy_tree(root, scratch / str(i))
            trees.append(scratch / str(i))
        lanes = [threading.Thread(target=sweep.lane, args=(tree, [legacy, native] if i == 0 else [native, legacy]))
                 for i, tree in enumerate(trees)]
        for lane in lanes:
            lane.start()
        for lane in lanes:
            lane.join()
    finally:
        shutil.rmtree(scratch, ignore_errors=True)

    failed = [r for r in sweep.results if r.rc and not r.suite.known]
    unsteady = []
    for first in list(failed):
        # Alone this time. The result is reported either way.
        if sweep.run(root, first.suite, again=True).rc == 0:
            failed.remove(first)
            unsteady.append(first)
    known = [r for r in sweep.results if r.suite.known]
    passed = [r for r in sweep.results if r.rc == 0 and not r.suite.known]

    print('')
    print(f'feature-suites: {len(passed)} passed, {len(unsteady)} passed only the second time, {len(failed)} failed, '
          f'{len(known)} known failures, {len(absent)} not run, {len(left)} left out, '
          f'{os.times().elapsed - start:.0f} s')
    if left:
        print('Left out:')
        for mk, targets, note in left:
            print(f'  {mk} {" ".join(targets)}: {note}')
    if absent:
        print('Not run:')
        for suite, reason in absent:
            print(f'  {name_of(suite)}: {reason}')
    if known:
        print('Known failures:')
        for r in known:
            state = 'passes now, take it out of the list' if r.rc == 0 else f'exit {r.rc}'
            print(f'  {name_of(r.suite)} {" ".join(r.suite.targets)}: {r.suite.known}: {state} ({r.log})')
    if unsteady:
        print('Passed only the second time:')
        for r in unsteady:
            print(f'  {name_of(r.suite)} ({r.log})')
    if failed:
        print('Failures:')
        for r in failed:
            print(f'  {name_of(r.suite)}: exit {r.rc} ({r.log})')
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
