import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api_client.dart';
import '../application/bnet_characters_provider.dart';
import '../application/bnet_status_provider.dart';
import '../application/pending_bnet_callback.dart';
import '../application/session_controller.dart';
import '../domain/bnet_callback.dart';
import '../domain/bnet_character.dart';
import '../../../core/wow_classes.dart';

/// Pagina di ritorno da Battle.net per i casi che non portano subito dentro:
/// primo accesso (scelta del personaggio) oppure errore.
class BnetCallbackScreen extends ConsumerWidget {
  const BnetCallbackScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BnetCallback? callback = ref.watch(pendingBnetCallbackProvider);

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            // `switch` esaustivo su una `sealed class`: se aggiungessimo un
            // caso a `BnetCallback`, qui il compilatore darebbe errore.
            child: switch (callback) {
              BnetTicket(:final String ticket, :final String? battletag) =>
                _CharacterSetup(ticket: ticket, battletag: battletag),
              BnetFailure(:final String message) => _Failure(message: message),
              // Token: non arriva qui (la sessione è già aperta). Nessun
              // dato: il router ci rimanda al login. Un frame vuoto basta.
              BnetToken() || null => const SizedBox.shrink(),
            },
          ),
        ),
      ),
    );
  }
}

/// Errore di Battle.net, con il modo di ricominciare.
class _Failure extends ConsumerWidget {
  const _Failure({required this.message});

  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Accesso con Battle.net non riuscito',
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.error),
        ),
        const SizedBox(height: 24),
        FilledButton(
          // Svuotare il "sospeso" basta: la guardia del router riporta al login.
          onPressed: () =>
              ref.read(pendingBnetCallbackProvider.notifier).clear(),
          child: const Text('Torna al login'),
        ),
      ],
    );
  }
}

/// Primo accesso: scelta (o inserimento) del personaggio e conferma.
///
/// È uno `ConsumerStatefulWidget`: ha stato *locale* (cosa ho selezionato, se
/// sto inviando) che serve solo a questa schermata. ≈ `useState` in un
/// componente. Lo stato condiviso (la sessione) resta invece in Riverpod.
class _CharacterSetup extends ConsumerStatefulWidget {
  const _CharacterSetup({required this.ticket, this.battletag});

  final String ticket;
  final String? battletag;

  @override
  ConsumerState<_CharacterSetup> createState() => _CharacterSetupState();
}

class _CharacterSetupState extends ConsumerState<_CharacterSetup> {
  // Regola del backend: da 2 a 12 lettere (anche accentate, `\p{L}`).
  static final RegExp _validName = RegExp(r'^\p{L}{2,12}$', unicode: true);

  // Scelta dalla lista Blizzard. `_specId == null` = prima spec della classe.
  int? _picked;
  String? _specId;

  // Inserimento manuale, quando Blizzard non dà personaggi.
  final TextEditingController _name = TextEditingController();
  String _manualClassId = wowClasses.first.id;
  String? _manualSpecId;

  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    // I controller vanno chiusi a mano: nessun garbage collector li libera
    // dai listener. ≈ il cleanup di un `useEffect`.
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit({
    required String name,
    required WowClass wowClass,
    required String specId,
  }) async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      // QUESTA chiamata scrive sul backend: crea il personaggio.
      final String token = await ref
          .read(authRepositoryProvider)
          .completeBnetLogin(
            ticket: widget.ticket,
            name: name,
            classId: wowClass.id,
            specId: specId,
          );
      // Prima la sessione (il router porta ai raid), poi si svuota il sospeso.
      ref.read(sessionProvider.notifier).signIn(token);
      ref.read(pendingBnetCallbackProvider.notifier).clear();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<BnetCharacters> characters = ref.watch(
      bnetCharactersProvider(widget.ticket),
    );

