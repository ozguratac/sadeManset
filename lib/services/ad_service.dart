import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config.dart';

/// AdMob sarmalayıcısı. Reklamlar kapalıysa ya da platform desteklemiyorsa
/// hiçbir şey yapmaz; uygulama reklamsız çalışmaya devam eder.
class AdService {
  AdService._();

  static final AdService instance = AdService._();

  bool _ready = false;
  InterstitialAd? _interstitial;
  int _actions = 0;
  bool _interstitialShown = false;

  bool get isReady => _ready;

  static bool get _platformSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> init() async {
    if (!AppConfig.adsEnabled || !_platformSupported || _ready) return;
    try {
      await MobileAds.instance.initialize();
      _ready = true;
      _loadInterstitial();
    } catch (_) {
      _ready = false;
    }
  }

  void _loadInterstitial() {
    InterstitialAd.load(
      adUnitId: AppConfig.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (error) => _interstitial = null,
      ),
    );
  }

  /// Her gazete/sayfa açılışında çağrılır. Eşik aşılınca oturum başına bir kez
  /// geçiş reklamı gösterir (orijinal uygulamadaki davranış).
  void registerAction() {
    if (!_ready || _interstitialShown) return;
    _actions++;
    if (_actions <= AppConfig.interstitialAfterActions) return;
    final ad = _interstitial;
    if (ad == null) return;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) => ad.dispose(),
      onAdFailedToShowFullScreenContent: (ad, error) => ad.dispose(),
    );
    _interstitial = null;
    _interstitialShown = true;
    ad.show();
  }
}
