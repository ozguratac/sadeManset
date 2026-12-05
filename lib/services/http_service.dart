import 'dart:convert';
import 'dart:typed_data';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../config.dart';

/// Ağ isteği başarısız olduğunda fırlatılır.
class FetchException implements Exception {
  FetchException(this.message, {this.url, this.statusCode});

  final String message;
  final String? url;
  final int? statusCode;

  @override
  String toString() => 'FetchException: $message (${url ?? '-'})';
}

/// Tüm servislerin ortak HTTP katmanı.
///
/// * Zaman aşımı ve User-Agent yönetimi
/// * Türkçe karakter kodlaması (UTF-8 / ISO-8859-9 / windows-1254)
/// * HTML belge çözümleme
class HttpService {
  HttpService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  void close() => _client.close();

  Future<Uint8List> getBytes(
    String url, {
    String? userAgent,
    Map<String, String>? headers,
  }) async {
    final Uri uri;
    try {
      uri = Uri.parse(url.trim());
    } on FormatException {
      throw FetchException('Geçersiz adres', url: url);
    }
    if (!uri.hasScheme) {
      throw FetchException('Geçersiz adres', url: url);
    }
    final http.Response res;
    try {
      res = await _client
          .get(uri, headers: <String, String>{
            'User-Agent': userAgent ?? AppConfig.desktopUserAgent,
            'Accept-Language': 'tr-TR,tr;q=0.9,en;q=0.5',
            'Accept': '*/*',
            ...?headers,
          })
          .timeout(AppConfig.requestTimeout);
    } on FetchException {
      rethrow;
    } catch (e) {
      throw FetchException('İstek başarısız: $e', url: url);
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw FetchException('HTTP ${res.statusCode}',
          url: url, statusCode: res.statusCode);
    }
    return res.bodyBytes;
  }

  /// Metin olarak indirir. [charset] verilmezse UTF-8 denenir, olmazsa
  /// windows-1254'e düşülür.
  Future<String> getString(
    String url, {
    String? userAgent,
    String? charset,
    Map<String, String>? headers,
  }) async {
    final bytes =
        await getBytes(url, userAgent: userAgent, headers: headers);
    return decodeBytes(bytes, charset: charset);
  }

  Future<Document> getDocument(
    String url, {
    String? userAgent,
    String? charset,
  }) async {
    final body = await getString(url, userAgent: userAgent, charset: charset);
    return html_parser.parse(body);
  }

  /// Baytları metne çevirir (Türkçe karakter dostu).
  static String decodeBytes(List<int> bytes, {String? charset}) {
    final cs = (charset ?? '').toLowerCase();
    if (cs == 'windows-1254' ||
        cs == 'iso-8859-9' ||
        cs == 'cp1254' ||
        cs == 'latin5') {
      return decodeWindows1254(bytes);
    }
    if (cs == 'iso-8859-1' || cs == 'latin1') {
      return latin1.decode(bytes);
    }
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return decodeWindows1254(bytes);
    }
  }

  /// windows-1254 / ISO-8859-9 çözücü (Dart'ta yerleşik değildir).
  static String decodeWindows1254(List<int> bytes) {
    const Map<int, int> special = <int, int>{
      0xD0: 0x011E, // Ğ
      0xDD: 0x0130, // İ
      0xDE: 0x015E, // Ş
      0xF0: 0x011F, // ğ
      0xFD: 0x0131, // ı
      0xFE: 0x015F, // ş
    };
    final codes = List<int>.generate(bytes.length, (i) {
      final b = bytes[i];
      return special[b] ?? b;
    });
    return String.fromCharCodes(codes);
  }
}
