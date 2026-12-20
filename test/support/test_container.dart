import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wow_looter/app/theme/app_theme.dart';
import 'package:wow_looter/core/storage.dart';
import 'package:wow_looter/features/raids/application/raids_providers.dart';
import 'package:wow_looter/features/raids/domain/raid.dart';
import 'package:wow_looter/features/raids/presentation/item_widgets.dart';

/// Crea un `ProviderContainer` per i test, con l'archivio del browser finto
/// (in memoria) e già riempito con [prefs]. Si chiude da solo a fine test.
///
/// `setMockInitialValues` ≈ riempire `localStorage` prima del test.
Future<ProviderContainer> makeContainer({
  Map<String, Object> prefs = const <String, Object>{},
  List<Override> overrides = const <Override>[],
  bool emptyRaids = true,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final SharedPreferences sharedPrefs = await SharedPreferences.getInstance();

  final container = ProviderContainer(
    overrides: <Override>[
      sharedPreferencesProvider.overrideWithValue(sharedPrefs),
      // Nei test non c'è rete: niente font da Internet (`google_fonts`).
      useWebFontsProvider.overrideWithValue(false),
      // E niente icone degli oggetti da Internet (lo stesso motivo).
      itemIconsOnlineProvider.overrideWithValue(false),
      // Di default la lista dei raid è vuota, senza rete. I test che vogliono
      // la vera catena (client, token, parsing) passano `emptyRaids: false`.
      if (emptyRaids)
        upcomingRaidsProvider.overrideWith((ref) async => <Raid>[]),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  return container;
}
