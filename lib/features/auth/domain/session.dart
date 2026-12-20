/// La sessione di un utente loggato.
///
/// Per ora contiene solo il token di accesso: serve a firmare le chiamate
/// al backend (`Authorization: Bearer <token>`).
class Session {
  const Session({required this.accessToken});

  final String accessToken;
}
