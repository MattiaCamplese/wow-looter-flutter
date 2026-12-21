/// URL del backend, passato in fase di avvio con
/// `--dart-define=API_URL=https://...` (≈ `import.meta.env.VITE_API_URL`).
///
/// `String.fromEnvironment` viene risolto a compile-time: il valore finisce
/// nel bundle, quindi qui non si mettono mai segreti. Un URL non lo è.
/// Se non viene passato, il valore è la stringa vuota.
const String apiUrl = String.fromEnvironment('API_URL');

/// Bottone "Accedi con Battle.net": `false` nella versione online (GitHub
/// Pages, `--dart-define=BNET_LOGIN=false`). Dopo Battle.net il backend
/// rimanda a `<origine>/auth/bnet`, senza il percorso `/wow-looter-flutter/`
/// del sito, quindi lì il ritorno finirebbe su una pagina inesistente.
/// Online si entra come ospite; in locale tutto resta com'era.
const bool bnetLoginEnabled = bool.fromEnvironment(
  'BNET_LOGIN',
  defaultValue: true,
);
