import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/quality_colors.dart';
import '../domain/loot_catalog.dart';

/// Se caricare le icone dalla rete. Nei test si spegne (`false`): il test
/// runner gira in un vero Chrome, che altrimenti farebbe richieste vere a
/// internet. È lo stesso schema di `useWebFontsProvider`.
final Provider<bool> itemIconsOnlineProvider = Provider<bool>(
  (Ref ref) => true,
);

/// Le icone degli oggetti sono quelle di Wowhead (stesso CDN del sito e del
/// bot Discord): `<base>/<nome icona>.jpg`, 56 px.
const String _iconBase = 'https://wow.zamimg.com/images/wow/icons/large';

/// L'icona di un oggetto, con il bordo del colore della sua qualità.
///
/// Equivale all'`<img>` di `ItemIcon` nel frontend React. Se l'icona non si
/// carica (offline, nome sconosciuto) resta un quadrato dello stesso colore,
/// così le righe non cambiano altezza.
class ItemIcon extends ConsumerWidget {
  const ItemIcon({super.key, required this.item, this.size = 40});

  final LootItem item;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Color color = qualityColor(item.quality);
    final String? icon = item.icon;
    final bool online = ref.watch(itemIconsOnlineProvider);

    final Widget placeholder = Icon(
      Icons.diamond_outlined,
      size: size * 0.5,
      color: color.withValues(alpha: 0.7),
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 2),
        // Un alone leggero nel colore della qualità: fa risaltare gli epici.
        boxShadow: <BoxShadow>[
          BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 8),
        ],
      ),
      // Il clip tiene la foto dentro gli angoli arrotondati del bordo.
      clipBehavior: Clip.antiAlias,
      child: icon == null || !online
          ? Center(child: placeholder)
          : Image.network(
              '$_iconBase/$icon.jpg',
              fit: BoxFit.cover,
              // Mentre scarica e se fallisce: il segnaposto.
              loadingBuilder: (_, Widget child, ImageChunkEvent? progress) =>
                  progress == null ? child : Center(child: placeholder),
              errorBuilder: (_, _, _) => Center(child: placeholder),
            ),
    );
  }
}

/// Il tooltip di un oggetto in stile gioco (fondo scuro, righe colorate).
/// Ricostruito dai dati, come il `GameTooltip` del frontend React.
class GameTooltip extends StatelessWidget {
  const GameTooltip({super.key, required this.item});

  final LootItem item;

  @override
  Widget build(BuildContext context) {
    final Color color = qualityColor(item.quality);

    // Le righe `alignRight` non sono righe a sé: vanno a destra della riga
    // prima (es. "Head" a sinistra e "Cloth" a destra).
    final rows = <({TooltipLine left, TooltipLine? right})>[];
    for (final TooltipLine line in item.tooltip) {
      if (line.style == 'alignRight' && rows.isNotEmpty) {
        rows[rows.length - 1] = (left: rows.last.left, right: line);
      } else {
        rows.add((left: line, right: null));
      }
    }

    final double? drop = item.dropChance;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 330),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xF2070B14),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.6)),
          boxShadow: const <BoxShadow>[
            BoxShadow(color: Color(0x99000000), blurRadius: 24),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: DefaultTextStyle(
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              height: 1.35,
              fontWeight: FontWeight.w500,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.name,
                  style: TextStyle(
                    color: color,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                for (final row in rows)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Flexible(child: _line(row.left)),
                      if (row.right != null) ...<Widget>[
                        const SizedBox(width: 16),
                        _line(row.right!),
                      ],
                    ],
                  ),
                if (drop != null) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    'Probabilità di drop: '
                    '${(drop * 100).toStringAsFixed(1).replaceAll('.', ',')}%',
                    style: const TextStyle(
                      color: Color(0xFF9D9D9D),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _line(TooltipLine line) {
    return Padding(
      // Le righe dei pezzi del set sono rientrate.
      padding: EdgeInsets.only(left: line.style == 'indent' ? 12 : 0),
      child: Text(line.text, style: TextStyle(color: _lineColor(line.style))),
    );
  }

  /// I colori che il gioco dà alle righe: oro per i titoli, verde per i
  /// bonus "Equip", grigio per ciò che non è attivo.
  Color? _lineColor(String? style) => switch (style) {
    'Misc' => const Color(0xFFFFD100),
    'Uncommon' => const Color(0xFF1EFF00),
    'Poor' || 'indent' => const Color(0xFF9D9D9D),
    'Rare' => const Color(0xFF4DA3FF),
    'Epic' => const Color(0xFFC77DFF),
    'Legendary' => const Color(0xFFFF8000),
    _ => null,
  };
}

/// Mostra il [GameTooltip] di [item] sopra [child]: al passaggio del mouse
/// sul web, con la pressione lunga sul touch.
///
/// In React il tooltip arriva dallo script di Wowhead; qui usiamo il widget
/// `Tooltip` di Material, che gestisce da solo posizione, ritardo e
/// scomparsa. `richMessage` accetta un `WidgetSpan`, cioè un widget qualsiasi
/// al posto del solo testo.
class ItemTooltip extends StatelessWidget {
  const ItemTooltip({super.key, required this.item, required this.child});

  final LootItem item;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      richMessage: WidgetSpan(child: GameTooltip(item: item)),
      // Il riquadro lo disegna già GameTooltip: qui niente fondo né margini.
      decoration: const BoxDecoration(),
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.all(8),
      waitDuration: const Duration(milliseconds: 250),
      showDuration: const Duration(seconds: 8),
      // Un `WidgetSpan` non ha un testo da leggere: il nome dell'oggetto,
      // già visibile accanto, basta allo screen reader.
      excludeFromSemantics: true,
      child: child,
    );
  }
}

/// Icona e nome di un oggetto, con il tooltip. Se il catalogo non conosce
/// l'oggetto ([item] è null: un oggetto nuovo che il backend accetta ma questa
/// versione dell'app no) mostra `#id`.
class ItemLabel extends StatelessWidget {
  const ItemLabel({
    super.key,
    required this.id,
    required this.item,
    this.size = 32,
  });

  final int id;
  final LootItem? item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final LootItem? found = item;
    if (found == null) return Text('#$id');

    return ItemTooltip(
      item: found,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ItemIcon(item: found, size: size),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              found.name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: qualityColor(found.quality),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
