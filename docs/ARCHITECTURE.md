# 아키텍처 제안
Flutter + Dart, Drift/SQLite, Riverpod, go_router. WODLog와 기술 선택을 통일하되 코드 재사용 시 권리 확인.
- presentation: 화면 및 상태
- domain: Ingredient, Accord, Blend, ScentProfile, 순수 Dart 계산 엔진
- data: 번들 JSON 로딩, Drift 레시피 저장
- l10n: 한국어/영어
향료 데이터와 엔진을 분리하고 데이터 버전 기록. 오프라인 동작. 복잡한 추상화는 필요할 때만 도입.
테스트: 엔진 단위 테스트, 저장/복원, 주요 화면 위젯 테스트. D1–2 Android/iOS 프로젝트 구현. 도감은 버전 지정 번들 JSON, Drift v1은 레시피/구성 비율 골격. 상세 구현과 후속 경계: [D1–2 보고](D1_D2_REPORT.md).
