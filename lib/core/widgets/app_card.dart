import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// Card "di vetro": superficie translucida e sfocata sopra lo sfondo, con
/// filo sottile e ombra. È la `Card` `glass` del sito.
///
/// Si fa a strati, dall'esterno: ombra → ritaglio ad angoli tondi → sfocatura
/// di ciò che sta *dietro* (`BackdropFilter`) → fondo e bordo → contenuto.
/// L'ombra sta fuori dal ritaglio, altrimenti verrebbe tagliata.
///
/// Se è cliccabile ([onTap]) e il mouse ci passa sopra, si solleva di 3 px
/// con ombra e bordo più marcati: è il `card-hover` del sito, che lì è una
/// transizione CSS. Qui serve uno stato (`hover`), quindi un `StatefulWidget`
/// e un `AnimatedContainer`, che anima da solo il passaggio tra due valori.
class AppCard extends StatefulWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;

  /// Se c'è, la card è cliccabile (effetto onda e passaggio del mouse).
  final VoidCallback? onTap;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final AppColors c = context.colors;
    // Solo una card cliccabile si solleva: le altre sono contenitori.
    final bool lifted = _hover && widget.onTap != null;
    const BorderRadius radius = BorderRadius.all(
      Radius.circular(AppColors.radiusCard),
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      margin: widget.margin,
      transform: Matrix4.translationValues(0, lifted ? -3 : 0, 0),
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: lifted ? AppColors.shadowCardHover : AppColors.shadowCard,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: radius,
              border: Border.all(color: lifted ? c.borderStrong : c.border),
            ),
            // `Material` serve a `InkWell` per disegnare l'onda.
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: widget.onTap,
                // `onHover` dice quando il mouse entra o esce dalla card.
                onHover: (bool value) => setState(() => _hover = value),
                borderRadius: radius,
                hoverColor: c.primarySoft.withValues(alpha: 0.5),
                child: Padding(padding: widget.padding, child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
