import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/domain/catalog.dart';
import 'package:scentory/domain/scent_engine.dart';

const _target = 'target';
const _originalParts = {'demo-sun': 0.12345678912345, 'demo-petal': 0.0};
const _replacementParts = {'demo-sun': 2.75, 'demo-wood': 0.0};
const _unrelatedParts = {'demo-petal': 7.125};
const _marker = 'D43 abort deleting old part after metadata update';
final _originalTime = DateTime.utc(2020, 1, 2, 3, 4, 5);

String _refs(Catalog catalog, String id, {bool original = true}) {
  final refs = catalog.ingredients.singleWhere((i) => i.id == id).sourceRefs;
  return original
      ? const JsonEncoder.withIndent(' ').convert(refs)
      : jsonEncode(refs);
}

Future<void> _seed(AppDatabase db, Catalog catalog) async {
  await db.saveCollection('collection', 'Original collection');
  await db.saveLanguage('en');
  for (final entry in {
    _target: _originalParts,
    'unrelated': _unrelatedParts,
  }.entries) {
    await db
        .into(db.recipes)
        .insert(
          RecipesCompanion.insert(
            id: entry.key,
            name: 'Original ${entry.key}',
            dataVersion: catalog.dataVersion,
            updatedAt: _originalTime,
            engineVersion: const Value(ScentProfile.engineVersion),
            collectionId: const Value('collection'),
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
              // Existing fixture provenance, with detectable raw whitespace.
              sourceRefs: Value(_refs(catalog, part.key)),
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
  DateTime? replacementTime,
}) async {
  expect(await db.loadLanguage(), 'en');
  for (final id in [_target, 'unrelated']) {
    final replaced = id == _target && replacementTime != null;
    final parts = id == 'unrelated'
        ? _unrelatedParts
        : replaced
        ? _replacementParts
        : _originalParts;
    final stored = await db.loadRecipe(id);
    expect(stored.recipe.id, id);
    expect(stored.recipe.name, replaced ? 'Updated target' : 'Original $id');
    expect(stored.recipe.collectionId, replaced ? null : 'collection');
    expect(stored.recipe.bottleColor, replaced ? 'blue' : 'rose');
    expect(stored.recipe.dataVersion, catalog.dataVersion);
    expect(stored.recipe.engineVersion, ScentProfile.engineVersion);
    expect(
      stored.recipe.updatedAt.toUtc(),
      replaced ? replacementTime : _originalTime,
    );
    expect(stored.canEdit(catalog), isTrue);
    expect(stored.ratios, parts);
    expect(stored.parts, hasLength(parts.length));
    for (final part in stored.parts) {
      expect(part.recipeId, id);
      expect(
        part.sourceRefs,
        _refs(catalog, part.ingredientId, original: !replaced),
      );
    }
  }
}

void main() {
  test('old-part deletion abort restores all tables across reopen before update retry', () async {
    final catalog = Catalog.parse(
      File('assets/data/catalog.json').readAsStringSync(),
    );
    final directory = await Directory.systemTemp.createTemp(
      'recipe-update-rollback-',
    );
    final file = File('${directory.path}/recipes.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    try {
      await _seed(db, catalog);
      await _expectLoads(db, catalog);
      final baseline = await _snapshot(db);
      // AFTER DELETE proves this exact old row was removed, while metadata
      // already changed and the replacement-only ingredient is still absent.
      // ABORT cancels the DELETE statement; saveRecipe must undo metadata too.
      await db.customStatement('''
          CREATE TRIGGER d43_abort_old_part AFTER DELETE ON recipe_parts
          WHEN OLD.recipe_id = '$_target' AND OLD.ingredient_id = 'demo-petal'
            AND OLD.relative_parts = 0
            AND NOT EXISTS (
              SELECT 1 FROM recipe_parts WHERE recipe_id = OLD.recipe_id
                AND ingredient_id = OLD.ingredient_id
            )
            AND NOT EXISTS (
              SELECT 1 FROM recipe_parts WHERE recipe_id = OLD.recipe_id
                AND ingredient_id = 'demo-wood'
            )
            AND EXISTS (
              SELECT 1 FROM recipes WHERE id = OLD.recipe_id
                AND name = 'Updated target' AND bottle_color = 'blue'
                AND collection_id IS NULL
                AND updated_at != ${_originalTime.millisecondsSinceEpoch ~/ 1000}
            )
          BEGIN SELECT RAISE(ABORT, '$_marker'); END
        ''');
      Future<void> save() => db.saveRecipe(
        id: _target,
        name: '  Updated target  ',
        catalog: catalog,
        parts: _replacementParts,
        bottleColor: const Value('blue'),
        updating: true,
      );
      await expectLater(
        save(),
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

      // Recovery starts only after persisted rollback is verified.
      await db.customStatement('DROP TRIGGER d43_abort_old_part');
      final before = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      await save();
      final after = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final updated = await db.loadRecipe(_target);
      final seconds = updated.recipe.updatedAt.millisecondsSinceEpoch ~/ 1000;
      expect(seconds, inInclusiveRange(before, after));
      expect(updated.recipe.updatedAt.millisecondsSinceEpoch % 1000, 0);
      expect(updated.recipe.updatedAt.toUtc(), isNot(_originalTime));
      // Construct the entire expected state from the baseline and requested
      // changes; only the bounded public-method timestamp is observed.
      final expected = [
        for (final row in baseline)
          if (row['table'] == 'recipes' && row['id'] == _target)
            {
              ...row,
              'name': 'Updated target',
              'bottle_color': 'blue',
              'collection_id': null,
              'updated_at': seconds,
            }
          else if (row['table'] == 'recipe_parts' &&
              row['recipe_id'] == _target)
            if (row['ingredient_id'] == 'demo-petal')
              {
                ...row,
                'ingredient_id': 'demo-sun',
                'relative_parts': 2.75,
                'source_refs': _refs(catalog, 'demo-sun', original: false),
              }
            else
              {
                ...row,
                'ingredient_id': 'demo-wood',
                'relative_parts': 0.0,
                'source_refs': _refs(catalog, 'demo-wood', original: false),
              }
          else
            row,
      ];
      Future<void> expectUpdated() async {
        expect(await _snapshot(db), expected);
        await _expectLoads(
          db,
          catalog,
          replacementTime: updated.recipe.updatedAt.toUtc(),
        );
      }

      await expectUpdated();
      await db.close();
      db = AppDatabase(NativeDatabase(file));
      await expectUpdated();
    } finally {
      try {
        await db.close();
      } finally {
        await directory.delete(recursive: true);
      }
    }
  });
}
