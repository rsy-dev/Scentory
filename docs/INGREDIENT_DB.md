# 향료 데이터
초기 목표 50종. 실제 데이터는 출처 및 사용권 확인 후 추가.
## 스키마 제안
Ingredient: id, nameKo, nameEn, cas(optional), type, familyWeights, relativeIntensity(nullable), volatilityClass(nullable), note, sourceRefs, license, dataVersion.
Accord: id, nameKo, nameEn, componentIds, relativeParts, sourceRefs, license.
천연 추출물/단일 분자/복합 어코드 구분. 향료 공급처별 차이 기록. CAS는 확인된 경우만.
## 확보 계획
공개적으로 재사용 가능한 자료, 자체 작성 설명, 공개 배합 공식의 이용 조건 확인. 무단 크롤링/복제 금지. IFRA 정보는 검증 전 수치 제공 금지.
후보: 베르가못, 라벤더, 샌달우드 등. 앰버/로즈/우디/아쿠아틱/그린티/머스크 어코드. 실제 배합 데이터 미확보.
