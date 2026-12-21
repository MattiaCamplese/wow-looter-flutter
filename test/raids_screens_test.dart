import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wow_looter/features/auth/application/session_controller.dart';
import 'package:wow_looter/features/raids/application/raids_providers.dart';

import 'support/raid_fixtures.dart';
import 'support/raids_app.dart';

void main() {
  testWidgets('l\'elenco mostra i raid con posti, stato e iscrizione', (
    WidgetTester tester,
  ) async {
    final backend = FakeRaidsBackend(risposteNormali);
    await avviaConRaid(tester, backend);

    // Primo raid: community, con la mia iscrizione accettata.
    expect(find.text('Molten Core'), findsOneWidget);
    expect(find.text('sab 26 dic 2026 · 21:00'), findsOneWidget);
    expect(find.text('MC clear'), findsOneWidget);
    expect(find.text('Community'), findsOneWidget);
    expect(find.text('Tank 1/2'), findsOneWidget);
    expect(find.text('Healer 3/7'), findsOneWidget);
    expect(find.text('DPS 10/31'), findsOneWidget);
    expect(find.text('Tu: Accettato'), findsOneWidget);

    // Secondo raid: di gilda, chiuso, senza iscrizione mia.
    expect(find.text("Onyxia's Lair"), findsOneWidget);
    expect(find.text('Unchained'), findsOneWidget);
    expect(find.text('Chiuso'), findsOneWidget);
    expect(find.textContaining('Tu:'), findsOneWidget);
  });

  testWidgets('la richiesta porta il token e l\'intervallo di date', (
    WidgetTester tester,
  ) async {
    final backend = FakeRaidsBackend(risposteNormali);
    await avviaConRaid(tester, backend);

    final richiesta = backend.requests.firstWhere(
      (r) => r.url.path == '/api/events',
    );
    expect(richiesta.headers['Authorization'], 'Bearer tok-valido');
    expect(
      richiesta.url.queryParameters['from'],
      matches(r'^\d{4}-\d{2}-\d{2}$'),
    );
    expect(
      richiesta.url.queryParameters['to'],
      matches(r'^\d{4}-\d{2}-\d{2}$'),
    );
  });

  testWidgets('senza raid compare il messaggio', (WidgetTester tester) async {
    final backend = FakeRaidsBackend((_) async => http.Response('[]', 200));
    await avviaConRaid(tester, backend);

    expect(
      find.text('Nessun raid in programma nei prossimi 90 giorni'),
      findsOneWidget,
    );
  });

  testWidgets('errore del server: messaggio e "Riprova"', (
    WidgetTester tester,
  ) async {
    var chiamate = 0;
    final backend = FakeRaidsBackend((request) async {
      chiamate++;
      if (chiamate == 1) return http.Response('boom', 500);
      return http.Response(raidListJson, 200);
    });
    await avviaConRaid(tester, backend);

    expect(find.text('Errore del server (500)'), findsOneWidget);
    expect(find.text('Molten Core'), findsNothing);

    await tester.tap(find.text('Riprova'));
    await tester.pumpAndSettle();
    expect(find.text('Molten Core'), findsOneWidget);
  });

  testWidgets('"Aggiorna" rilegge i raid', (WidgetTester tester) async {
    final backend = FakeRaidsBackend(risposteNormali);
    await avviaConRaid(tester, backend);
    expect(backend.count('GET', '/api/events'), 1);

    await tester.tap(find.byTooltip('Aggiorna'));
    await tester.pumpAndSettle();

    expect(backend.count('GET', '/api/events'), 2);
    expect(find.text('Molten Core'), findsOneWidget);
  });

  testWidgets('dettaglio sul telefono: interruttore Roster / Loot', (
    WidgetTester tester,
  ) async {
    final backend = FakeRaidsBackend(risposteNormali);
    await avviaConRaid(tester, backend);
    await tester.tap(find.text('Molten Core'));
    await tester.pumpAndSettle();

    // All'inizio c'è il roster, e il pannello del loot non si vede.
    expect(find.text('Tank (1/2)'), findsOneWidget);
    expect(find.text('Il tuo loot'), findsNothing);

    final Finder interruttore = find.byType(SegmentedButton<DetailTab>);
    await tester.tap(
      find.descendant(of: interruttore, matching: find.text('Loot')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Il tuo loot'), findsOneWidget);
    expect(find.text('Tank (1/2)'), findsNothing);

    await tester.tap(
      find.descendant(of: interruttore, matching: find.text('Roster')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tank (1/2)'), findsOneWidget);
  });

  testWidgets('tirando l\'elenco verso il basso i raid si rileggono', (
    WidgetTester tester,
  ) async {
    final backend = FakeRaidsBackend(risposteNormali);
    // Schermo da 800 px: il gesto parte oltre una soglia pari a un quarto
    // dell'altezza, e con lo schermo alto di default (2400) 300 px non
    // basterebbero.
    await avviaConRaid(tester, backend, size: const Size(800, 800));
    expect(backend.count('GET', '/api/events'), 1);

    // `drag` verso il basso = il dito che tira la lista. Con due raid l'elenco
    // non scorre: regge solo perché è sempre scorrevole.
    await tester.drag(find.byType(ListView), const Offset(0, 300));
    await tester.pumpAndSettle();

    expect(backend.count('GET', '/api/events'), 2);
    expect(find.text('Molten Core'), findsOneWidget);
  });

  testWidgets('tirando il dettaglio verso il basso il raid si rilegge', (
    WidgetTester tester,
  ) async {
    final backend = FakeRaidsBackend(risposteNormali);
    await avviaConRaid(tester, backend, size: const Size(800, 800));
    await tester.tap(find.text('Molten Core'));
    await tester.pumpAndSettle();
    expect(backend.count('GET', '/api/events/$raidMcId'), 1);

    await tester.drag(find.byType(ListView), const Offset(0, 300));
    await tester.pumpAndSettle();

    expect(backend.count('GET', '/api/events/$raidMcId'), 2);
    expect(find.text('Thrall'), findsOneWidget);
  });

  testWidgets(
    'token scaduto (401): la sessione si chiude e si torna al login',
    (WidgetTester tester) async {
      final backend = FakeRaidsBackend(
        (_) async =>
            http.Response('{"message":"Token mancante o non valido"}', 401),
      );
      final container = await avviaConRaid(tester, backend);

      expect(container.read(sessionProvider), isNull);
      expect(find.text('Accedi con Battle.net'), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).getString('access_token'),
        isNull,
        reason: 'il token scaduto non deve restare salvato',
      );
    },
  );

  testWidgets(
    'tocco su un raid: dettaglio con il roster, poi si torna indietro',
    (WidgetTester tester) async {
      final backend = FakeRaidsBackend(risposteNormali);
      await avviaConRaid(tester, backend);

      await tester.tap(find.text('Molten Core'));
      await tester.pumpAndSettle();

      // Intestazione.
      expect(find.text('Portare le pozioni'), findsOneWidget);
      expect(find.text('Raid leader: admin'), findsOneWidget);
      // Roster per ruolo, con classe e spec.
      expect(find.text('Tank (1/2)'), findsOneWidget);
      expect(find.text('Thrall'), findsOneWidget);
      expect(find.text('Sciamano · Elementale'), findsOneWidget);
      expect(find.text('Healer (1/7)'), findsOneWidget);
      expect(find.text('Anduin'), findsOneWidget);
      expect(find.text('DPS (1/31)'), findsOneWidget);
      expect(find.text('Jaina'), findsOneWidget);
      // Chi non è accettato sta a parte, con lo stato.
      expect(find.text('Altre iscrizioni (2)'), findsOneWidget);
      expect(find.text('Garrosh'), findsOneWidget);
      expect(find.text('In attesa'), findsOneWidget);
      expect(find.text('Sylvanas'), findsOneWidget);
      expect(find.text('Sconosciuto'), findsOneWidget);

      // Indietro: l'elenco è ancora lì.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Tank 1/2'), findsOneWidget);
    },
  );

  testWidgets('raid inesistente: errore del backend e "Riprova"', (
    WidgetTester tester,
  ) async {
    final backend = FakeRaidsBackend((request) async {
      if (request.url.path == '/api/events') {
        return http.Response(raidListJson, 200);
      }
      return http.Response('{"message":"Raid non trovato"}', 404);
    });
    await avviaConRaid(tester, backend);

    await tester.tap(find.text('Molten Core'));
    await tester.pumpAndSettle();

    expect(find.text('Raid non trovato'), findsOneWidget);
    expect(find.text('Riprova'), findsOneWidget);
  });
}
