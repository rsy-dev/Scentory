import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../domain/catalog.dart';
import 'language.dart';
import 'scentory_theme.dart';

class Notice extends StatelessWidget {
  const Notice({this.showDemoLabel = false, super.key});

  final bool showDemoLabel;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Divider(),
      const SizedBox(height: 8),
      if (showDemoLabel) ...[const DemoLabel(), const SizedBox(height: 4)],
      Guidance(
        context.tr(
          '휴리스틱 탐색용이며 검증된 향 또는 안전성 예측이나 실제 제조 처방이 아닙니다. 농도, 용매, 피부, 개인차, 마스킹 및 상승효과를 반영하지 않습니다.',
          'Heuristic exploration only: not a validated scent or safety prediction, manufacturing formula or longevity estimate. Concentration, solvent, skin, personal perception, masking and synergy are not modeled.',
        ),
      ),
    ],
  );
}

class DemoLabel extends StatelessWidget {
  const DemoLabel({super.key});

  @override
  Widget build(BuildContext context) => Guidance(
    context.tr(
      '가상 테스트 데이터 · 실제 향료 아님',
      'Fictional demo data · Not real ingredients',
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
    appBar: ScreenBar(
      scaler: MediaQuery.textScalerOf(context),
      title: context.tr('향료 도감', 'Ingredient catalog'),
      leading: BackButton(onPressed: () => context.go('/')),
      actions: const [LanguageButton()],
    ),
    bottomNavigationBar: const ScentoryNavigation(selected: 1),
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
              padding: screenPadding,
              children: [
                // Keep search mounted while navigating the related filters.
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      key: const ValueKey('catalog-search'),
                      controller: searchController,
                      decoration: InputDecoration(
                        labelText: context.tr('이름 검색', 'Search'),
                        prefixIcon: const Icon(Icons.search),
                      ),
                      onChanged: (value) => setState(() => query = value),
                    ),
                    const SizedBox(height: 12),
                    Guidance(
                      context.tr(
                        '노트와 계열은 탐색용 분류입니다. 느낌은 사람마다 다를 수 있어요.',
                        'Notes and families are for exploration. Impressions vary from person to person.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SectionTitle(context.tr('계열 필터', 'Family filter')),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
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
                    const SizedBox(height: 8),
                    SectionTitle(context.tr('노트 필터', 'Note filter')),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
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
                        onPressed:
                            query.isEmpty && family == null && note == null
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
                  ],
                ),
                Semantics(
                  liveRegion: true,
                  child: SectionTitle(
                    context.tr(
                      '${results.length}개 항목',
                      results.length == 1
                          ? '1 item'
                          : '${results.length} items',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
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
                      leading: CircleAvatar(
                        backgroundColor: _familyColor(
                          i.familyWeights.keys.isEmpty
                              ? null
                              : i.familyWeights.keys.first,
                        ),
                        child: Icon(
                          _familyIcon(
                            i.familyWeights.keys.isEmpty
                                ? null
                                : i.familyWeights.keys.first,
                          ),
                          // Family badges keep their pale fill in both themes.
                          color: const Color(0xFF27302B),
                          size: 20,
                        ),
                      ),
                      title: Text(context.tr(i.nameKo, i.nameEn)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${i.familyWeights.keys.map(context.label).join(' · ')} · ${context.label(i.note)}',
                          ),
                          if (i.moodTag != null) _MoodTag(tag: i.moodTag!),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.go('/catalog/${i.id}'),
                    ),
                  ),
                const SizedBox(height: 12),
                const Notice(showDemoLabel: false),
              ],
            );
          },
        ),
  );
}

class _MoodTag extends StatelessWidget {
  const _MoodTag({required this.tag});
  final String tag;

  @override
  Widget build(BuildContext context) {
    final (icon, ko, en) = switch (tag) {
      'bright' => (Icons.wb_sunny_outlined, '산뜻한 인상', 'Bright impression'),
      'fresh' => (Icons.air_outlined, '맑은 인상', 'Fresh impression'),
      'soft' => (Icons.circle_outlined, '부드러운 인상', 'Soft impression'),
      'cozy' => (Icons.wb_twilight_outlined, '포근한 인상', 'Cozy impression'),
      _ => (Icons.spa_outlined, '차분한 인상', 'Calm impression'),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Theme.of(context).colorScheme.secondary),
          const SizedBox(width: 5),
          Text(
            context.tr(ko, en),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

Color _familyColor(String? family) => switch (family) {
  '시트러스' => const Color(0xFFF2E3B1),
  '플로럴' => const Color(0xFFE8DDEA),
  '우디' => const Color(0xFFDCE4D1),
  _ => const Color(0xFFE4E9DF),
};

IconData _familyIcon(String? family) => switch (family) {
  '시트러스' => Icons.wb_sunny_outlined,
  '플로럴' => Icons.local_florist_outlined,
  '우디' => Icons.park_outlined,
  _ => Icons.spa_outlined,
};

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
          '노트 이름과 계열은 향 탐색용이며 검증된 향 또는 안전성 예측이 아닙니다. 향과 느낌은 사람마다 다를 수 있어요.',
          'Note names and families support exploration; they are not validated scent or safety predictions. Scent and mood impressions vary from person to person.',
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
    appBar: ScreenBar(
      scaler: MediaQuery.textScalerOf(context),
      title: context.tr('향료 기록', 'Ingredient record'),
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
              padding: screenPadding,
              children: [
                Text(
                  context.tr(i.nameKo, i.nameEn),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                Text(context.tr(i.nameEn, i.nameKo)),
                const Notice(showDemoLabel: false),
                const SizedBox(height: 16),
                Text(context.tr(i.description, i.descriptionEn)),
                if (i.moodTag != null) ...[
                  const SizedBox(height: 12),
                  _MoodTag(tag: i.moodTag!),
                  Text(
                    context.tr(
                      '개인적인 느낌일 뿐이며 사람마다 다를 수 있어요.',
                      'A personal impression; responses vary from person to person.',
                    ),
                  ),
                ],
                Text(
                  '${context.tr('계열', 'Families')}: ${i.familyWeights.keys.map(context.label).join(', ')}\n${context.tr('노트 위치', 'Note position')}: ${context.label(i.note)}\nCAS: ${i.cas ?? context.tr('미확인', 'Unknown')}\n${context.tr('상대 강도', 'Relative intensity')}: ${i.relativeIntensity ?? context.tr('미확인', 'Unknown')}\n${context.tr('휘발성', 'Volatility')}: ${i.volatilityClass ?? context.tr('미확인', 'Unknown')}',
                ),
                const SizedBox(height: 24),
                Provenance(catalog: catalog, sourceRefs: i.sourceRefs),
              ],
            );
          },
        ),
  );
}
