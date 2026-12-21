import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/raids_repository.dart';
import '../domain/loot_catalog.dart';
import '../domain/raid.dart';

final Provider<RaidsRepository> raidsRepositoryProvider =
    Provider<RaidsRepository>(
      (Ref ref) => RaidsRepository(ref.watch(apiClientProvider)),
    );

/// I raid dei prossimi 90 giorni.
/// Per aggiornarli: `ref.invalidate(upcomingRaidsProvider)`.
final FutureProvider<List<Raid>> upcomingRaidsProvider =
    FutureProvider<List<Raid>>(
      (Ref ref) => ref
          .watch(raidsRepositoryProvider)
          .fetchUpcoming(today: DateTime.now()),
      // Gli errori si mostrano subito, con "Riprova" (niente ripetizioni
      // automatiche di Riverpod 3).
      retry: (int retryCount, Object error) => null,
    );

/// Il catalogo di raid, boss e oggetti, letto una volta dal file incluso
/// nell'app. `rootBundle` ≈ `import data from './loot.json'` o un `fetch`
/// di un file statico: legge gli *asset* dichiarati nel `pubspec.yaml`.
final FutureProvider<LootCatalog> lootCatalogProvider =
    FutureProvider<LootCatalog>((Ref ref) async {
      final String text = await rootBundle.loadString('assets/data/loot.json');
      return LootCatalog.fromJson(jsonDecode(text) as Map<String, dynamic>);
    });

/// Il dettaglio di un raid. `autoDispose` = la cache si butta quando nessuna
/// schermata lo guarda: riaprendo il raid si rilegge il roster aggiornato.
final raidDetailProvider = FutureProvider.autoDispose
    .family<RaidDetail, String>(
      (Ref ref, String id) =>
          ref.watch(raidsRepositoryProvider).fetchDetail(id),
      retry: (int retryCount, Object error) => null,
    );

/// Le due schede del dettaglio di un raid sul telefono.
enum DetailTab { roster, loot }

/// Quale scheda è aperta nel dettaglio. Sta in un provider e non in uno
/// `State` locale perché, andando a "Scegli gli oggetti" e tornando, la
/// pagina del dettaglio viene ricostruita: con uno `State` si ripartirebbe
/// sempre da "Roster". ≈ uno `useState` che sopravvive allo smontaggio (uno
/// store Zustand). È una sola scelta per tutti i raid: l'ultima fatta.
class DetailTabController extends Notifier<DetailTab> {
  @override
  DetailTab build() => DetailTab.roster;

  void select(DetailTab tab) => state = tab;
}

final NotifierProvider<DetailTabController, DetailTab> detailTabProvider =
    NotifierProvider<DetailTabController, DetailTab>(DetailTabController.new);
