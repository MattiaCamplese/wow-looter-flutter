import '../../../core/api_client.dart';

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
}
