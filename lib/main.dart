import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'services/ad_service.dart';
import 'services/app_services.dart';
import 'services/prefs_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  final prefs = await PrefsService.load();
  final services = AppServices(prefs: prefs);
  // Reklam başlatma uygulamayı bekletmez; hata olursa sessizce geçilir.
  unawaited(AdService.instance.init());
  runApp(SadeMansetApp(services: services));
}
