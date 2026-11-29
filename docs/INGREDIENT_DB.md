# 향료 데이터
초기 목표 50종. 실제 데이터는 출처 및 사용권 확인 후 추가.
## 스키마 제안
Ingredient: id, nameKo, nameEn, cas(optional), type, familyWeights, relativeIntensity(nullable), volatilityClass(nullable), note, sourceRefs, license, dataVersion.
Accord: id, nameKo, nameEn, componentIds, relativeParts, sourceRefs, license.
천연 추출물/단일 분자/복합 어코드 구분. 향료 공급처별 차이 기록. CAS는 확인된 경우만.
## 확보 계획
공개적으로 재사용 가능한 자료, 자체 작성 설명, 공개 배합 공식의 이용 조건 확인. 무단 크롤링/복제 금지. IFRA 정보는 검증 전 수치 제공 금지.
후보: 베르가못, 라벤더, 샌달우드 등. 앰버/로즈/우디/아쿠아틱/그린티/머스크 어코드. 실제 배합 데이터 미확보.

## D1–2 구현
`assets/data/catalog.json`에 가상 테스트 3종만 포함. 실제 자료·안전 한계 없음. SourceRecord와 데이터 버전은 `lib/domain/catalog.dart`에서 검증하며 미검토 실제 항목은 거부. 라이선스 미선정 상태를 그대로 표시. [메타데이터 및 출시 조건](D1_D2_REPORT.md).

## D5–7 fictional-demo-2
Sun/Petal의 상대 강도 1/2는 UI를 위한 임의 가상 수치이며 실측값이 아닙니다. Wood는 미확인 상태를 유지합니다. 출처 기록에 이 변경을 명시하며 CAS·휘발성·안전 한계·실제 향료 자료를 추가하지 않습니다.
