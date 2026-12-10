# D23 — reconcile current-catalog documentation

Status: **planned, not implemented**. This plan selects one documentation stage after D22; it does not authorize app changes or release operations.

## Baseline and reason

Inspected `origin/main` at `f7b5707dde5cb02d39a7d8ac6b8461a7a24d8f8a` on 2026-12-11 (KST). [D22's report](D22_REPORT.md) and merged [PR #23](https://github.com/rsy-dev/Scentory/pull/23) establish the 54-note catalog slice; [PR #31](https://github.com/rsy-dev/Scentory/pull/31) supplies launcher artwork and the latest merged [PR #32](https://github.com/rsy-dev/Scentory/pull/32) updates the home workbench and New blend action. Their historical test/build results apply only to the commits they identify. No device or store verification is inferred from those merges.

The roadmap stopped at D21 and defines no post-D22 stage. Current-facing documentation still describes three fictional examples: README status, the bilingual privacy draft, and the store-readiness inventory/listing/review path. In contrast, [the provider](../lib/data/providers.dart) loads `assets/data/real_catalog.json`; the three fictional fixtures remain separately bundled for tests. This mismatch is the next bounded gap to resolve before preparing candidate-facing materials. Product ambitions such as accords, recommendations and time evolution remain unimplemented or data-gated; they are not a basis for inventing new measurements.

## Single-stage scope and acceptance criteria

The following work belongs to a **later documentation PR**. This planning PR changes only ROADMAP and this plan.

| Order | Deliverable | Acceptance criteria |
| --- | --- | --- |
| 1 | Freeze evidence | Refresh main and inspect active PRs before editing; record its full SHA and the runtime bundle path/version/count, fixture path, and existing provenance record. Use repository evidence and D22's pinned source review; do not represent that review as new rights clearance or fetch/import additional data. |
| 2 | Reconcile current product/data descriptions | Update current-facing portions of README, PRODUCT, ARCHITECTURE, UI_UX and INGREDIENT_DB only where merged behavior differs. Distinguish 54 real fragrance-note names from physical raw-material specifications; identify editorial Korean names, classifications, descriptions and subjective impressions. Preserve unknown intensity/CAS/volatility and unavailable heuristic family profiles when contributing data are unknown. Explain that note proportions are not time predictions. Mark historical D1–D21 sections as historical instead of rewriting their evidence. |
| 3 | Correct draft disclosures and review route | Reconcile both languages in PRIVACY and the current catalog inventory, draft listing and review path in STORE_READINESS with the actual bundled catalog and home navigation. Replace obsolete Sun/Petal/Wood walkthroughs with existing catalog entries and the actual missing-profile state. State that New blend clears the session draft, while saved recipes persist. Retain local storage/backup caveats, draft/owner-review status and every unresolved release gate; do not publish policy text or declarations. |
| 4 | Record completion evidence | Add D23_REPORT with the baseline, changed sections, source-to-claim mapping, commands/results and unresolved gates. Review bilingual equivalence and ensure no current-facing claim says the runtime catalog contains only fictional samples. Historical reports and test-fixture descriptions must remain intact. Validate changed Markdown links and whitespace; record hosted checks on the actual PR head and resolve actionable review feedback. Only then mark D23 documentation complete. |

Expected later edit boundary: `README.md`, `docs/PRODUCT.md`, `docs/ARCHITECTURE.md`, `docs/UI_UX.md`, `docs/INGREDIENT_DB.md`, `docs/PRIVACY.md`, `docs/STORE_READINESS.md`, `docs/D23_REPORT.md` and the D23 roadmap status. Do not broaden this into a general documentation rewrite. An app/document mismatch requiring code is recorded for separate triage, not fixed in this stage.

No app code, tests, engine/schema, data/assets, dependencies, generated files, new fragrance records, ingredient-source citations or safety limits are added. Flutter/Dart, local-first operation, the deterministic pure Dart engine, no server/login/AI API, free unlimited local storage and the all-ages audience including children remain unchanged. No scent validation, manufacturing, safety or efficacy claim is permitted.

## Dependencies and blockers

| Dependency or gate | Evidence required / owner |
| --- | --- |
| Planning and documentation | Review/merge this plan, then separately execute only D23 against refreshed main. Existing merged data and code suffice for the documentation work; no external owner fact is needed to correct the catalog description. App tests/builds need not be rerun locally for Markdown-only edits; the unchanged hosted workflow still applies. |
| Data and rights | D22's CC0 review covers only the pinned parfica-authored `slug`, `name_en`, `group` fields, excluding Wikipedia fields; original editorial content is identified separately. This is not blanket repository/asset licensing, trademark clearance or permission for further data. Owner approval/evidence remains necessary for unresolved distribution rights and final brand. |
| D16 physical acceptance | [D16 plan](D16_PLAN.md) and [report](D16_REPORT.md) remain incomplete. Owner/designated tester must supply accessible physical Android/iOS devices and a traceable installable candidate, then record offline/lifecycle, backup/deletion and native screen-reader results. Previous locked-device attempts and other branches' installations do not satisfy current-main acceptance. |
| Policy and release | Owner/legal reviewer must provide operator/contact/public URLs, approve bilingual policy and backup wording, markets/age bands/category and current declarations. Owner/release operator must supply final app IDs, account/agreements/signing evidence, applicable production-access/testing evidence and final signed artifact audits. Consult [STORE_READINESS](STORE_READINESS.md); this plan neither refreshes policy requirements nor certifies compliance. No console, signing, upload, submission or publishing action is included. |
| Separate Draft PR #29 | [PR #29](https://github.com/rsy-dev/Scentory/pull/29) was open, Draft and conflicting when inspected. Its ad/UMP changes and outstanding device QA, privacy inventory, policy, console/production-ID and regional/age gates belong to its existing owner. Do not modify/rebase/merge it or copy its proposed SDK behavior into main documentation. If it merges before D23, stop and re-scope the affected disclosure work with its owner against the new baseline. |
| Monetization | [MONETIZATION](MONETIZATION.md) remains the main-branch boundary: no ads/payments/tracking SDK in this plan or current main. Draft #29 is separate work, not evidence of release authorization. No paid feature, ad traffic, revenue claim or change to audience is included. |

These external blockers prevent their respective device/distribution operations, not this documentation stage. They must remain explicitly unresolved; D23 completion cannot close D12–14 or D16.

## Validation and handoff for this plan

Review the two-file diff against the inspected documents, merged PRs and runtime provider. Check local Markdown targets and `git diff --check`; do not run app tests locally for this planning-only change. Open a plan PR, inspect its actual-head hosted checks and reviews, address actionable feedback, and report the PR/commit plus exact evidence and owner-only blockers. Absence of review comments is not reviewer approval. Implementation, external approval and store/device acceptance are not claimed by this plan.
