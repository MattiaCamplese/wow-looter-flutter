/// Risposte di esempio con la stessa forma del backend (`GET /api/events` e
/// `GET /api/events/:id`), compresi i campi che l'app ignora.
library;

/// "Chi sono" (`GET /api/auth/me`): un giocatore, il personaggio Mattia.
const String playerMeJson =
    '{"kind":"player","id":"me-1","name":"Mattia","classId":"mage",'
    '"specId":"frost","guild":null}';

/// "Chi sono" per un account staff (non può iscriversi ai raid).
const String staffMeJson =
    '{"kind":"staff","id":"staff-1","username":"admin","role":"superadmin"}';

/// Uno staff `admin` (non superadmin): gestisce solo i raid community.
const String adminMeJson =
    '{"kind":"staff","id":"staff-2","username":"mod","role":"admin"}';

const String raidMcId = '11111111-1111-1111-1111-111111111111';
const String raidOnyId = '22222222-2222-2222-2222-222222222222';

/// Due raid: uno community con la mia iscrizione accettata, uno di gilda chiuso.
const String raidListJson =
    '''
[
  {
    "id": "$raidMcId", "raidId": "mc", "date": "2026-12-26", "startTime": "21:00",
    "title": "MC clear", "notes": "", "maxReservations": 2, "allowDuplicates": true,
    "locked": false, "tankSlots": 2, "healerSlots": 7, "dpsSlots": 31, "logsUrl": null,
    "createdBy": "s1", "createdByCharacter": null, "guildId": null, "lootMode": "softres",
    "allowPugs": false, "createdAt": "2026-12-01T10:00:00.000Z",
    "guildName": null, "guildSlug": null, "createdByName": "admin", "closed": false,
    "reservationCount": 3, "reservedByMe": false, "pendingCount": 2,
    "mySignupStatus": "accepted", "accepted": {"tank": 1, "healer": 3, "dps": 10}
  },
  {
    "id": "$raidOnyId", "raidId": "ony", "date": "2026-12-27", "startTime": "20:30",
    "title": null, "notes": null, "maxReservations": 1, "allowDuplicates": false,
    "locked": true, "tankSlots": 2, "healerSlots": 5, "dpsSlots": 18, "logsUrl": null,
    "createdBy": null, "createdByCharacter": "c1", "guildId": "g1", "lootMode": "softres",
    "allowPugs": true, "createdAt": "2026-12-02T10:00:00.000Z",
    "guildName": "Unchained", "guildSlug": "unchained", "createdByName": "Thrall",
    "closed": true, "reservationCount": 0, "reservedByMe": false, "pendingCount": 0,
    "mySignupStatus": null, "accepted": {"tank": 2, "healer": 5, "dps": 18}
  }
]
''';

/// Dettaglio del primo raid: 3 accettati (uno per ruolo) più un in attesa e
/// uno con uno stato che il client non conosce.
const String raidDetailJson =
    '''
{
  "id": "$raidMcId", "raidId": "mc", "date": "2026-12-26", "startTime": "21:00",
  "title": "MC clear", "notes": "Portare le pozioni", "locked": false,
  "tankSlots": 2, "healerSlots": 7, "dpsSlots": 31, "logsUrl": null,
  "maxReservations": 2, "allowDuplicates": true, "lootMode": "softres",
  "guildId": null, "guildName": null, "guildSlug": null, "createdByName": "admin",
  "closed": false,
  "reservations": [], "awards": [],
  "signups": [
    {"characterId": "c1", "role": "tank", "status": "accepted", "name": "Thrall",
     "classId": "shaman", "specId": "elemental", "provisional": false, "guildName": null},
    {"characterId": "c2", "role": "healer", "status": "accepted", "name": "Anduin",
     "classId": "priest", "specId": "holy", "provisional": false, "guildName": "Unchained"},
    {"characterId": "c3", "role": "dps", "status": "accepted", "name": "Jaina",
     "classId": "mage", "specId": "frost", "provisional": false, "guildName": null},
    {"characterId": "c4", "role": "tank", "status": "pending", "name": "Garrosh",
     "classId": "warrior", "specId": "protection", "provisional": false, "guildName": null},
    {"characterId": "c5", "role": "dps", "status": "in-volo", "name": "Sylvanas",
     "classId": "hunter", "specId": null, "provisional": false, "guildName": null}
  ]
}
''';
