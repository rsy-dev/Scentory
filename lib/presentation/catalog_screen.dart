import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../domain/catalog.dart';
import 'blend_screen.dart' show blendProvider;
import 'language.dart';
import 'scentory_theme.dart';
import 'scentory_visuals.dart';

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
    appBar: ScentoryHeader(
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
            final notes =
                catalog.ingredients.map((i) => i.note).toSet().toList()..sort();
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
              children: [
                Text(
                  context.tr('향료 노트', 'Scent notes'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('catalog-search'),
                  controller: searchController,
                  decoration: InputDecoration(
                    hintText: context.tr('향료 검색', 'Search notes'),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: context.tr('검색 지우기', 'Clear search'),
                            onPressed: () => setState(() {
                              searchController.clear();
                              query = '';
                            }),
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                  onChanged: (value) => setState(() => query = value),
                ),
                const SizedBox(height: 12),
                _FilterStrip(
                  label: context.tr('계열 필터', 'Family filter'),
                  selected: family,
                  values: families,
                  allLabel: context.tr('모든 계열', 'All families'),
                  onChanged: (value) => setState(() => family = value),
                ),
                _FilterStrip(
                  label: context.tr('노트 필터', 'Note filter'),
                  selected: note,
                  values: notes,
                  allLabel: context.tr('모든 노트', 'All notes'),
                  onChanged: (value) => setState(() => note = value),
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
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    context.tr(
                      '${results.length}개 항목',
                      results.length == 1
                          ? '1 item'
                          : '${results.length} items',
                    ),
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
                const SizedBox(height: 4),
                if (results.isEmpty)
                  Text(
                    context.tr(
                      '일치하는 항목이 없습니다. 검색어, 계열 또는 노트를 바꾸거나 필터를 초기화하세요.',
                      'No matches. Change the search, family or note filter, or clear filters.',
                    ),
                  ),
                for (final i in results)
                  InkWell(
                    onTap: () => context.go('/catalog/${i.id}'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          ScentGlyph(
                            family: i.familyWeights.keys.firstOrNull ?? '',
                            size: 46,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.tr(i.nameKo, i.nameEn),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${i.familyWeights.keys.map(context.label).join(' · ')}  /  ${context.label(i.note)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: context.tr('배합에 추가', 'Add to blend'),
                            onPressed: () {
                              ref.read(blendProvider.notifier).set(i.id, 1);
                              context.go('/blend');
                            },
                            icon: const Icon(Icons.add_rounded),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
              ],
            );
          },
        ),
  );
}

class _FilterStrip extends StatelessWidget {
  const _FilterStrip({
    required this.label,
    required this.selected,
    required this.values,
    required this.allLabel,
    required this.onChanged,
  });
  final String label;
  final String? selected;
  final List<String> values;
  final String allLabel;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 2),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final value in <String?>[null, ...values])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: ChoiceChip(
                    label: Text(
                      value == null ? allLabel : context.label(value),
                    ),
                    selected: selected == value,
                    onSelected: (selected) =>
                        onChanged(selected ? value : null),
                  ),
                ),
            ],
          ),
        ),
      ],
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
                Notice(showDemoLabel: i.isFictional),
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
