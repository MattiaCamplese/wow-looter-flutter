import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:wow_looter/core/api_client.dart';
import 'package:wow_looter/features/raids/data/raids_repository.dart';
import 'package:wow_looter/features/raids/domain/raid.dart';

import 'support/loot_fixtures.dart';
import 'support/raid_fixtures.dart';

void main() {
  group('LootCatalog', () {
    test('legge raid, boss e oggetti', () {
      final catalog = testLootCatalog();

      final mc = catalog.raid('mc')!;
      expect(mc.name, 'Molten Core');
      expect(mc.bosses.map((b) => b.name), [
        'Lucifron',
        'Magmadar',
        'Boss senza oggetti',
      ]);
      expect(catalog.itemsOf(mc.bosses[1]).map((i) => i.name), [
        'Cappello del Fuoco',
        'Amuleto di Prova',
      ]);

      final cappello = catalog.item(104)!;
      expect(cappello.slot, 'Head');
      expect(cappello.quality, 'epic');
      expect(cappello.classes, ['mage', 'warlock']);
      expect(catalog.item(101)!.classes, isEmpty, reason: 'vuoto = tutte');
    });

    test('un oggetto sconosciuto si mostra come #id', () {
      final catalog = testLootCatalog();

      expect(catalog.nameOf(101), 'Spada di Prova');
      expect(catalog.nameOf(999999), '#999999');
      expect(catalog.raid('zzz'), isNull);
    });
  });

  group('prenotazioni nel repository e nel modello', () {
    RaidsRepository repositoryWith(
      Future<http.Response> Function(http.Request) handler,
    ) => RaidsRepository(
      ApiClient(
        httpClient: MockClient(handler),
        baseUrl: 'https://backend.test',
      ),
    );

    test('saveReservation manda gli id in PUT', () async {
      late http.Request richiesta;
      final repository = repositoryWith((request) async {
        richiesta = request;
        return http.Response('{"itemIds":[101,102]}', 200);
      });

      await repository.saveReservation(raidMcId, [101, 102]);

      expect(richiesta.method, 'PUT');
      expect(richiesta.url.path, '/api/events/$raidMcId/reservations/me');
      expect(jsonDecode(richiesta.body), {
        'itemIds': [101, 102],
      });
    });

    test('clearReservation chiama DELETE e accetta 204', () async {
      late http.Request richiesta;
      final repository = repositoryWith((request) async {
        richiesta = request;
        return http.Response('', 204);
      });

      await repository.clearReservation(raidMcId);

      expect(richiesta.method, 'DELETE');
      expect(richiesta.url.path, '/api/events/$raidMcId/reservations/me');
    });

    test('un 400 del backend arriva come messaggio', () async {
      final repository = repositoryWith(
        (_) async => http.Response(
          '{"message":"Puoi prenotare al massimo 2 oggetti"}',
          400,
        ),
      );

      await expectLater(
        repository.saveReservation(raidMcId, [1, 2, 3]),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Puoi prenotare al massimo 2 oggetti',
          ),
        ),
      );
    });

    test('il dettaglio legge le prenotazioni e le regole del raid', () {
      final detail = RaidDetail.fromJson({
        ...(jsonDecode(raidDetailJson) as Map<String, dynamic>),
        'maxReservations': 3,
        'allowDuplicates': false,
        'lootMode': 'dkp',
        'reservations': [
          {
            'characterId': 'c3',
            'name': 'Jaina',
            'classId': 'mage',
            'itemIds': [104, 105],
          },
        ],
      });

      expect(detail.raid.maxReservations, 3);
      expect(detail.raid.allowDuplicates, isFalse);
      expect(detail.raid.lootMode, LootMode.dkp);
      expect(detail.raid.lootMode.allowsSoftReserve, isFalse);
      expect(detail.reservationOf('c3')!.itemIds, [104, 105]);
      expect(detail.reservationOf('nessuno'), isNull);
    });

    test(
      'senza i campi del loot valgono i ripieghi (2, duplicati, softres)',
      () {
        final raid = Raid.fromJson({
          'id': 'x',
          'raidId': 'mc',
          'date': '2026-12-26',
        });

        expect(raid.maxReservations, 2);
        expect(raid.allowDuplicates, isTrue);
        expect(raid.lootMode, LootMode.softres);
        expect(LootMode.parse('both').allowsSoftReserve, isTrue);
      },
    );
  });
}
