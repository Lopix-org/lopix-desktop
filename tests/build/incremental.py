"""Exercise real Make graphs with a recording compiler and a disposable build/."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
PROGRAMS = ('wm', 'session', 'shell', 'settings', 'notifications', 'powerd', 'screenshot',
            'screenshot-overlay', 'recorder', 'screen-share', 'finder', 'weather', 'open-with', 'safe')
STAGES = ('build', 'build/live-stage')


class Incremental(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tree = Path(tmp.name)
        for name in ['Makefile', 'dependencies.lock', 'VERSION', 'mk', 'tests', 'src', 'themes', 'tools',
                     *[p.name for p in ROOT.glob('*.mk')]]:
            (self.tree / name).symlink_to(ROOT / name)
        # Stand in for already extracted copies. Switching back must invalidate
        # consumers even though .ready in the older tree predates the build.
        rev = (ROOT / 'dependencies.lock').read_text().split()[-1]
        for suffix in ('', '-crypto4'):
            libs = self.tree / f'build/lopix-libs-{rev}{suffix}'
            libs.mkdir(parents=True)
            (libs / '.ready').touch()
        self.compiler = 'bash tests/live/fake-ficshc'
        self.env = os.environ.copy()
        for name in ('MFLAGS', 'MAKEFLAGS', 'MAKELEVEL', 'LOPIX_LIBS', 'CRYPTO_ABI', 'FLAGS'):
            self.env.pop(name, None)

    def make(self, *args, file='media-keys.mk', success=True):
        result = subprocess.run(['make', '-j4', '-f', file, 'COMPOSITE=VERSION',
                                 'FICSHC=' + self.compiler, *args],
                                cwd=self.tree, env=self.env, capture_output=True, text=True)
        self.assertEqual(result.returncode == 0, success, result.stderr)
        self.assertNotIn('warning:', result.stderr)
        return result.stdout

    def times(self, goals):
        return {goal: (self.tree / goal).stat().st_mtime_ns for goal in goals}

    def test_changes(self):
        goals = [f'{stage}/lopix-{program}' for stage in STAGES for program in PROGRAMS]
        goals.extend(['build/lopix-locker', 'build/live-stage-lock/lopix-locker',
                      'build/lopix-keys', 'build/media-keys-stage/lopix-keys',
                      'build/media-keys-stage/lopix-screenshot', 'build/media-keys-stage/lopix-screenshot-overlay'])
        self.make(*goals)
        before = self.times(goals)
        self.make(*goals)
        self.assertEqual(before, self.times(goals))
        for source, names in [
            ('src/session/power_hold.fsc', ('powerd',)),
            ('VERSION', ('session', 'settings', 'weather', 'powerd')),
            ('src/shell/capture/deliver.fsc', ('screenshot', 'screenshot-overlay', 'recorder')),
            ('src/shell/logo.fsc', ('locker', 'shell')),
            ('src/settings/placement.fsc', ('keys', 'screenshot-overlay')),
        ]:
            targets = [g for g in goals if g.split('/lopix-')[-1] in names]
            self.make('-W', source, *targets)
            for target, after in self.times(targets).items():
                self.assertGreater(after, before[target], (source, target))
                before[target] = after
        for changes in [['FLAGS=-O2 --memory=strict'], ['CRYPTO_ABI=4'], ['CRYPTO_ABI=3']]:
            self.make(*changes, *goals)
            after = self.times(goals)
            self.assertTrue(all(after[g] > before[g] for g in goals), changes)
            self.make(*changes, *goals)
            self.assertEqual(self.times(goals), after)
            before = after
        self.compiler = 'bash ./tests/live/fake-ficshc'
        self.make(*goals)
        self.assertTrue(all(t > before[g] for g, t in self.times(goals).items()))
        self.make('CRYPTO_ABI=5', 'build/lopix-session', success=False)

    def test_shared_outputs(self):
        for goal, owners in [
            ('build/lopix-screenshot', ('demo.mk', 'screenshot-tool.mk', 'media-keys.mk')),
            ('build/lopix-powerd', ('power-daemon.mk', 'restart-policy.mk', 'live-session.mk')),
        ]:
            self.make(goal, file=owners[0])
            before = self.times([goal])
            for owner in owners[1:]:
                self.make(goal, file=owner)
                self.assertEqual(self.times([goal]), before)
        self.make('-n', 'demo-build', file='demo.mk')
        self.make('-n', 'check', file='restart-policy.mk')
        self.make('-n', '-f', 'keyring-agent.mk', 'keyring-agent-test', file='Makefile')


if __name__ == '__main__':
    unittest.main()
