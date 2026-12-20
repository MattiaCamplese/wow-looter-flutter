import '../../../core/api_client.dart';

/// Le chiamate del backend legate all'autenticazione.
/// È l'unico punto che conosce gli URL: le schermate chiedono "cosa",
/// non "dove".
class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  /// Il login Battle.net è attivo sul backend? (`GET /api/auth/bnet/status`,
  /// sola lettura, risposta `{ "enabled": true }`).
  Future<bool> isBattleNetEnabled() async {
    final Map<String, dynamic> json = await _api.getJson(
      '/api/auth/bnet/status',
    );
    return json['enabled'] == true;
  }
}
