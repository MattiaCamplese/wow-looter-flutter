import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/bnet_character.dart';
import 'bnet_status_provider.dart';

/// I personaggi dell'account per un dato ticket.
///
/// `.family` = provider con un parametro (qui il ticket): una cache separata
/// per ogni valore. ≈ `useQuery({ queryKey: ['characters', ticket], ... })`.
final bnetCharactersProvider = FutureProvider.family<BnetCharacters, String>(
  (Ref ref, String ticket) =>
      ref.watch(authRepositoryProvider).fetchBnetCharacters(ticket),
  // Un ticket scaduto non si "ritenta": si mostra l'errore subito.
  retry: (int retryCount, Object error) => null,
);
