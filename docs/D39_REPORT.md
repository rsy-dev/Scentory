# D39: Later-part recipe save rollback evidence

Status: **implemented and accepted by coordinator evidence review**. [Implementation PR #75](https://github.com/rsy-dev/Scentory/pull/75) is merged; the acceptance record below distinguishes coordinator review from independent approval. This report covers only the two SQLite exception/transaction regression cases required by the [merged plan](D39_PLAN.md).

## Baseline and preflight

- Refreshed `origin/main` and implementation baseline: `c54cc47d7e6372f3266a3af33430cb3818ff768c`, the merge of [D39 plan PR #74](https://github.com/rsy-dev/Scentory/pull/74). A second fetch on 2026-12-30 confirmed the same main. Test implementation commit: `4e29aa12259eb0bb3797d76abdf86b3d482d4dd7`; subsequent report/roadmap evidence does not change the tests.
- Compared main against the plan's inspected `cfde14386a1ecad522aa96cac6d59d54e89da4da`: only the D39 plan and roadmap changed. The [production transaction](../lib/data/database.dart), SDK/dependencies, audience and data flows are unchanged. The [storage contract](D8_D9_REPORT.md#storage-contract) still promises transactional metadata and parts writes.
- Read item #6 with `orca bot item show 6 --after e268 --json` and again after `e306`: still `needs_you`, with unanswered owner question `e269`; no new owner decisions were inferred. Draft [#29](https://github.com/rsy-dev/Scentory/pull/29) remained the only open PR, at `60a3b8a194782e967b450c714fb4e38069a81eeb`, unmerged and untouched.
- Inspected Orca agents, worker accounting and assignment specs. This dispatch owns D39; other retained assignments concern earlier D28–D38 stages, not these D39 tests. Stale/unverifiable liveness was not treated as proof those processes exited. No competing D39 implementation or PR was found.
- Existing test searches still found the invalid-collection rollback in `recipe_storage_test.dart` and the first-part trigger in `bottle_color_widget_test.dart`, not later-part rejection plus complete four-table comparison and reopen before recovery. No plan stop condition was observed, and test behavior did not contradict the production transaction contract.

## Cases and acceptance mapping

[New test file](../test/recipe_save_rollback_test.dart) registers exactly two disk-backed cases from the create/update loop:

1. `create later-part failure restores all tables across reopen before recovery`
2. `update later-part failure restores all tables across reopen before recovery`

| Plan criterion | Evidence in both cases |
| --- | --- |
| 1 — isolated persisted baseline | Each case owns a fresh temporary directory/database, two named collections, stored English preference and an unrelated recipe. The update case also seeds an editable target with original name, rose color, first-collection membership, fixed timestamp and an old-only Wood part. Only `assets/data/catalog.json` fictional ingredients/source references are used; fractional and zero relative parts are retained. `_snapshot` selects every column of all four tables in deterministic primary-key order, preserving integer timestamps and raw JSON strings. Baseline source-reference whitespace makes preservation distinguishable from re-encoding. |
| 2 — prove later transactional failure | The explicitly ordered map inserts fractional Sun before zero Petal. A target/Petal-specific `BEFORE INSERT` trigger uses `RAISE(ABORT, ...)` only when it sees the proposed name, blue color, second-collection membership and earlier new Sun value; update additionally requires old-only Wood to be absent. `throwsA(isA<SqliteException>().having(...))` requires the exact message `D39 later part after transactional writes`. A validation error, first-insert rejection or missing earlier write cannot satisfy it. The real `saveRecipe` runs without mocks or production hooks. |
| 3 — restoration before recovery | Immediately after rejection the complete four-table snapshot must equal baseline. Original target/unrelated loads, metadata, timestamps, ratios, editability and language are checked; create additionally requires absent target and absent target parts. The same database is closed/reopened and all baseline comparisons and load/presence checks repeat **before** dropping the trigger or retrying. No restoration writes occur. |
| 4 — recovery and persistence | Only after the reopen comparison does the test drop its one trigger and retry the identical valid save. Every non-target row must equal baseline exactly, while exactly two recipes remain and target name/color/membership, exact two-part map, absence of old-only Wood, catalog version, `ScentProfile.engineVersion` and fixture-derived source strings are asserted. The new timestamp is bounded by the save call at SQLite's whole-second precision, with no sleep or requirement to cross a second. A second reopen must equal the complete recovered snapshot and pass the recovery assertions again. Nested `finally` cleanup closes the current connection and deletes only the case's temporary directory even on assertion failure. |

## Commands and actual outcomes

Local environment: Flutter **3.47.9**, Dart **3.13.7**, macOS; inspected 2026-12-30 KST. All three exact planned verification commands ran once and passed; there was no failed test, formatter check or analyzer run and no fixture correction/retry.

| Command | Actual result |
| --- | --- |
| `flutter --version` | Exit 0; validated versions above. |
| `test -f lib/data/database.g.dart && test -f .dart_tool/package_config.json` | Exit 1; normal checkout setup was absent, so setup below was required. This was a prerequisite probe, not a passing test. |
| `flutter pub get` | Exit 0; existing locked dependencies resolved; no tracked dependency changes. |
| `dart run build_runner build` | Exit 0; 66 outputs reported; generated files remain ignored/untracked by Git. |
| `dart format test/recipe_save_rollback_test.dart` | Exit 0; formatted the new file (one file changed). |
| `dart format --output=none --set-exit-if-changed test/recipe_save_rollback_test.dart` | Exit 0; one file, zero changes. |
| `flutter analyze` | Exit 0; no issues. |
| `flutter test test/recipe_save_rollback_test.dart test/recipe_storage_test.dart test/database_test.dart test/bottle_color_widget_test.dart test/collection_deletion_preservation_test.dart` | Exit 0; **19 tests passed**, including both new cases. The original running process was collected after the coordinator's resume message; no duplicate test process was started. |
| `git diff --check` and `git diff --cached --check` | Exit 0 during implementation self-review. Final evidence checks are recorded with the PR. |

Preflight command diagnostics are not hidden as successful validation: `printenv ORCA_CLI_COMMAND ORCA_DEV_REPO_ROOT` returned 1 because neither override was set (the selected CLI was `orca`); a search containing unmatched `test/recipe_save*` returned 1 before file creation and was replaced with explicit existing paths. An unscoped Orca task-list request returned `run_required`; explicit read-only run-scoped assignment inspection succeeded. These were discovery diagnostics, not production/test failures.

Complete-diff self-review passed for exactly new `test/recipe_save_rollback_test.dart`, this report and D39's entry in `docs/ROADMAP.md`; 67 local Markdown paths/fragments resolved, and staged/unstaged whitespace checks passed. Every existing test/helper/assertion, runtime/app/schema, CI/tooling, dependency, catalog and tracked generated file is preserved. No local full-suite or platform build was requested; unchanged CI supplies integration coverage. Exact final-head CI, review and mergeability evidence will be handed to the coordinator with the PR; coordinator acceptance is not claimed here.

## Limits and preserved gates

These two tests establish application rollback for a deliberately injected SQLite statement-abort exception after earlier transactional writes, plus normal close/reopen and retry behavior. They do not establish concurrency safety, process-kill/power-loss/full-disk behavior, backup/restore guarantees, native storage-failure handling, physical-device acceptance or release readiness. The fractional/zero values are fictional editor inputs, not ingredient safety limits; no validated scent, manufacturing, safety or efficacy prediction is claimed.

Main remains **free/ad-free/payment-free for all ages including children**, with unlimited local storage and no server/login/AI API. Draft #29 remains untouched and unmerged, real banners blocked, and Pro deferred. Item #6's owner consent/configuration evidence, accountable reviewer, launch markets, truthful age bands/Kids category, public Korean/English privacy URLs and reviewed ATT applicability are still missing. [RG-O1–O5, RG-M1–M6 and RG-F1/F2](RELEASE_GATE_REGISTER.md) remain unresolved: owner assignment, rights/brand/licensing, consent/policy, markets/category/privacy, devices/native QA/backup/accessibility, accounts/signing, final artifacts and stores. D12–14/D16 remain incomplete. Existing ingredient provenance/license limitations, the 54-note runtime catalog and separate fictional fixtures are unchanged. No account/device/store action, merge, release, revenue or compliance approval occurred.

## Coordinator acceptance-evidence review — 2026-12-30 KST

During D40 preflight, the coordinator explicitly confirmed completed acceptance in Orca messages `msg_e006b67081d4` and `msg_1280ca3859d4`, authorizing this record and the next single-stage plan. The coordinator reported reviewing the merged #75 full diff, confirming the three-file test-only scope (`test/recipe_save_rollback_test.dart`, this report and D39's roadmap entry), and confirming both disk-backed create/update cases cover later-part rollback and recovery. This records the coordinator's supplied review; it is not a newly performed implementation review, GitHub review or independent approval.

GitHub read-only verification confirmed final PR head `a66d7647fb6c8a1b93b929697bd399cf62c84f8f`, merge commit `6e870b6f10ec99b16f22a21a18fea6228c9e33aa`, and successful [push CI 52708547593](https://github.com/rsy-dev/Scentory/actions/runs/52708547593) and [PR CI 52708556556](https://github.com/rsy-dev/Scentory/actions/runs/52708556556). The pending-review statements in the historical implementation narrative above describe handoff-time status and are superseded by this acceptance record. All limits and unresolved release gates above remain unchanged; D39 acceptance is only acceptance of its bounded regression evidence.