    return characters.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace stackTrace) => _Failure(
        message: error is ApiException
            ? error.message
            : 'Impossibile leggere i personaggi',
      ),
      data: _buildForm,
    );
  }

  Widget _buildForm(BnetCharacters data) {
    final TextTheme text = Theme.of(context).textTheme;
    final String battletag = data.battletag.isNotEmpty
        ? data.battletag
        : (widget.battletag ?? '');

    // Solo i personaggi di classi che esistono in Classic.
    final List<({BnetCharacter character, WowClass wowClass})> list =
        <({BnetCharacter character, WowClass wowClass})>[
          if (data.available)
            for (final BnetCharacter c in data.characters)
              if (wowClassById(c.classId) case final WowClass wowClass)
                (character: c, wowClass: wowClass),
        ];
    final bool manual = list.isEmpty;

    // Con un solo personaggio è già scelto.
    final int? picked = _picked ?? (list.length == 1 ? 0 : null);

    // Ciò che verrà inviato: nome, classe e spec.
    String? name;
    WowClass? wowClass;
    String? specId;
    if (manual) {
      name = _name.text.trim();
      wowClass = wowClassById(_manualClassId);
      specId = _manualSpecId ?? wowClass?.defaultSpec.id;
    } else if (picked != null) {
      name = list[picked].character.name;
      wowClass = list[picked].wowClass;
      specId = _specId ?? wowClass.defaultSpec.id;
    }
    final bool canSubmit =
        !_submitting &&
        name != null &&
        _validName.hasMatch(name) &&
        wowClass != null &&
        specId != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          battletag.isEmpty ? 'Benvenuto' : 'Ciao $battletag',
          style: text.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          manual
              ? 'Non abbiamo trovato personaggi sul tuo account: scrivi il '
                    'nome del tuo personaggio e scegli classe e spec.'
              : 'Scegli il personaggio con cui vuoi raidare.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        if (manual)
          ..._manualFields()
        else ...<Widget>[
          for (int i = 0; i < list.length; i++)
            _CharacterTile(
              character: list[i].character,
              wowClass: list[i].wowClass,
              selected: picked == i,
              onTap: () => setState(() {
                _picked = i;
                _specId = null; // si riparte dalla prima spec della classe
              }),
            ),
          if (wowClass != null && specId != null) ...<Widget>[
            const SizedBox(height: 16),
            _SpecMenu(
              // La chiave cambia con la classe: il menu si ricostruisce da
              // zero invece di tenere una spec che non esiste più.
              key: ValueKey<String>('picked-${wowClass.id}'),
              wowClass: wowClass,
              specId: specId,
              onSelected: (String value) => setState(() => _specId = value),
            ),
          ],
        ],
        if (_error != null) ...<Widget>[
          const SizedBox(height: 16),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton(
          // `onPressed: null` = pulsante disabilitato.
          onPressed: canSubmit
              ? () => _submit(name: name!, wowClass: wowClass!, specId: specId!)
              : null,
          child: _submitting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Continua'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _submitting
              ? null
              : () => ref.read(pendingBnetCallbackProvider.notifier).clear(),
          child: const Text('Annulla'),
        ),
      ],
    );
  }

  List<Widget> _manualFields() {
    final WowClass wowClass = wowClassById(_manualClassId) ?? wowClasses.first;
    final String specId = _manualSpecId ?? wowClass.defaultSpec.id;

    return <Widget>[
      TextField(
        controller: _name,
        enabled: !_submitting,
        textCapitalization: TextCapitalization.words,
        inputFormatters: <TextInputFormatter>[
          LengthLimitingTextInputFormatter(12),
        ],
        decoration: const InputDecoration(
          labelText: 'Nome del personaggio',
          helperText: 'Da 2 a 12 lettere',
          border: OutlineInputBorder(),
        ),
        // Il pulsante dipende dal testo: serve ridisegnare a ogni modifica.
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 16),
      DropdownMenu<String>(
        expandedInsets: EdgeInsets.zero,
        label: const Text('Classe'),
        initialSelection: wowClass.id,
        enabled: !_submitting,
        dropdownMenuEntries: <DropdownMenuEntry<String>>[
          for (final WowClass c in wowClasses)
            DropdownMenuEntry<String>(value: c.id, label: c.name),
        ],
        onSelected: (String? value) {
          if (value == null) return;
          setState(() {
            _manualClassId = value;
            _manualSpecId = null;
          });
        },
      ),
      const SizedBox(height: 16),
      _SpecMenu(
        key: ValueKey<String>('manual-${wowClass.id}'),
        wowClass: wowClass,
        specId: specId,
        onSelected: (String value) => setState(() => _manualSpecId = value),
      ),
    ];
  }
}

/// Una riga della lista dei personaggi.
class _CharacterTile extends StatelessWidget {
  const _CharacterTile({
    required this.character,
    required this.wowClass,
    required this.selected,
    required this.onTap,
  });

  final BnetCharacter character;
  final WowClass wowClass;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Card(
      color: selected ? colors.primaryContainer : null,
      child: ListTile(
        title: Text(character.name),
        subtitle: Text(
          <String>[
            wowClass.name,
            if (character.realm.isNotEmpty) character.realm,
            'liv. ${character.level}',
          ].join(' · '),
        ),
        trailing: selected ? const Icon(Icons.check_circle) : null,
        onTap: onTap,
      ),
    );
  }
}

/// Menu a tendina delle specializzazioni di una classe.
class _SpecMenu extends StatelessWidget {
  const _SpecMenu({
    super.key,
    required this.wowClass,
    required this.specId,
    required this.onSelected,
  });

  final WowClass wowClass;
  final String specId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return DropdownMenu<String>(
      expandedInsets: EdgeInsets.zero,
      label: const Text('Specializzazione'),
      initialSelection: specId,
      dropdownMenuEntries: <DropdownMenuEntry<String>>[
        for (final WowSpec spec in wowClass.specs)
          DropdownMenuEntry<String>(value: spec.id, label: spec.name),
      ],
      onSelected: (String? value) {
        if (value != null) onSelected(value);
      },
    );
  }
}
