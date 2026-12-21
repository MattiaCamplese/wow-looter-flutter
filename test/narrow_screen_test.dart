import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wow_looter/features/raids/application/raids_providers.dart';

// Si riusano i backend finti degli altri test (solo quelli, non i loro test).
import 'bnet_setup_test.dart' show FakeBackend, avviaSuRitorno;
import 'loot_test.dart' show LootBackend;
import 'staff_test.dart' show StaffBackend;
import 'support/raids_app.dart';

/// Un telefono è largo da 320 (i più piccoli) a 412 px circa.
const List<double> larghezze = <double>[320, 360, 412];

/// Ogni test controlla che la schermata si disegni **senza overflow**: in
/// Flutter, quando un widget non ci sta, solleva un errore (la "striscia
/// gialla e nera") e il test fallisce da solo. Qui non servono `expect` per
/// l'overflow: basta che la schermata si apra.
///
/// Il font dei test è quadrato e molto più largo di Nunito Sans: riduco la
/// scala del testo a 0.6 per avvicinarmi alle larghezze vere ed evitare falsi
/// allarmi. È un controllo, non una misura.
Future<void> conTesto(WidgetTester tester) async {
  tester.platformDispatcher.textScaleFactorTestValue = 0.6;
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

/// Passa alla scheda "Loot" del dettaglio (sul telefono è separata dal roster).
Future<void> apriSchedaLoot(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(SegmentedButton<DetailTab>),
      matching: find.text('Loot'),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final double w in larghezze) {
    final size = Size(w, 800);

    group('schermo di ${w.toInt()} px', () {
      testWidgets('accesso giocatore e accesso staff', (tester) async {
        await conTesto(tester);
        await avviaConRaid(tester, StaffBackend(), loggedIn: false, size: size);
        expect(find.text('Accedi con Battle.net'), findsOneWidget);

        await tester.tap(find.text('Accesso staff'));
        await tester.pumpAndSettle();
        expect(find.text('Accedi'), findsOneWidget);
      });

      testWidgets('scelta del personaggio al primo accesso', (tester) async {
        await conTesto(tester);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await avviaSuRitorno(tester, FakeBackend());
        expect(find.text('Continua'), findsOneWidget);
      });

      testWidgets('elenco dei raid', (tester) async {
        await conTesto(tester);
        await avviaConRaid(
          tester,
          FakeRaidsBackend(risposteNormali),
          size: size,
        );
        expect(find.text('Prossimi raid'), findsOneWidget);
        expect(find.text('Molten Core'), findsOneWidget);
      });

      testWidgets('dettaglio del raid per un giocatore', (tester) async {
        await conTesto(tester);
        await avviaConRaid(
          tester,
          LootBackend(signupStatus: 'accepted', mine: [101, 102]),
          size: size,
        );
        await tester.tap(find.text('Molten Core'));
        await tester.pumpAndSettle();
        expect(find.text('La tua iscrizione'), findsOneWidget);
        await apriSchedaLoot(tester);
        expect(find.text('Il tuo loot'), findsOneWidget);
      });

      testWidgets('scelta degli oggetti', (tester) async {
        await conTesto(tester);
        await avviaConRaid(
          tester,
          LootBackend(signupStatus: 'accepted', mine: [101]),
          size: size,
        );
        await tester.tap(find.text('Molten Core'));
        await tester.pumpAndSettle();
        await apriSchedaLoot(tester);
        // Trascino col dito verso l'alto, come farebbe chi usa l'app: il
        // pulsante sta sotto la piega dello schermo.
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Modifica'));
        await tester.pumpAndSettle();
        expect(find.text('Scegli il loot'), findsOneWidget);
        await tester.tap(find.text('Lucifron'));
        await tester.pumpAndSettle();
        expect(find.text('Spada di Prova'), findsOneWidget);
      });

      testWidgets('dettaglio con i menu dello staff', (tester) async {
        await conTesto(tester);
        await avviaConRaid(tester, StaffBackend(), size: size);
        await tester.tap(find.text('Molten Core'));
        await tester.pumpAndSettle();
        // La riga di Garrosh sta in fondo al roster: una `ListView` costruisce
        // solo ciò che è vicino allo schermo, quindi prima si scorre fin lì.
        await tester.scrollUntilVisible(
          find.byTooltip('Gestisci Garrosh'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byTooltip('Gestisci Garrosh'), findsOneWidget);
        expect(find.byTooltip('Azioni staff'), findsOneWidget);
      });

      testWidgets('modulo per creare un raid', (tester) async {
        await conTesto(tester);
        await avviaConRaid(tester, StaffBackend(), size: size);
        await tester.tap(find.text('Nuovo raid'));
        await tester.pumpAndSettle();
        expect(find.text('Crea il raid'), findsOneWidget);
      });
    });
  }
}
