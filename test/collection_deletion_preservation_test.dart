import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/data/providers.dart';
import 'package:scentory/domain/catalog.dart';
import 'package:scentory/domain/scent_engine.dart';
import 'package:scentory/main.dart';
import 'package:scentory/presentation/blend_screen.dart';

import 'blend_widget_test.dart' show reveal;

const _memberships = {
  'first': 'selected',
  'second': 'selected',
  'survivor': 'other',
  'unfiled': null,
};
const _parts = {
  'demo-sun': 12.5,
  'demo-petal': 0.12345678912345,
  'demo-wood': 0.0,
};
const _draft = {'demo-wood': 7.125, 'demo-sun': 0.0};
final _timestamp = DateTime.utc(2020, 1, 2, 3, 4, 5);

Future<void> _seed(AppDatabase db, Catalog catalog, String language) async {
  await db.saveCollection('selected', 'Selected collection');
  await db.saveCollection('other', 'Surviving collection');
  await db.saveLanguage(language);
  for (final entry in _memberships.entries) {
    await db
        .into(db.recipes)
        .insert(
          RecipesCompanion.insert(
            id: entry.key,
            name: 'Fictional ${entry.key}',
            dataVersion: catalog.dataVersion,
            engineVersion: const Value(ScentProfile.engineVersion),
            updatedAt: _timestamp.add(
              Duration(seconds: _memberships.keys.toList().indexOf(entry.key)),
            ),
            collectionId: Value(entry.value),
            bottleColor: Value(entry.key == 'first' ? 'rose' : 'blue'),
          ),
        );
    for (final part in _parts.entries) {
      await db
          .into(db.recipeParts)
          .insert(
            RecipePartsCompanion.insert(
              recipeId: entry.key,
              ingredientId: part.key,
              relativeParts: part.value,
              sourceRefs: Value(
                jsonEncode(
                  catalog.ingredients
                      .singleWhere((i) => i.id == part.key)
                      .sourceRefs,
                ),
              ),
            ),
          );
    }
  }
  await _expectLoads(db, catalog, deleted: false);
}

