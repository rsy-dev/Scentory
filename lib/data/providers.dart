import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/catalog.dart';
import 'database.dart';

final catalogProvider = FutureProvider<Catalog>((ref) async {
  return Catalog.parse(await rootBundle.loadString('assets/data/catalog.json'));
});

// Lazy persistent connection; recipe editing follows in D8–9.
final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase(driftDatabase(name: 'scentory'));
  ref.onDispose(database.close);
  return database;
});
