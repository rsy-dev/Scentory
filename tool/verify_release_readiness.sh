#!/bin/bash
# Local engineering checks only; no release signing, upload or global configuration.
set -u
set -o pipefail
umask 077
cd "$(dirname "$0")/.." || exit 1
root=$(pwd -P) || exit 1
cd "$root" || exit 1
out=${1:-"$root/build/release-readiness/$(date -u +%Y%m%dT%H%M%SZ)-$$"}
# Validate before creating anything: never hide source or follow output aliases.
# Python is already a runner prerequisite; no additional dependency is needed.
command -v python3 >/dev/null 2>&1 || exit 127
command -v git >/dev/null 2>&1 || exit 127
python3 - "$root" "$out" <<'PY_OUTPUT' || exit 1
import os, pathlib, subprocess, sys
try:
    root = pathlib.Path(sys.argv[1]).resolve()
    raw = pathlib.Path(sys.argv[2])
    if ".." in raw.parts or any(part.lower() == ".git" for part in raw.parts):
        raise ValueError("parent traversal")
    out = pathlib.Path(os.path.abspath(raw))
    for path in (out, *out.parents):
        if path.is_symlink():
            raise ValueError("symlink output component")
    if out == root or out in root.parents or out.exists():
        raise ValueError("existing output or source ancestor")
    git_dirs = [pathlib.Path(subprocess.check_output(
        ["git", "rev-parse", "--path-format=absolute", flag],
        stderr=subprocess.DEVNULL).decode().strip()).resolve()
        for flag in ("--git-dir", "--git-common-dir")]
    if any(out == d or d in out.parents or out in d.parents for d in git_dirs):
        raise ValueError("Git metadata overlap")
    top = subprocess.check_output(["git", "rev-parse", "--show-toplevel"], stderr=subprocess.DEVNULL)
    if pathlib.Path(os.fsdecode(top).strip()).resolve() != root:
        raise ValueError("not repository root")
    paths = subprocess.check_output(["git", "ls-files", "-z"], stderr=subprocess.DEVNULL)
    for name in paths.split(b"\0"):
        if name:
            source = root / os.fsdecode(name)
            if source == out or out in source.parents or source in out.parents:
                raise ValueError("tracked source overlap")
except Exception:
    print("Rejected ambiguous evidence output path or unavailable Git repository.", file=sys.stderr)
    sys.exit(1)
