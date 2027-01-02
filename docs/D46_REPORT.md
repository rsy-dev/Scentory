# D46: Bilingual collection rename failure and retry — evidence

Status: **complete; coordinator accepted the bounded criteria and implementation PR #89 is merged**. The [merged plan](D46_PLAN.md) is implemented by one parameterized widget scenario with two independent locale cases, Korean and English. Runtime behavior is unchanged.

## Baseline and ownership

Baseline: fetched `origin/main` and clean checkout `fa803c99ae7f422e6f48027c636a0338b1ad6dff`, merge of [plan PR #88](https://github.com/rsy-dev/Scentory/pull/88), on 2027-01-02 KST. Implementation dispatch `ctx_b2e8031ede37` / task `task_70fa651db404` authorizes execution. Test implementation SHA: `37e8577f1ff8e5bbf7f818aed05c0736afb05fb0`; subsequent changes are report/roadmap evidence. The PR description and coordinator handoff carry the final documentation-inclusive head and final-head CI links without a self-referential hash here.

Preflight fetched main, checked a clean working tree and open PRs, read the merged plan, architecture, existing D42/D45 tests and collection UI contract, and listed worktrees. Only unrelated Draft #29 was open. Coordinator reply `msg_26117ad72f60` explicitly confirmed this dispatch is the sole active D46 implementation owner, no D46/later-stage overlap, PRs #84–#88 merged, Item #6 unchanged in its recorded bounded-continuation state, no new owner answers, and no evidence invalidating D45 acceptance. These are coordinator-supplied ownership/item facts, not independent owner approval or a fresh direct item export. No item status, historical roadmap entry or release gate changed.

## Coordinator acceptance and merge

In follow-up dispatch `ctx_c485a2f5a429` / task `task_3a47ea3f767b` on 2027-01-02 KST, the coordinator confirmed independent review and acceptance of D46's bounded criteria: exact three-file implementation scope, report/roadmap mapping, both final-head CI successes, no actionable reviews/threads, and merged state. [Implementation PR #89](https://github.com/rsy-dev/Scentory/pull/89), final head `4d638d433f804c771404529dc2bf22f62ab6caba`, merged as `bea0379eae8c2df4be4fc934e41dcacf75d815a9`. Its [push CI](https://github.com/rsy-dev/Scentory/actions/runs/53251914213) and [PR CI](https://github.com/rsy-dev/Scentory/actions/runs/53251937063) succeeded. D46 is now checked complete; this records coordinator acceptance rather than worker self-approval and closes no release gate.

This docs-only follow-up starts from that merge and changes only this report and D46's roadmap entry. Earlier implementation commands and evidence below remain historical; no D47 work is included.

## Criterion-to-assertion mapping

All helpers are local to [the new test](../test/collection_rename_failure_widget_test.dart). Only that test, this report and D46's roadmap entry change.

| Plan criterion | Evidence |
| --- | --- |
| 1 — isolated real app and baseline | One `testWidgets` declaration inside `['ko', 'en']` creates independent in-memory databases, provider containers, fictional catalogs and the real app/router. `_seed` and `_expectSeedLoads` assert two selected members, one other member, one unfiled recipe, fixture versions/source strings, decorative colors, distinct timestamps and exact finite fractional/zero parts. Baseline assertions cover collection IDs/names, locale preference and table counts (4 recipes, 12 parts, 2 collections, 1 preference). `_snapshot` captures every column of all four tables in deterministic primary-key order, retaining raw indented source-reference strings. The distinct session blend is copied. Initial library checks require selected chip, expanded management, both member cards and exclusion of other cards. |
| 2 — failed rename through controls | A single `BEFORE UPDATE OF name` trigger matches selected ID and the proposed trimmed name, raising `D46 target collection rename denied`. The row-scoped localized rename button opens the actual dialog; its field controller must contain the stored original name. Entering a padded new name and tapping localized Save closes the dialog and displays the exact localized storage-error snackbar. `expectSelectedLibrary` requires the same library State, original selected chip/row, enabled visible rename action, exactly both member cards, no proposed chip/row, and exact database/session preservation with no uncaught exception. No direct tested rename call, mock or outer transaction is used. |
| 3 — cancel and explicit retry | The handled snackbar is removed and only the test trigger dropped. Each reopened dialog must contain the original name. Entering the proposal and cancelling repeats complete baseline/filter/card/session checks. A third opening and padded Save succeeds: original chip/row disappear, trimmed name appears in both, selected chip persists and exactly two members remain. `_afterRename(before)` is computed before mutation and changes only the selected collection name; every raw column in all tables, including IDs and memberships, must match this explicit oracle. All shows four cards, Unfiled only the originally unfiled card, the other collection only its member, and reselecting the renamed collection only its two members. Each filter repeats database/session and no-error checks. |
| 4 — lifecycle and accounting | Cleanup is registered before seeding and unmounts/settles the widget tree, disposes the container and closes the database, including on failed assertions. UI actions use awaited `pumpAndSettle`; database operations use awaited `runAsync`. There are no arbitrary sleeps. Finders scope actions to the intended collection row and dialog; field contents are asserted directly. This is one scenario, two locale cases, not a disk-reopen experiment. |
| 5 — completion gate | Complete: coordinator acceptance and merged PR #89 are recorded above, including successful final-head push/PR CI. D46 is checked; release gates remain unresolved. |

## Commands and results

Validated environment: Flutter **3.47.9**, Dart **3.13.7**. Local commands ran on 2027-01-02 KST.

| Command | Result |
| --- | --- |
| `dart format test/collection_rename_failure_widget_test.dart` | Exit 0, formatted the new file; initially warned about unresolved `flutter_lints` before package setup. |
| `flutter test test/collection_rename_failure_widget_test.dart --reporter expanded` | First attempt resolved existing locked packages, then failed to compile because ignored `lib/data/database.g.dart` was absent in the fresh checkout. No scenario executed on this attempt. |
| `dart run build_runner build` | Exit 0, generated ordinary ignored output (80 outputs); no tracked generated changes. |
| `dart format --output=none --set-exit-if-changed lib test` | Exit 0: 41 files, 0 changed. |
| `flutter analyze` | Exit 0: no issues. |
| Focused command below | Exit 0: all **10 cases passed**, including both D46 locale cases and eight existing cases. No test assertion failure or runtime fix was needed after generation. |
| `bash -n tool/verify_release_readiness.sh` | Exit 0. |
| `python3 -m unittest discover -s tool -p 'test_*.py' -v` | Result recorded in PR handoff after completion. |
| `git diff --check`, `git diff --cached --check` and full diff inspection | Passed; exact three-file allowlist and unchanged pre-D46 roadmap verified. |

```sh
flutter test test/collection_rename_failure_widget_test.dart test/collection_rename_rollback_test.dart test/collection_delete_failure_widget_test.dart test/recipe_widget_test.dart test/release_qa_test.dart --reporter expanded
```

Two exploratory reads used nonexistent guessed paths (`lib/presentation/recipe_metadata_dialog.dart` and `.github/workflows/ci.yml`); actual dialog code in `recipes_screen.dart` and unchanged `.github/workflows/flutter.yml` were then inspected. `git diff --no-index /dev/null` returned its normal difference exit code 1 during new-file review. No dependencies, existing tests, runtime, schema, fixture or CI settings changed. Unchanged CI supplies full-suite integration and Android debug-build checks; no local platform build or device run is required or claimed.

## Limits and remaining gates

The trigger aborts before the rename update; this is deterministic handled UI failure evidence, not D42's interrupted-upsert/disk-reopen experiment. Synthetic in-memory tests do not establish disk/crash/power-loss/full-disk durability, native failure, physical-device/accessibility acceptance, backup, safety, manufacturing, efficacy, validated scent prediction or release approval. No real fragrance data, provenance, citations or safety limits were invented.

Item #6 remains in bounded continuation. Owner evidence, D12–14/D16 and [release-register](RELEASE_GATE_REGISTER.md) RG-O1–O5, RG-M1–M6 and RG-F1/F2 remain unresolved. Local-first/free/ad-free/payment-free behavior for all ages including children is unchanged; Draft #29 is untouched, real banners blocked and Pro deferred. No production ad, signing, privacy, account or store setting changed. D46 coordinator acceptance and implementation merge are complete; green CI closes no release gate.
