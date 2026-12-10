# Scentory

Virtual perfume blending and fragrance exploration for hobbyists.

향 노트를 가상으로 배합하고 분류별 비율을 탐색하는 로컬 우선 모바일 앱.

**Status:** Local-first Android/iOS app with a bilingual 54-note catalog, relative-part blending and local recipe/collection persistence. The runtime bundle contains real fragrance-note names, not physical raw-material specifications; three fictional fixtures remain separately bundled for tests. The deterministic heuristic engine cannot provide family profiles for current runtime blends because relative intensity is unknown. Store distribution remains blocked, and Scentory is a working name.

Korean names, classifications, descriptions and optional mood impressions are editorial; impressions are subjective, not efficacy claims. CAS, intensity and volatility remain unknown. Top/middle/base proportions describe blend shares, not scent evolution over time. See [catalog provenance and limits](docs/INGREDIENT_DB.md) and [D23 progress](docs/D23_REPORT.md).

## Documentation

- [제품 기획](docs/PRODUCT.md)
- [아키텍처](docs/ARCHITECTURE.md)
- [개발 로드맵](docs/ROADMAP.md)
- [UI/UX](docs/UI_UX.md)
- [조향 엔진](docs/SCENT_ENGINE.md)
- [향료 데이터](docs/INGREDIENT_DB.md)
- [수익화](docs/MONETIZATION.md)
- [개인정보 처리방침 초안](docs/PRIVACY.md)
- [D10–11 현지화 및 출시 준비](docs/D10_D11_REPORT.md)
- [D12–14 QA 및 스토어 준비](docs/STORE_READINESS.md)
- [결정 기록](docs/DECISIONS.md)
- [AI agent instructions](AGENTS.md)

## Development

Flutter/Dart, Drift/SQLite, Riverpod, go_router. No backend or AI API.

Validated SDK: Flutter 3.47.9 / Dart 3.13.7. Android and iOS targets only.

```sh
flutter pub get
dart run build_runner build
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter run
```

Drift generated code is intentionally ignored; run generation after checkout or schema changes.
Build locally with `flutter build apk --debug` or `flutter build ios --simulator --debug --no-codesign` (platform SDKs required).

See [D1–2 scope and monetization/release handoff](docs/D1_D2_REPORT.md).

## Limitations

Scent profiles are heuristic estimates, not validated predictions or safe manufacturing formulas. Ingredient data and usage rights must be verified before release.

## License

Not yet selected. Public visibility does not itself grant an open-source license.
