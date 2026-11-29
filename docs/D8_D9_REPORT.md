# D8–9: Local recipes and collections

Recipes now persist in device-local Drift/SQLite storage. The Korean/English library supports recipe creation, reading, editing and confirmed deletion; collections support creation, renaming, filtering and confirmed deletion. A recipe belongs to at most one collection. Deleting a collection keeps its recipes unfiled. There is no account, backend or advertising SDK.

## Storage contract

- Schema v2 adds collections, optional recipe collection/engine version, and per-ingredient JSON source-reference IDs. The recipe's existing `dataVersion` identifies the catalog containing those references.
- Saves retain original Dart double relative-part values, including zero entries; normalized/rounded profile percentages are never persisted as ratios. The UI and repository require finite values in 0–100, known ingredient IDs, at least one positive entry, and a nonblank name of at most 120 characters. These are editor bounds, not ingredient safety limits.
- Recipe metadata and parts update in one transaction. Foreign keys cascade recipe deletion and unfile recipes when a collection is deleted.
- The v1 migration adds metadata and rebuilds only the parts table to allow zero values. Existing IDs, names, catalog versions, timestamps and ratios remain unchanged. Legacy engine versions/source references remain explicitly unknown rather than inferred.
- Recipes with unavailable catalog versions, unknown ingredient IDs or ratios outside the editor range remain readable and deletable; editing is disabled to avoid silently rewriting historical data. Catalog assets must receive a new data version when their content changes.
- Profiles remain deterministic heuristic estimates, not validated scent or safety predictions. The editor reuses `BlendDraft` and the pure Dart engine. Saved details expose raw ratios, catalog/engine version and stored provenance references; profiles are recalculated in the editor, not stored as scientific results.

## UX boundaries

Unsaved blends and language preference remain session-only. The Save action explicitly uses the last valid numeric input, consistent with live analysis. Edits are committed only through Save; deleting a recipe requires confirmation. There is no import/export, cloud backup or sync. Current catalog fixtures remain fictional until actual data rights are cleared. Ads remain deferred until UX and privacy/consent readiness gates are met.

## Verification

Storage tests cover v1 migration with retired ingredients, exact double round-trip across disk reopen, zero preservation, source references, CRUD, collection retention, transactional rollback, and invalid ratios/names. A bilingual widget flow covers collection creation, recipe save/edit/unfiling, disabled empty save, cancellation and confirmation of deletion. Existing engine/catalog/accessibility widget tests remain in the suite. See the PR for final analysis, test and Android/iOS build results.
