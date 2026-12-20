import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'router.dart';
import 'theme.dart';

/// Widget radice dell'app: collega tema e router a `MaterialApp`.
class WowLooterApp extends StatefulWidget {
  const WowLooterApp({super.key});

  @override
  State<WowLooterApp> createState() => _WowLooterAppState();
}

class _WowLooterAppState extends State<WowLooterApp> {
  // Creato una sola volta per la vita del widget. Se lo creassimo dentro
  // build(), ogni ricostruzione ripartirebbe dalla pagina iniziale.
  late final GoRouter _router = buildRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'WoW Looter',
      theme: buildTheme(),
      routerConfig: _router,
    );
  }
}
