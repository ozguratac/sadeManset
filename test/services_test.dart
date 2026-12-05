import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:sade_manset/data/cities.dart';
import 'package:sade_manset/data/columnist_sources.dart';
import 'package:sade_manset/data/newspapers.dart';
import 'package:sade_manset/models/columnist_source.dart';
import 'package:sade_manset/services/columnist_service.dart';
import 'package:sade_manset/services/http_service.dart';
import 'package:sade_manset/services/manset_service.dart';
import 'package:sade_manset/services/prefs_service.dart';
import 'package:sade_manset/services/spor_service.dart';
import 'package:sade_manset/services/url_utils.dart';
import 'package:sade_manset/services/yerel_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_helpers.dart';

ColumnistSource sourceById(String id) =>
    kColumnistSources.firstWhere((s) => s.id == id);

void main() {
  group('UrlUtils', () {
    test('resolve', () {
      final base = Uri.parse('https://www.example.com/a/b');
      expect(UrlUtils.resolve('/x.jpg', base), 'https://www.example.com/x.jpg');
      expect(UrlUtils.resolve('//cdn.x.com/i.png', base), 'https://cdn.x.com/i.png');
      expect(UrlUtils.resolve('http://y.com/z', base), 'http://y.com/z');
      expect(UrlUtils.resolve('  ', base), '');
      expect(UrlUtils.resolve('data:image/gif;base64,AAAA', base), '');
    });

    test('looksLikeImage / monthSlug / two', () {
      expect(UrlUtils.looksLikeImage('http://a/b.JPG?x=1'), isTrue);
      expect(UrlUtils.looksLikeImage('http://a/b-gazete'), isFalse);
      expect(UrlUtils.monthSlug(1), 'ocak');
      expect(UrlUtils.monthSlug(12), 'aralik');
      expect(UrlUtils.two(7), '07');
    });
  });

  group('HttpService', () {
    test('UTF-8 ve windows-1254 çözümü', () {
      expect(HttpService.decodeBytes(utf8.encode('ğüşiöçİı')), 'ğüşiöçİı');
      expect(
          HttpService.decodeBytes(<int>[0xD0, 0xFD, 0xFE, 0xF0, 0xDD, 0xDE],
              charset: 'windows-1254'),
          'ĞışğİŞ');
    });

    test('UTF-8 olmayan bayt dizisi windows-1254 olarak çözülür', () {
      expect(HttpService.decodeBytes(<int>[0x53, 0xFE, 0x61]), 'Sşa');
    });

    test('404 → FetchException', () async {
      final http = httpWith(<String, String>{});
      await expectLater(http.getString('http://x.test/yok'), throwsA(isA<FetchException>()));
    });

    test('geçersiz adres → FetchException', () async {
      final http = httpWith(<String, String>{});
      await expectLater(http.getString('not a url'), throwsA(isA<FetchException>()));
    });
  });

  group('MansetService', () {
    test('extractImageUrl: gazetemanset sayfası', () {
      final doc = html_parser.parse(
        '<div class="view"><div class="gr"><div class="col-2"><figure class="news-card">'
            '<div class="img lz" data-img="http://resizer.yenisafak.com/?w=500&amp;h=0&amp;url=https://cdn.example.com/p/1.jpg"></div>'
            '</figure></div></div></div>',
      );
      expect(MansetService.extractImageUrl(doc, Uri.parse('http://www.gazetemanset.com/x')),
          'https://cdn.example.com/p/1.jpg');
    });

    test('extractImageUrl: og:image yedeği', () {
      final doc = html_parser.parse(
          '<head><meta property="og:image" content="/img/m.jpg"></head><body></body>');
      expect(MansetService.extractImageUrl(doc, Uri.parse('https://a.test/p')),
          'https://a.test/img/m.jpg');
    });

    test('extractImageUrl: bulunamazsa null', () {
      final doc = html_parser.parse('<p>boş</p>');
      expect(MansetService.extractImageUrl(doc, Uri.parse('https://a.test')), isNull);
    });

    test('parseSourceList + mergeSources', () {
      final doc = html_parser.parse(
          '<liste adres="http://a/1.jpg"/><liste adres=""/><liste adres="http://c/3"/>');
      final server = MansetService.parseSourceList(doc);
      expect(server, <String>['http://a/1.jpg', '', 'http://c/3']);
      final merged = MansetService.mergeSources(server, <String>['f0', 'f1', 'f2', 'f3']);
      expect(merged, <String>['http://a/1.jpg', 'f1', 'http://c/3', 'f3']);
    });

    test('sources(): sunucu listesi alınır ve gün içinde önbelleğe alınır', () async {
      var calls = 0;
      final svc = MansetService(
        httpWith(<String, String>{
          'testOkuDeneme.php': '<liste adres="http://srv/aksam.jpg"/>',
        }, onRequest: (_) => calls++),
        clock: () => DateTime(2026, 12, 5, 10),
      );
      final first = await svc.sources();
      expect(first.length, kNewspapers.length);
      expect(first[0], 'http://srv/aksam.jpg');
      expect(first[1], kNewspapers[1].fallbackSource);
      await svc.sources();
      expect(calls, 1);
      await svc.sources(forceRefresh: true);
      expect(calls, 2);
    });

    test('sources(): istek tarihi biçimi', () async {
      Uri? seen;
      final svc = MansetService(
        httpWith(<String, String>{'testOkuDeneme.php': '<liste adres="x"/>'},
            onRequest: (u) => seen = u),
        clock: () => DateTime(2026, 3, 9),
      );
      await svc.sources();
      expect(seen?.queryParameters['tarih'], '2026-03-09');
    });

    test('sources(): sunucu çökerse yedek liste', () async {
      final svc = MansetService(httpWith(<String, String>{}));
      final list = await svc.sources();
      expect(list, kNewspapers.map((n) => n.fallbackSource).toList());
    });

    test('resolveImageUrl: doğrudan resim adresi aynen döner', () async {
      final svc = MansetService(httpWith(<String, String>{
        'testOkuDeneme.php': '<liste adres="http://img.test/a.jpg"/>',
      }));
      expect(await svc.resolveImageUrl(kNewspapers[0]), 'http://img.test/a.jpg');
    });

    test('resolveImageUrl: sayfadan manşet ayıklanır', () async {
      final svc = MansetService(httpWith(<String, String>{
        'testOkuDeneme.php': '<liste adres="http://page.test/aksam"/>',
        'page.test/aksam':
        '<div class="view"><div class="gr"><div class="col-2"><figure class="news-card">'
            '<div class="img lz" data-img="https://cdn.test/m.jpg"></div></figure></div></div></div>',
      }));
      expect(await svc.resolveImageUrl(kNewspapers[0]), 'https://cdn.test/m.jpg');
    });

    test('resolveImageUrl: hiçbir kaynak çalışmazsa FetchException', () async {
      final svc = MansetService(httpWith(<String, String>{}));
      // fallbackSource'ı doğrudan resim olmayan bir gazete seç (indeks 0).
      await expectLater(svc.resolveImageUrl(kNewspapers[0]), throwsA(isA<FetchException>()));
    });

    test('resolveImageUrl: yedek kaynak doğrudan resimse yine de çalışır', () async {
      final svc = MansetService(httpWith(<String, String>{}));
      final istiklal = kNewspapers.firstWhere((n) => n.id == 'istiklal');
      expect(await svc.resolveImageUrl(istiklal), istiklal.fallbackSource);
    });
  });

  group('SporService', () {
    const page =
        '<div class="photo-list"><div class="img__container"><img data-src="http://i.test/1.jpg"></div>'
        '<div class="img__container"><img src="/2.jpg"></div>'
        '<div class="img__container"><img data-src="http://i.test/1.jpg"></div></div>';

    test('parsePages: data-src/src, tekrarlar elenir', () {
      final pages = SporService.parsePages(
          html_parser.parse(page), Uri.parse('http://srv.test/a.php'));
      expect(pages, <String>['http://i.test/1.jpg', 'http://srv.test/2.jpg']);
    });

    test('fetchPages: bugün boşsa dünü dener', () async {
      final requested = <String>[];
      final svc = SporService(
        httpWith(<String, String>{
          'gun=04&ay=aralik&yil=2026': page,
          'gun=05&ay=aralik&yil=2026': '<p>boş</p>',
        }, onRequest: (u) => requested.add(u.query)),
        clock: () => DateTime(2026, 12, 5),
      );
      final pages = await svc.fetchPages();
      expect(pages.length, 2);
      expect(requested.first, contains('gun=05'));
      expect(requested.last, contains('gun=04'));
    });

    test('fetchPages: ay değişimini doğru geriye sarar', () async {
      final svc = SporService(
        httpWith(<String, String>{'gun=30&ay=kasim&yil=2026': page}),
        clock: () => DateTime(2026, 12, 1),
      );
      expect((await svc.fetchPages()).length, 2);
    });

    test('fetchPages: hiç sayfa yoksa FetchException', () async {
      final svc = SporService(httpWith(<String, String>{'beslemeSpor2': '<p/>'}),
          clock: () => DateTime(2026, 12, 5));
      await expectLater(svc.fetchPages(maxDaysBack: 2), throwsA(isA<FetchException>()));
    });
  });

  group('YerelService', () {
    test('parsePages: küçük resim ekleri temizlenir', () {
      final doc = html_parser.parse(
          '<img class="img-responsive" src="http://img.bik.test/thumb/abc_thumb.jpg">'
              '<img class="img-responsive" src="/x/def_thumb.jpg">'
              '<img class="other" src="/no.jpg">');
      final pages = YerelService.parsePages(doc, Uri.parse('https://gazete.bik.test/p'));
      expect(pages, <String>[
        'http://img.bik.test/abc.jpg',
        'https://gazete.bik.test/x/def.jpg',
      ]);
    });

    test('fetchPages: il kodu isteğe eklenir', () async {
      Uri? seen;
      final svc = YerelService(httpWith(<String, String>{
        'GazeteIlkSayfalar': '<img class="img-responsive" src="/a_thumb.jpg">',
      }, onRequest: (u) => seen = u));
      final pages = await svc.fetchPages(kCities.first);
      expect(pages.length, 1);
      expect(seen?.queryParameters['il'], '${kCities.first.code}');
      expect(seen?.queryParameters['kapsam'], 'yerel');
    });

    test('fetchPages: boş sayfa → FetchException', () async {
      final svc = YerelService(httpWith(<String, String>{'GazeteIlkSayfalar': '<p/>'}));
      await expectLater(svc.fetchPages(kCities.first), throwsA(isA<FetchException>()));
    });
  });

  group('ColumnistService.parse', () {
    test('birgun', () {
      final doc = html_parser.parse(
        '<div class="col-6 col-lg-3 mb-4 p-box"><img src="/img/a.jpg"><div class="prsn">Ali Veli</div>'
            '<h5><a href="/yazi/1">Baslik 1</a></h5></div>'
            '<div class="col-6 col-lg-3 mb-4 p-box"><img src="https://x.test/b.jpg"><div class="prsn">Ayse</div>'
            '<h5><a href="https://www.birgun.net/yazi/2">Baslik 2</a></h5></div>',
      );
      final list = ColumnistService.parse(sourceById('birgun'), doc);
      expect(list.length, 2);
      expect(list[0].author, 'Ali Veli');
      expect(list[0].title, 'Baslik 1');
      expect(list[0].imageUrl, 'https://www.birgun.net/img/a.jpg');
      expect(list[0].articleUrl, 'https://www.birgun.net/yazi/1');
      expect(list[0].paper, 'BİRGÜN');
      expect(list[1].imageUrl, 'https://x.test/b.jpg');
      expect(list[1].articleUrl, 'https://www.birgun.net/yazi/2');
    });

    test('sabah: yazar img alt, başlık a title', () {
      final doc = html_parser.parse(
        '<div class="manset writer"><ul><li><a href="/yazar/a/1" title="Yazi A">'
            '<img src="http://i.test/a.jpg" alt="Yazar A"></a></li></ul></div>',
      );
      final list = ColumnistService.parse(sourceById('sabah'), doc);
      expect(list.length, 1);
      expect(list[0].author, 'Yazar A');
      expect(list[0].title, 'Yazi A');
      expect(list[0].articleUrl, 'http://m.sabah.com.tr/yazar/a/1');
    });

    test('yenicag: her ikinci resim alınır', () {
      String article(int n) =>
          '<article class="author-post-item"><img src="/logo$n.png"><img src="/a$n.jpg">'
              '<div class="author-name mb-2">Yazar $n</div>'
              '<div class="title line-camp line-2">T$n</div><a href="/y/$n">x</a></article>';
      final doc = html_parser.parse(article(1) + article(2));
      final list = ColumnistService.parse(sourceById('yenicag'), doc);
      expect(list.length, 2);
      expect(list[0].imageUrl, 'https://www.yenicaggazetesi.com.tr/a1.jpg');
      expect(list[1].imageUrl, 'https://www.yenicaggazetesi.com.tr/a2.jpg');
      expect(list[1].author, 'Yazar 2');
    });

    test('turkiye: data: resim yerine data-src', () {
      final doc = html_parser.parse(
        '<div class="writers__scroll">'
            '<a class="writers__card--info" href="/y/1"><img src="data:image/gif;base64,AAAA" data-src="/i/a.jpg"></a>'
            '<div class="writers__card--name">Yazar</div>'
            '<a class="writers__card--link" href="/yazi/1"><div class="writers__card--title">Baslik</div></a>'
            '</div>',
      );
      final list = ColumnistService.parse(sourceById('turkiye'), doc);
      expect(list.length, 1);
      expect(list[0].imageUrl, 'https://www.turkiyegazetesi.com.tr/i/a.jpg');
      expect(list[0].articleUrl, 'https://www.turkiyegazetesi.com.tr/yazi/1');
      expect(list[0].title, 'Baslik');
    });

    test('haberturk: sabit resim, öznitelikten yazar/başlık', () {
      final doc = html_parser.parse(
        '<a class="absolute left-0 top-0 w-full h-full gtm-tracker" href="/yazar/x" '
            'data-newsname="Yazar X" title="Yazi X"></a>',
      );
      final list = ColumnistService.parse(sourceById('haberturk'), doc);
      expect(list.length, 1);
      expect(list[0].author, 'Yazar X');
      expect(list[0].title, 'Yazi X');
      expect(list[0].articleUrl, 'http://m.haberturk.com/yazar/x');
      expect(list[0].imageUrl, contains('profile.png'));
    });

    test('sozcu: Korkusuz bağlantıları ayrı gazete olarak işaretlenir', () {
      const item = 'div class="col-lg-6 d-flex align-items-center mb-4"';
      final doc = html_parser.parse(
        '<$item><span class="author-photo flex-shrink-0"><img src="/a.jpg"></span>'
            '<span class="author-name small fw-semibold text-secondary mb-1">A</span>'
            '<a class="d-flex align-items-center author w-100" href="https://www.korkusuz.com.tr/yazar/a">'
            '<span class="fw-bold author-content-title">T</span></a></div>',
      );
      final list = ColumnistService.parse(sourceById('sozcu'), doc);
      expect(list.length, 1);
      expect(list[0].paper, 'KORKUSUZ');
    });

    test('serverXml (aksam)', () {
      final doc = html_parser.parse(
        '<yazi><resim>http://i.test/a.jpg</resim><yazar>Ali</yazar><baslik>T1</baslik><adres>http://x.test/1</adres></yazi>'
            '<yazi><resim></resim><yazar>Veli</yazar><baslik>T2</baslik><adres>http://x.test/2</adres></yazi>',
      );
      final list = ColumnistService.parse(sourceById('aksam'), doc);
      expect(list.length, 2);
      expect(list[0].author, 'Ali');
      expect(list[0].hasImage, isTrue);
      expect(list[1].hasImage, isFalse);
      expect(list[1].articleUrl, 'http://x.test/2');
    });

    test('heuristic (fotomac)', () {
      final doc = html_parser.parse(
        '<a href="/yazarlar/ali-veli"><img src="/a.jpg" alt="Ali"><strong>Ali Veli</strong> Baslik</a>'
            '<a href="/spor/haber">alakasiz bağlantı</a>',
      );
      final list = ColumnistService.parse(sourceById('fotomac'), doc);
      expect(list.length, 1);
      expect(list[0].author, 'Ali Veli');
      expect(list[0].title, 'Baslik');
      expect(list[0].articleUrl, 'https://www.fotomac.com.tr/yazarlar/ali-veli');
    });

    test('html kaynağı eşleşmezse sezgisel yönteme düşer, yoksa boş döner', () {
      final doc = html_parser.parse('<p>bos</p>');
      expect(ColumnistService.parse(sourceById('birgun'), doc), isEmpty);
    });
  });

  group('ColumnistService (ağ)', () {
    test('fetchColumnists: dönüş listesi', () async {
      final svc = ColumnistService(httpWith(<String, String>{
        'birgun.net/yazarlar':
        '<div class="col-6 col-lg-3 mb-4 p-box"><img src="/a.jpg"><div class="prsn">A</div>'
            '<h5><a href="/y/1">T</a></h5></div>',
      }));
      final list = await svc.fetchColumnists(sourceById('birgun'));
      expect(list.single.author, 'A');
    });

    test('fetchColumnists: boş yanıt FetchException', () async {
      final svc = ColumnistService(httpWith(<String, String>{
        'birgun.net/yazarlar': '<p>bos</p>',
      }));
      await expectLater(svc.fetchColumnists(sourceById('birgun')), throwsA(isA<FetchException>()));
    });

    test('fetchColumnists: proxy yedeği (sozcu)', () async {
      final urls = <String>[];
      final svc = ColumnistService(httpWith(<String, String>{
        'besleme.php':
        '<div class="col-lg-6 d-flex align-items-center mb-4"><span class="author-photo flex-shrink-0"><img src="/a.jpg"></span>'
            '<span class="author-name small fw-semibold text-secondary mb-1">A</span>'
            '<a class="d-flex align-items-center author w-100" href="https://www.sozcu.com.tr/y/1">'
            '<span class="fw-bold author-content-title">T</span></a></div>',
      }, onRequest: (u) => urls.add(u.toString())));
      final list = await svc.fetchColumnists(sourceById('sozcu'));
      expect(list.length, 1);
      expect(urls.first, contains('sozcu.com.tr/yazarlar'));
      expect(urls.last, contains('besleme.php?url='));
    });
  });

  group('Okuma modu', () {
    test('extractArticle: seçici ile gövde', () {
      final doc = html_parser.parse(
        '<head><meta property="og:title" content="Büyük Başlık">'
            '<meta property="og:site_name" content="Gazete"></head>'
            '<body><div class="content font-size-19 margin-bottom-md"><p>Birinci paragraf.</p><p>İkinci paragraf.</p></div></body>',
      );
      final a = ColumnistService.extractArticle(doc, kDefaultArticleBody);
      expect(a.headline, 'Büyük Başlık');
      expect(a.siteName, 'Gazete');
      expect(a.paragraphs, <String>['Birinci paragraf.', 'İkinci paragraf.']);
    });

    test('extractArticle: gövde bulunamazsa uzun p etiketleri', () {
      const long = 'Bu yeterince uzun bir paragraf metnidir ve altmış karakteri geçmelidir.';
      final doc = html_parser.parse('<body><p>kısa</p><p>$long</p></body>');
      final a = ColumnistService.extractArticle(doc, 'div.yok');
      expect(a.paragraphs, <String>[long]);
    });

    test('extractArticle: boş sayfa', () {
      final a = ColumnistService.extractArticle(html_parser.parse('<body></body>'), 'div.x');
      expect(a.isEmpty, isTrue);
    });
  });

  group('PrefsService', () {
    setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

    test('favoriler eklenir, çıkarılır ve dinleyicilere bildirilir', () async {
      final prefs = await PrefsService.load();
      var notified = 0;
      prefs.addListener(() => notified++);
      expect(prefs.favorites, isEmpty);

      await prefs.setFavorite('aksam', true);
      await prefs.setFavorite('aksam', true); // değişiklik yok
      await prefs.setFavorite('sabah', true);
      expect(prefs.favorites.map((n) => n.id), <String>['aksam', 'sabah']);
      expect(notified, 2);

      await prefs.setFavorite('aksam', false);
      expect(prefs.isFavorite('aksam'), isFalse);
      expect(prefs.favorites.single.id, 'sabah');
    });

    test('setFavorites listeyi tamamen değiştirir', () async {
      final prefs = await PrefsService.load();
      await prefs.setFavorites(<String>['sozcu', 'sozcu', 'dunya']);
      expect(prefs.favoriteIds.toSet(), <String>{'sozcu', 'dunya'});
    });

    test('son seçilen köşe gazetesi saklanır', () async {
      final prefs = await PrefsService.load();
      expect(prefs.lastColumnistId, '');
      await prefs.setLastColumnistId('sozcu');
      expect(prefs.lastColumnistId, 'sozcu');
    });

    test('açılış sayacı ve değerlendirme eşikleri', () async {
      final prefs = await PrefsService.load();
      expect(await prefs.incrementLaunch(), 1);
      expect(await prefs.incrementLaunch(), 2);
      expect(PrefsService.shouldAskForRating(1), isFalse);
      expect(PrefsService.shouldAskForRating(2), isTrue);
      expect(PrefsService.shouldAskForRating(15), isTrue);
      expect(PrefsService.shouldAskForRating(16), isFalse);
    });
  });
}