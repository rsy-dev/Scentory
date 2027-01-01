import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/data/providers.dart';
import 'package:scentory/domain/catalog.dart';
import 'package:scentory/domain/scent_engine.dart';
import 'package:scentory/main.dart';
import 'package:scentory/presentation/blend_screen.dart';
import 'package:scentory/presentation/recipes_screen.dart';

const _target = 'delete-target';
const _parts = {'demo-sun': 2.125, 'demo-petal': 0.0};
const _draft = {'demo-wood': 7.375, 'demo-sun': 0.0};

Future<void> _seed(AppDatabase db, Catalog catalog, String locale) async {
  await db.saveLanguage(locale);
  await db.saveCollection('collection', 'Fictional collection');
  for (final id in [_target, 'control']) {
    await db
        .into(db.recipes)
        .insert(
          RecipesCompanion.insert(
            id: id,
            name: 'Fictional $id',
            dataVersion: catalog.dataVersion,
            engineVersion: const Value(ScentProfile.engineVersion),
            collectionId: const Value('collection'),
            bottleColor: Value(id == _target ? 'rose' : 'blue'),
            updatedAt: DateTime.utc(2020, 1, 2, 3, 4, 5),
          ),
        );
    for (final part in (id == _target ? _parts : {'demo-wood': 3.25}).entries) {
      await db
          .into(db.recipeParts)
          .insert(
            RecipePartsCompanion.insert(
              recipeId: id,
              ingredientId: part.key,
              relativeParts: part.value,
              sourceRefs: Value(
                jsonEncode(
                  catalog.ingredients
                      .singleWhere((ingredient) => ingredient.id == part.key)
                      .sourceRefs,
                ),
              ),
            ),
          );
    }
  }
}

Future<List<Map<String, Object?>>> _snapshot(AppDatabase db) async => [
  for (final (table, order) in [
    ('recipes', 'id'),
    ('recipe_parts', 'recipe_id, ingredient_id'),
    ('recipe_collections', 'id'),
    ('app_preferences', 'key'),
  ])
    for (final row
        in await db.customSelect('SELECT * FROM $table ORDER BY $order').get())
      {'table': table, ...row.data},
];

