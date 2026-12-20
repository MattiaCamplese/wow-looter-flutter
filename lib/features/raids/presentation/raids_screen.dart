import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/error_message.dart';
import '../../../core/widgets/theme_toggle.dart';
import '../../auth/application/current_user_provider.dart';
import '../../auth/application/session_controller.dart';
import '../application/raids_providers.dart';
import '../domain/raid.dart';
import 'raid_card.dart';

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
        // Il marchio al posto del titolo, come l'intestazione del sito. Sui
        // telefoni più piccoli (< 340 px) con tre pulsanti a destra non c'è
        // spazio per la scritta: resta solo il sigillo.
        title: Brand(showText: MediaQuery.sizeOf(context).width >= 340),
        actions: <Widget>[
          const ThemeToggleButton(),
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
          const SizedBox(width: 4),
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
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Nessun raid in programma nei prossimi 90 giorni',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: context.colors.muted),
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
              // ≈ una lista virtualizzata (react-window). Il primo elemento è
              // il titolo della pagina, gli altri sono i raid.
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: list.length + 1,
                itemBuilder: (BuildContext context, int index) {
                  if (index == 0) return const _PageTitle('Prossimi raid');
                  return RaidCard(raid: list[index - 1]);
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Titolo di pagina, sopra lo sfondo.
class _PageTitle extends StatelessWidget {
  const _PageTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
      child: Text(text, style: Theme.of(context).textTheme.headlineMedium),
    );
  }
}
