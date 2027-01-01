# D45: Collection deletion failure and retry in the bilingual UI

Status: **plan only; implementation and new test evidence NOT RUN**. One parameterized widget scenario, executed independently in Korean and English, will verify that a failed collection deletion preserves the selected filter and stored memberships, then succeeds only after fresh confirmation. No runtime or product behavior change is proposed.

## Evidence and prerequisites

Inspected on 2027-01-02 KST at clean HEAD and fetched `origin/main` `3ff0f7a68ee4ea6443400507a59bf2fc1c0c20e8`, the merge of [D44 PR #85](https://github.com/rsy-dev/Scentory/pull/85) from final head `f645275c09c92e3fb162f6ed23e3ecf6a189fe9c`. The coordinator's current session records D44 acceptance after scope/criteria review, both successful exact-head CI runs and merge, and records the result on Item #6. This is supplied coordinator review, not independent approval. D44's historical acceptance-pending roadmap/report wording is preserved verbatim by this append-only planning scope; it does not override that supplied acceptance. Main has no D45 stage.

[Product scope](PRODUCT.md) includes local collections and recipe deletion; [architecture](ARCHITECTURE.md) separates session blend state from persisted recipes, collections and language preferences. In [RecipesScreen](../lib/presentation/recipes_screen.dart), confirmed collection deletion calls the real `AppDatabase.deleteCollection`, invalidates collections and resets the selected filter to All only after success; failure instead displays the localized storage-error snackbar. [Database code](../lib/data/database.dart) deletes the collection row and uses `ON DELETE SET NULL` for recipe membership. [D38 tests](../test/collection_deletion_preservation_test.dart) already cover successful preservation/unfiling, cancellation/back and both locales. [D41 tests](../test/collection_delete_rollback_test.dart) cover interrupted unfiling and disk reopen at the storage layer. [D44 tests](../test/recipe_delete_failure_widget_test.dart) cover a different UI operation: recipe deletion from detail. [Release QA](../test/release_qa_test.dart) covers collection-list loading errors, not mutation failure. Targeted inspection of these files and [recipe widget tests](../test/recipe_widget_test.dart) found no confirmed collection-delete failure with preserved selected filter, localized error and newly confirmed retry. D45 closes only that UI gap, without repeating D41's disk-rollback experiment.

Ownership preflight refreshed open PRs, Orca worktrees/agents and all 173 paginated dispatch records. Only unrelated Draft [#29](https://github.com/rsy-dev/Scentory/pull/29) was open, unchanged at `60a3b8a194782e967b450c714fb4e38069a81eeb`. No D45+ plan existed across 138 listed Scentory worktrees; this dispatch (`ctx_25619656a297`) was the only D45 assignment and the only visible working Scentory agent. Older waiting/retained assignments with unverifiable liveness are not presumed terminated. Recheck main, open PRs and coordinator ownership before implementation; stop on competing scope.

Item #6 evidence is from the current coordinator session and existing [owner questions](STORE_READINESS.md#owner-questions--exact-distribution-blockers--orca-item-6), not a fresh direct item export: this installed CLI rejects `orca bot item` as unknown. The coordinator records Item #6 **In progress** for bounded continuation and D44 acceptance, while owner/policy/device/signing gates remain unresolved. Missing dated AdMob/UMP configuration and purpose/refusal mapping, market/age/category/privacy decisions and the release-register evidence remain missing; no new owner answer is inferred. Do not change the item or duplicate owner questions. This local synthetic stage depends on none of those missing decisions. Plan review/merge and a separate implementation dispatch are required before writing tests.

## Allowed files

This planning PR may change only new `docs/D45_PLAN.md` and append one unchecked D45 entry to `docs/ROADMAP.md`. Preserve the entire existing roadmap byte-for-byte, including historical statuses and all unresolved gates. No test or execution report is created now.

After plan acceptance and a separate implementation dispatch, allow only new `test/collection_delete_failure_widget_test.dart`, new `docs/D45_REPORT.md`, and D45's roadmap entry. Keep helpers local to the new test. Preserve runtime/schema, all existing tests/assertions/helpers, fixtures, dependencies, generated tracked files and CI.

## Exact acceptance criteria for implementation

1. **One scenario, two isolated locale cases.** Use the real app/router with provider overrides for an isolated in-memory SQLite database and the existing fictional catalog. Seed a selected collection with two recipes, a surviving collection with one recipe, an already-unfiled recipe and the selected language preference. Include existing fixture provenance/version metadata, decorative colors, finite fractional and zero raw parts. Capture every column of the four application tables in deterministic primary-key order, including raw source-reference strings. Seed and copy a distinct nonempty session blend. Navigate to the library, select the target collection and expand collection management; establish its selected chip, both member recipe cards and absence of unrelated recipe cards in the filtered list.
2. **Fail deletion through actual controls.** Install one test-only target-restricted `BEFORE DELETE ON recipe_collections` trigger with a distinctive `RAISE(ABORT, ...)` marker. Open the target collection's delete confirmation and affirm through the real UI. Do not call `deleteCollection` directly, mock its method, add an outer transaction, or alter production code. This trigger supplies a deterministic UI failure, not an interrupted-unfiling experiment. Require the dialog to close and the correct localized storage-error snackbar to appear, with no uncaught Flutter exception. Require the same library State to remain, target chip still selected, both target member cards still visible, unrelated cards still excluded, and target collection management/delete control still available. Require the exact baseline four-table data and copied session blend to remain unchanged. The caught database marker need not be exposed by the UI.
3. **Recovery requires a new confirmation.** Drop only the test trigger. From the same library, reopen deletion confirmation and cancel once; require no data/session/filter/card change. Open it again and affirm. Require the target collection chip and management row to disappear and All to become selected automatically, with all four recipe cards visible. Compare the entire database against an explicit baseline-derived expectation: only the target collection row is removed and only its two members' `collection_id` values become null. All recipe/part rows, remaining columns, provenance, unrelated collection and preferences remain exact. Select Unfiled and require exactly the two former members plus the already-unfiled recipe; select the surviving collection and require only its member. The session blend remains exact throughout. Do not use an observed post-delete snapshot as the expected oracle.
4. **Isolation and report.** Dispose the widget/provider tree before closing each database, including failure cleanup. Keep locales independent, synchronize on deterministic UI/database completion, avoid arbitrary sleeps, and clear or account for the earlier snackbar before assessing recovery. Record one scenario declaration and two executed cases accurately, mapping assertions to criteria 1–3. Record baseline/implementation SHAs, exact commands/results, development failures and limitations. If the unchanged behavior or a reliable fixture cannot meet these criteria, retain evidence and stop for coordinator re-scope; do not weaken assertions or fix runtime behavior under this plan.
5. **Completion gate.** Keep D45 unchecked until implementation verification, complete-diff review, successful final-head CI and coordinator acceptance-evidence review complete. Plan merge alone neither completes D45 nor authorizes implementation without the separate dispatch.

## Validation and handoff

For this docs-only PR, check the exact two-file allowlist, relative Markdown links and heading fragments, coherent criteria/exclusions, byte-for-byte preservation of the whole pre-D45 roadmap, unchecked D45 status and whitespace. Inspect the entire staged diff including the new plan:

```sh
git diff --check
git diff --cached --check
git diff --cached --stat
git diff --cached -- docs/D45_PLAN.md docs/ROADMAP.md
git status --short
```

No dependency installation, generation, local Flutter/platform build or device work is needed for planning. Open a docs-only PR, check both final-head push and PR CI, inspect comments/review requests/threads and mergeability, resolve actionable plan-only feedback, and report the exact head and check URLs. Leave the PR unmerged for coordinator review. Report the direct-item CLI limitation alongside the coordinator-supplied Item #6 evidence; do not represent indirect evidence as a fresh item read.

For separately dispatched implementation, use README's Flutter 3.47.9 / Dart 3.13.7 setup and ordinary ignored Drift generation if needed. Run:

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test test/collection_delete_failure_widget_test.dart test/collection_deletion_preservation_test.dart test/collection_delete_rollback_test.dart test/recipe_delete_failure_widget_test.dart test/recipe_widget_test.dart test/release_qa_test.dart --reporter expanded
```

Use unchanged full-suite CI for integration coverage; no extra local platform build or device run is required. Handoff includes criterion-to-assertion mapping, final PR head, check URLs, review status, remaining gates and any failed command history.

## Exclusions, preserved gates and stop conditions

Exclude runtime/schema fixes, UI redesign/copy changes, recipe deletion or collection create/rename failures, extra error matrices, disk reopen/rollback experiments already covered by D41, migrations, concurrency, process-kill/power-loss/full-disk simulation, backup/import/export, data additions, dependencies, SDK/CI/platform changes, policy research and monetization. Synthetic in-memory widget evidence cannot establish disk/crash durability, native failure behavior, accessibility/device acceptance, safety, manufacturing, efficacy, validated scent prediction or release approval.

Preserve Flutter/Dart, local-first storage, the pure deterministic scent engine and independent tests; no server, login or AI API. Invent no ingredient data, provenance, citations, licenses or safety limits. Main stays free/ad-free/payment-free for all ages including children; Draft #29 stays untouched, real banners blocked and Pro deferred. Item #6 owner evidence, D12–14/D16 and [release-register](RELEASE_GATE_REGISTER.md) RG-O1–O5, RG-M1–M6 and RG-F1/F2 remain unresolved: rights/brand, policy/consent, market/age/category/privacy decisions, physical-device/backup/native QA, accounts/signing, final artifacts and store acceptance. No production ads/accounts/signing/devices/store-console work, revenue or publication is authorized or claimed.

Stop for coordinator review on competing ownership, an already-defined later stage or covered gap, changed collection-deletion/UI/schema contract, Draft #29 merge or SDK/audience/data-flow changes, edits outside the allowlist, invalidated D44 acceptance evidence or dependence on missing owner evidence. Refresh ownership and relevant evidence before execution; green CI closes no release gate and supplies no policy conclusion.
