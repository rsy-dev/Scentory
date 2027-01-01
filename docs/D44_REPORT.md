# D44: Bilingual recipe deletion failure and retry

Status: **implementation locally verified; coordinator acceptance and merge pending**. D44 remains unchecked until final-head CI and coordinator acceptance-evidence review are complete. Final PR-head CI links and review status are recorded in the PR handoff; this report does not claim release approval.

## Baseline and scope

- Accepted [plan](D44_PLAN.md): [PR #84](https://github.com/rsy-dev/Scentory/pull/84), final plan head `d9ba85dcc715845d3d0167b57a75477d1dfbfd92`, merged at `36bf138baa4d9187a75b835401bf40fd1bd5ff6e`. Refreshed `origin/main` and this worktree's initial HEAD matched that merge SHA on 2027-01-01 KST.
- Implementation commit: `98f8206dadc4f09b4d4e335f04a13965f7303392`. Subsequent documentation commits contain this report and D44's roadmap entry; the PR head identifies the complete reviewed tree.
- Preflight refreshed `git fetch origin`, GitHub open PRs, `orca agent list --json`, `orca orchestration worker-list --json`, and `orca worktree list --json`. Across 137 Scentory worktrees, D44+ documents existed only in the accepted planning worktree and this implementation worktree; no later plan or competing D44 implementation was visible. This dispatch was the only visible working Scentory agent and the live D44 implementation worker. Older waiting agents/retained assignments with unverifiable liveness were not assumed terminated or modified.
- Only unrelated Draft #29 was open. It remains untouched; no main/deletion/schema contract change or already-covered UI gap was found. The real deletion handler still catches errors and navigates to the library only after success.
- Exactly three allowed files change: new `test/recipe_delete_failure_widget_test.dart`, this report, and only D44's entry in `ROADMAP.md`. Runtime, schema, existing tests/helpers, fixtures, dependencies, generated tracked files and CI remain unchanged. Helpers are local to the new test.

## One scenario, two executed cases

The new file contains **one `testWidgets` declaration**, executed independently for `ko` and `en`: **failed deletion preserves detail and fresh-confirmation retry**.

| Plan criterion | Assertions and evidence |
| --- | --- |
| 1: isolated bilingual fixture | Each locale owns an in-memory SQLite database and provider container, with the real `ScentoryApp` and router. Existing fictional `assets/data/catalog.json` supplies IDs, version and source references. Fixed-time target metadata includes collection membership, color and engine version; target parts are Sun 2.125 and Petal zero, with JSON-encoded fixture provenance. A distinct control recipe/part, collection and selected language are seeded. Deterministically ordered `SELECT *` snapshots cover every column of all four tables, with initial row-count/preference checks. A separately copied, nonempty Wood 7.375 / Sun zero session blend is captured. Actual library navigation opens the target; hit-testable name/raw-part assertions establish its visible identity. |
| 2: confirmed failure | A test-only `BEFORE DELETE ON recipes` trigger restricted to the target raises `D44 target recipe deletion denied`. Actual delete and affirmative dialog controls invoke the real handler; no direct `deleteRecipe` call, mock, outer transaction or runtime hook is used. Assertions require the dialog to close and the exact locale-specific storage-error text within a snackbar that was absent before this operation. The same detail State and router configuration remain, the detail route/name/raw parts are intact, the library is not visible, and the delete control is enabled and hit-testable. Full database rows and copied session blend remain equal to baseline, with no uncaught Flutter exception. The handled SQLite marker is not required to leak into UI. |
| 3: cancel then confirmed retry | Only the trigger is dropped; stale failure feedback is explicitly removed before retry. A fresh real confirmation opens and baseline preservation is checked before answering. Cancel closes it and preserves detail, all rows and the session blend. A third confirmation again preserves baseline until affirmed. Success requires the library route and screen, no detail/dialog/error snackbar, absent target name and visible control name. The complete four-table result must equal an expected list derived **before deletion** by removing only the target recipe and its parts from baseline; control metadata/parts, collection and language stay exact. The session blend remains unchanged. |
| 4: isolation and cleanup | Each locale seeds and closes its own database. Registered teardown unmounts the widget tree, settles disposal, disposes the provider container and then closes SQLite, including failed-assertion cleanup. Existing scrolling conventions and `pumpAndSettle` are used without arbitrary sleeps. |

This is a deterministic UI error/recovery stimulus, not a second cascade-rollback or disk-reopen experiment. D40 coverage is retained unchanged.

## Validation and self-review

Executed on 2027-01-01 KST with Flutter **3.47.9**, framework `c197ca5199`, Dart **3.13.7** (`flutter --version`, exit 0).

| Exact command | Result |
| --- | --- |
| `flutter pub get` | Exit 0; dependencies resolved, 30 newer incompatible versions reported; none upgraded. |
| `dart run build_runner build` | Exit 0; 26 seconds, 74 ignored outputs. No generated/dependency files enter the PR. |
| `dart format test/recipe_delete_failure_widget_test.dart` | Exit 0; new file formatted. |
| `flutter test test/recipe_delete_failure_widget_test.dart --reporter expanded` | Final run exit 0; both named locale cases passed. The initial development run failed both cases before failure injection because its assertion used the root router configuration URI (`/recipes`) for a pushed detail route. Corrected the test to use `GoRouterState.of(detail).uri.path`, retain the full configuration baseline and assert the same detail State, following existing range-widget coverage. No runtime failure or weakened acceptance criterion was involved. |
| `dart format --output=none --set-exit-if-changed lib test` | Exit 0; 39 files, 0 changes. |
| `flutter analyze` | Exit 0; no issues (final run 1.7 seconds). |
| `flutter test test/recipe_delete_failure_widget_test.dart test/recipe_widget_test.dart test/recipe_delete_rollback_test.dart test/stored_recipe_range_test.dart test/bottle_color_widget_test.dart test/release_qa_test.dart --reporter expanded` | Exit 0; **all 18 cases passed**, including the two new locale cases. Output captured in a temporary local log outside the repository. |
| `git diff --check` / `git diff --cached --check` | Exit 0; no whitespace errors. |

Full-diff self-review checked the three-file allowlist, preservation of all pre-D44 roadmap text, one declaration/two isolated cases, target-restricted stimulus, real UI confirmation path, exact four-table/session oracles, same-detail recovery, explicit baseline-derived deletion expectation, stale-snackbar handling and teardown order. No local platform build or device run is required by the plan. Unchanged push and pull-request CI supply full-suite integration and Android debug-build evidence; exact final-head run links belong to the PR handoff rather than a self-referential report SHA.

## Remaining gates and limitations

Coordinator acceptance-evidence review and merge remain pending; D44 is unchecked. Item #6 remains In progress for bounded continuation only. Owner evidence, D12–14/D16, RG-O1–O5, RG-M1–M6 and RG-F1/F2 remain unresolved: rights/brand, policy/consent, market/age/category/privacy decisions, physical-device/backup/native QA, accounts/signing, final artifacts and store acceptance. Main stays free/ad-free/payment-free for all ages including children; Draft #29 remains untouched, real banners blocked and Pro deferred.

Synthetic in-memory widget evidence cannot establish disk/crash/power-loss/full-disk durability, native failure behavior, accessibility/device acceptance, validated scent prediction, safety, manufacturing, efficacy or release approval. No ingredient data, real provenance, rights or safety limits are invented. Local-first storage and the pure deterministic Dart engine remain unchanged; no server, login or AI API is added.
