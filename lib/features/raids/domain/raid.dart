import '../../../core/wow_classes.dart';

/// Nomi dei raid di Classic per id, come nel sito (dati del backend:
/// `src/data/raid-meta.json`). Un id sconosciuto si mostra così com'è.
const Map<String, String> _raidNames = <String, String>{
  'mc': 'Molten Core',
  'ony': "Onyxia's Lair",
  'bwl': 'Blackwing Lair',
  'zg': "Zul'Gurub",
  'aq20': "Ruins of Ahn'Qiraj",
  'aq40': "Temple of Ahn'Qiraj",
  'naxx': 'Naxxramas',
};

String raidName(String raidId) => _raidNames[raidId] ?? raidId.toUpperCase();

/// Stato di un'iscrizione. `unknown` per un valore che il client non conosce:
/// un backend più nuovo non deve far crashare l'app.
enum SignupStatus {
  pending,
  accepted,
  declined,
  tentative,
  bench,
  unknown;

  static SignupStatus parse(String? value) {
    for (final SignupStatus status in values) {
      if (status.name == value) return status;
    }
    return SignupStatus.unknown;
  }
}

/// Come si assegna il loot in un raid. Un raid community usa sempre il soft
/// reserve; un raid di gilda può usare i DKP (punti), e allora non si prenota.
enum LootMode {
  softres,
  dkp,
  both;

  static LootMode parse(String? value) {
    for (final LootMode mode in values) {
      if (mode.name == value) return mode;
    }
    return LootMode.softres;
  }

  /// Si può prenotare (soft reserve)? `false` solo per i raid a DKP.
  bool get allowsSoftReserve => this != LootMode.dkp;
}

/// Cosa può scegliere un giocatore iscrivendosi. `apiValue` è la stringa che
/// il backend si aspetta in `choice`.
///
/// Un ruolo (tank, healer, dps) mette *sempre* "in attesa": entra solo se lo
/// staff accetta. Forse, panchina e assente invece valgono subito.
enum SignupChoice {
  tank('tank'),
  healer('healer'),
  dps('dps'),
  tentative('tentative'),
  bench('bench'),
  absent('absent');

  const SignupChoice(this.apiValue);

  final String apiValue;

  static SignupChoice forRole(Role role) => switch (role) {
    Role.tank => SignupChoice.tank,
    Role.healer => SignupChoice.healer,
    Role.dps => SignupChoice.dps,
  };
}

/// Come è andata una scelta: stato e ruolo risultanti (`PUT .../signup`).
class SignupOutcome {
  const SignupOutcome({required this.status, required this.role});

  factory SignupOutcome.fromJson(Map<String, dynamic> json) {
    return SignupOutcome(
      status: SignupStatus.parse(json['status'] as String?),
      role: _parseRole(json['role'] as String?),
    );
  }

  final SignupStatus status;
  final Role role;
}

Role _parseRole(String? value) {
  for (final Role role in Role.values) {
    if (role.name == value) return role;
  }
  return Role.dps;
}

/// Iscritti accettati per ruolo.
class RoleCounts {
  const RoleCounts({this.tank = 0, this.healer = 0, this.dps = 0});

  factory RoleCounts.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return const RoleCounts();
    return RoleCounts(
      tank: (json['tank'] as num?)?.toInt() ?? 0,
      healer: (json['healer'] as num?)?.toInt() ?? 0,
      dps: (json['dps'] as num?)?.toInt() ?? 0,
    );
  }

  final int tank;
  final int healer;
  final int dps;

  /// Il numero per un ruolo. `switch` esaustivo: se si aggiunge un ruolo
  /// all'enum, qui il compilatore dà errore.
  int of(Role role) => switch (role) {
    Role.tank => tank,
    Role.healer => healer,
    Role.dps => dps,
  };
}

