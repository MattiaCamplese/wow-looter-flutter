import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wow_looter/core/widgets/app_card.dart';
import 'package:wow_looter/features/raids/presentation/raid_card.dart';

import 'loot_test.dart' show LootBackend;
import 'narrow_screen_test.dart' show conTesto;
import 'support/raids_app.dart';

/// Da 900 px di larghezza le schermate passano a due colonne. Come per lo
/// schermo stretto, ogni test apre la schermata: un overflow farebbe fallire
/// il test da solo.
void main() {
  for (final Size size in const <Size>[Size(1280, 900), Size(1920, 1080)]) {
    group('schermo di ${size.width.toInt()} px', () {
      testWidgets('elenco dei raid: schede affiancate', (tester) async {
        await conTesto(tester);
        await avviaConRaid(
          tester,
          FakeRaidsBackend(risposteNormali),
          size: size,
        );

        final Offset prima = tester.getTopLeft(
          find.widgetWithText(RaidCard, 'Molten Core'),
        );
        final Offset seconda = tester.getTopLeft(
          find.widgetWithText(RaidCard, "Onyxia's Lair"),
        );
        expect(seconda.dy, prima.dy, reason: 'stessa riga');
        expect(seconda.dx, greaterThan(prima.dx + 200), reason: 'a destra');
      });

      testWidgets('dettaglio: dati a sinistra, roster a destra', (
        tester,
      ) async {
        await conTesto(tester);
        await avviaConRaid(
          tester,
          LootBackend(signupStatus: 'accepted', mine: [101, 102]),
          size: size,
        );
        await tester.tap(find.text('Molten Core'));
        await tester.pumpAndSettle();

        final Offset iscrizione = tester.getTopLeft(
          find.text('La tua iscrizione'),
        );
        final Offset loot = tester.getTopLeft(find.text('Il tuo loot'));
        final Offset tank = tester.getTopLeft(find.textContaining('Tank ('));

        expect(loot.dx, iscrizione.dx, reason: 'stessa colonna');
        double larghezza(String titolo) => tester
            .getSize(
              find.ancestor(
                of: find.text(titolo),
                matching: find.byType(AppCard),
              ),
            )
            .width;
        expect(
          larghezza('Il tuo loot'),
          larghezza('La tua iscrizione'),
          reason: 'le card della colonna hanno la stessa larghezza',
        );
        expect(loot.dy, greaterThan(iscrizione.dy), reason: 'sotto');
        expect(tank.dx, greaterThan(iscrizione.dx + 300), reason: 'a destra');
      });
    });
  }

  testWidgets('a 800 px restano una colonna sola', (tester) async {
    await conTesto(tester);
    await avviaConRaid(
      tester,
      FakeRaidsBackend(risposteNormali),
      size: const Size(800, 900),
    );

    final Offset prima = tester.getTopLeft(
      find.widgetWithText(RaidCard, 'Molten Core'),
    );
    final Offset seconda = tester.getTopLeft(
      find.widgetWithText(RaidCard, "Onyxia's Lair"),
    );
    expect(seconda.dx, prima.dx, reason: 'incolonnate');
    expect(seconda.dy, greaterThan(prima.dy));
  });
}
