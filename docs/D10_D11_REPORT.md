# D10–11: localization and release readiness

Implemented 2026-11-30. This milestone is ready for code review, **not store distribution**. All ingredient examples remain fictional; no real-data, scent-validation or safety claim was added.

## Changes

- `lib/main.dart`, `lib/presentation/language.dart`: persistent Korean/English selection and optional device language; Korean remains the initial/default/unsupported-language fallback. Device locale changes update custom text and Flutter controls together. Existing navigation and unsaved blend state survive language changes. User-entered recipe/collection names and original source/license text are preserved rather than machine-translated.
- `lib/data/database.dart`, `lib/data/providers.dart`: Drift v3 language preference with input validation, unknown-value fallback and v1/v2 preservation. Language read failure offers retry in settings; write failure retains the prior selection and displays a translated error. A delayed initial read cannot overwrite a selection. No consent or ownership boolean is persisted. Regenerate ignored Drift output with `dart run build_runner build`.
- `lib/presentation/settings_screen.dart`, `catalog_screen.dart`: settings navigation, bilingual offline privacy draft, actual advertising/consent/Pro availability, limitations and component license access. Provenance statuses are translated while source evidence remains verbatim; English result counts handle the singular case. Existing catalog/blend/recipe notices remain accessible and free.
- `ios/Runner/Info.plist`: declares Korean and English support to iOS.
- `docs/PRIVACY.md`: bilingual draft grounded in app storage, dependency inventory, Android debug/profile permissions and OS backup limitations. Operator/contact/URL/effective date remain explicit release blockers, not fabricated metadata.
- `docs/MONETIZATION.md`: reviewed official Apple/Google digital billing requirements and defined a future non-consumable adapter/entitlement boundary. No product/price approval or receipt-validation architecture exists yet, so live billing is deliberately unimplemented. Google backend verification recommendations conflict with the no-server MVP and require an explicit later security/product decision. No SDK, network calls, ads, tracking prompts, purchase charges or store submission.

## Verification

- Generated Drift schema locally; generated output remains ignored.
- Formatting and `git diff --check`: passed.
- `flutter analyze`: no issues.
- Full `flutter test`: 29 passed. Existing catalog/search/detail, blend input/profile and bilingual recipe CRUD tests run against local test databases. Five focused preference tests cover disk reopen/invalid values, v2 recipe preservation, stored/device locale changes and fallback, read/write errors and retry, and 320px layouts with 2× Korean/English text. Existing migration test covers v1→v3.
- `flutter build ios --simulator --debug --no-codesign --no-pub`: passed; `build/ios/iphonesimulator/Runner.app`.
- Android `JAVA_HOME=/Library/Java/JavaVirtualMachines/jdk-18.0.2.1.jdk/Contents/Home ./gradlew assembleDebug` from `android`: passed; `build/app/outputs/apk/debug/app-debug.apk`. Direct `flutter build apk --debug --no-pub` first failed because the host auto-selects JVM 11; no global Flutter/Java configuration was changed. Gradle/AGP/JNI deprecation warnings remain from the existing toolchain.

Self-review checked preference migration/error behavior, locale consistency, unchanged engine/data fixtures, honest unavailable consent/purchase UI, policy wording versus actual code/dependencies, and generated-file/secret exclusions. No independent review, physical-device run, signed release build, privacy audit, purchase sandbox test or legal approval is implied.

## Remaining release gates

Real ingredient evidence and reuse rights; repository/data license and brand/app identity (`com.example.scentory` still used); finalized operator/contact/privacy URL and audience/regions; final SDK/merged-manifest and store privacy review; physical-device offline/accessibility/backup validation. Pro requires an approved useful paid feature, store agreements/test setup and verified purchase/restore/refund/offline design before implementation or charging. Advertising requires the earlier consent/platform test gates before integration. D12–14 and store submission remain open.
