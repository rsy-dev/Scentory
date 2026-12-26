import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Orientation;
import 'package:flutter_riverpod/legacy.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_sdk.dart';
import 'database.dart';
import 'providers.dart' show databaseProvider;

enum AdEligibility { unknown, under18, adult }

enum AdReadiness { disabled, unavailable, loading, ready, error }

class AdsController extends ChangeNotifier {
  AdsController({
    required this.productionEnabled,
    this.productionUnitId,
    AdSdk? sdk,
  }) : _sdk = sdk ?? GoogleAdSdk();

  final bool productionEnabled;
  final String? productionUnitId;
  final AdSdk _sdk;
  AdEligibility _eligibility = AdEligibility.unknown;
  AdReadiness _readiness = AdReadiness.disabled;
  bool _adsEnabled = false;
  bool _privacyOptionsRequired = false;
  bool _loadedPreference = false;
  bool _eligibilityPersisted = false;
  bool _initialized = false;
  bool _consentAccepted = false;
  bool _suspended = false;
  bool _disposed = false;
  int _epoch = 0;
  int _choiceRevision = 0;
  int? _consentPendingEpoch;
  int? _bannerLoadingEpoch;
  Future<void> _saveQueue = Future.value();
  Future<void> _sdkQueue = Future.value();
  BannerAd? _banner;
  AdSize? _bannerSize;

  AdEligibility get eligibility => _eligibility;
  AdReadiness get readiness => _readiness;
  bool get adsEnabled => _adsEnabled;
  bool get privacyOptionsRequired => _privacyOptionsRequired;
  bool get consentBusy => _consentPendingEpoch == _epoch;
  BannerAd? get banner => _banner;
  AdSize? get bannerSize => _bannerSize;
  bool get adultSelected => _eligibility == AdEligibility.adult;
  bool get _eligible =>
      !_disposed &&
      !_suspended &&
      _adsEnabled &&
      adultSelected &&
      _eligibilityPersisted;
  bool _current(int epoch) => !_disposed && epoch == _epoch;
  bool _choiceCurrent(int revision) =>
      !_disposed && revision == _choiceRevision;
  bool _canProceed(int epoch) => _current(epoch) && _eligible;

  static const String _testAndroidBanner =
      'ca-app-pub-3940256099942544/9214589741';
  static const String _testIosBanner = 'ca-app-pub-3940256099942544/2435281174';

  String? get _adUnitId {
    if (kReleaseMode) {
      if (!productionEnabled ||
          !const bool.fromEnvironment('ADMOB_PRODUCTION_ENABLED') ||
          productionUnitId == null ||
          productionUnitId!.isEmpty) {
        return null;
      }
      return productionUnitId;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _testAndroidBanner;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return _testIosBanner;
    }
    return null;
  }

  String? get productionAppId => const String.fromEnvironment('ADMOB_APP_ID');

  Future<void> selectAdult() async {
    if (_disposed || (_adsEnabled && adultSelected)) return;
    _invalidateAds();
    final revision = ++_choiceRevision;
    _eligibility = AdEligibility.adult;
    _adsEnabled = true;
    _eligibilityPersisted = false;
    _readiness = AdReadiness.loading;
    notifyListeners();
    if (!await _saveEligibility('adult', revision) ||
        !_choiceCurrent(revision)) {
      return;
    }
    _eligibilityPersisted = true;
    await refreshConsent();
  }

  void keepAdsOff({bool under18 = false}) {
    if (_disposed) return;
    _invalidateAds();
    _adsEnabled = false;
    _eligibilityPersisted = false;
    _eligibility = under18 ? AdEligibility.under18 : AdEligibility.unknown;
    _readiness = AdReadiness.disabled;
    notifyListeners();
    unawaited(_saveEligibility('off', ++_choiceRevision));
  }

