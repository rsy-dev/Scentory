# D5–7 catalog and blending

- Korean/English catalog search, family filters, ingredient details and unchanged source/license access; language toggle also localizes Material controls. Source records preserve original text with an English fixture explanation.
- Session-only Riverpod blend: add/remove/clear, slider and decimal numeric parts (0–100), automatic normalized shares, live deterministic family bars and fictional note shares. State survives navigation/language changes but is not saved across restarts.
- Invalid/nonfinite/out-of-range entries show an error and retain the last valid value. Empty/all-zero blends, missing intensity/family data and zero contributing intensity display unavailable states. Missing properties name the affected fixture. No partial family profile is shown.
- Every exploration screen identifies fictional data and limitations. Results retain catalog/engine versions and source/license records. Note bars describe blend shares, not evaporation or longevity; accord/time analysis are explicitly unavailable.
- `fictional-demo-2` has arbitrary UI-only Sun/Petal intensities 1/2; Wood stays unknown. CAS and volatility remain unknown. No real ingredients, citations, safety limits, or validated scent claims were introduced.
- Ads remain absent, including placeholders: audience evidence and preferences/consent/privacy/legal readiness do not justify an overview slot. Existing monetization gates still apply.

## Verification

Focused widgets cover bilingual search/filtering, numeric validation, missing/all-zero states, normalization, navigation/session retention and 320px layout at 200% text with accessible controls/bars. Existing catalog, engine and database tests remain in scope. Formatter, analyzer, full suite and Android/iOS simulator debug builds are required before the PR is marked ready; results are recorded in the PR.

## Remaining scope

D8–9 owns durable recipe CRUD; D10–11 owns persistent language/preferences and purchase experiments. Real ingredient rights, catalog expansion, real accord references, time model, privacy/legal metadata, audience decisions, store identifiers/signing and physical-device VoiceOver/TalkBack checks remain open. No store publishing is part of this change.
