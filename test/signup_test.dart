import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'support/raid_fixtures.dart';
import 'support/raids_app.dart';

/// Backend finto con stato: ricorda l'iscrizione dell'utente `me-1`. Il PUT e
/// il DELETE la cambiano e il dettaglio successivo la mostra, come farebbe il
/// backend vero.
class SignupBackend extends FakeRaidsBackend {
  SignupBackend({
    this.closed = false,
    this.meJson = playerMeJson,
    this.putStatus = 200,
    this.putBody,
    this.mine,
  }) : super(_unused);

  static Future<http.Response> _unused(http.Request _) async =>
      http.Response('', 500);

  final bool closed;
  final String meJson;
  final int putStatus;
  final String? putBody;

  /// L'iscrizione corrente: `{'role': 'dps', 'status': 'pending'}` o `null`.
  Map<String, String>? mine;

  /// Corpi JSON ricevuti da PUT.
  final List<Map<String, dynamic>> puts = <Map<String, dynamic>>[];

  @override
  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final String path = request.url.path;

    if (path == '/api/auth/me') return http.Response(meJson, 200);
    if (path == '/api/events') return http.Response(raidListJson, 200);

    if (path == '/api/events/$raidMcId/signup') {
      if (request.method == 'DELETE') {
        mine = null;
        return http.Response('', 204);
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      puts.add(body);
      if (putStatus != 200) return http.Response(putBody ?? '{}', putStatus);
      final String choice = body['choice'] as String;
      final String status = switch (choice) {
        'tentative' => 'tentative',
        'bench' => 'bench',
        'absent' => 'declined',
        _ => 'pending',
      };
      final String role = <String>['tank', 'healer', 'dps'].contains(choice)
          ? choice
          : (mine?['role'] ?? 'dps');
      mine = <String, String>{'role': role, 'status': status};
      return http.Response(
        '{"characterId":"me-1","status":"$status","role":"$role"}',
        200,
      );
    }

    if (path == '/api/events/$raidMcId') {
      final detail = jsonDecode(raidDetailJson) as Map<String, dynamic>;
      detail['closed'] = closed;
      if (mine != null) {
        (detail['signups'] as List<dynamic>).add(<String, dynamic>{
          'characterId': 'me-1',
          'role': mine!['role'],
          'status': mine!['status'],
          'name': 'Mattia',
          'classId': 'mage',
          'specId': 'frost',
          'provisional': false,
          'guildName': null,
        });
      }
      return http.Response(jsonEncode(detail), 200);
    }
    return http.Response('{"message":"Raid non trovato"}', 404);
  }
}

/// Apre l'elenco e poi il dettaglio del primo raid.
Future<void> apriDettaglio(WidgetTester tester, SignupBackend backend) async {
  await avviaConRaid(tester, backend);
  await tester.tap(find.text('Molten Core'));
  await tester.pumpAndSettle();
}

bool selezionato(WidgetTester tester, String etichetta) => tester
    .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, etichetta))
    .selected;

