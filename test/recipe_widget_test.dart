import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/data/providers.dart';
import 'package:scentory/domain/catalog.dart';
import 'package:scentory/main.dart';

void main() {
  testWidgets(
    'save, edit, collection, cancel and confirm deletion in both locales',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            catalogProvider.overrideWith(
              (ref) => Catalog.parse(
                File('assets/data/catalog.json').readAsStringSync(),
              ),
            ),
          ],
          child: const ScentoryApp(),
        ),
      );
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My recipes'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Create collection'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('bottle-color-none')), findsNothing);
      await tester.enterText(find.byType(TextFormField), 'Experiments');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New blend'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save recipe'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const ValueKey('add-demo-sun')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save recipe'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'My blend');
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Experiments').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('My blend'), findsOneWidget);
      expect(find.textContaining('Saved source references'), findsOneWidget);
      final recipe = (await db.select(db.recipes).get()).single;
      expect(recipe.collectionId, isNotNull);
      await tester.tap(find.text('Edit blend / name / collection / color'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save recipe'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Edited blend');
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unfiled').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect((await db.select(db.recipes).get()).single.name, 'Edited blend');
      expect((await db.select(db.recipes).get()).single.collectionId, isNull);
      await tester.tap(find.text('한국어'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('레시피 삭제'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(await db.select(db.recipes).get(), hasLength(1));
      await tester.tap(find.text('레시피 삭제'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('삭제'));
      await tester.pumpAndSettle();
      expect(await db.select(db.recipes).get(), isEmpty);
      final collectionsTitle = find.text('Collections').evaluate().isNotEmpty
          ? 'Collections'
          : '컬렉션 관리';
      await tester.ensureVisible(find.text(collectionsTitle));
      await tester.tap(find.text(collectionsTitle));
      await tester.pumpAndSettle();
      await tester.runAsync(() => db.watchCollections().first);
      await tester.pumpAndSettle();
      final deleteCollectionTooltip =
          find.byTooltip('Delete collection').evaluate().isNotEmpty
          ? 'Delete collection'
          : '컬렉션 삭제';
      await tester.ensureVisible(find.byTooltip(deleteCollectionTooltip));
      await tester.tap(find.byTooltip(deleteCollectionTooltip));
      await tester.pumpAndSettle();
      expect(find.textContaining('레시피는 미분류'), findsOneWidget);
      await tester.tap(find.text('삭제'));
      await tester.pumpAndSettle();
      expect(await db.select(db.recipeCollections).get(), isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await db.close();
    },
  );
}
