import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/layout.dart';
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

  /// Rilegge i raid dal server. Un errore non si rilancia: la schermata lo
  /// mostra già (con "Riprova"), e dentro `onRefresh` resterebbe non gestito.
  Future<void> _refresh(WidgetRef ref) async {
    try {
      ref.invalidate(upcomingRaidsProvider);
      await ref.read(upcomingRaidsProvider.future);
    } on Object {
      // L'errore lo mostra `raids.when`.
    }
  }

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
          // `RefreshIndicator`: tirando la lista verso il basso si aggiorna
          // (il gesto "pull to refresh" delle app da telefono).
          // `LayoutBuilder` dà la larghezza disponibile: da [wideBreakpoint] in
          // su le schede vanno su due colonne, sotto restano una colonna.
          return RefreshIndicator(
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
                    child: wide
                        ? _TwoColumns(raids: list)
                        : _OneColumn(raids: list),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// Una colonna: `ListView.builder` costruisce solo le schede visibili
/// (≈ una lista virtualizzata, react-window). Il primo elemento è il titolo
/// della pagina, gli altri sono i raid.
class _OneColumn extends StatelessWidget {
  const _OneColumn({required this.raids});

  final List<Raid> raids;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      // Sempre scorrevole: con poche schede la lista non riempie lo schermo e
      // senza questo il gesto "tira per aggiornare" non partirebbe.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: raids.length + 1,
      itemBuilder: (BuildContext context, int index) {
        if (index == 0) return const _PageTitle('Prossimi raid');
        return RaidCard(raid: raids[index - 1]);
      },
    );
  }
}

/// Due colonne: i raid si alternano (1° a sinistra, 2° a destra…), così
/// l'ordine per data si legge a zig-zag come su una griglia. Qui le schede
/// non sono virtualizzate, ma i raid in programma sono poche decine.
class _TwoColumns extends StatelessWidget {
  const _TwoColumns({required this.raids});

  final List<Raid> raids;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        const _PageTitle('Prossimi raid'),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final int column in <int>[0, 1]) ...<Widget>[
              if (column == 1) const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: <Widget>[
                    for (int i = column; i < raids.length; i += 2)
                      RaidCard(raid: raids[i]),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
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
