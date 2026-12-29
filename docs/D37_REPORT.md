# D37 — stored recipe range preservation evidence

Status: **complete**, following successful final-head CI, merge and coordinator evidence review on 2026-12-30 KST. This is test-only evidence for the existing contract in [the merged plan](D37_PLAN.md), not a runtime behavior change.

## Baseline and preflight — 2026-12-29 KST

- Clean starting HEAD and refreshed `origin/main`: `73ae428beea117444e1335e761b5e0597426d5b6` (merged planning PR #68). The difference from the plan's inspected `8311a12fec1893bb9bf3d216d414956e18e89e15` is only the D37 plan and roadmap; no runtime/data-flow change.
- `git fetch origin main`; `git log -1 --format='%H %s' origin/main`; `git diff 8311a12fec1893bb9bf3d216d414956e18e89e15..origin/main --stat` confirmed that baseline.
- `orca bot item show 6 --json`: **Needs you**, original question **e269**, no active linked dispatch or supplied owner answer. No item mutation or inferred owner input.
- `orca agent list --json`: this D37 worker was the only working Scentory agent. Two historical waiting entries had no session ID; they were not treated as terminated or resumed.
- GitHub connector open-pulls fetch returned only Draft [#29](https://github.com/rsy-dev/Scentory/pull/29), still unmerged at `60a3b8a194782e967b450c714fb4e38069a81eeb`. No overlapping D37/test PR was present. Two attempted connector search calls rejected argument binding; the successful open-pulls fetch supplied the actual evidence.
- Test implementation commit: `b2679368b44c7973563ecc70b228b67ab6d218da`. Subsequent commits only record this report and D37's roadmap status. Final PR head/check evidence belongs to the PR verification record to avoid a self-referential commit hash.

## Acceptance mapping

Only [stored_recipe_range_test.dart](../test/stored_recipe_range_test.dart) is new test code. It contains **two test declarations producing three executed cases**: one storage case and one widget declaration parameterized over Korean/English. This is not three separate test methods.

| Plan criterion | Actual test/case and evidence |
| --- | --- |
| 1: isolated persisted fixture and boundary control | Shared `_seed` inserts synthetic `selected` and `control` rows through Drift into the normal schema. Both use the current fictional catalog version and its three known IDs. Selected parts are exactly `100.25`, `0.12345678912345`, `0`; control substitutes exactly `100`. `_expectFixture` checks ID/name, timestamp instant, collection, color, engine/catalog versions, every raw part and distinct synthetic stored-reference strings, finite/nonnegative values and known IDs; only selected is noneditable. |
| 2: reopen and rejected replacement without persisted writes | `above-range snapshot survives reopen and rejected replacement; boundary updates` uses temporary file-backed SQLite, asserts fixtures and the complete sorted table snapshot, closes/reopens and repeats those assertions. Valid changed replacement arguments produce `StateError` for selected; every recipe/part/collection/preference row, including control, is unchanged. The identical replacement arguments update control successfully, including its parts/name/color/collection, while selected and all unrelated rows remain unchanged. The misleading existing error text is not asserted. |
| 3: bilingual read-only detail and dismissal | `read-only detail, cancel/back, selected deletion and boundary edit: ko` and `: en` open the real detail route with a distinct nonempty draft. Each raw value, saved reference, read-only guidance and heuristic/not-validated-scent-or-safety guidance is revealed and hit-testable. The disabled edit action produces no dialog or editor. Cancel and system-back dismissals are exercised separately; exact draft values/object identity, complete database snapshot and detail route configuration remain unchanged after each. |
| 4: selected-only delete and working edit control | Both locale cases confirm deletion, assert the recipe list route/screen, and compare all remaining rows against the original snapshot with only selected's recipe and parts removed. The unrelated control, collection, preferences and draft remain exact. Control's edit button is enabled; confirmation opens the real editor with exact boundary ratios and the correct recipe ID, without changing stored rows. |
| 5: evidence and review | Commands/results below, whole-diff allowlist review and limitations are recorded here. Final-head CI and coordinator acceptance are recorded below. Self-review is not independent approval. |

The storage case alone establishes disk close/reopen evidence. Widget cases use isolated in-memory SQLite and establish widget/navigation state, not process restart or native-device persistence. Storage closes in `finally` and deletes the temporary directory; widget teardown disposes the mounted app and provider container before closing the database. The existing `reveal` helper is imported unchanged.

## Exact local commands and results

Environment: Flutter **3.47.9**, Dart **3.13.7**, as reported by `flutter --version`; no SDK upgrade.

| Command | Result |
| --- | --- |
| `flutter pub get` | Exit 0; existing lockfile unchanged. Reported newer incompatible package versions; none upgraded. |
| `dart run build_runner build` | Exit 0; normal ignored Drift generation needed in this fresh worktree, 60 outputs reported. No generated file committed. |
| `dart format test/stored_recipe_range_test.dart` | Exit 0; formatted only the new test. |
| `dart format --output=none --set-exit-if-changed test/stored_recipe_range_test.dart` | Final exit 0; one file, zero changes. |
| `flutter analyze` | Final exit 0; no issues found. |
| `flutter test test/stored_recipe_range_test.dart` | Exit 0; all 3 new cases passed. |
| `flutter test test/stored_recipe_range_test.dart test/recipe_storage_test.dart test/recipe_widget_test.dart test/bottle_color_widget_test.dart test/replace_blend_widget_test.dart` | Final exit 0; all 35 cases passed (3 new, 32 existing). |
| `git diff --check` and `git diff --cached --check` | Exit 0 at review/commit. |

Development corrections, not hidden runtime failures: the initial analysis rejected a duplicate key in a constant fixture map; it was replaced with an explicit map. The first focused run passed all 32 existing cases but failed the three new cases because the test compared UTC/local DateTime representations and inspected the base configuration URI for an imperatively pushed route. Timestamp comparison now uses the exact UTC instant, and pushed-page URI checks use `GoRouterState.of` on the displayed page. The unchanged runtime contract then passed all three cases. No assertion in an existing test was changed or removed; no failing runtime contract was worked around.

No standalone pre-change full-suite run was performed locally. The baseline's 32 relevant existing cases were executed unchanged in the focused run. Full integration, tooling tests and Android debug build are delegated to the existing unchanged push/PR CI workflow; no additional local platform build or D15 run was performed.

## Self-review and limits

Reviewed the new test and complete diff against the three-file allowlist: new test, this report, and only D37's roadmap entry. Existing tests/assertions/helpers, application/runtime, engine, catalog/data, dependencies, generated files, tools and CI remain unchanged. Snapshot queries have explicit ordering and cover every column in all four current tables. Both replacement calls use identical valid input apart from target ID, so blanket rejection cannot satisfy the storage control; both locale cases also prove a working editor entry. No mock `canEdit`, disabled database constraint, schema migration, source fix or second stage is introduced.

Synthetic stored-reference strings are labeled fictional test markers, not real citations or reconstructed user history. The inputs test the editor bound, never an ingredient safety limit. This does not test every historical database shape, negative/nonfinite corruption, migrations, recovery, import/export, native/device behavior, backups, accessibility acceptance, signed artifacts or stores. Database equality demonstrates no persisted row change; it is not an audit of every SQLite internal operation.

Main remains **free/ad-free/payment-free for all ages including children**, with unlimited local storage and no server/login/AI API. Draft #29 stays untouched, all real banners blocked, and Pro deferred. Item #6 and D12–14/D16, rights/brand, policy/consent, owner assignment, markets/age/Kids, privacy URLs/ATT, devices/backup/native accessibility, signing/accounts and store gates remain unresolved as recorded in the [release gate register](RELEASE_GATE_REGISTER.md). This evidence makes no validated scent, safety/manufacturing efficacy, compliance, release or revenue claim and cannot resolve owner inputs.

## Coordinator acceptance evidence review — 2026-12-30 KST

The coordinator accepted D37 after reviewing the complete three-file scope of [PR #69](https://github.com/rsy-dev/Scentory/pull/69), confirming no runtime changes and verifying final implementation head `f79071e9f22f6c39f3b1eabb247a1470292e9ce2`. Both Flutter verify runs succeeded: [push 52509428852](https://github.com/rsy-dev/Scentory/actions/runs/52509428852) and [pull request 52509435123](https://github.com/rsy-dev/Scentory/actions/runs/52509435123). The coordinator reported CLEAN merge state and squash merge `596cb2413178a412ce09cca6f23e2cc2029aac07`; GitHub confirms merge at 2026-12-29 16:02:19 UTC (2026-12-30 KST). No submitted GitHub reviews or inline comments were present at verification. This is coordinator evidence review, not an independent GitHub review or third-party approval.

This acceptance records only the bounded D37 regression stage; it does not resolve item #6, authorize Draft #29 or real banners, advance Pro, or grant release/device/store acceptance. The follow-up changes only this report and D37's roadmap entry, with documentation/link/whitespace checks locally and the unchanged CI workflow on its own final head.
