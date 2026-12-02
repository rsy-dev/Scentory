#!/bin/bash
# Local engineering checks only; no release signing, upload or global configuration.
set -u
set -o pipefail
cd "$(dirname "$0")/.." || exit 1
root=$PWD
out=${1:-"$root/build/release-readiness/$(date -u +%Y%m%dT%H%M%SZ)-$$"}
# Never merge evidence from different invocations.
mkdir -p "$(dirname "$out")" || exit 1
mkdir "$out" || exit 1
out=$(cd "$out" && pwd) || exit 1
summary="$out/results.tsv"
printf 'check\tstatus\texit_code\n' > "$summary"
overall=0
record() {
  printf '%s\t%s\t%s\n' "$1" "$2" "$3" | tee -a "$summary"
  if [ "$3" -ne 0 ] && [ "$overall" -eq 0 ]; then overall=$3; fi
}
run() {
  local label=$1 code
  shift
  printf '%q ' "$@" > "$out/$label.command"
  printf '\n' >> "$out/$label.command"
  "$@" > "$out/$label.log" 2>&1
  code=$?
  if [ "$code" -eq 0 ]; then record "$label" PASS 0; else record "$label" FAIL "$code"; fi
  return "$code"
}
blocked() { record "$1" BLOCKED 127; }
{
  date -u '+%Y-%m-%dT%H:%M:%SZ'
  git rev-parse HEAD
  git status --porcelain=v1
  printf 'JAVA_HOME=%s\nANDROID_HOME=%s\nANDROID_SDK_ROOT=%s\n' "${JAVA_HOME:-unset}" "${ANDROID_HOME:-unset}" "${ANDROID_SDK_ROOT:-unset}"
} > "$out/candidate.txt"
# Capture source changes as well as HEAD; ignored generated/build files are excluded.
git diff --binary HEAD > "$out/candidate.patch"
for prerequisite in git flutter dart python3; do
  if ! command -v "$prerequisite" >/dev/null 2>&1; then blocked "prerequisite-$prerequisite"; fi
done
if [ "$overall" -ne 0 ]; then exit "$overall"; fi
run source-inventory python3 - <<'PY_SOURCE'
import hashlib, pathlib, subprocess
files = subprocess.check_output(['git', 'ls-files', '-co', '--exclude-standard', '-z'])
for name in sorted(set(files.split(b'\0')) - {b''}):
    p = pathlib.Path(name.decode())
    if p.is_file():
        print(hashlib.sha256(p.read_bytes()).hexdigest(), p)
PY_SOURCE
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
# Configure Flutter's ignored wrapper/local properties; Gradle then honors this
# invocation's JAVA_HOME even on hosts where Flutter selects another Java.
if [ "$ready" -eq 0 ] && run android-config flutter build apk --debug --config-only --no-pub; then
  (
    cd android || exit 1
    run gradle-version ./gradlew --version
    run android-build ./gradlew assembleDebug processReleaseMainManifest
  )
  android_code=$?
  # Subshell results are logged but its overall variable is isolated.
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
if [ "$(uname -s)" = Darwin ] && command -v xcodebuild >/dev/null 2>&1 && run xcode-version xcodebuild -version && run simulator-sdk xcrun --sdk iphonesimulator --show-sdk-version; then
  if [ "$ready" -eq 0 ] && run ios-build flutter build ios --simulator --debug --no-codesign --no-pub; then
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
  blocked ios-toolchain
fi
# Include nonzero statuses from subshells (including Gradle version checks).
while IFS=$'\t' read -r label status code; do
  if [ "$status" != status ] && [ "$code" != 0 ] && [ "$overall" -eq 0 ]; then overall=$code; fi
done < "$summary"
printf 'Evidence: %s\nExit: %s\n' "$out" "$overall"
exit "$overall"
