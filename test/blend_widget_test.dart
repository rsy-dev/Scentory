import 'package:drift/native.dart';
import 'package:scentory/data/database.dart';

import 'dart:io';

import 'package:scentory/data/providers.dart';
import 'package:scentory/domain/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/main.dart';
import 'package:scentory/presentation/blend_screen.dart';

Future<void> openLab(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWith((ref) {
          final db = AppDatabase(NativeDatabase.memory());
          ref.onDispose(db.close);
          return db;
        }),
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
  await tester.tap(find.text('Blending lab'));
  await tester.pumpAndSettle();
}

Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 5000));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('bilingual catalog search and filters', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) {
            final db = AppDatabase(NativeDatabase.memory());
            ref.onDispose(db.close);
            return db;
          }),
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
    await tester.tap(find.text('Browse catalog'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '햇살');
    expect(find.text('Fictional Sun A'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Fictional Petal B'), findsNothing);
    await tester.tap(find.text('Floral'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No matches'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('Fictional Petal B'), findsOneWidget);
    await tester.tap(find.text('한국어'));
    await tester.pumpAndSettle();
    expect(find.text('가상 꽃잎 B'), findsOneWidget);
  });
  testWidgets(
    'empty, live profile, invalid input, zero and missing properties',
    (tester) async {
      await openLab(tester);
      expect(find.textContaining('Unavailable: add'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('add-demo-sun')));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Citrus: 100.0%'));
      expect(find.text('Citrus: 100.0%'), findsOneWidget);
      await reveal(tester, find.byType(TextField));
      await tester.enterText(find.byType(TextField), '-1');
      await tester.pumpAndSettle();
      expect(find.textContaining('Enter a finite'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '0');
      await tester.pumpAndSettle();
      await reveal(tester, find.textContaining('Unavailable: add'));
      expect(find.textContaining('Unavailable: add'), findsOneWidget);
      await reveal(tester, find.byKey(const ValueKey('add-demo-wood')));
      await tester.tap(find.byKey(const ValueKey('add-demo-wood')));
      await tester.pumpAndSettle();
      await reveal(tester, find.textContaining('Unknown relative intensity'));
      expect(
        find.textContaining('Fictional Wood C: Unknown relative intensity'),
        findsOneWidget,
      );
      expect(find.text('Citrus: 100.0%'), findsNothing);
      await reveal(tester, find.byKey(const ValueKey('remove-demo-wood')));
      await tester.tap(find.byKey(const ValueKey('remove-demo-wood')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('parts-demo-wood')), findsNothing);
    },
  );
  testWidgets(
    'normalized profile follows engine, persists navigation and language',
    (tester) async {
      await openLab(tester);
      await tester.tap(find.byKey(const ValueKey('add-demo-sun')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('add-demo-petal')));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Floral: 66.7%'));
      expect(find.text('Citrus: 33.3%'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('한국어'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('조향 실험실'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('플로럴: 66.7%'));
      expect(find.text('시트러스: 33.3%'), findsOneWidget);
    },
  );
  testWidgets('small screen large text supports controls and semantics', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) {
            final db = AppDatabase(NativeDatabase.memory());
            ref.onDispose(db.close);
            return db;
          }),
          catalogProvider.overrideWith(
            (ref) => Catalog.parse(
              File('assets/data/catalog.json').readAsStringSync(),
            ),
          ),
        ],
        child: const ScentoryApp(),
      ),
    );
    await reveal(tester, find.text('조향 실험실'));
    await tester.tap(find.text('조향 실험실'));
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const ValueKey('add-demo-sun')));
    await tester.tap(find.byKey(const ValueKey('add-demo-sun')));
    await tester.pumpAndSettle();
    await reveal(tester, find.byType(PartsInput));
    expect(find.byType(TextField), findsOneWidget);
    await reveal(tester, find.byType(Slider));
    expect(
      tester.getSemantics(find.bySemanticsLabel('가상 햇살 A: 1.0')).value,
      contains('가상 햇살 A'),
    );
    await reveal(tester, find.text('시트러스: 100.0%'));
    expect(find.bySemanticsLabel('시트러스: 100.0%'), findsOneWidget);
    expect(tester.takeException(), isNull);
    handle.dispose();
  });
}
