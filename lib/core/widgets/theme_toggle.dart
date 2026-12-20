import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/theme_pref.dart';

/// Pulsante per cambiare tema: a ogni tocco passa a sistema → giorno → notte.
/// L'icona mostra la scelta attuale, il suggerimento dice quale.
class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemePref pref = ref.watch(themePrefProvider);

    return IconButton(
      tooltip: 'Tema: ${pref.label}',
      icon: Icon(switch (pref) {
        ThemePref.system => Icons.brightness_auto,
        ThemePref.light => Icons.light_mode,
        ThemePref.dark => Icons.dark_mode,
      }),
      onPressed: () => ref.read(themePrefProvider.notifier).cycle(),
    );
  }
}
