import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/data/providers.dart';
import 'package:scentory/domain/catalog.dart';
import 'package:scentory/presentation/blend_screen.dart';
import 'package:scentory/presentation/language.dart';

import 'blend_widget_test.dart' show reveal;

class NoHttp extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw StateError('Network unavailable');
}

void main() {
  final catalog = Catalog.parse(
    File('assets/data/catalog.json').readAsStringSync(),
  );

  Future<ProviderContainer> mount(
    WidgetTester tester, {
    bool english = true,
    Brightness brightness = Brightness.light,
    Map<String, double> parts = const {'demo-sun': 0.125, 'demo-petal': 0},
    AppDatabase? database,
    StoredRecipe? stored,
  }) async {
    final db = database ?? AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        catalogProvider.overrideWith((ref) => catalog),
      ],
    );
    container.read(blendProvider.notifier).replace(parts);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await db.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Language(
          english: english,
          toggle: () async {},
          child: MaterialApp(
            locale: Locale(english ? 'en' : 'ko'),
            supportedLocales: const [Locale('ko'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: ThemeData(brightness: brightness),
            home: BlendScreen(stored: stored),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> openClear(WidgetTester tester, String label) async {
    await reveal(tester, find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  }

  testWidgets('cancel, barrier and back preserve raw parts and invalid text', (
    tester,
  ) async {
    final container = await mount(tester);
    final original = Map.of(container.read(blendProvider));
    final field = find.descendant(
      of: find.byKey(const ValueKey('parts-demo-sun')),
      matching: find.byType(TextField),
    );
    await reveal(tester, field);
    await tester.enterText(field, '-invalid');
    await tester.pumpAndSettle();
    for (final dismissal in ['cancel', 'barrier', 'back']) {
      await openClear(tester, 'Clear blend');
      expect(container.read(blendProvider), original);
      if (dismissal == 'cancel') {
        await tester.tap(find.text('Cancel'));
      } else if (dismissal == 'barrier') {
        await tester.tapAt(const Offset(5, 5));
      } else {
        await tester.binding.handlePopRoute();
      }
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(container.read(blendProvider), original);
      await reveal(tester, field);
      expect(tester.widget<TextField>(field).controller!.text, '-invalid');
      expect(find.textContaining('Enter a finite'), findsOneWidget);
    }
    await tester.enterText(field, '2.75');
    await tester.pumpAndSettle();
    expect(container.read(blendProvider)['demo-sun'], 2.75);
  });

  testWidgets('empty and all-zero drafts require explicit clear', (
    tester,
  ) async {
    final container = await mount(tester, parts: {});
    expect(find.text('Clear blend'), findsNothing);
    container.read(blendProvider.notifier).replace({'demo-sun': 0});
    await tester.pumpAndSettle();
    await openClear(tester, 'Clear blend');
    expect(container.read(blendProvider), {'demo-sun': 0});
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(container.read(blendProvider), isEmpty);
    expect(find.text('Clear blend'), findsNothing);
    await reveal(tester, find.textContaining('Unavailable: add'));
    expect(find.textContaining('Unavailable: add'), findsOneWidget);
  });

  testWidgets('clearing edited draft leaves every saved row unchanged', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    await tester.runAsync(() async {
      await db.saveCollection('collection', 'Examples');
      await db.saveRecipe(
        id: 'recipe',
        name: 'Example',
        catalog: catalog,
        parts: {'demo-sun': 0.125, 'demo-petal': 0},
        collectionId: 'collection',
        bottleColor: const Value('amber'),
      );
    });
    final stored = await tester.runAsync(() => db.loadRecipe('recipe'));
    Future<List<Map<String, dynamic>>> snapshot() async => [
      for (final table in ['recipes', 'recipe_parts', 'recipe_collections'])
        for (final row in await db.customSelect('SELECT * FROM $table').get())
          {'table': table, ...row.data},
    ];
    final before = await tester.runAsync(snapshot);
    final container = await mount(tester, database: db, stored: stored);
    await openClear(tester, 'Clear blend');
    expect(find.textContaining('Saved recipes stay unchanged'), findsOneWidget);
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(container.read(blendProvider), isEmpty);
    expect(await tester.runAsync(snapshot), before);
    expect(find.byType(BlendScreen), findsOneWidget);
    await reveal(tester, find.text('Save recipe'));
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Save recipe'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('clear is disabled during save and restored after cancellation', (
    tester,
  ) async {
    final container = await mount(tester, parts: {'demo-sun': 0.125});
    await tester.tap(find.text('Save recipe'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    final clear = find.widgetWithText(
      TextButton,
      'Clear blend',
      skipOffstage: false,
    );
    expect(tester.widget<TextButton>(clear).onPressed, isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await openClear(tester, 'Clear blend');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(container.read(blendProvider), {'demo-sun': 0.125});
  });

  for (final english in [true, false]) {
    for (final brightness in Brightness.values) {
      testWidgets('offline accessible clear dialog: en=$english $brightness', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final previous = HttpOverrides.current;
        HttpOverrides.global = NoHttp();
        addTearDown(() => HttpOverrides.global = previous);
        final semantics = tester.ensureSemantics();

        final container = await mount(
          tester,
          english: english,
          brightness: brightness,
          parts: {'demo-sun': 0.125},
        );
        final label = english ? 'Clear blend' : '배합 비우기';
        final cancel = english ? 'Cancel' : '취소';
        final clear = english ? 'Clear' : '비우기';
        await openClear(tester, label);
        expect(find.bySemanticsLabel(cancel), findsOneWidget);
        expect(find.bySemanticsLabel(clear), findsOneWidget);
        expect(find.text(cancel).hitTestable(), findsOneWidget);
        expect(find.text(clear).hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        // Initial keyboard activation must choose the non-destructive action.
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(container.read(blendProvider), {'demo-sun': 0.125});
        await reveal(
          tester,
          find.text(english ? 'Sources and reuse rights' : '출처와 사용권'),
        );
        expect(
          find.textContaining(
            english
                ? 'not validated scent or safety predictions'
                : '검증된 향 또는 안전성 예측이 아닙니다',
          ),
          findsOneWidget,
        );
        await openClear(tester, label);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(container.read(blendProvider), isEmpty);
        await reveal(tester, find.textContaining('heuristic-v1'));
        expect(find.textContaining('heuristic-v1'), findsOneWidget);
        expect(tester.takeException(), isNull);
        semantics.dispose();
      });
    }
  }
}