void main() {
  testWidgets('non iscritto: scelgo un ruolo e finisco "in attesa"', (
    WidgetTester tester,
  ) async {
    final backend = SignupBackend();
    await apriDettaglio(tester, backend);

    expect(find.text('La tua iscrizione'), findsOneWidget);
    expect(find.text('Non sei iscritto.'), findsOneWidget);
    expect(find.text('Ritirati dal raid'), findsNothing);
    expect(find.text('Altre iscrizioni (2)'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Healer'));
    await tester.pumpAndSettle();

    // Inviato esattamente ciò che ho scelto.
    expect(backend.puts, [
      {'choice': 'healer'},
    ]);
    // Il dettaglio è stato riletto: la mia iscrizione compare ovunque.
    expect(
      find.text('Come Healer: In attesa, lo staff deve accettare.'),
      findsOneWidget,
    );
    expect(selezionato(tester, 'Healer'), isTrue);
    expect(selezionato(tester, 'Tank'), isFalse);
    expect(find.text('Altre iscrizioni (3)'), findsOneWidget);
    expect(
      find.text('Richiesta inviata: aspetta che lo staff accetti'),
      findsOneWidget,
    );
    expect(find.text('Ritirati dal raid'), findsOneWidget);
  });

  testWidgets('"Forse" vale subito, senza aspettare lo staff', (
    WidgetTester tester,
  ) async {
    final backend = SignupBackend();
    await apriDettaglio(tester, backend);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Forse'));
    await tester.pumpAndSettle();

    expect(backend.puts, [
      {'choice': 'tentative'},
    ]);
    expect(selezionato(tester, 'Forse'), isTrue);
    expect(find.text('Iscrizione aggiornata: Forse'), findsOneWidget);
  });

  testWidgets(
    'già iscritto: la scelta attuale è evidenziata e si può cambiare',
    (WidgetTester tester) async {
      final backend = SignupBackend(
        mine: <String, String>{'role': 'dps', 'status': 'pending'},
      );
      await apriDettaglio(tester, backend);

      expect(selezionato(tester, 'DPS'), isTrue);
      expect(
        find.text('Come DPS: In attesa, lo staff deve accettare.'),
        findsOneWidget,
      );

      // Ripremere la scelta attuale non rimanda nulla.
      await tester.tap(find.widgetWithText(ChoiceChip, 'DPS'));
      await tester.pumpAndSettle();
      expect(backend.puts, isEmpty);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Tank'));
      await tester.pumpAndSettle();
      expect(backend.puts, [
        {'choice': 'tank'},
      ]);
      expect(selezionato(tester, 'Tank'), isTrue);
      expect(selezionato(tester, 'DPS'), isFalse);
    },
  );

  testWidgets('"Ritirati dal raid" cancella l\'iscrizione', (
    WidgetTester tester,
  ) async {
    final backend = SignupBackend(
      mine: <String, String>{'role': 'dps', 'status': 'pending'},
    );
    await apriDettaglio(tester, backend);

    await tester.tap(find.text('Ritirati dal raid'));
    await tester.pumpAndSettle();

    expect(backend.count('DELETE', '/api/events/$raidMcId/signup'), 1);
    expect(find.text('Non sei iscritto.'), findsOneWidget);
    expect(find.text('Ritirati dal raid'), findsNothing);
    expect(find.text('Ti sei ritirato dal raid'), findsOneWidget);
  });

  testWidgets(
    'dopo l\'iscrizione l\'elenco si rilegge quando si torna indietro',
    (WidgetTester tester) async {
      final backend = SignupBackend();
      await apriDettaglio(tester, backend);
      final prima = backend.count('GET', '/api/events');

      await tester.tap(find.widgetWithText(ChoiceChip, 'Tank'));
      await tester.pumpAndSettle();

      // Riverpod mette in pausa i provider dei widget coperti da un'altra
      // pagina: l'elenco, sotto il dettaglio, non si rilegge finché non si vede.
      expect(backend.count('GET', '/api/events'), prima);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(backend.count('GET', '/api/events'), prima + 1);
      expect(find.text('Molten Core'), findsOneWidget);
    },
  );

  testWidgets('se il backend rifiuta (409) l\'errore si vede e nulla cambia', (
    WidgetTester tester,
  ) async {
    final backend = SignupBackend(
      putStatus: 409,
      putBody: '{"message":"Le iscrizioni per questo raid sono chiuse"}',
    );
    await apriDettaglio(tester, backend);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Tank'));
    await tester.pumpAndSettle();

    expect(
      find.text('Le iscrizioni per questo raid sono chiuse'),
      findsOneWidget,
    );
    expect(find.text('Non sei iscritto.'), findsOneWidget);
    expect(selezionato(tester, 'Tank'), isFalse);
    // I pulsanti tornano utilizzabili.
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Tank'))
          .onSelected,
      isNotNull,
    );
  });

  testWidgets('raid chiuso: nessun pulsante, solo lo stato', (
    WidgetTester tester,
  ) async {
    final backend = SignupBackend(closed: true);
    await apriDettaglio(tester, backend);

    expect(
      find.text('Le iscrizioni a questo raid sono chiuse.'),
      findsOneWidget,
    );
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('Ritirati dal raid'), findsNothing);
  });

  testWidgets('account staff: non può iscriversi', (WidgetTester tester) async {
    final backend = SignupBackend(meJson: staffMeJson);
    await apriDettaglio(tester, backend);

    expect(
      find.text('Gli account staff non si iscrivono ai raid.'),
      findsOneWidget,
    );
    expect(find.byType(ChoiceChip), findsNothing);
  });

  testWidgets(
    'se non riesco a leggere chi sono, il resto del dettaglio funziona',
    (WidgetTester tester) async {
      final backend = FakeRaidsBackend((request) async {
        if (request.url.path == '/api/auth/me') {
          return http.Response('boom', 500);
        }
        return risposteNormali(request);
      });
      await avviaConRaid(tester, backend);
      await tester.tap(find.text('Molten Core'));
      await tester.pumpAndSettle();

      expect(
        find.text('Non riesco a leggere il tuo profilo: riprova più tardi.'),
        findsOneWidget,
      );
      expect(find.text('Tank (1/2)'), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNothing);
    },
  );
}
