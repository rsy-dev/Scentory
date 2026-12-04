import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/data/providers.dart';
import 'package:scentory/domain/catalog.dart';
import 'package:scentory/main.dart';
import 'package:scentory/presentation/blend_screen.dart';
import 'package:scentory/presentation/recipes_screen.dart';
import 'package:scentory/presentation/language.dart';

import 'blend_widget_test.dart' show reveal;
import 'clear_blend_widget_test.dart' show NoHttp;

const saved = {'demo-sun': 0.125, 'demo-petal': 0.25, 'demo-wood': 0.0};
const different = {'demo-sun': 0.5};
const editLabel = 'Edit blend / name / collection / color';

class Harness {
  Harness(this.db, this.container, this.catalog);
  final AppDatabase db;
  final ProviderContainer container;
  FutureOr<Catalog> catalog;
  bool catalogError = false;
  GoRouter router(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(RecipeScreen)));
  Future<List<Map<String, dynamic>>> snapshot() async => [
    for (final table in ['recipes', 'recipe_parts', 'recipe_collections'])
      for (final row in await db.customSelect('SELECT * FROM $table').get())
        {'table': table, ...row.data},
  ];
}

Future<Harness> mount(
  WidgetTester tester, {
  Map<String, double> draft = different,
  bool english = true,
}) async {
  final catalog = Catalog.parse(
    File('assets/data/catalog.json').readAsStringSync(),
  );
  final db = AppDatabase(NativeDatabase.memory());
  await tester.runAsync(() async {
    await db.saveLanguage(english ? 'en' : 'ko');
    await db.saveCollection('collection', 'Examples');
    for (final id in ['selected', 'other']) {
      await db.saveRecipe(
        id: id,
        name: id,
        catalog: catalog,
        parts: saved,
        collectionId: 'collection',
        bottleColor: const Value('amber'),
      );
    }
  });
  late Harness harness;
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      catalogProvider.overrideWith((ref) {
        if (harness.catalogError) throw StateError("Unavailable");
        return harness.catalog;
      }),
    ],
  );
  harness = Harness(db, container, catalog);
  container.read(blendProvider.notifier).replace(draft);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await db.close();
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const ScentoryApp()),
  );
  await tester.pumpAndSettle();
  await reveal(tester, find.text(english ? 'My recipes' : '내 레시피'));
  await tester.tap(find.text(english ? 'My recipes' : '내 레시피'));
  await tester.pumpAndSettle();
  await reveal(tester, find.text('selected'));
  await tester.tap(find.text('selected'));
  await tester.pumpAndSettle();
  return harness;
}

