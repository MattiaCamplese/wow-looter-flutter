/// Un personaggio dell'account Battle.net, come lo elenca il backend.
class BnetCharacter {
  const BnetCharacter({
    required this.name,
    required this.realm,
    required this.classId,
    required this.level,
  });

  /// Costruisce il personaggio da un oggetto JSON. ≈ una funzione di parsing
  /// (o uno schema Zod): `json` è `dynamic`, quindi si controllano i tipi.
  factory BnetCharacter.fromJson(Map<String, dynamic> json) {
    return BnetCharacter(
      name: json['name'] as String,
      realm: json['realm'] as String? ?? '',
      classId: json['classId'] as String,
      level: (json['level'] as num?)?.toInt() ?? 0,
    );
  }

  final String name;
  final String realm;
  final String classId;
  final int level;
}

/// Risposta di `POST /api/auth/bnet/characters`.
class BnetCharacters {
  const BnetCharacters({
    required this.battletag,
    required this.available,
    required this.characters,
  });

  factory BnetCharacters.fromJson(Map<String, dynamic> json) {
    final List<dynamic> raw =
        json['characters'] as List<dynamic>? ?? <dynamic>[];
    return BnetCharacters(
      battletag: json['battletag'] as String? ?? '',
      available: json['available'] == true,
      characters: raw
          .map((dynamic c) => BnetCharacter.fromJson(c as Map<String, dynamic>))
          .toList(),
    );
  }

  final String battletag;

  /// `false` se Blizzard non ha dato personaggi (l'API Profile non copre
  /// sempre Classic): allora il nome si inserisce a mano.
  final bool available;
  final List<BnetCharacter> characters;
}
