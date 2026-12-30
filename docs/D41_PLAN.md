# D41: Collection deletion interrupted during unfiling

Status: **plan only; implementation and new test evidence NOT RUN**. One test-only stage will verify restoration after a deliberately rejected membership update inside the existing collection-delete foreign-key action, followed by a successful recovery control. This planning change implements no runtime or test behavior.

## Evidence, order and dependencies

Inspected on 2026-12-31 KST at fetched main `638bb841a0e9298e8d1a538b450b8dd2086ce901`, the merge of [D40 PR #77](https://github.com/rsy-dev/Scentory/pull/77). Main's roadmap ends at D40; no D41+ material or later accepted stage exists there. D40's [report](D40_REPORT.md) and roadmap still contain their historical pending-acceptance wording, which this two-file planning scope preserves verbatim. In the follow-up publishing dispatch, the coordinator explicitly confirmed D40 accepted/complete after scoped diff review and both successful exact-head checks at `addb860a48616e8adfe5f4c75ec466e17db095d0` ([push](https://github.com/rsy-dev/Scentory/actions/runs/52766557450), [PR](https://github.com/rsy-dev/Scentory/actions/runs/52766595794)); this is supplied coordinator acceptance, not an inference from merge or independent approval. D41 implementation follows this plan's review/merge and a separate implementation dispatch; it is not part of this publishing task.

Ownership preflight found only open Draft [#29](https://github.com/rsy-dev/Scentory/pull/29), unchanged at `60a3b8a194782e967b450c714fb4e38069a81eeb`, and no D41+ artifacts in the 130 Orca-listed Scentory worktrees. The paginated worker inventory and retained unsettled assignment specs showed no other explicit D41 assignment; the recent D40, D38 and D36 assignments concern their own stages. Older broad continuation assignments are not presumed terminated from unverifiable liveness. This dispatched D41 planning task owns the current plan; recheck ownership before execution and stop on any overlap.

The [D8–9 storage contract](D8_D9_REPORT.md#storage-contract) retains recipes when their collection is deleted. In [AppDatabase](../lib/data/database.dart), schema version 4 enables foreign keys on open, `Recipes.collectionId` uses `ON DELETE SET NULL`, and `deleteCollection` issues one collection-row DELETE. The implementation is unchanged by D40. This stage tests atomic failure of that statement while a referencing recipe is being unfiled; it does not add a new transaction or storage behavior.

[D38](D38_REPORT.md) and [collection deletion tests](../test/collection_deletion_preservation_test.dart) cover successful unfiling with full snapshots and reopen, plus bilingual confirmation/cancellation. [D39](D39_REPORT.md) covers save failure after part insertion, and [D40](D40_PLAN.md) covers recipe deletion interrupted during child deletion. Targeted searches of the database/storage/rollback tests found no injected collection-delete membership-update failure with exact four-table restoration and reopen before retry. The gap is failure during unfiling, not successful collection deletion.

Item #6 was read through event **e306**: **Needs you**, unanswered owner question **e269**. Owner-approved dated non-secret AdMob/UMP configuration, message/region/vendor/purpose/data-use and refusal/withdrawal/privacy-options evidence, exact SDK mapping and an accountable reviewer remain missing. Launch markets, truthful age bands/Kids category, public Korean/English privacy URLs and reviewed ATT applicability are unresolved. [D36's disposition](D36_REPORT.md#feasibility-disposition) and the [release gate register](RELEASE_GATE_REGISTER.md) remain unchanged. This local synthetic stage needs none of those owner decisions and resolves none of them.

## Scope and file allowlist

This planning change may edit only new `docs/D41_PLAN.md` and append D41's unchecked entry in `docs/ROADMAP.md`. Preserve D40 and all earlier evidence verbatim. No report or test is created during planning.

After the dependencies above and a separate implementation dispatch, implementation may change only new `test/collection_delete_rollback_test.dart`, new `docs/D41_REPORT.md`, and D41's roadmap entry. Preserve every existing test, assertion, helper, runtime/schema file, dependency and stage record. Helpers must be local to the new test file; no shared infrastructure or refactoring.

## Ordered acceptance evidence

1. **One isolated disk-backed case.** Use a fresh test-owned temporary SQLite file and the existing fictional `assets/data/catalog.json`. Seed a selected collection with two compatible recipes, another collection with one recipe, an already-unfiled recipe and a language preference. Include valid bottle colors, fixture catalog/engine versions, timestamps, exact finite raw parts with a fractional value and zero, and existing fixture source references. Assert memberships before deletion. Snapshot every column of all four application tables in deterministic primary-key order, including exact raw source-reference strings. These numeric inputs are editor values, not safety limits.
2. **Reject an actual foreign-key membership update.** Install one test-only `AFTER UPDATE OF collection_id ON recipes` trigger restricted to one selected-collection member. Require `OLD.collection_id` to equal the selected collection, `NEW.collection_id` to be null, the updated recipe row to exist with null membership, and the selected collection row to be absent inside the trigger before raising a distinctive `RAISE(ABORT, ...)` marker. Invoke the real `deleteCollection(selectedId)` and require `SqliteException` with that exact marker. This proves the parent deletion reached a real unfiling update without depending on which member updates first. No manual unfiling/deletion to simulate the call, test-owned outer transaction, mocks, production hooks or `RAISE(ROLLBACK, ...)`.
3. **Exact restoration before recovery.** Immediately after rejection, compare the full four-table snapshot to baseline. Load all four recipes and compare metadata, raw parts and stored provenance. Close and reopen the same file and repeat both comparisons **before** removing the trigger or retrying. Both original memberships and the selected collection must be restored; unrelated collection/member, already-unfiled recipe, timestamps and preferences must remain identical. Do not resave, repair or normalize any row.
4. **Successful recovery control.** Only after the reopened restoration comparison, drop that single trigger and call the same public delete method for the same selected collection. Require the complete baseline snapshot minus only that collection row, with only its two members' `collection_id` values changed to null. All recipe/part rows, other columns, other collection and preferences remain exact. Close/reopen again and repeat the expected-state comparison and recipe loads. Clean up connections and only the test-owned directory even on assertion failure. Add no second failure mode, UI, absent-ID, legacy/migration or concurrency case.
5. **Bounded report and completion.** Map the one test name and assertions to criteria 1–4; record baseline/implementation SHAs, exact commands/results, declaration and executed-case counts, failed attempts and limitations in the new report. D41 stays unchecked until implementation verification, full-diff self-review, final-head CI and coordinator acceptance-evidence review are complete. A merged plan is not implementation completion. If the unchanged contract fails or the trigger cannot establish the specified intermediate state, retain failure evidence and stop for coordinator re-scope; do not weaken assertions or change runtime behavior.

## Verification

For this documentation-only change, check relative Markdown paths and heading fragments in both changed documents, the exact two-file allowlist, unchanged D40 evidence and status consistency. Review the complete diff, including the new untracked plan, and run:

```sh
git diff --check
git diff --cached --check
git status --short
git diff -- docs/ROADMAP.md
```

Inspect the new plan directly (or its staged diff) because ordinary `git diff` omits untracked files. Do not install dependencies, generate code or run local Flutter/build/device work for this plan. If a PR is opened, inspect the unchanged [CI workflow](../.github/workflows/flutter.yml)'s final-head push/PR outcomes and review requests/comments; resolve actionable plan-only feedback before handback, report final head and mergeability, and do not merge. CI is not device or release acceptance.

For separately dispatched implementation, use the README's validated Flutter 3.47.9 / Dart 3.13.7 setup and normal ignored Drift generation only if needed. Format the new file, then run:

```sh
dart format --output=none --set-exit-if-changed test/collection_delete_rollback_test.dart
flutter analyze
flutter test test/collection_delete_rollback_test.dart test/collection_deletion_preservation_test.dart test/recipe_delete_rollback_test.dart test/recipe_save_rollback_test.dart test/recipe_storage_test.dart test/database_test.dart
```

Use unchanged full-suite CI for integration coverage; no extra local platform build or D15 evidence run is required. Record nonzero commands honestly and preserve failed-run history alongside later passes.

## Exclusions, preserved gates and stop conditions

Excluded: runtime/schema fixes, UI error handling, collection create/rename changes, migrations, concurrency, crash/process-kill/power-loss/full-disk simulation, import/export/backup, policy research or decisions, tooling/CI/platform changes, dependencies, generated tracked files and later stages. This case would establish SQLite statement-abort restoration and normal reopen/retry behavior only. It cannot establish crash durability, native failure UX, physical-device acceptance, safety, manufacturing, efficacy or validated scent prediction. Preserve the pure Dart deterministic engine and independent tests, existing 54-note runtime catalog and separate fictional fixtures. Add no real ingredient data, claims, citations, safety limits or licensing assumptions.

Main stays **free/ad-free/payment-free for all ages including children**, with unlimited local storage and no server/login/AI API. Draft #29 remains untouched and unmerged; all real banners remain blocked and Pro deferred. Item #6 stays **Needs you**. Preserve RG-O1–O5, RG-M1–M6 and RG-F1/F2: owner assignment, consent/policy, markets/age/category, public privacy URLs/ATT, rights/licensing/brand, devices/native QA/backup/accessibility, accounts/signing, final artifacts and store evidence remain unresolved. D12–14/D16 remain incomplete. No owner approval, store submission, release, revenue or compliance conclusion is implied.

Before implementation, refresh main, Item #6, open PRs and work ownership. Stop affected work and report if D41 is already owned, its exact gap is closed, a later stage is accepted, main changes the collection-deletion/schema contract, #29 merges or SDK/audience/data flows change, required edits exceed the allowlist, the supplied D40 acceptance is invalidated, or a conclusion needs missing owner evidence. Do not duplicate owner questions or invent approvals; synthetic results never become device passes. Only the separately dispatched bounded implementation follows this plan.
