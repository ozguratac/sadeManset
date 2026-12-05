import 'package:flutter/material.dart';

import '../data/columnist_sources.dart';
import '../models/columnist.dart';
import '../models/columnist_source.dart';
import '../services/ad_service.dart';
import '../services/app_services.dart';
import '../theme.dart';
import '../widgets/page_header.dart';
import 'article_screen.dart';

class _Entry {
  const _Entry(this.source, this.columnist);

  final ColumnistSource source;
  final Columnist columnist;
}

/// Köşeler sekmesi: gazeteye göre süzülebilen köşe yazısı kartları.
///
/// "Tümü" seçiliyken bütün kaynaklar paralel yüklenir; gelenler listeye
/// eklenir, çalışmayan kaynaklar sessizce atlanır.
class KoseTab extends StatefulWidget {
  const KoseTab({super.key});

  @override
  State<KoseTab> createState() => _KoseTabState();
}

class _KoseTabState extends State<KoseTab> {
  int _selected = 0; // 0 = Tümü, n = kColumnistSources[n - 1]
  final Map<String, List<_Entry>> _data = <String, List<_Entry>>{};
  final Set<String> _loading = <String>{};
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      final saved = AppScope.of(context).prefs.lastColumnistId;
      final idx = kColumnistSources.indexWhere((s) => s.id == saved);
      _selected = idx < 0 ? 0 : idx + 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ensure();
      });
    }
  }

  List<ColumnistSource> get _scope => _selected == 0
      ? kColumnistSources
      : <ColumnistSource>[kColumnistSources[_selected - 1]];

  void _ensure({bool force = false}) {
    for (final s in _scope) {
      _load(s, force: force);
    }
  }

  Future<void> _load(ColumnistSource source, {bool force = false}) async {
    if (_loading.contains(source.id)) return;
    if (!force && _data.containsKey(source.id)) return;
    final service = AppScope.of(context).columnists;
    setState(() => _loading.add(source.id));
    List<_Entry> result;
    try {
      final list = await service.fetchColumnists(source);
      result = <_Entry>[for (final c in list) _Entry(source, c)];
    } catch (_) {
      result = const <_Entry>[];
    }
    if (!mounted) return;
    setState(() {
      _loading.remove(source.id);
      _data[source.id] = result;
    });
  }

  Future<void> _refresh() async {
    _ensure(force: true);
    // Yenileme göstergesi, yükleme bitene kadar dönsün.
    while (mounted && _scope.any((s) => _loading.contains(s.id))) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  List<_Entry> _entries() => <_Entry>[
    for (final s in _scope) ...?_data[s.id],
  ];

  Future<void> _pickSource() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _SourceSheet(selected: _selected),
    );
    if (picked == null || picked == _selected || !mounted) return;
    setState(() => _selected = picked);
    AppScope.of(context)
        .prefs
        .setLastColumnistId(picked == 0 ? '' : kColumnistSources[picked - 1].id);
    _ensure();
  }

  void _open(_Entry e) {
    AdService.instance.registerAction();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ArticleScreen(source: e.source, columnist: e.columnist),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries();
    final busy = _scope.any((s) => _loading.contains(s.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const PageHeader(kicker: 'Bugün yazılanlar', title: 'Köşe Yazıları'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
          child: _SourcePickerButton(
            selected: _selected,
            onTap: _pickSource,
          ),
        ),
        if (busy && entries.isNotEmpty)
          const LinearProgressIndicator(minHeight: 2),
        Expanded(child: _buildList(entries, busy)),
        const _ReadingModeBar(),
      ],
    );
  }

  Widget _buildList(List<_Entry> entries, bool busy) {
    if (entries.isEmpty) {
      if (busy) {
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Yazarlar yükleniyor...'),
            ],
          ),
        );
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              const Text(
                'Bir Sorun Oluştu. Lütfen Tekrar Deneyiniz.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => _ensure(force: true),
                child: const Text('Yeniden Dene'),
              ),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        itemCount: entries.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) => ColumnistTile(
          columnist: entries[i].columnist,
          onTap: () => _open(entries[i]),
        ),
      ),
    );
  }
}

