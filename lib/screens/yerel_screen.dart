import 'package:flutter/material.dart';

import '../data/cities.dart';
import '../services/app_services.dart';
import '../widgets/loading_gate.dart';
import '../widgets/page_header.dart';
import '../theme.dart';
import 'image_pager_screen.dart';

/// Yerel gazeteler sekmesi: il listesi (arama kutulu) → seçilen ilin birinci sayfaları.
class YerelScreen extends StatefulWidget {
  const YerelScreen({super.key});

  @override
  State<YerelScreen> createState() => _YerelScreenState();
}

class _YerelScreenState extends State<YerelScreen> {
  String _query = '';

  /// Türkçe büyük/küçük harf farklarını yok sayan basit normalleştirme.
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

  void _open(City city) {
    final yerel = AppScope.of(context).yerel;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => LoadingGate<List<String>>(
        loader: () => yerel.fetchPages(city),
        message: '${city.name} gazeteleri yükleniyor...',
        errorMessage: 'Gazete Bulunamadı veya İnternet Bağlantısında Sorun Var.',
        builder: (context, pages) => ImagePagerScreen(
          count: pages.length,
          urlFor: (i) => Future<String>.value(pages[i]),
          labelFor: (i) => city.name,
          thumbFor: (context, i) => Image.network(pages[i], fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const ColoredBox(color: AppColors.line)),
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final q = normalize(_query.trim());
    final cities = kCities
        .where((c) => q.isEmpty || normalize(c.name).contains(q))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const PageHeader(kicker: 'Basın İlan Kurumu', title: 'Yerel Gazeteler'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Şehir ara',
              border: OutlineInputBorder(),
              isDense: true,
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: cities.isEmpty
              ? const Center(child: Text('Şehir bulunamadı.'))
              : ListView.separated(
                  itemCount: cities.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: AppColors.divider),
                  itemBuilder: (context, i) => ListTile(
                    title: Text(cities[i].name),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _open(cities[i]),
                  ),
                ),
        ),
      ],
    );
  }
}
