import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wow_looter/app/router.dart';
import 'package:wow_looter/app/routes.dart';
import 'package:wow_looter/core/formatting.dart';
import 'package:wow_looter/features/auth/application/session_controller.dart';

import 'support/raid_fixtures.dart';
import 'support/raids_app.dart';

const String idNuovoRaid = '33333333-3333-3333-3333-333333333333';

/// Backend finto con stato per le funzioni dello staff: login, creazione,
/// gestione delle iscrizioni, eliminazione.
class StaffBackend extends FakeRaidsBackend {
  StaffBackend({
    this.meJson = staffMeJson,
    this.guildName,
    this.loginStatus = 200,
    this.createStatus = 201,
    this.patchStatus = 200,
    this.patchBody = '{}',
  }) : super(_unused);

  static Future<http.Response> _unused(http.Request _) async =>
      http.Response('', 500);

  final String meJson;

  /// Nome della gilda del raid (`null` = community).
  final String? guildName;
  final int loginStatus;
  final int createStatus;
  final int patchStatus;
  final String patchBody;

  /// Stato delle iscrizioni del raid di prova, per `characterId`.
  final Map<String, String> status = <String, String>{
    'c1': 'accepted',
    'c2': 'accepted',
    'c3': 'accepted',
    'c4': 'pending',
    'c5': 'in-volo',
  };

  final List<Map<String, dynamic>> logins = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> created = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> patches = <Map<String, dynamic>>[];
  final List<String> deletes = <String>[];

  @override
  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final String path = request.url.path;

    if (path == '/api/auth/staff/login') {
      logins.add(jsonDecode(request.body) as Map<String, dynamic>);
      if (loginStatus != 200) {
        return http.Response(
          '{"message":"Username o password non validi"}',
          loginStatus,
        );
      }
      return http.Response('{"accessToken":"jwt-staff","user":{}}', 200);
    }
    if (path == '/api/auth/me') return http.Response(meJson, 200);

    if (path == '/api/events' && request.method == 'POST') {
      created.add(jsonDecode(request.body) as Map<String, dynamic>);
      if (createStatus != 201) {
        return http.Response(
          '{"message":"date: Formato non valido"}',
          createStatus,
        );
      }
      return http.Response(
        jsonEncode({
          ...created.last,
          'id': idNuovoRaid,
          'closed': false,
          'guildName': null,
          'createdByName': 'admin',
        }),
        201,
      );
    }
    if (path == '/api/events') return http.Response(raidListJson, 200);

    if (path.startsWith('/api/events/$raidMcId/signups/') &&
        request.method == 'PATCH') {
      patches.add({
        'characterId': path.split('/').last,
        ...jsonDecode(request.body) as Map<String, dynamic>,
      });
      if (patchStatus != 200) return http.Response(patchBody, patchStatus);
      status[path.split('/').last] =
          (jsonDecode(request.body) as Map<String, dynamic>)['status']
              as String;
      return http.Response('{}', 200);
    }

    if (path == '/api/events/$raidMcId' && request.method == 'DELETE') {
      deletes.add(raidMcId);
      return http.Response('', 204);
    }

    if (path == '/api/events/$raidMcId' || path == '/api/events/$idNuovoRaid') {
      final detail = jsonDecode(raidDetailJson) as Map<String, dynamic>;
      detail['id'] = path.split('/').last;
      detail['guildName'] = guildName;
      for (final s in detail['signups'] as List<dynamic>) {
        final entry = s as Map<String, dynamic>;
        entry['status'] = status[entry['characterId']];
      }
      return http.Response(jsonEncode(detail), 200);
    }
    return http.Response('{"message":"Raid non trovato"}', 404);
  }
}

Finder campo(String etichetta) => find.widgetWithText(TextField, etichetta);

bool pulsanteAbilitato(WidgetTester tester, String testo) =>
    tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, testo))
        .onPressed !=
    null;

Future<void> apriDettaglio(WidgetTester tester, StaffBackend backend) async {
  await avviaConRaid(tester, backend);
  await tester.tap(find.text('Molten Core'));
  await tester.pumpAndSettle();
}

