"""Failure-path checks in isolated temporary repos; no SDK/build execution."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

RUNNER = Path(__file__).with_name('verify_release_readiness.sh').resolve()


class RunnerFailures(unittest.TestCase):
    def exercise(self, missing_flutter=False, gradle_failure=False):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            (root / 'tool').mkdir()
            shutil.copy2(RUNNER, root / 'tool' / RUNNER.name)
            subprocess.run(['git', 'init', '-q', str(root)], check=True)
            subprocess.run(['git', '-C', str(root), '-c', 'user.name=Fixture',
                            '-c', 'user.email=fixture@example.invalid', 'commit',
                            '--allow-empty', '-qm', 'fixture'], check=True)
            bin_dir = root / 'bin'
            bin_dir.mkdir()
            for name in ('dirname', 'mkdir', 'date', 'tee', 'git', 'python3'):
                (bin_dir / name).symlink_to(shutil.which(name))
            stubs = {
                'dart': 'if [ "$1" = format ]; then exit 23; fi\nexit 0',
                'java': 'exit 0',
                'uname': 'echo Linux',
            }
            if not missing_flutter:
                stubs['flutter'] = ('if [ "$1" = build ]; then exit 42; fi\n'
                                    'exit 0')
            if gradle_failure:
                stubs['dart'] = 'exit 0'
                stubs['flutter'] = 'exit 0'
                (root / 'android').mkdir()
                gradle = root / 'android/gradlew'
                gradle.write_text('#!/bin/bash\nif [ "$1" = --version ]; then exit 31; fi\nexit 0\n')
                gradle.chmod(0o755)
            for name, body in stubs.items():
                executable = bin_dir / name
                executable.write_text('#!/bin/bash\n' + body + '\n')
                executable.chmod(0o755)
            env = dict(os.environ, PATH=str(bin_dir))
            env.pop('JAVA_HOME', None)
            result = subprocess.run(['/bin/bash', str(root / 'tool' / RUNNER.name),
                                     str(root / 'evidence')], env=env,
                                    capture_output=True, text=True)
            rows = (root / 'evidence/results.tsv').read_text()
            logs = {p.name: p.read_text() for p in (root / 'evidence').glob('*.command')}
            return result, rows, logs

    def test_missing_prerequisite_is_blocked_and_stops_execution(self):
        result, rows, commands = self.exercise(missing_flutter=True)
        self.assertEqual(result.returncode, 127, result.stderr)
        self.assertIn('prerequisite-flutter\tBLOCKED\t127', rows)
        self.assertNotIn('\tPASS\t', rows)
        self.assertFalse(commands)

    def test_failed_check_preserves_exit_and_never_passes_artifacts(self):
        result, rows, commands = self.exercise()
        self.assertEqual(result.returncode, 23, result.stderr)
        self.assertIn('format\tFAIL\t23', rows)
        self.assertIn('android-config\tFAIL\t42', rows)
        self.assertIn('android-artifacts\tBLOCKED\t127', rows)
        self.assertIn('ios-toolchain\tBLOCKED\t127', rows)
        self.assertNotIn('android-inspection\tPASS', rows)
        self.assertIn('tests.command', commands)

    def test_gradle_failure_precedes_missing_artifacts_and_platform(self):
        result, rows, _ = self.exercise(gradle_failure=True)
        self.assertEqual(result.returncode, 31, result.stderr)
        self.assertIn('gradle-version\tFAIL\t31', rows)
        self.assertIn('android-inspection\tFAIL\t1', rows)
        self.assertIn('ios-toolchain\tBLOCKED\t127', rows)
        self.assertNotIn('android-inspection\tPASS', rows)


if __name__ == '__main__':
    unittest.main()
