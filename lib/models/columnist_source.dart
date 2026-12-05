/// Köşe yazısı kaynağının nasıl okunacağı.
enum SourceKind {
  /// Normal HTML sayfası; CSS seçicilerle okunur.
  html,

  /// Kendi sunucunuzun ürettiği `<yazi><resim/><yazar/><baslik/><adres/></yazi>` XML'i.
  serverXml,

  /// Seçici yok; sayfadaki "yazar" bağlantıları sezgisel olarak toplanır.
  heuristic,
}

const String kDefaultArticleBody =
    'div[class="content font-size-19 margin-bottom-md"]';

/// Bir gazetenin köşe yazarları sayfasının tanımı.
///
/// Orijinal Android uygulamadaki `xxxAl.java` dosyalarının birebir karşılığıdır:
/// beş seçici (kap / resim / yazar / başlık / bağlantı) belge üzerinde ayrı ayrı
/// çalıştırılır ve sırayla eşleştirilir.
class ColumnistSource {
  const ColumnistSource({
    required this.id,
    required this.name,
    required this.thumbAsset,
    required this.listUrl,
    this.kind = SourceKind.html,
    this.itemSel = '',
    this.imgSel = '',
    this.authorSel = '',
    this.titleSel = '',
    this.linkSel = '',
    this.imgAttr = 'src',
    this.imgFallbackAttr,
    this.authorAttr = 'text',
    this.titleAttr = 'text',
    this.linkAttr = 'href',
    this.defaultImage,
    this.baseOverride,
    this.userAgent,
    this.charset,
    this.proxyFallback = false,
    this.imgStep = 1,
    this.imgOffset = 0,
    this.serverPath,
    this.bodySel = kDefaultArticleBody,
  });

  final String id;
  final String name;
  final String thumbAsset;
  final String listUrl;
  final SourceKind kind;

  final String itemSel;
  final String imgSel;
  final String authorSel;
  final String titleSel;
  final String linkSel;

  /// 'text' ya da bir öznitelik adı.
  final String imgAttr;

  /// imgAttr boşsa ya da "data:image" ise denenecek öznitelik.
  final String? imgFallbackAttr;
  final String authorAttr;
  final String titleAttr;
  final String linkAttr;

  /// Resim seçicisi yoksa kullanılacak sabit resim.
  final String? defaultImage;

  /// Göreli bağlantıları çözerken kullanılacak adres (listUrl'den farklıysa).
  final String? baseOverride;

  final String? userAgent;

  /// 'windows-1254' gibi; boşsa HTTP başlığı / UTF-8 kullanılır.
  final String? charset;

  /// Doğrudan erişim başarısız olursa sunucudaki `besleme.php` aracı denenir.
  final bool proxyFallback;

  /// Resimler için her `imgStep`'inci eleman (başlangıç `imgOffset`).
  final int imgStep;
  final int imgOffset;

  /// serverXml türü için `serverBase` sonrası yol.
  final String? serverPath;

  /// Yazı gövdesi seçicisi (okuma modu).
  final String bodySel;
}
