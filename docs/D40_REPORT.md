# D40: Recipe deletion interrupted during cascade

Status: **implementation and local verification complete; final-head CI and coordinator acceptance-evidence review pending**. D40 remains unchecked. This report implements only the separately dispatched [D40 plan](D40_PLAN.md).

## Baseline and preflight

On 2026-12-30 KST, fetched main and the initial checkout were `79f058fba0d9ec36acf1373ae8f30b23101f3291`. Changes from the plan's inspected `6e870b6f10ec99b16f22a21a18fea6228c9e33aa` were only the merged D40 plan, D39 acceptance record and roadmap entries. The [storage contract](D8_D9_REPORT.md#storage-contract), schema version 4, foreign-key enabling and single-parent-statement `deleteRecipe` remained unchanged. The implementation commit is `6b417077a82059c6fb7f6e8e8571f8126d1185c9`; subsequent report/roadmap commits change no test behavior.

Refreshed Orca item #6 directly after the coordinator supplied its reader command: status **Needs you**, last event **e306**, unanswered owner question **e269**. The coordinator also confirmed no newer owner decision or audience/SDK/data-flow change. GitHub PR #6 is unrelated and was not used as item evidence. The only open PR before implementation was Draft [#29](https://github.com/rsy-dev/Scentory/pull/29), OPEN and unmerged at unchanged `60a3b8a194782e967b450c714fb4e38069a81eeb`.

Ownership refresh found the D40 planning dispatch settled; the retained outstanding assignments inspected were D38 and D36, not D40. An exact-path check across 129 Orca-listed Scentory worktrees found no other D40 test/report. Unverifiable liveness was not treated as proof of exit. This dispatch alone implements the bounded D40 case.

## Acceptance mapping

One new declaration and one executed case in [recipe_delete_rollback_test.dart](../test/recipe_delete_rollback_test.dart): `cascade child-delete abort restores all tables across reopen before retry`.

| Plan criterion | Implemented assertions |
| --- | --- |
| 1 — isolated disk fixture | Fresh test-owned temporary SQLite file; existing fictional `assets/data/catalog.json`; target has three parts including a high-precision fraction and zero, rose bottle color, timestamp, versions and collection membership. Unrelated recipe overlaps ingredient IDs and belongs to the second collection; language is stored as English. `SELECT *` snapshots cover every column in recipes, recipe_parts, recipe_collections and app_preferences, ordered by their primary keys. Existing provenance references use whitespace-preserving raw JSON strings. |
| 2 — failure within real cascade | One target/ingredient-restricted `AFTER DELETE ON recipe_parts` trigger requires both the deleted child and its parent to be absent before `RAISE(ABORT, ...)`. Calling public `deleteRecipe` must throw `SqliteException` with the exact marker `D40 abort after cascade child deletion`. No sibling deletion order, manual deletion, test transaction, mock or production hook is used. |
| 3 — restore before recovery | Exact four-table equality to baseline immediately after rejection and after closing/reopening the same file, before trigger removal or retry. Both recipe loads additionally check metadata, timestamp, versions, raw ratios and raw source-reference strings. No resave or repair occurs. |
| 4 — successful recovery | Drop only the injected trigger, then call the same public delete method for the same target. Compare every table to baseline minus only the target recipe and its parts; explicitly query for orphan parts. Repeat after a second reopen, checking the surviving recipe and language. Both collections and all unrelated state remain byte/value-equivalent at the SQL row level. Nested finally blocks close the active database and remove only the test-owned directory. |

## Commands and actual outcomes

Validated setup: Flutter **3.47.9**, Dart **3.13.7**. Ignored generated code was initially absent, so normal setup/generation was necessary; no dependency or generated tracked file changed.

| Command | Result |
| --- | --- |
| `flutter --version` | Exit 0; versions above. |
| `flutter pub get` | Exit 0; locked dependencies retained. |
| `dart format test/recipe_delete_rollback_test.dart` | Exit 0; formatted the new file. |
| `dart run build_runner build` | Exit 0; normal ignored generation. |
| `dart format --output=none --set-exit-if-changed test/recipe_delete_rollback_test.dart` | Exit 0; 0 changes. |
| `flutter analyze` | Exit 0; no issues. |
| `flutter test test/recipe_delete_rollback_test.dart test/recipe_save_rollback_test.dart test/recipe_storage_test.dart test/database_test.dart test/collection_deletion_preservation_test.dart` | Exit 0; all **13** cases passed, including the single new D40 case. |
| `git diff --check` and `git diff --cached --check` | Exit 0. |

No nonzero formatting, analysis, generation or test attempt occurred. Preflight discovery did have failures: two `orca orchestration task-list` variants without an explicit run returned `run_required`; an unsupported `orca orchestration skills --help` returned exit 1; and the initial compound SDK probe ended at an expected absent-generated-file `test -f` with exit 1. The version-matched full guide was read; explicit read-only run selection resolved task discovery, the coordinator supplied `orca bot item show 6 --json`, and normal generation resolved the missing ignored file. These were discovery/setup checks, not passing validation runs or suppressed test failures.

Full-diff self-review checked all three allowed paths, every ordered criterion, the exact marker's intermediate-state guards, primary-key ordering, full raw-column coverage, recovery only after reopen, target-only expected-state filtering and cleanup. Existing tests/assertions/helpers, runtime/schema, data, dependencies, platform files and CI remain unchanged. No local full-suite, platform build or D15 evidence run was added; the unchanged full-suite CI provides integration coverage. PR final-head results and any review asks are recorded in the PR and final handoff; coordinator acceptance is still required.

## Limits and preserved gates

This establishes SQLite statement-abort restoration and normal reopen/retry behavior for the synthetic case. It is not D39's multi-statement save-transaction evidence, crash/power-loss/full-disk durability, concurrency, native failure UX, physical-device acceptance, safety, manufacturing, efficacy, validated scent prediction or release approval.

Item #6 stays **Needs you**; D12–14/D16 remain incomplete. [Release-register](RELEASE_GATE_REGISTER.md) RG-O1–O5, RG-M1–M6 and RG-F1/F2 remain unresolved: owner assignment, consent/policy, market/age/category, privacy URLs/ATT, licensing/rights/brand, device/native QA/backup/accessibility, accounts/signing, final artifacts and stores. Main stays **free/ad-free/payment-free for all ages including children**, with unlimited local storage and no server/login/AI API. Draft #29 is untouched, real banners blocked and Pro deferred. No owner approval, merge, store submission, release, revenue or compliance conclusion is implied.
