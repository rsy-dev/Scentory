import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/data/providers.dart';
import 'package:scentory/domain/catalog.dart';
import 'package:scentory/domain/scent_engine.dart';
import 'package:scentory/main.dart';
import 'package:scentory/presentation/blend_screen.dart';
import 'package:scentory/presentation/recipes_screen.dart';

import 'blend_widget_test.dart' show reveal;

const _fraction = 0.12345678912345;
const _boundary = {
  'demo-sun': 100.0,
  'demo-petal': _fraction,
  'demo-wood': 0.0,
};
const _above = {'demo-sun': 100.25, 'demo-petal': _fraction, 'demo-wood': 0.0};
const _draft = {'demo-wood': 7.125, 'demo-sun': 0.0};
final _timestamp = DateTime.utc(2020, 1, 2, 3, 4, 5);

// Synthetic fixture references, deliberately distinct from current catalog refs.
String _refs(String id, String ingredient) => '["fictional-$id-$ingredient"]';

Future<void> _seed(AppDatabase db, Catalog catalog) async {
  await db.saveCollection('collection', 'Fictional collection');
  for (final id in ['selected', 'control']) {
    await db
        .into(db.recipes)
        .insert(
          RecipesCompanion.insert(
            id: id,
            name: 'Fictional $id',
            dataVersion: catalog.dataVersion,
            engineVersion: const Value(ScentProfile.engineVersion),
            updatedAt: _timestamp,
            collectionId: const Value('collection'),
            bottleColor: Value(id == 'selected' ? 'rose' : 'blue'),
          ),
        );
    // Test-only insertion respects the real schema and its constraints.
    for (final part in (id == 'selected' ? _above : _boundary).entries) {
      await db
          .into(db.recipeParts)
          .insert(
            RecipePartsCompanion.insert(
              recipeId: id,
              ingredientId: part.key,
              relativeParts: part.value,
              sourceRefs: Value(_refs(id, part.key)),
            ),
          );
    }
  }
}

Future<List<Map<String, Object?>>> _snapshot(AppDatabase db) async => [
  for (final (table, order) in [
    ('recipes', 'id'),
    ('recipe_parts', 'recipe_id, ingredient_id'),
    ('recipe_collections', 'id'),
    ('app_preferences', 'key'),
  ])
    for (final row
        in await db.customSelect('SELECT * FROM $table ORDER BY $order').get())
      {'table': table, ...row.data},
];

void _expectFixture(StoredRecipe stored, Catalog catalog, String id) {
  expect(stored.recipe.id, id);
  expect(stored.recipe.name, 'Fictional $id');
  expect(stored.recipe.dataVersion, catalog.dataVersion);
  expect(stored.recipe.engineVersion, ScentProfile.engineVersion);
  expect(stored.recipe.updatedAt.toUtc(), _timestamp);
  expect(stored.recipe.collectionId, 'collection');
  expect(stored.recipe.bottleColor, id == 'selected' ? 'rose' : 'blue');
  expect(stored.ratios, id == 'selected' ? _above : _boundary);
  expect(stored.parts, hasLength(3));
  for (final part in stored.parts) {
    expect(catalog.ingredients.any((i) => i.id == part.ingredientId), isTrue);
    expect(part.relativeParts.isFinite, isTrue);
    expect(part.relativeParts, greaterThanOrEqualTo(0));
    expect(part.sourceRefs, _refs(id, part.ingredientId));
  }
  expect(stored.canEdit(catalog), id == 'control');
}

