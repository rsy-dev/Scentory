# D41: Collection deletion interrupted during unfiling

Status: **implementation and local verification complete; final-head CI and coordinator acceptance-evidence review pending**. D41 remains unchecked. This report implements only the separately dispatched [D41 plan](D41_PLAN.md).

## Baseline and preflight

On 2026-12-31 KST, fetched main and the initial checkout were `631465625452b8543edab0c6024c6950cdeb560c`, the merge of plan PR #78. The plan records supplied coordinator acceptance of D40; its historical report and roadmap entry remain unchanged. The schema version 4, enabled foreign keys and single-parent DELETE with `ON DELETE SET NULL` in `deleteCollection` remain unchanged. The implementation commit is `6f3dc25ae9f1ecd0cac8be433580607c41210ec2`; subsequent documentation commits change no test behavior.

Refreshed Orca item #6 directly, including activity after e306. Its current status is **in_progress**, changed from Needs you at **e350**: coordinator event **e349** explicitly continues one bounded roadmap stage while consent/market evidence is awaited. This status change supplies no missing owner evidence and closes no release gate. The plan's earlier Needs you wording is historical. Only Draft [PR #29](https://github.com/rsy-dev/Scentory/pull/29) was open, still unmerged at `60a3b8a194782e967b450c714fb4e38069a81eeb`. The paginated worker inventory showed the prior D41 planning work settled; no other D41 implementation test existed in sibling Scentory workspaces. Older unverifiable retained assignments were not treated as terminated. This fresh continuation dispatch implements the merged plan's single stage.

## Acceptance mapping

One new declaration and one executed case in [collection_delete_rollback_test.dart](../test/collection_delete_rollback_test.dart): `collection unfiling abort restores all tables across reopen before retry`.

| Plan criterion | Evidence |
| --- | --- |
| 1 — isolated disk fixture | Fresh test-owned SQLite file; fictional `assets/data/catalog.json`; two selected-collection members, one other-collection member and one unfiled recipe. Loads assert memberships, rose bottle colors, timestamps, catalog/engine versions, exact finite fractional and zero raw parts, and whitespace-preserving fixture source-reference strings. Language is English. `SELECT *` snapshots cover all columns of all four application tables in deterministic primary-key order. |
| 2 — reject real unfiling | One member-restricted `AFTER UPDATE OF collection_id ON recipes` trigger requires old membership in the selected collection, new null membership, the updated row present with null membership, and the parent collection absent. The public `deleteCollection('first')` call must throw `SqliteException` with exact marker `D41 abort after collection member unfiling`. No sibling order, manual unfiling, outer transaction, mocks or runtime hooks are assumed. |
| 3 — restoration before recovery | Immediately after rejection and after close/reopen, exact four-table snapshots equal baseline and all four recipe loads verify metadata, raw parts and provenance. Trigger removal and retry happen only after reopened restoration checks. No repair, resave or normalization occurs. |
| 4 — successful recovery | Drop only the test trigger and invoke the same public method for the same collection. Expected full-table state removes only its collection row and sets only its two members' collection IDs to null. All recipe/part rows, other columns, other collection and preferences remain exact. Repeat snapshot and all recipe-load checks after another close/reopen. Nested finally blocks close the active connection and delete only the test-owned temporary directory. |

## Commands and outcomes

Flutter **3.47.9** / Dart **3.13.7**. Normal ignored Drift generation was run; no tracked generated files or dependency changes.

| Command | Result |
| --- | --- |
| `flutter --version` | Exit 0; versions above. |
| `flutter pub get` | Exit 0; locked dependencies retained. |
| `dart run build_runner build` | Exit 0. |
| `dart format test/collection_delete_rollback_test.dart` | Exit 0; 0 changes. |
| `dart format --output=none --set-exit-if-changed test/collection_delete_rollback_test.dart` | Exit 0; 0 changes. |
| `flutter analyze` | Exit 0; no issues. |
| `flutter test test/collection_delete_rollback_test.dart test/collection_deletion_preservation_test.dart test/recipe_delete_rollback_test.dart test/recipe_save_rollback_test.dart test/recipe_storage_test.dart test/database_test.dart` | Exit 0; all **14** cases passed, including the one new D41 case. |
| `git diff --check` and `git diff --cached --check` | Exit 0. |

No nonzero setup, formatting, analysis or test attempts occurred. Full-diff self-review checked the three-path allowlist, every acceptance criterion, trigger intermediate-state guards, exact raw-column coverage, restoration before retry, successful target-only unfiling and cleanup. Existing tests/helpers, runtime/schema, data, dependencies, platform files and CI remain unchanged. No local platform build or D15 evidence run was added; unchanged full-suite CI supplies integration coverage. Final-head CI and review outcomes are reported in the PR and handoff; coordinator acceptance remains required.

## Limits and remaining evidence

Synthetic SQLite statement-abort and normal reopen/retry evidence does not establish crash/power-loss/full-disk durability, concurrency, native failure UX, physical-device acceptance, safety, manufacturing, efficacy, validated scent prediction or release approval.

D12–14/D16 and [release-register](RELEASE_GATE_REGISTER.md) RG-O1–O5, RG-M1–M6 and RG-F1/F2 remain unresolved. Still missing: owner-approved dated non-secret AdMob/UMP message/region/vendor/purpose/data-use and refusal/withdrawal/privacy-options evidence, exact SDK mapping and accountable review; launch markets, truthful age bands/Kids category, public Korean/English privacy URLs and reviewed ATT applicability; rights/licensing/brand, device/native QA/backup/accessibility, accounts/signing, traceable final artifacts and store evidence. Item #6's administrative continuation does not supply those inputs.

Main stays **free/ad-free/payment-free for all ages including children**, unlimited local storage, no server/login/AI API. Draft #29 is untouched, real banners remain blocked, test ads are not revenue and Pro stays deferred. No owner policy approval, merge, store submission, release, revenue or compliance conclusion is implied.
