# D25 — current-catalog procedure mapping execution

Status: **documentation deliverables complete; physical acceptance and release gates unresolved** under [D25_PLAN](D25_PLAN.md). The [D16 addendum](D16_CURRENT_CATALOG_HANDOFF.md) is a source-based procedure mapping, not device observations or a second validation assignment. Historical D15/D16 results and D24 register remain unchanged.

## Baseline and ownership

On 2026-12-12 KST, `git fetch origin` confirmed latest main at `2094d08034c634a5807ad62a4fb7b2097673b65e` (merged [PR #41](https://github.com/rsy-dev/Scentory/pull/41)). The old planning checkout was clean at `128af8da17d66a9581a762f4814b79011a0ec5cf`; this execution started a clean branch `rsy-dev/d25-catalog-handoff` from fetched main. Neither SHA identifies an approved installed candidate.

`orca bot item show 6 --after e195` confirms **Needs you** and the existing non-secret owner evidence request: rights/brand, operator/support/approved policy, markets/age/category/declaration review, final identity/account/signing owner, devices/candidate/tester availability. Item history also retains the specific candidate/setup request. No owner input was supplied or inferred. The current coordinator dispatch `ctx_670c74553112` explicitly assigns only the merged D25 documentation execution. `orca agent list --json` showed this workspace working and the separate PR #29 workspace waiting; checking the planned filenames in existing Scentory worktrees found no overlapping addendum or D25 report. No duplicate owner request or device assignment was created.

GitHub open-PR inspection returned only [#29](https://github.com/rsy-dev/Scentory/pull/29), OPEN / draft / mergeable, head `8a98f7987df00da297f0f05cfc06f7ee50b255f7`. It was read only; no merge/change, SDK/data-flow baseline change or conflicting D25 ownership was observed. Its own build/install/CI history and outstanding consent/privacy/policy/device gates remain separate.

## Coverage and source review

| D25 criterion | Evidence and review result |
| --- | --- |
| Baseline and boundaries | Full source SHA/date, clean branch, item/ownership and #29 state above; addendum separates documentation baseline from unknown installable candidate and future tester/date. |
| All ten D16 report rows | C01–C10 map the physical matrix in original order, with historical case, current route/unchanged procedure, source, expectation, both physical platforms/locales, dependencies and non-pass status. |
| D16 plan orders 1–7 | Orders 1–3 retain setup, artifact/install traceability and later runner refresh; C01–C09 cover 4–6; order 7 retains actual evidence/defect review and engineering completion separately from owner/store handoff. |
| D15 and all six store areas | D15 manual matrix is linked, not replaced. Offline core M1, Uncertainty/provenance M2, Failure states M3, Accessibility M4, Children/consent M5 and Privacy and store binary M6 are explicitly mapped, including native capture, storage, backup, OS services and final owner rows. |
| Current catalog and bilingual routes | Provider/bundle confirm 54 runtime notes and null intensity; verified Bergamot/Orange IDs, labels, top/citrus classification plus existing Rose middle/floral and Sandalwood base/woody for filter diversity. UI sources supply labels/actions in both locales. No new data. |
| Empty/zero/invalid/unknown states | Positive runtime blends have unavailable family profile and per-note missing intensity; whole-blend shares remain. Empty/all-zero states suppress ProfileView and disable saving; invalid text preserves last valid numeric analysis and does not alone disable Save. Steps reflect source rather than old fixture expectations. |
| Persistence and distinct entry points | Original fractional/zero parts, collection/name/color/source/version preservation; Home's immediate session reset, laboratory clear dialog, and saved Edit replacement are separated. Cancel/back/confirm, empty/identical/proportional-different drafts, save timing and target-only deletion included. |
| D18–21 regressions | Filter intersections, deselection/reset/count/locale/source access; clear draft preservation; whole-blend arithmetic/rounding/order and scaling; replacement/read-only/repeated-tap boundaries mapped. |
| Physical configurations and external dependencies | Both platforms and ko/en; appearance/orientation/largest text/touch/keyboard/TalkBack/VoiceOver; disposable setup and destructive-test agreement; capture limits and owner-only approval retained. New outcomes are NOT RUN, unmet prerequisites BLOCKED. |
| Evidence routing | RG-O5 and RG-M1–M6 links, intake states and exact source/build/artifact/install/configuration/tester/observation evidence contract; missing fields remain unknown/unassigned. Historical reports untouched. |

### Separate product finding

Source inspection found `Notice(showDemoLabel: true)` in Blend's Share details and sources despite the real runtime catalog; detail uses false. The addendum explicitly records this inconsistent fictional-data label and leaves affected provenance acceptance unresolved for separately scoped product review/fix. This is not a device-discovered defect, and no app code/test change was made. Routes remain documentable by distinguishing current rendered wording from the desired acceptance meaning; no missing source or irreconcilable route blocks the mapping itself.

## Validation and completion limits

Local documentation validation uses a temporary standard-library script, `python3 /tmp/check_d25_mapping.py`, not a repository deliverable: check all local Markdown targets and heading fragments in the three changed documents, trailing whitespace, C01–C10 coverage, referenced RG-O5/M1–M6 gates, bundle IDs/classifications/unknown values, and the exact three-file scope with only D25 changed in ROADMAP. `python3 /tmp/check_d25_mapping.py` passed: **60 local targets, 15 fragments, ten crosswalk rows, seven gate references, 54 runtime unknown-intensity records and four selected source records**, whitespace and exact three-file/D25-only scope. `git diff --check` passed. Manual self-review of the full addendum/report and roadmap diff confirmed coverage, expected-versus-observed distinctions, the separate source-label finding and every preserved gate. The actual commit and hosted checks belong in the PR/coordinator handoff rather than a self-referential hash here.

No local Flutter tests, app builds, generation, device enumeration/unlock/install/launch, signing, policy research/approval, account/store/console change or publication was performed. CI triggered by a documentation PR is automated engineering evidence only, not physical/store acceptance. No external review approval is inferred from self-review or absence of comments. D12–14, D16 and item #6 remain incomplete; all rights/brand, policy/contact/URLs, market/age/category, account/identity/signing, physical candidate/tester, final binary/listing/console and separate advertising/Pro gates remain unresolved.
