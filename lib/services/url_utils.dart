/// Adres yardımcıları.
class UrlUtils {
  UrlUtils._();

  /// [raw] değerini [base] adresine göre mutlak adrese çevirir.
  /// Boş değer için boş metin döner. `//cdn.x/img.jpg` → `https://cdn.x/img.jpg`
  static String resolve(String raw, Uri base) {
    final value = raw.trim();
    if (value.isEmpty) return '';
    if (value.startsWith('data:')) return '';
    if (value.startsWith('//')) {
      return '${base.scheme.isEmpty ? 'https' : base.scheme}:$value';
    }
    try {
      return base.resolve(value).toString();
    } on FormatException {
      return '';
    }
  }

  static bool looksLikeImage(String url) {
    final path = url.split('?').first.toLowerCase();
    return path.endsWith('.jpg') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.png') ||
        path.endsWith('.webp') ||
        path.endsWith('.gif');
  }

  static const List<String> _trMonths = <String>[
    'ocak',
    'subat',
    'mart',
    'nisan',
    'mayis',
    'haziran',
    'temmuz',
    'agustos',
    'eylul',
    'ekim',
    'kasim',
    'aralik',
  ];

  /// 1..12 → ocak..aralik (sunucunun beklediği ASCII yazım).
  static String monthSlug(int month) => _trMonths[month - 1];

  static String two(int v) => v.toString().padLeft(2, '0');
}
