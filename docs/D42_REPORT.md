# D42: Collection rename interrupted during upsert

Status: **implementation and local verification complete; final-head CI and coordinator acceptance-evidence review pending**. D42 remains unchecked. This report covers only the separately dispatched [D42 plan](D42_PLAN.md).

## Baseline and preflight

On 2026-12-31 KST, fetched `origin/main` and the clean implementation checkout were `d7a9c887ad12b7a055505b663d8564f7933f19b2`, the merge of plan PR #80. The implementation commit is `94294e808b1d4a27687989d770339db8260d9db9`; subsequent documentation commits change no test behavior. The schema version 4 and existing `saveCollection` trim/validate/upsert contract remain unchanged. A targeted search of existing tests found no equivalent rename-abort case.

Before edits, the coordinator refreshed Item #6 as **In progress**, strictly bounded continuation without any release/ad approval. In Orca reply `msg_8126cc4eb2b0`, the coordinator confirmed D41 acceptance after diff and exact-head CI review, its merge at `c0c30daf110de1dc2d91dd38a4d05ff29fa5cff7`, and the reviewed/merged D42 plan. Earlier roadmap/report wording remains untouched. The same refresh confirmed dispatch `ctx_be3d94d747f5` in pipefish is the sole D42 implementation assignment, the horseshoe planning worker completed/idle, the retained thresher D41 worker idle, and no overlapping active D42 implementation. The local Orca worktree inventory was also refreshed; retained worktrees alone were not treated as terminated workers.

Only unrelated Draft [PR #29](https://github.com/rsy-dev/Scentory/pull/29) was open at `60a3b8a194782e967b450c714fb4e38069a81eeb`, unchanged and unmerged. Its privacy-gated banner scope remains separate. No SDK, audience or data-flow change was introduced.

## Acceptance mapping

One new declaration and one executed case in [collection_rename_rollback_test.dart](../test/collection_rename_rollback_test.dart): `collection rename abort restores all tables across reopen before retry`.

| Plan criterion | Evidence |
| --- | --- |
| 1 — isolated disk fixture | Fresh test-owned SQLite file, fictional `assets/data/catalog.json`, selected collection with two compatible recipes, another collection/member, an unfiled recipe and English preference. Initial loads assert all memberships, metadata, valid rose color, timestamp, catalog/engine versions, exact fractional and zero raw parts and whitespace-preserving fixture provenance. Both initial collection IDs/names are asserted. Deterministic primary-key-ordered `SELECT *` snapshots retain every column of all four application tables. Numeric inputs are editor values, not safety limits. |
| 2 — reject real rename | One selected-ID `AFTER UPDATE OF name ON recipe_collections` trigger requires the seeded old name, trimmed proposed new name, unchanged ID and selected row already storing that new name. The real `saveCollection('first', '  Renamed collection  ')` must throw `SqliteException` with exact marker `D42 abort after selected collection rename`. Uses `RAISE(ABORT)` without outer transaction, direct SQL rename, membership mutation, mocks or production hooks. |
| 3 — exact restoration before retry | Immediately after rejection and after closing/reopening the same file, complete four-table snapshots equal baseline and all four recipe loads assert exact metadata, raw parts and provenance. Both comparisons precede trigger removal/retry; no repair, resave or normalization occurs. |
| 4 — name-only recovery | Drop only the test trigger, then call the same public method with the same ID and padded name. The full expected snapshot is baseline with exactly the selected collection name changed to `Renamed collection`. Compare that full state and all recipe loads immediately and after another close/reopen. Nested finally blocks close the active connection and remove only the test-owned temporary directory, including assertion failures. |

## Commands and outcomes

Flutter **3.47.9** / Dart **3.13.7**. Ignored Drift generation was needed in the fresh checkout. No dependency or tracked generated-file changes occurred.

| Command | Result |
| --- | --- |
| `flutter --version` | Exit 0; versions above. |
| `flutter pub get` | Exit 0; locked dependencies retained. |
| `dart run build_runner build` | Exit 0. |
| `dart format test/collection_rename_rollback_test.dart` | Exit 0; formatted the new file. |
| `dart format --output=none --set-exit-if-changed test/collection_rename_rollback_test.dart` | Exit 0; zero changes. |
| `flutter analyze` | Exit 0; no issues. |
| `flutter test test/collection_rename_rollback_test.dart test/collection_delete_rollback_test.dart test/collection_deletion_preservation_test.dart test/recipe_storage_test.dart test/database_test.dart` | Exit 0; all **12** cases passed, including the single new D42 case. |
| `git diff --check` and `git diff --cached --check` | Exit 0. |

No setup, analysis, formatting or test failure occurred. A pre-generation file-existence probe returned exit 1 because ignored `lib/data/database.g.dart` was absent; normal generation then succeeded. No contract or trigger assertion was weakened. Full-diff self-review checked the exact three-file allowlist, all acceptance criteria, trigger intermediate-state guards, full raw-column comparisons, restoration before retry, name-only recovery and cleanup. Existing tests/helpers, runtime/schema, dependencies, fixtures, UI, earlier evidence and CI remain unchanged. No extra local platform build or D15 evidence run was performed. Unchanged full-suite CI supplies integration coverage; final-head CI and PR review outcomes will be reported in the PR and handoff. Coordinator acceptance remains required.

## Limits and preserved gates

This synthetic case establishes SQLite statement-abort restoration and normal reopen/retry behavior only. It does not establish crash/process-kill/power-loss/full-disk durability, concurrency, native failure UX, physical-device acceptance, safety, manufacturing, efficacy, validated scent prediction or release approval.

D12–14/D16 and [release-register](RELEASE_GATE_REGISTER.md) RG-O1–O5, RG-M1–M6 and RG-F1/F2 retain all gates: owner assignment; approved dated AdMob/UMP configuration, message/region/vendor/purpose/data-use, refusal/withdrawal/privacy-options evidence, exact SDK mapping and accountable review; launch markets, truthful age bands/Kids category, public Korean/English privacy URLs and reviewed ATT applicability; rights/licensing/brand; device/native QA/backup/accessibility; accounts/signing; final artifacts and store evidence. Item #6's administrative continuation supplies none of the missing owner evidence.

Main stays **free/ad-free/payment-free for all ages including children**, with unlimited local storage and no server/login/AI API. The pure Dart deterministic engine, 54-note runtime catalog and separate fictional fixtures remain unchanged. Draft #29 remains untouched/unmerged, real banners blocked and Pro deferred. No owner approval, policy compliance, store submission, release or revenue conclusion follows from this test or green CI.
