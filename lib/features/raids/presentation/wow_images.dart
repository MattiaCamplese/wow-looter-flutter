import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/class_colors.dart';
import '../../../core/wow_classes.dart';
import 'labels.dart';

/// Se caricare le immagini di WoW dalla rete (icone di oggetti, classi e
/// ruoli, sfondi dei raid). Nei test si spegne (`false`): il test runner gira
/// in un vero Chrome, che altrimenti farebbe richieste vere a internet. È lo
/// stesso schema di `useWebFontsProvider`.
final Provider<bool> wowImagesOnlineProvider = Provider<bool>(
  (Ref ref) => true,
);

/// Il CDN di Wowhead: lo stesso che usano il sito React e il bot Discord.
const String zamimg = 'https://wow.zamimg.com/images/wow';

/// Lo sfondo del raid nel diario delle spedizioni di WoW (Encounter Journal):
/// un paesaggio senza scritte, quello che usa la `RaidCard` del sito.
String? raidBackgroundUrl(String raidId) {
  final String? name = switch (raidId) {
    'mc' => 'moltencore',
    'ony' => 'onyxiaslair',
    'bwl' => 'blackwinglair',
    'zg' => 'zulgurub',
    'aq20' => 'ruinsofahnqiraj',
    'aq40' => 'templeofahnqiraj',
    'naxx' => 'naxxramas',
    _ => null,
  };
  return name == null ? null : '$zamimg/journal/ui-ej-background-$name.png';
}

/// L'icona della classe, come nel gioco (`classicon_mage`…).
String classIconUrl(String classId) =>
    '$zamimg/icons/medium/classicon_$classId.jpg';

/// I "pallini" dei ruoli del Group Finder di WoW: scudo, croce, spada.
/// Sono gli stessi di `ROLE_IMG` nel frontend React (`lib/roles.ts`).
String roleIconUrl(Role role) {
  final String name = switch (role) {
    Role.tank => 'tank',
    Role.healer => 'heal',
    Role.dps => 'dps',
  };
  return '$zamimg/TextureAtlas/live/groupfinder-icon-role-large-$name.png';
}

/// Il pallino del ruolo. Offline, nei test o se l'immagine non carica: la
/// sua icona Material, così la riga non cambia.
class RoleIcon extends ConsumerWidget {
  const RoleIcon({super.key, required this.role, this.size = 18, this.color});

  final Role role;
  final double size;

  /// Colore dell'icona di riserva (quella Material).
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Widget fallback = Icon(roleIcon(role), size: size, color: color);
    if (!ref.watch(wowImagesOnlineProvider)) return fallback;

    return Image.network(
      roleIconUrl(role),
      width: size,
      height: size,
      // Testo per gli screen reader: "Tank", "Healer", "DPS".
      semanticLabel: roleLabel(role),
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

/// L'icona della classe in un quadratino con gli angoli arrotondati, come la
/// `ClassBadge` del sito. Senza immagine: un quadrato nel colore della classe.
class ClassIcon extends ConsumerWidget {
  const ClassIcon({super.key, required this.classId, this.size = 28});

  final String classId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppColors c = context.colors;
    final Widget fallback = ColoredBox(
      color: classColor(classId, fallback: c.faint).withValues(alpha: 0.6),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: size,
        height: size,
        child: ref.watch(wowImagesOnlineProvider)
            ? Image.network(
                classIconUrl(classId),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              )
            : fallback,
      ),
    );
  }
}
