import 'package:flutter/material.dart';

import '../models/newspaper.dart';
import '../services/ad_service.dart';
import '../services/app_services.dart';
import '../services/image_saver.dart';
import '../theme.dart';

/// Gazete listesini (manşet) görüntüleyicide açar.
void openPaperPager(BuildContext context, List<Newspaper> list, int index) {
  final manset = AppScope.of(context).manset;
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => ImagePagerScreen(
      count: list.length,
      initialIndex: index,
      urlFor: (i) => manset.resolveImageUrl(list[i]),
      labelFor: (i) => list[i].name,
      thumbFor: (context, i) =>
          Image.asset(list[i].thumbAsset, fit: BoxFit.cover),
      favoriteIdFor: (i) => list[i].id,
    ),
  ));
}

/// Tam ekran, yakınlaştırılabilir manşet görüntüleyici.
///
/// Gazete / spor / yerel manşetlerinin hepsi bu ekranı kullanır: sağa-sola
/// kaydırma, alttaki küçük kapak şeridi, çift dokunarak yakınlaştırma,
/// galeriye kaydetme, favoriye ekleme ve komşu
/// sayfaları önceden yükleme.
class ImagePagerScreen extends StatefulWidget {
  const ImagePagerScreen({
    super.key,
    required this.count,
    required this.urlFor,
    required this.labelFor,
    this.initialIndex = 0,
    this.thumbFor,
    this.favoriteIdFor,
  }) : assert(count > 0);

  final int count;
  final int initialIndex;

  /// [index]. sayfanın resim adresi.
  final Future<String> Function(int index) urlFor;

  /// [index]. sayfanın başlığı (gazete adı).
  final String Function(int index) labelFor;

  /// Alttaki küçük kapak şeridi için küçük resim. null ise şerit gösterilmez.
  final Widget Function(BuildContext context, int index)? thumbFor;

  /// Favoriye eklenebilen sayfalar için gazete kimliği. null ya da null
  /// döndürürse favori düğmesi gösterilmez.
  final String? Function(int index)? favoriteIdFor;

  @override
  State<ImagePagerScreen> createState() => _ImagePagerScreenState();
}

class _ImagePagerScreenState extends State<ImagePagerScreen> {
  static const double _stripItem = 52;
  static const double _stripGap = 8;

  late final PageController _controller;
  final ScrollController _strip = ScrollController();
  final TransformationController _zoom = TransformationController();
  final GlobalKey _viewerKey = GlobalKey();
  late int _index;
  bool _zoomed = false;

