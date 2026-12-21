# WoW Looter · client Flutter

[![CI](https://github.com/MattiaCamplese/wow-looter-flutter/actions/workflows/ci.yml/badge.svg)](https://github.com/MattiaCamplese/wow-looter-flutter/actions/workflows/ci.yml)

App web in **Flutter** per gestire raid e loot di **WoW Classic**: calendario dei
raid, iscrizioni con ruolo, prenotazione del loot (soft reserve) e strumenti per lo staff.

È un secondo client dello stesso backend del progetto
[`wow-looter`](https://github.com/MattiaCamplese/wow-looter) (Hono + Postgres, che ha
già un frontend React): serve a confrontare i due approcci e a imparare Flutter su un
caso reale. Non è affiliato a Blizzard Entertainment.

## Cosa fa

- **Accesso con Battle.net.** L'OAuth lo fa il backend: l'app non contiene nessun
  segreto Blizzard. Al primo accesso si sceglie il personaggio.
- **Accesso come ospite**: un clic, nessun account, sola lettura (per provare l'app).
- **Raid**: elenco dei prossimi 90 giorni con banner, posti per ruolo e il tuo stato;
  dettaglio con il roster, i nomi nel colore della classe.
- **Iscrizione**: tank, healer, DPS, forse, panchina, assente, ritiro.
- **Loot**: prenotazione degli oggetti (697 oggetti in 7 raid), ricerca, limite per raid.
  Ogni oggetto ha la sua icona (bordo nel colore della qualità) e il tooltip in stile
  gioco: col mouse sul web, con la pressione lunga sul touch.
- **Staff**: accesso con nome utente e password, creazione di un raid, accetta / rifiuta /
  panchina, eliminazione.
- **Due temi** ispirati al sito: *Lich King* (blu) e *Deathwing* (arancio), schermi stretti
  (da 320 px) e larghi (due colonne da 900 px).

## Online

**https://mattiacamplese.github.io/wow-looter-flutter/**: si entra come ospite (sola lettura).
Si aggiorna da sola a ogni push su main (`.github/workflows/pages.yml`).
Il login Battle.net funziona solo in locale (vedi `lib/core/config.dart`).

## Stack

| Cosa | Con cosa |
|---|---|
| Linguaggio e framework | Dart 3.14, Flutter 3.50 (target: web) |
| Stato | [Riverpod](https://riverpod.dev) |
| Navigazione | [go_router](https://pub.dev/packages/go_router) (indirizzi veri: `/raids/:id`) |
| Rete | `http`, con un client che aggiunge il token e traduce gli errori |
| Salvataggio locale | `shared_preferences` (token e tema) |
| Test | `flutter_test`: unit e widget test, con un backend finto |

## Struttura

Per **feature**, non per tipo di file: tutto ciò che riguarda i raid sta insieme.

```
lib/
├─ app/            radice, router, tema (colori, ThemeData, sfondo)
├─ core/           client HTTP, configurazione, widget condivisi, dati di WoW
└─ features/
   ├─ auth/        accesso Battle.net e staff, sessione
   └─ raids/       elenco, dettaglio, iscrizione, loot, strumenti staff
      ├─ domain/        modelli (puro Dart)
      ├─ data/          repository: unico punto che conosce gli indirizzi del backend
      ├─ application/   provider Riverpod
      └─ presentation/  schermate e widget
test/              unit e widget test, con i backend finti in test/support
tool/              script per generare e controllare assets/data/loot.json
```

## Avvio

Serve [Flutter](https://docs.flutter.dev/get-started/install) 3.50 e Chrome.

```bash
flutter pub get
flutter run -d chrome --web-port 5000 --dart-define=API_URL=<URL del backend>
```

- `API_URL` è l'indirizzo del backend di [`wow-looter`](https://github.com/MattiaCamplese/wow-looter).
  Non è nel codice: si passa all'avvio (`--dart-define`).
- Il backend riporta l'utente a `http://localhost:<porta>` dopo il login Battle.net, quindi
  in locale la porta può essere una qualsiasi. Per un dominio pubblico va aggiunto a
  `FRONTEND_URL` del backend.
- In VS Code c'è già la configurazione di avvio in `.vscode/launch.json` (F5).

## Controlli

```bash
dart format --output=none --set-exit-if-changed lib test tool   # formattazione
flutter analyze                                                 # analisi statica
flutter test --platform chrome                                  # test
dart run tool/check_loot_data.dart                              # dati degli oggetti
```

La CI esegue gli stessi comandi a ogni push (`.github/workflows/ci.yml`) e controlla anche
che `flutter build web` compili. I test girano in Chrome perché è così che li uso in
locale: su Windows con Smart App Control attivo il `flutter test` nativo viene bloccato.

## Scelte di progetto

- **Nessun segreto nel client.** Qualsiasi cosa nel bundle web si può leggere: lo scambio
  OAuth con Blizzard lo fa il backend, e all'app torna solo un token suo.
- **Il repository è l'unico a parlare con il backend.** Le schermate chiedono "cosa", non
  "dove"; nei test si sostituisce solo la rete.
- **Gli errori sono tipizzati.** Rete assente, risposta non valida o rifiuto del backend
  diventano un'unica `ApiException` con un messaggio mostrabile; i permessi sono
  controllati dal backend, l'app li replica solo per non mostrare pulsanti inutili.
- **Dati degli oggetti inclusi nell'app.** Il backend dà solo gli id: i nomi stanno in
  `assets/data/loot.json`, generato da `tool/generate_loot_data.mjs` e confrontato con
  gli oggetti che il backend accetta.

## Appunti

`APPUNTI_COLLOQUIO.md` racconta il progetto passo per passo: cosa è stato fatto, perché,
l'equivalente in React/TypeScript di ogni concetto di Flutter e le domande che potrebbero
fare a un colloquio. La cronologia git segue gli stessi passi.

## Crediti e avvertenze

- *World of Warcraft* e le sue immagini appartengono a Blizzard Entertainment. Gli sfondi e
  i banner dei raid arrivano dal frontend React di `wow-looter`; il progetto non ha scopi
  commerciali.
- I dati degli oggetti derivano da
  [wow-classic-items](https://github.com/Nakroma/wow-classic-items) (licenza MIT), tramite
  `wow-looter`.
- Le icone degli oggetti si caricano a runtime da `wow.zamimg.com` (il CDN di Wowhead, lo
  stesso del sito e del bot Discord); se non sono raggiungibili l'app mostra un segnaposto.
- Il font è [Nunito Sans](https://fonts.google.com/specimen/Nunito+Sans) (SIL OFL), caricato
  da Google Fonts a runtime.
