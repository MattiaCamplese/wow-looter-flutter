import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wow_looter/features/auth/application/session_controller.dart';

import 'support/test_container.dart';

void main() {
  // Unit test: nessun widget, solo la logica. Il ProviderContainer è un
  // ProviderScope senza interfaccia, creato apposta per i test.
  test(
    'la sessione parte vuota, si apre con signIn e si chiude con signOut',
    () async {
      final container = await makeContainer();

      expect(container.read(sessionProvider), isNull);

      container.read(sessionProvider.notifier).signIn('abc');
      expect(container.read(sessionProvider)?.accessToken, 'abc');

      container.read(sessionProvider.notifier).signOut();
      expect(container.read(sessionProvider), isNull);
    },
  );

  test('signIn salva il token nel browser e signOut lo cancella', () async {
    final container = await makeContainer();
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    container.read(sessionProvider.notifier).signIn('abc');
    expect(prefs.getString('access_token'), 'abc');

    container.read(sessionProvider.notifier).signOut();
    expect(prefs.getString('access_token'), isNull);
  });

  test('un token già salvato riapre la sessione all\'avvio', () async {
    final container = await makeContainer(
      prefs: <String, Object>{'access_token': 'salvato'},
    );

    expect(container.read(sessionProvider)?.accessToken, 'salvato');
  });
}
