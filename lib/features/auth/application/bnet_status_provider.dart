import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/auth_repository.dart';

final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>(
      (Ref ref) => AuthRepository(ref.watch(apiClientProvider)),
    );

/// Stato del login Battle.net sul backend, come `AsyncValue<bool>`:
/// in caricamento, errore oppure dato. ≈ il risultato di `useQuery`
/// (`isLoading` / `error` / `data`) in un solo oggetto.
final FutureProvider<bool> bnetStatusProvider = FutureProvider<bool>(
  (Ref ref) => ref.watch(authRepositoryProvider).isBattleNetEnabled(),
  // Riverpod 3 ripete da solo le chiamate fallite. Qui lo spengo: vogliamo
  // mostrare l'errore subito e lasciare il "Riprova" all'utente.
  retry: (int retryCount, Object error) => null,
);
