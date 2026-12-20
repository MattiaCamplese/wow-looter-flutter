import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Se caricare i font da Internet (Nunito Sans, via `google_fonts`).
/// Nei test si spegne: lì la rete non c'è e il pacchetto darebbe errore.
final Provider<bool> useWebFontsProvider = Provider<bool>((Ref ref) => true);

/// Costruisce il `ThemeData` di un tema a partire dai suoi colori.
///
/// È il punto che traduce il design del sito (token CSS) nel sistema di
/// Flutter: ogni `*Theme` qui sotto dà lo stile di default a un tipo di
/// componente, così le schermate usano `FilledButton`, `Card`, `TextField`…
/// senza ripetere colori e raggi. In React sarebbe il file di configurazione
/// di Tailwind o il tema di una libreria di componenti.
ThemeData buildTheme(AppColors c, {bool webFonts = true}) {
  const control = BorderRadius.all(Radius.circular(AppColors.radiusControl));
  const card = BorderRadius.all(Radius.circular(AppColors.radiusCard));
  const dialog = BorderRadius.all(Radius.circular(AppColors.radiusDialog));

  final scheme = ColorScheme.dark(
    primary: c.primary,
    onPrimary: c.onPrimary,
    // "soft" del sito: fondo tenue con testo del colore d'accento. Lo usano
    // `FilledButton.tonal` e le chip selezionate.
    secondaryContainer: c.primarySoft,
    onSecondaryContainer: c.primary,
    primaryContainer: c.primarySoft,
    onPrimaryContainer: c.primary,
    surface: c.panel,
    onSurface: c.text,
    onSurfaceVariant: c.muted,
    surfaceContainerHighest: c.surfaceRaised,
    outline: c.borderStrong,
    outlineVariant: c.border,
    error: c.danger,
    onError: c.onPrimary,
    errorContainer: c.dangerSoft,
    onErrorContainer: c.danger,
    surfaceTint: Colors.transparent,
  );

  final textTheme = _textTheme(c, webFonts: webFonts);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    extensions: <ThemeExtension<dynamic>>[c],
    textTheme: textTheme,
    // Le schermate sono trasparenti: sotto c'è lo sfondo con l'immagine.
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: c.panel,
    dividerColor: c.border,
    splashFactory: InkRipple.splashFactory,

    appBarTheme: AppBarThemeData(
      backgroundColor: c.surfaceRaised,
      foregroundColor: c.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      // Filo sottile in fondo, come l'intestazione del sito.
      shape: Border(bottom: BorderSide(color: c.border)),
      titleTextStyle: textTheme.titleLarge,
      iconTheme: IconThemeData(color: c.muted),
    ),

    cardTheme: CardThemeData(
      color: c.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: card,
        side: BorderSide(color: c.border),
      ),
    ),

    // --- Pulsanti: primario, secondario, "soft" e testo del sito ---------
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        disabledBackgroundColor: c.primary.withValues(alpha: 0.35),
        disabledForegroundColor: c.onPrimary.withValues(alpha: 0.6),
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: const RoundedRectangleBorder(borderRadius: control),
        textStyle: textTheme.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: c.surfaceRaised,
        foregroundColor: c.text,
        disabledForegroundColor: c.faint,
        side: BorderSide(color: c.borderStrong),
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: const RoundedRectangleBorder(borderRadius: control),
        textStyle: textTheme.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.primary,
        disabledForegroundColor: c.faint,
        minimumSize: const Size(0, 40),
        shape: const RoundedRectangleBorder(borderRadius: control),
        textStyle: textTheme.labelLarge,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: c.muted,
        shape: const RoundedRectangleBorder(borderRadius: control),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.primary,
      foregroundColor: c.onPrimary,
      extendedTextStyle: textTheme.labelLarge,
      shape: const RoundedRectangleBorder(borderRadius: card),
    ),

    // --- Campi di testo -------------------------------------------------
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: c.surfaceRaised,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      labelStyle: TextStyle(color: c.muted),
      floatingLabelStyle: TextStyle(color: c.primary),
      hintStyle: TextStyle(color: c.faint),
      helperStyle: TextStyle(color: c.muted),
      errorStyle: TextStyle(color: c.danger, fontWeight: FontWeight.w600),
      prefixIconColor: c.muted,
      border: OutlineInputBorder(
        borderRadius: control,
        borderSide: BorderSide(color: c.borderStrong),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: control,
        borderSide: BorderSide(color: c.borderStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: control,
        borderSide: BorderSide(color: c.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: control,
        borderSide: BorderSide(color: c.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: control,
        borderSide: BorderSide(color: c.danger, width: 1.5),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: control,
        borderSide: BorderSide(color: c.border),
      ),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      textStyle: textTheme.bodyMedium,
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll<Color>(c.panel),
        surfaceTintColor: const WidgetStatePropertyAll<Color>(
          Colors.transparent,
        ),
        shape: WidgetStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(
            borderRadius: control,
            side: BorderSide(color: c.borderStrong),
          ),
        ),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color?>(
        (Set<WidgetState> states) =>
            states.contains(WidgetState.selected) ? c.primary : null,
      ),
      checkColor: WidgetStatePropertyAll<Color>(c.onPrimary),
      side: BorderSide(color: c.borderStrong, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),

    // --- Chip, badge, menu, finestre ------------------------------------
    chipTheme: ChipThemeData(
      backgroundColor: c.subtle,
      selectedColor: c.primarySoft,
      disabledColor: c.subtle,
      side: BorderSide(color: c.border),
      shape: const RoundedRectangleBorder(borderRadius: control),
      labelStyle: textTheme.labelMedium?.copyWith(color: c.text),
      secondaryLabelStyle: textTheme.labelMedium?.copyWith(color: c.primary),
      checkmarkColor: c.primary,
      iconTheme: IconThemeData(color: c.muted, size: 16),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.panel,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: control,
        side: BorderSide(color: c.borderStrong),
      ),
      textStyle: textTheme.bodyMedium,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.panel,
      surfaceTintColor: Colors.transparent,
      // Filo d'accento attorno alle finestre ("modal-glow" del sito).
      shape: RoundedRectangleBorder(
        borderRadius: dialog,
        side: BorderSide(color: c.primary.withValues(alpha: 0.30)),
      ),
      titleTextStyle: textTheme.headlineSmall,
      contentTextStyle: textTheme.bodyMedium,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.panel,
      contentTextStyle: textTheme.bodyMedium,
      actionTextColor: c.primary,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: control,
        side: BorderSide(color: c.borderStrong),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: c.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.borderStrong),
      ),
      textStyle: textTheme.bodySmall?.copyWith(color: c.text),
    ),
    dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
    listTileTheme: ListTileThemeData(
      iconColor: c.muted,
      textColor: c.text,
      subtitleTextStyle: textTheme.bodySmall,
    ),
    expansionTileTheme: ExpansionTileThemeData(
      iconColor: c.primary,
      collapsedIconColor: c.muted,
      textColor: c.text,
      collapsedTextColor: c.text,
      // Senza le linee sopra e sotto che Material aggiunge di suo.
      shape: const Border(),
      collapsedShape: const Border(),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.primary,
      linearTrackColor: c.subtle,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.primary,
      selectionColor: c.primary.withValues(alpha: 0.30),
    ),
  );
}