void main() {
  group('login staff', () {
    testWidgets('dal login giocatore si arriva al modulo staff', (
      WidgetTester tester,
    ) async {
      await avviaConRaid(tester, StaffBackend(), loggedIn: false);

      expect(find.text('Accesso con Battle.net'), findsNothing);
      await tester.tap(find.text('Accesso staff'));
      await tester.pumpAndSettle();

      expect(find.text('Per chi gestisce i raid del sito.'), findsOneWidget);
      // La password è nascosta e il pulsante aspetta che i campi siano pieni.
      final password = tester.widget<TextField>(campo('Password'));
      expect(password.obscureText, isTrue);
      expect(pulsanteAbilitato(tester, 'Accedi'), isFalse);

      await tester.enterText(campo('Nome utente'), 'admin');
      await tester.pump();
      expect(pulsanteAbilitato(tester, 'Accedi'), isFalse);
      await tester.enterText(campo('Password'), 'password-di-prova');
      await tester.pump();
      expect(pulsanteAbilitato(tester, 'Accedi'), isTrue);

      // "Sei un giocatore?" riporta al login con Battle.net.
      await tester.tap(find.textContaining('Sei un giocatore'));
      await tester.pumpAndSettle();
      expect(find.text('Accedi con Battle.net'), findsOneWidget);
    });

    testWidgets('accesso riuscito: sessione aperta, token salvato, raid', (
      WidgetTester tester,
    ) async {
      final backend = StaffBackend();
      final container = await avviaConRaid(tester, backend, loggedIn: false);

      await tester.tap(find.text('Accesso staff'));
      await tester.pumpAndSettle();
      await tester.enterText(campo('Nome utente'), 'admin');
      await tester.enterText(campo('Password'), 'password-di-prova');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Accedi'));
      await tester.pumpAndSettle();

      expect(backend.logins, [
        {'username': 'admin', 'password': 'password-di-prova'},
      ]);
      expect(container.read(sessionProvider)?.accessToken, 'jwt-staff');
      expect(
        (await SharedPreferences.getInstance()).getString('access_token'),
        'jwt-staff',
      );
      // Sull'elenco, con il pulsante dello staff.
      expect(find.text('Molten Core'), findsOneWidget);
      expect(find.text('Nuovo raid'), findsOneWidget);
    });

    testWidgets(
      'credenziali sbagliate: errore, password svuotata, si resta qui',
      (WidgetTester tester) async {
        final backend = StaffBackend(loginStatus: 401);
        final container = await avviaConRaid(tester, backend, loggedIn: false);

        await tester.tap(find.text('Accesso staff'));
        await tester.pumpAndSettle();
        await tester.enterText(campo('Nome utente'), 'admin');
        await tester.enterText(campo('Password'), 'sbagliata');
        await tester.pump();
        await tester.tap(find.widgetWithText(FilledButton, 'Accedi'));
        await tester.pumpAndSettle();

        expect(find.text('Username o password non validi'), findsOneWidget);
        expect(container.read(sessionProvider), isNull);
        expect(find.text('Accesso staff'), findsOneWidget);
        // La password non resta nel campo; il nome utente sì.
        expect(
          tester.widget<TextField>(campo('Password')).controller!.text,
          isEmpty,
        );
        expect(
          tester.widget<TextField>(campo('Nome utente')).controller!.text,
          'admin',
        );
        expect(pulsanteAbilitato(tester, 'Accedi'), isFalse);
      },
    );
  });

  group('crea raid', () {
    testWidgets('un giocatore non vede il pulsante "Nuovo raid"', (
      WidgetTester tester,
    ) async {
      await avviaConRaid(tester, FakeRaidsBackend(risposteNormali));

      expect(find.text('Molten Core'), findsOneWidget);
      expect(find.text('Nuovo raid'), findsNothing);
    });

    testWidgets('un giocatore che apre il modulo a mano viene fermato', (
      WidgetTester tester,
    ) async {
      final container = await avviaConRaid(
        tester,
        FakeRaidsBackend(risposteNormali),
      );

      container.read(routerProvider).go(AppRoutes.raidNew);
      await tester.pumpAndSettle();

      expect(find.text('Solo lo staff può creare un raid.'), findsOneWidget);
      expect(find.text('Crea il raid'), findsNothing);
    });

    testWidgets('lo staff compila il modulo e crea il raid', (
      WidgetTester tester,
    ) async {
      final backend = StaffBackend();
      await avviaConRaid(tester, backend);

      await tester.tap(find.text('Nuovo raid'));
      await tester.pumpAndSettle();

      expect(
        find.text('Molten Core'),
        findsOneWidget,
        reason: 'raid di partenza',
      );
      expect(find.text('21:00'), findsOneWidget);
      expect(pulsanteAbilitato(tester, 'Crea il raid'), isTrue);

      await tester.enterText(campo('Titolo (facoltativo)'), 'PROVA APP');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Crea il raid'));
      await tester.pumpAndSettle();

      // Lo stesso calcolo della data fa l'app: oggi + 7 giorni (senza ore).
      final now = DateTime.now();
      final tra7Giorni = DateTime(now.year, now.month, now.day + 7);
      expect(backend.created, [
        {
          'raidId': 'mc',
          'date': isoDate(tra7Giorni),
          'startTime': '21:00',
          'maxReservations': 2,
          'tankSlots': 2,
          'healerSlots': 7,
          'dpsSlots': 31,
          'title': 'PROVA APP',
        },
      ]);
      // Si apre il dettaglio del raid appena creato.
      expect(find.text('Raid creato'), findsOneWidget);
      expect(find.text('Tank (1/2)'), findsOneWidget);
      expect(backend.count('GET', '/api/events/$idNuovoRaid'), 1);
    });

    testWidgets('numeri fuori dai limiti bloccano il pulsante', (
      WidgetTester tester,
    ) async {
      await avviaConRaid(tester, StaffBackend());
      await tester.tap(find.text('Nuovo raid'));
      await tester.pumpAndSettle();

      await tester.enterText(campo('DPS'), '41');
      await tester.pump();
      expect(find.text('Non valido'), findsOneWidget);
      expect(pulsanteAbilitato(tester, 'Crea il raid'), isFalse);

      await tester.enterText(campo('DPS'), '40');
      await tester.enterText(campo('Oggetti prenotabili'), '0');
      await tester.pump();
      expect(pulsanteAbilitato(tester, 'Crea il raid'), isFalse);

      await tester.enterText(campo('Oggetti prenotabili'), '');
      await tester.pump();
      expect(pulsanteAbilitato(tester, 'Crea il raid'), isFalse);

      await tester.enterText(campo('Oggetti prenotabili'), '10');
      await tester.pump();
      expect(pulsanteAbilitato(tester, 'Crea il raid'), isTrue);
    });

    testWidgets('un rifiuto del backend si vede e il modulo resta', (
      WidgetTester tester,
    ) async {
      final backend = StaffBackend(createStatus: 400);
      await avviaConRaid(tester, backend);
      await tester.tap(find.text('Nuovo raid'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Crea il raid'));
      await tester.pumpAndSettle();

      expect(find.text('date: Formato non valido'), findsOneWidget);
      expect(find.text('Crea il raid'), findsOneWidget);
      expect(pulsanteAbilitato(tester, 'Crea il raid'), isTrue);
    });
  });

  group('gestione delle iscrizioni', () {
    Finder menu(String nome) => find.byTooltip('Gestisci $nome');

    testWidgets('lo staff accetta un iscritto in attesa', (
      WidgetTester tester,
    ) async {
      final backend = StaffBackend();
      await apriDettaglio(tester, backend);

      expect(find.text('Altre iscrizioni (2)'), findsOneWidget);
      expect(find.text('Tank (1/2)'), findsOneWidget);

      await tester.tap(menu('Garrosh'));
      await tester.pumpAndSettle();
      // Non si propone lo stato in cui è già.
      expect(find.text('Accetta'), findsOneWidget);
      expect(find.text('Rifiuta'), findsOneWidget);
      expect(find.text('Panchina'), findsOneWidget);
      expect(find.text('Rimetti in attesa'), findsNothing);

      await tester.tap(find.text('Accetta'));
      await tester.pumpAndSettle();

      expect(backend.patches, [
        {'characterId': 'c4', 'status': 'accepted'},
      ]);
      // Riletto: Garrosh è tra i Tank.
      expect(find.text('Tank (2/2)'), findsOneWidget);
      expect(find.text('Altre iscrizioni (1)'), findsOneWidget);
      expect(find.text('Garrosh: Accetta'), findsOneWidget);
    });

    testWidgets('un accettato si può rifiutare o mettere in panchina', (
      WidgetTester tester,
    ) async {
      final backend = StaffBackend();
      await apriDettaglio(tester, backend);

      await tester.tap(menu('Thrall'));
      await tester.pumpAndSettle();
      expect(find.text('Accetta'), findsNothing);
      await tester.tap(find.text('Panchina'));
      await tester.pumpAndSettle();

      expect(backend.patches.single, {'characterId': 'c1', 'status': 'bench'});
      expect(find.text('Tank (0/2)'), findsOneWidget);
    });

    testWidgets('posti esauriti (409): si vede il messaggio e nulla cambia', (
      WidgetTester tester,
    ) async {
      final backend = StaffBackend(
        patchStatus: 409,
        patchBody: '{"message":"Posti TANK esauriti (2)"}',
      );
      await apriDettaglio(tester, backend);

      await tester.tap(menu('Garrosh'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accetta'));
      await tester.pumpAndSettle();

      expect(find.text('Posti TANK esauriti (2)'), findsOneWidget);
      expect(find.text('Altre iscrizioni (2)'), findsOneWidget);
      expect(find.text('Tank (1/2)'), findsOneWidget);
    });

    testWidgets('un giocatore non vede nessun menu', (
      WidgetTester tester,
    ) async {
      await avviaConRaid(tester, FakeRaidsBackend(risposteNormali));
      await tester.tap(find.text('Molten Core'));
      await tester.pumpAndSettle();

      expect(menu('Garrosh'), findsNothing);
      expect(find.byTooltip('Azioni staff'), findsNothing);
    });

    testWidgets('un admin non gestisce i raid di gilda, il superadmin sì', (
      WidgetTester tester,
    ) async {
      await apriDettaglio(
        tester,
        StaffBackend(meJson: adminMeJson, guildName: 'Unchained'),
      );
      expect(find.text('Unchained'), findsWidgets);
      expect(menu('Garrosh'), findsNothing);
      expect(find.byTooltip('Azioni staff'), findsNothing);
    });

    testWidgets('un superadmin gestisce anche i raid di gilda', (
      WidgetTester tester,
    ) async {
      await apriDettaglio(
        tester,
        StaffBackend(meJson: staffMeJson, guildName: 'Unchained'),
      );
      expect(menu('Garrosh'), findsOneWidget);
      expect(find.byTooltip('Azioni staff'), findsOneWidget);
    });

    testWidgets('un admin gestisce i raid community', (
      WidgetTester tester,
    ) async {
      await apriDettaglio(tester, StaffBackend(meJson: adminMeJson));
      expect(menu('Garrosh'), findsOneWidget);
    });
  });

  group('elimina raid', () {
    testWidgets('chiede conferma; "Annulla" non cancella nulla', (
      WidgetTester tester,
    ) async {
      final backend = StaffBackend();
      await apriDettaglio(tester, backend);

      await tester.tap(find.byTooltip('Azioni staff'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Elimina raid'));
      await tester.pumpAndSettle();

      expect(find.text('Eliminare il raid?'), findsOneWidget);
      expect(find.textContaining('Non si può annullare'), findsOneWidget);
      await tester.tap(find.text('Annulla'));
      await tester.pumpAndSettle();

      expect(backend.deletes, isEmpty);
      expect(find.text('Eliminare il raid?'), findsNothing);
      expect(find.text('Tank (1/2)'), findsOneWidget, reason: 'resta sul raid');
    });

    testWidgets('confermando, elimina e torna all\'elenco', (
      WidgetTester tester,
    ) async {
      final backend = StaffBackend();
      await apriDettaglio(tester, backend);

      await tester.tap(find.byTooltip('Azioni staff'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Elimina raid'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Elimina'));
      await tester.pumpAndSettle();

      expect(backend.deletes, [raidMcId]);
      expect(find.text('Raid eliminato'), findsOneWidget);
      // Di nuovo sull'elenco.
      expect(find.text('Nuovo raid'), findsOneWidget);
    });
  });
}
