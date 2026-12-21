import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/class_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../auth/application/current_user_provider.dart';
import '../../auth/domain/current_user.dart';
import '../application/raids_providers.dart';
import '../domain/loot_catalog.dart';
import '../domain/raid.dart';
import 'item_widgets.dart';
import 'wow_images.dart';

/// "Il tuo loot": gli oggetti che hai prenotato (soft reserve) e il modo di
/// sceglierli. Si può prenotare solo con l'iscrizione **accettata**.
class LootPanel extends ConsumerWidget {
  const LootPanel({super.key, required this.detail});

  final RaidDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CurrentUser? user = ref.watch(currentUserProvider).value;
    // Mentre non so chi sono, se sono staff o un ospite della demo, il
    // pannello non serve: il pannello delle iscrizioni dice già perché.
    if (user == null || !user.isPlayer || user.isDemo) {
      return const SizedBox.shrink();
    }

    final TextTheme text = Theme.of(context).textTheme;
    final Raid raid = detail.raid;
    final Reservation? mine = detail.reservationOf(user.id);
    final RosterEntry? signup = _signupOf(user);
    final bool accepted = signup?.status == SignupStatus.accepted;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Il tuo loot', style: text.titleMedium),
            const SizedBox(height: 8),
            if (mine != null) _ReservedItems(itemIds: mine.itemIds),
            ..._explanation(context, raid, mine, accepted),
          ],
        ),
      ),
    );
  }

  RosterEntry? _signupOf(CurrentUser user) {
    for (final RosterEntry entry in detail.signups) {
      if (entry.characterId == user.id) return entry;
    }
    return null;
  }

  /// Testo e pulsante giusti per la situazione: raid a DKP, iscrizione non
  /// accettata, raid chiuso oppure tutto in regola.
  List<Widget> _explanation(
    BuildContext context,
    Raid raid,
    Reservation? mine,
    bool accepted,
  ) {
    if (!raid.lootMode.allowsSoftReserve) {
      return const <Widget>[
        Text('Questo raid usa i DKP: le prenotazioni non sono attive.'),
      ];
    }
    if (mine == null) {
      // Con il raid chiuso non si può più cambiare nulla.
      if (raid.closed) {
        return const <Widget>[
          Text('Non hai prenotato nulla. Le prenotazioni sono chiuse.'),
        ];
      }
      if (!accepted) {
        return const <Widget>[
          Text(
            'Potrai prenotare il loot dopo che lo staff avrà accettato la '
            'tua iscrizione.',
          ),
        ];
      }
      return <Widget>[
        Text('Puoi prenotare fino a ${raid.maxReservations} oggetti.'),
        const SizedBox(height: 12),
        _PickerButton(raidId: raid.id, label: 'Scegli gli oggetti'),
      ];
    }
    if (raid.closed || !accepted) {
      return const <Widget>[
        SizedBox(height: 4),
        Text('Le prenotazioni non sono modificabili.'),
      ];
    }
    return <Widget>[
      const SizedBox(height: 12),
      _PickerButton(raidId: raid.id, label: 'Modifica'),
    ];
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({required this.raidId, required this.label});

  final String raidId;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: FilledButton.tonal(
        onPressed: () => context.go(AppRoutes.raidLoot(raidId)),
        child: Text(label),
      ),
    );
  }
}

/// Chi ha prenotato cosa: l'elenco delle prenotazioni di tutti, visibile a
/// tutti (serve a vedere gli oggetti contesi). Non compare se non ce ne sono.
class ReservationsSection extends ConsumerWidget {
  const ReservationsSection({super.key, required this.reservations});

  final List<Reservation> reservations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (reservations.isEmpty) return const SizedBox.shrink();
    final LootCatalog? catalog = ref.watch(lootCatalogProvider).value;

    final AppColors c = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.diamond_outlined, size: 18, color: c.primary),
                const SizedBox(width: 8),
                Text(
                  'Prenotazioni loot (${reservations.length})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final Reservation r in reservations)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: ClassIcon(classId: r.classId),
                // Il nome nel colore della classe, come nel roster.
                title: Text(
                  r.name,
                  style: TextStyle(
                    color: classColor(r.classId, fallback: c.text),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 6),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final int id in r.itemIds)
                        ItemLabel(id: id, item: catalog?.item(id), size: 28),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Gli oggetti prenotati (icona, nome, tooltip), con il catalogo letto in
/// background.
class _ReservedItems extends ConsumerWidget {
  const _ReservedItems({required this.itemIds});

  final List<int> itemIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Finché il catalogo carica (o se manca) si mostra `#id`.
    final LootCatalog? catalog = ref.watch(lootCatalogProvider).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final int id in itemIds)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ItemLabel(id: id, item: catalog?.item(id), size: 40),
            ),
          ),
      ],
    );
  }
}
