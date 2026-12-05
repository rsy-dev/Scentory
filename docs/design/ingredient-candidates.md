# Ingredient research candidates (unreviewed)

This is a working research artifact, not app catalog data. None of these entries is shipped in `assets/data/catalog.json`; names and concise scent-family labels below are original editorial descriptions for research triage. No CAS, strength, usage level, formula, safety limit, or ingredient-specific mood effect is asserted. Confirm identity, olfactive description, and redistribution rights before considering catalog ingestion. The app's `Catalog.parse` guard remains authoritative: real entries require verified source records with permitted reuse rights.

## Candidate palette

| Family | Candidate names |
| --- | --- |
| Citrus | Bergamot, sweet orange, lemon, grapefruit, mandarin, petitgrain |
| Herbal / aromatic | Lavender, rosemary, clary sage, peppermint, basil, thyme |
| Floral | Rose, jasmine, ylang-ylang, geranium, orange blossom, violet, iris, lily-of-the-valley accord |
| Green | Galbanum, cis-3-hexenol, violet leaf, blackcurrant bud accord, tea accord |
| Spice | Black pepper, cardamom, pink pepper, clove, cinnamon, ginger |
| Woods | Sandalwood, cedarwood, vetiver, patchouli, guaiac wood, cashmeran |
| Resins / balsamic | Frankincense, myrrh, benzoin, labdanum, elemi |
| Sweet | Vanilla, tonka accord, cocoa accord, honey accord |
| Modern aroma molecules | Iso E Super, hedione, ambroxan, linalool, coumarin, ethylene brassylate |

This broad list deliberately mixes natural-material candidates, individual aroma-molecule names, and clearly identified accords. Exact material identity and naming may depend on source and supplier; resolve that before making structured records. The list is a candidate palette, not a claim that each material has been validated or cleared for distribution.

## Research sources

- UNIDO, *A Manual on the Essential Oil Industry*: [natural materials teaching list](https://downloads.unido.org/ot/48/13/4813433/20001-_22328.PDF#page=104). Used as a research lead for familiar natural-material names; no text, dataset, or table is reproduced here.
- [MOH London raw materials guide](https://www.mohlondon.com/raw-materials-fragrance). Used as a secondary lead for material and olfactive vocabulary; no source prose is copied.
- [IFRA Standards overview](https://ifrafragrance.org/using-the-standards). Essential oils may contain restricted constituents; conformity certificates do not replace a full safety assessment. This document gives no use levels or manufacturing advice.

These links do not establish reuse rights for a Scentory ingredient dataset. Rights and provenance review is still required before any real ingredient enters the shipped catalog.

## Subjective mood language

Odor responses depend on pleasantness and personal associations; available evidence does not justify promising an ingredient-specific mood outcome. Avoid therapeutic or guaranteed-effect labels. If personal tags are added after product review, keep them explicitly subjective (for example, “맑게 / bright”, “포근하게 / cozy”, “차분한 느낌 / calm impression”) and pair them with: “느낌은 사람마다 다를 수 있어요. / Impressions vary from person to person.” These are optional personal impressions, not scent predictions or health claims.

Evidence context: [review of olfactory emotion and personal associations](https://www.frontiersin.org/journals/behavioral-neuroscience/articles/10.3389/fnbeh.2020.00035/full); [limonene study](https://pubmed.ncbi.nlm.nih.gov/26869973/) found no odor-specific mood lift, while pleasantness correlated with mood; [Australian Government aromatherapy evidence evaluation](https://www.health.gov.au/sites/default/files/2025-03/natural-therapies-review-2024-aromatherapy-evidence-evaluation.pdf) assessed overall emotional/mental-health evidence as very uncertain; [lavender inhalation meta-analysis](https://pubmed.ncbi.nlm.nih.gov/31743795/) reports potential benefit with heterogeneity in method and context. These findings do not validate ingredient-specific therapeutic effects for this app.

## Ingestion gate

For each real material, obtain a primary source record and explicit evidence of rights that permit the intended app redistribution, document identity and factual review, then use the existing catalog validator. Do not change `verificationStatus` or `rightsStatus` to pass the guard without that evidence. Until then, this research artifact remains separate from app assets.
