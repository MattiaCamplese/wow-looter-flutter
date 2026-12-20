import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Archivio chiave/valore del browser (≈ `localStorage`).
///
/// Aprirlo è asincrono, ma i provider qui sono sincroni: lo apre `main()`
/// prima di avviare l'app e lo inserisce con un `override`. Così il resto
/// del codice lo legge senza `await`. Nei test si inserisce una versione
/// finta, in memoria.
final Provider<SharedPreferences> sharedPreferencesProvider =
    Provider<SharedPreferences>((Ref ref) {
      throw UnimplementedError('Va sostituito con un override in main()');
    });
