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
            root = Path(temp).resolve()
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


class SourceStability(unittest.TestCase):
    """All commands are stubs; real Git and filesystem identities are exercised."""

    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name).resolve() / 'repo'
        self.root.mkdir()
        self.bin = self.root / 'bin'
        self.bin.mkdir()
        self.out = self.root / 'evidence'
        (self.root / 'tool').mkdir()
        shutil.copy2(RUNNER, self.root / 'tool' / RUNNER.name)
        (self.root / 'source.txt').write_text('fixture source\n')
        (self.root / '.gitignore').write_text('build/\n')
        (self.root / 'android').mkdir()
        self.executable(self.root / 'android/gradlew', 'exit 0')
        for name in ('dirname', 'mkdir', 'date', 'tee', 'python3'):
            (self.bin / name).symlink_to(shutil.which(name))
        self.executable(self.bin / 'git', '''
if [ "$1" = -C ]; then shift 2; fi
if [ "$GIT_FAILURE" = initial ] && [ "$1" = ls-files ] && [ "$2" = -co ]; then exit 19; fi
if [ "$GIT_FAILURE" = candidate ] && [ "$1" = diff ]; then exit 19; fi
if [ -f evidence/fail-capture ] && [ "$1" = ls-files ] && [ "$2" = -co ]; then exit 19; fi
exec "$REAL_GIT" "$@"
''')
        self.executable(self.bin / 'flutter', '''
if [ "$1" = analyze ]; then
  python3 -c "$MUTATION" || exit $?
fi
exit 0
''')
        self.executable(self.bin / 'dart', '''
if [ "$1" = format ]; then exit "$FORMAT_CODE"; fi
exit 0
''')
        for name in ('java', 'xcodebuild', 'xcrun'):
            self.executable(self.bin / name, 'exit 0')
        self.executable(self.bin / 'uname', 'echo Darwin')
        # Ignored build products only make the existing artifact inspectors pass.
        # They are fixtures, not outputs from an SDK or physical acceptance.
        manifest = self.root / 'build/app/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml'
        manifest.parent.mkdir(parents=True)
        manifest.write_text('<manifest xmlns:android="http://schemas.android.com/apk/res/android"><uses-sdk android:minSdkVersion="24" android:targetSdkVersion="35"/></manifest>')
        apk = self.root / 'build/app/outputs/apk/debug/app-debug.apk'
        apk.parent.mkdir(parents=True)
        apk.write_bytes(b'fixture only')
        bundle = self.root / 'build/ios/iphonesimulator/Runner.app'
        bundle.mkdir(parents=True)
        import plistlib
        (bundle / 'Info.plist').write_bytes(plistlib.dumps(dict(
            MinimumOSVersion='15', DTSDKName='fixture', DTXcode='fixture',
            CFBundleIdentifier='invalid.example.fixture')))
        (bundle / 'PrivacyInfo.xcprivacy').write_bytes(plistlib.dumps({}))
        self.git('init', '-q')
        self.git('config', 'user.name', 'Fixture')
        self.git('config', 'user.email', 'fixture@example.invalid')
        self.git('add', '.')
        self.git('commit', '-qm', 'fixture')
        self.env = dict(os.environ, PATH=str(self.bin),
                        REAL_GIT=shutil.which('git'), GIT_FAILURE='',
                        MUTATION='pass', FORMAT_CODE='0')
        self.env.pop('JAVA_HOME', None)

    @staticmethod
    def executable(path, body):
        path.write_text('#!/bin/bash\n' + body + '\n')
        path.chmod(0o755)

    def git(self, *args):
        return subprocess.run(['git', '-C', str(self.root), *args], check=True,
                              capture_output=True)

    def run_fixture(self, mutation='pass', output=None, **env):
        self.env.update(MUTATION='from pathlib import Path\nimport os, subprocess\n' + mutation)
        self.env.update(env)
        result = subprocess.run(['/bin/bash', str(self.root / 'tool' / RUNNER.name),
                                 str(output if output is not None else self.out)],
                                cwd=self.root, env=self.env, capture_output=True, text=True)
        rows = (self.out / 'results.tsv').read_text() if (self.out / 'results.tsv').exists() else ''
        return result, rows

    def assert_stability(self, result, rows, status, code):
        self.assertEqual(result.returncode, code, result.stdout + result.stderr)
        entries = [r for r in rows.splitlines() if r.startswith('source-stability\t')]
        self.assertEqual(len(entries), 1, rows)
        self.assertEqual(entries[0].split('\t')[1], status, rows)

    def test_clean_unchanged(self):
        self.assertEqual(self.git('status', '--porcelain').stdout, b'')
        result, rows = self.run_fixture()
        self.assert_stability(result, rows, 'PASS', 0)
        self.assertEqual((self.out / 'source-initial.json').read_bytes(),
                         (self.out / 'source-final.json').read_bytes())
        self.assertNotIn('fixture source', result.stdout)
        self.assertNotIn('fixture source', (self.out / 'source-stability.log').read_text())
        self.assertEqual((self.out / 'source-initial.json').stat().st_mode & 0o077, 0)

    def test_dirty_unchanged_includes_untracked_and_missing(self):
        (self.root / 'source.txt').write_text('dirty source\n')
        (self.root / 'untracked\nodd name.txt').write_text('untracked')
        (self.root / 'android/gradlew').unlink()
        # Preserve the original independent failure and still establish stability.
        result, rows = self.run_fixture()
        self.assert_stability(result, rows, 'PASS', 127)
        import json
        entries = json.loads((self.out / 'source-initial.json').read_text())['entries']
        self.assertIn(['android/gradlew'.encode().hex(), 'missing'], entries)
        self.assertTrue(any(r[0] == b'untracked\nodd name.txt'.hex() for r in entries))

    def test_dirty_unchanged_success(self):
        (self.root / 'source.txt').write_text('dirty')
        (self.root / 'new source').write_text('local')
        self.assert_stability(*self.run_fixture(), 'PASS', 0)

    def test_source_mutations(self):
        for mutation in (
            "Path('source.txt').write_text('changed')",
            "Path('added.txt').write_text('added')",
            "Path('source.txt').unlink()",
            "subprocess.run(['git', 'commit', '--allow-empty', '-qm', 'new HEAD'], check=True)",
            "Path('source.txt').chmod(0o755)",
        ):
            with self.subTest(mutation=mutation):
                (self.root / 'source.txt').write_text('baseline')
                (self.root / 'source.txt').chmod(0o644)
                # Each invocation receives a fresh output directory and baseline.
                self.out = self.root / ('evidence-' + str(len(list(self.root.glob('evidence-*')))))
                self.assert_stability(*self.run_fixture(mutation), 'FAIL', 1)

    def test_untracked_edit_and_delete(self):
        p = self.root / 'new source'
        p.write_text('local')
        self.assert_stability(*self.run_fixture("Path('new source').write_text('changed')"), 'FAIL', 1)
        self.out = self.root / 'evidence-next'
        self.assert_stability(*self.run_fixture("Path('new source').unlink()"), 'FAIL', 1)

    def test_symlink_identity(self):
        link = self.root / 'link'
        try:
            link.symlink_to('source.txt')
        except (OSError, NotImplementedError):
            self.skipTest('symlinks unavailable')
        self.git('add', 'link')
        self.git('commit', '-qm', 'link')
        self.assert_stability(*self.run_fixture(
            "Path('link').unlink(); Path('link').symlink_to('missing-target')"), 'FAIL', 1)

    def test_ignored_files_and_custom_output_are_excluded(self):
        self.out = self.root / 'custom output'
        self.assert_stability(*self.run_fixture(
            "Path('build/generated').write_text('generated'); Path('custom output/extra').write_text('evidence')"), 'PASS', 0)

    def test_similarly_named_source_is_not_excluded(self):
        self.assert_stability(*self.run_fixture(
            "Path('evidence-other').write_text('source')"), 'FAIL', 1)

    def test_earlier_failure_preserved_with_changed_source(self):
        result, rows = self.run_fixture("Path('source.txt').write_text('changed')", FORMAT_CODE='23')
        self.assert_stability(result, rows, 'FAIL', 23)
        self.assertIn('format\tFAIL\t23', rows)
        self.assertIn('tests\tPASS\t0', rows)

    def test_initial_capture_failure(self):
        result, rows = self.run_fixture(GIT_FAILURE='initial')
        self.assert_stability(result, rows, 'BLOCKED', 1)
        self.assertIn('source-inventory\tFAIL\t1', rows)
        self.assertNotIn('flutter-version\t', rows)

    def test_final_capture_failure(self):
        self.assert_stability(*self.run_fixture("Path('evidence/fail-capture').touch()"), 'BLOCKED', 1)

    def test_candidate_capture_failure(self):
        result, rows = self.run_fixture(GIT_FAILURE='candidate')
        self.assert_stability(result, rows, 'BLOCKED', 1)
        self.assertIn('candidate-capture\tFAIL\t1', rows)
        self.assertNotIn('flutter-version\t', rows)

    def test_earlier_failure_preserved_with_capture_failure(self):
        self.assert_stability(*self.run_fixture("Path('evidence/fail-capture').touch()", FORMAT_CODE='23'), 'BLOCKED', 23)

    def test_unborn_head_is_blocked(self):
        self.git('checkout', '--orphan', 'unborn')
        self.assert_stability(*self.run_fixture(), 'BLOCKED', 1)

    def test_new_tracked_output_is_blocked(self):
        self.assert_stability(*self.run_fixture(
            "Path('evidence/source').touch(); subprocess.run(['git', 'add', 'evidence/source'], check=True)"), 'BLOCKED', 1)

    def test_early_cd_failure_still_compares(self):
        self.assert_stability(*self.run_fixture(
            "Path('android/gradlew').unlink(); Path('android').rmdir()"), 'FAIL', 1)

    def test_signal_still_compares(self):
        self.assert_stability(*self.run_fixture(
            "import signal; os.kill(os.getppid(), signal.SIGTERM)"), 'PASS', 143)

    def test_reject_ambiguous_output_paths(self):
        (self.root / 'alias').symlink_to(self.root / 'build', target_is_directory=True)
        (self.root / 'source.txt').unlink()
        for output in (self.root, self.root.parent, self.root / 'tool',
                       self.root / 'source.txt', self.root / '.git/new-evidence',
                       self.root / 'alias/new-evidence',
                       self.root / 'build/../new-evidence'):
            with self.subTest(output=output):
                result, rows = self.run_fixture(output=output)
                self.assertNotEqual(result.returncode, 0)
                self.assertFalse(rows)
                self.assertIn('Rejected ambiguous', result.stderr)

    def test_corrupt_initial_snapshot_blocks_comparison(self):
        self.assert_stability(*self.run_fixture(
            "Path('evidence/source-initial.json').write_text('invalid')"), 'BLOCKED', 2)

    def test_final_capture_without_python_is_blocked(self):
        result, rows = self.run_fixture("Path('bin/python3').unlink()")
        self.assert_stability(result, rows, 'BLOCKED', 127)
        self.assertNotIn('source-stability\tPASS', rows)

    def test_unsupported_source_type_is_blocked(self):
        if not hasattr(os, 'mkfifo'):
            self.skipTest('FIFOs unavailable')
        self.assert_stability(*self.run_fixture(
            "Path('source.txt').unlink(); os.mkfifo('source.txt')"), 'BLOCKED', 1)

    def test_missing_prerequisite_has_named_blocked_result(self):
        (self.bin / 'flutter').unlink()
        self.assert_stability(*self.run_fixture(), 'BLOCKED', 127)

    def test_non_repository_is_rejected_before_evidence(self):
        shutil.rmtree(self.root / '.git')
        result, rows = self.run_fixture()
        self.assertEqual(result.returncode, 1)
        self.assertFalse(rows)
        self.assertFalse(self.out.exists())

    def test_initially_missing_source_restored(self):
        (self.root / 'source.txt').unlink()
        self.assert_stability(*self.run_fixture(
            "Path('source.txt').write_text('restored')"), 'FAIL', 1)

    def test_ignored_output_directory(self):
        self.out = self.root / 'build/evidence'
        self.assert_stability(*self.run_fixture(), 'PASS', 0)

    def test_relative_output_directory(self):
        self.assert_stability(*self.run_fixture(output=Path('evidence')), 'PASS', 0)

    def test_external_output_is_supported(self):
        self.out = self.root.parent / 'external evidence'
        self.assert_stability(*self.run_fixture(), 'PASS', 0)


if __name__ == '__main__':
    unittest.main()
