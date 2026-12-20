import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wow_looter/app/app.dart';
import 'package:wow_looter/app/router.dart';
import 'package:wow_looter/app/routes.dart';
import 'package:wow_looter/core/api_client.dart';
import 'package:wow_looter/core/providers.dart';
import 'package:wow_looter/features/auth/application/bnet_status_provider.dart';
import 'package:wow_looter/features/auth/application/pending_bnet_callback.dart';
import 'package:wow_looter/features/auth/application/session_controller.dart';
import 'package:wow_looter/features/auth/domain/bnet_callback.dart';

import 'support/test_container.dart';

/// Backend finto del primo accesso. Registra in [complete] il corpo di ogni
/// chiamata a `complete` (l'unica che scrive) e risponde come decide il test.
class FakeBackend {
  FakeBackend({
    this.characters = _due,
    this.charactersStatus = 200,
    this.completeStatus = 201,
    this.completeBody = '{"accessToken":"jwt-nuovo","user":{}}',
  });

  static const String _due =
      '{"battletag":"Mattia#1234","available":true,"characters":['
      '{"name":"Thrall","realm":"Pyrewood","classId":"shaman","specId":null,"level":60},'
      '{"name":"Jaina","realm":"Pyrewood","classId":"mage","specId":null,"level":58}]}';

  final String characters;
  final int charactersStatus;
  final int completeStatus;
  final String completeBody;

  /// Corpi JSON ricevuti da `complete`.
  final List<Map<String, dynamic>> complete = <Map<String, dynamic>>[];

  Future<http.Response> handle(http.Request request) async {
    switch (request.url.path) {
      case '/api/auth/bnet/characters':
        return http.Response(characters, charactersStatus);
      case '/api/auth/bnet/complete':
        complete.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(completeBody, completeStatus);
      default:
        return http.Response('{"message":"non previsto"}', 404);
    }
  }
}

/// Apre l'app già sulla pagina di ritorno di Battle.net, con [pending] in
/// sospeso e il backend finto al posto della rete.
Future<ProviderContainer> avviaSuRitorno(
  WidgetTester tester,
  FakeBackend backend, {
  BnetCallback pending = const BnetTicket('t1', battletag: 'Mattia#1234'),
}) async {
  final container = await makeContainer(
    overrides: [
      apiClientProvider.overrideWithValue(
        ApiClient(
          httpClient: MockClient(backend.handle),
          baseUrl: 'https://backend.test',
        ),
      ),
      bnetStatusProvider.overrideWith((ref) async => true),
    ],
  );
  container.read(pendingBnetCallbackProvider.notifier).set(pending);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const WowLooterApp(),
    ),
  );
  await tester.pumpAndSettle();

  // In un browser vero l'app si aprirebbe già su questo indirizzo.
  container.read(routerProvider).go(AppRoutes.bnetCallback);
  await tester.pumpAndSettle();
  return container;
}

/// Il pulsante "Continua" è abilitato?
bool continuaAbilitato(WidgetTester tester) {
  final button = tester.widget<FilledButton>(
    find.widgetWithText(FilledButton, 'Continua'),
  );
  return button.onPressed != null;
}

