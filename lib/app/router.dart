import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/application/pending_bnet_callback.dart';
import '../features/auth/application/session_controller.dart';
import '../features/auth/presentation/bnet_callback_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/staff_login_screen.dart';
import '../features/raids/presentation/loot_picker_screen.dart';
import '../features/raids/presentation/raid_detail_screen.dart';
import '../features/raids/presentation/raid_form_screen.dart';
import '../features/raids/presentation/raids_screen.dart';
import 'routes.dart';

/// Il router come provider: Riverpod lo crea una volta sola e lo tiene.
/// Un `ProviderScope` nuovo (per esempio in un test) ne crea uno nuovo.
final Provider<GoRouter> routerProvider = Provider<GoRouter>((Ref ref) {
  // go_router non sa nulla di Riverpod: gli serve un `Listenable` che lo
  // avvisi quando cambia qualcosa da cui dipende `redirect`.
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.listen(pendingBnetCallbackProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.login,
    refreshListenable: refresh,
    // Guardia di navigazione: ≈ una route protetta in react-router.
    redirect: (BuildContext context, GoRouterState state) {
      final bool loggedIn = ref.read(sessionProvider) != null;
      final bool hasPending = ref.read(pendingBnetCallbackProvider) != null;
      final String location = state.matchedLocation;
      final bool atLogin =
          location == AppRoutes.login || location == AppRoutes.staffLogin;
      final bool atCallback = location == AppRoutes.bnetCallback;

      if (loggedIn) {
        // Già dentro: le pagine di accesso e di ritorno non servono più.
        return (atLogin || atCallback) ? AppRoutes.raids : null;
      }
      // Fuori: la pagina di ritorno è visitabile solo se c'è un ticket o un
      // errore da mostrare. Aperta a vuoto non ha senso: si torna al login.
      if (atLogin || (atCallback && hasPending)) return null;
      return AppRoutes.login;
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.login,
        builder: (BuildContext context, GoRouterState state) =>
            const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.staffLogin,
        builder: (BuildContext context, GoRouterState state) =>
            const StaffLoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.bnetCallback,
        builder: (BuildContext context, GoRouterState state) =>
            const BnetCallbackScreen(),
      ),
      GoRoute(
        path: AppRoutes.raids,
        builder: (BuildContext context, GoRouterState state) =>
            const RaidsScreen(),
        // Rotta figlia: `/raids/:id`. La pagina si apre *sopra* l'elenco,
        // quindi c'è il tasto "indietro" ed è un indirizzo vero (si può
        // ricaricare o condividere). `:id` ≈ `/raids/:id` in react-router.
        routes: <RouteBase>[
          // `new` prima di `:id`: i percorsi si provano nell'ordine scritto.
          GoRoute(
            path: 'new',
            builder: (BuildContext context, GoRouterState state) =>
                const RaidFormScreen(),
          ),
          GoRoute(
            path: ':id',
            builder: (BuildContext context, GoRouterState state) =>
                RaidDetailScreen(raidId: state.pathParameters['id']!),
            // `/raids/:id/loot`: la scelta degli oggetti, sopra il dettaglio.
            routes: <RouteBase>[
              GoRoute(
                path: 'loot',
                builder: (BuildContext context, GoRouterState state) =>
                    LootPickerScreen(raidId: state.pathParameters['id']!),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
