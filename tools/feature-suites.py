#!/usr/bin/env python3
import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

TARGET_RE = re.compile(r'^([a-z0-9][a-z0-9-]*-test):', re.M)
EXTRA_SUITES = [('workspace-editor.mk', 'workspace-editor')]


def discover(root):
    suites = []
    for mk in sorted(root.glob('*.mk')):
        text = mk.read_text()
        for target in sorted(set(TARGET_RE.findall(text))):
            suites.append((mk.name, target))
    for item in EXTRA_SUITES:
        if item not in suites:
            suites.append(item)
    suites.sort()
    return suites


def unavailable(root, mk, target, env):
    if target == 'graphics-paths-test' and not Path('/dev/dri/renderD128').exists():
        return 'requires /dev/dri/renderD128 (hardware render node)'
    text = (root / mk).read_text()
    if '$(PRIVATE)' in text or '$(SERVER)' in text:
        server = env.get('SERVER', '../lopix-server/build/lopix-server')
        p = Path(server)
        if not p.is_absolute():
            p = (root / p).resolve()
        if not (p.is_file() and os.access(p, os.X_OK)):
            return f'SERVER unavailable ({server})'
    if '$(COMPOSITE)' in text:
        comp = env.get('COMPOSITE', '../lopix-composite/build/lopix-composite')
        p = Path(comp)
        if not p.is_absolute():
            p = (root / p).resolve()
        if not (p.is_file() and os.access(p, os.X_OK)):
            return f'COMPOSITE unavailable ({comp})'
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', required=True)
    ap.add_argument('--log-dir', required=True)
    ap.add_argument('--flags', default='-O2 --memory=fast')
    ap.add_argument('--jobs', default='16')
    ap.add_argument('--list', action='store_true')
    args = ap.parse_args()
    root = Path(args.root).resolve()
    suites = discover(root)
    known_path = root / 'feature-suites.known'
    known = set(known_path.read_text().split()) if known_path.exists() else set()
    suite_files = {mk for mk, _ in suites}
    unclassified = []
    new_suites = []
    for mk in sorted(root.glob('*.mk')):
        if mk.name not in known:
            if mk.name in suite_files:
                new_suites.append(mk.name)
            else:
                unclassified.append(mk.name)
    if unclassified:
        print('feature-suites: unclassified .mk file(s) without a *-test target:', file=sys.stderr)
        for name in unclassified:
            print(f'  {name}', file=sys.stderr)
        print('Add a *-test target or update feature-suites.known.', file=sys.stderr)
        return 2
    if args.list:
        for mk, target in suites:
            print(f'{mk}:{target}')
        return 0
    for name in new_suites:
        print(f'feature-suites: picked up new suite file {name}')
    log_dir = Path(args.log_dir)
    log_dir.mkdir(parents=True, exist_ok=True)
    env = os.environ.copy()
    env.pop('MAKEFLAGS', None)
    env.pop('MFLAGS', None)
    passed = []
    failed = []
    skipped = []
    for mk, target in suites:
        reason = unavailable(root, mk, target, env)
        log = log_dir / f'{target}.log'
        if reason:
            skipped.append((target, reason, log))
            with log.open('w') as f:
                f.write(f'NOT RUN: {reason}\n')
            print(f'NOT RUN {target}: {reason}')
            continue
        cmd = ['make', f'-j{args.jobs}', '-f', mk, target, f'FLAGS={args.flags}']
        print(f'RUN {target} ({mk}) -> {log}', flush=True)
        with log.open('w') as f:
            f.write(' '.join(cmd) + '\n')
            f.flush()
            rc = subprocess.call(cmd, cwd=root, env=env, stdout=f, stderr=subprocess.STDOUT)
        if rc == 0:
            passed.append(target)
            print(f'PASS {target}', flush=True)
        else:
            failed.append((target, rc, log))
            print(f'FAIL {target} exit {rc}: {log}', flush=True)
    print('')
    print(f'feature-suites: {len(passed)} passed, {len(failed)} failed, {len(skipped)} not run')
    if skipped:
        print('Not run:')
        for target, reason, log in skipped:
            print(f'  {target}: {reason} ({log})')
    if failed:
        print('Failures:')
        for target, rc, log in failed:
            print(f'  {target}: exit {rc} ({log})')
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
