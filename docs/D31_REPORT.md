# D31 — iOS toolchain gate regression evidence

Status: **bounded implementation complete; SDK-free regression checks passed**. Scope follows the merged [D31 plan](D31_PLAN.md); this is not device or release approval.

## Checkpoint and scope

On 2026-12-27 KST, clean worktree HEAD and freshly fetched `origin/main` both equaled `acf8a03724650bde4ab391f1235d14650170baf6`, merged [PR #54](https://github.com/rsy-dev/Scentory/pull/54). Only plan/roadmap documentation changed from the plan's baseline; the runner contract remains unchanged. The only open PR was separate Draft [#29](https://github.com/rsy-dev/Scentory/pull/29), head `60a3b8a194782e967b450c714fb4e38069a81eeb`. Orca still listed the planning dispatch as in progress/unverifiable; coordinator reply `msg_6ea2bd05396a` explicitly confirmed it was planning-only, owned no implementation and this dispatch had exclusive D31 implementation ownership before editing. Historical workers were not assumed stopped or steered.

Changes are limited to [the test harness](../tool/test_verify_release_readiness.py), this report and D31's [roadmap status](ROADMAP.md). The existing short-circuit gate, first-nonzero exit contract, runner, app, data and SDK remain unchanged.

## Coverage and evidence

Five new methods cover **nine fixture runs**: four gate methods each repeat with format codes 0 and 23 (eight negative runs), plus one successful Darwin control. All original 47 methods are preserved, including the existing valid-artifact control, which is also explicitly run during focused validation.

| Isolated condition | Probe rows | Exit without / with earlier format failure |
| --- | --- | --- |
| Successful `uname -s` returning Linux | Neither Xcode nor simulator SDK probe runs | 127 / 23 |
| Darwin; `xcodebuild` absent from controlled PATH | Neither probe runs | 127 / 23 |
| Darwin; only `xcodebuild -version` fails | One `xcode-version FAIL 67`; no SDK probe | 67 / 23 |
| Darwin; only exact simulator SDK invocation fails | One `xcode-version PASS 0`, one `simulator-sdk FAIL 71` | 71 / 23 |

Each negative run requires exactly one `ios-toolchain BLOCKED 127`, absent iOS build/inspection and `ios-artifacts` rows, and absent suppressed command/log files. Exact invocation markers independently prove suppression. Only the Android inline inspector runs; the successful Darwin control requires both inspectors, both probes and iOS build PASS, with no toolchain block. Exact probe commands and distinctive diagnostics are checked. The earlier `uname -sm` host probe has separate command/log evidence and marker, distinguishable from `uname -s`.

Every run asserts setup, source inventory, generation, analyze/tests, Android configuration/version/build/inspection and independent Flutter/Dart/host/Java probes PASS, with exactly one unchanged-source stability PASS. Format is PASS or exactly FAIL 23 with its matching command/diagnostic. The complete ordered non-Python invocation list is asserted; valid pre-existing fictional iOS files and their inventory remain byte-for-byte unchanged. Android and iOS PASS rows are stub/fixture evidence only.

Fixtures use temporary repositories with automatic cleanup, a closed controlled PATH, ignored-build invocation markers, disjoint external evidence directories, Python standard library and Bash 3.2-compatible stubs. No host Flutter, Java, Gradle, Xcode or devices run. Initial test development exposed multiline Python `-c` arguments splitting the test marker into multiple lines; the new wrapper now records only the inline inspector invocations needed for suppression assertions. This was a test instrumentation issue, not a runner defect.

## Validation and review

- `bash -n tool/verify_release_readiness.sh` — PASS.
- `python3 -m unittest tool.test_verify_release_readiness.IosToolchainGates tool.test_verify_release_readiness.ArtifactInspection.test_valid_artifact_hashes_fields_and_declarations -v` — 6 methods PASS (9 new fixture runs plus the retained existing control).
- `python3 -m unittest discover -s tool -p 'test_*.py' -v` — 52 methods PASS, including all 47 original methods.
- AST comparison against `origin/main` — all 47 original test method bodies unchanged; exactly 5 methods added.
- Local Markdown file/anchor checks in D31 plan/report and roadmap, `git diff --check`, exact three-file scope and self-review against each acceptance case — PASS.
- Host Python 3.9.6 and Bash 3.2.57; no formatting dependency introduced.

Self-review corrected only the new test marker issue described above; no runner defect or acceptance failure remains. Before publication, fetched main remained at the checkpoint revision and only unchanged Draft #29 was open. Final pushed-head and PR merge-ref CI and any external review feedback are reported separately in the PR handback; neither is inferred from local tests. No matrix, dependencies or generated files are added. Full local Flutter/platform builds are unnecessary and were not run.

## Remaining gates

Successful no-op builds can still inspect pre-existing artifacts: artifact freshness is unresolved. D12–14/D16 and [release register](RELEASE_GATE_REGISTER.md) RG-O1–O5 / RG-M1–M6 remain OPEN/BLOCKED on existing owner, policy/contact, markets/age/category, rights/brand, accounts/signing, candidate/device/tester and final-binary evidence. Owner assignments and policy decisions are not supplied.

RG-F1 remains with untouched Draft #29, including UMP purpose/refusal/withdrawal mapping, native/device QA and Android ads-off release-build guard; banners remain blocked. RG-F2/Pro stays deferred. Main remains local-first Flutter/Dart, free/ad-free/payment-free and all ages including children; deterministic pure Dart engine, 54-note catalog and three separate fictional scent fixtures remain unchanged. No store, signing, devices, live ads, credentials, consent assumptions, merge or release is included.
