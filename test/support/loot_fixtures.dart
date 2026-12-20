import 'dart:convert';

import 'package:wow_looter/features/raids/domain/loot_catalog.dart';

/// Un catalogo minuscolo per i test delle schermate: un raid (`mc`) con due
/// boss e cinque oggetti dai nomi inventati, così i test non dipendono dai
/// dati veri e si leggono a colpo d'occhio.
const String testLootJson = '''
{
  "raids": [
    {"id": "mc", "name": "Molten Core", "bosses": [
      {"id": "lucifron", "name": "Lucifron", "itemIds": [101, 102, 103]},
      {"id": "magmadar", "name": "Magmadar", "itemIds": [104, 105]},
      {"id": "forziere", "name": "Boss senza oggetti", "itemIds": []}
    ]}
  ],
  "items": {
    "101": {"n": "Spada di Prova", "q": "epic", "s": "Main Hand", "i": "inv_sword_01", "l": 66, "d": 0.1878,
      "t": [["Item Level 66", "Misc"], ["Main Hand"], ["Sword", "alignRight"], ["+10 Strength"], ["Equip: Aumenta la potenza d'attacco di 20.", "Uncommon"], ["Pezzo del set", "indent"]]},
    "102": {"n": "Anello di Prova", "q": "rare", "s": "Finger", "c": ["mage"]},
    "103": {"n": "Mantello di Prova", "q": "epic", "s": "Back"},
    "104": {"n": "Cappello del Fuoco", "q": "epic", "s": "Head", "c": ["mage", "warlock"]},
    "105": {"n": "Amuleto di Prova", "q": "uncommon", "s": "Neck"}
  }
}
''';

LootCatalog testLootCatalog() =>
    LootCatalog.fromJson(jsonDecode(testLootJson) as Map<String, dynamic>);
