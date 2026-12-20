import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';

/// Elenco dei raid. Per ora è un segnaposto: i dati arrivano dal backend
/// in un passo successivo.
class RaidsScreen extends StatelessWidget {
  const RaidsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Raid'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Esci',
            icon: const Icon(Icons.logout),
            onPressed: () => context.go(AppRoutes.login),
          ),
        ],
      ),
      body: const Center(child: Text('Qui ci saranno i raid')),
    );
  }
}
