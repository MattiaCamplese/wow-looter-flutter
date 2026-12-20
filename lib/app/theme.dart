import 'package:material_ui/material_ui.dart';

/// Tema scuro con il colore oro tipico di WoW.
///
/// `ColorScheme.fromSeed` genera da un solo colore un'intera palette
/// coerente (primario, sfondi, testi): non servono decine di costanti.
ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFFC8A24A),
      brightness: Brightness.dark,
    ),
  );
}
