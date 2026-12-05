import 'package:flutter/material.dart';

import '../config.dart';
import '../data/newspapers.dart';
import '../models/newspaper.dart';
import '../services/app_services.dart';
import '../theme.dart';
import '../widgets/chip_row.dart';
import '../widgets/page_header.dart';
import '../widgets/paper_card.dart';
import 'favorites_edit_screen.dart';
import 'image_pager_screen.dart';

const List<String> _monthNames = <String>[
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos',
  'Eylül', 'Ekim', 'Kasım', 'Aralık',
];
const List<String> _dayNames = <String>[
  'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar',
];

/// "CUMARTESİ · 5 ARALIK 2026" biçiminde başlık üst yazısı.
String formatToday(DateTime now) =>
    '${_dayNames[now.weekday - 1]} · ${now.day} ${_monthNames[now.month - 1]} ${now.year}';

/// Manşetler sekmesi: Kioskum rafı + bütün gazeteler ızgarası.
class MansetTab extends StatefulWidget {
  const MansetTab({super.key});

  @override
  State<MansetTab> createState() => _MansetTabState();
}

class _MansetTabState extends State<MansetTab> {
  bool _searching = false;
  String _query = '';
  int _category = 0;

  /// Türkçe harf farklarını yok sayan basit normalleştirme.
  static String normalize(String s) {
    const map = <String, String>{
      'İ': 'i', 'I': 'i', 'ı': 'i', 'Ş': 's', 'ş': 's', 'Ğ': 'g', 'ğ': 'g',
      'Ü': 'u', 'ü': 'u', 'Ö': 'o', 'ö': 'o', 'Ç': 'c', 'ç': 'c',
    };
    final sb = StringBuffer();
    for (final ch in s.split('')) {
      sb.write(map[ch] ?? ch.toLowerCase());
    }
    return sb.toString();
  }

  List<String> get _categories => <String>[
    'Tümü',
    ...{
      for (final n in kNewspapers)
        if (n.category.isNotEmpty) n.category
    },
  ];

  List<Newspaper> _visible() {
    final q = normalize(_query.trim());
    final cats = _categories;
    final cat = _category < cats.length && _category > 0 ? cats[_category] : '';
    return kNewspapers
        .where((n) => cat.isEmpty || n.category == cat)
        .where((n) => q.isEmpty || normalize(n.name).contains(q))
        .toList();
  }

  Widget _cover(Newspaper n) => Image.asset(n.thumbAsset, fit: BoxFit.contain);

  Future<void> _editFavorites() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const FavoritesEditScreen(),
      fullscreenDialog: true,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final prefs = AppScope.of(context).prefs;
    return ListenableBuilder(
      listenable: prefs,
      builder: (context, _) {
        final favs = prefs.favorites;
        final papers = _visible();
        final width = MediaQuery.sizeOf(context).width;
        final columns = (width / 170).floor().clamp(2, 6);
        return CustomScrollView(
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: _searching
                  ? Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        autofocus: true,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText: 'Gazete ara',
                          border: OutlineInputBorder(),
                          isDense: true,
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Aramayı kapat',
                      onPressed: () => setState(() {
                        _searching = false;
                        _query = '';
                      }),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              )
                  : PageHeader(
                kicker: formatToday(DateTime.now()),
                title: 'Sade Manşet',
                trailing: _RoundButton(
                  tooltip: 'Ara',
                  icon: Icons.search,
                  onTap: () => setState(() => _searching = true),
                ),
              ),
            ),
            if (AppConfig.showCategoryChips)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: ChipRow(
                    labels: _categories,
                    selected: _category,
                    onSelected: (i) => setState(() => _category = i),
                  ),
                ),
              ),
            if (!_searching) ...<Widget>[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                sliver: SliverToBoxAdapter(
                  child: SectionTitle(
                    title: 'Kioskum',
                    trailing: TextButton(
                      onPressed: _editFavorites,
                      child: const Text('Düzenle',
                          style: TextStyle(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 112,
                  child: favs.isEmpty
                      ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Bir gazetenin yıldızına dokunarak\nburaya ekleyebilirsiniz.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                  )
                      : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: favs.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, i) => Align(
                      alignment: Alignment.topCenter,
                      child: ShelfCover(
                        image: _cover(favs[i]),
                        label: favs[i].name,
                        onTap: () => openPaperPager(context, favs, i),
                      ),
                    ),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 14)),
            ],
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              sliver: SliverToBoxAdapter(
                child: SectionTitle(
                  title: 'Bütün gazeteler',
                  trailing: Text('${papers.length} gazete',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.muted)),
                ),
              ),
            ),
            if (papers.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('Gazete bulunamadı.')),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    childAspectRatio: 0.62,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 12,
                  ),
                  itemCount: papers.length,
                  itemBuilder: (context, i) {
                    final n = papers[i];
                    return PaperCard(
                      image: _cover(n),
                      label: n.name,
                      isFavorite: prefs.isFavorite(n.id),
                      onToggleFavorite: () =>
                          prefs.setFavorite(n.id, !prefs.isFavorite(n.id)),
                      onTap: () => openPaperPager(context, papers, i),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton(
      {required this.tooltip, required this.icon, required this.onTap});

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 22, color: AppColors.ink),
          ),
        ),
      ),
    );
  }
}
