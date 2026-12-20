import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/session.dart';

/// Tiene la sessione corrente: `null` = nessuno è loggato.
///
/// Un `Notifier` è una classe che possiede uno stato (`state`) e i metodi
/// per cambiarlo. Ogni assegnazione a `state` avvisa chi lo sta ascoltando.
class SessionController extends Notifier<Session?> {
  @override
  Session? build() => null; // valore iniziale: non loggato

  void signIn(String accessToken) {
    state = Session(accessToken: accessToken);
  }

  void signOut() {
    state = null;
  }
}

/// Punto di accesso globale alla sessione: le schermate lo leggono con
/// `ref.watch(sessionProvider)`.
final NotifierProvider<SessionController, Session?> sessionProvider =
    NotifierProvider<SessionController, Session?>(SessionController.new);
