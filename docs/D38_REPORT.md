# D38 — collection deletion preservation regression evidence

Status: D38 regression coverage complete after coordinator acceptance-evidence review on 2026-12-30 KST. PR #72 merged at `342b67c63e8c131914d6a560554d77f748f96c12` after both exact-head CI workflows passed for final documentation head `3e839d1dcd1ff943503013a23fced79ea8a1b320`. No runtime behavior changed.

## Scope and checkpoint

Executed 2026-12-30 KST against baseline `c96669b139a891271f6f9d2d8eeddf97954f6e79` (merged planning PR #71), matching refreshed `origin/main`. Test implementation SHA: `8f3af1f21fb565c7bf4b19c39b6df5a8d484f4ee`; subsequent commits record documentation only. [Plan](D38_PLAN.md) remains authoritative. Only the new [test](../test/collection_deletion_preservation_test.dart), this report and D38's [roadmap entry](ROADMAP.md) change; all prior tests/assertions/helpers, runtime files, dependencies, generated tracked files and CI remain unchanged.

Preflight found this worker as the only working Scentory agent, in Orca's `molly` worktree. Open PR search returned only unrelated Draft #29, still unmerged. Item #6 still reports Needs you with original question e269 and missing owner inputs; it was read, not changed. Main's SDK/audience/data flows are unchanged.

## Acceptance mapping

Two test declarations produce three executed cases: one disk test and one parameterized widget declaration in `ko` and `en`.

| Plan criterion | Actual evidence |
| --- | --- |
| 1: isolated fixtures and complete snapshots | Shared `_seed`, `_expectLoads` and `_snapshot` in all three cases use the supplied fictional catalog, four distinct recipe IDs/names, two collections, valid colors, catalog and engine versions, fixture source references, distinct fixed timestamps, fractional and zero raw parts, and a language preference. Before deletion, every recipe's intended membership and edit compatibility are asserted. `SELECT *` captures every column of all four tables in deterministic primary-key order. |
| 2: deletion and disk reopen | `populated collection deletion preserves exact rows and loads across disk reopen` calls real `deleteCollection`, permits only the selected collection row removal and its two recipe memberships becoming null, compares the complete snapshot, and loads all four recipes. It closes/reopens the temporary SQLite file, repeats both checks, and closes/removes only its temporary resources in cleanup. No normalization, replacement save or reconstruction occurs after deletion. |
| 3: bilingual cancel/back | `collection cancel/back preserve state; confirmed deletion updates filters: ko` and `: en` mount the real app with isolated memory SQLite and a distinct nonempty session draft. Both select the populated collection, assert its exact two recipe cards, and invoke its row-scoped delete action in the real expanded management UI. Each independently exercises Cancel and system back, asserting the localized preservation promise, identical full database snapshot, exact draft map/object identity, selected chip and card membership. |
| 4: confirmed deletion and filters | Both locale cases confirm the same scoped action, compare the exact database delta and draft, verify the deleted chip/row disappears and All is selected, and reveal all four cards. Unfiled contains exactly the two moved recipes and original unfiled recipe; the surviving collection contains only its member. Finders target recipe InkWells, not management text. Widget/provider disposal precedes database close. |
| 5: evidence and review | Local commands below pass; full diff self-review confirms the three-file allowlist and plan assertions. The reviewed implementation head passed both CI workflows and coordinator evidence review, as recorded below; the final documentation head also passed both exact-head CI workflows before PR #72 merged. |

## Validation

Flutter 3.47.9 / Dart 3.13.7, matching the validated setup:

- `flutter pub get` — exit 0; locked dependency versions unchanged.
- `dart run build_runner build` — exit 0; normal ignored Drift generation only.
- `dart format --output=none --set-exit-if-changed lib test` — exit 0, no changes.
- `flutter analyze` — exit 0, no issues.
- `flutter test test/collection_deletion_preservation_test.dart test/recipe_storage_test.dart test/recipe_widget_test.dart test/stored_recipe_range_test.dart` — exit 0, all 13 cases passed, including all three new D38 cases.
- `flutter test` — exit 0, all 94 cases passed.
- `git diff --check` and staged whitespace checks — passed.

The first targeted compile/analyzer attempt found a missing test import for `blendProvider`; adding the existing `blend_screen.dart` import fixed it, and the targeted suite and analysis were rerun successfully. No production-contract failure occurred. Complete-diff review checked every new assertion, selected-row action scope, card membership, cleanup, doc links and unchanged existing files. No extra local platform build or D15 evidence collection was run; the unchanged full-suite CI supplies integration/build evidence.

## Limits and preserved gates

Snapshots establish persisted row-state equality, not an audit of every internal SQLite operation. Only the file-backed case establishes close/reopen evidence; widget cases establish in-process UI behavior. These are synthetic test inputs, not real ingredient values, user history or safety limits. This is not physical-device persistence, native accessibility, backup acceptance or release approval. Concurrent deletion/save races, failure injection/recovery, migration and import/export remain outside scope.

Main stays **free/ad-free/payment-free for all ages including children**, with unlimited local storage and no server/login/AI API. The pure Dart deterministic engine, 54-note runtime catalog and separate fictional fixtures remain unchanged. Draft #29 stays untouched/unmerged, real banners remain blocked and Pro deferred. Item #6, D12–14/D16, RG-O1–O5, RG-M1–M6 and RG-F1/F2 retain unresolved owner assignment, rights/brand, policy/consent, markets/age/Kids, privacy URLs/ATT, physical devices/backup/native accessibility, accounts/signing, final artifacts and store gates. No validated scent, manufacturing/safety efficacy, rights clearance, compliance, release or revenue claim is made.

## Coordinator acceptance-evidence review — 2026-12-30 KST

The coordinator accepted [PR #72](https://github.com/rsy-dev/Scentory/pull/72) at exact head `5cb5c177393cd65ccec14339fa3216a09536e7f6` after inspecting the full three-file diff against [D38_PLAN.md](D38_PLAN.md). The review confirmed the allowlist, exact four-recipe row preservation, disk reopen, bilingual Cancel/back, unchanged draft identity, and All/Unfiled/surviving-collection coverage. It accepted the recorded 13 targeted / 94 full Flutter cases and clean analysis/format evidence.

Both exact-head workflows succeeded: [push run 52623952923](https://github.com/rsy-dev/Scentory/actions/runs/52623952923) and [pull-request run 52623985132](https://github.com/rsy-dev/Scentory/actions/runs/52623985132). GitHub reported MERGEABLE with no review requests or reviews. This is coordinator evidence review, not a GitHub review or independent third-party approval. D38 is checked complete. PR #72 subsequently merged at `342b67c63e8c131914d6a560554d77f748f96c12`; final documentation head `3e839d1dcd1ff943503013a23fced79ea8a1b320` passed [push run 52625477984](https://github.com/rsy-dev/Scentory/actions/runs/52625477984) and [pull-request run 52625486111](https://github.com/rsy-dev/Scentory/actions/runs/52625486111) before merge. All limits and unresolved gates above remain unchanged; this merge does not establish release approval.
