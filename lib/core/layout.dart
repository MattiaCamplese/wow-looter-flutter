/// Le misure del layout, in un punto solo (≈ i breakpoint di Tailwind).
///
/// Sotto [wideBreakpoint] le schermate sono una colonna larga al massimo
/// [contentMaxWidth]; da lì in su passano a due colonne dentro
/// [wideContentMaxWidth]. Il controllo si fa sulla larghezza che la schermata
/// ha davvero (con un `LayoutBuilder`), non su quella della finestra.
const double wideBreakpoint = 900;
const double contentMaxWidth = 720;
const double wideContentMaxWidth = 1080;
