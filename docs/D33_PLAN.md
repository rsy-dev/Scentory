# D33 — iOS inspected-bundle regeneration evidence

Status: **plan prepared; implementation NOT RUN**. One bounded runner stage addressing the unresolved iOS stale-output risk in [D32](D32_REPORT.md#limits-and-remaining-gates). Planning does not establish artifact freshness or release readiness.

## Checkpoint and scope

Inspected 2026-12-28 KST: clean HEAD and freshly fetched `origin/main` equal `3becf4d04ee071e3a82b1c8f81b4578d9f16e9ee`, merged [PR #57](https://github.com/rsy-dev/Scentory/pull/57). [ROADMAP](ROADMAP.md) ends at completed D32; no D33 is defined. The only open PR is separate Draft [#29](https://github.com/rsy-dev/Scentory/pull/29). Coordinator message `msg_2ee3b9df7cb8` confirms `ctx_ec1a9d9918aa` as the sole known D33 planning assignment: older D31/D32 assignment records are not D33 work, and their unverifiable terminals/workspaces must not be resumed or modified. Recheck main, open PRs and ownership before implementation and publication.

The [runner](../tool/verify_release_readiness.sh) currently permits a successful no-op iOS build to inspect a pre-existing `build/ios/iphonesimulator/Runner.app`. Its inspector reads `Info.plist`, inventories all regular bundle files and parses every discovered `PrivacyInfo.xcprivacy`. Removing only the top-level plist would leave nested stale files eligible for inventory. Select exactly this generated bundle tree as the invalidation boundary; preserve sibling bundles, caches, Android outputs and evidence. This extends the bounded regeneration approach in [D32's plan](D32_PLAN.md), without claiming compilation from the candidate, cache correctness, hermetic builds or signed provenance.

## Proposed contract

1. Only after the existing Darwin/Xcode/simulator SDK gates succeed and `ready == 0`, record `ios-artifact-preparation` immediately before the unchanged `flutter build ios --simulator --debug --no-codesign --no-pub` command. Preserve independent probes, Android behavior, first-error precedence and the EXIT/source-stability finalizer.
2. Before removing anything, validate the fixed bundle path, every existing ancestor and the entire existing bundle tree without following links. Require physical-root containment, ignored generated output, ordinary directories and regular files only. Reject symlinks (including dangling ones), special files, a non-directory bundle, tracked-path overlaps, Git metadata overlaps and evidence-directory overlaps. Validate all descendants as well as the root; a traversal/read failure cannot permit partial prevalidation success. Missing bundle/parents are valid. Do not accept configurable deletion paths or broaden to `build/ios`, caches or source directories.
3. Remove only the prevalidated regular files and then empty directories bottom-up inside that bundle, including the bundle root; do not follow links or use an unrestricted recursive cleanup. Verify link-aware absence of the whole bundle before build admission. Record the fixed relative path and absence result in the existing command/log evidence convention. A removal failure can leave a partially removed bundle: fail closed, do not restore old bytes or continue, and report that cleanup is not atomic. No concurrency or adversarial-filesystem guarantee is claimed; exclusive non-adversarial workspace access is required.
4. Preparation records `PASS 0`, unsafe paths/traversal/removal/absence-verification failures record `FAIL 1`, and unavailable prerequisites record `BLOCKED 127`, with distinct diagnostics. Nonzero preparation suppresses iOS build/inspection and records exactly one `ios-artifacts BLOCKED <preparation code>` row. Extend the existing preparation-specific status handling narrowly; do not change unrelated `run` statuses. Preserve the first nonzero overall code.
5. Successful preparation admits the existing build and inspector. A successful no-op fails inspection because the bundle is absent; missing required plist/keys or privacy manifests and malformed/unreadable files still fail. Byte-identical regenerated files are permitted; no timestamp or changed-hash criterion. A failed iOS build retains its exact FAIL code and existing `ios-artifacts BLOCKED 127` behavior. Existing setup/toolchain failures suppress preparation and preserve their current rows and untouched bundle bytes.

The bounded claim is that the previously inspected bundle was absent before a successful build and the existing inspector subsequently accepted regenerated files. The inspector does not verify a complete executable app; a partial bundle that satisfies its current fields/manifests can still pass. Do not label this whole-app freshness, valid simulator installation, native privacy verification, physical-device acceptance or a signed-archive audit. Post-build inspector expansion is excluded.

## Deterministic acceptance

Use the existing [Python harness](../tool/test_verify_release_readiness.py): temporary Git repositories, fictional bytes, standard-library Python, closed PATH stubs, cleared `JAVA_HOME`, Bash 3.2 compatibility and automatic cleanup. No host Flutter/Dart, Java, Gradle, Xcode, network, signing or devices execute. Adapt the exact iOS build stub to assert bundle absence and then create outputs at build time; move inspector-negative mutations to that stub. Preserve all 69 existing method identities and meaningful assertions, documenting fixture changes rather than weakening checks. D31 blocked controls must still preserve old bundle bytes; D32 controls must continue to establish Android's existing contract.

| Case | Required evidence |
| --- | --- |
| Success and identical bytes | Old nested bundle removed; absent at exact build entry; stub recreates valid files, including an identical-byte control; preparation/build/inspection PASS and expected inventory. Unrelated sibling, Android and evidence sentinels unchanged. |
| No-op and incomplete output | Successful no-op with a pre-existing valid bundle fails inspection; separate missing-info and missing-privacy cases fail after build PASS. Include a nested old privacy file to prove it cannot fill a new output's missing declaration. |
| Initially absent | Missing bundle and missing parents permit a writing build; successful no-op still fails inspection. |
| Unsafe paths | Ancestor/root/nested and dangling symlinks, special files, non-directory root/ancestors, tracked ancestors/descendants, unignored output, relocated Git metadata and evidence overlap each reject before deletion; targets/referents unchanged, no build or inspection. |
| I/O and unavailable prerequisites | Deterministically inject traversal, unlink, directory removal and absence-verification failures plus unavailable prerequisite; assert exact FAIL/BLOCKED codes, diagnostics and suppression. Record partial removal where applicable, without relying on host permissions. |
| Gates and precedence | Setup failure and all four D31 toolchain failures leave old bundle unchanged and omit preparation/build/inspection. Earlier format 23 stays overall 23 through preparation/no-op failure; failed iOS build 43 still suppresses inspection. Android failure does not suppress otherwise eligible iOS work. |
| Repeat invocation | First invocation regenerates valid outputs; second, with a new evidence directory, performs a successful no-op and fails inspection. Earlier evidence unchanged; no artifact/evidence reuse can yield false PASS. |

For each new case assert exact rows/overall exit, relevant command/log presence or absence, ordered invocation markers and exactly one source-stability result. Count methods separately from fixture executions. Preserve existing malformed plist, missing-key, unreadability and inventory assertions. Synthetic success is not actual platform-build evidence.

## Execution and validation

This planning change modifies only `docs/D33_PLAN.md` and D33's entry in `docs/ROADMAP.md`. After plan review/merge, the owner's standing one-stage direction permits implementation from then-current main, limited to:

- `tool/verify_release_readiness.sh` — fixed iOS bundle preparation and narrow gating/status integration.
- `tool/test_verify_release_readiness.py` — targeted acceptance cases and necessary existing iOS fixture adaptations.
- New `docs/D33_REPORT.md` — exact candidate, actual results, adaptations, review and limitations.
- `docs/ROADMAP.md` — D33 status/evidence only.

Order: verify ownership/main and baseline; add failing no-op regression and writing control; implement safe preparation; complete acceptance matrix and regression suite; self-review and record exact evidence. Do not rewrite historical reports or this merged plan to conceal deviations. If safe full-tree invalidation conflicts with actual bundle structure or the existing build contract, stop with a minimal reproduction and re-scope rather than broadening deletion or adding flags.

Implementation validation: `bash -n tool/verify_release_readiness.sh`, focused new tests, `python3 -m unittest discover -s tool -p 'test_*.py' -v`, local Markdown links/anchors and `git diff --check`. No SDK install, generated files, dependency or CI changes. Required completion evidence is preserved coverage plus all specified cases, exact permitted scope, self-review, final pushed-head and PR merge-ref CI results and resolved review feedback. No merge or release authorization is implied.

Planning validation is limited to contract self-review, local links/anchors, whitespace and the exact two-file diff; implementation/tests/platform builds are NOT RUN here. Open a non-draft planning PR and report exact head, separate push/PR CI and review state, then hand back without merging.

## Remaining gates and stop conditions

[Release register](RELEASE_GATE_REGISTER.md) RG-O1–O5 / RG-M1–M6 and D12–14/D16 remain OPEN/BLOCKED: owner/contact/policy, launch markets, truthful age/Kids category, rights/brand, accounts/signing, traceable candidate/device/tester and final-binary/native evidence. Item #6 still needs owner-approved D26 consent evidence, exact SDK outcome mapping, public Korean/English privacy URLs and ATT review. No owner answers, reviewers or approvals are invented.

Draft #29 remains untouched with RG-F1 purpose/refusal/withdrawal mapping, native/device QA and Android ads-off release-build guard unresolved; real banners remain blocked there. RG-F2/Pro stays deferred. Preserve free/ad-free/payment-free main, all ages including children, local-first Flutter/Dart, no server/login/AI API, deterministic pure Dart engine, 54-note catalog and three separate fictional fixtures with existing provenance. No new fragrance data, citations, safety limits, licenses or scent/safety/manufacturing/efficacy claims.

Stop affected work if ownership overlaps, main changes invalidate scope, #29 merges or SDK/data flow changes, required acceptance fails, host tools escape isolation, source unexpectedly mutates or changes outside the permitted files are needed. A future cleanup run also stops if exclusive generated-output access cannot be established. Credentials, policy/rights decisions, app/SDK edits, physical-device work, signing, store/ads consoles, external deployment and release are excluded.
