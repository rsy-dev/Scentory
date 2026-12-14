import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Orientation;
import 'package:scentory/data/ad_sdk.dart';

import 'support/fake_ad_sdk.dart';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scentory/data/ads.dart';
import 'package:scentory/data/database.dart';
import 'package:scentory/data/providers.dart';

Future<void> flush() => Future<void>.delayed(Duration.zero);
Future<void> load(AdsController controller) =>
    controller.loadBanner(width: 320, orientation: Orientation.portrait);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('saved adult eligibility restores on cold start', () async {
    final controller = AdsController(
      productionEnabled: false,
      sdk: FakeAdSdk(),
    );
    addTearDown(controller.dispose);
    controller.bindPersistence(load: () async => 'adult', save: (_) async {});
    await controller.restoreEligibility();
    expect(controller.adultSelected, isTrue);
    expect(controller.adsEnabled, isTrue);
  });

  group('AdsController lifecycle', () {
    test('dispose is idempotent', () {
      final controller = AdsController(
        productionEnabled: false,
        sdk: FakeAdSdk(),
      );

      controller.dispose();
      expect(controller.dispose, returnsNormally);
    });

    test('async eligibility restore does not notify after dispose', () async {
      final controller = AdsController(
        productionEnabled: false,
        sdk: FakeAdSdk(),
      );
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
  group('D26 consent gates', () {
    late FakeAdSdk sdk;
    late AdsController controller;
    late List<String> writes;
    setUp(() {
      sdk = FakeAdSdk();
      writes = [];
      controller = AdsController(productionEnabled: false, sdk: sdk);
      controller.bindPersistence(
        load: () async => 'off',
        save: (value) async => writes.add(value),
      );
    });
    tearDown(() => controller.dispose());

    for (final stored in ['off', '', 'under18', 'corrupt']) {
      test('$stored preference never enters consent or ads', () async {
        controller.bindPersistence(
          load: () async => stored,
          save: (_) async {},
        );
        await controller.restoreEligibility();
        await controller.refreshConsent();
        await load(controller);
        expect(sdk.calls, ['privacyRequired']);
        expect(controller.adsEnabled, isFalse);
      });
    }
    test('fresh, skip and under18 never enter UMP or ads', () async {
      await controller.refreshConsent();
      await load(controller);
      controller.keepAdsOff();
      controller.keepAdsOff(under18: true);
      await controller.refreshConsent();
      await load(controller);
      await flush();
      expect(sdk.calls, isEmpty);
      expect(controller.eligibility, AdEligibility.under18);
      expect(writes, ['off', 'off']);
    });
    test('new off wins over stale adult read and stale read failure', () async {
      for (final fails in [false, true]) {
        final read = Completer<String>();
        final c = AdsController(productionEnabled: false, sdk: sdk);
        c.bindPersistence(load: () => read.future, save: (_) async {});
        final restoring = c.restoreEligibility();
        c.keepAdsOff();
        if (fails) {
          read.completeError(StateError('read'));
        } else {
          read.complete('adult');
        }
        await restoring;
        expect(c.adsEnabled, isFalse);
        expect(c.readiness, AdReadiness.disabled);
        c.dispose();
      }
      expect(sdk.calls, isEmpty);
    });
    test(
      'relaunch restores only eligibility and refreshes current consent',
      () async {
        final form = sdk.hold('form');
        controller.bindPersistence(
          load: () async => 'adult',
          save: (_) async {},
        );
        final restoring = controller.restoreEligibility();
        await flush();
        expect(controller.adultSelected, isTrue);
        expect(sdk.calls, [
          'privacyRequired',
          'update',
          'privacyRequired',
          'form',
        ]);
        await load(controller);
        expect(sdk.banners, isEmpty);
        sdk.decision = AdConsentDecision.denied;
        form.complete();
        await restoring;
        expect(sdk.calls, isNot(contains('initialize')));
        expect(controller.readiness, AdReadiness.unavailable);
      },
    );
    test(
      'form precedes configuration/init and overlapping taps load once',
      () async {
        final form = sdk.hold('form');
        final selecting = controller.selectAdult();
        await flush();
        final repeated = controller.refreshConsent();
        await controller.selectAdult();
        await load(controller);
        expect(sdk.calls, ['update', 'privacyRequired', 'form']);
        form.complete();
        await Future.wait([selecting, repeated]);
        expect(sdk.calls, [
          'update',
          'privacyRequired',
          'form',
          'decision',
          'configure',
          'initialize',
        ]);
        final sizing = sdk.hold('size');
        final loading = load(controller);
        await load(controller);
        sizing.complete();
        await loading;
        await load(controller);
        expect(sdk.calls.where((c) => c == 'load'), hasLength(1));
        expect(writes, ['adult']);
        sdk.banners.single.succeed();
        expect(controller.readiness, AdReadiness.ready);
      },
    );
    for (final decision in [
      AdConsentDecision.denied,
      AdConsentDecision.indeterminate,
    ]) {
      test('$decision blocks init/load and removes previous banner', () async {
        sdk.decision = decision;
        await controller.selectAdult();
        await load(controller);
        expect(sdk.calls, isNot(contains('initialize')));
        sdk.decision = AdConsentDecision.accepted;
        await controller.refreshConsent();
        await load(controller);
        final old = sdk.banners.single..succeed();
        sdk.decision = decision;
        await controller.refreshConsent();
        await load(controller);
        old.succeed();
        expect(old.disposals, 1);
        expect(controller.banner, isNull);
        expect(controller.readiness, AdReadiness.unavailable);
        expect(sdk.calls.where((c) => c == 'load'), hasLength(1));
      });
    }
    for (final step in [
      'update',
      'privacyRequired',
      'form',
      'decision',
      'configure',
      'initialize',
    ]) {
      test('$step failure fails closed; explicit retry re-evaluates', () async {
        sdk.failures.add(step);
        await controller.selectAdult();
        await load(controller);
        expect(controller.readiness, AdReadiness.error);
        expect(sdk.banners, isEmpty);
        sdk.failures.clear();
        await controller.refreshConsent();
        await load(controller);
        expect(sdk.banners, hasLength(1));
        expect(sdk.calls.where((c) => c == 'update'), hasLength(2));
      });
    }
    for (final step in ['update', 'privacyRequired', 'form', 'decision']) {
      test('$step refresh error removes a previously loaded banner', () async {
        await controller.selectAdult();
        await load(controller);
        final old = sdk.banners.single..succeed();
        sdk.failures.add(step);
        await controller.refreshConsent();
        await load(controller);
        old.fail();
        old.succeed();
        expect(old.disposals, 1);
        expect(controller.banner, isNull);
        expect(controller.readiness, AdReadiness.error);
        expect(controller.privacyOptionsRequired, isTrue);
        expect(sdk.calls.where((c) => c == 'load'), hasLength(1));
      });
    }
    for (final step in [
      'update',
      'privacyRequired',
      'form',
      'decision',
      'configure',
      'initialize',
      'size',
      'load',
    ]) {
      for (final action in ['off', 'under18', 'dispose', 'background']) {
        test('$action during $step cannot make a later request', () async {
          final held = sdk.hold(step);
          Future<void> pending;
          if (step == 'size' || step == 'load') {
            await controller.selectAdult();
            pending = load(controller);
          } else {
            pending = controller.selectAdult();
          }
          await flush();
          expect(sdk.calls.last, step);
          switch (action) {
            case 'off':
              controller.keepAdsOff();
            case 'under18':
              controller.keepAdsOff(under18: true);
            case 'dispose':
              controller.dispose();
            case 'background':
              controller.suspendAds();
          }
          final callsAtStop = List<String>.of(sdk.calls);
          held.complete();
          await pending;
          for (final banner in sdk.banners) {
            banner.succeed();
            banner.fail();
          }
          expect(sdk.calls, callsAtStop);
          expect(controller.banner, isNull);
          expect(controller.readiness, isNot(AdReadiness.ready));
        });
      }
    }
    test('off/on invalidates old form and serializes new consent', () async {
      final form = sdk.hold('form');
      final first = controller.selectAdult();
      await flush();
      controller.keepAdsOff();
      final second = controller.selectAdult();
      await flush();
      expect(sdk.calls.where((c) => c == 'update'), hasLength(1));
      form.complete();
      await Future.wait([first, second]);
      expect(sdk.calls.where((c) => c == 'update'), hasLength(2));
      expect(sdk.calls.where((c) => c == 'initialize'), hasLength(1));
      expect(writes, ['adult', 'off', 'adult']);
    });
    test(
      'save serialization prevents old adult write winning over off',
      () async {
        final saved = Completer<void>();
        controller.bindPersistence(
          load: () async => 'off',
          save: (value) async {
            if (value == 'adult') await saved.future;
            writes.add(value);
          },
        );
        final selecting = controller.selectAdult();
        await flush();
        controller.keepAdsOff();
        saved.complete();
        await selecting;
        await flush();
        expect(writes, ['adult', 'off']);
        expect(sdk.calls, isEmpty);
        expect(controller.adsEnabled, isFalse);
      },
    );
    for (final action in ['off', 'dispose', 'background']) {
      test('$action during persistence blocks consent entry', () async {
        final saved = Completer<void>();
        controller.bindPersistence(
          load: () async => 'off',
          save: (_) => saved.future,
        );
        final selecting = controller.selectAdult();
        await flush();
        switch (action) {
          case 'off':
            controller.keepAdsOff();
          case 'dispose':
            controller.dispose();
          case 'background':
            controller.suspendAds();
        }
        saved.complete();
        await selecting;
        expect(sdk.calls, isEmpty);
      });
    }
    test(
      'read/write failure does not grant eligibility or retain banners',
      () async {
        controller.bindPersistence(
          load: () async => throw StateError('read'),
          save: (_) async => throw StateError('write'),
        );
        await controller.restoreEligibility();
        expect(controller.readiness, AdReadiness.error);
        await controller.selectAdult();
        expect(controller.adsEnabled, isFalse);
        expect(sdk.calls, isEmpty);
        controller.bindPersistence(load: () async => 'off', save: (_) async {});
        await controller.selectAdult();
        await load(controller);
        controller.bindPersistence(
          load: () async => 'off',
          save: (_) async => throw StateError('write'),
        );
        controller.keepAdsOff();
        await flush();
        expect(controller.readiness, AdReadiness.error);
        expect(controller.banner, isNull);
        expect(sdk.banners.single.disposals, 1);
      },
    );
    test(
      'background removes banner; resume rechecks and does not reinitialize',
      () async {
        await controller.selectAdult();
        await load(controller);
        controller.suspendAds();
        expect(sdk.banners.single.disposals, 1);
        await controller.resumeAds();
        await controller.resumeAds();
        await load(controller);
        expect(sdk.calls.where((c) => c == 'update'), hasLength(2));
        expect(sdk.calls.where((c) => c == 'initialize'), hasLength(1));
        expect(sdk.banners, hasLength(2));
      },
    );
    test(
      'privacy choices stay available after off and wait for completion',
      () async {
        await controller.selectAdult();
        await load(controller);
        controller.keepAdsOff();
        expect(controller.privacyOptionsRequired, isTrue);
        final held = sdk.hold('privacyForm');
        final showing = controller.showPrivacyOptions();
        await flush();
        final calls = List<String>.of(sdk.calls);
        final repeated = controller.showPrivacyOptions();
        expect(sdk.calls, calls);
        held.complete();
        await Future.wait([showing, repeated]);
        expect(sdk.calls.where((c) => c == 'privacyForm'), hasLength(1));
        expect(sdk.calls.where((c) => c == 'initialize'), hasLength(1));
        expect(controller.adsEnabled, isFalse);
        expect(controller.banner, isNull);
      },
    );
    for (final error in [false, true]) {
      test(
        'privacy ${error ? 'error' : 'withdrawal'} invalidates banner immediately',
        () async {
          await controller.selectAdult();
          await load(controller);
          final old = sdk.banners.single..succeed();
          final held = sdk.hold('privacyForm');
          if (error) sdk.failures.add('privacyForm');
          sdk.decision = AdConsentDecision.denied;
          final showing = controller.showPrivacyOptions();
          expect(old.disposals, 1);
          await flush();
          expect(sdk.calls.last, 'privacyForm');
          held.complete();
          await showing;
          old.succeed();
          await load(controller);
          expect(controller.banner, isNull);
          expect(controller.privacyOptionsRequired, isTrue);
          expect(
            controller.readiness,
            error ? AdReadiness.error : AdReadiness.unavailable,
          );
          expect(sdk.banners, hasLength(1));
        },
      );
    }
    for (final action in ['off', 'under18', 'dispose', 'background']) {
      test('$action during privacy form cannot restore ad readiness', () async {
        await controller.selectAdult();
        await load(controller);
        final held = sdk.hold('privacyForm');
        final showing = controller.showPrivacyOptions();
        await flush();
        expect(sdk.calls.last, 'privacyForm');
        switch (action) {
          case 'off':
            controller.keepAdsOff();
          case 'under18':
            controller.keepAdsOff(under18: true);
          case 'dispose':
            controller.dispose();
          case 'background':
            controller.suspendAds();
        }
        final stopped = List<String>.of(sdk.calls);
        held.complete();
        await showing;
        expect(sdk.calls, stopped);
        expect(controller.banner, isNull);
        expect(sdk.banners.single.disposals, 1);
      });
    }
    test('cached required privacy entry survives off relaunch without consent entry', () async {
      await controller.restoreEligibility();
      expect(controller.privacyOptionsRequired, isTrue);
      expect(sdk.calls, ['privacyRequired']);
      await controller.showPrivacyOptions();
      expect(sdk.calls, ['privacyRequired', 'privacyForm', 'privacyRequired']);
      expect(controller.adsEnabled, isFalse);
    });
    test('banner no-fill, sizing and load errors collapse the slot', () async {
      await controller.selectAdult();
      sdk.size = null;
      await load(controller);
      expect(controller.readiness, AdReadiness.unavailable);
      expect(controller.banner, isNull);
      sdk.size = const AdSize(width: 320, height: 50);
      sdk.failures.add('size');
      await load(controller);
      expect(controller.readiness, AdReadiness.error);
      sdk.failures.clear();
      sdk.failures.add('load');
      await load(controller);
      expect(controller.banner, isNull);
      expect(sdk.banners.single.disposals, 1);
      sdk.failures.clear();
      await load(controller);
      sdk.banners.last.fail();
      expect(controller.banner, isNull);
      expect(sdk.banners.last.disposals, 1);
    });
  });
}
