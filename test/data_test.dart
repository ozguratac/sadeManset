import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:sade_manset/data/cities.dart';
import 'package:sade_manset/data/columnist_sources.dart';
import 'package:sade_manset/data/newspapers.dart';
import 'package:sade_manset/models/columnist_source.dart';

void main() {
  group('Gazete listesi', () {
    test('38 gazete, benzersiz kimlik ve sıralı indeks', () {
      expect(kNewspapers.length, 38);
      expect(kNewspapers.map((n) => n.id).toSet().length, kNewspapers.length);
      for (var i = 0; i < kNewspapers.length; i++) {
        expect(kNewspapers[i].index, i);
        expect(kNewspapers[i].name, isNotEmpty);
        expect(kNewspapers[i].fallbackSource, startsWith('http'));
      }
    });

    test('tüm küçük resim dosyaları mevcut', () {
      for (final n in kNewspapers) {
        expect(File(n.thumbAsset).existsSync(), isTrue, reason: n.thumbAsset);
      }
    });
  });

  group('Köşe yazısı kaynakları', () {
    test('21 kaynak, benzersiz kimlik, resimler mevcut', () {
      expect(kColumnistSources.length, 21);
      expect(kColumnistSources.map((s) => s.id).toSet().length, 21);
      for (final s in kColumnistSources) {
        expect(File(s.thumbAsset).existsSync(), isTrue, reason: s.thumbAsset);
        expect(s.listUrl, startsWith('http'));
      }
    });

    test('tüm CSS seçicileri geçerli (boş belgede hata vermez)', () {
      final doc = html_parser.parse('<html><body></body></html>');
      for (final s in kColumnistSources) {
        for (final sel in <String>[
          s.itemSel,
          s.imgSel,
          s.authorSel,
          s.titleSel,
          s.linkSel,
          s.bodySel,
        ]) {
          if (sel.isEmpty) continue;
          expect(() => doc.querySelectorAll(sel), returnsNormally,
              reason: '${s.id}: $sel');
        }
      }
    });

    test('HTML türü kaynaklarda temel seçiciler tanımlı', () {
      for (final s in kColumnistSources.where((s) => s.kind == SourceKind.html)) {
        expect(s.itemSel, isNotEmpty, reason: s.id);
        expect(s.authorSel, isNotEmpty, reason: s.id);
        expect(s.linkSel, isNotEmpty, reason: s.id);
      }
    });
  });

  group('Yerel listesi', () {
    test('81 il, benzersiz BİK kodu', () {
      expect(kCities.length, 81);
      expect(kCities.map((c) => c.code).toSet().length, 81);
      expect(kCities.map((c) => c.name).toSet().length, 81);
    });
  });

  group('Ortak varlıklar', () {
    test('arayüzde kullanılan görseller mevcut', () {
      const assets = <String>[
        'baslik.jpg', 'kose_t.jpg', 'spor_t.jpg', 'favorigazetelerim.jpg',
        'yerel_t.jpg', 'yazarsec.png', 'resimyok.png', 'kapat.png',
        'ileri.png', 'geri.png', 'save.jpg', 'okuu.png', 'okuukirmizi.png',
        'book.png', 'noimage.png', 'spor.png',
      ];
      for (final a in assets) {
        expect(File('assets/images/$a').existsSync(), isTrue, reason: a);
      }
      expect(File('assets/icon/ic_launcher.png').existsSync(), isTrue);
    });
  });
}
