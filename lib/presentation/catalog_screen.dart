import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../domain/catalog.dart';
import 'language.dart';

class Notice extends StatelessWidget {
  const Notice({super.key});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        context.tr(
          '가상 테스트 데이터 · 실제 향료 아님\n휴리스틱 탐색용이며 검증된 향 또는 안전성 예측이나 실제 제조 처방이 아닙니다. 농도, 용매, 피부, 개인차, 마스킹 및 상승효과를 반영하지 않습니다.',
          'Fictional demo data · Not real ingredients\nHeuristic exploration only: not a validated scent or safety prediction, manufacturing formula or longevity estimate. Concentration, solvent, skin, personal perception, masking and synergy are not modeled.',
        ),
      ),
    ),
  );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Scentory'),
      actions: const [LanguageButton()],
    ),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          context.tr(
            '향을 탐색하는 작은 실험실',
            'A little laboratory for scent exploration',
          ),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const Notice(),
        TextButton.icon(
          onPressed: () => context.go('/settings'),
          icon: const Icon(Icons.settings),
          label: Text(context.tr('설정 및 개인정보', 'Settings and privacy')),
        ),
        FilledButton(
          onPressed: () => context.go('/catalog'),
          child: Text(context.tr('도감 둘러보기', 'Browse catalog')),
        ),
        FilledButton.tonal(
          onPressed: () => context.go('/blend'),
          child: Text(context.tr('조향 실험실', 'Blending lab')),
        ),
        FilledButton.tonal(
          onPressed: () => context.go('/recipes'),
          child: Text(context.tr('내 레시피', 'My recipes')),
        ),
        Text(
          context.tr(
            '가상 샘플 3종. 레시피와 컬렉션을 기기에 저장할 수 있습니다. 저장하지 않은 배합은 앱 종료 시 사라집니다.',
            'Three fictional samples. Save recipes and collections on this device. Unsaved blends are lost when the app closes.',
          ),
        ),
      ],
    ),
  );
}

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});
  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  String query = '';
  String? family;
  String? note;
  final searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.tr('향료 도감', 'Ingredient catalog')),
      leading: BackButton(onPressed: () => context.go('/')),
      actions: const [LanguageButton()],
    ),
    body: ref
        .watch(catalogProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              CatalogError(onRetry: () => ref.invalidate(catalogProvider)),
          data: (catalog) {
            final results = catalog.search(query, family: family, note: note);
            final families =
                catalog.ingredients
                    .expand((i) => i.familyWeights.keys)
                    .toSet()
                    .toList()
                  ..sort();
            final notes = catalog.ingredients.map((i) => i.note).toSet();
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Notice(),
                TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    labelText: context.tr(
                      '이름 검색 (한국어 / English)',
                      'Search names (한국어 / English)',
                    ),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (value) => setState(() => query = value),
                ),
                Text(context.tr('계열 필터', 'Family filter')),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(context.tr('모든 계열', 'All families')),
                      selected: family == null,
                      onSelected: (_) => setState(() => family = null),
                    ),
                    for (final name in families)
                      ChoiceChip(
                        label: Text(context.label(name)),
                        selected: family == name,
                        onSelected: (selected) =>
                            setState(() => family = selected ? name : null),
                      ),
                  ],
                ),
                Text(context.tr('가상 노트 필터', 'Fictional note filter')),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(context.tr('모든 노트', 'All notes')),
                      selected: note == null,
                      onSelected: (_) => setState(() => note = null),
                    ),
                    for (final value in notes)
                      ChoiceChip(
                        label: Text(context.label(value)),
                        selected: note == value,
                        onSelected: (selected) =>
                            setState(() => note = selected ? value : null),
                      ),
                  ],
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: query.isEmpty && family == null && note == null
                        ? null
                        : () => setState(() {
                            searchController.clear();
                            query = '';
                            family = null;
                            note = null;
                          }),
                    child: Text(context.tr('필터 초기화', 'Clear filters')),
                  ),
                ),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    context.tr(
                      '${results.length}개 항목',
                      results.length == 1
                          ? '1 item'
                          : '${results.length} items',
                    ),
                  ),
                ),
                if (results.isEmpty)
                  Text(
                    context.tr(
                      '일치하는 항목이 없습니다. 검색어, 계열 또는 노트를 바꾸거나 필터를 초기화하세요.',
                      'No matches. Change the search, family or note filter, or clear filters.',
                    ),
                  ),
                for (final i in results)
                  Card(
                    child: ListTile(
                      title: Text(context.tr(i.nameKo, i.nameEn)),
                      subtitle: Text(
                        '${context.tr(i.nameEn, i.nameKo)}\n${i.familyWeights.keys.map(context.label).join(' · ')} · ${context.label(i.note)}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.go('/catalog/${i.id}'),
                    ),
                  ),
              ],
            );
          },
        ),
  );
}

