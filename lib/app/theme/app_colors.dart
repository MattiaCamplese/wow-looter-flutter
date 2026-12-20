import 'package:material_ui/material_ui.dart';

/// I colori dell'app, in un unico posto.
///
/// È una `ThemeExtension`: un modo di Flutter per aggiungere al `ThemeData`
/// dati propri, oltre al `ColorScheme`. È l'equivalente delle variabili CSS
/// del sito (`--color-primary`, `--color-surface`…), che il sito ridefinisce
/// sotto la classe `.dark`: qui ci sono due istanze, [lichKing] e [deathwing],
/// e le schermate leggono sempre `context.colors`, mai un colore fisso.
///
/// I valori sono quelli di `frontend/src/index.css` del progetto wow-looter.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.name,
    required this.bg,
    required this.surface,
    required this.surfaceRaised,
    required this.panel,
    required this.subtle,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.muted,
    required this.faint,
    required this.ring,
    required this.primary,
    required this.primaryHover,
    required this.primarySoft,
    required this.onPrimary,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.info,
    required this.tentative,
    required this.tentativeSoft,
    required this.bench,
    required this.benchSoft,
    required this.gold,
    required this.night,
    required this.loginPanel,
    required this.veil,
    required this.backgroundImage,
    required this.backgroundImageSmall,
    required this.backgroundAlignment,
  });

  final String name;

  /// Fondo della pagina, dietro l'immagine.
  final Color bg;

  /// Superficie di vetro: translucida, sta sopra l'immagine.
  final Color surface;

  /// Superficie rialzata (campi, pulsanti secondari, menu).
  final Color surfaceRaised;

  /// Finestre e menu: sempre opachi.
  final Color panel;
  final Color subtle;
  final Color border;
  final Color borderStrong;

  final Color text;
  final Color muted;

  /// Testo terziario (segnaposto, note).
  final Color faint;

  /// Anello del focus da tastiera.
  final Color ring;

  final Color primary;
  final Color primaryHover;
  final Color primarySoft;

  /// Testo sopra il colore primario (scuro: i primari sono chiari).
  final Color onPrimary;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final Color info;

  /// "Forse" (ciano) e panchina (grigio acciaio).
  final Color tentative;
  final Color tentativeSoft;
  final Color bench;
  final Color benchSoft;
  final Color gold;

  /// Blu/marrone notte: sfondo di intestazioni e testo sui badge colorati.
  final Color night;

  /// Pannello del login, sopra l'immagine a tutto schermo.
  final Color loginPanel;

  /// Gradiente scuro sopra l'immagine di sfondo (dall'alto al basso).
  final List<Color> veil;
  final String backgroundImage;
  final String backgroundImageSmall;
  final Alignment backgroundAlignment;

  // --- Valori uguali nei due temi -------------------------------------

  /// Raggi: controlli 10, card 14, finestre 20 (come il sito).
  static const double radiusControl = 10;
  static const double radiusCard = 14;
  static const double radiusDialog = 20;

  /// Ombra delle card, tinta del colore dello sfondo.
  static const List<BoxShadow> shadowCard = <BoxShadow>[
    BoxShadow(color: Color(0x4D000000), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(
      color: Color(0x8C020617),
      blurRadius: 20,
      spreadRadius: -6,
      offset: Offset(0, 6),
    ),
  ];

  /// Ombra di una card cliccabile con il mouse sopra: più ampia e profonda,
  /// perché la card si è sollevata.
  static const List<BoxShadow> shadowCardHover = <BoxShadow>[
    BoxShadow(color: Color(0x4D000000), blurRadius: 3, offset: Offset(0, 2)),
    BoxShadow(
      color: Color(0xA6020617),
      blurRadius: 32,
      spreadRadius: -6,
      offset: Offset(0, 14),
    ),
  ];

  /// Ombra profonda di finestre e pannelli.
  static const List<BoxShadow> shadowDialog = <BoxShadow>[
    BoxShadow(
      color: Color(0xBF020617),
      blurRadius: 72,
      spreadRadius: -12,
      offset: Offset(0, 28),
    ),
  ];

  /// Colori della qualità degli oggetti in WoW (uguali nei due temi).
  static const Color qualityPoor = Color(0xFF9D9D9D);
  static const Color qualityCommon = Color(0xFFFFFFFF);
  static const Color qualityUncommon = Color(0xFF1EFF00);
  static const Color qualityRare = Color(0xFF0070DD);
  static const Color qualityEpic = Color(0xFFA335EE);
  static const Color qualityLegendary = Color(0xFFFF8000);

  /// Tema "giorno", **Lich King**: vetro slate sul tramonto, accento blu.
  static const AppColors lichKing = AppColors(
    name: 'Lich King',
    bg: Color(0xFF0F172A),
    surface: Color.fromRGBO(15, 23, 42, 0.74),
    surfaceRaised: Color.fromRGBO(30, 41, 59, 0.92),
    panel: Color(0xFF1E293B),
    subtle: Color.fromRGBO(148, 163, 184, 0.10),
    border: Color.fromRGBO(148, 163, 184, 0.20),
    borderStrong: Color.fromRGBO(148, 163, 184, 0.34),
    text: Color(0xFFF1F5F9),
    muted: Color(0xFFCBD5E1),
    faint: Color(0xFF94A3B8),
    ring: Color(0xFF93C5FD),
    primary: Color(0xFF60A5FA),
    primaryHover: Color(0xFF93C5FD),
    primarySoft: Color.fromRGBO(96, 165, 250, 0.18),
    onPrimary: Color(0xFF0B1220),
    success: Color(0xFF4ADE80),
    successSoft: Color.fromRGBO(74, 222, 128, 0.16),
    warning: Color(0xFFFBBF24),
    warningSoft: Color.fromRGBO(251, 191, 36, 0.16),
    danger: Color(0xFFF87171),
    dangerSoft: Color.fromRGBO(248, 113, 113, 0.16),
    info: Color(0xFF7DD3FC),
    tentative: Color(0xFF22D3EE),
    tentativeSoft: Color.fromRGBO(34, 211, 238, 0.15),
    bench: Color(0xFF94A3B8),
    benchSoft: Color.fromRGBO(148, 163, 184, 0.16),
    gold: Color(0xFFFACC15),
    night: Color(0xFF0B1220),
    loginPanel: Color.fromRGBO(15, 23, 42, 0.74),
    veil: <Color>[
      Color.fromRGBO(15, 23, 42, 0.30),
      Color.fromRGBO(15, 23, 42, 0.52),
      Color.fromRGBO(15, 23, 42, 0.84),
    ],
    backgroundImage: 'assets/images/backgrounds/bg-lichking.webp',
    backgroundImageSmall: 'assets/images/backgrounds/bg-lichking-sm.webp',
    // "30% 30%" in CSS: 30% da sinistra, 30% dall'alto.
    backgroundAlignment: Alignment(-0.4, -0.4),
  );

  /// Tema "notte", **Deathwing**: braci e lava, accento arancio.
  static const AppColors deathwing = AppColors(
    name: 'Deathwing',
    bg: Color(0xFF110A07),
    surface: Color.fromRGBO(30, 20, 14, 0.76),
    surfaceRaised: Color.fromRGBO(42, 28, 20, 0.92),
    panel: Color(0xFF1B120D),
    subtle: Color.fromRGBO(255, 170, 110, 0.065),
    border: Color.fromRGBO(255, 180, 130, 0.13),
    borderStrong: Color.fromRGBO(255, 180, 130, 0.24),
    text: Color(0xFFF6ECE2),
    muted: Color(0xFFBBA490),
    faint: Color(0xFF9A8573),
    ring: Color(0xFFFF9A52),
    primary: Color(0xFFFF8A3D),
    primaryHover: Color(0xFFFFA463),
    primarySoft: Color.fromRGBO(255, 138, 61, 0.15),
    onPrimary: Color(0xFF1C0D04),
    success: Color(0xFF4CC63F),
    successSoft: Color.fromRGBO(76, 198, 63, 0.15),
    warning: Color(0xFFFFB44F),
    warningSoft: Color.fromRGBO(255, 180, 79, 0.14),
    danger: Color(0xFFFF6A52),
    dangerSoft: Color.fromRGBO(255, 95, 71, 0.15),
    info: Color(0xFF8FB4EC),
    tentative: Color(0xFF5FCFE0),
    tentativeSoft: Color.fromRGBO(95, 207, 224, 0.13),
    bench: Color(0xFFAAB3BF),
    benchSoft: Color.fromRGBO(170, 179, 191, 0.12),
    gold: Color(0xFFFFCC4D),
    night: Color(0xFF150C08),
    loginPanel: Color.fromRGBO(20, 12, 8, 0.74),
    veil: <Color>[
      Color.fromRGBO(17, 10, 7, 0.32),
      Color.fromRGBO(17, 10, 7, 0.60),
      Color.fromRGBO(17, 10, 7, 0.88),
    ],
    backgroundImage: 'assets/images/backgrounds/bg-deathwing.webp',
    backgroundImageSmall: 'assets/images/backgrounds/bg-deathwing-sm.webp',
    // "center 30%".
    backgroundAlignment: Alignment(0, -0.4),
  );

  /// Non si "sfuma" tra i due temi: si passa dall'uno all'altro con una
  /// scelta netta (il cambio di tema è un tocco, non un'animazione).
  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return t < 0.5 ? this : other;
  }

  @override
  AppColors copyWith() => this;
}

/// `context.colors` al posto di `Theme.of(context).extension<AppColors>()!`.
extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
