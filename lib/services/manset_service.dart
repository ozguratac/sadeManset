import 'package:html/dom.dart';

import '../config.dart';
import '../data/newspapers.dart';
import '../models/newspaper.dart';
import 'http_service.dart';
import 'url_utils.dart';

/// Gazete manşetlerinin (birinci sayfa resimleri) adresini bulur.
///
/// Akış (orijinal uygulama ile aynı):
/// 1. Sunucudan günün kaynak listesi alınır (`testOkuDeneme.php`).
///    Alınamazsa uygulamaya gömülü yedek liste kullanılır.
/// 2. Kaynak doğrudan bir resimse aynen kullanılır; sayfa ise içindeki
///    manşet resmi ayıklanır.
class MansetService {
  MansetService(this._http, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final HttpService _http;
  final DateTime Function() _clock;

  List<String>? _sources;
  String? _sourcesDay;

  /// Her gazete için (gazete sırasıyla) kaynak adresleri.
  Future<List<String>> sources({bool forceRefresh = false}) async {
    final now = _clock();
    final day = '${now.year}-${UrlUtils.two(now.month)}-${UrlUtils.two(now.day)}';
    if (!forceRefresh && _sources != null && _sourcesDay == day) {
      return _sources!;
    }

    final fallback = kNewspapers.map((n) => n.fallbackSource).toList();
    try {
      final doc = await _http.getDocument(
        '${AppConfig.serverBase}/testOkuDeneme.php?tarih=$day',
      );
      final merged = mergeSources(parseSourceList(doc), fallback);
      _sources = merged;
      _sourcesDay = day;
      return merged;
    } on FetchException {
      return fallback; // önbelleğe alma: bir sonraki istekte yeniden dene
    }
  }

  /// `<liste adres="...">` elemanlarını okur.
  static List<String> parseSourceList(Document doc) {
    return doc
        .querySelectorAll('liste')
        .map((e) => (e.attributes['adres'] ?? '').trim())
        .toList();
  }

  /// Sunucudan gelen listeyi yedek liste ile birleştirir (boşlar yedekten dolar).
  static List<String> mergeSources(List<String> server, List<String> fallback) {
    final out = List<String>.of(fallback);
    for (var i = 0; i < out.length && i < server.length; i++) {
      if (server[i].isNotEmpty) out[i] = server[i];
    }
    return out;
  }

  /// [paper] için gösterilecek resmin adresi.
  Future<String> resolveImageUrl(Newspaper paper) async {
    final list = await sources();
    final source = paper.index < list.length
        ? list[paper.index]
        : paper.fallbackSource;
    final url = await _resolveSource(source);
    if (url != null) return url;

    // Sunucu adresi işe yaramadıysa gömülü yedeği de dene.
    if (source != paper.fallbackSource) {
      final alt = await _resolveSource(paper.fallbackSource);
      if (alt != null) return alt;
    }
    throw FetchException('Manşet bulunamadı: ${paper.name}', url: source);
  }

  Future<String?> _resolveSource(String source) async {
    if (source.isEmpty) return null;
    if (UrlUtils.looksLikeImage(source)) return source;
    try {
      final doc = await _http.getDocument(source);
      return extractImageUrl(doc, Uri.parse(source));
    } catch (_) {
      return null;
    }
  }

  /// gazetemanset.com tarzı sayfalardan manşet resmini ayıklar.
  static String? extractImageUrl(Document doc, Uri base) {
    const selectors = <String>[
      'div.view div.gr div.col-2 figure.news-card div.img.lz',
      'figure.news-card [data-img]',
      'div.img.lz[data-img]',
    ];
    for (final sel in selectors) {
      for (final el in doc.querySelectorAll(sel)) {
        final raw = el.attributes['data-img'] ?? '';
        final cleaned = _clean(raw);
        final url = UrlUtils.resolve(cleaned, base);
        if (url.isNotEmpty) return url;
      }
    }
    final og = doc.querySelector('meta[property="og:image"]');
    final content = og?.attributes['content'] ?? '';
    final url = UrlUtils.resolve(content, base);
    return url.isEmpty ? null : url;
  }

  static String _clean(String raw) {
    return raw.replaceFirst('http://resizer.yenisafak.com/?w=500&h=0&url=', '');
  }
}
