import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/application/session_controller.dart';
import '../features/auth/domain/bnet_callback.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/raids/presentation/raids_screen.dart';

/// Percorsi dell'app in un unico posto, così non sono stringhe sparse.
abstract final class AppRoutes {
  static const login = '/login';
  static const raids = '/raids';
  static const bnetCallback = bnetCallbackPath;
}

/// Il router come provider: Riverpod lo crea una volta sola e lo tiene.
/// Un `ProviderScope` nuovo (per esempio in un test) ne crea uno nuovo.
final Provider<GoRouter> routerProvider = Provider<GoRouter>((Ref ref) {
  // go_router non sa nulla di Riverpod: gli serve un `Listenable` che lo
  // avvisi quando la sessione cambia, per rieseguire `redirect`.
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.login,
    refreshListenable: refresh,
    // Guardia di navigazione: ≈ una route protetta in react-router.
    redirect: (BuildContext context, GoRouterState state) {
      final bool loggedIn = ref.read(sessionProvider) != null;
      final bool atLogin = state.matchedLocation == AppRoutes.login;

      if (!loggedIn && !atLogin) return AppRoutes.login;
      if (loggedIn && atLogin) return AppRoutes.raids;
      return null; // nessun reindirizzamento
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.login,
        builder: (BuildContext context, GoRouterState state) =>
            const LoginScreen(),
      ),
      // Pagina di ritorno da Battle.net: main() ha già letto il token e aperto
      // la sessione, quindi qui basta andare avanti. Se la sessione non c'è
      // (ticket, errore) la guardia qui sopra rimanda al login.
      GoRoute(
        path: AppRoutes.bnetCallback,
        redirect: (BuildContext context, GoRouterState state) =>
            AppRoutes.raids,
      ),
      GoRoute(
        path: AppRoutes.raids,
        builder: (BuildContext context, GoRouterState state) =>
            const RaidsScreen(),
      ),
    ],
  );
});
