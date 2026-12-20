import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/api_client.dart';
import '../../../core/providers.dart';
import '../application/bnet_status_provider.dart';

/// Schermata di accesso. Chiede al backend se il login Battle.net è attivo
/// e mostra i tre stati: caricamento, errore (con "Riprova"), pronto.
/// Il pulsante porta il browser al login Battle.net.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextTheme text = Theme.of(context).textTheme;
    final AsyncValue<bool> status = ref.watch(bnetStatusProvider);

    return Scaffold(
      body: Center(
        // Su schermi larghi il contenuto non si allarga oltre 420 px.
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'WoW Looter',
                  style: text.displaySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Raid e loot di WoW Classic',
                  style: text.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                // `when` obbliga a gestire tutti e tre gli stati.
                status.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (Object error, StackTrace stackTrace) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        error is ApiException
                            ? error.message
                            : 'Qualcosa è andato storto',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton(
                        // `invalidate` scarta il risultato e rifà la chiamata.
                        onPressed: () => ref.invalidate(bnetStatusProvider),
                        child: const Text('Riprova'),
                      ),
                    ],
                  ),
                  data: (bool enabled) => enabled
                      ? FilledButton(
                          // `ref.read` = azione ora, senza ascoltare i cambi.
                          // Il browser lascia l'app per Battle.net e al ritorno
                          // `main()` apre la sessione: qui non c'è altro.
                          onPressed: () {
                            final Uri loginUri = ref
                                .read(authRepositoryProvider)
                                .bnetLoginUri(returnTo: Uri.base.origin);
                            ref.read(urlOpenerProvider)(loginUri);
                          },
                          child: const Text('Accedi con Battle.net'),
                        )
                      : const Text(
                          'Il login Battle.net non è attivo sul server',
                          textAlign: TextAlign.center,
                        ),
                ),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: () => context.go(AppRoutes.staffLogin),
                  child: const Text('Accesso staff'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
