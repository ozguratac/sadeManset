import 'package:flutter/material.dart';

import '../theme.dart';

/// Gazete kapağı kartı: gölgeli 3:4 kapak, isteğe bağlı favori yıldızı ve ad.
///
/// [image] kapağın içeriğidir (asset ya da ağ resmi). Kart bulunduğu hücreyi
/// doldurur; yükseklik dar olursa kapak kırpılır, taşma olmaz.
/// Beyaz çerçeve ile gazete görseli arasındaki boşluk (px). Artırırsanız görsel küçülür.
const double coverPadding = 6;

class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.image,
    required this.label,
    required this.onTap,
    this.isFavorite,
    this.onToggleFavorite,
  });

  final Widget image;
  final String label;
  final VoidCallback onTap;

  /// null ise yıldız gösterilmez.
  final bool? isFavorite;
  final VoidCallback? onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Semantics(
                button: true,
                label: label,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x2E281E0A),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        // Beyaz çerçeveden içeri doğru boşluk: görsel kenarlara yapışmaz.
                        Padding(padding: const EdgeInsets.all(coverPadding), child: image),
                        Material(
                          type: MaterialType.transparency,
                          child: InkWell(onTap: onTap),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (isFavorite != null)
                Positioned(
                  top: 0,
                  right: 0,
                  child: _StarButton(
                    on: isFavorite!,
                    label: label,
                    onTap: onToggleFavorite,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
      ],
    );
  }
}

class _StarButton extends StatelessWidget {
  const _StarButton({required this.on, required this.label, this.onTap});

  final bool on;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Görünen daire 30 px, dokunma alanı 44 px.
    return Semantics(
      button: true,
      label: on ? '$label favorilerden çıkar' : '$label favorilere ekle',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(
                color: Color(0xEBFFFFFF),
                shape: BoxShape.circle,
              ),
              child: Icon(
                on ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 20,
                color: AppColors.accent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Raftaki küçük kapak (yalnızca resim, dokununca açılır).
class ShelfCover extends StatelessWidget {
  const ShelfCover({
    super.key,
    required this.image,
    required this.label,
    required this.onTap,
  });

  final Widget image;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: SizedBox(
        width: 78,
        child: AspectRatio(
          aspectRatio: 3 / 4,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                    color: Color(0x2E281E0A), blurRadius: 6, offset: Offset(0, 2)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  ColoredBox(color: Colors.white, child: Padding(padding: const EdgeInsets.all(4), child: image)),
                  Material(
                    type: MaterialType.transparency,
                    child: InkWell(onTap: onTap),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}