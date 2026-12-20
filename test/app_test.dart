import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wow_looter/app/app.dart';
import 'package:wow_looter/app/router.dart';
import 'package:wow_looter/app/routes.dart';
import 'package:wow_looter/core/api_client.dart';
import 'package:wow_looter/core/providers.dart';
import 'package:wow_looter/features/auth/application/bnet_status_provider.dart';
import 'package:wow_looter/features/auth/application/session_controller.dart';

import 'support/test_container.dart';

/// Avvia l'app con lo stato del backend deciso dal test, senza rete.
/// `overrideWith` sostituisce il provider reale: ≈ mockare un hook o una query.
/// [aperti] raccoglie gli indirizzi che l'app prova ad aprire nel browser.
Future<ProviderContainer> avviaApp(
  WidgetTester tester, {
  Future<bool> Function()? stato,
  Map<String, Object> prefs = const <String, Object>{},
  List<Uri>? aperti,
  bool attendiFine = true,
}) async {
  final container = await makeContainer(
    prefs: prefs,
    overrides: [
      bnetStatusProvider.overrideWith((ref) => (stato ?? () async => true)()),
      urlOpenerProvider.overrideWithValue((Uri uri) async {
        aperti?.add(uri);
      }),
    ],
  );

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const WowLooterApp(),
    ),
  );
  // `pumpAndSettle` aspetta che non ci siano più animazioni; con lo spinner
  // di caricamento non finirebbe mai, quindi lì basta un solo frame.
  if (attendiFine) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return container;
}

void main() {
  testWidgets('il pulsante apre il login Battle.net e al ritorno si entra', (
    WidgetTester tester,
  ) async {
    final aperti = <Uri>[];
    final container = await avviaApp(tester, aperti: aperti);

    // Parte dalla schermata di login.
    expect(find.text('Accedi con Battle.net'), findsOneWidget);
    expect(
      find.text('Nessun raid in programma nei prossimi 90 giorni'),
      findsNothing,
    );

    // Il tocco apre l'indirizzo di login del backend, con l'origine di
    // ritorno. La sessione resta chiusa: l'accesso avviene fuori dall'app.
    await tester.tap(find.text('Accedi con Battle.net'));
    await tester.pumpAndSettle();
    expect(aperti, hasLength(1));
    expect(aperti.single.path, '/api/auth/bnet/login');
    expect(aperti.single.queryParameters['return'], Uri.base.origin);
    expect(container.read(sessionProvider), isNull);
    expect(
      find.text('Nessun raid in programma nei prossimi 90 giorni'),
      findsNothing,
    );

    // Al ritorno da Blizzard main() apre la sessione: simulo quel passaggio.
    container.read(sessionProvider.notifier).signIn('token-di-prova');
    await tester.pumpAndSettle();
    expect(
      find.text('Nessun raid in programma nei prossimi 90 giorni'),
      findsOneWidget,
    );

    // Tocco su "Esci": la sessione si chiude e si torna al login.
    await tester.tap(find.byTooltip('Esci'));
    await tester.pumpAndSettle();
    expect(find.text('Accedi con Battle.net'), findsOneWidget);
  });

  testWidgets('con un token già salvato l\'app si apre sui raid', (
    WidgetTester tester,
  ) async {
    await avviaApp(tester, prefs: <String, Object>{'access_token': 'salvato'});

    expect(
      find.text('Nessun raid in programma nei prossimi 90 giorni'),
      findsOneWidget,
    );
    expect(find.text('Accedi con Battle.net'), findsNothing);
  });

  testWidgets('senza sessione /raids rimanda al login', (
    WidgetTester tester,
  ) async {
    final container = await avviaApp(tester);

    // Provo ad aprire direttamente i raid, senza essere loggato.
    container.read(routerProvider).go(AppRoutes.raids);
    await tester.pumpAndSettle();

    expect(find.text('Accedi con Battle.net'), findsOneWidget);
    expect(
      find.text('Nessun raid in programma nei prossimi 90 giorni'),
      findsNothing,
    );
  });

  testWidgets('la pagina di ritorno porta ai raid se la sessione c\'è', (
    WidgetTester tester,
  ) async {
    final container = await avviaApp(tester);
    container.read(sessionProvider.notifier).signIn('token-di-prova');
    await tester.pumpAndSettle();

    container.read(routerProvider).go(AppRoutes.bnetCallback);
    await tester.pumpAndSettle();

    expect(
      find.text('Nessun raid in programma nei prossimi 90 giorni'),
      findsOneWidget,
    );
  });

  testWidgets(
    'la pagina di ritorno senza sessione (ticket, errore) va al login',
    (WidgetTester tester) async {
      final container = await avviaApp(tester);

      container.read(routerProvider).go(AppRoutes.bnetCallback);
      await tester.pumpAndSettle();

      expect(find.text('Accedi con Battle.net'), findsOneWidget);
    },
  );

  testWidgets('mentre il backend risponde si vede il caricamento', (
    WidgetTester tester,
  ) async {
    // Un Future che si completa solo dopo 30 secondi = richiesta in corso.
    await avviaApp(
      tester,
      attendiFine: false,
      stato: () =>
          Future<bool>.delayed(const Duration(seconds: 30), () => true),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Accedi con Battle.net'), findsNothing);

    // Quando la risposta arriva, lo spinner lascia il posto al pulsante.
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(find.text('Accedi con Battle.net'), findsOneWidget);
  });

  testWidgets('se il backend non risponde si vede l\'errore e "Riprova"', (
    WidgetTester tester,
  ) async {
    var tentativi = 0;
    await avviaApp(
      tester,
      stato: () async {
        tentativi++;
        if (tentativi == 1) {
          throw const ApiException('Backend non raggiungibile');
        }
        return true;
      },
    );

    expect(find.text('Backend non raggiungibile'), findsOneWidget);
    expect(find.text('Accedi con Battle.net'), findsNothing);

    // Riprova: la seconda chiamata riesce e compare il pulsante.
    await tester.tap(find.text('Riprova'));
    await tester.pumpAndSettle();
    expect(find.text('Accedi con Battle.net'), findsOneWidget);
  });

  testWidgets('se il login Battle.net è spento lo dice', (
    WidgetTester tester,
  ) async {
    await avviaApp(tester, stato: () async => false);

    expect(find.textContaining('non è attivo'), findsOneWidget);
    expect(find.text('Accedi con Battle.net'), findsNothing);
  });
}
