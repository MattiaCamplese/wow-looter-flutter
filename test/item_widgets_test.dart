import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wow_looter/app/theme/app_colors.dart';
import 'package:wow_looter/features/raids/domain/loot_catalog.dart';
import 'package:wow_looter/features/raids/presentation/item_widgets.dart';
import 'package:wow_looter/features/raids/presentation/wow_images.dart';

import 'support/loot_fixtures.dart';

/// Monta [child] in un'app minima con il tema vero.
Widget _app(Widget child) => ProviderScope(
  // Niente rete: le icone restano segnaposto.
  overrides: [wowImagesOnlineProvider.overrideWithValue(false)],
  child: MaterialApp(
    theme: ThemeData(
      extensions: const <ThemeExtension<dynamic>>[AppColors.lichKing],
    ),
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  group('LootItem: icona e tooltip', () {
    test('legge icona, item level, drop e righe con il loro stile', () {
      final LootItem spada = testLootCatalog().item(101)!;

      expect(spada.icon, 'inv_sword_01');
      expect(spada.itemLevel, 66);
      expect(spada.dropChance, closeTo(0.1878, 1e-9));
      expect(spada.tooltip.map((l) => l.text), [
        'Item Level 66',
        'Main Hand',
        'Sword',
        '+10 Strength',
        "Equip: Aumenta la potenza d'attacco di 20.",
        'Pezzo del set',
      ]);
      expect(spada.tooltip.map((l) => l.style), [
        'Misc',
        null,
        'alignRight',
        null,
        'Uncommon',
        'indent',
      ]);
    });

    test('un oggetto senza icona né tooltip si legge lo stesso', () {
      final LootItem anello = testLootCatalog().item(102)!;

      expect(anello.icon, isNull);
      expect(anello.dropChance, isNull);
      expect(anello.tooltip, isEmpty);
    });
  });

  group('GameTooltip', () {
    testWidgets('mostra nome, righe e probabilità di drop', (tester) async {
      final LootItem spada = testLootCatalog().item(101)!;
      await tester.pumpWidget(_app(GameTooltip(item: spada)));

      expect(find.text('Spada di Prova'), findsOneWidget);
      expect(find.text('+10 Strength'), findsOneWidget);
      expect(find.text('Probabilità di drop: 18,8%'), findsOneWidget);
    });

    testWidgets('il nome è nel colore della qualità, le righe nel loro', (
      tester,
    ) async {
      final LootItem spada = testLootCatalog().item(101)!;
      await tester.pumpWidget(_app(GameTooltip(item: spada)));

      Color? colorOf(String text) =>
          tester.widget<Text>(find.text(text)).style?.color;

      expect(colorOf('Spada di Prova'), AppColors.qualityEpic);
      expect(colorOf('Item Level 66'), const Color(0xFFFFD100));
      expect(
        colorOf("Equip: Aumenta la potenza d'attacco di 20."),
        const Color(0xFF1EFF00),
      );
      expect(colorOf('Pezzo del set'), const Color(0xFF9D9D9D));
    });

    testWidgets('una riga alignRight va accanto a quella prima', (
      tester,
    ) async {
      final LootItem spada = testLootCatalog().item(101)!;
      await tester.pumpWidget(_app(GameTooltip(item: spada)));

      final Offset left = tester.getTopLeft(find.text('Main Hand'));
      final Offset right = tester.getTopLeft(find.text('Sword'));
      expect(right.dy, left.dy, reason: 'stessa riga');
      expect(right.dx, greaterThan(left.dx));
    });

    testWidgets('senza tooltip né drop mostra solo il nome', (tester) async {
      final LootItem anello = testLootCatalog().item(102)!;
      await tester.pumpWidget(_app(GameTooltip(item: anello)));

      expect(find.text('Anello di Prova'), findsOneWidget);
      expect(find.textContaining('drop'), findsNothing);
    });
  });

  group('ItemTooltip', () {
    testWidgets('compare col mouse sopra e sparisce uscendo', (tester) async {
      final LootItem spada = testLootCatalog().item(101)!;
      await tester.pumpWidget(
        _app(ItemTooltip(item: spada, child: const Text('passa qui'))),
      );
      expect(find.byType(GameTooltip), findsNothing);

      final TestGesture mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
      );
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);

      await mouse.moveTo(tester.getCenter(find.text('passa qui')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(GameTooltip), findsOneWidget);
      expect(find.text('+10 Strength'), findsOneWidget);

      await mouse.moveTo(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.byType(GameTooltip), findsNothing);
    });

    testWidgets('sul touch compare con la pressione lunga', (tester) async {
      final LootItem spada = testLootCatalog().item(101)!;
      await tester.pumpWidget(
        _app(ItemTooltip(item: spada, child: const Text('tieni premuto'))),
      );

      await tester.longPress(find.text('tieni premuto'));
      await tester.pump();
      expect(find.byType(GameTooltip), findsOneWidget);
    });
  });

  group('ItemIcon e ItemLabel', () {
    testWidgets('senza rete resta un segnaposto, senza immagini', (
      tester,
    ) async {
      final LootItem spada = testLootCatalog().item(101)!;
      await tester.pumpWidget(_app(ItemIcon(item: spada)));

      expect(find.byType(Image), findsNothing);
      expect(find.byIcon(Icons.diamond_outlined), findsOneWidget);
    });

    testWidgets('un oggetto sconosciuto si mostra come #id', (tester) async {
      await tester.pumpWidget(_app(const ItemLabel(id: 424242, item: null)));

      expect(find.text('#424242'), findsOneWidget);
      expect(find.byType(ItemIcon), findsNothing);
    });
  });
}