  Future<void> restoreEligibility() async {
    if (_disposed || _loadedPreference) return;
    _loadedPreference = true;
    final revision = _choiceRevision;
    try {
      final state = await _loadEligibility();
      if (!_choiceCurrent(revision)) return;
      _eligibility = state == 'adult'
          ? AdEligibility.adult
          : AdEligibility.unknown;
      _adsEnabled = state == 'adult';
      _eligibilityPersisted = true;
      // Cached requirement lookup only: no update, form, initialization or ad
      // request for ineligible users. Keep a required entry after an off relaunch.
      try {
        final required = await _sdk.privacyOptionsRequired();
        if (!_choiceCurrent(revision)) return;
        _privacyOptionsRequired = required;
      } catch (_) {
        // Unknown cached requirement must not grant ad permission.
      }
      if (!_choiceCurrent(revision)) return;
      notifyListeners();
      await refreshConsent();
    } catch (_) {
      if (_choiceCurrent(revision)) _failPersistence();
    }
  }

  late Future<String> Function() _loadEligibility;
  late Future<void> Function(String) _persistEligibility;

  void bindDatabase(AppDatabase database) => bindPersistence(
    load: database.loadAdEligibility,
    save: database.saveAdEligibility,
  );

  @visibleForTesting
  void bindPersistence({
    required Future<String> Function() load,
    required Future<void> Function(String) save,
  }) {
    _loadEligibility = load;
    _persistEligibility = save;
  }

  Future<bool> _saveEligibility(String value, int revision) async {
    var saved = false;
    // Preserve user-choice order even when storage completes asynchronously.
    // An older adult write must never overwrite a newer off choice on disk.
    _saveQueue = _saveQueue.then((_) async {
      try {
        await _persistEligibility(value);
        saved = true;
      } catch (_) {
        if (_choiceCurrent(revision)) _failPersistence();
      }
    });
    await _saveQueue;
    return saved;
  }

  void _failPersistence() {
    _choiceRevision++;
    _invalidateAds();
    _adsEnabled = false;
    _eligibility = AdEligibility.unknown;
    _eligibilityPersisted = false;
    _readiness = AdReadiness.error;
    notifyListeners();
  }

  Future<void> refreshConsent() {
    if (!_eligible) return Future.value();
    if (consentBusy) return _sdkQueue;
    return _queueConsent(privacyOptions: false);
  }

  Future<void> showPrivacyOptions() {
    if (_disposed || _suspended || !_privacyOptionsRequired) {
      return Future.value();
    }
    if (consentBusy) return _sdkQueue;
    // An explicit privacy request is available even with local ads switched off.
    return _queueConsent(privacyOptions: true);
  }

  Future<void> _queueConsent({required bool privacyOptions}) {
    _invalidateAds();
    final epoch = _epoch;
    _consentPendingEpoch = epoch;
    _readiness = _adsEnabled ? AdReadiness.loading : AdReadiness.disabled;
    notifyListeners();
    // Serialize native consent UI and initialization, including an old operation
    // that is still completing after off/on. Invalidation never cancels a native
    // call already made; it prevents every subsequent app-controlled call.
    _sdkQueue = _sdkQueue.then((_) async {
      if (!_current(epoch) || _suspended) return;
      try {
        if (privacyOptions) {
          await _sdk.showPrivacyOptions();
          if (!_current(epoch)) return;
        } else {
          if (!_canProceed(epoch)) return;
          await _sdk.updateConsent();
          if (!_canProceed(epoch)) return;
        }
        // Obtain the entry requirement before a form can fail. A later failure
        // must not hide a previously known required entry.
        final required = await _sdk.privacyOptionsRequired();
        if (!_current(epoch)) return;
        _privacyOptionsRequired = required;
        notifyListeners();
        if (!privacyOptions) {
          if (!_canProceed(epoch)) return;
          await _sdk.showRequiredConsentForm();
          if (!_canProceed(epoch)) return;
        }
        if (!_canProceed(epoch)) return;
        final decision = await _sdk.consentDecision();
        if (!_canProceed(epoch)) return;
        if (decision != AdConsentDecision.accepted) {
          _readiness = AdReadiness.unavailable;
          return;
        }
        if (_adUnitId == null || !_releaseIdsAllowed) {
          _readiness = AdReadiness.disabled;
          return;
        }
        if (!_initialized) {
          await _sdk.configure();
          if (!_canProceed(epoch)) return;
          await _sdk.initialize();
          // Initialization cannot be undone, even if eligibility changed while
          // awaiting it. Record it to avoid a second initialization path.
          _initialized = true;
          if (!_canProceed(epoch)) return;
        }
        _consentAccepted = true;
        _readiness = AdReadiness.loading;
      } catch (_) {
        if (_current(epoch)) {
          _consentAccepted = false;
          _disposeBanner();
          _readiness = AdReadiness.error;
        }
      } finally {
        if (_current(epoch)) {
          _consentPendingEpoch = null;
          notifyListeners();
        }
      }
    });
    return _sdkQueue;
  }

