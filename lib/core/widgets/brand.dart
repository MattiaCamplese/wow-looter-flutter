import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// Sigillo di WoW Looter: un disco del colore d'accento con uno scudo. Il
/// colore lo decide il tema (blu di giorno, arancio di notte). Il sito usa le
/// spade incrociate di Lucide, che nelle icone di Material non esistono.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    final AppColors c = context.colors;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c.primary,
        // Anello d'accento tenue attorno al disco.
        border: Border.all(color: c.primary.withValues(alpha: 0.35), width: 2),
        boxShadow: AppColors.shadowCard,
      ),
      child: Icon(Icons.shield, size: size * 0.55, color: c.onPrimary),
    );
  }
}

/// Sigillo e scritta: "Wow" nel colore del testo, "Looter" nell'accento.
/// Con [showText] a `false` resta solo il sigillo (per gli schermi stretti).
class Brand extends StatelessWidget {
  const Brand({super.key, this.large = false, this.showText = true});

  final bool large;
  final bool showText;

  @override
  Widget build(BuildContext context) {
    final AppColors c = context.colors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        BrandMark(size: large ? 48 : 34),
        if (showText) ...<Widget>[
          const SizedBox(width: 10),
          // `Flexible` + `ellipsis`: se lo spazio non basta il testo si
          // accorcia invece di uscire dallo schermo (l'overflow di Flutter).
          Flexible(
            child: Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  const TextSpan(text: 'Wow'),
                  TextSpan(
                    text: 'Looter',
                    style: TextStyle(color: c.primary),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: large ? 28 : 19,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
