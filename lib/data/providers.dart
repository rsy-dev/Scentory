import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/catalog.dart';
import 'database.dart';

final catalogProvider = FutureProvider<Catalog>((ref) async {
  return Catalog.parse(
    await rootBundle.loadString('assets/data/real_catalog.json'),
  );
});

// Lazy, device-local persistent connection.
final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase(driftDatabase(name: 'scentory'));
  ref.onDispose(database.close);
  return database;
});

final recipesProvider = StreamProvider<List<Recipe>>(
  (ref) => ref.watch(databaseProvider).watchRecipes(),
);
final collectionsProvider = StreamProvider<List<RecipeCollection>>(
  (ref) => ref.watch(databaseProvider).watchCollections(),
);

// A language preference is neither advertising consent nor purchase evidence.
final languagePreferenceProvider =
    AsyncNotifierProvider<LanguagePreference, String>(LanguagePreference.new);

class LanguagePreference extends AsyncNotifier<String> {
  @override
  Future<String> build() => ref.watch(databaseProvider).loadLanguage();

  Future<void> choose(String language) async {
    await future; // Do not let a delayed initial read overwrite a selection.
    await ref.read(databaseProvider).saveLanguage(language);
    state = AsyncData(language);
  }
}
