import 'package:flutter_test/flutter_test.dart';

import 'package:wow_looter/core/formatting.dart';

void main() {
  test('formatDate scrive giorno, data e mese in italiano', () {
    // 26 dicembre 2026 è un sabato.
    expect(formatDate(DateTime(2026, 12, 26)), 'sab 26 dic 2026');
    expect(formatDate(DateTime(2027, 1, 4)), 'lun 4 gen 2027');
    expect(formatDate(DateTime(2026, 3, 1)), 'dom 1 mar 2026');
  });

  test('isoDate dà AAAA-MM-GG con gli zeri', () {
    expect(isoDate(DateTime(2026, 3, 5)), '2026-03-05');
    expect(isoDate(DateTime(2026, 12, 26, 21, 30)), '2026-12-26');
  });
}