Future<void> _expectLoads(
  AppDatabase db,
  Catalog catalog, {
  required bool deleted,
}) async {
  expect(await db.select(db.recipes).get(), hasLength(4));
  for (final entry in _memberships.entries) {
    final stored = await db.loadRecipe(entry.key);
    expect(stored.recipe.name, 'Fictional ${entry.key}');
    expect(
      stored.recipe.collectionId,
      deleted && entry.value == 'selected' ? null : entry.value,
    );
    expect(stored.recipe.dataVersion, catalog.dataVersion);
    expect(stored.recipe.engineVersion, ScentProfile.engineVersion);
    expect(
      stored.recipe.updatedAt.toUtc(),
      _timestamp.add(
        Duration(seconds: _memberships.keys.toList().indexOf(entry.key)),
      ),
    );
    expect(stored.recipe.bottleColor, entry.key == 'first' ? 'rose' : 'blue');
    expect(stored.ratios, _parts);
    expect(stored.parts, hasLength(3));
    expect(stored.canEdit(catalog), isTrue);
    for (final part in stored.parts) {
      expect(
        part.sourceRefs,
        jsonEncode(
          catalog.ingredients
              .singleWhere((i) => i.id == part.ingredientId)
              .sourceRefs,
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

List<Map<String, Object?>> _afterDeletion(List<Map<String, Object?>> before) =>
    [
      for (final row in before)
        if (!(row['table'] == 'recipe_collections' && row['id'] == 'selected'))
          if (row['table'] == 'recipes' && row['collection_id'] == 'selected')
            {...row, 'collection_id': null}
          else
            {...row},
    ];

void main() {
  final catalog = Catalog.parse(
    File('assets/data/catalog.json').readAsStringSync(),
  );

  test('populated collection deletion preserves exact rows and loads across disk reopen', () async {
    final dir = await Directory.systemTemp.createTemp(
      'collection-preservation-',
    );
    final file = File('${dir.path}/recipes.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    try {
      await _seed(db, catalog, 'en');
      final before = await _snapshot(db);
      final expected = _afterDeletion(before);
      await db.deleteCollection('selected');
      expect(await _snapshot(db), expected);
      await _expectLoads(db, catalog, deleted: true);
      await db.close();
      db = AppDatabase(NativeDatabase(file));
      expect(await _snapshot(db), expected);
      await _expectLoads(db, catalog, deleted: true);
    } finally {
      await db.close();
      await dir.delete(recursive: true);
    }
  });

  for (final language in ['ko', 'en']) {
    String tr(String ko, String en) => language == 'en' ? en : ko;
    testWidgets(
      'collection cancel/back preserve state; confirmed deletion updates filters: $language',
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
        await tester.runAsync(() => _seed(db, catalog, language));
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
        await tester.tap(find.text(tr('내 레시피', 'My recipes')));
        await tester.pumpAndSettle();

        Finder chip(String name) => find.widgetWithText(ChoiceChip, name);
        Future<void> select(String name) async {
          await reveal(tester, chip(name));
          await tester.tap(chip(name));
          await tester.pumpAndSettle();
        }

        Future<void> expectCards(Set<String> ids) async {
          // Recipe cards are InkWells, never collection-management ListTiles.
          for (final id in _memberships.keys) {
            final card = find.widgetWithText(InkWell, 'Fictional $id');
            expect(card, ids.contains(id) ? findsOneWidget : findsNothing);
            if (ids.contains(id)) {
              await reveal(tester, card);
              expect(card.hitTestable(), findsOneWidget);
            }
          }
        }

        void expectDraft() {
          expect(container.read(blendProvider), _draft);
          expect(
            identical(container.read(blendProvider), originalDraft),
            isTrue,
          );
        }

        final selectedRow = find.widgetWithText(
          ListTile,
          'Selected collection',
        );
        Future<void> openDelete() async {
          final action = find.descendant(
            of: selectedRow,
            matching: find.byTooltip(tr('컬렉션 삭제', 'Delete collection')),
          );
          await reveal(tester, action);
          expect(action, findsOneWidget);
          await tester.tap(action);
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(
            find.text(
              tr(
                '컬렉션만 삭제합니다. 레시피는 미분류로 유지됩니다.',
                'Delete only this collection. Recipes will remain unfiled.',
              ),
            ),
            findsOneWidget,
          );
        }

        await select('Selected collection');
        await expectCards({'first', 'second'});
        final management = find.widgetWithText(
          ExpansionTile,
          tr('컬렉션 관리', 'Collections'),
        );
        await reveal(tester, management);
        await tester.tap(find.text(tr('컬렉션 관리', 'Collections')));
        await tester.pumpAndSettle();
        for (final dismissal in ['cancel', 'back']) {
          await openDelete();
          if (dismissal == 'cancel') {
            await tester.tap(find.text(tr('취소', 'Cancel')));
          } else {
            await tester.binding.handlePopRoute();
          }
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsNothing);
          expect(await tester.runAsync(() => _snapshot(db)), before);
          expectDraft();
          expect(
            tester.widget<ChoiceChip>(chip('Selected collection')).selected,
            isTrue,
          );
          await expectCards({'first', 'second'});
        }
        await openDelete();
        await tester.tap(find.text(tr('삭제', 'Delete')));
        await tester.pumpAndSettle();
        expect(
          await tester.runAsync(() => _snapshot(db)),
          _afterDeletion(before),
        );
        expectDraft();
        expect(chip('Selected collection'), findsNothing);
        expect(selectedRow, findsNothing);
        expect(
          tester.widget<ChoiceChip>(chip(tr('전체', 'All'))).selected,
          isTrue,
        );
        await expectCards(_memberships.keys.toSet());
        await select(tr('미분류', 'Unfiled'));
        expect(
          tester.widget<ChoiceChip>(chip(tr('미분류', 'Unfiled'))).selected,
          isTrue,
        );
        await expectCards({'first', 'second', 'unfiled'});
        await select('Surviving collection');
        expect(
          tester.widget<ChoiceChip>(chip('Surviving collection')).selected,
          isTrue,
        );
        await expectCards({'survivor'});
        expectDraft();
        expect(
          await tester.runAsync(() => _snapshot(db)),
          _afterDeletion(before),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
