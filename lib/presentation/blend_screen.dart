import 'dart:math' as math;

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
import 'scentory_visuals.dart';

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
    appBar: ScentoryHeader(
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
            final availableIngredients = catalog.ingredients
                .where((ingredient) => !parts.containsKey(ingredient.id))
                .toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.stored == null
                            ? context.tr('새 배합', 'New blend')
                            : context.tr('레시피 편집', 'Edit blend'),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                FilledButton.icon(
                  onPressed:
                      saving || parts.isEmpty || !parts.values.any((v) => v > 0)
                      ? null
                      : () => save(catalog, Map.of(parts)),
                  icon: const Icon(Icons.bookmark_add_outlined, size: 19),
                  label: Text(context.tr('레시피 저장', 'Save recipe')),
                ),
                if (parts.isNotEmpty)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: saving ? null : confirmClear,
                      child: Text(context.tr('배합 비우기', 'Clear blend')),
                    ),
                  ),
                const SizedBox(height: 4),
                LayoutBuilder(
                  builder: (context, constraints) => Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final ingredient in availableIngredients.take(4))
                        SizedBox(
                          width: math.min(132, constraints.maxWidth),
                          child: OutlinedButton(
                            key: ValueKey('add-${ingredient.id}'),
                            onPressed: () => draft.set(ingredient.id, 1),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                            ),
                            child: Row(
                              children: [
                                ScentGlyph(
                                  family:
                                      ingredient
                                          .familyWeights
                                          .keys
                                          .firstOrNull ??
                                      '',
                                  size: 28,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    context.tr(
                                      ingredient.nameKo,
                                      ingredient.nameEn,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () => context.go('/catalog'),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(context.tr('향료 더 찾아보기', 'Explore all notes')),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                  ),
                ),
                const SizedBox(height: 12),
                _BlendArtwork(catalog: catalog, profile: profile),
                Text(
                  '${ScentProfile.engineVersion} · ${profile.catalogVersion}',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                if (!parts.values.any((value) => value > 0))
                  Guidance(
                    context.tr(
                      '분석 불가: 향료를 추가하고 0보다 큰 비율을 입력하세요.',
                      'Unavailable: add an ingredient with positive parts.',
                    ),
                  ),
                const SizedBox(height: 6),
                for (final i in catalog.ingredients.where(
                  (i) => parts.containsKey(i.id),
                ))
                  _IngredientControl(
                    key: ValueKey('parts-${i.id}'),
                    ingredient: i,
                    value: parts[i.id]!,
                    normalized: profile.blend[i.id] ?? 0,
                    onChanged: (value) => draft.set(i.id, value),
                    onRemove: () => draft.remove(i.id),
                    onSource: () => context.push('/catalog/${i.id}'),
                  ),
                if (parts.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(
                        context.tr(
                          '향료를 더해 조합을 시작해 보세요.',
                          'Add a note to begin your blend.',
                        ),
                      ),
                    ),
                  ),
                ExpansionTile(
                  initiallyExpanded: true,
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    context.tr('비율 정보와 출처', 'Share details and sources'),
                  ),
                  children: [
                    if (profile.blend.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: ProfileView(catalog: catalog, profile: profile),
                      ),
                    Notice(showDemoLabel: profile.containsFictionalData),
                  ],
                ),
                Notice(showDemoLabel: false),
              ],
            );
          },
        ),
  );
}

class _BlendArtwork extends StatelessWidget {
  const _BlendArtwork({required this.catalog, required this.profile});
  final Catalog catalog;
  final ScentProfile profile;

