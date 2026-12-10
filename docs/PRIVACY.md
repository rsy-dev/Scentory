# 개인정보 처리방침 / Privacy policy — pre-release draft

Original dependency/privacy review: 2026-11-30. Catalog and navigation descriptions reconciled on 2026-12-11 against main `f989538818df3a33effdfc034df8c303807bc490`; this is not a new legal, policy or artifact audit. **Not a published policy or completed legal/store review.** Operator/legal entity, support/privacy contact, hosted public URL, effective date and release regions remain to be supplied; the intended audience includes all ages and children, while specific store age bands/category declarations remain unapproved before distribution. No invented contact details or promises about future SDKs. The in-app Settings and privacy page provides this build's Korean/English summary offline.

## 한국어

Scentory는 계정 없이 향 노트를 가상으로 배합하고 탐색하는 앱입니다. 현재 앱 코드에는 서버, 광고, 분석, 원격 오류 보고, 추적, AI API 또는 결제 서비스가 없습니다. 앱은 레시피와 컬렉션의 이름, 상대 배합 비율, 출처 참조, 데이터/엔진 버전, 수정 시간, 컬렉션 연결, 선택적 장식용 병 색상 및 언어 선택을 기기 내 SQLite에 저장합니다. 이 정보를 개발자에게 전송하거나 판매하지 않습니다. 검색어와 저장하지 않은 배합은 메모리에만 유지됩니다. 기본 도감에는 실제 향 노트 이름 54개가 포함되며 물리적 원료 규격이나 제조 안전성 근거가 아닙니다. 한국어 이름·분류·설명과 선택적 기분 인상은 편집 콘텐츠이며 인상은 주관적입니다. CAS·상대 강도·휘발성은 미확인이고 기여 데이터가 부족하면 향 계열 프로필을 제공하지 않습니다. 노트별 비율은 시간 변화 예측이 아닙니다. 가상 예시 3종은 별도 테스트 자료로 번들에 남아 있으며 기본 도감이 아닙니다.

홈의 새 배합은 저장하지 않은 세션 배합을 비우며 저장된 레시피는 유지합니다.

레시피와 컬렉션은 앱에서 삭제할 수 있습니다. 컬렉션만 삭제하면 레시피는 미분류로 남습니다. 언어 선택은 설정에서 변경할 수 있습니다. 로컬 저장 데이터는 사용자가 삭제하거나 앱 데이터를 제거할 때까지 유지됩니다. 운영체제 백업·복원 및 기기 진단은 플랫폼 정책과 사용자 설정에 따르므로 앱 제거가 외부 백업 삭제까지 보장하지 않습니다. SQLite 파일과 삭제 흔적에 대한 안전한 물리적 삭제를 보장하지 않습니다. 별도 데이터 암호화나 클라우드 동기화는 제공하지 않습니다.

현재 광고/추적 동의는 수집하지 않으며 앱 사용, 언어 선택 또는 안내 열람을 향후 동의로 간주하지 않습니다. 광고·결제 등의 추가 시 실제 SDK와 목적을 다시 검토하고 필요한 안내·동의·철회 기능을 먼저 제공해야 합니다. 기본 조향, 저장된 레시피, 한계 및 출처 안내는 동의 거부에 따라 차단하지 않아야 합니다.

## English

Scentory lets you virtually blend and explore fragrance notes without an account. Current app code contains no server, advertising, analytics, remote crash reporting, tracking, AI API or billing service. SQLite stores recipe/collection names, relative blend parts, source references, catalog/engine versions, update times, collection membership, optional decorative bottle color and language choice on the device. The app does not transmit this information to the developer or sell it. Searches and unsaved blends remain in memory. The default catalog contains 54 real fragrance-note names, not physical raw-material specifications or manufacturing-safety evidence. Korean names, classifications, descriptions and optional mood impressions are editorial; impressions are subjective. CAS, relative intensity and volatility are unknown, and family profiles are unavailable when contributing data are missing. Note shares are not time predictions. Three fictional examples remain separately bundled for tests and are not the default catalog.

New blend on the home screen clears the unsaved session blend while saved recipes persist.

Delete recipes and collections in the app; deleting only a collection leaves its recipes unfiled. Change language in settings. Saved data persists until you delete it or remove app data. Operating-system backup, restore and diagnostics follow platform policies and user settings: uninstalling does not guarantee removal of external backups. Secure physical erasure of SQLite files or deleted records is not guaranteed. The app supplies no additional data encryption or cloud synchronization.

This build collects no advertising/tracking consent. App use, language selection and reading notices are not permission for future processing. Future advertising or billing requires a fresh SDK/purpose review and appropriate notice, consent and withdrawal controls before activation. Refusal must not block core exploration, saved recipes, limitations or source access.

## Maintainer evidence and release gates

- `pubspec.lock`: Flutter/Dart SDK; Riverpod 3.5.0 (local state), go_router 18.1.4 (navigation), Drift 2.35.4 / drift_flutter 0.3.1 / sqlite3 3.5.2 (local persistence), path_provider 2.1.6 (local storage directories), Android implementation 2.3.1 with JNI 1.2.1 / jni_flutter 1.1.0, Apple implementation 2.6.0. Flutter localization packages supply translated platform controls. No advertising, consent, analytics or billing dependency. Transitive build/native packages are not an activated telemetry service; re-audit the entire shipped dependency graph and artifacts for release.
- `lib/data/providers.dart` opens `driftDatabase(name: 'scentory')`; `lib/data/database.dart` defines the data inventory. `assets/data/real_catalog.json` (`parfica-notes-cc0-c88db557`, 54 note names) is loaded locally; `assets/data/catalog.json` (`fictional-demo-2`, three fixtures) remains separately bundled for tests. Neither is fetched. Existing provenance is limited to [D22's pinned review](D22_REPORT.md); it is not new rights clearance or blanket repository/asset licensing. UI uses no network client. No additional encryption is configured even though a transitive package name mentions SQLCipher.
- Android main manifest has no network/advertising-ID/billing permission. Debug/profile manifests request INTERNET for development tooling. Backup is not explicitly disabled; do not claim data can never leave the device through OS backup. iOS has no app tracking usage description or tracking prompt. Debug tooling and platform-managed diagnostics are outside the production app's own collection behavior.
- Before publishing: inspect merged release manifests, iOS privacy manifests/required-reason APIs and final dependency versions; verify physical-device backup/deletion and offline flows. Complete Play Data safety and App Store privacy answers for the actual build, including any platform or third-party behavior that applies. Do not blindly copy “no data collected” into forms based only on local storage.
- Publish final bilingual policy with operator/contact/effective date and accessible URL; validate specific age bands/category and regions and retention obligations with the responsible owner. These unresolved items block store distribution, not local exploration.
