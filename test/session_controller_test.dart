import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wow_looter/features/auth/application/session_controller.dart';

void main() {
  // Unit test: nessun widget, solo la logica. Il ProviderContainer è un
  // ProviderScope senza interfaccia, creato apposta per i test.
  test(
    'la sessione parte vuota, si apre con signIn e si chiude con signOut',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(sessionProvider), isNull);

      container.read(sessionProvider.notifier).signIn('abc');
      expect(container.read(sessionProvider)?.accessToken, 'abc');

      container.read(sessionProvider.notifier).signOut();
      expect(container.read(sessionProvider), isNull);
    },
  );
}
