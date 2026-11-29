# 수익화 가설
무료 기본 조향 및 도감. Pro 후보: 전체 향료, 고급 어코드, 상세 분석, 무제한 저장, PDF 내보내기.
일회성 9,900~19,900원 가격 실험 제안 (미확정). 향료 판매 제휴는 후속 검토.
서버/API 비용 없는 MVP. 스토어 수수료와 정책 확인. 공개 저장소와 앱 유료 판매는 별개이며 라이선스 선택 필요.
출시 후 사용량과 구매 전환으로 투자 판단. 매출 예측 및 시장 규모는 검증되지 않음.

## D3–4 decision recommendation (2026-11-29)

**Recommend:** keep the initial MVP ad-free; retain a later one-time Pro purchase for unlimited saved experiments/PDF export. If audience evidence justifies ads after D5–9, a standard AdMob banner can coexist with recipes stored only in local SQLite: the ad layer needs network access, the recipe engine/storage does not. This is an architectural assessment, not proof that an integrated SDK collects no data. Do not pass recipe names, notes, formulas, ingredient selections or search queries into ad targeting, analytics or crash breadcrumbs. No ad SDK, identifiers or billing code is added in D3–4.

**Placement:** test one clearly labeled, small anchored adaptive banner on the future home/collection overview, separated from navigation and recipe actions. Reserve space so content does not jump; respect safe areas and text scaling. No banners in blending/editing, results, provenance or uncertainty notices; no app-open ads, interstitials or rewarded gates. Failed/offline ads must leave all core features usable. Pro should remove all ads if ads ever ship, while basic catalog, limitations and source access remain free. Use only test ad units during implementation, as required by the [AdMob banner guide](https://developers.google.com/admob/flutter/banner).

**Release gates before adding an SDK:**

- Finish product screens and choose audience/regions; review age treatment and child/teen restrictions before SDK initialization ([AdMob targeting](https://developers.google.com/admob/flutter/targeting)). Do not infer age from recipe content.
- Inventory the exact SDK/adapter versions and their collection/sharing behavior; publish a privacy policy, complete Play Data safety and App Store privacy disclosures, and review regional consent obligations. Local recipes do not imply a “no data collected” app once advertising is present ([Apple privacy disclosures](https://developer.apple.com/app-store/app-privacy-details/)). Avoid mediation initially to reduce the provider inventory.
- Refresh UMP consent information each launch, present required forms, expose the privacy-options entry point when required and gate requests on `canRequestAds()`. Handle errors without blocking recipes; prevent duplicate requests. Non-personalized ads are not a universal consent exemption ([Google UMP Flutter guide](https://developers.google.com/admob/flutter/privacy)).
- Separately assess iOS ATT before tracking/access to IDFA; UMP is not a substitute for ATT. Respect denied/revoked choices and re-check current regional rules at integration time ([Apple user privacy and data use](https://developer.apple.com/app-store/user-privacy-and-data-use/)).
- Test offline, consent rejection/revocation, SDK errors, accessibility, accidental-tap separation and Pro restore/ad suppression on Android/iOS devices. Establish a deliberate rollout/disable mechanism before production ads.

The existing ₩9,900–19,900 Pro range remains an unvalidated price experiment, not a revenue forecast. Implement store billing only with a useful paid feature, restore/refund/pending handling and a documented offline entitlement policy (see [D1–2 handoff](D1_D2_REPORT.md)). Decide whether to run ads using measured retention, available impressions, net revenue and consent/support costs; no audience or earnings assumption currently supports an ad launch. Actual ingredient rights, product privacy/legal review and store readiness remain open gates.

## D5–7 implementation decision
Keep the MVP ad-free, including its overview: no reserved ad slot is justified by audience evidence yet. No SDK, ad requests, consent implementation, tracking or billing is added. Audience/regions, preferences and revocation, consent flows, exact SDK inventory, Data safety/store privacy declarations and legal metadata remain unimplemented gates; implement and test them before any SDK integration.
