import 'package:flutter/material.dart';

import '../services/app_services.dart';
import '../theme.dart';
import '../widgets/page_header.dart';
import '../widgets/paper_card.dart';
import 'image_pager_screen.dart';

/// Spor sekmesi: günün spor gazetesi sayfaları.
class SporTab extends StatefulWidget {
  const SporTab({super.key});

  @override
  State<SporTab> createState() => _SporTabState();
}

class _SporTabState extends State<SporTab> {
  Future<List<String>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= AppScope.of(context).spor.fetchPages();
  }

  Future<void> _reload() async {
    final f = AppScope.of(context).spor.fetchPages();
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {
      // hata FutureBuilder'da gösterilir
    }
  }

  void _open(List<String> pages, int index) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ImagePagerScreen(
        count: pages.length,
        initialIndex: index,
        urlFor: (i) => Future<String>.value(pages[i]),
        labelFor: (i) => 'SPOR',
        thumbFor: (context, i) => _NetImage(pages[i]),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = (width / 170).floor().clamp(2, 6);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const PageHeader(kicker: 'Günün sayfaları', title: 'Spor Manşetleri'),
        Expanded(
          child: FutureBuilder<List<String>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Spor Manşetleri Yükleniyor...'),
                    ],
                  ),
                );
              }
              final pages = snapshot.data;
              if (snapshot.hasError || pages == null || pages.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(Icons.wifi_off, size: 48),
                        const SizedBox(height: 12),
                        const Text(
                          'Bulunduğunuz tarihe ait gazete sayfaları bulunamadı '
                              'veya internet bağlantısında sorun var.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                            onPressed: _reload,
                            child: const Text('Yeniden Dene')),
                      ],
                    ),
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: _reload,
                child: GridView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    childAspectRatio: 0.62,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 12,
                  ),
                  itemCount: pages.length,
                  itemBuilder: (context, i) => PaperCard(
                    image: _NetImage(pages[i]),
                    label: 'Sayfa ${i + 1}',
                    onTap: () => _open(pages, i),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _NetImage extends StatelessWidget {
  const _NetImage(this.url);

  final String url;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const ColoredBox(
        color: AppColors.line,
        child: Center(child: Icon(Icons.image_not_supported_outlined)),
      ),
    );
  }
}