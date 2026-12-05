/// Bir gazete (manşet kaynağı).
class Newspaper {
  const Newspaper({
    required this.index,
    required this.id,
    required this.name,
    required this.thumbAsset,
    required this.fallbackSource,
    this.category = '',
  });

  /// Listedeki sıra (sunucudan gelen manşet listesi ile aynı sıradadır).
  final int index;

  /// Kalıcı kimlik (favoriler bununla saklanır).
  final String id;

  final String name;
  final String thumbAsset;

  /// Sunucu listesi alınamazsa kullanılacak sayfa ya da doğrudan resim adresi.
  final String fallbackSource;

  /// İsteğe bağlı kategori (ör. 'Ulusal', 'Spor'). Boşsa yalnızca "Tümü" içinde görünür.
  final String category;
}
