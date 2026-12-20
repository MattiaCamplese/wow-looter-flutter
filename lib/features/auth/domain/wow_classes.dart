/// Ruolo di una spec in un raid.
enum Role { tank, healer, dps }

/// Una specializzazione (es. "Protezione"). `id` è quello usato dal backend.
class WowSpec {
  const WowSpec(this.id, this.name, {this.role = Role.dps});

  final String id;
  final String name;
  final Role role;
}

/// Una classe di WoW Classic con le sue specializzazioni.
class WowClass {
  const WowClass(this.id, this.name, this.specs);

  final String id;
  final String name;
  final List<WowSpec> specs;

  /// Spec proposta di partenza: la prima della classe.
  WowSpec get defaultSpec => specs.first;

  WowSpec? specById(String specId) {
    for (final WowSpec spec in specs) {
      if (spec.id == specId) return spec;
    }
    return null;
  }
}

/// Le 9 classi di Classic. Id e spec devono coincidere con quelli del backend
/// (`CLASS_SPECS` in `backend/src/lib/wow.ts`): se non coincidono, il
/// backend risponde "Classe o spec non valida". Nomi e ruoli come nel
/// frontend React.
const List<WowClass> wowClasses = <WowClass>[
  WowClass('warrior', 'Guerriero', <WowSpec>[
    WowSpec('arms', 'Armi'),
    WowSpec('fury', 'Furia'),
    WowSpec('protection', 'Protezione', role: Role.tank),
  ]),
  WowClass('paladin', 'Paladino', <WowSpec>[
    WowSpec('holy', 'Sacro', role: Role.healer),
    WowSpec('protection', 'Protezione', role: Role.tank),
    WowSpec('retribution', 'Retribuzione'),
  ]),
  WowClass('hunter', 'Cacciatore', <WowSpec>[
    WowSpec('beastmastery', 'Affinità Animale'),
    WowSpec('marksmanship', 'Precisione'),
    WowSpec('survival', 'Sopravvivenza'),
  ]),
  WowClass('rogue', 'Ladro', <WowSpec>[
    WowSpec('assassination', 'Assassinio'),
    WowSpec('combat', 'Combattimento'),
    WowSpec('subtlety', 'Scaltrezza'),
  ]),
  WowClass('priest', 'Sacerdote', <WowSpec>[
    WowSpec('discipline', 'Disciplina', role: Role.healer),
    WowSpec('holy', 'Sacro', role: Role.healer),
    WowSpec('shadow', 'Ombra'),
  ]),
  WowClass('shaman', 'Sciamano', <WowSpec>[
    WowSpec('elemental', 'Elementale'),
    WowSpec('enhancement', 'Potenziamento'),
    WowSpec('restoration', 'Rigenerazione', role: Role.healer),
  ]),
  WowClass('mage', 'Mago', <WowSpec>[
    WowSpec('arcane', 'Arcano'),
    WowSpec('fire', 'Fuoco'),
    WowSpec('frost', 'Gelo'),
  ]),
  WowClass('warlock', 'Stregone', <WowSpec>[
    WowSpec('affliction', 'Afflizione'),
    WowSpec('demonology', 'Demonologia'),
    WowSpec('destruction', 'Distruzione'),
  ]),
  WowClass('druid', 'Druido', <WowSpec>[
    WowSpec('balance', 'Equilibrio'),
    WowSpec('feral-dps', 'Aggressore (DPS)'),
    WowSpec('feral-tank', 'Guardiano (Tank)', role: Role.tank),
    WowSpec('restoration', 'Rigenerazione', role: Role.healer),
  ]),
];

/// La classe con quell'id, oppure `null` se il backend ne manda una che non
/// conosciamo (le classi di Retail non esistono in Classic).
WowClass? wowClassById(String id) {
  for (final WowClass wowClass in wowClasses) {
    if (wowClass.id == id) return wowClass;
  }
  return null;
}
