import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api_client.dart';
import '../../../core/widgets/app_card.dart';
import '../../auth/application/current_user_provider.dart';
import '../../auth/domain/current_user.dart';
import '../application/raids_providers.dart';
import '../domain/raid.dart';
import 'labels.dart';

/// "La tua iscrizione": mostra a che punto sei e permette di scegliere un
/// ruolo, "forse", "panchina", "assente" oppure di ritirarti.
///
/// Stato locale (`_busy`, `_error`) con `setState`: serve solo a questo pannello.
class SignupPanel extends ConsumerStatefulWidget {
  const SignupPanel({super.key, required this.detail});

  final RaidDetail detail;

  @override
  ConsumerState<SignupPanel> createState() => _SignupPanelState();
}

class _SignupPanelState extends ConsumerState<SignupPanel> {
  bool _busy = false;
  String? _error;

  /// Esegue una scrittura: blocca i pulsanti, mostra un eventuale errore e
  /// alla fine rilegge i dati. [action] restituisce il messaggio di conferma.
  Future<void> _run(Future<String> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final String message = await action();
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Rilegge il dettaglio e l'elenco, così mostrano la nuova iscrizione.
  Future<void> _refresh() async {
    // L'elenco si aggiorna da solo quando torni indietro.
    ref.invalidate(upcomingRaidsProvider);
    try {
      // `refresh` (e non `invalidate`) tiene a schermo i dati vecchi mentre
      // ricarica: il pannello non sparisce a ogni scelta. Aspetto solo la fine
      // del caricamento: il dato nuovo lo prende il provider, non serve qui.
      // ignore: unused_result
      await ref.refresh(raidDetailProvider(widget.detail.raid.id).future);
    } on ApiException {
      // La scrittura è riuscita: se la rilettura fallisce, ci pensa la
      // schermata a mostrare l'errore con "Riprova".
    }
  }

  Future<void> _signUp(SignupChoice choice) => _run(() async {
    final SignupOutcome outcome = await ref
        .read(raidsRepositoryProvider)
        .signUp(widget.detail.raid.id, choice);
    return outcome.status == SignupStatus.pending
        ? 'Richiesta inviata: aspetta che lo staff accetti'
        : 'Iscrizione aggiornata: ${signupChoiceLabel(choice)}';
  });

  Future<void> _withdraw() => _run(() async {
    await ref.read(raidsRepositoryProvider).withdraw(widget.detail.raid.id);
    return 'Ti sei ritirato dal raid';
  });

  @override
  Widget build(BuildContext context) {
    final AsyncValue<CurrentUser> me = ref.watch(currentUserProvider);

    return AppCard(
      child: me.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stackTrace) => const Text(
          'Non riesco a leggere il tuo profilo: riprova più tardi.',
        ),
        data: _content,
      ),
    );
  }

  Widget _content(CurrentUser user) {
    final TextTheme text = Theme.of(context).textTheme;

    if (!user.isPlayer) {
      return const Text('Gli account staff non si iscrivono ai raid.');
    }
    // L'ospite vede tutto ma non scrive: niente pulsanti che il backend
    // rifiuterebbe con un 403.
    if (user.isDemo) {
      return const Text(
        'Sei entrato come ospite: puoi guardare raid e roster, ma per '
        'iscriverti e prenotare il loot serve l\'accesso con Battle.net.',
      );
    }

    // La mia riga nel roster, se mi sono già iscritto.
    RosterEntry? mine;
    for (final RosterEntry entry in widget.detail.signups) {
      if (entry.characterId == user.id) mine = entry;
    }

    final bool closed = widget.detail.raid.closed;
    final SignupChoice? current = mine?.choice;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('La tua iscrizione', style: text.titleMedium),
        const SizedBox(height: 4),
        Text(_statusLine(mine)),
        if (closed) ...<Widget>[
          const SizedBox(height: 8),
          const Text('Le iscrizioni a questo raid sono chiuse.'),
        ] else ...<Widget>[
          const SizedBox(height: 12),
          // `Wrap`: i pulsanti vanno a capo se lo schermo è stretto.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final SignupChoice choice in SignupChoice.values)
                // `ChoiceChip` = pulsante a scelta singola, con quello attivo
                // evidenziato. ≈ un radio button a forma di pillola.
                ChoiceChip(
                  label: Text(signupChoiceLabel(choice)),
                  selected: current == choice,
                  onSelected: _busy || current == choice
                      ? null
                      : (_) => _signUp(choice),
                ),
            ],
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (mine != null) ...<Widget>[
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy ? null : _withdraw,
              child: const Text('Ritirati dal raid'),
            ),
          ],
          if (_busy) ...<Widget>[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
        ],
      ],
    );
  }

  String _statusLine(RosterEntry? mine) {
    if (mine == null) return 'Non sei iscritto.';
    final String status = signupStatusLabel(mine.status);
    return switch (mine.status) {
      SignupStatus.pending =>
        'Come ${roleLabel(mine.role)}: $status, lo staff deve accettare.',
      SignupStatus.accepted => 'Come ${roleLabel(mine.role)}: $status.',
      SignupStatus.declined => 'Risulti assente (o rifiutato dallo staff).',
      _ => status,
    };
  }
}
