import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/data/providers.dart';
import 'package:scentory/domain/catalog.dart';
import 'package:scentory/domain/scent_engine.dart';
import 'package:scentory/main.dart';
import 'package:scentory/presentation/blend_screen.dart';
import 'package:scentory/presentation/language.dart';

import 'blend_widget_test.dart' show openLab, reveal;

// Fictional test-only variants; never written to the bundled catalog.
Catalog fixture({bool missing = false, bool longNames = false}) {
  final json = jsonDecode(
    File('assets/data/catalog.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final template = (json['ingredients'] as List).first as Map<String, dynamic>;
  json['ingredients'] = [
    for (final (id, note) in [
      ('z', 'zzz'),
      ('c', 'base'),
      ('b', 'top'),
      ('m', 'middle'),
      ('a', 'top'),
      ('x', 'aaa'),
      ('zero', 'absent'),
    ])
      {
        ...template,
        'id': id,
        'note': note,
        'nameEn':
            'Fictional $id${longNames ? ' long wrapping ingredient name ' * 3 : ''}',
        'nameKo': '가상 $id${longNames ? ' 긴 향료 이름 줄바꿈 ' * 3 : ''}',
        'relativeIntensity': missing && id == 'c' ? null : 1,
        'familyWeights': missing && id == 'c'
            ? <String, double>{}
            : {'시트러스': 1},
      },
  ];
  return Catalog.parse(jsonEncode(json));
}

Finder row(String id) => find.byKey(ValueKey('note-ingredient-$id'));
String rowText(WidgetTester tester, String id) =>
    tester.widget<Text>(row(id)).data!;

Future<void> profile(
  WidgetTester tester,
  Catalog catalog,
  Map<String, double> parts, {
  bool english = true,
  Brightness brightness = Brightness.light,
}) async {
  await tester.pumpWidget(
    Language(
      english: english,
      toggle: () async {},
      child: MaterialApp(
        locale: Locale(english ? 'en' : 'ko'),
        supportedLocales: const [Locale('en'), Locale('ko')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(brightness: brightness),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ProfileView(
                catalog: catalog,
                profile: estimateProfile(catalog, parts),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'whole-blend arithmetic, stable groups, fractional scale invariance',
    (tester) async {
      final catalog = fixture();
      for (final scale in [0.125, 1.0, 20.0]) {
        await profile(tester, catalog, {
          'c': scale,
          'b': 2 * scale,
          'a': scale,
          'zero': 0,
        });
        expect(find.text('Top: 75.0%'), findsOneWidget);
        expect(find.text('Base: 25.0%'), findsOneWidget);
        expect(rowText(tester, 'a'), 'Fictional a: 25.0% · Whole-blend share');
        expect(rowText(tester, 'b'), 'Fictional b: 50.0% · Whole-blend share');
        expect(rowText(tester, 'c'), 'Fictional c: 25.0% · Whole-blend share');
        expect(row('zero'), findsNothing);
        expect(find.textContaining('absent:'), findsNothing);
        expect(
          tester.getTopLeft(row('a')).dy,
          lessThan(tester.getTopLeft(row('b')).dy),
        );
        final bars = tester
            .widgetList<ProfileBar>(find.byType(ProfileBar))
            .toList();
        expect(bars.singleWhere((b) => b.label == 'Top').value, 0.75);
      }
      await profile(tester, catalog, {
        'z': 1,
        'x': 1,
        'c': 1,
        'm': 1,
        'b': 1,
        'a': 1,
      });
      expect(
        tester
            .widgetList<ProfileBar>(find.byType(ProfileBar))
            .map((b) => b.label),
        ['Citrus', 'Top', 'Middle', 'Base', 'aaa', 'zzz'],
      );
      await profile(tester, catalog, {
        'a': 1,
        'b': 1,
        'm': 1,
        'c': 1,
        'x': 1,
        'z': 1,
      }, english: false);
      expect(
        tester
            .widgetList<ProfileBar>(find.byType(ProfileBar))
            .map((b) => b.label),
        ['시트러스', '탑', '미들', '베이스', 'aaa', 'zzz'],
      );
      expect(rowText(tester, 'a'), '가상 a: 16.7% · 전체 배합 비율');
    },
  );

  testWidgets(
    'rounding, single ingredient, empty/zero and missing properties',
    (tester) async {
      final catalog = fixture(missing: true);
      await profile(tester, catalog, {'a': 1, 'b': 1, 'c': 1});
      expect(find.text('Top: 66.7%'), findsOneWidget);
      expect(
        tester
            .widgetList<ProfileBar>(find.byType(ProfileBar))
            .singleWhere((bar) => bar.label == 'Top')
            .value,
        closeTo(2 / 3, 1e-15),
      );
      expect(rowText(tester, 'a'), contains('33.3%'));
      expect(rowText(tester, 'b'), contains('33.3%'));
      expect(rowText(tester, 'c'), contains('33.3%'));
      expect(find.textContaining('due to rounding'), findsOneWidget);
      expect(
        find.textContaining('Unavailable: missing properties'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'Unknown family weights, Unknown relative intensity',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Citrus:'), findsNothing);
      await profile(tester, catalog, {'b': 0, 'a': 1});
      expect(rowText(tester, 'a'), contains('100.0%'));
      expect(row('b'), findsNothing);
      for (final parts in [
        <String, double>{},
        {'a': 0.0, 'b': 0.0},
      ]) {
        await profile(tester, catalog, parts);
        expect(find.textContaining('Unavailable: add'), findsOneWidget);
        expect(find.byType(ProfileBar), findsNothing);
        expect(row('a'), findsNothing);
        expect(row('b'), findsNothing);
      }
    },
  );

  testWidgets(
    'live additions, edits, invalid input, removal and locale change',
    (tester) async {
      await openLab(tester);
      await tester.tap(find.byKey(const ValueKey('add-demo-sun')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('add-demo-petal')));
      await tester.pumpAndSettle();
      await reveal(tester, row('demo-sun'));
      expect(rowText(tester, 'demo-sun'), contains('50.0%'));
      final field = find.descendant(
        of: find.byKey(const ValueKey('parts-demo-sun')),
        matching: find.byType(TextField),
      );
      await reveal(tester, field);
      await tester.enterText(field, '3');
      await tester.pumpAndSettle();
      await reveal(tester, row('demo-sun'));
      expect(rowText(tester, 'demo-sun'), contains('75.0%'));
      await reveal(tester, field);
      await tester.enterText(field, 'invalid');
      await tester.pumpAndSettle();
      expect(find.textContaining('Enter a finite'), findsOneWidget);
      await reveal(tester, row('demo-sun'));
      expect(rowText(tester, 'demo-sun'), contains('75.0%'));
      await tester.tap(find.text('한국어'));
      await tester.pumpAndSettle();
      expect(rowText(tester, 'demo-sun'), '가상 햇살 A: 75.0% · 전체 배합 비율');
      await reveal(tester, find.byKey(const ValueKey('remove-demo-petal')));
      await tester.tap(find.byKey(const ValueKey('remove-demo-petal')));
      await tester.pumpAndSettle();
      await reveal(tester, row('demo-sun'));
      expect(rowText(tester, 'demo-sun'), contains('100.0%'));
      expect(row('demo-petal'), findsNothing);
    },
  );

  testWidgets(
    'saved recipe edit entry displays shares without writing stored rows',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final catalog = Catalog.parse(
        File('assets/data/catalog.json').readAsStringSync(),
      );
      await db.saveLanguage('en');
      await db.saveRecipe(
        id: 'saved',
        name: 'Fictional saved blend',
        catalog: catalog,
        parts: {'demo-sun': 0.125, 'demo-petal': 0.375},
      );
      Future<List<Map<String, dynamic>>> snapshot() async => [
        for (final table in ['recipes', 'recipe_parts', 'recipe_collections'])
          for (final row in await db.customSelect('SELECT * FROM $table').get())
            {'table': table, ...row.data},
      ];
      final before = await snapshot();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            catalogProvider.overrideWith((ref) => catalog),
          ],
          child: const ScentoryApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('My recipes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fictional saved blend'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit blend / name / collection / color'));
      await tester.pumpAndSettle();
      await reveal(tester, row('demo-sun'));
      expect(rowText(tester, 'demo-sun'), contains('25.0%'));
      expect(rowText(tester, 'demo-petal'), contains('75.0%'));
      expect(await snapshot(), before);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await db.close();
    },
  );

  for (final english in [true, false]) {
    for (final brightness in Brightness.values) {
      testWidgets('offline wrapping and semantics en=$english $brightness', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final semantics = tester.ensureSemantics();
        var clients = 0;
        await HttpOverrides.runZoned(
          () async {
            await profile(
              tester,
              fixture(longNames: true),
              {'a': 1, 'b': 2, 'c': 1},
              english: english,
              brightness: brightness,
            );
            await tester.ensureVisible(row('a'));
            await tester.pumpAndSettle();
            final node = tester.getSemantics(row('a'));
            expect(node.label, rowText(tester, 'a'));
            final labels = <String>[];
            void visit(SemanticsNode node) {
              if (node.label.isNotEmpty) labels.add(node.label);
              for (final child in node.debugListChildrenInOrder(
                DebugSemanticsDumpOrder.traversalOrder,
              )) {
                visit(child);
              }
            }

            var root = node;
            while (root.parent != null) {
              root = root.parent!;
            }
            visit(root);
            final groupLabel = english ? 'Top: 75.0%' : '탑: 75.0%';
            expect(labels, contains(groupLabel));
            expect(labels, contains(node.label));
            expect(
              labels.indexOf(groupLabel),
              lessThan(labels.indexOf(node.label)),
            );
            final secondLabel = rowText(tester, 'b');
            expect(labels, contains(secondLabel));
            expect(
              labels.indexOf(node.label),
              lessThan(labels.indexOf(secondLabel)),
            );
            expect(tester.getSize(row('a')).height, greaterThan(80));
            expect(
              find.textContaining(
                english ? 'Not a time prediction' : '시간 변화 예측 아님',
              ),
              findsOneWidget,
            );
            expect(
              find.textContaining(english ? 'due to rounding' : '반올림'),
              findsOneWidget,
            );
            await tester.ensureVisible(
              find.text(english ? 'Sources and reuse rights' : '출처와 사용권'),
            );
            await tester.pumpAndSettle();
            expect(
              find
                  .text(english ? 'Sources and reuse rights' : '출처와 사용권')
                  .hitTestable(),
              findsOneWidget,
            );
            expect(find.textContaining('UNSPECIFIED'), findsOneWidget);
            expect(find.textContaining('heuristic-v1'), findsOneWidget);
            expect(tester.takeException(), isNull);
            expect(clients, 0);
          },
          createHttpClient: (_) {
            clients++;
            throw StateError('Network unavailable');
          },
        );
        semantics.dispose();
      });
    }
  }
}
