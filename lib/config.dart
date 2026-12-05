import 'package:flutter/foundation.dart';

/// Uygulama genelinde kullanılan sabitler.
///
/// Veri kaynaklarını (adresler / seçiciler) değiştirmeniz gerekirse
/// `lib/data/` klasöründeki dosyalara bakın; burası yalnızca genel ayarlar içerir.
class AppConfig {
  AppConfig._();

  static const String appName = 'Sade Manşet';

  /// Orijinal uygulamanın kullandığı kendi sunucunuz.
  /// (manşet listesi, spor manşetleri, bazı köşe yazısı beslemeleri)
  static const String serverBase = 'http://www.bilisimkalesi.com/sadeManset';

  /// Google Play paket adı (değerlendirme bağlantısı için).
  static const String playPackage = 'com.mozosoft.zgr.gaste';

  static const Duration requestTimeout = Duration(seconds: 15);

  static const String mobileUserAgent =
      'Mozilla/5.0 (iPhone; U; CPU like Mac OS X; en) AppleWebKit/420+ '
      '(KHTML, like Gecko) Version/3.0 Mobile/1A543a Safari/419.3';

  static const String desktopUserAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:66.0) '
      'Gecko/20100101 Firefox/66.0';

  /// Ana ekrandaki kategori çipleri (Tümü / Ulusal / Spor ...).
  /// Gazeteler henüz kategorilere ayrılmadığı için kapalı. Açmak için true yapın
  /// ve `lib/data/newspapers.dart` içinde gazetelere `category:` değeri verin.
  static const bool showCategoryChips = false;

  // ---- Reklamlar -------------------------------------------------------
  /// Reklamları tamamen kapatmak için false yapın.
  static const bool adsEnabled = true;

  /// Debug modunda Google'ın test reklamları kullanılır (kendi reklamınıza
  /// tıklamak AdMob politikasına aykırıdır). Release'te sizin kimlikleriniz.
  static String get bannerAdUnitId => kDebugMode
      ? 'ca-app-pub-3940256099942544/6300978111'
      : 'ca-app-pub-4061139306454785/4349574756';

  static String get interstitialAdUnitId => kDebugMode
      ? 'ca-app-pub-3940256099942544/1033173712'
      : 'ca-app-pub-4061139306454785/2658586844';

  /// Kaç işlemden sonra (oturum başına bir kez) geçiş reklamı gösterilir.
  static const int interstitialAfterActions = 4;
}
