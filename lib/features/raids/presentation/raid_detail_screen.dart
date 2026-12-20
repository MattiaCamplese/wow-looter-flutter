import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/formatting.dart';
import '../../../core/widgets/error_message.dart';
import '../../../core/wow_classes.dart';
import '../application/raids_providers.dart';
import '../domain/raid.dart';
import 'labels.dart';
import 'loot_panel.dart';
import 'signup_panel.dart';

/// Dettaglio di un raid: dati e roster per ruolo.
class RaidDetailScreen extends ConsumerWidget {
  const RaidDetailScreen({super.key, required this.raidId});

  final String raidId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<RaidDetail> detail = ref.watch(raidDetailProvider(raidId));

    return Scaffold(
      // Con il raid già caricato il titolo è il suo nome (`.value` è `null`
      // mentre carica o se c'è un errore). La freccia "indietro" la mette
      // l'AppBar da sola perché questa pagina sta sopra l'elenco.
      appBar: AppBar(title: Text(detail.value?.raid.name ?? 'Raid')),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stackTrace) => ErrorMessage(
          error: error,
          onRetry: () => ref.invalidate(raidDetailProvider(raidId)),
        ),
        data: (RaidDetail data) => Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: _DetailBody(detail: data),
          ),
        ),
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.detail});

  final RaidDetail detail;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Raid raid = detail.raid;
    final String? title = raid.title;
    final String? notes = raid.notes;
    final String? leader = raid.createdByName;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Text(
          '${formatDate(raid.date)} · ${raid.startTime}',
          style: text.titleLarge,
        ),
        if (title != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(title, style: text.titleMedium),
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
        if (notes != null) ...<Widget>[const SizedBox(height: 12), Text(notes)],
        const SizedBox(height: 16),
        SignupPanel(detail: detail),
        const SizedBox(height: 16),
        LootPanel(detail: detail),
        for (final Role role in Role.values)
          _RoleSection(
            role: role,
            entries: detail.acceptedFor(role),
            slots: raid.slotsFor(role),
          ),
        if (detail.others.isNotEmpty) _OthersSection(entries: detail.others),
        ReservationsSection(reservations: detail.reservations),
      ],
    );
  }
}

/// Gli accettati di un ruolo, con i posti occupati.
class _RoleSection extends StatelessWidget {
  const _RoleSection({
    required this.role,
    required this.entries,
    required this.slots,
  });

  final Role role;
  final List<RosterEntry> entries;
  final int slots;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            '${roleLabel(role)} (${entries.length}/$slots)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (entries.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('Nessuno ancora'),
          )
        else
          for (final RosterEntry entry in entries)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(entry.name),
              subtitle: Text(entry.classAndSpec),
            ),
        const Divider(),
      ],
    );
  }
}

/// Iscritti non ancora accettati: in attesa, forse, panchina, assenti.
class _OthersSection extends StatelessWidget {
  const _OthersSection({required this.entries});

  final List<RosterEntry> entries;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Altre iscrizioni (${entries.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        for (final RosterEntry entry in entries)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(entry.name),
            subtitle: Text('${entry.classAndSpec} · ${roleLabel(entry.role)}'),
            trailing: Text(signupStatusLabel(entry.status)),
          ),
      ],
    );
  }
}
