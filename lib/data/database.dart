import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/catalog.dart';
import '../domain/scent_engine.dart';
import 'bottle_color.dart';

part 'database.g.dart';

class Recipes extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get dataVersion => text()();
  TextColumn get bottleColor => text().nullable()();
  TextColumn get engineVersion => text().nullable()();
  TextColumn get collectionId => text().nullable().references(
    RecipeCollections,
    #id,
    onDelete: KeyAction.setNull,
  )();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

/// Ingredient IDs reference the versioned bundled catalog, not external data.
class RecipeParts extends Table {
  TextColumn get recipeId =>
      text().references(Recipes, #id, onDelete: KeyAction.cascade)();
  TextColumn get ingredientId => text()();
  // Drift reads this expression while generating the SQL CHECK constraint.
  RealColumn get relativeParts =>
      // ignore: recursive_getters
      real().check(relativeParts.isBiggerOrEqualValue(0))();
  TextColumn get sourceRefs => text().withDefault(const Constant('[]'))();
  @override
  Set<Column> get primaryKey => {recipeId, ingredientId};
}

class RecipeCollections extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  @override
  Set<Column> get primaryKey => {id};
}

class AppPreferences extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

class StoredRecipe {
  const StoredRecipe(this.recipe, this.parts);
  final Recipe recipe;
  final List<RecipePart> parts;
  Map<String, double> get ratios => {
    for (final part in parts) part.ingredientId: part.relativeParts,
  };
  bool canEdit(Catalog catalog) =>
      recipe.dataVersion == catalog.dataVersion &&
      parts.every(
        (part) => catalog.ingredients.any((i) => i.id == part.ingredientId),
      ) &&
      parts.every(
        (part) =>
            part.relativeParts.isFinite &&
            part.relativeParts >= 0 &&
            part.relativeParts <= 100,
      );
}

@DriftDatabase(
  tables: [Recipes, RecipeParts, RecipeCollections, AppPreferences],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);
  @override
  int get schemaVersion => 4;
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 4) await m.addColumn(recipes, recipes.bottleColor);
      if (from < 3) await m.createTable(appPreferences);
      if (from < 2) {
        await m.createTable(recipeCollections);
        await m.addColumn(recipes, recipes.engineVersion);
        await m.addColumn(recipes, recipes.collectionId);
        await m.alterTable(
          TableMigration(recipeParts, newColumns: [recipeParts.sourceRefs]),
        );
      }
    },
    beforeOpen: (_) async => customStatement('PRAGMA foreign_keys = ON'),
  );

  Future<String> loadLanguage() async {
    final row = await (select(
      appPreferences,
    )..where((p) => p.key.equals('language'))).getSingleOrNull();
    return const {'ko', 'en', 'system'}.contains(row?.value)
        ? row!.value
        : 'ko';
  }

  Future<void> saveLanguage(String value) async {
    if (!const {'ko', 'en', 'system'}.contains(value)) {
      throw ArgumentError('Unsupported language');
    }
    await into(appPreferences).insertOnConflictUpdate(
      AppPreferencesCompanion.insert(key: 'language', value: value),
    );
  }

  Future<String> loadAdEligibility() async {
    final row = await (select(
      appPreferences,
    )..where((p) => p.key.equals('ad_eligibility'))).getSingleOrNull();
    return const {'adult', 'off'}.contains(row?.value) ? row!.value : 'off';
  }

  Future<void> saveAdEligibility(String value) async {
    if (!const {'adult', 'off'}.contains(value)) {
      throw ArgumentError('Unsupported ad eligibility state');
    }
    await into(appPreferences).insertOnConflictUpdate(
      AppPreferencesCompanion.insert(key: 'ad_eligibility', value: value),
    );
  }

  Stream<List<Recipe>> watchRecipes() => (select(
    recipes,
  )..orderBy([(r) => OrderingTerm.desc(r.updatedAt)])).watch();
  Stream<List<RecipeCollection>> watchCollections() => (select(
    recipeCollections,
  )..orderBy([(c) => OrderingTerm.asc(c.name)])).watch();
  Future<StoredRecipe> loadRecipe(String id) => transaction(() async {
    final recipe = await (select(
      recipes,
    )..where((r) => r.id.equals(id))).getSingle();
    final parts = await (select(
      recipeParts,
    )..where((p) => p.recipeId.equals(id))).get();
    return StoredRecipe(recipe, parts);
  });

  /// Stores raw relative parts, never rounded percentages. Zero parts are kept.
  /// An absent color preserves existing metadata; explicit null clears it.
  Future<void> saveRecipe({
    required String id,
    required String name,
    required Catalog catalog,
    required Map<String, double> parts,
    String? collectionId,
    bool updating = false,
    Value<String?> bottleColor = const Value.absent(),
  }) async {
    if (bottleColor.present &&
        bottleColor.value != null &&
        !BottleColor.values.any((color) => color.name == bottleColor.value)) {
      throw ArgumentError('Unsupported bottle color');
    }
    final cleanName = name.trim();
    if (cleanName.isEmpty ||
        cleanName.length > 120 ||
        parts.isEmpty ||
        !parts.values.any((v) => v > 0) ||
        parts.values.any((v) => !v.isFinite || v < 0 || v > 100) ||
        parts.keys.any((id) => !catalog.ingredients.any((i) => i.id == id))) {
      throw ArgumentError('Invalid recipe name or ratios');
    }
    await transaction(() async {
      final row = RecipesCompanion.insert(
        id: id,
        name: cleanName,
        dataVersion: catalog.dataVersion,
        updatedAt: DateTime.now(),
        engineVersion: Value(ScentProfile.engineVersion),
        collectionId: Value(collectionId),
        bottleColor: bottleColor,
      );
      if (updating) {
        final existing = await loadRecipe(id);
        if (!existing.canEdit(catalog)) {
          throw StateError('Catalog version mismatch');
        }
        await (update(recipes)..where((r) => r.id.equals(id))).write(row);
        await (delete(recipeParts)..where((p) => p.recipeId.equals(id))).go();
      } else {
        await into(recipes).insert(row);
      }
      for (final entry in parts.entries) {
        final ingredient = catalog.ingredients.singleWhere(
          (i) => i.id == entry.key,
        );
        await into(recipeParts).insert(
          RecipePartsCompanion.insert(
            recipeId: id,
            ingredientId: entry.key,
            relativeParts: entry.value,
            sourceRefs: Value(jsonEncode(ingredient.sourceRefs)),
          ),
        );
      }
    });
  }

  Future<void> deleteRecipe(String id) async {
    await (delete(recipes)..where((r) => r.id.equals(id))).go();
  }

  Future<void> saveCollection(String id, String name) async {
    final value = name.trim();
    if (value.isEmpty || value.length > 120) {
      throw ArgumentError('Invalid collection name');
    }
    await into(recipeCollections).insertOnConflictUpdate(
      RecipeCollectionsCompanion.insert(id: id, name: value),
    );
  }

  Future<void> deleteCollection(String id) async {
    await (delete(recipeCollections)..where((c) => c.id.equals(id))).go();
  }
}
