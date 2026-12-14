import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Orientation;
import 'package:flutter_riverpod/legacy.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'database.dart';
import 'providers.dart' show databaseProvider;

enum AdEligibility { unknown, under18, adult }

enum AdReadiness { disabled, unavailable, loading, ready, error }

class AdsController extends ChangeNotifier {
  AdsController({required this.productionEnabled, this.productionUnitId});

  final bool productionEnabled;
  final String? productionUnitId;

  AdEligibility _eligibility = AdEligibility.unknown;
  AdReadiness _readiness = AdReadiness.disabled;
  bool _adsEnabled = false;
  bool _privacyOptionsRequired = false;
  bool _initializing = false;
  bool _refreshing = false;
  bool _explicitAdultForSession = false;
  bool _loadedPreference = false;
  bool _savingPreference = false;
  bool _requestedThisSession = false;
  bool _disposed = false;
  BannerAd? _banner;
  AdSize? _bannerSize;

  AdEligibility get eligibility => _eligibility;
  AdReadiness get readiness => _readiness;
  bool get adsEnabled => _adsEnabled;
  bool get privacyOptionsRequired => _privacyOptionsRequired;
  BannerAd? get banner => _banner;
  AdSize? get bannerSize => _bannerSize;
  bool get adultSelected => _eligibility == AdEligibility.adult;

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
    if (_disposed) return;
    _eligibility = AdEligibility.adult;
    _adsEnabled = true;
    _explicitAdultForSession = true;
    final saved = await _saveEligibility('adult');
    if (!saved) {
      _readiness = AdReadiness.error;
      notifyListeners();
      return;
    }
    _readiness = AdReadiness.loading;
    notifyListeners();
    await _refreshConsent();
  }

  void keepAdsOff() {
    if (_disposed) return;
    _adsEnabled = false;
    _eligibility = AdEligibility.unknown;
    _requestedThisSession = false;
    _explicitAdultForSession = false;
    _disposeBanner();
    _readiness = AdReadiness.disabled;
    notifyListeners();
    unawaited(_saveEligibility('off'));
  }

  Future<void> restoreEligibility() async {
    if (_disposed) return;
    if (_loadedPreference) return;
    _loadedPreference = true;
    final savedChoice = _eligibility;
    try {
      final state = await _loadEligibility();
      if (_disposed) return;
      if (savedChoice == AdEligibility.under18 ||
          (savedChoice == AdEligibility.unknown && !_adsEnabled)) {
        return;
      }
      if (state == 'adult') {
        _eligibility = AdEligibility.adult;
        _adsEnabled = true;
        _explicitAdultForSession = true;
        _readiness = AdReadiness.loading;
      } else {
        _eligibility = AdEligibility.unknown;
        _adsEnabled = false;
        _readiness = AdReadiness.disabled;
      }
    } catch (_) {
      if (_disposed) return;
      _eligibility = AdEligibility.unknown;
      _adsEnabled = false;
      _readiness = AdReadiness.error;
    }
    notifyListeners();
  }

  late final Future<String> Function() _loadEligibility;
  late final Future<void> Function(String) _persistEligibility;

  void bindDatabase(AppDatabase database) {
    _loadEligibility = database.loadAdEligibility;
    _persistEligibility = database.saveAdEligibility;
  }

  @visibleForTesting
  void bindPersistence({
    required Future<String> Function() load,
    required Future<void> Function(String) save,
  }) {
    _loadEligibility = load;
    _persistEligibility = save;
  }

  Future<bool> _saveEligibility(String value) async {
    _savingPreference = true;
    try {
      await _persistEligibility(value);
      return true;
    } catch (_) {
      _adsEnabled = false;
      _eligibility = AdEligibility.unknown;
      _explicitAdultForSession = false;
      _requestedThisSession = false;
      _disposeBanner();
      _readiness = AdReadiness.error;
      notifyListeners();
      return false;
    } finally {
      _savingPreference = false;
    }
  }

  Future<void> refreshConsent() async {
    if (_disposed ||
        _eligibility != AdEligibility.adult ||
        !_adsEnabled ||
        !_explicitAdultForSession) {
      return;
    }
    _readiness = AdReadiness.loading;
    notifyListeners();
    await _refreshConsent(showForm: true);
  }

  Future<void> _refreshConsent({bool showForm = true}) async {
    if (_disposed ||
        _refreshing ||
        _eligibility != AdEligibility.adult ||
        !_adsEnabled ||
        !_explicitAdultForSession ||
        _savingPreference) {
      return;
    }
    _refreshing = true;
    var allowed = false;
    try {
      final info = ConsentInformation.instance;
      final updated = Completer<void>();
      info.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        updated.complete,
        (_) => updated.completeError(
          StateError('Consent information unavailable'),
        ),
      );
      await updated.future;
      if (showForm) {
        final completed = Completer<void>();
        await ConsentForm.loadAndShowConsentFormIfRequired((error) {
          if (error != null) {
            completed.completeError(StateError('Consent form unavailable'));
          } else {
            completed.complete();
          }
        });
        await completed.future;
      }
      final status = await info.getConsentStatus();
      _privacyOptionsRequired =
          await info.getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
      allowed =
          status != ConsentStatus.required &&
          status != ConsentStatus.unknown &&
          await info.canRequestAds();
    } catch (_) {
      allowed = false;
      _privacyOptionsRequired = false;
    } finally {
      _refreshing = false;
    }
    if (_disposed || _eligibility != AdEligibility.adult || !_adsEnabled) {
      return;
    }
    if (allowed) {
      await _initializeAndLoadOnce();
    } else {
      _readiness = AdReadiness.unavailable;
      notifyListeners();
    }
  }

  Future<void> _initializeAndLoadOnce() async {
    if (_disposed ||
        _initializing ||
        _requestedThisSession ||
        !_adsEnabled ||
        !adultSelected) {
      return;
    }
    final unitId = _adUnitId;
    if (unitId == null) {
      _readiness = AdReadiness.disabled;
      notifyListeners();
      return;
    }
    if (kReleaseMode) {
      final appId = productionAppId;
      if (appId == null ||
          appId.isEmpty ||
          appId.contains('3940256099942544') ||
          unitId.contains('3940256099942544')) {
        _readiness = AdReadiness.disabled;
        notifyListeners();
        return;
      }
    }
    _initializing = true;
    try {
      // Child protections are configured before initialization for this mixed-age app.
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          maxAdContentRating: MaxAdContentRating.g,
          ageRestrictedTreatment: AgeRestrictedTreatment.child,
        ),
      );
      await MobileAds.instance.initialize();
      if (_disposed || !_adsEnabled || !adultSelected) {
        return;
      }
      _requestedThisSession = true;
      _readiness = AdReadiness.loading;
      notifyListeners();
    } catch (_) {
      if (_disposed) return;
      _readiness = AdReadiness.error;
      notifyListeners();
    } finally {
      _initializing = false;
    }
  }

  Future<void> loadBanner({
    required int width,
    required Orientation orientation,
  }) async {
    if (_disposed ||
        !_adsEnabled ||
        !adultSelected ||
        !_requestedThisSession ||
        _banner != null) {
      return;
    }
    final unitId = _adUnitId;
    if (unitId == null) return;
    try {
      final size =
          await AdSize.getLargeAnchoredAdaptiveBannerAdSizeWithOrientation(
            orientation,
            width,
          );
      if (_disposed ||
          size == null ||
          !_adsEnabled ||
          !adultSelected ||
          _banner != null) {
        return;
      }
      final ad = BannerAd(
        adUnitId: unitId,
        request: const AdRequest(),
        size: size,
        listener: BannerAdListener(
          onAdLoaded: (loadedAd) {
            if (_disposed || !_adsEnabled || !adultSelected) {
              loadedAd.dispose();
              return;
            }
            _banner = loadedAd as BannerAd;
            _bannerSize = size;
            _readiness = AdReadiness.ready;
            notifyListeners();
          },
          onAdFailedToLoad: (failedAd, _) {
            failedAd.dispose();
            if (_disposed) return;
            if (identical(_banner, failedAd)) _disposeBanner();
            _readiness = AdReadiness.error;
            notifyListeners();
          },
        ),
      );
      _banner = ad;
      await ad.load();
    } catch (_) {
      if (_disposed) return;
      _disposeBanner();
      _readiness = AdReadiness.error;
      notifyListeners();
    }
  }

  Future<void> showPrivacyOptions() async {
    if (_disposed ||
        !_privacyOptionsRequired ||
        !adultSelected ||
        !_adsEnabled) {
      return;
    }
    try {
      await ConsentForm.showPrivacyOptionsForm((_) {});
      final allowed = await ConsentInformation.instance.canRequestAds();
      if (!allowed) {
        keepAdsOff();
      } else if (!_requestedThisSession) {
        await _initializeAndLoadOnce();
      }
    } catch (_) {
      keepAdsOff();
    }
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
    _disposeBanner();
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
  // Refresh SDK-derived consent on each app launch only after the local
  // explicit-adult preference has been restored.
  unawaited(
    controller.restoreEligibility().then((_) {
      if (controller.adultSelected && controller.adsEnabled) {
        return controller.refreshConsent();
      }
    }),
  );
  return controller;
});
