import '../features/auth/domain/bnet_callback.dart';

/// Percorsi dell'app in un unico posto, così non sono stringhe sparse.
/// Sta in un file a sé perché li usano sia il router sia le schermate:
/// se stesse in `router.dart` (che importa le schermate) si
/// creerebbe un giro di import.
abstract final class AppRoutes {
  static const login = '/login';
  static const raids = '/raids';
  static const bnetCallback = bnetCallbackPath;

  /// Indirizzo del dettaglio di un raid, es. `/raids/3f2a…`.
  static String raidDetail(String id) => '$raids/$id';

  /// Scelta del loot di un raid, es. `/raids/3f2a…/loot`.
  static String raidLoot(String id) => '$raids/$id/loot';
}
