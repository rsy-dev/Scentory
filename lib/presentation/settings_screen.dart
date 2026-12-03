import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import 'catalog_screen.dart';
import 'language.dart';

/// No consent or entitlement toggles: there is no SDK to authorize or purchase.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(languagePreferenceProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('설정 및 개인정보', 'Settings and privacy')),
        leading: BackButton(onPressed: () => context.go('/')),
        actions: const [LanguageButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            context.tr('언어', 'Language'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          language.when(
            loading: () => const LinearProgressIndicator(),
            error: (_, _) => TextButton(
              onPressed: () => ref.invalidate(languagePreferenceProvider),
              child: Text(
                context.tr(
                  '설정을 불러오지 못했습니다. 다시 시도',
                  'Could not load preferences. Retry',
                ),
              ),
            ),
            data: (value) => InputDecorator(
              decoration: InputDecoration(
                labelText: context.tr('앱 언어', 'App language'),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: value,
                  isExpanded: true,
                  items: [
                    DropdownMenuItem(value: 'ko', child: Text('한국어')),
                    DropdownMenuItem(value: 'en', child: Text('English')),
                    DropdownMenuItem(
                      value: 'system',
                      child: Text(
                        context.tr(
                          '기기 언어 (그 외: 한국어)',
                          'Device language (other: Korean)',
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) async {
                    if (value == null) return;
                    try {
                      await ref
                          .read(languagePreferenceProvider.notifier)
                          .choose(value);
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.tr(
                                '언어 설정을 저장하지 못했습니다. 다시 시도해 주세요.',
                                'Could not save language. Please try again.',
                              ),
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Notice(),
          Text(
            context.tr('가상 탐색 안내', 'Virtual exploration guidance'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            context.tr(
              '화면 속 가상 재료로만 탐색하세요. 표시된 비율은 실제 재료를 섞거나 피부에 바르는 방법이 아닙니다. 알레르기, 독성, 사용 한도 또는 효능을 판단할 수 없습니다. 어린이는 이해하기 어려운 안내를 보호자와 함께 읽어 주세요.',
              'Explore with the virtual materials on screen. Displayed ratios are not instructions for mixing real materials or applying them to skin. This app cannot assess allergies, toxicity, usage limits or efficacy. Children can read unfamiliar guidance with a parent or guardian.',
            ),
          ),
          const SizedBox(height: 24),
          Text(
            context.tr('개인정보 안내 · 초안', 'Privacy notice · Draft'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            context.tr(
              '이 빌드에는 로그인, 서버, 광고, 분석, 원격 오류 보고, AI API 또는 결제 SDK가 없습니다. 앱은 장식용 병 색상을 포함한 레시피, 컬렉션, 언어 설정을 기기 내 SQLite에 저장하며 개발자에게 전송하지 않습니다. 검색어와 저장하지 않은 배합은 메모리에만 유지됩니다.',
              'This build has no account, server, advertising, analytics, remote crash reporting, AI API or billing SDK. Recipes (including decorative bottle colors), collections and language preferences are stored in SQLite on this device and are not sent to the developer. Searches and unsaved blends remain in memory.',
            ),
          ),
          Text(
            context.tr(
              '저장한 레시피와 컬렉션은 해당 화면에서 삭제할 수 있습니다. 컬렉션만 삭제하면 레시피는 남습니다. 앱 데이터 삭제 또는 앱 제거 시 로컬 데이터가 삭제되지만 운영체제의 백업·복원이나 진단 기능은 기기 설정 및 플랫폼 정책에 따릅니다. 앱은 별도 암호화나 클라우드 동기화를 제공하지 않습니다.',
              'Delete saved recipes and collections from My recipes. Deleting a collection keeps its recipes. Clearing app data or removing the app removes local data, but operating-system backup, restore and diagnostics depend on device settings and platform policies. The app provides no additional encryption or cloud sync.',
            ),
          ),
          const SizedBox(height: 24),
          Text(
            context.tr('광고 및 동의', 'Advertising and consent'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            context.tr(
              '광고 및 추적: 사용하지 않음. 현재 수집할 광고 동의나 철회할 광고 동의가 없습니다. 언어 선택이나 앱 사용은 향후 광고·추적 동의를 의미하지 않습니다. 향후 SDK 도입 시 별도의 정책 검토와 동의·철회 흐름을 제공해야 합니다.',
              'Advertising and tracking: not used. There is no advertising consent to collect or withdraw in this build. Language selection and app use do not authorize future advertising or tracking. Any future SDK requires a policy review and appropriate consent and withdrawal controls.',
            ),
          ),
          const SizedBox(height: 24),
          Text(
            context.tr('Pro · 준비 중', 'Pro · Not available'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            context.tr(
              '현재 모든 구현 기능은 무료입니다. 구매 또는 구매 복원은 지원하지 않으며 결제가 발생하지 않습니다. 일회성 Pro는 검토 중으로 기능과 가격은 미정입니다. 저장된 레시피, 출처와 한계 안내는 계속 접근할 수 있어야 합니다.',
              'All implemented features are currently free. Purchases and restore are unavailable and no charges occur. A one-time Pro option is under consideration; features and price are undecided. Saved recipes, sources and limitations must remain accessible.',
            ),
          ),
          const SizedBox(height: 24),
          Text(
            context.tr(
              '출시 전 초안: 운영자 정보, 문의처, 공개 정책 URL 및 적용일은 아직 확정되지 않았습니다. 스토어 출시 전에 확정하고 실제 배포 빌드의 SDK 및 플랫폼 개인정보 신고와 대조해야 합니다.',
              'Pre-release draft: operator identity, contact, public policy URL and effective date are not yet finalized. These must be completed and checked against the distributed build and store privacy declarations before release.',
            ),
          ),
          TextButton(
            onPressed: () =>
                showLicensePage(context: context, applicationName: 'Scentory'),
            child: Text(
              context.tr('오픈소스 구성요소 라이선스', 'Open-source component licenses'),
            ),
          ),
        ],
      ),
    );
  }
}
