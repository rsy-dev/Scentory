# D34 — source-check failure continuation regression evidence

Status: **test-only implementation complete; SDK-free regression checks passed**. Implements the test-only stage in the merged [D34 plan](D34_PLAN.md). No release gate is closed.

## Checkpoint and scope

On 2026-12-28 KST, clean inherited HEAD and freshly fetched `origin/main` both equaled `1a26b96233036ecb584737591c95a0ed54a1ddce`, merged [planning PR #60](https://github.com/rsy-dev/Scentory/pull/60). The only open PR was separate Draft [#29](https://github.com/rsy-dev/Scentory/pull/29), unmerged at `60a3b8a194782e967b450c714fb4e38069a81eeb`. Dispatch `ctx_8d95ade6ddfe`, task `task_fc84949151b9`, assigns this implementation to the `stargazer` workspace. Orca's agent listing showed this as the only working Scentory repository agent; older waiting terminals in separate workspaces were not treated as proof of stopped processes or modified. No overlapping writer or shared fixture output was observed; each execution owns its temporary repository.

Only [the Python harness](../tool/test_verify_release_readiness.py), this report and D34's [roadmap status](ROADMAP.md) change. The runner is byte-for-byte unchanged. All 86 existing test method identities and entire method bodies remain unchanged, as do all existing helpers. Main's SDK/data flow and the separate draft remain untouched.

## Required matrix and assertions

The new `SourceCheckContinuation` class has **12 methods, one complete isolated runner execution each**:

| Case | Format / analyze / tests exit codes | Flutter version | Overall |
| --- | --- | --- | --- |
| Success control | 0 / 0 / 0 | 0 | 0 |
| Format alone | 23 / 0 / 0 | 0 | 23 |
| Analyze alone | 0 / 29 / 0 | 0 | 29 |
| Tests alone | 0 / 0 / 37 | 0 | 37 |
| Format 127 | 127 / 0 / 0 | 0 | 127 |
| Analyze 127 | 0 / 127 / 0 | 0 | 127 |
| Tests 127 | 0 / 0 / 127 | 0 | 127 |
| Analyze and tests | 0 / 29 / 37 | 0 | 29 |
| All source checks | 23 / 29 / 37 | 0 | 23 |
| Earlier probe, format | 23 / 0 / 0 | 61 | 61 |
| Earlier probe, analyze | 0 / 29 / 0 | 61 | 61 |
| Earlier probe, tests | 0 / 0 / 37 | 61 | 61 |

Each run compares the complete ordered result table, all 19 exact command files (including trailing formatting), source/probe diagnostics, and ordered invocation markers including preparation, actual inline inspectors and final source capture/comparison. Every source check runs exactly once in order. Nonzero source returns are FAIL, including 127; no duplicate, synthetic BLOCKED or false PASS row is permitted. Independent probes, setup and both platform evidence paths pass, followed by exactly one final `source-stability PASS 0`; overall still retains the first nonzero code.

The inherited Android/iOS writers retain their build-entry absence assertions and create fictional bytes only during the build stubs. Every case checks D32/D33 absence logs, regenerated contents and inspector hashes/declarations. Both actual inline inspectors run rather than being replaced by passing stubs. Source snapshots and exact stability diagnostics verify no inventoried-source mutation. Invocation markers live in ignored `build/d34-calls`.

Fixtures use temporary Git repositories, automatic cleanup, standard-library Python, closed PATH stubs and cleared `JAVA_HOME`. The only new failure injections match the exact format/analyze/test/version command arguments. Host Flutter/Dart, Java, Gradle, Xcode, network, devices and signing do not execute locally.

## Validation and self-review

- `PYTHONDONTWRITEBYTECODE=1 python3 -m unittest tool.test_verify_release_readiness.SourceCheckContinuation -v`: PASS, 12 methods / 12 full fixture executions, 37.399 seconds, exit 0.
- `PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tool -p 'test_*.py' -v`: PASS, 98 methods (86 retained + 12 new), 411.329 seconds, exit 0. This includes the 12 D34 full fixture executions again; counts describe distinct matrix cases, not an additional 12 scenarios.
- AST comparison against the exact baseline: all 86 original test identities and entire method bodies unchanged; 12 added. Existing harness text is unchanged outside the new class.
- Byte comparison against baseline: runner unchanged; no production code changes.
- `bash -n tool/verify_release_readiness.sh` and `git diff --check`: PASS.
- Local Markdown links/anchors in plan/report/roadmap: 63 references PASS. Final scope: exactly the three permitted files; only D34 changes in the roadmap. No plan/history/app/data/SDK/CI changes.

Self-review checked every matrix entry against the plan, first-error precedence, complete row/call ordering, exact failure diagnostics, preparation/inspection continuation, unchanged inherited absence guards, source stability and cleanup. Local Python 3.9.6 / Bash 3.2.57. Final pushed-head and PR merge-ref CI/review evidence will be reported separately in the coordinator handback; no merge is authorized.

## Limitations and remaining gates

Synthetic fixture evidence establishes the existing runner contract, not a successful real platform build or acceptance of a candidate with failed checks. D32/D33 still require exclusive, non-adversarial workspace access; they do not prove whole-app completeness, compilation from a candidate, cache correctness, signed provenance or device acceptance.

D12–14/D16 and [release register](RELEASE_GATE_REGISTER.md) RG-O1–O5 / RG-M1–M6 remain OPEN/BLOCKED. Item #6 still requires owner-approved D26 consent evidence, dated non-secret UMP configuration/accountable review, exact SDK outcome mapping, public Korean/English privacy URLs and ATT applicability review, routed through the coordinator. No owner answers, reviewers or approvals are invented.

Draft #29 remains separate, with RG-F1 purpose/refusal/withdrawal mapping, native/device QA and Android ads-off release-build guard unresolved; real banners remain blocked there. RG-F2/Pro stays deferred. Main remains free/ad-free/payment-free, all ages including children, local-first Flutter/Dart without server/login/AI API. The deterministic pure Dart engine, 54-note catalog, three fictional scent fixtures and provenance are unchanged. No real fragrance data, fabricated citations/safety limits, validated scent/safety/efficacy claims, owner policy decisions, device/signing/store actions, deployment, merge or release are included.
