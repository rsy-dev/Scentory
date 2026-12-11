import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/bottle_color.dart';
import '../data/database.dart';
import '../data/providers.dart';
import 'blend_screen.dart';
import 'bottle_color.dart';
import 'language.dart';
import 'scentory_theme.dart';
import 'scentory_visuals.dart';

String localId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';

void storageError(BuildContext context) => ScaffoldMessenger.of(context)
    .showSnackBar(
      SnackBar(
        content: Text(
          context.tr(
            '저장소 작업에 실패했습니다. 다시 시도하세요.',
            'Storage operation failed. Please try again.',
          ),
        ),
      ),
    );

Future<bool> confirmDelete(BuildContext context, String message) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('삭제하시겠습니까?', 'Delete?')),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('취소', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('삭제', 'Delete')),
          ),
        ],
      ),
    ) ??
    false;

/// A dialog owns its controllers so route animations cannot outlive them.
class RecipeMetadataDialog extends StatefulWidget {
  const RecipeMetadataDialog({
    required this.title,
    this.name = '',
    this.collectionId,
    this.collections,
    this.bottleColor,
    super.key,
  });
  final String title, name;
  final String? collectionId;
  final String? bottleColor;
  final List<RecipeCollection>? collections;
  @override
  State<RecipeMetadataDialog> createState() => _RecipeMetadataDialogState();
}

class _RecipeMetadataDialogState extends State<RecipeMetadataDialog> {
  late final name = TextEditingController(text: widget.name);
  late String? collectionId =
      widget.collections?.any((c) => c.id == widget.collectionId) == true
      ? widget.collectionId
      : null;
  Value<String?> colorChange = const Value.absent();
  final form = GlobalKey<FormState>();
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SingleChildScrollView(
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: name,
              maxLength: 120,
              autofocus: true,
              decoration: InputDecoration(labelText: context.tr('이름', 'Name')),
              validator: (value) => value == null || value.trim().isEmpty
                  ? context.tr('이름을 입력하세요.', 'Enter a name.')
                  : null,
            ),
            if (widget.collections != null)
              DropdownButtonFormField<String>(
                initialValue:
                    widget.collections!.any((c) => c.id == collectionId)
                    ? collectionId
                    : null,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: context.tr('컬렉션', 'Collection'),
                ),
                items: [
                  DropdownMenuItem(
                    value: null,
                    child: Text(context.tr('미분류', 'Unfiled')),
                  ),
                  for (final c in widget.collections!)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged: (value) => collectionId = value,
              ),
            if (widget.collections != null) ...[
              Text(context.tr('병 색상 · 장식용', 'Bottle color · Decorative')),
              Text(
                context.tr(
                  '향이나 실제 액체 색상을 나타내지 않습니다.',
                  'Does not represent scent or actual liquid color.',
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final token in <String?>[
                    null,
                    ...BottleColor.values.map((c) => c.name),
                  ])
                    ChoiceChip(
                      key: ValueKey('bottle-color-${token ?? 'none'}'),
                      avatar: BottleColorSwatch(token: token),
                      label: Text(bottleColorName(context, token)),
                      selected:
                          (colorChange.present
                              ? colorChange.value
                              : widget.bottleColor) ==
                          token,
                      onSelected: (_) =>
                          setState(() => colorChange = Value(token)),
                    ),
                ],
              ),
              if (widget.bottleColor != null &&
                  !BottleColor.values.any((c) => c.name == widget.bottleColor))
                BottleColorLabel(token: widget.bottleColor),
              if (widget.bottleColor != null &&
                  colorChange.present &&
                  colorChange.value != widget.bottleColor)
                Text(
                  context.tr(
                    '저장된 병 색상: ${bottleColorName(context, widget.bottleColor)}',
                    'Saved bottle color: ${bottleColorName(context, widget.bottleColor)}',
                  ),
                ),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.tr('취소', 'Cancel')),
      ),
      FilledButton(
        onPressed: () {
          if (form.currentState!.validate()) {
            Navigator.pop(context, (
              name.text.trim(),
              collectionId,
              colorChange,
            ));
          }
        },
        child: Text(context.tr('저장', 'Save')),
      ),
    ],
  );
}

