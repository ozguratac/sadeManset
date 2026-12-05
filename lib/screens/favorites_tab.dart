import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../services/app_services.dart';
import '../theme.dart';
import '../widgets/page_header.dart';
import '../widgets/paper_card.dart';
import 'favorites_edit_screen.dart';
import 'image_pager_screen.dart';

/// Favoriler sekmesi: Kioskum'daki gazeteler.
class FavoritesTab extends StatelessWidget {
  const FavoritesTab({super.key});

  Future<void> _edit(BuildContext context) {
    return Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const FavoritesEditScreen(),
      fullscreenDialog: true,
    ));
  }

  static Future<void> openStore() async {
    final market = Uri.parse('market://details?id=${AppConfig.playPackage}');
    final web = Uri.parse(
        'https://play.google.com/store/apps/details?id=${AppConfig.playPackage}');
    try {
      if (await launchUrl(market, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // web adresine düş
    }
    try {
      await launchUrl(web, mode: LaunchMode.externalApplication);
    } catch (_) {
      // sessizce geç
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = AppScope.of(context).prefs;
    return ListenableBuilder(
      listenable: prefs,
      builder: (context, _) {
        final favs = prefs.favorites;
        final width = MediaQuery.sizeOf(context).width;
        final columns = (width / 170).floor().clamp(2, 6);
        return CustomScrollView(
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: PageHeader(
                kicker: 'Kioskum',
                title: 'Favorilerim',
                trailing: TextButton(
                  onPressed: () => _edit(context),
                  child: const Text('Düzenle',
                      style: TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ),
            if (favs.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: <Widget>[
                      Image.asset('assets/images/favorigazetelerim.jpg',
                          height: 140),
                      const SizedBox(height: 16),
                      const Text('Henüz favori gazete eklemediniz.',
                          style: TextStyle(fontSize: 16)),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => _edit(context),
                        child: const Text('Favorileri Düzenle'),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    childAspectRatio: 0.62,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 12,
                  ),
                  itemCount: favs.length,
                  itemBuilder: (context, i) => PaperCard(
                    image: Image.asset(favs[i].thumbAsset, fit: BoxFit.contain),
                    label: favs[i].name,
                    isFavorite: true,
                    onToggleFavorite: () => prefs.setFavorite(favs[i].id, false),
                    onTap: () => openPaperPager(context, favs, i),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Center(
                child: TextButton(
                  onPressed: openStore,
                  child: const Text('Uygulamayı değerlendir',
                      style: TextStyle(color: AppColors.muted)),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
          ],
        );
      },
    );
  }
}