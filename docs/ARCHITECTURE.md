# 아키텍처 제안
Flutter + Dart, Drift/SQLite, Riverpod, go_router. WODLog와 기술 선택을 통일하되 코드 재사용 시 권리 확인.
- presentation: 화면 및 상태
- domain: Ingredient, Accord, Blend, ScentProfile, 순수 Dart 계산 엔진
- data: 번들 JSON 로딩, Drift 레시피 저장
- l10n: 한국어/영어
향료 데이터와 엔진을 분리하고 데이터 버전 기록. 오프라인 동작. 복잡한 추상화는 필요할 때만 도입.
테스트: 엔진 단위 테스트, 저장/복원, 주요 화면 위젯 테스트. D1–2 Android/iOS 프로젝트 구현. 도감은 버전 지정 번들 JSON, Drift v1은 레시피/구성 비율 골격. 상세 구현과 후속 경계: [D1–2 보고](D1_D2_REPORT.md).

D5–7: `BlendDraft` Riverpod Notifier는 세션 내 상대 비율을 유지하며 순수 Dart `estimateProfile`을 호출합니다. SQLite 저장은 D8–9 범위로 남습니다. `Language` inherited state와 Flutter SDK localizations로 한국어/영어 화면 및 기본 컨트롤을 전환합니다. 언어 설정도 세션 전용입니다. 외부 네트워크 서비스나 계정·광고 SDK는 없습니다.

D8–9: Drift v2는 레시피/정확한 상대 비율/향료별 출처 참조/카탈로그·엔진 버전과 컬렉션을 기기에 저장합니다. v1 레코드는 보존하고 미기록 메타데이터는 미확인으로 유지합니다. 저장·편집은 트랜잭션이며 컬렉션 삭제는 레시피를 미분류로 유지합니다. 현재 카탈로그와 호환되지 않는 레시피는 읽기 전용입니다. [저장 계약 및 검증](D8_D9_REPORT.md).

D10–11: Drift v3 adds app preferences with validated `ko`/`en`/`system` values (default and unsupported-language fallback: Korean). v1/v2 migration preserves recipes. Riverpod loads/persists selection; Flutter platform controls and in-app text share the resolved locale, including device-language changes. Original source/license strings and user-created names remain unchanged, while provenance status labels are localized. Settings discloses actual privacy/consent/Pro availability; no consent or purchase evidence is stored. Billing remains a documented future adapter boundary pending product/security/platform test gates. [Report](D10_D11_REPORT.md), [privacy draft](PRIVACY.md).
