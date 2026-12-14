import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:scentory/data/ad_sdk.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const ump = MethodChannel('plugins.flutter.io/google_mobile_ads/ump');
  const ads = MethodChannel('plugins.flutter.io/google_mobile_ads');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() {
    messenger.setMockMethodCallHandler(ump, null);
    messenger.setMockMethodCallHandler(ads, null);
    debugDefaultTargetPlatformOverride = null;
  });
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final status in [0, 1, 2, 3]) {
      for (final allowed in [false, true]) {
        test(
          '$platform status=$status canRequest=$allowed never proves acceptance',
          () async {
            debugDefaultTargetPlatformOverride = platform;
            messenger.setMockMethodCallHandler(ump, (call) async {
              return switch (call.method) {
                'ConsentInformation#getConsentStatus' => status,
                'ConsentInformation#canRequestAds' => allowed,
                _ => throw StateError(call.method),
              };
            });
            final decision = await GoogleAdSdk().consentDecision();
            expect(decision, isNot(AdConsentDecision.accepted));
            if (status == 3 && allowed) {
              expect(decision, AdConsentDecision.indeterminate);
            }
          },
        );
      }
    }
  }
  for (final status in [0, 1, 2]) {
    test('privacy requirement status=$status preserves uncertainty', () async {
      messenger.setMockMethodCallHandler(ump, (call) async {
        expect(
          call.method,
          'ConsentInformation#getPrivacyOptionsRequirementStatus',
        );
        return status;
      });
      final result = GoogleAdSdk().privacyOptionsRequired();
      if (status == 2) {
        await expectLater(result, throwsStateError);
      } else {
        expect(await result, status == 1);
      }
    });
  }
  for (final privacy in [false, true]) {
    test(
      '${privacy ? 'privacy' : 'required'} form waits and propagates callback error',
      () async {
        final completed = Completer<void>();
        messenger.setMockMethodCallHandler(ump, (call) async {
          expect(
            call.method,
            privacy
                ? 'UserMessagingPlatform#showPrivacyOptionsForm'
                : 'UserMessagingPlatform#loadAndShowConsentFormIfRequired',
          );
          await completed.future;
          throw PlatformException(code: '1', message: 'offline');
        });
        var settled = false;
        final sdk = GoogleAdSdk();
        final form = privacy
            ? sdk.showPrivacyOptions()
            : sdk.showRequiredConsentForm();
        final assertion = expectLater(
          form.whenComplete(() => settled = true),
          throwsA(isA<FormError>()),
        );
        await Future<void>.delayed(Duration.zero);
        expect(settled, isFalse);
        completed.complete();
        await assertion;
        expect(settled, isTrue);
      },
    );
  }
  test(
    'child treatment and G rating are configured without app content',
    () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(ads, (call) async {
        calls.add(call);
        return null;
      });
      await GoogleAdSdk().configure();
      expect(
        calls.map((call) => call.method),
        isNot(contains('MobileAds#initialize')),
      );
      final configuration = calls.singleWhere(
        (call) => call.method == 'MobileAds#updateRequestConfiguration',
      );
      final args = configuration.arguments as Map;
      expect(args['maxAdContentRating'], MaxAdContentRating.g);
      expect(
        args['ageRestrictedTreatment'],
        AgeRestrictedTreatment.child.index,
      );
      expect(
        args.keys,
        unorderedEquals([
          'maxAdContentRating',
          'tagForChildDirectedTreatment',
          'tagForUnderAgeOfConsent',
          'testDeviceIds',
          'ageRestrictedTreatment',
        ]),
      );
    },
  );
}
