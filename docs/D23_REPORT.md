# D23 — documentation progress

Status: **D23 documentation deliverables 1–4 complete** under [D23_PLAN](D23_PLAN.md), with the review and check evidence below. Coordinator review/merge of [PR #37](https://github.com/rsy-dev/Scentory/pull/37) and all external release approvals remain separate. Final-head CI must remain green before handoff; this is not release readiness.

The sections below preserve each deliverable at its own baseline. Statements about remaining work in earlier sections describe the status at that time.

## Deliverable 1 — historical evidence freeze

### Frozen baseline and overlap check

Inspected on 2026-12-11 (KST) after `git fetch origin` and `git merge --ff-only origin/main`. Both `HEAD` and `origin/main` were `0a4b84a01926f75677079791188ae5362c5e51fc`, the merge commit of [PR #33](https://github.com/rsy-dev/Scentory/pull/33). The working tree was clean before this documentation change.

`orca worktree list --json` and `orca agent list --json` were filtered to Scentory: this worker's `skimmer` workspace was the only listed working Scentory agent; other listed agents were done. Workspace status labels alone were not treated as proof of active ownership. `gh pr list --state open` returned only [Draft PR #29](https://github.com/rsy-dev/Scentory/pull/29), at `9497efa4c88957bdcb006731207985ccdbabb8c2`, reported conflicting. No overlapping active D23 work was observed. PR #29 and its worktrees were not modified; its proposed ads/UMP behavior is not part of this baseline.

This is a point-in-time freeze. Refresh main and recheck active work before deliverable 2; if #29 merges, stop and re-scope affected disclosures with its owner as required by the plan.

### Repository evidence

| Claim | Frozen evidence |
| --- | --- |
| Runtime catalog | [catalogProvider](../lib/data/providers.dart) loads `assets/data/real_catalog.json`; [pubspec](../pubspec.yaml) bundles it. |
| Runtime version and count | [real_catalog.json](../assets/data/real_catalog.json): `dataVersion = parfica-notes-cc0-c88db557`, 54 ingredients, all `type = note` and `isFictional = false`. These are fragrance-note names, not physical raw-material specifications. |
| Unknown measurements | All 54 runtime records have null `cas`, `relativeIntensity` and `volatilityClass`; this freeze supplies no missing values or validated scent/safety/manufacturing evidence. |
| Separate fictional fixture | [catalog.json](../assets/data/catalog.json): `dataVersion = fictional-demo-2`, three fictional records; also bundled in pubspec and explicitly read by [catalog tests](../test/catalog_test.dart) and [engine tests](../test/scent_engine_test.dart). It is not the provider's runtime catalog. |
| Existing provenance | Runtime `sources[0]`, ID `parfica-notes-cc0`, is referenced by all 54 records; the existing review is explained in [D22_REPORT](D22_REPORT.md). |

File SHA-256 values, computed from the repository bytes:

- Runtime: `20a8a496f47cbbc4ee3b82997f09b74aabfd6edba1e24d285e81c68c091bb7bc`.
- Fixture: `5731dce289be6e06c8479afe872d3f3a5a8f6a20956eb2228c3311ceaa173970`.

### Existing provenance boundary

The embedded source record and D22 report identify `parfica/parfica-open-data`, `data/notes.csv`, pinned commit `c88db557698607bfbfa52d9db20c6041a10c8906`. The existing review date is `2026-12-05`; its recorded `rightsStatus = permitted` and `verificationStatus = verified` apply only to the pinned parfica-authored `slug`, `name_en` and `group` fields under CC0 1.0, as documented against that commit's README and LICENSE. Wikipedia `wiki_title`, `wiki_summary` and `wikipedia_url` are excluded.

Korean names, family labels, note positions, aroma descriptions and optional subjective mood impressions are identified as original Scentory editorial content. The fixture's own source remains `rightsStatus = unverified`, `verificationStatus = fictional`, with repository distribution licensing unspecified. This record preserves D22's review; it is not new rights clearance, a blanket repository/asset license or trademark clearance. No external source was fetched, no additional data was imported and no new ingredient-source citation was added.

### Validation and remaining work at deliverable 1

Repository JSON inspection with Python's `json` and `hashlib` verified the versions, counts, flags, null fields, source references and hashes above. Provider, pubspec and fixture-consuming test references were inspected without changing them. All 34 local Markdown targets across this report and ROADMAP exist, and the whitespace check passed; actual-head hosted CI and review evidence will be recorded in the PR. App tests/builds are not rerun locally for this Markdown-only task, as allowed by D23_PLAN; D22's historical results do not validate this head.

Only this report and the D23 roadmap progress line change. Deliverables 2–4 remain open, including the known stale current-facing fictional-only descriptions and bilingual equivalence review. Absence of review comments is not reviewer approval.

All [D23 dependencies and blockers](D23_PLAN.md#dependencies-and-blockers) remain unresolved where owner evidence is required: distribution rights/final brand; D16 physical Android/iOS candidate acceptance and lifecycle, backup/deletion and screen-reader evidence; policy operator/contact/public URLs, bilingual approval, markets/age bands/category and declarations; final app IDs, accounts/agreements, signing, production-access/testing evidence and signed artifact audits. D12–14 and D16 are not closed. Draft #29's device/privacy/policy/console/production-ID/regional/age gates stay with its owner. No real ads, console changes, signing, upload, submission or publication occurred.


## Deliverable 2 — current product/data descriptions

Refreshed `origin/main` on 2026-12-11 (KST) to `9072c254331a6176cc3f09bfd5f32af43d979516`, the merged [PR #34](https://github.com/rsy-dev/Scentory/pull/34) evidence freeze. Before editing, Orca worktree/agent inspection showed only this worker listed as working in Scentory; GitHub listed only Draft #29, still open at `9497efa4c88957bdcb006731207985ccdbabb8c2`. No overlapping active work was observed. A new branch was created from that main baseline in the existing workspace; #29 was untouched.

| Changed current-facing section | Source-to-claim mapping |
| --- | --- |
| README status and limits; PRODUCT current implementation/future goals | [Provider](../lib/data/providers.dart), [runtime bundle](../assets/data/real_catalog.json) and [D22](D22_REPORT.md): 54 note names versus separate fictional fixtures, editorial content, unknown measurements and limited provenance review. |
| ARCHITECTURE current data flow | [Catalog](../lib/domain/catalog.dart), [engine](../lib/domain/scent_engine.dart), provider: deterministic normalization, no partial family profile when contributing data are unknown, session draft versus local persistence. |
| UI_UX current screens | [Routes](../lib/main.dart), [home](../lib/presentation/home_screen.dart), [blend](../lib/presentation/blend_screen.dart), [theme](../lib/presentation/scentory_theme.dart): current entry points, New blend clearing only the session draft, missing-profile state, note shares rather than time predictions. |
| INGREDIENT_DB current bundle/provenance | Existing D22 review and bundle source record: pinned CC0 fields only, editorial additions distinguished, CAS/intensity/volatility null, fixture rights unresolved. No additional data or new rights review. |
| Historical sections | D1–D11 architecture, D5–D7 UX and D1–D7 fixture text retained as historical evidence rather than rewritten as current claims. |

Self-review compared English README and Korean current-facing descriptions for the same catalog, uncertainty and provenance boundaries. Local Python link validation passed for 73 Markdown targets and two anchors; the seven-file documentation-only boundary and both frozen bundle hashes matched. `git diff --check` passed. Actual-head hosted checks are recorded in this deliverable's PR. No local app tests/builds were rerun for this Markdown-only change, as allowed by the plan. No new implementation or physical-device acceptance is claimed.

Deliverable 3 must still reconcile PRIVACY and STORE_READINESS; deliverable 4 must review the complete documentation set and record stage completion. The earlier evidence-freeze statement that deliverable 2 was pending is historical. All owner/device/rights/policy/signing/store blockers listed above remain open, including D12–14 and D16. No real ads, external data import, signing, console action or publishing occurred.

## Deliverable 3 — draft disclosures and review route

Refreshed `origin/main` on 2026-12-11 (KST) to `f989538818df3a33effdfc034df8c303807bc490`, the merge of [PR #35](https://github.com/rsy-dev/Scentory/pull/35). Orca worktree/agent inspection showed only this worker listed as working in Scentory; the sole open PR was Draft #29 at `9497efa4c88957bdcb006731207985ccdbabb8c2`. No overlapping active work was observed. #29 remains untouched; its proposed SDK behavior is not described as current main behavior.

| Changed sections | Source-to-claim mapping |
| --- | --- |
| PRIVACY Korean/English catalog and session-draft descriptions; maintainer inventory | [Provider](../lib/data/providers.dart), [runtime bundle](../assets/data/real_catalog.json), [D22 provenance](D22_REPORT.md): 54 note names, separate fixtures, editorial additions and unknown measurements. [Home](../lib/presentation/home_screen.dart) clears only the session draft. |
| STORE_READINESS catalog inventory and bilingual draft listing | Same frozen data and provenance; [engine](../lib/domain/scent_engine.dart) supplies no family profile when contributing intensity is unknown. No new clearance, measurements or efficacy claims. |
| Proposed store review path | [Routes](../lib/main.dart), home, [blend screen](../lib/presentation/blend_screen.dart) and [Settings](../lib/presentation/settings_screen.dart): existing Bergamot/Orange entries, positive parts, unavailable profile, note shares, save and New blend persistence check. This is a proposed route, not a recorded device test. |

Self-review compared both privacy languages and both listing descriptions for catalog identity, editorial/subjective content, missing measurements, note shares and saved-recipe persistence. Existing local SQLite retention, collection deletion, OS backup/diagnostics, no secure-erasure guarantee, no extra encryption/cloud sync and future-consent boundaries remain intact. No in-app wording change is needed for this documentation correction: its privacy summary already describes local storage rather than a fictional-only catalog.

The policy table remains explicitly dated 2026-11-30; this task did not fetch policy sources, refresh legal requirements, publish policy text or submit declarations. All five owner questions and all manual acceptance rows remain open. D12–14/D16 device acceptance, rights/brand, owner/contact/URLs, age/markets/category, signing/account/production access and artifact/store gates remain unresolved.

Validation: Python inspection passed for 56 local Markdown targets and one anchor, the four-file documentation boundary, both frozen bundle hashes and the Bergamot/Orange records with unknown intensity. `git diff --check` passed. Actual-head hosted checks are recorded in this PR. Local app tests/builds are not rerun for Markdown-only edits, as permitted by D23_PLAN. Deliverable 4 and external reviewer approval remain pending; no complete-stage or release approval is claimed.

## Deliverable 4 — final documentation review and completion evidence

### Baseline and bounded review

On 2026-12-11 (KST), `git fetch origin main` confirmed both the clean workspace HEAD and `origin/main` at `2b73275f27b154f8a138da23a075d1d85c31ec08`, merged [PR #36](https://github.com/rsy-dev/Scentory/pull/36). Deliverables 1–3 were already merged through PRs #34–36; none was repeated. The only open PR was Draft #29 at `9497efa4c88957bdcb006731207985ccdbabb8c2`, not mergeable. Orca worktree/agent inspection found this worker as the only listed working Scentory agent. No overlap was observed, and #29 was untouched. The main merge SHA's [push CI](https://github.com/rsy-dev/Scentory/actions/runs/48677773916) passed; it does not substitute for this PR's own checks.

This final pass reviewed the seven current-facing documents named in the plan, the roadmap and the preceding evidence sections. Only this report and the D23 roadmap progress line change. The original planning snapshot remains historical; this report records implementation progress. No new implementation or policy/rights research was needed.

| Reviewed sections | Repository evidence and result |
| --- | --- |
| README status; PRODUCT current implementation and future goals | [Provider](../lib/data/providers.dart), [runtime bundle](../assets/data/real_catalog.json), [D22 report](D22_REPORT.md): both distinguish 54 note names from physical raw materials and three separate test fixtures. Editorial descriptions, unknown measurements and unimplemented recommendations/time models remain explicit. |
| ARCHITECTURE current data flow; UI_UX current screens | [Engine](../lib/domain/scent_engine.dart), [home](../lib/presentation/home_screen.dart), [routes](../lib/main.dart): deterministic relative shares, unavailable family profiles with missing contributing intensity, and New blend clearing only the session draft match source. Note shares are not time predictions. |
| INGREDIENT_DB current bundle and historical fixture sections | The two bundle versions/counts/hashes match deliverable 1 exactly. The pinned CC0 review remains limited to the three parfica-authored fields; Wikipedia fields remain excluded. Editorial content and unresolved repository/fixture/asset rights remain distinct. |
| PRIVACY Korean/English text and maintainer inventory | Both languages retain the same catalog identity, editorial/subjective boundary, unknown measurements, unavailable profile, non-temporal shares and session/saved-data distinction. Both preserve SQLite retention, collection deletion, OS backup/diagnostics, no secure-erasure guarantee, no added encryption/cloud sync and future-consent caveats. This is documentation equivalence, not legal approval. |
| STORE_READINESS bilingual draft listing and proposed review path | Both listings describe the same 54-note exploration, limitations and account/ad/payment-free build. Bergamot/Orange exist in the runtime bundle with unknown intensity; the route matches home/navigation source. The route remains proposed QA, not device acceptance. The policy table remains explicitly dated 2026-11-30, and all five owner questions and manual acceptance rows remain open. |

Manual review of `fictional`, `가상`, `Sun`, `Petal` and `Wood` matches in these documents found no current-facing claim that the runtime catalog contains only fictional samples. Remaining references describe virtual exploration, separate fixtures or explicitly historical sections. Historical reports, D1–D21 roadmap evidence, fixture descriptions and every data/asset byte remain unchanged. No bilingual correction or app/document mismatch requiring code was identified in this bounded pass.

### Local validation and hosted handoff

- `git fetch origin main`, `git status --porcelain` and `git rev-parse HEAD origin/main`: baseline above; clean before edits.
- Python standard-library inspection (`json`, `hashlib`): runtime version/count, all 54 unknown CAS/intensity/volatility values, source references, Bergamot/Orange and both frozen SHA-256 values verified; no data fetched or imported.
- Python local Markdown validation across the seven reviewed documents, D23_PLAN, D23_REPORT and ROADMAP: all 99 targets and two anchors passed. `git diff --check` passed.
- Diff self-review: only D23_REPORT and ROADMAP change; preceding deliverable evidence and historical source documents are preserved. No local app tests/builds rerun for this Markdown-only task, as permitted by D23_PLAN.
- The unchanged [Flutter workflow](../.github/workflows/flutter.yml) passed on review commit `cfdc9f31f0d3da8e857614cf3c1b0ad6a93665bf`: [push run](https://github.com/rsy-dev/Scentory/actions/runs/48687103882) and [PR run](https://github.com/rsy-dev/Scentory/actions/runs/48687150003), including script checks, generation, formatting, analysis, Flutter tests and Android debug build. No comments, reviews or review threads were present at the completion checkpoint. This subsequent status/evidence-only commit requires its own final-head CI and feedback check, recorded in PR #37 before handoff; these earlier runs are not claimed to validate later commits. Absence of review comments is not independent reviewer approval.

### Remaining gates

D23 documentation work cannot close D12–14 or D16. Physical Android/iOS candidate traceability, offline/lifecycle, backup/deletion and TalkBack/VoiceOver acceptance remain with the owner/designated tester. Distribution rights, repository/fixture/asset licensing and final brand remain unresolved; D22 is limited provenance evidence, not blanket clearance. Operator/contact/public URLs, bilingual legal approval, markets/age bands/category and declarations still require the responsible owner. Final IDs, accounts/agreements, production-access/testing evidence, signing and signed artifact audits remain release-operator gates. Draft #29's device/privacy/policy/console/production-ID/regional/age gates remain with its owner.

No new roadmap stage is invented here. Coordinator review and merge of this documentation PR remain pending; no external approval, device pass, safety/efficacy prediction, production ads, signing, console action, upload, submission or publication is claimed.
