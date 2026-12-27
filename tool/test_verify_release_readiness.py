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
APK = 'build/app/outputs/apk/debug/app-debug.apk'
MANIFEST = 'build/app/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml'



class RunnerFailures(unittest.TestCase):
    def exercise(self, missing_flutter=False, gradle_failure=False):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp).resolve()
            (root / 'tool').mkdir()
            (root / '.gitignore').write_text('build/\n')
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
        self.executable(self.root / 'android/gradlew', """
if [ "$*" = --version ]; then exit "${GRADLE_VERSION_CODE:-0}"; fi
if [ "$*" != "assembleDebug processReleaseMainManifest" ]; then exit 89; fi
python3 -c '
import os
from pathlib import Path
root = Path.cwd().parent
paths = [root / os.environ[key] for key in ("APK_PATH", "MANIFEST_PATH")]
assert all(not os.path.lexists(p) for p in paths), "old Android output at build entry"
for path, key in zip(paths, ("APK_HEX", "MANIFEST_HEX")):
    contents = os.environ[key]
    if contents != "absent":
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(bytes.fromhex(contents))
' || exit $?
exit "${ANDROID_BUILD_CODE:-0}"
""")
        for name in ('dirname', 'mkdir', 'date', 'tee', 'python3'):
            (self.bin / name).symlink_to(shutil.which(name))
        self.executable(self.bin / 'git', '''
if [ "$1" = -C ]; then cd "$2" || exit $?; shift 2; fi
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
        # Pre-existing sentinels must be removed before the exact Android build
        # stub regenerates fictional bytes. iOS remains an inspection fixture.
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
                        MUTATION='pass', FORMAT_CODE='0',
                        APK_PATH=APK, MANIFEST_PATH=MANIFEST,
                        APK_HEX=apk.read_bytes().hex(),
                        MANIFEST_HEX=manifest.read_bytes().hex())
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
                              'gradle-version', 'android-artifact-preparation',
                              'android-build', 'android-inspection', 'ios-build', 'ios-inspection']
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
                      'gradle-version', 'android-artifact-preparation',
                      'android-build', 'android-inspection'):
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
        # Preserve the inspector-negative cases, but inject their desired bytes
        # (or absence) during the build, after preparation removes the sentinels.
        for key, path in (('APK_HEX', self.apk), ('MANIFEST_HEX', self.manifest)):
            env.setdefault(key, path.read_bytes().hex() if path.exists() else 'absent')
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
        rows = self.inspect(41, ANDROID_BUILD_CODE='41')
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


class AndroidRegeneration(RunnerFixture, unittest.TestCase):
    """Deterministic regeneration and preparation faults; no real SDK commands."""

    def setUp(self):
        super().setUp()
        self.apk, self.manifest = self.root / APK, self.root / MANIFEST
        self.calls = self.root / 'build/d32-calls'
        self.env.update(CALLS=str(self.calls), PREP_FAULT='', CONFIG_CODE='0')
        (self.root / 'build/unrelated').write_bytes(b'preserve unrelated output')
        self.protected = {p: p.read_bytes() for p in (self.root / 'build').rglob('*')
                          if p.is_file() and p not in (self.apk, self.manifest)}
        self.serial = 0
        for name in ('gradlew', 'flutter'):
            path = self.root / 'android/gradlew' if name == 'gradlew' else self.bin / name
            original = path.read_text().split('\n', 1)[1]
            marker = '''
case "$*" in
  --version) echo gradle-version >> "$CALLS" ;;
  'assembleDebug processReleaseMainManifest') echo android-build >> "$CALLS" ;;
esac
''' if name == 'gradlew' else '''
if [ "$*" = 'build apk --debug --config-only --no-pub' ]; then
  echo android-config >> "$CALLS"
  exit "$CONFIG_CODE"
fi
if [ "$*" = 'build ios --simulator --debug --no-codesign --no-pub' ]; then
  echo ios-build >> "$CALLS"
fi
'''
            self.executable(path, marker + original)
        git_stub = self.bin / 'git'
        self.executable(git_stub, '''
