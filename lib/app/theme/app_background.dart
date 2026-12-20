import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Lo sfondo dell'app: l'immagine del tema a tutto schermo con un velo scuro
/// sopra, come `body::before` del sito.
///
/// Sta *dietro* tutte le schermate (si inserisce nel `builder` di
/// `MaterialApp`), che hanno lo sfondo trasparente.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppColors c = context.colors;
    // Su schermi stretti l'immagine più piccola (come il sito: <= 768 px).
    final bool small = MediaQuery.sizeOf(context).width <= 768;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        ColoredBox(color: c.bg),
        Image.asset(
          small ? c.backgroundImageSmall : c.backgroundImage,
          fit: BoxFit.cover,
          alignment: small ? const Alignment(0, -0.4) : c.backgroundAlignment,
          // Se l'immagine non si carica resta il colore pieno.
          errorBuilder: (BuildContext context, Object error, StackTrace? s) =>
              const SizedBox.shrink(),
        ),
        // Il velo: più scuro in basso, dove sta il contenuto.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: c.veil,
              stops: const <double>[0, 0.45, 1],
            ),
          ),
        ),
        child,
      ],
    );
  }
}
