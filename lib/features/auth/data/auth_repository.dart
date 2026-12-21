import '../../../core/api_client.dart';
import '../domain/bnet_character.dart';
import '../domain/current_user.dart';

/// Le chiamate del backend legate all'autenticazione.
/// È l'unico punto che conosce gli URL: le schermate chiedono "cosa",
/// non "dove".
class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  /// Indirizzo da aprire nel browser per iniziare il login: il backend manda
  /// l'utente su Blizzard e poi lo riporta a [returnTo] (l'origine dell'app,
  /// es. `http://localhost:5000`) con il token nel frammento.
  /// Il backend accetta solo origini fidate (localhost o `FRONTEND_URL`).
  Uri bnetLoginUri({required String returnTo}) {
    return _api.uri('/api/auth/bnet/login', <String, String>{
      'return': returnTo,
    });
  }

  /// Il login Battle.net è attivo sul backend? (`GET /api/auth/bnet/status`,
  /// sola lettura, risposta `{ "enabled": true }`).
  Future<bool> isBattleNetEnabled() async {
    final Map<String, dynamic> json = await _api.getJson(
      '/api/auth/bnet/status',
    );
    return json['enabled'] == true;
  }

  /// Accesso dello staff (`POST /api/auth/staff/login`): nome utente e
  /// password, risposta con il token. Dopo troppi tentativi sbagliati il
  /// backend blocca l'account per un po' (risponde 401/429 con un messaggio).
  /// La password non viene mai salvata né scritta nei log: passa di qui e basta.
  Future<String> loginStaff({
    required String username,
    required String password,
  }) async {
    final Map<String, dynamic> json = await _api.postJson(
      '/api/auth/staff/login',
      <String, Object?>{'username': username, 'password': password},
    );
    return _tokenFrom(json);
  }

  /// Accesso come ospite (`POST /api/auth/demo`): il backend restituisce il
  /// token di un giocatore di prova **in sola lettura**, senza account.
  /// Rifiuta ogni scrittura (iscrizioni, loot) con 403. Se la demo è spenta
  /// sul server (`DEMO_LOGIN=off`) risponde 404 "Accesso demo non disponibile".
  Future<String> loginDemo() async {
    final Map<String, dynamic> json = await _api.postJson(
      '/api/auth/demo',
      const <String, Object?>{},
    );
    return _tokenFrom(json);
  }

  /// Chi sono (`GET /api/auth/me`, richiede il token). Con un token scaduto
  /// il backend risponde 401 e il client chiude la sessione.
  Future<CurrentUser> fetchCurrentUser() async {
    final Map<String, dynamic> json = await _api.getJson('/api/auth/me');
    try {
      return CurrentUser.fromJson(json);
    } on TypeError {
      throw const ApiException('Risposta del server non valida');
    }
  }

  /// I personaggi dell'account Battle.net, dal ticket del primo accesso
  /// (`POST /api/auth/bnet/characters`, sola lettura: il POST serve solo a
  /// non mettere il ticket nell'indirizzo). Con un ticket scaduto il backend
  /// risponde 401 "Sessione Battle.net scaduta".
  Future<BnetCharacters> fetchBnetCharacters(String ticket) async {
    final Map<String, dynamic> json = await _api.postJson(
      '/api/auth/bnet/characters',
      <String, Object?>{'ticket': ticket},
    );
    return BnetCharacters.fromJson(json);
  }

  /// Completa il primo accesso (`POST /api/auth/bnet/complete`): **crea il
  /// personaggio** sul sito, o collega quello che esiste già con quel nome, e
  /// restituisce il token d'accesso. Errori comuni: 409 se il nome è di un
  /// altro account, 400 se la classe o la spec non sono valide.
  Future<String> completeBnetLogin({
    required String ticket,
    required String name,
    required String classId,
    required String specId,
  }) async {
    final Map<String, dynamic> json = await _api.postJson(
      '/api/auth/bnet/complete',
      <String, Object?>{
        'ticket': ticket,
        'name': name,
        'classId': classId,
        'specId': specId,
      },
    );
    return _tokenFrom(json);
  }

  /// Le tre chiamate di accesso rispondono tutte `{ "accessToken": "..." }`:
  /// il controllo sta in un posto solo.
  String _tokenFrom(Map<String, dynamic> json) {
    final Object? token = json['accessToken'];
    if (token is! String || token.isEmpty) {
      throw const ApiException('Risposta del server non valida');
    }
    return token;
  }
}
