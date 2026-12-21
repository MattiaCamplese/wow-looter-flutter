import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'package:wow_looter/features/auth/application/session_controller.dart';
import 'package:wow_looter/features/auth/domain/current_user.dart';

import 'support/raid_fixtures.dart';
import 'support/raids_app.dart';

/// "Chi sono" per l'ospite della demo: un giocatore con `"demo": true`.
const String demoMeJson =
    '{"kind":"player","id":"demo-1","name":"Visitatore","classId":"mage",'
    '"specId":"frost","guild":null,"demo":true}';

const String demoOffJson = '{"message":"Accesso demo non disponibile"}';

const String bottoneDemo = 'Entra come ospite (sola lettura)';

CurrentUser utente(String json) =>
    CurrentUser.fromJson(jsonDecode(json) as Map<String, dynamic>);

/// Backend finto: alla demo risponde con [demoStatus], al resto come sempre.
FakeRaidsBackend backendDemo({int demoStatus = 200}) {
  return FakeRaidsBackend((http.Request request) async {
    switch (request.url.path) {
      case '/api/auth/demo':
        if (demoStatus != 200) return http.Response(demoOffJson, demoStatus);
        return http.Response('{"accessToken":"jwt-demo","user":{}}', 200);
      case '/api/auth/me':
        return http.Response(demoMeJson, 200);
      case '/api/events':
        return http.Response(raidListJson, 200);
      case '/api/events/$raidMcId':
        return http.Response(raidDetailJson, 200);
    }
    return http.Response('{"message":"Raid non trovato"}', 404);
  });
}

void main() {
  test('CurrentUser legge "demo": true; senza il campo vale false', () {
    expect(utente(demoMeJson).isDemo, isTrue);
    expect(utente(playerMeJson).isDemo, isFalse);
  });

  testWidgets('l\'ospite entra e vede raid e dettaglio, senza pulsanti', (
    WidgetTester tester,
  ) async {
    final backend = backendDemo();
    final container = await avviaConRaid(tester, backend, loggedIn: false);

    await tester.tap(find.text(bottoneDemo));
    await tester.pumpAndSettle();

    expect(backend.count('POST', '/api/auth/demo'), 1);
    expect(container.read(sessionProvider)?.accessToken, 'jwt-demo');
    expect(find.text('Molten Core'), findsOneWidget);

    await tester.tap(find.text('Molten Core'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Sei entrato come ospite'), findsOneWidget);
    // Nessuna azione che il backend rifiuterebbe.
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('Il tuo loot'), findsNothing);
  });

  testWidgets('demo spenta sul server: errore visibile, si resta al login', (
    WidgetTester tester,
  ) async {
    final backend = backendDemo(demoStatus: 404);
    final container = await avviaConRaid(tester, backend, loggedIn: false);

    await tester.tap(find.text(bottoneDemo));
    await tester.pumpAndSettle();

    expect(find.text('Accesso demo non disponibile'), findsOneWidget);
    expect(container.read(sessionProvider), isNull);

    // Il pulsante torna attivo: un secondo tocco riprova.
    await tester.tap(find.text(bottoneDemo));
    await tester.pumpAndSettle();
    expect(backend.count('POST', '/api/auth/demo'), 2);
  });
}
