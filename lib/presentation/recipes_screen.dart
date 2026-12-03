import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/bottle_color.dart';
import '../data/database.dart';
import '../data/providers.dart';
import 'blend_screen.dart';
import 'bottle_color.dart';
import 'language.dart';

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
              if (!colorChange.present &&
                  widget.bottleColor != null &&
                  !BottleColor.values.any((c) => c.name == widget.bottleColor))
                BottleColorLabel(token: widget.bottleColor),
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
    } catch (_) {
      if (mounted) storageError(context);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.tr('내 레시피', 'My recipes')),
      leading: BackButton(onPressed: () => context.go('/')),
      actions: const [LanguageButton()],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          context.tr(
            '기기에만 저장 · 휴리스틱 탐색용',
            'Saved on this device · Heuristic exploration',
          ),
        ),
        TextButton.icon(
          onPressed: () => collection(),
          icon: const Icon(Icons.create_new_folder),
          label: Text(context.tr('컬렉션 만들기', 'Create collection')),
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
                  for (final c in collections)
                    ListTile(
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
                            tooltip: context.tr('컬렉션 삭제', 'Delete collection'),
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
                                if (mounted && filter == c.id) {
                                  setState(() => filter = null);
                                }
                              } catch (_) {
                                if (context.mounted) storageError(context);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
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
                  children: [
                    if (visible.isEmpty)
                      Text(
                        context.tr(
                          '저장된 레시피가 없습니다. 실험실에서 배합을 저장하세요.',
                          'No saved recipes. Save a blend from the lab.',
                        ),
                      ),
                    for (final r in visible)
                      Card(
                        child: ListTile(
                          title: Text(r.name),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.dataVersion),
                              BottleColorLabel(token: r.bottleColor),
                            ],
                          ),
                          onTap: () => context.push('/recipes/${r.id}'),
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

class RecipeScreen extends ConsumerWidget {
  const RecipeScreen({required this.id, super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      title: Text(context.tr('저장된 레시피', 'Saved recipe')),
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
            final catalog = ref.watch(catalogProvider).asData?.value;
            final editable = catalog != null && stored.canEdit(catalog);
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  stored.recipe.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                BottleColorLabel(token: stored.recipe.bottleColor),
                Text(
                  context.tr(
                    '휴리스틱 레시피 · 검증된 향 또는 안전성 예측 아님',
                    'Heuristic recipe · Not a validated scent or safety prediction',
                  ),
                ),
                Text(
                  '${stored.recipe.dataVersion} · ${stored.recipe.engineVersion ?? context.tr('엔진 버전 미기록', 'Engine version not recorded')}',
                ),
                for (final part in stored.parts)
                  ListTile(
                    title: Text(
                      '${part.ingredientId}: ${part.relativeParts} ${context.tr('상대 비율', 'parts')}',
                    ),
                    subtitle: Text(
                      '${context.tr('저장된 출처 참조', 'Saved source references')}: ${part.sourceRefs == '[]' ? context.tr('미기록', 'Not recorded') : part.sourceRefs}',
                    ),
                  ),
                if (!editable)
                  Text(
                    context.tr(
                      '카탈로그가 다르거나 사용할 수 없어 원본을 읽기 전용으로 보존합니다.',
                      'Catalog differs or is unavailable; the original is preserved read-only.',
                    ),
                  ),
                FilledButton(
                  onPressed: !editable
                      ? null
                      : () async {
                          ref
                              .read(blendProvider.notifier)
                              .replace(stored.ratios);
                          context.push('/blend', extra: stored);
                        },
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
