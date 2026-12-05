import '../models/columnist_source.dart';

const String _profilePng = 'https://static.daktilo.com/users/1588/profile.png';
const String _oldFirefox =
    'Mozilla/5.0 (Windows; U; WindowsNT 5.1; en-US; rv1.8.1.6) Gecko/20070725 Firefox/2.0.0.6';

/// Köşe yazıları bölümündeki gazeteler. Sıra, orijinal uygulamadaki
/// "Erişmek İstediğiniz Gazeteyi Seçiniz" ekranıyla aynıdır.
///
/// Bir sitenin tasarımı değişirse yalnızca ilgili kaydın seçicilerini
/// güncellemeniz yeterlidir.
const List<ColumnistSource> kColumnistSources = <ColumnistSource>[
  ColumnistSource(
    id: 'aksam',
    name: 'AKŞAM',
    thumbAsset: 'assets/images/aksam_t.jpg',
    listUrl: 'http://bilisimkalesi.com/sadeManset/yazar/aksam.php',
    kind: SourceKind.serverXml,
  ),
  ColumnistSource(
    id: 'birgun',
    name: 'BİRGÜN',
    thumbAsset: 'assets/images/birgun_t.jpg',
    listUrl: 'https://www.birgun.net/yazarlar',
    itemSel: 'div[class="col-6 col-lg-3 mb-4 p-box"]',
    imgSel: 'div[class="col-6 col-lg-3 mb-4 p-box"] img',
    authorSel: 'div[class="col-6 col-lg-3 mb-4 p-box"] div[class="prsn"]',
    titleSel: 'div[class="col-6 col-lg-3 mb-4 p-box"] h5',
    linkSel: 'div[class="col-6 col-lg-3 mb-4 p-box"] h5 a',
  ),
  ColumnistSource(
    id: 'cumhuriyet',
    name: 'CUMHURİYET',
    thumbAsset: 'assets/images/cumhuriyet_t.jpg',
    listUrl: 'https://www.cumhuriyet.com.tr/BugununKoseleri',
    userAgent: _oldFirefox,
    itemSel: 'div[class="col-xs-12 col-sm-6 col-md-6 col-lg-6"]',
    imgSel:
        'div[class="col-xs-12 col-sm-6 col-md-6 col-lg-6"] div[class="bilgiler"] img',
    authorSel: 'div[class="col-xs-12 col-sm-6 col-md-6 col-lg-6"] div[class="adi"]',
    titleSel:
        'div[class="col-xs-12 col-sm-6 col-md-6 col-lg-6"] span[class="son-yazisi"]',
    linkSel: 'div[class="col-xs-12 col-sm-6 col-md-6 col-lg-6"] a',
    bodySel: 'div[class="author-the-content"]',
  ),
  ColumnistSource(
    id: 'dunya',
    name: 'DÜNYA',
    thumbAsset: 'assets/images/dunya_t.jpg',
    listUrl: 'https://www.dunya.com/yazarlar',
    itemSel: 'div[class="col-12 col-md-4 col-lg-3 d-xl-flex d-lg-flex"]',
    imgSel:
        'div[class="col-12 col-md-4 col-lg-3 d-xl-flex d-lg-flex"] div[class="item"] img',
    authorSel:
        'div[class="col-12 col-md-4 col-lg-3 d-xl-flex d-lg-flex"] div[class="item"] a[class="name"]',
    titleSel:
        'div[class="col-12 col-md-4 col-lg-3 d-xl-flex d-lg-flex"] div[class="item"] a[class="title"]',
    linkSel:
        'div[class="col-12 col-md-4 col-lg-3 d-xl-flex d-lg-flex"] div[class="item"] a[class="title"]',
  ),
  ColumnistSource(
    id: 'fanatik',
    name: 'FANATİK',
    thumbAsset: 'assets/images/fanatik_t.jpg',
    listUrl: 'https://www.fanatik.com.tr/yazarlar',
    itemSel: 'div[class="author"]',
    imgSel: 'div[class="author"] a[class="author__image_url"] img',
    authorSel: 'div[class="author"] a[class="author__name"]',
    titleSel: 'div[class="author"] a[class="author__title"]',
    linkSel: 'div[class="author"] a[class="author__title"]',
    bodySel: 'div[class="news_detial"] p',
  ),
  ColumnistSource(
    id: 'fotomac',
    name: 'FOTOMAÇ',
    thumbAsset: 'assets/images/fotomac_t.jpg',
    listUrl: 'https://www.fotomac.com.tr/yazarlar',
    kind: SourceKind.heuristic,
    bodySel: 'div[class="txt"]',
  ),
  ColumnistSource(
    id: 'haberturk',
    name: 'HABERTÜRK',
    thumbAsset: 'assets/images/haberturk_t.jpg',
    listUrl: 'https://m.haberturk.com/htyazarlar',
    itemSel: 'a[class="absolute left-0 top-0 w-full h-full gtm-tracker"]',
    authorSel: 'a[class="absolute left-0 top-0 w-full h-full gtm-tracker"]',
    authorAttr: 'data-newsname',
    titleSel: 'a[class="absolute left-0 top-0 w-full h-full gtm-tracker"]',
    titleAttr: 'title',
    linkSel: 'a[class="absolute left-0 top-0 w-full h-full gtm-tracker"]',
    defaultImage: _profilePng,
    baseOverride: 'http://m.haberturk.com',
    bodySel: 'div[class="group detail"]',
  ),
  ColumnistSource(
    id: 'hurriyet',
    name: 'HÜRRİYET',
    thumbAsset: 'assets/images/hurriyet_t.jpg',
    listUrl: 'http://bilisimkalesi.com/sadeManset/yazar/hurriyet.php',
    kind: SourceKind.serverXml,
  ),
  ColumnistSource(
    id: 'karar',
    name: 'KARAR',
    thumbAsset: 'assets/images/karar_t.jpg',
    listUrl: 'http://bilisimkalesi.com/sadeManset/yazar/karar.php',
    kind: SourceKind.serverXml,
  ),
  ColumnistSource(
    id: 'korkusuz',
    name: 'KORKUSUZ',
    thumbAsset: 'assets/images/korkusuz_t.jpg',
    listUrl: 'https://www.korkusuz.com.tr/yazarlar/',
    itemSel: 'div[class="col-lg-4 d-flex align-items-center mb-4"]',
    imgSel: 'div[class="col-lg-4 d-flex align-items-center mb-4"] img',
    authorSel:
        'div[class="col-lg-4 d-flex align-items-center mb-4"] span[class="author-name small fw-semibold text-secondary mb-1"]',
    titleSel:
        'div[class="col-lg-4 d-flex align-items-center mb-4"] span[class="fw-bold author-content-title"]',
    linkSel: 'div[class="col-lg-4 d-flex align-items-center mb-4"] a',
  ),
  ColumnistSource(
    id: 'milliyet',
    name: 'MİLLİYET',
    thumbAsset: 'assets/images/milliyet_t.jpg',
    listUrl: 'http://m.milliyet.com.tr/yazarlar/',
    itemSel: 'div[class="card-listing"] a[class="card-listing__link"]',
    imgSel: 'div[class="card-listing"] a[class="card-listing__link"] img',
    authorSel: 'div[class="card-listing"] span[class="card-listing__author-name"]',
    titleSel: 'div[class="card-listing"] span[class="card-listing__title"]',
    linkSel: 'div[class="card-listing"] a',
    baseOverride: 'http://www.milliyet.com.tr',
  ),
  ColumnistSource(
    id: 'milli',
    name: 'MİLLİ GAZETE',
    thumbAsset: 'assets/images/milli_gazete_t.jpg',
    listUrl: 'https://www.milligazete.com.tr/yazarlar',
    userAgent: _oldFirefox,
    itemSel:
        'section[class="liste-yazar row-4 row-sm-2 row-ms-1 gut-1 link-2"] article',
    authorSel:
        'section[class="liste-yazar row-4 row-sm-2 row-ms-1 gut-1 link-2"] article h3[class="mt15"]',
    titleSel:
        'section[class="liste-yazar row-4 row-sm-2 row-ms-1 gut-1 link-2"] article h4',
    linkSel:
        'section[class="liste-yazar row-4 row-sm-2 row-ms-1 gut-1 link-2"] article a',
    defaultImage: _profilePng,
  ),
  ColumnistSource(
    id: 'posta',
    name: 'POSTA',
    thumbAsset: 'assets/images/posta_t.jpg',
    listUrl: 'https://www.posta.com.tr/yazarlar',
    itemSel: 'div[class="col-12 col-sm-6 col-md-4 card-listing"]',
    imgSel: 'div[class="col-12 col-sm-6 col-md-4 card-listing"] img',
    imgAttr: 'data-src',
    imgFallbackAttr: 'src',
    authorSel:
        'div[class="col-12 col-sm-6 col-md-4 card-listing"] span[class="card-listing__author-name"]',
    titleSel:
        'div[class="col-12 col-sm-6 col-md-4 card-listing"] span[class="card-listing__title"]',
    linkSel:
        'div[class="col-12 col-sm-6 col-md-4 card-listing"] a[class="card-listing__link"]',
    bodySel: 'div[class="author-article-text"]',
  ),
  ColumnistSource(
    id: 'sabah',
    name: 'SABAH',
    thumbAsset: 'assets/images/sabah_t.jpg',
    listUrl: 'http://m.sabah.com.tr/yazarlar',
    itemSel: 'div[class="manset writer"] li a',
    imgSel: 'div[class="manset writer"] li a img',
    authorSel: 'div[class="manset writer"] li a img',
    authorAttr: 'alt',
    titleSel: 'div[class="manset writer"] li a',
    titleAttr: 'title',
    linkSel: 'div[class="manset writer"] li a',
    proxyFallback: true,
    bodySel: 'div[class="detailText"]',
  ),
  ColumnistSource(
    id: 'sozcu',
    name: 'SÖZCÜ',
    thumbAsset: 'assets/images/sozcu_t.jpg',
    listUrl: 'https://www.sozcu.com.tr/yazarlar',
    itemSel: 'div[class="col-lg-6 d-flex align-items-center mb-4"]',
    imgSel:
        'div[class="col-lg-6 d-flex align-items-center mb-4"] span[class="author-photo flex-shrink-0"] img',
    authorSel:
        'div[class="col-lg-6 d-flex align-items-center mb-4"] span[class="author-name small fw-semibold text-secondary mb-1"]',
    titleSel:
        'div[class="col-lg-6 d-flex align-items-center mb-4"] span[class="fw-bold author-content-title"]',
    linkSel:
        'div[class="col-lg-6 d-flex align-items-center mb-4"] a[class="d-flex align-items-center author w-100"]',
    proxyFallback: true,
    bodySel: 'div[class="author-the-content"]',
  ),
  ColumnistSource(
    id: 'star',
    name: 'STAR',
    thumbAsset: 'assets/images/star_t.jpg',
    listUrl: 'https://m.star.com.tr/yazarlar/',
    charset: 'windows-1254',
    itemSel: 'div[class="container"] div[class="col-4 col-mb-12"]',
    imgSel: 'div[class="container"] div[class="col-4 col-mb-12"] img',
    authorSel:
        'div[class="container"] div[class="col-4 col-mb-12"] div[class="name font-weight-7 margin-bottom-md width-full"]',
    titleSel: 'div[class="container"] div[class="col-4 col-mb-12"] h3',
    linkSel:
        'div[class="container"] div[class="col-4 col-mb-12"] a[class="full-link"]',
  ),
  ColumnistSource(
    id: 'takvim',
    name: 'TAKVİM',
    thumbAsset: 'assets/images/takvim_t.jpg',
    listUrl: 'http://bilisimkalesi.com/sadeManset/yazar/takvim.php',
    kind: SourceKind.serverXml,
  ),
  ColumnistSource(
    id: 'turkiye',
    name: 'TÜRKİYE',
    thumbAsset: 'assets/images/turkiye_t.jpg',
    listUrl: 'https://www.turkiyegazetesi.com.tr/yazarlar',
    itemSel: 'div[class="writers__scroll"] a[class="writers__card--info"]',
    imgSel: 'div[class="writers__scroll"] a[class="writers__card--info"] img',
    imgFallbackAttr: 'data-src',
    authorSel: 'div[class="writers__scroll"] div[class="writers__card--name"]',
    titleSel:
        'div[class="writers__scroll"] a[class="writers__card--link"] div[class="writers__card--title"]',
    linkSel: 'div[class="writers__scroll"] a[class="writers__card--link"]',
  ),
  ColumnistSource(
    id: 'yeniakit',
    name: 'YENİ AKİT',
    thumbAsset: 'assets/images/yeni_akit_t.jpg',
    listUrl: 'https://www.yeniakit.com.tr/yazarlar',
    itemSel: 'section[class="ppModuleArticleCard"] div[class="element"]',
    imgSel: 'section[class="ppModuleArticleCard"] div[class="element"] img',
    imgAttr: 'data-src',
    imgFallbackAttr: 'src',
    authorSel:
        'section[class="ppModuleArticleCard"] div[class="element"] p[class="authorName"]',
    titleSel:
        'section[class="ppModuleArticleCard"] div[class="element"] p[class="postTitle"]',
    linkSel: 'section[class="ppModuleArticleCard"] div[class="element"] a',
  ),
  ColumnistSource(
    id: 'yenisafak',
    name: 'YENİ ŞAFAK',
    thumbAsset: 'assets/images/yeni_safak_t.jpg',
    listUrl: 'https://www.yenisafak.com/yazarlar/bugun-yazanlar',
    itemSel: 'div[class="ys-link"] div[class="card-image"] img',
    imgSel: 'div[class="ys-link"] div[class="card-image"] img',
    imgAttr: 'data-src',
    imgFallbackAttr: 'src',
    authorSel: 'div[class="ys-link"] div[class="card-content"] p[class="name"]',
    titleSel: 'div[class="ys-link"] div[class="card-content"] h2',
    linkSel: 'div[class="left-content"] div[class="ys-link"] a',
  ),
  ColumnistSource(
    id: 'yenicag',
    name: 'YENİ ÇAĞ',
    thumbAsset: 'assets/images/yeni_cag_t.jpg',
    listUrl: 'https://www.yenicaggazetesi.com.tr/yazarlar.htm',
    itemSel: 'article[class="author-post-item"]',
    imgSel: 'article[class="author-post-item"] img',
    imgStep: 2,
    imgOffset: 1,
    authorSel: 'article[class="author-post-item"] div[class="author-name mb-2"]',
    titleSel:
        'article[class="author-post-item"] div[class="title line-camp line-2"]',
    linkSel: 'article[class="author-post-item"] a',
    proxyFallback: true,
  ),
];
