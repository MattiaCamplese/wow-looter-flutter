import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/application/session_controller.dart';

/// Elenco dei raid. Per ora è un segnaposto: i dati arrivano dal backend
/// in un passo successivo.
class RaidsScreen extends ConsumerWidget {
  const RaidsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Raid'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Esci',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(sessionProvider.notifier).signOut(),
          ),
        ],
      ),
      body: const Center(child: Text('Qui ci saranno i raid')),
    );
  }
}
