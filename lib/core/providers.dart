import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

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
