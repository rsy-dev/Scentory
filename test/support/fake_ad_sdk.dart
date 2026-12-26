import 'dart:async';

import 'package:flutter/material.dart' show Orientation;
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:scentory/data/ad_sdk.dart';

class FakeAdSdk implements AdSdk {
  final calls = <String>[];
  final holds = <String, Completer<void>>{};
  final failures = <String>{};
  final banners = <FakeBanner>[];
  AdConsentDecision decision = AdConsentDecision.accepted;
  bool required = true;
  AdSize? size = AdSize.banner;

  Completer<void> hold(String step) => holds[step] = Completer<void>();
  Future<void> step(String name) async {
    calls.add(name);
    await holds[name]?.future;
    if (failures.contains(name)) throw StateError(name);
  }

  @override
  Future<void> updateConsent() => step('update');
  @override
  Future<void> showRequiredConsentForm() => step('form');
  @override
  Future<bool> privacyOptionsRequired() async {
    await step('privacyRequired');
    return required;
  }

  @override
  Future<void> showPrivacyOptions() => step('privacyForm');
  @override
  Future<AdConsentDecision> consentDecision() async {
    await step('decision');
    return decision;
  }

  @override
  Future<void> configure() => step('configure');
  @override
  Future<void> initialize() => step('initialize');
  @override
  Future<AdSize?> bannerSize(int width, Orientation orientation) async {
    await step('size');
    return size;
  }

  @override
  BannerAd createBanner(String unitId, AdSize size, BannerAdListener listener) {
    calls.add('create');
    final banner = FakeBanner(this, unitId, size, listener);
    banners.add(banner);
    return banner;
  }
}

class FakeBanner extends BannerAd {
  FakeBanner(this.sdk, String unitId, AdSize size, BannerAdListener listener)
    : super(
        adUnitId: unitId,
        size: size,
        request: const AdRequest(),
        listener: listener,
      );
  final FakeAdSdk sdk;
  int disposals = 0;
  @override
  Future<void> load() => sdk.step('load');
  @override
  Future<void> dispose() async {
    disposals++;
    sdk.calls.add('dispose');
  }

  void succeed() => listener.onAdLoaded!(this);
  void fail() =>
      listener.onAdFailedToLoad!(this, LoadAdError(1, 'fake', 'no fill', null));
}
