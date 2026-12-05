import 'package:gal/gal.dart';

import 'http_service.dart';

enum SaveResult { saved, permissionDenied, failed }

/// Resmi indirip galeriye kaydeder (Android: Pictures/SADEMANSET).
class ImageSaver {
  ImageSaver(this._http);

  final HttpService _http;

  Future<SaveResult> saveFromUrl(String url) async {
    try {
      if (!await Gal.hasAccess()) {
        final granted = await Gal.requestAccess();
        if (!granted) return SaveResult.permissionDenied;
      }
      final bytes = await _http.getBytes(url);
      await Gal.putImageBytes(bytes, album: 'SADEMANSET');
      return SaveResult.saved;
    } catch (_) {
      return SaveResult.failed;
    }
  }
}
