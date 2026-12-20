import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers.dart';
import '../domain/session.dart';

/// Tiene la sessione corrente: `null` = nessuno è loggato.
///
/// Un `Notifier` è una classe che possiede uno stato (`state`) e i metodi
/// per cambiarlo. Ogni assegnazione a `state` avvisa chi lo sta ascoltando.
/// Il token è anche salvato nel browser, così sopravvive a un ricaricamento.
class SessionController extends Notifier<Session?> {
  static const String _tokenKey = 'access_token';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  Session? build() {
    // Valore iniziale: il token salvato l'ultima volta, se c'è.
    final String? token = _prefs.getString(_tokenKey);
    return token == null ? null : Session(accessToken: token);
  }

  void signIn(String accessToken) {
    state = Session(accessToken: accessToken);
    // `setString` è asincrono, ma lo stato in memoria è già aggiornato:
    // l'interfaccia non deve aspettare il disco.
    unawaited(_prefs.setString(_tokenKey, accessToken));
  }

  void signOut() {
    state = null;
    unawaited(_prefs.remove(_tokenKey));
  }
}

/// Punto di accesso globale alla sessione: le schermate lo leggono con
/// `ref.watch(sessionProvider)`.
final NotifierProvider<SessionController, Session?> sessionProvider =
    NotifierProvider<SessionController, Session?>(SessionController.new);
