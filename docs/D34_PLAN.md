# D34 — source-check failure continuation regression coverage

Status: **plan prepared; implementation NOT RUN**. One bounded test-only stage after [D33](D33_REPORT.md); this planning change does not execute the stage or close a release gate.

## Checkpoint and scope evidence

Inspected 2026-12-28 KST: clean HEAD and freshly fetched `origin/main` both equal `37ecb9c6bc5939f65475d3b1d37848e0b044796a`, merged [PR #59](https://github.com/rsy-dev/Scentory/pull/59). [ROADMAP](ROADMAP.md) ends at completed D33. The only open PR at inspection is separate Draft [#29](https://github.com/rsy-dev/Scentory/pull/29); it remains untouched. This dispatch (`ctx_d2e6d4c91199`, task `task_bd7c316abeb1`) is assigned only the next planning step; recheck ownership, main and open PRs before implementation or publication.

[D15's evidence contract](D15_PLAN.md#ordered-work-and-acceptance-criteria) requires failed checks to propagate nonzero without a false overall pass. The current [runner](../tool/verify_release_readiness.sh) executes `format`, `analyze` and `tests` in that order after successful dependency resolution/generation. Their failures do not change `ready`, so later source checks and eligible Android/iOS evidence collection continue; `record` retains the first nonzero result. That is the existing evidence-collection contract, not authorization to accept or release a candidate with failed checks.

The [harness](../tool/test_verify_release_readiness.py) already exercises format failure and later preparation/inspection failures, but has no dedicated injected nonzero analysis or test-command result. [D30](D30_PLAN.md) covers setup failures suppressing consumers, [D31](D31_PLAN.md) covers iOS toolchain gates, and [D32](D32_REPORT.md)/[D33](D33_REPORT.md) cover bounded output regeneration. None supplies a complete source-check continuation/first-error matrix. This is a source-inspection coverage finding, not a reproduced runner defect; the recorded 86 passing methods are historical D33 evidence, not a new test run.

## Single bounded stage

After plan review/merge, implementation under the owner's standing sequential roadmap direction is limited to `tool/test_verify_release_readiness.py`, new `docs/D34_REPORT.md` and D34's status in `docs/ROADMAP.md`. Preserve the runner byte-for-byte and all 86 existing method identities and meaningful assertions. Reuse existing isolated fixtures and small test helpers; no runner redesign, inspector expansion, app/tool production code, dependency, generated-file or CI changes.

1. Recheck then-current main, ownership and the unchanged `ready`/`run`/`record` contract; record exact baseline and clean/dirty state. Do not rewrite merged plans or historical reports to conceal deviations.
2. Inject failures only at the exact commands below, with distinct diagnostic output and exit codes. Successful setup and Darwin/Xcode stubs keep both platform paths eligible. Invocation markers must live in ignored output or evidence, not mutate inventoried source.
3. Assert exactly one result row per executed check, exact failure code, matching `.command` and diagnostic `.log`, ordered invocation markers and the overall first failure. All three source checks must execute once, in order, even after an earlier one fails. A source-check command returning 127 is `FAIL 127`, not preparation-specific `BLOCKED 127`; simulate that return inside the stub without removing a global prerequisite.
4. Assert that dependencies/generation, independent probes, Android configuration/Gradle/preparation/build/inspection and iOS preparation/build/inspection still execute and PASS when their stubs succeed. Keep the existing build-entry absence assertions and build-time fictional output writers; do not bypass D32/D33 preparation or accept old output. No synthetic `source-checks BLOCKED` row should appear after successful setup. Exactly one final `source-stability PASS 0` must remain last for unchanged sources, while the overall result stays nonzero for any failed check.
5. Run the focused matrix and complete SDK-free discovery, review scope and record evidence. A failing required case requires a minimal reproduction and coordinator re-scope; do not modify the runner, weaken assertions or declare completion with a known failure.

| Required fixture case | Expected source-check rows / overall result |
| --- | --- |
| All-success control | Format/analyze/tests PASS 0; overall 0. Both actual inline inspectors accept newly written fictional outputs. |
| Each command fails alone | `dart format --output=none --set-exit-if-changed lib test` returns 23, `flutter analyze --no-pub` returns 29, or `flutter test --no-pub` returns 37; other source checks PASS and overall equals the injected code. |
| Each command returns 127 alone | Exactly that source check is FAIL 127; other source checks and eligible platform evidence continue; overall 127. |
| Analysis and tests fail together | Format PASS, analyze FAIL 29, tests FAIL 37; overall 29 despite later PASS rows. |
| All three fail | Format FAIL 23, analyze FAIL 29, tests FAIL 37; overall 23. |
| Earlier independent failure | Flutter version probe FAIL 61 plus each single source-check failure (23/29/37), separately; source failure remains recorded and overall stays 61. |

This is 12 required complete runner fixture executions, counted separately from test methods. For every execution compare the complete ordered result rows, commands/logs and relevant call markers; require no duplicate or false PASS/BLOCKED rows. Use temporary Git repositories, fictional bytes, standard-library Python, closed PATH stubs, cleared `JAVA_HOME`, Bash 3.2-compatible commands and automatic cleanup. No host Flutter/Dart, Java, Gradle, Xcode, network, signing or device execution is needed. Keep source-mutation, setup/toolchain, failed-build and regeneration matrices in their existing stages; do not multiply this into every platform failure combination.

## Validation and completion

Implementation validation: `bash -n tool/verify_release_readiness.sh`, focused new tests, `PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tool -p 'test_*.py' -v`, local Markdown file/anchor checks and `git diff --check`. Compare method identities/assertions against the baseline and verify the runner is unchanged. Record actual method and fixture counts, exact commands/results, self-review and limitations in D34's report. Report final push-head and PR merge-ref CI separately and handle failures/review requests before handback; do not merge.

Planning changes only this file and the unchecked D34 roadmap entry. Validate links/anchors, whitespace, exact two-file scope and acceptance against current source and D15/D30–D33 records. No implementation, execution report, new test result or local platform build is a planning deliverable. Open one non-draft planning PR and report exact base/head, checks and review state without marking D34 implemented.

## Unchanged gates and stop conditions

D12–14/D16 and [release register](RELEASE_GATE_REGISTER.md) RG-O1–O5 / RG-M1–M6 remain OPEN/BLOCKED: owner/contact/policy, markets/age/category, rights/brand, accounts/signing, traceable candidate/device/tester and native/final-binary evidence. Item #6 still requires owner-approved D26 consent evidence, dated non-secret UMP configuration/accountable review, exact SDK outcome mapping, public Korean/English privacy URLs and ATT applicability review; handback remains through the coordinator. No owner answers, reviewers or approvals are invented.

Separate Draft #29 remains untouched with RG-F1 purpose/refusal/withdrawal mapping, native/device QA and Android ads-off release-build guard unresolved; real banners remain blocked there. RG-F2/Pro stays deferred. Main remains free/ad-free/payment-free, all ages including children, local-first Flutter/Dart without server/login/AI API. Preserve the deterministic independently tested pure Dart engine, 54-note catalog, three fictional scent fixtures and provenance. No real fragrance data, licenses, fabricated citations/safety limits or validated scent/safety/manufacturing/efficacy claims are added.

D32/D33 remain bounded regeneration evidence requiring exclusive, non-adversarial workspace access; they do not establish whole-app completeness, compilation from a candidate, cache correctness, signed provenance or device acceptance. D34 does not resolve these limitations. Stop affected work if ownership overlaps, main invalidates scope, #29 merges or SDK/data flow changes, host tools escape isolation, required acceptance fails, source unexpectedly mutates or changes outside the permitted files become necessary. Policy/market/consent decisions, credentials, device/signing/store actions, deployment, merge and release are excluded.
