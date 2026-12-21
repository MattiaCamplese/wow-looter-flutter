import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/api_client.dart';
import '../../../core/class_colors.dart';
import '../../../core/formatting.dart';
import '../../../core/layout.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/error_message.dart';
import '../../../core/widgets/theme_toggle.dart';
import '../../../core/wow_classes.dart';
import '../../auth/application/current_user_provider.dart';
import '../../auth/domain/current_user.dart';
import '../application/raids_providers.dart';
import '../domain/permissions.dart';
import '../domain/raid.dart';
import 'labels.dart';
import 'loot_panel.dart';
import 'raid_card.dart' show RaidBanner;
import 'roster_menu.dart';
import 'signup_panel.dart';
import 'wow_images.dart';

/// Dettaglio di un raid: dati e roster per ruolo.
class RaidDetailScreen extends ConsumerWidget {
  const RaidDetailScreen({super.key, required this.raidId});

  final String raidId;

  /// Rilegge il raid dal server (gesto "tira per aggiornare"). Come per
  /// l'elenco, un errore non si rilancia: lo mostra `detail.when`.
  Future<void> _refresh(WidgetRef ref) async {
    try {
      ref.invalidate(raidDetailProvider(raidId));
      await ref.read(raidDetailProvider(raidId).future);
    } on Object {
      // L'errore lo mostra `detail.when`.
    }
  }

  /// Chiede conferma e poi elimina il raid. Si prendono messaggio e router
  /// prima di ogni `await`: dopo, questa pagina può non esistere più.
  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Raid raid,
  ) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final GoRouter router = GoRouter.of(context);

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialog) => AlertDialog(
        title: const Text('Eliminare il raid?'),
        content: Text(
          '${raid.name} del ${formatDate(raid.date)} sparirà insieme a '
          'iscrizioni e prenotazioni, e la sua bacheca Discord verrà '
          'rimossa. Non si può annullare.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(raidsRepositoryProvider).deleteRaid(raid.id);
      ref.invalidate(upcomingRaidsProvider);
      router.go(AppRoutes.raids);
      messenger.showSnackBar(const SnackBar(content: Text('Raid eliminato')));
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<RaidDetail> detail = ref.watch(raidDetailProvider(raidId));
    final CurrentUser? user = ref.watch(currentUserProvider).value;
    final Raid? raid = detail.value?.raid;
    // Solo chi può gestire il raid vede le azioni dello staff. `managed` è il
    // raid stesso se posso gestirlo, altrimenti `null`: così, dove serve, Dart
    // sa che non è nullo senza un `!`.
    final Raid? managed =
        (user != null && raid != null && canManageRaid(user, raid))
        ? raid
        : null;

    return Scaffold(
      // Con il raid già caricato il titolo è il suo nome (`.value` è `null`
      // mentre carica o se c'è un errore). La freccia "indietro" la mette
      // l'AppBar da sola perché questa pagina sta sopra l'elenco.
      appBar: AppBar(
        title: Text(raid?.name ?? 'Raid'),
        actions: <Widget>[
          const ThemeToggleButton(),
          if (managed != null)
            PopupMenuButton<String>(
              tooltip: 'Azioni staff',
              onSelected: (_) => _confirmDelete(context, ref, managed),
              itemBuilder: (BuildContext context) =>
                  const <PopupMenuEntry<String>>[
                    PopupMenuItem<String>(
                      value: 'delete',
                      child: Text('Elimina raid'),
                    ),
                  ],
            ),
        ],
      ),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stackTrace) => ErrorMessage(
          error: error,
          onRetry: () => ref.invalidate(raidDetailProvider(raidId)),
        ),
        // Larghezza disponibile → una colonna o due (vedi `core/layout.dart`).
        data: (RaidDetail data) => RefreshIndicator(
          onRefresh: () => _refresh(ref),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool wide = constraints.maxWidth >= wideBreakpoint;
              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: wide ? wideContentMaxWidth : contentMaxWidth,
                  ),
                  child: _DetailBody(
                    detail: data,
                    canManage: managed != null,
                    wide: wide,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({
    required this.detail,
    required this.canManage,
    required this.wide,
  });

  final RaidDetail detail;

  /// Schermo largo: due colonne (dati e azioni a sinistra, roster a destra).
  final bool wide;

  /// Mostra il menu dello staff sulle righe del roster.
  final bool canManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Raid raid = detail.raid;
    final String? notes = raid.notes;

    // Intestazione con l'immagine del raid, come quella del sito.
    final Widget hero = Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: _RaidHero(raid: raid),
    );

    // Dati e azioni: note, la mia iscrizione.
    final List<Widget> info = <Widget>[
      if (notes != null) ...<Widget>[Text(notes), const SizedBox(height: 16)],
      SignupPanel(detail: detail),
      const SizedBox(height: 16),
    ];

    // Chi partecipa, per ruolo.
    final List<Widget> roster = <Widget>[
      for (final Role role in Role.values)
        _RoleSection(
          role: role,
          entries: detail.acceptedFor(role),
          slots: raid.slotsFor(role),
          raidId: raid.id,
          canManage: canManage,
        ),
      if (detail.others.isNotEmpty)
        _OthersSection(
          entries: detail.others,
          raidId: raid.id,
          canManage: canManage,
        ),
    ];

    // Il loot: la mia prenotazione e quelle di tutti.
    final List<Widget> loot = <Widget>[
      LootPanel(detail: detail),
      const SizedBox(height: 16),
      ReservationsSection(reservations: detail.reservations),
    ];

    if (!wide) {
      // Sul telefono una colonna sola sarebbe lunghissima (il roster ha fino
      // a 40 righe): un interruttore sceglie se vedere roster o loot.
      final DetailTab tab = ref.watch(detailTabProvider);
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          hero,
          ...info,
          _TabSwitch(
            selected: tab,
            onChanged: ref.read(detailTabProvider.notifier).select,
          ),
          const SizedBox(height: 16),
          ...(tab == DetailTab.roster ? roster : loot),
        ],
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        hero,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // `stretch`: in una `Column` i figli non si allargano da soli
            // (nel `ListView` sì), e le card resterebbero larghe quanto il
            // loro contenuto.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[...info, ...loot],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: roster,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Immagine del raid con sopra data, titolo e chip: l'intestazione della
/// scheda del raid sul sito. Il testo è bianco su una sfumatura scura:
/// si legge su qualunque immagine.
class _RaidHero extends StatelessWidget {
  const _RaidHero({required this.raid});

  final Raid raid;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String? title = raid.title;
    final String? leader = raid.createdByName;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      // `Stack`: l'immagine e la sfumatura riempiono (`Positioned.fill`) lo
      // spazio che il testo, l'unico figlio "normale", decide da solo.
      // ≈ `position: relative` con figli `absolute inset-0`.
      child: Stack(
        children: <Widget>[
          Positioned.fill(child: RaidBanner(raidId: raid.raidId)),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Color(0x00000000), Color(0xCC000000)],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 56, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${formatDate(raid.date)} · ${raid.startTime}',
                  style: text.titleLarge?.copyWith(color: Colors.white),
                ),
                if (title != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    title,
                    style: text.titleMedium?.copyWith(color: Colors.white),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: <Widget>[
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(raid.guildName ?? 'Community'),
                    ),
                    if (raid.closed)
                      const Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text('Iscrizioni chiuse'),
                      ),
                    if (leader != null)
                      Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text('Raid leader: $leader'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// L'interruttore Roster / Loot. `SegmentedButton` = pulsanti a scelta
/// singola (≈ le `Tabs` di shadcn/ui); la scelta sta nel provider.
class _TabSwitch extends StatelessWidget {
  const _TabSwitch({required this.selected, required this.onChanged});

  final DetailTab selected;
  final ValueChanged<DetailTab> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<DetailTab>(
      // Occupa tutta la larghezza, come le schede del sito sul telefono.
      expandedInsets: EdgeInsets.zero,
      showSelectedIcon: false,
      segments: const <ButtonSegment<DetailTab>>[
        ButtonSegment<DetailTab>(
          value: DetailTab.roster,
          icon: Icon(Icons.groups_outlined),
          label: Text('Roster'),
        ),
        ButtonSegment<DetailTab>(
          value: DetailTab.loot,
          icon: Icon(Icons.diamond_outlined),
          label: Text('Loot'),
        ),
      ],
      selected: <DetailTab>{selected},
      onSelectionChanged: (Set<DetailTab> tabs) => onChanged(tabs.first),
    );
  }
}

/// Gli accettati di un ruolo, con i posti occupati.
class _RoleSection extends StatelessWidget {
  const _RoleSection({
    required this.role,
    required this.entries,
    required this.slots,
    required this.raidId,
    required this.canManage,
  });

  final Role role;
  final List<RosterEntry> entries;
  final int slots;
  final String raidId;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final AppColors c = context.colors;
    final TextTheme text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                RoleIcon(role: role, size: 22, color: c.primary),
                const SizedBox(width: 8),
                Text(
                  '${roleLabel(role)} (${entries.length}/$slots)',
                  style: text.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('Nessuno ancora', style: text.bodySmall),
              )
            else
              for (final RosterEntry entry in entries)
                _RosterTile(
                  entry: entry,
                  subtitle: entry.classAndSpec,
                  trailing: canManage
                      ? RosterMenu(raidId: raidId, entry: entry)
                      : null,
                ),
          ],
        ),
      ),
    );
  }
}

