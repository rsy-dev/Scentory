import 'package:drift/native.dart';
import 'package:scentory/data/database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/providers.dart';
import 'package:scentory/main.dart';

void main() {
  testWidgets('home to catalog, search, detail provenance, and empty result', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) {
            final db = AppDatabase(NativeDatabase.memory());
            ref.onDispose(db.close);
            return db;
          }),
        ],
        child: const ScentoryApp(),
      ),
    );
    expect(find.widgetWithText(FilledButton, '새 배합'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '도감 둘러보기'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '내 레시피'), findsOneWidget);
    expect(find.textContaining('안전성 예측'), findsNothing);
    await tester.tap(find.text('새 배합'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.textContaining('안전성 예측'), 150);
    expect(find.textContaining('안전성 예측'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('도감 둘러보기'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'bergamot');
    await tester.pumpAndSettle();
    expect(find.text('베르가모트'), findsOneWidget);
    expect(find.text('레몬'), findsNothing);
    await tester.tap(find.text('베르가모트'));
    await tester.pumpAndSettle();
    expect(find.textContaining('parfica-notes-cc0-c88db557'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('CC0 1.0'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('CC0 1.0'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'missing');
    await tester.pumpAndSettle();
    expect(find.textContaining('일치하는 항목이 없습니다'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('catalog load error has retry', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) {
            final db = AppDatabase(NativeDatabase.memory());
            ref.onDispose(db.close);
            return db;
          }),
          catalogProvider.overrideWith(
            (ref) => throw const FormatException('bad bundle'),
          ),
        ],
        child: const ScentoryApp(),
      ),
    );
    await tester.tap(find.text('도감 둘러보기'));
    await tester.pumpAndSettle();
    expect(find.text('도감을 불러오지 못했습니다.'), findsOneWidget);
    expect(find.text('다시 시도'), findsOneWidget);
  });
}
