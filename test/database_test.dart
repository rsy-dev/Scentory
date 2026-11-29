import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/database.dart';

void main() {
  test(
    'schema persists recipes, enforces parts and cascades deletion',
    () async {
      final directory = await Directory.systemTemp.createTemp('scentory-test-');
      final file = File('${directory.path}/test.sqlite');
      var db = AppDatabase(NativeDatabase(file));
      try {
        await db
            .into(db.recipes)
            .insert(
              RecipesCompanion.insert(
                id: 'r1',
                name: '가상 실험',
                dataVersion: 'fictional-demo-1',
                updatedAt: DateTime(2026),
              ),
            );
        await db
            .into(db.recipeParts)
            .insert(
              RecipePartsCompanion.insert(
                recipeId: 'r1',
                ingredientId: 'demo-sun',
                relativeParts: 1,
              ),
            );
        await expectLater(
          db
              .into(db.recipeParts)
              .insert(
                RecipePartsCompanion.insert(
                  recipeId: 'missing',
                  ingredientId: 'demo-wood',
                  relativeParts: 1,
                ),
              ),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          db
              .into(db.recipeParts)
              .insert(
                RecipePartsCompanion.insert(
                  recipeId: 'r1',
                  ingredientId: 'demo-wood',
                  relativeParts: -1,
                ),
              ),
          throwsA(isA<SqliteException>()),
        );
        await db.close();
        db = AppDatabase(NativeDatabase(file));
        expect(
          (await db.select(db.recipes).get()).single.dataVersion,
          'fictional-demo-1',
        );
        expect((await db.select(db.recipeParts).get()).single.relativeParts, 1);
        await (db.delete(db.recipes)..where((r) => r.id.equals('r1'))).go();
        expect(await db.select(db.recipeParts).get(), isEmpty);
      } finally {
        await db.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
