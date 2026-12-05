import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../data/database.dart';
import 'recipes_screen.dart';
import '../domain/catalog.dart';
import '../domain/scent_engine.dart';
import 'catalog_screen.dart';
import 'language.dart';
import 'scentory_theme.dart';

class BlendDraft extends Notifier<Map<String, double>> {
  @override
  Map<String, double> build() => {};
  void set(String id, double parts) => state = {...state, id: parts};
  void remove(String id) => state = {...state}..remove(id);
  void clear() => state = {};
  void replace(Map<String, double> parts) => state = Map.of(parts);
}

final blendProvider = NotifierProvider<BlendDraft, Map<String, double>>(
  BlendDraft.new,
);

class BlendScreen extends ConsumerStatefulWidget {
  const BlendScreen({this.stored, super.key});
  final StoredRecipe? stored;
  @override
  ConsumerState<BlendScreen> createState() => _BlendScreenState();
}

class _BlendScreenState extends ConsumerState<BlendScreen> {
  bool saving = false;
  Future<void> confirmClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('현재 배합을 비울까요?', 'Clear current blend?')),
        content: Text(
          context.tr(
            '현재 배합의 재료와 비율을 모두 비웁니다. 저장된 레시피는 변경되지 않습니다.',
            'This clears all ingredients and parts in the current blend. Saved recipes stay unchanged.',
          ),
        ),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('취소', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('비우기', 'Clear')),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      ref.read(blendProvider.notifier).clear();
    }
  }

  Future<void> save(Catalog catalog, Map<String, double> parts) async {
    setState(() => saving = true);
    try {
      final db = ref.read(databaseProvider);
      final collections = await db.select(db.recipeCollections).get();
      if (!mounted) return;
      final result = await showDialog<(String, String?, Value<String?>)>(
        context: context,
        builder: (context) => RecipeMetadataDialog(
          title: context.tr('레시피 저장', 'Save recipe'),
          name: widget.stored?.recipe.name ?? '',
          collectionId: widget.stored?.recipe.collectionId,
          collections: collections,
          bottleColor: widget.stored?.recipe.bottleColor,
        ),
      );
      if (result == null || !mounted) return;
      final id = widget.stored?.recipe.id ?? localId();
      await db.saveRecipe(
        id: id,
        name: result.$1,
        catalog: catalog,
        parts: parts,
        collectionId: result.$2,
        bottleColor: result.$3,
        updating: widget.stored != null,
      );
      ref.invalidate(storedRecipeProvider(id));
      if (mounted) context.go('/recipes/$id');
    } catch (_) {
      if (mounted) storageError(context);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: ScreenBar(
      scaler: MediaQuery.textScalerOf(context),
      title: context.tr('조향 실험실', 'Blending lab'),
      leading: BackButton(onPressed: () => context.go('/')),
      actions: const [LanguageButton()],
    ),
    bottomNavigationBar: const ScentoryNavigation(selected: 2),
    body: ref
        .watch(catalogProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              CatalogError(onRetry: () => ref.invalidate(catalogProvider)),
          data: (catalog) {
            final parts = ref.watch(blendProvider);
            final draft = ref.read(blendProvider.notifier);
            final profile = estimateProfile(catalog, parts);
            return ListView(
              padding: screenPadding,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('새 배합', 'New blend'),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed:
                          saving ||
                              parts.isEmpty ||
                              !parts.values.any((v) => v > 0)
                          ? null
                          : () => save(catalog, Map.of(parts)),
                      icon: const Icon(Icons.save_outlined),
                      label: Text(context.tr('레시피 저장', 'Save recipe')),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const SizedBox(height: 8),
                Guidance(
                  context.tr(
                    '상대 비율은 농도나 제조량이 아닙니다. 합계는 자동으로 100%로 정규화됩니다.',
                    'Relative parts are not concentrations or manufacturing amounts. Shares are normalized to 100%.',
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: ExpansionTile(
                    leading: const Icon(Icons.add_circle_outline_rounded),
                    title: Text(context.tr('향료 추가', 'Add ingredients')),
                    children: [
                      for (final i in catalog.ingredients.where(
                        (i) => !parts.containsKey(i.id),
                      ))
                        ListTile(
                          key: ValueKey('add-${i.id}'),
                          title: Text(context.tr(i.nameKo, i.nameEn)),
                          subtitle: Text(
                            '${i.familyWeights.keys.map(context.label).join(' · ')} · ${context.label(i.note)}',
                          ),
                          trailing: const Icon(Icons.add_rounded),
                          onTap: () => draft.set(i.id, 1),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final i in catalog.ingredients.where(
                  (i) => parts.containsKey(i.id),
                ))
                  Card(
                    child: Padding(
                      padding: panelPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(i.nameKo, i.nameEn),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            context.tr(
                              '정규화 비율: ${((profile.blend[i.id] ?? 0) * 100).toStringAsFixed(1)}%',
                              'Normalized share: ${((profile.blend[i.id] ?? 0) * 100).toStringAsFixed(1)}%',
                            ),
                          ),
                          const SizedBox(height: 12),
                          PartsInput(
                            key: ValueKey('parts-${i.id}'),
                            value: parts[i.id]!,
                            name: context.tr(i.nameKo, i.nameEn),
                            onChanged: (v) => draft.set(i.id, v),
                          ),
                          Slider(
                            value: parts[i.id]!,
                            min: 0,
                            max: 100,
                            divisions: 100,
                            label:
                                '${context.tr(i.nameKo, i.nameEn)}: ${parts[i.id]}',
                            semanticFormatterCallback: (v) =>
                                '${context.tr(i.nameKo, i.nameEn)}: $v ${context.tr('상대 비율', 'parts')}',
                            onChanged: (v) => draft.set(i.id, v),
                          ),
                          Wrap(
                            spacing: 8,
                            children: [
                              TextButton(
                                onPressed: () =>
                                    context.push('/catalog/${i.id}'),
                                child: Text(context.tr('출처 보기', 'View source')),
                              ),
                              TextButton(
                                key: ValueKey('remove-${i.id}'),
                                onPressed: () => draft.remove(i.id),
                                child: Text(context.tr('삭제', 'Remove')),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                if (parts.isNotEmpty)
                  TextButton(
                    onPressed: saving ? null : confirmClear,
                    child: Text(context.tr('배합 비우기', 'Clear blend')),
                  ),
                Card(
                  child: Padding(
                    padding: panelPadding,
                    child: ProfileView(catalog: catalog, profile: profile),
                  ),
                ),
                const Notice(showDemoLabel: false),
              ],
            );
          },
        ),
  );
}

class PartsInput extends StatefulWidget {
  const PartsInput({
    required this.value,
    required this.name,
    required this.onChanged,
    super.key,
  });
  final double value;
  final String name;
  final ValueChanged<double> onChanged;
  @override
  State<PartsInput> createState() => _PartsInputState();
}

class _PartsInputState extends State<PartsInput>
    with AutomaticKeepAliveClientMixin<PartsInput> {
  late final controller = TextEditingController(text: '${widget.value}');
  bool invalid = false;
  // Opening the clear dialog removes field focus. Keep unsaved text alive even
  // when scrolling to that action puts the ingredient outside the viewport.
  @override
  bool get wantKeepAlive => true;
  @override
  void didUpdateWidget(PartsInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value &&
        double.tryParse(controller.text) != widget.value) {
      controller.text = '${widget.value}';
      invalid = false;
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: '${widget.name} · ${context.tr('상대 비율', 'Relative parts')}',
        border: const OutlineInputBorder(),
        errorText: invalid
            ? context.tr(
                '0–100의 유한한 숫자를 입력하세요. 마지막 유효 값으로 분석합니다.',
                'Enter a finite number from 0–100. Analysis uses the last valid value.',
              )
            : null,
      ),
      onChanged: (text) {
        final value = double.tryParse(text);
        setState(
          () => invalid =
              value == null || !value.isFinite || value < 0 || value > 100,
        );
        if (!invalid) widget.onChanged(value!);
      },
    );
  }
}

class ProfileView extends StatelessWidget {
  const ProfileView({required this.catalog, required this.profile, super.key});
  final Catalog catalog;
  final ScentProfile profile;
  @override
  Widget build(BuildContext context) {
    final groups = <String, List<Ingredient>>{};
    final ingredients =
        catalog.ingredients
            .where((i) => (profile.blend[i.id] ?? 0) > 0)
            .toList()
          ..sort((a, b) => a.id.compareTo(b.id));
    for (final ingredient in ingredients) {
      groups.putIfAbsent(ingredient.note, () => []).add(ingredient);
    }
    const primaryNotes = ['top', 'middle', 'base'];
    final otherNotes =
        groups.keys.where((n) => !primaryNotes.contains(n)).toList()..sort();
    final notes = [...primaryNotes.where(groups.containsKey), ...otherNotes];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('휴리스틱 프로필 · 가상 데이터', 'Heuristic profile · Fictional data'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        if (profile.blend.isEmpty)
          Text(
            context.tr(
              '분석 불가: 향료를 추가하고 0보다 큰 비율을 입력하세요.',
              'Unavailable: add an ingredient with positive parts.',
            ),
          )
        else if (profile.families == null)
          Text(
            context.tr(
              '분석 불가: 특성 누락 또는 모든 기여 강도가 0입니다.',
              'Unavailable: missing properties or all contributing intensities are zero.',
            ),
          ),
        for (final missing in profile.missingProperties.entries)
          Text(
            '${context.tr(catalog.ingredients.singleWhere((i) => i.id == missing.key).nameKo, catalog.ingredients.singleWhere((i) => i.id == missing.key).nameEn)}: ${missing.value.map((field) => field == 'relativeIntensity' ? context.tr('상대 강도 미확인', 'Unknown relative intensity') : context.tr('향 계열 미확인', 'Unknown family weights')).join(', ')}',
          ),
        if (profile.families != null) ...[
          const SizedBox(height: 12),
          Text(
            context.tr(
              '향 계열의 상대 가중치 · 향 동일성 확률 아님',
              'Relative family weights · Not scent-match probabilities',
            ),
          ),
          for (final entry in profile.families!.entries)
            ProfileBar(label: context.label(entry.key), value: entry.value),
        ],
        if (profile.blend.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            context.tr(
              '가상 노트별 배합 비율 · 시간 변화 예측 아님',
              'Blend shares by fictional note · Not a time prediction',
            ),
          ),
          Text(
            context.tr(
              '향료별 전체 배합 비율입니다. 반올림으로 표시된 비율의 합계가 다를 수 있습니다.',
              'Ingredient shares are of the whole blend. Displayed shares may not add up exactly due to rounding.',
            ),
          ),
          for (final note in notes)
            Semantics(
              container: true,
              explicitChildNodes: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProfileBar(
                    label: context.label(note),
                    value: groups[note]!.fold<double>(
                      0,
                      (total, i) => total + profile.blend[i.id]!,
                    ),
                  ),
                  for (final ingredient in groups[note]!)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 16,
                        bottom: 8,
                      ),
                      child: Text(
                        key: ValueKey('note-ingredient-${ingredient.id}'),
                        '${context.tr(ingredient.nameKo, ingredient.nameEn)}: '
                        '${(profile.blend[ingredient.id]! * 100).toStringAsFixed(1)}% '
                        '${context.tr('· 전체 배합 비율', '· Whole-blend share')}',
                      ),
                    ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 8),
        Guidance(
          context.tr(
            '어코드 유사도: 자료 없음\n시간 변화: 구현되지 않음',
            'Accord similarity: no reference data\nTime evolution: not implemented',
          ),
        ),
        Text('${ScentProfile.engineVersion} · ${profile.catalogVersion}'),
        const SizedBox(height: 16),
        Provenance(catalog: catalog, sourceRefs: profile.sourceRefs),
      ],
    );
  }
}

class ProfileBar extends StatelessWidget {
  const ProfileBar({required this.label, required this.value, super.key});
  final String label;
  final double value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Semantics(
      container: true,
      label: '$label: ${(value * 100).toStringAsFixed(1)}%',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$label: ${(value * 100).toStringAsFixed(1)}%'),
            LinearProgressIndicator(value: value, minHeight: 8),
          ],
        ),
      ),
    ),
  );
}
