# D15 — reproducible local release evidence

Status: **local engineering evidence complete; see [D15_REPORT.md](D15_REPORT.md)**. This document plans one stage only. D15 completion will mean local engineering evidence is reproducible, not that distribution, monetization or legal compliance is approved. D12–14 remains open.

## Basis and scope

Baseline: merged main `b028f7c6ad4af2df2491ad9c39f8b70d9a3bc153`, [PR #6](https://github.com/rsy-dev/Scentory/pull/6) and its [validation/release-blocker comment](https://github.com/rsy-dev/Scentory/pull/6#issuecomment-7265109287). The item #6 owner gates are recorded in [STORE_READINESS.md](STORE_READINESS.md); they remain unresolved. Prior test/build results in [D12_D14_REPORT.md](D12_D14_REPORT.md) are historical evidence, not a new D15 run.

The next implementable task is a small local verification runner and evidence worksheet for the existing Flutter app. No owner credentials are needed for source checks, automated tests, Android debug/merged-manifest inspection or unsigned iOS simulator checks when local SDKs are available. Missing toolchains must be reported as blocked checks, never silently skipped as passing.

Preserve local-first Flutter/Dart, the independently tested deterministic pure Dart engine, fictional fixtures with their existing unverified rights labels, and free unlimited recipe storage. No real ingredient data, safety limits or validated scent/safety claims may be introduced. No product feature, schema migration, dependency upgrade, server, login, AI API, ads/billing/consent SDK, signing configuration or generated source is part of D15. Account, legal, console, monetization, deployment and publication operations are outside this stage.

## Ordered work and acceptance criteria

Complete one row before the next; owner evidence can remain blocked throughout. Paths below are proposed deliverables, not existing implementations.

| Order | Work / deliverable | Acceptance criteria |
| --- | --- | --- |
| 1 | Establish the candidate and evidence worksheet in `docs/D15_REPORT.md` | Record commit, dirty-tree status, date, Flutter/Dart, Java/Android and Xcode availability; link the D12–14 baseline and list each external gate below as blocked with owner and required evidence. Do not reuse old results as current passes or store credentials/personal data. |
| 2 | Add one local runner, `tool/verify_release_readiness.sh`, and concise usage in the report | Run required generation locally, Dart formatting check, Flutter analysis and tests; build Android debug and generate the release merged manifest; on macOS with Xcode, build the iOS simulator without signing. Preserve command exit codes, record command/tool versions and artifact paths, and return nonzero for required failures/unavailable checks. Use an explicit per-invocation Java path when needed, without changing global configuration. No package upgrades, signing, upload, console access or generated-file commits. |
| 3 | Add artifact inspection results to that report | Record resolved Android minimum/target SDK and permissions from the generated release manifest; flag unexpected INTERNET/AD_ID/BILLING permissions for investigation. Record simulator SDK/minimum OS and available privacy manifests, distinguishing declared fields from verified native behavior. Report missing/unreadable artifacts as blocked or failed. Include artifact hashes and candidate revision so evidence cannot be mistaken for another build. Do not call a debug APK or simulator bundle a signed release audit. |
| 4 | Exercise the runner and prepare the physical-device handoff in the report | Show one successful local run where tools exist, plus meaningful failure-path verification (missing prerequisite and failed check propagate nonzero without a false pass). Reuse existing engine/offline/storage/accessibility coverage; add tests only for new runner behavior or an identified gap. Map every manual row in STORE_READINESS to Android/iOS steps, expected outcome, device/OS/build fields and empty evidence/result fields explicitly marked NOT RUN. Cover cold airplane-mode use, save/kill/relaunch/edit/delete, native network observation, backup/deletion, interrupted/storage failure, TalkBack/VoiceOver, both locales, large text and OS text-selection services. |
| 5 | Self-review and close local evidence only | Check the diff for scope, truthful claims, unchanged data/engine/dependencies, no secrets or generated artifacts, working local links and `git diff --check`. Summarize passed/failed/blocked checks separately with exact commands and evidence locations. Mark D15 complete only when rows 1–4 have actual local evidence; missing platform tools leave it open. Keep D12–14, physical-device acceptance and all owner gates open until their own evidence exists. |

The runner checks the current SDK-free implementation; it must not assert legal compliance or infer store eligibility from a permission list. Do not hardcode policy deadlines as permanent truths. Recheck the official sources linked in STORE_READINESS when auditing a candidate against submission requirements; record source/date and any unresolved discrepancy. D15 planning does not refresh or certify the earlier policy review.

## External evidence ledger — blocked, not prerequisites to start local work

These gates carry forward item #6 without inventing owner answers. Record references to approved evidence, not secrets, in the eventual report.

| Gate / responsible party | Evidence required to unblock | Status and effect |
| --- | --- | --- |
| Operator / owner and legal reviewer | Operator identity, privacy/support contacts, approved bilingual policy, effective date, public policy/support URLs, retention/backup wording | **Blocked:** no supplied approval or publication; prevents distribution. Drafting a worksheet does not approve or publish policy. |
| Audience / owner and regional reviewer | Rights-confirmed markets, specific age bands, Apple category decision and current questionnaires/declarations; children/privacy review | **Blocked:** all ages including children is fixed, but bands/category/regions remain unapproved. Do not collect birth dates or invent parental consent to resolve this. |
| Rights and branding / owner and rights holders | Repository/fixture license approval, final brand/trademark decision; provenance and redistribution evidence for any future real dataset | **Blocked:** fictional status is not a license. No substitution with invented real ingredient values, citations or usage limits. |
| Identity and store access / owner | Final package/bundle IDs, account type/date, production-access/testing obligations, agreements and signing team | **Blocked:** placeholders/debug signing remain unsuitable for release. Record nonsecret confirmation only; no accounts, signatures or console changes in D15. |
| Device and final artifacts / owner or designated tester | Physical Android/iOS matrix evidence, signed archive/AAB dependency/permission/privacy and native-behavior audit, final icon/screenshots/metadata and console validation | **Blocked:** local debug/simulator results do not satisfy these rows. D15 supplies reproducible instructions and blank result fields, not fabricated device passes. |

## Monetization and consent decision

Follow the precedence clarified in [MONETIZATION.md](MONETIZATION.md): first prepare the free, ad-free build. Pro is an unapproved later non-consumable feature hypothesis; AdMob is a separate, conditional hypothesis, not a prerequisite for free release. No price, SKU, ad slot, revenue target or revenue forecast is approved. Existing unlimited storage and access to provenance/limitations stay free. Test ads generate no revenue evidence.

Future ads require a reviewed exact Families-eligible SDK, child-directed/unknown-age treatment before initialization, consent/privacy-options and withdrawal behavior, UMP real-device evidence, and applicable Apple/ATT/regional review. UMP is neither age verification nor parental consent; non-personalized ads do not remove these gates. For this SDK-free stage there is no advertising consent to collect, no fake persisted consent switch, and no reason to add an age screen. Any future refusal/error/offline path must preserve the core app.

Future Pro requires an approved useful paid capability, localized store product details, a reviewed no-server-compatible verification decision, and tested restore/pending/cancel/error/refund/revocation/offline behavior. Neither ads nor Pro may be enabled by completing D15. Their future implementation needs a separately scoped stage after its gates are resolved; no D16 or broader release schedule is defined here.
