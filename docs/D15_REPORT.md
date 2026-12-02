# D15 — reproducible local engineering evidence

Status: **local engineering evidence complete**; rows 1–4 have fresh local evidence. D12–14, physical-device acceptance and distribution remain open.

## 1. Candidate and external gates

Started 2026-12-03 from merged main `be783bf0501cbcb1d9fce37c216ffddecab2d87c` (PR #7); initial `git status --porcelain` was empty. `git fetch origin` confirmed that revision as latest main, `gh pr list --state open` returned no PRs, and `orca agent list --json` showed this worker as the only working Scentory agent. Historical [D12–14 evidence](D12_D14_REPORT.md) and [owner checklist](STORE_READINESS.md) are context, not current passes.

Initial tool discovery: Flutter 3.47.9 (c197ca5199), Dart 3.13.7, Java 18.0.2.1 at `/Library/Java/JavaVirtualMachines/jdk-18.0.2.1.jdk/Contents/Home`, Xcode 27.2 (27B52), simulator SDK 27.2. Fresh runner logs will record actual candidate, dirty status, tool versions and Android SDK availability.

| Gate | Responsible party | Required evidence | Status |
| --- | --- | --- | --- |
| Operator | Owner / legal reviewer | Identity, contacts, approved bilingual policy, effective date, public support/policy URLs, retention/backup wording | BLOCKED; not supplied |
| Audience | Owner / regional reviewer | Rights-confirmed markets, age bands, Apple category, questionnaires and children/privacy review | BLOCKED; all ages including children remains fixed |
| Rights / branding | Owner / rights holders | Repository/fixture licenses, final brand/trademark, provenance and redistribution rights for future real data | BLOCKED; fictional fixtures retain unverified rights |
| Identity / access | Owner | Final package/bundle IDs, account type/date, production access/testing, agreements and signing team | BLOCKED; placeholders/debug signing unsuitable for release |
| Devices / final artifacts | Owner / designated tester | Physical-device matrix, signed archive/AAB audit, native behavior, icons/screenshots/metadata, console validation | BLOCKED; local debug/simulator evidence is insufficient |

Only nonsecret evidence references belong here. No submission-policy audit or refresh is performed in D15; official sources in STORE_READINESS must be rechecked and dated when a submission candidate is audited. No distribution, monetization, legal, safety or manufacturing efficacy approval follows from this work.

## 2. Runner usage and evidence contract

From the repository root:

```sh
JAVA_HOME=/absolute/path/to/jdk tool/verify_release_readiness.sh
# Optional first argument: a NEW evidence directory (must not already exist).
python3 -m unittest discover -s tool -p 'test_*.py' -v
bash -n tool/verify_release_readiness.sh
git diff --check
```

Use a compatible installed JDK explicitly per invocation; this host uses the Java path above. The runner never changes global Flutter/Java configuration. It runs locked dependency resolution (`flutter pub get --enforce-lockfile`), local Drift generation, formatting, analysis and the existing full test suite. Flutter's Android `--config-only` prepares ignored files; `./gradlew assembleDebug processReleaseMainManifest` then uses the invocation's Java. iOS uses `flutter build ios --simulator --debug --no-codesign --no-pub`. Missing macOS/Xcode is a blocked required check, not a platform skip/pass. No package upgrade or release signing task is run.

Each invocation creates `build/release-readiness/<UTC timestamp>-<pid>/` (ignored). `candidate.txt` records UTC time, revision, dirty status and selected environment paths; `candidate.patch` and `source-inventory.log` identify tracked/untracked nonignored source. Each step has `.command` (shell-escaped exact arguments) and `.log`; `results.tsv` preserves PASS/FAIL/BLOCKED and original exit code. Overall exit is the first required nonzero status in execution order (127 for unavailable prerequisites/dependent checks). Independent checks continue when feasible; a failed build never triggers inspection of an old artifact. Existing evidence directories are rejected rather than overwritten. Logs are local engineering evidence; review/redact machine paths before sharing and never add credentials or personal device output.

Inspection parses the generated release manifest, requires numeric resolved min/target SDK, hashes it and the debug APK, lists requested/defined permissions, and fails for unexpected INTERNET/AD_ID/BILLING. iOS inspection reads the built Info.plist, hashes every regular bundle file in relative-path order and hashes that inventory, then parses available privacy manifests. Inventory hashes identify file contents, not signatures, native behavior or store eligibility. Missing/unreadable artifacts cause nonzero inspection failures. The full bundle inventory is retained locally; neither bundle nor generated source belongs in git.

## 3. Artifact inspection

Run `20261202T200944Z-52024` completed with exit 0 on 2026-12-03 KST (2026-12-02 UTC). Android has resolved min SDK 24 / target SDK 36 and only the app-defined signature-level `com.example.scentory.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` requested in the generated **release** manifest. INTERNET/AD_ID/BILLING are absent there; this is not a claim about the tooling-enabled debug manifest or native traffic. Existing Android namespace/JNI, AGP/Kotlin and Gradle deprecation warnings remain; no dependencies were changed to silence them.

Evidence directory: `build/release-readiness/20261202T200944Z-52024/` in this worktree, candidate `702a9ee1d93e467c10fdb2f2b115fc9cf698d4d9` plus the two modified runner/test files captured in `candidate.txt` and `source-inventory.log`. App/engine/fixtures/dependencies are unchanged from that candidate. This is fresh evidence, not a repeat of the historical report. Runner SHA-256 `1dc97932aafdf25e84c0e9fe0fe83e6015d63abe8e9863a6b2b0d61f90199952` and harness SHA-256 `327a5fca84f7d678da9510907ff0f3b6fbb04da0156af89c53037ab4400d67df` match the final code; subsequent report edits only transcribe these results.

| Artifact | SHA-256 / inspection |
| --- | --- |
| `build/app/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml` | `916439076ed61c3d3130e2373a4374d65fe1257afe7822ab00f54afb6a34b3d2` |
| `build/app/outputs/apk/debug/app-debug.apk` | `f2af76382db879808f2893957edf5af8636cd807df52c57bc63384cf145b2570` |
| `build/ios/iphonesimulator/Runner.app` regular-file inventory | `87f1f8227110160756f64216820ffc4294784f71e429283792696e8d0991eef1`; per-file hashes in `ios-inspection.log` |

Simulator Info.plist: minimum OS **15.0**, SDK **iphonesimulator27.2**, Xcode **2720**, placeholder ID `com.example.scentory`. Available privacy manifest: `Frameworks/Flutter.framework/PrivacyInfo.xcprivacy`; declared tracking false, empty tracking-domain/collected-data arrays, file-timestamp reasons `0A2A.1`/`C617.1`, system-boot-time reason `35F9.1`. These are observed declarations, not independently verified required-reason usage or native behavior. No aggregate signed-archive privacy audit has occurred.

Tool evidence: Flutter 3.47.9 / Dart 3.13.7; Java 18.0.2.1; Gradle 9.3.1 (Kotlin 2.2.21); Xcode 27.2 (27B52), simulator SDK 27.2; macOS 26.6.2 arm64; Bash 3.2.57, Python 3.9.6. Initial `flutter doctor -v` found Android SDK 36.0.0 but missing command-line tools / unknown license status, and no CocoaPods. Both actual local builds passed using available components (iOS Swift Package Manager); those warnings are not an installation/license certification. No license acceptance, installation or global configuration change was performed.

## 4. Runner exercise and physical-device handoff

Successful invocation (all recorded command statuses 0):

```sh
JAVA_HOME=/Library/Java/JavaVirtualMachines/jdk-18.0.2.1.jdk/Contents/Home tool/verify_release_readiness.sh
```

`results.tsv` records generation, formatting, analyzer, **33 Flutter tests**, Android configuration/build/manifest inspection and unsigned simulator build/inspection passing. Existing engine, offline, database reopen/rollback, preferences and bilingual accessibility tests are reused; no app behavior tests or dependencies were added.

Failure verification: `python3 -m unittest discover -s tool -p 'test_*.py' -v` passed **3 tests**. Isolated temporary repositories and executable stubs (no actual SDK calls) verify (a) absent Flutter → BLOCKED 127, zero PASS rows and no executed checks; (b) formatting exit 23 followed by Android configure exit 42 → exact FAIL rows, Android artifacts BLOCKED, unavailable iOS BLOCKED, overall exit 23, and continued independent test command; (c) Gradle version exit 31 followed by a missing artifact inspection failure and unavailable iOS retains overall exit 31. This third case caught and fixed subshell failure-state loss during self-review. Stub successes are harness plumbing, never platform verification. Exploratory run `20261202T200355Z-47856` failed (127) because the script was edited during execution; its partial passes are excluded from completion evidence. The successful run above used the stable runner.

### Manual matrix — every result NOT RUN

For **each Android and iOS case below**, the tester must fill a separate record: tester/date `____`; device model `____`; OS/version `____`; candidate commit `____`; build version/type `____`; APK/AAB or app/archive hash `____`; locale `____`; settings `____`; steps/observations `____`; evidence link `____`; result **NOT RUN**. Blank fields are intentional. Use fictional recipe names only; redact device IDs, user content and network credentials. A simulator or debug result must retain that label and cannot satisfy signed-release acceptance.

| STORE_READINESS area / case | Android steps | iOS steps | Expected outcome / limit | Evidence / result (Android; iOS) |
| --- | --- | --- | --- | --- |
| Offline core: cold airplane mode | Force-stop; enable airplane mode and disable Wi-Fi; cold launch, catalog/search/provenance, Sun/Petal blend, save | Terminate; airplane mode and Wi-Fi off; cold launch same flow | Core works without network/account/paid unlock; fictional/heuristic notices remain | ____ / NOT RUN; ____ / NOT RUN |
| Offline core: persistence | Save recipe and collection; kill process, relaunch, edit ratios/name/membership, relaunch, delete and relaunch | Same sequence using app termination | Exact persisted ratios/provenance/versions survive; confirmed deletions disappear; no secure-erasure claim | ____ / NOT RUN; ____ / NOT RUN |
| Offline core / privacy: native traffic | On isolated test network observe UID/process traffic via designated device network capture; cold launch and full flow; repeat offline | Use designated iOS device network observation/capture; same flows, offline repeat | Record destinations/bytes/process attribution and capture limits; investigate unexpected app/native traffic; Dart HTTP tests alone insufficient | ____ / NOT RUN; ____ / NOT RUN |
| Uncertainty / provenance | Inspect catalog detail, zero/invalid blend, missing-intensity Wood, saved detail and Settings in ko/en | Same entry points in both locales | Unknown values explicit; fictional rights unverified; no physical mixing, safety, manufacturing or efficacy instructions | ____ / NOT RUN; ____ / NOT RUN |
| Failure states: interrupted / storage | On disposable device/profile constrain storage or simulate unavailability using tester-approved OS method; interrupt save/edit; restart and retry | Equivalent controlled test device storage constraint and termination | Record setup and actual error; usable recovery, no silent success or loss claim; if failure cannot be induced, remain NOT RUN/BLOCKED | ____ / NOT RUN; ____ / NOT RUN |
| Failure states / privacy: backup and deletion | Record backup settings; save/delete; approved OS backup/restore and uninstall/reinstall on disposable data | Record iCloud/local backup settings; same controlled lifecycle | Document actual restoration/deletion behavior; compare policy wording; SQLite delete is not secure erasure and uninstall does not promise backup erasure | ____ / NOT RUN; ____ / NOT RUN |
| Accessibility | TalkBack through every core action and error/retry; external keyboard, light/dark, portrait/landscape, largest system text, touch targets, ko/en | VoiceOver with same cases and hardware keyboard | Focus order and labels/readout meaningful; actions reachable, content readable, no clipped notices at largest text; real touch verified | ____ / NOT RUN; ____ / NOT RUN |
| Children / OS text-selection services | In both locales select policy/provenance text; inspect selection menu and OS web/search/translate/share services; return to app | Inspect iOS selection/Look Up/Translate/share services and return | Record available external OS actions for owner age/category review; do not infer child-safety approval from absent app-controlled links | ____ / NOT RUN; ____ / NOT RUN |
| Children / consent owner review | Owner verifies age bands/regions, Play audience declarations; confirm core has no consent/purchase gate | Owner verifies category/age questionnaire and regional review | All ages including children retained; no fake consent/parental approval; future ads/UMP remain blocked | ____ / NOT RUN; ____ / NOT RUN |
| Privacy / final store binary owner handoff | Later owner-provided signed AAB: merged permissions/dependencies, native behavior, approved policy URL/Data safety and console validation | Later signed archive: SDK/min OS, aggregated privacy manifests/reason APIs/signatures, privacy labels and console validation | Exact final hashes and owner approvals required; local debug/simulator pass is insufficient; perform no signing/console/submission in D15 | ____ / NOT RUN; ____ / NOT RUN |

Screenshots/icon/listing/support-policy URL approvals remain in the external device/artifact and operator gates. No physical-device action, backup alteration or console operation was performed by this stage. Free unlimited storage, provenance and limitations remain available; ads and Pro require separate approved work.

## 5. Self-review and closure

Local D15 is complete; D12–14 and every external gate remain open. Changed files: the runner, its three isolated failure tests, this report, plan/roadmap status, and two CI steps to run shell syntax plus the failure tests. No application, pure Dart engine, fixture, schema, lockfile, dependency or platform signing configuration changed. No generated source, binary, secret, real ingredient data, new SDK, account action or publication is included. This is self-review, not independent human/legal approval.

| Status | Exact checks / evidence |
| --- | --- |
| PASS | Full runner invocation above, exit 0; `results.tsv` and per-command logs in `build/release-readiness/20261202T200944Z-52024/` |
| PASS | `flutter pub get --enforce-lockfile`; `dart run build_runner build`; `dart format --output=none --set-exit-if-changed lib test`; `flutter analyze --no-pub`; `flutter test --no-pub` (33 tests) |
| PASS | `flutter build apk --debug --config-only --no-pub`; in `android`, `./gradlew --version` and `./gradlew assembleDebug processReleaseMainManifest`; `flutter build ios --simulator --debug --no-codesign --no-pub`; inline Python artifact inspections recorded by runner |
| PASS | `bash -n tool/verify_release_readiness.sh`; `python3 -m unittest discover -s tool -p 'test_*.py' -v` (3 failure-path tests); `git diff --check`; local Markdown link existence check |
| FAIL (excluded exploratory evidence) | `20261202T200355Z-47856`, overall 127 after editing a running script; replaced by the stable successful run, no artifact passes claimed from it |
| BLOCKED / NOT RUN | Every owner gate and physical-device row above; final signed artifact/native behavior audit; legal/rights/audience/account approvals; submission and monetization |

The fixture failure statuses 1/23/31/42/127 are intentional assertions inside passing harness tests, not failures of the successful real-toolchain run. Hosted CI evidence belongs to this PR's current commit and is reported on the PR; historical PR #7 checks are not reused. No D16 or later stage is started.
