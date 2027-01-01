#!/usr/bin/env python3
"""Run the suites registered in feature-suites.tsv and explain what was left out."""
import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
import textwrap
import threading
from collections import namedtuple
from pathlib import Path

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
          'LOPIX_CONCEPT': None, 'LOPIX_LIBS': None, 'LOPIX_SERVER_REPO': None,
          'FICSH_ROOT': None, 'FICSHC': None,
          'KEYRING_FIXTURE': '../lopix-keyring/build/crypto4-fast/provider'}
COMMON = ['all', 'build/lopix-shell']
Suite = namedtuple('Suite', 'mk targets known files nested checkout')
Result = namedtuple('Result', 'suite rc seconds log again')


def name_of(suite):
    return suite.mk.removesuffix('.mk')


def load(root):
    """Resolve the explicit schedule, including files that only have exclusions."""
    suites, left, errors = [], [], []
    paths = {}
    file_targets = {}
    current = None
    for number, line in enumerate((root / TABLE).read_text().splitlines(), 1):
        if not line or line.startswith('#'):
            continue
        where = f'{TABLE}:{number}'
        parts = line.split('\t')
        if len(parts) not in (6, 7):
            errors.append(f'{where}: expected six fields and an optional reason')
            continue
        mk, path, load_mode, schedule, action, goals = parts[:6]
        reason = parts[6].strip() if len(parts) == 7 else ''
        if any(parts[:4]):
            current = None
            if not re.fullmatch(r'[a-z0-9-]+\.mk', mk) or mk in paths:
                errors.append(f'{where}: invalid or duplicate suite ID {mk}')
                continue
            if not re.fullmatch(r'(mk/suites/([a-z0-9-]+/)*)?[a-z0-9-]+\.mk', path):
                errors.append(f'{where}: invalid suite path {path}')
                continue
            if not (root / path).is_file():
                errors.append(f'{where}: missing file {path}')
                continue
            if load_mode not in ('alone', 'paired') or schedule not in ('batch', 'serial', 'checkout'):
                errors.append(f'{where}: invalid loading or scheduling mode')
                continue
            paths[mk] = path
            files = (['-f', 'Makefile'] if load_mode == 'paired' else []) + ['-f', path]
            current = Suite(mk, [], None, files, schedule == 'serial', schedule == 'checkout')
            # Related suites can use one fragment. Keep each invocation
            # separate and reject goals registered twice in that file.
            assigned = file_targets.setdefault(path, set())
            policies = set()
        if current is None:
            errors.append(f'{where}: expected a suite before a continuation')
            continue
        targets = goals.split()
        if action not in ('run', 'known', 'skip') or action in policies:
            errors.append(f'{where}: invalid or duplicate policy {action}')
        elif action != 'run' and len(reason) < 10:
            errors.append(f'{where}: describe the exclusion or expected failure')
        elif not targets or (not (action == 'skip' and targets == ['(none)']) and
                not all(re.fullmatch('[a-z0-9][a-z0-9-]*', t) for t in targets)):
            errors.append(f'{where}: invalid or missing target')
        elif assigned.intersection(targets) or len(set(targets)) != len(targets):
            errors.append(f'{where}: duplicate target in {current.mk}')
        elif action == 'skip':
            left.append((current.mk, targets, reason))
        else:
            suites.append(current._replace(targets=targets, known=reason if action == 'known' else None))
        assigned.update(targets)
        policies.add(action)

    # A compatibility entry point is exactly one include of its registered file.
    # Never infer targets, modes or ordering from the contents of a makefile.
    discovered = [*root.glob('*.mk'), *(root / 'mk/suites').rglob('*.mk')]
    for file in sorted(discovered):
        path = str(file.relative_to(root))
        if path in paths.values():
            continue
        if path in paths and file.read_text().strip() == f'include {paths[path]}':
            continue
        errors.append(f'{path}: unregistered suite, add it to {TABLE}')
    if not suites:
        errors.append(f'{TABLE}: no runnable suites')
    return suites, left, errors


def write_table(root, suites, left):
    """Print a Markdown inventory of the current suites."""
    def names(items):
        return textwrap.fill(', '.join(items), 78, break_long_words=False, break_on_hyphens=False) + '\n'
    quick = [line.split()[0] for line in (root / 'tests/quick.tsv').read_text().splitlines() if re.match('[a-z]', line)]
    names_run = {name_of(s) for s in suites}
    if 'quick' not in names_run:
        quick = []
    deep = sorted(names_run - {'quick'})
    parts = [f'### Quick: {len(quick)} tests\n', names(quick), f'### Deep: {len(deep)} suites\n',
             names(deep), '### Left out\n', '| Suite | Targets | Why |\n| --- | --- | --- |']
    parts += [f'| {mk.removesuffix(".mk")} | {" ".join(t).replace("(none)", "")} | {note} |' for mk, t, note in left]
    print('\n'.join(parts))
    return 0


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

    def lane(self, tree, queue):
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


def build_once(root, env, scratch):
    """Every suite and lane takes a program that this run has built already."""
    real = env.get('FICSHC') or str(Path(env.get('FICSH_ROOT') or Path.home() / 'Desktop/FicshScript') / 'build/ficshc')
    real = shutil.which(real)
    if not real or Path(real).parent.name == 'build-once':
        return None
    folder = scratch / 'builds'
    folder.mkdir()
    env.update(LOPIX_FICSHC=str(Path(real).resolve()), LOPIX_BUILDS=str(folder), FICSHC=str(root / 'tools/build-once/ficshc'))
    return folder / 'log'


