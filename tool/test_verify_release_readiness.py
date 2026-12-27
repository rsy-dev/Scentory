"""Failure-path checks in isolated temporary repos; no SDK/build execution."""
import hashlib
import os
import plistlib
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


class RunnerFixture:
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


class SourceStability(RunnerFixture, unittest.TestCase):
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


class SetupFailures(RunnerFixture, unittest.TestCase):
    """Setup failures suppress consumers but preserve independent probes."""

    def setUp(self):
        super().setUp()
        # Mark every relevant invocation in ignored build output. Keep the
        # original stubs, including Darwin and the actual Python inspectors.
        self.calls = self.root / 'build/setup-calls'
        self.env.update(CALLS=str(self.calls), DEPENDENCY_CODE='0',
                        GENERATION_CODE='0', VERSION_CODE='0')
        injections = {
            'flutter': '''
if [ "$*" = "--version" ]; then exit "$VERSION_CODE"; fi
if [ "$*" = "pub get --enforce-lockfile" ]; then
  echo "D30 dependency fixture exit $DEPENDENCY_CODE"
  exit "$DEPENDENCY_CODE"
fi
''',
            'dart': '''
if [ "$*" = "run build_runner build" ]; then
  echo "D30 generation fixture exit $GENERATION_CODE"
  exit "$GENERATION_CODE"
fi
''',
        }
        for name in ('flutter', 'dart', 'java', 'uname', 'xcodebuild', 'xcrun',
                     'python3', 'gradlew'):
            path = (self.root / 'android/gradlew' if name == 'gradlew'
                    else self.bin / name)
            if path.is_symlink():
                original = 'exec "' + str(path.resolve()) + '" "$@"\n'
                path.unlink()
            else:
                original = path.read_text().split('\n', 1)[1]
            marker = 'printf \'%s\\n\' "' + name + ' $*" >> "$CALLS"\n'
            self.executable(path, marker + injections.get(name, '') + original)

    def assert_row(self, rows, label, status, code):
        self.assertEqual([r for r in rows.splitlines()
                          if r.startswith(label + '\t')],
                         [f'{label}\t{status}\t{code}'], rows)

    def assert_setup_failure(self, label, code):
        artifacts = {p: p.read_bytes() for p in (self.root / 'build').rglob('*')
                     if p.is_file()}
        for earlier_code in (0, 61):
            with self.subTest(earlier_version_code=earlier_code):
                self.out = self.root.parent / ('setup-' + str(earlier_code))
                if self.calls.exists():
                    self.calls.unlink()
                result, rows = self.run_fixture(
                    DEPENDENCY_CODE=str(code if label == 'dependencies' else 0),
                    GENERATION_CODE=str(code if label == 'generation' else 0),
                    VERSION_CODE=str(earlier_code))
                self.assert_stability(result, rows, 'PASS', earlier_code or code)
                self.assert_row(rows, 'source-stability', 'PASS', 0)
                self.assert_row(rows, label, 'FAIL', code)
                self.assert_row(rows, 'flutter-version',
                                'FAIL' if earlier_code else 'PASS', earlier_code)
                command = ('flutter pub get --enforce-lockfile' if label == 'dependencies'
                           else 'dart run build_runner build')
                self.assertEqual((self.out / (label + '.command')).read_text().strip(),
                                 command)
                diagnostic = 'dependency' if label == 'dependencies' else 'generation'
                self.assertEqual((self.out / (label + '.log')).read_text(),
                                 f'D30 {diagnostic} fixture exit {code}\n')
                suppressed = ['format', 'analyze', 'tests', 'android-config',
                              'gradle-version', 'android-build', 'android-inspection',
                              'ios-build', 'ios-inspection']
                expected_calls = ['flutter --version', 'dart --version', 'uname -sm',
                                  'java -version', 'flutter pub get --enforce-lockfile',
                                  'uname -s', 'xcodebuild -version',
                                  'xcrun --sdk iphonesimulator --show-sdk-version']
                if label == 'dependencies':
                    suppressed.append('generation')
                else:
                    self.assert_row(rows, 'dependencies', 'PASS', 0)
                    self.assertEqual((self.out / 'dependencies.command').read_text().strip(),
                                     'flutter pub get --enforce-lockfile')
                    self.assertEqual((self.out / 'dependencies.log').read_text(),
                                     'D30 dependency fixture exit 0\n')
                    expected_calls.insert(5, 'dart run build_runner build')
                for skipped in suppressed:
                    self.assertFalse(any(r.startswith(skipped + '\t')
                                         for r in rows.splitlines()), rows)
                    for suffix in ('.command', '.log'):
                        self.assertFalse((self.out / (skipped + suffix)).exists())
                for blocked in ('source-checks', 'android-artifacts', 'ios-artifacts'):
                    self.assert_row(rows, blocked, 'BLOCKED', 127)
                for probe in ('dart-version', 'host', 'java-version',
                              'xcode-version', 'simulator-sdk'):
                    self.assert_row(rows, probe, 'PASS', 0)
                    self.assertTrue((self.out / (probe + '.command')).is_file())
                    self.assertTrue((self.out / (probe + '.log')).is_file())
                calls = self.calls.read_text().splitlines()
                self.assertEqual([c for c in calls if not c.startswith('python3 ')],
                                 expected_calls)
                # Inline inspectors use `python3 - <root>`; snapshot helpers do not.
                self.assertNotIn('python3 - ' + str(self.root), calls)
                for artifact, contents in artifacts.items():
                    self.assertEqual(artifact.read_bytes(), contents)

    def test_dependency_failure_suppresses_consumers(self):
        self.assert_setup_failure('dependencies', 47)

    def test_generation_failure_suppresses_consumers(self):
        self.assert_setup_failure('generation', 53)


