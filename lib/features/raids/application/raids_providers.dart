import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/raids_repository.dart';
import '../domain/raid.dart';

final Provider<RaidsRepository> raidsRepositoryProvider =
    Provider<RaidsRepository>(
      (Ref ref) => RaidsRepository(ref.watch(apiClientProvider)),
    );

/// I raid dei prossimi 90 giorni.
/// Per aggiornarli: `ref.invalidate(upcomingRaidsProvider)`.
final FutureProvider<List<Raid>> upcomingRaidsProvider =
    FutureProvider<List<Raid>>(
      (Ref ref) => ref
          .watch(raidsRepositoryProvider)
          .fetchUpcoming(today: DateTime.now()),
      // Gli errori si mostrano subito, con "Riprova" (niente ripetizioni
      // automatiche di Riverpod 3).
      retry: (int retryCount, Object error) => null,
    );

/// Il dettaglio di un raid. `autoDispose` = la cache si butta quando nessuna
/// schermata lo guarda: riaprendo il raid si rilegge il roster aggiornato.
final raidDetailProvider = FutureProvider.autoDispose
    .family<RaidDetail, String>(
      (Ref ref, String id) =>
          ref.watch(raidsRepositoryProvider).fetchDetail(id),
      retry: (int retryCount, Object error) => null,
    );
