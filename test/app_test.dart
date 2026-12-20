import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wow_looter/app/app.dart';
import 'package:wow_looter/app/router.dart';
import 'package:wow_looter/core/api_client.dart';
import 'package:wow_looter/features/auth/application/bnet_status_provider.dart';

/// Avvia l'app con lo stato del backend deciso dal test, senza rete.
/// `overrideWith` sostituisce il provider reale: ≈ mockare un hook o una query.
Future<ProviderContainer> avviaApp(
  WidgetTester tester, {
  required Future<bool> Function() stato,
}) async {
  final container = ProviderContainer(
    overrides: [bnetStatusProvider.overrideWith((ref) => stato())],
  );
  addTearDown(container.dispose);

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
  testWidgets('dal login si arriva ai raid e si può uscire', (
    WidgetTester tester,
  ) async {
    await avviaApp(tester, stato: () async => true);

    // Parte dalla schermata di login.
    expect(find.text('Accedi con Battle.net'), findsOneWidget);
    expect(find.text('Qui ci saranno i raid'), findsNothing);

    // Tocco sul pulsante: si apre la sessione e il router porta ai raid.
    await tester.tap(find.text('Accedi con Battle.net'));
    await tester.pumpAndSettle();
    expect(find.text('Qui ci saranno i raid'), findsOneWidget);

    // Tocco su "Esci": la sessione si chiude e si torna al login.
    await tester.tap(find.byTooltip('Esci'));
    await tester.pumpAndSettle();
    expect(find.text('Accedi con Battle.net'), findsOneWidget);
  });

  testWidgets('senza sessione /raids rimanda al login', (
    WidgetTester tester,
  ) async {
    final container = await avviaApp(tester, stato: () async => true);

    // Provo ad aprire direttamente i raid, senza essere loggato.
    container.read(routerProvider).go(AppRoutes.raids);
    await tester.pumpAndSettle();

    expect(find.text('Accedi con Battle.net'), findsOneWidget);
    expect(find.text('Qui ci saranno i raid'), findsNothing);
  });

  testWidgets('mentre il backend risponde si vede il caricamento', (
    WidgetTester tester,
  ) async {
    // Un Future mai completato = richiesta ancora in corso.
    final container = ProviderContainer(
      overrides: [
        bnetStatusProvider.overrideWith(
          (ref) =>
              Future<bool>.delayed(const Duration(seconds: 30), () => true),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const WowLooterApp(),
      ),
    );
    await tester.pump(); // un frame, senza aspettare la fine

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Accedi con Battle.net'), findsNothing);

    // Faccio scadere il timer per chiudere pulito il test.
    await tester.pump(const Duration(seconds: 31));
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
