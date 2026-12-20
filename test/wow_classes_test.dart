import 'package:flutter_test/flutter_test.dart';

import 'package:wow_looter/features/auth/domain/wow_classes.dart';

void main() {
  // Copia di CLASS_SPECS del backend (backend/src/lib/wow.ts). Se il backend
  // cambia, questo test lo segnala: un id sbagliato farebbe rifiutare il login.
  const idsDelBackend = <String, List<String>>{
    'warrior': ['arms', 'fury', 'protection'],
    'paladin': ['holy', 'protection', 'retribution'],
    'hunter': ['beastmastery', 'marksmanship', 'survival'],
    'rogue': ['assassination', 'combat', 'subtlety'],
    'priest': ['discipline', 'holy', 'shadow'],
    'shaman': ['elemental', 'enhancement', 'restoration'],
    'mage': ['arcane', 'fire', 'frost'],
    'warlock': ['affliction', 'demonology', 'destruction'],
    'druid': ['balance', 'feral-dps', 'feral-tank', 'restoration'],
  };

  test('classi e spec coincidono con quelle del backend', () {
    final locali = <String, List<String>>{
      for (final c in wowClasses) c.id: [for (final s in c.specs) s.id],
    };

    expect(locali, idsDelBackend);
  });

  test('wowClassById trova le classi e ignora quelle sconosciute', () {
    expect(wowClassById('mage')?.name, 'Mago');
    expect(wowClassById('deathknight'), isNull);
  });

  test('ruoli: tank, healer e dps come nel backend', () {
    Role role(String classId, String specId) =>
        wowClassById(classId)!.specById(specId)!.role;

    expect(role('warrior', 'protection'), Role.tank);
    expect(role('druid', 'feral-tank'), Role.tank);
    expect(role('priest', 'holy'), Role.healer);
    expect(role('shaman', 'restoration'), Role.healer);
    expect(role('mage', 'fire'), Role.dps);
    expect(role('druid', 'feral-dps'), Role.dps);
  });
}