if [ "$PREP_FAULT" = prerequisite ] && [ "$3" = check-ignore ]; then exit 127; fi
''' + git_stub.read_text().split('\n', 1)[1])
        # Inject only inside preparation, after normal source captures; the
        # real inline code still performs validation, deletion and verification.
        shim = self.bin / 'preparation_io.py'
        shim.write_text('''import os, pathlib, sys
args = sys.argv[1:]
if args and args[0] == '-':
    source = sys.stdin.read()
    label = None
    if len(args) == 4 and args[3] == 'android-artifact-preparation':
        label = 'android-artifact-preparation'
        mode = os.environ.get('PREP_FAULT')
        original_unlink, original_lstat = pathlib.Path.unlink, pathlib.Path.lstat
        removed = []
        def unlink(path, *a, **kw):
            if mode == 'remove-first' or (mode == 'remove-second' and removed):
                raise PermissionError('D32 injected unlink failure')
            result = original_unlink(path, *a, **kw)
            removed.append(str(path))
            return result
        def lstat(path, *a, **kw):
            if removed and str(path) in removed:
                if mode == 'verify-error':
                    raise PermissionError('D32 injected verification failure')
                if mode == 'verify-present':
                    return original_lstat(pathlib.Path(args[1]) / 'build/unrelated')
            return original_lstat(path, *a, **kw)
        pathlib.Path.unlink, pathlib.Path.lstat = unlink, lstat
    elif len(args) == 2:
        label = 'android-inspection' if 'merged_manifest' in source else 'ios-inspection'
    if label:
        with open(os.environ['CALLS'], 'a') as stream:
            stream.write(label + '\\n')
    sys.argv = args
    exec(compile(source, '<stdin>', 'exec'), {'__name__': '__main__'})
else:
    os.execv(sys.executable, [sys.executable] + args)
