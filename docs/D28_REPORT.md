# D28 — source stability during local evidence collection

Status: **implemented; SDK-free contract tests passed**. This completes the bounded [D28 plan](D28_PLAN.md), not platform or release acceptance. Hosted CI and coordinator review belong to the exact PR revision and are reported separately in the PR handback.

## Checkpoint and scope

Implementation started on 2026-12-22 KST from clean HEAD and freshly fetched `origin/main` at `695f3bbea1737fd1367bc972a10a3f3995368ab2`, the merge of [PR #48](https://github.com/rsy-dev/Scentory/pull/48). The only open PR was [#29](https://github.com/rsy-dev/Scentory/pull/29), on its separate ad branch; it was not modified. The Orca worker registry showed this dispatch as the sole in-progress worker, with no overlapping runner owner. Main's D28 plan and SDK/data-flow contract had not changed.

Only [the runner](../tool/verify_release_readiness.sh), [its harness](../tool/test_verify_release_readiness.py), this report and the D28 [roadmap entry](ROADMAP.md) changed. No dependencies, generated files, app/catalog changes, policy decisions, devices, accounts, signing or store operations were involved. Host tools available: Git 2.54.0, Python 3.9.6, Bash 3.2.57, plus Flutter and Dart on PATH; the harness replaces platform commands with fixtures and does not execute either SDK.

## Recorded contract

The runner validates the repository and evidence destination before creating output, then captures initial HEAD and source identities. It uses a sorted, NUL-delimited Git inventory of tracked and non-ignored untracked paths. JSON stores byte-safe hexadecimal paths, explicit missing entries, filesystem permission modes, file-content SHA-256 values and symlink-target SHA-256 values without following the final symlink. Tracked files remain covered even if an ignore rule matches them. Unsupported source types and symlinked source ancestors fail capture instead of silently disappearing from the inventory.

The invocation must use a new directory. Existing destinations, repository ancestors, tracked-path overlap (including missing tracked files), Git metadata paths, symlink aliases and parent traversal are rejected. New custom non-ignored, relative, ignored and external evidence directories are supported. Only that exact directory and its descendants are excluded; similarly named sources remain covered. Capture rechecks output identity and tracked overlap so newly tracked files inside evidence cannot silently escape comparison.

`source-initial.json` and `source-final.json` retain local identities; `candidate.txt` and `candidate.patch` retain raw local candidate evidence. A restrictive umask limits newly created evidence permissions. These files can contain sensitive paths or patch contents and must remain local; this report and PR do not attach them. `source-stability.log` contains only whether HEAD changed and the number of changed source identities, or a generic comparison failure. Public check rows contain no source contents or link targets.

The EXIT finalizer records exactly one named `source-stability` result in `results.tsv`: PASS for equal identities, FAIL/nonzero for changes, or BLOCKED/nonzero when capture/comparison is unavailable. Initial/candidate capture failures stop checks and leave stability BLOCKED. An earlier check's first nonzero code is retained, including when instability or capture failure follows. Ordinary early exits and HUP/INT/TERM take the finalizer; independent checks retain their existing behavior. Missing Git/Python or unsafe output paths stop before capture/evidence creation, without claiming stability. If evidence storage becomes unwritable, recording itself fails nonzero and the result is still emitted to the terminal where possible.

## Validation and self-review

- `bash -n tool/verify_release_readiness.sh` — PASS.
- `python3 -m unittest discover -s tool -p 'test_*.py' -v` — 30 tests PASS using isolated temporary repositories; platform commands and artifacts are fixtures, not real SDK/build evidence.
- Local Markdown link checks for README and docs — PASS.
- `git diff --check` — PASS.
- Bash 3.2 compatibility — exercised with `/bin/bash` 3.2.57; no associative arrays, newer Bash expansions or GNU-only shell utilities added.

Cases cover unchanged clean/dirty trees; untracked and missing identities; tracked/untracked edit, addition, deletion and restoration; HEAD and executable-mode changes; symlink-target changes; ignored generated files; custom, relative, ignored and external evidence outputs; similarly named sources; ambiguous output rejection; initial/final/candidate capture failure; malformed comparison input; unavailable Python; unsupported filesystem types; unborn HEAD/non-repository; early directory-change failure; TERM finalization; and earlier failure-code preservation. Original prerequisite, command and Gradle failure tests remain in place. Self-review covered every explicit exit and the finalizer's capture/comparison branches.

## Limits and unchanged gates

This is a start/end comparison, not an atomic filesystem snapshot. It cannot detect a transient edit reverted before the final capture, guarantee identical bytes across all compiler reads, prevent concurrent changes after capture, or survive an uncatchable kill, host shutdown or destroyed evidence storage. A stable dirty tree is not a clean tree. It is not a tamper-resistant attestation, artifact-freshness audit, reproducible-binary proof, signature, safety prediction or release-readiness claim.

D15 historical results and D27/D16 records remain unchanged. All unresolved gates in the [release gate register](RELEASE_GATE_REGISTER.md) remain unresolved: owner/policy/identity/rights/candidate evidence and manual/final-binary acceptance still need their existing evidence. D12–14/D16 remain incomplete; #29 owns RG-F1/ad-consent work, and Pro/RG-F2 stays deferred. No owner-only evidence was invented or requested again.
