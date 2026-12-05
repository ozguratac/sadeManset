import 'package:html/dom.dart';

import '../data/cities.dart';
import 'http_service.dart';
import 'url_utils.dart';

/// Yerel gazete birinci sayfaları (Basın İlan Kurumu).
class YerelService {
  YerelService(this._http);

  final HttpService _http;

  static const String _endpoint =
      'https://gazete.bik.gov.tr/Uygulamalar/GazeteIlkSayfalar';

  Future<List<String>> fetchPages(City city) async {
    final url = '$_endpoint?kapsam=yerel&il=${city.code}';
    final doc = await _http.getDocument(url);
    final pages = parsePages(doc, Uri.parse(url));
    if (pages.isEmpty) {
      throw FetchException('Gazete bulunamadı: ${city.name}', url: url);
    }
    return pages;
  }

  static List<String> parsePages(Document doc, Uri base) {
    final out = <String>[];
    for (final img in doc.querySelectorAll('img.img-responsive')) {
      var raw = (img.attributes['src'] ?? '').trim();
      raw = raw.replaceAll('_thumb', '').replaceAll('thumb/', '');
      final url = UrlUtils.resolve(raw, base);
      if (url.isNotEmpty && !out.contains(url)) out.add(url);
    }
    return out;
  }
}
