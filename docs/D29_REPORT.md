# D29 — artifact-inspection regression evidence

Status: **bounded implementation complete; SDK-free regression tests passed**. This report covers only the bounded [D29 plan](D29_PLAN.md). It supplies no device, policy, regulatory or release approval.

## Checkpoint and unchanged boundaries

Implementation began 2026-12-26 KST after the coordinator reported plan [PR #50](https://github.com/rsy-dev/Scentory/pull/50) merged and authorized its execution in the same workspace/dispatch. Freshly fetched `origin/main` was `12b6701090cb908c19eadb4545d1c8fae17cba91`; the working tree was clean and its runner/harness contract was unchanged from the planning baseline. The worker registry showed this dispatch as the only in-progress Scentory worker.

[PR #29](https://github.com/rsy-dev/Scentory/pull/29) remained OPEN / Draft / unmerged at `60a3b8a194782e967b450c714fb4e38069a81eeb`. Its branch and metadata were not changed. All work used the existing workspace, without helper workers. Only [the Python harness](../tool/test_verify_release_readiness.py), this report and the D29 [roadmap entry](ROADMAP.md) change. No runner, CI, app, engine, catalog/fixture, dependency, generated-source, device, account or console changes are included.

## Cases and evidence limits

The existing source-stability fixture setup is shared through a small non-test base class; its 27 test methods and the original three failure tests remain. D29 adds **15 test methods exercising 26 fixture runs**, including parameterized subcases. These counts are not 26 additional unittest tests. Every platform command is a stub; only Git, shell, filesystem operations and the actual runner's Python inspectors execute. All artifacts are fictional temporary XML/plist/bytes, never acquired materials or SDK outputs.

| Existing behavior | New regression evidence |
| --- | --- |
| Valid inspections | Both inspection rows PASS; exact synthetic APK/manifest hashes and numeric SDK fields match; the two-file iOS inventory hash, required fields and parsed empty privacy declaration match independently computed fixture expectations. Existing non-release/native-behavior caveats remain in logs. |
| Android missing/malformed inputs | APK and manifest individually missing, malformed XML and missing `uses-sdk` each FAIL the intended inspector. |
| Android fields/permissions | Missing and nonnumeric min/target SDK fields, and each of INTERNET/AD_ID/BILLING, individually FAIL with the existing diagnostic. Fixture SDK numbers are not policy thresholds. |
| iOS missing/malformed inputs | Missing/malformed Info.plist, each of its four required keys missing, absent privacy manifests and malformed privacy plist individually FAIL the intended inspector. |
| Unreadable artifacts | A fixture-local Python shim raises PermissionError only for the selected artifact read in an actual inspector, once per platform. Other Python invocations are delegated unchanged; no chmod/root assumption or production hook is added. |
| Failed builds with existing outputs | Android exit 41 and iOS exit 43 retain those overall codes; artifact rows are BLOCKED, and no inspection row, command file or log is created despite valid old fixture outputs. The unchanged runner uses Android BLOCKED 41 and iOS BLOCKED 127; this stage records that existing distinction. |
| Earlier failure preserved | Format exit 23 precedes each platform's missing-file inspection failure; both failures are recorded, overall stays 23, and independent analyze/tests/other-platform inspection still PASS as stub/fixture checks. |
| Source identity | Every new fixture run asserts exactly one source-stability PASS, distinguishing artifact failure from source changes. Subcase evidence destinations are separate and outside the temporary source inventory. |

Negative inspection tests assert the specific diagnostic, exactly one FAIL row, command-file existence and successful independent platform inspection, so an unrelated prerequisite failure cannot satisfy the case. Temporary repositories and evidence are cleaned up through unittest cleanup. No runner defect was found in the specified cases; no correction or expanded scope was needed.

## Validation

- `bash -n tool/verify_release_readiness.sh` — PASS.
- `python3 -m unittest discover -s tool -p 'test_*.py' -v` — 45 tests PASS in 100.873 seconds, including all original 30 and the 15 added methods (26 new fixture runs).
- `python3 -m unittest tool.test_verify_release_readiness.ArtifactInspection.test_unreadable_artifacts -v` — PASS after removing an unused import from the fixture shim; two platform subcases. The only later test-file edit was a blank line between classes.
- Local Markdown file-target checks for D29 plan/report and roadmap — PASS; `git diff --check` — PASS.
- Host: Python 3.9.6 and `/bin/bash` 3.2.57 on macOS. The existing Ubuntu CI workflow will exercise the same harness against the exact pushed revision.

Self-review checked all specified cases against the existing inspectors, diagnostic/row assertions, original test preservation, fixture cleanup, no actual SDK calls, source stability and the three-file scope. Hosted push/PR checks and review feedback belong to their exact revisions and are reported in the PR handback separately. Full local Flutter/platform builds and physical tests are not D29 deliverables.

## Remaining dependencies and release gates

D29 covers existing inspection failure behavior only. It cannot establish artifact freshness after a successful no-op build, reproducible binaries, native privacy behavior, valid privacy reason codes, signatures, physical accessibility or regulatory/store acceptance. The valid privacy fixture `{}` tests parsing only; it is not an approved declaration. D28's start/end source-comparison limitations remain unchanged.

D12–14/D16 and [RG-O1–O5 / RG-M1–M6](RELEASE_GATE_REGISTER.md) remain unresolved: owner policy/contact, market/age/category decisions, identity/accounts/signing, rights/brand, traceable physical Android/iOS candidates/testers and manual/final signed-binary evidence are still required. No new owner/device evidence was received and no assignee or approval is invented. Existing item #6 remains the coordinator route.

RG-F1 stays with separate Draft #29: real UMP purpose/refusal/withdrawal mapping, native QA and Android ads-off release-build guard are unresolved; the real adapter blocks banners. RG-F2/Pro remains deferred. Main remains local-first, free/ad-free/payment-free and all ages including children; the 54-note runtime catalog and separate fictional scent fixtures are preserved. No new data, safety limits, citations, licenses, consent implementation or validated scent/safety claims were introduced. No merge, publication, production traffic or release operation was performed by this implementation.
