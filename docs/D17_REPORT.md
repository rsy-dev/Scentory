# D17 — local decorative recipe bottle colors

Implementation candidate: `7a5a9a9e4d677d788744cf134f730bfaac92e9a8`, based on merged main `136356656ad0a564fab93a42b72defe541569d36`. [PR #10](https://github.com/rsy-dev/Scentory/pull/10). Validated 2026-12-03 with Flutter 3.47.9 / Dart 3.13.7 on macOS; local source checks pass. [Implementation CI](https://github.com/rsy-dev/Scentory/actions/runs/47064052105) passed all steps, including Android debug, in 4m55s. Later documentation-only commits retain the same implementation; their exact-head CI/review status is attached to the PR and must pass before handoff. This evidence applies to D17, not to a signed release or physical device.

## Implemented contract

- Stable tokens `rose`, `amber`, `leaf`, `blue`, `violet`; optional SQL NULL means None. Rendering, swatches and Korean/English names live in presentation. No free-form hex/image, ingredient inference, second recipe name, engine change or scientific meaning.
- Schema v4 adds only nullable `recipes.bottle_color`. Existing v1/v2 migrations still run; migrated/new rows default to NULL. Unsupported explicit writes are rejected. An absent write preserves existing color, including unknown tokens; explicit NULL clears it. Unknown tokens render as a neutral swatch with translated “Unknown color · Preserved,” without rewriting on read.
- Existing recipe save transaction includes color alongside metadata and parts. Cancel does not write; failures roll back metadata and parts. Catalog-incompatible recipes remain readable/deletable with disabled editing. Collection creation/rename has no color control.
- List and detail share the same labeled swatch. Choice chips expose names, selected state and keyboard activation. A bilingual explanation identifies the color as decorative, unrelated to scent or actual liquid color. Existing unlimited local storage and all colors remain free/offline, without consent, account or purchase gates.

## Commands and evidence

All commands below exit 0 unless explicitly identified as an initial failed attempt:

| Command | Result |
| --- | --- |
| `flutter pub get` | Locked dependencies resolved; no lockfile change |
| `dart run build_runner build` | Generated Drift schema locally; ignored generated source not committed |
| `dart format --output=none --set-exit-if-changed lib test` | 23 files, zero changes |
| `flutter analyze` | No issues |
| `flutter test` | 43 tests pass |
| `bash -n tool/verify_release_readiness.sh` | Pass |
| `python3 -m unittest discover -s tool -p 'test_*.py' -v` | 3 runner failure tests pass |
| `flutter build apk --debug --config-only --no-pub` | Pass |
| `JAVA_HOME=/Library/Java/JavaVirtualMachines/jdk-18.0.2.1.jdk/Contents/Home android/gradlew -p android assembleDebug` | BUILD SUCCESSFUL, 123 actionable tasks; debug APK only |
| `git diff --check` and manual diff review | Pass; bounded storage/UI/tests/privacy inventory, no dependency/fixture/engine/generated-file changes |

Initial direct `flutter build apk --debug` failed because Flutter selected host Java 11, incompatible with Gradle 9.3.1. The successful Java 18 invocation above follows the existing D15 runner procedure without changing global Flutter settings. Debug APK SHA-256: `181dbdff04ae44b0e433d056b7355dcd2f96d09fc3ce780cbe174f9b8f6b5d47` (`build/app/outputs/apk/debug/app-debug.apk`, untracked). Existing Gradle deprecation warnings remain. The linked CI independently passed the literal `flutter build apk --debug` on Java 17. Early test-development failures (asynchronous file setup, semantics expectations and scrolling before settling) were corrected; only the final full 43-test run is completion evidence.

Storage tests cover v1/v2/v3 upgrades, IDs/names/timestamps, exact raw double ratios and zeros (v1 originally prohibited zero), provenance/version fields, collections, v3 preferences, disk reopen, default/change/clear, invalid tokens, unknown preservation and incompatible writes. Widget tests exercise save/edit/clear/cancel, injected SQL failure after metadata update with rollback, disk reopen and matching list/detail in both locales. They check keyboard selection and labeled/selected semantics, plus dialog/list/detail and provenance at 320px, 2× text, Korean/English, light/dark. The existing collection flow asserts no color control. These are automated widget checks, not TalkBack/VoiceOver or physical touch evidence.

## Policy, inventory and unchanged release gates

The only added local data is the optional decorative token. The in-app bilingual privacy summary, [privacy draft](PRIVACY.md), and [store inventory](STORE_READINESS.md) include it. `pubspec.lock`, manifests, engine and fictional catalog are unchanged; no SDK, network request, real fragrance data, safety limits, manufacturing or efficacy claims were added.

Rechecked primary sources on 2026-12-03: [Play Families](https://support.google.com/googleplay/android-developer/answer/9893335?hl=en) and [Apple review guidelines §§1.3/5.1](https://developer.apple.com/app-store/review/guidelines/) retain audience/privacy obligations; a decorative color feature does not establish age/category eligibility. [Play Data safety](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en) and [Apple privacy details](https://developer.apple.com/app-store/app-privacy-details/) require actual app/third-party handling to inform declarations. [UMP Flutter](https://developers.google.com/admob/flutter/privacy) still requires current consent information and appropriate request gating for a future ad integration; no UMP/ad SDK exists here to validate. This is a scoped engineering review, not legal approval or completed store declarations.

D16/item #6 remains blocked awaiting user-provided physical Android/iOS devices/build. Changed D17 code needs its own TalkBack/VoiceOver, native offline/backup/deletion/lifecycle and final signed-artifact checks; no D15 evidence is reused as validation of it. Owner/legal identity and policy approval, specific age bands/regions/Kids Category, rights/fixture licenses/branding, store accounts/signing, metadata and submission remain unresolved. Ads/Pro remain separate unapproved scope under [MONETIZATION.md](MONETIZATION.md); test ads are not revenue. Nothing here closes D12–14 distribution blockers. The coordinator will attach this PR/evidence/blocker summary to item #6; the installed worker CLI has no item-comment command.
