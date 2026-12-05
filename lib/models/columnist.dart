/// Köşe yazarı satırı (liste ekranı).
class Columnist {
  const Columnist({
    required this.author,
    required this.title,
    required this.imageUrl,
    required this.articleUrl,
    required this.paper,
  });

  final String author;
  final String title;
  final String imageUrl;
  final String articleUrl;
  final String paper;

  bool get hasImage => imageUrl.isNotEmpty && !imageUrl.contains('resimyok');
}

/// Okuma modu için ayıklanmış yazı.
class ArticleContent {
  const ArticleContent({
    required this.headline,
    required this.siteName,
    required this.paragraphs,
  });

  final String headline;
  final String siteName;
  final List<String> paragraphs;

  bool get isEmpty => paragraphs.isEmpty;
}
