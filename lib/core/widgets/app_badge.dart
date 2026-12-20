import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// Etichetta piccola e colorata (stato, ambito, "Chiuso"…).
///
/// Due forme, come sul sito:
/// - [AppBadge.soft]: fondo tenue e testo del colore (`bg-success-soft text-success`);
/// - [AppBadge.solid]: fondo pieno e testo scuro (`bg-success text-night`),
///   per lo stato che deve saltare all'occhio.
class AppBadge extends StatelessWidget {
  const AppBadge.soft({
    super.key,
    required this.label,
    required this.color,
    required this.softColor,
    this.icon,
  }) : _solid = false;

  const AppBadge.solid({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  }) : softColor = null,
       _solid = true;

  final String label;
  final Color color;
  final Color? softColor;
  final IconData? icon;
  final bool _solid;

  @override
  Widget build(BuildContext context) {
    final AppColors c = context.colors;
    final Color foreground = _solid ? c.night : color;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: _solid ? color : softColor,
        borderRadius: BorderRadius.circular(6),
        border: _solid
            ? null
            : Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 13, color: foreground),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: foreground, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
