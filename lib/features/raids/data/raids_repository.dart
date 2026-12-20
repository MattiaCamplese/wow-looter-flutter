import '../../../core/api_client.dart';
import '../../../core/formatting.dart';
import '../domain/new_raid.dart';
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

  /// **Scrive.** Iscrive l'utente (o cambia la sua scelta) a un raid
  /// (`PUT /api/events/:id/signup`). Un ruolo mette "in attesa" fino alla
  /// decisione dello staff; forse, panchina e assente valgono subito.
  /// Il backend aggiorna anche la bacheca Discord del raid, se c'è.
  /// Errori: 409 se le iscrizioni sono chiuse, 403 se il raid è di una gilda
  /// diversa dalla tua o se sei staff.
  Future<SignupOutcome> signUp(String raidId, SignupChoice choice) async {
    final Map<String, dynamic> json = await _api.putJson(
      '/api/events/$raidId/signup',
      <String, Object?>{'choice': choice.apiValue},
    );
    return _parse(() => SignupOutcome.fromJson(json));
  }

  /// **Scrive.** Ritira l'iscrizione e l'eventuale prenotazione loot
  /// (`DELETE /api/events/:id/signup`, risposta `204`).
  Future<void> withdraw(String raidId) =>
      _api.delete('/api/events/$raidId/signup');

  /// **Scrive.** Salva la prenotazione di loot dell'utente (soft reserve),
  /// sostituendo la precedente (`PUT /api/events/:id/reservations/me`).
  /// Il backend la accetta solo se la tua iscrizione è *accettata*, se il raid
  /// è aperto, se gli oggetti sono di quel raid e se sono da 1 a
  /// `maxReservations`. Aggiorna anche la bacheca Discord, se c'è.
  Future<void> saveReservation(String raidId, List<int> itemIds) async {
    await _api.putJson('/api/events/$raidId/reservations/me', <String, Object?>{
      'itemIds': itemIds,
    });
  }

  /// **Scrive.** Toglie la prenotazione di loot dell'utente
  /// (`DELETE /api/events/:id/reservations/me`, risposta `204`).
  Future<void> clearReservation(String raidId) =>
      _api.delete('/api/events/$raidId/reservations/me');

  /// **Scrive (staff).** Crea un raid community (`POST /api/events`) e
  /// restituisce quello creato, con il suo `id`. Solo lo staff del sito.
  Future<Raid> createRaid(NewRaid raid) async {
    final Map<String, dynamic> json = await _api.postJson(
      '/api/events',
      raid.toJson(),
    );
    return _parse(() => Raid.fromJson(json));
  }

  /// **Scrive (staff).** Cambia lo stato di un'iscrizione
  /// (`PATCH /api/events/:id/signups/:characterId`): accettare, rifiutare,
  /// panchina o rimettere in attesa. Il backend avvisa il giocatore e aggiorna
  /// la bacheca Discord. 409 se i posti del ruolo sono esauriti.
  Future<void> updateSignup(
    String raidId,
    String characterId,
    SignupStatus status,
  ) async {
    await _api.patchJson(
      '/api/events/$raidId/signups/$characterId',
      <String, Object?>{'status': status.name},
    );
  }

  /// **Scrive (staff).** Elimina il raid con iscrizioni, prenotazioni e
  /// bacheca Discord (`DELETE /api/events/:id`, risposta `204`). Irreversibile.
  Future<void> deleteRaid(String raidId) => _api.delete('/api/events/$raidId');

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