/// La scala tipografica del sito: Nunito Sans, con titoli molto marcati
/// (800 e 900) e testo corrente leggero.
TextTheme _textTheme(AppColors c, {required bool webFonts}) {
  TextStyle style(
    double size,
    FontWeight weight, {
    double? height,
    double letterSpacing = 0,
    Color? color,
  }) => TextStyle(
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: letterSpacing * size,
    color: color ?? c.text,
  );

  final base = TextTheme(
    // "display" del sito: titoli di pagina, 44 px, peso 900.
    displaySmall: style(
      44,
      FontWeight.w900,
      height: 1.05,
      letterSpacing: -0.025,
    ),
    // "title": titoli di finestra e sezione.
    headlineMedium: style(
      26,
      FontWeight.w800,
      height: 1.15,
      letterSpacing: -0.015,
    ),
    headlineSmall: style(
      22,
      FontWeight.w800,
      height: 1.2,
      letterSpacing: -0.01,
    ),
    titleLarge: style(20, FontWeight.w800, height: 1.2, letterSpacing: -0.01),
    // "heading": titoli delle card.
    titleMedium: style(17, FontWeight.w800, height: 1.3, letterSpacing: -0.005),
    titleSmall: style(14, FontWeight.w700, height: 1.3),
    bodyLarge: style(16, FontWeight.w400, height: 1.4, color: c.muted),
    bodyMedium: style(14, FontWeight.w400, height: 1.4),
    // Note e testi secondari.
    bodySmall: style(12, FontWeight.w400, height: 1.35, color: c.muted),
    // "label": etichette di campi e pulsanti, 13 px bold.
    labelLarge: style(14, FontWeight.w700),
    labelMedium: style(13, FontWeight.w700, height: 1.25),
    labelSmall: style(11, FontWeight.w700),
  );

  return webFonts ? GoogleFonts.nunitoSansTextTheme(base) : base;
}
