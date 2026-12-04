# D19 — confirmation before clearing the current blend

Status: **implementation and automated validation complete; device and distribution gates remain blocked**. Implementation candidate: `1d36587`, based on then-current main `af3faca38de994eaeb684e66e0825b50bf16c49f` (merged plan PR #12). Later commits update documentation only; exact-head hosted CI evidence is attached to the implementation PR. Inspected on 2026-12-04: no open PRs or other working Scentory agents; historical worktrees were left untouched.

## Behavior and scope

The existing Clear blend action now opens a Korean/English confirmation explaining that only the current blend is cleared and saved recipes remain unchanged. Cancel receives initial keyboard focus; only affirmative Clear empties the session draft. Barrier dismissal and system back cancel. Empty drafts have no clear action; all-zero nonempty drafts still require confirmation. Clearing is disabled throughout the existing save flow, including its metadata dialog.

Cancellation preserves exact raw parts, ingredient IDs, zeros and fractional values, along with invalid field text and its last valid value. Regression testing exposed that scrolling to Clear and moving focus into the dialog could dispose an offscreen input. Keeping the existing PartsInput state alive within the list fixes that loss without persisting the draft or changing the engine. Confirming clears only the provider state, leaves the user in the lab with its existing empty/unavailable view, and performs no database write. Saved recipe rows, parts, source references, versions, timestamps, collection membership and decorative colors remain unchanged.

Changed application file: `lib/presentation/blend_screen.dart`. Eight focused cases in `test/clear_blend_widget_test.dart` exercise cancel/barrier/back, continued editing, empty/all-zero drafts, complete saved-row snapshots during editing, save-in-progress disabling, and Korean/English light/dark dialog semantics and keyboard activation at 320px and 2× text. The latter cases block Dart HTTP creation, check both actions are hit-testable, and retain access to provenance after cancel. These are widget tests, not native network or physical accessibility evidence.

## Validation

Validated locally on 2026-12-04 with the repository's Flutter 3.47.9 / Dart 3.13.7 toolchain.

| Command | Result |
| --- | --- |
| `flutter pub get --enforce-lockfile` | Pass; no dependency or lockfile changes |
| `dart run build_runner build` | Pass; ignored generated Drift source stays uncommitted |
| `dart format --output=none --set-exit-if-changed lib test` | Pass; 25 files, zero changes |
| `flutter analyze --no-pub` | Pass; no issues |
| `flutter test --no-pub --reporter expanded` | Pass; all 56 tests, including the existing engine/storage/blend/recipe/offline/accessibility regressions |
| `flutter test --no-pub test/clear_blend_widget_test.dart --reporter expanded` | Final pass; all 8 D19 cases after adding explicit action hit-testing and provenance assertions |
| `git diff --check`, local Markdown link check and self-review | Pass; scope limited to blend presentation, focused tests and D19 docs/status |

An initial test command ran before local Drift generation finished and failed to compile; it is excluded from validation evidence. Early regression failures identified the offscreen text loss above plus test-harness visibility/semantics cleanup issues; these were fixed before the passing runs. No local platform build or D15 matrix rerun was needed for this presentation change. The unchanged hosted Flutter workflow runs source checks, runner tests, Flutter tests and Android debug build on the PR; exact-head success is required before handoff and does not establish device or release acceptance.

## Remaining gates and next step

[D19_PLAN.md](D19_PLAN.md) is implemented within its bounded scope. No dataset, schema, dependency, pure Dart engine, single-ingredient removal, unrelated navigation, monetization or platform configuration changed. No real fragrance data, safety/manufacturing claims, policy declarations, signing or store submission were introduced.

D16 remains blocked pending owner-provided physical hardware and an installable iOS build. Physical TalkBack/VoiceOver, native traffic, lifecycle, backup/deletion and final signed-artifact checks remain NOT RUN for this candidate. All existing [STORE_READINESS.md](STORE_READINESS.md) owner/legal/rights/audience/account/metadata gates and [MONETIZATION.md](MONETIZATION.md) boundaries remain unchanged; free unlimited local storage, no ads/payments, all ages including children remain in force.

Next: review the implementation PR after green exact-head checks; do not treat automated completion as device acceptance or release approval. Send this evidence and the PR to the coordinator for item #6, retaining its blockers. The worker has no item-edit capability, so a direct item update is not claimed. No further roadmap stage is defined here.
