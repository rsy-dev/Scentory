# D27 — reconcile the D16 provenance-notice handoff after PR #43

Status: **plan prepared; documentation execution NOT RUN; physical acceptance BLOCKED**. This is the next single documentation step after D26's branch-local implementation. It does not repeat D25's full procedure mapping, modify the advertising candidate, or approve distribution.

## Inspected checkpoint and concrete gap

On 2026-12-22 KST, fetched `origin/main` and clean starting HEAD were `aa6a12a0355e283e3e8799761276c371341bd5cb`. [ROADMAP](ROADMAP.md) ended at D26; it defined no subsequent stage. [PR #44](https://github.com/rsy-dev/Scentory/pull/44) merged the D26 plan into main. [PR #45](https://github.com/rsy-dev/Scentory/pull/45) merged D26 implementation into **`feature/issue-28-admob`**, at `51d3f3052e02a0a9df4bd144b9b7469593c14bda`, not main. Main's D26 “execution not started” wording therefore needs a branch-qualified status correction, not an assertion that main contains ads.

[PR #29](https://github.com/rsy-dev/Scentory/pull/29) was the only open PR: OPEN, Draft, MERGEABLE at that same `51d3f305…` head. Its [PR CI](https://github.com/rsy-dev/Scentory/actions/runs/49216484034) and [exact-head push retry](https://github.com/rsy-dev/Scentory/actions/runs/49216479189) both passed. Its body and [pinned D26 report](https://github.com/rsy-dev/Scentory/blob/51d3f3052e02a0a9df4bd144b9b7469593c14bda/docs/D26_REPORT.md) retain unresolved UMP purpose/refusal mapping, native/physical QA and the Android ads-off release-build guard. The real adapter blocks all banners. These are candidate-specific records, not main acceptance or permission to edit/merge #29.

`orca bot item show 6 --after e221` returned **In progress**. Event e234 records #45's branch-local merge; e255 records the unchanged-head CI recovery and remaining release blockers. No new owner approval or physical result is supplied by those events. Item #6 remains the existing input route; create no duplicate owner request or device assignment.

The actionable gap is in [D16_CURRENT_CATALOG_HANDOFF](D16_CURRENT_CATALOG_HANDOFF.md): its discrepancy section, A3 instruction and C03 row still describe the fictional-label issue as unresolved. [D25_REPORT](D25_REPORT.md) accurately records that historical finding. However, [PR #43](https://github.com/rsy-dev/Scentory/pull/43), main commit `b35507a57e1a99453389fcf26672a1140eafd32b`, already changed Blend to `Notice(showDemoLabel: profile.containsFictionalData)` and Catalog detail to `Notice(showDemoLabel: i.isFictional)`. [D26_PLAN](D26_PLAN.md) also acknowledges that fix. A future tester needs an explicit post-fix expectation instead of instructions to reproduce an obsolete source defect. This source correction establishes no physical pass.

## Bounded execution and acceptance

Execute later on then-current main, after confirming these source facts still hold. Change only the existing D16 handoff, a new `docs/D27_REPORT.md`, and the relevant D26/D27 roadmap entries:

1. Freeze main, #29, item #6 and ownership again. Read the two notice call sites and their existing flag definitions; verify the runtime catalog/fixture distinction without adding data. Stop the affected work if behavior or ownership changed.
2. Preserve D25's original baseline and historical finding, and add a dated, exact-source post-#43 correction in the handoff. Update every active reference to the obsolete discrepancy, including A3 and C03. For current non-fictional runtime notes, the proposed expectation is no fictional-demo badge at those call sites, with provenance/unknown-property/heuristic guidance still accessible. Keep fictional fixture expectations conditional on actual fictional flags; do not insert fixtures into the runtime catalog or claim an unreachable physical test was run.
3. Keep C01–C10, Android/iOS, ko/en, and all physical results **NOT RUN**; candidate/setup remain **BLOCKED** until their evidence arrives. Retain D16 prerequisites, storage/accessibility/native-network checks and gate references. Close only the source-label discrepancy for the named source revision, never RG-M2 or D16 as a whole.
4. Correct D26's roadmap status to bounded implementation merged into #29's branch, with a pinned report link and explicit Draft/unresolved-gate limits. Record D27's documentation-only execution in its report and roadmap. Do not copy branch-only implementation or its report into main, rewrite historical D25/D16 reports, or refresh policy conclusions.
5. Self-review the exact diff; check changed-document local links/fragments and whitespace, all ten crosswalk rows, and absence of active “unresolved source-label defect” instructions for the corrected baseline. Run no Flutter tests/builds for prose-only changes; record any automatically triggered CI separately. Report exact commit/PR/checks and remaining blockers before handback.

Done means a reviewer can follow the corrected physical procedure without mistaking the historical label defect for current behavior, and can distinguish main from D26's advertising branch. It does not mean any physical case, distribution gate or policy review passed.

## Dependencies and stop conditions

The documentation work needs no owner-only facts. Dependent device, signing, advertising and release work remains blocked on the existing [release register](RELEASE_GATE_REGISTER.md): RG-O1 policy/contact, RG-O2 markets/age/category, RG-O3 identity/accounts/signing, RG-O4 rights/brand, RG-O5 traceable candidates/devices/testers and RG-M1–M6 manual/final-binary evidence. Owner-confirmed assignees and approved installable candidates remain unknown where not supplied. Xcode signing/provisioning and physical availability are not re-tested here.

RG-F1 purpose/refusal decisions, native consent evidence and the ads-off release guard stay with #29's existing ownership; Pro/RG-F2 remains deferred. Stop for coordinator re-scope if #29 merges, source/data flows change, a required correction needs app code or new data, or another worker owns the same documents. Use non-secret evidence through item #6; never request credentials or infer approval from silence.

Main remains Flutter/Dart, local-first, free/ad-free/payment-free, all ages including children, with no server/login/AI API. No new fragrance records, measured properties, safety limits, scent/safety/manufacturing claims, legal conclusions, device operation, store/console change or release is included.

## Planning validation

This planning deliverable is limited to this file and its new roadmap entry. Validate local links/fragments and `git diff --check`, and self-review the cited branch/merge distinction and scoped next-step acceptance. Execution report, handoff corrections, app tests/builds and device acceptance are not planning deliverables; hosted PR checks are reported in the PR/coordinator handback.
