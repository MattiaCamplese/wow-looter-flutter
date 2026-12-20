import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wow_looter/app/app.dart';
import 'package:wow_looter/core/providers.dart';
import 'package:wow_looter/features/auth/application/bnet_status_provider.dart';
import 'package:wow_looter/features/raids/application/raids_providers.dart';

import 'loot_fixtures.dart';
import 'raid_fixtures.dart';
import 'test_container.dart';

/// Backend finto dei raid. Registra le richieste e risponde con [handler].
class FakeRaidsBackend {
  FakeRaidsBackend(this.handler);

  final Future<http.Response> Function(http.Request request) handler;
  final List<http.Request> requests = <http.Request>[];

  Future<http.Response> handle(http.Request request) {
    requests.add(request);
    return handler(request);
  }

  /// Quante richieste con questo metodo e percorso sono arrivate.
  int count(String method, String path) =>
      requests.where((r) => r.method == method && r.url.path == path).length;
}

/// Risposta standard: l'elenco, il dettaglio del primo raid e "chi sono"
/// (un giocatore che non è iscritto a nulla).
Future<http.Response> risposteNormali(http.Request request) async {
  switch (request.url.path) {
    case '/api/events':
      return http.Response(raidListJson, 200);
    case '/api/events/$raidMcId':
      return http.Response(raidDetailJson, 200);
    case '/api/auth/me':
      return http.Response(playerMeJson, 200);
  }
  return http.Response('{"message":"Raid non trovato"}', 404);
}

/// Apre l'app con una sessione già salvata e il backend finto. Usa la vera
/// catena: token salvato → `apiClientProvider` → `MockClient`.
Future<ProviderContainer> avviaConRaid(
  WidgetTester tester,
  FakeRaidsBackend backend, {
  List<Override> overrides = const <Override>[],
  bool loggedIn = true,
  Size size = const Size(800, 2400),
}) async {
  // Di default uno schermo alto: il dettaglio ha molte righe e non voglio
  // scorrere. I test sullo schermo stretto passano la loro misura.
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final container = await makeContainer(
    // Con `loggedIn: false` l'app parte senza sessione (schermata di login).
    prefs: <String, Object>{if (loggedIn) 'access_token': 'tok-valido'},
    emptyRaids: false,
    overrides: [
      httpClientProvider.overrideWithValue(MockClient(backend.handle)),
      apiBaseUrlProvider.overrideWithValue('https://backend.test'),
      bnetStatusProvider.overrideWith((ref) async => true),
      // Catalogo degli oggetti finto e piccolo (non il file vero).
      lootCatalogProvider.overrideWith((ref) async => testLootCatalog()),
      ...overrides,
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
