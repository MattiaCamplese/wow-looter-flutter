/// Percorso su cui il backend riporta l'utente dopo il login su Blizzard.
const String bnetCallbackPath = '/auth/bnet';

/// Estrae il token dall'indirizzo di ritorno da Battle.net, se c'è.
///
/// Il backend rimanda a `<origine>/auth/bnet#token=<jwt>`. Il token sta nel
/// *frammento* (la parte dopo `#`) e non nella query: il frammento non viene
/// mai inviato a un server né scritto nei suoi log. Per questo l'app lo legge
/// subito e poi lascia che il router cambi indirizzo, così non resta nella
/// barra né nella cronologia.
///
/// Restituisce `null` se l'indirizzo non è quello di ritorno o non ha un
/// token (ad esempio `#ticket=…` per il primo accesso, o `#error=…`).
String? bnetTokenFrom(Uri uri) {
  if (uri.path != bnetCallbackPath) return null;
  // Il frammento ha la forma di una query string: `token=abc&altro=…`.
  final Map<String, String> params = Uri.splitQueryString(uri.fragment);
  final String? token = params['token'];
  return (token == null || token.isEmpty) ? null : token;
}
