import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/data/providers.dart';
import 'package:scentory/main.dart';
import 'package:scentory/domain/catalog.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  for (final locale in ['ko', 'en']) {
    testWidgets('$locale note filters combine, reset and expose selection', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.saveLanguage(locale);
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
      await tester.pumpAndSettle();
      final en = locale == 'en';
      await tapVisible(tester, find.text(en ? 'Browse catalog' : '도감 둘러보기'));
      final top = find.widgetWithText(ChoiceChip, en ? 'Top' : '탑');
      await tapVisible(tester, top);
      expect(tester.widget<ChoiceChip>(top).selected, isTrue);
      expect(
        tester.getSemantics(top),
        matchesSemantics(
          label: en ? 'Top' : '탑',
          isSelected: true,
          isButton: true,
          hasFocusAction: true,
          hasSelectedState: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasTapAction: true,
        ),
      );
      expect(find.text(en ? '1 item' : '1개 항목'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '  SUN ');
      await tester.pumpAndSettle();
      expect(find.text(en ? '1 item' : '1개 항목'), findsOneWidget);
      await tapVisible(
        tester,
        find.widgetWithText(ChoiceChip, en ? 'Woody' : '우디'),
      );
      expect(find.text(en ? '0 items' : '0개 항목'), findsOneWidget);
      expect(
        find.textContaining(en ? 'No matches.' : '일치하는 항목이 없습니다.'),
        findsOneWidget,
      );
      await tapVisible(tester, find.text(en ? 'Clear filters' : '필터 초기화'));
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(find.text(en ? '3 items' : '3개 항목'), findsOneWidget);
      for (final label in en ? ['Top', 'Middle', 'Base'] : ['탑', '미들', '베이스']) {
        final chip = find.widgetWithText(ChoiceChip, label);
        await tapVisible(tester, chip);
        expect(find.text(en ? '1 item' : '1개 항목'), findsOneWidget);
        await tapVisible(tester, chip);
        expect(find.text(en ? '3 items' : '3개 항목'), findsOneWidget);
      }
      await tapVisible(tester, top);
      await tapVisible(tester, find.text(en ? '한국어' : 'English'));
      expect(
        tester
            .widget<ChoiceChip>(
              find.widgetWithText(ChoiceChip, en ? '탑' : 'Top'),
            )
            .selected,
        isTrue,
      );
      expect(find.text(en ? '1개 항목' : '1 item'), findsOneWidget);
      await tapVisible(tester, find.text(en ? '가상 햇살 A' : 'Fictional Sun A'));
      await tester.scrollUntilVisible(
        find.textContaining('UNSPECIFIED'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('UNSPECIFIED'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      semantics.dispose();
    });

    testWidgets(
      '$locale filters support large text and labeled touch targets',
      (tester) async {
        final semantics = tester.ensureSemantics();
        tester.view.physicalSize = const Size(320, 1600);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        await db.saveLanguage(locale);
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
        await tester.pumpAndSettle();
        final en = locale == 'en';
        await tapVisible(tester, find.text(en ? 'Browse catalog' : '도감 둘러보기'));
        await tapVisible(
          tester,
          find.widgetWithText(ChoiceChip, en ? 'Base' : '베이스'),
        );
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await tapVisible(tester, find.text(en ? 'Clear filters' : '필터 초기화'));
        expect(find.text(en ? '3 items' : '3개 항목'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        semantics.dispose();
      },
    );
  }
}
