# 향료 데이터

## 현재 번들 — D22 이후

[런타임 도감](../assets/data/real_catalog.json)은 `parfica-notes-cc0-c88db557` 버전의 실제 향 노트 이름 54개이며 [프로바이더](../lib/data/providers.dart)가 로드합니다. 물리적 원료·천연 추출물·단일 분자의 공급처 규격이나 제조용 배합 데이터가 아닙니다. 별도 `assets/data/catalog.json`의 `fictional-demo-2` 가상 3종은 테스트용으로 계속 번들에 포함됩니다.

기존 [D22 출처 검토](D22_REPORT.md)는 `parfica/parfica-open-data`의 고정 커밋 `c88db557698607bfbfa52d9db20c6041a10c8906`에서 parfica가 작성한 `slug`, `name_en`, `group` 필드만 CC0 1.0 범위로 기록했습니다. Wikipedia 필드는 제외했습니다. 이는 새 사용권 승인이나 저장소·자산 전체의 배포 허가가 아닙니다. 저장소 라이선스·브랜드와 미해결 배포 권리는 소유자 검토가 필요합니다.

한국어 이름, 계열 표시·노트 위치 분류, 향 설명과 선택적 기분 인상은 자체 편집 콘텐츠입니다. 기분 인상은 주관적이며 치료·의학적 효능이 아닙니다. 54개 모두 CAS·상대 강도·휘발성 값은 null입니다. 양의 비율로 기여하는 항목의 강도 또는 계열 정보가 없으면 엔진은 향 계열 프로필을 제공하지 않으며 부분 프로필·임의 측정값을 만들지 않습니다. 노트별 비율은 분류별 배합 점유율이며 시간 변화·지속력 예측이 아닙니다.

## 초기 목표 및 향후 데이터 계획

초기 목표는 50종이었습니다. 추가 실제 데이터는 출처 및 사용권 확인 후에만 도입합니다.

### 초기 스키마 제안 — 현재 구현 계약 아님

Ingredient: id, nameKo, nameEn, cas(optional), type, familyWeights, relativeIntensity(nullable), volatilityClass(nullable), note, sourceRefs, license, dataVersion.
Accord: id, nameKo, nameEn, componentIds, relativeParts, sourceRefs, license.
천연 추출물/단일 분자/복합 어코드 구분. 향료 공급처별 차이 기록. CAS는 확인된 경우만.

### 향후 확보 계획

공개적으로 재사용 가능한 자료, 자체 작성 설명, 공개 배합 공식의 이용 조건 확인. 무단 크롤링/복제 금지. IFRA 정보는 검증 전 수치 제공 금지.
후보: 베르가못, 라벤더, 샌달우드 등. 앰버/로즈/우디/아쿠아틱/그린티/머스크 어코드. 실제 배합 데이터 미확보.

## D1–2 구현 — 당시 상태 (역사 기록)

`assets/data/catalog.json`에 가상 테스트 3종만 포함. 실제 자료·안전 한계 없음. SourceRecord와 데이터 버전은 `lib/domain/catalog.dart`에서 검증하며 미검토 실제 항목은 거부. 라이선스 미선정 상태를 그대로 표시. [메타데이터 및 출시 조건](D1_D2_REPORT.md).

## D5–7 fictional-demo-2 — 가상 fixture의 역사 기록

Sun/Petal의 상대 강도 1/2는 UI를 위한 임의 가상 수치이며 실측값이 아닙니다. Wood는 미확인 상태를 유지합니다. 출처 기록에 이 변경을 명시하며 CAS·휘발성·안전 한계·실제 향료 자료를 추가하지 않습니다.
