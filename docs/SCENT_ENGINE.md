# 조향 엔진 설계 초안
실측 모델이 아닌 규칙 기반 휴리스틱.
1. 비음수 배합량 w를 합계로 나누어 정규화. 합계 0이면 분석 불가.
2. 향료별 향 계열 벡터 v와 상대 강도 s를 사용하여 sum(w*s*v)를 계산하고 정규화.
3. 시간 t에 대해 향료별 감쇠 계수 k를 적용하는 exp(-k*t) 모델을 검토. k는 검증 전 임의 수치를 실제 지속력으로 표시하지 않음.
4. 어코드의 정규화된 벡터와 코사인 유사도를 비교. 유사도는 향 동일성 확률이 아님.
5. 데이터 누락 시 미확인 표시. 입력과 데이터 버전이 동일하면 결과도 동일해야 함.
테스트: 빈 배합, 단일 향료, 스케일 불변성, 음수 거부, 누락 특성, 동일 벡터.
한계: 마스킹, 상승효과, 농도/용매, 피부 및 개인차 미반영. 안전한 제조 배합이나 지속시간 보장 금지.

## D3–4 implemented contract

`lib/domain/scent_engine.dart` is pure Dart and imports only Dart math and the domain catalog. `normalizeBlend` returns immutable fractions in sorted ID order; empty/all-zero input returns an empty map. Negative/nonfinite numbers, blank IDs and unknown catalog ingredient IDs are rejected (including unknown zero-part IDs). Zero-part known ingredients do not require properties or contribute provenance. Max scaling avoids overflow in normalization; ordinary floating-point rounding/underflow still applies at extreme dynamic ranges.

`estimateProfile` first normalizes each ingredient's family vector, then sums normalized parts × relative intensity × normalized family weight and normalizes the result. Intensity is scaled by the largest active intensity to avoid overflow. Missing intensity or an empty/all-zero family vector on any active ingredient makes the whole profile unavailable (`families == null`); `missingProperties` names the ingredient and fields. No default intensity or partial profile is invented. Empty blends and all-zero intensity also have no profile. Known zero intensity is permitted and contributes zero.

Results retain catalog version, engine version (`heuristic-v1`), contributing source references and a fictional-data flag; source/license records remain in the catalog without alteration. The D5–7 bundled fictional-demo-2 fixtures use explicitly arbitrary Sun/Petal intensities (1/2) for UI demonstrations; Wood retains unknown intensity and makes an active blend profile unavailable. Numerical tests use fictional properties only. No real ingredient or reference accord data is added.

`accordSimilarity` compares supplied nonnegative family vectors using cosine similarity over the union of family keys (absent dimensions are zero); empty/all-zero vectors return null, invalid vectors throw, and defined scores lie in [0, 1]. A score is geometric similarity of labels, not probability of matching smell or evidence of safety. Callers must retain reference-accord provenance and show the profile's limitations and missing data. D5–7 connects family profiles and normalized note shares to the UI; note shares are not a time model. Time decay, confidence scores and real accord ingestion remain unimplemented.
