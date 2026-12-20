import '../../../core/api_client.dart';
import '../../../core/formatting.dart';
import '../domain/raid.dart';

/// Le chiamate del backend sui raid (per ora solo lettura).
class RaidsRepository {
  RaidsRepository(this._api);

  final ApiClient _api;

  /// I raid da [today] ai prossimi [days] giorni (`GET /api/events?from&to`).
  /// Il backend mostra solo quelli che l'utente può vedere: community, della
  /// sua gilda, o di altre gilde aperte ai pug.
  Future<List<Raid>> fetchUpcoming({
    required DateTime today,
    int days = 90,
  }) async {
    // `DateTime(y, m, d + days)` gestisce da solo il cambio di mese e anno.
    final DateTime end = DateTime(today.year, today.month, today.day + days);
    final List<dynamic> json = await _api.getJsonList(
      '/api/events',
      query: <String, String>{'from': isoDate(today), 'to': isoDate(end)},
    );
    return _parse(
      () => <Raid>[
        for (final dynamic item in json)
          Raid.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  /// Il dettaglio di un raid, con il roster (`GET /api/events/:id`).
  /// 404 se non esiste o non lo puoi vedere.
  Future<RaidDetail> fetchDetail(String id) async {
    final Map<String, dynamic> json = await _api.getJson('/api/events/$id');
    return _parse(() => RaidDetail.fromJson(json));
  }

  /// Esegue [build] e traduce un JSON di forma inattesa (campo mancante,
  /// tipo sbagliato) in un `ApiException`, che le schermate sanno mostrare.
  T _parse<T>(T Function() build) {
    try {
      return build();
    } on TypeError {
      throw const ApiException('Risposta del server non valida');
    } on FormatException {
      throw const ApiException('Risposta del server non valida');
    }
  }
}
