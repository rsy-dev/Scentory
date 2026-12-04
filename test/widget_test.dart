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
    expect(find.widgetWithText(FilledButton, '조향 실험실'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.widgetWithText(ListTile, '도감 둘러보기'), findsOneWidget);
    expect(find.widgetWithText(ListTile, '내 레시피'), findsOneWidget);
    expect(find.textContaining('안전성 예측'), findsOneWidget);
    await tester.tap(find.text('도감 둘러보기'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'sun');
    await tester.pumpAndSettle();
    expect(find.text('가상 햇살 A'), findsOneWidget);
    expect(find.text('가상 꽃잎 B'), findsNothing);
    await tester.tap(find.text('가상 햇살 A'));
    await tester.pumpAndSettle();
    expect(find.textContaining('fictional-demo-2'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('UNSPECIFIED'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('UNSPECIFIED'), findsOneWidget);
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
