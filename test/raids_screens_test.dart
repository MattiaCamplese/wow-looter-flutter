import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wow_looter/app/app.dart';
import 'package:wow_looter/core/providers.dart';
import 'package:wow_looter/features/auth/application/bnet_status_provider.dart';
import 'package:wow_looter/features/auth/application/session_controller.dart';

import 'support/raid_fixtures.dart';
import 'support/test_container.dart';

/// Backend finto dei raid. Registra le richieste e risponde con [handler].
class FakeRaidsBackend {
  FakeRaidsBackend(this.handler);

  final Future<http.Response> Function(http.Request request) handler;
  final List<http.Request> requests = <http.Request>[];

  Future<http.Response> handle(http.Request request) {
    requests.add(request);
    return handler(request);
  }
}

/// Risposta standard: l'elenco e il dettaglio del primo raid.
Future<http.Response> risposteNormali(http.Request request) async {
  if (request.url.path == '/api/events') {
    return http.Response(raidListJson, 200);
  }
  if (request.url.path == '/api/events/$raidMcId') {
    return http.Response(raidDetailJson, 200);
  }
  return http.Response('{"message":"Raid non trovato"}', 404);
}

/// Apre l'app con una sessione già salvata e il backend finto. Usa la vera
/// catena: token salvato → `apiClientProvider` → `MockClient`.
Future<ProviderContainer> avviaConRaid(
  WidgetTester tester,
  FakeRaidsBackend backend,
) async {
  // Schermo alto: il dettaglio ha molte righe e non voglio scorrere.
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final container = await makeContainer(
    prefs: <String, Object>{'access_token': 'tok-valido'},
    emptyRaids: false,
    overrides: [
      httpClientProvider.overrideWithValue(MockClient(backend.handle)),
      apiBaseUrlProvider.overrideWithValue('https://backend.test'),
      bnetStatusProvider.overrideWith((ref) async => true),
    ],
  );

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const WowLooterApp(),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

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

    final richiesta = backend.requests.single;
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
    expect(backend.requests, hasLength(1));

    await tester.tap(find.byTooltip('Aggiorna'));
    await tester.pumpAndSettle();

    expect(backend.requests, hasLength(2));
    expect(find.text('Molten Core'), findsOneWidget);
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
