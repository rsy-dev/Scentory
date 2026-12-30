# D42: Collection rename interrupted during upsert

Status: **plan only; implementation and new test evidence NOT RUN**. One test-only stage will verify exact restoration after a rejected rename of an existing populated collection, followed by reopen and a successful recovery control. No feature or test implementation is included in this planning change.

## Evidence and prerequisites

Inspected on 2026-12-31 KST at fetched `origin/main` `c0c30daf110de1dc2d91dd38a4d05ff29fa5cff7`, the merge of [D41 PR #79](https://github.com/rsy-dev/Scentory/pull/79). Its head `8d1327310d670436390736cd33c2cb6191b0935b` has successful [push CI](https://github.com/rsy-dev/Scentory/actions/runs/52819492514) and [PR CI](https://github.com/rsy-dev/Scentory/actions/runs/52819537072). Main's roadmap ends at D41. The historical pending-acceptance wording in D40/D41 remains untouched; merge and CI alone are not coordinator acceptance. Before D42 implementation, the coordinator must confirm D41 acceptance, review/merge this plan, and issue a separate implementation dispatch.

The [D8–9 storage contract](D8_D9_REPORT.md) includes collection renaming. In [AppDatabase](../lib/data/database.dart), `saveCollection` trims and validates a name, then uses `insertOnConflictUpdate` with the existing collection ID. A rename should update that collection's name while preserving its identity and recipe memberships. Schema version 4 and the existing foreign-key actions remain unchanged.

[Storage tests](../test/recipe_storage_test.dart) check the resulting name after one successful rename and reject invalid collection names. [D38](D38_REPORT.md) covers successful collection deletion; [D39](D39_REPORT.md), [D40](D40_REPORT.md) and [D41](D41_REPORT.md) cover interrupted recipe save, recipe deletion and collection deletion. A targeted search of `test/` for `saveCollection`, rename and `RAISE` found no injected rename-upsert failure with exact four-table restoration, reopen before retry and a name-only successful recovery comparison. This is a distinct existing storage operation, not another collection-delete case or a new feature. Synthetic coverage can support local regression confidence but cannot close the manual failure-state release gate.

Only Draft [#29](https://github.com/rsy-dev/Scentory/pull/29) was open at preflight, at `60a3b8a194782e967b450c714fb4e38069a81eeb`; no D42 plan exists on fetched main. This explicit dispatched task owns this planning change. Older retained workers with unverifiable liveness are not assumed stopped. Before implementation, refresh main, open PRs and coordinator work ownership; stop on overlapping D42 work or an already-closed gap.

[D41's preflight](D41_REPORT.md#baseline-and-preflight) records Item #6 changing to `in_progress` at e350 for bounded continuation while missing owner evidence is awaited. This is the latest repository-recorded status, not a fresh read of Item #6 or an approval. Refresh Item #6 through the coordinator before implementation; do not duplicate owner questions. All [release-register](RELEASE_GATE_REGISTER.md) gates remain unchanged regardless of administrative status.

## Allowed files

This planning PR may change only new `docs/D42_PLAN.md` and append D42's unchecked entry in `docs/ROADMAP.md`. Preserve every earlier roadmap entry and report verbatim. Create no test or execution report now.

After the prerequisites and separate dispatch, implementation may change only new `test/collection_rename_rollback_test.dart`, new `docs/D42_REPORT.md`, and D42's roadmap entry. Keep helpers local to the new test. Preserve all existing tests, assertions, helpers, runtime/schema files, dependencies, fixtures and earlier stage evidence.

## Exact acceptance criteria for the later implementation

1. **One disk-backed case.** Create a fresh test-owned temporary SQLite file using the existing fictional `assets/data/catalog.json`. Seed a selected collection with two compatible recipes, another collection with one recipe, an unfiled recipe, and an English language preference. Use valid bottle colors, fixture catalog/engine versions, timestamps, finite fractional and zero raw parts, and existing fixture provenance references. Assert initial memberships and names. Snapshot every column of all four application tables with deterministic primary-key ordering, preserving raw source-reference strings exactly. Numeric inputs are editor values, not safety limits.
2. **Reject the real rename after its update.** Install a single test-only `AFTER UPDATE OF name ON recipe_collections` trigger restricted to the selected ID. Require the old name to equal the seeded name, the new name to equal a distinct trimmed proposed name, unchanged ID, and the selected row already containing that new name before raising a distinctive `RAISE(ABORT, ...)` marker. Call the real `saveCollection(selectedId, '  Renamed collection  ')` and require `SqliteException` with that exact marker. No direct SQL rename in place of the public call, manual membership writes, mocks, production hooks, outer transaction or `RAISE(ROLLBACK, ...)`.
3. **Exact restoration before retry.** Immediately after rejection, compare the complete four-table snapshot with baseline and load all four recipes to compare metadata, raw parts and stored provenance. Close and reopen the same file; repeat both comparisons before dropping the trigger or retrying. The original collection name and ID, both memberships, other collection/member, unfiled recipe, timestamps and preferences must remain exact. No repair, resave or normalization.
4. **Successful name-only recovery.** Only after the reopened restoration checks, drop that one trigger and call the same public method with the same ID and padded name. Require the complete baseline snapshot with exactly one changed value: the selected collection's name becomes `Renamed collection`. All IDs, memberships, recipes, parts, provenance, other collection and preferences remain exact. Close/reopen again and repeat the full expected-state comparison and all recipe loads. Clean up connections and only the test-owned temporary directory even when an assertion fails. Add no second failure mode or additional test case.
5. **Evidence and completion.** The report maps the one test name to criteria 1–4, records baseline/implementation SHAs, exact commands/results, declaration and executed-case counts, any failed attempts and limitations. D42 stays unchecked until implementation verification, full-diff self-review, exact-head CI and coordinator acceptance-evidence review complete. A merged plan does not complete D42. If the unchanged contract fails or the trigger cannot establish the specified intermediate state, preserve failure evidence and stop for coordinator re-scope; do not weaken assertions or change runtime behavior.

## Validation commands

For this documentation-only PR, validate relative links and heading fragments, the exact two-file allowlist, unchanged earlier roadmap text and status consistency. Inspect the complete staged diff so the new plan is included:

```sh
git diff --check
git diff --cached --check
git diff --cached --stat
git diff --cached -- docs/D42_PLAN.md docs/ROADMAP.md
git status --short
```

No local dependency installation, generation, Flutter tests, platform builds or device work is needed for this plan. The unchanged [CI workflow](../.github/workflows/flutter.yml) runs its normal integration checks. Before handback, verify both push and PR CI against the final PR head, inspect review requests/comments and mergeability, resolve actionable plan-only feedback, and report the PR link, exact head and check URLs. Do not merge the PR.

For separately dispatched implementation, use README's validated Flutter 3.47.9 / Dart 3.13.7 and normal ignored Drift generation only if needed. Format the new test, then run:

```sh
dart format --output=none --set-exit-if-changed test/collection_rename_rollback_test.dart
flutter analyze
flutter test test/collection_rename_rollback_test.dart test/collection_delete_rollback_test.dart test/collection_deletion_preservation_test.dart test/recipe_storage_test.dart test/database_test.dart
```

Use unchanged full-suite CI for integration coverage. Record failures honestly alongside later passes; no extra local platform build or D15 evidence run is required.

## Exclusions and preserved gates

Excluded: feature/runtime/schema changes, UI error handling or rename UI tests, collection creation/deletion changes, invalid-name matrices, migrations, concurrent access, crash/process-kill/power-loss/full-disk simulation, backup/import/export, policy research or approvals, real ingredient data, dependencies, tracked generated files, tooling/CI/platform changes and later stages. This case establishes only SQLite statement-abort restoration and normal reopen/retry behavior. It cannot establish crash durability, native failure UX, physical-device acceptance, safety, manufacturing, efficacy or validated scent prediction. Preserve the pure Dart deterministic engine and independent tests, the 54-note runtime catalog and separate fictional fixtures; invent no data, citations, safety limits or licensing assumptions.

Main remains **free/ad-free/payment-free for all ages including children**, with unlimited local storage and no server/login/AI API. Draft #29 stays untouched and unmerged, all real banners remain blocked, and Pro remains deferred. D12–14/D16 remain incomplete. Item #6 and RG-O1–O5, RG-M1–M6, RG-F1/F2 retain every gate: owner assignment; approved dated AdMob/UMP configuration, message/region/vendor/purpose/data-use, refusal/withdrawal/privacy-options evidence, exact SDK mapping and accountable review; markets, truthful age bands/Kids category, public Korean/English privacy URLs and reviewed ATT applicability; rights/licensing/brand; device/native QA/backup/accessibility; accounts/signing; final artifacts and store evidence. No owner approval, policy compliance, store submission, release or revenue conclusion follows from this plan or synthetic test.

Stop affected work for coordinator review if D41 acceptance is unavailable, ownership overlaps, the gap is already covered, the rename/schema contract changes, #29 merges or SDK/audience/data flows change, required edits exceed the allowlist, or progress needs missing owner evidence. No release gate is waived by continuation or green CI.
