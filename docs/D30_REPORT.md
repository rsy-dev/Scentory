# D30 — dependency and generation failure regression evidence

Status: **bounded implementation complete; SDK-free regression checks passed**. Scope follows the merged [D30 plan](D30_PLAN.md); this is not device or release approval.

## Checkpoint and scope

On 2026-12-27 KST, the clean implementation worktree HEAD and freshly fetched `origin/main` both equaled `b9b3efae6ecdbe916ae4e45f03277248f0db2991`, merged [PR #52](https://github.com/rsy-dev/Scentory/pull/52). Since the plan's D29 baseline, only D30 plan/roadmap documentation changed; the runner, SDK and data flow were unchanged. The only open PR was separate Draft [#29](https://github.com/rsy-dev/Scentory/pull/29), still unmerged. Orca listed this dispatch as the only active Scentory worker and this worktree as the only D30 worktree. No conflicting implementation owner was found; historical/unverifiable workers were not steered or assumed terminated.

The implementation revision is `406e10446478a57ccb04646aa113b0f08a05bda5`; the following documentation commit records its results. Changes are limited to [the test harness](../tool/test_verify_release_readiness.py), this report and the D30 [roadmap status](ROADMAP.md). The runner's existing `ready` gate and first-nonzero contract remain unchanged. Historical D15/D16/D28/D29 evidence is preserved.

## Coverage and result integrity

Two new test methods each exercise two isolated fixture runs: **2 added methods, 4 added fixture runs**, not four added unittest tests. Dependency installation fails only at `flutter pub get --enforce-lockfile` with code 47; generation fails only at `dart run build_runner build` with code 53 after dependency success. Each repeats with an earlier `flutter --version` failure 61. Exact command, diagnostic log and single FAIL rows prove the intended invocation was reached. Overall exits are respectively 47, 61, 53 and 61 despite later BLOCKED rows.

Both paths assert absent format/analyze/test, Android configuration/Gradle version/build, iOS build and both inspector result rows, commands and logs. Dependency failure additionally suppresses generation. Invocation markers in ignored build output independently confirm suppression, including no inline Python inspector calls. Valid pre-existing fictional Android/iOS artifacts remain byte-for-byte unchanged throughout, so their presence cannot be mistaken for inspection success.

Source checks and both artifact groups each have exactly one BLOCKED row with code 127 and no PASS. Independently allowed Dart/host/Java/Xcode/simulator-SDK probes still execute and PASS; both host invocations are marked. Every new run asserts exactly one source-stability PASS with code 0. The existing successful artifact control now also explicitly asserts dependencies, generation, format, analyze and tests PASS alongside both inspections. These are stub results, not SDK or platform acceptance.

Fixtures reuse temporary repositories with automatic cleanup, Python standard library only and Bash 3.2-compatible wrappers. No real runner defect was exposed and no runner correction was needed.

## Validation and review

- `bash -n tool/verify_release_readiness.sh` — PASS.
- `python3 -m unittest tool.test_verify_release_readiness.SetupFailures -v` — 2 methods PASS, 4 fixture runs.
- `python3 -m unittest discover -s tool -p 'test_*.py' -v` — 47 methods PASS, preserving all 45 existing tests; the 4 D30 fixture runs are included, not additional methods.
- Local Markdown file/anchor targets in D30 plan/report and roadmap — PASS.
- `git diff --check` and exact three-file scope review — PASS.
- Host Python 3.9.6, `/bin/bash` 3.2.57; no formatting dependency introduced. Self-review checked whitespace/style, invocation-specific failures, marker isolation, retained successful control, independent probes and first-error propagation.

Hosted CI and review feedback are revision-specific and will be reported against the final pushed head in the PR handback. No CI matrix, dependency, generated file, application, policy, account, signing or device change is included. Full Flutter/platform builds were not run locally and are not required for this stage.

## Remaining gates

Artifact freshness after successful no-op builds remains unverified. D12–14/D16 and [release register](RELEASE_GATE_REGISTER.md) RG-O1–O5 / RG-M1–M6 remain unresolved or blocked on existing owner, policy/contact, market/age/category, rights/brand, accounts/signing, candidate/device/tester and final-binary evidence. No owner assignment, policy conclusion or device result is invented; the existing coordinator item #6 route remains.

RG-F1 remains with untouched Draft #29, including real UMP purpose/refusal/withdrawal mapping, native/device QA and Android ads-off release-build guard; its real adapter blocks banners. RG-F2/Pro remains deferred. Main remains local-first Flutter/Dart, free/ad-free/payment-free and all ages including children, with deterministic pure Dart engine, 54-note catalog and separate fictional scent fixtures unchanged. No new fragrance data, licenses, safety limits, citations or validated scent/safety claims are supplied. No merge, store publication or release operation is authorized by these tests.
