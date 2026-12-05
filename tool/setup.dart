// Sade Manşet - tek seferlik kurulum betiği.
//
// Kullanım (proje klasöründe):   dart tool/setup.dart
//
// Yaptıkları:
//   1. `flutter create` ile android/ ve ios/ klasörlerini üretir (yoksa).
//   2. Android: INTERNET izni, http (cleartext) desteği, AdMob uygulama kimliği,
//      uygulama adı, applicationId (com.mozosoft.zgr.gaste) ve başlatıcı ikonlarını ayarlar.
//   3. iOS: AdMob kimliği, galeri izni metni ve http desteğini ekler.
//   4. `flutter pub get` çalıştırır.
//
// Betik tekrar çalıştırılabilir (aynı ayarı iki kez eklemez).
import 'dart:io';

const String kOrg = 'com.mozosoft.zgr';
const String kApplicationId = 'com.mozosoft.zgr.gaste';
const String kAppLabel = 'Sade Manşet';
const String kAdMobAndroidAppId = 'ca-app-pub-4061139306454785~9198576755';

/// iOS için AdMob'da ayrı bir uygulama kimliği oluşturup buraya yazın.
/// Şimdilik Google'ın test kimliği kullanılır (uygulama çökmez, test reklamı gösterir).
const String kAdMobIosAppId = 'ca-app-pub-3940256099942544~1458002511';

Future<int> run(List<String> cmd) async {
  stdout.writeln('\$ ${cmd.join(' ')}');
  final p = await Process.start(
    cmd.first,
    cmd.sublist(1),
    runInShell: true,
    mode: ProcessStartMode.inheritStdio,
  );
  return p.exitCode;
}

Never fail(String message) {
  stderr.writeln('HATA: $message');
  exit(1);
}

Future<void> main() async {
  if (!File('pubspec.yaml').existsSync()) {
    fail('Bu betiği proje klasöründe (pubspec.yaml olan yerde) çalıştırın.');
  }
  if (await run(<String>['flutter', '--version']) != 0) {
    fail('Flutter bulunamadı. https://docs.flutter.dev/get-started/install');
  }

  if (!Directory('android').existsSync() || !Directory('ios').existsSync()) {
    // `flutter create` şablon dosyalarını yazabilir; bizim dosyalarımızı koru.
    final keep = <String, String>{
      for (final path in const <String>[
        'lib/main.dart',
        'test/widget_test.dart',
        'pubspec.yaml',
        'analysis_options.yaml',
      ])
        if (File(path).existsSync()) path: File(path).readAsStringSync(),
    };
    final code = await run(<String>[
      'flutter',
      'create',
      '--org',
      kOrg,
      '--project-name',
      'sade_manset',
      '--platforms',
      'android,ios',
      '.',
    ]);
    keep.forEach((path, content) => File(path).writeAsStringSync(content));
    if (code != 0) fail('flutter create başarısız oldu.');
  }

  patchAndroid();
  patchIos();

  if (await run(<String>['flutter', 'pub', 'get']) != 0) {
    fail('flutter pub get başarısız oldu.');
  }

  stdout.writeln('\nKurulum tamam. Çalıştırmak için:  flutter run');
  stdout.writeln('Test için:                          flutter test');
  stdout.writeln('Release APK için:                   flutter build apk --release');
}

void patchAndroid() {
  final manifestFile = File('android/app/src/main/AndroidManifest.xml');
  if (!manifestFile.existsSync()) {
    fail('android/app/src/main/AndroidManifest.xml bulunamadı.');
  }
  var xml = manifestFile.readAsStringSync();

  const permissions = <String, String>{
    'android.permission.INTERNET': '',
    'android.permission.ACCESS_NETWORK_STATE': '',
    'com.google.android.gms.permission.AD_ID': '',
    'android.permission.WRITE_EXTERNAL_STORAGE': ' android:maxSdkVersion="28"',
  };
  final buffer = StringBuffer();
  permissions.forEach((name, extra) {
    if (!xml.contains('android:name="$name"')) {
      buffer.writeln('    <uses-permission android:name="$name"$extra/>');
    }
  });
  if (buffer.isNotEmpty) {
    xml = xml.replaceFirst('<application', '$buffer    <application');
  }

  if (!xml.contains('usesCleartextTraffic')) {
    xml = xml.replaceFirst('<application',
        '<application\n        android:usesCleartextTraffic="true"');
  }
  xml = xml.replaceAll(
      RegExp(r'android:label="[^"]*"'), 'android:label="$kAppLabel"');

  if (!xml.contains('com.google.android.gms.ads.APPLICATION_ID')) {
    xml = xml.replaceFirst(
      '</application>',
      '    <meta-data\n'
          '            android:name="com.google.android.gms.ads.APPLICATION_ID"\n'
          '            android:value="$kAdMobAndroidAppId"/>\n'
          '    </application>',
    );
  }
  manifestFile.writeAsStringSync(xml);

  // applicationId (Play Store'daki mevcut uygulamayla aynı kalsın).
  final kts = File('android/app/build.gradle.kts');
  final groovy = File('android/app/build.gradle');
  final gradle = kts.existsSync() ? kts : groovy;
  if (gradle.existsSync()) {
    var g = gradle.readAsStringSync();
    g = g.replaceAllMapped(RegExp(r'applicationId\s*=?\s*"[^"]*"'),
        (m) => 'applicationId = "$kApplicationId"');
    gradle.writeAsStringSync(g);
  } else {
    stderr.writeln('UYARI: android/app/build.gradle(.kts) bulunamadı; '
        'applicationId elle ayarlanmalı.');
  }

  // Başlatıcı ikonları.
  final src = Directory('platform/android/res');
  if (src.existsSync()) {
    for (final dir in src.listSync().whereType<Directory>()) {
      final name = dir.uri.pathSegments.where((s) => s.isNotEmpty).last;
      final from = File('${dir.path}/ic_launcher.png');
      if (!from.existsSync()) continue;
      final targetDir = Directory('android/app/src/main/res/$name');
      targetDir.createSync(recursive: true);
      from.copySync('${targetDir.path}/ic_launcher.png');
    }
  }
  stdout.writeln('Android ayarları uygulandı.');
}

void patchIos() {
  final plistFile = File('ios/Runner/Info.plist');
  if (!plistFile.existsSync()) {
    stderr.writeln('UYARI: ios/Runner/Info.plist bulunamadı; iOS atlandı.');
    return;
  }
  var plist = plistFile.readAsStringSync();

  void addKey(String key, String valueXml) {
    if (plist.contains('<key>$key</key>')) return;
    final i = plist.lastIndexOf('</dict>');
    if (i < 0) return;
    plist = '${plist.substring(0, i)}\t<key>$key</key>\n\t$valueXml\n'
        '${plist.substring(i)}';
  }

  addKey('GADApplicationIdentifier', '<string>$kAdMobIosAppId</string>');
  addKey('NSPhotoLibraryAddUsageDescription',
      '<string>Manşetleri galerinize kaydetmek için gereklidir.</string>');
  addKey('NSPhotoLibraryUsageDescription',
      '<string>Manşetleri galerinize kaydetmek için gereklidir.</string>');
  addKey(
    'NSAppTransportSecurity',
    '<dict>\n\t\t<key>NSAllowsArbitraryLoads</key>\n\t\t<true/>\n\t</dict>',
  );
  plist = plist.replaceAllMapped(
    RegExp(r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)'),
    (m) => '${m[1]}$kAppLabel${m[2]}',
  );
  plistFile.writeAsStringSync(plist);
  stdout.writeln('iOS ayarları uygulandı.');
}
