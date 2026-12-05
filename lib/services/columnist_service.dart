import 'package:html/dom.dart';

import '../config.dart';
import '../models/columnist.dart';
import '../models/columnist_source.dart';
import 'http_service.dart';
import 'url_utils.dart';

/// Köşe yazarları listesini ve okuma modu için yazı içeriğini getirir.
class ColumnistService {
  ColumnistService(this._http);

  final HttpService _http;

  // ------------------------------------------------------------------
  // Liste
  // ------------------------------------------------------------------
  Future<List<Columnist>> fetchColumnists(ColumnistSource source) async {
    final urls = <String>[source.listUrl];
    if (source.proxyFallback) {
      urls.add('${AppConfig.serverBase}/besleme.php'
          '?url=${Uri.encodeQueryComponent(source.listUrl)}');
    }

    Object? lastError;
    for (final url in urls) {
      try {
        final doc = await _http.getDocument(
          url,
          userAgent: source.userAgent,
          charset: source.charset,
        );
        final list = parse(source, doc);
        if (list.isNotEmpty) return list;
      } catch (e) {
        lastError = e;
      }
    }
    if (lastError is FetchException) throw lastError;
    throw FetchException('Yazar bulunamadı: ${source.name}', url: source.listUrl);
  }

  /// Belgeyi [source] tanımına göre köşe yazarı listesine çevirir.
  static List<Columnist> parse(ColumnistSource source, Document doc) {
    final base = Uri.parse(source.baseOverride ?? source.listUrl);
    switch (source.kind) {
      case SourceKind.serverXml:
        return _parseServerXml(source, doc, base);
      case SourceKind.heuristic:
        return parseHeuristic(doc, base, source.name);
      case SourceKind.html:
        final list = _parseHtml(source, doc, base);
        return list.isNotEmpty
            ? list
            : parseHeuristic(doc, Uri.parse(source.listUrl), source.name);
    }
  }

  static String _valueOf(Element? e, String attr) {
    if (e == null) return '';
    if (attr == 'text') {
      return e.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    }
    return (e.attributes[attr] ?? '').trim();
  }

  static List<Element> _select(Document doc, String selector) =>
      selector.isEmpty ? const <Element>[] : doc.querySelectorAll(selector);

  static Element? _at(List<Element> list, int i) =>
      i >= 0 && i < list.length ? list[i] : null;

  static List<Columnist> _parseHtml(
      ColumnistSource s, Document doc, Uri base) {
    if (s.itemSel.isEmpty) return const <Columnist>[];
    final count = doc.querySelectorAll(s.itemSel).length;
    if (count == 0) return const <Columnist>[];

    final imgs = _select(doc, s.imgSel);
    final authors = _select(doc, s.authorSel);
    final titles = _select(doc, s.titleSel);
    final links = _select(doc, s.linkSel);

    final out = <Columnist>[];
    for (var i = 0; i < count; i++) {
      // Resim
      var image = '';
      if (s.imgSel.isEmpty) {
        image = s.defaultImage ?? '';
      } else {
        final el = _at(imgs, i * s.imgStep + s.imgOffset);
        image = _valueOf(el, s.imgAttr);
        if ((image.isEmpty || image.startsWith('data:')) &&
            s.imgFallbackAttr != null) {
          image = _valueOf(el, s.imgFallbackAttr!);
        }
        image = UrlUtils.resolve(image, base);
        if (image.isEmpty) image = s.defaultImage ?? '';
      }

      final link =
          UrlUtils.resolve(_valueOf(_at(links, i), s.linkAttr), base);
      final author = _valueOf(_at(authors, i), s.authorAttr);
      final title = _valueOf(_at(titles, i), s.titleAttr);
      if (link.isEmpty || (author.isEmpty && title.isEmpty)) continue;

      out.add(Columnist(
        author: author,
        title: title,
        imageUrl: image,
        articleUrl: link,
        paper: _paperFor(s, link),
      ));
    }
    return out;
  }

  /// Sözcü sayfası Korkusuz yazarlarını da içerir; bağlantıya göre ayrılır.
  static String _paperFor(ColumnistSource s, String link) {
    if (s.id == 'sozcu' && link.contains('www.korkusuz.com')) return 'KORKUSUZ';
    return s.name;
  }

