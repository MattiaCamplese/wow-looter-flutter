import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'package:wow_looter/features/raids/application/raids_providers.dart';
import 'package:wow_looter/features/raids/presentation/item_widgets.dart';

import 'support/raid_fixtures.dart';
import 'support/raids_app.dart';

/// Backend finto con stato per le prenotazioni di loot. L'utente è `me-1`
/// (Mattia); un altro giocatore, Jaina, ha già prenotato l'oggetto 104.
class LootBackend extends FakeRaidsBackend {
  LootBackend({
    this.signupStatus,
    this.closed = false,
    this.lootMode = 'softres',
    this.putStatus = 200,
    this.putBody,
    List<int>? mine,
  }) : mine = mine == null ? null : List<int>.of(mine),
       super(_unused);

  static Future<http.Response> _unused(http.Request _) async =>
      http.Response('', 500);

  /// Stato della mia iscrizione (`accepted`, `pending`…) o `null` se non c'è.
  final String? signupStatus;
  final bool closed;
  final String lootMode;
  final int putStatus;
  final String? putBody;

  /// I miei oggetti prenotati, `null` se non ho prenotato.
  List<int>? mine;

  /// Corpi JSON ricevuti da PUT.
  final List<Map<String, dynamic>> puts = <Map<String, dynamic>>[];

  @override
  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final String path = request.url.path;

    if (path == '/api/auth/me') return http.Response(playerMeJson, 200);
    if (path == '/api/events') return http.Response(raidListJson, 200);

    if (path == '/api/events/$raidMcId/reservations/me') {
      if (request.method == 'DELETE') {
        mine = null;
        return http.Response('', 204);
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      puts.add(body);
      if (putStatus != 200) return http.Response(putBody ?? '{}', putStatus);
      mine = (body['itemIds'] as List<dynamic>)
          .map((dynamic id) => (id as num).toInt())
          .toList();
      return http.Response(jsonEncode({'itemIds': mine}), 200);
    }

    if (path == '/api/events/$raidMcId') {
      final detail = jsonDecode(raidDetailJson) as Map<String, dynamic>;
      detail['closed'] = closed;
      detail['lootMode'] = lootMode;
      if (signupStatus != null) {
        (detail['signups'] as List<dynamic>).add(<String, dynamic>{
          'characterId': 'me-1',
          'role': 'dps',
          'status': signupStatus,
          'name': 'Mattia',
          'classId': 'mage',
          'specId': 'frost',
          'provisional': false,
          'guildName': null,
        });
      }
      detail['reservations'] = <Map<String, dynamic>>[
        {
          'characterId': 'c3',
          'name': 'Jaina',
          'classId': 'mage',
          'itemIds': [104],
        },
        if (mine != null)
          {
            'characterId': 'me-1',
            'name': 'Mattia',
            'classId': 'mage',
            'itemIds': mine,
          },
      ];
      return http.Response(jsonEncode(detail), 200);
    }
    return http.Response('{"message":"Raid non trovato"}', 404);
  }
}

/// Apre il dettaglio e passa alla scheda "Loot": sul telefono roster e loot
/// sono due schede, e il pannello del loot si vede solo nella seconda.
Future<void> apriDettaglio(WidgetTester tester, LootBackend backend) async {
  await avviaConRaid(tester, backend);
  await tester.tap(find.text('Molten Core'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(SegmentedButton<DetailTab>),
      matching: find.text('Loot'),
    ),
  );
  await tester.pumpAndSettle();
}

/// Apre il dettaglio e poi la scelta degli oggetti.
Future<void> apriScelta(
  WidgetTester tester,
  LootBackend backend,
  String pulsante,
) async {
  await apriDettaglio(tester, backend);
  await tester.tap(find.text(pulsante));
  await tester.pumpAndSettle();
}

Finder casella(String nome) => find.widgetWithText(CheckboxListTile, nome);

bool? attiva(WidgetTester tester, String nome) =>
    tester.widget<CheckboxListTile>(casella(nome)).value;

bool abilitata(WidgetTester tester, String nome) =>
    tester.widget<CheckboxListTile>(casella(nome)).onChanged != null;

/// Il pulsante "Salva (n/max)": il numero cambia, quindi lo cerco dal testo.
bool salvaAbilitato(WidgetTester tester) {
  final Finder pulsante = find.ancestor(
    of: find.textContaining('Salva ('),
    matching: find.byType(FilledButton),
  );
  return tester.widget<FilledButton>(pulsante).onPressed != null;
}

