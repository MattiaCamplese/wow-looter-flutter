import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../features/auth/application/session_controller.dart';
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

/// L'URL del backend. Un provider (e non la costante direttamente) così i
/// test possono indicarne uno finto: `apiUrl` è risolto a compile-time e nei
/// test è vuoto.
final Provider<String> apiBaseUrlProvider = Provider<String>(
  (Ref ref) => apiUrl,
);

/// Il client del nostro backend: URL configurato e token della sessione.
///
/// Il token si legge *a ogni richiesta* (con `ref.read` dentro la funzione),
/// non una volta sola: così il client resta lo stesso quando si entra o si
/// esce. Se il backend risponde 401 a una richiesta con token, la sessione è
/// scaduta: la chiudiamo e il router riporta al login.
/// È l'unico punto di `core/` che conosce la sessione.
final Provider<ApiClient> apiClientProvider = Provider<ApiClient>(
  (Ref ref) => ApiClient(
    httpClient: ref.watch(httpClientProvider),
    baseUrl: ref.watch(apiBaseUrlProvider),
    tokenProvider: () => ref.read(sessionProvider)?.accessToken,
    onUnauthorized: () => ref.read(sessionProvider.notifier).signOut(),
  ),
);

/// Apre un indirizzo nel browser, nella stessa scheda (`_self`).
/// È un provider così i test possono registrare l'indirizzo senza aprirlo.
final Provider<Future<void> Function(Uri)> urlOpenerProvider =
    Provider<Future<void> Function(Uri)>(
      (Ref ref) =>
          (Uri uri) => launchUrl(uri, webOnlyWindowName: '_self'),
    );
