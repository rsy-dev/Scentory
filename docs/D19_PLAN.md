# D19 — confirm clearing the current blend

Status: **implementation and automated validation complete**; see [D19_REPORT.md](D19_REPORT.md). The original documentation-only plan was reviewed and merged in PR #12 before implementation. This defines one bounded stage and does not authorize distribution. D16 remains blocked pending owner-provided physical hardware and an installable iOS build; no device QA is attempted or claimed here.

## Basis and choice

Inspected on 2026-12-04 from latest `origin/main` at `28547d66dbb6420b70620136dee1783a35a543dd`, containing merged [D18 PR #11](https://github.com/rsy-dev/Scentory/pull/11). The checkout was clean, GitHub listed no open PRs, and Orca listed this worker as the only working Scentory agent. [ROADMAP.md](ROADMAP.md) ended at D18. D18 scope and automated results are recorded there; no separate D16/D18 plan or report exists in this baseline. D16's handoff remains in [D15_REPORT.md](D15_REPORT.md) and Orca item #6, not a completed device report.

[PRODUCT.md](PRODUCT.md) includes blend-ratio editing and recipe CRUD; [UI_UX.md](UI_UX.md) requires clear empty-blend states. [STORE_READINESS.md](STORE_READINESS.md) keeps usable failure recovery and bilingual accessibility as release gates. In the current [blending screen](../lib/presentation/blend_screen.dart), `Clear blend` directly calls `BlendDraft.clear`, immediately removing every session part. Unlike the saved-data deletion confirmation in [recipes_screen.dart](../lib/presentation/recipes_screen.dart), it has no cancellation step.

Add confirmation to this one destructive session action. This is a small, reversible presentation change grounded in the existing editing flow, without new fragrance properties, storage, model assumptions or dependencies. It reduces accidental clearing; it does not recover a terminated process, implement autosave, or satisfy the broader interrupted-storage/device gates. Accord recommendations and time estimates remain outside this stage because their data/model decisions are unresolved.

## Scope and ordered acceptance criteria

The following are the accepted implementation criteria; evidence is recorded in the D19 report.

| Order | Deliverable | Acceptance criteria |
| --- | --- | --- |
| 1 | Confirm the existing whole-blend clear action | For any nonempty draft, including all-zero parts, tapping `Clear blend` opens one Korean/English confirmation dialog. Explain that it clears the current blend and leaves saved recipes unchanged. Use explicit Cancel and Clear actions; only affirmative Clear may call the existing clear operation. An empty draft has no enabled clear action. Disable clearing while the existing save flow is in progress so it cannot conflict with a save snapshot. |
| 2 | Preserve cancellation and saved data | Cancel, barrier dismissal and system back dismiss without changing ingredient IDs or exact raw parts, including zeros and fractional values. Preserve current invalid input text and its last valid value on cancellation. Confirm clears the draft and shows the existing empty/unavailable state without navigating or writing to SQLite. In an existing recipe's edit flow, clearing the draft must not change/delete the stored recipe, name, bottle color, collection, provenance or versions; the existing save rules still apply. Do not change single-ingredient removal or unrelated navigation behavior. |
| 3 | Keep bilingual and accessible offline interaction | Dialog title, explanation and action labels use the existing localization mechanism. Verify semantics labels and keyboard activation; focus must not accidentally confirm clearing when opening the dialog. Check readable, reachable actions at 320px with 2× text in both locales and light/dark themes. Cancellation returns to the usable editor. Confirm/cancel works with Dart HTTP creation blocked, and fictional-data/provenance notices remain reachable. These widget checks are not physical TalkBack/VoiceOver evidence. |
| 4 | Record targeted implementation evidence | Add focused regression coverage for confirm, cancel/dismiss, all-zero/empty drafts, invalid input preservation, clear during editing without a database write, and the save-in-progress guard. Run formatting and analysis plus relevant existing blend/recipe/offline/accessibility tests; require green existing CI on the implementation PR. Record candidate, exact commands/results and remaining blockers in a focused D19 implementation report, and only then mark the roadmap complete. Do not rerun the D15 build/device matrix solely for this UI change or reuse old passes as new evidence. |

Likely boundaries: `lib/presentation/blend_screen.dart` and the existing blend/recipe/offline widget tests. Reuse established dialog/localization conventions without an unrelated dialog abstraction or refactor. Keep Flutter/Dart local-first and the deterministic independently tested pure Dart scent engine unchanged. No schema migration, generated source, new dependency, persistent draft, undo history, import/export, new navigation guard or additional roadmap stage belongs here.

## Dependencies and explicit blockers

| Dependency / gate | State and required next step |
| --- | --- |
| D19 scope review | Resolved for implementation: PR #12 merged at `af3faca38de994eaeb684e66e0825b50bf16c49f`; the coordinator dispatched only the criteria above from that main. Implementation evidence is separate from plan approval. |
| Existing D15/D17/D18 foundation | Available on the baseline: [D15 plan](D15_PLAN.md)/[report](D15_REPORT.md), [D17 plan](D17_PLAN.md)/[report](D17_REPORT.md), and D18 roadmap/PR evidence. Preserve existing local data, color and catalog-filter behavior. Recheck active work and PRs before implementation to avoid overlap. |
| D16 physical-device acceptance | **Blocked** pending owner-provided hardware and installable iOS build. Physical offline/lifecycle, native traffic, backup/deletion and TalkBack/VoiceOver evidence remains NOT RUN for this stage. A future changed candidate needs its own applicable device evidence. |
| Distribution gates | **Blocked** as recorded in STORE_READINESS: operator/legal policy and contacts/URLs; audience age bands/regions/category; fixture/repository licenses and branding; final IDs/accounts/signing; final artifact/privacy audit, metadata and submission evidence. D19 cannot close any of these gates. |
| Monetization | Remains outside approved scope under [MONETIZATION.md](MONETIZATION.md). Free unlimited local storage, no ads/payments, and the existing all-ages audience including children remain unchanged. No consent flow, SDK activation, SKU or revenue assumption is introduced. |

No real fragrance data, fabricated citations/limits, validated scent/safety/manufacturing claims, policy declarations, credentials, signing or store submission are permitted. This plan carries forward existing release gates; it does not refresh or certify the historical policy review. Owner/device evidence is not needed to review the plan but remains required for the corresponding release work.

## Original planning validation and handoff

For this two-file documentation change: inspect the diff and baseline references, check local Markdown links, and run `git diff --check`. No application tests, builds or generated files are needed locally. The unchanged [Flutter CI workflow](../.github/workflows/flutter.yml) runs on documentation PRs; wait for its checks on the exact PR head and inspect review/merge readiness before handoff. CI does not approve the product plan or validate devices, legal wording or store eligibility.

Update Orca item #6 with the planning PR, exact-head CI evidence, D16/release blockers and the next step: review/merge this plan before implementation. The worker CLI has no item-edit command; send that evidence to the coordinator for the item update and distinguish the requested update from a confirmed edit. No implementation is part of this planning PR.
