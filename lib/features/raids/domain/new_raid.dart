import '../../../core/formatting.dart';

/// I dati per creare un raid (`POST /api/events`).
///
/// Le regole di [isValid] sono quelle del backend: se un valore le viola
/// il backend risponde 400. L'app le controlla prima per non far partire una
/// richiesta già destinata a fallire e per mostrare l'errore subito.
class NewRaid {
  const NewRaid({
    required this.raidId,
    required this.date,
    required this.startTime,
    required this.tankSlots,
    required this.healerSlots,
    required this.dpsSlots,
    required this.maxReservations,
    this.title,
    this.notes,
  });

  final String raidId;
  final DateTime date;

  /// Ora d'inizio, nel formato `HH:mm`.
  final String startTime;
  final int tankSlots;
  final int healerSlots;
  final int dpsSlots;

  /// Quanti oggetti ciascuno può prenotare.
  final int maxReservations;
  final String? title;
  final String? notes;

  static const int maxTitleLength = 80;
  static const int maxNotesLength = 2000;
  static const int maxSlots = 40;
  static const int maxReservationsLimit = 10;

  static bool validSlots(int value) => value >= 0 && value <= maxSlots;

  static bool validMaxReservations(int value) =>
      value >= 1 && value <= maxReservationsLimit;

  bool get isValid =>
      validSlots(tankSlots) &&
      validSlots(healerSlots) &&
      validSlots(dpsSlots) &&
      validMaxReservations(maxReservations) &&
      (title?.length ?? 0) <= maxTitleLength &&
      (notes?.length ?? 0) <= maxNotesLength;

  /// Il corpo della richiesta. I campi vuoti si omettono: il backend usa i
  /// suoi valori di default.
  Map<String, Object?> toJson() => <String, Object?>{
    'raidId': raidId,
    'date': isoDate(date),
    'startTime': startTime,
    'maxReservations': maxReservations,
    'tankSlots': tankSlots,
    'healerSlots': healerSlots,
    'dpsSlots': dpsSlots,
    if (title != null && title!.isNotEmpty) 'title': title,
    if (notes != null && notes!.isNotEmpty) 'notes': notes,
  };
}
