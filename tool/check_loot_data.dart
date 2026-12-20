// Controlla assets/data/loot.json con il vero `LootCatalog` dell'app.
//
//   dart run tool/check_loot_data.dart
//
// Esce con codice 0 se tutto torna, 1 altrimenti.
//
// Perché uno script e non un test: nel test runner per Chrome (l'unico che
// gira con Smart App Control attivo) gli asset non vengono serviti, quindi un
// test che li legge si bloccherebbe. Un programma Dart puro li legge dal disco.
import 'dart:convert';
import 'dart:io';

import 'package:wow_looter/features/raids/domain/loot_catalog.dart';

/// Quanti oggetti accetta il backend per ogni raid
/// (`backend/src/data/raid-items.json` del progetto wow-looter). Se il file
/// viene rigenerato e i numeri cambiano, vanno aggiornati qui.
const Map<String, int> _expected = <String, int>{
  'mc': 139,
  'ony': 18,
  'bwl': 135,
  'zg': 95,
  'aq20': 55,
  'aq40': 122,
  'naxx': 133,
};

void main() {
  final String text = File('assets/data/loot.json').readAsStringSync();
  final catalog = LootCatalog.fromJson(
    jsonDecode(text) as Map<String, dynamic>,
  );

  final problems = <String>[];

  if (catalog.raids.keys
          .toSet()
          .difference(_expected.keys.toSet())
          .isNotEmpty ||
      _expected.keys
          .toSet()
          .difference(catalog.raids.keys.toSet())
          .isNotEmpty) {
    problems.add('Raid diversi da quelli attesi: ${catalog.raids.keys}');
  }

  for (final MapEntry<String, int> entry in _expected.entries) {
    final RaidLoot? raid = catalog.raid(entry.key);
    if (raid == null) continue;
    final ids = <int>{for (final LootBoss b in raid.bosses) ...b.itemIds};
    stdout.writeln(
      '${entry.key.padRight(5)} ${ids.length.toString().padLeft(3)} oggetti '
      '(attesi ${entry.value}), ${raid.bosses.length} boss',
    );
    if (ids.length != entry.value) {
      problems.add(
        '${entry.key}: ${ids.length} oggetti, attesi ${entry.value}',
      );
    }
    for (final LootBoss boss in raid.bosses) {
      // Può succedere (es. The Four Horsemen: il loro bottino sta in un
      // forziere, non nel boss): non è un errore, l'app li nasconde.
      if (boss.itemIds.isEmpty) {
        stdout.writeln(
          '      (${boss.name}: nessun oggetto, nascosto nell\'app)',
        );
      }
      for (final int id in boss.itemIds) {
        if (catalog.item(id) == null) {
          problems.add('$id (${boss.name}): oggetto senza dati');
        }
      }
    }
  }

  // Un oggetto noto, per accorgersi di un file letto male.
  final LootItem? crown = catalog.item(16795);
  if (crown == null ||
      crown.name != 'Arcanist Crown' ||
      crown.slot != 'Head' ||
      crown.quality != 'epic' ||
      crown.classes.join() != 'mage') {
    problems.add('16795 non è la Arcanist Crown attesa');
  }
  if (crown?.icon != 'inv_helmet_53' || crown?.itemLevel != 66) {
    problems.add('16795: icona o item level non letti');
  }

  // Ogni oggetto deve avere icona e tooltip: senza, l'app mostrerebbe un
  // segnaposto e un tooltip vuoto senza avvisare.
  for (final LootItem item in catalog.items.values) {
    if (item.icon == null || item.icon!.isEmpty) {
      problems.add('${item.id} (${item.name}): manca l\'icona');
    }
    if (item.tooltip.isEmpty) {
      problems.add('${item.id} (${item.name}): manca il tooltip');
    }
  }

  if (problems.isNotEmpty) {
    stderr.writeln('\nProblemi:');
    for (final String problem in problems) {
      stderr.writeln('  - $problem');
    }
    exit(1);
  }
  stdout.writeln(
    '\nOK: ${catalog.items.length} oggetti, '
    '${catalog.raids.length} raid.',
  );
}
