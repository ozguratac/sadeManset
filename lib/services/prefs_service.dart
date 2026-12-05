import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/newspapers.dart';
import '../models/newspaper.dart';

/// Kalıcı kullanıcı verileri: favori gazeteler ve açılış sayacı.
class PrefsService extends ChangeNotifier {
  PrefsService(this._prefs);

  final SharedPreferences _prefs;

  static const String _favKey = 'favorite_ids';
  static const String _launchKey = 'launch_count';
  static const String _ratedKey = 'rated_prompt_done';

  static Future<PrefsService> load() async =>
      PrefsService(await SharedPreferences.getInstance());

  // ---- Favoriler ------------------------------------------------------
  List<String> get favoriteIds => List<String>.unmodifiable(
      _prefs.getStringList(_favKey) ?? const <String>[]);

  bool isFavorite(String id) => favoriteIds.contains(id);

  /// Favori gazeteler (tüm gazeteler listesindeki sıraya göre).
  List<Newspaper> get favorites {
    final ids = favoriteIds.toSet();
    return kNewspapers.where((n) => ids.contains(n.id)).toList();
  }

  Future<void> setFavorite(String id, bool value) async {
    final set = favoriteIds.toSet();
    final changed = value ? set.add(id) : set.remove(id);
    if (!changed) return;
    await _prefs.setStringList(_favKey, set.toList());
    notifyListeners();
  }

  Future<void> setFavorites(Iterable<String> ids) async {
    await _prefs.setStringList(_favKey, ids.toSet().toList());
    notifyListeners();
  }

  // ---- Köşe yazıları: son seçilen gazete ------------------------------
  static const String _koseKey = 'last_columnist_source';

  /// Köşeler sekmesinde en son seçilen gazetenin kimliği ('' = Tümü).
  String get lastColumnistId => _prefs.getString(_koseKey) ?? '';

  Future<void> setLastColumnistId(String id) => _prefs.setString(_koseKey, id);

  // ---- Açılış sayacı / değerlendirme ----------------------------------
  int get launchCount => _prefs.getInt(_launchKey) ?? 0;

  /// Yeni değeri döndürür.
  Future<int> incrementLaunch() async {
    final next = launchCount + 1;
    await _prefs.setInt(_launchKey, next);
    return next;
  }

  /// Orijinal uygulamadaki eşikler.
  static bool shouldAskForRating(int launchCount) =>
      const <int>{2, 15, 30, 50, 100, 150, 250}.contains(launchCount);

  bool get ratingDone => _prefs.getBool(_ratedKey) ?? false;

  Future<void> markRatingDone() => _prefs.setBool(_ratedKey, true);
}