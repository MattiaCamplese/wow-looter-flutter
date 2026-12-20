import 'dart:convert';

import 'package:http/http.dart' as http;

/// Errore unico per tutto ciò che può andare storto in una chiamata:
/// rete assente, risposta non 2xx, JSON non valido.
/// Le schermate mostrano `message`, senza conoscere i dettagli di `http`.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'ApiException: $message';
}

/// Client HTTP minimo verso il backend. ≈ una piccola funzione `fetchJson`
/// che incapsula `fetch`, il controllo dello status e `res.json()`.
class ApiClient {
  // `required this._baseUrl`: parametro con nome pubblico (`baseUrl:`) che
  // inizializza il campo privato. Novità di Dart 3.12: prima serviva
  // `String baseUrl` + `: _baseUrl = baseUrl`.
  ApiClient({required http.Client httpClient, required this._baseUrl})
    : _client = httpClient;

  final http.Client _client;
  final String _baseUrl;

  /// Indirizzo completo di [path] sul backend, con eventuali parametri.
  /// Serve anche a chi deve aprire un URL nel browser invece di chiamarlo.
  Uri uri(String path, [Map<String, String>? queryParameters]) {
    return Uri.parse('$_baseUrl$path')
        .replace(queryParameters: queryParameters);
  }

  /// GET su [path] (es. `/api/health`); restituisce il JSON come mappa.
  Future<Map<String, dynamic>> getJson(String path) => _send(path);

  /// POST su [path] con [body] codificato in JSON; restituisce il JSON.
  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, Object?> body,
  ) => _send(path, body: body);

  /// Invia la richiesta (GET se manca [body], POST altrimenti) e traduce
  /// ogni problema in un `ApiException`.
  Future<Map<String, dynamic>> _send(
    String path, {
    Map<String, Object?>? body,
  }) async {
    if (_baseUrl.isEmpty) {
      throw const ApiException(
        'URL del backend non configurato: avvia con --dart-define=API_URL=...',
      );
    }

    final http.Response response;
    try {
      response = body == null
          ? await _client.get(uri(path))
          : await _client.post(
              uri(path),
              headers: <String, String>{'Content-Type': 'application/json'},
              body: jsonEncode(body),
            );
    } on http.ClientException catch (error) {
      throw ApiException('Backend non raggiungibile: ${error.message}');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        _errorMessage(response),
        statusCode: response.statusCode,
      );
    }

    // `jsonDecode` restituisce `dynamic`: lo controllo prima di fidarmi.
    // Il pattern `is!` restringe il tipo, come un type guard di TypeScript.
    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const ApiException('Risposta del server non valida');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Risposta del server non valida');
    }
    return decoded;
  }

  /// Il backend risponde agli errori con `{ "message": "..." }` (es. "Il nome
  /// è già in uso"): se c'è lo mostro, altrimenti un messaggio generico.
  String _errorMessage(http.Response response) {
    try {
      final Object? decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['message'] is String) {
        return decoded['message'] as String;
      }
    } on FormatException {
      // Corpo non JSON: si usa il messaggio generico qui sotto.
    }
    return 'Errore del server (${response.statusCode})';
  }
}