class RecipesScreen extends ConsumerStatefulWidget {
  const RecipesScreen({super.key});
  @override
  ConsumerState<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends ConsumerState<RecipesScreen> {
  String? filter;
  Future<void> collection([RecipeCollection? collection]) async {
    final result = await showDialog<(String, String?, Value<String?>)>(
      context: context,
      builder: (context) => RecipeMetadataDialog(
        title: context.tr('컬렉션', 'Collection'),
        name: collection?.name ?? '',
      ),
    );
    if (result == null || !mounted) return;
    try {
      await ref
          .read(databaseProvider)
          .saveCollection(collection?.id ?? localId(), result.$1);
      ref.invalidate(collectionsProvider);
    } catch (_) {
      if (mounted) storageError(context);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: ScentoryHeader(
      leading: BackButton(onPressed: () => context.go('/')),
      actions: [
        const LanguageButton(),
        RoundActionButton(
          tooltip: context.tr('컬렉션 만들기', 'Create collection'),
          icon: Icons.create_new_folder_outlined,
          onPressed: () => collection(),
        ),
      ],
    ),
    bottomNavigationBar: const ScentoryNavigation(selected: 2),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('내 레시피', 'My recipes'),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            TextButton.icon(
              onPressed: () => context.go('/blend'),
              icon: const Icon(Icons.add_rounded),
              label: Text(context.tr('새 배합', 'New')),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Align(
          alignment: AlignmentDirectional.center,
          child: BottleArtwork(width: 56, height: 72),
        ),
        ref
            .watch(collectionsProvider)
            .when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(collectionsProvider),
                child: Text(
                  context.tr(
                    '컬렉션을 불러오지 못했습니다. 다시 시도',
                    'Could not load collections. Retry',
                  ),
                ),
              ),
              data: (collections) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(context.tr('전체', 'All')),
                        selected: filter == null,
                        onSelected: (_) => setState(() => filter = null),
                      ),
                      ChoiceChip(
                        label: Text(context.tr('미분류', 'Unfiled')),
                        selected: filter == '',
                        onSelected: (_) => setState(() => filter = ''),
                      ),
                      for (final c in collections)
                        ChoiceChip(
                          label: Text(c.name),
                          selected: filter == c.id,
                          onSelected: (_) => setState(() => filter = c.id),
                        ),
                    ],
                  ),
                  if (collections.isNotEmpty) const SizedBox(height: 8),
                  if (collections.isNotEmpty)
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text(context.tr('컬렉션 관리', 'Collections')),
                      children: [
                        for (final c in collections)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(c.name),
                            trailing: Wrap(
                              children: [
                                IconButton(
                                  tooltip: context.tr(
                                    '컬렉션 이름 변경',
                                    'Rename collection',
                                  ),
                                  icon: const Icon(Icons.edit),
                                  onPressed: () => collection(c),
                                ),
                                IconButton(
                                  tooltip: context.tr(
                                    '컬렉션 삭제',
                                    'Delete collection',
                                  ),
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () async {
                                    if (!await confirmDelete(
                                          context,
                                          context.tr(
                                            '컬렉션만 삭제합니다. 레시피는 미분류로 유지됩니다.',
                                            'Delete only this collection. Recipes will remain unfiled.',
                                          ),
                                        ) ||
                                        !mounted) {
                                      return;
                                    }
                                    try {
                                      await ref
                                          .read(databaseProvider)
                                          .deleteCollection(c.id);
                                      ref.invalidate(collectionsProvider);
                                      if (mounted && filter == c.id) {
                                        setState(() => filter = null);
                                      }
                                    } catch (_) {
                                      if (context.mounted) {
                                        storageError(context);
                                      }
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
        const SizedBox(height: 12),
        ref
            .watch(recipesProvider)
            .when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(recipesProvider),
                child: Text(
                  context.tr(
                    '레시피를 불러오지 못했습니다. 다시 시도',
                    'Could not load recipes. Retry',
                  ),
                ),
              ),
              data: (recipes) {
                final visible = recipes
                    .where(
                      (r) => filter == null || (r.collectionId ?? '') == filter,
                    )
                    .toList();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (visible.isEmpty)
                      Card(
                        child: Padding(
                          padding: panelPadding,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.bookmarks_outlined,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                context.tr(
                                  '저장된 레시피가 없습니다. 실험실에서 배합을 저장하세요.',
                                  'No saved recipes. Save a blend from the lab.',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    for (final r in visible)
                      InkWell(
                        onTap: () => context.push('/recipes/${r.id}'),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Row(
                            children: [
                              BottleArtwork(
                                token: r.bottleColor,
                                width: 48,
                                height: 62,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      r.dataVersion,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                    BottleColorLabel(token: r.bottleColor),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
      ],
    ),
  );
}

final storedRecipeProvider = FutureProvider.autoDispose
    .family<StoredRecipe, String>(
      (ref, id) => ref.watch(databaseProvider).loadRecipe(id),
    );

class RecipeScreen extends ConsumerStatefulWidget {
  const RecipeScreen({required this.id, super.key});
  final String id;
  @override
  ConsumerState<RecipeScreen> createState() => _RecipeScreenState();
}

class _RecipeScreenState extends ConsumerState<RecipeScreen> {
  bool editing = false;
  String get id => widget.id;

  bool canEdit(StoredRecipe stored) {
    final catalog = ref.read(catalogProvider);
    return !catalog.isLoading &&
        !catalog.hasError &&
        catalog.asData != null &&
        stored.canEdit(catalog.asData!.value);
  }

  Future<void> edit(StoredRecipe stored) async {
    if (editing || !canEdit(stored)) return;
    setState(() => editing = true);
    try {
      final draft = ref.read(blendProvider);
      if (draft.isNotEmpty && !mapEquals(draft, stored.ratios)) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            scrollable: true,
            title: Text(context.tr('현재 배합을 교체할까요?', 'Replace current blend?')),
            content: Text(
              context.tr(
                '이 레시피를 편집하면 현재 세션의 배합이 교체됩니다. 저장을 누르기 전까지 저장된 레시피는 변경되지 않습니다.',
                'Editing this recipe replaces the current session blend. Saved recipes stay unchanged until you choose Save.',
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
                child: Text(context.tr('교체하고 편집', 'Replace and edit')),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
      }
      if (!mounted) return;
      if (!canEdit(stored)) return;
      ref.read(blendProvider.notifier).replace(stored.ratios);
      await context.push('/blend', extra: stored);
    } finally {
      if (mounted) setState(() => editing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: ScreenBar(
      scaler: MediaQuery.textScalerOf(context),
      title: context.tr('저장된 레시피', 'Saved recipe'),
      actions: const [LanguageButton()],
    ),
    body: ref
        .watch(storedRecipeProvider(id))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(storedRecipeProvider(id)),
              child: Text(
                context.tr('불러오기 실패 · 다시 시도', 'Could not load · Retry'),
              ),
            ),
          ),
          data: (stored) {
            ref.watch(catalogProvider);
            final editable = canEdit(stored);
            return ListView(
              padding: screenPadding,
              children: [
                Text(
                  stored.recipe.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                BottleColorLabel(token: stored.recipe.bottleColor),
                const SizedBox(height: 8),
                Guidance(
                  context.tr(
                    '휴리스틱 레시피 · 검증된 향 또는 안전성 예측 아님',
                    'Heuristic recipe · Not a validated scent or safety prediction',
                  ),
                ),
                Text(
                  '${stored.recipe.dataVersion} · ${stored.recipe.engineVersion ?? context.tr('엔진 버전 미기록', 'Engine version not recorded')}',
                ),
                const SizedBox(height: 16),
                for (final part in stored.parts)
                  Card(
                    child: ListTile(
                      title: Text(
                        '${part.ingredientId}: ${part.relativeParts} ${context.tr('상대 비율', 'parts')}',
                      ),
                      subtitle: Text(
                        '${context.tr('저장된 출처 참조', 'Saved source references')}: ${part.sourceRefs == '[]' ? context.tr('미기록', 'Not recorded') : part.sourceRefs}',
                      ),
                    ),
                  ),
                if (!editable)
                  Guidance(
                    context.tr(
                      '카탈로그가 다르거나 사용할 수 없어 원본을 읽기 전용으로 보존합니다.',
                      'Catalog differs or is unavailable; the original is preserved read-only.',
                    ),
                  ),
                FilledButton(
                  onPressed: !editable || editing ? null : () => edit(stored),
                  child: Text(
                    context.tr(
                      '배합 / 이름 / 컬렉션 / 색상 편집',
                      'Edit blend / name / collection / color',
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    if (!await confirmDelete(
                          context,
                          context.tr(
                            '레시피를 영구 삭제합니다. 되돌릴 수 없습니다.',
                            'Permanently delete this recipe. This cannot be undone.',
                          ),
                        ) ||
                        !context.mounted) {
                      return;
                    }
                    try {
                      await ref.read(databaseProvider).deleteRecipe(id);
                      if (context.mounted) context.go('/recipes');
                    } catch (_) {
                      if (context.mounted) storageError(context);
                    }
                  },
                  child: Text(context.tr('레시피 삭제', 'Delete recipe')),
                ),
              ],
            );
          },
        ),
  );
}
