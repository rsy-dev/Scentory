import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/data/providers.dart';
import 'package:scentory/domain/catalog.dart';
import 'package:scentory/main.dart';
import 'package:scentory/presentation/language.dart';
import 'package:scentory/presentation/recipes_screen.dart';

void main() {
  for (final english in [false, true]) {
    String tr(String ko, String en) => english ? en : ko;
    testWidgets('color save/edit/clear/cancel and list/detail: $english', (
      tester,
    ) async {
      final dir = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('color-ui'),
      ))!;
      final file = File('${dir.path}/db.sqlite');
      var db = AppDatabase(NativeDatabase(file));
      await tester.runAsync(() => db.saveLanguage(english ? 'en' : 'ko'));
      Future<void> mount() async {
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
      }

      Future<void> tap(String text) async {
        final finder = find.text(text);
        await tester.ensureVisible(finder.last);
        await tester.tap(finder.last);
        await tester.pumpAndSettle();
      }

      Future<void> choose(String token) async {
        final finder = find.byKey(ValueKey('bottle-color-$token'));
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Future<void> edit() async {
        await tap(
          tr('배합 / 이름 / 컬렉션 / 색상 편집', 'Edit blend / name / collection / color'),
        );
        await tap(tr('레시피 저장', 'Save recipe'));
      }

      await mount();
      await tap(tr('새 배합', 'New blend'));
      await tester.tap(find.byKey(const ValueKey('add-demo-sun')));
      await tester.pumpAndSettle();
      await tap(tr('레시피 저장', 'Save recipe'));
      await tester.enterText(find.byType(TextFormField), 'Color recipe');
      expect(
        tester
            .widget<ChoiceChip>(find.byKey(const ValueKey('bottle-color-none')))
            .selected,
        isTrue,
      );
      await choose('rose');
      await tap(tr('저장', 'Save'));
      final id = (await tester.runAsync(() => db.select(db.recipes).get()))!
          .single
          .id;
      expect(
        (await tester.runAsync(() => db.loadRecipe(id)))!.recipe.bottleColor,
        'rose',
      );
      expect(
        find.textContaining(
          tr('장식용 병 색상: 분홍', 'Decorative bottle color: Rose'),
        ),
        findsOneWidget,
      );
      await edit();
      await choose('blue');
      await tap(tr('취소', 'Cancel'));
      expect(
        (await tester.runAsync(() => db.loadRecipe(id)))!.recipe.bottleColor,
        'rose',
      );
      final beforeFailure = await tester.runAsync(() => db.loadRecipe(id));
      await tester.runAsync(
        () => db.customStatement(
          "CREATE TRIGGER fail_parts BEFORE INSERT ON recipe_parts BEGIN SELECT RAISE(ABORT, 'test storage failure'); END",
        ),
      );
      await tap(tr('레시피 저장', 'Save recipe'));
      await choose('blue');
      await tap(tr('저장', 'Save'));
      expect(
        (await tester.runAsync(() => db.loadRecipe(id)))!.recipe,
        beforeFailure!.recipe,
      );
      expect(
        (await tester.runAsync(() => db.loadRecipe(id)))!.ratios,
        beforeFailure.ratios,
      );
      expect(
        find.text(
          tr(
            '저장소 작업에 실패했습니다. 다시 시도하세요.',
            'Storage operation failed. Please try again.',
          ),
        ),
        findsOneWidget,
      );
      await tester.runAsync(
        () => db.customStatement('DROP TRIGGER fail_parts'),
      );
      await tap(tr('레시피 저장', 'Save recipe'));
      await choose('blue');
      await tap(tr('저장', 'Save'));
      expect(
        (await tester.runAsync(() => db.loadRecipe(id)))!.recipe.bottleColor,
        'blue',
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.runAsync(db.close);
      db = AppDatabase(NativeDatabase(file));
      await mount();
      await tap(tr('내 레시피', 'My recipes'));
      expect(
        find.textContaining(
          tr('장식용 병 색상: 파랑', 'Decorative bottle color: Blue'),
        ),
        findsOneWidget,
      );
      await tap('Color recipe');
      expect(
        find.textContaining(
          tr('장식용 병 색상: 파랑', 'Decorative bottle color: Blue'),
        ),
        findsOneWidget,
      );
      await edit();
      await choose('none');
      await tap(tr('저장', 'Save'));
      expect(
        (await tester.runAsync(() => db.loadRecipe(id)))!.recipe.bottleColor,
        isNull,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.runAsync(db.close);
      await tester.runAsync(() => dir.delete(recursive: true));
      expect(tester.takeException(), isNull);
    });

    for (final brightness in Brightness.values) {
      testWidgets(
        '320px 2x color semantics and keyboard: $english $brightness',
        (tester) async {
          tester.view.physicalSize = const Size(320, 700);
          tester.view.devicePixelRatio = 1;
          tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
          });
          final semantics = tester.ensureSemantics();
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brightness),
              home: Language(
                english: english,
                toggle: () async {},
                child: const Scaffold(
                  body: RecipeMetadataDialog(
                    title: 'Recipe',
                    name: 'Recipe',
                    collections: [],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final blue = find.byKey(const ValueKey('bottle-color-blue'));
          await tester.ensureVisible(blue);
          await tester.pumpAndSettle();
          expect(
            tester.getSemantics(blue),
            matchesSemantics(
              label: tr('파랑', 'Blue'),
              isButton: true,
              hasEnabledState: true,
              isEnabled: true,
              hasSelectedState: true,
              isFocusable: true,
              hasTapAction: true,
              hasFocusAction: true,
            ),
          );
          final chip = tester.element(blue);
          final focus = Focus.of(chip, scopeOk: true);
          // Traverse from the focused name field to a color control, using real keys.
          focus.requestFocus();
          for (var i = 0; i < 15; i++) {
            await tester.sendKeyEvent(LogicalKeyboardKey.tab);
            await tester.pump();
            final focused = FocusManager.instance.primaryFocus?.context;
            if (focused != null &&
                focused.findAncestorWidgetOfExactType<ChoiceChip>() != null &&
                focused.findAncestorWidgetOfExactType<ChoiceChip>()!.key !=
                    const ValueKey('bottle-color-none')) {
              break;
            }
          }
          await tester.sendKeyEvent(LogicalKeyboardKey.space);
          await tester.pumpAndSettle();
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is ChoiceChip &&
                  w.selected &&
                  w.key != const ValueKey('bottle-color-none'),
            ),
            findsOneWidget,
          );
          await tester.ensureVisible(blue);
          await tester.tap(blue);
          await tester.pumpAndSettle();
          expect(
            tester.getSemantics(blue).flagsCollection.isSelected,
            Tristate.isTrue,
          );
          expect(tester.takeException(), isNull);
          semantics.dispose();
          final db = AppDatabase(NativeDatabase.memory());
          await db.saveLanguage(english ? 'en' : 'ko');
          final catalog = Catalog.parse(
            File('assets/data/catalog.json').readAsStringSync(),
          );
          await db.saveRecipe(
            id: 'large',
            name: '긴 이름 Long recipe name',
            catalog: catalog,
            parts: {'demo-sun': 1},
            bottleColor: const Value('violet'),
          );
          tester.binding.platformDispatcher.platformBrightnessTestValue =
              brightness;
          addTearDown(
            tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
          );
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
          await tester.scrollUntilVisible(
            find.text(tr('내 레시피', 'My recipes')),
            150,
          );
          await tester.ensureVisible(find.text(tr('내 레시피', 'My recipes')));
          await tester.pumpAndSettle();
          await tester.tap(find.text(tr('내 레시피', 'My recipes')));
          await tester.pumpAndSettle();
          // The initial recipe stream is asynchronous; wait for its first DB
          // snapshot before asserting the saved row on this constrained view.
          await tester.runAsync(() => db.watchRecipes().first);
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.textContaining(
              tr('장식용 병 색상: 보라', 'Decorative bottle color: Violet'),
            ),
            100,
          );
          expect(
            find.textContaining(
              tr('장식용 병 색상: 보라', 'Decorative bottle color: Violet'),
            ),
            findsOneWidget,
          );
          final savedRecipe = find.text('긴 이름 Long recipe name');
          await Scrollable.ensureVisible(
            tester.element(savedRecipe),
            alignment: 0.5,
          );
          await tester.pumpAndSettle();
          await tester.tap(savedRecipe);
          await tester.pumpAndSettle();
          expect(
            find.textContaining(
              tr('장식용 병 색상: 보라', 'Decorative bottle color: Violet'),
            ),
            findsOneWidget,
          );
          await tester.scrollUntilVisible(
            find.textContaining(tr('저장된 출처 참조', 'Saved source references')),
            150,
          );
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
          await db.close();
        },
      );
    }
  }

  testWidgets(
    'unknown color remains neutral and incompatible recipe stays read-only',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.saveLanguage('en');
      await db.saveRecipe(
        id: 'r',
        name: 'Old recipe',
        catalog: Catalog.parse(
          File('assets/data/catalog.json').readAsStringSync(),
        ),
        parts: {'demo-sun': 1},
      );
      await db.customStatement(
        "UPDATE recipes SET bottle_color = 'future', data_version = 'old'",
      );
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
      await tester.tap(find.text('My recipes'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Unknown color · Preserved'), findsOneWidget);
      await tester.tap(find.text('Old recipe'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Unknown color · Preserved'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(
                FilledButton,
                'Edit blend / name / collection / color',
              ),
            )
            .onPressed,
        isNull,
      );
      expect((await db.loadRecipe('r')).recipe.bottleColor, 'future');
      await tester.tap(find.text('Delete recipe'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(await db.select(db.recipes).get(), isEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.runAsync(db.close);
    },
  );
}
