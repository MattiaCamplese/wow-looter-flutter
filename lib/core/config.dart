/// URL del backend, passato in fase di avvio con
/// `--dart-define=API_URL=https://...` (≈ `import.meta.env.VITE_API_URL`).
///
/// `String.fromEnvironment` viene risolto a compile-time: il valore finisce
/// nel bundle, quindi qui non si mettono mai segreti. Un URL non lo è.
/// Se non viene passato, il valore è la stringa vuota.
const String apiUrl = String.fromEnvironment('API_URL');
