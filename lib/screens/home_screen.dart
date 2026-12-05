import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/app_services.dart';
import '../services/prefs_service.dart';
import '../widgets/app_nav.dart';
import '../widgets/banner_ad_widget.dart';
import 'favorites_tab.dart';
import 'kose_tab.dart';
import 'manset_tab.dart';
import 'spor_tab.dart';
import 'yerel_screen.dart';

/// Ana kabuk: 5 sekmeli alt gezinme (Manşetler, Köşeler, Spor, Yerel, Favoriler).
///
/// Sekmeler ilk açıldıklarında oluşturulur (gereksiz ağ isteği yapılmaz) ve
/// sonra durumlarını korur.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const List<NavItem> _items = <NavItem>[
    NavItem('Manşetler', Icons.newspaper),
    NavItem('Köşeler', Icons.edit_note),
    NavItem('Spor', Icons.sports_soccer),
    NavItem('Yerel', Icons.location_on_outlined),
    NavItem('Favoriler', Icons.star_outline_rounded),
  ];

  int _tab = 0;
  final Set<int> _visited = <int>{0};
  bool _startupDone = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_startupDone) {
      _startupDone = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _onStartup());
    }
  }

  Future<void> _onStartup() async {
    if (!mounted) return;
    final prefs = AppScope.of(context).prefs;
    final count = await prefs.incrementLaunch();
    if (!mounted) return;
    if (PrefsService.shouldAskForRating(count)) {
      await _askForRating();
    }
  }

  Future<void> _askForRating() async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Puanlamaya Katılın'),
        icon: Image.asset('assets/images/book.png', width: 32, height: 32),
        content: const Text(
          "Uygulamamızı kullandığınız için teşekkürler. Eğer SADE MANŞET'i "
          'beğendiyseniz lütfen puanlamaya katılın. Düşünceleriniz bizim için '
          'çok değerli.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Şimdi Değil'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Puan Ver'),
          ),
        ],
      ),
    );
    if (accepted == true) await FavoritesTab.openStore();
  }

  Future<bool> _confirmExit() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Uyarı'),
        content: const Text("SADE MANŞET'i kapatmak istediğinizden emin misiniz?"),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hayır'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Evet'),
          ),
        ],
      ),
    );
    return result == true;
  }

  Widget _tabBody(int i) {
    if (!_visited.contains(i)) return const SizedBox.shrink();
    return switch (i) {
      0 => const MansetTab(),
      1 => const KoseTab(),
      2 => const SporTab(),
      3 => const YerelScreen(),
      _ => const FavoritesTab(),
    };
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (_tab != 0) {
          setState(() => _tab = 0);
          return;
        }
        final exit = await _confirmExit();
        if (exit) await SystemNavigator.pop();
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: <Widget>[
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: <Widget>[
                    for (var i = 0; i < _items.length; i++) _tabBody(i),
                  ],
                ),
              ),
              const BannerAdWidget(),
            ],
          ),
        ),
        bottomNavigationBar: AppNav(
          items: _items,
          selected: _tab,
          onSelected: (i) => setState(() {
            _tab = i;
            _visited.add(i);
          }),
        ),
      ),
    );
  }
}