  static List<Columnist> _parseServerXml(
      ColumnistSource s, Document doc, Uri base) {
    final items = doc.querySelectorAll('yazi');
    final imgs = doc.querySelectorAll('resim');
    final authors = doc.querySelectorAll('yazar');
    final titles = doc.querySelectorAll('baslik');
    final links = doc.querySelectorAll('adres');

    final out = <Columnist>[];
    for (var i = 0; i < items.length; i++) {
      final link = _valueOf(_at(links, i), 'text');
      final author = _valueOf(_at(authors, i), 'text');
      final title = _valueOf(_at(titles, i), 'text');
      if (link.isEmpty || (author.isEmpty && title.isEmpty)) continue;
      final image = _valueOf(_at(imgs, i), 'text');
      out.add(Columnist(
        author: author,
        title: title,
        imageUrl: image.isEmpty ? '' : UrlUtils.resolve(image, base),
        articleUrl: UrlUtils.resolve(link, base),
        paper: s.name,
      ));
    }
    return out;
  }

  /// Seçici bilinmeyen sayfalar için: "yazar" bağlantılarını toplar.
  static List<Columnist> parseHeuristic(Document doc, Uri base, String paper) {
    final out = <Columnist>[];
    final seen = <String>{};
    for (final a in doc.querySelectorAll('a')) {
      final href = (a.attributes['href'] ?? '').trim();
      if (href.isEmpty || href.startsWith('#') || href.startsWith('javascript')) {
        continue;
      }
      final lower = href.toLowerCase();
      if (!lower.contains('yazar') && !lower.contains('kose')) continue;
      final text = a.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (text.length < 3) continue;
      final url = UrlUtils.resolve(href, base);
      if (url.isEmpty || !seen.add(url)) continue;

      final img = a.querySelector('img');
      var image = '';
      if (img != null) {
        image = (img.attributes['data-src'] ?? img.attributes['src'] ?? '').trim();
        image = UrlUtils.resolve(image, base);
      }
      final strong = a.querySelector('strong, h3, h4, h5, b');
      final author = strong != null
          ? strong.text.replaceAll(RegExp(r'\s+'), ' ').trim()
          : (img?.attributes['alt'] ?? '').trim();
      var title = text;
      if (author.isNotEmpty && title.startsWith(author)) {
        title = title.substring(author.length).trim();
      }
      out.add(Columnist(
        author: author.isEmpty ? text : author,
        title: title,
        imageUrl: image,
        articleUrl: url,
        paper: paper,
      ));
    }
    return out;
  }

  // ------------------------------------------------------------------
  // Okuma modu
  // ------------------------------------------------------------------
  Future<ArticleContent> fetchArticle(
      ColumnistSource source, String articleUrl) async {
    final doc = await _http.getDocument(
      articleUrl,
      userAgent: source.userAgent ?? AppConfig.desktopUserAgent,
    );
    return extractArticle(doc, source.bodySel);
  }

  static String _meta(Document doc, String selector) =>
      (doc.querySelector(selector)?.attributes['content'] ?? '').trim();

  static ArticleContent extractArticle(Document doc, String bodySel) {
    final headline = _firstNonEmpty(<String>[
      _meta(doc, 'meta[property="og:title"]'),
      doc.querySelector('title')?.text.trim() ?? '',
      doc.querySelector('h1')?.text.trim() ?? '',
    ]);
    final site = _firstNonEmpty(<String>[
      _meta(doc, 'meta[property="og:site_name"]'),
      _meta(doc, 'meta[name="author"]'),
    ]);

    var paragraphs = _paragraphsOf(doc.querySelectorAll(bodySel));
    if (paragraphs.isEmpty) {
      for (final sel in const <String>[
        '[itemprop="articleBody"]',
        'article',
        'div.news-text',
        'div.detail-text',
      ]) {
        paragraphs = _paragraphsOf(doc.querySelectorAll(sel));
        if (paragraphs.isNotEmpty) break;
      }
    }
    if (paragraphs.isEmpty) {
      paragraphs = doc
          .querySelectorAll('p')
          .map((p) => p.text.replaceAll(RegExp(r'\s+'), ' ').trim())
          .where((t) => t.length > 60)
          .toList();
    }
    return ArticleContent(
      headline: headline.trim(),
      siteName: site.trim(),
      paragraphs: paragraphs,
    );
  }

  static String _firstNonEmpty(List<String> values) =>
      values.firstWhere((v) => v.trim().isNotEmpty, orElse: () => '');

  static List<String> _paragraphsOf(List<Element> elements) {
    final out = <String>[];
    for (final el in elements) {
      final ps = el.localName == 'p' ? <Element>[el] : el.querySelectorAll('p');
      if (ps.isNotEmpty) {
        for (final p in ps) {
          final t = p.text.replaceAll(RegExp(r'\s+'), ' ').trim();
          if (t.isNotEmpty) out.add(t);
        }
      } else {
        for (final chunk in el.text.split(RegExp(r'\n\s*\n'))) {
          final t = chunk.replaceAll(RegExp(r'\s+'), ' ').trim();
          if (t.isNotEmpty) out.add(t);
        }
      }
    }
    return out;
  }
}
