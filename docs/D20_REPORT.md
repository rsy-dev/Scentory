# D20 — ingredient breakdown of fictional note shares

Status: **implementation and local automated validation complete; physical-device and distribution gates remain blocked**. Candidate application/test commit: `7132747`, based on refreshed `origin/main` at `5d4433cb8637145e3048f402903414a492dd8086` (merged D20 plan). Subsequent changes are documentation only. On 2026-12-04, Orca worktree inspection found the other D20 branch contained the already-merged planning commit only; it was clean, and GitHub returned no open PRs. Existing worktrees were left untouched.

## Acceptance evidence

`ProfileView` now groups positive normalized `ScentProfile.blend` shares by the existing catalog note token. Top, middle and base precede other tokens in lexical order; ingredients within each group sort by ID, independently of locale and input order. Each row shows the localized ingredient name and one-decimal **whole-blend share**. Group totals sum unrounded shares, without intensity weighting or within-group renormalization. Zero-share ingredients and unrepresented groups are omitted. Empty/all-zero blends keep the existing unavailable view.

Both languages explain rounding beside the fictional-note/non-time-prediction notice. Missing intensity/family properties still suppress the family estimate and retain missing-property notices while the independently known note breakdown remains visible. Valid edits, additions and removals update immediately; invalid input retains the last valid analysis. Engine/catalog versions, unavailable accord/time wording and source/license access remain intact.

Eight focused tests in `test/note_breakdown_widget_test.dart` cover the plan's 25/50/25 example, single/multiple ingredients per note, multiple and unknown note tokens, fractional scale invariance, exact unrounded totals, rounding, zero/empty input and missing properties. Explicitly fictional test-only variants exercise groups and long names absent from the bundled fixtures. Tests also exercise live editing/removal, invalid-value preservation, language switching and actual saved-recipe edit navigation with complete stored-row snapshots unchanged. Four locale/theme combinations block Dart HTTP creation, verify group-total then ingredient-name/share semantics order, wrap long names at 320px/2× text, and scroll to reachable provenance. These are widget regressions, not physical TalkBack/VoiceOver or native-network evidence.

Application change: `lib/presentation/blend_screen.dart` only. No catalog, pure Dart engine, storage, provenance, dependency, generated source or platform configuration is committed. Exact raw parts and recipe metadata remain unchanged.

## Commands and results

Validated on 2026-12-04 using Flutter 3.47.9 / Dart 3.13.7.

| Command | Result |
| --- | --- |
| `flutter pub get --enforce-lockfile` | Pass; lockfile unchanged |
| `dart run build_runner build` | Pass; ignored Drift output not committed |
| `flutter test --no-pub test/note_breakdown_widget_test.dart --reporter expanded` | Final pass, all 8 tests, including strengthened unrounded-total and traversal-order assertions |
| `flutter test --no-pub --reporter expanded` | Pass, all 64 tests; existing engine/storage/blend/recipe/offline regressions included; full run preceded the final two additional assertions, which passed in the focused rerun |
| `dart format --output=none --set-exit-if-changed lib test` | Pass, 26 files, no changes |
| `flutter analyze --no-pub` | Pass, no issues |
| `bash -n tool/verify_release_readiness.sh` | Pass |
| `python3 -m unittest discover -s tool -p 'test_*.py' -v` | Pass, 3 runner failure-path tests |
| `flutter build apk --debug --config-only --no-pub` | Pass |
| In `android`: `JAVA_HOME=/Library/Java/JavaVirtualMachines/jdk-18.0.2.1.jdk/Contents/Home ./gradlew assembleDebug processReleaseMainManifest` | Pass, 129 tasks; existing Gradle/plugin deprecation warnings |
| Python SHA-256 and XML inspection of the newly built debug APK and release merged manifest | Pass; details below |
| `git diff --check`, local Markdown target check, self-review | Pass; bounded presentation/test/docs changes |

An initial direct `flutter build apk --debug --no-pub` failed because Flutter selected host Java 11. The documented config-only + per-command Java 18 Gradle route above succeeded without global configuration changes. Early focused runs corrected test expectations for the existing missing-field order and edit-button label, and replaced a deprecated semantics API; those failed runs are not acceptance evidence.

Hosted existing Flutter CI must pass on the actual PR head before handoff; its results and review status are attached to the PR. Local completion does not substitute for hosted CI or reviewer approval.

## Android candidate and remaining gates

The local debug APK was built from the application source in `7132747` (only test assertions changed while the build ran). Artifact: `build/app/outputs/apk/debug/app-debug.apk`. Release merged manifest: `build/app/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml`. APK SHA-256: `a25b2a2b5a7661e0889df6fd64c473f9ec65c9771419e3314321c331eb1ab4e5`. Manifest SHA-256: `916439076ed61c3d3130e2373a4374d65fe1257afe7822ab00f54afb6a34b3d2`. Resolved minSdk 24 / targetSdk 36; only requested permission is `com.example.scentory.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`, with no Internet, advertising-ID or billing permission. This is a debug build plus manifest inspection, not a signed release audit or installation/device pass.

D16 remains blocked on owner-provided physical Android/iOS devices and an installable iOS build. This candidate still needs note-group/row TalkBack and VoiceOver readout, large-text/source reachability, offline/lifecycle, native traffic and backup/deletion evidence in the [D15 device matrix](D15_REPORT.md). iOS candidate build and physical-device checks were NOT RUN in D20. Final signed AAB/archive audits, metadata/screenshots, accounts/signing, owner/legal/audience/policy/rights/branding approvals and console validation remain open under [STORE_READINESS.md](STORE_READINESS.md).

No distribution, ads, payments, tracking, account creation, server, login or AI API work was performed. No safety, efficacy, manufacturing or time-prediction claim is introduced. [MONETIZATION.md](MONETIZATION.md) gates remain unchanged. Review/merge is the next step after green PR checks; no additional roadmap stage is introduced.
