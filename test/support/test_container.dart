import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wow_looter/core/providers.dart';

/// Crea un `ProviderContainer` per i test, con l'archivio del browser finto
/// (in memoria) e già riempito con [prefs]. Si chiude da solo a fine test.
///
/// `setMockInitialValues` ≈ riempire `localStorage` prima del test.
Future<ProviderContainer> makeContainer({
  Map<String, Object> prefs = const <String, Object>{},
  List<Override> overrides = const <Override>[],
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final SharedPreferences sharedPrefs = await SharedPreferences.getInstance();

  final container = ProviderContainer(
    overrides: <Override>[
      sharedPreferencesProvider.overrideWithValue(sharedPrefs),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  return container;
}
