import 'dart:io';

import 'package:scentory/domain/catalog.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/data/providers.dart';
import 'package:scentory/main.dart';
import 'package:scentory/presentation/blend_screen.dart';

void main() {
  for (final english in [false, true]) {
    for (final scale in [1.0, 2.0, 3.0]) {
      testWidgets('320px home: English=$english scale=$scale', (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        final semantics = tester.ensureSemantics();

        final db = AppDatabase(NativeDatabase.memory());
        await db.saveLanguage(english ? 'en' : 'ko');
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            catalogProvider.overrideWith(
              (ref) => Catalog.parse(
                File('assets/data/real_catalog.json').readAsStringSync(),
              ),
            ),
          ],
        );
        container.read(blendProvider.notifier).set('bergamot', 42);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const ScentoryApp(),
          ),
        );
        await tester.pumpAndSettle();
        final bloom = find.byKey(const ValueKey('home-bloom'));
        await tester.scrollUntilVisible(bloom, 150);
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsLabel(
            english
                ? 'Decorative illustration for scent exploration'
                : '향 탐색을 나타내는 장식 그래픽',
          ),
          findsOneWidget,
        );
        expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
        expect(tester.hasRunningAnimations, isFalse);
        for (final label in [
          english ? 'New blend' : '새 배합',
          english ? 'Browse catalog' : '도감 둘러보기',
          english ? 'My recipes' : '내 레시피',
          english ? 'Settings and privacy' : '설정 및 개인정보',
        ]) {
          await tester.scrollUntilVisible(find.text(label), 100);
          await Scrollable.ensureVisible(
            tester.element(find.text(label)),
            alignment: .5,
          );
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }
        final language = find.text(english ? '한국어' : 'English');
        await tester.scrollUntilVisible(language, 100);
        await tester.pumpAndSettle();
        await tester.tap(language);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text(english ? 'English' : '한국어'),
          -100,
        );
        await tester.pumpAndSettle();
        expect(find.text(english ? 'English' : '한국어'), findsOneWidget);
        await tester.tap(find.text(english ? 'English' : '한국어'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (scale == 1) {
          final action = find.text(english ? 'New blend' : '새 배합');
          await tester.scrollUntilVisible(action, -150);
          await Scrollable.ensureVisible(tester.element(action), alignment: .5);
          await tester.pumpAndSettle();
          await tester.tap(action);
          await tester.pumpAndSettle();
          expect(find.byType(BlendScreen), findsOneWidget);
          expect(container.read(blendProvider), isEmpty);
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        semantics.dispose();
        container.dispose();
        await db.close();
      });
    }
  }
}
