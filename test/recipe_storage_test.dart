import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/domain/catalog.dart';
import 'package:scentory/domain/scent_engine.dart';

void main() {
  final catalog = Catalog.parse(
    File('assets/data/catalog.json').readAsStringSync(),
  );
  test(
    'v1 migration preserves exact rows and marks missing metadata unknown',
    () async {
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) {
            raw.execute(
              'CREATE TABLE recipes (id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL, data_version TEXT NOT NULL, updated_at INTEGER NOT NULL)',
            );
            raw.execute(
              'CREATE TABLE recipe_parts (recipe_id TEXT NOT NULL REFERENCES recipes(id) ON DELETE CASCADE, ingredient_id TEXT NOT NULL, relative_parts REAL NOT NULL CHECK(relative_parts > 0), PRIMARY KEY(recipe_id, ingredient_id))',
            );
            raw.execute(
              "INSERT INTO recipes VALUES ('old', '이전 배합', 'old-catalog', 123456)",
            );
            raw.execute(
              "INSERT INTO recipe_parts VALUES ('old', 'retired-ingredient', 0.12345678912345)",
            );
            raw.execute('PRAGMA user_version = 1');
          },
        ),
      );
      addTearDown(db.close);
      final old = await db.loadRecipe('old');
      expect(old.recipe.name, '이전 배합');
      expect(old.recipe.dataVersion, 'old-catalog');
      expect(old.recipe.updatedAt.millisecondsSinceEpoch, 123456000);
      expect(old.recipe.engineVersion, isNull);
      expect(old.recipe.collectionId, isNull);
      expect(old.parts.single.sourceRefs, '[]');
      expect(old.ratios, {'retired-ingredient': 0.12345678912345});
      expect(old.canEdit(catalog), isFalse);
      await expectLater(
        db.saveRecipe(
          id: 'old',
          name: 'changed',
          catalog: catalog,
          parts: {'demo-sun': 1},
          updating: true,
        ),
        throwsStateError,
      );
      expect((await db.loadRecipe('old')).recipe.name, '이전 배합');
      await db.saveRecipe(
        id: 'new',
        name: 'New',
        catalog: catalog,
        parts: {'demo-sun': 1, 'demo-wood': 0},
      );
      expect((await db.loadRecipe('new')).ratios['demo-wood'], 0);
      await db.deleteRecipe('old');
      expect(
        await (db.select(
          db.recipeParts,
        )..where((p) => p.recipeId.equals('old'))).get(),
        isEmpty,
      );
    },
  );

  test(
    'disk reopen, exact ratios, provenance, CRUD and collection deletion',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'recipe-roundtrip',
      );
      final file = File('${directory.path}/recipes.sqlite');
      var db = AppDatabase(NativeDatabase(file));
      final ratios = {
        'demo-sun': 0.12345678912345,
        'demo-petal': 99.8765432108765,
        'demo-wood': 0.0,
      };
      try {
        await db.saveCollection('c', 'Collection');
        await db.saveRecipe(
          id: 'r',
          name: '레시피',
          catalog: catalog,
          parts: ratios,
          collectionId: 'c',
        );
        await db.close();
        db = AppDatabase(NativeDatabase(file));
        var stored = await db.loadRecipe('r');
        expect(stored.ratios, ratios);
        expect(stored.recipe.collectionId, 'c');
        expect(stored.recipe.engineVersion, ScentProfile.engineVersion);
        expect(stored.recipe.dataVersion, catalog.dataVersion);
        for (final part in stored.parts) {
          expect(
            jsonDecode(part.sourceRefs),
            catalog.ingredients
                .singleWhere((i) => i.id == part.ingredientId)
                .sourceRefs,
          );
        }
        await db.saveCollection('c', 'Renamed');
        expect(
          (await db.select(db.recipeCollections).get()).single.name,
          'Renamed',
        );
        await expectLater(
          db.saveRecipe(
            id: 'r',
            name: 'rollback',
            catalog: catalog,
            parts: {'demo-sun': 2},
            collectionId: 'missing',
            updating: true,
          ),
          throwsA(isA<SqliteException>()),
        );
        expect((await db.loadRecipe('r')).ratios, ratios);
        await db.saveRecipe(
          id: 'r',
          name: 'Edited',
          catalog: catalog,
          parts: {'demo-sun': 3.141592653589793},
          collectionId: 'c',
          updating: true,
        );
        stored = await db.loadRecipe('r');
        expect(stored.recipe.name, 'Edited');
        expect(stored.ratios, {'demo-sun': 3.141592653589793});
        await db.deleteCollection('c');
        expect((await db.loadRecipe('r')).recipe.collectionId, isNull);
        await db.deleteRecipe('r');
        expect(await db.select(db.recipes).get(), isEmpty);
        expect(await db.select(db.recipeParts).get(), isEmpty);
      } finally {
        await db.close();
        await directory.delete(recursive: true);
      }
    },
  );

  test(
    'rejects invalid names, nonfinite/out-of-range/unknown/all-zero ratios',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      for (final parts in <Map<String, double>>[
        {},
        {'demo-sun': 0},
        {'demo-sun': -1},
        {'demo-sun': double.nan},
        {'demo-sun': double.infinity},
        {'demo-sun': 101},
        {'unknown': 1},
      ]) {
        await expectLater(
          db.saveRecipe(id: 'r', name: 'Valid', catalog: catalog, parts: parts),
          throwsArgumentError,
        );
      }
      for (final name in ['', '  ', 'x' * 121]) {
        await expectLater(
          db.saveRecipe(
            id: 'r',
            name: name,
            catalog: catalog,
            parts: {'demo-sun': 1},
          ),
          throwsArgumentError,
        );
        await expectLater(db.saveCollection('c', name), throwsArgumentError);
      }
      expect(await db.select(db.recipes).get(), isEmpty);
    },
  );
}
