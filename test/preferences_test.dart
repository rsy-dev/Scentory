import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/data/providers.dart';
import 'package:scentory/main.dart';

class FailingPreferencesDatabase extends AppDatabase {
  FailingPreferencesDatabase() : super(NativeDatabase.memory());
  bool failRead = true;
  bool failWrite = false;
  @override
  Future<String> loadLanguage() async {
    if (failRead) throw StateError('Storage unavailable');
    return super.loadLanguage();
  }

  @override
  Future<void> saveLanguage(String value) async {
    if (failWrite) throw StateError('Storage unavailable');
    return super.saveLanguage(value);
  }
}

void main() {
  test(
    'language persists across reopen; unknown values safely fall back',
    () async {
      final dir = await Directory.systemTemp.createTemp('scentory-language-');
      final file = File('${dir.path}/db.sqlite');
      var db = AppDatabase(NativeDatabase(file));
      try {
        expect(await db.loadLanguage(), 'ko');
        await db.saveLanguage('en');
        await db.close();
        db = AppDatabase(NativeDatabase(file));
        expect(await db.loadLanguage(), 'en');
        await expectLater(db.saveLanguage('invalid'), throwsArgumentError);
        expect(await db.loadLanguage(), 'en');
        await db.customStatement(
          "UPDATE app_preferences SET value = 'invalid'",
        );
        expect(await db.loadLanguage(), 'ko');
        await db.saveLanguage('system');
        expect(await db.loadLanguage(), 'system');
      } finally {
        await db.close();
        await dir.delete(recursive: true);
      }
    },
  );

  test('v2 upgrade preserves recipes and adds default preferences', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE recipes (id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL, data_version TEXT NOT NULL, engine_version TEXT, collection_id TEXT, updated_at INTEGER NOT NULL)',
          );
          raw.execute(
            "INSERT INTO recipes VALUES ('r', '보존', 'v2', NULL, NULL, 123)",
          );
          raw.execute('PRAGMA user_version = 2');
        },
      ),
    );
    addTearDown(db.close);
    expect(await db.loadLanguage(), 'ko');
    expect((await db.select(db.recipes).get()).single.name, '보존');
    await db.saveLanguage('en');
    expect(await db.loadLanguage(), 'en');
  });

  testWidgets('persisted locale, localized disclosure and device fallback', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    await db.saveLanguage('en');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const ScentoryApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Browse catalog'), findsOneWidget);
    await tester.tap(find.text('Settings and privacy'));
    await tester.pumpAndSettle();
    expect(find.text('Privacy notice · Draft'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('no charges occur'),
      200,
    );
    expect(find.textContaining('no charges occur'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    await tester.tap(find.text('한국어'));
    await tester.pumpAndSettle();
    expect(await db.loadLanguage(), 'ko');
    await tester.scrollUntilVisible(find.text('Pro · 준비 중'), 200);
    expect(find.text('Pro · 준비 중'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ScentoryApp)),
    );
    await container.read(languagePreferenceProvider.notifier).choose('system');
    tester.binding.platformDispatcher.localeTestValue = const Locale(
      'en',
      'GB',
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Pro · Not available'), 200);
    expect(find.text('Pro · Not available'), findsOneWidget);
    tester.binding.platformDispatcher.localeTestValue = const Locale('fr');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Pro · 준비 중'), 200);
    expect(find.text('Pro · 준비 중'), findsOneWidget);
    tester.binding.platformDispatcher.clearLocaleTestValue();
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('storage errors retry and do not report an unsaved language', (
    tester,
  ) async {
    final db = FailingPreferencesDatabase();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const ScentoryApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('설정 및 개인정보'));
    await tester.pumpAndSettle();
    expect(find.text('설정을 불러오지 못했습니다. 다시 시도'), findsOneWidget);
    db.failRead = false;
    await tester.tap(find.text('설정을 불러오지 못했습니다. 다시 시도'));
    await tester.pumpAndSettle();
    db.failWrite = true;
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<DropdownButton<String>>(find.byType(DropdownButton<String>))
          .value,
      'ko',
    );
    await tester.tap(find.widgetWithText(TextButton, 'English'));
    await tester.pumpAndSettle();
    expect(find.text('언어 설정을 저장하지 못했습니다. 다시 시도해 주세요.'), findsOneWidget);
    expect(await db.loadLanguage(), 'ko');
    db.failWrite = false;
    await tester.tap(find.widgetWithText(TextButton, 'English'));
    await tester.pumpAndSettle();
    expect(find.text('Privacy notice · Draft'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });

  testWidgets('settings remains usable with large Korean and English text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
    });
    final db = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const ScentoryApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('설정 및 개인정보'), 100);
    await Scrollable.ensureVisible(
      tester.element(find.text('설정 및 개인정보')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('설정 및 개인정보'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('오픈소스 구성요소 라이선스'), 300);
    expect(tester.takeException(), isNull);
    await tester.tap(find.widgetWithText(TextButton, 'English'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Open-source component licenses'),
      300,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
}
