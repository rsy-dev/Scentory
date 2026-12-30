import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/domain/catalog.dart';
import 'package:scentory/domain/scent_engine.dart';

const _target = 'delete-target';
const _parts = {
  _target: {'demo-sun': 0.12345678912345, 'demo-petal': 0.0, 'demo-wood': 12.5},
  'unrelated': {'demo-sun': 7.125, 'demo-petal': 2.0},
};
const _marker = 'D40 abort after cascade child deletion';
final _timestamp = DateTime.utc(2020, 1, 2, 3, 4, 5);

String _sourceRefs(Catalog catalog, String ingredientId) =>
    const JsonEncoder.withIndent(' ').convert(
      catalog.ingredients.singleWhere((i) => i.id == ingredientId).sourceRefs,
    );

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
            collectionId: Value(entry.key == _target ? 'first' : 'second'),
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
  required bool targetPresent,
}) async {
  expect(await db.loadLanguage(), 'en');
  for (final id in ['unrelated', if (targetPresent) _target]) {
    final stored = await db.loadRecipe(id);
    expect(stored.recipe.id, id);
    expect(stored.recipe.name, 'Original $id');
    expect(stored.recipe.collectionId, id == _target ? 'first' : 'second');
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
    'cascade child-delete abort restores all tables across reopen before retry',
    () async {
      final catalog = Catalog.parse(
        File('assets/data/catalog.json').readAsStringSync(),
      );
      final directory = await Directory.systemTemp.createTemp(
        'recipe-delete-rollback-',
      );
      final file = File('${directory.path}/recipes.sqlite');
      var db = AppDatabase(NativeDatabase(file));
      try {
        await _seed(db, catalog);
        await _expectLoads(db, catalog, targetPresent: true);
        final baseline = await _snapshot(db);
        // The marker proves that both this child and its parent were absent
        // inside the real cascade. No assumption about sibling order is made.
        await db.customStatement('''
          CREATE TRIGGER d40_abort_child_delete AFTER DELETE ON recipe_parts
          WHEN OLD.recipe_id = '$_target' AND OLD.ingredient_id = 'demo-petal'
            AND NOT EXISTS (SELECT 1 FROM recipes WHERE id = OLD.recipe_id)
            AND NOT EXISTS (
              SELECT 1 FROM recipe_parts
              WHERE recipe_id = OLD.recipe_id AND ingredient_id = OLD.ingredient_id
            )
          BEGIN SELECT RAISE(ABORT, '$_marker'); END
        ''');
        await expectLater(
          db.deleteRecipe(_target),
          throwsA(
            isA<SqliteException>().having((e) => e.message, 'message', _marker),
          ),
        );
        expect(await _snapshot(db), baseline);
        await _expectLoads(db, catalog, targetPresent: true);
        await db.close();
        db = AppDatabase(NativeDatabase(file));
        expect(await _snapshot(db), baseline);
        await _expectLoads(db, catalog, targetPresent: true);

        // Only after persisted restoration is checked may recovery begin.
        await db.customStatement('DROP TRIGGER d40_abort_child_delete');
        await db.deleteRecipe(_target);
        final expected = [
          for (final row in baseline)
            if (!(row['table'] == 'recipes' && row['id'] == _target) &&
                !(row['table'] == 'recipe_parts' &&
                    row['recipe_id'] == _target))
              row,
        ];
        Future<void> expectDeleted() async {
          expect(await _snapshot(db), expected);
          expect(
            await db.customSelect('''
              SELECT p.* FROM recipe_parts p LEFT JOIN recipes r ON r.id = p.recipe_id
              WHERE r.id IS NULL
            ''').get(),
            isEmpty,
          );
          await _expectLoads(db, catalog, targetPresent: false);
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
