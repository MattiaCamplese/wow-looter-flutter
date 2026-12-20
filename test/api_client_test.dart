import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:wow_looter/core/api_client.dart';

void main() {
  ApiClient clientWith(
    Future<http.Response> Function(http.Request) handler, {
    String? token,
    void Function()? onUnauthorized,
  }) {
    return ApiClient(
      httpClient: MockClient(handler),
      baseUrl: 'https://backend.test',
      tokenProvider: () => token,
      onUnauthorized: onUnauthorized,
    );
  }

  group('token', () {
    test('con un token lo manda come Bearer', () async {
      late http.Request richiesta;
      final client = clientWith((request) async {
        richiesta = request;
        return http.Response('{}', 200);
      }, token: 'abc');

      await client.getJson('/api/x');

      expect(richiesta.headers['Authorization'], 'Bearer abc');
    });

    test('senza token non manda l\'intestazione', () async {
      late http.Request richiesta;
      final client = clientWith((request) async {
        richiesta = request;
        return http.Response('{}', 200);
      });

      await client.getJson('/api/x');

      expect(richiesta.headers.containsKey('Authorization'), isFalse);
    });

    test('il token si rilegge a ogni richiesta', () async {
      String? token = 'primo';
      final visti = <String?>[];
      final client = ApiClient(
        httpClient: MockClient((request) async {
          visti.add(request.headers['Authorization']);
          return http.Response('{}', 200);
        }),
        baseUrl: 'https://backend.test',
        tokenProvider: () => token,
      );

      await client.getJson('/api/x');
      token = 'secondo';
      await client.getJson('/api/x');
      token = null;
      await client.getJson('/api/x');

      expect(visti, ['Bearer primo', 'Bearer secondo', null]);
    });
  });

  group('401', () {
    test('con il token: la sessione è scaduta, si avvisa', () async {
      var avvisi = 0;
      final client = clientWith(
        (_) async => http.Response('{"message":"Token non valido"}', 401),
        token: 'scaduto',
        onUnauthorized: () => avvisi++,
      );

      await expectLater(
        client.getJson('/api/x'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.message, 'message', 'Token non valido'),
        ),
      );
      expect(avvisi, 1);
    });

    test('senza token (es. ticket scaduto) la sessione non si tocca', () async {
      var avvisi = 0;
      final client = clientWith(
        (_) async => http.Response('{"message":"Ticket scaduto"}', 401),
        onUnauthorized: () => avvisi++,
      );

      await expectLater(client.getJson('/api/x'), throwsA(isA<ApiException>()));
      expect(avvisi, 0);
    });

    test('un altro errore (403, 500) non chiude la sessione', () async {
      var avvisi = 0;
      for (final status in [403, 404, 500]) {
        final client = clientWith(
          (_) async => http.Response('{}', status),
          token: 'valido',
          onUnauthorized: () => avvisi++,
        );
        await expectLater(
          client.getJson('/api/x'),
          throwsA(isA<ApiException>()),
        );
      }
      expect(avvisi, 0);
    });
  });

  group('getJsonList e query', () {
    test('legge un array e manda i parametri nell\'indirizzo', () async {
      late Uri chiamato;
      final client = clientWith((request) async {
        chiamato = request.url;
        return http.Response('[{"a":1},{"a":2}]', 200);
      });

      final lista = await client.getJsonList(
        '/api/events',
        query: {'from': '2026-12-20', 'to': '2027-03-20'},
      );

      expect(lista, hasLength(2));
      expect(chiamato.path, '/api/events');
      expect(chiamato.queryParameters, {
        'from': '2026-12-20',
        'to': '2027-03-20',
      });
    });

    test('un oggetto dove serviva un array è un errore', () async {
      final client = clientWith((_) async => http.Response('{"a":1}', 200));

      await expectLater(
        client.getJsonList('/api/x'),
        throwsA(isA<ApiException>()),
      );
    });

    test('un array dove serviva un oggetto è un errore', () async {
      final client = clientWith((_) async => http.Response('[1]', 200));

      await expectLater(client.getJson('/api/x'), throwsA(isA<ApiException>()));
    });
  });
}
