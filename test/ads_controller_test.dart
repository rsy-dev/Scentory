import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/ads.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/data/providers.dart';

void main() {
  group('AdsController lifecycle', () {
    test('dispose is idempotent', () {
      final controller = AdsController(productionEnabled: false);

      controller.dispose();
      expect(controller.dispose, returnsNormally);
    });

    test('async eligibility restore does not notify after dispose', () async {
      final controller = AdsController(productionEnabled: false);
      controller.bindPersistence(
        load: () async {
          await Future<void>.delayed(Duration.zero);
          return 'off';
        },
        save: (_) async {},
      );

      final restore = controller.restoreEligibility();
      controller.dispose();
      await restore;
      expect(controller.dispose, returnsNormally);
    });

    test('Riverpod container disposes provider-owned notifier once', () async {
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWith((ref) {
            final database = AppDatabase(NativeDatabase.memory());
            ref.onDispose(database.close);
            return database;
          }),
        ],
      );
      container.read(adsControllerProvider);

      expect(container.dispose, returnsNormally);
      await Future<void>.delayed(Duration.zero);
    });
  });
}
