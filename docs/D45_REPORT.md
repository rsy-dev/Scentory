# D45: Collection deletion failure and retry — implementation evidence

Status: **implemented; coordinator acceptance pending, D45 remains unchecked**. One parameterized widget scenario declares two independent cases (`ko`, `en`), following the [accepted D45 plan](D45_PLAN.md). This is synthetic local UI/storage evidence, not device or release acceptance.

## Baseline and ownership

Inspected on 2027-01-02 KST at clean HEAD and fetched `origin/main` `2e3a7be43cf6bcbc73ff348418ee15c8ef1bda13`, the merge of [plan PR #86](https://github.com/rsy-dev/Scentory/pull/86). The separate coordinator dispatch `ctx_255f6870ea31` / `task_a2c239c1a0aa` authorizes this implementation. Test implementation commit: `f81f9e122cf7758090bbcb3843aab5bef4c7b298`; later commits are report/roadmap evidence only. The PR description and coordinator handoff record the final documentation-inclusive head and exact-head CI URLs, avoiding a self-referential commit hash here.

Preflight used `git fetch origin`, `git rev-parse HEAD origin/main`, `git status --short --branch`, GitHub open-PR search and PR #86 metadata, `orca agent list --json`, `orca worktree list --json`, and all paginated `orca orchestration worker-list --limit 100 --json` results (174 dispatches). Of 138 Scentory worktrees, only this checkout and the completed D45 planning checkout contained D45 plans; no later D46–49 plan appeared. This dispatch was the only visible working Scentory agent/live dispatch; older waiting/unverifiable records were not assumed terminated. Only unrelated Draft #29 was open, unchanged at `60a3b8a194782e967b450c714fb4e38069a81eeb`. Main, accepted plan, collection UI/schema, existing D38/D41/D44 coverage and the focused-test contracts matched the plan's assumptions; no competing scope was found.

Item #6 In progress and earlier D44 acceptance remain coordinator-supplied evidence, not a fresh direct item export: the accepted plan records that this CLI does not support `orca bot item`. No item status, owner question or historical roadmap stage was changed.

## Criterion-to-assertion mapping

All helpers are local to [the new test](../test/collection_delete_failure_widget_test.dart). No existing test/helper, runtime, schema, fixture, dependency, generated tracked file or CI change is included.

| Plan criterion | Assertions and execution |
| --- | --- |
| 1 — isolated real app and exact baseline | The single `testWidgets` declaration runs inside the `['ko', 'en']` loop; each case creates its own `NativeDatabase.memory()`, catalog, `ProviderContainer` and real `ScentoryApp` router. `_seed` creates two selected members, one surviving-collection member, one already-unfiled recipe and the selected language. `_expectSeedLoads` verifies fixture versions, decorative colors, timestamps, raw fractional/zero parts and source references. `_snapshot` selects every column of all four tables in primary-key order, preserving raw indented reference strings. Baseline counts are 4 recipes, 12 parts, 2 collections and 1 exact locale preference. A distinct nonempty session blend is copied with `Map.of`. Library navigation, selected chip, expanded management, exactly both member cards and excluded unrelated cards are asserted before mutation. |
| 2 — actual failed confirmation and preservation | One target-only `BEFORE DELETE ON recipe_collections` trigger raises `D45 target collection deletion denied`. `openDelete` and `answer` tap the actual row's delete button and dialog controls; the test never directly calls or mocks `deleteCollection` and adds no outer transaction. The dialog closes and a snackbar contains the exact Korean/English storage-error text. `expectSelectedLibrary` checks the same `RecipesScreen` State, selected target chip, both member cards, excluded unrelated cards and a hit-testable enabled delete button. `expectPreserved` compares the complete database to the original snapshot, the session to its copy and `takeException()` to null. |
| 3 — cancel then fresh-confirmation recovery | The earlier snackbar is explicitly removed and asserted absent, then only the named trigger is dropped. A new dialog is opened and cancelled; all baseline/filter/card/session assertions repeat. Another new dialog is opened and affirmed. Target chip and row disappear, All is automatically selected and all four cards are present. `_afterDeletion(before)`, computed before any deletion, removes only the target collection row and nulls only its members' `collection_id`; every other raw column remains exact. Unfiled shows exactly `first`, `second`, `unfiled`; the surviving collection shows only `survivor`. `expectRecovered` repeats exact database/session/no-error checks after each filter. |
| 4 — lifecycle, synchronization and accurate accounting | Each case registers cleanup before seeding. Teardown unmounts the widget tree and settles it, then disposes the provider container before closing the database in `finally`, including failed assertions. Database setup/snapshot/trigger operations are awaited through `runAsync`; UI actions use `pumpAndSettle` and visible-control navigation, with no arbitrary sleeps. A localized snackbar establishes failure completion; recovery requires both the completed UI transition and the explicit database oracle. There is one scenario declaration and two executed locale cases, not two different scenarios or a disk-reopen test. Development failure history appears below. |
| 5 — acceptance gate | This report and the existing D45 roadmap entry leave D45 unchecked. Final-head CI and full-diff/review checks are recorded in the PR handoff; coordinator acceptance and merge remain pending. |

## Actual local commands and results

Environment: `flutter --version` reported Flutter **3.47.9**, Dart **3.13.7**. Commands ran in the implementation checkout on 2027-01-02 KST.

| Command | Result |
| --- | --- |
| `dart format test/collection_delete_failure_widget_test.dart` | Initial pass formatted the new file, exit 0, but warned that `package:flutter_lints/flutter.yaml` was unresolved before dependency setup. Later passes after setup succeeded without that warning; the final finder fix formatted one file. |
| `flutter pub get` | Exit 0; existing locked dependencies resolved, with informational notices about newer incompatible versions. No dependency/lockfile changes. |
| `dart run build_runner build` | Exit 0; ordinary ignored Drift/build output generated (78 outputs), no generated tracked changes. |
| `dart format --output=none --set-exit-if-changed lib test` | Passed twice, including after the final test edit: 40 files, 0 changed, exit 0. |
| `flutter analyze` | Passed before and after the finder correction: no issues, exit 0 (final run 2.0 seconds). |
| Focused command below — first run | Exit 1: 11 passed, both new locale cases failed before mutation. The tooltip finder returned `RawTooltip`, causing the test's `IconButton` cast to fail. Replaced only the new test's finder with a row-scoped `IconButton` predicate matching its localized tooltip; retained the enabled-control assertion. This was a test harness error, not a production-behavior fix or weakened acceptance criterion. Failure teardown completed and the independent second locale executed. |
| Focused command below — final run | Exit 0: **all 13 cases passed**, including both new locale cases and all 11 existing focused cases. |
| `git diff --check`, `git diff --cached --check`, complete staged diff inspection | Passed for the test commit; repeated for report/roadmap and complete final diff before handoff. |

```sh
flutter test test/collection_delete_failure_widget_test.dart test/collection_deletion_preservation_test.dart test/collection_delete_rollback_test.dart test/recipe_delete_failure_widget_test.dart test/recipe_widget_test.dart test/release_qa_test.dart --reporter expanded
```

A read of guessed `.github/workflows/ci.yml` failed with “No such file or directory”; `rg --files .github/workflows` located the unchanged `.github/workflows/flutter.yml`, which was then inspected. No validation command was omitted or replaced as a result. No local full suite or platform build was run; integration coverage uses the unchanged full-suite push/PR CI, whose workflow also runs tooling tests and an Android debug build. Those CI steps supply no native/device acceptance or release approval.

## Limits and remaining gates

The abort happens before the parent collection row is deleted. This proves handled collection-mutation UI failure and fresh-confirmation recovery only; it does not duplicate D41's interrupted-unfiling/disk-reopen experiment or establish disk/crash/power-loss/full-disk durability. Both locales use synthetic in-memory SQLite and the existing fictional fixture. No physical-device, native-failure, accessibility-device, backup, signing, final-artifact, store, publication or release validation was performed. No scent/safety/manufacturing/efficacy prediction is validated, and no ingredient data, references, rights or safety limits were invented.

Item #6 remains In progress for bounded continuation. Owner evidence, D12–14/D16 and [release-register](RELEASE_GATE_REGISTER.md) RG-O1–O5, RG-M1–M6 and RG-F1/F2 remain unresolved. Main stays local-first, free/ad-free/payment-free for all ages including children; Draft #29 remains untouched, real banners blocked and Pro deferred. No policy, consent, market/age/category/privacy, monetization, SDK or audience/data-flow decision changed. Coordinator acceptance and merge are still required; green CI does not close any release gate.
