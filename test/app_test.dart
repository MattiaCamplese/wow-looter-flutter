import 'package:flutter_test/flutter_test.dart';

import 'package:wow_looter/app/app.dart';

void main() {
  testWidgets('dal login si arriva ai raid e si può uscire', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const WowLooterApp());
    await tester.pumpAndSettle();

    // Parte dalla schermata di login.
    expect(find.text('Accedi con Battle.net'), findsOneWidget);
    expect(find.text('Qui ci saranno i raid'), findsNothing);

    // Tocco sul pulsante: navigazione verso i raid.
    await tester.tap(find.text('Accedi con Battle.net'));
    await tester.pumpAndSettle();
    expect(find.text('Qui ci saranno i raid'), findsOneWidget);

    // Tocco su "Esci": si torna al login.
    await tester.tap(find.byTooltip('Esci'));
    await tester.pumpAndSettle();
    expect(find.text('Accedi con Battle.net'), findsOneWidget);
  });
}