void main() {
  group('pannello "Il tuo loot"', () {
    testWidgets('iscrizione in attesa: non si può ancora prenotare', (
      WidgetTester tester,
    ) async {
      await apriDettaglio(tester, LootBackend(signupStatus: 'pending'));

      expect(find.text('Il tuo loot'), findsOneWidget);
      expect(
        find.textContaining('dopo che lo staff avrà accettato'),
        findsOneWidget,
      );
      expect(find.text('Scegli gli oggetti'), findsNothing);
    });

    testWidgets('non iscritto: stesso messaggio, nessun pulsante', (
      WidgetTester tester,
    ) async {
      await apriDettaglio(tester, LootBackend());

      expect(
        find.textContaining('dopo che lo staff avrà accettato'),
        findsOneWidget,
      );
      expect(find.text('Scegli gli oggetti'), findsNothing);
    });

    testWidgets('raid a DKP: le prenotazioni non sono attive', (
      WidgetTester tester,
    ) async {
      await apriDettaglio(
        tester,
        LootBackend(signupStatus: 'accepted', lootMode: 'dkp'),
      );

      expect(
        find.text('Questo raid usa i DKP: le prenotazioni non sono attive.'),
        findsOneWidget,
      );
      expect(find.text('Scegli gli oggetti'), findsNothing);
    });

    testWidgets('accettato e senza prenotazione: posso sceglierli', (
      WidgetTester tester,
    ) async {
      await apriDettaglio(tester, LootBackend(signupStatus: 'accepted'));

      expect(find.text('Puoi prenotare fino a 2 oggetti.'), findsOneWidget);
      expect(find.text('Scegli gli oggetti'), findsOneWidget);
    });

    testWidgets('raid chiuso senza prenotazione: lo dice', (
      WidgetTester tester,
    ) async {
      await apriDettaglio(
        tester,
        LootBackend(signupStatus: 'accepted', closed: true),
      );

      expect(
        find.text('Non hai prenotato nulla. Le prenotazioni sono chiuse.'),
        findsOneWidget,
      );
      expect(find.text('Scegli gli oggetti'), findsNothing);
    });

    testWidgets('con una prenotazione: vedo i nomi e posso modificarla', (
      WidgetTester tester,
    ) async {
      await apriDettaglio(
        tester,
        LootBackend(signupStatus: 'accepted', mine: [101, 102]),
      );

      // Nel pannello e nell'elenco di tutti: ognuno con la sua icona.
      expect(find.text('Spada di Prova'), findsNWidgets(2));
      expect(find.text('Anello di Prova'), findsNWidgets(2));
      // 2 nel pannello + 2 di Mattia e 1 di Jaina nell'elenco.
      expect(find.byType(ItemIcon), findsNWidgets(5));
      expect(find.text('Modifica'), findsOneWidget);
    });

    testWidgets('con il raid chiuso la prenotazione non è modificabile', (
      WidgetTester tester,
    ) async {
      await apriDettaglio(
        tester,
        LootBackend(signupStatus: 'accepted', closed: true, mine: [101]),
      );

      // Un solo oggetto: compare nel pannello e, da solo, nella riga di
      // "Prenotazioni loot".
      expect(find.text('Spada di Prova'), findsNWidgets(2));
      expect(
        find.text('Le prenotazioni non sono modificabili.'),
        findsOneWidget,
      );
      expect(find.text('Modifica'), findsNothing);
    });

    testWidgets('l\'elenco "Prenotazioni loot" mostra chi ha prenotato cosa', (
      WidgetTester tester,
    ) async {
      await apriDettaglio(
        tester,
        LootBackend(signupStatus: 'accepted', mine: [101]),
      );

      expect(find.text('Prenotazioni loot (2)'), findsOneWidget);
      expect(find.text('Jaina'), findsWidgets);
      expect(find.text('Cappello del Fuoco'), findsOneWidget);
    });
  });

  group('scelta degli oggetti', () {
    testWidgets('ogni oggetto ha la sua icona e, col mouse, il suo tooltip', (
      WidgetTester tester,
    ) async {
      final backend = LootBackend(signupStatus: 'accepted');
      await apriScelta(tester, backend, 'Scegli gli oggetti');
      await tester.tap(find.text('Lucifron'));
      await tester.pumpAndSettle();

      expect(find.byType(ItemIcon), findsNWidgets(3));
      expect(find.byType(GameTooltip), findsNothing);

      final TestGesture mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
      );
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('Spada di Prova')));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(GameTooltip), findsOneWidget);
      expect(find.text('+10 Strength'), findsOneWidget);
      expect(find.text('Probabilità di drop: 18,8%'), findsOneWidget);
    });

    testWidgets('si sceglie fino al limite, poi le altre caselle si bloccano', (
      WidgetTester tester,
    ) async {
      final backend = LootBackend(signupStatus: 'accepted');
      await apriScelta(tester, backend, 'Scegli gli oggetti');

      expect(find.text('Scegli il loot'), findsOneWidget);
      expect(
        find.text('Molten Core: scegli fino a 2 oggetti (0/2)'),
        findsOneWidget,
      );
      expect(find.text('Lucifron'), findsOneWidget);
      expect(find.text('Magmadar'), findsOneWidget);
      expect(
        find.text('Boss senza oggetti'),
        findsNothing,
        reason: 'un boss vuoto si aprirebbe su una lista vuota',
      );

      await tester.tap(find.text('Lucifron'));
      await tester.pumpAndSettle();
      expect(find.text('Spada di Prova'), findsOneWidget);
      expect(salvaAbilitato(tester), isFalse, reason: 'ancora nessuna scelta');

      await tester.tap(casella('Spada di Prova'));
      await tester.pump();
      await tester.tap(casella('Anello di Prova'));
      await tester.pump();

      expect(
        find.text('Molten Core: scegli fino a 2 oggetti (2/2)'),
        findsOneWidget,
      );
      // Limite raggiunto: la terza è bloccata, ma le scelte si possono togliere.
      expect(abilitata(tester, 'Mantello di Prova'), isFalse);
      expect(abilitata(tester, 'Spada di Prova'), isTrue);
      expect(salvaAbilitato(tester), isTrue);
    });

    testWidgets('salvando manda gli id e torna al dettaglio con i nomi', (
      WidgetTester tester,
    ) async {
      final backend = LootBackend(signupStatus: 'accepted');
      await apriScelta(tester, backend, 'Scegli gli oggetti');

      await tester.tap(find.text('Lucifron'));
      await tester.pumpAndSettle();
      await tester.tap(casella('Spada di Prova'));
      await tester.pump();
      await tester.tap(casella('Anello di Prova'));
      await tester.pump();
      await tester.tap(find.textContaining('Salva (2/2)'));
      await tester.pumpAndSettle();

      expect(backend.puts, [
        {
          'itemIds': [101, 102],
        },
      ]);
      // Di nuovo sul dettaglio, riletto: ogni nome è nel pannello e
      // nell'elenco di tutti.
      expect(find.text('Scegli il loot'), findsNothing);
      expect(find.text('Prenotazione salvata'), findsOneWidget);
      expect(find.text('Spada di Prova'), findsNWidgets(2));
      expect(find.text('Anello di Prova'), findsNWidgets(2));
      expect(find.text('Modifica'), findsOneWidget);
    });

    testWidgets(
      'la ricerca mostra solo gli oggetti che combaciano, con il boss',
      (WidgetTester tester) async {
        final backend = LootBackend(signupStatus: 'accepted');
        await apriScelta(tester, backend, 'Scegli gli oggetti');

        await tester.enterText(find.byType(TextField), 'fuoco');
        await tester.pumpAndSettle();

        expect(find.text('Cappello del Fuoco'), findsOneWidget);
        expect(find.textContaining('Magmadar'), findsOneWidget);
        expect(find.text('Spada di Prova'), findsNothing);
        expect(find.text('Lucifron'), findsNothing);

        await tester.enterText(find.byType(TextField), 'zzzz');
        await tester.pumpAndSettle();
        expect(find.text('Nessun oggetto trovato'), findsOneWidget);
      },
    );

    testWidgets('le classi che possono usare l\'oggetto sono indicate', (
      WidgetTester tester,
    ) async {
      final backend = LootBackend(signupStatus: 'accepted');
      await apriScelta(tester, backend, 'Scegli gli oggetti');

      await tester.enterText(find.byType(TextField), 'fuoco');
      await tester.pumpAndSettle();

      expect(find.textContaining('Head'), findsOneWidget);
      expect(find.textContaining('Mago, Stregone'), findsOneWidget);
    });

    testWidgets('modificando una prenotazione parte da quella attuale', (
      WidgetTester tester,
    ) async {
      final backend = LootBackend(signupStatus: 'accepted', mine: [101]);
      await apriScelta(tester, backend, 'Modifica');

      expect(
        find.text('Molten Core: scegli fino a 2 oggetti (1/2)'),
        findsOneWidget,
      );
      await tester.tap(find.text('Lucifron'));
      await tester.pumpAndSettle();
      expect(attiva(tester, 'Spada di Prova'), isTrue);
      // Nulla è cambiato: non si può salvare.
      expect(salvaAbilitato(tester), isFalse);

      await tester.tap(casella('Mantello di Prova'));
      await tester.pump();
      expect(salvaAbilitato(tester), isTrue);
    });

    testWidgets('"Rimuovi la prenotazione" la cancella', (
      WidgetTester tester,
    ) async {
      final backend = LootBackend(signupStatus: 'accepted', mine: [101]);
      await apriScelta(tester, backend, 'Modifica');

      await tester.tap(find.text('Rimuovi la prenotazione'));
      await tester.pumpAndSettle();

      expect(
        backend.count('DELETE', '/api/events/$raidMcId/reservations/me'),
        1,
      );
      expect(find.text('Prenotazione rimossa'), findsOneWidget);
      expect(find.text('Scegli gli oggetti'), findsOneWidget);
    });

    testWidgets('un rifiuto del backend si vede e la scelta resta', (
      WidgetTester tester,
    ) async {
      final backend = LootBackend(
        signupStatus: 'accepted',
        putStatus: 403,
        putBody: '{"message":"Puoi prenotare il loot solo dopo che lo staff ha accettato la tua iscrizione"}',
      );
      await apriScelta(tester, backend, 'Scegli gli oggetti');

      await tester.tap(find.text('Lucifron'));
      await tester.pumpAndSettle();
      await tester.tap(casella('Spada di Prova'));
      await tester.pump();
      await tester.tap(find.textContaining('Salva (1/2)'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('solo dopo che lo staff ha accettato'),
        findsOneWidget,
      );
      expect(find.text('Scegli il loot'), findsOneWidget, reason: 'resta qui');
      expect(attiva(tester, 'Spada di Prova'), isTrue);
    });
  });
}
