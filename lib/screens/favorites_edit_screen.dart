import 'package:flutter/material.dart';

import '../data/newspapers.dart';
import '../services/app_services.dart';

/// Favori gazeteleri seçme ekranı ("Kapat" = vazgeç, "Kaydet" = uygula).
class FavoritesEditScreen extends StatefulWidget {
  const FavoritesEditScreen({super.key});

  @override
  State<FavoritesEditScreen> createState() => _FavoritesEditScreenState();
}

class _FavoritesEditScreenState extends State<FavoritesEditScreen> {
  late Set<String> _selected;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _selected = AppScope.of(context).prefs.favoriteIds.toSet();
    }
  }

  Future<void> _save() async {
    await AppScope.of(context).prefs.setFavorites(_selected);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final allSelected = _selected.length == kNewspapers.length;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kapat',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('BÜTÜN GAZETELER'),
        actions: <Widget>[
          TextButton(
            onPressed: () => setState(() {
              if (allSelected) {
                _selected.clear();
              } else {
                _selected = kNewspapers.map((n) => n.id).toSet();
              }
            }),
            child: Text(
              allSelected ? 'Temizle' : 'Tümü',
              style: const TextStyle(color: Colors.white),
            ),
          ),
          TextButton(
            onPressed: _save,
            child: const Text('Kaydet', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: ListView.separated(
        itemCount: kNewspapers.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final n = kNewspapers[i];
          return SwitchListTile(
            secondary: SizedBox(
              width: 38,
              height: 50,
              child: Image.asset(n.thumbAsset, fit: BoxFit.cover),
            ),
            title: Text(n.name),
            value: _selected.contains(n.id),
            onChanged: (v) => setState(() {
              if (v) {
                _selected.add(n.id);
              } else {
                _selected.remove(n.id);
              }
            }),
          );
        },
      ),
    );
  }
}
