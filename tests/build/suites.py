"""The suite contract predates the move out of the root (Desktop 1c98d995c1)."""
import hashlib
import os
from pathlib import Path
import re
import runpy
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
RUNNER = ROOT / 'tools/feature-suites.py'
load = runpy.run_path(str(RUNNER))['load']


def command(*args, root=ROOT, **kwargs):
    env = dict(os.environ, FICSHC='/no/compiler/needed', LC_ALL='C')
    for name in ('MAKEFLAGS', 'MFLAGS', 'MAKELEVEL', 'ONLY'):
        env.pop(name, None)
    return subprocess.run(args, cwd=root, env=env, capture_output=True, **kwargs)


class Schedule(unittest.TestCase):
    def test_inventory(self):
        suites, left, errors = load(ROOT)
        self.assertEqual(errors, [])
        self.assertEqual((len(suites), sum(len(s.targets) for s in suites), len(left)), (223, 274, 26))
        self.assertEqual([s.mk for s in suites if len(s.files) == 4],
                         ['display-profiles.mk', 'display-session.mk', 'keyring-agent.mk', 'package.mk'])
        self.assertEqual([s.mk for s in suites if s.checkout], ['package.mk'])
        self.assertEqual([s.mk for s in suites if s.nested], [
            'live-session.mk', 'quick.mk', 'session-effects.mk', 'start-model.mk', 'tray-access.mk',
            'tray-dock.mk', 'tray-interact.mk', 'tray-shell.mk', 'tray-status.mk', 'ux-review.mk'])
        # Include the actual ordered IDs, goals, exclusions, reasons and quick names.
        # On intentional coverage changes, review the output before updating these.
        for option, expected in [
            ('--list', 'ac693d4d012787edb1b0bf23af19e86064389eb7d0f33f3fbb73e44878a08175'),
            ('--table', '506cbfc7c0ad34563f82a029d9f09c51d666bc4f99f3b50c7df946253b6ca432'),
        ]:
            output = command(sys.executable, RUNNER, '--root', '.', option, check=True).stdout
            self.assertEqual(hashlib.sha256(output).hexdigest(), expected, option)

    def test_recipe_owners(self):
        # Ask GNU Make for expanded rules without running any recipe. An
        # override in one process warns. Different owners across suites do not.
        suites, _, errors = load(ROOT)
        self.assertFalse(errors)
        owners = {}
        for suite in suites:
            plan = command('make', '-pnrR', '--eval=.PHONY: inventory', *suite.files, 'inventory')
            self.assertEqual(plan.returncode, 0, (suite.mk, plan.stderr))
            self.assertNotIn(b'warning:', plan.stderr, suite.mk)
            for rule in plan.stdout.split(b'\n\n'):
                target = re.search(rb'^(build/[^:\s%]+):', rule, re.M)
                recipe = re.search(rb"^#  recipe to execute \(from '([^']+)', line (\d+)", rule, re.M)
                if target and recipe:
                    owner = owners.setdefault(target[1], recipe.groups())
                    self.assertEqual(owner, recipe.groups(), (suite.mk, target[1]))
        self.assertIn(b'build/lopix-powerd', owners)
        self.assertIn(b'build/power-bus.conf', owners)

    def test_selection(self):
        runner = (sys.executable, RUNNER, '--root', '.')
        for selection in [[], ['missing.mk'], ['battery.mk', 'missing.mk'], ['guest-walk.mk']]:
            for option in ('--list', '--table'):
                self.assertEqual(command(*runner, option, '--only', *selection).returncode, 2)
        self.assertEqual(command(*runner, '--list', '--only', 'battery.mk', check=True).stdout,
                         b'battery.mk: battery-test\n')
        self.assertEqual(command(*runner, '--stress', 'record-screen', 'record-card').returncode, 2)
        plan = command('make', '-n', '-f', 'quick.mk', 'quick-programs', 'ONLY=ddc/run', check=True)
        self.assertIn(b'-o build/quick/ddc/run', plan.stdout)
        self.assertIn(b'-o build/backlight-mock', plan.stdout)
        self.assertNotIn(b'-o build/dns-server', plan.stdout)
        for only in ['', 'bogus/run', 'doc_commands/run bogus/run']:
            result = command('make', '-n', '-f', 'quick.mk', 'quick', 'ONLY=' + only)
            self.assertNotEqual(result.returncode, 0, only)

    def test_manifest(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            table = root / 'feature-suites.tsv'
            path = root / 'mk/suites/services/one.mk'
            path.parent.mkdir(parents=True)
            path.touch()
            registered = 'first.mk\tmk/suites/services/one.mk\talone\tbatch\trun\tfirst-test\n'
            for bad in [registered, registered.replace('first.mk', 'second.mk'),
                        registered.replace('one.mk', 'two.mk'), registered.replace('alone', 'invalid'),
                        '\t\t\t\tskip\tfirst-test\tduplicate goal\n', '\t\t\t\tknown\tother\n']:
                table.write_text(registered + bad)
                self.assertTrue(load(root)[2], bad)
            table.write_text(registered + registered.replace('first', 'second'))
            combined, _, errors = load(root)
            self.assertFalse(errors)
            self.assertEqual([s.targets for s in combined], [['first-test'], ['second-test']])
            table.write_text(registered + '\t\t\t\tknown\tother\tdepends on a timing fix\n')
            suites, _, errors = load(root)
            self.assertEqual(errors, [])
            self.assertEqual(suites[-1].known, 'depends on a timing fix')
            for file in [root / 'extra.mk', path.with_name('extra.mk')]:
                file.touch()
                self.assertTrue(load(root)[2])
                file.unlink()

    def test_real_lanes_and_retry(self):
        # A minimal project can exercise Make, the queue and the lane copies without
        # a compiler, X11, sibling repositories, Git or an actual package export.
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / '.git').mkdir()
            (root / 'Makefile').write_text('all build/lopix-shell:\n\t@mkdir -p build && touch build/lopix-shell\n')
            (root / 'feature-suites.tsv').write_text(
                'one.mk\tone.mk\talone\tserial\trun\tfirst second\n'
                'two.mk\ttwo.mk\tpaired\tbatch\trun\ta b\n'
                'package.mk\tpackage.mk\tpaired\tcheckout\trun\tpackage-test\n')
            (root / 'one.mk').write_text(
                'first second:\n\t@test "$(MAKECMDGOALS)" = "$@"\n\t@echo $@ >> order\n')
            (root / 'two.mk').write_text(
                'a b:\n\t@test "$(MAKECMDGOALS)" = "a b"\n\t@test "$(words $(MAKEFILE_LIST))" = 2\n')
            (root / 'package.mk').write_text(
                'package-test:\n\t@test -d .git\n\t@echo package >> runs\n\t@test -e retry || { touch retry; exit 1; }\n')
            result = command(sys.executable, RUNNER, '--root', '.', '--lanes', '2', root=root, check=True)
            self.assertIn(b'2 passed, 1 passed only the second time, 0 failed', result.stdout)
            self.assertEqual((root / 'runs').read_text().splitlines(), ['package', 'package'])
            self.assertEqual((root / 'build/feature-suites/one.log').read_text().count('make -j16'), 2)


if __name__ == '__main__':
    unittest.main()
