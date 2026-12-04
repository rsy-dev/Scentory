# D16 — physical-device acceptance attempt

Status: **BLOCKED; no physical app acceptance case passed or ran to completion.** Device metadata queries and one denied app-launch attempt actually ran on the paired physical iPhone. Core flows, offline behavior, real touch and VoiceOver acceptance did not run. This is not store or release approval.

## Candidate and tester

Tester: dispatched Codex worker, task `task_e08055c3b524`, 2026-12-05 KST (2026-12-04 UTC). Owner-authorized scope: [D16 plan](D16_PLAN.md); manual cases: [D15 matrix](D15_REPORT.md#manual-matrix--every-result-not-run). Fetch confirmed clean initial HEAD and `origin/main` at `a121b5827f91018739e2954d6060937b1ca4df63`, including merged PRs #17, #19 and #20. Orca agent discovery showed no other working Scentory worker. Subsequent changes are this report and the roadmap only.

## Physical-device evidence

At approximately 19:02–19:04 UTC, `xcrun devicectl` 651.32 reported a **physical iPhone 15 Pro (iPhone16,1), iOS 26.6.2 (23G90)**, paired over local network, booted, Developer Mode enabled. `device info apps` filtered to Scentory reported installed **`dev.rsy.scentory.qa20261204`, version 1.0.0, build 1**, developer app and accessible container. Public device identifiers are intentionally omitted.

`device info lockState` reported `passcodeRequired: true`, `unlockedSinceBoot: true`. `device info voiceover` reported **disabled**; this is a settings query, not a VoiceOver test. One `device process launch --device <redacted> dev.rsy.scentory.qa20261204 --timeout 20` attempt failed:

> CoreDeviceError 10002; FBSOpenApplicationServiceErrorDomain 1 / RequestDenied; FBSOpenApplicationErrorDomain 7 / Locked: Unable to launch dev.rsy.scentory.qa20261204 because the device was not, or could not be, unlocked.

Local raw evidence is in ignored `build/d16-device-evidence/launch.json` (outcome `failed`) and `apps.json`; these contain private device metadata and must be redacted before sharing. The surrounding shell continued after the failed launch, so its final exit 0 is **not** a successful launch result. No retry, unlock attempt, passcode request, replacement install, signing/account change or device setting change followed. Coordinator instructed the worker to finish independent work without waiting for unlock.

ADB enumeration found two emulators and **no physical Android device**. Emulators do not satisfy D16 physical acceptance.

## Existing QA artifact provenance

The existing `scentory-device-install` workspace is clean at `94a09b04ab0d601f561767d7566d987a299da31e` (D20, before PRs #17/#19). Its `build/ios/iphoneos/Runner.app` has the same QA bundle ID and 1.0.0 (1), SDK `iphoneos27.2`, Xcode `2720`, minimum iOS 15.0, arm64 and an embedded signature; `codesign --verify --strict` exits 0. No signing was performed. Info.plist modification time is 2026-12-04T10:17:56Z.

- Local signed bundle regular-file inventory SHA-256, sorted relative paths using the D15 inventory contract: `083dd2860339e0e93c4a0af9b19907596625598241ea8328e536f037679097f2`.
- Local `Frameworks/App.framework/App` SHA-256: `f121aef89baf90edbe937fcf476262784794e89d75cb0f833c8fc4c6c40564ec`.

These identify the **local artifact only**. Matching bundle/version does not prove installed bytes or source revision. No matching installation receipt or installed binary hash was established; source/build command and owner-authorized signing provenance cannot be reconstructed from signature presence. The local workspace revision does not prove which source produced the artifact either. Therefore the installed app is **not verified as the merged candidate** and cannot support post-PR #19 acceptance. The UI-polish workspace has no physical `iphoneos/Runner.app`; its prior agent report explicitly recorded simulator captures and physical QA pending a locked device. The available `/tmp/scentory-install-v.log` ends with no matching supported device and exit 1, not a successful installation receipt.

## Fresh independent local checks

Invocation on the clean merged candidate:

```sh
JAVA_HOME=/Library/Java/JavaVirtualMachines/jdk-18.0.2.1.jdk/Contents/Home tool/verify_release_readiness.sh
```

**PASS, exit 0**, evidence `build/release-readiness/20261204T190244Z-56874/`: locked dependency resolution, Drift generation, formatting, static analysis, **82 Flutter tests**, Android configuration/debug build/release merged manifest inspection, unsigned iOS simulator build and inspection. Exact commands/logs and statuses are in that directory. Flutter 3.47.9, Dart 3.13.7, Java 18.0.2.1, Xcode 27.2 (27B52), simulator SDK 27.2. Separately, runner failure tests passed **3/3**; shell syntax and documentation whitespace checks passed.

| Local artifact | SHA-256 |
| --- | --- |
| Android debug APK | `f51590af75b6eb69fd7a115c5f4873dac6f52894f990a0f3e1d04dff801ad825` |
| Android release merged manifest | `916439076ed61c3d3130e2373a4374d65fe1257afe7822ab00f54afb6a34b3d2` |
| Unsigned iOS simulator bundle inventory | `d9be90ae945fdeb61f6af04ec40f7717b735ed75c2d3251d3a18e3f1a6fdde9d` |

These builds use `com.example.scentory`, not the installed temporary QA identity. Simulator/debug and automated tests are local engineering evidence only; no physical installation, native network behavior or signed-release acceptance is inferred.

## Physical acceptance matrix

Every row inherits tester/date/candidate above. Locale, app appearance, orientation, largest text and offline radio configuration are **not observed**; no app screenshot was obtained. BLOCKED means the case did not run, not that a product defect was demonstrated.

| Case | Android | iOS | Blocker / required input |
| --- | --- | --- | --- |
| Launch; airplane mode + Wi-Fi off; catalog/search/source detail; Sun/Petal blend/save | BLOCKED | BLOCKED | Physical Android setup; unlocked iPhone and candidate/install evidence |
| Persistence, collection/color, original ratios/provenance/versions, edit/delete/relaunch | BLOCKED | BLOCKED | Same; designated disposable recipe setup |
| Missing-intensity Wood, zero/invalid inputs, bilingual fictional/heuristic guidance | BLOCKED | BLOCKED | Same |
| D18 intersections/reset; D19 cancel/back/confirm; D20 percentages/rounding; D21 replacement/identical/empty entry | BLOCKED | BLOCKED | Same; installed candidate must include PRs #17/#19 |
| Korean/English, light/dark, portrait/landscape, largest text, touch/keyboard, TalkBack/VoiceOver | BLOCKED | BLOCKED | Same; physical interaction and applicable keyboard/tester setup |
| Native network attribution and offline repeat | BLOCKED | BLOCKED | Designated isolated network/capture setup and accessible candidate |
| Controlled interruption/storage failure/recovery | BLOCKED | BLOCKED | Disposable device/profile and explicit tester agreement on destructive scenarios |
| Backup, deletion, approved restore/uninstall lifecycle | BLOCKED | BLOCKED | Same, with approved backup/restore method |
| OS text selection/Look Up/Translate/share services in both locales | BLOCKED | BLOCKED | Accessible verified candidate and physical interaction |
| Owner audience/consent review and final signed store-binary handoff | NOT RUN | NOT RUN | Existing owner/legal/rights/signing/store gates remain outside this execution |

Next input: an unlocked available iPhone during testing; a physical Android device; a traceable, authorized installable QA candidate including merged changes and its source/build/signing/install evidence; designated disposable setup and tester agreement for destructive cases. No credentials are requested. No code defect was established, so no code fix or fix PR was opened.

## Orca item #6 and handback

Direct item update was blocked: this CLI exposes no item-edit command, document-control discovery returned no connected sessions, and the Orca UI inspection returned `screen_locked` because the Mac is locked/asleep. Item #6 was **not updated by this worker**. The coordinator subsequently confirmed that the full evidence was appended to existing **item #6**, which remains **Needs you** for local iPhone unlock. No duplicate item was created.

Free local storage, no ads/payments/backend/login/AI API, all ages including children, fictional fixtures and pure deterministic engine remain unchanged. Rights, policy, brand, accounts/signing and store submission gates remain open; D12–14 and D16 are not complete.
