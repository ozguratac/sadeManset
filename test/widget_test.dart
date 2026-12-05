import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sade_manset/app.dart';
import 'package:sade_manset/data/newspapers.dart';
import 'package:sade_manset/screens/image_pager_screen.dart';
import 'package:sade_manset/services/app_services.dart';
import 'package:sade_manset/widgets/chip_row.dart';
import 'package:sade_manset/widgets/paper_card.dart';

import 'test_helpers.dart';

Finder card(String label) => find.byWidgetPredicate(
      (w) => w is PaperCard && w.label == label,
  description: 'PaperCard($label)',
);

Finder shelf(String label) => find.byWidgetPredicate(
      (w) => w is ShelfCover && w.label == label,
  description: 'ShelfCover($label)',
);

/// Uzun listeleri sorunsuz oluşturmak için büyük bir sanal ekran.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<AppServices> pumpApp(
    WidgetTester tester, {
      Map<String, String> routes = const <String, String>{},
      Map<String, Object> prefs = const <String, Object>{'launch_count': 5},
    }) async {
  useTallScreen(tester);
  final services = await servicesWith(routes, prefsValues: prefs);
  await tester.pumpWidget(SadeMansetApp(services: services));
  await tester.pumpAndSettle();
  return services;
}

Future<void> goTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  group('Ana ekran (Manşetler)', () {
    testWidgets('başlık, Kioskum, tüm gazeteler ve alt gezinme', (tester) async {
      await pumpApp(tester);

      expect(find.text('Sade Manşet'), findsOneWidget);
      expect(find.textContaining('${DateTime.now().year}'), findsWidgets);
      expect(find.text('Kioskum'), findsOneWidget);
      expect(find.text('Bütün gazeteler'), findsOneWidget);
      expect(find.text('${kNewspapers.length} gazete'), findsOneWidget);
      expect(card('AKŞAM'), findsOneWidget);
      for (final label in <String>[
        'Manşetler',
        'Köşeler',
        'Spor',
        'Yerel',
        'Favoriler',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
    });

    testWidgets('kategori çipleri şimdilik gizli', (tester) async {
      await pumpApp(tester);
      expect(find.byType(ChipRow), findsNothing);
      expect(find.text('Ulusal'), findsNothing);
    });

    testWidgets('açılış sayacı artar; 2. açılışta değerlendirme penceresi çıkar',
            (tester) async {
          final services = await pumpApp(
              tester, prefs: const <String, Object>{'launch_count': 1});
          expect(services.prefs.launchCount, 2);
          expect(find.text('Puanlamaya Katılın'), findsOneWidget);

          await tester.tap(find.text('Şimdi Değil'));
          await tester.pumpAndSettle();
          expect(find.text('Puanlamaya Katılın'), findsNothing);
        });

    testWidgets('yıldız favoriye ekler ve Kioskum rafında görünür', (tester) async {
      final services = await pumpApp(tester);
      expect(shelf('AKŞAM'), findsNothing);

      await tester.tap(find.descendant(
        of: card('AKŞAM'),
        matching: find.byIcon(Icons.star_outline_rounded),
      ));
      await tester.pumpAndSettle();

      expect(services.prefs.favoriteIds, <String>['aksam']);
      expect(shelf('AKŞAM'), findsOneWidget);

      await tester.tap(find.descendant(
        of: card('AKŞAM'),
        matching: find.byIcon(Icons.star_rounded),
      ));
      await tester.pumpAndSettle();
      expect(services.prefs.favoriteIds, isEmpty);
      expect(shelf('AKŞAM'), findsNothing);
    });

    testWidgets('arama Türkçe harfleri yok sayar', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byTooltip('Ara'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'cumhuriyet');
      await tester.pumpAndSettle();
      expect(card('CUMHURİYET'), findsOneWidget);
      expect(card('AKŞAM'), findsNothing);

      await tester.enterText(find.byType(TextField), 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('Gazete bulunamadı.'), findsOneWidget);

      await tester.tap(find.byTooltip('Aramayı kapat'));
      await tester.pumpAndSettle();
      expect(card('AKŞAM'), findsOneWidget);
    });

    testWidgets('gazeteye dokununca görüntüleyici açılır', (tester) async {
      await pumpApp(tester);
      await tester.tap(card('AKŞAM'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(ImagePagerScreen), findsOneWidget);
      expect(find.text('AKŞAM  1 / ${kNewspapers.length}'), findsOneWidget);
    });
  });

  group('Favoriler sekmesi', () {
    testWidgets('boşken boş durum ekranı gösterilir', (tester) async {
      await pumpApp(tester);
      await goTab(tester, 'Favoriler');

      expect(find.text('Favorilerim'), findsOneWidget);
      expect(find.text('Henüz favori gazete eklemediniz.'), findsOneWidget);
    });

    testWidgets('kayıtlı favoriler gösterilir', (tester) async {
      await pumpApp(tester, prefs: const <String, Object>{
        'launch_count': 5,
        'favorite_ids': <String>['aksam'],
      });
      await goTab(tester, 'Favoriler');

      expect(card('AKŞAM'), findsOneWidget);
      expect(find.text('Henüz favori gazete eklemediniz.'), findsNothing);
    });

    testWidgets('düzenle: seç, kaydet, listede görün', (tester) async {
      final services = await pumpApp(tester);
      await goTab(tester, 'Favoriler');
      await tester.tap(find.text('Favorileri Düzenle'));
      await tester.pumpAndSettle();

      expect(find.text('BÜTÜN GAZETELER'), findsOneWidget);
      await tester.tap(find.text('AKŞAM'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();

      expect(services.prefs.favoriteIds, <String>['aksam']);
      expect(card('AKŞAM'), findsOneWidget);
    });

    testWidgets('düzenle: Tümü / Temizle', (tester) async {
      final services = await pumpApp(tester);
      await goTab(tester, 'Favoriler');
      await tester.tap(find.text('Favorileri Düzenle'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tümü'));
      await tester.pumpAndSettle();
      expect(find.text('Temizle'), findsOneWidget);
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(services.prefs.favoriteIds.length, kNewspapers.length);
    });
  });

  group('Yerel sekmesi', () {
    testWidgets('şehir araması Türkçe harfleri yok sayar', (tester) async {
      await pumpApp(tester);
      await goTab(tester, 'Yerel');

      expect(find.text('Yerel Gazeteler'), findsOneWidget);
      expect(find.text('Adana'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'izm');
      await tester.pumpAndSettle();
      expect(find.text('İzmir'), findsOneWidget);
      expect(find.text('Adana'), findsNothing);

      await tester.enterText(find.byType(TextField), 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('Şehir bulunamadı.'), findsOneWidget);
    });

    testWidgets('şehir seçilince sayfa alınamazsa hata ve yeniden dene',
            (tester) async {
          await pumpApp(tester); // sahte sunucu hiçbir şey döndürmez → 404
          await goTab(tester, 'Yerel');
          await tester.tap(find.text('Adana'));
          await tester.pumpAndSettle();

          expect(find.byIcon(Icons.wifi_off), findsOneWidget);
          expect(find.text('Yeniden Dene'), findsOneWidget);
        });
  });

  group('Spor sekmesi', () {
    testWidgets('sayfa bulunamazsa hata ve yeniden dene', (tester) async {
      await pumpApp(tester);
      await goTab(tester, 'Spor');
      expect(find.text('Spor Manşetleri'), findsOneWidget);
      expect(find.text('Yeniden Dene'), findsOneWidget);
    });
  });

  group('Köşeler sekmesi', () {
    const birgun = '<div class="col-6 col-lg-3 mb-4 p-box"><img src="">'
        '<div class="prsn">Ali Veli</div>'
        '<h5><a href="/yazi/1">Örnek Başlık</a></h5></div>';

    testWidgets('Tümü: çalışan kaynaklar listelenir, bozuklar atlanır',
            (tester) async {
          await pumpApp(tester, routes: <String, String>{'birgun.net/yazarlar': birgun});
          await goTab(tester, 'Köşeler');

          expect(find.text('Köşe Yazıları'), findsOneWidget);
          expect(find.text('Ali Veli'), findsOneWidget);
          expect(find.text('Örnek Başlık'), findsOneWidget);
          expect(find.text('AV'), findsOneWidget); // fotoğraf yok → baş harfler
          expect(find.text('BİRGÜN'), findsWidgets);
        });

    testWidgets('gazete seç penceresi: seçilen gazete listelenir ve hatırlanır',
            (tester) async {
          final services = await pumpApp(
              tester, routes: <String, String>{'birgun.net/yazarlar': birgun});
          await goTab(tester, 'Köşeler');
          expect(find.text('Gazete: Tümü'), findsOneWidget);

          await tester.tap(find.text('Gazete: Tümü'));
          await tester.pumpAndSettle();
          expect(find.text('Gazete seç'), findsOneWidget);

          await tester.tap(find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('BİRGÜN'),
          ));
          await tester.pumpAndSettle();

          expect(find.text('Gazete seç'), findsNothing);
          expect(find.text('Gazete: BİRGÜN'), findsOneWidget);
          expect(find.text('Ali Veli'), findsOneWidget);
          expect(services.prefs.lastColumnistId, 'birgun');
        });

    testWidgets('son seçilen gazete açılışta hatırlanır', (tester) async {
      await pumpApp(
        tester,
        routes: <String, String>{'birgun.net/yazarlar': birgun},
        prefs: const <String, Object>{
          'launch_count': 5,
          'last_columnist_source': 'birgun',
        },
      );
      await goTab(tester, 'Köşeler');
      expect(find.text('Gazete: BİRGÜN'), findsOneWidget);
      expect(find.text('Ali Veli'), findsOneWidget);
    });

    testWidgets('hiçbir kaynak yanıt vermezse hata ve yeniden dene', (tester) async {
      await pumpApp(tester);
      await goTab(tester, 'Köşeler');
      expect(find.text('Bir Sorun Oluştu. Lütfen Tekrar Deneyiniz.'),
          findsOneWidget);
      expect(find.text('Yeniden Dene'), findsOneWidget);
    });
  });

  group('ImagePagerScreen', () {
    Future<AppServices> pumpPager(
        WidgetTester tester, {
          required int count,
          required Future<String> Function(int) urlFor,
          int initialIndex = 0,
          Widget Function(BuildContext, int)? thumbFor,
          String? Function(int)? favoriteIdFor,
        }) async {
      useTallScreen(tester);
      final services = await servicesWith(<String, String>{});
      await tester.pumpWidget(AppScope(
        services: services,
        child: MaterialApp(
          home: ImagePagerScreen(
            count: count,
            initialIndex: initialIndex,
            urlFor: urlFor,
            labelFor: (i) => 'GAZETE$i',
            thumbFor: thumbFor,
            favoriteIdFor: favoriteIdFor,
          ),
        ),
      ));
      return services;
    }

    testWidgets('yüklenirken bekleme, rozet ve eylem düğmeleri', (tester) async {
      final completer = Completer<String>();
      await pumpPager(tester, count: 3, urlFor: (_) => completer.future);
      await tester.pump();

      expect(find.text('GAZETE0  1 / 3'), findsOneWidget);
      expect(find.text('Gazete Yükleniyor...'), findsOneWidget);
      expect(find.byTooltip('Kapat'), findsOneWidget);
      expect(find.byTooltip('Kaydet'), findsOneWidget);
      expect(find.byTooltip('Favori'), findsNothing); // favoriteIdFor verilmedi
    });

    testWidgets('küçük kapak şeridine dokunmak o sayfaya götürür',
            (tester) async {
          await pumpPager(
            tester,
            count: 3,
            urlFor: (_) => Completer<String>().future,
            thumbFor: (context, i) => Text('T$i'),
          );
          await tester.pump();

          // Bekleme göstergesi sürekli animasyon yaptığı için pumpAndSettle yerine
          // sabit süre ilerletilir (ilk pump animasyonu başlatır).
          await tester.tap(find.text('T2'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
          expect(find.text('GAZETE2  3 / 3'), findsOneWidget);
        });

    testWidgets('hata durumunda "Yeniden Dene" adresi tekrar ister',
            (tester) async {
          var calls = 0;
          await pumpPager(tester, count: 1, urlFor: (_) {
            calls++;
            return Future<String>.error(StateError('yok'));
          });
          await tester.pumpAndSettle();

          expect(find.textContaining('Gazete Bulunamadı'), findsOneWidget);
          expect(calls, 1);
          await tester.tap(find.text('Yeniden Dene'));
          await tester.pumpAndSettle();
          expect(calls, 2);
        });

    testWidgets('tek sayfada küçük kapak şeridi yok', (tester) async {
      await pumpPager(
        tester,
        count: 1,
        urlFor: (_) => Completer<String>().future,
        thumbFor: (context, i) => Text('T$i'),
      );
      await tester.pump();
      expect(find.text('T0'), findsNothing);
    });

    testWidgets('yüklenmemiş sayfada Kaydet bilgi mesajı gösterir', (tester) async {
      await pumpPager(tester,
          count: 1, urlFor: (_) => Completer<String>().future);
      await tester.pump();
      await tester.tap(find.byTooltip('Kaydet'));
      await tester.pump();
      expect(find.text('Gazete henüz yüklenmedi.'), findsOneWidget);
    });

    testWidgets('favori düğmesi gazeteyi Kioskum\'a ekler / çıkarır',
            (tester) async {
          final services = await pumpPager(
            tester,
            count: 1,
            urlFor: (_) => Completer<String>().future,
            favoriteIdFor: (i) => 'aksam',
          );
          await tester.pump();
          expect(find.text('Kioskuma ekle'), findsOneWidget);

          await tester.tap(find.byTooltip('Favori'));
          await tester.pump();
          expect(services.prefs.isFavorite('aksam'), isTrue);
          expect(find.text('Kioskumda'), findsOneWidget);

          await tester.tap(find.byTooltip('Favori'));
          await tester.pump();
          expect(services.prefs.isFavorite('aksam'), isFalse);
        });
  });
}