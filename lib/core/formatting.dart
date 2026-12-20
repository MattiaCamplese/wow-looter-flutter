const List<String> _weekdays = <String>[
  'lun',
  'mar',
  'mer',
  'gio',
  'ven',
  'sab',
  'dom',
];

const List<String> _months = <String>[
  'gen',
  'feb',
  'mar',
  'apr',
  'mag',
  'giu',
  'lug',
  'ago',
  'set',
  'ott',
  'nov',
  'dic',
];

/// Data in italiano, es. `ven 26 dic 2026`.
///
/// Scritta a mano invece di usare il pacchetto `intl`: servono solo due
/// elenchi di nomi, e così non si aggiunge una dipendenza (e la sua
/// inizializzazione dei dati di lingua) per una funzione da dieci righe.
String formatDate(DateTime date) {
  // `DateTime.weekday` va da 1 (lunedì) a 7 (domenica).
  return '${_weekdays[date.weekday - 1]} ${date.day} '
      '${_months[date.month - 1]} ${date.year}';
}

/// Data nel formato `2026-12-26`, quello che il backend si aspetta nei
/// parametri `from` e `to` (`toIso8601String` aggiungerebbe anche l'ora).
String isoDate(DateTime date) {
  final String month = date.month.toString().padLeft(2, '0');
  final String day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}
