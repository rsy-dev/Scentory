# D17 — local recipe bottle color

Status: **implementation and automated validation complete; distribution remains blocked**. See [implementation evidence](D17_REPORT.md). This defines one stage, not a release date or distribution approval. D15 is complete. D16 physical-device validation remains the preceding, externally blocked stage in Orca item #6, pending the user-provided devices/build; this plan neither repeats its work nor changes its status. User-authorized D17 implementation proceeds independently, but does not close or bypass D16 for release.

## Evidence and choice

Baseline: merged main `b83fdd40e075b2a576a07f05af0a60645f3a0c89`, [PR #8](https://github.com/rsy-dev/Scentory/pull/8). [PR #7](https://github.com/rsy-dev/Scentory/pull/7), [D15 plan](D15_PLAN.md) and [D15 report](D15_REPORT.md) define no later product stage. The roadmap therefore needs a bounded next definition, not speculative implementation.

[PRODUCT.md](PRODUCT.md) explicitly includes recipe names and bottle colors; [UI_UX.md](UI_UX.md) places names and bottle colors in the collection view. At the planning baseline, [schema v3](../lib/data/database.dart) stores names, ratios, provenance, versions and collection membership but no color. [RecipeMetadataDialog](../lib/presentation/recipes_screen.dart) then edited names and collections only. Complete that existing product requirement with an optional, decorative color for each saved recipe. Reuse the existing recipe name; do not add a second bottle-name field.

This is a small extension of the completed D8–9 storage/UI slice. Expanding the real catalog, adding accord recommendations or time predictions would require additional data/evidence decisions; ads and Pro remain separately gated. Color needs no fragrance data, sensor, remote service, image asset or SDK. It must never encode scent, concentration, safety, quality or predicted liquid color.

## Scope and ordered acceptance criteria

The implementation follows these ordered acceptance criteria; see [D17 report](D17_REPORT.md) for evidence. The original planning PR changed documentation only.

| Order | Deliverable | Acceptance criteria |
| --- | --- | --- |
| 1 | Define a small fixed palette and optional stored token | Use stable nonlocalized tokens, with Korean/English display names and an explicit “None” option. Store no arbitrary user-entered hex value or image. Default new and migrated recipes to no selection; never infer color from ingredients or name. Keep palette rendering in presentation, outside the pure Dart scent engine. |
| 2 | Add one additive Drift migration from schema v3 | Persist an optional recipe color token. Verify upgrades from v1, v2 and v3 retain IDs, names, timestamps, raw double ratios including zero, provenance/version fields, collection membership and preferences. No destructive reset or backfilled scientific metadata. Reject unsupported new writes; display unknown existing tokens neutrally without crashing or silently rewriting them on read. |
| 3 | Integrate the existing save/edit flows and recipe list/detail | Let users choose, change or clear a color only for editable recipes, and persist it with the existing recipe transaction. Cancel/error must leave stored data unchanged. Recipe list/detail show the same selection after database reopen. Existing catalog-incompatible recipes remain readable/deletable and read-only, including their color; no separate metadata editor bypasses that guard. Collection creation/rename must not acquire a recipe-color field. |
| 4 | Preserve accessible, bilingual, offline behavior | Pair swatches with translated text, selection state and accessible controls; color alone cannot communicate identity or selection. Keep names and provenance readable in light/dark themes, at 320px and 2× text. Exercise selection/save/edit/clear/cancel in both locales and with keyboard/semantics tests. Explain briefly that the bottle color is decorative. No consent, account, network or purchase gate; existing unlimited storage stays free. |
| 5 | Record validation and remaining release gates | Extend the existing storage/widget tests for migration preservation, disk reopen, invalid/unknown tokens, atomic failure and cancellation. Run generation, formatting, analysis and the full existing Flutter suite plus Android debug CI. Record exact candidate/commands/results in a focused implementation report. Physical TalkBack/VoiceOver, final signed-artifact and native-behavior checks remain blocked until their existing owner/device gates are met; do not reuse D15 evidence as validation of changed code. |

Likely implementation boundaries: `lib/data/database.dart`, existing recipe save/edit callers and localized presentation, and `test/recipe_storage_test.dart`, `test/recipe_widget_test.dart` plus relevant migration/accessibility tests. Generate Drift locally but do not commit ignored generated source. Avoid dependencies, unrelated refactors, sorting/filtering features, bottle artwork, export, schema cleanup or engine changes.

## Policy review before implementation

Reviewed official sources on 2026-12-03 for this narrowly scoped, free, ad-free local feature. This is engineering planning, not legal approval or a full submission-policy audit; recheck current requirements against the eventual candidate and exact SDK inventory before implementation/reporting.

| Primary source | Relevant requirement and D17 consequence |
| --- | --- |
| [Google Play Families](https://support.google.com/googleplay/android-developer/answer/9893335?hl=en) | Audience declarations must reflect actual content; children's apps have additional requirements, including restrictions on monetization and advertising. Keep the confirmed all-ages audience including children, with age bands/regions still owner-gated. This decorative local feature introduces no ad or commercial content. |
| [Apple review guidelines §§1.3, 5.1](https://developer.apple.com/app-store/review/guidelines/) | Kids Category and privacy requirements remain applicable review questions. Do not infer category eligibility or a rating from a color control. No external link, sharing action, tracking or purchase is added. Owner policy/category approval remains necessary. |
| [Play Data safety](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en) and [Apple privacy details](https://developer.apple.com/app-store/app-privacy-details/) | Declarations must account for actual app and third-party practices. Add the local decorative token to the implementation inventory and review policy wording when it exists. Do not claim a submitted “no collection” declaration, encryption or backup erasure; platform backup behavior still needs existing device evidence. |
| [AdMob UMP for Flutter](https://developers.google.com/admob/flutter/privacy) | Any later integration must refresh consent information each launch, expose required privacy options and gate ad requests on SDK status. D17 contains no ad SDK or consent flow; it cannot satisfy Families, UMP device or parental-consent gates. |

Follow [MONETIZATION.md](MONETIZATION.md): this feature is free, with no paid palette, SKU, price, entitlement, ad slot, revenue assumption or fake consent. Future ads and Pro require separate approved scope and policy/security evidence. No real fragrance data, citations, usage limits or safety/manufacturing efficacy claims may be added. Existing fixture/license and branding uncertainty remains unresolved.

## Validation and completion boundary

For this plan: verify cited repository paths and baseline, inspect the two-file diff, run `git diff --check`, and obtain passing checks on the planning PR. The existing [Flutter workflow](../.github/workflows/flutter.yml) runs for documentation PRs and validates runner syntax/failure tests, generated Dart compilation, formatting, analysis, Flutter tests and Android debug build. It does not validate product priority, legal conclusions, Markdown links, physical devices or iOS archives; local link checks and self-review supplement it. No new test or workflow is needed for a reversible documentation-only change.

D17 is complete only after the implementation acceptance criteria have evidence; merging this plan leaves its roadmap checkbox open. Preserve D12–14 distribution blockers and item #6/D16 status. Any future changed candidate must receive its own relevant release/device validation before distribution, even if an earlier D16 build was tested. Owner identity/legal policy, rights/branding, store accounts/signing, final artifact audits, metadata and submission remain outside this stage.
