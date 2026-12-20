import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/api_client.dart';
import '../../../core/formatting.dart';
import '../../auth/application/current_user_provider.dart';
import '../../auth/domain/current_user.dart';
import '../application/raids_providers.dart';
import '../domain/new_raid.dart';
import '../domain/raid.dart';

/// Modulo per creare un raid community. Solo staff.
///
/// Stato locale con `setState`: i valori dei campi, la data e l'ora scelte,
/// l'errore. Il pulsante "Crea" si abilita solo con valori che il backend
/// accetterebbe (`NewRaid.isValid`).
class RaidFormScreen extends ConsumerStatefulWidget {
  const RaidFormScreen({super.key});

  @override
  ConsumerState<RaidFormScreen> createState() => _RaidFormScreenState();
}

class _RaidFormScreenState extends ConsumerState<RaidFormScreen> {
  String _raidId = raidNames.keys.first;
  late DateTime _date = _daysFromToday(7);
  TimeOfDay _time = const TimeOfDay(hour: 21, minute: 0);

  final TextEditingController _title = TextEditingController();
  final TextEditingController _notes = TextEditingController();
  // Posti e prenotazioni: i valori di partenza sono quelli del backend.
  final TextEditingController _tank = TextEditingController(text: '2');
  final TextEditingController _healer = TextEditingController(text: '7');
  final TextEditingController _dps = TextEditingController(text: '31');
  final TextEditingController _maxReservations = TextEditingController(
    text: '2',
  );

  bool _busy = false;
  String? _error;

  /// Mezzanotte di oggi più [days] giorni. Si costruisce con `DateTime(anno,
  /// mese, giorno + n)` e non con `add(Duration(days: n))`: quest'ultimo somma
  /// n×24 ore, e con il cambio dell'ora legale la mezzanotte diventerebbe le
  /// 23 del giorno prima (data sbagliata di uno).
  static DateTime _daysFromToday(int days) {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, now.day + days);
  }

  static DateTime _today() => _daysFromToday(0);

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _title,
      _notes,
      _tank,
      _healer,
      _dps,
      _maxReservations,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Il raid descritto dai campi, o `null` se un numero non è un numero.
  NewRaid? get _draft {
    final int? tank = int.tryParse(_tank.text.trim());
    final int? healer = int.tryParse(_healer.text.trim());
    final int? dps = int.tryParse(_dps.text.trim());
    final int? max = int.tryParse(_maxReservations.text.trim());
    if (tank == null || healer == null || dps == null || max == null) {
      return null;
    }
    return NewRaid(
      raidId: _raidId,
      date: _date,
      startTime: _formatTime(_time),
      tankSlots: tank,
      healerSlots: healer,
      dpsSlots: dps,
      maxReservations: max,
      title: _title.text.trim(),
      notes: _notes.text.trim(),
    );
  }

  static String _formatTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    final DateTime today = _today();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(today) ? today : _date,
      firstDate: today,
      lastDate: _daysFromToday(365),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  Future<void> _submit() async {
    // Il raid si legge dai campi *adesso*, non dall'ultimo ridisegno: titolo e
    // note non ridisegnano la schermata mentre si scrive, quindi un valore
    // calcolato in `build` potrebbe non avere ancora il loro testo.
    final NewRaid? raid = _draft;
    if (raid == null || !raid.isValid) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final GoRouter router = GoRouter.of(context);
    try {
      // QUESTA chiamata scrive sul backend: crea il raid.
      final Raid created = await ref
          .read(raidsRepositoryProvider)
          .createRaid(raid);
      ref.invalidate(upcomingRaidsProvider);
      messenger.showSnackBar(const SnackBar(content: Text('Raid creato')));
      router.go(AppRoutes.raidDetail(created.id));
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final CurrentUser? user = ref.watch(currentUserProvider).value;

    // Un giocatore non crea raid: il backend direbbe 403, qui lo si evita.
    if (user != null && !user.isStaff) {
      return Scaffold(
        appBar: AppBar(title: const Text('Nuovo raid')),
        body: const Center(child: Text('Solo lo staff può creare un raid.')),
      );
    }

    final NewRaid? draft = _draft;
    final bool canSubmit = !_busy && draft != null && draft.isValid;

    return Scaffold(
      appBar: AppBar(title: const Text('Nuovo raid')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              DropdownMenu<String>(
                expandedInsets: EdgeInsets.zero,
                label: const Text('Raid'),
                initialSelection: _raidId,
                enabled: !_busy,
                dropdownMenuEntries: <DropdownMenuEntry<String>>[
                  for (final MapEntry<String, String> raid in raidNames.entries)
                    DropdownMenuEntry<String>(
                      value: raid.key,
                      label: raid.value,
                    ),
                ],
                onSelected: (String? value) {
                  if (value != null) setState(() => _raidId = value);
                },
              ),
              const SizedBox(height: 8),
              // Data e ora: righe che aprono i selettori di sistema.
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today),
                title: const Text('Data'),
                subtitle: Text(formatDate(_date)),
                onTap: _busy ? null : _pickDate,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.schedule),
                title: const Text("Ora d'inizio"),
                subtitle: Text(_formatTime(_time)),
                onTap: _busy ? null : _pickTime,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _title,
                enabled: !_busy,
                inputFormatters: <TextInputFormatter>[
                  LengthLimitingTextInputFormatter(NewRaid.maxTitleLength),
                ],
                decoration: const InputDecoration(
                  labelText: 'Titolo (facoltativo)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _notes,
                enabled: !_busy,
                minLines: 2,
                maxLines: 5,
                inputFormatters: <TextInputFormatter>[
                  LengthLimitingTextInputFormatter(NewRaid.maxNotesLength),
                ],
                decoration: const InputDecoration(
                  labelText: 'Note (facoltative)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Text('Posti', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  _numberField(_tank, 'Tank', NewRaid.validSlots),
                  const SizedBox(width: 12),
                  _numberField(_healer, 'Healer', NewRaid.validSlots),
                  const SizedBox(width: 12),
                  _numberField(_dps, 'DPS', NewRaid.validSlots),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  _numberField(
                    _maxReservations,
                    'Oggetti prenotabili',
                    NewRaid.validMaxReservations,
                  ),
                  const Spacer(flex: 2),
                ],
              ),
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
                onPressed: canSubmit ? _submit : null,
                child: _busy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Crea il raid'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Un campo numerico: accetta solo cifre e mostra l'errore se il valore è
  /// fuori dai limiti del backend.
  Widget _numberField(
    TextEditingController controller,
    String label,
    bool Function(int) isValid,
  ) {
    final int? value = int.tryParse(controller.text.trim());
    final bool invalid = value == null || !isValid(value);

    return Expanded(
      child: TextField(
        controller: controller,
        enabled: !_busy,
        keyboardType: TextInputType.number,
        inputFormatters: <TextInputFormatter>[
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          errorText: invalid ? 'Non valido' : null,
        ),
        // Il pulsante dipende dai numeri: serve ridisegnare a ogni modifica.
        onChanged: (_) => setState(() {}),
      ),
    );
  }
}
