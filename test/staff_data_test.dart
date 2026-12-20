import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:wow_looter/core/api_client.dart';
import 'package:wow_looter/features/auth/data/auth_repository.dart';
import 'package:wow_looter/features/auth/domain/current_user.dart';
import 'package:wow_looter/features/raids/data/raids_repository.dart';
import 'package:wow_looter/features/raids/domain/new_raid.dart';
import 'package:wow_looter/features/raids/domain/permissions.dart';
import 'package:wow_looter/features/raids/domain/raid.dart';

import 'support/raid_fixtures.dart';

ApiClient clientWith(Future<http.Response> Function(http.Request) handler) =>
    ApiClient(httpClient: MockClient(handler), baseUrl: 'https://backend.test');

NewRaid raidDiProva({
  int tank = 2,
  int healer = 7,
  int dps = 31,
  int max = 2,
  String? title,
  String? notes,
}) => NewRaid(
  raidId: 'mc',
  date: DateTime(2026, 12, 26),
  startTime: '21:00',
  tankSlots: tank,
  healerSlots: healer,
  dpsSlots: dps,
  maxReservations: max,
  title: title,
  notes: notes,
);

void main() {
  test('patchJson invia il corpo con il metodo PATCH', () async {
    late http.Request richiesta;
    final client = clientWith((request) async {
      richiesta = request;
      return http.Response('{"ok":true}', 200);
    });

    final risposta = await client.patchJson('/api/x', {'status': 'accepted'});

    expect(risposta, {'ok': true});
    expect(richiesta.method, 'PATCH');
    expect(richiesta.body, '{"status":"accepted"}');
  });

  group('CurrentUser', () {
    test('un giocatore non ha ruolo staff', () {
      final user = CurrentUser.fromJson(
        jsonDecode(playerMeJson) as Map<String, dynamic>,
      );

      expect(user.isPlayer, isTrue);
      expect(user.isStaff, isFalse);
      expect(user.staffRole, isNull);
      expect(user.name, 'Mattia');
    });

    test('lo staff porta nome utente e ruolo', () {
      final superadmin = CurrentUser.fromJson(
        jsonDecode(staffMeJson) as Map<String, dynamic>,
      );
      final admin = CurrentUser.fromJson(
        jsonDecode(adminMeJson) as Map<String, dynamic>,
      );

      expect(superadmin.isStaff, isTrue);
      expect(superadmin.name, 'admin');
      expect(superadmin.isSuperadmin, isTrue);
      expect(admin.staffRole, 'admin');
      expect(admin.isSuperadmin, isFalse);
    });
  });

  group('canManageRaid', () {
    final community = Raid.fromJson(
      jsonDecode(raidDetailJson) as Map<String, dynamic>,
    );
    final gilda = Raid.fromJson({
      ...(jsonDecode(raidDetailJson) as Map<String, dynamic>),
      'guildName': 'Unchained',
    });
    final giocatore = CurrentUser.fromJson(
      jsonDecode(playerMeJson) as Map<String, dynamic>,
    );
    final admin = CurrentUser.fromJson(
      jsonDecode(adminMeJson) as Map<String, dynamic>,
    );
    final superadmin = CurrentUser.fromJson(
      jsonDecode(staffMeJson) as Map<String, dynamic>,
    );

    test('un giocatore non gestisce nulla', () {
      expect(canManageRaid(giocatore, community), isFalse);
      expect(canManageRaid(giocatore, gilda), isFalse);
    });

    test('un admin gestisce solo i raid community', () {
      expect(canManageRaid(admin, community), isTrue);
      expect(canManageRaid(admin, gilda), isFalse);
    });

    test('un superadmin gestisce tutto', () {
      expect(canManageRaid(superadmin, community), isTrue);
      expect(canManageRaid(superadmin, gilda), isTrue);
    });
  });

  group('NewRaid', () {
    test('valori di partenza validi', () {
      expect(raidDiProva().isValid, isTrue);
    });

    test('posti da 0 a 40, prenotazioni da 1 a 10', () {
      expect(raidDiProva(dps: 40).isValid, isTrue);
      expect(raidDiProva(dps: 41).isValid, isFalse);
      expect(raidDiProva(tank: -1).isValid, isFalse);
      expect(raidDiProva(healer: 0).isValid, isTrue);
      expect(raidDiProva(max: 0).isValid, isFalse);
      expect(raidDiProva(max: 10).isValid, isTrue);
      expect(raidDiProva(max: 11).isValid, isFalse);
    });

    test('titolo e note hanno un limite di lunghezza', () {
      expect(raidDiProva(title: 'a' * 80).isValid, isTrue);
      expect(raidDiProva(title: 'a' * 81).isValid, isFalse);
      expect(raidDiProva(notes: 'a' * 2000).isValid, isTrue);
      expect(raidDiProva(notes: 'a' * 2001).isValid, isFalse);
    });

    test('toJson omette titolo e note vuoti e formatta la data', () {
      expect(raidDiProva(title: '', notes: '').toJson(), {
        'raidId': 'mc',
        'date': '2026-12-26',
        'startTime': '21:00',
        'maxReservations': 2,
        'tankSlots': 2,
        'healerSlots': 7,
        'dpsSlots': 31,
      });
      expect(
        raidDiProva(title: 'X', notes: 'Y').toJson(),
        containsPair('title', 'X'),
      );
      expect(
        raidDiProva(title: 'X', notes: 'Y').toJson(),
        containsPair('notes', 'Y'),
      );
    });
  });

  group('chiamate dello staff', () {
    test(
      'loginStaff manda nome utente e password e restituisce il token',
      () async {
        late http.Request richiesta;
        final repository = AuthRepository(
          clientWith((request) async {
            richiesta = request;
            return http.Response('{"accessToken":"jwt-staff","user":{}}', 200);
          }),
        );

        final token = await repository.loginStaff(
          username: 'admin',
          password: 'password-di-prova',
        );

        expect(token, 'jwt-staff');
        expect(richiesta.method, 'POST');
        expect(richiesta.url.path, '/api/auth/staff/login');
        expect(jsonDecode(richiesta.body), {
          'username': 'admin',
          'password': 'password-di-prova',
        });
      },
    );

    test(
      'loginStaff: credenziali sbagliate danno il messaggio del backend',
      () async {
        final repository = AuthRepository(
          clientWith(
            (_) async => http.Response(
              '{"message":"Username o password non validi"}',
              401,
            ),
          ),
        );

        await expectLater(
          repository.loginStaff(username: 'admin', password: 'x'),
          throwsA(
            isA<ApiException>().having(
              (e) => e.message,
              'message',
              'Username o password non validi',
            ),
          ),
        );
      },
    );

    test('loginStaff: una risposta senza token è un errore', () async {
      final repository = AuthRepository(
        clientWith((_) async => http.Response('{"user":{}}', 200)),
      );

      await expectLater(
        repository.loginStaff(username: 'admin', password: 'x'),
        throwsA(isA<ApiException>()),
      );
    });

    test(
      'createRaid manda il corpo e restituisce il raid con il suo id',
      () async {
        late http.Request richiesta;
        final repository = RaidsRepository(
          clientWith((request) async {
            richiesta = request;
            return http.Response(
              jsonEncode({
                ...raidDiProva(title: 'PROVA APP').toJson(),
                'id': raidMcId,
                'closed': false,
              }),
              201,
            );
          }),
        );

        final raid = await repository.createRaid(
          raidDiProva(title: 'PROVA APP'),
        );

        expect(richiesta.method, 'POST');
        expect(richiesta.url.path, '/api/events');
        expect((jsonDecode(richiesta.body) as Map)['title'], 'PROVA APP');
        expect(raid.id, raidMcId);
        expect(raid.title, 'PROVA APP');
      },
    );

    test('updateSignup manda lo stato in PATCH', () async {
      late http.Request richiesta;
      final repository = RaidsRepository(
        clientWith((request) async {
          richiesta = request;
          return http.Response('{}', 200);
        }),
      );

      await repository.updateSignup(raidMcId, 'c4', SignupStatus.accepted);

      expect(richiesta.method, 'PATCH');
      expect(richiesta.url.path, '/api/events/$raidMcId/signups/c4');
      expect(jsonDecode(richiesta.body), {'status': 'accepted'});
    });

    test('updateSignup: posti esauriti (409) arriva come messaggio', () async {
      final repository = RaidsRepository(
        clientWith(
          (_) async =>
              http.Response('{"message":"Posti TANK esauriti (2)"}', 409),
        ),
      );

      await expectLater(
        repository.updateSignup(raidMcId, 'c4', SignupStatus.accepted),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having((e) => e.message, 'message', contains('esauriti')),
        ),
      );
    });

    test('deleteRaid chiama DELETE e accetta 204', () async {
      late http.Request richiesta;
      final repository = RaidsRepository(
        clientWith((request) async {
          richiesta = request;
          return http.Response('', 204);
        }),
      );

      await repository.deleteRaid(raidMcId);

      expect(richiesta.method, 'DELETE');
      expect(richiesta.url.path, '/api/events/$raidMcId');
    });
  });
}
