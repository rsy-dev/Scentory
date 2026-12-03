# 개인정보 처리방침 / Privacy policy — pre-release draft

Reviewed 2026-11-30 against this repository and locked dependencies. **Not a published policy or completed legal/store review.** Operator/legal entity, support/privacy contact, hosted public URL, effective date and release regions remain to be supplied; the intended audience includes all ages and children, while specific store age bands/category declarations remain unapproved before distribution. No invented contact details or promises about future SDKs. The in-app Settings and privacy page provides this build's Korean/English summary offline.

## 한국어

Scentory는 계정 없이 가상 향료를 탐색하는 앱입니다. 현재 앱 코드에는 서버, 광고, 분석, 원격 오류 보고, 추적, AI API 또는 결제 서비스가 없습니다. 앱은 레시피와 컬렉션의 이름, 상대 배합 비율, 출처 참조, 데이터/엔진 버전, 수정 시간, 컬렉션 연결, 선택적 장식용 병 색상 및 언어 선택을 기기 내 SQLite에 저장합니다. 이 정보를 개발자에게 전송하거나 판매하지 않습니다. 검색어와 저장하지 않은 배합은 메모리에만 유지됩니다. 번들 향료는 가상 예시이며 실제 향료나 제조 안전성 근거가 아닙니다.

레시피와 컬렉션은 앱에서 삭제할 수 있습니다. 컬렉션만 삭제하면 레시피는 미분류로 남습니다. 언어 선택은 설정에서 변경할 수 있습니다. 로컬 저장 데이터는 사용자가 삭제하거나 앱 데이터를 제거할 때까지 유지됩니다. 운영체제 백업·복원 및 기기 진단은 플랫폼 정책과 사용자 설정에 따르므로 앱 제거가 외부 백업 삭제까지 보장하지 않습니다. SQLite 파일과 삭제 흔적에 대한 안전한 물리적 삭제를 보장하지 않습니다. 별도 데이터 암호화나 클라우드 동기화는 제공하지 않습니다.

현재 광고/추적 동의는 수집하지 않으며 앱 사용, 언어 선택 또는 안내 열람을 향후 동의로 간주하지 않습니다. 광고·결제 등의 추가 시 실제 SDK와 목적을 다시 검토하고 필요한 안내·동의·철회 기능을 먼저 제공해야 합니다. 기본 조향, 저장된 레시피, 한계 및 출처 안내는 동의 거부에 따라 차단하지 않아야 합니다.

## English

Scentory explores fictional fragrance examples without an account. Current app code contains no server, advertising, analytics, remote crash reporting, tracking, AI API or billing service. SQLite stores recipe/collection names, relative blend parts, source references, catalog/engine versions, update times, collection membership, optional decorative bottle color and language choice on the device. The app does not transmit this information to the developer or sell it. Searches and unsaved blends remain in memory. Bundled examples are fictional and are not ingredient or manufacturing-safety evidence.

Delete recipes and collections in the app; deleting only a collection leaves its recipes unfiled. Change language in settings. Saved data persists until you delete it or remove app data. Operating-system backup, restore and diagnostics follow platform policies and user settings: uninstalling does not guarantee removal of external backups. Secure physical erasure of SQLite files or deleted records is not guaranteed. The app supplies no additional data encryption or cloud synchronization.

This build collects no advertising/tracking consent. App use, language selection and reading notices are not permission for future processing. Future advertising or billing requires a fresh SDK/purpose review and appropriate notice, consent and withdrawal controls before activation. Refusal must not block core exploration, saved recipes, limitations or source access.

## Maintainer evidence and release gates

- `pubspec.lock`: Flutter/Dart SDK; Riverpod 3.5.0 (local state), go_router 18.1.4 (navigation), Drift 2.35.4 / drift_flutter 0.3.1 / sqlite3 3.5.2 (local persistence), path_provider 2.1.6 (local storage directories), Android implementation 2.3.1 with JNI 1.2.1 / jni_flutter 1.1.0, Apple implementation 2.6.0. Flutter localization packages supply translated platform controls. No advertising, consent, analytics or billing dependency. Transitive build/native packages are not an activated telemetry service; re-audit the entire shipped dependency graph and artifacts for release.
- `lib/data/providers.dart` opens `driftDatabase(name: 'scentory')`; `lib/data/database.dart` defines the data inventory. `assets/data/catalog.json` is bundled, not fetched. UI uses no network client. No additional encryption is configured even though a transitive package name mentions SQLCipher.
- Android main manifest has no network/advertising-ID/billing permission. Debug/profile manifests request INTERNET for development tooling. Backup is not explicitly disabled; do not claim data can never leave the device through OS backup. iOS has no app tracking usage description or tracking prompt. Debug tooling and platform-managed diagnostics are outside the production app's own collection behavior.
- Before publishing: inspect merged release manifests, iOS privacy manifests/required-reason APIs and final dependency versions; verify physical-device backup/deletion and offline flows. Complete Play Data safety and App Store privacy answers for the actual build, including any platform or third-party behavior that applies. Do not blindly copy “no data collected” into forms based only on local storage.
- Publish final bilingual policy with operator/contact/effective date and accessible URL; validate specific age bands/category and regions and retention obligations with the responsible owner. These unresolved items block store distribution, not local exploration.