/// Iscritti non ancora accettati: in attesa, forse, panchina, assenti.
class _OthersSection extends StatelessWidget {
  const _OthersSection({
    required this.entries,
    required this.raidId,
    required this.canManage,
  });

  final List<RosterEntry> entries;
  final String raidId;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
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
                Icon(Icons.group_outlined, size: 18, color: c.primary),
                const SizedBox(width: 8),
                Text(
                  'Altre iscrizioni (${entries.length})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final RosterEntry entry in entries)
              _RosterTile(
                entry: entry,
                subtitle: '${entry.classAndSpec} · ${roleLabel(entry.role)}',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _StatusBadge(status: entry.status),
                    if (canManage) RosterMenu(raidId: raidId, entry: entry),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Una riga del roster: icona della classe, il nome nel colore della classe e
/// sotto classe e spec.
class _RosterTile extends StatelessWidget {
  const _RosterTile({
    required this.entry,
    required this.subtitle,
    this.trailing,
  });

  final RosterEntry entry;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final AppColors c = context.colors;

    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: ClassIcon(classId: entry.classId),
      title: Text(
        entry.name,
        style: TextStyle(
          color: classColor(entry.classId, fallback: c.text),
          fontWeight: FontWeight.w800,
        ),
      ),
      subtitle: Text(subtitle),
      trailing: trailing,
    );
  }
}

/// Lo stato di un'iscrizione come badge colorato.
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final SignupStatus status;

  @override
  Widget build(BuildContext context) {
    final style = signupStatusStyle(context.colors, status);

    return AppBadge.soft(
      label: signupStatusLabel(status),
      color: style.color,
      softColor: style.soft,
      icon: style.icon,
    );
  }
}
