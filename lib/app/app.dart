import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'router.dart';
import 'theme.dart';

/// Widget radice dell'app: collega tema e router a `MaterialApp`.
///
/// `ConsumerWidget` è uno `StatelessWidget` che riceve anche un `ref`
/// per leggere i provider. Il router lo crea il provider una volta sola,
/// quindi non serve più uno `StatefulWidget` per tenerlo.
class WowLooterApp extends ConsumerWidget {
  const WowLooterApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'WoW Looter',
      theme: buildTheme(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
