import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// Card "di vetro": superficie translucida e sfocata sopra lo sfondo, con
/// filo sottile e ombra. È la `Card` `glass` del sito.
///
/// Si fa a strati, dall'esterno: ombra → ritaglio ad angoli tondi → sfocatura
/// di ciò che sta *dietro* (`BackdropFilter`) → fondo e bordo → contenuto.
/// L'ombra sta fuori dal ritaglio, altrimenti verrebbe tagliata.
class AppCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final AppColors c = context.colors;
    const BorderRadius radius = BorderRadius.all(
      Radius.circular(AppColors.radiusCard),
    );

    return Container(
      margin: margin,
      decoration: const BoxDecoration(
        borderRadius: radius,
        boxShadow: AppColors.shadowCard,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: radius,
              border: Border.all(color: c.border),
            ),
            // `Material` serve a `InkWell` per disegnare l'onda.
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                hoverColor: c.primarySoft.withValues(alpha: 0.5),
                child: Padding(padding: padding, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
