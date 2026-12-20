import '../../../core/wow_classes.dart';
import '../domain/raid.dart';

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
