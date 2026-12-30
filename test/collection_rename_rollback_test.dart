import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/domain/catalog.dart';
import 'package:scentory/domain/scent_engine.dart';

const _target = 'first-member';
const _parts = {
  _target: {'demo-sun': 0.12345678912345, 'demo-petal': 0.0, 'demo-wood': 12.5},
  'second-member': {'demo-wood': 3.25, 'demo-sun': 0.0},
  'unfiled': {'demo-petal': 1.5},
  'unrelated': {'demo-sun': 7.125, 'demo-petal': 2.0},
};
const _marker = 'D42 abort after selected collection rename';
final _timestamp = DateTime.utc(2020, 1, 2, 3, 4, 5);

String _sourceRefs(Catalog catalog, String ingredientId) =>
    const JsonEncoder.withIndent(' ').convert(
      catalog.ingredients.singleWhere((i) => i.id == ingredientId).sourceRefs,
    );

String? _membership(String id) => switch (id) {
  _target || 'second-member' => 'first',
  'unrelated' => 'second',
  _ => null,
};

Future<void> _seed(AppDatabase db, Catalog catalog) async {
  await db.saveCollection('first', 'Target collection');
  await db.saveCollection('second', 'Unrelated collection');
  await db.saveLanguage('en');
  for (final entry in _parts.entries) {
    await db
        .into(db.recipes)
        .insert(
          RecipesCompanion.insert(
            id: entry.key,
            name: 'Original ${entry.key}',
            dataVersion: catalog.dataVersion,
            engineVersion: const Value(ScentProfile.engineVersion),
            updatedAt: _timestamp,
            collectionId: Value(_membership(entry.key)),
            bottleColor: const Value('rose'),
          ),
        );
    for (final part in entry.value.entries) {
      await db
          .into(db.recipeParts)
          .insert(
            RecipePartsCompanion.insert(
              recipeId: entry.key,
              ingredientId: part.key,
              relativeParts: part.value,
              // Preserve the fixture's references with detectable raw whitespace.
              sourceRefs: Value(_sourceRefs(catalog, part.key)),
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

Future<void> _expectLoads(AppDatabase db, Catalog catalog) async {
  expect(await db.loadLanguage(), 'en');
  for (final id in _parts.keys) {
    final stored = await db.loadRecipe(id);
    expect(stored.recipe.id, id);
    expect(stored.recipe.name, 'Original $id');
    expect(stored.recipe.collectionId, _membership(id));
    expect(stored.canEdit(catalog), isTrue);
    expect(stored.recipe.bottleColor, 'rose');
    expect(stored.recipe.updatedAt.toUtc(), _timestamp);
    expect(stored.recipe.dataVersion, catalog.dataVersion);
    expect(stored.recipe.engineVersion, ScentProfile.engineVersion);
    expect(stored.ratios, _parts[id]);
    expect(stored.parts, hasLength(_parts[id]!.length));
    for (final part in stored.parts) {
      expect(part.sourceRefs, _sourceRefs(catalog, part.ingredientId));
    }
  }
}

void main() {
  test(
    'collection rename abort restores all tables across reopen before retry',
    () async {
      final catalog = Catalog.parse(
        File('assets/data/catalog.json').readAsStringSync(),
      );
      final directory = await Directory.systemTemp.createTemp(
        'collection-rename-rollback-',
      );
      final file = File('${directory.path}/recipes.sqlite');
      var db = AppDatabase(NativeDatabase(file));
      try {
        await _seed(db, catalog);
        await _expectLoads(db, catalog);
        final collections = await db.select(db.recipeCollections).get();
        expect(
          {
            for (final collection in collections)
              collection.id: collection.name,
          },
          {'first': 'Target collection', 'second': 'Unrelated collection'},
        );
        final baseline = await _snapshot(db);
        // The marker proves the selected row already has the trimmed new name
        // inside the real upsert, before SQLite aborts that statement.
        await db.customStatement('''
          CREATE TRIGGER d42_abort_rename AFTER UPDATE OF name ON recipe_collections
          WHEN OLD.id = 'first' AND NEW.id = OLD.id
            AND OLD.name = 'Target collection'
            AND NEW.name = 'Renamed collection'
            AND EXISTS (
              SELECT 1 FROM recipe_collections
              WHERE id = OLD.id AND name = NEW.name
            )
          BEGIN SELECT RAISE(ABORT, '$_marker'); END
        ''');
        await expectLater(
          db.saveCollection('first', '  Renamed collection  '),
          throwsA(
            isA<SqliteException>().having((e) => e.message, 'message', _marker),
          ),
        );
        expect(await _snapshot(db), baseline);
        await _expectLoads(db, catalog);
        await db.close();
        db = AppDatabase(NativeDatabase(file));
        expect(await _snapshot(db), baseline);
        await _expectLoads(db, catalog);

        // Only after persisted restoration is checked may recovery begin.
        await db.customStatement('DROP TRIGGER d42_abort_rename');
        await db.saveCollection('first', '  Renamed collection  ');
        final expected = [
          for (final row in baseline)
            if (row['table'] == 'recipe_collections' && row['id'] == 'first')
              {...row, 'name': 'Renamed collection'}
            else
              row,
        ];
        Future<void> expectRenamed() async {
          expect(await _snapshot(db), expected);
          await _expectLoads(db, catalog);
        }

        await expectRenamed();
        await db.close();
        db = AppDatabase(NativeDatabase(file));
        await expectRenamed();
      } finally {
        try {
          await db.close();
        } finally {
          await directory.delete(recursive: true);
        }
      }
    },
  );
}
