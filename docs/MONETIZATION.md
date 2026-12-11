# 수익화 가설

## 현재 우선순위 — D15 계획

무료·광고 없는 SDK-free MVP의 출시 증빙을 먼저 준비합니다. 전 연령(어린이 포함)은 확정된 대상이며 성인 전용으로 바꾸어 게이트를 우회하지 않습니다. [D15 실행 순서와 완료 기준](D15_PLAN.md), [출시 차단 조건](STORE_READINESS.md)을 따릅니다.

- **현재:** 기존 기능과 무제한 로컬 저장은 무료입니다. 광고·결제·추적·동의 SDK를 추가하거나 계정/콘솔을 설정하지 않습니다. 무료 배포도 사용권·개인정보·연령·실기기·서명/스토어 증빙 없이는 차단됩니다.
- **Pro 후보:** 유용한 추가 기능(예: PDF 내보내기)의 가치 검증 후 일회성 비소모품 결제를 검토합니다. 기존 레시피·출처·저장 한도에 소급 과금하지 않습니다. 가격은 미승인이고, 서버 없는 MVP와 영수증 검증/복원/환불/오프라인 권한의 충돌 해결 전 구현하지 않습니다.
- **AdMob:** #28 구현에서는 Home browse 화면의 하단에 최대 1개의 명확히 표시된 anchored adaptive banner를 둘 수 있습니다. 앱 접근과 분리된 성인 eligibility 자기 선언 및 매 실행 UMP 갱신을 거쳐 `canRequestAds()` 허용 후에만 요청합니다. 선언은 법적/보호자 동의가 아니며 모든 연령·unknown/거부/error/offline 미해결 사용자는 계속 광고 없이 사용합니다. 기본값은 꺼짐이며 Settings에서 끌 수 있습니다. 이 코드는 법률 또는 Play/App Store 준수를 주장하지 않습니다. 운영자 privacy policy, 콘솔 메시지와 실제 최종 바이너리 데이터 점검, 지역별 동의 및 iOS 검토가 남아 있습니다.
- **측정:** 테스트 광고는 개발 검증용이며 수익·수요·전환의 증거가 아닙니다. 현재 매출, 광고 수익성, Pro 전환율 증거는 없습니다. D15에서 분석 SDK나 매출 예측을 추가하지 않습니다.

아래는 결정의 이력입니다. 초기의 “무제한 저장 Pro”와 가격/광고 배치 제안은 현재 승인된 범위가 아니며 위 우선순위와 D10–14 게이트가 우선합니다.

## 초기 탐색 (현재 승인 아님)
무료 기본 조향 및 도감. Pro 후보: 전체 향료, 고급 어코드, 상세 분석, 무제한 저장, PDF 내보내기.
일회성 9,900~19,900원 가격 실험 제안 (미확정). 향료 판매 제휴는 후속 검토.
서버/API 비용 없는 MVP. 스토어 수수료와 정책 확인. 공개 저장소와 앱 유료 판매는 별개이며 라이선스 선택 필요.
출시 후 사용량과 구매 전환으로 투자 판단. 매출 예측 및 시장 규모는 검증되지 않음.

## D3–4 decision recommendation (2026-11-29)

**Recommend:** keep the initial MVP ad-free; retain a later one-time Pro purchase for unlimited saved experiments/PDF export. If audience evidence justifies ads after D5–9, a standard AdMob banner can coexist with recipes stored only in local SQLite: the ad layer needs network access, the recipe engine/storage does not. This is an architectural assessment, not proof that an integrated SDK collects no data. Do not pass recipe names, notes, formulas, ingredient selections or search queries into ad targeting, analytics or crash breadcrumbs. No ad SDK, identifiers or billing code is added in D3–4.

