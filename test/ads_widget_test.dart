import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/ad_sdk.dart';
import 'package:scentory/data/ads.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/data/providers.dart';
import 'package:scentory/main.dart';

import 'support/fake_ad_sdk.dart';

Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 200, maxScrolls: 100);
  await Scrollable.ensureVisible(tester.element(finder), alignment: .5);
  await tester.pumpAndSettle();
}

Future<void> mount(
  WidgetTester tester,
  AdsController ads,
  String locale,
) async {
  final db = AppDatabase(NativeDatabase.memory());
  await db.saveLanguage(locale);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        adsControllerProvider.overrideWith((ref) => ads),
      ],
      child: const ScentoryApp(),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    ads.dispose();
    await db.close();
  });
}

void main() {
  for (final locale in ['ko', 'en']) {
    final en = locale == 'en';
    testWidgets('$locale neutral choices and required privacy at 320px/2x', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final semantics = tester.ensureSemantics();
      final sdk = FakeAdSdk()..decision = AdConsentDecision.indeterminate;
      final ads = AdsController(productionEnabled: false, sdk: sdk);
      ads.bindPersistence(load: () async => 'off', save: (_) async {});
      await mount(tester, ads, locale);
      final settings = find.text(en ? 'Settings and privacy' : '설정 및 개인정보');
      await reveal(tester, settings);
      await tester.tap(settings);
      await tester.pumpAndSettle();
      for (final choice in [
        en ? 'Skip' : '건너뛰기',
        en ? 'Under 18' : '18세 미만',
        en ? 'Adult' : '성인',
      ]) {
        final preferences = find.byKey(const ValueKey('ads-eligibility'));
        await reveal(tester, preferences);
        // Simulate repeated activation before the route has been painted.
        final open = tester.widget<OutlinedButton>(preferences).onPressed!;
        open();
        open();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(FilledButton),
          ),
          findsNothing,
        );
        for (final label in [
          en ? 'Skip' : '건너뛰기',
          en ? 'Under 18' : '18세 미만',
          en ? 'Adult' : '성인',
        ]) {
          final button = find.widgetWithText(TextButton, label);
          await tester.ensureVisible(button);
          await tester.pumpAndSettle();
          expect(
            tester.getSemantics(button),
            matchesSemantics(
              label: label,
              isButton: true,
              isEnabled: true,
              hasEnabledState: true,
              isFocusable: true,
              hasFocusAction: true,
              hasTapAction: true,
            ),
          );
        }
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await tester.tap(find.widgetWithText(TextButton, choice));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (choice != (en ? 'Adult' : '성인')) expect(sdk.calls, isEmpty);
      }
      expect(sdk.calls, ['update', 'privacyRequired', 'form', 'decision']);
      expect(find.byKey(const ValueKey('home-adaptive-banner')), findsNothing);
      final off = find.byKey(const ValueKey('ads-disable'));
      await reveal(tester, off);
      await tester.tap(off);
      await tester.pumpAndSettle();
      final privacy = find.byKey(const ValueKey('ads-privacy-options'));
      await reveal(tester, privacy);
      expect(
        tester.getSemantics(privacy),
        matchesSemantics(
          label: en ? 'Privacy choices' : '개인정보 선택 관리',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasFocusAction: true,
          hasTapAction: true,
        ),
      );
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.tap(privacy);
      await tester.pumpAndSettle();
      expect(sdk.calls.where((call) => call == 'privacyForm'), hasLength(1));
      expect(sdk.calls, isNot(contains('initialize')));
      expect(ads.adsEnabled, isFalse);
      semantics.dispose();
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'Home coalesces loads; background and refusal leave navigation usable',
    (tester) async {
      final sdk = FakeAdSdk();
      final ads = AdsController(productionEnabled: false, sdk: sdk);
      ads.bindPersistence(load: () async => 'off', save: (_) async {});
      await ads.selectAdult();
      final sizing = sdk.hold('size');
      await mount(tester, ads, 'en');
      await tester.pump();
      expect(sdk.calls.where((call) => call == 'size'), hasLength(1));
      sizing.complete();
      await tester.pumpAndSettle();
      expect(sdk.calls.where((call) => call == 'load'), hasLength(1));
      expect(find.text('New blend'), findsOneWidget);
      expect(find.text('Browse catalog'), findsOneWidget);
      // No platform ad view is created before the load callback.
      expect(find.byKey(const ValueKey('home-adaptive-banner')), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();
      expect(sdk.banners.single.disposals, 1);
      sdk.decision = AdConsentDecision.denied;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(sdk.calls.where((call) => call == 'update'), hasLength(2));
      expect(sdk.calls.where((call) => call == 'initialize'), hasLength(1));
      expect(sdk.calls.where((call) => call == 'load'), hasLength(1));
      await tester.tap(find.text('Browse catalog'));
      await tester.pumpAndSettle();
      expect(find.text('Bergamot'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
