# 개발 로드맵
D1–14는 초기 목표이며 출시 일정이 아닙니다. D15부터 한 단계씩 진행하며, 데이터 사용권·외부 증빙·심사에 따라 출시 일정은 미정입니다.
- [x] D1–2: Flutter 초기화, 데이터 스키마 및 출처 구조, 명시적 가상 샘플과 첫 도감 슬라이스
  - 실제 향료 출처/사용권 확보는 미완료이며 출시 차단 조건. [구현 범위](D1_D2_REPORT.md)
- [x] D3–4: 비율 정규화, 향 프로필, 어코드 유사도, 단위 테스트
  - 순수 Dart 엔진/가상 수치 테스트 완료; 실제 향료/어코드 데이터 및 UI 연결은 미포함. [계약과 한계](SCENT_ENGINE.md), [광고/Pro 권고와 게이트](MONETIZATION.md)
- [x] D5–7: 한국어/영어 도감·검색·배합 UI, 가상 노트 및 휴리스틱 프로필 시각화
  - 세션 전용 배합, 접근성 입력, 데이터 부족 상태와 출처 표시. [구현 및 검증](D5_D7_REPORT.md)
- [x] D8–9: 레시피 CRUD, 컬렉션
  - 기기 내 Drift 저장, v1→v2 보존 마이그레이션, 정확한 상대 비율/버전/출처 참조, 한국어/영어 삭제 확인. [계약과 검증](D8_D9_REPORT.md)
- [x] D10–11: 다국어, 결제 실험 준비
  - 언어 설정 영속화/기기 언어, 개인정보·동의·Pro 상태 안내, 실제 SDK 기준 개인정보 초안 및 결제 설계 게이트. 결제/광고 SDK 활성화 없음. [구현 및 검증](D10_D11_REPORT.md)
- [ ] D12–14: 테스트, 개인정보/안전 안내, 스토어 제출
  - QA/가상 탐색 안내 및 [스토어 준비](STORE_READINESS.md) 구현. 계정·법적 문구·사용권·실기기 검증·스토어 신고/제출은 차단 상태이며 완료로 표시하지 않습니다. [검증 보고](D12_D14_REPORT.md)
- [x] D15: 자격 증명 없이 재현 가능한 출시 증빙 패키지
  - 순서: 기준 커밋/차단 조건 고정 → 로컬 QA·아티팩트 점검 도구 → 증빙/실기기 체크시트 → 자체 검토. [범위·완료 기준·외부 차단 조건](D15_PLAN.md)
  - 무료·광고 없음·결제 없음 및 전 연령(어린이 포함)을 유지합니다. AdMob/Pro는 별도 미승인 가설이며 테스트 광고는 수익이 아닙니다.
  - 로컬 도구·검증·실기기 인계 체크시트 완료. [현재 증빙](D15_REPORT.md) D15 로컬 증빙 완료와 D12–14 스토어 제출 완료는 별개입니다.

- D16: Orca item #6의 실기기 검증은 차단 상태입니다. 2026-12-05 iPhone 15 Pro의 설치 앱을 확인했으나 기기 잠금으로 실행이 거부됐고, 설치 빌드의 병합 후보 출처 및 물리 Android 기기가 확인되지 않았습니다. 핵심 흐름·VoiceOver 실기기 검증은 수행되지 않았습니다. 병합 main의 로컬 테스트 82개·빌드 검증은 통과했습니다. [실제 증빙·차단 조건](D16_REPORT.md), [실행 계획·완료 기준](D16_PLAN.md). 출시 승인이나 D16 완료를 뜻하지 않습니다.
- [x] D17: 저장된 레시피의 장식용 병 색상 — 구현 및 자동 검증 완료
  - 기존 제품/UX 문서의 항목 하나를 완료: 선택적 색상 저장·보존 마이그레이션·한국어/영어 접근성. [근거·범위·완료 기준·정책 검토](D17_PLAN.md)
  - D16 차단 상태를 유지하며 사용자 승인으로 독립적인 구현을 진행했습니다. [구현·검증 보고](D17_REPORT.md) 무료·광고 없음·결제 없음 유지; D16 및 스토어 출시 차단 조건을 해소하지 않습니다.

