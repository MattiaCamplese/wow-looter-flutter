import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api_client.dart';
import 'config.dart';

/// Il client `http` di basso livello. Si chiude da solo quando il provider
/// viene smaltito. I test lo sostituiscono con un finto (`MockClient`).
final Provider<http.Client> httpClientProvider = Provider<http.Client>((
  Ref ref,
) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// Il client del nostro backend, già configurato con l'URL.
final Provider<ApiClient> apiClientProvider = Provider<ApiClient>(
  (Ref ref) =>
      ApiClient(httpClient: ref.watch(httpClientProvider), baseUrl: apiUrl),
);

/// Archivio chiave/valore del browser (≈ `localStorage`).
///
/// Aprirlo è asincrono, ma i provider qui sono sincroni: lo apre `main()`
/// prima di avviare l'app e lo inserisce con un `override`. Così il resto
/// del codice lo legge senza `await`. Nei test si inserisce una versione
/// finta, in memoria.
final Provider<SharedPreferences> sharedPreferencesProvider =
    Provider<SharedPreferences>((Ref ref) {
      throw UnimplementedError('Va sostituito con un override in main()');
    });

/// Apre un indirizzo nel browser, nella stessa scheda (`_self`).
/// È un provider così i test possono registrare l'indirizzo senza aprirlo.
final Provider<Future<void> Function(Uri)> urlOpenerProvider =
    Provider<Future<void> Function(Uri)>(
      (Ref ref) =>
          (Uri uri) => launchUrl(uri, webOnlyWindowName: '_self'),
    );