''')
        (self.bin / 'python3').unlink()
        self.executable(self.bin / 'python3', 'exec "$REAL_PYTHON" "$PREP_SHIM" "$@"')
        self.env.update(REAL_PYTHON=shutil.which('python3'), PREP_SHIM=str(shim))

    def exercise(self, preparation=0, inspection=0, build=0, version=0,
                 earlier=0, config=0, output=None, **env):
        self.serial += 1
        self.out = output or self.root.parent / ('regeneration-' + str(self.serial))
        if self.calls.exists():
            self.calls.unlink()
        result, rows = self.run_fixture(
            FORMAT_CODE=str(earlier), GRADLE_VERSION_CODE=str(version),
            ANDROID_BUILD_CODE=str(build), CONFIG_CODE=str(config), **env)
        code = earlier or config or version or preparation or build or inspection
        self.assert_stability(result, rows, 'PASS', code)
        expected = [('source-inventory', 'PASS', 0)]
        for label in ('flutter-version', 'dart-version', 'host', 'java-version',
                      'dependencies', 'generation', 'format', 'analyze', 'tests',
                      'android-config'):
            value = earlier if label == 'format' else config if label == 'android-config' else 0
            expected.append((label, 'FAIL' if value else 'PASS', value))
        markers = ['android-config']
        if not config:
            expected.extend([('gradle-version', 'FAIL' if version else 'PASS', version),
                             ('android-artifact-preparation',
                              'BLOCKED' if preparation == 127 else 'FAIL' if preparation else 'PASS',
                              preparation)])
            markers.extend(('gradle-version', 'android-artifact-preparation'))
            if not preparation:
                expected.append(('android-build', 'FAIL' if build else 'PASS', build))
                markers.append('android-build')
                if not build:
                    expected.append(('android-inspection', 'FAIL' if inspection else 'PASS', inspection))
                    markers.append('android-inspection')
            if preparation or build:
                expected.append(('android-artifacts', 'BLOCKED', preparation or build))
        else:
            expected.append(('android-artifacts', 'BLOCKED', 127))
        expected.extend((label, 'PASS', 0) for label in (
            'xcode-version', 'simulator-sdk', 'ios-build', 'ios-inspection', 'source-stability'))
        markers.extend(('ios-build', 'ios-inspection'))
        self.assertEqual(rows.splitlines(), ['check\tstatus\texit_code'] +
                         ['\t'.join(map(str, row)) for row in expected])
        self.assertEqual(self.calls.read_text().splitlines(), markers)
        for label in ('android-config', 'gradle-version', 'android-artifact-preparation',
                      'android-build', 'android-inspection', 'ios-build', 'ios-inspection'):
            for suffix in ('.command', '.log'):
                self.assertEqual((self.out / (label + suffix)).is_file(), label in markers)
        if not config:
            self.assertEqual((self.out / 'android-artifact-preparation.command').read_text().strip(),
                             'prepare_android_artifacts')
        if not config and not preparation:
            log = (self.out / 'android-artifact-preparation.log').read_text()
            self.assertEqual(log.splitlines(), [
                'Removal completed or already absent: ' + APK,
                'Removal completed or already absent: ' + MANIFEST,
                APK + ' ABSENT', MANIFEST + ' ABSENT'])
            self.assertEqual((self.out / 'android-build.command').read_text().strip(),
                             './gradlew assembleDebug processReleaseMainManifest')
        for path, contents in self.protected.items():
            self.assertEqual(path.read_bytes(), contents)
        return rows

    def assert_absent(self, *paths):
        for path in paths or (self.apk, self.manifest):
            self.assertFalse(os.path.lexists(path), str(path))

    def test_regenerated_outputs_and_identical_bytes(self):
        # One control changes bytes; the other deliberately regenerates the
        # exact old bytes. Neither depends on timestamps or changed digests.
        for identical in (False, True):
            with self.subTest(identical=identical):
                old = {p: p.read_bytes() for p in (self.apk, self.manifest)}
                apk_bytes = old[self.apk] if identical else b'new fictional APK'
                self.exercise(APK_HEX=apk_bytes.hex())
                for path in (self.apk, self.manifest):
                    expected = apk_bytes if path == self.apk else old[path]
                    self.assertEqual(path.read_bytes(), expected)
                    digest = hashlib.sha256(expected).hexdigest()
                    self.assertIn(f'{path.relative_to(self.root)} sha256={digest}',
                                  (self.out / 'android-inspection.log').read_text())

    def test_successful_noop_rejects_old_outputs_and_preserves_earlier_failure(self):
        for earlier in (0, 23):
            with self.subTest(earlier=earlier):
                self.apk.write_bytes(bytes.fromhex(self.env['APK_HEX'])
                                     if self.env['APK_HEX'] != 'absent' else b'fixture only')
                self.manifest.write_text('<manifest/>')
                self.exercise(inspection=1, earlier=earlier, APK_HEX='absent', MANIFEST_HEX='absent')
                self.assert_absent()
                self.assertIn('FileNotFoundError', (self.out / 'android-inspection.log').read_text())

    def test_partial_regeneration(self):
        originals = dict(APK_HEX=self.env['APK_HEX'], MANIFEST_HEX=self.env['MANIFEST_HEX'])
        for missing in ('APK_HEX', 'MANIFEST_HEX'):
            with self.subTest(missing=missing):
                self.exercise(inspection=1, **dict(originals, **{missing: 'absent'}))
                self.assert_absent(self.apk if missing == 'APK_HEX' else self.manifest)
                self.assertTrue((self.manifest if missing == 'APK_HEX' else self.apk).is_file())

    def test_initially_absent_leaves_and_parents(self):
        originals = dict(APK_HEX=self.env['APK_HEX'], MANIFEST_HEX=self.env['MANIFEST_HEX'])
        for parents in (False, True):
            for noop in (False, True):
                with self.subTest(parents=parents, noop=noop):
                    for path in (self.apk, self.manifest):
                        if path.exists():
                            path.unlink()
                        if parents:
                            parent = path.parent
                            while parent != self.root / 'build':
                                if parent.exists():
                                    try:
                                        parent.rmdir()
                                    except OSError:
                                        break
                                parent = parent.parent
                    self.exercise(inspection=1 if noop else 0,
                                  **(dict(APK_HEX='absent', MANIFEST_HEX='absent') if noop else originals))
                    if noop:
                        self.assert_absent()
                    else:
                        self.assertTrue(self.apk.is_file())
                        self.assertTrue(self.manifest.is_file())

    def assert_rejected(self, **kwargs):
        def identity(path):
            if path.is_symlink():
                return ('link', os.readlink(path))
            if not path.exists():
                return ('absent',)
            if path.is_file():
                return ('file', path.read_bytes())
            return ('other', path.lstat().st_mode)
        before = [identity(p) for p in (self.apk, self.manifest)]
        self.exercise(preparation=1, **kwargs)
        self.assertEqual([identity(p) for p in (self.apk, self.manifest)], before)
        self.assertIn('unsafe-path rejection; neither leaf removed',
                      (self.out / 'android-artifact-preparation.log').read_text())

    def test_symlink_leaves_including_dangling(self):
        external = self.root.parent / 'external-file'
        external.write_bytes(b'external untouched')
        for path in (self.apk, self.manifest):
            original = path.read_bytes()
            for dangling in (False, True):
                with self.subTest(path=path.name, dangling=dangling):
                    path.unlink()
                    path.symlink_to(external.with_name('absent') if dangling else external)
                    self.assert_rejected()
                    self.assertEqual(external.read_bytes(), b'external untouched')
                    path.unlink()
                    path.write_bytes(original)

    def test_symlink_ancestors_including_dangling(self):
        for path in (self.apk, self.manifest):
            parent = path.parent
            backup = self.root.parent / (path.name + '-parent')
            parent.rename(backup)
            try:
                for dangling in (False, True):
                    with self.subTest(path=path.name, dangling=dangling):
                        parent.symlink_to(backup.with_name('absent-parent') if dangling else backup,
                                          target_is_directory=True)
                        try:
                            saved = (backup / path.name).read_bytes()
                            self.assert_rejected()
                            self.assertEqual((backup / path.name).read_bytes(), saved)
                        finally:
                            parent.unlink()
            finally:
                backup.rename(parent)

    def test_directory_and_special_leaves(self):
        for path in (self.apk, self.manifest):
            original = path.read_bytes()
            for special in (False, True):
                with self.subTest(path=path.name, special=special):
                    path.unlink()
                    if special:
                        os.mkfifo(path)
                    else:
                        path.mkdir()
                        (path / 'preserve').write_text('untouched')
                    self.assert_rejected()
                    if special:
                        path.unlink()
                    else:
                        self.assertEqual((path / 'preserve').read_text(), 'untouched')
                        (path / 'preserve').unlink()
                        path.rmdir()
                    path.write_bytes(original)

    def test_non_directory_ancestor(self):
        parent = self.manifest.parent
        backup = self.root.parent / 'manifest-parent'
        parent.rename(backup)
        parent.write_text('ancestor sentinel')
        # Path.exists may raise ENOTDIR on some Python versions; directly
        # assert the unaffected first leaf and unsafe-step diagnostic here.
        apk = self.apk.read_bytes()
        self.exercise(preparation=1)
        self.assertEqual(self.apk.read_bytes(), apk)
        self.assertEqual(parent.read_text(), 'ancestor sentinel')
        self.assertTrue((backup / self.manifest.name).is_file())
        self.assertIn('unsafe-path rejection', (self.out / 'android-artifact-preparation.log').read_text())

    def test_tracked_targets_and_overlaps(self):
        # Separate temporary fixtures for Git index shapes; no reset/cleanup of
        # a user's index, and both prevalidation targets remain untouched.
        for shape in ('apk', 'manifest', 'ancestor', 'descendant'):
            with self.subTest(shape=shape):
                fixture = AndroidRegeneration(methodName='test_tracked_targets_and_overlaps')
                fixture.setUp()
                try:
                    target = fixture.manifest
                    if shape == 'apk':
                        target = fixture.apk
                    elif shape == 'ancestor':
                        target.unlink()
                        target.parent.rmdir()
                        target = target.parent
                        target.write_text('tracked ancestor')
                    elif shape == 'descendant':
                        target.unlink()
                        target.mkdir()
                        target = target / 'tracked-child'
                        target.write_text('tracked descendant')
                    fixture.git('add', '-f', str(target))
                    fixture.git('commit', '-qm', 'tracked overlap fixture')
                    fixture.assert_rejected()
                finally:
                    fixture.doCleanups()

    def test_git_metadata_overlap(self):
        # A valid nonstandard repository can keep its Git directory under an
        # ignored build parent. Never remove a leaf inside that metadata.
        original = self.manifest.read_bytes()
        self.manifest.unlink()
        self.manifest.parent.rmdir()
        (self.root / '.git').rename(self.manifest.parent)
        (self.root / '.git').write_text('gitdir: ' + str(self.manifest.parent) + '\n')
        self.manifest.write_bytes(original)
        metadata = {p.relative_to(self.manifest.parent): p.read_bytes()
                    for p in self.manifest.parent.rglob('*') if p.is_file()}
        self.assert_rejected()
        self.assertEqual({p.relative_to(self.manifest.parent): p.read_bytes()
                          for p in self.manifest.parent.rglob('*') if p.is_file()}, metadata)

    def test_not_ignored_output_is_rejected(self):
        (self.root / '.gitignore').write_text('build/ios/\nbuild/unrelated\nbuild/d32-calls\n')
        self.assert_rejected()

    def test_evidence_overlap(self):
        self.manifest.unlink()
        self.manifest.parent.rmdir()
        self.assert_rejected(output=self.manifest.parent)
        self.assert_absent(self.manifest)

    def test_prerequisite_unavailable(self):
        before = [p.read_bytes() for p in (self.apk, self.manifest)]
        self.exercise(preparation=127, PREP_FAULT='prerequisite')
        self.assertEqual([p.read_bytes() for p in (self.apk, self.manifest)], before)
        self.assertEqual((self.out / 'android-artifact-preparation.log').read_text(),
                         'Android preparation prerequisite unavailable.\n')

    def test_removal_and_absence_verification_failures(self):
        originals = {p: p.read_bytes() for p in (self.apk, self.manifest)}
        for fault in ('remove-first', 'remove-second', 'verify-error', 'verify-present'):
            for earlier in (0, 23):
                with self.subTest(fault=fault, earlier=earlier):
                    for path, contents in originals.items():
                        path.write_bytes(contents)
                    self.exercise(preparation=1, earlier=earlier, PREP_FAULT=fault)
                    diagnostic = 'removal failure' if fault.startswith('remove') else 'inability to verify absence'
                    self.assertIn(diagnostic, (self.out / 'android-artifact-preparation.log').read_text())
                    for index, path in enumerate((self.apk, self.manifest)):
                        retained = fault == 'remove-first' or (fault == 'remove-second' and index == 1)
                        if retained:
                            self.assertEqual(path.read_bytes(), originals[path])
                        else:
                            self.assert_absent(path)

    def test_version_and_build_failures_preserve_first_error(self):
        self.exercise(version=31)
        self.exercise(build=41)
        self.assertTrue(self.apk.is_file())
        self.assertTrue(self.manifest.is_file())

    def test_config_failure_does_not_prepare_or_delete(self):
        before = [p.read_bytes() for p in (self.apk, self.manifest)]
        self.exercise(config=42)
        self.assertEqual([p.read_bytes() for p in (self.apk, self.manifest)], before)

    def test_repeated_invocation_isolates_evidence(self):
        self.exercise()
        first = self.out
        evidence = {p.name: p.read_bytes() for p in first.iterdir() if p.is_file()}
        self.exercise(inspection=1, APK_HEX='absent', MANIFEST_HEX='absent')
        self.assert_absent()
        self.assertNotEqual(first, self.out)
        self.assertEqual({p.name: p.read_bytes() for p in first.iterdir() if p.is_file()}, evidence)
        # Existing evidence is rejected before any step, preserving both runs.
        second = {p.name: p.read_bytes() for p in self.out.iterdir() if p.is_file()}
        calls = self.calls.read_bytes()
        result, _ = self.run_fixture(output=first)
        self.assertEqual(result.returncode, 1)
        self.assertIn('Rejected ambiguous evidence output path', result.stderr)
        self.assertEqual(self.calls.read_bytes(), calls)
        self.assertEqual({p.name: p.read_bytes() for p in first.iterdir() if p.is_file()}, evidence)
        self.assertEqual({p.name: p.read_bytes() for p in self.out.iterdir() if p.is_file()}, second)


if __name__ == '__main__':
    unittest.main()