/// "Gazete: Tümü ▾" düğmesi: seçili gazeteyi gösterir, dokununca ızgara açar.
class _SourcePickerButton extends StatelessWidget {
  const _SourcePickerButton({required this.selected, required this.onTap});

  final int selected; // 0 = Tümü

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final source = selected == 0 ? null : kColumnistSources[selected - 1];
    return Semantics(
      button: true,
      label: 'Gazete seç',
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.line),
        ),
        child: InkWell(
          customBorder:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 30,
                    height: 40,
                    child: source == null
                        ? const Icon(Icons.apps_rounded, color: AppColors.ink)
                        : Image.asset(source.thumbAsset, fit: BoxFit.contain),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Gazete: ${source?.name ?? 'Tümü'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Icon(Icons.expand_more, color: AppColors.ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Alttan açılan gazete ızgarası. Seçilen indeksi döndürür (0 = Tümü).
class _SourceSheet extends StatelessWidget {
  const _SourceSheet({required this.selected});

  final int selected;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 8, 6),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text('Gazete seç',
                        style: serifStyle(size: 22, weight: FontWeight.w700)),
                  ),
                  IconButton(
                    tooltip: 'Kapat',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Flexible(
              child: GridView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  childAspectRatio: 0.6,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 8,
                ),
                itemCount: kColumnistSources.length + 1,
                itemBuilder: (context, i) {
                  final source = i == 0 ? null : kColumnistSources[i - 1];
                  return _SourceCell(
                    label: source?.name ?? 'Tümü',
                    selected: i == selected,
                    image: source == null
                        ? const Center(
                      child: Icon(Icons.apps_rounded, color: AppColors.ink),
                    )
                        : Image.asset(source.thumbAsset, fit: BoxFit.contain),
                    onTap: () => Navigator.of(context).pop(i),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceCell extends StatelessWidget {
  const _SourceCell({
    required this.label,
    required this.selected,
    required this.image,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Widget image;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Column(
          children: <Widget>[
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: selected ? AppColors.accentBright : AppColors.line,
                    width: selected ? 2.5 : 1,
                  ),
                ),
                child: image,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadingModeBar extends StatelessWidget {
  const _ReadingModeBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      padding: const EdgeInsets.only(left: 20, right: 6),
      decoration: const ShapeDecoration(
        color: AppColors.nav,
        shape: StadiumBorder(),
      ),
      child: Row(
        children: <Widget>[
          const Expanded(
            child: Text(
              'Yazıda okuma modu: temiz ve büyük yazı',
              style: TextStyle(
                  color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
                color: AppColors.accentBright, shape: BoxShape.circle),
            child: Text('Aa',
                style: serifStyle(
                    size: 18, weight: FontWeight.w800, color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

/// Köşe yazarı kartı: baş harfli/fotoğraflı daire, yazar, gazete, başlık.
class ColumnistTile extends StatelessWidget {
  const ColumnistTile({super.key, required this.columnist, required this.onTap});

  final Columnist columnist;
  final VoidCallback onTap;

  static const List<Color> _palette = <Color>[
    Color(0xFF8E1B10),
    Color(0xFF0F3D6E),
    Color(0xFF0B6B3A),
    Color(0xFF5B3A8C),
    Color(0xFF8A5A00),
    Color(0xFF1F5F66),
  ];

  static String initialsOf(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Widget _avatar() {
    final color = _palette[columnist.paper.hashCode.abs() % _palette.length];
    final initials = Container(
      width: 52,
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(initialsOf(columnist.author),
          style: serifStyle(
              size: 18, weight: FontWeight.w800, color: Colors.white)),
    );
    if (!columnist.hasImage) return initials;
    return ClipOval(
      child: Image.network(
        columnist.imageUrl,
        width: 52,
        height: 52,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => initials,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.divider),
      ),
      child: InkWell(
        customBorder:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _avatar(),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            columnist.author,
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          columnist.paper,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                            letterSpacing: 0.9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      columnist.title,
                      style: serifStyle(
                          size: 18, weight: FontWeight.w600, height: 1.25),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}