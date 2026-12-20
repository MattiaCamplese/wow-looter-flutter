import 'dart:ui' show Color;

/// I colori ufficiali delle classi di WoW (quelli del gioco, uguali nel sito).
/// Servono a scrivere il nome di ogni giocatore nel colore della sua classe.
const Map<String, Color> _classColors = <String, Color>{
  'warrior': Color(0xFFC69B6D),
  'paladin': Color(0xFFF48CBA),
  'hunter': Color(0xFFAAD372),
  'rogue': Color(0xFFFFF468),
  'priest': Color(0xFFFFFFFF),
  'shaman': Color(0xFF0070DD),
  'mage': Color(0xFF3FC7EB),
  'warlock': Color(0xFF8788EE),
  'druid': Color(0xFFFF7C0A),
};

/// Il colore di una classe, o [fallback] se non la conosciamo.
Color classColor(String classId, {required Color fallback}) =>
    _classColors[classId] ?? fallback;
