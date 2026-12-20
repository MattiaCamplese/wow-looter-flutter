import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/wow_classes.dart';
import '../domain/raid.dart';

/// Colore, fondo tenue e icona di uno stato di iscrizione, come
/// `SIGNUP_STATUS_STYLE` del sito: verde accettato, giallo in attesa, ciano
/// forse, grigio panchina, rosso assente.
({Color color, Color soft, IconData icon}) signupStatusStyle(
  AppColors c,
  SignupStatus status,
) => switch (status) {
  SignupStatus.accepted => (
    color: c.success,
    soft: c.successSoft,
    icon: Icons.check,
  ),
  SignupStatus.pending => (
    color: c.warning,
    soft: c.warningSoft,
    icon: Icons.schedule,
  ),
  SignupStatus.tentative => (
    color: c.tentative,
    soft: c.tentativeSoft,
    icon: Icons.help_outline,
  ),
  SignupStatus.bench => (
    color: c.bench,
    soft: c.benchSoft,
    icon: Icons.event_seat,
  ),
  SignupStatus.declined => (
    color: c.danger,
    soft: c.dangerSoft,
    icon: Icons.block,
  ),
  SignupStatus.unknown => (
    color: c.faint,
    soft: c.subtle,
    icon: Icons.help_outline,
  ),
};

/// Icona di un ruolo.
IconData roleIcon(Role role) => switch (role) {
  Role.tank => Icons.shield,
  Role.healer => Icons.favorite,
  Role.dps => Icons.flash_on,
};

/// Testi in italiano per ruoli e stati. Tenuti qui, in un solo file, così le
/// schermate non hanno `switch` sparsi e le traduzioni si cambiano in un punto.
String roleLabel(Role role) => switch (role) {
  Role.tank => 'Tank',
  Role.healer => 'Healer',
  Role.dps => 'DPS',
};

String signupChoiceLabel(SignupChoice choice) => switch (choice) {
  SignupChoice.tank => 'Tank',
  SignupChoice.healer => 'Healer',
  SignupChoice.dps => 'DPS',
  SignupChoice.tentative => 'Forse',
  SignupChoice.bench => 'Panchina',
  SignupChoice.absent => 'Assente',
};

String signupStatusLabel(SignupStatus status) => switch (status) {
  SignupStatus.pending => 'In attesa',
  SignupStatus.accepted => 'Accettato',
  SignupStatus.declined => 'Assente',
  SignupStatus.tentative => 'Forse',
  SignupStatus.bench => 'Panchina',
  SignupStatus.unknown => 'Sconosciuto',
};
