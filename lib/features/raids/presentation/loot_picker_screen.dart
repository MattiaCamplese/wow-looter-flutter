import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/api_client.dart';
import '../../../core/quality_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/error_message.dart';
import '../../../core/wow_classes.dart';
import '../../auth/application/current_user_provider.dart';
import '../../auth/domain/current_user.dart';
import '../application/raids_providers.dart';
import '../domain/loot_catalog.dart';
import '../domain/raid.dart';
import 'item_widgets.dart';

/// Scelta degli oggetti da prenotare (soft reserve) per un raid.
///
/// Fa solo da "guscio": aspetta che siano pronti i tre dati che servono
/// (raid, chi sono, catalogo degli oggetti) e poi mostra `_Picker`.
class LootPickerScreen extends ConsumerWidget {
  const LootPickerScreen({super.key, required this.raidId});

  final String raidId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<RaidDetail> detail = ref.watch(raidDetailProvider(raidId));
    final AsyncValue<CurrentUser> me = ref.watch(currentUserProvider);
    final AsyncValue<LootCatalog> catalog = ref.watch(lootCatalogProvider);

    final Object? error = detail.error ?? me.error ?? catalog.error;
    final RaidDetail? d = detail.value;
    final CurrentUser? user = me.value;
    final LootCatalog? items = catalog.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Scegli il loot')),
      body: error != null
          ? ErrorMessage(
              error: error,
              onRetry: () {
                ref.invalidate(raidDetailProvider(raidId));
                ref.invalidate(currentUserProvider);
                ref.invalidate(lootCatalogProvider);
              },
            )
          : (d == null || user == null || items == null)
          ? const Center(child: CircularProgressIndicator())
          : Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: _Picker(detail: d, user: user, catalog: items),
              ),
            ),
    );
  }
}

class _Picker extends ConsumerStatefulWidget {
  const _Picker({
    required this.detail,
    required this.user,
    required this.catalog,
  });

  final RaidDetail detail;
  final CurrentUser user;
  final LootCatalog catalog;

  @override
  ConsumerState<_Picker> createState() => _PickerState();
}

class _PickerState extends ConsumerState<_Picker> {
  /// Gli oggetti scelti. Un `Set` non ha doppioni e conserva l'ordine in cui
  /// li scegli.
  late final Set<int> _selected;

  /// Cosa era già prenotato: serve per sapere se ho cambiato qualcosa.
  late final Set<int> _original;

  String _query = '';
  bool _busy = false;
  String? _error;

  Raid get _raid => widget.detail.raid;

  @override
  void initState() {
    super.initState();
    _original = <int>{...?widget.detail.reservationOf(widget.user.id)?.itemIds};
    _selected = <int>{..._original};
  }

  bool get _full => _selected.length >= _raid.maxReservations;

  bool get _changed =>
      _selected.length != _original.length || !_selected.containsAll(_original);

  void _toggle(int id, bool value) {
    setState(() {
      if (value) {
        _selected.add(id);
      } else {
        _selected.remove(id);
      }
      _error = null;
    });
  }