PY_OUTPUT
# Never merge evidence from different invocations.
mkdir -p "$(dirname "$out")" || exit 1
mkdir "$out" || exit 1
out=$(cd "$out" && pwd) || exit 1
summary="$out/results.tsv"
printf 'check\tstatus\texit_code\n' > "$summary" || exit 1
overall=0
record() {
  if [ "$3" -ne 0 ] && [ "$overall" -eq 0 ]; then overall=$3; fi
  if ! printf '%s\t%s\t%s\n' "$1" "$2" "$3" | tee -a "$summary"; then
    if [ "$overall" -eq 0 ]; then overall=1; fi
  fi
}
run() {
  local label=$1 code
  shift
  printf '%q ' "$@" > "$out/$label.command"
  printf '\n' >> "$out/$label.command"
  "$@" > "$out/$label.log" 2>&1
  code=$?
  if [ "$code" -eq 0 ]; then
    record "$label" PASS 0
  elif { [ "$label" = android-artifact-preparation ] || [ "$label" = ios-artifact-preparation ]; } && [ "$code" -eq 127 ]; then
    record "$label" BLOCKED 127
  else
    record "$label" FAIL "$code"
  fi
  return "$code"
}
blocked() { record "$1" BLOCKED 127; }
# The EXIT handler owns every post-capture exit, including failed cd and signals.
initial_captured=0
candidate_captured=0
capture_source() {
  python3 - "$root" "$out" "$1" <<'PY_SOURCE'
import hashlib, json, os, pathlib, stat, subprocess, sys
try:
    root, out, destination = map(pathlib.Path, sys.argv[1:])
    def git(*args):
        return subprocess.check_output(['git', '-C', str(root), *args], stderr=subprocess.DEVNULL)
    if out.resolve() != out or not out.is_dir():
        raise ValueError('evidence directory changed')
    tracked = set(git('ls-files', '-z').split(b'\0')) - {b''}
    for name in tracked:
        p = root / os.fsdecode(name)
        if p == out or out in p.parents or p in out.parents:
            raise ValueError('tracked evidence overlap')
    head = git('rev-parse', '--verify', 'HEAD').decode().strip()
    paths = sorted(set(git('ls-files', '-co', '--exclude-standard', '-z').split(b'\0')) - {b''})
    entries = []
    for name in paths:
        p = root / os.fsdecode(name)
        if out == p or out in p.parents:
            continue
        # Do not silently follow a replaced source directory outside the tree.
        if any(parent.is_symlink() for parent in p.parents if parent != root):
            raise ValueError('symlink source ancestor')
        row = [name.hex()]
        try:
            mode = p.lstat().st_mode
        except FileNotFoundError:
            row += ['missing']
        else:
            row += [stat.S_IMODE(mode)]
            if stat.S_ISLNK(mode):
                row += ['link', hashlib.sha256(os.fsencode(os.readlink(p))).hexdigest()]
            elif stat.S_ISREG(mode):
                digest = hashlib.sha256()
                with p.open('rb') as stream:
                    for chunk in iter(lambda: stream.read(1024 * 1024), b''):
                        digest.update(chunk)
                row += ['file', digest.hexdigest()]
            else:
                raise ValueError('unsupported source type')
        entries.append(row)
    destination.write_text(json.dumps({'head': head, 'entries': entries}, sort_keys=True) + '\n')
except Exception:
    print('Source identity capture failed; details withheld to avoid source disclosure.', file=sys.stderr)
    sys.exit(1)
PY_SOURCE
}
finish() {
  local incoming=$? comparison
  trap - EXIT
  # A second catchable signal must not interrupt the final evidence record.
  trap '' HUP INT TERM
  if [ "$overall" -eq 0 ] && [ "$incoming" -ne 0 ]; then overall=$incoming; fi
  if [ "$initial_captured" -eq 1 ] && [ "$candidate_captured" -eq 1 ]; then
    if capture_source "$out/source-final.json" > "$out/source-final.log" 2>&1; then
      python3 - "$out/source-initial.json" "$out/source-final.json" > "$out/source-stability.log" 2>&1 <<'PY_COMPARE'
import json, sys
try:
    initial, final = [json.load(open(p)) for p in sys.argv[1:]]
    before = {row[0]: row[1:] for row in initial['entries']}
    after = {row[0]: row[1:] for row in final['entries']}
    changed = sum(before.get(p) != after.get(p) for p in before.keys() | after.keys())
    head_changed = initial['head'] != final['head']
    print('HEAD changed:', head_changed)
    print('Source identities changed:', changed)
    sys.exit(1 if changed or head_changed else 0)
except Exception:
    print('Source comparison unavailable.')
    sys.exit(2)
PY_COMPARE
      comparison=$?
      case "$comparison" in
        0) record source-stability PASS 0 ;;
        1) record source-stability FAIL 1 ;;
        *) record source-stability BLOCKED "$comparison" ;;
      esac
    else
      record source-stability BLOCKED 1
    fi
  else
    record source-stability BLOCKED 1
  fi
  printf 'Evidence: %s\nExit: %s\n' "$out" "$overall"
  exit "$overall"
}
trap finish EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
for prerequisite in git flutter dart python3; do
  if ! command -v "$prerequisite" >/dev/null 2>&1; then blocked "prerequisite-$prerequisite"; fi
done
if [ "$overall" -ne 0 ]; then exit "$overall"; fi
if capture_source "$out/source-initial.json" > "$out/source-initial.log" 2>&1; then
  initial_captured=1
else
  record source-inventory FAIL 1
  exit "$overall"
fi
# Raw candidate patch/status stay local, with restricted permissions.
capture_candidate() {
  date -u '+%Y-%m-%dT%H:%M:%SZ' || return $?
  git rev-parse --verify HEAD || return $?
  git status --porcelain=v1 || return $?
  printf 'JAVA_HOME=%s\nANDROID_HOME=%s\nANDROID_SDK_ROOT=%s\n' "${JAVA_HOME:-unset}" "${ANDROID_HOME:-unset}" "${ANDROID_SDK_ROOT:-unset}"
  git diff --binary HEAD > "$out/candidate.patch" || return $?
}
if capture_candidate > "$out/candidate.txt" 2> "$out/candidate-error.log"; then
  candidate_captured=1
  record source-inventory PASS 0
