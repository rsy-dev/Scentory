import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/domain/catalog.dart';
import 'package:scentory/domain/scent_engine.dart';

const _originalParts = {'demo-sun': 0.0, 'demo-wood': 12.5};
const _unrelatedParts = {
  'demo-sun': 0.12345678912345,
  'demo-petal': 7.125,
  'demo-wood': 0.0,
};
// Map literal insertion order is intentional: Sun succeeds before Petal fails.
const _proposedParts = {'demo-sun': 0.12345678912345, 'demo-petal': 0.0};
const _marker = 'D39 later part after transactional writes';
final _originalTime = DateTime.utc(2020, 1, 2, 3, 4, 5);

Future<void> _seedRecipe(
  AppDatabase db,
  Catalog catalog,
  String id,
  Map<String, double> parts,
) async {
  await db
      .into(db.recipes)
      .insert(
        RecipesCompanion.insert(
          id: id,
          name: 'Original $id',
          dataVersion: catalog.dataVersion,
          engineVersion: const Value(ScentProfile.engineVersion),
          updatedAt: _originalTime,
          collectionId: const Value('first'),
          bottleColor: const Value('rose'),
        ),
      );
  for (final part in parts.entries) {
    await db
        .into(db.recipeParts)
        .insert(
          RecipePartsCompanion.insert(
            recipeId: id,
            ingredientId: part.key,
            relativeParts: part.value,
            // Valid existing references with whitespace, so raw-string preservation
            // is distinguishable from decoding and re-encoding the provenance.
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

List<Map<String, Object?>> _withoutTarget(
  List<Map<String, Object?>> rows,
  String target,
) => [
  for (final row in rows)
    if (!(row['table'] == 'recipes' && row['id'] == target) &&
        !(row['table'] == 'recipe_parts' && row['recipe_id'] == target))
      row,
];

Future<void> _expectOriginalLoads(
  AppDatabase db,
  Catalog catalog,
  String target, {
  required bool updating,
}) async {
  expect(await db.loadLanguage(), 'en');
  expect(await db.select(db.recipes).get(), hasLength(updating ? 2 : 1));
  for (final id in ['unrelated', if (updating) target]) {
    final stored = await db.loadRecipe(id);
    expect(stored.recipe.name, 'Original $id');
    expect(stored.recipe.bottleColor, 'rose');
    expect(stored.recipe.collectionId, 'first');
    expect(stored.recipe.updatedAt.toUtc(), _originalTime);
    expect(stored.recipe.dataVersion, catalog.dataVersion);
    expect(stored.recipe.engineVersion, ScentProfile.engineVersion);
    expect(stored.ratios, id == target ? _originalParts : _unrelatedParts);
    expect(stored.canEdit(catalog), isTrue);
  }
  if (!updating) {
    expect(
      await (db.select(db.recipes)..where((r) => r.id.equals(target))).get(),
      isEmpty,
    );
    expect(
      await (db.select(
        db.recipeParts,
      )..where((p) => p.recipeId.equals(target))).get(),
      isEmpty,
    );
  }
}

void main() {
  final catalog = Catalog.parse(
    File('assets/data/catalog.json').readAsStringSync(),
  );
  for (final updating in [false, true]) {
    final operation = updating ? 'update' : 'create';
    test(
      '$operation later-part failure restores all tables across reopen before recovery',
      () async {
        final directory = await Directory.systemTemp.createTemp(
          'recipe-$operation-rollback-',
        );
        final file = File('${directory.path}/recipes.sqlite');
        var db = AppDatabase(NativeDatabase(file));
        final target = '$operation-target';
        final proposedName = 'Recovered $operation';
        try {
          await db.saveCollection('first', 'Original collection');
          await db.saveCollection('second', 'Proposed collection');
          await db.saveLanguage('en');
          await _seedRecipe(db, catalog, 'unrelated', _unrelatedParts);
          if (updating) await _seedRecipe(db, catalog, target, _originalParts);
          await _expectOriginalLoads(db, catalog, target, updating: updating);
          final baseline = await _snapshot(db);

          // ABORT cancels only this INSERT. The application transaction must undo
          // the observed metadata write, earlier insertion and old-part deletion.
          await db.customStatement('''
          CREATE TRIGGER d39_fail_later_part BEFORE INSERT ON recipe_parts
          WHEN NEW.recipe_id = '$target' AND NEW.ingredient_id = 'demo-petal'
            AND NEW.relative_parts = 0
            AND EXISTS (
              SELECT 1 FROM recipes WHERE id = '$target'
                AND name = '$proposedName' AND bottle_color = 'blue'
                AND collection_id = 'second'
            )
            AND EXISTS (
              SELECT 1 FROM recipe_parts WHERE recipe_id = '$target'
                AND ingredient_id = 'demo-sun'
                AND relative_parts = ${_proposedParts['demo-sun']}
            )
            ${updating ? "AND NOT EXISTS (SELECT 1 FROM recipe_parts WHERE recipe_id = '$target' AND ingredient_id = 'demo-wood')" : ''}
          BEGIN SELECT RAISE(ABORT, '$_marker'); END
        ''');

          Future<void> save() => db.saveRecipe(
            id: target,
            name: proposedName,
            catalog: catalog,
            parts: _proposedParts,
            collectionId: 'second',
            bottleColor: const Value('blue'),
            updating: updating,
          );
          await expectLater(
            save(),
            throwsA(
              isA<SqliteException>().having(
                (e) => e.message,
                'message',
                _marker,
              ),
            ),
          );
          expect(await _snapshot(db), baseline);
          await _expectOriginalLoads(db, catalog, target, updating: updating);
          await db.close();
          db = AppDatabase(NativeDatabase(file));
          expect(await _snapshot(db), baseline);
          await _expectOriginalLoads(db, catalog, target, updating: updating);

          // Recovery begins only after persisted rollback has been verified.
          await db.customStatement('DROP TRIGGER d39_fail_later_part');
          final beforeSave = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          await save();
          final afterSave = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          final recovered = await _snapshot(db);
          expect(
            _withoutTarget(recovered, target),
            _withoutTarget(baseline, target),
          );

          Future<void> expectRecovery() async {
            final stored = await db.loadRecipe(target);
            expect(await db.select(db.recipes).get(), hasLength(2));
            expect(stored.recipe.id, target);
            expect(stored.recipe.name, proposedName);
            expect(stored.recipe.bottleColor, 'blue');
            expect(stored.recipe.collectionId, 'second');
            expect(stored.recipe.dataVersion, catalog.dataVersion);
            expect(stored.recipe.engineVersion, ScentProfile.engineVersion);
            expect(stored.ratios, _proposedParts);
            expect(stored.parts, hasLength(2));
            expect(stored.ratios.containsKey('demo-wood'), isFalse);
            expect(stored.canEdit(catalog), isTrue);
            final timestamp = stored.recipe.updatedAt.millisecondsSinceEpoch;
            expect(timestamp % 1000, 0);
            expect(timestamp ~/ 1000, inInclusiveRange(beforeSave, afterSave));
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
            expect((await db.loadRecipe('unrelated')).ratios, _unrelatedParts);
          }

          await expectRecovery();
          await db.close();
          db = AppDatabase(NativeDatabase(file));
          expect(await _snapshot(db), recovered);
          await expectRecovery();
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
}
