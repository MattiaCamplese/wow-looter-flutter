import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/providers.dart';
import 'features/auth/application/pending_bnet_callback.dart';

Future<void> main() async {
  // Serve prima di qualsiasi `await` che usa i plugin della piattaforma.
  WidgetsFlutterBinding.ensureInitialized();

  // Indirizzi puliti (`/raids`) invece di quelli con cancelletto (`/#/raids`).
  // Obbligatorio per il ritorno da Battle.net: il backend rimanda a
  // `/auth/bnet#token=…` e il `#` deve restare libero per il token.
  usePathUrlStrategy();

  final SharedPreferences prefs = await SharedPreferences.getInstance();

  // Creo io il contenitore dei provider, invece di lasciarlo a ProviderScope,
  // perché devo usarlo prima di disegnare la prima schermata.
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );

  // Se arriviamo da Battle.net: con un token apro subito la sessione, con un
  // ticket o un errore li metto in sospeso per la schermata di ritorno.
  // `Uri.base` = l'indirizzo con cui il browser ha caricato la pagina.
  applyBnetCallback(container, Uri.base);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const WowLooterApp(),
    ),
  );
}
