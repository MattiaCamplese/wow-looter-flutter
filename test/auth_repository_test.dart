import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:wow_looter/core/api_client.dart';
import 'package:wow_looter/features/auth/data/auth_repository.dart';

/// Crea un repository che parla con un server finto: [handler] decide la
/// risposta. `MockClient` ≈ intercettare `fetch` con MSW o jest.fn().
AuthRepository repositoryWith(
  Future<http.Response> Function(http.Request) handler,
) {
  final api = ApiClient(
    httpClient: MockClient(handler),
    baseUrl: 'https://backend.test',
  );
  return AuthRepository(api);
}

void main() {
  test('isBattleNetEnabled legge "enabled" e chiama l\'URL giusto', () async {
    late Uri chiamato;
    final repository = repositoryWith((http.Request request) async {
      chiamato = request.url;
      return http.Response('{"enabled": true}', 200);
    });

    expect(await repository.isBattleNetEnabled(), isTrue);
    expect(chiamato.toString(), 'https://backend.test/api/auth/bnet/status');
  });

  test(
    'bnetLoginUri punta al login del backend e porta l\'origine di ritorno',
    () {
      final repository = repositoryWith((_) async => http.Response('{}', 200));

      final Uri uri = repository.bnetLoginUri(
        returnTo: 'http://localhost:5000',
      );

      expect(uri.origin, 'https://backend.test');
      expect(uri.path, '/api/auth/bnet/login');
      expect(uri.queryParameters, {'return': 'http://localhost:5000'});
    },
  );

  test('enabled=false oppure assente vale false', () async {
    final spento = repositoryWith(
      (_) async => http.Response('{"enabled": false}', 200),
    );
    final vuoto = repositoryWith((_) async => http.Response('{}', 200));

    expect(await spento.isBattleNetEnabled(), isFalse);
    expect(await vuoto.isBattleNetEnabled(), isFalse);
  });

  test('uno status 500 diventa ApiException con il codice', () async {
    final repository = repositoryWith((_) async => http.Response('boom', 500));

    await expectLater(
      repository.isBattleNetEnabled(),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500),
      ),
    );
  });

  test('un JSON non valido diventa ApiException', () async {
    final repository = repositoryWith(
      (_) async => http.Response('<html>non json</html>', 200),
    );

    await expectLater(
      repository.isBattleNetEnabled(),
      throwsA(isA<ApiException>()),
    );
  });

  test('la rete assente diventa ApiException', () async {
    final repository = repositoryWith(
      (_) async => throw http.ClientException('offline'),
    );

    await expectLater(
      repository.isBattleNetEnabled(),
      throwsA(isA<ApiException>()),
    );
  });

  test('senza URL configurato l\'errore dice cosa fare', () async {
    final api = ApiClient(
      httpClient: MockClient((_) async => http.Response('{}', 200)),
      baseUrl: '',
    );

    await expectLater(
      AuthRepository(api).isBattleNetEnabled(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          contains('API_URL'),
        ),
      ),
    );
  });
}
