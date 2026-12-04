# D21 — confirm replacement before editing a saved recipe

Status: **implementation and local automated validation complete; physical-device and distribution gates remain blocked**. Application/test candidate: `e21107b`, based on latest fetched `origin/main` at `b3af6a1d74f8770c95f68de6fbcc75755161d97e` (merged [plan PR #16](https://github.com/rsy-dev/Scentory/pull/16)). Documentation changes after that candidate do not change the application. Verified on 2026-12-04: PR #16 merged, no open repository PRs, and this worker was the only working Scentory agent. The coordinator explicitly confirmed that the older minnow planning dispatch, still recorded as in progress with unverifiable liveness, had relinquished implementation ownership. No other workspace was changed. Plan-head [Flutter CI](https://github.com/rsy-dev/Scentory/actions/runs/47281226598) passed. The initial merge-head lookup returned no PR-event runs; explicitly checking the push event subsequently confirmed green [main-head CI](https://github.com/rsy-dev/Scentory/actions/runs/47321239689).

## Acceptance evidence

`RecipeScreen` now compares ingredient IDs and exact numeric raw parts using `mapEquals`, independently of insertion order. A nonempty differing draft requires Korean/English confirmation; an empty or identical map enters the existing editor directly. Zero entries count as content, fractional differences are exact, and proportional maps differ. Confirmation explains session replacement and that saved recipes remain unchanged until Save. Cancel has initial keyboard focus; both actions are explicit and the dialog content scrolls at large text sizes.

Cancel, outside dismissal and system back preserve the same draft object, recipe-detail route configuration and complete database rows. Affirmative entry replaces once and pushes the existing editor once with the selected `StoredRecipe`. A pending flag suppresses repeated callbacks through the dialog and editor transition; disposal prevents delayed mutation/navigation. Compatibility is checked at entry and again after confirmation, including loading/error states with retained Riverpod data. Unavailable or incompatible recipes remain read-only.

The 18 tests in `test/replace_blend_widget_test.dart` cover empty, identical reordered, all-zero, fractional, proportional, missing-zero-key and differing-key maps; all three dismissal paths; repeated callbacks; selected-recipe Save; source disposal with the dialog still alive; loading/error/version/missing-ingredient catalog changes while awaiting confirmation; and four locale/theme combinations at 320px/2× text. Real app detail-to-editor routes and subsequent Save are exercised. Full snapshots include recipes, recipe parts and collections: names, collection IDs, colors, timestamps, versions and source references remain unchanged on cancellation and confirmed entry. Save updates the selected ID while preserving the other recipe and record count.

Four accessibility cases block Dart HTTP client creation, assert dialog action semantics and reachability, activate Cancel with Enter and replacement with Tab/Enter, and revisit saved provenance after cancellation. These are automated widget checks, not physical screen-reader or native-network evidence. All existing D19/D20, engine, storage, recipe, blend, provenance and offline regressions pass unchanged. No engine, schema, fixture, dependency, generated source, platform configuration or distribution gate changes are included.

## Commands and results

Flutter 3.47.9 / Dart 3.13.7 on the existing macOS host:

| Command | Result |
| --- | --- |
| `flutter pub get --enforce-lockfile` | Pass; lockfile unchanged |
| `dart run build_runner build` | Pass; generated Drift output ignored, not committed |
| `flutter test --no-pub test/replace_blend_widget_test.dart --reporter expanded` | Pass, 18 tests |
| `flutter test --no-pub --reporter expanded` | Pass, all 82 tests |
| `flutter analyze --no-pub` | Pass, no issues |
| `dart format --output=none --set-exit-if-changed lib test` | Pass, 27 files, no changes |
| `bash -n tool/verify_release_readiness.sh` | Pass |
| `python3 -m unittest discover -s tool -p 'test_*.py' -v` | Pass, 3 runner failure-path tests |
| `flutter build apk --debug --config-only --no-pub` | Pass |
| In `android`: `JAVA_HOME=/Library/Java/JavaVirtualMachines/jdk-18.0.2.1.jdk/Contents/Home ./gradlew assembleDebug processReleaseMainManifest` | Pass, 129 tasks; existing plugin namespace/Gradle deprecation warnings |
| Python SHA-256 and XML inspection of debug APK/release merged manifest | Pass; candidate details below |
| `git diff --check` and local Markdown target validation | Pass; all 24 local targets in report/roadmap resolve |

Early focused runs exposed retained catalog data during loading; the implementation now explicitly rejects loading/error states. Test-harness corrections covered imperative-route reporting, scroll reachability, localization and semantics cleanup. Those early failures and the intermediate unused-import analysis warning were resolved before the final focused/full passes above.

## Candidate, review and remaining gates

Android candidate was built from application/test commit `e21107b`. Debug artifact: `build/app/outputs/apk/debug/app-debug.apk`, SHA-256 `4fcd0f79333ba5543c700a0699ed9fcfe7af9718e6559378b2e36589c19f8a4f`. Release merged manifest: `build/app/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml`, SHA-256 `916439076ed61c3d3130e2373a4374d65fe1257afe7822ab00f54afb6a34b3d2`. Resolved minSdk 24 / targetSdk 36. Its only requested permission is `com.example.scentory.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`; no Internet, advertising-ID or billing permission. This is a local debug build and merged-manifest inspection, not an installation or signed release audit.

Existing Flutter push/PR checks must pass on the actual final PR head before handoff; results and review status will be attached to the PR. No reviewer approval is implied by absent comments. Self-review checked the exact-map predicate, async guards, real route/save context, complete row snapshots, bilingual wording and narrowly bounded diff against [D21_PLAN.md](D21_PLAN.md).

D16 remains blocked on owner-provided physical Android/iOS access and an installable iOS build. The [D15 device matrix](D15_REPORT.md) still needs candidate-specific offline/lifecycle, native traffic, backup/deletion and TalkBack/VoiceOver checks, including D21 focus/readout, dismissal/confirmation and return to the editor. No iOS build or physical-device acceptance was performed for D21. Widget tests and a debug APK do not clear those gates.

Rights/data/brand, owner/legal policy and audience declarations, final accounts/IDs/signing, signed AAB/archive audits, metadata and console validation remain open under [STORE_READINESS.md](STORE_READINESS.md). Free unlimited local storage, all ages including children, no ads/payments/tracking/server/login/AI API and the separate unapproved [monetization gates](MONETIZATION.md) are unchanged. No real fragrance data, safety/manufacturing predictions, SDK/consent changes or release actions were added. Review/merge is the next step after green checks; no subsequent roadmap stage is included.
