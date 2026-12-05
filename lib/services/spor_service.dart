import 'package:html/dom.dart';

import '../config.dart';
import 'http_service.dart';
import 'url_utils.dart';

/// "Spor sayfaları": günün spor gazetesi manşetleri (resim listesi).
class SporService {
  SporService(this._http, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final HttpService _http;
  final DateTime Function() _clock;

  /// Bugünden geriye doğru en fazla [maxDaysBack] gün arar; resim bulunan
  /// ilk günün listesini döndürür.
  Future<List<String>> fetchPages({int maxDaysBack = 7}) async {
    var day = _clock();
    for (var i = 0; i <= maxDaysBack; i++) {
      final url = '${AppConfig.serverBase}/beslemeSpor2.php'
          '?gun=${UrlUtils.two(day.day)}'
          '&ay=${UrlUtils.monthSlug(day.month)}'
          '&yil=${day.year}';
      try {
        final doc = await _http.getDocument(url);
        final pages = parsePages(doc, Uri.parse(url));
        if (pages.isNotEmpty) return pages;
      } on FetchException {
        // bir sonraki güne geç
      }
      day = day.subtract(const Duration(days: 1));
    }
    // Son çare: tarihsiz sayfa.
    try {
      const base = '${AppConfig.serverBase}/beslemeSpor2.php';
      final doc = await _http.getDocument(base);
      final pages = parsePages(doc, Uri.parse(base));
      if (pages.isNotEmpty) return pages;
    } on FetchException {
      // aşağıda hata verilecek
    }
    throw FetchException('Bulunduğunuz tarihe ait gazete sayfaları bulunamadı.');
  }

  static List<String> parsePages(Document doc, Uri base) {
    final out = <String>[];
    for (final img
        in doc.querySelectorAll('div.photo-list div.img__container img')) {
      var raw = (img.attributes['data-src'] ?? '').trim();
      if (raw.isEmpty) raw = (img.attributes['src'] ?? '').trim();
      final url = UrlUtils.resolve(raw, base);
      if (url.isNotEmpty && !out.contains(url)) out.add(url);
    }
    return out;
  }
}
