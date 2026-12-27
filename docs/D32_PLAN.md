# D32 — Android artifact regeneration evidence

Status: **plan prepared; implementation NOT RUN**. One bounded runner stage after [D31](D31_REPORT.md). This planning change establishes acceptance criteria only; it does not establish artifact freshness or release approval.

## Evidence and bounded choice

Inspected 2026-12-27 KST: clean HEAD and freshly fetched `origin/main` both equal `e55c1a378f1ec508ed01d4020515e512a86f5151`, merged [PR #55](https://github.com/rsy-dev/Scentory/pull/55). [ROADMAP](ROADMAP.md) ends at D31. The only open PR was separate Draft [#29](https://github.com/rsy-dev/Scentory/pull/29), head `60a3b8a194782e967b450c714fb4e38069a81eeb`. Coordinator reply `msg_3e07704b11ff` confirms exclusive D32 plan/roadmap ownership for dispatch `ctx_bb29fedf8627`; the older D31 planning dispatch has no D32 assignment and is neither reused nor assumed stopped. Recheck main, open PRs and ownership before implementation and publication.

The evidence source is the current [runner](../tool/verify_release_readiness.sh), [test harness](../tool/test_verify_release_readiness.py), [D15 evidence contract](D15_REPORT.md), [D31 assessment](D31_PLAN.md#artifact-freshness-assessment--unresolved-excluded) and [D31 results](D31_REPORT.md#remaining-gates). The runner gates inspection on build exit status but reads fixed existing output paths. `RunnerFixture` supplies pre-existing fictional artifacts and successful no-op build stubs. Source-stability excludes ignored build outputs; hashes identify observed bytes, not when or from which build they originated. D31 records 52 passing test methods under that limited contract, not proof of freshness.

Select **Android only**: invalidate exactly the two inspected Android files after successful configuration and before the actual Gradle build, then require successful build and existing inspection of regenerated outputs. This removes the specific acceptance of untouched pre-existing Android files after a successful no-op build. A cache-restored or byte-identical regenerated output is allowed: changed hashes or timestamps are not the criterion. No broad clean, cache deletion, isolated Flutter build-directory redesign or iOS bundle deletion is included. iOS's successful-no-op freshness risk remains unresolved and must remain explicit in the implementation report and roadmap.

This is regeneration evidence under an exclusive, non-adversarial workspace assumption, not cryptographic build provenance, proof of compilation from the candidate, a hermetic/reproducible-build guarantee or a signed release audit. Concurrent writers and malicious build tools are outside that claim. Do not infer freshness merely from a PASS, hash, timestamp or unchanged source inventory.

## Proposed runner contract

Only these repository-relative generated leaf files may be invalidated:

- `build/app/outputs/apk/debug/app-debug.apk`
- `build/app/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml`

After `ready == 0`, successful `android-config`, and the existing `gradle-version` probe, introduce a recorded `android-artifact-preparation` step immediately before `android-build`. Preserve the existing independent-probe behavior: a Gradle version failure still remains the first failure while later permitted work continues. Return to the repository root as the current runner does before inspection; keep the EXIT/source-stability finalizer.

1. Validate **both** paths before removing either. Require fixed paths within the physical repository root and ignored build output, no tracked target or tracked path overlap, no overlap with the invocation's evidence directory, no symlink in any existing ancestor or leaf (including dangling links), ordinary directory ancestors and only a regular-file or absent leaf. Reject directories and special files at the leaf. Do not follow links, recursively delete, touch Git metadata, remove other outputs or add a configurable deletion path. A missing target/parent is valid, not an error.
2. Remove only those validated regular-file leaves and verify both are absent using link-aware existence checks before admitting the build. Log the two relative paths and the confirmed absent state in the step's existing `.command`/`.log` evidence convention. No artifact bytes or personal information need be logged. Partial removal on an I/O failure is possible: report failure, do not restore old files or continue to build/inspection, and do not claim atomic cleanup. Prevalidation rejection must leave both targets untouched.
3. Successful preparation records exactly `android-artifact-preparation PASS 0`. Unsafe paths or preparation I/O failure record `FAIL 1`; an unavailable preparation prerequisite records `BLOCKED 127`. Any preparation nonzero suppresses Android build and inspection and adds exactly one `android-artifacts BLOCKED <preparation code>` row, preserving the first nonzero overall code. Its diagnostic must distinguish unsafe-path rejection, removal failure and inability to verify absence.
4. Successful preparation permits the unchanged `./gradlew assembleDebug processReleaseMainManifest` command. A failed build retains its exact FAIL code and existing matching `android-artifacts BLOCKED` code, with no inspection. A successful build still invokes the existing inspector: missing one or both outputs yields `android-inspection FAIL 1`, never an artifact PASS. Existing numeric SDK, permission, parsing, readability and hash checks remain required. Do not silently reuse another APK/manifest path or treat absent outputs as a passing skip.
5. Setup/configuration failure suppresses preparation as well as build/inspection and retains current blocked rows. iOS probes/build/inspection remain independent under their existing gates; no new global stop-all behavior. Preparation success cannot override format, version, source-stability or another earlier failure. The new preparation evidence plus the existing build/inspection rows and candidate/source records form the bounded evidence chain; no new global freshness flag is introduced.

## Isolation and deterministic acceptance

Implementation uses temporary Git repositories, fictional files, Python standard library and controlled PATH command stubs. No host Flutter/Dart SDK, Java, Gradle, Xcode, network, signing or devices may execute in local harness tests. Keep Git/Python/Bash and required filesystem utilities explicitly available, clear host `JAVA_HOME` as the harness already does, and keep invocation markers in ignored build or external evidence paths. Use Bash 3.2-compatible runner/stubs, automatic temporary cleanup, distinct evidence directories and no sleeps or wall-clock comparisons.

Adapt the Android success stub to create outputs **during the exact build invocation**, after asserting that both old leaves are absent. Keep pre-existing sentinel files to prove invalidation; generate byte-identical valid files in one control to prove that unchanged hashes are permitted. Inspector-negative fixtures must inject missing/corrupt/unreadable outputs at build time, not rely on pre-build files that preparation deliberately removes. Preserve all 52 existing method identities and their meaningful source, setup, inspector, first-error and iOS-gate assertions; report any necessary fixture/assertion adaptation explicitly instead of weakening or deleting coverage. The iOS fixture/control still demonstrates only its existing inspection contract.

| Case | Required deterministic evidence |
| --- | --- |
| Regeneration success | Valid pre-existing Android files are absent at build entry; stub creates both; preparation/build/inspection PASS; exact expected paths/hashes and unchanged source-stability PASS; unrelated ignored sentinel and iOS files preserved. |
| Identical regenerated bytes | Same as success with recreated bytes equal to old bytes; PASS without relying on mtime, sleep or changed digest. |
| Successful no-op | Pre-existing valid files removed; build returns 0 without recreating either; inspection FAIL 1, overall 1, both absent afterward, no Android inspection PASS. |
| Partial regeneration | Separate cases recreate only APK or only manifest; build PASS, inspection FAIL 1, overall 1. |
| Initially absent outputs | Absent leaves and absent parent directories are accepted by preparation; a writing stub succeeds and a no-op fails inspection. |
| Preparation safety | Independently cover leaf/ancestor/dangling symlinks, directory/special-file leaf, tracked target/overlap and custom evidence-directory overlap; FAIL 1 and Android BLOCKED 1, no build/inspection commands/logs/markers, both targets and external referents untouched. |
| Preparation unavailable or I/O failure | Inject deterministic prerequisite unavailability (BLOCKED 127) and removal/absence-verification errors (FAIL 1), not host permission assumptions; exact diagnostic and downstream suppression, no false preparation PASS. Document any already removed leaf. |
| Earlier failures | Repeat no-op and preparation failure with earlier format code 23; overall remains 23. Preserve Gradle version failure 31 through permitted preparation/build/inspection and preserve build failure 41 with inspection suppressed. |
| Existing gates | Dependency/generation/configuration failures never invoke preparation; no deletion in those cases. Retain D31 iOS suppression/control behavior and independently permitted probes, with exactly one source-stability result. |
| Repeated invocation | Same temporary repository, two new evidence directories: first writes valid outputs, second successful no-op removes them and fails inspection. First evidence remains unchanged; no evidence or artifact reuse can produce a false second PASS. |

For every new scenario assert exact result rows and overall exit, command/log presence or absence and ordered invocation markers for the targeted steps. Include a passing independent iOS control where applicable so an Android failure cannot accidentally be explained by an unavailable host toolchain. Count test methods separately from fixture executions. No general freshness success is inferred from these synthetic tests.

## Execution order and permissible files

After this plan is reviewed and merged, execute from then-current main under the owner's standing one-stage-at-a-time direction; no additional implementation approval gate is introduced. This planning PR changes only `docs/D32_PLAN.md` and the D32 entry in `docs/ROADMAP.md`. Later implementation may change **only**:

- `tool/verify_release_readiness.sh` — bounded Android preparation and gating above, using inline standard-library Python if needed.
- `tool/test_verify_release_readiness.py` — targeted regeneration/safety/failure cases and necessary existing Android fixture adaptations.
- New `docs/D32_REPORT.md` — exact candidate, commands/results, evidence contract, review and limitations; no platform freshness or release certification.
- `docs/ROADMAP.md` — D32 status/evidence only, retaining unresolved iOS freshness and separate gates.

First checkpoint ownership/main and baseline runner/tests; then implement preparation with the failing no-op regression and success control; then complete the matrix and existing regression suite; finally document actual evidence and review the exact four-file scope. Do not rewrite historical D15/D31 evidence or modify this merged plan to conceal a contract deviation. If the chosen preparation boundary does not work with the existing build contract, report and re-scope instead of broadening cleanup or adding build flags.

Required local validation: `bash -n tool/verify_release_readiness.sh`, focused new tests, `python3 -m unittest discover -s tool -p 'test_*.py' -v`, Markdown file/anchor checks and `git diff --check`. No new dependency, CI matrix, generated artifact or SDK installation. Full local Flutter/platform builds are not required for this SDK-free runner stage; normal hosted CI may run existing configured checks. Record synthetic coverage separately from any actual build evidence. Done requires all specified cases and preserved regression coverage passing, exact permitted scope and final-head push/PR CI green with review feedback resolved; it still does not establish real build freshness or authorize merge/release.

## Unchanged gates and stop conditions

[Release register](RELEASE_GATE_REGISTER.md) RG-O1–O5 and RG-M1–M6 remain OPEN/BLOCKED on owner/contact/policy, markets/age/category, rights/brand, accounts/signing, traceable candidate/device/tester and final-binary/native evidence. Assignees remain owner-confirmed UNASSIGNED; D12–14 and D16 remain incomplete and the [D16 handoff](D16_CURRENT_CATALOG_HANDOFF.md) is unchanged. Missing owner inputs remain on the coordinator's existing item #6 route. This plan does not refresh policy conclusions or appoint reviewers.

Untouched Draft #29 retains RG-F1, UMP purpose/refusal/withdrawal mapping, native/device QA and Android ads-off release-build guard; banners remain blocked on that separate branch. RG-F2/Pro stays deferred. Preserve free/ad-free/payment-free main, all ages including children, local-first Flutter/Dart, no server/login/AI API, deterministic independently tested pure Dart engine, 54-note catalog and three separate fictional scent fixtures with existing provenance. No fabricated ingredient data, citations, safety limits or licenses; no validated scent/safety/manufacturing/efficacy claim.

Stop affected work before edits if ownership overlaps, main changes invalidate this scope, #29 merges or SDK/data flow changes. Stop and report a minimal reproduction for a required failing acceptance case, unsafe cleanup, unisolated host tool execution, unexpected source mutation or required changes outside the exact file list; do not weaken tests or claim completion. A successful run requires exclusive access to these generated output paths; if another build/writer is active or ownership cannot be established, stop instead of deleting its outputs. There is no concurrency-lock or adversarial filesystem guarantee in this stage. Credentials, new dependencies/data, rights/policy decisions, app/SDK changes, physical-device operations, signing, store/ads consoles, publication and release are excluded.

## Planning validation boundary

Self-review this design against current setup, independent-probe, first-failure, artifact-inspection and EXIT/source-stability behavior. Validate local links/anchors, whitespace and the exact two-file diff. New implementation, new tests and real build freshness checks are NOT RUN in this planning task. Publish a non-draft planning PR and report its exact head, push-head versus PR merge-ref CI, review state and final main/ownership check separately; do not merge or mark D32 implemented.