def copy_tree(root, lane):
    """Copy the sources and the programs from COMMON, not what suites have built or written."""
    lane.mkdir()
    (lane / 'build').mkdir()
    build = root / 'build'
    parts = [p for p in root.iterdir() if p.name not in ('build', '.git')]
    kept = [p for p in build.iterdir() if p.name.startswith(('lopix-', '.keyring-crypto')) or p.name == '.compile']
    for items, to in ((parts, lane), (kept, lane / 'build')):
        if not items:
            continue
        subprocess.check_call(['cp', '-a', '--reflink=auto', '-t', str(to), *map(str, items)])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', required=True)
    ap.add_argument('--log-dir', default='build/feature-suites')
    ap.add_argument('--flags', default='-O2 --memory=fast')
    ap.add_argument('--jobs', type=int, default=16)
    ap.add_argument('--lanes', type=int, default=6, help='suites that run at the same time')
    ap.add_argument('--list', action='store_true')
    ap.add_argument('--table', action='store_true', help='print the suite list as Markdown')
    ap.add_argument('--only', nargs='+', help='run only these suite IDs')
    ap.add_argument('--stress', nargs=2, metavar=('SUITE', 'TARGET'), help=argparse.SUPPRESS)
    args = ap.parse_args()
    root = Path(args.root).resolve()
    suites, left, errors = load(root)
    if errors:
        for line in errors:
            print(f'feature-suites: {line}', file=sys.stderr)
        return 2
    if args.jobs < 1 or args.lanes < 1:
        ap.error('jobs and lanes must be positive')
    if args.stress:
        if args.list or args.table or args.only:
            ap.error('--stress cannot be combined with inventory or sweep selections')
        name, goal = args.stress
        suite = next((s for s in suites if name_of(s) == name and goal in s.targets), None)
        if not suite or suite.checkout:
            ap.error(f'{name} {goal} is not scheduled for isolated runs')
        os.chdir(root)
        os.execvp('make', ['make', f'-j{args.jobs}', *suite.files, goal, f'FLAGS={args.flags}'])
    if args.only:
        unknown = set(args.only) - {s.mk for s in suites}
        if unknown:
            ap.error('unknown or excluded suite: ' + ', '.join(sorted(unknown)))
        suites = [s for s in suites if s.mk in args.only]
        left = [row for row in left if row[0] in args.only]
    if args.table:
        return write_table(root, suites, left)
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

    ready, checkout, absent = [], [], []
    missing = missing_tools(root, env)
    for suite in suites:
        reason = unavailable(root, suite, env, missing)
        if reason:
            absent.append((suite, reason))
            print(f'NOT RUN {name_of(suite)}: {reason}', flush=True)
        elif suite.checkout:
            checkout.append(suite)
        else:
            ready.append(suite)

    scratch = Path(tempfile.mkdtemp(prefix='feature-suites.'))
    builds = build_once(root, env, scratch)
    # Every lane starts from the same built programs.
    if sweep.make(root, ['-k', *COMMON], log_dir / 'build.log'):
        print(f'feature-suites: the build failed ({log_dir / "build.log"})')
        shutil.rmtree(scratch, ignore_errors=True)
        return 1
    ready.sort(key=lambda s: not s.mk.startswith('settings-'))  # the long ones first
    count = max(1, min(args.lanes, len(ready)))
    try:
        trees = [root]
        for i in range(1, count):
            copy_tree(root, scratch / str(i))
            trees.append(scratch / str(i))
        lanes = [threading.Thread(target=sweep.lane, args=(tree, ready)) for tree in trees]
        for lane in lanes:
            lane.start()
        for lane in lanes:
            lane.join()
        # Export reads committed sources. Copies deliberately lack Git metadata.
        for suite in checkout:
            sweep.results.append(sweep.run(root, suite))
        if len(sweep.results) + len(absent) != len(suites):
            print('feature-suites: a lane stopped before completing its schedule', file=sys.stderr)
            return 1
        failed = [r for r in sweep.results if r.rc and not r.suite.known]
        unsteady = []
        for first in list(failed):
            # Alone this time. The result is reported either way.
            if sweep.run(root, first.suite, again=True).rc == 0:
                failed.remove(first)
                unsteady.append(first)
        said = shutil.copy(builds, log_dir / 'builds.log').read_text().split('\n') if builds and builds.exists() else []
    finally:
        shutil.rmtree(scratch, ignore_errors=True)

    known = [r for r in sweep.results if r.suite.known]
    passed = [r for r in sweep.results if r.rc == 0 and not r.suite.known]

    print('')
    print(f'feature-suites: {len(passed)} passed, {len(unsteady)} passed only the second time, {len(failed)} failed, '
          f'{len(known)} known failures, {len(absent)} not run, {len(left)} left out, '
          f'{os.times().elapsed - start:.0f} s')
    if said:
        again = sum(line.startswith('again ') for line in said)
        print(f'Programs: {sum(line.startswith("built ") for line in said)} built, {again} times taken from an earlier suite')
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
