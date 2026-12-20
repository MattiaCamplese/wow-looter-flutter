import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/session_controller.dart';

/// Schermata di accesso. Per ora il pulsante apre una sessione finta:
/// il vero login Battle.net arriva in un passo successivo.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextTheme text = Theme.of(context).textTheme;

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
                FilledButton(
                  // `ref.read` = "fai un'azione ora", senza ascoltare i cambi.
                  // La navigazione la decide il router in base alla sessione.
                  onPressed: () =>
                      ref.read(sessionProvider.notifier).signIn('token-finto'),
                  child: const Text('Accedi con Battle.net'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
