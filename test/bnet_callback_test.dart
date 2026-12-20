import 'package:flutter_test/flutter_test.dart';

import 'package:wow_looter/features/auth/application/pending_bnet_callback.dart';
import 'package:wow_looter/features/auth/application/session_controller.dart';
import 'package:wow_looter/features/auth/domain/bnet_callback.dart';

import 'support/test_container.dart';

void main() {
  Uri uri(String text) => Uri.parse(text);
  const base = 'http://localhost:5000/auth/bnet';

  group('parseBnetCallback', () {
    test('token: account già collegato', () {
      final result = parseBnetCallback(uri('$base#token=abc.def-ghi'));

      expect(result, isA<BnetToken>());
      expect((result! as BnetToken).accessToken, 'abc.def-ghi');
    });

    test(
      'ticket e battletag: primo accesso (il # del BattleTag è codificato)',
      () {
        final result = parseBnetCallback(
          uri('$base#ticket=t.1&battletag=Mattia%231234'),
        );

        expect(result, isA<BnetTicket>());
        final ticket = result! as BnetTicket;
        expect(ticket.ticket, 't.1');
        expect(ticket.battletag, 'Mattia#1234');
      },
    );

    test('errore: il messaggio del backend è decodificato', () {
      final result = parseBnetCallback(
        uri('$base#error=Battle.net%3A+access_denied'),
      );

      expect(result, isA<BnetFailure>());
      expect((result! as BnetFailure).message, 'Battle.net: access_denied');
    });

    test('se ci sono più parametri vale: token, poi ticket, poi errore', () {
      expect(
        parseBnetCallback(uri('$base#error=x&ticket=t&token=k')),
        isA<BnetToken>(),
      );
      expect(
        parseBnetCallback(uri('$base#error=x&ticket=t')),
        isA<BnetTicket>(),
      );
    });

    test('un token nella query (prima del #) non vale', () {
      expect(parseBnetCallback(uri('$base?token=abc')), isNull);
    });

    test('valori vuoti, frammento assente o sconosciuto: null', () {
      expect(parseBnetCallback(uri('$base#token=')), isNull);
      expect(parseBnetCallback(uri(base)), isNull);
      expect(parseBnetCallback(uri('$base#altro=1')), isNull);
    });

    test('un frammento rotto non fa crashare: null', () {
      expect(parseBnetCallback(uri('$base#ticket=%E0%A4%A')), isNull);
    });

    test('su un altro percorso non vale, anche se c\'è un token', () {
      expect(
        parseBnetCallback(uri('http://localhost:5000/raids#token=abc')),
        isNull,
      );
    });
  });

  group('applyBnetCallback (avvio dell\'app)', () {
    test('un token apre la sessione', () async {
      final container = await makeContainer();

      applyBnetCallback(container, uri('$base#token=abc'));

      expect(container.read(sessionProvider)?.accessToken, 'abc');
      expect(container.read(pendingBnetCallbackProvider), isNull);
    });

    test('un ticket resta in sospeso e non apre la sessione', () async {
      final container = await makeContainer();

      applyBnetCallback(container, uri('$base#ticket=t1'));

      expect(container.read(sessionProvider), isNull);
      expect(container.read(pendingBnetCallbackProvider), isA<BnetTicket>());
    });

    test('un errore resta in sospeso', () async {
      final container = await makeContainer();

      applyBnetCallback(container, uri('$base#error=annullato'));

      expect(container.read(sessionProvider), isNull);
      expect(container.read(pendingBnetCallbackProvider), isA<BnetFailure>());
    });

    test('un indirizzo normale non cambia nulla', () async {
      final container = await makeContainer();

      applyBnetCallback(container, uri('http://localhost:5000/'));

      expect(container.read(sessionProvider), isNull);
      expect(container.read(pendingBnetCallbackProvider), isNull);
    });
  });
}