  @override
  Widget build(BuildContext context) {
    final notes = <String, double>{};
    for (final ingredient in catalog.ingredients) {
      final share = profile.blend[ingredient.id] ?? 0;
      if (share > 0) {
        notes.update(
          ingredient.note,
          (value) => value + share,
          ifAbsent: () => share,
        );
      }
    }
    final entries = notes.entries.toList()
      ..sort(
        (a, b) => [
          'top',
          'middle',
          'base',
        ].indexOf(a.key).compareTo(['top', 'middle', 'base'].indexOf(b.key)),
      );
    final colors = [scentoryCoral, scentoryLilac, scentoryBlue];
    return Column(
      children: [
        SizedBox(
          height: 220,
          child: Center(
            child: Semantics(
              image: true,
              label: entries.isEmpty
                  ? context.tr(
                      '배합 그래픽. 향료를 추가하세요.',
                      'Blend graphic. Add a note to begin.',
                    )
                  : context.tr('노트별 전체 배합 비율', 'Whole-blend shares by note'),
              child: ExcludeSemantics(
                child: SizedBox.square(
                  dimension: 206,
                  child: CustomPaint(
                    painter: _BlendRingPainter(
                      entries.map((entry) => entry.value).toList(),
                      colors,
                    ),
                    child: Center(
                      child: Container(
                        width: 106,
                        height: 106,
                        decoration: const BoxDecoration(
                          color: scentoryWarmWhite,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(child: _BlendFlower()),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (entries.isNotEmpty)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 16,
            runSpacing: 6,
            children: [
              for (var i = 0; i < entries.length; i++)
                Semantics(
                  label:
                      '${context.label(entries[i].key)} ${(entries[i].value * 100).toStringAsFixed(1)}%',
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: colors[i % colors.length],
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '${context.label(entries[i].key)}  ${(entries[i].value * 100).round()}%',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 5),
        Text(
          context.tr(
            '전체 배합 비율 · 향 예측 아님',
            'Whole-blend shares · Not a scent prediction',
          ),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _BlendRingPainter extends CustomPainter {
  const _BlendRingPainter(this.values, this.colors);
  final List<double> values;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final track = Paint()
      ..color = scentoryLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18;
    canvas.drawCircle(rect.center, size.width * .39, track);
    if (values.isEmpty) return;
    var start = -math.pi / 2;
    final total = values.fold<double>(0, (sum, value) => sum + value);
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2;
      canvas.drawArc(
        rect.deflate(size.width * .11),
        start,
        math.max(0, sweep - .025),
        false,
        Paint()
          ..color = colors[i % colors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 18
          ..strokeCap = StrokeCap.round,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _BlendRingPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.colors != colors;
}

class _BlendFlower extends StatelessWidget {
  const _BlendFlower();
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(68, 68), painter: _BlendFlowerPainter());
}

class _BlendFlowerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()..color = scentorySage;
    for (var i = 0; i < 7; i++) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(i * math.pi * 2 / 7);
      canvas.drawOval(const Rect.fromLTRB(-5, -27, 5, -3), paint);
      canvas.restore();
    }
    canvas.drawCircle(center, 4, Paint()..color = scentoryCoral);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _IngredientControl extends StatelessWidget {
  const _IngredientControl({
    super.key,
    required this.ingredient,
    required this.value,
    required this.normalized,
    required this.onChanged,
    required this.onRemove,
    required this.onSource,
  });
  final Ingredient ingredient;
  final double value;
  final double normalized;
  final ValueChanged<double> onChanged;
  final VoidCallback onRemove;
  final VoidCallback onSource;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Column(
      children: [
        Row(
          children: [
            ScentGlyph(
              family: ingredient.familyWeights.keys.firstOrNull ?? '',
              size: 40,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(ingredient.nameKo, ingredient.nameEn),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    '${context.label(ingredient.note)} · ${(normalized * 100).round()}%',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              key: ValueKey('remove-${ingredient.id}'),
              tooltip: context.tr('제외', 'Remove'),
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: value,
                min: 0,
                max: 100,
                divisions: 100,
                label:
                    '${context.tr(ingredient.nameKo, ingredient.nameEn)}: ${value.toStringAsFixed(1)}',
                semanticFormatterCallback: (v) =>
                    '${context.tr(ingredient.nameKo, ingredient.nameEn)}: $v ${context.tr('상대 비율', 'parts')}',
                onChanged: onChanged,
              ),
            ),
            SizedBox(
              width: 62,
              child: PartsInput(
                value: value,
                name: context.tr(ingredient.nameKo, ingredient.nameEn),
                onChanged: onChanged,
              ),
            ),
          ],
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: onSource,
            child: Text(context.tr('출처와 정보', 'Source and details')),
          ),
        ),
        const Divider(height: 1),
      ],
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
          context.tr('휴리스틱 프로필 · 참고용', 'Heuristic profile · Exploratory'),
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
              '노트별 배합 비율 · 시간 변화 예측 아님',
              'Blend shares by note · Not a time prediction',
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