  bool get _releaseIdsAllowed {
    if (!kReleaseMode) return true;
    final appId = productionAppId;
    return appId != null &&
        appId.isNotEmpty &&
        !appId.contains('3940256099942544') &&
        !(_adUnitId?.contains('3940256099942544') ?? true);
  }

  Future<void> loadBanner({
    required int width,
    required Orientation orientation,
  }) async {
    if (!_eligible ||
        !_consentAccepted ||
        _banner != null ||
        _bannerLoadingEpoch == _epoch ||
        width <= 0) {
      return;
    }
    final unitId = _adUnitId;
    if (unitId == null) return;
    final epoch = _epoch;
    _bannerLoadingEpoch = epoch;
    try {
      final size = await _sdk.bannerSize(width, orientation);
      if (!_canProceed(epoch) || !_consentAccepted) return;
      if (size == null) {
        _readiness = AdReadiness.unavailable;
        notifyListeners();
        return;
      }
      final ad = _sdk.createBanner(
        unitId,
        size,
        BannerAdListener(
          onAdLoaded: (loadedAd) {
            if (!_canProceed(epoch) ||
                !_consentAccepted ||
                !identical(_banner, loadedAd)) {
              return;
            }
            _bannerSize = size;
            _readiness = AdReadiness.ready;
            notifyListeners();
          },
          onAdFailedToLoad: (failedAd, _) {
            if (!_current(epoch) || !identical(_banner, failedAd)) return;
            _disposeBanner();
            _readiness = AdReadiness.error;
            notifyListeners();
          },
        ),
      );
      _banner = ad;
      await ad.load();
    } catch (_) {
      if (_current(epoch)) {
        _disposeBanner();
        _readiness = AdReadiness.error;
        notifyListeners();
      }
    } finally {
      if (_bannerLoadingEpoch == epoch) _bannerLoadingEpoch = null;
    }
  }

  void suspendAds() {
    if (_disposed || _suspended) return;
    _suspended = true;
    _invalidateAds();
    _readiness = AdReadiness.disabled;
    notifyListeners();
  }

  Future<void> resumeAds() {
    if (_disposed || !_suspended) return Future.value();
    _suspended = false;
    return refreshConsent();
  }

  void _invalidateAds() {
    _epoch++;
    _consentAccepted = false;
    _disposeBanner();
  }

  void _disposeBanner() {
    final ad = _banner;
    _banner = null;
    _bannerSize = null;
    if (ad != null) unawaited(ad.dispose());
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _invalidateAds();
    super.dispose();
  }
}

final adsControllerProvider = ChangeNotifierProvider<AdsController>((ref) {
  const productionEnabled = bool.fromEnvironment('ADMOB_PRODUCTION_ENABLED');
  const productionUnitId = String.fromEnvironment('ADMOB_BANNER_UNIT_ID');
  final controller = AdsController(
    productionEnabled: productionEnabled,
    productionUnitId: productionUnitId,
  );
  controller.bindDatabase(ref.read(databaseProvider));
  unawaited(controller.restoreEligibility());
  return controller;
});
