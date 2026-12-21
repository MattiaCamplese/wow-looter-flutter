/// Chi è loggato, da `GET /api/auth/me`.
///
/// Il backend ha due tipi di utente: un **giocatore** (un personaggio, entra
/// con Battle.net) e un account **staff** (nome utente e password, gestisce i
/// raid). Solo i giocatori si iscrivono ai raid; solo lo staff li crea.
class CurrentUser {
  const CurrentUser({
    required this.id,
    required this.name,
    required this.isPlayer,
    this.staffRole,
    this.isDemo = false,
  });

  factory CurrentUser.fromJson(Map<String, dynamic> json) {
    final bool isPlayer = json['kind'] == 'player';
    return CurrentUser(
      id: json['id'] as String,
      // Il giocatore ha `name`, lo staff ha `username`.
      name: (isPlayer ? json['name'] : json['username']) as String,
      isPlayer: isPlayer,
      staffRole: isPlayer ? null : json['role'] as String?,
      // Solo l'ospite della demo ha `"demo": true`; negli altri manca.
      isDemo: json['demo'] == true,
    );
  }

  /// Per un giocatore è l'id del personaggio: lo stesso che compare nel
  /// roster di un raid (`characterId`).
  final String id;
  final String name;
  final bool isPlayer;

  /// `admin` o `superadmin` per lo staff, `null` per un giocatore.
  final String? staffRole;

  /// Ospite della demo: un giocatore in sola lettura. Vede raid e roster,
  /// ma il backend rifiuta iscrizioni e prenotazioni.
  final bool isDemo;

  bool get isStaff => !isPlayer;
  bool get isSuperadmin => staffRole == 'superadmin';
}