- [x] D18: 기존 가상 노트 값으로 도감 필터 확장
  - 범위: 번들에 이미 있는 노트(탑/미들/베이스) 단일 선택을 기존 한국어/영어 이름 검색 및 계열 필터와 AND로 결합합니다. 필터는 화면 메모리에만 유지하고 전체 초기화로 검색어·계열·노트를 함께 지웁니다.
  - 완료 기준: 전체/각 노트 선택·해제, 검색+계열+노트 교집합, 0건 안내·건수 갱신·초기화, 언어 변경 시 선택 유지, 원래 순서 및 출처 상세 접근을 자동 검증합니다.
  - 접근성 완료 기준: 두 언어의 그룹/선택 레이블과 선택 상태, 결과 live region, 터치 크기·레이블 검사 및 320px/2배 글꼴에서 줄바꿈·스크롤·초기화를 검증합니다. TalkBack/VoiceOver 실기기 검증은 D16에 남습니다.
  - 검증: 전체 Flutter 테스트 48개, 정적 분석 및 포맷 검사 통과. 두 언어 선택 상태/터치 타깃, 320px/2배 글꼴, HTTP 차단 중 노트 필터/출처 접근 회귀 검증 포함.
  - 경계: 새 향료·측정값·안전/제조/효능 주장·영속 설정·의존성·SDK를 추가하지 않습니다. 기존 가상 데이터/출처와 오프라인 동작을 보존합니다. 무료·광고 없음·결제 없음, 전 연령(어린이 포함), D16 및 [스토어/동의 게이트](STORE_READINESS.md), [후속 수익화 게이트](MONETIZATION.md)를 유지합니다.

- [x] D19: 배합 전체 비우기 전 확인 — 구현 및 자동 검증 완료
  - 기존 조향 실험실의 `배합 비우기`에 한국어/영어 확인을 추가하여 한 번의 탭으로 세션 배합이 사라지는 것을 방지합니다. 취소/닫기는 입력을 보존하고 명시적 확인만 현재 배합을 비웁니다.
  - [근거·범위·완료 기준](D19_PLAN.md), [구현·검증 보고](D19_REPORT.md). 취소/외부 탭/뒤로 가기 시 원본 비율과 잘못된 입력 텍스트를 보존하며 저장 중 비우기를 비활성화합니다. 전체 테스트 56개 및 최종 추가 검증 8개 통과; 실기기·출시 승인과는 별개입니다.
  - 저장된 레시피·색상·출처·버전, 순수 Dart 엔진, 가상 데이터, 무료·광고 없음·결제 없음 및 전 연령(어린이 포함)을 유지합니다. D16 실기기 검증과 기존 출시 게이트는 계속 차단 상태입니다.