  /// Ekrana değen parmak sayısı. İki parmak değince sayfa kaydırması kapatılır;
  /// böylece iki parmakla büyütme, sayfa kaydırmasıyla yarışmaz.
  int _pointers = 0;
  final Map<int, Future<String>> _futures = <int, Future<String>>{};
  final Map<int, String> _urls = <int, String>{};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.count - 1);
    _controller = PageController(initialPage: _index);
    AdService.instance.registerAction();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollStrip(jump: true));
  }

  @override
  void dispose() {
    _controller.dispose();
    _strip.dispose();
    _zoom.dispose();
    super.dispose();
  }

  Future<String> _future(int i) {
    return _futures.putIfAbsent(i, () {
      final f = widget.urlFor(i);
      f.then<void>((u) {
        _urls[i] = u;
      }, onError: (Object _) {});
      return f;
    });
  }

  void _retry(int i) {
    setState(() {
      _futures.remove(i);
      _urls.remove(i);
    });
  }

  void _warm(int i) {
    if (i < 0 || i >= widget.count) return;
    _future(i).then<void>((url) {
      if (!mounted) return;
      precacheImage(NetworkImage(url), context).catchError((Object _) {});
    }, onError: (Object _) {});
  }

  void _onPageChanged(int i) {
    setState(() {
      _index = i;
      _zoomed = false;
    });
    _zoom.value = Matrix4.identity(); // yeni gazete normal boyutta açılır
    AdService.instance.registerAction();
    _warm(i + 1);
    _warm(i - 1);
    _scrollStrip();
  }

  void _scrollStrip({bool jump = false}) {
    if (!_strip.hasClients) return;
    final viewport = _strip.position.viewportDimension;
    final target = (_index * (_stripItem + _stripGap) -
        viewport / 2 +
        _stripItem / 2 +
        16)
        .clamp(0.0, _strip.position.maxScrollExtent);
    if (jump) {
      _strip.jumpTo(target);
    } else {
      _strip.animateTo(target,
          duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    }
  }

  void _go(int target) {
    if (target < 0 || target >= widget.count) return;
    if (_controller.hasClients) {
      _controller.animateToPage(
        target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  void _pointerGone() {
    final was = _pointers;
    _pointers = _pointers > 0 ? _pointers - 1 : 0;
    if (was >= 2 && _pointers < 2) setState(() {});
  }

  /// Mevcut ölçeği [factor] kadar değiştirir (1.5 büyütür, 1/1.5 küçültür).
  void _zoomBy(double factor) {
    final current = _zoom.value.getMaxScaleOnAxis();
    final target = (current * factor).clamp(1.0, 6.0);
    if (target <= 1.02) {
      _zoom.value = Matrix4.identity();
      return;
    }
    final k = target / current;
    final box = _viewerKey.currentContext?.findRenderObject() as RenderBox?;
    final c = box == null ? Offset.zero : box.size.center(Offset.zero);
    // Görüntünün merkezine göre ölçekleme (sütun-öncelikli matris).
    final m = Matrix4(
      k, 0, 0, 0, //
      0, k, 0, 0, //
      0, 0, 1, 0, //
      c.dx * (1 - k), c.dy * (1 - k), 0, 1,
    );
    _zoom.value = m * _zoom.value;
  }

  Future<void> _save() async {
    final url = _urls[_index];
    final messenger = ScaffoldMessenger.of(context);
    if (url == null) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Gazete henüz yüklenmedi.')));
      return;
    }
    if (_saving) return;
    setState(() => _saving = true);
    final result = await AppScope.of(context).saver.saveFromUrl(url);
    if (!mounted) return;
    setState(() => _saving = false);
    final text = switch (result) {
      SaveResult.saved => 'Gazete galeriye kaydedildi.',
      SaveResult.permissionDenied => 'Kaydetmek için galeri izni gerekli.',
      SaveResult.failed => 'Gazete kaydedilemedi.',
    };
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _toggleFavorite(String id) async {
    final prefs = AppScope.of(context).prefs;
    final messenger = ScaffoldMessenger.of(context);
    final add = !prefs.isFavorite(id);
    await prefs.setFavorite(id, add);
    messenger.showSnackBar(SnackBar(
      content: Text(add ? 'Kioskuma eklendi.' : 'Kioskumdan çıkarıldı.'),
      duration: const Duration(seconds: 1),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final thumbFor = widget.thumbFor;
    final favId = widget.favoriteIdFor?.call(_index);
    return Scaffold(
      backgroundColor: AppColors.viewerBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: <Widget>[
                  Tooltip(
                    message: 'Kapat',
                    child: Material(
                      color: AppColors.viewerChip,
                      shape: const StadiumBorder(),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () => Navigator.of(context).maybePop(),
                        child: const SizedBox(
                          height: 44,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(10, 0, 16, 0),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(Icons.chevron_left,
                                    color: Colors.white, size: 24),
                                SizedBox(width: 4),
                                Text('Kapat',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: const ShapeDecoration(
                      color: AppColors.viewerChip,
                      shape: StadiumBorder(),
                    ),
                    child: Text(
                      '${widget.labelFor(_index)}  ${_index + 1} / ${widget.count}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) {
                  _pointers++;
                  if (_pointers == 2) setState(() {});
                },
                onPointerUp: (_) => _pointerGone(),
                onPointerCancel: (_) => _pointerGone(),
                child: Stack(
                  key: _viewerKey,
                  children: <Widget>[
                    PageView.builder(
                      controller: _controller,
                      itemCount: widget.count,
                      physics: (_zoomed || _pointers >= 2)
                          ? const NeverScrollableScrollPhysics()
                          : const PageScrollPhysics(),
                      onPageChanged: _onPageChanged,
                      itemBuilder: (context, i) => _PageBody(
                        key: ValueKey<int>(i),
                        future: _future(i),
                        controller: _zoom,
                        onRetry: () => _retry(i),
                        onZoomChanged: (z) {
                          if (i == _index && z != _zoomed) {
                            setState(() => _zoomed = z);
                          }
                        },
                      ),
                    ),
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: Column(
                        children: <Widget>[
                          _ZoomButton(
                              tooltip: 'Büyüt',
                              icon: Icons.add,
                              onTap: () => _zoomBy(1.5)),
                          const SizedBox(height: 8),
                          _ZoomButton(
                              tooltip: 'Küçült',
                              icon: Icons.remove,
                              onTap: () => _zoomBy(1 / 1.5)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Yakınlaştırılınca ipucu ve küçük kapak şeridi aşağı kaybolur, okuma
            // alanı büyür; manşet normal boyuta dönünce geri gelir. Şerit
            // (maintainState) gizliyken de kaydırma konumunu korur.
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: Visibility(
                visible: !_zoomed,
                maintainState: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        'İki parmak ya da + / − ile yakınlaştır · Kaydır: diğer gazete',
                        style: TextStyle(color: AppColors.viewerMuted, fontSize: 12),
                      ),
                    ),
                    if (thumbFor != null && widget.count > 1)
                      SizedBox(
                        height: 76,
                        child: ListView.separated(
                          controller: _strip,
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                          itemCount: widget.count,
                          separatorBuilder: (_, __) => const SizedBox(width: _stripGap),
                          itemBuilder: (context, i) => Semantics(
                            button: true,
                            label: widget.labelFor(i),
                            child: GestureDetector(
                              onTap: () => _go(i),
                              child: Opacity(
                                opacity: i == _index ? 1 : 0.6,
                                child: Container(
                                  width: _stripItem,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                      color: i == _index
                                          ? AppColors.accentBright
                                          : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: thumbFor(context, i),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            _ActionBar(
              saving: _saving,
              onSave: _save,
              favoriteId: favId,
              onFavorite: favId == null ? null : () => _toggleFavorite(favId),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  const _ZoomButton(
      {required this.tooltip, required this.icon, required this.onTap});

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.viewerChip,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.saving,
    required this.onSave,
    required this.favoriteId,
    required this.onFavorite,
  });

  final bool saving;
  final VoidCallback onSave;
  final String? favoriteId;
  final VoidCallback? onFavorite;

  @override
  Widget build(BuildContext context) {
    final prefs = AppScope.of(context).prefs;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.viewerPanel,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 84,
          child: ListenableBuilder(
            listenable: prefs,
            builder: (context, _) {
              final isFav = favoriteId != null && prefs.isFavorite(favoriteId!);
              return Row(
                children: <Widget>[
                  Expanded(
                    child: saving
                        ? const Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      ),
                    )
                        : _Action(
                      tooltip: 'Kaydet',
                      icon: Icons.file_download_outlined,
                      label: 'Galeriye kaydet',
                      onTap: onSave,
                    ),
                  ),
                  if (onFavorite != null)
                    Expanded(
                      child: _Action(
                        tooltip: 'Favori',
                        icon: isFav
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        label: isFav ? 'Kioskumda' : 'Kioskuma ekle',
                        color: const Color(0xFFFF8A73),
                        onTap: onFavorite!,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.tooltip,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Colors.white,
  });

  final String tooltip;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageBody extends StatelessWidget {
  const _PageBody({
    super.key,
    required this.future,
    required this.controller,
    required this.onRetry,
    required this.onZoomChanged,
  });

  final Future<String> future;
  final TransformationController controller;
  final VoidCallback onRetry;
  final ValueChanged<bool> onZoomChanged;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _Status(loading: true, message: 'Gazete Yükleniyor...');
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return _Status(
            loading: false,
            message: 'Gazete Bulunamadı veya İnternet Bağlantısında Sorun Var.',
            onRetry: onRetry,
          );
        }
        return ZoomableNetworkImage(
          url: snapshot.data!,
          controller: controller,
          onRetry: onRetry,
          onZoomChanged: onZoomChanged,
        );
      },
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.loading, required this.message, this.onRetry});

  final bool loading;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (loading)
              const CircularProgressIndicator()
            else
              const Icon(Icons.wifi_off, color: Colors.white70, size: 48),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 15),
            ),
            if (onRetry != null) ...<Widget>[
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: onRetry,
                child: const Text('Yeniden Dene'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Çift dokunma ve çimdikle yakınlaştırılabilen ağ resmi.
class ZoomableNetworkImage extends StatefulWidget {
  const ZoomableNetworkImage({
    super.key,
    required this.url,
    required this.controller,
    required this.onRetry,
    required this.onZoomChanged,
  });

  final String url;

  /// Yakınlaştırma durumu üst ekranda tutulur (düğmeler ve sıfırlama için).
  final TransformationController controller;
  final VoidCallback onRetry;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<ZoomableNetworkImage> createState() => _ZoomableNetworkImageState();
}

class _ZoomableNetworkImageState extends State<ZoomableNetworkImage> {
  Offset _doubleTapPosition = Offset.zero;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTransform);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTransform);
    super.dispose();
  }

  void _onTransform() {
    final zoomed = widget.controller.value.getMaxScaleOnAxis() > 1.02;
    if (zoomed != _zoomed) {
      _zoomed = zoomed;
      widget.onZoomChanged(zoomed);
    }
  }

  void _toggleZoom() {
    if (_zoomed) {
      widget.controller.value = Matrix4.identity();
    } else {
      const s = 2.5;
      final p = _doubleTapPosition;
      final tx = -p.dx * (s - 1);
      final ty = -p.dy * (s - 1);
      // Sütun-öncelikli: ölçek s, öteleme (tx, ty).
      widget.controller.value = Matrix4(
        s, 0, 0, 0, //
        0, s, 0, 0, //
        0, 0, 1, 0, //
        tx, ty, 0, 1,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (d) => _doubleTapPosition = d.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: widget.controller,
        minScale: 1,
        maxScale: 6,
        child: SizedBox.expand(
          child: Image.network(
            widget.url,
            fit: BoxFit.contain,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              final total = progress.expectedTotalBytes;
              return Center(
                child: CircularProgressIndicator(
                  value: total == null
                      ? null
                      : progress.cumulativeBytesLoaded / total,
                ),
              );
            },
            errorBuilder: (context, error, stack) => _Status(
              loading: false,
              message: 'Gazete Bulunamadı veya İnternet Bağlantısında Sorun Var.',
              onRetry: widget.onRetry,
            ),
          ),
        ),
      ),
    );
  }
}