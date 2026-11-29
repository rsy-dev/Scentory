# D1–2 implementation and release handoff

## Scope

Android/iOS Flutter app with Riverpod state and go_router navigation: home → searchable/filterable bundled catalog → detail/provenance. No network, account, AI, advertising or billing integration. Korean UI with English ingredient search; full localization remains D10–11. D3–4 now adds a pure-Dart heuristic engine with explicit missing-data handling; see [engine contract](SCENT_ENGINE.md). No safety limits or validated predictions are supplied.

The bundled three entries are explicitly fictional UI fixtures, not real ingredient evidence. Their rights status remains unverified because the repository has no selected license. Do not ship them as real ingredient content. An actual ingredient requires source verification and permitted reuse metadata; parser checks are a guard against accidental inclusion, not evidence that legal or scientific review occurred.

Provenance records contain stable ID, title, locator, license statement, rights status, verification status, review date and notes. Each ingredient references records; the catalog has a data version. Add specific URLs/document versions, exact attribution/permission terms and review evidence before importing real data. Null CAS/intensity/volatility mean unknown. Family weights and notes in this bundle are fictional labels only.

Drift schema v1 contains recipes and positive relative parts with cascading foreign keys. Recipes pin the catalog version. Bundled catalog data is immutable and is not duplicated into SQLite. CRUD UI and a catalog-version migration policy belong to D8–9; no user recipes are currently created. Drift output is regenerated rather than committed.

D3–4 follow-up: [AdMob/local-recipe compatibility, placement and privacy gates, and Pro recommendation](MONETIZATION.md#d34-decision-recommendation-2026-11-29). No advertising or billing SDK has been added.

## Monetization fit (hypotheses, reviewed 2026-11-29)

Start with a free, ad-free offline exploration MVP. A single later Pro entitlement for unlimited saved experiments and PDF export fits local-first better than an early subscription. Keep provenance, uncertainty notices and basic catalog access free; do not sell safety claims. Prices in MONETIZATION remain unvalidated experiments. Implement the entitlement only alongside a concrete paid feature, with purchase restore, pending/cancel/refund handling and offline access rules; do not use a local boolean as purchase proof.

Ads add network, consent, privacy declarations and distraction to a small offline utility, with no demonstrated audience or revenue. If later justified, test a clearly labeled non-blocking placement away from editing and safety/provenance information; never gate those notices behind rewarded ads. Do not add an SDK until the provider's data collection, consent/age behavior, platform requirements and unit economics are reviewed.

Apple generally requires in-app purchase for digital feature unlocks; storefront-specific exceptions require separate review ([App Review Guidelines, 3.1.1](https://developer.apple.com/app-store/review/guidelines/)). Google Play likewise has billing requirements and exceptions for digital purchases ([Payments policy](https://support.google.com/googleplay/android-developer/answer/10281818?hl=en)). Ads remain part of the app's policy responsibility ([Google Ads policy](https://support.google.com/googleplay/android-developer/answer/9857753?hl=en)). This is a design assessment, not a completed store-policy/legal approval.

Before release: verify developer accounts, app identity/trademark and signing IDs (currently com.example.scentory), repository and dataset licenses, attribution, store privacy/data-safety forms, age rating, billing contracts and regional rules. Validate on physical Android/iOS devices, including offline behavior and accessibility. Current fictional demo is an engineering milestone, not a store-ready product. Store submission and paid transactions are separate handoffs.

## Validation and review

- `dart run build_runner build`: schema generation passed; generated Dart excluded from Git.
- `dart format --output=none --set-exit-if-changed lib test`: passed.
- `flutter analyze`: no issues.
- `flutter test`: 10 tests passed (catalog provenance/search/rejection, SQLite reopen/constraints/cascade, navigation/search/detail/empty/error UI).
- `flutter build ios --simulator --debug --no-codesign`: passed with Xcode 27.2.
- Android `assembleDebug`: passed with JDK 18 using `JAVA_HOME=/path/to/jdk ./gradlew assembleDebug` from the Android directory. The local Flutter auto-detected Java 11 and its direct APK command failed; CI explicitly installs JDK 17. Gradle/AGP template and transitive JNI deprecation warnings remain, with no build failure.

Local macOS SDK execution initially stalled in dyld; an identical temporary copy of the signed Dart AOT runtime allowed validation, and the original SDK executable was restored afterward. This workaround is not part of the repository. No physical-device or store distribution validation was performed.

Self-review checked scope, fixture labeling and source guards, local-only runtime, database constraints, error/empty UI, secret/signing information and generated-file exclusions. No independent reviewer approval is implied.
