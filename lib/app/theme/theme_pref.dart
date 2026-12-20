import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/storage.dart';

/// Cosa sceglie l'utente: seguire il sistema, tema giorno o tema notte.
/// Come il pulsante del sito (sistema / giorno / notte).
enum ThemePref {
  system('Sistema'),
  light('Giorno'),
  dark('Notte');

  const ThemePref(this.label);

  final String label;

  /// Il `ThemeMode` di Flutter che corrisponde: con `light` si usa `theme`
  /// (Lich King), con `dark` si usa `darkTheme` (Deathwing).
  ThemeMode get mode => switch (this) {
    ThemePref.system => ThemeMode.system,
    ThemePref.light => ThemeMode.light,
    ThemePref.dark => ThemeMode.dark,
  };

  /// Il prossimo nel giro sistema → giorno → notte → sistema.
  ThemePref get next => ThemePref.values[(index + 1) % ThemePref.values.length];
}

/// La scelta del tema, salvata nel browser per le visite successive.
class ThemePrefController extends Notifier<ThemePref> {
  static const String _key = 'theme';

  @override
  ThemePref build() {
    final String? saved = ref.read(sharedPreferencesProvider).getString(_key);
    for (final ThemePref pref in ThemePref.values) {
      if (pref.name == saved) return pref;
    }
    return ThemePref.system;
  }

  void set(ThemePref pref) {
    state = pref;
    ref.read(sharedPreferencesProvider).setString(_key, pref.name);
  }

  void cycle() => set(state.next);
}

final NotifierProvider<ThemePrefController, ThemePref> themePrefProvider =
    NotifierProvider<ThemePrefController, ThemePref>(ThemePrefController.new);
