# D12–14 store readiness — blocked for distribution

Reviewed 2026-12-06 from official sources and this checkout. This is an engineering checklist and draft review material, not legal approval, submitted declarations, or a promise of acceptance. The product audience remains **all ages, including children**, as confirmed through Orca item #6. Google Mobile Ads/UMP code is now present; production requests are disabled by default and debug/profile use Google test banner IDs. This does not change the declared audience or authorize live ad traffic. No real fragrance data or usage limits were added.

## Current requirements and implementation boundary

| Official primary source (checked 2026-11-30) | Requirement relevant to this build | Action / evidence still needed |
| --- | --- | --- |
| [Play Families policy](https://support.google.com/googleplay/android-developer/answer/9893335?hl=en) | Including children requires Families compliance, truthful target-audience/content answers and age-appropriate content. Ads to children/unknown-age users require self-certified SDKs, no interest-based advertising/remarketing, and compliant formats; restricted identifiers must not be transmitted from these users. | Preserve the all-ages decision. Owner must validate individual age bands and regions against actual content, not simply select every band. No adult-only workaround. Keep ads absent. |
| [AdMob Flutter targeting](https://developers.google.com/admob/flutter/targeting) | Configure age treatment before SDK initialization. Current guide uses `ageRestrictedTreatment`; this integration sets child treatment and G maximum content rating before initialization, and skips SDK init for unknown/under-18 eligibility. | Verify native effective configuration on signed artifacts/devices. This setting is not proof of compliance, parental consent, or permission to serve children. |
| [UMP Flutter](https://developers.google.com/admob/flutter/privacy) | Refresh consent information each launch, show required forms/privacy options and gate requests on `canRequestAds()`; avoid duplicate requests and stale locally cached consent. | Code is present; UMP real-device outcomes are unverified. Gate: Android/iOS devices, regions, refusal/withdrawal, offline/form errors, relaunch and no premature requests. SDK consent is separate from age eligibility and parental consent. Core features remain usable. |
| [Apple review guidelines §§1.3, 5.1](https://developer.apple.com/app-store/review/guidelines/) | Kids Category has additional parental-gate, external-link, purchase and third-party data restrictions; privacy policy must be accessible in-app and in metadata. | All-ages intent does not automatically select Kids Category or an age rating. Owner must decide category and complete current questionnaire. No app-controlled external-link or purchase actions are activated; component licenses remain offline. Platform text-selection services still require device review. Draft policy needs owner approval and publication. |
| [Play Data safety](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en) | Declarations cover third-party SDK behavior as well as app code; even no-collection apps need policy/form completion for applicable tracks. | See inventory below; inspect final artifacts before owner signs answers. Local storage alone is not proof of every SDK's behavior. |
| [Apple privacy labels](https://developer.apple.com/app-store/app-privacy-details/) and [SDK requirements](https://developer.apple.com/support/third-party-SDK-requirements/) | Report actual collection including partners; listed SDKs (including Flutter) need privacy manifests and applicable binary signatures. | Audit the release archive, aggregate privacy report and required-reason API usage. Do not invent reason codes or equate a simulator build with a reviewed archive. |
| [Play target API](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en) | New phone/tablet submissions require API 36 or higher from August 31, 2026. | Verify resolved release manifest rather than only `flutter.targetSdkVersion` in source. Recheck at submission. |
| [Apple submission requirements](https://developer.apple.com/news/upcoming-requirements/) | Xcode 26+ and iOS 26+ SDK for uploads since April 28, 2026; iOS deployment target 13+ since September 9, 2026. Updated age questionnaires apply. | Verify archive SDK/deployment target with selected owner signing team and current upload validation. Local Xcode version alone is insufficient. |
| [Play personal-account testing](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en) | Personal accounts created after November 13, 2023 require at least 12 continuously opted-in closed testers for 14 days before applying for production access. | Account type/date and production-access status are unknown. Owner must supply them and arrange any applicable testing; a 14-day engineering roadmap cannot substitute. |

Ads remain disabled for under-18, skipped/unknown, declined, UMP error/offline-unresolved and default states. The neutral eligibility choice appears only in Settings and does not ask for DOB, pressure an adult response or block core app access. Adult self-declaration is not legal or parental consent. UMP refreshes each launch for an adult-selected session and `canRequestAds()` must allow the request. Non-personalized ads alone do not establish compliance. Ads and payment approval remain separate from approval to distribute a free build.

## Issue #28 SDK inventory and gates (checked 2026-12-06)

- Locked Flutter plugin: `google_mobile_ads` 9.2.0. Its Android Gradle dependency is `com.google.android.gms:play-services-ads:25.5.0`, which is listed under current Play Families self-certified Google AdMob minimum 19.0.0 (25.5.0 >= 19.0.0). The iOS podspec resolves `Google-Mobile-Ads-SDK` `~> 13.11` (13.11.x). Sources: [current Families list](https://support.google.com/googleplay/android-developer/answer/12955712?hl=en), [Families policy](https://support.google.com/googleplay/android-developer/answer/9893335?hl=en), [Google Mobile Ads Flutter plugin Android build](https://github.com/googleads/googleads-mobile-flutter/blob/main/packages/google_mobile_ads/android/build.gradle), [plugin iOS podspec](https://github.com/googleads/googleads-mobile-flutter/blob/main/packages/google_mobile_ads/ios/google_mobile_ads.podspec). Recheck exact SDK and certification status before release.
- Plugin declaration includes Google Mobile Ads and UMP. Expected SDK data categories requiring final artifact/console verification include network/device signals, advertising identifiers where available, ad request/delivery/interactions and diagnostics; actual collection, purpose and sharing vary by platform, consent message, region, SDK and served creative. This is an inventory to verify, not final Data safety or Apple privacy answers.
- Android plugin adds `INTERNET`; advertising identifier and merged manifest behavior require final AAB inspection. iOS includes the Google Mobile Ads SDK, UMP and transitive webview support; verify privacy manifests, required-reason API declarations, tracking behavior/ATT applicability and archive report.
- Google test banner IDs and the official Android/iOS test App IDs are used for debug/profile only. A release build is disabled unless the production enable flag, banner unit ID, and platform App ID are explicitly supplied. Live IDs are not hard-coded. No console configuration was changed.
- Remaining gates: publish owner-approved bilingual policy/contact/effective date; configure appropriate UMP messages and privacy-options entry point; verify consent screens and accessibility on both platforms, including offline/error/decline/withdrawal; inspect exact data inventory on final signed AAB/archive; complete truthful store declarations after that review; assess iOS ATT and regional obligations; confirm age/category/regions and production IDs with the owner; recheck SDK certification. No legal/store compliance claim.

## Actual privacy inventory / declaration worksheet

[PRIVACY.md](PRIVACY.md) records locked versions and the bilingual draft. Flutter/localizations render UI; Riverpod manages local state; go_router routes locally; Drift/drift_flutter/sqlite3 persist data; path_provider and its platform implementations locate storage. JNI/native build dependencies are not evidence of an advertising service. No dependency changed in D12–14.

| Data / behavior | Current implementation | Declaration caution |
| --- | --- | --- |
| Recipe and collection names, parts, source refs, catalog/engine versions, timestamps, membership, optional decorative bottle color | Device SQLite; app CRUD/deletion | App does not transmit to developer. SQLite deletion is not secure erasure. User content is not uploaded or shared socially. |
| Language preference | SQLite (`ko`, `en`, `system`) | Not consent, age, identity or purchase entitlement. |
| Search / unsaved blend | Memory | Lost on process termination; no analytics events. |
| Bundled catalog | Three fictional fixtures, unverified distribution rights | No remote data request, real ingredient evidence or validated output. |
| Ads, purchases, tracking, account, remote crash reports | Absent | No revenue, purchase restoration or consent flow to declare as implemented. |
| OS backup/restore and diagnostics | Platform behavior, no custom sync/encryption | Do not promise data never leaves the device or that uninstall erases backups. Validate devices/settings and final artifacts. |

Source Android main manifest has no INTERNET, AD_ID or BILLING permission; debug/profile INTERNET is tooling-only. iOS has no tracking usage string. Final merged manifests, native dependencies and privacy reports must still be inspected. Store answers remain **unsubmitted**; do not declare blanket encryption, legal compliance, a specific rating, or “no collection” solely from this worksheet.

## Draft listing and review notes (owner approval required)

Working title: Scentory (brand/trademark and final identity unresolved).

- Korean short description: 가상 재료로 향 프로필을 탐색하고 레시피를 기기에 저장하세요.
- English short description: Explore fictional scent profiles and save recipes on your device.
- Description draft: Explore three fictional examples, search in Korean or English, adjust relative parts, view heuristic family profiles and save experiments in local collections. View sources and unknown properties. Examples are not real ingredients; results are not validated scent, safety, manufacturing or efficacy predictions. No account, ads or purchases in this build.
- Review path: launch → language switch → catalog/search/source detail → blending lab → add Sun/Petal → inspect estimate → add Wood to observe unavailable profile → save → My recipes → edit/delete → Settings and privacy. No review login or paid unlock is required.
- Screenshots must come from the actual approved release candidate, show fictional/uncertainty labels, use invented local recipe names only, and match both locales and supported device sizes. Do not advertise planned accords, time prediction, real ingredients, PDF export, Pro or ad revenue. Final screenshots/icon/support URL are not supplied here.

## Owner questions / exact distribution blockers — Orca item #6

The coordinator confirmed these facts are unknown; they are not inferred from old monetization proposals. Route answers through item #6 before submission work:

1. What operator/legal entity, privacy/support contact, public policy/support URLs and effective date should the approved bilingual policy use? Who approves its legal wording and retention/backup treatment?
2. Which rights-confirmed markets may receive the build, which age bands genuinely fit its content, and will Apple Kids Category be selected? Who completes regional children/privacy review, IARC/Apple age questionnaires, and applicable trader declarations?
3. What final brand, package/bundle IDs, developer account type/date/production access, signing team and agreements apply? Current `com.example.scentory` and Android debug signing are placeholders, not release identities. Credentials must stay out of source and item comments.
4. Who approves repository/fixture licenses and supplies evidence for any real ingredients? Current unverified fixtures do not satisfy the roadmap's rights gate; no ingredient data should be fabricated to unblock it.
5. Who supplies physical Android/iOS device QA and final signed archive/AAB audits, screenshots, icons, store metadata approval and console validation? See acceptance matrix below. No submission/release is authorized by a passing debug build.

## Acceptance matrix

Automated evidence is recorded in [D12_D14_REPORT.md](D12_D14_REPORT.md). Manual rows remain open, not “passed by inspection.”

| Area | Automated regression coverage | Remaining device/release check |
| --- | --- | --- |
| Offline core | Bundled catalog/search/provenance, blending/save/app recreation/settings while Dart HTTP creation throws; existing CRUD and SQLite disk reopen tests | Airplane mode from cold launch on Android/iOS, save/kill/relaunch/edit/delete; native network observation (HTTP override does not intercept native sockets) |
| Uncertainty/provenance | Missing intensity yields no profile; invalid/zero input; version/source persistence, fictional rights labels | Read notices at all entry points; never present ratios as physical instructions |
| Failure states | Separate recipe/collection errors and independent retry; catalog/preference errors; transaction rollback/migration tests | Storage full/unavailable, interrupted app and backup restore without data-loss claims |
| Accessibility | Korean/English 320px and 2× text tests; home label/contrast/tap-target checks; blend semantics | TalkBack/VoiceOver focus/readout, keyboard, dark/light mode, largest system fonts, landscape and real-device touch |
| Children/consent | All core guidance remains accessible; GMA/UMP 9.2.0 integration code, no adult self-declaration implied as legal/parental consent | Owner age/category review; verify UMP and no-init/no-request behavior on Android/iOS devices; final data audit and console gates before any live traffic |
| Privacy and store binary | Source/locked dependency inventory and local build evidence | Signed release merged manifests, permissions, privacy manifests/reason APIs/signatures, backup/deletion, policy URL and declarations |

Recheck the linked official policies when the release candidate changes or submission becomes possible. No account facts, declarations, signing credentials or legal text approvals are supplied by this milestone.