void main() {
  testWidgets('con i personaggi di Blizzard: scelgo, invio e entro', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend();
    final container = await avviaSuRitorno(tester, backend);

    expect(find.text('Ciao Mattia#1234'), findsOneWidget);
    expect(find.text('Thrall'), findsOneWidget);
    expect(find.text('Jaina'), findsOneWidget);
    expect(find.textContaining('Mago · Pyrewood'), findsOneWidget);

    // Finché non scelgo un personaggio non posso continuare.
    expect(continuaAbilitato(tester), isFalse);

    await tester.tap(find.text('Jaina'));
    await tester.pumpAndSettle();
    expect(continuaAbilitato(tester), isTrue);
    expect(backend.complete, isEmpty, reason: 'nulla è stato ancora inviato');

    await tester.tap(find.text('Continua'));
    await tester.pumpAndSettle();

    // Inviato esattamente ciò che ho scelto, con la prima spec della classe.
    expect(backend.complete, [
      {'ticket': 't1', 'name': 'Jaina', 'classId': 'mage', 'specId': 'arcane'},
    ]);
    // Sessione aperta con il token ricevuto, salvato nel browser.
    expect(container.read(sessionProvider)?.accessToken, 'jwt-nuovo');
    expect(
      (await SharedPreferences.getInstance()).getString('access_token'),
      'jwt-nuovo',
    );
    expect(container.read(pendingBnetCallbackProvider), isNull);
    expect(
      find.text('Nessun raid in programma nei prossimi 90 giorni'),
      findsOneWidget,
    );
  });

  testWidgets('con un solo personaggio è già scelto', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend(
      characters:
          '{"battletag":"M#1","available":true,"characters":['
          '{"name":"Thrall","realm":"Pyrewood","classId":"shaman","specId":null,"level":60}]}',
    );
    await avviaSuRitorno(tester, backend);

    expect(continuaAbilitato(tester), isTrue);

    await tester.tap(find.text('Continua'));
    await tester.pumpAndSettle();

    expect(backend.complete.single['name'], 'Thrall');
    expect(backend.complete.single['classId'], 'shaman');
    expect(backend.complete.single['specId'], 'elemental');
  });

  testWidgets('le classi che non esistono in Classic non sono proposte', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend(
      characters:
          '{"battletag":"M#1","available":true,"characters":['
          '{"name":"Arthas","realm":"R","classId":"deathknight","specId":null,"level":80},'
          '{"name":"Jaina","realm":"R","classId":"mage","specId":null,"level":58}]}',
    );
    await avviaSuRitorno(tester, backend);

    expect(find.text('Arthas'), findsNothing);
    expect(find.text('Jaina'), findsOneWidget);
  });

  testWidgets('senza personaggi da Blizzard: inserimento manuale', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend(
      characters: '{"battletag":"M#1","available":false,"characters":[]}',
    );
    await avviaSuRitorno(tester, backend);

    expect(find.text('Nome del personaggio'), findsOneWidget);
    expect(continuaAbilitato(tester), isFalse);

    // Troppo corto o con caratteri non validi: resta disabilitato.
    await tester.enterText(find.byType(TextField).first, 'A');
    await tester.pump();
    expect(continuaAbilitato(tester), isFalse);
    await tester.enterText(find.byType(TextField).first, 'Ar7has');
    await tester.pump();
    expect(continuaAbilitato(tester), isFalse);

    await tester.enterText(find.byType(TextField).first, 'Arthas');
    await tester.pump();
    expect(continuaAbilitato(tester), isTrue);

    await tester.tap(find.text('Continua'));
    await tester.pumpAndSettle();

    // Classe e spec di partenza: Guerriero, Armi.
    expect(backend.complete, [
      {
        'ticket': 't1',
        'name': 'Arthas',
        'classId': 'warrior',
        'specId': 'arms',
      },
    ]);
  });

  testWidgets(
    'se il backend rifiuta (409) l\'errore si vede e si può riprovare',
    (WidgetTester tester) async {
      final backend = FakeBackend(
        completeStatus: 409,
        completeBody:
            '{"message":"Il nome Jaina è già in uso da un altro personaggio"}',
      );
      final container = await avviaSuRitorno(tester, backend);

      await tester.tap(find.text('Jaina'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continua'));
      await tester.pumpAndSettle();

      expect(
        find.text('Il nome Jaina è già in uso da un altro personaggio'),
        findsOneWidget,
      );
      expect(container.read(sessionProvider), isNull);
      expect(continuaAbilitato(tester), isTrue, reason: 'si può riprovare');
    },
  );

  testWidgets('ticket scaduto: errore e ritorno al login', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend(
      charactersStatus: 401,
      characters: '{"message":"Sessione Battle.net scaduta, riprova"}',
    );
    await avviaSuRitorno(tester, backend);

    expect(find.text('Sessione Battle.net scaduta, riprova'), findsOneWidget);

    await tester.tap(find.text('Torna al login'));
    await tester.pumpAndSettle();
    expect(find.text('Accedi con Battle.net'), findsOneWidget);
  });

  testWidgets('"Annulla" abbandona la scelta e torna al login', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend();
    final container = await avviaSuRitorno(tester, backend);

    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();

    expect(find.text('Accedi con Battle.net'), findsOneWidget);
    expect(container.read(pendingBnetCallbackProvider), isNull);
    expect(backend.complete, isEmpty);
  });

  testWidgets('errore di Battle.net: messaggio e "Torna al login"', (
    WidgetTester tester,
  ) async {
    final backend = FakeBackend();
    await avviaSuRitorno(
      tester,
      backend,
      pending: const BnetFailure('Battle.net: access_denied'),
    );

    expect(find.text('Accesso con Battle.net non riuscito'), findsOneWidget);
    expect(find.text('Battle.net: access_denied'), findsOneWidget);

    await tester.tap(find.text('Torna al login'));
    await tester.pumpAndSettle();
    expect(find.text('Accedi con Battle.net'), findsOneWidget);
  });
}
