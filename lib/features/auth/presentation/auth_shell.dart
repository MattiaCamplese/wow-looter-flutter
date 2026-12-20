import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/theme_toggle.dart';

/// La cornice delle schermate di accesso: un pannello di vetro al centro
/// dello sfondo, con il pulsante del tema in alto a destra. È l'`AuthShell`
/// del sito (`login-panel modal-glow rounded-dialog`).
class AuthShell extends StatelessWidget {
  const AuthShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppColors c = context.colors;
    // Su schermi stretti il pannello ha meno aria attorno al contenuto.
    final bool narrow = MediaQuery.sizeOf(context).width < 480;
    const BorderRadius radius = BorderRadius.all(
      Radius.circular(AppColors.radiusDialog),
    );

    return Scaffold(
      body: Stack(
        children: <Widget>[
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 448),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    borderRadius: radius,
                    boxShadow: AppColors.shadowDialog,
                  ),
                  child: ClipRRect(
                    borderRadius: radius,
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.loginPanel,
                          borderRadius: radius,
                          // Filo d'accento attorno al pannello ("modal-glow").
                          border: Border.all(
                            color: Color.alphaBlend(
                              c.primary.withValues(alpha: 0.30),
                              c.border,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(narrow ? 20 : 32),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Positioned(
            top: 8,
            right: 8,
            child: SafeArea(child: ThemeToggleButton()),
          ),
        ],
      ),
    );
  }
}
