import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sade_manset/services/app_services.dart';
import 'package:sade_manset/services/http_service.dart';
import 'package:sade_manset/services/prefs_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Adres → gövde eşlemesi ile sahte HTTP istemcisi.
///
/// [routes] anahtarları, istek adresinde "içerir" mantığıyla aranır
/// (ilk eşleşen kazanır). Eşleşme yoksa 404 döner.
MockClient mockClient(
  Map<String, String> routes, {
  void Function(Uri uri)? onRequest,
}) {
  return MockClient((request) async {
    onRequest?.call(request.url);
    final url = request.url.toString();
    for (final entry in routes.entries) {
      if (url.contains(entry.key)) {
        return http.Response(
          entry.value,
          200,
          headers: <String, String>{'content-type': 'text/html; charset=utf-8'},
        );
      }
    }
    return http.Response('not found', 404);
  });
}

HttpService httpWith(Map<String, String> routes,
    {void Function(Uri uri)? onRequest}) {
  return HttpService(client: mockClient(routes, onRequest: onRequest));
}

Future<AppServices> servicesWith(
  Map<String, String> routes, {
  Map<String, Object> prefsValues = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await PrefsService.load();
  return AppServices(prefs: prefs, client: mockClient(routes));
}
