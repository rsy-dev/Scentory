# D44: Recipe deletion failure and retry in the bilingual UI

Status: **plan only; implementation and new test evidence NOT RUN**. One parameterized widget scenario, executed once in Korean and once in English, will verify the existing recipe-detail deletion failure and retry flow. No runtime or product behavior change is proposed.

## Evidence and prerequisites

Inspected on 2027-01-01 KST at clean HEAD and fetched `origin/main` `dd9585437b54d373db3adce7e07e343c3e68c314`, the merge of [D43 PR #83](https://github.com/rsy-dev/Scentory/pull/83), whose final head was `21a481f31bdfcc67de3e8cf129d49863d1525815`. The [D43 report](D43_REPORT.md) records coordinator acceptance; its historical merge-pending wording remains in that report, which is outside this two-file scope. Coordinator review of PR #84 explicitly authorizes correcting D43’s roadmap status to accepted and merged, with the final head, merge commit and successful CI links; all other pre-D44 roadmap text remains unchanged. The roadmap ends at D43, with no D44 plan or acceptance criteria on main.

[Product scope](PRODUCT.md) includes local recipe deletion. [RecipeScreen](../lib/presentation/recipes_screen.dart) asks for confirmation, calls the real `AppDatabase.deleteRecipe`, navigates to the library only on success, and catches failures with a localized storage-error snackbar. [Database code](../lib/data/database.dart) cascades recipe deletion to its parts. [D40](D40_PLAN.md) and its [regression test](../test/recipe_delete_rollback_test.dart) already cover failed cascade rollback and disk reopen before retry at the repository layer; D44 must not duplicate that storage experiment. [Recipe widget coverage](../test/recipe_widget_test.dart) and [range coverage](../test/stored_recipe_range_test.dart) cover successful/cancelled deletion. [Bottle-color coverage](../test/bottle_color_widget_test.dart) covers save failure and retry, while [release QA](../test/release_qa_test.dart) covers list-loading errors. Targeted searches found no widget case for a confirmed recipe deletion that fails, stays on detail, shows the localized error and then succeeds through a fresh confirmation.

Ownership preflight refreshed Orca worktrees, agents and worker accounting. No D44+ documents existed across 136 Scentory worktrees; this dispatch was the only visible working Scentory agent. Older retained assignments with unverifiable liveness are not presumed terminated. Only unrelated Draft [#29](https://github.com/rsy-dev/Scentory/pull/29) was open, unchanged at `60a3b8a194782e967b450c714fb4e38069a81eeb`. Refresh main, open PRs and coordinator ownership before implementation and stop on overlap or an already-covered gap. Implementation requires this plan's review/merge and a separate dispatch.

The supplied continuation instruction keeps Item #6 **In progress** for bounded work only. Missing owner evidence is not supplied by this status; do not change the item or duplicate owner questions.

## Allowed files

This planning PR may change only `docs/D44_PLAN.md` and `docs/ROADMAP.md`: add the D44 plan, append one unchecked D44 entry, and narrowly reconcile the checked D43 entry’s stale merge status with merged PR #83 and its final-head CI evidence. Preserve D43’s implementation/acceptance evidence and release-gate paragraph, every earlier roadmap entry, and all reports verbatim. No test or execution report is created now.

After plan acceptance and a separate implementation dispatch, allow only new `test/recipe_delete_failure_widget_test.dart`, new `docs/D44_REPORT.md`, and D44's roadmap entry. Keep helpers local to the new test. Preserve runtime/schema, existing tests/assertions/helpers, fixtures, dependencies, generated tracked files and CI.

## Exact acceptance criteria for implementation

1. **One scenario in both locales.** Execute two isolated widget cases from one parameterized scenario, Korean and English. Use the real app/router, provider overrides for an isolated in-memory SQLite database and the existing fictional catalog. Seed a target recipe with fractional and zero parts plus provenance, an unrelated recipe, a collection and the selected language preference. Capture deterministic full-row baselines of the four application tables. Seed a distinct nonempty session blend and capture it before deletion. Navigate through the library to the target detail and establish its visible identity and raw parts.
2. **Fail the confirmed deletion through the real UI.** Install a test-only target-restricted SQLite `BEFORE DELETE ON recipes` trigger with a distinctive `RAISE(ABORT, ...)` message. Invoke deletion and its affirmative confirmation using the actual controls, without calling `deleteRecipe` directly, mocking the database method, altering production code or adding an outer transaction. The trigger is a deterministic UI failure stimulus, not a second cascade-rollback experiment. Require the confirmation dialog to close, the existing localized storage-error snackbar to appear, the target detail to remain visible and the delete action to remain usable; the library success destination must not replace detail. Require no uncaught Flutter exception and exact baseline database/session-blend preservation. The UI intentionally handles the database exception; do not require its internal marker to be displayed or exposed by runtime code.
3. **Retry still requires confirmation.** Drop only the test trigger. From that same detail screen, reopen deletion confirmation and cancel once; require unchanged detail, database and session blend. Reopen it again and affirm deletion. Require navigation to the library with the target absent and the unrelated recipe still visible. Compare all four tables against an explicit baseline-derived expected state: only the target recipe and its parts are removed; unrelated recipes/parts, collections and preferences remain exact. The session blend remains unchanged. Avoid accepting an observed post-delete snapshot as the expected oracle.
4. **Isolation and evidence.** Dispose the widget/provider tree before closing each database, including cleanup after failures. Keep locale cases independent; avoid arbitrary sleeps and don't mistake an earlier snackbar for a new failure. Record one scenario declaration and two executed cases accurately, mapping actual assertions to criteria 1–3 in the report. Record baseline/implementation SHAs, exact validation commands/results and limitations. If the existing behavior or reliable fixture cannot meet these criteria, retain failure evidence and stop for coordinator re-scope; do not weaken assertions or fix runtime behavior under this plan.
5. **Completion gate.** Keep D44 unchecked until implementation verification, full-diff review, final-head CI and coordinator acceptance-evidence review complete. Plan merge alone does not complete the stage or authorize implementation without its separate dispatch.

## Validation and handoff

For this documentation-only PR, verify the exact two-file allowlist, all relative links, coherent criteria and exclusions, byte-for-byte preservation of the roadmap before D43 and D43’s release-gate paragraph, and whitespace. Verify that the only pre-D44 change is the authorized D43 merge-status reconciliation, backed by PR #83’s merge metadata and successful final-head CI; D44 remains unchecked and its implementation criteria unchanged. Inspect the complete staged diff including the new plan:

```sh
git diff --check
git diff --cached --check
git diff --cached --stat
git diff --cached -- docs/D44_PLAN.md docs/ROADMAP.md
git status --short
```

No local Flutter/platform build is needed for planning. Open a docs-only PR, check its final-head push and PR CI, inspect comments/review requests and mergeability, report exact head and check URLs, and leave it unmerged for coordinator review.

For separately dispatched implementation, use README's Flutter 3.47.9 / Dart 3.13.7 setup and ordinary ignored Drift generation if needed. Run formatting, `flutter analyze`, and focused tests comprising the new widget file plus `recipe_widget_test.dart`, `recipe_delete_rollback_test.dart`, `stored_recipe_range_test.dart`, `bottle_color_widget_test.dart` and `release_qa_test.dart`. Rely on unchanged full-suite CI for integration coverage; no extra local platform build or device run is required.

## Exclusions, release gates and stop conditions

Exclude runtime/schema changes, UI redesign/copy changes, collection-deletion or save-failure scenarios, additional error matrices, disk reopen/rollback experiments already covered by D40, migrations, concurrency, process-kill/power-loss/full-disk simulation, backup/import/export, data additions, dependencies, SDK/CI/platform changes, policy research, monetization and physical-device work. Synthetic in-memory widget evidence cannot establish disk/crash durability, native failure behavior, accessibility acceptance, safety, manufacturing, efficacy, validated scent prediction or release approval.

Preserve Flutter/Dart, local-first storage, the pure deterministic scent engine and independent tests; no server, login or AI API. Invent no ingredient data, provenance, citations or safety limits. Main remains free/ad-free/payment-free for all ages including children; Draft #29 remains untouched, real banners blocked and Pro deferred. Item #6 owner evidence, D12–14/D16 and [release-register](RELEASE_GATE_REGISTER.md) RG-O1–O5, RG-M1–M6 and RG-F1/F2 remain unresolved: rights/brand, policy/consent, market/age/category/privacy decisions, device/backup/native QA, accounts/signing, final artifacts and store acceptance.

Stop for coordinator review on competing ownership, an already-defined later stage or covered gap, changed deletion/UI/schema contract, Draft #29 merge or SDK/audience/data-flow changes, edits outside the allowlist, or a dependency on missing owner evidence. Green CI closes no release gate and supplies no policy conclusion.
