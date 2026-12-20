import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/presentation/login_screen.dart';
import '../features/raids/presentation/raids_screen.dart';

/// Percorsi dell'app in un unico posto, così non sono stringhe sparse.
abstract final class AppRoutes {
  static const login = '/login';
  static const raids = '/raids';
}

/// Crea il router. È una funzione (non una variabile globale) per dare
/// a ogni test un router nuovo, con la posizione iniziale pulita.
GoRouter buildRouter() {
  return GoRouter(
    initialLocation: AppRoutes.login,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.login,
        builder: (BuildContext context, GoRouterState state) =>
            const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.raids,
        builder: (BuildContext context, GoRouterState state) =>
            const RaidsScreen(),
      ),
    ],
  );
}
