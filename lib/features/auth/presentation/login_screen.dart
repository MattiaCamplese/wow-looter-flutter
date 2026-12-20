import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/api_client.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/brand.dart';
import '../application/bnet_status_provider.dart';
import 'auth_shell.dart';

/// Schermata di accesso. Chiede al backend se il login Battle.net è attivo
/// e mostra i tre stati: caricamento, errore (con "Riprova"), pronto.
/// Il pulsante porta il browser al login Battle.net.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextTheme text = Theme.of(context).textTheme;
    final AppColors c = context.colors;
    final AsyncValue<bool> status = ref.watch(bnetStatusProvider);

    return AuthShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Center(child: Brand(large: true)),
          const SizedBox(height: 16),
          Text(
            'Raid e loot di WoW Classic',
            style: text.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          // `when` obbliga a gestire tutti e tre gli stati.
          status.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (Object error, StackTrace stackTrace) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  error is ApiException
                      ? error.message
                      : 'Qualcosa è andato storto',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: c.danger,
                    fontWeight: FontWeight.w600,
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
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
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
                : Text(
                    'Il login Battle.net non è attivo sul server',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: c.muted),
                  ),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => context.go(AppRoutes.staffLogin),
            child: const Text('Accesso staff'),
          ),
        ],
      ),
    );
  }
}
