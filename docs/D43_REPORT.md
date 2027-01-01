# D43: Recipe update deletion rollback regression

Status: **implemented and coordinator-accepted; merge pending**. D43 is checked after accepted plan review, coordinator full-diff review with no issues, and both green exact-head CI checks at `60b20ac556ca25458dda2a207f4b757dc54fd15a`. PR #83 remains open and unmerged; this docs-only acceptance follow-up must also pass CI at its new head before merge.

## Baseline and scope

- Accepted [plan](D43_PLAN.md): PR #82, merged baseline `eb77a2a03b5f10ae8b8e433fcfff2839af9fe635`; refreshed `origin/main` and worker HEAD matched that SHA before implementation.
- Test implementation commit: `ba8d2dd20c28ac8c4237fe67a12a21c1474f5113`. Subsequent commits contain only this report and the D43 roadmap entry; the PR head identifies the complete reviewed tree.
- Preflight `git fetch origin main`, `gh pr list --state open --json number,title,headRefName,url,isDraft`, `orca worktree list --json`, and `orca agent list --json` succeeded. Only unrelated Draft #29 was open, at `60a3b8a194782e967b450c714fb4e38069a81eeb`; it remains untouched. No competing D43 worktree/active implementation was visible.
- `lib/data/database.dart` still validates and updates metadata, deletes old parts, then inserts replacements within `saveRecipe`'s transaction. Existing D39 tests cover later insertion failure; this case covers the distinct old-part deletion boundary.
- Tracked changes are restricted to new `test/recipe_update_rollback_test.dart`, this report, and the D43 entry in `ROADMAP.md`. No runtime/schema, existing tests, dependencies, catalog fixtures, generated files or CI changes are included.

## Single declaration and executed case

`test/recipe_update_rollback_test.dart` has one `test` declaration and one executed case: **old-part deletion abort restores all tables across reopen before update retry**.

| Plan criterion | Evidence in that case |
| --- | --- |
| 1: disk fixture and baseline | Fresh temporary SQLite file; existing fictional `assets/data/catalog.json`; editable target with two old parts including fractional and zero values; unrelated recipe; collection; English preference; fixed original metadata and fixture source references encoded with detectable whitespace. Initial loaded assertions and deterministic `SELECT *` snapshots cover all four application tables. |
| 2: exact failure point | One `AFTER DELETE` trigger selects the old target `demo-petal` zero row. Its predicate requires that row to be absent, replacement-only `demo-wood` to be absent, and trimmed new name, blue color, null collection and changed timestamp already visible. The actual public `saveRecipe(updating: true)` must throw `SqliteException` with exact message `D43 abort deleting old part after metadata update`. `RAISE(ABORT)` cancels the deletion statement; the application transaction must also restore its earlier metadata write. No deletion-order assumption, outer transaction, mock, runtime hook or manual repair is used. |
| 3: rollback and reopen | Exact full-row equality against baseline immediately after rejection and after closing/reopening the same file, before trigger removal. Both stages assert loaded recipe metadata, raw parts, exact provenance strings, editability and language. |
| 4: retry and persistence | Drop only `d43_abort_old_part`, invoke the same save closure, and compare all rows against explicit baseline transformations: trimmed name, blue color, null membership, new timestamp, Sun 2.75 and Wood zero with catalog-derived provenance. Unrelated recipe, collection and preference remain exact. Repeat full expected rows and loaded-state assertions after another reopen. Nested `finally` closes the connection and removes only the test-owned directory. |

The successful timestamp comes from the unchanged public method's wall clock: it must fall within the before/after call bounds at SQLite second precision and differ from the original fixed timestamp. That checked value is then required exactly across reopen. Every other expected row value is supplied by the baseline and intended update, rather than accepting the observed post-update snapshot as the oracle.

## Local commands and results

Executed on 2027-01-01 KST with Flutter **3.47.9**, framework `c197ca5199`, Dart **3.13.7** (`flutter --version`, exit 0).

| Exact command | Result |
| --- | --- |
| `flutter pub get` | Exit 0; dependencies resolved; 30 newer incompatible versions noted, none upgraded. |
| `dart run build_runner build` | Exit 0; built in 29 seconds, wrote 72 ignored outputs. Coordinator explicitly authorized these local validation prerequisites; generated/dependency files are excluded from the PR. |
| `dart format test/recipe_update_rollback_test.dart` | Exit 0; one new file formatted. |
| `dart format --output=none --set-exit-if-changed lib test` | Exit 0; 38 files, 0 changes. |
| `flutter analyze` | Exit 0; no issues found (2.5 seconds). |
| `flutter test test/recipe_update_rollback_test.dart test/recipe_save_rollback_test.dart test/collection_rename_rollback_test.dart test/recipe_storage_test.dart test/database_test.dart --reporter expanded` | Exit 0; all 11 cases passed, including D43, D39, D42, recipe storage and database coverage. Temporary startup/Swift Package Manager lock wait while analyze started; no test failures. |
| `flutter test test/recipe_update_rollback_test.dart --reporter expanded` | Exit 0; the single named D43 case passed. Run separately to capture its declaration/case clearly after interleaved focused-suite output. |
| `git diff --check` / `git diff --cached --check` | Exit 0; no whitespace errors. |

The unchanged full-suite CI workflow passed at coordinator-reviewed head `60b20ac556ca25458dda2a207f4b757dc54fd15a`: [push verify](https://github.com/rsy-dev/Scentory/actions/runs/53073372123/job/164345826479) and [pull-request verify](https://github.com/rsy-dev/Scentory/actions/runs/53073394760/job/164345900657). Coordinator full-diff review found no issues and accepted the planned delete-abort rollback/reopen/retry coverage and three-file scope. This acceptance follow-up changes only this report and D43’s roadmap entry; its new exact-head CI results are recorded in the PR handoff. Merge remains pending.

## Limits and remaining gates

This synthetic SQLite statement-abort regression covers ordinary close/reopen and retry only. It does not establish crash/power-loss/full-disk durability, concurrency behavior, physical-device acceptance, validated scent prediction, safety, manufacturing, efficacy or release approval. No real ingredient data or invented provenance is introduced; the local-first app and deterministic pure Dart engine are unchanged.

D43 coordinator full-diff review and acceptance are complete; PR merge remains pending. Item #6 and D12–14/D16 plus RG-O1–O5, RG-M1–M6 and RG-F1/F2 remain unresolved. Main stays free/ad-free/payment-free for all ages; Draft #29 remains untouched, real banners blocked and Pro deferred.
