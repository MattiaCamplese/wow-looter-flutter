import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/current_user.dart';
import 'bnet_status_provider.dart';
import 'session_controller.dart';

/// L'utente loggato (giocatore o staff).
///
/// Guarda anche la sessione: se si esce e si rientra con un altro account, il
/// provider si ricostruisce e rilegge `/auth/me`. Senza, resterebbe l'utente
/// di prima. ≈ una `queryKey` che include il token.
final FutureProvider<CurrentUser> currentUserProvider =
    FutureProvider<CurrentUser>((Ref ref) {
      ref.watch(sessionProvider);
      return ref.watch(authRepositoryProvider).fetchCurrentUser();
    }, retry: (int retryCount, Object error) => null);
