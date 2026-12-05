import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import 'columnist_service.dart';
import 'http_service.dart';
import 'image_saver.dart';
import 'manset_service.dart';
import 'prefs_service.dart';
import 'spor_service.dart';
import 'yerel_service.dart';

/// Uygulama genelindeki servislerin tek noktası.
class AppServices {
  AppServices({required this.prefs, http.Client? client})
      : net = HttpService(client: client) {
    manset = MansetService(net);
    spor = SporService(net);
    yerel = YerelService(net);
    columnists = ColumnistService(net);
    saver = ImageSaver(net);
  }

  final HttpService net;
  final PrefsService prefs;
  late final MansetService manset;
  late final SporService spor;
  late final YerelService yerel;
  late final ColumnistService columnists;
  late final ImageSaver saver;
}

/// Alt ağaçtaki ekranlara servisleri ulaştırır.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope bulunamadı');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => services != oldWidget.services;
}