class CatalogError extends StatelessWidget {
  const CatalogError({required this.onRetry, super.key});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(context.tr('도감을 불러오지 못했습니다.', 'Could not load the catalog.')),
        TextButton(
          onPressed: onRetry,
          child: Text(context.tr('다시 시도', 'Retry')),
        ),
      ],
    ),
  );
}

class Provenance extends StatelessWidget {
  const Provenance({
    required this.catalog,
    required this.sourceRefs,
    super.key,
  });
  final Catalog catalog;
  final List<String> sourceRefs;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        context.tr('출처와 사용권', 'Sources and reuse rights'),
        style: Theme.of(context).textTheme.titleLarge,
      ),
      Text(
        context.tr(
          '데이터 버전: ${catalog.dataVersion}',
          'Data version: ${catalog.dataVersion}',
        ),
      ),
      Text(
        context.tr(
          '출처 원문은 번역하지 않습니다. 가상 데이터는 실제 향료나 안전성의 근거가 아니며 배포 사용권도 미확인입니다.',
          'Source text is preserved in its original language. Fictional data is not ingredient or safety evidence; distribution rights remain unverified.',
        ),
      ),
      for (final source in catalog.sources.where(
        (s) => sourceRefs.contains(s.id),
      ))
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: SelectableText(
            '${source.title}\n${source.locator}\n${context.tr('라이선스', 'License')}: ${source.license}\n${context.tr('검증 상태', 'Evidence status')}: ${context.label(source.verificationStatus)}\n${context.tr('사용권', 'Rights')}: ${context.label(source.rightsStatus)}\n${context.tr('검토일', 'Reviewed')}: ${source.reviewedAt ?? context.tr('미검토', 'Not reviewed')}\n${source.notes}',
          ),
        ),
    ],
  );
}

class IngredientScreen extends ConsumerWidget {
  const IngredientScreen({required this.id, super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      title: Text(context.tr('향료 기록', 'Ingredient record')),
      leading: BackButton(
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/catalog');
          }
        },
      ),
      actions: const [LanguageButton()],
    ),
    body: ref
        .watch(catalogProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              CatalogError(onRetry: () => ref.invalidate(catalogProvider)),
          data: (catalog) {
            final matches = catalog.ingredients.where((i) => i.id == id);
            if (matches.isEmpty) {
              return Center(
                child: Text(
                  context.tr('항목을 찾을 수 없습니다.', 'Ingredient not found.'),
                ),
              );
            }
            final i = matches.single;
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  context.tr(i.nameKo, i.nameEn),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                Text(context.tr(i.nameEn, i.nameKo)),
                const Notice(),
                Text(
                  context.tr(
                    i.description,
                    'A fictional UI fixture with arbitrary properties, unrelated to real materials.',
                  ),
                ),
                Text(
                  '${context.tr('계열', 'Families')}: ${i.familyWeights.keys.map(context.label).join(', ')}\n${context.tr('가상 노트', 'Fictional note')}: ${context.label(i.note)}\nCAS: ${i.cas ?? context.tr('미확인', 'Unknown')}\n${context.tr('가상 상대 강도', 'Synthetic relative intensity')}: ${i.relativeIntensity ?? context.tr('미확인', 'Unknown')}\n${context.tr('휘발성', 'Volatility')}: ${i.volatilityClass ?? context.tr('미확인', 'Unknown')}',
                ),
                const SizedBox(height: 24),
                Provenance(catalog: catalog, sourceRefs: i.sourceRefs),
              ],
            );
          },
        ),
  );
}
