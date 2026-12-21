import 'dart:convert';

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

  test(
    'fetchBnetCharacters invia il ticket in POST e legge i personaggi',
    () async {
      late http.Request richiesta;
      final repository = repositoryWith((http.Request request) async {
        richiesta = request;
        return http.Response(
          '{"battletag":"Mattia#1234","available":true,"characters":['
          '{"name":"Thrall","realm":"Pyrewood","classId":"shaman",'
          '"specId":null,"level":60}]}',
          200,
        );
      });

      final risultato = await repository.fetchBnetCharacters('t1');

      expect(richiesta.method, 'POST');
      expect(richiesta.url.path, '/api/auth/bnet/characters');
      expect(jsonDecode(richiesta.body), {'ticket': 't1'});
      expect(risultato.battletag, 'Mattia#1234');
      expect(risultato.available, isTrue);
      expect(risultato.characters.single.name, 'Thrall');
      expect(risultato.characters.single.classId, 'shaman');
      expect(risultato.characters.single.level, 60);
    },
  );

  test('fetchBnetCharacters: lista vuota e available=false', () async {
    final repository = repositoryWith(
      (_) async => http.Response(
        '{"battletag":"A#1","available":false,"characters":[]}',
        200,
      ),
    );

    final risultato = await repository.fetchBnetCharacters('t1');

    expect(risultato.available, isFalse);
    expect(risultato.characters, isEmpty);
  });

  test(
    'completeBnetLogin invia i dati scelti e restituisce il token',
    () async {
      late http.Request richiesta;
      final repository = repositoryWith((http.Request request) async {
        richiesta = request;
        return http.Response('{"accessToken":"jwt-nuovo","user":{}}', 201);
      });

      final token = await repository.completeBnetLogin(
        ticket: 't1',
        name: 'Jaina',
        classId: 'mage',
        specId: 'arcane',
      );

      expect(token, 'jwt-nuovo');
      expect(richiesta.method, 'POST');
      expect(richiesta.url.path, '/api/auth/bnet/complete');
      expect(richiesta.headers['Content-Type'], contains('application/json'));
      expect(jsonDecode(richiesta.body), {
        'ticket': 't1',
        'name': 'Jaina',
        'classId': 'mage',
        'specId': 'arcane',
      });
    },
  );

  test(
    'completeBnetLogin: il messaggio del backend arriva all\'utente',
    () async {
      final repository = repositoryWith(
        (_) async => http.Response(
          '{"message":"Il nome Jaina è già in uso da un altro personaggio"}',
          409,
        ),
      );

      await expectLater(
        repository.completeBnetLogin(
          ticket: 't1',
          name: 'Jaina',
          classId: 'mage',
          specId: 'arcane',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having((e) => e.message, 'message', contains('già in uso')),
        ),
      );
    },
  );

  test('completeBnetLogin: una risposta senza token è un errore', () async {
    final repository = repositoryWith(
      (_) async => http.Response('{"user":{}}', 201),
    );

    await expectLater(
      repository.completeBnetLogin(
        ticket: 't1',
        name: 'Jaina',
        classId: 'mage',
        specId: 'arcane',
      ),
      throwsA(isA<ApiException>()),
    );
  });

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

  test('loginDemo: POST a /api/auth/demo, restituisce il token', () async {
    late http.Request richiesta;
    final repository = repositoryWith((http.Request request) async {
      richiesta = request;
      return http.Response('{"accessToken":"jwt-demo","user":{}}', 200);
    });

    expect(await repository.loginDemo(), 'jwt-demo');
    expect(richiesta.method, 'POST');
    expect(richiesta.url.path, '/api/auth/demo');
  });

  test('loginDemo con la demo spenta: errore con messaggio e 404', () async {
    const String spenta = '{"message":"Accesso demo non disponibile"}';
    final repository = repositoryWith((_) async => http.Response(spenta, 404));

    try {
      await repository.loginDemo();
      fail('loginDemo doveva lanciare ApiException');
    } on ApiException catch (error) {
      expect(error.message, 'Accesso demo non disponibile');
      expect(error.statusCode, 404);
    }
  });
}
