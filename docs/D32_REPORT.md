# D32 — Android artifact regeneration evidence

Status: **bounded implementation complete; SDK-free regression checks passed**. This is the bounded runner stage in the merged [D32 plan](D32_PLAN.md), not build provenance, device acceptance or release approval.

## Checkpoint and ownership

On 2026-12-27 KST, freshly fetched `origin/main` and the inherited `toadfish` checkpoint both equaled `6dd2d9ebe4b6b3e0a342f60013f9d7298a0a2f1d`, merged [planning PR #56](https://github.com/rsy-dev/Scentory/pull/56). D29–D31 were already complete; D32 was the explicit next implementation stage. The only open PR was separate Draft [#29](https://github.com/rsy-dev/Scentory/pull/29), head `60a3b8a194782e967b450c714fb4e38069a81eeb`.

This dispatch initially held edits because a prior worker had uncommitted runner/test changes. Coordinator messages `msg_6daa01692a26` and `msg_ba700e4ce457` confirmed the prior worker stopped/idle, no concurrent Scentory writer/build or generated artifacts, and exclusive D32 ownership for `ctx_1270d992a761`. Work resumed in that same checkpoint, preserving its implementation instead of making a second copy. Item 6 was read; its D26 owner inputs remain unresolved. Item comments require the coordinator's bot chat, so the final report is routed through the coordinator.

Changes are limited to [the runner](../tool/verify_release_readiness.sh), [its test harness](../tool/test_verify_release_readiness.py), this report and D32's [roadmap entry](ROADMAP.md).

## Implemented contract

After successful setup/configuration and the independent Gradle version probe, `android-artifact-preparation` validates both fixed targets before removing either:

- `build/app/outputs/apk/debug/app-debug.apk`
- `build/app/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml`

Targets must be ignored build outputs under the physical repository root, with ordinary directory ancestors and absent or regular-file leaves. Tracked paths/overlaps, Git metadata/overlaps, evidence overlaps, symlink ancestors/leaves (including dangling links), directories and special-file leaves are rejected. Both paths are prevalidated before any unlink; only the two leaves may be removed. Missing leaves/parents are allowed. Link-aware absence verification and the two relative paths are recorded in the preparation log, alongside its command record.

Preparation success records PASS 0. Unsafe paths, unlink failure and inability to verify absence have distinct diagnostics and FAIL 1; unavailable prerequisites record BLOCKED 127. Any nonzero preparation suppresses build/inspection with one matching `android-artifacts BLOCKED` row. Partial unlink failure is not atomic: an already removed first leaf stays absent and is not restored.

Only successful preparation admits the unchanged Gradle command. Successful no-op or partial-output builds fail the existing inspector. Byte-identical regenerated outputs remain valid. Setup/configuration suppression, independent iOS probes, first-error precedence and the source-stability EXIT finalizer remain intact. No global freshness flag, recursive cleanup, new build flag, dependency or app change is introduced.

## Deterministic coverage and checkpoint repair

All **52 existing test method identities** remain. The Android build stub now checks both leaves are absent at entry to the exact build command, then writes fictional outputs. Inspector-negative fixtures supply their missing/corrupt/unreadable bytes at build time; setup failures assert preparation is also absent. D31 controls require the added preparation PASS while retaining their iOS suppression assertions. The existing failed-Android-build test uses a build-time exit-41 injection, preserving its no-inspection assertions. These fixture adaptations are necessary because old files are deliberately invalidated; no original method was removed.

**17 new methods** exercise regeneration and identical bytes, successful no-op/partial regeneration, initially absent leaves/parents, symlink and non-directory ancestors, symlink/directory/FIFO leaves, tracked targets/ancestors/descendants, unignored output, Git metadata and evidence overlap, unavailable prerequisite, injected unlink/absence-verification errors, earlier format 23 and Gradle 31/build 41 failures, configuration suppression and repeated invocation. The methods contain **44 full runner fixture executions plus one rejected evidence-reuse invocation**. New scenarios check exact rows/exits, targeted command/log presence or absence, ordered call markers, protected unrelated/iOS bytes and one source-stability result. The evidence-reuse rejection occurs before any step and preserves both earlier evidence directories.

Self-review added an explicit Git-metadata-overlap guard and a control with the actual Git directory relocated beneath an ignored target parent. The inherited ancestor-symlink test exposed a required acceptance failure: Git's ignore probe returned an error before filesystem validation, recording BLOCKED 127 instead of unsafe-path FAIL 1. No deletion occurred. Work stopped and the reproduction was reported; coordinator `msg_1ca755083c94` authorized validating components before the ignore probe and unconditional fixture cleanup. The focused ancestor-symlink test then passed all four cases. The initial suite finished with 68 methods, 11 failures and 2 errors; it is not treated as passing evidence. Eight failures were inactive I/O fault injections on Python 3.9: its cached `pathlib` accessors bypassed patches to `os.unlink`/`os.lstat`. Coordinator `msg_f959ae706b56` authorized patching `Path.unlink`/`Path.lstat` directly in the isolated subprocess while delegating to saved methods; all eight focused cases then passed. Two tracked-target failures came from the inherited Git stub discarding `-C` without changing directory, so it searched from `android/`. Coordinator `msg_a3ba2398b4a9` authorized honoring that working-directory argument; all four focused tracked cases then passed. The remaining failure and cascading cleanup errors were the symlink case above. Assertions were retained throughout; these findings are recorded rather than hidden by changing expected outcomes.

All harness runs use temporary Git repositories, fictional files, automatic cleanup, closed PATH stubs, cleared `JAVA_HOME`, standard-library Python and Bash 3.2-compatible commands. No host Flutter/Dart SDK, Java, Gradle, Xcode, device, network or signing process executes in these tests. Hashes identify observed fixture bytes, not provenance.

## Validation

- `bash -n tool/verify_release_readiness.sh` — PASS.
- Focused `AndroidRegeneration.test_git_metadata_overlap` — PASS.
- Focused `AndroidRegeneration.test_symlink_ancestors_including_dangling` after repair — PASS (four fixture cases).
- Focused `AndroidRegeneration.test_removal_and_absence_verification_failures` — PASS (eight fixture cases).
- Focused `AndroidRegeneration.test_tracked_targets_and_overlaps` — PASS (four fixture cases).
- Full `python3 -m unittest discover -s tool -p 'test_*.py' -v` — PASS, 69 methods in 205.934 seconds, exit 0, including all 52 original methods.
- AST comparison against the checkpoint — 52 original identities preserved, 17 added; the only directly adapted original test body is the exit-41 build fixture described above.
- Markdown file/anchor checks (59 local references), `git diff --check`, exact four-file scope and self-review against the merged acceptance matrix — PASS.

Host Python 3.9.6 and Bash 3.2.57. Full local platform builds are outside this SDK-free stage and were not run. Final pushed-head and PR merge-ref CI, review requests and unresolved threads will be reported separately in the PR handback; local synthetic results do not imply hosted CI success or permission to merge.

## Limits and remaining gates

This establishes bounded Android regeneration evidence under exclusive, non-adversarial workspace access. It does not prove compilation from the candidate, cache correctness, reproducible/hermetic builds or signed release provenance. Concurrent writers and malicious tools remain outside the contract. The unchanged iOS path can still accept pre-existing files after a successful no-op build: **iOS freshness remains unresolved**.

D12–14/D16 and [release register](RELEASE_GATE_REGISTER.md) RG-O1–O5 / RG-M1–M6 remain OPEN/BLOCKED on owner/contact/policy, markets/age/Kids, rights/brand, accounts/signing, traceable candidate/device/tester and final-binary/native evidence. Item 6 still needs dated non-secret UMP configuration and accountable review, exact SDK outcome mapping, public Korean/English privacy URLs and reviewed ATT applicability.

Draft #29 and its RG-F1 banner/consent gates are untouched; purpose/refusal/withdrawal mapping, native/device QA and the Android ads-off release-build guard remain unresolved. RG-F2/Pro stays deferred. Main remains free/ad-free/payment-free, all ages including children, local-first Flutter/Dart without server/login/AI API. Engine, 54-note catalog, three fictional scent fixtures and provenance remain unchanged. No new fragrance data, safety/manufacturing/efficacy claims, policy decisions, credentials, device operations, signing, console changes, publication or release are included.
