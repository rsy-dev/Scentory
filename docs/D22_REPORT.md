# D22 — first real fragrance-note catalogue slice

Implemented from `main` after PR #22. The app now loads a separate 54-entry real note bundle; `assets/data/catalog.json` remains the three fictional samples used by existing tests. The existing catalog route and accessible route labels are unchanged.

## Data and provenance

The curated selection uses familiar English note names from `parfica/parfica-open-data` `data/notes.csv` at pinned commit `c88db557698607bfbfa52d9db20c6041a10c8906`. Only `slug`, `name_en`, and `group` are used, all parfica-authored CC0 1.0 fields per that commit's README and LICENSE. Wikipedia `wiki_title`, `wiki_summary`, and `wikipedia_url` are excluded. The provenance record identifies the exact source URL, fields, commit, license, exclusions, selection, and review date (`2026-12-05`); its verified/permitted status is limited to this provenance and reuse review.

Korean names, family display labels, note positions, aroma descriptions, and optional mood impressions are original editorial content. Mood tags are optional subjective associations, shown with small geometric icons and minimal copy. They are not ingredient-specific medical or therapeutic effects. The bilingual caveat says impressions vary between people.

## Limits

No CAS, measured intensity, volatility, safety limit, physical mixing guidance, formula, brand, commercial database content, or validated scent prediction was added. Family assignment and note position are editorial classifications. Real entries have unknown relative intensity, so the heuristic family profile remains unavailable where these entries contribute. This preserves the uncertainty boundary described in [ingredient research](design/ingredient-candidates.md): odor response depends on personal associations, and aromatherapy effects remain uncertain.

## Validation

Not run by request: no tests, formatter, analyzer, or local build. CI is expected to validate the PR.