// Match existing widget navigation conventions, keeping helpers local to D44.
Future<void> _reveal(WidgetTester tester, Finder finder) async {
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
  for (final locale in ['ko', 'en']) {
    String tr(String ko, String en) => locale == 'en' ? en : ko;
    testWidgets(
      'failed deletion preserves detail and fresh-confirmation retry: $locale',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        final catalog = Catalog.parse(
          File('assets/data/catalog.json').readAsStringSync(),
        );
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            catalogProvider.overrideWith((ref) => catalog),
          ],
        );
        addTearDown(() async {
          try {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
          } finally {
            container.dispose();
            await tester.runAsync(db.close);
          }
        });
        await tester.runAsync(() => _seed(db, catalog, locale));
        final before = (await tester.runAsync(() => _snapshot(db)))!;
        expect(before.where((row) => row['table'] == 'recipes'), hasLength(2));
        expect(
          before.where((row) => row['table'] == 'recipe_parts'),
          hasLength(3),
        );
        expect(
          before.where((row) => row['table'] == 'recipe_collections'),
          hasLength(1),
        );
        expect(before.where((row) => row['table'] == 'app_preferences'), [
          {'table': 'app_preferences', 'key': 'language', 'value': locale},
        ]);
        final expectedAfterDelete = before
            .where(
              (row) =>
                  !((row['table'] == 'recipes' && row['id'] == _target) ||
                      (row['table'] == 'recipe_parts' &&
                          row['recipe_id'] == _target)),
            )
            .toList();
        container.read(blendProvider.notifier).replace(_draft);
        final originalDraft = Map<String, double>.of(
          container.read(blendProvider),
        );
        expect(originalDraft, _draft);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const ScentoryApp(),
          ),
        );
        await tester.pumpAndSettle();
        Future<void> tap(String label) async {
          final finder = find.text(label);
          await _reveal(tester, finder);
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        await tap(tr('내 레시피', 'My recipes'));
        await tap('Fictional $_target');
        final detail = find.byType(RecipeScreen);
        final router = GoRouter.of(tester.element(detail));
        final detailState = tester.state(detail);
        final detailRoute = router.routerDelegate.currentConfiguration;
        final deleteLabel = tr('레시피 삭제', 'Delete recipe');
        final errorLabel = tr(
          '저장소 작업에 실패했습니다. 다시 시도하세요.',
          'Storage operation failed. Please try again.',
        );

        Future<void> expectDetail() async {
          expect(
            GoRouterState.of(tester.element(detail)).uri.path,
            '/recipes/$_target',
          );
          expect(router.routerDelegate.currentConfiguration, detailRoute);
          expect(detail, findsOneWidget);
          expect(tester.state(detail), same(detailState));
          expect(find.byType(RecipesScreen), findsNothing);
          expect(find.byType(AlertDialog), findsNothing);
          final identity = find.text('Fictional $_target');
          await _reveal(tester, identity);
          expect(identity.hitTestable(), findsOneWidget);
          for (final part in _parts.entries) {
            final raw = find.text(
              '${part.key}: ${part.value} ${tr('상대 비율', 'parts')}',
            );
            await _reveal(tester, raw);
            expect(raw.hitTestable(), findsOneWidget);
          }
          final delete = find.widgetWithText(TextButton, deleteLabel);
          await _reveal(tester, delete);
          expect(delete.hitTestable(), findsOneWidget);
          expect(tester.widget<TextButton>(delete).onPressed, isNotNull);
        }

        Future<void> expectPreserved() async {
          expect(await tester.runAsync(() => _snapshot(db)), before);
          expect(container.read(blendProvider), originalDraft);
          expect(tester.takeException(), isNull);
        }

        Future<void> openConfirmation() async {
          await tap(deleteLabel);
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(
            find.text(
              tr(
                '레시피를 영구 삭제합니다. 되돌릴 수 없습니다.',
                'Permanently delete this recipe. This cannot be undone.',
              ),
            ),
            findsOneWidget,
          );
          await expectPreserved();
        }

        Future<void> answer(String label) async {
          await tester.tap(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text(label),
            ),
          );
          await tester.pumpAndSettle();
        }

        await expectDetail();
        await expectPreserved();
        expect(find.byType(SnackBar), findsNothing);
        await tester.runAsync(
          () => db.customStatement('''
        CREATE TRIGGER d44_abort_recipe_delete BEFORE DELETE ON recipes
        WHEN OLD.id = '$_target'
        BEGIN SELECT RAISE(ABORT, 'D44 target recipe deletion denied'); END
      '''),
        );
        await openConfirmation();
        expect(find.byType(SnackBar), findsNothing);
        await answer(tr('삭제', 'Delete'));
        expect(find.byType(AlertDialog), findsNothing);
        expect(
          find.descendant(
            of: find.byType(SnackBar),
            matching: find.text(errorLabel),
          ),
          findsOneWidget,
        );
        await expectDetail();
        await expectPreserved();

        // Clear this handled failure explicitly; retry must not reuse stale feedback.
        ScaffoldMessenger.of(tester.element(detail)).removeCurrentSnackBar();
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
        await tester.runAsync(
          () => db.customStatement('DROP TRIGGER d44_abort_recipe_delete'),
        );
        await openConfirmation();
        await answer(tr('취소', 'Cancel'));
        await expectDetail();
        await expectPreserved();
        expect(find.byType(SnackBar), findsNothing);
        await openConfirmation();
        await answer(tr('삭제', 'Delete'));
        expect(router.routerDelegate.currentConfiguration.uri.path, '/recipes');
        expect(find.byType(RecipesScreen), findsOneWidget);
        expect(detail, findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        final control = find.text('Fictional control');
        await _reveal(tester, control);
        expect(control.hitTestable(), findsOneWidget);
        expect(find.text('Fictional $_target'), findsNothing);
        expect(await tester.runAsync(() => _snapshot(db)), expectedAfterDelete);
        expect(container.read(blendProvider), originalDraft);
        expect(find.byType(SnackBar), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
