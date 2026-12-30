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
const _marker = 'D41 abort after collection member unfiling';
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

Future<void> _expectLoads(
  AppDatabase db,
  Catalog catalog, {
  required bool collectionPresent,
}) async {
  expect(await db.loadLanguage(), 'en');
  for (final id in _parts.keys) {
    final stored = await db.loadRecipe(id);
    expect(stored.recipe.id, id);
    expect(stored.recipe.name, 'Original $id');
    expect(
      stored.recipe.collectionId,
      !collectionPresent && _membership(id) == 'first' ? null : _membership(id),
    );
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
    'collection unfiling abort restores all tables across reopen before retry',
    () async {
      final catalog = Catalog.parse(
        File('assets/data/catalog.json').readAsStringSync(),
      );
      final directory = await Directory.systemTemp.createTemp(
        'collection-delete-rollback-',
      );
      final file = File('${directory.path}/recipes.sqlite');
      var db = AppDatabase(NativeDatabase(file));
      try {
        await _seed(db, catalog);
        await _expectLoads(db, catalog, collectionPresent: true);
        final baseline = await _snapshot(db);
        // The marker requires the parent to be absent and this member to have
        // reached null membership inside the actual foreign-key action.
        await db.customStatement('''
          CREATE TRIGGER d41_abort_unfiling AFTER UPDATE OF collection_id ON recipes
          WHEN OLD.id = '$_target' AND OLD.collection_id = 'first'
            AND NEW.collection_id IS NULL
            AND EXISTS (
              SELECT 1 FROM recipes WHERE id = OLD.id AND collection_id IS NULL
            )
            AND NOT EXISTS (SELECT 1 FROM recipe_collections WHERE id = 'first')
          BEGIN SELECT RAISE(ABORT, '$_marker'); END
        ''');
        await expectLater(
          db.deleteCollection('first'),
          throwsA(
            isA<SqliteException>().having((e) => e.message, 'message', _marker),
          ),
        );
        expect(await _snapshot(db), baseline);
        await _expectLoads(db, catalog, collectionPresent: true);
        await db.close();
        db = AppDatabase(NativeDatabase(file));
        expect(await _snapshot(db), baseline);
        await _expectLoads(db, catalog, collectionPresent: true);

        // Only after persisted restoration is checked may recovery begin.
        await db.customStatement('DROP TRIGGER d41_abort_unfiling');
        await db.deleteCollection('first');
        final expected = [
          for (final row in baseline)
            if (!(row['table'] == 'recipe_collections' && row['id'] == 'first'))
              if (row['table'] == 'recipes' && row['collection_id'] == 'first')
                {...row, 'collection_id': null}
              else
                row,
        ];
        Future<void> expectDeleted() async {
          expect(await _snapshot(db), expected);
          await _expectLoads(db, catalog, collectionPresent: false);
        }

        await expectDeleted();
        await db.close();
        db = AppDatabase(NativeDatabase(file));
        await expectDeleted();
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
