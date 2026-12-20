import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'router.dart';
import 'theme/app_background.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'theme/theme_pref.dart';

/// Widget radice dell'app: collega tema, sfondo e router a `MaterialApp`.
///
/// `ConsumerWidget` è uno `StatelessWidget` che riceve anche un `ref`
/// per leggere i provider. Il router lo crea il provider una volta sola,
/// quindi non serve più uno `StatefulWidget` per tenerlo.
class WowLooterApp extends ConsumerWidget {
  const WowLooterApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool webFonts = ref.watch(useWebFontsProvider);

    return MaterialApp.router(
      title: 'WoW Looter',
      // La fascetta rossa "DEBUG" in alto a destra copre i pulsanti
      // dell'intestazione (compare solo in modalità debug).
      debugShowCheckedModeBanner: false,
      // `theme` vale per la modalità "giorno", `darkTheme` per "notte":
      // quale usare lo decide `themeMode` (sistema, giorno o notte).
      theme: buildTheme(AppColors.lichKing, webFonts: webFonts),
      darkTheme: buildTheme(AppColors.deathwing, webFonts: webFonts),
      themeMode: ref.watch(themePrefProvider).mode,
      routerConfig: ref.watch(routerProvider),
      // `builder` avvolge *tutte* le schermate: qui ci metto lo sfondo.
      // È dentro il tema, quindi `AppBackground` può leggere i colori.
      builder: (BuildContext context, Widget? child) =>
          AppBackground(child: child ?? const SizedBox.shrink()),
    );
  }
}
