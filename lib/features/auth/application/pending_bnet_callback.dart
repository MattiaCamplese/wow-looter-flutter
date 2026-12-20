import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/bnet_callback.dart';
import 'session_controller.dart';

/// Il ritorno da Battle.net ancora da gestire (ticket o errore).
///
/// `main()` lo legge dall'indirizzo e lo mette qui: la schermata
/// `/auth/bnet` lo mostra. `null` = niente in sospeso.
class PendingBnetCallback extends Notifier<BnetCallback?> {
  @override
  BnetCallback? build() => null;

  // `set` e `clear` invece di assegnare `state` da fuori: lo stato si cambia
  // solo tramite i metodi del Notifier, come le azioni di uno store.
  void set(BnetCallback? callback) => state = callback;

  void clear() => state = null;
}

final NotifierProvider<PendingBnetCallback, BnetCallback?>
pendingBnetCallbackProvider =
    NotifierProvider<PendingBnetCallback, BnetCallback?>(
      PendingBnetCallback.new,
    );

/// Gestisce l'indirizzo con cui l'app è stata aperta: se arriva da Battle.net,
/// apre la sessione (token) oppure mette in sospeso ticket/errore.
/// È chiamata da `main()` prima di disegnare la prima schermata.
void applyBnetCallback(ProviderContainer container, Uri launchUri) {
  switch (parseBnetCallback(launchUri)) {
    case BnetToken(:final String accessToken):
      container.read(sessionProvider.notifier).signIn(accessToken);
    case final BnetCallback pending:
      container.read(pendingBnetCallbackProvider.notifier).set(pending);
    case null:
      break;
  }
}
