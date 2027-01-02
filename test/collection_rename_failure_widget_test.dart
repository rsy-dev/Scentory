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
import 'package:scentory/presentation/recipes_screen.dart';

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
                const JsonEncoder.withIndent(' ').convert(
                  catalog.ingredients
                      .singleWhere((i) => i.id == part.key)
                      .sourceRefs,
                ),
              ),
            ),
          );
    }
  }
  await _expectSeedLoads(db, catalog);
}

Future<void> _expectSeedLoads(AppDatabase db, Catalog catalog) async {
  expect(await db.select(db.recipes).get(), hasLength(4));
  for (final entry in _memberships.entries) {
    final stored = await db.loadRecipe(entry.key);
    expect(stored.recipe.name, 'Fictional ${entry.key}');
    expect(stored.recipe.collectionId, entry.value);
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
        const JsonEncoder.withIndent(' ').convert(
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

List<Map<String, Object?>> _afterRename(List<Map<String, Object?>> before) => [
  for (final row in before)
    if (row['table'] == 'recipe_collections' && row['id'] == 'selected')
      {...row, 'name': 'Renamed collection'}
    else
      {...row},
];

// Local UI navigation helper; no shared test helper changes.
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 5000));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final language in ['ko', 'en']) {
    String tr(String ko, String en) => language == 'en' ? en : ko;
    testWidgets(
      'collection rename failure preserves filter and explicit retry: $language',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        final catalog = Catalog.parse(
          File('assets/data/catalog.json').readAsStringSync(),
        );
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            catalogProvider.overrideWith((ref) => catalog),
          ],
        );
        addTearDown(() async {
          try {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
          } finally {
            container.dispose();
            await tester.runAsync(db.close);
          }
        });
        await tester.runAsync(() => _seed(db, catalog, language));
        final before = (await tester.runAsync(() => _snapshot(db)))!;
        for (final (table, count) in [
          ('recipes', 4),
          ('recipe_parts', 12),
          ('recipe_collections', 2),
          ('app_preferences', 1),
        ]) {
          expect(
            before.where((row) => row['table'] == table),
            hasLength(count),
          );
        }
        expect(before.where((row) => row['table'] == 'recipe_collections'), [
          {
            'table': 'recipe_collections',
            'id': 'other',
            'name': 'Surviving collection',
          },
          {
            'table': 'recipe_collections',
            'id': 'selected',
            'name': 'Selected collection',
          },
        ]);
        expect(before.where((row) => row['table'] == 'app_preferences'), [
          {'table': 'app_preferences', 'key': 'language', 'value': language},
        ]);
        // Derived before any rename, never from an observed recovery snapshot.
        final expectedAfterRename = _afterRename(before);
        container.read(blendProvider.notifier).replace(_draft);
        final originalDraft = Map<String, double>.of(
          container.read(blendProvider),
        );
        expect(originalDraft, _draft);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const ScentoryApp(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(tr('내 레시피', 'My recipes')));
        await tester.pumpAndSettle();
        final library = find.byType(RecipesScreen);
        final libraryState = tester.state(library);
        Finder chip(String name) => find.widgetWithText(ChoiceChip, name);
        Future<void> select(String name) async {
          await _reveal(tester, chip(name));
          await tester.tap(chip(name));
          await tester.pumpAndSettle();
          expect(tester.widget<ChoiceChip>(chip(name)).selected, isTrue);
        }

        Future<void> expectCards(Set<String> ids) async {
          for (final id in _memberships.keys) {
            final card = find.widgetWithText(InkWell, 'Fictional $id');
            expect(card, ids.contains(id) ? findsOneWidget : findsNothing);
            if (ids.contains(id)) {
              await _reveal(tester, card);
              expect(card.hitTestable(), findsOneWidget);
            }
          }
        }

        final selectedRow = find.widgetWithText(
          ListTile,
          'Selected collection',
        );
        final renameAction = find.descendant(
          of: selectedRow,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is IconButton &&
                widget.tooltip == tr('컬렉션 이름 변경', 'Rename collection'),
          ),
        );
        Future<void> expectPreserved() async {
          expect(await tester.runAsync(() => _snapshot(db)), before);
          expect(container.read(blendProvider), originalDraft);
          expect(tester.takeException(), isNull);
        }

        Future<void> expectSelectedLibrary() async {
          expect(library, findsOneWidget);
          expect(tester.state(library), same(libraryState));
          expect(find.byType(AlertDialog), findsNothing);
          expect(
            tester.widget<ChoiceChip>(chip('Selected collection')).selected,
            isTrue,
          );
          await expectCards({'first', 'second'});
          await _reveal(tester, renameAction);
          expect(selectedRow, findsOneWidget);
          expect(chip('Renamed collection'), findsNothing);
          expect(
            find.widgetWithText(ListTile, 'Renamed collection'),
            findsNothing,
          );
          expect(renameAction.hitTestable(), findsOneWidget);
          expect(tester.widget<IconButton>(renameAction).onPressed, isNotNull);
          await expectPreserved();
        }

        final nameField = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        );
        Future<void> openRename() async {
          await _reveal(tester, renameAction);
          await tester.tap(renameAction);
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(nameField, findsOneWidget);
          expect(
            tester.widget<TextFormField>(nameField).controller!.text,
            'Selected collection',
          );
          await expectPreserved();
        }

        Future<void> answer(String label) async {
          await tester.tap(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text(label),
            ),
          );
          await tester.pumpAndSettle();
        }

        await select('Selected collection');
        final management = find.widgetWithText(
          ExpansionTile,
          tr('컬렉션 관리', 'Collections'),
        );
        await _reveal(tester, management);
        await tester.tap(find.text(tr('컬렉션 관리', 'Collections')));
        await tester.pumpAndSettle();
        await expectSelectedLibrary();
        expect(find.byType(SnackBar), findsNothing);
        await tester.runAsync(
          () => db.customStatement("""
          CREATE TRIGGER d46_abort_collection_rename BEFORE UPDATE OF name ON recipe_collections
          WHEN OLD.id = 'selected' AND NEW.name = 'Renamed collection'
          BEGIN SELECT RAISE(ABORT, 'D46 target collection rename denied'); END
        """),
        );
        await openRename();
        await tester.enterText(nameField, '  Renamed collection  ');
        await answer(tr('저장', 'Save'));
        expect(find.byType(AlertDialog), findsNothing);
        expect(
          find.descendant(
            of: find.byType(SnackBar),
            matching: find.text(
              tr(
                '저장소 작업에 실패했습니다. 다시 시도하세요.',
                'Storage operation failed. Please try again.',
              ),
            ),
          ),
          findsOneWidget,
        );
        await expectSelectedLibrary();

        // Remove the handled error before assessing fresh recovery feedback.
        ScaffoldMessenger.of(tester.element(library)).removeCurrentSnackBar();
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
        await tester.runAsync(
          () => db.customStatement('DROP TRIGGER d46_abort_collection_rename'),
        );
        await openRename();
        await tester.enterText(nameField, '  Renamed collection  ');
        await answer(tr('취소', 'Cancel'));
        await expectSelectedLibrary();
        expect(find.byType(SnackBar), findsNothing);
        await openRename();
        await tester.enterText(nameField, '  Renamed collection  ');
        await answer(tr('저장', 'Save'));
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.state(library), same(libraryState));
        expect(chip('Selected collection'), findsNothing);
        expect(selectedRow, findsNothing);
        expect(
          tester.widget<ChoiceChip>(chip('Renamed collection')).selected,
          isTrue,
        );
        Future<void> expectRecovered() async {
          expect(
            await tester.runAsync(() => _snapshot(db)),
            expectedAfterRename,
          );
          expect(container.read(blendProvider), originalDraft);
          expect(find.byType(SnackBar), findsNothing);
          expect(tester.takeException(), isNull);
        }

        expect(
          find.widgetWithText(ListTile, 'Renamed collection'),
          findsOneWidget,
        );
        await expectCards({'first', 'second'});
        await expectRecovered();
        await select(tr('전체', 'All'));
        await expectCards(_memberships.keys.toSet());
        await expectRecovered();
        await select(tr('미분류', 'Unfiled'));
        await expectCards({'unfiled'});
        await expectRecovered();
        await select('Surviving collection');
        await expectCards({'survivor'});
        await expectRecovered();
        await select('Renamed collection');
        await expectCards({'first', 'second'});
        await expectRecovered();
      },
    );
  }
}
