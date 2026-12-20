/// Una riga del tooltip di un oggetto, con lo stile che il gioco le dà
/// (`Misc` = giallo, `Uncommon` = verde, `Poor` = grigio, `indent` = rientrata,
/// `alignRight` = va a destra della riga prima…). Lo stile è null per il testo
/// normale.
class TooltipLine {
  const TooltipLine(this.text, [this.style]);

  final String text;
  final String? style;

  /// Da `["Cloth", "alignRight"]` o `["94 Armor"]`.
  factory TooltipLine.fromJson(List<dynamic> json) => TooltipLine(
    json[0] as String,
    json.length > 1 ? json[1] as String : null,
  );
}

/// Un oggetto che può cadere in un raid.
class LootItem {
  const LootItem({
    required this.id,
    required this.name,
    required this.quality,
    required this.slot,
    this.classes = const <String>[],
    this.icon,
    this.itemLevel,
    this.dropChance,
    this.tooltip = const <TooltipLine>[],
  });

  final int id;
  final String name;

  /// `epic`, `rare`, `uncommon`, `legendary`…
  final String quality;

  /// Dove si indossa: `Head`, `Trinket`, `Two-Hand`…
  final String slot;

  /// Classi che possono usarlo (id come `mage`); vuoto = tutte.
  final List<String> classes;

  /// Nome del file dell'icona (`inv_helmet_53`), senza estensione.
  final String? icon;

  final int? itemLevel;

  /// Probabilità di drop dal boss, da 0 a 1 (`0.1878` = 18,78%).
  final double? dropChance;

  /// Il testo del tooltip, riga per riga, **senza** il nome (è in [name]).
  final List<TooltipLine> tooltip;
}

/// Un boss con gli oggetti che può lasciare.
class LootBoss {
  const LootBoss({required this.id, required this.name, required this.itemIds});

  final String id;
  final String name;
  final List<int> itemIds;
}

/// Un raid con i suoi boss, per la scelta del loot.
class RaidLoot {
  const RaidLoot({required this.id, required this.name, required this.bosses});

  final String id;
  final String name;
  final List<LootBoss> bosses;
}

/// Tutti i raid e gli oggetti di Classic, letti dal file incluso nell'app
/// (`assets/data/loot.json`). Il backend accetta solo id numerici, ma non ne
/// dà i nomi: per mostrarli servono questi dati.
class LootCatalog {
  const LootCatalog({required this.raids, required this.items});

  /// Dal JSON del file: `{ "raids": [...], "items": { "16795": {...} } }`.
  factory LootCatalog.fromJson(Map<String, dynamic> json) {
    final raids = <String, RaidLoot>{};
    for (final dynamic r in json['raids'] as List<dynamic>) {
      final raid = r as Map<String, dynamic>;
      raids[raid['id'] as String] = RaidLoot(
        id: raid['id'] as String,
        name: raid['name'] as String,
        bosses: <LootBoss>[
          for (final dynamic b in raid['bosses'] as List<dynamic>)
            LootBoss(
              id: (b as Map<String, dynamic>)['id'] as String,
              name: b['name'] as String,
              itemIds: <int>[
                for (final dynamic id in b['itemIds'] as List<dynamic>)
                  (id as num).toInt(),
              ],
            ),
        ],
      );
    }

    final items = <int, LootItem>{};
    (json['items'] as Map<String, dynamic>).forEach((
      String key,
      dynamic value,
    ) {
      final item = value as Map<String, dynamic>;
      final int id = int.parse(key);
      items[id] = LootItem(
        id: id,
        name: item['n'] as String,
        quality: item['q'] as String,
        slot: item['s'] as String,
        classes: <String>[
          for (final dynamic c in item['c'] as List<dynamic>? ?? <dynamic>[])
            c as String,
        ],
        icon: item['i'] as String?,
        itemLevel: (item['l'] as num?)?.toInt(),
        dropChance: (item['d'] as num?)?.toDouble(),
        tooltip: <TooltipLine>[
          for (final dynamic line in item['t'] as List<dynamic>? ?? <dynamic>[])
            TooltipLine.fromJson(line as List<dynamic>),
        ],
      );
    });

    return LootCatalog(raids: raids, items: items);
  }

  final Map<String, RaidLoot> raids;
  final Map<int, LootItem> items;

  RaidLoot? raid(String raidId) => raids[raidId];

  LootItem? item(int id) => items[id];

  /// Il nome di un oggetto, o `#id` se il catalogo non lo conosce (un
  /// oggetto nuovo che il backend accetta ma questa versione dell'app no).
  String nameOf(int id) => items[id]?.name ?? '#$id';

  /// Gli oggetti di un boss, nell'ordine del file.
  List<LootItem> itemsOf(LootBoss boss) => <LootItem>[
    for (final int id in boss.itemIds)
      if (items[id] case final LootItem item) item,
  ];
}
