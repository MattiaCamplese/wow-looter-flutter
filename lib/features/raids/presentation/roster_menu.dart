import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api_client.dart';
import '../application/raids_providers.dart';
import '../domain/raid.dart';

/// Cosa può fare lo staff con un'iscrizione, con il testo del comando.
/// "Forse" non c'è: è una scelta del giocatore, non una decisione dello staff.
const Map<SignupStatus, String> _actions = <SignupStatus, String>{
  SignupStatus.accepted: 'Accetta',
  SignupStatus.declined: 'Rifiuta',
  SignupStatus.bench: 'Panchina',
  SignupStatus.pending: 'Rimetti in attesa',
};

/// Menu "⋮" su una riga del roster, solo per chi può gestire il raid.
///
/// È un `ConsumerWidget` senza stato locale: la scelta parte una richiesta, e
/// il risultato (o l'errore, per esempio "Posti DPS esauriti") si mostra in
/// un `SnackBar`.
class RosterMenu extends ConsumerWidget {
  const RosterMenu({super.key, required this.raidId, required this.entry});

  final String raidId;
  final RosterEntry entry;

  Future<void> _apply(
    BuildContext context,
    WidgetRef ref,
    SignupStatus status,
  ) async {
    // Il messaggio si prende *prima* dell'`await`: finita la richiesta questa
    // riga può già essere cambiata di posto (da "altre iscrizioni" a un ruolo)
    // e il suo `context` non esistere più.
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(raidsRepositoryProvider)
          .updateSignup(raidId, entry.characterId, status);
      ref.invalidate(upcomingRaidsProvider);
      try {
        // ignore: unused_result
        await ref.refresh(raidDetailProvider(raidId).future);
      } on ApiException {
        // Scritto con successo: se la rilettura fallisce lo dirà il dettaglio.
      }
      messenger.showSnackBar(
        SnackBar(content: Text('${entry.name}: ${_actions[status]}')),
      );
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<SignupStatus>(
      tooltip: 'Gestisci ${entry.name}',
      onSelected: (SignupStatus status) => _apply(context, ref, status),
      itemBuilder: (BuildContext context) => <PopupMenuEntry<SignupStatus>>[
        // Non si propone lo stato in cui è già.
        for (final MapEntry<SignupStatus, String> action in _actions.entries)
          if (action.key != entry.status)
            PopupMenuItem<SignupStatus>(
              value: action.key,
              child: Text(action.value),
            ),
      ],
    );
  }
}
