import 'package:drift/drift.dart';

part 'database.g.dart';

class Recipes extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get dataVersion => text()();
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
      real().check(relativeParts.isBiggerThanValue(0))();
  @override
  Set<Column> get primaryKey => {recipeId, ingredientId};
}

@DriftDatabase(tables: [Recipes, RecipeParts])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);
  @override
  int get schemaVersion => 1;
  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (_) async => customStatement('PRAGMA foreign_keys = ON'),
  );
}
