# D43: Recipe update interrupted during part replacement

Status: **plan only; implementation and new test evidence NOT RUN**. One disk-backed regression case will exercise the existing recipe update transaction when deletion of its old parts is rejected. It must prove complete restoration across reopen before retry and exact successful replacement afterward. Runtime behavior is out of scope.

## Evidence and prerequisites

Inspected 2026-12-31 KST at `origin/main` `5923579358cbef31cacdda8af26d9a6a14c95e27`, after D42 PR #81 merged. `AppDatabase.saveRecipe` in `lib/data/database.dart` validates an update, writes recipe metadata, deletes existing parts, and inserts replacements inside one transaction. `docs/D8_D9_REPORT.md` records metadata and parts as a single transaction. Existing `test/recipe_storage_test.dart` covers successful updates; D39 covers failure during later part insertion. The distinct gap is failure while deleting old parts, before replacement insertion.

Coordinator refresh confirmed Item #6 is In progress for bounded continuation only, owner/release evidence remains unresolved, D42 was accepted and merged, this dispatch is sole active next-stage planning ownership, and no overlapping Scentory work is visible. Only unrelated Draft #29 is open at its unchanged head; leave it untouched. Before implementation, refresh origin/main, open PRs and ownership; stop on overlap or a closed gap. A separate implementation dispatch is required after this plan is accepted.

## Allowed files

This planning PR may edit only new `docs/D43_PLAN.md` and the D43 entry in `docs/ROADMAP.md`.

After plan acceptance and separate implementation dispatch, allowed files are only new `test/recipe_update_rollback_test.dart`, new `docs/D43_REPORT.md`, and D43's roadmap entry. Keep helpers local. Do not change runtime/schema, existing tests, dependencies, fixtures, generated files or CI.

## Exact acceptance criteria for implementation

1. Create one fresh disk-backed SQLite fixture using the existing fictional catalog. Seed a selected editable recipe with two existing parts, an unrelated recipe, a collection and preference state. Include metadata, fractional and zero raw parts, and stored provenance. Capture deterministic full-row snapshots of all four application tables and assert the initial loaded state.
2. Install one test-only trigger that rejects deletion of a selected old part during the real `saveRecipe(... updating: true)` call. Require that the recipe metadata update has already occurred and the trigger observes the intended deletion point; raise a distinctive `RAISE(ABORT, ...)` marker. Call the public method with changed metadata and a distinct valid replacement parts map; require the exact SQLite exception marker. Do not substitute direct SQL, mocks, production hooks, manual repair, outer transaction or `RAISE(ROLLBACK, ...)`.
3. Immediately after rejection, compare all four tables and loaded recipes/parts/provenance with baseline. Close and reopen the same database and repeat comparisons before removing the trigger or retrying. Preserve original metadata, parts and unrelated state exactly.
4. Drop only the trigger and repeat the same public update. Require exactly the intended metadata and replacement-part changes, with unrelated rows and state unchanged. Close/reopen and repeat full expected-state assertions. Clean up only the test-owned temporary directory and connections on failure and success.
5. Report maps the single test declaration and executed case to criteria 1–4, records baseline and implementation SHAs, exact validation commands/results and limits. Keep D43 unchecked until full-diff review, exact-head CI and coordinator acceptance review. If the unchanged transaction contract or required trigger state cannot be established, preserve evidence and stop for coordinator re-scope; do not weaken assertions.

## Validation

For this plan PR, validate two-file scope, links/fragments, unchanged earlier roadmap text, status consistency and whitespace:

```sh
git diff --check
git diff --cached --check
git diff --cached --stat
git diff --cached -- docs/D43_PLAN.md docs/ROADMAP.md
git status --short
```

No Flutter or platform command is needed for documentation-only planning. Before handoff, inspect full diff, review requests/comments and mergeability; verify push and PR CI at final head, report PR/head/check URLs, and do not merge.

For separate implementation, use README's validated Flutter 3.47.9 / Dart 3.13.7. Run formatting, `flutter analyze`, and focused tests including the new test, D39, D42 and recipe storage/database tests. Record failures and rely on unchanged full-suite CI for integration coverage.

## Exclusions, gates and stop conditions

Exclude feature/runtime/schema edits, UI work, invalid-input matrices, additional failure modes, migrations, concurrency, process-kill/power-loss/full-disk simulation, backup/import/export, policy research, real ingredient data, dependencies, generated files, CI/platform changes and physical-device work. This synthetic case addresses SQLite statement-abort behavior and ordinary reopen/retry only. It is not evidence of crash durability, safety, manufacturing, efficacy, validated scent prediction, physical-device acceptance or release approval.

Preserve the local-first Flutter/Dart app and pure deterministic scent engine. Invent no ingredient data, provenance, citations or safety limits. Item #6 and D12–14/D16 plus RG-O1–O5, RG-M1–M6 and RG-F1/F2 remain unresolved. Main remains free/ad-free/payment-free for all ages; Draft #29 remains untouched, real banners blocked and Pro deferred. Stop if ownership overlaps, the gap is already covered, transaction contract changes, Draft #29 merges or SDK/audience/data flows change, edits exceed allowlist, or work requires missing owner evidence. Green CI and this plan do not waive release gates.
