import 'package:flutter_test/flutter_test.dart';

import 'package:wow_looter/features/auth/domain/bnet_callback.dart';

void main() {
  Uri uri(String text) => Uri.parse(text);

  group('bnetTokenFrom', () {
    test('legge il token dal frammento del ritorno da Battle.net', () {
      expect(
        bnetTokenFrom(uri('http://localhost:5000/auth/bnet#token=abc.def-ghi')),
        'abc.def-ghi',
      );
    });

    test('ignora gli altri parametri del frammento', () {
      expect(
        bnetTokenFrom(uri('http://localhost:5000/auth/bnet#x=1&token=abc')),
        'abc',
      );
    });

    test('un token nella query (prima del #) non vale', () {
      expect(
        bnetTokenFrom(uri('http://localhost:5000/auth/bnet?token=abc')),
        isNull,
      );
    });

    test('ticket (primo accesso) ed errore non danno un token', () {
      expect(
        bnetTokenFrom(uri('http://localhost:5000/auth/bnet#ticket=t1')),
        isNull,
      );
      expect(
        bnetTokenFrom(uri('http://localhost:5000/auth/bnet#error=annullato')),
        isNull,
      );
    });

    test('token vuoto o frammento assente: null', () {
      expect(
        bnetTokenFrom(uri('http://localhost:5000/auth/bnet#token=')),
        isNull,
      );
      expect(bnetTokenFrom(uri('http://localhost:5000/auth/bnet')), isNull);
    });

    test('su un altro percorso non vale, anche se c\'è un token', () {
      expect(
        bnetTokenFrom(uri('http://localhost:5000/raids#token=abc')),
        isNull,
      );
    });
  });
}
