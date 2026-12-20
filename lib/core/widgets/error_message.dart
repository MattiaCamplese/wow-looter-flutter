import 'package:material_ui/material_ui.dart';

import '../api_client.dart';

/// Messaggio d'errore centrato con il pulsante "Riprova".
/// Se l'errore è un `ApiException` mostra il suo messaggio, altrimenti uno
/// generico: il testo tecnico di un errore imprevisto non è per l'utente.
class ErrorMessage extends StatelessWidget {
  const ErrorMessage({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String message = error is ApiException
        ? (error as ApiException).message
        : 'Qualcosa è andato storto';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.error_outline, color: colors.error, size: 40),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.error),
            ),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Riprova')),
          ],
        ),
      ),
    );
  }
}