class IosToolchainGates(RunnerFixture, unittest.TestCase):
    """Isolate short-circuit gates with valid, pre-existing fictional artifacts."""

    def setUp(self):
        super().setUp()
        self.calls = self.root / 'build/toolchain-calls'
        self.env.update(CALLS=str(self.calls), GATE_HOST='Darwin',
                        XCODE_CODE='0', SDK_CODE='0')
        replacements = {
            'uname': '''
if [ "$*" = -sm ]; then echo 'D31 host fixture'; exit 0; fi
if [ "$*" = -s ]; then echo "$GATE_HOST"; exit 0; fi
exit 89
''',
            'xcodebuild': '''
if [ "$*" != -version ]; then exit 89; fi
echo "D31 Xcode fixture exit $XCODE_CODE"
exit "$XCODE_CODE"
''',
            'xcrun': '''
if [ "$*" != "--sdk iphonesimulator --show-sdk-version" ]; then exit 89; fi
echo "D31 SDK fixture exit $SDK_CODE"
exit "$SDK_CODE"
''',
            'dart': '''
if [ "$1" = format ]; then
  echo "D31 format fixture exit $FORMAT_CODE"
  exit "$FORMAT_CODE"
fi
exit 0
''',
        }
        for name in ('flutter', 'dart', 'java', 'uname', 'xcodebuild', 'xcrun',
                     'python3', 'gradlew'):
            path = (self.root / 'android/gradlew' if name == 'gradlew'
                    else self.bin / name)
            if path.is_symlink():
                original = 'exec "' + str(path.resolve()) + '" "$@"\n'
                path.unlink()
            else:
                original = path.read_text().split('\n', 1)[1]
            marker = 'printf \'%s\\n\' "' + name + ' $*" >> "$CALLS"\n'
            if name == 'python3':
                # Python -c contains newlines; record only inline inspector calls.
                marker = 'if [ "$1" = - ]; then ' + marker + 'fi\n'
            self.executable(path, marker + replacements.get(name, original))

    def assert_row(self, rows, label, status, code):
        self.assertEqual([r for r in rows.splitlines()
                          if r.startswith(label + '\t')],
                         [f'{label}\t{status}\t{code}'], rows)

    def exercise_gate(self, case, earlier_code=0):
        self.out = self.root.parent / (case + '-' + str(earlier_code))
        if self.calls.exists():
            self.calls.unlink()
        bundle = self.root / 'build/ios/iphonesimulator/Runner.app'
        before = {p.relative_to(bundle): p.read_bytes()
                  for p in bundle.rglob('*') if p.is_file()}
        result, rows = self.run_fixture(
            GATE_HOST='Linux' if case == 'linux' else 'Darwin',
            XCODE_CODE='67' if case == 'xcode' else '0',
            SDK_CODE='71' if case == 'sdk' else '0',
            FORMAT_CODE=str(earlier_code))
        expected_code = {'linux': 127, 'missing': 127, 'xcode': 67,
                         'sdk': 71, 'success': 0}[case]
        self.assert_stability(result, rows, 'PASS', earlier_code or expected_code)
        for label in ('source-inventory', 'source-stability', 'flutter-version',
                      'dart-version', 'host', 'java-version', 'dependencies',
                      'generation', 'analyze', 'tests', 'android-config',
                      'gradle-version', 'android-build', 'android-inspection'):
            self.assert_row(rows, label, 'PASS', 0)
        self.assert_row(rows, 'format', 'FAIL' if earlier_code else 'PASS', earlier_code)
        self.assertEqual((self.out / 'format.command').read_text().strip(),
                         'dart format --output=none --set-exit-if-changed lib test')
        self.assertEqual((self.out / 'format.log').read_text(),
                         f'D31 format fixture exit {earlier_code}\n')
        expected_calls = [
            'flutter --version', 'dart --version', 'uname -sm', 'java -version',
            'flutter pub get --enforce-lockfile', 'dart run build_runner build',
            'dart format --output=none --set-exit-if-changed lib test',
            'flutter analyze --no-pub', 'flutter test --no-pub',
            'flutter build apk --debug --config-only --no-pub',
            'gradlew --version', 'gradlew assembleDebug processReleaseMainManifest',
            'uname -s',
        ]
        suppressed = ['ios-artifacts']
        for label, command, diagnostic, reached, code in (
            ('xcode-version', 'xcodebuild -version', 'Xcode',
             case in ('xcode', 'sdk', 'success'), 67 if case == 'xcode' else 0),
            ('simulator-sdk', 'xcrun --sdk iphonesimulator --show-sdk-version', 'SDK',
             case in ('sdk', 'success'), 71 if case == 'sdk' else 0),
        ):
            if reached:
                expected_calls.append(command)
                self.assert_row(rows, label, 'FAIL' if code else 'PASS', code)
                self.assertEqual((self.out / (label + '.command')).read_text().strip(),
                                 command)
                self.assertEqual((self.out / (label + '.log')).read_text(),
                                 f'D31 {diagnostic} fixture exit {code}\n')
            else:
                suppressed.append(label)
        if case == 'success':
            suppressed.append('ios-toolchain')
            for label in ('ios-build', 'ios-inspection'):
                self.assert_row(rows, label, 'PASS', 0)
                for suffix in ('.command', '.log'):
                    self.assertTrue((self.out / (label + suffix)).is_file())
            expected_calls.append('flutter build ios --simulator --debug --no-codesign --no-pub')
        else:
            self.assert_row(rows, 'ios-toolchain', 'BLOCKED', 127)
            suppressed.extend(('ios-build', 'ios-inspection'))
        for label in suppressed:
            self.assertFalse(any(r.startswith(label + '\t') for r in rows.splitlines()), rows)
            for suffix in ('.command', '.log'):
                self.assertFalse((self.out / (label + suffix)).exists())
        calls = self.calls.read_text().splitlines()
        self.assertEqual([c for c in calls if not c.startswith('python3 ')], expected_calls)
        # Both inline inspectors use this invocation; only Android runs when blocked.
        self.assertEqual(calls.count('python3 - ' + str(self.root)),
                         2 if case == 'success' else 1)
        self.assertEqual((self.out / 'host.command').read_text().strip(), 'uname -sm')
        self.assertEqual((self.out / 'host.log').read_text(), 'D31 host fixture\n')
        self.assertEqual({p.relative_to(bundle): p.read_bytes()
                          for p in bundle.rglob('*') if p.is_file()}, before)

    def repeat_gate(self, case):
        for earlier_code in (0, 23):
            with self.subTest(format_code=earlier_code):
                self.exercise_gate(case, earlier_code)

    def test_non_darwin_suppresses_ios(self):
        self.repeat_gate('linux')

    def test_missing_xcode_suppresses_ios(self):
        (self.bin / 'xcodebuild').unlink()
        self.repeat_gate('missing')

    def test_xcode_version_failure_suppresses_ios(self):
        self.repeat_gate('xcode')

    def test_simulator_sdk_failure_suppresses_ios(self):
        self.repeat_gate('sdk')

    def test_successful_darwin_control(self):
        self.exercise_gate('success')


