import 'dart:async';

import 'package:flutter/material.dart' show Orientation;
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Permission to request an ad is not evidence that every required purpose was
/// accepted. Only a separately verified mapping may return [accepted].
enum AdConsentDecision { accepted, denied, indeterminate }

/// The app sends no recipe, catalog, search or blend data through this boundary.
abstract interface class AdSdk {
  Future<void> updateConsent();
  Future<void> showRequiredConsentForm();
  Future<bool> privacyOptionsRequired();
  Future<void> showPrivacyOptions();
  Future<AdConsentDecision> consentDecision();
  Future<void> configure();
  Future<void> initialize();
  Future<AdSize?> bannerSize(int width, Orientation orientation);
  BannerAd createBanner(String unitId, AdSize size, BannerAdListener listener);
}

class GoogleAdSdk implements AdSdk {
  @override
  Future<void> updateConsent() {
    final completed = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      completed.complete,
      (error) => completed.completeError(error),
    );
    return completed.future;
  }

  // Attach the callback waiter before calling the plugin: synchronous callback
  // errors must not escape as unhandled asynchronous errors.
  Future<void> _form(
    Future<void> Function(void Function(FormError?)) show,
  ) async {
    final completed = Completer<FormError?>();
    await show(completed.complete);
    final error = await completed.future;
    if (error != null) throw error;
  }

  @override
  Future<void> showRequiredConsentForm() =>
      _form(ConsentForm.loadAndShowConsentFormIfRequired);

  @override
  Future<bool> privacyOptionsRequired() async {
    final status = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus();
    return switch (status) {
      PrivacyOptionsRequirementStatus.required => true,
      PrivacyOptionsRequirementStatus.notRequired => false,
      // Unknown must not hide a previously required entry or permit readiness.
      PrivacyOptionsRequirementStatus.unknown => throw StateError(
        'Privacy options requirement unavailable',
      ),
    };
  }

  @override
  Future<void> showPrivacyOptions() =>
      _form(ConsentForm.showPrivacyOptionsForm);

  @override
  Future<AdConsentDecision> consentDecision() async {
    final info = ConsentInformation.instance;
    final status = await info.getConsentStatus();
    if (status == ConsentStatus.unknown ||
        status == ConsentStatus.required ||
        !await info.canRequestAds()) {
      return AdConsentDecision.denied;
    }
    // UMP's public status/request APIs do not establish the D26 no-ads-after-
    // refusal contract. No approved message/purpose mapping is available. Keep
    // even test ads blocked; do not infer acceptance from a consent string.
    return AdConsentDecision.indeterminate;
  }

  @override
  Future<void> configure() => MobileAds.instance.updateRequestConfiguration(
    RequestConfiguration(
      maxAdContentRating: MaxAdContentRating.g,
      ageRestrictedTreatment: AgeRestrictedTreatment.child,
    ),
  );

  @override
  Future<void> initialize() async {
    await MobileAds.instance.initialize();
  }

  @override
  Future<AdSize?> bannerSize(int width, Orientation orientation) =>
      AdSize.getLargeAnchoredAdaptiveBannerAdSizeWithOrientation(
        orientation,
        width,
      );

  @override
  BannerAd createBanner(
    String unitId,
    AdSize size,
    BannerAdListener listener,
  ) => BannerAd(
    adUnitId: unitId,
    request: const AdRequest(),
    size: size,
    listener: listener,
  );
}