Future<void> open(WidgetTester tester, {bool english = true}) async {
  final button = find.text(english ? editLabel : '배합 / 이름 / 컬렉션 / 색상 편집');
  await reveal(tester, button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  for (final (name, draft, confirm) in <(String, Map<String, double>, bool)>[
    ('empty', {}, false),
    (
      'identical reordered',
      {'demo-wood': 0, 'demo-petal': 0.25, 'demo-sun': 0.125},
      false,
    ),
    ('all zero', {'demo-sun': 0}, true),
    (
      'fractional exact difference',
      {...saved, 'demo-sun': 0.12500000000000003},
      true,
    ),
    (
      'proportional',
      {'demo-sun': 0.25, 'demo-petal': 0.5, 'demo-wood': 0},
      true,
    ),
    ('missing zero key', {'demo-sun': 0.125, 'demo-petal': 0.25}, true),
    (
      'different keys',
      {'demo-wood': 0.125, 'demo-petal': 0.25, 'demo-sun': 0},
      true,
    ),
  ]) {
    testWidgets('exact raw map gate: $name', (tester) async {
      final h = await mount(tester, draft: draft);
      final before = await tester.runAsync(h.snapshot);
      await open(tester);
      expect(find.byType(AlertDialog), confirm ? findsOneWidget : findsNothing);
      if (confirm) {
        expect(h.container.read(blendProvider), draft);
        expect(find.byType(BlendScreen), findsNothing);
        await tester.tap(find.text('Replace and edit'));
        await tester.pumpAndSettle();
      }
      expect(h.container.read(blendProvider), saved);
      expect(
        tester.widget<BlendScreen>(find.byType(BlendScreen)).stored!.recipe.id,
        'selected',
      );
      expect(await tester.runAsync(h.snapshot), before);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'cancel, barrier and system back preserve exact draft, detail and database',
    (tester) async {
      final h = await mount(tester);
      final before = await tester.runAsync(h.snapshot);
      final original = h.container.read(blendProvider);
      final routeBefore = h.router(tester).routerDelegate.currentConfiguration;
      for (final dismissal in ['cancel', 'barrier', 'back']) {
        await open(tester);
        if (dismissal == 'cancel') {
          await tester.tap(find.text('Cancel'));
        } else if (dismissal == 'barrier') {
          await tester.tapAt(const Offset(5, 5));
        } else {
          await tester.binding.handlePopRoute();
        }
        await tester.pumpAndSettle();
        expect(identical(h.container.read(blendProvider), original), isTrue);
        expect(
          h.router(tester).routerDelegate.currentConfiguration,
          routeBefore,
        );
        expect(find.byType(AlertDialog), findsNothing);
        expect(await tester.runAsync(h.snapshot), before);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, editLabel),
              )
              .onPressed,
          isNotNull,
        );
      }
    },
  );

  testWidgets(
    'repeated callbacks replace and navigate once; Save updates selected recipe',
    (tester) async {
      final h = await mount(tester);
      final before = await tester.runAsync(h.snapshot);
      final other = await tester.runAsync(() => h.db.loadRecipe('other'));
      final router = h.router(tester);
      final routesBefore =
          router.routerDelegate.currentConfiguration.matches.length;
      var changes = 0;
      final subscription = h.container.listen(
        blendProvider,
        (_, _) => changes++,
      );
      addTearDown(subscription.close);
      final callback = tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, editLabel))
          .onPressed!;
      callback();
      callback();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('Replace and edit'));
      callback();
      await tester.pumpAndSettle();
      callback();
      await tester.pumpAndSettle();
      expect(changes, 1);
      expect(
        router.routerDelegate.currentConfiguration.matches.length,
        routesBefore + 1,
      );
      expect(await tester.runAsync(h.snapshot), before);
      await reveal(tester, find.text('Save recipe'));
      await tester.tap(find.text('Save recipe'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Updated selected');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final updated = await tester.runAsync(() => h.db.loadRecipe('selected'));
      final unchanged = await tester.runAsync(() => h.db.loadRecipe('other'));
      expect(updated!.recipe.name, 'Updated selected');
      expect(updated.recipe.collectionId, 'collection');
      expect(updated.recipe.bottleColor, 'amber');
      expect(updated.ratios, saved);
      expect(
        updated.parts,
        other!.parts.map((p) => p.copyWith(recipeId: 'selected')).toList(),
      );
      expect(unchanged!.recipe, other.recipe);
      expect(unchanged.parts, other.parts);
      expect(
        (await tester.runAsync(() => h.db.select(h.db.recipes).get()))!,
        hasLength(2),
      );
      expect(find.byType(RecipeScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final state in ['loading', 'error', 'version', 'missing ingredient']) {
    testWidgets(
      'catalog $state prevents entry, including while awaiting confirmation',
      (tester) async {
        final h = await mount(tester);
        final before = await tester.runAsync(h.snapshot);
        await open(tester);
        if (state == 'loading') {
          h.catalog = Completer<Catalog>().future;
        } else if (state == 'error') {
          h.catalogError = true;
        } else {
          final json = jsonDecode(
            File('assets/data/catalog.json').readAsStringSync(),
          ) as Map<String, dynamic>;
          if (state == 'version') {
            json['dataVersion'] = 'test-incompatible';
          } else {
            (json['ingredients'] as List).removeAt(0);
          }
          h.catalog = Catalog.parse(jsonEncode(json));
        }
        h.container.invalidate(catalogProvider);
        await tester.pump();
        await tester.tap(find.text('Replace and edit'));
        await tester.pumpAndSettle();
        expect(h.container.read(blendProvider), different);
        expect(find.byType(BlendScreen), findsNothing);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, editLabel),
              )
              .onPressed,
          isNull,
        );
        expect(
          find.textContaining('Catalog differs or is unavailable'),
          findsOneWidget,
        );
        expect(await tester.runAsync(h.snapshot), before);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('disposed detail cannot replace or navigate after confirmation', (
    tester,
  ) async {
    final h = await mount(tester);
    final before = await tester.runAsync(h.snapshot);
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: Language(
          english: true,
          toggle: () async {},
          child: MaterialApp(
            navigatorKey: navigatorKey,
            home: const SizedBox(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final source = MaterialPageRoute<void>(
      builder: (_) => const RecipeScreen(id: 'selected'),
    );
    navigatorKey.currentState!.push(source);
    await tester.pumpAndSettle();
    await open(tester);
    navigatorKey.currentState!.removeRoute(source);
    await tester.pumpAndSettle();
    expect(find.byType(RecipeScreen, skipOffstage: false), findsNothing);
    await tester.tap(find.text('Replace and edit'));
    await tester.pumpAndSettle();
    expect(h.container.read(blendProvider), different);
    expect(find.byType(BlendScreen), findsNothing);
    expect(await tester.runAsync(h.snapshot), before);
    expect(tester.takeException(), isNull);
  });

  for (final english in [true, false]) {
    for (final brightness in Brightness.values) {
      testWidgets(
        'offline accessible replace dialog en=$english $brightness at 320px/2x',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final previous = HttpOverrides.current;
          HttpOverrides.global = NoHttp();
          addTearDown(() => HttpOverrides.global = previous);
          final semantics = tester.ensureSemantics();

          final h = await mount(tester, english: english);
          final before = await tester.runAsync(h.snapshot);
          await open(tester, english: english);
          final cancel = english ? 'Cancel' : '취소';
          final replace = english ? 'Replace and edit' : '교체하고 편집';
          expect(find.bySemanticsLabel(cancel), findsOneWidget);
          expect(find.bySemanticsLabel(replace), findsOneWidget);
          expect(find.text(cancel).hitTestable(), findsOneWidget);
          expect(find.text(replace).hitTestable(), findsOneWidget);
          expect(
            Theme.of(tester.element(find.byType(AlertDialog))).brightness,
            brightness,
          );
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
          expect(h.container.read(blendProvider), different);
          expect(find.byType(AlertDialog), findsNothing);
          await reveal(
            tester,
            find.text('demo-petal: 0.25 ${english ? 'parts' : '상대 비율'}'),
          );
          expect(
            find
                .textContaining(
                  english ? 'Saved source references' : '저장된 출처 참조',
                )
                .hitTestable(),
            findsWidgets,
          );
          await open(tester, english: english);
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
          expect(h.container.read(blendProvider), saved);
          expect(find.byType(BlendScreen), findsOneWidget);
          expect(await tester.runAsync(h.snapshot), before);
          expect(tester.takeException(), isNull);
          semantics.dispose();
        },
      );
    }
  }
}
