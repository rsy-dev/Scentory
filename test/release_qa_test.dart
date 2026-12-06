import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/data/providers.dart';
import 'package:scentory/main.dart';

class RecoverableDatabase extends AppDatabase {
  RecoverableDatabase() : super(NativeDatabase.memory());
  bool failRecipes = true;
  bool failCollections = true;

  @override
  Stream<List<Recipe>> watchRecipes() => failRecipes
      ? Stream.error(StateError('Unavailable'))
      : super.watchRecipes();

  @override
  Stream<List<RecipeCollection>> watchCollections() => failCollections
      ? Stream.error(StateError('Unavailable'))
      : super.watchCollections();
}

Future<void> mount(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: const ScentoryApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('recipe and collection failures are distinct and recoverable', (
    tester,
  ) async {
    final db = RecoverableDatabase();
    await db.saveLanguage('en');
    await mount(tester, db);
    await tester.tap(find.text('My recipes'));
    await tester.pumpAndSettle();
    expect(
      find.text('No saved recipes. Save a blend from the lab.'),
      findsNothing,
    );
    expect(find.text('Could not load recipes. Retry'), findsOneWidget);
    expect(find.text('Could not load collections. Retry'), findsOneWidget);
    db.failRecipes = false;
    await tester.tap(find.text('Could not load recipes. Retry'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No saved recipes.'), findsOneWidget);
    expect(find.text('Could not load collections. Retry'), findsOneWidget);
    db.failCollections = false;
    await tester.tap(find.text('Could not load collections. Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Unfiled'), findsOneWidget);
    expect(find.text('Could not load collections. Retry'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });

  testWidgets(
    'bundled catalog, save, app recreation and privacy need no HTTP',
    (tester) async {
      var clients = 0;
      await HttpOverrides.runZoned(
        () async {
          final db = AppDatabase(NativeDatabase.memory());
          await db.saveLanguage('en');
          await mount(tester, db);
          await tester.tap(find.text('Browse catalog'));
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(ChoiceChip, 'Top'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), 'Sun');
          await tester.pumpAndSettle();
          await tester.tap(find.text('Fictional Sun A'));
          await tester.pumpAndSettle();
          expect(find.textContaining('not a validated scent'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.textContaining('UNSPECIFIED'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.textContaining('UNSPECIFIED'), findsOneWidget);
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Blending lab'));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('add-demo-sun')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Save recipe'));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byType(TextFormField),
            'Offline experiment',
          );
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();
          expect(find.text('Offline experiment'), findsOneWidget);
          final saved = (await db.select(db.recipes).get()).single;
          final before = await db.loadRecipe(saved.id);
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
          await mount(tester, db);
          await tester.tap(find.text('My recipes'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Offline experiment'));
          await tester.pumpAndSettle();
          expect(
            find.textContaining('Saved source references'),
            findsOneWidget,
          );
          expect((await db.loadRecipe(saved.id)).ratios, before.ratios);
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Settings and privacy'));
          await tester.pumpAndSettle();
          expect(
            find.textContaining('cannot assess allergies'),
            findsOneWidget,
          );
          await tester.scrollUntilVisible(
            find.text('Advertising and consent'),
            200,
          );
          expect(
            find.textContaining('Selecting adult does not establish legal'),
            findsOneWidget,
          );
          expect(find.byType(Switch), findsNothing);
          expect(clients, 0);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
          await db.close();
        },
        createHttpClient: (_) {
          clients++;
          throw StateError('Network is unavailable');
        },
      );
    },
  );

  for (final locale in ['ko', 'en']) {
    testWidgets(
      '$locale home meets labeled target, size and contrast guidelines',
      (tester) async {
        final handle = tester.ensureSemantics();
        final db = AppDatabase(NativeDatabase.memory());
        await db.saveLanguage(locale);
        await mount(tester, db);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        await db.close();
        handle.dispose();
      },
    );
  }
}