class ArtifactInspection(RunnerFixture, unittest.TestCase):
    """Exercise actual inline inspectors with fictional bytes and no SDKs."""

    def setUp(self):
        super().setUp()
        self.manifest = self.root / 'build/app/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml'
        self.apk = self.root / 'build/app/outputs/apk/debug/app-debug.apk'
        self.bundle = self.root / 'build/ios/iphonesimulator/Runner.app'
        self.info = self.bundle / 'Info.plist'
        self.privacy = self.bundle / 'PrivacyInfo.xcprivacy'
        self.original_manifest = self.manifest.read_text()
        self.original_info = plistlib.loads(self.info.read_bytes())
        self.run_number = 0

    def inspect(self, expected_code=0, **env):
        # Separate evidence per subcase, outside the source inventory.
        self.run_number += 1
        self.out = self.root.parent / ('inspection-' + str(self.run_number))
        result, rows = self.run_fixture(**env)
        self.assert_stability(result, rows, 'PASS', expected_code)
        return rows

    def assert_row(self, rows, label, status, code):
        matching = [r for r in rows.splitlines() if r.startswith(label + '\t')]
        self.assertEqual(matching, [f'{label}\t{status}\t{code}'], rows)

    def assert_inspection_failure(self, platform, reason, expected_code=1, **env):
        rows = self.inspect(expected_code, **env)
        label = platform + '-inspection'
        self.assert_row(rows, label, 'FAIL', 1)
        self.assertIn(reason, (self.out / (label + '.log')).read_text())
        self.assertTrue((self.out / (label + '.command')).is_file())
        other = 'ios' if platform == 'android' else 'android'
        self.assert_row(rows, other + '-inspection', 'PASS', 0)
        return rows

    def test_valid_artifact_hashes_fields_and_declarations(self):
        rows = self.inspect()
        for label in ('dependencies', 'generation', 'format', 'analyze', 'tests',
                      'android-inspection', 'ios-inspection'):
            self.assert_row(rows, label, 'PASS', 0)
        android = (self.out / 'android-inspection.log').read_text()
        for artifact in (self.manifest, self.apk):
            digest = hashlib.sha256(artifact.read_bytes()).hexdigest()
            self.assertIn(f'{artifact.relative_to(self.root)} sha256={digest}', android)
        self.assertIn('minSdkVersion 24\n', android)
        self.assertIn('targetSdkVersion 35\n', android)
        ios = (self.out / 'ios-inspection.log').read_text()
        # This fixture contains exactly these two files; compute the expected
        # inventory independently rather than copying the inspector's traversal.
        lines = [hashlib.sha256(p.read_bytes()).hexdigest() + '  ' + p.name + '\n'
                 for p in (self.info, self.privacy)]
        expected = hashlib.sha256(''.join(lines).encode()).hexdigest()
        for line in lines:
            self.assertIn(line, ios)
        self.assertIn('bundle-file-inventory-sha256 ' + expected, ios)
        for key, value in self.original_info.items():
            self.assertIn(f'{key} {value}\n', ios)
        self.assertIn('DECLARATION PrivacyInfo.xcprivacy {}', ios)
        self.assertIn('not a signed release audit', android)
        self.assertIn('native behavior and signed-archive aggregate review NOT VERIFIED', ios)

    def test_android_missing_artifacts(self):
        for artifact in (self.apk, self.manifest):
            with self.subTest(artifact=artifact.name):
                original = artifact.read_bytes()
                artifact.unlink()
                try:
                    self.assert_inspection_failure('android', 'FileNotFoundError')
                finally:
                    artifact.write_bytes(original)

    def test_android_malformed_manifest(self):
        self.manifest.write_text('<manifest')
        self.assert_inspection_failure('android', 'ParseError')

    def test_android_missing_uses_sdk(self):
        self.manifest.write_text('<manifest/>')
        self.assert_inspection_failure('android', 'missing resolved uses-sdk')

    def test_android_unresolved_sdk_fields(self):
        for field, original in (('minSdkVersion', '24'), ('targetSdkVersion', '35')):
            for value in (None, 'unknown'):
                with self.subTest(field=field, value=value):
                    old = f'android:{field}="{original}"'
                    new = '' if value is None else f'android:{field}="{value}"'
                    self.manifest.write_text(self.original_manifest.replace(old, new))
                    self.assert_inspection_failure('android', 'unresolved ' + field)

    def test_android_flagged_permissions(self):
        for permission in ('android.permission.INTERNET',
                           'com.google.android.gms.permission.AD_ID',
                           'com.android.vending.BILLING'):
            with self.subTest(permission=permission):
                self.manifest.write_text(self.original_manifest.replace(
                    '</manifest>', f'<uses-permission android:name="{permission}"/></manifest>'))
                self.assert_inspection_failure('android', 'INVESTIGATE unexpected release permissions')
                self.assertIn(permission, (self.out / 'android-inspection.log').read_text())

    def test_ios_missing_info(self):
        self.info.unlink()
        self.assert_inspection_failure('ios', 'FileNotFoundError')

    def test_ios_malformed_info(self):
        self.info.write_bytes(b'fictional malformed plist')
        self.assert_inspection_failure('ios', 'InvalidFileException')

    def test_ios_missing_required_info_keys(self):
        for key in ('MinimumOSVersion', 'DTSDKName', 'DTXcode', 'CFBundleIdentifier'):
            with self.subTest(key=key):
                info = dict(self.original_info)
                del info[key]
                self.info.write_bytes(plistlib.dumps(info))
                self.assert_inspection_failure('ios', 'missing ' + key)

    def test_ios_missing_privacy_manifests(self):
        self.privacy.unlink()
        self.assert_inspection_failure('ios', 'no privacy manifests found')

    def test_ios_malformed_privacy_manifest(self):
        self.privacy.write_bytes(b'fictional malformed privacy plist')
        self.assert_inspection_failure('ios', 'InvalidFileException')

    def test_unreadable_artifacts(self):
        # Inject PermissionError only for the selected read inside an actual
        # inspector. No chmod assumption, source-capture change or SDK call.
        shim = self.bin / 'inspection_io.py'
        shim.write_text('''import os, pathlib, sys
if len(sys.argv) == 3 and sys.argv[1] == '-':
    source = sys.stdin.read()
    selected = os.environ.get('UNREADABLE_ARTIFACT')
    original = pathlib.Path.read_bytes
    def read_bytes(path):
        if str(path) == selected:
            raise PermissionError('D29 fixture read denied')
        return original(path)
    pathlib.Path.read_bytes = read_bytes
    sys.argv = sys.argv[1:]
    exec(compile(source, '<stdin>', 'exec'), {'__name__': '__main__'})
else:
    os.execv(sys.executable, [sys.executable] + sys.argv[1:])
''')
        (self.bin / 'python3').unlink()
        self.executable(self.bin / 'python3', 'exec "$REAL_PYTHON" "$IO_SHIM" "$@"')
        for platform, artifact in (('android', self.apk), ('ios', self.info)):
            with self.subTest(platform=platform):
                self.assert_inspection_failure(
                    platform, 'PermissionError: D29 fixture read denied',
                    REAL_PYTHON=shutil.which('python3'), IO_SHIM=str(shim),
                    UNREADABLE_ARTIFACT=str(artifact))

    def test_failed_android_build_does_not_inspect_existing_artifacts(self):
        self.executable(self.root / 'android/gradlew', '''
if [ "$1" = --version ]; then exit 0; fi
exit 41
''')
        rows = self.inspect(41)
        self.assert_row(rows, 'android-build', 'FAIL', 41)
        self.assert_row(rows, 'android-artifacts', 'BLOCKED', 41)
        self.assertNotIn('android-inspection\t', rows)
        self.assertFalse((self.out / 'android-inspection.command').exists())
        self.assertFalse((self.out / 'android-inspection.log').exists())
        self.assertTrue(self.apk.is_file())
        self.assertTrue(self.manifest.is_file())
        self.assert_row(rows, 'tests', 'PASS', 0)
        self.assert_row(rows, 'ios-inspection', 'PASS', 0)

    def test_failed_ios_build_does_not_inspect_existing_artifacts(self):
        self.executable(self.bin / 'flutter', '''
if [ "$1" = build ] && [ "$2" = ios ]; then exit 43; fi
exit 0
''')
        rows = self.inspect(43)
        self.assert_row(rows, 'ios-build', 'FAIL', 43)
        self.assert_row(rows, 'ios-artifacts', 'BLOCKED', 127)
        self.assertNotIn('ios-inspection\t', rows)
        self.assertFalse((self.out / 'ios-inspection.command').exists())
        self.assertFalse((self.out / 'ios-inspection.log').exists())
        self.assertTrue(self.info.is_file())
        self.assertTrue(self.privacy.is_file())
        self.assert_row(rows, 'tests', 'PASS', 0)
        self.assert_row(rows, 'android-inspection', 'PASS', 0)

    def test_earlier_failure_survives_each_inspection_failure(self):
        for platform, artifact in (('android', self.apk), ('ios', self.info)):
            with self.subTest(platform=platform):
                original = artifact.read_bytes()
                artifact.unlink()
                try:
                    rows = self.assert_inspection_failure(
                        platform, 'FileNotFoundError', expected_code=23, FORMAT_CODE='23')
                    self.assert_row(rows, 'format', 'FAIL', 23)
                    self.assert_row(rows, 'analyze', 'PASS', 0)
                    self.assert_row(rows, 'tests', 'PASS', 0)
                finally:
                    artifact.write_bytes(original)


if __name__ == '__main__':
    unittest.main()
