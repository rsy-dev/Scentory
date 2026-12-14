# D26 — existing advertising consent gates: implementation and evidence

Status (2026-12-14 KST): **bounded code/test implementation complete; stacked PR review pending; ads, billing and release NOT APPROVED**. This report executes [D26](D26_PLAN.md) on the existing #29 candidate. It does not close D16, change the all-ages audience, or authorize #29 to merge.

## Candidate and ownership

- Latest main inspected: `aa6a12a0355e283e3e8799761276c371341bd5cb`, including merged [PR #44](https://github.com/rsy-dev/Scentory/pull/44).
- Existing [PR #29](https://github.com/rsy-dev/Scentory/pull/29): OPEN / draft at `8a98f7987df00da297f0f05cfc06f7ee50b255f7`, branch `feature/issue-28-admob`. Its branch, description, draft status and release gates were not changed.
- Coordinator approved a stacked D26 PR targeting `feature/issue-28-admob`, with latest main brought into the validation branch. Integration baseline: `5c3d504`; D26 implementation: `1dcbb3546d8520d61ad8859e42be883996e9264e`; final privacy-uncertainty correction and tested code: `182b7899b7a83a265960d3f11e6564fa16fd624d`.
- Dispatch: task `task_1426f0e0d334`, dispatch `ctx_b7f1b2b22664`. No helper workers were used.
- The comparison against #29 also contains inherited main changes: D25 handoff/plan/report, D26 plan/roadmap, and the two already-merged notice corrections from #43. These are not new D26 implementation. The D26 implementation commits themselves change only the controller/adapter, app lifecycle and existing Settings wiring, and focused tests.

## Reproduced gap and bounded corrections

Before the controller changes, `flutter test test/ads_controller_test.dart --plain-name 'saved adult eligibility restores on cold start'` failed: expected adult eligibility `true`, actual `false`. The original restore guard rejected the initial unknown/off state before applying the stored choice.

The controller now restores eligibility without treating storage as consent, refreshes UMP before readiness, orders preference writes, and gives newer explicit choices precedence over old reads and completions. A separate operation generation invalidates work at consent, configuration, initialization, sizing, loading and callback boundaries. Refresh, privacy options, off, background and disposal remove the app-controlled banner immediately. Consent UI is serialized; repeated taps and Home sizing calls do not create duplicate requests. Initialization already performed is recorded, not claimed undone.

`AdSdk` isolates SDK entry points for deterministic fakes. The real adapter retains child treatment and G content rating before Mobile Ads initialization, the existing empty ad request, test-unit selection, and production default-off/identifier checks. It never returns acceptance from UMP status plus `canRequestAds()`: the configured-message/purpose refusal distinction is unresolved, so **the real adapter blocks all banners, including test banners**. Only the fake supplies an accepted decision to exercise the downstream contract.

Settings retains a required privacy-options entry after local ads-off, waits for the privacy form result, handles errors, and distinguishes ads-off from Google consent withdrawal. Cached requirement lookup on restore is a read-only SDK status query, not an automatic consent update/form for ineligible users. Entries can be restored when that SDK query reports required; persistence and unknown/error behavior still need native verification. The ko/en age choices have equal button styling, no DOB input, no app-access reward, one dialog at a time, and scrolling for large text. The stale SDK-free Settings sentence is corrected for this candidate. The existing Home placement is unchanged; its existing load calls are tested against the stricter controller. App lifecycle wiring replaces the duplicate launch refresh with pause/resume invalidation and re-evaluation.

## Acceptance evidence

| D26 case | Observable automated result |
| --- | --- |
| Fresh, skip, under-18, unknown/corrupt preference, off | No automatic consent update/form, initialization or load; only cached privacy-requirement lookup on restore. Ineligible explicit privacy access remains separate. Existing offline catalog/source/blend/save/recipe/settings regression passes. |
| Saved adult / relaunch | Eligibility restores; current update and required form precede readiness. Old adult reads and read failures cannot override a newer off choice; no persisted consent grant. |
| Adult with a synthetic accepted decision | Required form completes before configuration and initialization; one initialization path; overlapping taps and sizing produce one Home load. This is fake-adapter evidence, not an available native acceptance mapping. |
| Refusal, withdrawal, indeterminate mapping | No new initialization/load; stale banner removed; late callbacks ignored. Android/iOS status and request-permission combinations never make the real adapter return accepted. |
| Update/form/offline-unresolved/storage failure | Failure blocks ads, including after a previous successful fake session; retry runs a fresh eligibility/SDK check. Serialized writes prevent an older adult write overtaking off. Persistence errors do not erase recipes; an unsuccessful disk write cannot be claimed persisted across relaunch. |
| Off, age change, disposal, background during await | Parameterized checks at update, requirement lookup, required form, decision, configuration, initialization, sizing, load and privacy form; persistence boundaries also checked. No subsequent stale call or banner resurrection. Resume refreshes without claiming native SDK uninitialization. |
| Required privacy options | Visible and enabled after ads-off; callback completion/error and withdrawal handled; repeated entry calls coalesced; previously known required entry retained on error or unknown SDK requirement status. |
| UI/offline | Ko/en 320px/2× Settings dialog and privacy-entry labels/focus/tap semantics and target sizes; 320px Home regressions at 1×/2×/3×; pending/blocked banner leaves navigation usable. No user recipe/catalog/search/blend content enters the adapter. Real loaded platform-view geometry and native accessibility/network behavior are not proven. |

## Exact local checks

Flutter **3.47.9**, Dart **3.13.7**. No SDK/dependency versions changed.

- `flutter pub get` — passed; lockfile unchanged by D26.
- `dart run build_runner build` — passed; generated files remain ignored.
- `flutter test test/ads_controller_test.dart test/ad_sdk_test.dart test/ads_widget_test.dart test/home_widget_test.dart test/release_qa_test.dart` — **107 passed** on final code/test commit `182b789`.
- `flutter test test/ads_controller_test.dart --plain-name 'during privacy form'` — **4 passed** on the final additions.
- `flutter test` — **185 passed** on final code/test commit `182b789` (72 controller, 22 SDK adapter, 3 ad widget tests; remaining tests are existing regressions).
- `dart format --output=none --set-exit-if-changed lib test` — passed, zero changes.
- `flutter analyze` — passed, no issues.
- `bash -n tool/verify_release_readiness.sh` — passed.
- `python3 -m unittest discover -s tool -p 'test_*.py' -v` — **3 passed**.
- `flutter build apk --debug` — passed. Built from final application source `182b789`. APK SHA-256: `e3ce092aa26acc46c99a02f844613c9e905dd88e43ae4acd28e89af3755071c6`. No installation or execution performed. Gradle reported deprecated-API notes; no build failure.
- `git diff --check` — passed. Full implementation diff self-reviewed against the integration baseline and stacked comparison; no dependency, platform, data, engine, billing or unrelated release-gate changes introduced by D26.

GitHub checks on the final PR head are recorded in the PR; these local checks do not establish a signed release or physical-device result.

## Unresolved requirements and release boundaries

1. **Refusal mapping / RG-F1:** no owner-approved UMP message and reliable SDK-supported purpose/refusal mapping is supplied. The [official Flutter UMP guide](https://developers.google.com/admob/flutter/privacy), rechecked 2026-12-14, describes request eligibility and privacy entry points, not evidence of this product's stronger per-purpose refusal contract. No consent-string bits are guessed. An owner must resolve the exact message, purposes and refusal/withdrawal behavior before a separately reviewed adapter change could permit ads; a build flag cannot resolve this.
2. **Native behavior:** fake and mocked-channel checks cannot establish vendor collection, remaining native activity after initialization/disposal, actual required-entry persistence, native form lifecycle, physical-device accessibility, platform-view geometry, or regional refusal/offline behavior. No native SDK was initialized against live services in these tests. D16 and RG-M1–M6 / RG-F1 remain blocked/not run where evidence is missing.
3. **Existing #29 Android release blocker:** `android/app/build.gradle.kts` requires production enable and non-test IDs for release assemble/bundle tasks, including an intended ads-off release. This was inspected, not bypassed or changed; no production IDs or release build were attempted. Main remains the SDK-free fallback.
4. **Owner/store gates:** policy/contact, markets/age/Kids decision, ATT applicability, exact native SDK review, declarations, signing/accounts, rights/brand, physical Android/iOS candidates, rollout/disable ownership and store acceptance remain open in the [existing register](RELEASE_GATE_REGISTER.md). Pro is deferred. No fragrance data, safety/manufacturing claims, console changes, billing, signing, submission or live traffic were added.
