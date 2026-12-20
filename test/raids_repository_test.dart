import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:wow_looter/core/api_client.dart';
import 'package:wow_looter/core/wow_classes.dart';
import 'package:wow_looter/features/raids/data/raids_repository.dart';
import 'package:wow_looter/features/raids/domain/raid.dart';

import 'support/raid_fixtures.dart';

RaidsRepository repositoryWith(
  Future<http.Response> Function(http.Request) handler,
) {
  return RaidsRepository(
    ApiClient(httpClient: MockClient(handler), baseUrl: 'https://backend.test'),
  );
}

void main() {
  group('fetchUpcoming', () {
    test(
      'chiede da oggi a 90 giorni dopo, con le date in formato ISO',
      () async {
        late Uri chiamato;
        final repository = repositoryWith((request) async {
          chiamato = request.url;
          return http.Response(raidListJson, 200);
        });

        await repository.fetchUpcoming(today: DateTime(2026, 12, 20));

        expect(chiamato.path, '/api/events');
        // 20 dicembre + 90 giorni = 20 marzo dell'anno dopo.
        expect(chiamato.queryParameters, {
          'from': '2026-12-20',
          'to': '2027-03-20',
        });
      },
    );

    test('legge i campi del raid', () async {
      final repository = repositoryWith(
        (_) async => http.Response(raidListJson, 200),
      );

      final raids = await repository.fetchUpcoming(
        today: DateTime(2026, 12, 20),
      );

      expect(raids, hasLength(2));
      final mc = raids.first;
      expect(mc.id, raidMcId);
      expect(mc.name, 'Molten Core');
      expect(mc.date, DateTime(2026, 12, 26));
      expect(mc.startTime, '21:00');
      expect(mc.title, 'MC clear');
      expect(mc.notes, isNull, reason: 'il testo vuoto vale come assente');
      expect(mc.guildName, isNull);
      expect(mc.createdByName, 'admin');
      expect(mc.closed, isFalse);
      expect(mc.accepted.tank, 1);
      expect(mc.accepted.of(Role.healer), 3);
      expect(mc.slotsFor(Role.dps), 31);
      expect(mc.pendingCount, 2);
      expect(mc.mySignupStatus, SignupStatus.accepted);

      final ony = raids.last;
      expect(ony.name, "Onyxia's Lair");
      expect(ony.guildName, 'Unchained');
      expect(ony.closed, isTrue);
      expect(ony.mySignupStatus, isNull);
    });

    test('una lista vuota è valida', () async {
      final repository = repositoryWith((_) async => http.Response('[]', 200));

      expect(
        await repository.fetchUpcoming(today: DateTime(2026, 12, 20)),
        isEmpty,
      );
    });

    test('un raid senza "id" è un errore leggibile, non un crash', () async {
      final repository = repositoryWith(
        (_) async =>
            http.Response('[{"raidId":"mc","date":"2026-12-26"}]', 200),
      );

      await expectLater(
        repository.fetchUpcoming(today: DateTime(2026, 12, 20)),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Risposta del server non valida',
          ),
        ),
      );
    });

    test('un id di raid sconosciuto si mostra in maiuscolo', () {
      expect(raidName('zzz'), 'ZZZ');
    });
  });

  group('iscrizione (scrive)', () {
    test('signUp manda la scelta in PUT e legge stato e ruolo', () async {
      late http.Request richiesta;
      final repository = repositoryWith((request) async {
        richiesta = request;
        return http.Response(
          '{"characterId":"me-1","status":"pending","role":"healer"}',
          200,
        );
      });

      final esito = await repository.signUp(raidMcId, SignupChoice.healer);

      expect(richiesta.method, 'PUT');
      expect(richiesta.url.path, '/api/events/$raidMcId/signup');
      expect(jsonDecode(richiesta.body), {'choice': 'healer'});
      expect(esito.status, SignupStatus.pending);
      expect(esito.role, Role.healer);
    });

    test('ogni scelta usa il valore che il backend si aspetta', () {
      expect(
        {for (final c in SignupChoice.values) c.apiValue},
        {'tank', 'healer', 'dps', 'tentative', 'bench', 'absent'},
      );
    });

    test('withdraw chiama DELETE e accetta 204', () async {
      late http.Request richiesta;
      final repository = repositoryWith((request) async {
        richiesta = request;
        return http.Response('', 204);
      });

      await repository.withdraw(raidMcId);

      expect(richiesta.method, 'DELETE');
      expect(richiesta.url.path, '/api/events/$raidMcId/signup');
    });

    test('un 403 diventa ApiException con il messaggio del backend', () async {
      final repository = repositoryWith(
        (_) async => http.Response(
          '{"message":"Questo raid è riservato ai membri della gilda"}',
          403,
        ),
      );

      await expectLater(
        repository.signUp(raidMcId, SignupChoice.tank),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.message, 'message', contains('riservato')),
        ),
      );
    });

    test(
      'la scelta di una riga del roster: ruolo, forse, panchina, assente',
      () {
        RosterEntry riga(String status) => RosterEntry.fromJson({
          'characterId': 'c',
          'name': 'N',
          'classId': 'mage',
          'role': 'healer',
          'status': status,
        });

        expect(riga('pending').choice, SignupChoice.healer);
        expect(riga('accepted').choice, SignupChoice.healer);
        expect(riga('tentative').choice, SignupChoice.tentative);
        expect(riga('bench').choice, SignupChoice.bench);
        expect(riga('declined').choice, SignupChoice.absent);
        expect(riga('boh').choice, isNull);
      },
    );
  });

  group('fetchDetail', () {
    test('chiama l\'indirizzo del raid e legge il roster', () async {
      late Uri chiamato;
      final repository = repositoryWith((request) async {
        chiamato = request.url;
        return http.Response(raidDetailJson, 200);
      });

      final detail = await repository.fetchDetail(raidMcId);

      expect(chiamato.path, '/api/events/$raidMcId');
      expect(detail.raid.name, 'Molten Core');
      expect(detail.signups, hasLength(5));

      final tank = detail.acceptedFor(Role.tank).single;
      expect(tank.name, 'Thrall');
      expect(tank.classAndSpec, 'Sciamano · Elementale');
      expect(detail.acceptedFor(Role.healer).map((e) => e.name), ['Anduin']);
      expect(detail.acceptedFor(Role.dps).map((e) => e.name), ['Jaina']);
    });

    test(
      'chi non è accettato finisce in "altri", anche con uno stato nuovo',
      () async {
        final repository = repositoryWith(
          (_) async => http.Response(raidDetailJson, 200),
        );

        final detail = await repository.fetchDetail(raidMcId);

        expect(detail.others.map((e) => e.name), ['Garrosh', 'Sylvanas']);
        expect(detail.others.map((e) => e.status), [
          SignupStatus.pending,
          SignupStatus.unknown,
        ]);
      },
    );

    test(
      'un 404 diventa un ApiException con il messaggio del backend',
      () async {
        final repository = repositoryWith(
          (_) async => http.Response('{"message":"Raid non trovato"}', 404),
        );

        await expectLater(
          repository.fetchDetail(raidMcId),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 404)
                .having((e) => e.message, 'message', 'Raid non trovato'),
          ),
        );
      },
    );
  });
}
