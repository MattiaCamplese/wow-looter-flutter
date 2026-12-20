import '../../auth/domain/current_user.dart';
import 'raid.dart';

/// Può questo utente gestire il raid (accettare o rifiutare iscrizioni,
/// eliminarlo)? Stessa regola del backend:
/// - un raid **community** (senza gilda) lo gestisce lo staff del sito;
/// - un raid **di gilda** lo gestisce il superadmin (oltre al GM e agli
///   ufficiali di quella gilda, che questa app non copre).
/// Il backend la controlla comunque: qui serve a non mostrare pulsanti che
/// darebbero solo un errore 403.
bool canManageRaid(CurrentUser user, Raid raid) =>
    user.isStaff && (raid.guildName == null || user.isSuperadmin);