void main() {
  final catalog = Catalog.parse(
    File('assets/data/catalog.json').readAsStringSync(),
  );

  test('above-range snapshot survives reopen and rejected replacement; boundary updates', () async {
    final dir = await Directory.systemTemp.createTemp('stored-recipe-range-');
    final file = File('${dir.path}/recipes.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    try {
      await _seed(db, catalog);
      for (final id in ['selected', 'control']) {
        _expectFixture(await db.loadRecipe(id), catalog, id);
      }
      final before = await _snapshot(db);
      await db.close();
      db = AppDatabase(NativeDatabase(file));
      for (final id in ['selected', 'control']) {
        _expectFixture(await db.loadRecipe(id), catalog, id);
      }
      expect(await _snapshot(db), before);
      Future<void> replace(String id) => db.saveRecipe(
        id: id,
        name: 'Replacement',
        catalog: catalog,
        parts: {'demo-petal': 2.5, 'demo-wood': 0},
        collectionId: null,
        bottleColor: const Value('amber'),
        updating: true,
      );
      // Valid incoming arguments: rejection must be StateError, not ArgumentError.
      await expectLater(replace('selected'), throwsStateError);
      expect(await _snapshot(db), before);
      await replace('control');
      final updated = await db.loadRecipe('control');
      expect(updated.recipe.name, 'Replacement');
      expect(updated.recipe.collectionId, isNull);
      expect(updated.recipe.bottleColor, 'amber');
      expect(updated.ratios, {'demo-petal': 2.5, 'demo-wood': 0});
      expect(updated.canEdit(catalog), isTrue);
      _expectFixture(await db.loadRecipe('selected'), catalog, 'selected');
      expect(
        (await _snapshot(db))
            .where((r) => r['id'] != 'control' && r['recipe_id'] != 'control'),
        before.where(
          (r) => r['id'] != 'control' && r['recipe_id'] != 'control',
        ),
      );
    } finally {
      await db.close();
      await dir.delete(recursive: true);
    }
  });

  for (final english in [false, true]) {
    String tr(String ko, String en) => english ? en : ko;
    testWidgets(
      'read-only detail, cancel/back, selected deletion and boundary edit: ${english ? 'en' : 'ko'}',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            catalogProvider.overrideWith((ref) => catalog),
          ],
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
          container.dispose();
          await tester.runAsync(db.close);
        });
        await tester.runAsync(() async {
          await _seed(db, catalog);
          await db.saveLanguage(english ? 'en' : 'ko');
        });
        container.read(blendProvider.notifier).replace(_draft);
        final originalDraft = container.read(blendProvider);
        final before = (await tester.runAsync(() => _snapshot(db)))!;
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const ScentoryApp(),
          ),
        );
        await tester.pumpAndSettle();
        Future<void> tap(String text) async {
          await reveal(tester, find.text(text));
          await tester.tap(find.text(text));
          await tester.pumpAndSettle();
        }

        await tap(tr('내 레시피', 'My recipes'));
        await tap('Fictional selected');
        final router = GoRouter.of(tester.element(find.byType(RecipeScreen)));
        final detailRoute = router.routerDelegate.currentConfiguration;
        expect(
          GoRouterState.of(tester.element(find.byType(RecipeScreen))).uri.path,
          '/recipes/selected',
        );
        _expectFixture(
          (await tester.runAsync(() => db.loadRecipe('selected')))!,
          catalog,
          'selected',
        );
        for (final entry in _above.entries) {
          final raw = find.text(
            '${entry.key}: ${entry.value} ${tr('상대 비율', 'parts')}',
          );
          await reveal(tester, raw);
          expect(raw.hitTestable(), findsOneWidget);
          final refs = find.text(
            '${tr('저장된 출처 참조', 'Saved source references')}: ${_refs('selected', entry.key)}',
          );
          await reveal(tester, refs);
          expect(refs.hitTestable(), findsOneWidget);
        }
        for (final text in [
          tr(
            '휴리스틱 레시피 · 검증된 향 또는 안전성 예측 아님',
            'Heuristic recipe · Not a validated scent or safety prediction',
          ),
          tr(
            '카탈로그가 다르거나 사용할 수 없어 원본을 읽기 전용으로 보존합니다.',
            'Catalog differs or is unavailable; the original is preserved read-only.',
          ),
        ]) {
          await reveal(tester, find.text(text));
          expect(find.text(text).hitTestable(), findsOneWidget);
        }
        final editLabel = tr(
          '배합 / 이름 / 컬렉션 / 색상 편집',
          'Edit blend / name / collection / color',
        );
        final edit = find.widgetWithText(FilledButton, editLabel);
        await reveal(tester, edit);
        expect(tester.widget<FilledButton>(edit).onPressed, isNull);
        await tester.tap(edit);
        await tester.pumpAndSettle();
        Future<void> expectPreserved() async {
          expect(container.read(blendProvider), _draft);
          expect(
            identical(container.read(blendProvider), originalDraft),
            isTrue,
          );
          expect(await tester.runAsync(() => _snapshot(db)), before);
          expect(router.routerDelegate.currentConfiguration, detailRoute);
          expect(find.byType(RecipeScreen), findsOneWidget);
          expect(find.byType(BlendScreen), findsNothing);
          expect(find.byType(AlertDialog), findsNothing);
        }

        await expectPreserved();
        for (final dismissal in ['cancel', 'back']) {
          await tap(tr('레시피 삭제', 'Delete recipe'));
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(
            find.text(
              tr(
                '레시피를 영구 삭제합니다. 되돌릴 수 없습니다.',
                'Permanently delete this recipe. This cannot be undone.',
              ),
            ),
            findsOneWidget,
          );
          if (dismissal == 'cancel') {
            await tester.tap(find.text(tr('취소', 'Cancel')));
          } else {
            await tester.binding.handlePopRoute();
          }
          await tester.pumpAndSettle();
          await expectPreserved();
        }
        await tap(tr('레시피 삭제', 'Delete recipe'));
        await tester.tap(find.text(tr('삭제', 'Delete')));
        await tester.pumpAndSettle();
        expect(router.routerDelegate.currentConfiguration.uri.path, '/recipes');
        expect(find.byType(RecipesScreen), findsOneWidget);
        expect(find.byType(RecipeScreen), findsNothing);
        expect(
          await tester.runAsync(() => _snapshot(db)),
          before
              .where(
                (r) => r['id'] != 'selected' && r['recipe_id'] != 'selected',
              )
              .toList(),
        );
        expect(identical(container.read(blendProvider), originalDraft), isTrue);
        expect(container.read(blendProvider), _draft);
        _expectFixture(
          (await tester.runAsync(() => db.loadRecipe('control')))!,
          catalog,
          'control',
        );
        // A working editor entry at exactly 100 rules out blanket disabling.
        final afterDelete = await tester.runAsync(() => _snapshot(db));
        await tap('Fictional control');
        await reveal(tester, edit);
        expect(tester.widget<FilledButton>(edit).onPressed, isNotNull);
        await tester.tap(edit);
        await tester.pumpAndSettle();
        expect(
          find.text(tr('현재 배합을 교체할까요?', 'Replace current blend?')),
          findsOneWidget,
        );
        expect(identical(container.read(blendProvider), originalDraft), isTrue);
        await tester.tap(find.text(tr('교체하고 편집', 'Replace and edit')));
        await tester.pumpAndSettle();
        expect(
          GoRouterState.of(tester.element(find.byType(BlendScreen))).uri.path,
          '/blend',
        );
        expect(container.read(blendProvider), _boundary);
        expect(
          tester
              .widget<BlendScreen>(find.byType(BlendScreen))
              .stored!
              .recipe
              .id,
          'control',
        );
        expect(await tester.runAsync(() => _snapshot(db)), afterDelete);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