- [x] D20: 가상 노트별 구성 향료와 전체 배합 비율 표시 — 구현 및 로컬 자동 검증 완료
  - 기존 노트 비율 막대 아래에 해당 향료와 전체 배합 기준 정규화 비율을 표시합니다. 새 데이터·감쇠 계수·시간/강도 추정 없이 기존 값의 구성을 설명합니다. [근거·범위·완료 기준·게이트](D20_PLAN.md), [구현·검증 보고](D20_REPORT.md). 전체 테스트 64개 및 최종 집중 검증 8개 통과, Android 디버그 후보 빌드 완료; [PR #15](https://github.com/rsy-dev/Scentory/pull/15)의 최종 push/PR CI 통과 후 병합됐으며 실기기·출시 게이트는 유지됩니다.
  - 한국어/영어, 반올림 안내, 빈/0 비율·특성 누락·입력 오류 상태, 접근성 및 오프라인 회귀 검증을 완료했습니다. 순수 Dart 엔진·출처·저장 데이터는 유지합니다.
  - 병합된 계획의 단일 범위 구현과 PR 검토/병합을 완료했습니다. D16 실기기, 사용권·정책·계정/서명·스토어 게이트는 차단 상태이며 무료·광고 없음·결제 없음 및 전 연령(어린이 포함)을 유지합니다.

- [x] D21: 저장된 레시피 편집 진입 시 현재 배합 교체 확인 — 구현 및 로컬 자동 검증 완료
  - 현재 배합이 비어 있지 않고 저장된 레시피의 원본 상대 비율과 다르면 한국어/영어 확인 후에만 교체하고 편집 화면으로 이동합니다. 취소·닫기는 현재 배합과 저장 데이터를 보존합니다. 빈 배합 또는 키/원본 비율이 동일한 배합은 기존처럼 바로 편집합니다.
  - [근거·순서별 완료 기준·의존성·외부 게이트](D21_PLAN.md). 정확한 0/소수 비율 보존, 반복 탭 방지, 읽기 전용 경계, 접근성·오프라인 회귀를 검증했습니다. [구현·검증 보고](D21_REPORT.md): 집중 테스트 18개 및 전체 82개, 분석·포맷 검사, Android 디버그 후보 빌드 통과. PR 검토/병합은 별도이며 실기기·출시 완료를 뜻하지 않습니다.
  - D16은 설치 가능한 iOS 빌드와 실기기 접근 제공 전까지 실행 불가입니다. 무료·광고 없음·결제 없음, 전 연령(어린이 포함), 사용권·정책·계정/서명·스토어 게이트를 유지하며 출시 준비 완료를 뜻하지 않습니다.

- [x] D22: 첫 실제 향 노트 도감 슬라이스 — 병합 완료
  - [PR #23](https://github.com/rsy-dev/Scentory/pull/23)의 54개 노트 번들과 제한된 CC0 필드 출처 검토, 원본 편집 설명을 반영했습니다. 가상 테스트 3종은 별도 유지하며 실측 강도·CAS·휘발성·안전 한계는 추가하지 않았습니다. [범위와 정확한 커밋별 검증](D22_REPORT.md).
  - 현재 main에는 [PR #31](https://github.com/rsy-dev/Scentory/pull/31)의 런처 아트워크와 [PR #32](https://github.com/rsy-dev/Scentory/pull/32)의 홈 작업대 변경도 병합됐습니다. 이 병합들은 D16 실기기 검증이나 스토어 승인을 뜻하지 않습니다.

- [x] D23: 현재 도감 기준 문서 정합성 정리 — 1–4차 문서 검토·검증 완료, PR #37 병합 완료 ([근거 기록](D23_REPORT.md))
  - 최신 main의 실제 54개 노트와 가상 테스트 자료를 구분하고, README·제품/구조/UX·데이터·개인정보 초안·스토어 준비 문서의 현재 설명과 검토 경로를 맞추는 단일 문서 단계입니다. [범위·순서별 완료 기준·의존성·차단 조건](D23_PLAN.md).
  - 앱 코드·데이터·SDK·출시 작업은 제외합니다. 완료 후에도 D12–14/D16 및 소유자 정책·권리·계정/서명 게이트는 유지됩니다. 광고/UMP [PR #29](https://github.com/rsy-dev/Scentory/pull/29)는 QA·개인정보·정책 게이트가 남은 별도 열린 Draft이며 이 단계에서 수정하지 않습니다.

- [x] D24: 출시 게이트별 증빙 접수·검토 등록부 — 문서 실행 완료, 출시 게이트 미해결
  - [범위·완료 기준·의존성·소유자 입력·중단 조건](D24_PLAN.md). 기존 스토어 질문 5개와 수동 검증 영역 6개를 증빙·후보 커밋·담당 역할·미지정 담당자·검토 기준·재검토 조건으로 연결하는 단일 문서 단계입니다. 기존 절차를 복제하거나 소유자 답변을 대신 결정하지 않습니다.
  - [출시 게이트 등록부](RELEASE_GATE_REGISTER.md)와 [D24 실행·검증 결과](D24_REPORT.md): 소유자 질문 5개·수동 검증 영역 6개·별도 광고/Pro 게이트를 연결하고 링크/공백 및 후보 구분을 검토했습니다. 담당자는 모두 소유자 확인 전 미지정이며 누락 증빙과 승인은 미해결입니다. D24 완료는 등록부 문서 작업만 의미하며 게이트 통과가 아닙니다.
  - 사용권/브랜드·정책/연락처·시장/연령·계정/서명·실기기/최종 바이너리 증빙은 소유자 입력에 의존합니다. D12–14/D16은 미완료이며 무료·광고 없음·결제 없음, 어린이 포함 대상을 유지합니다. 별도 Draft #29 변경·병합·광고 활성화는 제외하고, 병합 또는 데이터 흐름 변경 시 해당 문서 작업을 중단해 재범위를 확인합니다. 코드·데이터·정책 승인·기기 작업·게시/출시는 포함하지 않습니다.

- [x] D25: 현재 도감 기준 D16 실기기 검증 절차 매핑 — 문서 실행 완료, 실기기 검증 미실행
  - [계획](D25_PLAN.md)에 따라 [D16 현재 도감 절차 인계](D16_CURRENT_CATALOG_HANDOFF.md)와 [실행·검증 보고](D25_REPORT.md)를 추가했습니다. D16의 10개 수동 행·계획 순서 1–7·스토어 수동 영역 6개를 현재 54개 노트와 홈/배합/레시피 진입 흐름에 연결했으며 과거 차단 기록은 유지합니다.
  - 모든 새 실기기 결과는 NOT RUN이며 기기/후보/테스터 전제는 BLOCKED입니다. Blend의 가상 데이터 레이블 불일치는 별도 제품 검토 사항으로 기록했고 수정·통과를 주장하지 않습니다. D12–14/D16, 소유자·출시·수익화 게이트는 미해결이며 별도 Draft #29는 변경하지 않았습니다.

- [ ] D26: 기존 PR #29 광고 eligibility·동의 게이트 검증 — 제한된 구현은 광고 브랜치 병합, 승인 게이트 미해결
  - [단일 단계 계획·공식 정책 검토·완료 기준·소유자 게이트](D26_PLAN.md). 2026-12-14 기준 무료 MVP AdMob와 선택적 Pro를 비교하고, 기존 Draft #29의 컨트롤러/설정·홈 연결에 대한 실패 시 광고 차단 검증 및 필요한 최소 수정만 후속 개발 범위로 정의합니다. 중복 SDK 구현이나 Pro 구현은 포함하지 않습니다.
  - 2026-12-22 확인: #45의 제한된 구현은 `feature/issue-28-admob`의 `51d3f3052e02a0a9df4bd144b9b7469593c14bda`에 병합됐습니다([고정 실행 보고](https://github.com/rsy-dev/Scentory/blob/51d3f3052e02a0a9df4bd144b9b7469593c14bda/docs/D26_REPORT.md)). #29는 OPEN/Draft이며 UMP 목적·거절 매핑, 네이티브/실기기 QA와 Android 광고-off release 빌드 가드는 미해결입니다. 실제 어댑터는 모든 배너를 차단하고 Pro는 보류합니다. 현재 main은 무료·광고 없음·결제 없음 및 전 연령(어린이 포함)을 유지합니다. 광고 브랜치 병합은 #29 병합·광고 활성화·출시 승인이 아닙니다. D16은 Xcode 서명/계정 프로비저닝·기기/후보/테스터 증빙에 차단되어 있으며 D12–14와 소유자·정책·사용권·스토어 게이트도 미해결입니다.

- [x] D27: PR #43 이후 D16 출처 안내 검증 인계 정합성 — 문서 실행 완료, 실기기 검증 미실행
  - [근거·단일 범위·완료 기준·차단 조건](D27_PLAN.md). D25 인계의 과거 가상 데이터 레이블 결함 안내를 이미 병합된 #43 수정과 연결하고, 향후 실기기 기대 결과를 바로잡았습니다([실행 보고](D27_REPORT.md), [수정 인계](D16_CURRENT_CATALOG_HANDOFF.md#historical-source-discrepancy-and-d27-correction)). 2026-12-22 main `2930fe32ff857f0bc1f4cb3389037c7d47852945`의 두 호출과 플래그를 확인했으며 소스 레이블 불일치만 해당 리비전에서 종결합니다. D26 구현은 #45를 통해 광고 브랜치에 병합됐으며 main의 광고 도입이나 #29 병합을 뜻하지 않습니다.
  - 기존 D16 절차·과거 결과를 보존하며 모든 실기기 결과는 NOT RUN, 후보/기기/테스터 전제는 BLOCKED로 유지합니다. 별도 Draft #29 수정·병합, 새 제품 구현·데이터·정책 판단·서명·기기 작업·출시는 제외합니다. 소유자 입력과 D12–14/D16 및 출시 게이트는 미해결입니다.

- [x] D28: 로컬 증빙 수집 중 소스 변경 감지 — 구현 및 SDK 없는 격리 테스트 완료
  - [계획](D28_PLAN.md) · [구현·검증·한계](D28_REPORT.md). 시작/종료 HEAD와 소스 경로·내용·존재·모드·링크 식별자를 비교하고 source-stability 결과를 기록합니다. 변경은 FAIL, 캡처·비교 불가는 BLOCKED이며 기존 첫 실패 코드를 보존합니다. 플랫폼 빌드·기기·출시 승인을 의미하지 않습니다.
  - 도구 단계만 완료했으며 앱·데이터·광고/동의 구현은 제외합니다. D12–14/D16, 소유자·사용권·정책·기기·서명·스토어 게이트는 미해결이고 Draft #29는 수정·병합하지 않습니다. 소스 비교는 실기기 통과나 빌드/출시 인증이 아닙니다.

- [x] D29: 로컬 산출물 검사 실패 경로 회귀 검증 — 구현 및 SDK 없는 격리 테스트 완료
  - [계획](D29_PLAN.md) · [실행·검증·한계](D29_REPORT.md). 기존 Android/iOS 산출물 검사의 누락·손상·읽기 실패·필드/권한 오류, 빌드 실패 후 기존 산출물 검사 차단 및 첫 실패 코드 보존을 가상 파일·명령 stub으로 검증했습니다. 기존 30개를 포함한 45개 테스트 통과; 추가 15개 메서드는 26개 fixture 실행을 포함합니다.
  - Python 테스트·보고·이 항목만 변경했으며 runner·앱·데이터·SDK는 그대로입니다. 실제 빌드의 신선도·실기기·출시 승인을 뜻하지 않습니다. D12–14/D16, 소유자·사용권·정책·기기·서명·스토어 게이트와 별도 Draft #29의 광고/동의 게이트는 미해결이며 병합·게시·출시는 승인하지 않습니다.

- [x] D30: 의존성 설치·코드 생성 실패 경로 회귀 검증 — 구현 및 SDK 없는 격리 테스트 완료
  - [계획](D30_PLAN.md) · [실행·검증·한계](D30_REPORT.md). 의존성 설치/코드 생성 실패 후 후속 검사·빌드·산출물 검사 억제, BLOCKED 127, 독립 probe 실행 및 첫 실패 코드 보존을 검증했습니다. 기존 45개를 포함한 47개 테스트 통과; 추가 2개 메서드는 4개 fixture 실행을 포함합니다.
  - Python 테스트·보고·이 항목만 변경했으며 runner·앱·데이터·SDK는 그대로입니다. 산출물 신선도·실기기·출시 승인을 뜻하지 않습니다. D12–14/D16, 소유자·사용권·정책·시장/연령·계정/서명·기기·스토어 게이트 및 별도 Draft #29의 광고/동의 게이트는 미해결이며 병합·게시·출시는 포함하지 않습니다.

- [x] D31: iOS 도구체인 게이트 회귀 검증 — 구현 완료, SDK 없는 격리 검증
  - [근거·단일 범위·완료 기준·중단 조건](D31_PLAN.md). 비-Darwin·Xcode 명령 부재·Xcode 버전 실패·simulator SDK probe 실패의 iOS 빌드/검사 억제와 첫 실패 코드 보존을 검증했습니다([실행·검증·한계](D31_REPORT.md)). 추가 5개 메서드는 8개 실패 fixture 실행과 성공 Darwin control 1개를 포함하며 기존 47개 메서드를 보존합니다. runner 변경 없이 기존 계약만 검증합니다.
  - 성공한 no-op 빌드 뒤 기존 산출물 검사는 현재 허용되므로 테스트만으로 산출물 신선도를 보장할 수 없습니다. 해당 위험은 미해결로 남기며 D12–14/D16·소유자/출시/광고 게이트 및 별도 Draft #29를 유지합니다. 앱·데이터·SDK·정책 판단·기기·서명·스토어 작업은 제외합니다.

- [x] D32: Android 산출물 재생성 증빙 — 구현 완료, SDK 없는 격리 검증
  - [계획](D32_PLAN.md) · [실행·검증·한계](D32_REPORT.md). 빌드 전 검사 대상 APK와 release 병합 manifest 두 파일의 경로를 모두 검증하고 안전하게 제거·부재 확인한 뒤, 성공한 빌드가 다시 만든 산출물만 기존 검사로 연결합니다. 성공한 no-op·부분 재생성·경로 안전성·실패 코드 보존을 가상 파일과 명령 stub으로 검증했습니다. 기존 52개를 보존한 전체 69개 테스트 통과; 추가 17개 메서드는 44개 전체 fixture 실행과 증빙 재사용 거부 1개를 포함합니다.
  - runner·Python 테스트·실행 보고·이 항목만 변경했습니다. 독점적이고 비적대적인 작업 공간에서의 제한된 Android 재생성 증빙이며 실제 후보로부터의 컴파일·빌드 출처·실기기·출시 승인을 뜻하지 않습니다. iOS의 성공한 no-op 빌드 후 기존 산출물 수용 위험은 미해결로 유지합니다. D12–14/D16, 소유자·사용권·정책·시장/연령·계정/서명·기기·스토어 게이트와 별도 Draft #29 및 Pro 게이트는 유지합니다.

- [x] D33: iOS 검사 대상 번들 재생성 증빙 — 구현 완료, SDK 없는 격리 검증
  - [계획](D33_PLAN.md) · [실행·검증·한계](D33_REPORT.md). 고정된 `build/ios/iphonesimulator/Runner.app` 전체를 링크 추적 없이 사전 검증한 뒤 파일·빈 디렉터리만 제거하고 번들 부재를 확인하여 기존 빌드/검사로 연결합니다. 기존 69개 메서드와 assertion을 보존한 전체 86개 테스트 통과; 추가 17개 메서드는 51개 전체 fixture 실행으로 성공·동일 바이트·no-op·불완전 산출물·안전성·I/O 실패·첫 오류 보존·반복 실행을 검증합니다. Android runner와 iOS inspector는 그대로입니다.
  - 독점적이고 비적대적인 작업 공간에서 검사 대상 파일의 제한된 재생성 증빙입니다. 제거는 원자적이지 않으며 실패 시 부분 제거 상태로 빌드/검사를 차단합니다. 전체 앱 완전성·후보로부터의 컴파일·캐시 정확성·서명/실기기·출시 승인을 뜻하지 않습니다. D12–14/D16, item #6 소유자 입력, 기존 출시/광고/Pro 게이트 및 별도 Draft #29를 유지하며 병합·출시는 포함하지 않습니다.

- [x] D34: 소스 검사 실패 후 증빙 수집 지속·첫 오류 보존 회귀 검증 — 테스트 구현 완료, SDK 없는 격리 검증
  - [계획](D34_PLAN.md) · [실행·검증·한계](D34_REPORT.md). 성공한 의존성 설치/코드 생성 뒤 format·analyze·tests의 개별/복합 실패와 127 반환, 앞선 독립 오류를 12개 메서드·12개 전체 fixture 실행으로 검증했습니다. 후속 소스 검사·양 플랫폼 증빙 수집 지속, 정확한 명령·로그·결과 순서와 첫 오류 보존을 확인했습니다. 기존 86개 메서드/assertion·helper 및 runner는 그대로이며 전체 98개 테스트가 통과했습니다.
  - D12–14/D16, item #6 소유자 입력, 사용권·정책·시장/연령·계정/서명·기기·스토어 및 광고/Pro 게이트를 유지합니다. 별도 Draft #29, 앱·도구 실행 코드·데이터·SDK·CI·기기/서명/스토어 작업은 제외하며 자동 검증은 출시 승인이나 실기기 통과를 뜻하지 않습니다.

- [x] D35: Catchable-signal finalization regression coverage - completed after coordinator acceptance-evidence review
  - [Plan](D35_PLAN.md) / [Execution, validation and limits](D35_REPORT.md). Direct runner-shell HUP/INT/TERM delivery covers unchanged/changed/unavailable final source capture, earlier format-error precedence, downstream suppression and exactly one final evidence row. The 13 new methods execute 13 isolated fixtures including the success control; all 111 methods pass, preserving the 98 original methods/assertions/helpers and unchanged runner. Implementation [PR #63](https://github.com/rsy-dev/Scentory/pull/63) is merged with successful push and pull-request CI. On 2026-12-29 KST the coordinator accepted D35 after reviewing the merged diff, plan/report and roadmap, confirming all 13 required fixture cases and scope constraints, and verifying final-head CI runs 52237992863 and 52238035710 SUCCESS ([review record](D35_REPORT.md#coordinator-acceptance-evidence-review--2026-12-29-kst)). This is coordinator evidence review, not a GitHub review or third-party approval.
  - D12–14/D16, item #6 소유자 입력, 사용권·정책·시장/연령·계정/서명·기기·스토어 및 광고/Pro 게이트를 유지합니다. 별도 Draft #29, 앱·도구 실행 코드·데이터·SDK·CI·기기/서명/스토어 작업은 제외하며 신호 처리 검증은 실기기 통과·출시 승인이나 증빙의 원자성/완전성을 뜻하지 않습니다.

- [x] D36: Free MVP AdMob/UMP consent evidence mapping — documentation complete; configured mapping BLOCKED
  - [Plan and acceptance](D36_PLAN.md), [dated evidence and outcome report](D36_REPORT.md). Mapped all 12 required cases on Android/iOS at Draft #29 head `60a3b8a194782e967b450c714fb4e38069a81eeb` to official sources, exact plugin/dependency evidence, D26 rules and existing gates. Native access routes do not supply the missing approved purpose/vendor predicate; unresolved native versions and owner inputs remain UNKNOWN/MISSING, and all future native/device verification remains NOT RUN.
  - Item #6 remains Needs you; Draft #29 and blocked real banners, main’s free/ad-free/payment-free all-ages behavior, D12–14/D16 and every owner/device/consent/store gate remain unchanged. No SDK, app, device, signing, store or release work; Pro remains deferred.

- [x] D37: Stored recipes above the editor range — regression coverage accepted
  - [Evidence, single-stage scope and acceptance](D37_PLAN.md). Isolate an otherwise compatible stored recipe with finite parts above 100; verify exact persistence across reopen, rejected updates without writes, bilingual read-only detail, deletion cancellation and selected-only confirmed deletion, with editable boundary controls. These are editor bounds, not safety limits; runtime behavior and existing tests remain unchanged.
  - [Implementation evidence and limits](D37_REPORT.md): 3 new cases from 2 declarations (one storage case and a Korean/English widget pair); all 35 focused cases pass. Merged [PR #69](https://github.com/rsy-dev/Scentory/pull/69) passed both final-head CI runs; the coordinator accepted the bounded three-file scope on 2026-12-30 KST ([acceptance evidence](D37_REPORT.md#coordinator-acceptance-evidence-review--2026-12-30-kst)). This is coordinator review, not independent approval. Item #6, D12–14/D16 and owner/consent/device/store gates remain unresolved; main stays free/ad-free/payment-free for all ages, real banners remain blocked, Draft #29 is untouched and Pro deferred. Local regression evidence cannot establish physical-device acceptance or release approval.

- [x] D38: Collection deletion preserves recipes — regression coverage accepted
  - [Evidence, single-stage scope and acceptance](D38_PLAN.md). Regression tests cover deleting a populated collection: exact recipe/part/provenance preservation with only membership cleared, unrelated-state preservation across disk reopen, bilingual Cancel/back preservation, and confirmed deletion with All/Unfiled/surviving-collection filters. Existing runtime behavior and tests remain unchanged. [Implementation evidence and limits](D38_REPORT.md) maps the three new cases to the plan.
  - Targeted validation (13 cases) and the full Flutter suite (94 cases) pass. The coordinator accepted PR #72 at `5cb5c177393cd65ccec14339fa3216a09536e7f6` on 2026-12-30 KST after full-diff review and both successful exact-head CI runs ([acceptance evidence](D38_REPORT.md#coordinator-acceptance-evidence-review--2026-12-30-kst)); this is coordinator review, not independent approval. PR #72 merged at `342b67c63e8c131914d6a560554d77f748f96c12` after final documentation head `3e839d1dcd1ff943503013a23fced79ea8a1b320` passed exact-head push CI 52625477984 and PR CI 52625486111. Item #6, D12–14/D16 and all owner/consent/device/store gates remain unresolved; main stays free/ad-free/payment-free for all ages, Draft #29 is untouched, real banners remain blocked and Pro deferred. Local regression evidence cannot establish physical-device acceptance or release approval.

- [x] D39: Recipe save rollback after a later part insert fails — regression coverage accepted
  - [Repository evidence, scope and acceptance](D39_PLAN.md). Two disk-backed regression cases cover create/update failure after an earlier part insertion: exact four-table restoration, reopen before retry, and a successful recovery control. [Implementation evidence and limits](D39_REPORT.md): both new cases and all 19 targeted tests pass; formatting and analysis pass. Existing runtime behavior and tests remain unchanged. [Implementation PR #75](https://github.com/rsy-dev/Scentory/pull/75) merged at `6e870b6f10ec99b16f22a21a18fea6228c9e33aa` from final head `a66d7647fb6c8a1b93b929697bd399cf62c84f8f`, with successful push/PR CI runs 52708547593 and 52708556556. The coordinator confirmed acceptance on 2026-12-30 KST after reviewing its full three-file diff and both cases ([supplied acceptance record](D39_REPORT.md#coordinator-acceptance-evidence-review--2026-12-30-kst)); this is coordinator evidence review, not independent approval.
  - Item #6, D12–14/D16 and owner/consent/market/category/privacy/device/signing/store gates remain unresolved. Main stays free/ad-free/payment-free for all ages including children; Draft #29 stays untouched, real banners blocked and Pro deferred. Synthetic transaction evidence cannot establish physical-device acceptance or release approval.

- [ ] D40: Recipe deletion interrupted during cascade — implemented; CI and coordinator acceptance pending
  - [Plan](D40_PLAN.md) · [Implementation evidence and limits](D40_REPORT.md). One disk-backed regression case rejects a child deletion inside the real recipe-delete cascade, checks exact four-table restoration immediately and across reopen before retry, then verifies successful target-only deletion and persistence. All 13 targeted cases, formatting and analysis pass; runtime/schema and existing tests remain unchanged.
  - D40 remains unchecked pending final-head CI and coordinator acceptance-evidence review. Item #6 remains Needs you; D12–14/D16 and owner/consent/market/category/privacy/licensing/device/signing/store gates remain unresolved. Main stays free/ad-free/payment-free for all ages including children, Draft #29 untouched, real banners blocked and Pro deferred. Synthetic statement-abort evidence is not crash durability, native failure acceptance or release approval.

- [ ] D41: Collection deletion interrupted during unfiling — implemented; CI and coordinator acceptance pending
  - [Plan](D41_PLAN.md) · [Implementation evidence and limits](D41_REPORT.md). One disk-backed regression case rejects a membership update inside the real collection-delete foreign-key action, verifies exact four-table restoration immediately and across reopen before retry, then verifies successful collection-only deletion with exact two-member unfiling and persistence. All 14 targeted cases, formatting and analysis pass; runtime/schema, existing tests and D40 evidence remain unchanged.
  - D41 remains unchecked pending final-head CI and coordinator acceptance-evidence review. Item #6 moved to in_progress at e350 for bounded continuation while missing consent/market evidence is awaited; this resolves no release gate. D12–14/D16 and owner/consent/market/category/privacy/licensing/device/signing/store gates remain unresolved. Main stays free/ad-free/payment-free for all ages including children, Draft #29 untouched, real banners blocked and Pro deferred. Synthetic statement-abort evidence is not crash durability, native failure acceptance or release approval.

- [ ] D42: Collection rename interrupted during upsert — implemented; CI and coordinator acceptance pending
  - [Plan](D42_PLAN.md) · [Implementation evidence and limits](D42_REPORT.md). One disk-backed regression case rejects the selected collection rename after its upsert update, verifies exact four-table restoration immediately and across reopen before retry, then verifies name-only recovery and persistence. All 12 targeted cases, formatting and analysis pass; runtime/schema, existing tests and earlier evidence remain unchanged. D42 stays unchecked pending final-head CI and coordinator acceptance-evidence review.
  - Item #6 and every release gate remain unchanged; D12–14/D16 and owner/consent/market/category/privacy/licensing/device/signing/store gates remain unresolved. Main stays free/ad-free/payment-free for all ages including children, Draft #29 untouched, real banners blocked and Pro deferred. Synthetic statement-abort evidence cannot establish crash durability, native failure acceptance or release approval.

출시 조건: 오프라인 핵심 흐름 동작, 데이터 사용권 확인, 추정 한계 표시, 이름/상표 확인. 결제 준비 지연 시 무료 MVP 우선 검토.

- [x] D43: Recipe update interrupted during part replacement — accepted and merged
  - [Accepted plan](D43_PLAN.md) and [implementation evidence](D43_REPORT.md). One disk-backed case verifies exact four-table and loaded-state rollback when old-part deletion aborts inside the public update transaction, including reopen before retry and exact replacement persistence afterward. Local formatting, analysis and 11 focused cases pass; plan review, coordinator full-diff review/acceptance and both exact-head CI checks at `60b20ac556ca25458dda2a207f4b757dc54fd15a` are complete. [PR #83](https://github.com/rsy-dev/Scentory/pull/83) merged on 2027-01-01 KST at `dd9585437b54d373db3adce7e07e343c3e68c314` from final acceptance head `21a481f31bdfcc67de3e8cf129d49863d1525815`, after successful [push CI](https://github.com/rsy-dev/Scentory/actions/runs/53074498960) and [PR CI](https://github.com/rsy-dev/Scentory/actions/runs/53074506590).
  - Item #6 remains In progress for bounded continuation only; owner/release evidence, D12–14/D16 and release-register gates remain unresolved. Main stays free/ad-free/payment-free for all ages including children; Draft #29 remains untouched, real banners blocked and Pro deferred. Synthetic SQLite evidence cannot establish crash durability, safety, manufacturing, efficacy, validated scent prediction, device acceptance or release approval.

- [ ] D44: Recipe deletion failure and retry in the bilingual UI — implemented; acceptance pending
  - [Accepted plan](D44_PLAN.md) and [implementation evidence](D44_REPORT.md). One parameterized scenario executes two isolated Korean/English cases covering confirmed deletion failure, localized feedback with preserved detail/four-table data/session blend, cancellation, and newly confirmed target-only retry. Local formatting, analysis and all 18 focused cases pass; existing D40 rollback coverage and runtime remain unchanged. Final-head CI and coordinator acceptance-evidence review are required before checking this entry; merge remains pending.
  - Item #6 remains In progress for bounded continuation only. Owner evidence, D12–14/D16 and all release-register gates remain unresolved; main stays free/ad-free/payment-free for all ages including children, Draft #29 untouched, real banners blocked and Pro deferred. Synthetic widget evidence cannot establish native/device acceptance, durability, scent/safety/manufacturing/efficacy validation or release approval.

- [ ] D45: Collection deletion failure and retry in the bilingual UI — implemented; acceptance pending
  - [Accepted plan](D45_PLAN.md) and [implementation evidence](D45_REPORT.md). One parameterized scenario executes two isolated Korean/English cases covering confirmed collection-deletion failure, localized feedback with preserved selected filter/four-table data/session blend, cancellation, and freshly confirmed retry with exact unfiling and filter recovery. Local formatting, analysis and all 13 focused cases pass; existing D38/D41/D44 coverage and runtime remain unchanged. Final-head CI and coordinator acceptance-evidence review are required before checking this entry; merge remains pending.
  - Item #6 remains In progress for bounded continuation only; owner evidence, D12–14/D16 and every release-register gate remain unresolved. Main stays free/ad-free/payment-free for all ages including children, Draft #29 untouched, real banners blocked and Pro deferred. Synthetic widget evidence cannot establish native/device acceptance, durability, scent/safety/manufacturing/efficacy validation or release approval.

- [x] D46: Collection rename failure and retry in the bilingual UI — complete; coordinator accepted and PR #89 merged
  - [Plan](D46_PLAN.md) and [implementation evidence](D46_REPORT.md). One parameterized widget scenario executes isolated Korean/English cases for failed rename, localized feedback, exact name/filter/four-table/session preservation, cancellation and explicit retry with a trimmed name-only update. All 10 focused cases pass; runtime and existing tests remain unchanged. The coordinator independently accepted the bounded criteria after reviewing scope, evidence mapping, green final-head push/PR CI and review status; [PR #89](https://github.com/rsy-dev/Scentory/pull/89) merged as `bea0379eae8c2df4be4fc934e41dcacf75d815a9`. Historical stages and release gates remain unchanged.
  - Item #6 owner evidence, D12–14/D16 and every release-register gate remain unresolved. Main stays free/ad-free/payment-free for all ages including children, Draft #29 untouched, real banners blocked and Pro deferred. Synthetic widget evidence cannot establish native/device acceptance, durability, scent/safety/manufacturing/efficacy validation or release approval.

- [ ] D47: Collection creation failure and retry in the bilingual UI — plan only; implementation NOT RUN
  - [Evidence, dependencies, exact scope and acceptance criteria](D47_PLAN.md). One planned parameterized widget scenario will execute isolated Korean/English cases for failed creation, localized feedback, no phantom collection, exact four-table/session/filter preservation, blank-dialog cancellation and explicit retry creating exactly one empty collection. Runtime and existing tests remain unchanged; plan acceptance and a separate implementation dispatch are required before execution.
  - Preserve every earlier roadmap entry/status and all release gates. Item #6 remains In progress for bounded continuation only; owner evidence, D12–14/D16 and release-register gates remain unresolved. Main stays free/ad-free/payment-free for all ages including children, Draft #29 separate and untouched, real banners blocked and Pro deferred. Synthetic widget evidence cannot establish native/device acceptance, durability, scent/safety/manufacturing/efficacy validation or release approval.