/// Un raid in calendario, come lo descrive `GET /api/events`.
class Raid {
  const Raid({
    required this.id,
    required this.raidId,
    required this.date,
    required this.startTime,
    required this.locked,
    required this.closed,
    required this.tankSlots,
    required this.healerSlots,
    required this.dpsSlots,
    this.maxReservations = 2,
    this.allowDuplicates = true,
    this.lootMode = LootMode.softres,
    this.title,
    this.notes,
    this.guildName,
    this.createdByName,
    this.logsUrl,
    this.accepted = const RoleCounts(),
    this.pendingCount = 0,
    this.mySignupStatus,
  });

  /// Costruisce il raid da un oggetto JSON. Funziona sia con un elemento
  /// dell'elenco sia con il dettaglio: i campi che esistono solo nell'elenco
  /// (`accepted`, `pendingCount`, `mySignupStatus`) hanno un valore di ripiego.
  factory Raid.fromJson(Map<String, dynamic> json) {
    final DateTime parsed = DateTime.parse(json['date'] as String);
    final Object? mine = json['mySignupStatus'];
    return Raid(
      id: json['id'] as String,
      raidId: json['raidId'] as String,
      // Solo la data, senza ora né fuso.
      date: DateTime(parsed.year, parsed.month, parsed.day),
      startTime: json['startTime'] as String? ?? '',
      title: _nonEmpty(json['title']),
      notes: _nonEmpty(json['notes']),
      locked: json['locked'] == true,
      closed: json['closed'] == true,
      tankSlots: (json['tankSlots'] as num?)?.toInt() ?? 0,
      healerSlots: (json['healerSlots'] as num?)?.toInt() ?? 0,
      dpsSlots: (json['dpsSlots'] as num?)?.toInt() ?? 0,
      maxReservations: (json['maxReservations'] as num?)?.toInt() ?? 2,
      allowDuplicates: json['allowDuplicates'] != false,
      lootMode: LootMode.parse(json['lootMode'] as String?),
      guildName: json['guildName'] as String?,
      createdByName: json['createdByName'] as String?,
      logsUrl: _nonEmpty(json['logsUrl']),
      accepted: RoleCounts.fromJson(json['accepted']),
      pendingCount: (json['pendingCount'] as num?)?.toInt() ?? 0,
      mySignupStatus: mine is String ? SignupStatus.parse(mine) : null,
    );
  }

  final String id;
  final String raidId;
  final DateTime date;

  /// Ora d'inizio, es. `21:00`.
  final String startTime;
  final String? title;
  final String? notes;
  final bool locked;

  /// Iscrizioni chiuse: raid bloccato oppure data passata.
  final bool closed;
  final int tankSlots;
  final int healerSlots;
  final int dpsSlots;

  /// Quanti oggetti si possono prenotare (soft reserve) in questo raid.
  final int maxReservations;

  /// Si può prenotare lo stesso oggetto più volte?
  final bool allowDuplicates;
  final LootMode lootMode;

  /// Nome della gilda, `null` per un raid *community* (aperto a tutti).
  final String? guildName;
  final String? createdByName;
  final String? logsUrl;
  final RoleCounts accepted;
  final int pendingCount;

  /// Lo stato dell'iscrizione dell'utente loggato, `null` se non è iscritto.
  final SignupStatus? mySignupStatus;

  String get name => raidName(raidId);

  int slotsFor(Role role) => switch (role) {
    Role.tank => tankSlots,
    Role.healer => healerSlots,
    Role.dps => dpsSlots,
  };
}

/// Una riga del roster: un personaggio iscritto al raid.
class RosterEntry {
  const RosterEntry({
    required this.characterId,
    required this.name,
    required this.classId,
    required this.role,
    required this.status,
    this.specId,
    this.guildName,
  });

  factory RosterEntry.fromJson(Map<String, dynamic> json) {
    return RosterEntry(
      characterId: json['characterId'] as String,
      name: json['name'] as String,
      classId: json['classId'] as String? ?? '',
      specId: json['specId'] as String?,
      role: _parseRole(json['role'] as String?),
      status: SignupStatus.parse(json['status'] as String?),
      guildName: json['guildName'] as String?,
    );
  }