else
  record candidate-capture FAIL 1
  exit "$overall"
fi
run flutter-version flutter --version
run dart-version dart --version
run host uname -sm
# No doctor device listing: it can include personal device identifiers.
if [ -n "${JAVA_HOME:-}" ]; then
  export PATH="$JAVA_HOME/bin:$PATH"
fi
run java-version java -version
run dependencies flutter pub get --enforce-lockfile
ready=$?
if [ "$ready" -eq 0 ]; then
  run generation dart run build_runner build
  ready=$?
fi
if [ "$ready" -eq 0 ]; then
  run format dart format --output=none --set-exit-if-changed lib test
  run analyze flutter analyze --no-pub
  run tests flutter test --no-pub
else
  blocked source-checks
fi
# Exclusive, non-adversarial workspace required. Validate both fixed leaves
# before unlinking either; this is deliberately not a recursive clean.
prepare_android_artifacts() {
  if ! command -v python3 >/dev/null 2>&1 || ! command -v git >/dev/null 2>&1; then
    printf 'Android preparation prerequisite unavailable.\n'
    return 127
  fi
  python3 - "$root" "$out" android-artifact-preparation <<'PY_PREPARE'
import os, pathlib, stat, subprocess, sys
root, out = map(pathlib.Path, sys.argv[1:3])
names = (
    'build/app/outputs/apk/debug/app-debug.apk',
    'build/app/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml',
)
paths = [root / name for name in names]
def unavailable():
    print('Android preparation prerequisite unavailable.')
    sys.exit(127)
def git(*args):
    try:
        return subprocess.check_output(['git', '-C', str(root), *args],
                                       stderr=subprocess.DEVNULL)
    except (OSError, subprocess.CalledProcessError):
        unavailable()
def overlap(a, b):
    return a == b or a in b.parents or b in a.parents
tracked = [root / os.fsdecode(p) for p in git('ls-files', '-z').split(b'\0') if p]
top = pathlib.Path(os.fsdecode(git('rev-parse', '--show-toplevel')).strip())
git_dirs = [pathlib.Path(os.fsdecode(git('rev-parse', '--path-format=absolute', flag)).strip())
            for flag in ('--git-dir', '--git-common-dir')]
try:
    if root.resolve(strict=True) != root or top != root:
        raise ValueError('repository root changed')
    for path in paths:
        if (overlap(path, out) or any(overlap(path, p) for p in tracked)
                or any(overlap(path, p.resolve()) for p in git_dirs)):
            raise ValueError('tracked, Git metadata or evidence overlap')
        for component in reversed((path, *path.parents)):
            try:
                mode = component.lstat().st_mode
            except FileNotFoundError:
                continue
            if stat.S_ISLNK(mode):
                raise ValueError('symlink component')
            if component == path:
                if not stat.S_ISREG(mode):
                    raise ValueError('non-regular leaf')
            elif not stat.S_ISDIR(mode):
                raise ValueError('non-directory ancestor')
        try:
            ignored = subprocess.run(['git', '-C', str(root), 'check-ignore',
                                      '--no-index', '-q', '--', str(path)],
                                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        except OSError:
            unavailable()
        if ignored.returncode not in (0, 1):
            unavailable()
        if ignored.returncode != 0:
            raise ValueError('not ignored build output')
except (OSError, ValueError):
    print('Android preparation unsafe-path rejection; neither leaf removed.')
    sys.exit(1)
for name, path in zip(names, paths):
    try:
        path.unlink()
    except FileNotFoundError:
        pass
    except OSError:
        print('Android preparation removal failure:', name)
        sys.exit(1)
    print('Removal completed or already absent:', name)
# lstat distinguishes dangling links from absence and exposes verification I/O
# errors. Partial removal is not rolled back and must never admit a build.
for name, path in zip(names, paths):
    try:
        path.lstat()
    except FileNotFoundError:
        print(name, 'ABSENT')
    except OSError:
        print('Android preparation inability to verify absence:', name)
        sys.exit(1)
    else:
        print('Android preparation inability to verify absence:', name)
        sys.exit(1)
PY_PREPARE
}
# Configure Flutter's ignored wrapper/local properties; Gradle then honors this
# invocation's JAVA_HOME even on hosts where Flutter selects another Java.
if [ "$ready" -eq 0 ] && run android-config flutter build apk --debug --config-only --no-pub; then
  cd android || exit 1
  run gradle-version ./gradlew --version
  run android-artifact-preparation prepare_android_artifacts
  android_code=$?
  if [ "$android_code" -eq 0 ]; then
    run android-build ./gradlew assembleDebug processReleaseMainManifest
    android_code=$?
  fi
  cd "$root" || exit 1
  if [ "$android_code" -ne 0 ]; then record android-artifacts BLOCKED "$android_code"; else
    run android-inspection python3 - "$root" <<'PY'
import hashlib, pathlib, sys, xml.etree.ElementTree as ET
root = pathlib.Path(sys.argv[1])
manifest = root / 'build/app/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml'
apk = root / 'build/app/outputs/apk/debug/app-debug.apk'
for p in (manifest, apk):
    print(p.relative_to(root), 'sha256=' + hashlib.sha256(p.read_bytes()).hexdigest())
doc = ET.parse(manifest).getroot()
ns = '{http://schemas.android.com/apk/res/android}'
sdk = doc.find('uses-sdk')
assert sdk is not None, 'missing resolved uses-sdk'
for field in ('minSdkVersion', 'targetSdkVersion'):
    value = sdk.get(ns + field)
    assert value and value.isdigit(), 'unresolved ' + field
    print(field, value)
permissions = [e.get(ns + 'name') for e in doc if e.tag.startswith('uses-permission')]
print('requested permissions:', permissions)
print('defined permissions:', [e.attrib for e in doc.findall('permission')])
unexpected = {'android.permission.INTERNET', 'com.google.android.gms.permission.AD_ID', 'com.android.vending.BILLING'} & set(permissions)
assert not unexpected, 'INVESTIGATE unexpected release permissions: ' + str(unexpected)
print('Local debug APK and release merged manifest only; not a signed release audit.')
PY
  fi
else
  blocked android-artifacts
fi
# Exclusive, non-adversarial workspace required. Inventory the entire fixed
# bundle before removing any entry; no links or unrestricted recursive cleanup.
prepare_ios_artifacts() {
  if ! command -v python3 >/dev/null 2>&1 || ! command -v git >/dev/null 2>&1; then
    printf 'iOS preparation prerequisite unavailable.\n'
    return 127
  fi
  python3 - "$root" "$out" ios-artifact-preparation <<'PY_PREPARE_IOS'
import os, pathlib, stat, subprocess, sys
root, out = map(pathlib.Path, sys.argv[1:3])
name = 'build/ios/iphonesimulator/Runner.app'
bundle = root / name
print('Target:', name)
def unavailable():
    print('iOS preparation prerequisite unavailable.')
    sys.exit(127)
def git(*args):
    try:
        return subprocess.check_output(['git', '-C', str(root), *args],
                                       stderr=subprocess.DEVNULL)
    except (OSError, subprocess.CalledProcessError):
        unavailable()
def overlap(a, b):
    return a == b or a in b.parents or b in a.parents
def require_ignored(path):
    try:
        result = subprocess.run(['git', '-C', str(root), 'check-ignore',
                                 '--no-index', '-q', '--', str(path)],
                                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError:
        unavailable()
    if result.returncode not in (0, 1):
        unavailable()
    if result.returncode:
        raise ValueError('not ignored build output')
tracked = [root / os.fsdecode(p) for p in git('ls-files', '-z').split(b'\0') if p]
top = pathlib.Path(os.fsdecode(git('rev-parse', '--show-toplevel')).strip())
git_dirs = [pathlib.Path(os.fsdecode(git('rev-parse', '--path-format=absolute', flag)).strip())
            for flag in ('--git-dir', '--git-common-dir')]
files, directories = [], []
phase = 'unsafe-path rejection'
try:
    if root.resolve(strict=True) != root or top != root:
        raise ValueError('repository root changed')
    if (overlap(bundle, out) or any(overlap(bundle, p) for p in tracked)
            or any(overlap(bundle, p.resolve()) for p in git_dirs)):
        raise ValueError('tracked, Git metadata or evidence overlap')
    present = False
    for component in reversed((bundle, *bundle.parents)):
        try:
            mode = component.lstat().st_mode
        except FileNotFoundError:
            continue
        if not stat.S_ISDIR(mode):
            raise ValueError('symlink or non-directory component')
        if component == bundle:
            present = True
    require_ignored(bundle)
    pending = [bundle] if present else []
    while pending:
        directory = pending.pop()
        directories.append(directory)
        # scandir does not follow entries. Propagate enumeration and lstat
        # failures; pathlib glob's silent traversal failures are not suitable.
        phase = 'traversal failure'
        with os.scandir(directory) as entries:
            children = sorted(pathlib.Path(entry.path) for entry in entries)
        for child in children:
            phase = 'traversal failure'
            mode = child.lstat().st_mode
            phase = 'unsafe-path rejection'
            if stat.S_ISDIR(mode):
                pending.append(child)
            elif stat.S_ISREG(mode):
                files.append(child)
            else:
                raise ValueError('symlink or special bundle entry')
            require_ignored(child)
except (OSError, ValueError):
    print('iOS preparation ' + phase + '; bundle untouched.')
    sys.exit(1)
try:
    for path in files:
        path.unlink()
    for path in reversed(directories):
        path.rmdir()
except OSError:
    print('iOS preparation removal failure; cleanup is not atomic:', name)
    sys.exit(1)
try:
    bundle.lstat()
except FileNotFoundError:
    print(name, 'ABSENT')
except OSError:
    print('iOS preparation inability to verify absence:', name)
    sys.exit(1)
else:
    print('iOS preparation inability to verify absence:', name)
    sys.exit(1)
PY_PREPARE_IOS
}
if [ "$(uname -s)" = Darwin ] && command -v xcodebuild >/dev/null 2>&1 && run xcode-version xcodebuild -version && run simulator-sdk xcrun --sdk iphonesimulator --show-sdk-version; then
  if [ "$ready" -eq 0 ]; then
    run ios-artifact-preparation prepare_ios_artifacts
    ios_code=$?
    if [ "$ios_code" -ne 0 ]; then
      record ios-artifacts BLOCKED "$ios_code"
    elif run ios-build flutter build ios --simulator --debug --no-codesign --no-pub; then
      run ios-inspection python3 - "$root" <<'PY'
import hashlib, pathlib, plistlib, sys
root = pathlib.Path(sys.argv[1])
bundle = root / 'build/ios/iphonesimulator/Runner.app'
info = plistlib.loads((bundle / 'Info.plist').read_bytes())
for key in ('MinimumOSVersion', 'DTSDKName', 'DTXcode', 'CFBundleIdentifier'):
    assert key in info, 'missing ' + key
    print(key, info[key])
# Hash all regular bundle files in relative-path order, including their names.
# This inventory avoids nondeterministic zip metadata; it is not a signature.
inventory = hashlib.sha256()
for p in sorted(bundle.rglob('*')):
    if p.is_file():
        digest = hashlib.sha256(p.read_bytes()).hexdigest()
        line = digest + '  ' + str(p.relative_to(bundle)) + '\n'
        inventory.update(line.encode())
        print(line, end='')
print('bundle-file-inventory-sha256', inventory.hexdigest())
privacy = sorted(bundle.rglob('PrivacyInfo.xcprivacy'))
assert privacy, 'no privacy manifests found'
for p in privacy:
    print('DECLARATION', p.relative_to(bundle), plistlib.loads(p.read_bytes()))
print('Declarations only; native behavior and signed-archive aggregate review NOT VERIFIED.')
PY
    else
      blocked ios-artifacts
    fi
  else
    blocked ios-artifacts
  fi
else
  blocked ios-toolchain
fi
exit "$overall"
