import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/formatting.dart';
import '../../../core/widgets/error_message.dart';
import '../../../core/wow_classes.dart';
import '../../auth/application/current_user_provider.dart';
import '../../auth/application/session_controller.dart';
import '../application/raids_providers.dart';
import '../domain/raid.dart';
import 'labels.dart';

/// Elenco dei raid in programma. Tocco su una scheda: dettaglio.
class RaidsScreen extends ConsumerWidget {
  const RaidsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Raid>> raids = ref.watch(upcomingRaidsProvider);
    // Solo lo staff crea i raid. Mentre non so chi sono (o se `/auth/me`
    // fallisce) il pulsante non c'è: meglio nasconderlo che mostrarlo a tutti.
    final bool isStaff = ref.watch(currentUserProvider).value?.isStaff ?? false;

    return Scaffold(
      floatingActionButton: isStaff
          ? FloatingActionButton.extended(
              onPressed: () => context.go(AppRoutes.raidNew),
              icon: const Icon(Icons.add),
              label: const Text('Nuovo raid'),
            )
          : null,
      appBar: AppBar(
        title: const Text('Raid'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Aggiorna',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(upcomingRaidsProvider),
          ),
          IconButton(
            tooltip: 'Esci',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(sessionProvider.notifier).signOut(),
          ),
        ],
      ),
      body: raids.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stackTrace) => ErrorMessage(
          error: error,
          onRetry: () => ref.invalidate(upcomingRaidsProvider),
        ),
        data: (List<Raid> list) {
          if (list.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Nessun raid in programma nei prossimi 90 giorni',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          // Su schermi larghi la lista resta una colonna centrata.
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              // `ListView.builder` costruisce solo le schede visibili:
              // ≈ una lista virtualizzata (react-window).
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                itemBuilder: (BuildContext context, int index) =>
                    _RaidCard(raid: list[index]),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RaidCard extends StatelessWidget {
  const _RaidCard({required this.raid});

  final Raid raid;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String? title = raid.title;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      // `InkWell` rende la scheda cliccabile con l'effetto "onda" di Material.
      child: InkWell(
        onTap: () => context.go(AppRoutes.raidDetail(raid.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(child: Text(raid.name, style: text.titleMedium)),
                  Text('${formatDate(raid.date)} · ${raid.startTime}'),
                ],
              ),
              if (title != null) ...<Widget>[
                const SizedBox(height: 4),
                Text(title),
              ],
              const SizedBox(height: 4),
              Text(raid.guildName ?? 'Community', style: text.bodySmall),
              const SizedBox(height: 12),
              // `Wrap` va a capo da solo quando non c'è spazio: ≈ flex-wrap.
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  for (final Role role in Role.values)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        '${roleLabel(role)} '
                        '${raid.accepted.of(role)}/${raid.slotsFor(role)}',
                      ),
                    ),
                  if (raid.closed)
                    const Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text('Chiuso'),
                    ),
                  if (raid.mySignupStatus != null)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(Icons.person, size: 16),
                      label: Text(
                        'Tu: ${signupStatusLabel(raid.mySignupStatus!)}',
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