  final String characterId;
  final String name;
  final String classId;
  final String? specId;
  final Role role;
  final SignupStatus status;
  final String? guildName;

  /// La scelta che corrisponde a questa iscrizione, per evidenziarla tra i
  /// pulsanti. In attesa e accettato valgono come il ruolo; "assente" è
  /// registrato come `declined`. `null` per uno stato sconosciuto.
  SignupChoice? get choice => switch (status) {
    SignupStatus.pending || SignupStatus.accepted => SignupChoice.forRole(role),
    SignupStatus.tentative => SignupChoice.tentative,
    SignupStatus.bench => SignupChoice.bench,
    SignupStatus.declined => SignupChoice.absent,
    SignupStatus.unknown => null,
  };

  /// "Mago · Arcano", o solo la classe se la spec non è nota.
  String get classAndSpec {
    final WowClass? wowClass = wowClassById(classId);
    if (wowClass == null) return classId;
    final WowSpec? spec = specId == null ? null : wowClass.specById(specId!);
    return spec == null ? wowClass.name : '${wowClass.name} · ${spec.name}';
  }
}

/// Gli oggetti prenotati (soft reserve) da un personaggio per un raid.
class Reservation {
  const Reservation({
    required this.characterId,
    required this.name,
    required this.classId,
    required this.itemIds,
  });

  factory Reservation.fromJson(Map<String, dynamic> json) {
    return Reservation(
      characterId: json['characterId'] as String,
      name: json['name'] as String,
      classId: json['classId'] as String? ?? '',
      itemIds: <int>[
        for (final dynamic id in json['itemIds'] as List<dynamic>)
          (id as num).toInt(),
      ],
    );
  }

  final String characterId;
  final String name;
  final String classId;

  /// Gli id degli oggetti: i nomi li dà il `LootCatalog`.
  final List<int> itemIds;
}

/// Il dettaglio di un raid: i dati, il roster e le prenotazioni di loot.
class RaidDetail {
  const RaidDetail({
    required this.raid,
    required this.signups,
    this.reservations = const <Reservation>[],
  });

  factory RaidDetail.fromJson(Map<String, dynamic> json) {
    final List<dynamic> raw = json['signups'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> reserved =
        json['reservations'] as List<dynamic>? ?? <dynamic>[];
    return RaidDetail(
      raid: Raid.fromJson(json),
      signups: <RosterEntry>[
        for (final dynamic entry in raw)
          RosterEntry.fromJson(entry as Map<String, dynamic>),
      ],
      reservations: <Reservation>[
        for (final dynamic entry in reserved)
          Reservation.fromJson(entry as Map<String, dynamic>),
      ],
    );
  }

  final Raid raid;
  final List<RosterEntry> signups;
  final List<Reservation> reservations;

  /// La prenotazione di un personaggio, `null` se non ne ha.
  Reservation? reservationOf(String characterId) {
    for (final Reservation r in reservations) {
      if (r.characterId == characterId) return r;
    }
    return null;
  }

  /// Gli accettati di un ruolo, nell'ordine di iscrizione.
  List<RosterEntry> acceptedFor(Role role) => <RosterEntry>[
    for (final RosterEntry e in signups)
      if (e.status == SignupStatus.accepted && e.role == role) e,
  ];

  /// Chi non è (ancora) accettato: in attesa, forse, panchina, assente.
  List<RosterEntry> get others => <RosterEntry>[
    for (final RosterEntry e in signups)
      if (e.status != SignupStatus.accepted) e,
  ];
}

/// Un testo vuoto vale come assente: il backend manda `""` o `null`.
String? _nonEmpty(Object? value) {
  return value is String && value.trim().isNotEmpty ? value.trim() : null;
}