  /// Esegue una scrittura, poi rilegge il dettaglio e torna indietro.
  Future<void> _run(Future<void> Function() action, String message) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final GoRouter router = GoRouter.of(context);
    try {
      await action();
      try {
        // ignore: unused_result
        await ref.refresh(raidDetailProvider(_raid.id).future);
      } on ApiException {
        // Scritto con successo: se la rilettura fallisce lo dirà il dettaglio.
      }
      messenger.showSnackBar(SnackBar(content: Text(message)));
      router.pop();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    }
  }

  Future<void> _save() => _run(
    () => ref
        .read(raidsRepositoryProvider)
        .saveReservation(_raid.id, _selected.toList()),
    'Prenotazione salvata',
  );

  Future<void> _clear() => _run(
    () => ref.read(raidsRepositoryProvider).clearReservation(_raid.id),
    'Prenotazione rimossa',
  );

  @override
  Widget build(BuildContext context) {
    final RaidLoot? loot = widget.catalog.raid(_raid.raidId);
    final bool hadReservation = _original.isNotEmpty;

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${_raid.name}: scegli fino a ${_raid.maxReservations} '
                'oggetti (${_selected.length}/${_raid.maxReservations})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 12),
              TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  labelText: 'Cerca un oggetto',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (String value) =>
                    setState(() => _query = value.trim().toLowerCase()),
              ),
            ],
          ),
        ),
        Expanded(
          // L'elenco sta in una card di vetro: sopra l'immagine di sfondo il
          // testo resterebbe poco leggibile.
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: AppCard(
              padding: EdgeInsets.zero,
              child: loot == null
                  ? const Center(
                      child: Text(
                        'Non ho i dati degli oggetti di questo raid.',
                      ),
                    )
                  : _query.isEmpty
                  ? _byBoss(loot)
                  : _searchResults(loot),
            ),
          ),
        ),
        _bottomBar(hadReservation),
      ],
    );
  }

  /// Un gruppo per boss, che si apre al tocco: ≈ un accordion.
  Widget _byBoss(RaidLoot loot) {
    return ListView(
      children: <Widget>[
        // I boss senza oggetti (es. The Four Horsemen, che lasciano il loot in
        // un forziere) si nascondono: si aprirebbero su una lista vuota.
        for (final LootBoss boss in loot.bosses)
          if (boss.itemIds.isNotEmpty)
            ExpansionTile(
              title: Text(boss.name),
              subtitle: _selectedIn(boss) == 0
                  ? null
                  : Text('${_selectedIn(boss)} selezionati'),
              children: <Widget>[
                for (final LootItem item in widget.catalog.itemsOf(boss))
                  _itemTile(item),
              ],
            ),
      ],
    );
  }

  int _selectedIn(LootBoss boss) =>
      boss.itemIds.where(_selected.contains).length;

  /// Con una ricerca attiva: un elenco piatto degli oggetti che combaciano,
  /// ognuno con il boss che lo lascia.
  Widget _searchResults(RaidLoot loot) {
    final matches = <({LootItem item, String boss})>[
      for (final LootBoss boss in loot.bosses)
        for (final LootItem item in widget.catalog.itemsOf(boss))
          if (item.name.toLowerCase().contains(_query))
            (item: item, boss: boss.name),
    ];
    if (matches.isEmpty) {
      return const Center(child: Text('Nessun oggetto trovato'));
    }
    return ListView(
      children: <Widget>[
        for (final match in matches) _itemTile(match.item, boss: match.boss),
      ],
    );
  }

  Widget _itemTile(LootItem item, {String? boss}) {
    final bool selected = _selected.contains(item.id);
    final String classes = item.classes
        .map((String id) => wowClassById(id)?.name ?? id)
        .join(', ');

    return ItemTooltip(
      item: item,
      child: CheckboxListTile(
        value: selected,
        // L'oggetto scelto si riconosce a colpo d'occhio dal fondo.
        tileColor: selected ? context.colors.primarySoft : null,
        secondary: ItemIcon(item: item),
        // `null` = disabilitato: con il limite raggiunto non si aggiungono
        // altri oggetti, ma si può sempre toglierne uno.
        onChanged: _busy || (_full && !selected)
            ? null
            : (bool? value) => _toggle(item.id, value ?? false),
        title: Text(
          item.name,
          style: TextStyle(
            color: qualityColor(item.quality),
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          <String>[
            item.slot,
            ?boss,
            if (classes.isNotEmpty) classes,
          ].join(' · '),
        ),
      ),
    );
  }

  Widget _bottomBar(bool hadReservation) {
    return Material(
      elevation: 8,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (_error != null) ...<Widget>[
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 8),
            ],
            FilledButton(
              // Si salva solo con almeno un oggetto e qualcosa di cambiato.
              onPressed: _busy || _selected.isEmpty || !_changed ? null : _save,
              child: _busy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      'Salva (${_selected.length}/${_raid.maxReservations})',
                    ),
            ),
            if (hadReservation)
              TextButton(
                onPressed: _busy ? null : _clear,
                child: const Text('Rimuovi la prenotazione'),
              ),
          ],
        ),
      ),
    );
  }
}
