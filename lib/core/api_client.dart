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
/// che incapsula `fetch`, il token, il controllo dello status e `res.json()`
/// (o un'istanza axios con un interceptor).
class ApiClient {
  // `required this._baseUrl`: parametro con nome pubblico (`baseUrl:`) che
  // inizializza il campo privato. Novità di Dart 3.12.
  ApiClient({
    required http.Client httpClient,
    required this._baseUrl,
    this._tokenProvider,
    this._onUnauthorized,
  }) : _client = httpClient;

  final http.Client _client;
  final String _baseUrl;

  /// Restituisce il token da mandare, o `null` se non si è loggati.
  final String? Function()? _tokenProvider;

  /// Chiamata quando il backend rifiuta (401) una richiesta che aveva il token.
  final void Function()? _onUnauthorized;

  /// Indirizzo completo di [path] sul backend, con eventuali parametri.
  /// Serve anche a chi deve aprire un URL nel browser invece di chiamarlo.
  Uri uri(String path, [Map<String, String>? queryParameters]) {
    return Uri.parse('$_baseUrl$path')
        .replace(queryParameters: queryParameters);
  }

  /// GET su [path] (es. `/api/health`); restituisce un oggetto JSON.
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
  }) async => _asMap(await _send(path, query: query));

  /// GET su [path] che risponde con un *array* JSON (es. l'elenco dei raid).
  Future<List<dynamic>> getJsonList(
    String path, {
    Map<String, String>? query,
  }) async {
    final Object? decoded = await _send(path, query: query);
    if (decoded is! List<dynamic>) {
      throw const ApiException('Risposta del server non valida');
    }
    return decoded;
  }

  /// POST su [path] con [body] codificato in JSON; restituisce un oggetto JSON.
  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, Object?> body,
  ) async => _asMap(await _send(path, body: body));

  Map<String, dynamic> _asMap(Object? decoded) {
    // Il pattern `is!` restringe il tipo, come un type guard di TypeScript.
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Risposta del server non valida');
    }
    return decoded;
  }

  /// Invia la richiesta (GET se manca [body], POST altrimenti), aggiunge il
  /// token se c'è, e traduce ogni problema in un `ApiException`.
  /// Restituisce il JSON decodificato (`dynamic`: oggetto o array).
  Future<Object?> _send(
    String path, {
    Map<String, Object?>? body,
    Map<String, String>? query,
  }) async {
    if (_baseUrl.isEmpty) {
      throw const ApiException(
        'URL del backend non configurato: avvia con --dart-define=API_URL=...',
      );
    }

    final String? token = _tokenProvider?.call();
    final headers = <String, String>{
      if (token != null) 'Authorization': 'Bearer $token',
      if (body != null) 'Content-Type': 'application/json',
    };

    final http.Response response;
    try {
      response = body == null
          ? await _client.get(uri(path, query), headers: headers)
          : await _client.post(
              uri(path, query),
              headers: headers,
              body: jsonEncode(body),
            );
    } on http.ClientException catch (error) {
      throw ApiException('Backend non raggiungibile: ${error.message}');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      // 401 con il token: è scaduto o non vale più. Senza token (es. un
      // ticket Battle.net scaduto) la sessione non c'entra: non si tocca.
      if (response.statusCode == 401 && token != null) {
        _onUnauthorized?.call();
      }
      throw ApiException(
        _errorMessage(response),
        statusCode: response.statusCode,
      );
    }

    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw const ApiException('Risposta del server non valida');
    }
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