**Placement:** one clearly labeled standard anchored adaptive banner at the bottom of Home browse overview only. Blend/editor and recipe editing have no ads. Errors/no fill remove the banner cleanly; core features remain usable. No app-open, interstitial, rewarded, native or mediation ads. Debug/profile use official test banner IDs. Release stays disabled unless both explicit `ADMOB_PRODUCTION_ENABLED=true` and `ADMOB_BANNER_UNIT_ID` are provided; live IDs are not hard-coded. Application IDs must be injected via local platform config. See the [AdMob banner guide](https://developers.google.com/admob/flutter/banner).

**Release gates before adding an SDK:**

- Finish product screens and choose audience/regions; review age treatment and child/teen restrictions before SDK initialization ([AdMob targeting](https://developers.google.com/admob/flutter/targeting)). Do not infer age from recipe content.
- Inventory the exact SDK/adapter versions and their collection/sharing behavior; publish a privacy policy, complete Play Data safety and App Store privacy disclosures, and review regional consent obligations. Local recipes do not imply a “no data collected” app once advertising is present ([Apple privacy disclosures](https://developer.apple.com/app-store/app-privacy-details/)). Avoid mediation initially to reduce the provider inventory.
- Refresh UMP consent information each launch, present required forms, expose the privacy-options entry point when required and gate requests on `canRequestAds()`. Handle errors without blocking recipes; prevent duplicate requests. Non-personalized ads are not a universal consent exemption ([Google UMP Flutter guide](https://developers.google.com/admob/flutter/privacy)).
- Separately assess iOS ATT before tracking/access to IDFA; UMP is not a substitute for ATT. Respect denied/revoked choices and re-check current regional rules at integration time ([Apple user privacy and data use](https://developer.apple.com/app-store/user-privacy-and-data-use/)).
- Test offline, consent rejection/revocation, SDK errors, accessibility, accidental-tap separation and Pro restore/ad suppression on Android/iOS devices. Establish a deliberate rollout/disable mechanism before production ads.

The existing ₩9,900–19,900 Pro range remains an unvalidated price experiment, not a revenue forecast. Implement store billing only with a useful paid feature, restore/refund/pending handling and a documented offline entitlement policy (see [D1–2 handoff](D1_D2_REPORT.md)). Decide whether to run ads using measured retention, available impressions, net revenue and consent/support costs; no audience or earnings assumption currently supports an ad launch. Actual ingredient rights, product privacy/legal review and store readiness remain open gates.

## D5–7 implementation decision
Keep the MVP ad-free, including its overview: no reserved ad slot is justified by audience evidence yet. No SDK, ad requests, consent implementation, tracking or billing is added. Audience/regions, preferences and revocation, consent flows, exact SDK inventory, Data safety/store privacy declarations and legal metadata remain unimplemented gates; implement and test them before any SDK integration.

## D10–11 readiness decision (2026-11-30)

Keep all implemented features free and ad-free. No Pro SKU, price, entitlement preference, SDK, purchase button or live transaction is added. The earlier price range is historical brainstorming, not an approved price. The app now exposes offline privacy/limitation notices and a clear unavailable Pro status. Language is the only persisted preference; a local toggle must never represent verified ownership or advertising consent. There is no current ad consent to collect or revoke. Adding a fake consent switch now would imply processing that does not exist.

A later one-time **non-consumable** Pro can be evaluated once a useful paid capability (for example PDF export) is implemented and approved. Existing recipe storage is free and unlimited: do not retroactively lock recipes or provenance. Price must come from localized store product metadata after product approval; never hardcode or infer it from these notes.

### Proposed boundary (design only; not a working billing implementation)

Keep the pure Dart scent engine and recipe storage unaware of purchases. A future platform adapter owns store availability, localized product details, purchase/restore requests and transaction updates. An entitlement controller consumes verified store evidence, with states unavailable, loading, free, pending, entitled and error; cancellation returns to the prior entitlement, never to purchased. Only verified purchased/restored events grant access. Deduplicate transaction IDs and complete/acknowledge successful purchases as required; interrupted launches must reconcile unfinished updates. Never consume a non-consumable. Refund/revocation removes only future premium capability, preserving users' saved work. Expose restore and support paths when a real product exists; do not imply restore works today.

Define offline cache validity, restore on a new installation, store-account changes, verification failures and revocation reconciliation before implementation. A local boolean is not evidence. Google recommends secure backend verification and acknowledgement, which conflicts with the MVP's no-server scope: resolving that integrity tradeoff is a **product/security gate**, not permission to silently add a server or ship unverified client receipts. Until a reviewed solution and platform test setup exist, billing remains unavailable. No production billing keys, product IDs or prices belong in this milestone.

### Official policy review and test gates

Checked 2026-11-30: [Apple App Review Guidelines §3.1.1](https://developer.apple.com/app-store/review/guidelines/#in-app-purchase) requires IAP for digital functionality unlocks and a restore mechanism for restorable purchases; storefront-specific exceptions require a separate current review. [Google Play Payments policy guidance](https://support.google.com/googleplay/android-developer/answer/10281818?hl=en) includes digital app features and one-time products in Play Billing requirements, subject to stated exceptions. [Google billing security guidance](https://developer.android.com/google/play/billing/security) recommends server-side verification before entitlement. This is readiness research, not legal approval or approval to charge.

Before any live ads or charges: approve useful product/price/audience/regions; complete privacy policy and store declarations; establish app identities, agreements/signing and sandbox/test accounts; implement receipt verification, restore, pending/cancel/error/refund and offline behavior; test both platforms without real charges, including interrupted/repeated events and accessibility. Ad consent/withdrawal and any ATT requirements must be implemented only for an actual reviewed SDK, with SDK-derived current status (not a stale preference) controlling initialization/requests. Recheck official requirements and the selected SDK versions then. No store submission is part of D10–11.

## Issue #28 SDK and release gates (sources checked 2026-12-06)

- Flutter plugin `google_mobile_ads` 9.2.0 resolves Android `play-services-ads` 25.5.0 (plugin Gradle declaration) and iOS `Google-Mobile-Ads-SDK` 13.11.x (`~> 13.11` podspec). Android 25.5.0 exceeds the current Families self-certified Google AdMob minimum 19.0.0. Recheck exact versions and current certification immediately before every release; certification is not a blanket compliance guarantee. Sources: [Families self-certified SDK list](https://support.google.com/googleplay/android-developer/answer/12955712?hl=en), [plugin Gradle config](https://github.com/googleads/googleads-mobile-flutter/blob/main/packages/google_mobile_ads/android/build.gradle), [plugin podspec](https://github.com/googleads/googleads-mobile-flutter/blob/main/packages/google_mobile_ads/ios/google_mobile_ads.podspec).
- The implementation uses an eligibility-only neutral settings dialog (no DOB, pressure, access block or adult prompt on launch). Only explicit adult self-declaration enters UMP. Under-18/skip/unknown/error/offline unresolved/declined/ads-off must not initialize Mobile Ads or request an ad. Adult selection refreshes UMP on launch and before first ad; each request waits for `canRequestAds()`. Adult self-declaration does not constitute parental/legal consent.
- Before eligible SDK initialization, request configuration sets `AgeRestrictedTreatment.child` and `MaxAdContentRating.g`. Underage and unknown users do not initialize the SDK at all. This configuration is a conservative request setting, not proof of compliance.
- The SDK can declare/observe network, device/advertising identifier, diagnostics and ad delivery events depending on version, region, UMP message, consent and served creative. The exact inventory, purpose and sharing must be extracted from final signed AAB/archive and SDK console/artifact evidence. This document does not fill Play Data safety or Apple privacy answers.
- Owner/operator gates: approve and publish final bilingual privacy policy/contact/effective date; configure reviewed UMP messages and privacy options in the console; confirm regional/age/category obligations, app IDs and production unit ID; review actual SDK data and disclosures; separately review iOS ATT/tracking and regional consent; device test all eligibility/consent/offline/failure/revocation paths; recheck SDK certification and signed artifacts. No Google Console changes were made. No legal or store compliance claim is made.

## D12–14 children and submission gate

The user-confirmed audience includes all ages and children. Earlier “choose audience” notes must not be interpreted as permission to switch to adults only. Keep ads/payments disabled; the [current policy matrix and owner blockers](STORE_READINESS.md) supersede historical targeting assumptions. The current AdMob guide now describes age-restricted treatment replacing deprecated TFCD/TFUA flags: select and verify the exact future SDK before implementation. Families compliance, child-directed request configuration and UMP real-device verification are mandatory future-ad gates, alongside Apple/regional requirements. No SDK is present to test today, no fake consent is stored, and test ads are not revenue.
