import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wow_looter/app/app.dart';
import 'package:wow_looter/app/router.dart';

void main() {
  testWidgets('dal login si arriva ai raid e si può uscire', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: WowLooterApp()));
    await tester.pumpAndSettle();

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
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const WowLooterApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Provo ad aprire direttamente i raid, senza essere loggato.
    container.read(routerProvider).go(AppRoutes.raids);
    await tester.pumpAndSettle();

    expect(find.text('Accedi con Battle.net'), findsOneWidget);
    expect(find.text('Qui ci saranno i raid'), findsNothing);
  });
}
