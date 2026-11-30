# D12–14 engineering QA and store preparation

Implemented 2026-11-30 from main `f2cec6f` (PRs #4 and #5 merged). **Engineering preparation only; store submission is blocked.** Roadmap D12–14 remains unchecked because submission, rights, owner declarations and device acceptance are incomplete. No ads/payments, network service, new dependency, real ingredient data, legal approval or manufacturing/safety/efficacy claim was introduced.

## Changes and review

- `lib/presentation/settings_screen.dart`: Korean/English virtual-use guidance explicitly distinguishes on-screen ratios from real mixing/skin application, explains that allergy/toxicity/usage-limit/efficacy assessment is unavailable, and invites children to read unfamiliar guidance with a guardian. Existing privacy draft, source limitations and free access remain.
- `lib/presentation/recipes_screen.dart`: recipe and collection stream errors now identify which data failed, with separate retry actions; a read failure cannot masquerade as an empty collection.
- `test/release_qa_test.dart`: independent recovery of both list errors; real bundled catalog search/source notice, blend save, widget/provider recreation and privacy guidance with Dart HTTP-client creation forbidden; Korean/English home accessibility label, Android/iOS target-size and contrast guidelines. HTTP interception is not a native network audit; widget recreation uses the same in-memory database. Existing storage tests separately verify physical database reopen and exact ratios/provenance.
- `test/preferences_test.dart`: scroll to the localized Pro section after language changes instead of assuming it remains materialized in a lazy list. Existing 320px/2× bilingual settings tests include the new guidance.
- `docs/STORE_READINESS.md`: current official policy matrix, actual privacy worksheet, honest bilingual listing draft/reviewer path, children/consent gates, device acceptance matrix and precise owner questions for Orca item #6. README, roadmap, privacy and monetization notes link or align with these decisions.

Self-review checked bilingual guidance, recoverable error semantics, unchanged deterministic engine/fixtures/schema/dependencies, unknown rights status, offline/privacy scope and absence of invented consent/purchase evidence. Policy research identified the current AdMob targeting API transition, Play API 36 requirement and Apple SDK/age-rating requirements; no future SDK configuration is claimed implemented. No independent human review is implied.

## Verification

Toolchain: Flutter 3.47.9 / Dart 3.13.7, Xcode 27.2. Local generation completed; generated files remain ignored.

- Formatting and `git diff --check`: passed.
- `flutter analyze`: no issues.
- Full `flutter test`: 33 passed (29 existing plus four D12–14 cases).
- `flutter build ios --simulator --debug --no-codesign --no-pub`: passed; `build/ios/iphonesimulator/Runner.app`.
- Android: Flutter's direct debug build selected host Java 11 and failed the existing Gradle compatibility check. After Flutter generated the ignored wrapper, `JAVA_HOME=/Library/Java/JavaVirtualMachines/jdk-18.0.2.1.jdk/Contents/Home ./gradlew assembleDebug processReleaseMainManifest` from `android` passed. No global Java/Flutter configuration changed. Artifact: `build/app/outputs/apk/debug/app-debug.apk`; existing AGP/JNI/Gradle deprecation warnings remain.
- Generated release merged manifest (`build/app/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml`): target SDK 36, minimum 24; no INTERNET/AD_ID/BILLING permission. It contains an app signature-level receiver permission and AndroidX initialization/profile installer entries. This is manifest-generation evidence, not a signed release/AAB audit.
- Simulator bundle Info.plist: minimum iOS 15.0, `iphonesimulator27.2`, Xcode 2720. Flutter framework privacy manifest is present with tracking false, empty collection/tracking-domain arrays and declared file-timestamp/system-boot-time reasons. That framework declaration does not certify all app/native dependencies; aggregate signed-archive privacy review is still required.

## Distribution blockers / item #6

Unknown owner facts: operator/contact/public policy and support URLs/effective date/legal approval; rights-confirmed regions, specific age bands/Apple Kids Category and regional children/privacy review; final app identities, branding/licenses, developer account type/date and production access, agreements/signing. Missing acceptance evidence: physical-device offline/accessibility/backup tests, signed archive/AAB privacy and native behavior audits, final icon/screenshots/metadata and console validation. Current fixtures retain unverified distribution rights; no new real dataset is licensed here.

The intended audience is already all ages including children; that is not an open question to bypass. Ads remain blocked on Families eligibility, exact child-directed settings, UMP real-device verification and Apple/regional review; there is no SDK to verify now. Payments retain the existing approved-product/verification/restore/offline gates. Owner questions and the manual matrix are in [STORE_READINESS.md](STORE_READINESS.md). No submission or release occurred.
