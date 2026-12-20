/// Percorso su cui il backend riporta l'utente dopo il login su Blizzard.
const String bnetCallbackPath = '/auth/bnet';

/// Cosa ha scritto il backend nell'indirizzo di ritorno da Battle.net.
///
/// `sealed` = elenco chiuso dei casi: il compilatore obbliga a gestirli tutti
/// in uno `switch`. ≈ un'unione discriminata di TypeScript:
/// `{ kind: 'token' } | { kind: 'ticket' } | { kind: 'failure' }`.
sealed class BnetCallback {
  const BnetCallback();
}

/// Account già collegato a un personaggio: il backend dà subito il token.
final class BnetToken extends BnetCallback {
  const BnetToken(this.accessToken);

  final String accessToken;
}

/// Primo accesso: nessun personaggio collegato. Il ticket (valido 15 minuti,
/// firmato dal backend) serve per scegliere il personaggio e completare.
final class BnetTicket extends BnetCallback {
  const BnetTicket(this.ticket, {this.battletag});

  final String ticket;
  final String? battletag;
}

/// Login annullato o fallito (es. l'utente ha negato il permesso su Blizzard).
final class BnetFailure extends BnetCallback {
  const BnetFailure(this.message);

  final String message;
}

/// Legge l'indirizzo di ritorno da Battle.net: `<origine>/auth/bnet#token=…`,
/// `#ticket=…&battletag=…` oppure `#error=…`.
///
/// I dati stanno nel *frammento* (dopo `#`) e non nella query: il frammento
/// non viene mai inviato a un server né scritto nei suoi log.
///
/// Restituisce `null` se l'indirizzo non è quello di ritorno o non contiene
/// niente di riconoscibile. Se più parametri sono presenti vale l'ordine:
/// token, ticket, errore (come nel frontend React).
BnetCallback? parseBnetCallback(Uri uri) {
  if (uri.path != bnetCallbackPath) return null;

  final Map<String, String> params;
  try {
    // Il frammento ha la forma di una query string: `token=abc&altro=…`.
    params = Uri.splitQueryString(uri.fragment);
  } on ArgumentError {
    // Percent-encoding rotto: un indirizzo costruito a mano non deve
    // far fallire l'avvio dell'app.
    return null;
  } on FormatException {
    return null;
  }

  final String? token = params['token'];
  if (token != null && token.isNotEmpty) return BnetToken(token);

  final String? ticket = params['ticket'];
  if (ticket != null && ticket.isNotEmpty) {
    return BnetTicket(ticket, battletag: params['battletag']);
  }

  final String? error = params['error'];
  if (error != null && error.isNotEmpty) return BnetFailure(error);

  return null;
}
